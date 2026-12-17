"""Fit distinct calling throats to the American toad and red-eyed tree frog."""

import argparse
from itertools import pairwise
from pathlib import Path

import numpy as np

from refine_frog_contours import skin_frame, smooth
from refine_frog_mouths import joint_influence, surface_data
from reshape_frogs import Editor, normalized, normals_for, rounded_geometry


SPECIES = ("american_toad", "red_eye_original")
TARGET = "Calling throat"


def round_sac():
    """Build the toad's full throat volume with its upper pole under the chin."""
    segments = 40
    levels = 20
    y = np.cos(np.linspace(0, np.pi, levels + 1))
    radii = np.sin(np.linspace(0, np.pi, levels + 1)) * (1 - 0.09 * y)
    angle = np.linspace(0, 2 * np.pi, segments, endpoint=False)
    unit = [(0.0, 1.0, 0.0)]
    for row in range(1, levels):
        unit.extend(
            zip(
                radii[row] * np.cos(angle),
                np.repeat(y[row], segments),
                radii[row] * np.sin(angle),
                strict=True,
            )
        )
    unit.append((0.0, -1.0, 0.0))
    unit = np.asarray(unit)
    rings = np.arange(1, len(unit) - 1).reshape(-1, segments)
    faces = []
    for a, b in zip(rings[0], np.roll(rings[0], -1), strict=True):
        faces.append((0, b, a))
    for upper, lower in pairwise(rings):
        for a, b, c, d in zip(
            upper, np.roll(upper, -1), lower, np.roll(lower, -1), strict=True
        ):
            faces.extend(((a, b, d), (a, d, c)))
    for a, b in zip(rings[-1], np.roll(rings[-1], -1), strict=True):
        faces.append((a, b, len(unit) - 1))
    faces = np.asarray(faces)
    # Require exterior winding on the closed volume.
    local = unit[faces]
    signed = np.sum(normals_for(unit, faces) * local[:, 0])
    if signed < 0:
        faces = faces[:, ::-1]
    return unit, faces


def surface_normals(points, faces):
    face = normals_for(points, faces)
    normals = np.zeros_like(points)
    for index in faces.T:
        np.add.at(normals, index, face)
    return normalized(normals)


def toad_sac(editor, mesh_index, frame):
    model = editor.original
    mesh = editor.doc["meshes"][mesh_index]
    unit, faces = round_sac()
    # At rest this volume is tucked between the throat skin and mouth floor.
    # During the trill its forward belly fills out and the roof stays buried
    # in the lower jaw. No compressed/singular transform is needed.
    base = unit * (0.0021, 0.0020, 0.0024) + (-0.0017, 0.0452, 0.0357)
    full = unit * (0.0225, 0.0189, 0.0204) + (-0.0017, 0.0414, 0.0483)
    full[:, 2] -= unit[:, 1] * 0.0055
    n0 = surface_normals(base, faces)
    n1 = surface_normals(full, faces)
    # Include a stable tangent frame even for the existing untextured sac.
    # Godot uses the tangent stream when importing a normal morph.
    circumferential = np.column_stack((-unit[:, 2], np.zeros(len(unit)), unit[:, 0]))
    circumferential[[0, -1]] = (1, 0, 0)

    def tangent(normal):
        return normalized(
            circumferential
            - (circumferential * normal).sum(axis=1)[:, None] * normal
        )

    t0, t1 = tangent(n0), tangent(n1)
    uv = unit[:, (0, 2)] * 0.45 + 0.5
    base -= frame
    full -= frame

    parents = model.doc["skins"][0]["joints"]
    jaw = next(i for i, n in enumerate(model.doc["nodes"]) if n["name"] == "FX_jaw")
    joints = np.tile((parents.index(jaw), 0, 0, 0), (len(base), 1))
    weights = np.tile((1, 0, 0, 0), (len(base), 1))
    mesh["primitives"] = [{
        "attributes": {
            "POSITION": editor.append(base, "VEC3", target=34962, bounds=True),
            "NORMAL": editor.append(n0, "VEC3", target=34962),
            "TEXCOORD_0": editor.append(uv, "VEC2", target=34962),
            "TANGENT": editor.append(
                np.column_stack((t0, np.ones(len(base)))), "VEC4", target=34962
            ),
            "JOINTS_0": editor.append(joints, "VEC4", dtype="<u2", target=34962),
            "WEIGHTS_0": editor.append(weights, "VEC4", target=34962),
        },
        "indices": editor.append(faces.ravel(), "SCALAR", dtype="<u2", target=34963),
        "material": model.doc["meshes"][mesh_index]["primitives"][0]["material"],
        "targets": [make_target(editor, full - base, n1 - n0, t1 - t0)],
    }]


def make_target(editor, positions, normals, tangents=None):
    target = {
        "POSITION": editor.append(positions, "VEC3", bounds=True),
        "NORMAL": editor.append(normals, "VEC3"),
    }
    if tangents is not None:
        target["TANGENT"] = editor.append(tangents, "VEC3")
    return target


