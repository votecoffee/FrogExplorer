"""Sculpt the tree frogs' wrists, palms, and finger-joint cushions."""

import argparse
from pathlib import Path
import re

import numpy as np
from scipy.spatial.transform import Rotation

from frog_hind_feet import unit
from refine_frog_contours import FINGERS, MODELS, skin_frame, smooth
from refine_frog_grip import digit_axes, red_eye_digits, update_rotation, white_digits
from refine_frog_limbs import BODY, skin_vectors, window, welded_graph
from reshape_frogs import Editor, Rig, rounded_geometry


SPECIES = ("whites", "red_eye_original")
RED_DIGIT = re.compile(r"hand digit ([1-4]) ([LR])")
UP = np.array((0., 1., 0.))


def hand_axes(wrist, knuckle):
    forward = unit(knuckle - wrist)
    across = unit(np.cross(UP, forward))
    normal = np.cross(forward, across)
    return across, normal, forward


def palm_roll(points, wrist, knuckle, width, lift):
    across, normal, forward = hand_axes(wrist, knuckle)
    offset = points - wrist
    spread = offset @ across
    height = offset @ normal
    reach = offset @ forward / np.linalg.norm(knuckle - wrist)
    # Flatten and broaden the metacarpal fan after the wrist has tapered.
    fan = smooth(0.02, 0.46, reach) * (1 - smooth(0.57, 1.06, reach))
    fan *= 1 - smooth(0.0028, width, np.abs(spread))
    fan *= 1 - smooth(0.0018, 0.0049, np.abs(height))
    return (
        (0.20 * spread * fan)[:, None] * across
        + (lift * fan * smooth(-0.0010, 0.0013, height))[:, None] * normal
    )


def cushion(points, joint, direction, normals, radii, depth):
    across, normal, forward = hand_axes(joint, joint + direction)
    coordinates = (points - joint) @ np.stack((across, normal, forward)).T
    # Subarticular tissue lies below the turning point of the digit.
    profile = window(coordinates, (0., -0.00060, 0.), np.array(radii))
    profile *= smooth(0.05, 0.78, -(normals @ normal))
    return -depth * profile


def white_hand(points, normals, dense, names, centers):
    offset = np.zeros_like(points)
    underside = np.zeros(len(points))
    for side in ("L", "R"):
        wrist = centers[f"DEF-hand.{side}"]
        palm_roots = np.array([
            centers[f"DEF-f_palm.{i:03}.{side}"] for i in range(1, 5)
        ])
        center = palm_roots.mean(axis=0)
        indices = [
            i for i, name in enumerate(names)
            if f".{side}" in name and name.startswith(("DEF-hand", "DEF-f_palm"))
        ]
        palm = dense[:, indices].sum(axis=1)
        offset += palm_roll(points, wrist, center, 0.0095, 0.00095) * palm[:, None]

        medial = 0.42 * wrist + 0.58 * palm_roots[0] + 0.20 * (palm_roots[0] - center)
        underside += palm * cushion(
            points, medial, palm_roots[0] - wrist, normals,
            (0.0030, 0.0020, 0.0048), 0.00086,
        )
        for j, digit in enumerate(FINGERS):
            names_for_ray = [f"DEF-f_{digit}.{i:03}.{side}" for i in (1, 2)]
            indices = [names.index(n) for n in names_for_ray]
            first, tip = (centers[n] for n in names_for_ray)
            influence = smooth(0.22, 0.88, dense[:, indices].sum(axis=1))
            underside += influence * cushion(
                points, first, tip - palm_roots[j], normals,
                (0.00155, 0.00175, 0.00205), 0.00062 if j in (1, 2) else 0.00050,
            )
    offset[:, 1] += underside
    return 0.87 * offset


def red_hand(points, normals, name, centers, uv):
    kind, side = name.rsplit(" ", 1)
    wrist = centers[f"DEF-hand.{side}"]
    roots = np.array([centers[f"Digit_hand_{i}.{side}"] for i in range(1, 5)])
    center = roots.mean(axis=0)
    across, normal, _ = hand_axes(wrist, center)
    wrist_region = window(points, wrist, np.array((0.0058, 0.0050, 0.0090)))
    wrist_spread = (points - wrist) @ across
    dorsal = smooth(-0.0011, 0.0014, (points - wrist) @ normal)
    bridge = (
        (0.20 * wrist_spread)[:, None] * across + (0.00038 * dorsal)[:, None] * normal
    ) * wrist_region[:, None]
    if kind == "Orange arm palm":
        offset = palm_roll(points, wrist, center, 0.0072, 0.00068) + bridge
        medial = 0.47 * wrist + 0.53 * roots[0]
        offset[:, 1] += cushion(
            points, medial, roots[0] - wrist, normals,
            (0.00195, 0.00240, 0.00330), 0.00043,
        )
    elif kind == "Continuous arm":
        # Carry a little of the metacarpal volume over the end of the wrist.
        offset = 0.65 * palm_roll(points, wrist, center, 0.0072, 0.00068) + bridge
    else:
        digit = int(RED_DIGIT.fullmatch(name)[1])
        length = uv[:, 0]
        near = 1 - smooth(0.01, 0.185, np.abs(length - 0.19))
        joint = 1 - smooth(0.01, 0.175, np.abs(length - 0.48))
        depth = (0.00026 if digit in (1, 2) else 0.00040) * joint + 0.00021 * near
        underside = smooth(0.10, 0.78, -normals[:, 1])
        offset = np.column_stack((np.zeros_like(depth), -depth * underside, np.zeros_like(depth)))
    return offset


