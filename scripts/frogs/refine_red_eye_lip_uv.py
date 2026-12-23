
"""Give the red-eyed tree frog's front lip a two-dimensional skin map."""

import argparse
from pathlib import Path
from tempfile import TemporaryDirectory

import numpy as np
from scipy.ndimage import map_coordinates
from scipy.spatial import cKDTree

from refine_frog_contours import skin_frame
from refine_frog_surfaces import Bake, smooth
from refine_red_eye_blink_and_contour import GUTTER_DIVISOR
from refine_red_eye_face_shape import REVISION, SPECIES
from refine_red_eye_nares import MUZZLE
from refine_red_eye_pebbles import pebbles
from reshape_frogs import Editor, Rig, normalized


# Put the small planar island well inside the leading texture gutter.
# The normalized scale accounts for the two-to-one trunk maps.
ATLAS_ORIGIN = np.array([.0136, .231])
ATLAS_SCALE = np.array([3.10, 6.59])
LIP_CENTER_Y = .0469


def unwrap_cap(editor):
    model = editor.original
    mesh_index = next(index for index, mesh in enumerate(model.doc["meshes"]) if mesh["name"] == MUZZLE)
    part, = model.doc["meshes"][mesh_index]["primitives"]
    attrs = part["attributes"]
    uv = model.accessor(attrs["TEXCOORD_0"])
    indices = model.accessor(part["indices"])
    triangles = indices.reshape(-1, 3)

    # The original loft ended with one ring of constant U. Every triangle
    # of the cap has all three corners on that ring.
    first_u = 1 / (GUTTER_DIVISOR + 2)
    cap = np.isclose(uv[:, 0], first_u)[triangles].all(axis=1)
    if not cap.any() or part.get("targets"):
        raise ValueError("Expected the original front cap and a rigid head surface")
    for surface in model.doc["meshes"]:
        for other in surface["primitives"]:
            if other["material"] == part["material"]:
                surface_uv = model.accessor(other["attributes"]["TEXCOORD_0"])
                if np.any(surface_uv[:, 0] < first_u - 1e-6):
                    raise ValueError("The front lip UV island would overlap another surface")
    rim, local = np.unique(triangles[cap], return_inverse=True)
    local = local.reshape(-1, 3)
    frame = skin_frame(model, Rig(model, SPECIES).rest)
    points = model.accessor(attrs["POSITION"])[rim] + frame
    cap_plane = np.column_stack((points[:, 1] - LIP_CENTER_Y, -points[:, 0]))
    cap_uv = ATLAS_ORIGIN + cap_plane * ATLAS_SCALE
    if cap_uv[:, 0].min() <= .002 or cap_uv[:, 0].max() >= first_u - .006:
        raise ValueError("Lip texture island needs more gutter clearance")

    # Split only the UV seam. The new surface has the original triangles,
    # positions, shading normals and skin weights.
    remaining = triangles[~cap].reshape(-1, 1)
    padded = np.zeros_like(indices)
    padded[:len(remaining)] = remaining
    editor.overwrite(part["indices"], padded)
    accessor = editor.doc["accessors"][part["indices"]]
    accessor["count"] = len(remaining)
    accessor.pop("min", None)
    accessor.pop("max", None)
    new_attrs = {}
    for name, index in attrs.items():
        data = model.accessor(index)[rim]
        kind = model.doc["accessors"][index]["type"]
        if name == "TEXCOORD_0":
            data = cap_uv
        elif name == "TANGENT":
            n = model.accessor(attrs["NORMAL"])[rim]
            u = np.array([0., 1., 0.]) - n[:, 1:2] * n
            data = np.column_stack((normalized(u), np.ones(len(rim))))
        dtype = "<u2" if name == "JOINTS_0" else "<f4"
        new_attrs[name] = editor.append(data, kind, dtype=dtype, target=34962,
                                        bounds=name == "POSITION")
    indices_index = editor.append(local.reshape(-1, 1), "SCALAR", dtype="<u2", target=34963)
    editor.doc["meshes"][mesh_index]["primitives"].append({
        "attributes": new_attrs,
        "indices": indices_index,
        "material": part["material"],
        "mode": part.get("mode", 4),
    })
    return part["material"], points, uv[rim], cap_uv


