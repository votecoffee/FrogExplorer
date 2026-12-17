"""Shape the eye sockets and nostrils of the White's tree frog and bullfrog."""

import argparse
import copy
from pathlib import Path

import numpy as np

from frog_hind_feet import FootMesh, unit
from refine_frog_contours import MODELS, bump, skin_frame, smooth
from reshape_frogs import Editor, rounded_geometry


BODIES = {"whites": 2, "bullfrog": 0}
SIDES = ("L", "R")


def orbit_landmarks(model, species, frame, centers):
    orbits = {}
    for side in SIDES:
        key = f"FX_eye.{side}"
        eye = centers[key]
        node = next(
            n for n in model.doc["nodes"]
            if n["name"] == f"Whites_V12_Eye_{side}" or n["name"] == f"V13_Eye_{side}"
        )
        globe = model.doc["meshes"][node["mesh"]]
        iris = next(p for p in globe["primitives"] if p["material"] == 4)
        points = [
            model.accessor(p["attributes"]["POSITION"]) + frame - eye
            for p in globe["primitives"]
        ]
        # Fit the source globe, including the rear shell. The rig pivot is set
        # back from its geometric center to drive the existing movement.
        surface = np.concatenate(points)
        offset = np.linalg.lstsq(
            np.column_stack((2 * surface, np.ones(len(surface)))),
            np.sum(surface**2, axis=1),
            rcond=None,
        )[0][:3]
        center = eye + offset
        target = model.accessor(iris["attributes"]["POSITION"]).mean(axis=0) + frame
        outward = unit(target - center)
        lateral = unit(np.cross((0, 1, 0), outward))
        height = np.cross(outward, lateral)
        recess = (0.00102 if species == "whites" else 0.00085) * outward
        orbits[side] = (node["mesh"], center, outward, lateral, height, recess)
    return orbits


def muzzle_field(points, species):
    # Keep the oral pouch, upper lip, and snout on one continuous displacement.
    if species == "whites":
        front = bump(points, (0, 0.045, 0.057), (0.020, 0.011, 0.013))
        crown = bump(points, (0, 0.051, 0.051), (0.022, 0.010, 0.010))
        return front[:, None] * (0, 0.00038, 0.00166) + crown[:, None] * (
            0, -0.00136, -0.00024
        )
    bridge = bump(points, (0, 0.053, 0.059), (0.019, 0.009, 0.016))
    return bridge[:, None] * (0, -0.00112, 0.00093)


def orbital_field(points, weight, joints, names, orbits, species):
    shifts = np.zeros_like(points)
    for side, (_, center, axis, lateral, height, recess) in orbits.items():
        local = points - center
        x, y, depth = (local @ np.stack((lateral, height, axis)).T).T
        distance = np.hypot(x, y)
        # The thin moving lid shares part of the globe's recess. The skin just
        # outside it rises into the orbit, giving the eye a rounded socket.
        mask = weight * (names[joints] == f"FX_lid.{side}")
        lid = mask.sum(axis=1)
        drift = np.exp(-((distance - 0.0054) / 0.0019) ** 2)
        drift *= smooth(-0.0048, 0.0010, depth)
        drift *= 1 - smooth(0.0029, 0.0064, depth)
        drift *= 1 - lid
        shifts += (
            (0.00096 if species == "whites" else 0.00093) * drift
        )[:, None] * axis
        shifts -= 0.55 * lid[:, None] * recess
        if species == "whites":
            # The raised upper fold rolls into the cheek behind the eye.
            mirror = np.array((np.sign(center[0]), 1, 1))
            back = bump(
                points,
                center + mirror * (0.0001, 0.0046, -0.010),
                (0.0064, 0.0054, 0.0115),
            ) * (1 - lid)
            shifts += back[:, None] * mirror * (0.00049, 0.00141, 0)
    return shifts


