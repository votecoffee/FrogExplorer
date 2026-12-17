"""Refine red-eyed tree frog interdigital membranes and American toad heels."""

import argparse
from itertools import pairwise
from pathlib import Path

import numpy as np

from frog_hind_feet import FootMesh, combine, unit
from refine_frog_contours import skin_frame, smooth
from reshape_frogs import Editor, rounded_geometry


SPECIES = ("red_eye_original", "american_toad")
SIDES = ("L", "R")

# The shorter marginal digits carry a shallower web. The scalloped inner
# margin and the bare pads are visible on the outstretched foot.
WEB_REACH = ((0.70, 0.62), (0.66, 0.69), (0.69, 0.69), (0.68, 0.72))


def part_for(model, name):
    mesh = next(m for m in model.doc["meshes"] if m["name"] == name)
    (part,) = mesh["primitives"]
    return part


def joint_centers(model, matrices):
    return {
        node["name"]: matrix[:3, 3]
        for node, matrix in zip(model.doc["nodes"], matrices, strict=True)
    }


class ToeRail:
    """Sample shaft centers and skin weights from the original digit mesh."""

    def __init__(self, model, center, frame, index, side):
        part = part_for(model, f"foot digit {index} {side}")
        a = part["attributes"]
        self.points = model.accessor(a["POSITION"]) + frame
        name = f"Digit_foot_{index}.{side}"
        root = center[name]
        pad = part_for(model, f"foot adhesive disc {index} {side}")
        tip = model.accessor(pad["attributes"]["POSITION"]).mean(axis=0) + frame
        direction = tip - root
        direction[1] = 0
        self.parameters = (self.points - root) @ direction / (direction @ direction)

        # Only the three joints already weighting this shaft are interpolated
        # onto the web. The seam stays within the toe even as the toe bends.
        joints = model.accessor(a["JOINTS_0"])
        weights = model.accessor(a["WEIGHTS_0"])
        self.joints = np.unique(joints[weights > 0])
        self.weights = np.column_stack(
            [np.sum(weights * (joints == j), axis=1) for j in self.joints]
        )
        faces = model.accessor(part["indices"]).reshape(-1, 3)
        edges = faces[:, ((0, 1), (1, 2), (2, 0))].reshape(-1, 2)
        edges.sort(axis=1)
        self.edges = np.unique(edges, axis=0)

    def sample(self, distance):
        prim, sec = self.edges.T
        a, b = self.parameters[self.edges].T
        cross = (a > distance) != (b > distance)
        start, end = prim[cross], sec[cross]
        if len(start) < 8:
            raise ValueError(f"No usable cross-section for toe at {distance:.3f}")
        along = ((distance - a[cross]) / (b[cross] - a[cross]))[:, None]
        points = self.points[start] + along * (self.points[end] - self.points[start])
        center = (points.min(axis=0) + points.max(axis=0)) / 2
        weights = self.weights[start] + along * (self.weights[end] - self.weights[start])
        return center, dict(zip(self.joints, weights.mean(axis=0), strict=True))


def web_panel(mesh, left, right, reach, side):
    """Build one thin, closed membrane between digit shafts."""
    rows, columns = 13, 11
    grids = np.empty((2, rows, columns), dtype=int)
    for x, v in enumerate(np.linspace(0, 1, columns)):
        curve = np.sin(np.pi * v)
        for y, u in enumerate(np.linspace(0, 1, rows)):
            extent = np.array(reach) - 0.17 * curve
            distance = 0.028 + (extent - 0.028) * u
            a, aw = left.sample(distance[0])
            b, bw = right.sample(distance[1])
            point = (1 - v) * a + v * b
            # Give the free edge a slight hollow without pulling its roots
            # out of the neighboring digits in the climbing clips.
            point[1] -= 0.00039 * curve * u
            weight = combine(aw, bw, v)
            half = 0.00018 * (1 - 0.52 * u)
            for layer, thickness in enumerate((half, -half)):
                grids[layer, y, x] = mesh.point(point + (0, thickness, 0), weight)
    for layer, grid in enumerate(grids):
        reverse = (layer == 1) != (side == "L")
        for y in range(rows - 1):
            for x in range(columns - 1):
                mesh.quad(
                    grid[y, x], grid[y + 1, x], grid[y + 1, x + 1], grid[y, x + 1],
                    reverse=reverse,
                )
    top, bottom = grids
    # Walk the four outside edges opposite to the top surface winding.
    for line in (np.s_[:, 0], np.s_[-1, :], np.s_[::-1, -1], np.s_[0, ::-1]):
        t, b = top[line], bottom[line]
        for (a, c), (d, e) in zip(pairwise(t), pairwise(b), strict=True):
            mesh.quad(a, d, e, c, reverse=side == "L")


