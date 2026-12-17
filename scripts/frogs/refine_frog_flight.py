"""Time the tree frogs' forelimb reach and hindlimb tuck during Big_Jump."""

import argparse
from pathlib import Path

import numpy as np
from scipy.interpolate import PchipInterpolator

from refine_frog_hind_recovery import SIDES
from refine_frog_landings import SPECIES, descendants, sampled_track, store_track
from reshape_frogs import Editor, Rig


# Each pair maps a new clip phase to the phase of the original joint pose.
# The matching pairs at each end keep the rate continuous with the adjacent poses.
WHITE_REACH = (
    (0.34, 0.34), (0.38, 0.38), (0.43, 0.457), (0.48, 0.477), (0.54, 0.503),
    (0.60, 0.533), (0.65, 0.595), (0.72, 0.72), (0.76, 0.76),
)
RED_REACH = (
    (0.40, 0.40), (0.46, 0.46), (0.52, 0.568), (0.58, 0.631), (0.65, 0.69),
    (0.73, 0.757), (0.79, 0.79), (0.82, 0.82),
)
RED_TUCK = (
    (0.40, 0.40), (0.45, 0.45), (0.48, 0.48), (0.54, 0.626), (0.59, 0.66),
    (0.65, 0.704), (0.73, 0.763), (0.79, 0.79), (0.82, 0.82),
)


def retime_limbs(editor, rig, clip, duration, root, timing):
    model = editor.original
    nodes = {node for side in SIDES for node in descendants(rig, rig.nodes[f"DEF-{root}.{side}"])}
    channels = [track for track in clip["channels"] if (
        track["target"]["node"] in nodes and track["target"]["path"] == "rotation"
    )]
    keys = [model.accessor(clip["samplers"][track["sampler"]]["input"]).ravel() for track in channels]
    phase, source_phase = np.array(timing).T
    count = round(duration * 120 * (phase[-1] - phase[0]))
    dense = np.linspace(phase[0], phase[-1], count + 1)
    times = np.unique(np.concatenate([*keys, duration * dense, duration * phase]).astype("<f4"))
    source_times = times.astype(float)
    in_flight = (source_times > duration * phase[0]) & (source_times < duration * phase[-1])
    warp = PchipInterpolator(
        np.r_[phase[0] - 0.02, phase, phase[-1] + 0.02],
        np.r_[phase[0] - 0.02, source_phase, phase[-1] + 0.02],
    )
    source_times[in_flight] = duration * warp(source_times[in_flight] / duration)
    time_key = editor.append(times[:, None], "SCALAR", bounds=True)
    for track in channels:
        values = sampled_track(model, clip, track, source_times)
        store_track(editor, clip, track, time_key, values)


def refine(source, destination):
    editor = Editor(source)
    extras = editor.doc["asset"]["extras"]
    if extras.get("frog_takeoff_revision") != 1 or extras.get("frog_flight_revision"):
        raise ValueError(f"{source} needs the preceding takeoff GLB")
    rig = Rig(editor.original, source.stem)
    clip = next(a for a in editor.doc["animations"] if a["name"] == "Big_Jump")
    duration = max(float(editor.original.accessor(sampler["input"])[-1, 0]) for sampler in clip["samplers"])
    if source.stem == "whites":
        retime_limbs(editor, rig, clip, duration, "shoulder", WHITE_REACH)
    else:
        retime_limbs(editor, rig, clip, duration, "upper_arm", RED_REACH)
        retime_limbs(editor, rig, clip, duration, "thigh", RED_TUCK)
    extras["frog_flight_revision"] = 1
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
