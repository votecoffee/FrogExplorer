"""Fit the American toad and red-eyed tree frog snouts and orbital contours."""

import argparse
import copy
from pathlib import Path

import numpy as np

from frog_hind_feet import FootMesh, unit
from refine_frog_contours import MODELS, bump, skin_frame, smooth
from refine_frog_muzzles import SnoutSurface, nostril
from reshape_frogs import Editor, Rig, rounded_geometry


SPECIES = ("american_toad", "red_eye_original")
SIDES = ("L", "R")
TOAD_EYES = {"Sphere.004": "L", "Sphere.005": "R"}


def orbital_frames(centers, species):
    red = species == "red_eye_original"
    result = {}
    for side in SIDES:
        center = centers[f"FX_eye.{side}"]
        direction = (0.72, 0.10, 0.695) if red else (0.81, 0.40, 0.43)
        axis = unit(np.array(direction) * (np.sign(center[0]), 1, 1))
        right = unit(np.cross((0, 1, 0), axis))
        up = np.cross(axis, right)
        delta = -0.00102 * axis if red else 0.00059 * axis + (0.0, 0.00020, 0.0)
        result[side] = (center, axis, right, up, delta)
    return result


def rebind_eyes(editor, rest, nodes, orbits, species):
    """Move each eye and eyelid pivot together in the head's local frame."""
    model = editor.original
    lid_prefix = "Lid." if species == "red_eye_original" else "FX_lid."
    shifts = {
        nodes[prefix + side]: orbit[-1]
        for side, orbit in orbits.items()
        for prefix in ("FX_eye.", lid_prefix)
    }
    parents = {
        child: i for i, node in enumerate(model.doc["nodes"])
        for child in node.get("children", [])
    }
    local_moves = {}
    for index, delta in shifts.items():
        if model.doc["nodes"][index].get("children"):
            raise ValueError("Expected an eye or eyelid at the end of its bone chain")
        parent = parents[index]
        relative = delta - shifts.get(parent, 0)
        local_moves[index] = np.linalg.solve(rest[parent, :3, :3], relative)
        node = editor.doc["nodes"][index]
        node["translation"] = (node["translation"] + local_moves[index]).tolist()
    Rig.translate_animation(editor, local_moves)
    skin = model.doc["skins"][0]
    bind_idx = skin["inverseBindMatrices"]
    inverse = model.accessor(bind_idx).reshape(-1, 4, 4).transpose(0, 2, 1).copy()
    for slot, index in enumerate(skin["joints"]):
        if index not in shifts:
            continue
        moved = rest[index].copy()
        moved[:3, 3] += shifts[index]
        inverse[slot] = np.linalg.solve(moved, rest[index] @ inverse[slot])
    editor.overwrite(bind_idx, inverse.transpose(0, 2, 1).reshape(-1, 16))


def muzzle_profile(points, species):
    x, y, z = points.T
    if species == "red_eye_original":
        # Carry more width into the end of the snout and round the transition
        # from the flattened end into the dorsal and side profiles.
        front = smooth(0.056, 0.0765, z) * smooth(0.039, 0.049, y)
        tip = np.exp(-((x / 0.0125) ** 2))
        brow = bump(points, (0, 0.061, 0.055), (0.017, 0.011, 0.015))
        return np.column_stack((
            0.30 * x * front,
            0.00212 * brow - 0.00068 * front,
            (-0.00346 * tip + 0.00080 * (1 - tip)) * front,
        ))
    middle = -0.0015
    bridge = bump(points, (middle, 0.063, 0.054), (0.014, 0.0068, 0.010))
    lips = bump(points, (middle, 0.055, 0.054), (0.021, 0.0080, 0.010))
    return np.column_stack((
        0.116 * (x - middle) * lips,
        -0.00104 * bridge - 0.00031 * lips,
        (0.00084 * bridge - 0.00112 * lips),
    ))


def soft_orbit(points, orbit, species):
    center, axis, right, up, _ = orbit
    side, height, depth = ((points - center) @ np.stack((right, up, axis)).T).T
    radius = np.hypot(side, height)
    red = species == "red_eye_original"
    # Roll the head surface up to the globe without hardening the socket
    # edge. The existing cornea and moving lid still use their own joints.
    feature = np.exp(-((radius - (0.00865 if red else 0.0049)) / (0.0034 if red else 0.0025)) ** 2)
    feature *= smooth(-0.006, 0.001, depth) * (1 - smooth(0.0021, 0.0062, depth))
    upper = np.clip(height / (0.010 if red else 0.0055), 0, 1)
    relief = 0.00155 if red else 0.00092
    return feature[:, None] * (relief * axis + (0.00072 * upper)[:, None] * up)


def toad_nose_guides():
    for side, sign in (("L", 1), ("R", -1)):
        yield side, (-0.0015 + sign * 0.0079, 0.0654, 0.0551), (0.28 * sign, 0.53, 0.80)