def replace_red_eye_webs(editor, centers, frame):
    model = editor.original
    for side in SIDES:
        name = f"Scalloped foot webbing {side}"
        part = part_for(model, name)
        uv = model.accessor(part["attributes"]["TEXCOORD_0"])
        membrane = FootMesh(editor, np.median(uv, axis=0))
        rails = [ToeRail(model, centers, frame, i, side) for i in range(1, 6)]
        for (left, right), reach in zip(pairwise(rails), WEB_REACH, strict=True):
            web_panel(membrane, left, right, reach, side)
        membrane.positions = np.asarray(membrane.positions) - frame
        mesh = next(m for m in editor.doc["meshes"] if m["name"] == name)
        mesh["primitives"] = [membrane.primitive(part["material"])]


def toad_heel_offsets(points, normals, weights, joints, names, center):
    offsets = np.zeros_like(points)
    for side in SIDES:
        heel = center[f"DEF-r_toe.{side}"]
        toes = (
            center[f"DEF-r_palm.002.{side}"] + center[f"DEF-r_palm.003.{side}"]
        ) / 2
        forward = unit(toes - heel)
        across = unit(np.cross((0, 1, 0), forward))
        across *= np.sign(across[0] * heel[0])
        up = unit(np.cross(forward, across))
        up *= np.sign(up[1])
        cross, depth, along = ((points - heel) @ np.stack((across, up, forward)).T).T
        foot_names = tuple(
            f"DEF-{bone}.{side}" for bone in ("foot", "r_toe", "r_palm.001")
        )
        foot_joints = np.flatnonzero([name.startswith(foot_names) for name in names])
        support = np.sum(weights * np.isin(joints, foot_joints), axis=1)
        sole = (
            smooth(0.27, 0.85, normals @ -up)
            * smooth(0.35, 0.80, support)
            * (1 - smooth(-0.0034, -0.0011, depth))
            * smooth(-0.012, -0.0085, depth)
        )
        # The longer inner metatarsal tubercle and the smaller outer one are
        # sculpted in the existing continuous skin, proximal to the digits.
        for x, z, width, length, height in (
            (-0.0033, -0.0019, 0.00315, 0.0040, 0.00315),
            (0.0021, -0.0040, 0.0024, 0.0032, 0.00175),
        ):
            longitudinal = (along - z) / length
            lateral = (cross - x) / width - 0.18 * longitudinal
            radial = np.hypot(lateral, longitudinal)
            shape = (1 - smooth(0.10, 1.0, radial)) * sole
            offsets -= shape[:, None] * height * up
    return offsets


def sculpt_toad_heels(editor, centers, frame):
    model = editor.original
    part = part_for(model, "Q11761-1all-3.001")
    a = part["attributes"]
    p, n, t, j, w = (
        model.accessor(a[name])
        for name in ("POSITION", "NORMAL", "TANGENT", "JOINTS_0", "WEIGHTS_0")
    )
    names = [model.doc["nodes"][i]["name"] for i in model.doc["skins"][0]["joints"]]
    offsets = toad_heel_offsets(p + frame, n, w, j, names, centers)
    faces = model.accessor(part["indices"]).reshape(-1, 3)
    positions, normals, tangents, _ = rounded_geometry(p, p + offsets, faces, n, t)
    editor.overwrite(a["POSITION"], positions, bounds=True)
    editor.overwrite(a["NORMAL"], normals)
    editor.overwrite(a["TANGENT"], tangents)
    return np.count_nonzero(np.linalg.norm(positions - p, axis=1) > 0.0001)


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    extras = editor.doc["asset"]["extras"]
    if extras.get("frog_anatomy_revision") != 3:
        raise ValueError(f"{source} needs the revision 3 limb pass")
    matrices = model.transforms(None, 0)
    frame = skin_frame(model, matrices)
    centers = joint_centers(model, matrices)
    if source.stem == "red_eye_original":
        replace_red_eye_webs(editor, centers, frame)
        print("Red-eyed tree frog: replaced four membranes on each hind foot", flush=True)
    else:
        count = sculpt_toad_heels(editor, centers, frame)
        print(f"American toad: {count:,} heel vertices reshaped", flush=True)
    extras["frog_anatomy_revision"] = 4
    editor.write(destination)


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