class SnoutSurface:
    """Find the exposed skin and its weights under a projected nostril."""

    def __init__(self, points, faces, hint, axis, width):
        self.hint = np.array(hint)
        self.axis = unit(axis)
        self.across = unit(np.cross((0, 1, 0), self.axis))
        self.height = np.cross(self.axis, self.across)
        local = points - self.hint
        x, y, depth = (local @ np.stack((self.across, self.height, self.axis)).T).T
        close = (np.abs(x) < width) & (np.abs(y) < width) & (np.abs(depth) < 0.014)
        self.faces = faces[close[faces].any(axis=1)]
        self.tri = np.column_stack((x, y, depth))[self.faces]
        self.u = self.tri[:, 1, :2] - self.tri[:, 0, :2]
        self.v = self.tri[:, 2, :2] - self.tri[:, 0, :2]
        self.determinant = self.u[:, 0] * self.v[:, 1] - self.u[:, 1] * self.v[:, 0]

    def hit(self, x, y):
        rel = (x, y) - self.tri[:, 0, :2]
        divisor = np.where(abs(self.determinant) < 1e-14, np.inf, self.determinant)
        a = (rel[:, 0] * self.v[:, 1] - rel[:, 1] * self.v[:, 0]) / divisor
        b = (self.u[:, 0] * rel[:, 1] - self.u[:, 1] * rel[:, 0]) / divisor
        valid = (a >= -1e-6) & (b >= -1e-6) & (a + b <= 1.000001)
        valid &= abs(self.determinant) >= 1e-14
        if not np.any(valid):
            raise ValueError(f"No skin under nostril sample at {x}, {y}")
        with_origin = 1 - a - b
        alpha = np.column_stack((with_origin, a, b))
        depth = (alpha * self.tri[:, :, 2]).sum(axis=1)
        idx = np.argmax(np.where(valid, depth, -np.inf))
        world = self.hint + x * self.across + y * self.height + depth[idx] * self.axis
        weights = np.maximum(alpha[idx], 0)
        return world, self.faces[idx], weights / weights.sum()


def nose_hints(species):
    for side, sign in (("L", 1), ("R", -1)):
        if species == "whites":
            point = (0.0098 * sign, 0.0462, 0.0558)
            radii = (0.00108, 0.00062)
            axis = (0.37 * sign, 0.48, 0.86)
        else:
            point = (0.0117 * sign, 0.0534, 0.0585)
            radii = (0.00098, 0.00053)
            axis = (0.25 * sign, 0.62, 0.79)
        yield side, point, axis, radii


def dimple_skin(points, shifts, faces, species):
    shaped = points + shifts
    for _, hint, axis, radii in nose_hints(species):
        surface = SnoutSurface(shaped, faces, hint, axis, 0.0049)
        center, _, _ = surface.hit(0, 0)
        local = shaped - center
        x, y, z = (local @ np.stack((surface.across, surface.height, surface.axis)).T).T
        distance = np.hypot(x / radii[0], y / radii[1])
        transition = 1 - smooth(0.0004, 0.0030, np.abs(z))
        pit = 1 - smooth(0.35, 1.5, distance)
        rim = np.exp(-((distance - 1.75) / 0.48) ** 2)
        shifts += (transition * (0.00025 * rim - 0.00076 * pit))[:, None] * surface.axis
    return shifts


def nostril(editor, surface, uv, joints, weights, radii, material, frame):
    _, face, alpha = surface.hit(0, 0)
    mesh = FootMesh(editor, alpha @ uv[face])

    def sample(x, y):
        p, verts, strength = surface.hit(x, y)
        skin = {}
        for row, proportion in zip(verts, strength, strict=True):
            for j, w in zip(joints[row], weights[row], strict=True):
                skin[j] = skin.get(j, 0.0) + proportion * w
        return mesh.point(p + surface.axis * 0.000085, skin)

    cap = sample(0, 0)
    rows = []
    for r in (0.38, 0.74, 1):
        rows.append([
            sample(r * radii[0] * np.cos(t), r * radii[1] * np.sin(t))
            for t in np.linspace(0, 2 * np.pi, 20, endpoint=False)
        ])
    for j in range(20):
        k = (j + 1) % 20
        mesh.triangles.append((cap, rows[0][j], rows[0][k]))
        for i in (0, 1):
            mesh.quad(rows[i][j], rows[i + 1][j], rows[i + 1][k], rows[i][k])
    mesh.positions = np.asarray(mesh.positions) - frame
    return mesh.primitive(material)