def samples(rgb, uv):
    # Texture row and column centers use the same convention as the bake.
    height, width = rgb.shape[:2]
    coords = np.vstack((uv[:, 1] * height - .5, uv[:, 0] * width - .5))
    return np.column_stack([
        map_coordinates(channel, coords, order=1, mode="grid-wrap")
        for channel in np.moveaxis(rgb, -1, 0)
    ])


def paint_cap(bake, material, rim, rim_uv, cap_uv):
    mat = bake.doc["materials"][material]
    pbr = mat["pbrMetallicRoughness"]
    boundary = cKDTree(rim[:, :2])
    mid_z = np.mean(rim[:, 2])
    maps = (
        ("color", pbr["baseColorTexture"]),
        ("normal", mat["normalTexture"]),
        ("roughness", pbr["metallicRoughnessTexture"]),
    )
    for kind, texture in maps:
        view = bake.image_view(texture)
        rgb = np.asarray(bake.model.image(view), dtype="f4") / 255
        height, width = rgb.shape[:2]
        pad = np.array([3, 4])
        lo = np.floor(cap_uv.min(axis=0) * [width, height]).astype(int) - pad
        hi = np.ceil(cap_uv.max(axis=0) * [width, height]).astype(int) + pad
        if lo[0] < 0 or hi[0] >= width * (.027):
            raise ValueError("Lip texture would encroach on the trunk UVs")
        cols, rows = np.meshgrid(np.arange(lo[0], hi[0]), np.arange(lo[1], hi[1]))
        uv = np.stack(((cols + .5) / width, (rows + .5) / height), axis=-1)
        plane = ((uv - ATLAS_ORIGIN) / ATLAS_SCALE).reshape(-1, 2)
        xy = np.column_stack((-plane[:, 1], plane[:, 0] + LIP_CENTER_Y))
        distance, nearest = boundary.query(xy, k=4)
        weights = 1 / (distance**2 + .00012**2)
        weights /= weights.sum(axis=1, keepdims=True)
        original = samples(rgb, rim_uv)
        edge = np.sum(original[nearest] * weights[:, :, None], axis=1)
        z = np.full(len(xy), mid_z)
        blend = smooth(.00009, .00039, distance[:, 0])

        # Reuse the trunk's pebble field. Increasing U runs up the lip
        # and increasing V runs across it toward the frog's left.
        grain, gradient = pebbles(np.column_stack((xy, z)), .00054, 7329)
        if kind == "color":
            painted = edge * (1 + .080 * blend * (grain - .32))[:, None]
        elif kind == "normal":
            strength = .000072 * blend
            slopes = np.column_stack((-gradient[:, 1], gradient[:, 0]))
            n = np.column_stack((slopes * strength[:, None], np.ones(len(xy))))
            painted = .5 + .5 * normalized(n)
        else:
            painted = edge.copy()
            painted[:, 1] += blend * (.030 - .064 * smooth(.23, .89, grain))
        rgb[lo[1]:hi[1], lo[0]:hi[0]] = painted.reshape((*rows.shape, 3))
        bake.write_image(view, rgb)


def refine(source, destination):
    editor = Editor(source)
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 14 or extras.get("red_eye_rest_revision") != 1:
        raise ValueError(f"{source} needs the toe and folded-rest revision")
    if extras.get("red_eye_lip_uv_revision"):
        raise ValueError(f"{source} already has the front lip UV island")
    material, points, rim_uv, cap_uv = unwrap_cap(editor)
    extras["red_eye_lip_uv_revision"] = 1
    with TemporaryDirectory() as temp:
        geometry = Path(temp) / "lip_uv.glb"
        editor.write(geometry)
        bake = Bake(geometry)
        paint_cap(bake, material, points, rim_uv, cap_uv)
        bake.save(destination)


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
