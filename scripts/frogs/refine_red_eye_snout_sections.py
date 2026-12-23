
"""Fair the red-eyed tree frog's snout cross-sections and taper the chin."""

import argparse
from pathlib import Path

import numpy as np
from scipy.interpolate import PchipInterpolator

from refine_frog_contours import skin_frame, smooth
from refine_frog_jaws import RED_JAW
from refine_red_eye_face_shape import REVISION, SPECIES, deform_part
from refine_red_eye_nares import MUZZLE
from reshape_frogs import Editor, Rig


# The transverse sections start just above the lip. The side
# and roof guides taper into the front of the muzzle in the bind pose.
SECTIONS = (.052, .056, .060, .064, .068, .072, .076, .080)
HALF_WIDTH = PchipInterpolator(SECTIONS, (.0300, .0276, .0255, .0231, .0203, .01635, .01185, .0079))
ROOF_HEIGHT = PchipInterpolator(SECTIONS, (.0133, .0140, .0129, .0108, .0091, .00785, .0066, .00495))
LIP_HEIGHT = .0455


def snout_contour(points, mesh, eye):
    x, y, z = points.T
    side = np.abs(x)
    delta = np.zeros_like(points)
    if mesh == RED_JAW:
        # Roll the underside toward the closing edge. The oral floor and
        # the surface that touches the upper lip stay above this sculpt.
        chin = smooth(.043, .055, z) * (1 - smooth(.070, .079, z))
        chin *= smooth(.031, .036, y) * (1 - smooth(.0401, .044, y))
        delta[:, 0] -= .00082 * chin * np.sign(x) * smooth(.007, .019, side)
        delta[:, 1] += .00155 * chin
        return delta

    above_lip = np.maximum(0, y - LIP_HEIGHT)
    radius = np.maximum(np.hypot(side, above_lip), 1e-6)
    ca, sa = side / radius, above_lip / radius
    section_z = np.clip(z, SECTIONS[0], SECTIONS[-1])

    # A rounded shoulder makes one continuous cheek and nasal surface.
    # Blend the target away from the lower eyelid, lip and nostril rims.
    roundedness = 2.55
    radial_power = (ca / HALF_WIDTH(section_z)) ** roundedness + (sa / ROOF_HEIGHT(section_z)) ** roundedness
    target = np.maximum(radial_power, 1) ** (-1 / roundedness)
    span = smooth(.052, .059, z) * (1 - smooth(.0755, .081, z))
    clear_eye = smooth(.0098, .0167, np.hypot(y - eye[1], z - eye[2]))
    clear_lip = smooth(.0464, .0502, y)
    aperture_distance = np.sqrt((side - .0077) ** 2 + (y - .0516) ** 2 + (z - .0732) ** 2)
    clear_aperture = smooth(.0017, .0049, aperture_distance)
    offset = .0022 * np.tanh((target - radius) / .0022)
    offset *= span * clear_eye * clear_lip * clear_aperture
    delta[:, 0] = np.sign(x) * ca * offset
    delta[:, 1] = sa * offset

    # Roll back the top corner of the blunt tip into the bridge. Fade
    # before the lower closing edge and behind the nostril openings.
    bevel = smooth(.0765, .0802, z) * smooth(.0486, .0512, y)
    delta[:, 2] -= .00055 * bevel
    return delta


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 17 or extras.get("red_eye_rest_revision") != 1:
        raise ValueError(f"{source} needs the red-eyed tree frog after the cheek and muzzle pass")
    rig = Rig(model, SPECIES)
    frame = skin_frame(model, rig.rest)
    eye = rig.centers["FX_eye.R"]

    def sculpt(points, name):
        return snout_contour(points, name, eye)

    for mesh in model.doc["meshes"]:
        name = mesh["name"]
        if name in (MUZZLE, RED_JAW):
            for part in mesh["primitives"]:
                deform_part(editor, name, part, frame, sculpt)
    extras[REVISION] = 18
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
