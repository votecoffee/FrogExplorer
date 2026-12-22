"""Bake rounded skin pebbles into the playable red-eyed tree frog's materials."""

import argparse
from itertools import product
from pathlib import Path

import moderngl
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt

from refine_frog_surfaces import Atlas, Bake, smooth
from refine_red_eye_orbital_cheek import COLLAR, MUZZLE
from refine_red_eye_skin import BODY, LIMBS, ORBIT, REVISION


LATTICE_SIZE = (61, 67, 73)
NEIGHBORS = tuple(np.array(offset, dtype="i4") for offset in product((-1, 0, 1), repeat=3))


def pebbles(points, pitch, seed):
    """Blend close-packed rounded domes and evaluate their surface gradients."""
    rng = np.random.default_rng(seed)
    seeds = rng.uniform(0.065, 0.935, (*LATTICE_SIZE, 3)).astype("f4")
    radii = rng.uniform(0.71, 0.91, LATTICE_SIZE).astype("f4")
    amplitudes = rng.uniform(0.66, 1.14, LATTICE_SIZE).astype("f4")
    scale = np.asarray(LATTICE_SIZE, dtype="i4")
    raised = np.empty(len(points), dtype="f4")
    gradients = np.zeros_like(points)

    # Work in blocks so a high-resolution bake does not need a full
    # atlas-sized array for each neighboring cell.
    for start in range(0, len(points), 131072):
        section = slice(start, start + 131072)
        position = points[section] / pitch
        lattice = np.floor(position).astype("i4")
        within = position - lattice.astype("f4")
        fourth = np.zeros(len(position), dtype="f4")
        slope = np.zeros_like(position)
        for offset in NEIGHBORS:
            cell = tuple(((lattice + offset) % scale).T)
            relative = seeds[cell] + offset.astype("f4") - within
            inverse_radius = 1 / np.square(radii[cell])
            dome = np.maximum(0, 1 - np.sum(relative * relative, axis=1) * inverse_radius)
            amplitude = amplitudes[cell]
            height = amplitude * np.square(dome)
            cube = height * height * height

            # The fourth-power blend joins nearby bases without losing
            # their individual rounded crowns. Differentiate the blend.
            fourth += cube * height
            slope += (cube * 4 * amplitude * dome * inverse_radius)[:, None] * relative
        height = np.sqrt(np.sqrt(fourth))
        raised[section] = height
        np.divide(
            slope, (pitch * height ** 3)[:, None],
            out=gradients[section], where=fourth[:, None] > 0,
        )
    return raised, gradients


def mapped_surface(bake, atlas, material, size, mesh, pitch, seed):
    points, normals, tangents = atlas.project(bake.model, material, size, 0, mesh_name=mesh)
    cover = points[:, :, 3] > 0.5
    if not cover.any():
        raise ValueError(f"No UV coverage for {mesh}")
    p, n, t = points[cover, :3], normals[cover, :3], tangents[cover]
    tangent = t[:, :3] - np.sum(t[:, :3] * n, axis=1, keepdims=True) * n
    tangent /= np.maximum(np.linalg.norm(tangent, axis=1, keepdims=True), 1e-8)
    bitangent = np.cross(n, tangent) * np.sign(t[:, 3:])
    height, gradient = pebbles(p, pitch, seed)
    slopes = -np.column_stack((
        np.sum(gradient * tangent, axis=1),
        np.sum(gradient * bitangent, axis=1),
    ))

    # Pad the raster so the filtered maps continue past the UV edges.
    distance, nearest = distance_transform_edt(~cover, return_indices=True)
    border = (~cover) & (distance <= 6)

    def pad(samples, fill):
        result = np.full(cover.shape + samples.shape[1:], fill, dtype="f4")
        result[cover] = samples
        result[border] = result[tuple(nearest[:, border])]
        return result

    face = smooth(0.024, 0.049, p[:, 2]) * smooth(0.040, 0.051, p[:, 1])
    return pad(height, 0.28), pad(slopes, 0), pad(face, 0)


