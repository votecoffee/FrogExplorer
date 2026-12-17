"""Settle the tree frogs over their forefeet in the sampled jump clip."""

import argparse
from pathlib import Path

import numpy as np
from scipy.spatial.transform import Rotation, Slerp

from refine_frog_contours import smooth
from reshape_frogs import Editor, Rig


SPECIES = ("whites", "red_eye_original")
BRACE = 0.84


def descendants(rig, root):
    result = [root]
    for node in result:
        result.extend(i for i, parent in rig.parents.items() if parent == node)
    return result


def runtime_pose(model, rig, phase, spine_height):
    """Evaluate the same root and legacy spine offsets removed in frog.gd."""
    pose = model.transforms("Big_Jump", phase)
    root = rig.nodes["root"]
    pose = (rig.rest[root] @ np.linalg.inv(pose[root])) @ pose
    if spine_height is not None:
        trunk = rig.nodes["DEF-spine"]
        parent = pose[rig.parents[trunk]]
        local = np.linalg.solve(parent, pose[trunk])
        push = np.clip(phase / 0.20, 0.0, 1.0)
        cap = spine_height + 0.004 - 0.009 * np.sin(np.pi * push) ** 2
        extra = max(0.0, local[1, 3] - cap)
        pose[descendants(rig, trunk), :3, 3] -= extra * parent[:3, 1]
    return pose


def arm_nodes(rig, side):
    return [rig.nodes[f"DEF-{stem}.{side}"] for stem in ("upper_arm", "forearm", "hand")]


def pad_nodes(rig, species, side):
    if species == "whites":
        names = [f"DEF-f_{finger}.002.{side}" for finger in ("middle", "ring")]
    else:
        names = [f"Digit_hand_{finger}.{side}_tip" for finger in (2, 3)]
    return [rig.nodes[name] for name in names]


def arm_bend(shoulder, elbow, wrist, target, pole):
    """Keep both limb lengths while preserving the existing elbow bend side."""
    upper_length = np.linalg.norm(elbow - shoulder)
    lower_length = np.linalg.norm(wrist - elbow)
    reach = target - shoulder
    distance = np.linalg.norm(reach)
    axis = reach / distance
    span = np.clip(distance, abs(upper_length - lower_length) + 0.0004,
                   upper_length + lower_length - 0.0006)
    along = (span * span + upper_length * upper_length - lower_length * lower_length) / (2 * span)
    height = np.sqrt(max(0.0, upper_length * upper_length - along * along))
    bend = pole - (pole @ axis) * axis
    bend /= np.linalg.norm(bend)
    return shoulder + along * axis + height * bend, shoulder + axis * span


def align(initial, desired):
    return Rotation.align_vectors(np.asarray([desired]), np.asarray([initial]))[0]


def brace_arm(pose, rig, bones, contact, pads, reach, pin, peel):
    wrist = pose[bones[-1], :3, 3]
    pad = pose[pads, :3, 3].mean(axis=0)
    wrist_target = wrist + reach + pin * (contact - pad - reach) + (0.0, peel, 0.0)
    return solve_limb(pose, rig, bones, wrist_target)


def solve_limb(pose, rig, bones, target, end_rotation=None, bend_rotation=None):
    upper, forearm, hand = bones
    shoulder, elbow, wrist = pose[bones, :3, 3]
    original_axis = wrist - shoulder
    pole = (elbow - shoulder) - (elbow - shoulder) @ original_axis / (original_axis @ original_axis) * original_axis
    if bend_rotation is not None:
        pole = bend_rotation.apply(pole)
    bend, settled = arm_bend(shoulder, elbow, wrist, target, pole)

    lift = align(elbow - shoulder, bend - shoulder)
    flex = align(lift.apply(wrist - elbow), settled - bend)
    accumulated = flex * lift
    rotations = Rotation.from_matrix(pose[:, :3, :3])
    final_basis = rotations[hand] if end_rotation is None else end_rotation * rotations[hand]
    return (
        (rotations[rig.parents[upper]].inv() * lift * rotations[upper]).as_quat(),
        ((lift * rotations[rig.parents[forearm]]).inv() * accumulated * rotations[forearm]).as_quat(),
        ((accumulated * rotations[rig.parents[hand]]).inv() * final_basis).as_quat(),
    )


def sampled_track(model, clip, track, times):
    sampler = clip["samplers"][track["sampler"]]
    key = model.accessor(sampler["input"]).ravel()
    values = model.accessor(sampler["output"])
    if sampler.get("interpolation", "LINEAR") == "STEP":
        if not np.allclose(values, values[0]):
            raise ValueError("Expected stationary jump tracks when using step interpolation")
        return np.broadcast_to(values[0], (len(times), len(values[0]))).copy()
    if track["target"]["path"] == "rotation":
        return Slerp(key, Rotation.from_quat(values))(np.clip(times, key[0], key[-1])).as_quat()
    return np.column_stack([np.interp(times, key, v) for v in values.T])


