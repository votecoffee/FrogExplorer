"""Raise the red-eyed tree frog's eyes and fit the skin below the lower eyelids."""

import argparse
from functools import partial
from pathlib import Path

import numpy as np

from refine_frog_contours import skin_frame, smooth
from refine_frog_faces import orbital_frames, rebind_eyes
from refine_red_eye_face_shape import EYE_MESHES, REVISION, SPECIES, deform_part
from refine_red_eye_orbital_cheek import COLLAR, MUZZLE
from reshape_frogs import Editor, Rig


EYE_RISE = np.array([0.0, 0.0029, 0.0])


def orbital_skin(points, mesh, orbits):
    x, y, z = points.T
    delta = np.zeros_like(points)
    collar = mesh.startswith(COLLAR)
    for side in (mesh[-1],) if collar else orbits:
        center, outward, right, up, rise = orbits[side]
        across, height, depth = ((points - center) @ np.stack((right, up, outward)).T).T
        radius = np.hypot(across, height)
        lower = smooth(0.0006, 0.0060, -height)
        if collar:
            # Draw the broad lower shoulder into the cheek. Keep the
            # front rim fitted to the cornea and the translucent lid.
            shoulder = lower * smooth(0.0051, 0.0082, radius)
            shoulder *= 1 - smooth(-0.0021, 0.00065, depth)
            radial = across[:, None] * right + height[:, None] * up
            delta += rise - shoulder[:, None] * (0.084 * radial + 0.00072 * outward)

            # Roll a thin lip at the front, just outside the eye's edge.
            # Do not carry that relief back onto the side of the socket.
            margin = lower * smooth(0.0061, 0.00845, radius)
            margin *= smooth(-0.00125, 0.00085, depth)
            delta += margin[:, None] * (0.112 * radial + 0.00122 * outward)
            continue

        # Shift the seat of the eye into the higher brow. Fade below the
        # socket before reaching the upper lip or the corners of the mouth.
        facial_side = smooth(0.016, 0.026, x * np.sign(center[0]))
        above_lip = smooth(0.0465, 0.0512, y)
        seat = (1 - smooth(0.0092, 0.0180, radius)) * smooth(-0.014, -0.0050, depth)
        delta += (seat * facial_side * above_lip)[:, None] * rise

        # Roll the cheek away from the lower eyelid in one continuous
        # slope so the cheek does not form a second raised border.
        edge = smooth(0.0050, 0.0084, radius) * (1 - smooth(0.0100, 0.0182, radius))
        edge *= 1 - smooth(0.056, 0.064, z)
        crown = np.maximum(depth - 0.0017, 0)
        blend = lower * edge * facial_side * above_lip
        delta -= (0.62 * crown * blend)[:, None] * outward
    return delta


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 11:
        raise ValueError(f"{source} needs the original red-eyed frog with face shape revision 11")
    rig = Rig(model, SPECIES)
    frame = skin_frame(model, rig.rest)
    orbits = {
        side: (*orbit[:-1], EYE_RISE)
        for side, orbit in orbital_frames(rig.centers, SPECIES).items()
    }
    rebind_eyes(editor, rig.rest, rig.nodes, orbits, SPECIES)
    sculpt = partial(orbital_skin, orbits=orbits)
    for mesh in model.doc["meshes"]:
        name = mesh["name"]
        for part in mesh["primitives"]:
            if name == MUZZLE or name.startswith(COLLAR):
                deform_part(editor, name, part, frame, sculpt)
            elif name.startswith(EYE_MESHES):
                index = part["attributes"]["POSITION"]
                # Pure translation keeps every blink morph delta intact.
                editor.overwrite(index, model.accessor(index) + EYE_RISE, bounds=True)
    extras[REVISION] = 12
    editor.write(destination)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    refine(args.source, args.output)


if __name__ == "__main__":
    main()
