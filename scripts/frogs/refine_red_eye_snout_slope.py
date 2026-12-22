"""Lengthen and slope the red-eyed tree frog's snout and tuck the cheek above the lip."""

import argparse
from pathlib import Path

import numpy as np

from refine_frog_contours import skin_frame, smooth
from refine_red_eye_face_shape import FACE_MESHES, REVISION, SPECIES, deform_part
from refine_red_eye_nares import MUZZLE
from reshape_frogs import Editor, Rig


def snout_profile(points, mesh):
    # Rest-space meters: +Y is up, +Z points toward the nose.
    x, y, z = points.T
    advance = 0.0043 * smooth(0.0555, 0.0750, z)
    delta = np.column_stack((np.zeros_like(z), np.zeros_like(z), advance))
    if mesh != MUZZLE:
        return delta

    side = np.abs(x)
    # Let the brow run down across both nares toward the rounded tip.
    # Compress the raised roof contour smoothly through its existing
    # recesses so their outlines and pigment follow the same surface.
    roof = 0.0601 - 0.33 * (z - 0.055)
    roof -= 0.0016 * smooth(0.066, 0.075, z)
    roof -= 0.0009 * smooth(0.003, 0.019, side)
    nasal_side = 1 - smooth(0.014, 0.026, side)
    down = 0.0022 * nasal_side * smooth(0.054, 0.0695, z) * smooth(0.0482, 0.0536, y)
    crown = np.maximum(y - down - roof, 0)
    muzzle = smooth(0.0538, 0.0595, z) * nasal_side
    delta[:, 1] -= down + 0.65 * muzzle * crown**2 / (crown + 0.00052)

    # Follow the upper lip in profile, then draw in the narrow strip of
    # cheek above it. Fade before the eyelid, lip edge and nose tip.
    lip_y = 0.0458 + 0.0017 * smooth(0.032, 0.044, z)
    lip_y -= 0.00105 * smooth(0.047, 0.059, z) + 0.00115 * smooth(0.061, 0.076, z)
    above = y - lip_y
    strip = smooth(0.00055, 0.0024, above) * (1 - smooth(0.0033, 0.0066, above))
    length = smooth(0.032, 0.044, z) * (1 - smooth(0.066, 0.075, z))
    tuck = 0.00092 * strip * length * smooth(0.012, 0.024, side)
    delta[:, 0] -= np.sign(x) * tuck
    return delta


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 12:
        raise ValueError(f"{source} needs the original red-eyed frog with face shape revision 12")
    frame = skin_frame(model, Rig(model, SPECIES).rest)

    # Carry the nose extension through both mouth edges and their
    # attached surfaces, including the animated lower-jaw targets.
    for mesh in model.doc["meshes"]:
        name = mesh["name"]
        if name.startswith(FACE_MESHES):
            for part in mesh["primitives"]:
                deform_part(editor, name, part, frame, snout_profile)
    extras[REVISION] = 13
    editor.write(destination)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    refine(args.source, args.output)


if __name__ == "__main__":
    main()
