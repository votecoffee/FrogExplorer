"""Round the red-eyed tree frog's chin underneath its thin lower lip."""

import argparse
from pathlib import Path

import numpy as np

from refine_frog_contours import skin_frame, smooth
from refine_frog_jaws import RED_CORNERS, RED_JAW
from refine_red_eye_face_shape import REVISION, SPECIES, deform_part
from refine_red_eye_jawline import PALATE, THROAT
from reshape_frogs import Editor, Rig


def chin(points, mesh):
    # Shape the sides of the lower jaw between the leading lip and hinge.
    # Rest-space meters: +Y is up, +Z points toward the snout.
    x, y, z = points.T
    if mesh == THROAT:
        # The front of the sac emerges behind the chin, with its anterior
        # cap tucked beneath the rounded underside of the jaw.
        apron = smooth(0.040, 0.064, z)
        roof = smooth(0.037, 0.043, y)
        return apron[:, None] * np.column_stack((
            -0.11 * x, 0.00055 - 0.0030 * roof, np.full_like(z, -0.0069),
        ))
    if mesh == PALATE:
        # Follow the tucked lower lip at the front of the oral cavity.
        tip = smooth(0.059, 0.067, z)
        return tip[:, None] * (0, 0.00080, -0.00155)

    side = np.abs(x)
    along = smooth(0.032, 0.047, z) * (1 - smooth(0.061, 0.070, z))
    flank = smooth(0.008, 0.026, side)
    under = 1 - smooth(0.041, 0.046, y)
    roundness = along * flank * under

    # Seat the edge of the lower lip just inside the upper lip. Preserve
    # their vertical overlap at rest and the profile of the hinge.
    lip = smooth(0.040, 0.044, y) * (1 - smooth(0.047, 0.050, y))
    rim = along * flank * lip
    tip = smooth(0.061, 0.069, z) * lip
    return np.column_stack((
        -0.094 * x * roundness - np.sign(x) * (0.00078 * rim + 0.00040 * tip * flank),
        0.00165 * roundness,
        -0.00082 * tip,
    ))


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 5:
        raise ValueError(f"{source} needs the red-eyed tree frog GLB with face shape revision 5")
    frame = skin_frame(model, Rig(model, SPECIES).rest)
    for mesh in model.doc["meshes"]:
        if mesh["name"] in (PALATE, THROAT) or mesh["name"].startswith((RED_JAW, RED_CORNERS)):
            # Use the same sculpt on both sides of the jaw's material seam
            # and on each affected morph target.
            for part in mesh["primitives"]:
                deform_part(editor, mesh["name"], part, frame, chin)
    extras[REVISION] = 6
    editor.write(destination)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    refine(args.source, args.output)


if __name__ == "__main__":
    main()
