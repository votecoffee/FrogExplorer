"""Refine the red-eyed tree frog's muzzle, rear orbital shape, and blink texture."""

import argparse
from functools import partial
from pathlib import Path
from tempfile import TemporaryDirectory

import numpy as np
from scipy.spatial import cKDTree

from refine_frog_contours import skin_frame, smooth
from refine_frog_jaws import RED_JAW
from refine_frog_surfaces import Bake
from refine_red_eye_face_shape import FACE_MESHES, REVISION, SPECIES, deform_part
from refine_red_eye_jawline import THROAT
from refine_red_eye_nares import MUZZLE
from refine_red_eye_skin import BODY
from reshape_frogs import Editor, Rig


def head_contour(points, mesh, ears):
    x, y, z = points.T
    side = np.abs(x)
    front = smooth(0.0718, 0.0790, z)
    corner = smooth(0.001, 0.004, side) * (1 - smooth(0.006, 0.011, side))
    advance = front * (0.00057 + 0.00024 * corner) * (1 - smooth(0.006, 0.017, side))
    # Ease the center of both lip edges into the flatter front contour.
    tip_lift = 0.00018 * front * (1 - smooth(0.001, 0.007, side))
    tip_lift *= 1 - smooth(0.001, 0.005, np.abs(y - 0.0445))
    # Draw the leading lip in while bringing its shoulders forward.
    # Blend the tighter corners into the sides of both jaws.
    narrow = smooth(0.0675, 0.0793, z + advance) * (1 - smooth(0.0145, 0.023, side))
    # Tuck the wide side rolls of both lips into the muzzle. Keep this
    # field continuous through the seam into the moving lower jaw.
    lip_height = 0.0467 - 0.0025 * smooth(0.045, 0.077, z)
    lip_band = 1 - smooth(0.0022, 0.011, np.abs(y - lip_height))
    lip_length = smooth(0.031, 0.048, z) * (1 - smooth(0.071, 0.079, z))
    lip_tuck = 0.00305 * lip_band * lip_length * smooth(0.009, 0.020, side)
    inward = 0.34 * x * narrow + np.sign(x) * lip_tuck
    delta = np.column_stack((-inward, tip_lift, advance))
    if mesh == RED_JAW:
        # Taper the underside of the chin into the lower lip.
        chin = smooth(0.045, 0.063, z) * (1 - smooth(0.0402, 0.0457, y))
        delta[:, 1] += 0.00155 * chin
    if mesh == THROAT:
        # Seat the front of the throat inside the chin so its rim does
        # not form a second ledge across the mouth.
        throat_front = smooth(0.041, 0.062, z)
        delta[:, 1] += 0.00305 * throat_front * smooth(0.0345, 0.039, y)
        delta[:, 2] -= 0.0029 * smooth(0.048, 0.064, z)
    if mesh != MUZZLE:
        return delta

    # The upper muzzle slopes into the lip as a shallow wedge.
    slope = smooth(0.055, 0.069, z) * smooth(0.049, 0.055, y)
    delta[:, 1] -= 0.0011 * slope * (1 - smooth(0.013, 0.024, side))

    for center, normal in ears:
        same_side = x * np.sign(center[0]) > 0
        local = points - center
        radial = local - (local @ normal)[:, None] * normal
        radius = np.linalg.norm(radial, axis=1) / 0.0051
        cheek = same_side * smooth(0.023, 0.030, side)
        # Roll the tissue behind the eye into a broader, rounder mound,
        # and keep the ear disk as a shallow dome on its lower slope.
        rear = (1 - smooth(0.044, 0.048, z)) * smooth(0.0525, 0.0575, y)
        shoulder = np.hypot((y - 0.0611) / 0.0060, (z - 0.0415) / 0.0062)
        mound = 0.00204 * np.maximum(0, 1 - shoulder ** 2) ** 2 * rear
        ear = 0.00076 * np.maximum(0, 1 - radius ** 2) ** 2
        ear *= smooth(0.050, 0.0525, y) * (1 - smooth(0.041, 0.045, z))
        delta[:, 0] += np.sign(center[0]) * cheek * mound
        delta[:, 1] += 0.29 * cheek * mound
        delta += (cheek * ear)[:, None] * normal
    return delta


def ear_frames(model, frame, *, longitudinal_inset=0.0):
    body = next(mesh for mesh in model.doc["meshes"] if mesh["name"] == MUZZLE)
    attrs = body["primitives"][0]["attributes"]
    points = model.accessor(attrs["POSITION"]) + frame
    normals = model.accessor(attrs["NORMAL"])
    u, v = model.accessor(attrs["TEXCOORD_0"]).T
    u = (u - longitudinal_inset) / (1 - 2 * longitudinal_inset)
    angle = (1 - v) * 2 * np.pi
    # Recover the ear disk from the authored trunk UVs.
    along = (-0.083 + 0.156 * u + 0.036) / 0.00425
    side_angle = np.arctan2(np.sin(angle), np.abs(np.cos(angle)))
    vertical = (side_angle - 0.39 - 0.035 * along) / 0.31
    disk = np.hypot(along, vertical) < 0.42
    frames = []
    for sign in (-1, 1):
        core = disk & (sign * points[:, 0] > 0)
        direction = normals[core].mean(axis=0)
        frames.append((points[core].mean(axis=0), direction / np.linalg.norm(direction)))
    return frames


