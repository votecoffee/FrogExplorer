"""Bring the red-eyed tree frog's nostrils together and deepen their relief."""

import argparse
from functools import partial
from pathlib import Path

import numpy as np

from refine_frog_contours import MODELS, skin_frame, smooth
from refine_red_eye_face_shape import REVISION, SPECIES, deform_part
from reshape_frogs import Editor, Rig


MUZZLE = MODELS[SPECIES][0]
NARIS_SPACING_FRACTION = 0.316


def nasal_radius(uv):
    # Recover the loft coordinates used by the original muzzle sculpt and
    # pigment. The texture follows the sculpted recess when the skin moves.
    u, v = uv.T.astype(float)
    longitudinal = -0.083 + 0.156 * u
    angle = (1 - v) * 2 * np.pi
    arc = np.arctan2(np.sin(angle), np.abs(np.cos(angle)))
    across = (arc - 0.75) / 0.087
    length = (longitudinal + 0.074 + 0.00028 * across) / 0.00082
    return np.hypot(across, length)


def nasal_sculpt(points, _mesh, radius, normals, half_spacing):
    # Rest-space meters: +Y is up, +Z points toward the snout.
    x, y, z = points.T
    side = np.abs(x)
    bridge = smooth(0.055, 0.062, z) * (1 - smooth(0.069, 0.074, z))
    bridge *= smooth(0.0465, 0.050, y) * (1 - smooth(0.055, 0.061, y))
    bridge *= smooth(0.001, 0.011, side) * (1 - smooth(0.017, 0.031, side))
    delta = np.zeros_like(points)

    for sign in (-1, 1):
        same_side = sign * x > 0
        center = points[same_side & (radius < 0.40)].mean(axis=0)
        normal = normals[same_side & (radius > 1.4) & (radius < 2.1)].mean(axis=0)
        normal /= np.linalg.norm(normal)
        forward = np.array([0.0, 0.0, 1.0]) - normal * normal[2]
        forward /= np.linalg.norm(forward)
        delta[same_side, 0] += sign * (half_spacing - abs(center[0])) * bridge[same_side]

        # Lift the mound and enlarge the existing rim and recess together.
        # Stretch a little more along the snout so the opening reads as an oval.
        distance = np.linalg.norm(points - center, axis=1)
        local = same_side & (distance < 0.0053) & (y > 0.0465)
        relative = points[local] - center
        depth = relative @ normal
        tangent = relative - depth[:, None] * normal
        oval = 0.14 * tangent + 0.18 * (tangent @ forward)[:, None] * forward
        mound = 0.00088 + 0.62 * np.clip(depth, -0.0009, 0.0016)
        # Use physical distance for the falloff because the prior muzzle
        # passes stretched the loft grid unevenly near the opening.
        taper = (1 - smooth(0.00125, 0.0053, distance[local])) * smooth(0.0465, 0.0488, y[local])
        delta[local] += taper[:, None] * (mound[:, None] * normal + oval)

    return delta


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 6:
        raise ValueError(f"{source} needs the red-eyed tree frog GLB with face shape revision 6")
    rig = Rig(model, SPECIES)
    frame = skin_frame(model, rig.rest)
    eye_span = abs(rig.centers["FX_eye.R"][0] - rig.centers["FX_eye.L"][0])
    body = next(mesh for mesh in model.doc["meshes"] if mesh["name"] == MUZZLE)
    for part in body["primitives"]:
        attrs = part["attributes"]
        sculpt = partial(
            nasal_sculpt, radius=nasal_radius(model.accessor(attrs["TEXCOORD_0"])),
            normals=model.accessor(attrs["NORMAL"]),
            half_spacing=0.5 * NARIS_SPACING_FRACTION * eye_span,
        )
        deform_part(editor, body["name"], part, frame, sculpt)
    extras[REVISION] = 7
    editor.write(destination)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    refine(args.source, args.output)


if __name__ == "__main__":
    main()