def red_eye_sac(editor, mesh_index, frame):
    model = editor.original
    (part,) = editor.doc["meshes"][mesh_index]["primitives"]
    p, n, t, f = surface_data(model, part)
    x, _, z = (p + frame).T
    # Leave the jaw-supported perimeter in place. Extend the middle of the
    # lower cup into a rounded pouch rather than lengthening the whole sac.
    belly = smooth(0.12, 0.95, joint_influence(model, part, "Throat"))
    from_center = np.hypot(x / 0.022, (z - 0.0475) / 0.022)
    volume = belly * (1 - smooth(0.10, 1.0, from_center))
    delta = np.column_stack((0.087 * x * volume, -0.00205 * volume, 0.00092 * volume))
    full, normals, tangents, _ = rounded_geometry(p, p + delta, f, n, t)
    part["targets"] = [make_target(editor, full - p, normals - n, tangents[:, :3] - t[:, :3])]


def toad_curve(clip, time, scale):
    if clip == "Croak":
        # The bundled sound is a two-second trill. Inflate once and hold
        # the sac, with a slight flutter until the recording tails off.
        t = time / time[-1]
        held = smooth(0.008, 0.083, t) * (1 - smooth(0.928, 1.0, t))
        ripple = 0.972 + 0.021 * np.cos(time * 2 * np.pi * 6.0)
        return held * ripple
    if clip in ("Puff_Up", "Victory_Ribbit"):
        return smooth(0.12, 9.0, scale)
    return np.zeros_like(time)


def red_eye_curve(clip, time, scale):
    if clip == "Croak":
        # The red-eye call has two short notes when the runtime plays its
        # existing sound at 1.3x pitch. Keep the throat relaxed after them.
        first = smooth(0.0, 0.052, time) * (1 - smooth(0.112, 0.167, time))
        second = smooth(0.191, 0.25, time) * (1 - smooth(0.346, 0.438, time))
        return np.maximum(first, second)
    if clip in ("Puff_Up", "Victory_Ribbit"):
        return smooth(1.065, 1.98, scale)
    return np.zeros_like(time)


def animate(editor, mesh_node, driver, species):
    model = editor.original
    bone = next(i for i, n in enumerate(model.doc["nodes"]) if n["name"] == driver)
    axis = 1 if species == "american_toad" else 2
    curve = toad_curve if species == "american_toad" else red_eye_curve
    outputs = {}
    for action in editor.doc["animations"]:
        target = {"node": bone, "path": "scale"}
        channel = next(c for c in action["channels"] if c["target"] == target)
        sampler = action["samplers"][channel["sampler"]]
        time = model.accessor(sampler["input"])[:, 0]
        scale = model.accessor(sampler["output"])[:, axis]
        clip = action["name"]
        values = np.asarray(curve(clip, time, scale), dtype="<f4")
        if species == "red_eye_original" and clip == "Croak":
            # Keep the medial pouch compact while the new rounded cup moves.
            # The original scale track is still used for feeding and gestures.
            contraction = 1 + values[:, None] * (0.11, 0.07, 0.52)
            channel["sampler"] = len(action["samplers"])
            action["samplers"].append(sampler | {
                "output": editor.append(contraction, "VEC3")
            })
        key = values.tobytes()
        if key not in outputs:
            outputs[key] = editor.append(values, "SCALAR")
        index = len(action["samplers"])
        action["samplers"].append({
            "input": sampler["input"], "output": outputs[key], "interpolation": "LINEAR"
        })
        action["channels"].append({
            "sampler": index, "target": {"node": mesh_node, "path": "weights"}
        })


def refine(source, destination):
    species = source.stem
    editor = Editor(source)
    model = editor.original
    if model.doc["asset"]["extras"]["frog_anatomy_revision"] != 4:
        raise ValueError(f"{source} needs the revision 4 hind-foot pass")
    frame = skin_frame(model, model.transforms(None, 0))
    name, driver = (
        ("VocalSac", "FX_vocal_sac")
        if species == "american_toad"
        else ("Gular breathing sac", "Throat")
    )
    mesh_index = next(i for i, m in enumerate(model.doc["meshes"]) if m["name"] == name)
    node = next(i for i, n in enumerate(model.doc["nodes"]) if n.get("mesh") == mesh_index)
    if species == "american_toad":
        toad_sac(editor, mesh_index, frame)
    else:
        red_eye_sac(editor, mesh_index, frame)
    mesh = editor.doc["meshes"][mesh_index]
    mesh["weights"] = [0]
    mesh.setdefault("extras", {})["targetNames"] = [TARGET]
    animate(editor, node, driver, species)
    editor.doc["asset"]["extras"]["frog_anatomy_revision"] = 5
    editor.write(destination)
    print(f"{species}: fitted and animated the calling throat", flush=True)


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
