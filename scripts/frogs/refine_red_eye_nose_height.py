"""Raise the red-eyed tree frog's nose and its paired nostril recesses."""

import argparse
from functools import partial
from pathlib import Path

import numpy as np

from refine_frog_contours import skin_frame, smooth
from refine_red_eye_face_shape import REVISION, SPECIES, deform_part
from refine_red_eye_nares import MUZZLE, nasal_radius
from reshape_frogs import Editor, Rig


def nose_height(points, _mesh, center, eye):
    # Rest-space meters: +Y is up, +Z points toward the snout.
    x, y, z = points.T
    side = np.abs(x)
    height, forward = center[1:]

    # Carry the recesses and their rims on a single raised nasal surface.
    # The field runs into the brow and rolls off over the leading lip.
    support = smooth(forward - 0.016, forward - 0.004, z)
    support *= 1 - smooth(forward + 0.0018, forward + 0.0066, z)
    support *= smooth(0.0465, height - 0.0014, y) * (1 - smooth(0.0565, 0.064, y))
    support *= 1 - smooth(0.0105, 0.026, side)

    clearance = np.linalg.norm(
        np.column_stack((side - abs(eye[0]), y - eye[1], z - eye[2])), axis=1,
    )
    support *= smooth(0.0095, 0.0150, clearance)
    midline = 1 - smooth(0.003, 0.0105, side)
    return np.column_stack((
        np.zeros_like(x),
        (0.0032 + 0.00035 * midline) * support,
        0.00092 * support,
    ))


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 7:
        raise ValueError(f"{source} needs the red-eyed tree frog GLB with face shape revision 7")
    rig = Rig(model, SPECIES)
    frame = skin_frame(model, rig.rest)
    body = next(mesh for mesh in model.doc["meshes"] if mesh["name"] == MUZZLE)
    for part in body["primitives"]:
        attrs = part["attributes"]
        openings = nasal_radius(model.accessor(attrs["TEXCOORD_0"])) < 0.40
        points = model.accessor(attrs["POSITION"]) + frame
        sculpt = partial(
            nose_height, center=points[openings].mean(axis=0), eye=rig.centers["FX_eye.R"],
        )
        deform_part(editor, body["name"], part, frame, sculpt)
    extras[REVISION] = 8
    editor.write(destination)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    refine(args.source, args.output)


if __name__ == "__main__":
    main()
