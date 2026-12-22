"""Round the original red-eyed tree frog's snout and lower its nasal bridge."""

import argparse
from pathlib import Path

import numpy as np

from refine_frog_contours import MODELS, skin_frame, smooth
from reshape_frogs import Editor, Rig, rounded_geometry


SPECIES = "red_eye_original"
FACE_MESHES = (
    MODELS[SPECIES][0], "Articulated jaw and recessed oral floor", "Articulated tongue",
    "Recessed curved palate", "Mouth commissure ", "Soft mouth corner ",
)
REVISION = "red_eye_face_shape_revision"


def face_delta(points):
    # Rest-space meters: +Y is up, +Z points toward the snout.
    x, y, z = points.T
    side = np.abs(x)
    snout = smooth(0.052, 0.072, z)
    shoulder = smooth(0.004, 0.026, side)
    above_lip = smooth(0.045, 0.062, y)
    nasal_slope = smooth(0.046, 0.070, z)
    # Leave the bony orbital margins high and lower the bridge between them.
    bridge = smooth(0.034, 0.052, z) * (1 - smooth(0.056, 0.071, z))
    bridge *= (1 - smooth(0.005, 0.027, side)) * smooth(0.052, 0.064, y)
    lip = 1 - smooth(0.047, 0.057, y)
    return np.column_stack((
        -0.095 * x * snout,
        -0.0073 * nasal_slope * above_lip - 0.0048 * bridge + 0.0007 * snout * lip,
        -snout * (0.0013 + 0.0013 * shoulder + 0.0010 * above_lip),
    ))


def deform_part(editor, mesh_name, part, frame):
    model = editor.original
    attrs = part["attributes"]
    p, n = (model.accessor(attrs[key]) for key in ("POSITION", "NORMAL"))
    t = model.accessor(attrs["TANGENT"]) if "TANGENT" in attrs else None
    triangles = model.accessor(part["indices"]).reshape(-1, 3)

    def deform(position, normal, tangent):
        moved, normals, tangents, (strength, attenuated) = rounded_geometry(
            position, position + face_delta(position + frame), triangles, normal, tangent,
        )
        if strength < 1.0 or attenuated:
            raise ValueError(f"{mesh_name} has an unstable face deformation")
        return moved, normals, tangents

    if not face_delta(p + frame).any():
        return
    moved, normal, tangent = deform(p, n, t)
    editor.overwrite(attrs["POSITION"], moved, bounds=True)
    editor.overwrite(attrs["NORMAL"], normal)
    if t is not None:
        editor.overwrite(attrs["TANGENT"], tangent)

    # The closed mouth and the full-gape targets need the same sculpt so
    # their lips still meet cleanly over the existing jaw motion.
    for target in part.get("targets", ()):
        shape_p = p + model.accessor(target["POSITION"])
        shape_n = n + model.accessor(target["NORMAL"]) if "NORMAL" in target else n
        shape_t = t.copy() if t is not None else None
        if "TANGENT" in target:
            shape_t[:, :3] += model.accessor(target["TANGENT"])
        target_p, target_n, target_t = deform(shape_p, shape_n, shape_t)
        editor.overwrite(target["POSITION"], target_p - moved, bounds=True)
        if "NORMAL" in target:
            editor.overwrite(target["NORMAL"], target_n - normal)
        if "TANGENT" in target:
            editor.overwrite(target["TANGENT"], target_t[:, :3] - tangent[:, :3])


def refine(source, destination):
    editor = Editor(source)
    extras = editor.doc["asset"]["extras"]
    if extras.get("frog_jaw_revision") != 1 or REVISION in extras:
        raise ValueError(f"{source} needs the original post-jaw red-eyed tree frog GLB")
    rig = Rig(editor.original, SPECIES)
    frame = skin_frame(editor.original, rig.rest)
    for mesh in editor.original.doc["meshes"]:
        if mesh["name"].startswith(FACE_MESHES):
            for part in mesh["primitives"]:
                deform_part(editor, mesh["name"], part, frame)
    extras[REVISION] = 1
    editor.write(destination)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    refine(args.source, args.output)


if __name__ == "__main__":
    main()
