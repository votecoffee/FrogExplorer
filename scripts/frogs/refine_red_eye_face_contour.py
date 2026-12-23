"""Blend the red-eyed tree frog's cheeks into its snout and seat the nares in the skin."""

import argparse
from functools import partial
from pathlib import Path

import numpy as np

from refine_frog_contours import skin_frame, smooth
from refine_red_eye_face_shape import REVISION, SPECIES
from refine_red_eye_lip_uv import GUTTER_DIVISOR
from refine_red_eye_nares import MUZZLE, nasal_radius
from refine_red_eye_sculpt import sculpt_muzzle
from reshape_frogs import Editor, Rig


def shape_face(points, centers):
    x, y, z = points.T
    side = np.abs(x)
    delta = np.zeros_like(points)
    # Soften the diagonal hollow in front of each lower eyelid. The band
    # directly above the lip keeps its slight inward turn.
    cheek = smooth(.0485, .054, z) * (1 - smooth(.062, .071, z))
    cheek *= smooth(.010, .018, side)
    hollow_height = .0512 - .0005 * smooth(.054, .068, z)
    hollow = np.exp(-((y - hollow_height) / .0026) ** 2)
    shoulder = np.exp(-((y - hollow_height - .0048) / .0035) ** 2)
    above_lip = smooth(.0475, .0502, y)
    delta[:, 0] = np.sign(x) * cheek * above_lip * (.00180 * hollow - .00048 * shoulder)

    # Ease the shoulder of the nasal bridge into the upper cheek.
    bridge_side = smooth(.008, .013, side) * (1 - smooth(.017, .024, side))
    bridge_side *= smooth(.059, .065, z) * (1 - smooth(.0715, .077, z))
    delta[:, 1] += .00048 * bridge_side * smooth(.053, .056, y)

    for center in centers:
        local = points - center
        distance = np.linalg.norm(local, axis=1)
        taper = 1 - smooth(.0022, .0049, distance)
        taper *= smooth(.0493, .0525, y)
        # Unpinch the horizontal slit while retaining a small forward-facing
        # opening. Seat the surrounding hood and raise the recess floor.
        open_slit = .00024 * np.tanh(local[:, 1] / .00043)
        lower_hood = .00074 * smooth(.00030, .0020, local[:, 1])
        delta[:, 1] += (open_slit - lower_hood) * taper
        delta[:, 0] -= .16 * local[:, 0] * taper
        axis = np.array([np.sign(center[0]) * .39, -.052, .92])
        axis /= np.linalg.norm(axis)
        depth = local @ axis
        softening = .00020 * (1 - smooth(.0004, .0015, distance))
        softening -= .16 * depth
        delta += (softening * taper)[:, None] * axis
    return delta


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 15 or extras.get("red_eye_lip_uv_revision") != 1:
        raise ValueError(f"{source} needs the video-guided snout and the center-lip UV pass")
    frame = skin_frame(model, Rig(model, SPECIES).rest)
    mesh = next(mesh for mesh in model.doc["meshes"] if mesh["name"] == MUZZLE)
    attributes = mesh["primitives"][0]["attributes"]
    points = model.accessor(attributes["POSITION"]) + frame
    uv = model.accessor(attributes["TEXCOORD_0"]).copy()
    uv[:, 0] = ((GUTTER_DIVISOR + 2) * uv[:, 0] - 1) / GUTTER_DIVISOR
    opening = nasal_radius(uv) < .4
    centers = [
        points[(side * points[:, 0] > 0) & opening].mean(axis=0)
        for side in (-1, 1)
    ]
    sculpt_muzzle(editor, mesh["primitives"], frame, partial(shape_face, centers=centers))
    extras[REVISION] = 16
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
