"""Bake photo-referenced skin maps for the playable red-eyed tree frog."""

import argparse
from pathlib import Path

import moderngl
import numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates

from refine_frog_surfaces import Atlas, Bake, mix, noise3, smooth
from refine_red_eye_face_shape import REVISION as FACE_REVISION
from refine_red_eye_orbital_cheek import MUZZLE


REVISION = "red_eye_skin_texture_revision"
JAW, LIMBS, DIGITS, ORBIT, THROAT, BODY = 0, 3, 4, 5, 6, 8


def texture_grid(size, cells):
    width, height = size
    columns, rows = cells
    u = (np.arange(width, dtype="f4") + 0.5) * (columns / width)
    v = (np.arange(height, dtype="f4") + 0.5) * (rows / height)
    return np.broadcast_arrays(u[None, :], v[:, None])


def mottling(size, cells, rng):
    u, v = texture_grid(size, cells)
    values = rng.uniform(-1, 1, cells[::-1]).astype("f4")
    return map_coordinates(values, (v, u), order=3, mode="grid-wrap")


def skin_fields(size, cells, seed):
    """Create shallow, irregular skin grains and broader pigment variation."""
    rng = np.random.default_rng(seed)
    width, height = size
    columns, rows = cells
    u, v = texture_grid(size, cells)
    left, top = np.floor(u).astype("i4"), np.floor(v).astype("i4")
    jitter = rng.uniform(0.03, 0.97, (2, rows, columns)).astype("f4")
    nearest = np.full((height, width), np.inf, dtype="f4")
    for dv in (-1, 0, 1):
        for du in (-1, 0, 1):
            i, j = left + du, top + dv
            dx, dy = jitter[:, j % rows, i % columns]
            distance = (u - i - dx) ** 2 + (v - j - dy) ** 2
            np.minimum(nearest, distance, out=nearest)
    # The small grains have soft crowns with varied spacing and height.
    grain = np.exp(-nearest * 5.1)
    micro = mottling(size, (columns * 2, rows * 2), rng)
    cloud = mottling(size, (max(5, columns // 14), max(4, rows // 14)), rng)
    broad = mottling(size, (max(4, columns // 33), max(3, rows // 33)), rng)
    relief = gaussian_filter(grain * (0.84 + 0.22 * cloud) + 0.11 * micro, 0.62, mode="wrap")
    return relief, cloud, broad


def trunk_detail(bake, atlas, size, channel):
    """Project the fine detail in 3D so it stays round on the pinched nose UVs."""
    points, normals, tangents = atlas.project(bake.model, BODY, size, channel, mesh_name=MUZZLE)
    cover = points[:, :, 3] > 0.5
    if not cover.any():
        raise ValueError("Missing trunk UV coverage")
    p, n, t = points[cover, :3], normals[cover, :3], tangents[cover]
    u = t[:, :3] - np.sum(t[:, :3] * n, axis=1, keepdims=True) * n
    u /= np.maximum(1e-8, np.linalg.norm(u, axis=1, keepdims=True))
    v = np.cross(n, u) * np.sign(t[:, 3:])
    distance, near = distance_transform_edt(~cover, return_indices=True)
    border = (~cover) & (distance <= 6)

    def raster(values, fill=0.0):
        result = np.full(cover.shape + values.shape[1:], fill, dtype="f4")
        result[cover] = values
        result[border] = result[tuple(near[:, border])]
        return result

    def grains(position):
        x, y, z = position.T
        fine = noise3(x, y, z, 0.00046, 598)
        return smooth(-0.50, 0.64, fine)

    grain = raster(grains(p), fill=0.42)
    cloud = raster(noise3(*p.T, 0.0037, 600))
    broad = raster(noise3(*p.T, 0.0094, 601))
    step = 0.00010
    slopes = np.column_stack([
        (grains(p - direction * step) - grains(p + direction * step)) * (0.000035 / (2 * step))
        for direction in (u, v)
    ])
    return (grain, cloud, broad), raster(slopes)

def shade(rgb, fields, material):
    grain, cloud, broad = fields
    r, g, b = rgb.transpose(2, 0, 1)
    green = smooth(0.055, 0.19, g - r) * smooth(0.16, 0.36, g)
    blue = smooth(0.03, 0.19, b - g) * smooth(0.09, 0.24, b - r)
    pale = smooth(0.39, 0.68, np.minimum(r, g)) * (1 - blue)
    if material == DIGITS:
        orange = rgb * [0.93, 0.98, 1.10] + [0.017, 0.028, 0.036]
        orange += broad[:, :, None] * [0.042, 0.026, 0.007]
        return orange * (1 + 0.055 * cloud + 0.080 * (grain - 0.42))[:, :, None]

    # Color stays independent of lighting. Preserve the dark nares, mouth
    # pigment, and the placement of the blue and cream flank markings.
    leaf = rgb * [0.83, 0.98, 0.88] + [0.132, 0.048, 0.050]
    leaf += broad[:, :, None] * [0.034, 0.027, 0.011]
    leaf += cloud[:, :, None] * [0.023, 0.019, 0.007]
    if material == BODY:
        ax = (np.arange(rgb.shape[1], dtype="f4") + 0.5) / rgb.shape[1]
        leaf += (1 - smooth(0.16, 0.44, ax))[None, :, None] * [0.022, 0.012, 0.004]
    pigment = mix(rgb, leaf, green)
    indigo = rgb * [0.77, 0.85, 0.88] + [0.029, 0.022, 0.045]
    indigo += cloud[:, :, None] * [0.009, 0.011, 0.016]
    pigment = mix(pigment, indigo, blue * 0.86)
    cream = rgb * [0.90, 0.88, 0.99] + [0.066, 0.064, 0.033]
    cream += broad[:, :, None] * [0.017, 0.014, 0.011]
    pigment = mix(pigment, cream, pale * (1 - green))
    detail = 0.064 * (grain - 0.42) + 0.024 * cloud
    return pigment * (1 + detail * np.maximum.reduce([green, blue, pale]))[:, :, None]


def relief_maps(bake, material, fields, span=None, height=None, slopes=None):
    grain, cloud, broad = fields
    pbr = bake.doc["materials"][material]["pbrMetallicRoughness"]
    normal = bake.doc["materials"][material]["normalTexture"]
    mr = pbr["metallicRoughnessTexture"]

    # Derivatives run along texture U and V respectively. The tangent-space
    # slopes have a physical scale independent of the atlas pixel density.
    if slopes is None:
        rows, columns = grain.shape
        du = np.roll(grain, 1, axis=1) - np.roll(grain, -1, axis=1)
        dv = np.roll(grain, 1, axis=0) - np.roll(grain, -1, axis=0)
        slopes = np.stack((du * (columns / (2 * span[0])), dv * (rows / (2 * span[1]))), axis=-1)
        slopes *= height
    xyz = np.dstack((slopes, np.ones_like(grain)))
    xyz /= np.linalg.norm(xyz, axis=-1, keepdims=True)
    bake.write_image(bake.image_view(normal), 0.5 + 0.5 * xyz)

    # Fine-scale breakup varies the highlight across moist skin without
    # adding baked shine to the albedo.
    packed = np.ones_like(xyz)
    packed[:, :, 1] = 0.492 + 0.060 * cloud + 0.035 * broad + 0.090 * (grain - 0.42)
    bake.write_image(bake.image_view(mr), packed)


def refine(source, destination):
    bake = Bake(source)
    extras = bake.doc["asset"]["extras"]
    if extras.get(FACE_REVISION) != 9 or REVISION in extras:
        raise ValueError(f"{source} needs the original red-eyed frog with face revision 9 and its prior skin")

    entry = bake.doc["materials"][BODY]["pbrMetallicRoughness"]["baseColorTexture"]
    size = bake.model.image(bake.image_view(entry)).size
    ctx = moderngl.create_standalone_context()
    atlas = Atlas(ctx, tangents=True)
    try:
        fields, slopes = trunk_detail(bake, atlas, size, entry.get("texCoord", 0))
    finally:
        atlas.program.release()
        ctx.release()
    bake.texture(BODY, "baseColorTexture", lambda rgb, _uv: shade(rgb, fields, BODY))
    relief_maps(bake, BODY, fields, slopes=slopes)

    for material, cells, seed, span, height in (
        (LIMBS, (192, 115), 583, (0.091, 0.061), 0.000047),
        (DIGITS, (65, 78), 585, (0.027, 0.028), 0.000026),
        (ORBIT, (83, 44), 587, None, None),
        (THROAT, (106, 87), 589, None, None),
        (JAW, (110, 80), 591, None, None),
    ):
        entry = bake.doc["materials"][material]["pbrMetallicRoughness"]["baseColorTexture"]
        size = bake.model.image(bake.image_view(entry)).size
        fields = skin_fields(size, cells, seed)
        bake.texture(material, "baseColorTexture", lambda rgb, _uv: shade(rgb, fields, material))
        if span is not None:
            relief_maps(bake, material, fields, span, height)

    # The jaw, orbital skin and throat share the limb detail maps with
    # individual normal and roughness scaling.
    for material, scale, rough, coat in (
        (BODY, 1.0, 1.0, 0.047),
        (LIMBS, 0.90, 0.96, 0.045),
        (DIGITS, 0.75, 0.98, 0.065),
        (ORBIT, 0.56, 0.98, 0.042),
        (THROAT, 0.88, 1.00, 0.036),
        (JAW, 0.65, 1.00, 0.037),
    ):
        bake.doc["materials"][material]["normalTexture"]["scale"] = scale
        bake.light(material, (coat, 0.29), rough=rough)

    extras[REVISION] = 1
    bake.save(destination)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    refine(args.source, args.output)


if __name__ == "__main__":
    main()
