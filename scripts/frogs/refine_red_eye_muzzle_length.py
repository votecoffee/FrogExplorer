"""Lengthen the red-eyed tree frog's muzzle and soften its paired nostril rims."""

import argparse
from functools import partial
from pathlib import Path

import numpy as np

from refine_frog_contours import skin_frame, smooth
from refine_red_eye_face_shape import FACE_MESHES, REVISION, SPECIES, deform_part
from refine_red_eye_nares import MUZZLE, nasal_radius
from reshape_frogs import Editor, Rig


NARIS_ELEVATION = np.deg2rad(-3)


def shape_nares(points, radius, normals):
    x, y, _ = points.T
    delta = np.zeros_like(points)
    for sign in (-1, 1):
        side = x * sign > 0
        rim = side & (radius > 1.4) & (radius < 2.1)
        center = points[rim].mean(axis=0)
        axis = normals[rim].mean(axis=0)
        axis /= np.linalg.norm(axis)

        local = points - center
        distance = np.linalg.norm(local, axis=1)
        blend = side * (1 - smooth(0.0018, 0.0064, distance))
        blend *= smooth(0.0485, 0.052, y)
        depth = local @ axis
        tangent = local - depth[:, None] * axis

        # Narrow the opening and lower its mound together. The existing
        # pigment stays on the smaller rim and in the shallower recess.
        reduced = local - 0.25 * tangent
        reduced -= (0.00055 + 0.69 * depth)[:, None] * axis

        # Pitch the whole recess down into the leading surface of the nose.
        angle = np.arctan2(axis[1], axis[2]) - NARIS_ELEVATION
        above, ahead = reduced[:, 1:].T
        rotated = np.column_stack((
            reduced[:, 0],
            above * np.cos(angle) - ahead * np.sin(angle),
            above * np.sin(angle) + ahead * np.cos(angle),
        ))
        # Seat the whole opening inside the snout's slope. A broad
        # falloff carries the surrounding skin back with the rim.
        inset = side * (1 - smooth(0.0014, 0.0052, distance))
        inset *= smooth(0.0485, 0.052, y)
        aim = np.array((
            axis[0],
            axis[1] * np.cos(angle) - axis[2] * np.sin(angle),
            axis[1] * np.sin(angle) + axis[2] * np.cos(angle),
        ))
        delta += blend[:, None] * (rotated - local) - 0.0014 * inset[:, None] * aim
    return delta


def lengthen_muzzle(points, mesh, radius=None, normals=None):
    delta = shape_nares(points, radius, normals) if mesh == MUZZLE else np.zeros_like(points)
    z = points[:, 2] + delta[:, 2]

    # Use the same progression on the upper lip, jaw and oral tissue.
    # The jaw hinge and both eye attachments are behind the stretch.
    delta[:, 2] += 0.0052 * smooth(0.051, 0.070, z)
    return delta


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 10:
        raise ValueError(f"{source} needs the original red-eyed frog with face shape revision 10")
    frame = skin_frame(model, Rig(model, SPECIES).rest)
    for mesh in model.doc["meshes"]:
        name = mesh["name"]
        if not name.startswith(FACE_MESHES):
            continue
        for part in mesh["primitives"]:
            sculpt = lengthen_muzzle
            if name == MUZZLE:
                attrs = part["attributes"]
                sculpt = partial(
                    lengthen_muzzle,
                    radius=nasal_radius(model.accessor(attrs["TEXCOORD_0"])),
                    normals=model.accessor(attrs["NORMAL"]),
                )
            deform_part(editor, name, part, frame, sculpt)
    extras[REVISION] = 11
    editor.write(destination)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    refine(args.source, args.output)


if __name__ == "__main__":
    main()
