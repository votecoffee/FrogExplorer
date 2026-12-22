"""Bake photo-referenced pigments into four FrogExplorer meshes.

Requires NumPy, Pillow, SciPy, and ModernGL. Input and output are separate
directories. Skin and animation accessors, joints, and mesh topology are
carried through byte-for-byte. Photographs are observational references.
"""

import argparse
import io
import json
import struct
from pathlib import Path

import moderngl
import numpy as np
from frog_surface_gltf import Model
from PIL import Image
from scipy.ndimage import distance_transform_edt


def smooth(low, high, values):
    t = np.clip((values - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def mix(rgb, target, weight):
    weight = np.asarray(weight)[..., None]
    return rgb + weight * (np.asarray(target, dtype="f4") - rgb)


def noise3(x, y, z, scale, seed):
    """Repeatable 3D value noise that follows the skin across UV seams."""
    coordinates = [axis / scale + 24 for axis in (x, y, z)]
    shape = x.shape
    lattice = np.random.default_rng(seed).uniform(-1, 1, 32**3).astype("f4")
    low = [np.floor(axis).astype("i4") for axis in coordinates]
    fx, fy, fz = [smooth(0, 1, axis - lower) for axis, lower in zip(coordinates, low)]
    result = np.zeros(shape, dtype="f4")
    for i in range(2):
        for j in range(2):
            for k in range(2):
                index = ((low[0] + i) % 32 * 32 + (low[1] + j) % 32) * 32 + (
                    low[2] + k
                ) % 32
                result += (
                    lattice[index]
                    * (fx if i else 1 - fx)
                    * (fy if j else 1 - fy)
                    * (fz if k else 1 - fz)
                )
    return result


class Atlas:
    """Rasterize reference pose coordinates into the existing UV layout."""

    def __init__(self, ctx, *, tangents=False):
        self.ctx = ctx
        self.tangents = tangents
        define = "#define BAKE_TANGENTS 1" if tangents else ""
        self.program = ctx.program(
            vertex_shader="""
            #version 330
            """ + define + """
            in vec2 uv; in vec3 position; in vec3 normal;
            out vec3 p, n;
            #ifdef BAKE_TANGENTS
            in vec4 tangent; out vec4 t;
            #endif
            void main(){
                p=position; n=normal; gl_Position=vec4(uv*2.0-1.0,0,1);
                #ifdef BAKE_TANGENTS
                t=tangent;
                #endif
            }
            """,
            fragment_shader="""
            #version 330
            """ + define + """
            in vec3 p, n;
            layout(location=0) out vec4 position;
            layout(location=1) out vec4 normal;
            #ifdef BAKE_TANGENTS
            in vec4 t;
            layout(location=2) out vec4 tangent;
            #endif
            void main(){
                position=vec4(p,1); normal=vec4(normalize(n),1);
                #ifdef BAKE_TANGENTS
                tangent=t;
                #endif
            }
            """,
        )

    def project(self, model, material, size, channel, *, mesh_name=None):
        maps = [self.ctx.texture(size, 4, dtype="f4") for _ in range(2 + self.tangents)]
        fbo = self.ctx.framebuffer(maps)
        fbo.use()
        fbo.clear(0, 0, 0, 0)
        self.ctx.disable(moderngl.DEPTH_TEST)
        fields = ("2f 3f 3f", "uv", "position", "normal")
        if self.tangents:
            fields = (fields[0] + " 4f", *fields[1:], "tangent")
        surfaces = model.surfaces("Living_Idle", 0, mesh_name=mesh_name)
        for p, n, t, uv0, uv1, indices, mat in surfaces:
            if mat != material:
                continue
            uv = uv1 if channel == 1 else uv0
            attributes = (uv, p, n, t) if self.tangents else (uv, p, n)
            data = self.ctx.buffer(np.column_stack(attributes).astype("f4").tobytes())
            index = self.ctx.buffer(indices.astype("u4").tobytes())
            vao = self.ctx.vertex_array(self.program, [(data, *fields)], index)
            vao.render()
            vao.release()
            data.release()
            index.release()
        values = [
            np.frombuffer(tex.read(), dtype="f4").reshape(size[1], size[0], 4)
            for tex in maps
        ]
        fbo.release()
        for tex in maps:
            tex.release()
        return values


def whites(rgb, p, n):
    x, y, z = p.T
    side = abs(x)
    grain = noise3(x, y, z, 0.005, 42)
    green = smooth(0.018, 0.115, rgb[:, 1] - rgb[:, 0])
    light = (
        smooth(0.035, 0.055, y) * smooth(0.18, 0.93, n[:, 1]) + 0.1 * grain
    ) * green
    # A warm sage crown rolls into glaucous blue-green cheeks and flanks.
    rgb = mix(
        rgb, rgb * np.array([1.20, 1.12, 0.91]) + [0.041, 0.027, 0.012], light * 0.88
    )
    mantle = smooth(0.15, 0.80, grain) * green * 0.17
    rgb = mix(rgb, [0.37, 0.55, 0.40], mantle)
    throat = (1 - smooth(0.040, 0.047, y)) * smooth(0.028, 0.054, z)
    throat *= (1 - smooth(-0.41, 0.00, n[:, 1])) * (1 - smooth(0.040, 0.058, side))
    rgb = mix(rgb, [0.56, 0.42, 0.41], throat * 0.58)
    toe = (1 - smooth(0.007, 0.016, y)) * smooth(0.022, 0.038, side)
    rgb = mix(rgb, [0.64, 0.56, 0.49], toe * (1 - green * 0.73) * 0.33)
    # Keep the reference individual's lightly mottled skin.
    return rgb * (1 + 0.029 * noise3(x, y, z, 0.00125, 97)[:, None])


def bullfrog(rgb, p, n):
    x, y, z = p.T
    side = abs(x)
    cloud = noise3(x, y, z, 0.008, 93)
    grain = noise3(x, y, z, 0.0020, 34)
    # Yellow-green snout and cheeks, with warm olive into the darker back.
    face = (
        smooth(0.010, 0.054, z)
        * smooth(0.024, 0.038, y)
        * smooth(-0.64, -0.05, n[:, 1])
    )
    face_tint = rgb * np.array([1.34, 1.10, 0.80]) + [0.058, 0.035, 0]
    rgb = mix(rgb, face_tint, face * (0.81 + 0.13 * cloud))
    mouth = smooth(0.033, 0.058, z) * (1 - smooth(0.035, 0.042, y))
    mouth *= smooth(0.021, 0.028, y) * smooth(-0.59, -0.08, n[:, 1])
    rgb = mix(rgb, [0.61, 0.53, 0.27], mouth * 0.37)
    # The folded thigh and calf run on opposing diagonals in the resting pose.
    # Warp their separate pigment bands before blending with the mottled skin.
    rear_leg = smooth(0.029, 0.046, side) * (1 - smooth(-0.005, 0.012, z))
    thigh = smooth(0.019, 0.028, y) * smooth(0.04, 0.70, n[:, 1])
    calf_phase = (-1.05 * z + 0.55 * side) / 0.0109 + 0.16 * cloud
    thigh_phase = (z + 0.63 * side) / 0.0125 + 0.17 * cloud
    calf_bands = smooth(0.23, 0.63, np.sin(2 * np.pi * calf_phase))
    thigh_bands = smooth(0.08, 0.60, np.sin(2 * np.pi * thigh_phase))
    bars = (calf_bands * (1 - thigh) + thigh_bands * thigh) * rear_leg
    bars *= smooth(0.0035, 0.012, y) * (0.83 + 0.17 * grain)
    rgb = mix(rgb, [0.225, 0.206, 0.123], bars * 0.51)
    back = smooth(0.028, 0.049, y) * (1 - smooth(0.012, 0.040, z))
    freckles = smooth(0.38, 0.71, grain + 0.36 * cloud) * back
    return mix(rgb, [0.19, 0.23, 0.13], freckles * 0.22)


def american_toad(rgb, p, n):
    x, y, z = p.T
    side = abs(x)
    coarse = noise3(x, y, z, 0.008, 19)
    spots = noise3(x + 0.001 * coarse, y, z, 0.0034, 120)
    upper = smooth(0.019, 0.052, y) * smooth(-0.46, 0.22, n[:, 1])
    warm = rgb * np.array([1.06, 1.015, 0.98]) + [0.021, 0.009, 0.006]
    rgb = mix(rgb, warm, upper * (0.51 + 0.32 * coarse))
    # Dark pigment around raised warts. Existing skin normals carry the relief.
    bright = rgb @ np.array([0.30, 0.59, 0.11])
    dark_rims = (1 - smooth(0.255, 0.56, bright)) * upper
    rgb = mix(rgb, [0.145, 0.126, 0.118], dark_rims * 0.64)
    wart_pigment = smooth(0.37, 0.73, spots + 0.26 * coarse) * upper
    rgb = mix(rgb, [0.49, 0.275, 0.165], wart_pigment * 0.23)
    flank = (
        smooth(0.018, 0.043, side)
        * smooth(0.007, 0.029, y)
        * smooth(-0.53, -0.05, n[:, 1])
    )
    flank_spots = smooth(0.34, 0.59, spots + 0.21 * coarse) * flank
    rgb = mix(rgb, [0.174, 0.144, 0.132], flank_spots * 0.58)
    # Speckling on the pale breast and front flanks, concentrated toward throat.
    ventral = (1 - smooth(-0.58, -0.04, n[:, 1])) * smooth(0.016, 0.033, y)
    ventral *= smooth(-0.047, -0.009, z) * (1 - smooth(0.035, 0.053, side))
    throat = smooth(0.006, 0.042, z)
    cluster = smooth(0.12, 0.52, spots + coarse * 0.45)
    rgb = mix(rgb, [0.174, 0.145, 0.132], cluster * ventral * (0.46 + 0.27 * throat))
    # Bone ridge and nearby parotoid stay distinct in reference views.
    gland = np.exp(
        -(((side - 0.023) / 0.009) ** 2)
        - ((y - 0.074) / 0.011) ** 2
        - ((z - 0.017) / 0.014) ** 2
    )
    rgb = mix(rgb, rgb * np.array([1.10, 0.98, 0.87]), gland * 0.39)
    return rgb


def red_highlight(rgb, body=False):
    r, g, b = rgb.transpose(2, 0, 1)
    green = smooth(0.06, 0.20, g - r) * (1 - smooth(0.01, 0.13, b - g))
    green_color = rgb * np.array([1.29, 1.085, 0.96]) + [0.012, 0.009, 0]
    result = mix(rgb, green_color, green)
    if not body:
        return result
    u, v = np.meshgrid(
        np.linspace(0, 1, rgb.shape[1], dtype="f4"),
        np.linspace(1, 0, rgb.shape[0], dtype="f4"),
    )
    dorsal = np.sin(v * 2 * np.pi)
    # Uneven cream bars on a blue-violet flank, from the Costa Rican and
    # Panamanian reference animals. Both sides share an anatomical base
    # pattern, with deliberately different bends and bar endpoints.
    side = np.cos(2 * np.pi * v)
    flank_top = 0.19 + 0.022 * np.sin(u * 47 + 0.5 * side)
    flank = smooth(-0.71, -0.52, dorsal) * (
        1 - smooth(flank_top - 0.09, flank_top + 0.04, dorsal)
    )
    flank *= smooth(0.43, 0.49, u) * (1 - smooth(0.88, 0.97, u))
    blue = np.empty_like(rgb)
    depth = smooth(-0.65, 0.19, dorsal)
    blue[:] = [0.197, 0.268, 0.525]
    blue += depth[:, :, None] * np.array([0.035, 0.026, 0.076], dtype="f4")
    bars = np.zeros_like(u)
    for start, width, bend, end in (
        (0.505, 0.022, -0.051, -0.54),
        (0.590, 0.029, 0.045, -0.62),
        (0.693, 0.024, -0.061, -0.45),
        (0.786, 0.030, 0.051, -0.64),
        (0.882, 0.029, 0.064, -0.51),
    ):
        down = 1 - smooth(-0.63, 0.19, dorsal)
        axis = (
            start
            + bend * down
            + (0.013 * side) * down
            + 0.011 * np.sin(down * 5.4 + start * 60)
        )
        taper = smooth(end - 0.08, end + 0.21, dorsal)
        half = width * (0.45 + 0.55 * taper)
        bar = (1 - smooth(half * 0.73, half * 1.10, abs(u - axis))) * taper
        bars = np.maximum(bars, bar)
    crest = np.exp(-(((dorsal - (flank_top + 0.008)) / 0.047) ** 2))
    crest *= smooth(0.45, 0.51, u) * (1 - smooth(0.86, 0.95, u))
    result = mix(result, mix(blue, [0.85, 0.735, 0.34], bars * 0.92), flank * 0.96)
    return mix(result, [0.86, 0.76, 0.37], crest * 0.77)


def ear(rgb, white):
    width, height = rgb.shape[1], rgb.shape[0]
    u, v = np.meshgrid(
        np.linspace(-1, 1, width, dtype="f4"), np.linspace(-1, 1, height, dtype="f4")
    )
    radius = np.sqrt(u * u + v * v)
    membrane = 1 - smooth(0.69, 0.94, radius)
    edge = np.exp(-(((radius - 0.88) / 0.105) ** 2))
    if white:
        membrane_center = np.exp(-(((u + 0.13) / 0.73) ** 2) - ((v + 0.20) / 0.72) ** 2)
        rgb = mix(rgb, [0.42, 0.29, 0.30], membrane * 0.62)
        rgb = mix(rgb, [0.30, 0.22, 0.22], membrane_center * membrane * 0.28)
        rgb = mix(
            rgb, [0.55, 0.64, 0.57], edge * (0.45 + 0.19 * smooth(-0.35, 0.70, v))
        )
    else:
        rgb = mix(rgb, [0.46, 0.38, 0.23], membrane * 0.23)
        rgb = mix(rgb, [0.60, 0.58, 0.36], edge * 0.45)
    return rgb


def paint_projected(rgb, atlas, model, material, channel, paint):
    points, normals = atlas.project(
        model, material, (rgb.shape[1], rgb.shape[0]), channel
    )
    cover = points[:, :, 3] > 0.5
    if not cover.any():
        raise ValueError(f"No UV coverage for {model.path.name} material {material}")
    output = rgb.copy()
    output[cover] = paint(rgb[cover], points[cover][:, :3], normals[cover][:, :3])
    # Carry the written pigment past the triangle boundary to keep distant mips clean.
    distance, nearest = distance_transform_edt(~cover, return_indices=True)
    margin = (~cover) & (distance <= 4)
    output[margin] = output[tuple(nearest[:, margin])]
    return output


class Bake:
    def __init__(self, path):
        self.model = Model(path)
        self.doc = self.model.doc
        self.changed_images = {}

    def texture(self, material, field, edit):
        entry = self.doc["materials"][material]["pbrMetallicRoughness"][field]
        view = self.image_view(entry)
        source = self.model.image(view)
        rgb = edit(np.asarray(source, dtype="f4") / 255, entry.get("texCoord", 0))
        self.write_image(view, rgb)

    def image_view(self, entry):
        image = self.doc["textures"][entry["index"]]["source"]
        return self.doc["images"][image]["bufferView"]

    def write_image(self, view, rgb):
        encoded = io.BytesIO()
        Image.fromarray(np.rint(np.clip(rgb, 0, 1) * 255).astype("u1")).save(
            encoded, format="PNG", compress_level=6
        )
        self.changed_images[view] = encoded.getvalue()

    def light(self, material, coat, rough=None, specular=None):
        m = self.doc["materials"][material]
        ext = m.setdefault("extensions", {})
        coat_ext = ext.setdefault("KHR_materials_clearcoat", {})
        coat_ext["clearcoatFactor"], coat_ext["clearcoatRoughnessFactor"] = coat
        if rough is not None:
            m["pbrMetallicRoughness"]["roughnessFactor"] = rough
        if specular is not None:
            ext.setdefault("KHR_materials_specular", {})["specularFactor"] = specular

    def save(self, out):
        payload = bytearray()
        for index, view in enumerate(self.doc["bufferViews"]):
            start = view.get("byteOffset", 0)
            data = self.changed_images.get(
                index, self.model.data[start : start + view["byteLength"]]
            )
            view["byteOffset"] = len(payload)
            view["byteLength"] = len(data)
            payload.extend(data)
            payload.extend(b"\0" * (-len(payload) % 4))
        self.doc["buffers"][0]["byteLength"] = len(payload)
        header = json.dumps(self.doc, separators=(",", ":")).encode()
        header += b" " * (-len(header) % 4)
        total = 28 + len(header) + len(payload)
        with out.open("wb") as stream:
            stream.write(
                struct.pack("<4sIII4s", b"glTF", 2, total, len(header), b"JSON")
            )
            stream.write(header)
            stream.write(struct.pack("<I4s", len(payload), b"BIN\0"))
            stream.write(payload)


def refine(input_path, output_path, atlas):
    bake = Bake(input_path)
    name = input_path.stem
    if name == "red_eye_original":
        for i in (3, 5, 8):
            bake.texture(
                i,
                "baseColorTexture",
                lambda rgb, _uv, body=i == 8: red_highlight(rgb, body),
            )
            bake.light(i, (0.095, 0.255), rough=0.91)
        bake.light(4, (0.10, 0.26), rough=0.96)
        bake.light(10, (0.31, 0.09), rough=0.19)
    else:
        profiles = {
            "whites": (2, 3, 5, whites),
            "bullfrog": (0, 1, 5, bullfrog),
            "american_toad": (0, None, None, american_toad),
        }
        body, tympanum, eye_skin, paint = profiles[name]
        bake.texture(
            body,
            "baseColorTexture",
            lambda rgb, uv: paint_projected(rgb, atlas, bake.model, body, uv, paint),
        )
        if name == "whites":

            def warm_iris(rgb, _uv):
                iris = smooth(0.09, 0.40, rgb[:, :, 0])
                return mix(
                    rgb,
                    rgb * np.array([1.19, 1.05, 0.92]) + [0.045, 0.009, 0.005],
                    iris * 0.76,
                )

            bake.texture(4, "baseColorTexture", warm_iris)
            for i in (body, eye_skin):
                bake.light(i, (0.23, 0.24), rough=0.87, specular=0.93)
            bake.light(4, (0.33, 0.088), rough=0.135)
            bake.light(tympanum, (0.11, 0.34), specular=0.73)
        elif name == "bullfrog":
            for i in (body, eye_skin):
                bake.light(i, (0.14, 0.22), rough=0.88, specular=0.94)
            bake.light(tympanum, (0.12, 0.24), specular=0.78)
        else:
            bake.light(body, (0.012, 0.48), rough=1.0, specular=0.40)
        if tympanum is not None:
            bake.texture(
                tympanum,
                "baseColorTexture",
                lambda rgb, _uv: ear(rgb, name == "whites"),
            )
    bake.save(output_path)
    print(f"{output_path} ({output_path.stat().st_size:,} bytes)", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument(
        "species",
        nargs="*",
        default=["whites", "red_eye_original", "bullfrog", "american_toad"],
    )
    args = parser.parse_args()
    if args.input.resolve() == args.output.resolve():
        parser.error("Use a separate output directory")
    args.output.mkdir(parents=True, exist_ok=True)
    atlas = Atlas(moderngl.create_standalone_context())
    for species in args.species:
        filename = species + ".glb"
        refine(args.input / filename, args.output / filename, atlas)


if __name__ == "__main__":
    main()
