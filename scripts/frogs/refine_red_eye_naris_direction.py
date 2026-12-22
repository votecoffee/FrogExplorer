"""Aim the original red-eyed tree frog's nostril openings toward the snout tip."""

import argparse
from functools import partial
from pathlib import Path

import numpy as np

from refine_frog_contours import skin_frame, smooth
from refine_red_eye_face_shape import REVISION, SPECIES, deform_part
from refine_red_eye_nares import MUZZLE, nasal_radius
from reshape_frogs import Editor, Rig


NARIS_ELEVATION = np.deg2rad(19)


def forward_nares(points, _mesh, radius, normals):
    x, y, _ = points.T
    delta = np.zeros_like(points)
    for sign in (-1, 1):
        side = x * sign > 0
        surround = side & (radius > 1.4) & (radius < 2.1)
        center = points[surround].mean(axis=0)
        normal = normals[surround].mean(axis=0)
        pitch = np.arctan2(normal[1], normal[2]) - NARIS_ELEVATION

        # Tip the rim and the hollow as a unit near the opening. The
        # rotation is sagittal, so the paired openings keep their spacing.
        relative = points - center
        distance = np.linalg.norm(relative, axis=1)
        blend = (1 - smooth(0.0020, 0.0080, distance)) * side
        blend *= smooth(0.047, 0.0505, y)
        angle = pitch * blend
        _, above, ahead = relative.T
        cosine = np.cos(angle) - 1
        sine = np.sin(angle)
        delta[:, 1] += above * cosine - ahead * sine
        # Bring the turned rim onto the leading slope so the tip does
        # not mask the opening in a level view.
        delta[:, 2] += above * sine + ahead * cosine + 0.00105 * blend
    return delta


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 9:
        raise ValueError(f"{source} needs the original red-eyed frog with face shape revision 9")
    rig = Rig(model, SPECIES)
    frame = skin_frame(model, rig.rest)
    body = next(mesh for mesh in model.doc["meshes"] if mesh["name"] == MUZZLE)
    for part in body["primitives"]:
        attrs = part["attributes"]
        sculpt = partial(
            forward_nares, radius=nasal_radius(model.accessor(attrs["TEXCOORD_0"])),
            normals=model.accessor(attrs["NORMAL"]),
        )
        deform_part(editor, MUZZLE, part, frame, sculpt)
    extras[REVISION] = 10
    editor.write(destination)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    refine(args.source, args.output)


if __name__ == "__main__":
    main()