def fit_nostrils(editor, points, faces, attr, species, frame):
    model = editor.original
    uv, joints, weights = (
        model.accessor(attr[key]) for key in ("TEXCOORD_0", "JOINTS_0", "WEIGHTS_0")
    )
    doc = editor.doc
    root = doc["scenes"][doc.get("scene", 0)]["nodes"][0]
    if species == "bullfrog":
        material = len(doc["materials"])
        lining = copy.deepcopy(doc["materials"][BODIES[species]])
        lining["name"] = "Nasal recess"
        lining["pbrMetallicRoughness"]["baseColorFactor"] = [0.22, 0.20, 0.16, 1]
        doc["materials"].append(lining)
    else:
        material = 6

    for side, hint, axis, radii in nose_hints(species):
        surface = SnoutSurface(points, faces, hint, axis, 0.0049)
        patch = nostril(editor, surface, uv, joints, weights, radii, material, frame)
        name = f"Nostril {side}"
        if species == "whites":
            node = next(n for n in doc["nodes"] if n["name"] == f"Whites_V12_Nostril_{side}")
            doc["meshes"][node["mesh"]]["primitives"] = [patch]
        else:
            doc["nodes"][root]["children"].append(len(doc["nodes"]))
            doc["nodes"].append({"name": name, "mesh": len(doc["meshes"]), "skin": 0})
            doc["meshes"].append({"name": name, "primitives": [patch]})


def reshape(source, destination):
    species = source.stem
    editor = Editor(source)
    model = editor.original
    if model.doc["asset"]["extras"]["frog_anatomy_revision"] != 3:
        raise ValueError(f"{source} needs the revision 3 limb pass")
    transforms = model.transforms(None, 0)
    frame = skin_frame(model, transforms)
    names = np.array([node["name"] for node in model.doc["nodes"]])
    centers = dict(zip(names, transforms[:, :3, 3], strict=True))
    skin = model.doc["skins"][0]
    joint_names = names[skin["joints"]]
    orbits = orbit_landmarks(model, species, frame, centers)
    eyes = {orbit[0]: orbit[1:] for orbit in orbits.values()}
    nose_basis = None
    for mesh_index, mesh in enumerate(model.doc["meshes"]):
        name = mesh["name"]
        body = name == MODELS[species][0]
        attached = name.startswith(("Closed_Oral_Pouch", "Whites_V12_UpperLip"))
        if not body and not attached and mesh_index not in eyes:
            continue
        for part in mesh["primitives"]:
            a = part["attributes"]
            p, n, j, w = (
                model.accessor(a[key]) for key in ("POSITION", "NORMAL", "JOINTS_0", "WEIGHTS_0")
            )
            t = model.accessor(a["TANGENT"]) if "TANGENT" in a else None
            faces = model.accessor(part["indices"]).reshape(-1, 3)
            points = p + frame
            if mesh_index in eyes:
                center, axis, lateral, height, recess = eyes[mesh_index]
                local = points - center
                depth = local @ axis
                # Recess the rim of the globe behind the curved socket. Apply
                # the same taper across the two material surfaces so the iris
                # and rear globe stay registered along their shared edge.
                rim = 1 - smooth(0.0002, 0.0030, depth)
                transverse = (
                    (local @ lateral)[:, None] * lateral + (local @ height)[:, None] * height
                )
                delta = -(rim[:, None] * 0.25 * transverse) - recess
                q, n, t, _ = rounded_geometry(p, p + delta, faces, n, t)
            else:
                delta = muzzle_field(points, species)
                facial_skin = body and part["material"] == BODIES[species]
                if facial_skin:
                    delta += orbital_field(points, w, j, joint_names, orbits, species)
                    delta = dimple_skin(points, delta, faces, species)
                q, n, t, _ = rounded_geometry(p, p + delta, faces, n, t)
                if facial_skin:
                    nose_basis = q.astype("f4") + frame, faces, a
            editor.overwrite(a["POSITION"], q, bounds=True)
            editor.overwrite(a["NORMAL"], n)
            if t is not None:
                editor.overwrite(a["TANGENT"], t)
    if nose_basis is None:
        raise ValueError(f"Missing muzzle skin for {species}")
    fit_nostrils(editor, *nose_basis, species, frame)
    editor.doc["asset"]["extras"]["frog_anatomy_revision"] = 4
    editor.write(destination)
    print(f"{species}: fitted both eye sockets and nostrils", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("species", nargs="*", metavar="SPECIES")
    args = parser.parse_args()
    if args.source.resolve() == args.output.resolve():
        parser.error("Use separate source and output directories")
    unknown = set(args.species) - BODIES.keys()
    if unknown:
        parser.error("Unknown species: " + ", ".join(sorted(unknown)))
    args.output.mkdir(parents=True, exist_ok=True)
    for name in args.species or BODIES:
        filename = name + ".glb"
        reshape(args.source / filename, args.output / filename)


if __name__ == "__main__":
    main()
