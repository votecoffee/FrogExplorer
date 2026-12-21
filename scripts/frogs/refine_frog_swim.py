"""Articulate the rear pads through the tree frogs' existing Swim clips."""

import argparse
from pathlib import Path

import numpy as np
from scipy.spatial.transform import Rotation

from frog_hind_feet import unit
from refine_frog_contours import smooth
from refine_frog_grip import DIGITS, digit_axes
from refine_frog_hind_recovery import SIDES, UP, hind_leg
from refine_frog_landings import SPECIES, sampled_track, store_track
from reshape_frogs import Editor, Rig


def rear_digits(rig, species, side):
    if species == "whites":
        chains = [
            (f"DEF-r_palm.{i:03}.{side}", f"DEF-r_{stem}.001.{side}", f"DEF-r_{stem}.002.{side}")
            for i, stem in enumerate(DIGITS, 1)
        ]
        chains.append((f"Medial_hind_toe.{side}", f"Medial_hind_toe_tip.{side}"))
    else:
        chains = [
            (f"Digit_foot_{i}.{side}", f"Digit_foot_{i}.{side}_tip") for i in range(1, 6)
        ]
    return [[rig.nodes[name] for name in chain] for chain in chains]


def toe_turns(rest, foot, chains, spread, fold, white):
    # Spread each ray about the center of its own fan. The medial White's toe
    # is shorter and follows the same fan with less rotation.
    rays = rest[[chain[-1] for chain in chains], :3, 3] - rest[foot, :3, 3]
    rays[:, 1] = 0.0
    heading = unit(rays.mean(axis=0))
    fan_angles = np.arctan2(np.cross(heading, rays) @ UP, rays @ heading)
    for chain, ray_angle in zip(chains, fan_angles, strict=True):
        bend_axes, spread_axes = digit_axes(rest, chain)
        strength = 0.65 if white and len(chain) == 2 else 1.0
        yaw = np.clip(strength * spread * ray_angle, -0.21, 0.21)
        yield chain[0], Rotation.from_rotvec(yaw[:, None] * spread_axes[0])
        for node, axis in zip(chain[1:], bend_axes[1:], strict=True):
            curl = np.deg2rad(9.0 if white else 6.0) * fold
            yield node, Rotation.from_rotvec(curl[:, None] * axis)


def swim_pose(model, rig, phase):
    pose = model.transforms("Swim", phase)
    root = rig.nodes["root"]
    return (rig.rest[root] @ np.linalg.inv(pose[root])) @ pose


def feather_axis(pose, foot, tips):
    tip_points = pose[tips, :3, 3]
    forward = tip_points.mean(axis=0) - pose[foot, :3, 3]
    normal = unit(np.cross(forward, tip_points[-1] - tip_points[0]))
    edge = unit(normal * (1.0, 1.0, 0.0))
    return Rotation.align_vectors([edge], [normal])[0].as_rotvec()


def paddle_turn(pose, foot, tips, pitch):
    pitch_turn = Rotation.from_rotvec((pitch, 0.0, 0.0))
    forward = pitch_turn.apply(pose[tips, :3, 3].mean(axis=0) - pose[foot, :3, 3])
    rise = np.arctan2(forward[1], np.hypot(forward[0], forward[2]))
    # As the fan swings aft, release the raised toe line toward the glide.
    bend = rise * smooth(0.0, np.deg2rad(5.0), rise)
    return Rotation.from_rotvec(bend * unit(np.cross(UP, forward))) * pitch_turn


def sample_rotation(model, clip, tracks, node, times):
    track = tracks.get(node)
    if track is not None:
        values = sampled_track(model, clip, track, times)
    else:
        # The extra medial digit is in the bind pose in the preceding GLB.
        track = {"target": {"node": node, "path": "rotation"}}
        clip["channels"].append(track)
        rest = model.doc["nodes"][node].get("rotation", (0.0, 0.0, 0.0, 1.0))
        values = np.broadcast_to(rest, (len(times), 4)).copy()
    return track, values


def articulate_stroke(editor, rig, species):
    model = editor.original
    white = species == "whites"
    clip = next(a for a in editor.doc["animations"] if a["name"] == "Swim")
    tracks = {c["target"]["node"]: c for c in clip["channels"] if c["target"]["path"] == "rotation"}
    duration = max(float(model.accessor(s["input"])[-1, 0]) for s in clip["samplers"])
    feet = [hind_leg(rig, species, side)[1] for side in SIDES]
    digits = [rear_digits(rig, species, side) for side in SIDES]
    nodes = feet + [node for foot in digits for chain in foot for node in chain]
    source_keys = [model.accessor(clip["samplers"][tracks[n]["sampler"]]["input"]).ravel()
                   for n in nodes if n in tracks]
    dense = np.linspace(0.0, duration, round(duration * 120) + 1)
    times = np.unique(np.concatenate([*source_keys, dense]).astype("<f4"))
    phase = times / duration
    time_key = editor.append(times[:, None], "SCALAR", bounds=True)
    curves = {n: sample_rotation(model, clip, tracks, n, times) for n in nodes}

    power = smooth(0.015, 0.075, phase) * (1 - smooth(0.165 if white else 0.195, 0.34, phase))
    glide = smooth(0.27, 0.39, phase) * (1 - smooth(0.55, 0.69, phase))
    fold = smooth(0.50, 0.67, phase) * (1 - smooth(0.80, 0.96, phase))
    spread = (0.50 if white else 0.24) * power - 0.32 * glide - (0.43 if white else 0.27) * fold
    for foot, chains in zip(feet, digits, strict=True):
        for node, turn in toe_turns(rig.rest, foot, chains, spread, fold, white):
            values = curves[node][1]
            values[:] = (Rotation.from_quat(values) * turn).as_quat()

    tilt = 0.65 * fold if white else np.deg2rad(43.0) * smooth(0.015, 0.075, phase) * (
        1 - smooth(0.147, 0.285, phase)
    )
    for frame in np.flatnonzero(tilt > 0.0):
        pose = swim_pose(model, rig, phase[frame])
        for foot, chains in zip(feet, digits, strict=True):
            tips = [chain[-1] for chain in (chains[:4] if white else chains)]
            world_turn = (
                Rotation.from_rotvec(tilt[frame] * feather_axis(pose, foot, tips)) if white
                else paddle_turn(pose, foot, tips, tilt[frame])
            )
            parent = Rotation.from_matrix(pose[rig.parents[foot], :3, :3])
            local = Rotation.from_quat(curves[foot][1][frame])
            turn = parent.inv() * world_turn * parent
            curves[foot][1][frame] = (turn * local).as_quat()
    for track, values in curves.values():
        store_track(editor, clip, track, time_key, values)


def refine(source, destination):
    editor = Editor(source)
    extras = editor.doc["asset"]["extras"]
    if extras.get("frog_flight_revision") != 1 or extras.get("frog_swim_revision"):
        raise ValueError(f"{source} needs the preceding flight GLB")
    rig = Rig(editor.original, source.stem)
    articulate_stroke(editor, rig, source.stem)
    extras["frog_swim_revision"] = 1
    editor.write(destination)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    if args.source.resolve() == args.output.resolve():
        parser.error("Use separate source and output directories")
    args.output.mkdir(parents=True, exist_ok=True)
    for species in SPECIES:
        name = f"{species}.glb"
        refine(args.source / name, args.output / name)


if __name__ == "__main__":
    main()
