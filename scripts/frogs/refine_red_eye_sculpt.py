
"""Shape the red-eyed tree frog's nose, cheeks, and rear socket joins."""

import argparse
from functools import partial
from pathlib import Path

import numpy as np

from refine_frog_contours import skin_frame, smooth
from refine_red_eye_face_shape import REVISION, SPECIES, deform_part
from refine_red_eye_nares import MUZZLE
from reshape_frogs import Editor, Rig, rounded_geometry


def rear_socket_join(points, eye):
    # Pull the back of the orbital shoulder in toward the head and leave
    # the edge beside the cornea seated on the existing globe and lids.
    x, y, z = points.T
    lateral = smooth(.024, .034, np.abs(x))
    rear = smooth(eye[2] - .018, eye[2] - .011, z)
    rear *= 1 - smooth(eye[2] - .0085, eye[2] - .004, z)
    vertical = smooth(eye[1] - .009, eye[1] - .003, y)
    vertical *= 1 - smooth(eye[1] + .004, eye[1] + .0085, y)
    taper = lateral * rear * vertical
    return np.column_stack((-.00205 * np.sign(x) * taper, -.00067 * taper, np.zeros_like(z)))


def face_contour(points, eye):
    x, y, z = points.T
    side = np.abs(x)
    sign = np.sign(x)
    delta = rear_socket_join(points, eye)

    # Raise the front of the bridge as one surface so the small recesses
    # ride with the skin. Ease into the lip below and the brow behind.
    roof = smooth(.054, .070, z) * (1 - smooth(.0095, .019, side))
    roof *= smooth(.0454, .0516, y)
    crown = 1 - smooth(.0035, .013, side)
    delta[:, 1] += (.00243 + .00035 * crown) * roof

    # Give the raised nose a short, straighter front with a small roll
    # at either corner. The lip contact stays behind and below this roll.
    tip = smooth(.0748, .0797, z) * smooth(.0467, .0504, y)
    shoulders = smooth(.0018, .0044, side) * (1 - smooth(.0066, .011, side))
    delta[:, 0] += .00066 * tip * shoulders * sign
    front_face = .00049 * shoulders + .00065 * (1 - smooth(.002, .008, side))
    delta[:, 2] += tip * front_face

    # Curve the lower cheek inward just above the lip, then taper the
    # concavity into the side of the nose before reaching the nostrils.
    lip_height = .0472 - .0023 * smooth(.047, .077, z)
    above_lip = y - lip_height
    cheek = smooth(.0006, .00375, above_lip) * (1 - smooth(.0050, .0103, above_lip))
    cheek *= smooth(.0475, .056, z) * (1 - smooth(.0695, .077, z))
    cheek *= smooth(.0095, .019, side)
    delta[:, 0] -= .00114 * sign * cheek
    return delta


def sculpt_muzzle(editor, parts, frame, sculpt):
    # Weld both sides of the existing lip UV seam during the shape pass
    # so the patch and the surrounding skin keep the same seating and shading.
    model = editor.original
    keys = ("POSITION", "NORMAL", "TANGENT")
    streams = [[model.accessor(p["attributes"][key]) for key in keys] for p in parts]
    counts = [len(stream[0]) for stream in streams]
    offsets = np.cumsum([0, *counts])
    faces = np.concatenate([
        model.accessor(part["indices"]).reshape(-1, 3).astype(np.int64) + start
        for part, start in zip(parts, offsets[:-1], strict=True)
    ])
    p, n, t = [np.concatenate(arrays) for arrays in zip(*streams, strict=True)]
    delta = sculpt(p + frame)
    moved, normals, tangents, (strength, attenuated) = rounded_geometry(p, p + delta, faces, n, t)
    if strength < 1.0 or attenuated:
        raise ValueError("The muzzle sculpt turned over a face")
    for part, lo, hi in zip(parts, offsets[:-1], offsets[1:], strict=True):
        for key, data in zip(keys, (moved, normals, tangents), strict=True):
            editor.overwrite(part["attributes"][key], data[lo:hi], bounds=key == "POSITION")


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 14 or extras.get("red_eye_lip_uv_revision") != 1:
        raise ValueError(f"{source} needs the toe and folded-rest frog with its center lip UV pass")
    rig = Rig(model, SPECIES)
    frame = skin_frame(model, rig.rest)
    eye = rig.centers["FX_eye.R"]

    def sculpt_socket(points, _name):
        return rear_socket_join(points, eye)

    for mesh in model.doc["meshes"]:
        name = mesh["name"]
        if name == MUZZLE:
            sculpt_muzzle(editor, mesh["primitives"], frame, partial(face_contour, eye=eye))
        elif name.startswith("Green orbital socket "):
            for part in mesh["primitives"]:
                deform_part(editor, name, part, frame, sculpt_socket)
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
