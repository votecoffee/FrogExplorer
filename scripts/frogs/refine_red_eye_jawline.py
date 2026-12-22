"""Sculpt the red-eyed tree frog's lip contour, nostrils, and throat attachment."""

import argparse
from pathlib import Path

import numpy as np

from refine_frog_contours import MODELS, skin_frame, smooth
from refine_red_eye_face_shape import FACE_MESHES, REVISION, SPECIES, deform_part
from reshape_frogs import Editor, Rig


MUZZLE = MODELS[SPECIES][0]
THROAT = "Gular breathing sac"
PALATE = "Recessed curved palate"


def jawline(points, mesh):
    # Rest-space meters: +Y is up, +Z points toward the snout.
    x, y, z = points.T
    side = np.abs(x)
    sign = np.sign(x)

    # Ease the lip up into the cheek behind the eye and roll the lower
    # part of the cheek inward. Use one contour across both lip edges.
    corner = smooth(0.028, 0.037, z) * (1 - smooth(0.044, 0.059, z))
    corner *= smooth(0.021, 0.032, side)
    seam = smooth(0.039, 0.045, y) * (1 - smooth(0.046, 0.053, y))
    underside = 1 - smooth(0.037, 0.046, y)
    roll = smooth(0.029, 0.040, z) * (1 - smooth(0.056, 0.068, z))
    roll *= smooth(0.010, 0.027, side) * underside
    delta = np.column_stack((
        -sign * (0.0015 * roll + 0.0005 * corner * seam),
        0.0019 * corner * seam + 0.0012 * roll,
        np.zeros_like(z),
    ))

    if mesh == MUZZLE:
        # Lift the skin around each existing naris, with the center of
        # the recess left open on the slope of the snout.
        radius = np.sqrt(
            ((side - 0.01375) / 0.00185) ** 2
            + ((z - 0.06495) / 0.00225) ** 2
            + ((y - 0.05005) / 0.00325) ** 2
        )
        rim = smooth(0.20, 0.64, radius) * (1 - smooth(0.79, 1.58, radius))
        delta += rim[:, None] * np.column_stack((
            0.00016 * sign, np.full_like(y, 0.00050), np.full_like(z, 0.00024),
        ))
    elif mesh == THROAT:
        # Carry the upper side of the sac into the underside of the chin.
        # Keep its inner roof below the oral floor when the jaw opens.
        attach = smooth(0.031, 0.043, z) * (1 - smooth(0.052, 0.063, z))
        flank = smooth(0.012, 0.023, side) * attach
        rim = flank * smooth(0.033, 0.038, y) * (1 - smooth(0.040, 0.043, y))
        roof = flank * smooth(0.039, 0.044, y)
        delta[:, 0] += 0.0020 * sign * rim
        delta[:, 1] = 0.0004 * rim - 0.0009 * roof
    elif mesh == PALATE:
        # Recess the low sides of the palate into the upper jaw so the
        # rim cannot be seen from outside the closed mouth.
        inner = smooth(0.010, 0.026, side) * (1 - smooth(0.041, 0.047, y))
        inner *= 1 - smooth(0.055, 0.068, z)
        rear_roof = (1 - smooth(0.025, 0.036, z)) * (1 - smooth(0.012, 0.022, side))
        rear_roof *= 1 - smooth(0.035, 0.042, y)
        delta[:, 0] -= 0.0044 * sign * inner
        delta[:, 1] += 0.0041 * inner + 0.0033 * rear_roof

    return delta


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 2:
        raise ValueError(f"{source} needs the red-eyed tree frog GLB with face shape revision 2")
    frame = skin_frame(model, Rig(model, SPECIES).rest)
    for mesh in model.doc["meshes"]:
        if mesh["name"].startswith(FACE_MESHES):
            for part in mesh["primitives"]:
                deform_part(editor, mesh["name"], part, frame, jawline)
    extras[REVISION] = 3
    editor.write(destination)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    refine(args.source, args.output)


if __name__ == "__main__":
    main()
