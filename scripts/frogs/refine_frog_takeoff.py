"""Plant the tree frogs' pads through crouch and release them into Big_Jump."""

import argparse
from pathlib import Path

import numpy as np
from scipy.spatial.transform import Rotation

from refine_frog_contours import smooth
from refine_frog_hind_recovery import SIDES, UP, hind_leg
from refine_frog_landings import (
    SPECIES, arm_nodes, descendants, pad_nodes, runtime_pose, sampled_track, solve_limb, store_track,
)
from reshape_frogs import Editor, Rig


PUSH = 0.20  # Last crouch pose sampled by frog.gd before the body launches.
REJOIN = 0.34


def solve_contact(pose, rig, chain, pads, goal, end=None):
    joint = pose[chain[-1], :3, 3]
    offset = pose[pads, :3, 3].mean(axis=0) - joint
    return solve_limb(pose, rig, chain, goal - (offset if end is None else end.apply(offset)), end)


def update_takeoff(editor, rig, species):
    model = editor.original
    clip = next(a for a in editor.doc["animations"] if a["name"] == "Big_Jump")
    tracks = {(c["target"]["node"], c["target"]["path"]): c for c in clip["channels"]}
    duration = float(max(model.accessor(s["input"])[-1, 0] for s in clip["samplers"]))
    white = species == "whites"
    trunk = rig.nodes["DEF-spine" if white else "DEF-spine.003"]
    subtree = descendants(rig, trunk)
    trunk_key = (trunk, "translation")
    legs = [hind_leg(rig, species, side) for side in SIDES]
    arms = [(arm_nodes(rig, side), pad_nodes(rig, species, side)) for side in SIDES]
    rear_tips = [
        [] if white else [rig.nodes[f"Digit_foot_{digit}.{side}_tip"] for digit in range(1, 6)]
        for side in SIDES
    ]
    chains = [chain for chain, _, _ in legs] + [chain for chain, _ in arms]
    edits = [trunk_key, *((node, "rotation") for chain in chains + rear_tips for node in chain)]
    original_keys = [
        model.accessor(clip["samplers"][tracks[key]["sampler"]]["input"]).ravel() for key in edits
    ]
    samples = np.linspace(0, REJOIN, round(duration * 120 * REJOIN) + 1)
    times = np.unique(np.concatenate([*original_keys, duration * samples, [duration * PUSH]]).astype("<f4"))
    curves = {key: sampled_track(model, clip, tracks[key], times) for key in edits}
    height = curves[trunk_key][0, 1] if white else None
    stand = runtime_pose(model, rig, 0.0, height)
    stand_rotation = Rotation.from_matrix(stand[:, :3, :3])
    rear_contact = [stand[pads, :3, 3].mean(axis=0) for _, _, pads in legs]
    front_contact = [stand[pads, :3, 3].mean(axis=0) for _, pads in arms]
    heel_axis = [np.cross(UP, stand[foot, :3, 3] - stand[chain[-1], :3, 3]) for chain, foot, _ in legs]
    heel_axis = [axis / np.linalg.norm(axis) for axis in heel_axis]

    phase = times / duration
    load = smooth(0.01, 0.07, phase) * (1 - smooth(0.12, 0.17, phase))
    push = smooth(0.132, 0.20, phase) * (1 - smooth(0.214, 0.311, phase))
    heel = np.deg2rad(7.0 if white else 8.0) * smooth(0.157, PUSH, phase)
    rear_pin = 1 - smooth(0.204, REJOIN, phase)
    front_pin = 1 - smooth(0.137, 0.195, phase)
    thrust = np.array((0.0, 0.006, 0.008) if white else (0.0, 0.010, 0.013))

    for frame in np.flatnonzero((phase > 0) & (phase < REJOIN)):
        pose = runtime_pose(model, rig, phase[frame], height)
        parent = rig.parents[trunk]
        basis = pose[parent, :3, :3]
        original_trunk = pose[trunk, :3, 3].copy()
        translation = curves[trunk_key][frame]
        move = np.array((0.0, -0.0013 * load[frame], 0.0))
        move += push[frame] * thrust
        translation += np.linalg.solve(basis, move)
        limited = translation.copy()
        if white:
            # Solve against the height cap used by the game's clip preparation.
            push_fraction = min(phase[frame] / PUSH, 1.0)
            cap = height + 0.004 - 0.009 * np.sin(np.pi * push_fraction) ** 2
            limited[1] = min(limited[1], cap)
        trunk_position = pose[parent, :3, 3] + basis @ limited
        pose[subtree, :3, 3] += trunk_position - original_trunk

        for (chain, pads), contact in zip(arms, front_contact, strict=True):
            pad = pose[pads, :3, 3].mean(axis=0)
            goal = pad + front_pin[frame] * (contact - pad)
            if front_pin[frame] > 0:
                for node, angle in zip(chain, solve_contact(pose, rig, chain, pads, goal), strict=True):
                    curves[node, "rotation"][frame] = angle

        rotation = Rotation.from_matrix(pose[:, :3, :3])
        for (chain, _, pads), contact, axis, tips in zip(
            legs, rear_contact, heel_axis, rear_tips, strict=True,
        ):
            ankle = rotation[chain[-1]]
            # Keep the toe patch still as the heel rises behind it.
            planted = Rotation.from_rotvec(heel[frame] * axis) * stand_rotation[chain[-1]]
            pin = rear_pin[frame]
            end = Rotation.from_rotvec(pin * (planted * ankle.inv()).as_rotvec())
            pad = pose[pads, :3, 3].mean(axis=0)
            goal = pad + pin * (contact - pad)
            for node, angle in zip(chain, solve_contact(pose, rig, chain, pads, goal, end), strict=True):
                curves[node, "rotation"][frame] = angle
            for tip in tips:
                # Keep the broad red-eye pad faces level while the tarsus rolls.
                parent_basis = end * rotation[rig.parents[tip]]
                carried = end * rotation[tip]
                flex = Rotation.from_rotvec(pin * (stand_rotation[tip] * carried.inv()).as_rotvec())
                curves[tip, "rotation"][frame] = (parent_basis.inv() * flex * carried).as_quat()

    time_key = editor.append(times[:, None], "SCALAR", bounds=True)
    for key in edits:
        store_track(editor, clip, tracks[key], time_key, curves[key])


def refine(source, destination):
    editor = Editor(source)
    extras = editor.doc["asset"]["extras"]
    if extras.get("frog_hind_recovery_revision") != 1 or extras.get("frog_takeoff_revision"):
        raise ValueError(f"{source} needs the preceding hind-leg recovery GLB")
    rig = Rig(editor.original, source.stem)
    update_takeoff(editor, rig, source.stem)
    extras["frog_takeoff_revision"] = 1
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
