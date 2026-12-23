
"""Fit the red-eyed tree frog's lip edge into the cheek and chin."""

import argparse
from pathlib import Path

import numpy as np

from refine_frog_contours import skin_frame, smooth
from refine_frog_jaws import RED_JAW
from refine_red_eye_face_shape import FACE_MESHES, REVISION, SPECIES, deform_part
from refine_red_eye_jawline import THROAT
from refine_red_eye_nares import MUZZLE
from reshape_frogs import Editor, Rig


def lip_contour(points, mesh):
    x, y, z = points.T
    side = np.abs(x)
    sign = np.sign(x)

    # Ease both lips around the tip with a shallow closing arc. Fade
    # above the lip, before the nostrils and oral roof.
    tip = smooth(.068, .0795, z) * (1 - smooth(.0070, .016, side))
    lip = smooth(.0390, .0430, y) * (1 - smooth(.0474, .0510, y))
    delta = np.zeros_like(points)
    delta[:, 1] -= .00048 * tip * lip

    # Move the upper lip and commissure into the lower-jaw outline.
    # The lower eyelid blends into the cheek above this narrow band.
    lip_height = .04715 - .00165 * smooth(.052, .077, z)
    side_roll = np.exp(-((y - lip_height) / .00285) ** 2)
    side_roll *= smooth(.0475, .058, z) * (1 - smooth(.0705, .079, z))
    side_roll *= smooth(.0115, .0195, side)
    if mesh == MUZZLE:
        delta[:, 0] -= .00145 * side_roll * sign

        cheek = np.exp(-((y - .0518) / .00335) ** 2 - ((z - .0515) / .0073) ** 2)
        cheek *= smooth(.022, .029, side)
        cheek *= smooth(.0475, .0505, y) * (1 - smooth(.0533, .0565, y))
        delta[:, 0] += .00084 * cheek * sign

        # Turn the rim and recess together around the center of each
        # nostril so the aperture faces slightly down into the slope.
        above = y - .05167
        ahead = z - .07325
        rim_distance = np.sqrt((side - .00761) ** 2 + above ** 2 + ahead ** 2)
        pitch = np.deg2rad(8) * (1 - smooth(.00135, .00485, rim_distance))
        sine = np.sin(pitch)
        cosine = np.cos(pitch) - 1
        delta[:, 1] += above * cosine - ahead * sine
        delta[:, 2] += above * sine + ahead * cosine
    elif mesh.startswith("Mouth commissure "):
        delta[:, 0] -= .00088 * side_roll * sign
    elif mesh == RED_JAW:
        # Bring the forward underside into the curve of the lower lip.
        # The field fades out before reaching the oral floor.
        chin = smooth(.041, .052, z) * (1 - smooth(.069, .077, z))
        chin *= smooth(.031, .035, y) * (1 - smooth(.0405, .0444, y))
        shoulder = smooth(.011, .021, side)
        delta[:, 0] -= .00058 * chin * shoulder * sign
        delta[:, 1] += .00115 * chin * shoulder
    elif mesh == THROAT:
        # Recess the front underside of the throat. The upper surface
        # keeps its clearance below the oral floor as the jaw opens.
        seat = smooth(.039, .053, z) * (1 - smooth(.0390, .0421, y))
        delta[:, 2] -= .0050 * seat
    return delta


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 18 or extras.get("red_eye_rest_revision") != 1:
        raise ValueError(f"{source} needs the red-eyed tree frog after the snout cross-sections pass")
    frame = skin_frame(model, Rig(model, SPECIES).rest)
    for mesh in model.doc["meshes"]:
        name = mesh["name"]
        if name.startswith(FACE_MESHES):
            for part in mesh["primitives"]:
                deform_part(editor, name, part, frame, lip_contour)
    extras[REVISION] = 19
    editor.write(destination)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    if args.source.resolve() == args.output.resolve():
        parser.error("Use separate input and output files")
    refine(args.source, args.output)


if __name__ == "__main__":
    main()
