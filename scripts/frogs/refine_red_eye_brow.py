"""Soften the transition from the red-eyed tree frog's brow to its nasal bridge."""

import argparse
from functools import partial
from pathlib import Path

import numpy as np

from refine_frog_contours import MODELS, skin_frame, smooth
from refine_red_eye_face_shape import REVISION, SPECIES, deform_part
from reshape_frogs import Editor, Rig


MUZZLE = MODELS[SPECIES][0]


def brow(points, _mesh, eye):
    # Rest-space meters: +Y is up, +Z points toward the snout.
    x, y, z = points.T
    side = np.abs(x)
    # Fade the sculpt ahead of the eye rather than moving its attachment rim.
    aperture = np.sqrt((side - abs(eye[0])) ** 2 + (y - eye[1]) ** 2 + (z - eye[2]) ** 2)
    clear = smooth(0.0090, 0.0132, aperture)

    # Round the ridge on the inner side of each eye into the forehead.
    roof = smooth(0.049, 0.063, y)
    ridge = smooth(0.044, 0.053, z) * (1 - smooth(0.059, 0.067, z)) * roof
    medial = smooth(0.004, 0.015, side) * (1 - smooth(0.024, 0.036, side))
    ridge *= medial * clear

    # Fill the hollow in front of that ridge. The lift spans each embedded
    # nostril so its recess and surrounding rim rise with the bridge.
    bridge = smooth(0.047, 0.061, z) * (1 - smooth(0.064, 0.074, z))
    bridge *= smooth(0.0465, 0.054, y) * (1 - 0.50 * smooth(0.014, 0.028, side))
    bridge *= clear

    # Extend the level central crown into the nape behind the orbits.
    nape = smooth(0.022, 0.032, z) * (1 - smooth(0.041, 0.049, z))
    nape *= roof * (1 - smooth(0.008, 0.023, side)) * clear
    return np.column_stack((
        -0.00095 * np.sign(x) * ridge,
        0.0028 * bridge - 0.0027 * ridge - 0.00135 * nape,
        -0.00045 * ridge,
    ))


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 4:
        raise ValueError(f"{source} needs the red-eyed tree frog GLB with face shape revision 4")
    rig = Rig(model, SPECIES)
    frame = skin_frame(model, rig.rest)
    sculpt = partial(brow, eye=rig.centers["FX_eye.R"])
    body = next(mesh for mesh in model.doc["meshes"] if mesh["name"] == MUZZLE)
    for part in body["primitives"]:
        deform_part(editor, body["name"], part, frame, sculpt)
    extras[REVISION] = 5
    editor.write(destination)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    refine(args.source, args.output)


if __name__ == "__main__":
    main()