def change_part(editor, rig, mesh, part, species, frame, names):
    model = editor.original
    attrs = part["attributes"]
    points = model.accessor(attrs["POSITION"])
    normals = model.accessor(attrs["NORMAL"])
    faces = model.accessor(part["indices"]).reshape(-1, 3)
    bind = points + frame
    if species == "whites":
        _, _, dense = skin_vectors(names, attrs, model)
        offset = white_hand(bind, normals, dense, names, rig.centers)
    else:
        uv = model.accessor(attrs["TEXCOORD_0"])
        offset = red_hand(bind, normals, mesh["name"], rig.centers, uv)
    # Keep fleshy relief above the existing pad contact plane in the bind pose.
    floor = 0.00075 if species == "whites" else 0.00019
    offset[:, 1] = np.maximum(offset[:, 1], np.minimum(0., floor - bind[:, 1]))
    tangents = model.accessor(attrs["TANGENT"]) if "TANGENT" in attrs else None
    graph = welded_graph(points, faces)
    moved, normal, tangent, _ = rounded_geometry(
        points, points + offset, faces, normals, tangents, weld=graph[2]
    )
    editor.overwrite(attrs["POSITION"], moved, bounds=True)
    editor.overwrite(attrs["NORMAL"], normal)
    if tangents is not None:
        editor.overwrite(attrs["TANGENT"], tangent)


def brace_fingers(editor, rig, species):
    model = editor.original
    clip = next(clip for clip in editor.doc["animations"] if clip["name"] == "Big_Jump")
    tracks = {
        c["target"]["node"]: c
        for c in clip["channels"] if c["target"]["path"] == "rotation"
    }
    duration = max(model.accessor(s["input"])[-1, 0] for s in clip["samplers"])
    times = np.linspace(0, duration, round(duration * 60) + 1, dtype="<f4")
    time_key = editor.append(times[:, None], "SCALAR", bounds=True)
    phase = times / duration
    # The flight pose passes the apex at .48 and braces up to .84.
    # Let the hand open on descent and settle back during recovery.
    reach = smooth(0.52, 0.82, phase) * (1 - smooth(0.86, 1., phase))
    if species == "whites":
        digits = (d for d in white_digits() if d.joints[0].startswith("DEF-f_palm"))
        amount = 7.2
    else:
        digits = (d for d in red_eye_digits() if d.joints[0].startswith("Digit_hand"))
        amount = 5.5
    for digit in digits:
        chain = [rig.nodes[name] for name in digit.joints]
        _, spread = digit_axes(rig.rest, chain)
        sign = np.sign(rig.rest[chain[0], 0, 3])
        arc = np.deg2rad(reach * amount * digit.across * sign)
        change = Rotation.from_rotvec(arc[:, None] * spread[0])
        update_rotation(editor, clip, tracks[chain[0]], time_key, times, change)


def refine(source, output):
    editor = Editor(source)
    model = editor.original
    species = source.stem
    extras = editor.doc["asset"]["extras"]
    if not extras.get("frog_heel_revision") or extras.get("frog_forefoot_revision"):
        raise ValueError(f"{source} needs the preceding heel-profile GLB")
    rig = Rig(model, species)
    frame = skin_frame(model, rig.rest)
    names = [rig.names[i] for i in model.doc["skins"][0]["joints"]]
    for mesh in model.doc["meshes"]:
        for part in mesh["primitives"]:
            name = mesh["name"]
            white = (
                species == "whites" and name == MODELS[species][0]
                and part["material"] == BODY[species]
            )
            red = species == "red_eye_original" and (
                name.startswith(("Orange arm palm ", "Continuous arm ")) or RED_DIGIT.fullmatch(name)
            )
            if white or red:
                change_part(editor, rig, mesh, part, species, frame, names)
    brace_fingers(editor, rig, species)
    extras["frog_forefoot_revision"] = 1
    editor.write(output)
    print(species, flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    if args.source.resolve() == args.output.resolve():
        parser.error("Use separate source and output directories")
    args.output.mkdir(parents=True, exist_ok=True)
    for species in SPECIES:
        filename = species + ".glb"
        refine(args.source / filename, args.output / filename)


if __name__ == "__main__":
    main()
