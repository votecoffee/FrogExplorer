"""Refine hind-leg tucking and rear-pad touchdown in the tree frog jump clip."""

import argparse
from pathlib import Path

import numpy as np
from scipy.spatial.transform import Rotation

from refine_frog_contours import smooth
from refine_frog_landings import SPECIES, runtime_pose, sampled_track, solve_limb, store_track
from reshape_frogs import Editor, Rig


SIDES = ("L", "R")
UP = np.array((0.0, 1.0, 0.0))


def hind_leg(rig, species, side):
    white = species == "whites"
    ankle = "foot" if white else "tarsus"
    chain = [rig.nodes[f"DEF-{name}.{side}"] for name in ("thigh", "shin", ankle)]
    foot = rig.nodes[f"DEF-foot.{side}.001" if white else f"DEF-foot.{side}"]
    pad_names = (
        [f"DEF-r_{name}.002.{side}" for name in ("middle", "ring")] if white
        else [f"Digit_foot_{digit}.{side}_tip" for digit in (2, 3, 4)]
    )
    return chain, foot, [rig.nodes[name] for name in pad_names]


def rear_recovery(phase, species):
    if species == "whites":
        # Carry the pads through the rest of the tuck above the contact plane.
        # The larger rearward excursion keeps the knee open at front contact.
        sweep = smooth(0.580, 0.711, phase) * (1 - smooth(0.831, 0.938, phase))
        shift = sweep[:, None] * (0.00145, 0.0062, -0.0122)
        roll = 4.0 * sweep
        outward = np.zeros_like(phase)
        plant = smooth(0.880, 0.940, phase)
    else:
        # The longer tarsus uncurls ahead of rear-pad contact. As the heel
        # rises the toe fan rolls forward, then flattens during the descent.
        sweep = smooth(0.752, 0.851, phase) * (1 - smooth(0.883, 0.949, phase))
        shift = sweep[:, None] * (0.0, 0.00130, 0.0056)
        roll = 5.0 * smooth(0.746, 0.806, phase) * (1 - smooth(0.862, 0.935, phase))
        # Turn the knee out during the tightest part of the ankle fold.
        outward = 11.0 * smooth(0.760, 0.828, phase) * (1 - smooth(0.857, 0.931, phase))
        plant = smooth(0.899, 0.954, phase)
    return shift, np.deg2rad(roll), np.deg2rad(outward), plant


def update_hind_recovery(editor, rig, species):
    model = editor.original
    clip = next(a for a in editor.doc["animations"] if a["name"] == "Big_Jump")
    tracks = {(c["target"]["node"], c["target"]["path"]): c for c in clip["channels"]}
    duration = float(max(model.accessor(s["input"])[-1, 0] for s in clip["samplers"]))
    legs = [hind_leg(rig, species, side) for side in SIDES]
    edits = [(node, "rotation") for chain, _, _ in legs for node in chain]
    original_keys = [
        model.accessor(clip["samplers"][tracks[key]["sampler"]]["input"]).ravel() for key in edits
    ]
    samples = np.linspace(0.56, 1.0, round(duration * 120 * 0.44) + 1) * duration
    times = np.unique(np.concatenate([*original_keys, samples]).astype("<f4"))
    curves = {key: sampled_track(model, clip, tracks[key], times) for key in edits}
    spine_key = (rig.nodes.get("DEF-spine"), "translation")
    spine_height = (
        sampled_track(model, clip, tracks[spine_key], [0.0])[0, 1] if species == "whites" else None
    )
    standing = runtime_pose(model, rig, 1.0, spine_height)
    contacts = [standing[pads, :3, 3].mean(axis=0) for _, _, pads in legs]
    phase = times / duration
    shift, roll, outward, plant = rear_recovery(phase, species)
    for frame in np.flatnonzero((np.linalg.norm(shift, axis=1) > 0) | (roll > 0) | (plant > 0)):
        pose = runtime_pose(model, rig, phase[frame], spine_height)
        for (chain, foot, pads), contact in zip(legs, contacts, strict=True):
            ankle = pose[chain[-1], :3, 3]
            pad = pose[pads, :3, 3].mean(axis=0)
            travel = shift[frame] * (np.sign(contact[0]), 1.0, 1.0)
            flight = pad + travel
            landing = flight + plant[frame] * (contact - flight)

            across = np.cross(UP, pose[foot, :3, 3] - ankle)
            across /= np.linalg.norm(across)
            end = Rotation.from_rotvec(roll[frame] * across)
            target = landing - end.apply(pad - ankle)
            axis = target - pose[chain[0], :3, 3]
            axis /= np.linalg.norm(axis)
            bend = Rotation.from_rotvec(-np.sign(contact[0]) * outward[frame] * axis)
            angles = solve_limb(pose, rig, chain, target, end, bend)
            for node, angle in zip(chain, angles, strict=True):
                curves[node, "rotation"][frame] = angle

    time_key = editor.append(times[:, None], "SCALAR", bounds=True)
    for key in edits:
        store_track(editor, clip, tracks[key], time_key, curves[key])


def refine(source, destination):
    editor = Editor(source)
    extras = editor.doc["asset"]["extras"]
    if extras.get("frog_landing_revision") != 1 or extras.get("frog_hind_recovery_revision"):
        raise ValueError(f"{source} needs the preceding forefoot landing GLB")
    rig = Rig(editor.original, source.stem)
    update_hind_recovery(editor, rig, source.stem)
    extras["frog_hind_recovery_revision"] = 1
    editor.write(destination)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    for species in SPECIES:
        name = f"{species}.glb"
        refine(args.source / name, args.output / name)


if __name__ == "__main__":
    main()