def shape_toad_nose(points, delta, faces):
    radius = (0.00094, 0.00055)
    for _, hint, axis in toad_nose_guides():
        q = points + delta
        surface = SnoutSurface(q, faces, hint, axis, 0.0048)
        center, _, _ = surface.hit(0, 0)
        local = q - center
        x, y, depth = (local @ np.stack((surface.across, surface.height, surface.axis)).T).T
        profile = np.hypot(x / radius[0], y / radius[1])
        here = 1 - smooth(0.00045, 0.0033, np.abs(depth))
        pocket = 1 - smooth(0.35, 1.52, profile)
        rim = np.exp(-((profile - 1.73) / 0.47) ** 2)
        delta += (here * (0.00027 * rim - 0.00077 * pocket))[:, None] * surface.axis
    return delta


def add_toad_nostrils(editor, points, faces, attrs, frame, material):
    model = editor.original
    doc = editor.doc
    lining = copy.deepcopy(doc["materials"][material])
    lining["name"] = "American toad nasal recess"
    lining["pbrMetallicRoughness"]["baseColorFactor"] = [0.25, 0.22, 0.17, 1]
    material = len(doc["materials"])
    doc["materials"].append(lining)
    uv, joints, weights = (
        model.accessor(attrs[key]) for key in ("TEXCOORD_0", "JOINTS_0", "WEIGHTS_0")
    )
    root = doc["scenes"][doc.get("scene", 0)]["nodes"][0]
    for side, hint, direction in toad_nose_guides():
        guide = SnoutSurface(points, faces, hint, direction, 0.0048)
        patch = nostril(
            editor, guide, uv, joints, weights, (0.00081, 0.00047), material, frame
        )
        name = f"Toad nostril {side}"
        doc["nodes"][root]["children"].append(len(doc["nodes"]))
        doc["nodes"].append({"name": name, "mesh": len(doc["meshes"]), "skin": 0})
        doc["meshes"].append({"name": name, "primitives": [patch]})


def add_toad_lids(editor, nodes, rest, orbits, frame):
    """Fit the lid closed, then rotate it back onto the existing lid joint."""
    model = editor.original
    doc = editor.doc
    pose = model.transforms("Face_Wipe", 0.43)
    root = doc["scenes"][doc.get("scene", 0)]["nodes"][0]
    skin = doc["skins"][0]
    body = next(m for m in model.doc["meshes"] if m["name"] == MODELS["american_toad"][0])
    part = body["primitives"][0]
    skin_points = model.accessor(part["attributes"]["POSITION"]) + frame
    uv = model.accessor(part["attributes"]["TEXCOORD_0"])
    for name, side in TOAD_EYES.items():
        orbit, axis, right, up, move = orbits[side]
        eye_node = nodes[f"FX_eye.{side}"]
        lid_node = nodes[f"FX_lid.{side}"]
        eye = next(m for m in model.doc["meshes"] if m["name"] == name)
        a = eye["primitives"][0]["attributes"]
        q = model.accessor(a["POSITION"]) + frame
        center = (q.min(axis=0) + q.max(axis=0)) / 2
        radius = np.max(
            np.abs((q - center) @ np.stack((right, up, axis)).T), axis=0
        ) * 1.11 + 0.00023
        center = orbit + 1.11 * (center - orbit)
        neutral = rest[lid_node] @ np.linalg.solve(
            pose[lid_node], pose[eye_node] @ np.linalg.inv(rest[eye_node])
        )
        sample = orbit - up * 0.0038 + axis * 0.0015
        nearest = np.argmin(np.linalg.norm(skin_points - sample, axis=1))
        lid = FootMesh(editor, uv[nearest])
        slot = skin["joints"].index(lid_node)

        def point(offset):
            p = neutral[:3, :3] @ (center + offset) + neutral[:3, 3]
            return lid.point(p + move - frame, {slot: 1.0})

        apex = point(radius[2] * axis)
        bands = []
        count = 40
        angles = np.linspace(0, 2 * np.pi, count, endpoint=False)
        for row in range(1, 10):
            band = []
            for angle in angles:
                phi = row / 9 * (1.12 + 0.09 * np.cos(2 * angle))
                delta = (
                    radius[2] * np.cos(phi) * axis
                    + np.sin(phi) * (radius[0] * np.cos(angle) * right
                                     + radius[1] * np.sin(angle) * up)
                )
                band.append(point(delta))
            bands.append(band)
        for j in range(count):
            k = (j + 1) % count
            lid.triangles.append((apex, bands[0][j], bands[0][k]))
            for upper, lower in zip(bands[:-1], bands[1:], strict=True):
                lid.quad(upper[j], lower[j], lower[k], upper[k])
        label = f"Toad mobile eyelid {side}"
        doc["nodes"][root]["children"].append(len(doc["nodes"]))
        doc["nodes"].append({"name": label, "mesh": len(doc["meshes"]), "skin": 0})
        doc["meshes"].append({"name": label, "primitives": [lid.primitive(part["material"])]})


