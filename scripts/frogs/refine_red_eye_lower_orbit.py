"""Shape the lower eyelid and cheek of the original red-eyed tree frog."""

import argparse
from functools import partial
from pathlib import Path

import numpy as np

from refine_frog_contours import skin_frame, smooth
from refine_frog_faces import orbital_frames
from refine_red_eye_face_shape import REVISION, SPECIES, deform_part
from refine_red_eye_orbital_cheek import COLLAR, MUZZLE
from reshape_frogs import Editor, Rig


def lower_orbit(points, mesh, orbits):
    x, y, z = points.T
    collar = mesh.startswith(COLLAR)
    delta = np.zeros_like(points)
    for side in (mesh[-1],) if collar else orbits:
        center, outward, right, up, _ = orbits[side]
        across, height, depth = ((points - center) @ np.stack((right, up, outward)).T).T
        radius = np.hypot(across, height)
        below_eye = smooth(0.0008, 0.0065, -height)
        if collar:
            # Round the shoulder behind the lower lid and leave the front
            # edge where it seats against the cornea and moving membrane.
            shoulder = below_eye * smooth(0.0055, 0.0085, radius)
            shoulder *= 1 - smooth(-0.0025, 0.0006, depth)
            radial = across[:, None] * right + height[:, None] * up
            delta -= shoulder[:, None] * (0.034 * radial + 0.00030 * outward)
            continue

        # The cheek rises in front of the lower lid on the existing mesh.
        # Set back that crown and ease it into the surrounding cheek skin.
        arc = smooth(0.0050, 0.0085, radius) * (1 - smooth(0.0090, 0.0170, radius))
        cheek = below_eye * arc * smooth(0.0450, 0.0507, y)
        cheek *= smooth(0.018, 0.027, x * np.sign(center[0]))
        cheek *= smooth(0.0375, 0.0445, z) * (1 - smooth(0.053, 0.062, z))
        raised = np.maximum(depth - 0.00185, 0.0)
        delta -= (0.66 * raised * cheek)[:, None] * outward
    return delta


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 8:
        raise ValueError(f"{source} needs the red-eyed tree frog GLB with face shape revision 8")
    rig = Rig(model, SPECIES)
    frame = skin_frame(model, rig.rest)
    sculpt = partial(lower_orbit, orbits=orbital_frames(rig.centers, SPECIES))
    for mesh in model.doc["meshes"]:
        if mesh["name"] == MUZZLE or mesh["name"].startswith(COLLAR):
            for part in mesh["primitives"]:
                deform_part(editor, mesh["name"], part, frame, sculpt)
    extras[REVISION] = 9
    editor.write(destination)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    refine(args.source, args.output)


if __name__ == "__main__":
    main()