def store_track(editor, clip, track, time_key, values):
    rotate = track["target"]["path"] == "rotation"
    if rotate:
        # Keep consecutive slerp keys in the same quaternion hemisphere.
        sign = np.sign(np.sum(values[1:] * values[:-1], axis=1))
        values[1:] *= np.cumprod(np.where(sign < 0, -1, 1))[:, None]
    track["sampler"] = len(clip["samplers"])
    clip["samplers"].append({
        "input": time_key, "output": editor.append(values, "VEC4" if rotate else "VEC3"),
        "interpolation": "LINEAR",
    })


def refine_landing(editor, rig, species):
    model = editor.original
    clip = next(a for a in editor.doc["animations"] if a["name"] == "Big_Jump")
    tracks = {(c["target"]["node"], c["target"]["path"]): c for c in clip["channels"]}
    duration = float(max(model.accessor(s["input"])[-1, 0] for s in clip["samplers"]))
    chest = rig.nodes["DEF-spine.003"]
    chest_chain = descendants(rig, chest)
    white = species == "whites"
    sides = ("L", "R")
    arms = [arm_nodes(rig, side) for side in sides]
    pads = [pad_nodes(rig, species, side) for side in sides]
    rear = [] if white else [rig.nodes[f"DEF-thigh.{side}"] for side in sides]

    translations = {(node, "translation") for node in (chest, *rear)}
    rotations = {(node, "rotation") for chain in arms for node in chain}
    edits = sorted(translations | rotations)
    original_keys = [
        model.accessor(clip["samplers"][tracks[key]["sampler"]]["input"]).ravel() for key in edits
    ]
    land_keys = np.linspace(0.66, 1.0, round(duration * 108 * 0.34) + 1) * duration
    times = np.unique(np.concatenate([*original_keys, land_keys, [duration * BRACE]]).astype("<f4"))
    time_key = editor.append(times[:, None], "SCALAR", bounds=True)
    curves = {key: sampled_track(model, clip, tracks[key], times) for key in edits}
    spine_key = (rig.nodes.get("DEF-spine"), "translation")
    spine_height = sampled_track(model, clip, tracks[spine_key], [0.0])[0, 1] if white else None
    base = runtime_pose(model, rig, BRACE, spine_height)

    # White's broader forequarters reach a little farther before they settle.
    # Raise the red-eye hold just enough to clear its outer pads during compression.
    reach = np.array(((0.0012, 0, 0.0065), (-0.0012, 0, 0.0065))) if white else np.array(
        ((0.0007, 0.00032, 0.0033), (-0.0007, 0.00032, 0.0033))
    )
    contacts = [base[pair, :3, 3].mean(axis=0) + step for pair, step in zip(pads, reach, strict=True)]
    phase = times / duration
    reach_weight = smooth(0.69, BRACE, phase) * (1 - smooth(0.912, 0.99, phase))
    pin_weight = smooth(0.812, 0.834, phase) * (1 - smooth(0.930, 0.976, phase))
    load = smooth(0.842, 0.892, phase) * (1 - smooth(0.894, 0.99, phase))
    chest_drop = np.array((0.0, -0.0043 if white else -0.0040, 0.0022))
    # Lift the red-eye pad fan as the hold releases, before it returns aft.
    peel = (0.0 if white else 0.00062) * smooth(0.920, 0.939, phase) * (
        1 - smooth(0.948, 0.984, phase)
    )

    for frame in np.flatnonzero((reach_weight > 0) | (load > 0) | (pin_weight > 0)):
        posed = runtime_pose(model, rig, phase[frame], spine_height)
        move = load[frame] * chest_drop
        parent = rig.parents[chest]
        curves[chest, "translation"][frame] += np.linalg.solve(posed[parent, :3, :3], move)
        for node in rear:
            # The red-eye's thighs share the thorax parent. Keep the original
            # hindfoot landing while the front of the trunk settles.
            curves[node, "translation"][frame] -= np.linalg.solve(
                posed[rig.parents[node], :3, :3], move
            )
        posed[chest_chain, :3, 3] += move
        for chain, pair, contact, step in zip(arms, pads, contacts, reach, strict=True):
            angles = brace_arm(
                posed, rig, chain, contact, pair, step * reach_weight[frame],
                pin_weight[frame], peel[frame],
            )
            for node, angle in zip(chain, angles, strict=True):
                curves[node, "rotation"][frame] = angle
    for key in edits:
        store_track(editor, clip, tracks[key], time_key, curves[key])


def refine(source, output):
    editor = Editor(source)
    extras = editor.doc["asset"]["extras"]
    if extras.get("frog_jaw_revision") != 1 or extras.get("frog_landing_revision"):
        raise ValueError(f"{source} needs the preceding feeding-mechanics GLB")
    rig = Rig(editor.original, source.stem)
    refine_landing(editor, rig, source.stem)
    extras["frog_landing_revision"] = 1
    editor.write(output)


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
