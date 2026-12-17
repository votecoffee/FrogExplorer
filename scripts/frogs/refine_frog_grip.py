"""Shape the tree frogs' digital grip through the existing climb cycles."""

import argparse
from dataclasses import dataclass
from pathlib import Path

import numpy as np
from scipy.spatial.transform import Rotation, Slerp

from frog_hind_feet import unit
from refine_frog_contours import smooth
from reshape_frogs import Editor


SPECIES = ("whites", "red_eye_original")
DIGITS = ("index", "middle", "ring", "pinky")
SIDES = ("L", "R")
UP = np.array((0.0, 1.0, 0.0))


@dataclass(frozen=True)
class Digit:
    joints: tuple
    offset: float
    swing: float
    across: float
    # Degrees from root to distal joint. A small extension of the proximal
    # red-eye joint arches the shaft as the pad comes down onto the substrate.
    loaded: tuple
    reach: tuple
    release: tuple
    spread: tuple


def white_digits():
    for side, offset in zip(SIDES, (0.5, 0.0), strict=True):
        for hind in (False, True):
            limb = "r" if hind else "f"
            phase_shift = (offset + 0.30) % 1.0 if hind else offset
            swing = 0.34 if hind else 0.48
            for i, name in enumerate(DIGITS, 1):
                palm = f"DEF-{limb}_palm.{i:03}.{side}"
                two = tuple(f"DEF-{limb}_{name}.{n:03}.{side}" for n in (1, 2))
                strength = 1.0 if i in (1, 4) else 0.77
                loaded = (0.0, 15.5 * strength, -4.5) if hind else (1.2, 20.0 * strength, -5.5)
                yield Digit(
                    (palm, *two), phase_shift, swing, (i - 2.5) / 1.5,
                    loaded, (-2.0, -4.2, -2.0), (0.0, 3.0, -10.8), (6.5, 0.0, 0.0),
                )


def red_eye_digits():
    for side, offset in zip(SIDES, (0.0, 0.5), strict=True):
        for kind, count in (("hand", 4), ("foot", 5)):
            phase_shift = (offset + 0.5) % 1.0 if kind == "foot" else offset
            for i in range(1, count + 1):
                # The running game uses this central pad as the limb target.
                # A change to the rest of the fan must leave that ray fixed.
                if i == 3:
                    continue
                name = f"Digit_{kind}_{i}.{side}"
                strong = 1.0 if i in (1, count) else 0.76
                flex = 17.0 if kind == "hand" else 15.2
                yield Digit(
                    (name, name + "_tip"), phase_shift, 0.44,
                    (i - (count + 1) * .5) / ((count - 1) * .5),
                    (-3.7, flex * strong), (-2.0, -3.8), (-0.5, -9.0), (5.5, 0.0),
                )


def grip_curve(phases, digit):
    step = (phases + digit.offset) % 1.0
    swing = np.minimum(1.0, step / digit.swing)
    reach = smooth(0.14, 0.65, swing) * (1 - smooth(0.80, 1.0, swing))
    contact = smooth(digit.swing - 0.02, digit.swing + 0.10, step)
    hold = contact * (1 - smooth(0.80, 0.96, step))
    peel = np.exp(-((np.minimum(step, 1 - step) / 0.075) ** 2))
    return reach, hold, peel


def digit_axes(rest, chain):
    here = rest[chain, :3, 3]
    directions = np.diff(here, axis=0)
    directions = np.vstack((directions, directions[-1]))
    flex_axes = []
    spread_axes = []
    for i, forward in zip(chain, directions, strict=True):
        orientation = Rotation.from_matrix(rest[i, :3, :3]).inv()
        flex_axes.append(orientation.apply(unit(np.cross(forward, -UP))))
        spread_axes.append(orientation.apply(UP))
    return flex_axes, spread_axes


def update_rotation(editor, action, track, key_index, samples, change):
    old = action["samplers"][track["sampler"]]
    model = editor.original
    times = model.accessor(old["input"])[:, 0]
    values = model.accessor(old["output"])
    interpolation = old.get("interpolation", "LINEAR")
    if interpolation == "LINEAR":
        original = Slerp(times, Rotation.from_quat(values))(
            np.clip(samples, times[0], times[-1])
        )
    elif interpolation == "STEP" and np.allclose(values, values[0]):
        original = Rotation.from_quat(values[0])
    else:
        raise ValueError(f"Expected a linear or stationary rotation sampler in {action['name']}")
    orientations = (original * change).as_quat()
    for j in range(1, len(orientations)):
        if orientations[j - 1] @ orientations[j] < 0:
            orientations[j] *= -1
    track["sampler"] = len(action["samplers"])
    action["samplers"].append({
        "input": key_index, "output": editor.append(orientations, "VEC4"),
        "interpolation": "LINEAR",
    })


def update_digit(editor, action, tracks, indices, rest, sample_key, times, digit):
    chain = [indices[name] for name in digit.joints]
    bend_axes, spread_axes = digit_axes(rest, chain)
    reach, hold, peel = grip_curve(times / times[-1], digit)
    # Open the fan on approach. Flex the shafts during the hold and roll
    # the pads back over their tips as the hand or foot comes away.
    spread_amount = reach - 0.42 * hold
    for j, (index, bend_axis, spread_axis) in enumerate(
        zip(chain, bend_axes, spread_axes, strict=True)
    ):
        bend = digit.loaded[j] * hold + digit.reach[j] * reach + digit.release[j] * peel
        spread = digit.across * digit.spread[j] * spread_amount
        # The two species label the medial edge on opposite X sides.
        sign = np.sign(rest[chain[0], 0, 3])
        bend_turn = Rotation.from_rotvec(np.deg2rad(bend)[:, None] * bend_axis)
        spread_turn = Rotation.from_rotvec(
            np.deg2rad(spread * sign)[:, None] * spread_axis
        )
        update_rotation(editor, action, tracks[index], sample_key, times, spread_turn * bend_turn)


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    if model.doc["asset"]["extras"].get("frog_climb_grip_revision"):
        raise ValueError(f"{source} already contains the climb grip")
    species = source.stem
    action = next(a for a in editor.doc["animations"] if a["name"] == "Climb")
    tracks = {
        c["target"]["node"]: c
        for c in action["channels"] if c["target"]["path"] == "rotation"
    }
    indices = {n["name"]: i for i, n in enumerate(model.doc["nodes"])}
    rest = model.transforms(None, 0)
    duration = max(model.accessor(s["input"])[-1, 0] for s in action["samplers"])
    times = np.linspace(0, duration, round(duration * 60) + 1, dtype="<f4")
    key = editor.append(times[:, None], "SCALAR", bounds=True)
    digits = list(white_digits() if species == "whites" else red_eye_digits())
    for d in digits:
        update_digit(editor, action, tracks, indices, rest, key, times, d)
    editor.doc["asset"]["extras"]["frog_climb_grip_revision"] = 1
    editor.write(destination)
    print(f"{species}: {len(digits)} articulated digits across {len(times)} climb samples", flush=True)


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
