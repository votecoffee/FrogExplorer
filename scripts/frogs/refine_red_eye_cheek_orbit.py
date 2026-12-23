"""Refine the red-eyed tree frog's cheek, lip, and orbital joins."""

import argparse
from functools import partial
from pathlib import Path

import numpy as np

from refine_frog_contours import skin_frame, smooth
from refine_frog_jaws import RED_CORNERS
from refine_red_eye_face_shape import REVISION, SPECIES, deform_part
from refine_red_eye_orbital_cheek import COLLAR, MUZZLE
from refine_red_eye_sculpt import sculpt_muzzle
from reshape_frogs import Editor, Rig


def blend_face(points, mesh, eye):
    x, y, z = points.T
    side = np.abs(x)
    sign = np.sign(x)
    delta = np.zeros_like(points)

    if mesh.startswith(RED_CORNERS):
        # The upper anchor of the flexible mouth corner belongs under the
        # cheek. Tuck it in above the lip while leaving the lower hinge free.
        anchor = smooth(.0407, .0527, y)
        delta[:, 0] = -.0021 * sign * anchor
        return delta

    # The green socket rolls around the eye in a short arc. Bury its
    # trailing edge where it meets the head, clear of the moving eyelids.
    behind_eye = eye[2] - z
    rear = smooth(.0038, .0075, behind_eye) * (1 - smooth(.010, .016, behind_eye))
    rear *= smooth(.020, .027, side) * smooth(.0515, .056, y)
    if mesh.startswith(COLLAR):
        # Fade the inset toward the shell that cups the back of the globe.
        depth = .72 * (side - eye[0]) + .10 * (y - eye[1]) + .695 * (z - eye[2])
        rear *= 1 - smooth(-.0024, -.0008, depth)
        delta[:, 0] = -.00215 * sign * rear
        delta[:, 1] = -.00052 * rear
        return delta

    # Round the back of the brow into the head over the same short distance.
    brow = rear * smooth(.058, .063, y) * (1 - smooth(.032, .037, side))
    delta[:, 0] -= .00058 * sign * brow
    delta[:, 1] -= .00085 * brow

    # Fair the plane in front of the lower eye into the side of the snout.
    # Taper the shallow tuck above the lip toward the tip, clear of the
    # lip edge and the nostril openings.
    length = smooth(.051, .057, z) * (1 - smooth(.068, .074, z))
    cheek = length * smooth(.010, .017, side)
    lip_height = .0470 - .0019 * smooth(.050, .076, z)
    above = y - lip_height
    tuck = smooth(.0006, .0020, above) * (1 - smooth(.0025, .0041, above))
    hollow = .0511 - .0006 * smooth(.054, .071, z)
    middle = np.exp(-((y - hollow) / .0025) ** 2) * smooth(.0021, .0044, above)
    shoulder = np.exp(-((y - hollow - .00365) / .0028) ** 2)
    delta[:, 0] += sign * cheek * (.0014 * middle - .00072 * shoulder - .00051 * tuck)
    return delta


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 16 or extras.get("red_eye_lip_uv_revision") != 1:
        raise ValueError(f"{source} needs the revised cheeks and nostrils with the center-lip UV pass")
    rig = Rig(model, SPECIES)
    frame = skin_frame(model, rig.rest)
    sculpt = partial(blend_face, eye=rig.centers["FX_eye.R"])
    for mesh in model.doc["meshes"]:
        name = mesh["name"]
        if name == MUZZLE:
            sculpt_muzzle(editor, mesh["primitives"], frame, partial(sculpt, mesh=name))
        elif name.startswith((COLLAR, RED_CORNERS)):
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
