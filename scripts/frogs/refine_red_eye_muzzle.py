"""Round the cheeks and fit the nasal bridge to the red-eyed tree frog's lip line."""

import argparse
from functools import partial
from pathlib import Path

import numpy as np
from scipy.interpolate import PchipInterpolator

from refine_frog_contours import skin_frame, smooth
from refine_red_eye_face_shape import FACE_MESHES, REVISION, SPECIES, deform_part
from refine_red_eye_nares import MUZZLE
from reshape_frogs import Editor, Rig


# In the frog's rest frame, +Z points toward the narrow end of the
# muzzle. The two curves describe the sides just above the lip and at the
# top of the cheek as they taper toward the nose.
CHEEK_Z = (.041, .046, .050, .054, .058, .062, .066, .070, .074)
LOWER_CHEEK_WIDTH = PchipInterpolator(
    CHEEK_Z, (.0312, .0308, .0306, .0295, .0270, .0255, .0238, .0208, .0160),
)
UPPER_CHEEK_WIDTH = PchipInterpolator(
    CHEEK_Z, (.0337, .0346, .0323, .0291, .02535, .0240, .0218, .0178, .0139),
)


def facial_contour(points, mesh, eye):
    x, y, z = points.T
    side = np.abs(x)
    sign = np.sign(x)

    # Carry the slightly raised front through both lips so the tip stays
    # fitted over the chin as the jaw opens and closes.
    front = smooth(.070, .0775, z) * (1 - smooth(.013, .018, side))
    closing_edge = smooth(.0390, .0430, y) * (1 - smooth(.0465, .0505, y))
    tip_corners = smooth(.0065, .0120, side) * closing_edge
    lift = .00046 * closing_edge * front
    delta = np.column_stack((-.00045 * tip_corners * front * sign, lift, np.zeros_like(z)))
    if mesh != MUZZLE:
        return delta

    # Fill the hollow halfway up the cheek. Leave a slight tuck near the
    # lip and keep the part that seats against the lower eyelid in place.
    lip_y = .0467 - .00155 * smooth(.055, .075, z)
    upper_y = .0581 - .0054 * smooth(.062, .074, z)
    fraction = np.clip((y - lip_y) / (upper_y - lip_y), 0, 1)
    sample_z = np.clip(z, CHEEK_Z[0], CHEEK_Z[-1])
    lower, upper = LOWER_CHEEK_WIDTH(sample_z), UPPER_CHEEK_WIDTH(sample_z)
    contour = lower + fraction * (upper - lower) - .00048 * np.sin(np.pi * fraction)
    cheeks = smooth(.08, .35, fraction) * (1 - smooth(.65, 1.00, fraction))
    cheeks *= smooth(.014, .023, side) * smooth(.044, .0505, z) * (1 - smooth(.066, .074, z))
    clear_eye = smooth(.0083, .0136, np.hypot(y - eye[1], z - eye[2]))
    delta[:, 0] += sign * cheeks * clear_eye * .90 * np.clip(contour - side, -.00165, .00285)

    # Draw in the bottom of the cheek over the lateral lip seam.
    tuck = smooth(.0460, .0479, y) * (1 - smooth(.0483, .0507, y))
    tuck *= smooth(.051, .057, z) * (1 - smooth(.065, .072, z))
    delta[:, 0] -= .00040 * sign * tuck * smooth(.019, .023, side)

    # Join the two raised shoulders around the nares into one sloping
    # bridge. Carry each immediate nostril rim and pit down together.
    ridge = np.exp(-((side - .0092) / .0071) ** 2 - ((z - .0710) / .0109) ** 2)
    ridge *= smooth(.0508, .0552, y)
    bridge = np.exp(-(side / .0050) ** 2) * smooth(.054, .070, z)
    bridge *= (1 - smooth(.075, .080, z)) * smooth(.049, .053, y)
    aperture_distance = np.hypot(side - .00772, (z - .07313) * .85)
    guard = (1 - smooth(.0018, .0070, aperture_distance)) * smooth(.0485, .0515, y)
    roof = .00030 * bridge - .00186 * ridge
    delta[:, 1] += roof * (1 - guard) - .00083 * guard

    # Bring the inclined face of the tip forward into a short blunt
    # bevel, below the nostrils and above the closing edge.
    bevel = smooth(.0728, .0778, z) * (1 - smooth(.08015, .084, z))
    bevel *= smooth(.0467, .0493, y) * (1 - smooth(.0505, .0535, y))
    delta[:, 2] += .00088 * bevel * (1 - smooth(.010, .015, side))
    return delta


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 16 or extras.get("red_eye_rest_revision") != 1:
        raise ValueError(f"{source} needs the red-eyed tree frog after the eye and socket pass")
    rig = Rig(model, SPECIES)
    frame = skin_frame(model, rig.rest)
    eye = rig.centers["FX_eye.R"]
    sculpt = partial(facial_contour, eye=eye)
    for mesh in model.doc["meshes"]:
        name = mesh["name"]
        if not name.startswith(FACE_MESHES):
            continue
        for part in mesh["primitives"]:
            deform_part(editor, name, part, frame, sculpt)
    extras[REVISION] = 17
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
