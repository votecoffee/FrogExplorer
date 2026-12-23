"""Refine the brow, cheek and lower-jaw silhouette of the red-eyed tree frog."""
import argparse
from pathlib import Path

import numpy as np

from refine_frog_contours import skin_frame, smooth
from refine_frog_jaws import RED_JAW
from refine_red_eye_face_shape import REVISION, SPECIES, deform_part
from refine_red_eye_jawline import THROAT
from refine_red_eye_nares import MUZZLE
from reshape_frogs import Editor, Rig


def face_profile(points, mesh):
    # Metres in the published rig's bind frame, with +Z toward the nose.
    x, y, z = points.T
    side = np.abs(x)
    sign = np.sign(x)
    delta = np.zeros_like(points)

    if mesh == MUZZLE:
        # Round the saddle above the cheeks into the bridge. Follow the
        # declining nasal plane and fade before the nostril recesses.
        bridge = np.exp(-((side - .013) / .0082) ** 2 - ((z - .0555) / .0100) ** 2)
        bridge *= smooth(.053, .058, y) * (1 - smooth(.066, .071, z))
        crown = (1 - smooth(.004, .020, side)) * smooth(.057, .061, y)
        crown *= smooth(.024, .033, z) * (1 - smooth(.046, .058, z))
        rim = np.exp(-((side - .020) / .0054) ** 2 - ((z - .053) / .008) ** 2)
        rim *= smooth(.060, .064, y) * (1 - smooth(.024, .029, side))
        delta[:, 1] += .00260 * bridge - .00195 * crown - .00092 * rim

        # Roll the cheek's raised shoulder into the sides of the muzzle.
        # The shape ends before the narrow rim around each globe.
        cheek = np.exp(-((z - .056) / .0090) ** 2 - ((y - .053) / .0047) ** 2)
        cheek *= smooth(.017, .026, side) * (1 - smooth(.0335, .040, side))
        delta[:, 0] -= sign * .00225 * cheek

        # Round the flat face of the squared tip into the upper lip.
        # Blend just below the nostrils, ahead of the sloping roof.
        tip = smooth(.0725, .078, z) * (1 - smooth(.0787, .082, z))
        tip *= smooth(.0448, .0475, y) * (1 - smooth(.050, .053, y))
        delta[:, 2] += .00105 * tip * (1 - smooth(.009, .014, side))
        return delta

    if mesh == RED_JAW:
        # Round only the underside of the chin. The closing edge and
        # mobile floor keep their fit against the upper lip.
        underside = smooth(.041, .050, z) * (1 - smooth(.069, .076, z))
        underside *= smooth(.008, .021, side) * (1 - smooth(.0411, .0445, y))
        delta[:, 0] -= sign * .00070 * underside
        delta[:, 1] += .00068 * underside

        # Seat the rear of the chin over the top edge of the throat.
        # Keep this small overlap below the closing edge of the jaw.
        seat = smooth(.031, .041, z) * (1 - smooth(.050, .060, z))
        seat *= smooth(.010, .019, side) * (1 - smooth(.0410, .044, y))
        delta[:, 0] += sign * .00122 * seat
        delta[:, 1] -= .00088 * seat
        return delta

    # Set the forward side rolls of the gular sac inside the chin. The
    # low center stays full as the inflated throat follows the jaw.
    anterior = smooth(.030, .041, z) * (1 - smooth(.0555, .063, z))
    sidewall = smooth(.009, .021, side) * smooth(.0365, .0415, y)
    delta[:, 0] -= sign * .00320 * anterior * sidewall
    rim = smooth(.013, .021, side) * smooth(.038, .0415, y)
    rise = .00082 + .00112 * smooth(.0427, .0475, z)
    delta[:, 1] += rise * anterior * rim
    delta[:, 2] -= .00118 * smooth(.052, .061, z)
    return delta


def refine(source, destination):
    editor = Editor(source)
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 14 or extras.get("red_eye_rest_revision") != 1:
        raise ValueError(f"{source} needs the red-eyed tree frog after the folded-rest pass")
    model = editor.original
    rig = Rig(model, SPECIES)
    frame = skin_frame(model, rig.rest)
    for mesh in model.doc["meshes"]:
        if mesh["name"] in (MUZZLE, RED_JAW, THROAT):
            for part in mesh["primitives"]:
                deform_part(editor, mesh["name"], part, frame, face_profile)
    extras[REVISION] = 15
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