def blink_rgba(size):
    # Make a sparse, uneven network with the broader yellow branches
    # and clearer windows seen in the partially closed live eye.
    width, height = size
    rng = np.random.default_rng(22543)
    grid = np.stack(np.meshgrid(np.arange(8), np.arange(7)), axis=-1).reshape(-1, 2)
    seeds = (grid + rng.uniform(0.13, 0.87, grid.shape)) / [8, 7]
    seeds = seeds * 1.18 - 0.09
    u, v = np.meshgrid(np.linspace(0, 1, width), np.linspace(0, 1, height))
    x = u + 0.020 * np.sin(20 * v + 11 * u) + 0.010 * np.sin(37 * v - 8 * u)
    y = v + 0.019 * np.sin(17 * u - 9 * v) + 0.009 * np.sin(32 * u + 10 * v)
    values, closest = cKDTree(seeds).query(np.column_stack((x.ravel(), y.ravel())), k=2)
    separation = np.linalg.norm(seeds[closest[:, 1]] - seeds[closest[:, 0]], axis=1)
    distance = ((values[:, 1] ** 2 - values[:, 0] ** 2) / (2 * separation)).reshape(u.shape)
    width_factor = 0.94 + 0.23 * np.sin(11 * y + 6 * x)
    strands = 1 - smooth(0.0082, 0.0129, distance / width_factor)
    leading = smooth(0.978, 0.999, v) * 0.58
    strands = np.maximum(strands, leading)
    window = np.array([0.24, 0.15, 0.062, 0.18], dtype="f4")
    gold = np.array([0.91, 0.77, 0.40, 0.94], dtype="f4")
    return window + strands[:, :, None] * (gold - window)


# Reserve a matching fraction of each trunk map for a filtering gutter.
GUTTER_DIVISOR = 32


def inset_trunk_uv(editor, part):
    index = part["attributes"]["TEXCOORD_0"]
    uv = editor.original.accessor(index).copy()
    uv[:, 0] = (1 + GUTTER_DIVISOR * uv[:, 0]) / (GUTTER_DIVISOR + 2)
    editor.overwrite(index, uv, bounds=True)


def pad_trunk_maps(bake):
    # U runs from the nose to the rump. Repeat filtering at the endpoints
    # mixes those surfaces even though only the angular V axis is periodic.
    trunk = bake.doc["materials"][BODY]
    pbr = trunk["pbrMetallicRoughness"]
    color = pbr["baseColorTexture"]
    normal = trunk["normalTexture"]
    for entry in (color, normal, pbr["metallicRoughnessTexture"]):
        view = bake.image_view(entry)
        pixels = np.asarray(bake.model.image(view), dtype="f4") / 255
        width = pixels.shape[1]
        if width % GUTTER_DIVISOR:
            raise ValueError("Trunk map width is incompatible with the UV gutter")
        # The nose cap shares one U coordinate along its entire front.
        # Ease out stretched grain there, before the regular facial pebbles.
        if entry is color or entry is normal:
            u = (np.arange(width) + 0.5) / width
            band = u < 0.019
            grain = smooth(0.002, 0.019, u[band])[None, :, None]
            tip = np.median(pixels[:, :width // 64], axis=(0, 1))
            if entry is normal:
                tip = np.array([0.5, 0.5, 1.0])
            pixels[:, band] = tip + grain * (pixels[:, band] - tip)
        gutter = width // GUTTER_DIVISOR
        padded = np.pad(pixels, ((0, 0), (gutter, gutter), (0, 0)), mode="edge")
        bake.write_image(view, padded)


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 13:
        raise ValueError(f"{source} needs the original red-eyed frog with face shape revision 13")
    frame = skin_frame(model, Rig(model, SPECIES).rest)
    sculpt = partial(head_contour, ears=ear_frames(model, frame))
    for mesh in model.doc["meshes"]:
        name = mesh["name"]
        for part in mesh["primitives"]:
            if name.startswith(FACE_MESHES):
                deform_part(editor, name, part, frame, sculpt)
            if part["material"] == BODY:
                inset_trunk_uv(editor, part)
    extras[REVISION] = 14

    with TemporaryDirectory(prefix="red-eye-face-") as temporary:
        geometry = Path(temporary) / "head.glb"
        editor.write(geometry)
        bake = Bake(geometry)
        pad_trunk_maps(bake)
        material = next(m for m in bake.doc["materials"] if m["name"] == "Translucent nictitating membrane")
        entry = material["pbrMetallicRoughness"]["baseColorTexture"]
        view = bake.image_view(entry)
        bake.write_image(view, blink_rgba(bake.model.image(view).size))
        bake.save(destination)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    refine(args.source, args.output)


if __name__ == "__main__":
    main()
