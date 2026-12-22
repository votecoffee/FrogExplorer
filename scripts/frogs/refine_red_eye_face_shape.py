"""Shape the original red-eyed tree frog's muzzle from live reference photographs."""

import argparse
from pathlib import Path

import numpy as np

from refine_frog_contours import MODELS, skin_frame, smooth
from reshape_frogs import Editor, Rig, rounded_geometry


SPECIES = "red_eye_original"
FACE_MESHES = (
    MODELS[SPECIES][0], "Articulated jaw and recessed oral floor", "Articulated tongue",
    "Gular breathing sac", "Recessed curved palate", "Mouth commissure ", "Soft mouth corner ",
)
EYE_MESHES = ("Green orbital socket ", "Red corneal surface ", "Lower nictitating membrane ")
EYE_LIFT = 0.0022
REVISION = "red_eye_face_shape_revision"


def facial_sculpt(points, name):
    # Rest-space meters: +Y is up, +Z points toward the snout.
    x, y, z = points.T
    side = np.abs(x)
    # Slope the forehead into the nasal bridge and roll the ridge just
    # in front of each orbit into the sides of the snout.
    roof = 0.0568 - 0.52 * (z - 0.052)
    excess = np.maximum(0, y - roof)
    between_eyes = 1 - smooth(0.012, 0.026, side)
    in_front_of_eyes = smooth(0.053, 0.061, z)
    bridge = smooth(0.036, 0.048, z) * (
        between_eyes + (1 - between_eyes) * in_front_of_eyes
    )
    flatten = 0.66 * bridge * excess * smooth(0.0, 0.004, excess)
    cheek_roll = smooth(0.049, 0.059, z) * (1 - smooth(0.063, 0.072, z))
    cheek_roll *= smooth(0.007, 0.018, side) * (1 - smooth(0.023, 0.031, side))
    cheek_roll *= 0.0014 * smooth(0.046, 0.054, y)

    # In dorsal view, the lip ends in a broad arc. Roll the nose's
    # central projection back as its sides approach the leading edge.
    end = smooth(0.061, 0.071, z)
    outer_tip = smooth(0.002, 0.013, side)
    lip = 1 - smooth(0.0445, 0.053, y)
    lip_lift = 0.0021 * smooth(0.048, 0.071, z) * lip
    chin = 0.0015 * smooth(0.033, 0.053, z) * (1 - smooth(0.036, 0.044, y))
    orbit = np.zeros_like(y)
    if name == MODELS[SPECIES][0]:
        orbit = EYE_LIFT * smooth(0.014, 0.025, side) * smooth(0.043, 0.050, y)
        orbit *= smooth(0.026, 0.038, z) * (1 - smooth(0.056, 0.066, z))
    return np.column_stack((
        x * (0.16 * end * lip - 0.10 * in_front_of_eyes * (1 - lip)),
        lip_lift + chin - flatten - cheek_roll + orbit,
        end * (-0.0015 + 0.0028 * outer_tip),
    ))


def deform_part(editor, mesh_name, part, frame, sculpt=facial_sculpt):
    model = editor.original
    attrs = part["attributes"]
    p, n = (model.accessor(attrs[key]) for key in ("POSITION", "NORMAL"))
    t = model.accessor(attrs["TANGENT"]) if "TANGENT" in attrs else None
    triangles = model.accessor(part["indices"]).reshape(-1, 3)

    def deform(position, normal, tangent, delta):
        moved, normals, tangents, (strength, attenuated) = rounded_geometry(
            position, position + delta, triangles, normal, tangent,
        )
        if strength < 1.0 or attenuated:
            raise ValueError(f"{mesh_name} has an unstable face deformation")
        return moved, normals, tangents

    delta = sculpt(p + frame, mesh_name)
    if not delta.any():
        return
    moved, normal, tangent = deform(p, n, t, delta)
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
        target_p, target_n, target_t = deform(
            shape_p, shape_n, shape_t, sculpt(shape_p + frame, mesh_name),
        )
        editor.overwrite(target["POSITION"], target_p - moved, bounds=True)
        if "NORMAL" in target:
            editor.overwrite(target["NORMAL"], target_n - normal)
        if "TANGENT" in target:
            editor.overwrite(target["TANGENT"], target_t[:, :3] - tangent[:, :3])


def raise_eyes(editor, rig):
    # Rebind the paired eye and lid pivots together so the existing blink
    # rotations still seat the membrane across the cornea.
    rig.moves.fill(0)
    for stem in ("FX_eye", "Lid"):
        for side in ("L", "R"):
            rig.moves[rig.nodes[f"{stem}.{side}"], 1] = EYE_LIFT
    rig.new_rest = rig.rest.copy()
    rig.new_rest[:, :3, 3] += rig.moves
    rig.apply(editor)


def refine(source, destination):
    editor = Editor(source)
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 1:
        raise ValueError(f"{source} needs the red-eyed tree frog GLB with face shape revision 1")
    rig = Rig(editor.original, SPECIES)
    frame = skin_frame(editor.original, rig.rest)
    raise_eyes(editor, rig)
    for mesh in editor.original.doc["meshes"]:
        if mesh["name"].startswith(FACE_MESHES):
            for part in mesh["primitives"]:
                deform_part(editor, mesh["name"], part, frame)
        elif mesh["name"].startswith(EYE_MESHES):
            for part in mesh["primitives"]:
                index = part["attributes"]["POSITION"]
                position = editor.original.accessor(index)
                editor.overwrite(index, position + (0, EYE_LIFT, 0), bounds=True)
    extras[REVISION] = 2
    editor.write(destination)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    refine(args.source, args.output)


if __name__ == "__main__":
    main()