def isolate_image(bake, entry, name):
    # The collar and limb materials have their own texture slots but used
    # to point to the same image as the lower lip and throat.
    doc = bake.doc
    texture = doc["textures"][entry["index"]]
    view = len(doc["bufferViews"])
    doc["bufferViews"].append({"buffer": 0, "byteLength": 0})
    texture["source"] = len(doc["images"])
    doc["images"].append({"bufferView": view, "mimeType": "image/png", "name": name})
    return view


def filter_map(values, size):
    if values.shape[1::-1] == size:
        return values
    pixels = np.rint(np.clip(values, 0, 1) * 255).astype("u1")
    image = Image.fromarray(pixels).resize(size, Image.Resampling.LANCZOS)
    return np.asarray(image, dtype="f4") / 255

def bake_maps(bake, material, size, crown, slopes, strength, gloss):
    mat = bake.doc["materials"][material]
    pbr = mat["pbrMetallicRoughness"]
    color_view = bake.image_view(pbr["baseColorTexture"])
    color = bake.model.image(color_view)
    color_size = color.size
    if color_size != size:
        color = color.resize(size, Image.Resampling.LANCZOS)
    rgb = np.asarray(color, dtype="f4") / 255
    r, g, b = rgb.transpose(2, 0, 1)
    green = smooth(0.055, 0.20, g - r) * smooth(0.06, 0.24, g - b)
    skin = smooth(0.105, 0.29, np.maximum.reduce((r, g, b)))
    strength = strength * skin * (0.60 + 0.40 * green)
    peak = smooth(0.23, 0.89, crown)
    tint = (crown - 0.32) * (0.11 + 0.095 * green) * strength
    bake.write_image(color_view, filter_map(rgb * (1 + tint[:, :, None]), color_size))

    normals = np.dstack((slopes * (0.000145 * strength[:, :, None]), np.ones_like(crown)))
    normals /= np.linalg.norm(normals, axis=-1, keepdims=True)
    packed = np.ones_like(normals)
    packed[:, :, 1] = 0.52 - strength * (0.035 + 0.146 * peak)

    normal = mat["normalTexture"]
    roughness = pbr["metallicRoughnessTexture"]
    if material == BODY:
        normal_view = bake.image_view(normal)
        roughness_view = bake.image_view(roughness)
    else:
        region = "Limb" if material == LIMBS else "Eyelid"
        normal_view = isolate_image(bake, normal, f"{region} pebble normals")
        roughness_view = isolate_image(bake, roughness, f"{region} pebble roughness")
    bake.write_image(normal_view, 0.5 + 0.5 * normals)
    bake.write_image(roughness_view, filter_map(packed, color_size))
    normal["scale"] = 1.0
    bake.light(material, (gloss, 0.24), rough=1.0)


def refine(source, destination):
    bake = Bake(source)
    extras = bake.doc["asset"]["extras"]
    if extras.get(REVISION) != 1:
        raise ValueError(f"{source} needs the red-eyed tree frog with skin texture revision 1")
    ctx = moderngl.create_standalone_context()
    atlas = Atlas(ctx, tangents=True)
    try:
        size = (2560, 1280)
        crown, slopes, face = mapped_surface(bake, atlas, BODY, size, MUZZLE, 0.00054, 7329)
        bake_maps(bake, BODY, size, crown, slopes, 0.69 + 0.39 * face, 0.085)

        size = (512, 512)
        crown, slopes, _ = mapped_surface(bake, atlas, ORBIT, size, COLLAR + "R", 0.00050, 7337)
        # Leave the innermost edge of the eyelid smooth next to the iris.
        v = (np.arange(size[1], dtype="f4") + 0.5) / size[1]
        strength = (0.18 + 0.87 * smooth(0.004, 0.044, v))[:, None]
        bake_maps(bake, ORBIT, size, crown, slopes, strength, 0.083)

        # The arms and legs share this atlas. Use the folded hind limb
        # as the bake reference so grain follows its changes in diameter.
        size = (1024, 512)
        crown, slopes, _ = mapped_surface(bake, atlas, LIMBS, size, "Continuous leg R", 0.00053, 7341)
        bake_maps(bake, LIMBS, size, crown, slopes, 0.82, 0.071)
    finally:
        atlas.program.release()
        ctx.release()

    extras[REVISION] = 2
    bake.save(destination)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    refine(args.source, args.output)


if __name__ == "__main__":
    main()