def eye_mesh_delta(points, name, species, orbits):
    if species == "american_toad":
        center, _, _, _, move = orbits[TOAD_EYES[name]]
        return move + 0.11 * (points - center)
    center, axis, _, _, move = orbits[name[-1]]
    if name.startswith("Green orbital socket "):
        depth = (points - center) @ axis
        # Seat the rear of the collar into the raised cheek. Keep its inner
        # edge registered with the newly seated cornea.
        tuck = 1 - smooth(-0.0052, 0.0017, depth)
        return (1 + 0.34 * tuck[:, None]) * move
    return np.broadcast_to(move, points.shape)


def refine_face(editor, model, species, frame, orbits):
    body_name = MODELS[species][0]
    red = species == "red_eye_original"
    joint_names = np.array([
        model.doc["nodes"][i]["name"] for i in model.doc["skins"][0]["joints"]
    ])
    nose_surface = None
    for mesh in model.doc["meshes"]:
        name = mesh["name"]
        body = name == body_name
        eye = name in TOAD_EYES if not red else name.startswith((
            "Red corneal surface ", "Mobile upper eyelid ", "Green orbital socket "
        ))
        mouth = name.startswith((
            "Articulated jaw and recessed oral floor", "Recessed curved palate",
            "Rounded_Oral_Cavity", "Mouth corner ",
        ))
        if not (body or eye or mouth):
            continue
        for part in mesh["primitives"]:
            a = part["attributes"]
            p, n = (model.accessor(a[key]) for key in ("POSITION", "NORMAL"))
            points = p + frame
            faces = model.accessor(part["indices"]).reshape(-1, 3)
            t = model.accessor(a["TANGENT"]) if "TANGENT" in a else None
            if eye:
                delta = eye_mesh_delta(points, name, species, orbits)
            else:
                delta = muzzle_profile(points, species)
            if body:
                joints = model.accessor(a["JOINTS_0"])
                weights = model.accessor(a["WEIGHTS_0"])
                for side, orbit in orbits.items():
                    relief = soft_orbit(points, orbit, species)
                    if not red:
                        lid = np.sum(weights * (joint_names[joints] == f"FX_lid.{side}"), axis=1)
                        center, _, _, _, move = orbit
                        relief = relief * (1 - lid[:, None]) + lid[:, None] * (
                            move + 0.11 * (points - center)
                        )
                    delta += relief
                if not red:
                    upper = np.sum(weights * (joint_names[joints] == "FX_gape_lift"), axis=1)
                    nasal_faces = faces[np.all(upper[faces] > 0.95, axis=1)]
                    delta = shape_toad_nose(points, delta, nasal_faces)
            updated, normal, tangent, _ = rounded_geometry(p, p + delta, faces, n, t)
            editor.overwrite(a["POSITION"], updated, bounds=True)
            editor.overwrite(a["NORMAL"], normal)
            if tangent is not None:
                editor.overwrite(a["TANGENT"], tangent)
            if body and not red:
                nose_surface = (updated.astype("f4") + frame, nasal_faces, a, frame, part["material"])
    if not red:
        if nose_surface is None:
            raise ValueError("Expected the American toad skin")
        add_toad_nostrils(editor, *nose_surface)


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    species = source.stem
    if model.doc["asset"]["extras"]["frog_anatomy_revision"] != 5:
        raise ValueError(f"{source} needs the revision 5 calling assets")
    rest = model.transforms(None, 0)
    frame = skin_frame(model, rest)
    nodes = {n["name"]: i for i, n in enumerate(model.doc["nodes"])}
    orbits = orbital_frames({name: rest[i, :3, 3] for name, i in nodes.items()}, species)
    rebind_eyes(editor, rest, nodes, orbits, species)
    refine_face(editor, model, species, frame, orbits)
    if species == "american_toad":
        add_toad_lids(editor, nodes, rest, orbits, frame)
    editor.doc["asset"]["extras"]["frog_anatomy_revision"] = 6
    editor.write(destination)
    print(f"{species}: reshaped the muzzle and seated the eye sockets", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("species", nargs="*", metavar="SPECIES")
    args = parser.parse_args()
    if args.source.resolve() == args.output.resolve():
        parser.error("Use separate source and output directories")
    unknown = set(args.species) - set(SPECIES)
    if unknown:
        parser.error("Unknown species: " + ", ".join(sorted(unknown)))
    args.output.mkdir(parents=True, exist_ok=True)
    for species in args.species or SPECIES:
        filename = species + ".glb"
        refine(args.source / filename, args.output / filename)


if __name__ == "__main__":
    main()
