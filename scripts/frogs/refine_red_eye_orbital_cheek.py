"""Fit the skin behind the red-eyed tree frog's eye to its tympanum."""

import argparse
from functools import partial
from pathlib import Path

import numpy as np

from refine_frog_contours import MODELS, skin_frame, smooth
from refine_frog_faces import orbital_frames
from refine_red_eye_face_shape import REVISION, SPECIES, deform_part
from reshape_frogs import Editor, Rig


MUZZLE = MODELS[SPECIES][0]
COLLAR = "Green orbital socket "


def cheek(points, mesh, orbits):
    x, y, z = points.T
    if mesh.startswith(COLLAR):
        center, outward, right, up, _ = orbits[mesh[-1]]
        relative = points - center
        radial = (relative @ right)[:, None] * right + (relative @ up)[:, None] * up
        radius = np.linalg.norm(radial, axis=1)
        depth = relative @ outward
        rear = smooth(0.001, 0.008, center[2] - z)
        wing = rear * smooth(0.005, 0.0084, radius) * (1 - smooth(-0.002, 0.0004, depth))
        # Taper the back of the collar into the cheek. The moving lid and
        # the full corneal attachment rim remain outside this field.
        return -wing[:, None] * (0.062 * radial + 0.00040 * outward)

    # Roll the cheek skin outward and down through the existing ear disk.
    # Its UVs and shallow relief move together from the crown to the side.
    side = np.abs(x)
    sign = np.sign(x)
    eye = orbits["R"][0]
    clearance = np.hypot(y - eye[1], z - eye[2])
    along = smooth(0.021, 0.031, z) * (1 - smooth(0.039, 0.049, z))
    roll = -0.190 * along * smooth(0.015, 0.027, side) * smooth(0.0465, 0.0575, y)
    roll *= smooth(0.0065, 0.012, clearance)
    lateral, height = side - 0.012, y - 0.055
    rolled_x = lateral * np.cos(roll) - height * np.sin(roll) + 0.012
    rolled_y = lateral * np.sin(roll) + height * np.cos(roll) + 0.055

    # A thin crease arcs from the back of the orbit across the top of the
    # tympanum, turning down into the cheek behind it.
    level = 0.0528 + 0.0075 * smooth(0.024, 0.038, z) - 0.0005 * smooth(0.039, 0.047, z)
    fold = np.exp(-((rolled_y - level) / 0.00205) ** 2)
    fold *= smooth(0.023, 0.031, z) * (1 - smooth(0.040, 0.047, z))
    fold *= smooth(0.023, 0.030, rolled_x)
    radius = np.hypot((rolled_y - 0.0557) / 0.0038, (z - 0.0359) / 0.0042)
    border = np.exp(-((radius - 1.02) / 0.25) ** 2)
    border *= along * smooth(0.0465, 0.050, y)
    border *= smooth(0.025, 0.031, rolled_x) * (1 - smooth(0.054, 0.0575, rolled_y))
    return np.column_stack((
        sign * (rolled_x - side + 0.00055 * fold - 0.00026 * border),
        rolled_y - y + 0.00012 * fold,
        np.zeros_like(z),
    ))


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 3:
        raise ValueError(f"{source} needs the red-eyed tree frog GLB with face shape revision 3")
    rig = Rig(model, SPECIES)
    frame = skin_frame(model, rig.rest)
    sculpt = partial(cheek, orbits=orbital_frames(rig.centers, SPECIES))
    for mesh in model.doc["meshes"]:
        if mesh["name"] == MUZZLE or mesh["name"].startswith(COLLAR):
            for part in mesh["primitives"]:
                deform_part(editor, mesh["name"], part, frame, sculpt)
    extras[REVISION] = 4
    editor.write(destination)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    refine(args.source, args.output)


if __name__ == "__main__":
    main()
