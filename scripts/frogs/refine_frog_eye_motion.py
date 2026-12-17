"""Animate eye retraction and the red-eyed tree frog's nictitating membrane."""

import argparse
import io
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.interpolate import LinearNDInterpolator
from scipy.spatial import ConvexHull, cKDTree
from scipy.spatial.transform import Rotation

from refine_frog_contours import MODELS, skin_frame, smooth
from refine_frog_faces import orbital_frames
from refine_frog_muzzles import orbit_landmarks
from reshape_frogs import Editor, Rig, normalized, rounded_geometry


SPECIES = ("whites", "red_eye_original")
SIDES = ("L", "R")
MEMBRANE_STAGES = 10


def track_map(editor, node):
    for clip in editor.doc["animations"]:
        yield clip, {
            c["target"]["path"]: c
            for c in clip["channels"] if c["target"]["node"] == node
        }


def replace_sampler(editor, clip, channel, values, kind):
    old = clip["samplers"][channel["sampler"]]
    channel["sampler"] = len(clip["samplers"])
    clip["samplers"].append({
        **old, "output": editor.append(values, kind),
    })


def restore_white_globes(editor, rig, bind_frame):
    model = editor.original
    orbits = orbit_landmarks(model, "whites", bind_frame, rig.centers)
    for side, (mesh, _, outward, _, height, _) in orbits.items():
        node = rig.nodes[f"FX_eye.{side}"]
        lid = rig.nodes[f"FX_lid.{side}"]
        pivot = rig.rest[node, :3, 3]
        surface = np.concatenate([
            model.accessor(part["attributes"]["POSITION"]) + bind_frame
            for part in model.doc["meshes"][mesh]["primitives"]
        ])
        front_radius = np.max((surface - pivot) @ outward)
        # Keep the anterior surface at the authored depth, but put the globe
        # behind the lid by translating it into the orbit instead of collapsing it.
        body_space = np.linalg.solve(
            rig.rest[rig.parents[node], :3, :3], outward * front_radius + 0.0009 * height
        )
        lid_direction = np.linalg.solve(
            rig.rest[rig.parents[lid], :3, :3], 0.00136 * outward + 0.00036 * height
        )
        for clip, tracks in track_map(editor, node):
            scale_track = clip["samplers"][tracks["scale"]["sampler"]]
            values = model.accessor(scale_track["output"])
            extra = 0.84 * np.maximum(1 - values[:, 0], 0.)
            if extra.max() < 0.0001:
                continue
            translation_track = clip["samplers"][tracks["translation"]["sampler"]]
            translation = model.accessor(translation_track["output"])
            start = model.accessor(scale_track["input"]).ravel()
            end = model.accessor(translation_track["input"]).ravel()
            relief = np.interp(end, start, extra)
            replace_sampler(editor, clip, tracks["scale"], values + extra[:, None], "VEC3")
            replace_sampler(
                editor, clip, tracks["translation"],
                translation - relief[:, None] * body_space, "VEC3",
            )

            lid_channel = next(
                c for c in clip["channels"] if c["target"] == {"node": lid, "path": "translation"}
            )
            sampler = clip["samplers"][lid_channel["sampler"]]
            prior = model.accessor(sampler["output"])
            original_time = model.accessor(sampler["input"]).ravel()
            times = np.union1d(start, original_time)
            if sampler.get("interpolation", "LINEAR") == "STEP" and np.ptp(prior, axis=0).max() > 1e-7:
                raise ValueError("Expected a stationary or smooth lid pivot in the White's clips")
            positions = np.column_stack([
                np.interp(times, original_time, values) for values in prior.T
            ])
            blink = np.interp(times, start, extra / (0.84 * 0.90))
            positions -= smooth(0.17, 0.96, blink)[:, None] * lid_direction
            lid_channel["sampler"] = len(clip["samplers"])
            clip["samplers"].append({
                "input": editor.append(times[:, None], "SCALAR", bounds=True),
                "output": editor.append(positions, "VEC3"),
                "interpolation": "LINEAR",
            })


def seat_white_lids(editor, rig, bind_frame):
    model = editor.original
    mesh = next(m for m in model.doc["meshes"] if m["name"] == MODELS["whites"][0])
    part = next(p for p in mesh["primitives"] if p["material"] == 2)
    attrs = part["attributes"]
    positions = model.accessor(attrs["POSITION"])
    normals = model.accessor(attrs["NORMAL"])
    tangents = model.accessor(attrs["TANGENT"])
    joints = model.accessor(attrs["JOINTS_0"])
    weights = model.accessor(attrs["WEIGHTS_0"])
    face = model.accessor(part["indices"]).reshape(-1, 3)
    bind = positions + bind_frame
    skin = model.doc["skins"][0]["joints"]
    offset = np.zeros_like(bind)
    for side in SIDES:
        lid = f"FX_lid.{side}"
        support = (weights * (joints == skin.index(rig.nodes[lid]))).sum(axis=1)
        # Keep the dressed lid close to the orbital contour as it closes.
        offset -= 0.085 * smooth(0.33, 0.92, support)[:, None] * (bind - rig.centers[lid])
    shaped, normal, tangent, _ = rounded_geometry(positions, positions + offset, face, normals, tangents)
    editor.overwrite(attrs["POSITION"], shaped, bounds=True)
    editor.overwrite(attrs["NORMAL"], normal)
    editor.overwrite(attrs["TANGENT"], tangent)


def membrane_material(editor):
    """An original reticulation pattern, embedded as a translucent GLB material."""
    rng = np.random.default_rng(22084)
    poles = rng.uniform(-0.11, 1.11, size=(174, 2))
    plane = np.linspace(0., 1., 384)
    u, v = np.meshgrid(plane, plane)
    query = np.column_stack((u.ravel(), v.ravel()))
    query[:, 0] += 0.014 * np.sin(39 * query[:, 1] + 12 * query[:, 0])
    query[:, 1] += 0.011 * np.sin(46 * query[:, 0] - 8 * query[:, 1])
    neighbors, _ = cKDTree(poles).query(query, k=2)
    borders = np.exp(-((neighbors[:, 1] - neighbors[:, 0]) / 0.0067) ** 2)
    borders = borders.reshape(u.shape)
    texture = np.empty((*u.shape, 4), dtype=np.uint8)
    cells = np.array((78, 93, 61))
    filaments = np.array((211, 178, 82))
    texture[:, :, :3] = cells + borders[:, :, None] * (filaments - cells)
    texture[:, :, 3] = 112 + borders * 104
    image = Image.fromarray(texture)
    contents = io.BytesIO()
    image.save(contents, format="PNG", optimize=True)
    payload = contents.getvalue()
    editor.data.extend(b"\0" * (-len(editor.data) % 4))
    offset = len(editor.data)
    editor.data.extend(payload)
    doc = editor.doc
    view = len(doc["bufferViews"])
    doc["bufferViews"].append({"buffer": 0, "byteOffset": offset, "byteLength": len(payload)})
    image_index = len(doc["images"])
    doc["images"].append({"name": "Palpebral reticulation", "mimeType": "image/png", "bufferView": view})
    tex = len(doc["textures"])
    doc["textures"].append({"source": image_index, "sampler": 0})
    index = len(doc["materials"])
    doc["materials"].append({
        "name": "Translucent nictitating membrane",
        "alphaMode": "BLEND",
        "pbrMetallicRoughness": {
            "baseColorTexture": {"index": tex}, "roughnessFactor": 0.56, "metallicFactor": 0.0,
        },
    })
    return index


def sweep_surface(center, axis, right, up, aperture, depth, coordinates, coverage):
    # Grow the membrane from the ventral rim, with a bowed free edge that
    # reaches its highest point over the middle of the pupil.
    u, v = coordinates.T
    top = -0.967 + 1.962 * coverage - 0.19 * coverage * (1 - coverage) * u * u
    h = -0.995 + (top + 0.995) * v
    w = u * np.sqrt(1 - h * h)
    disk = np.column_stack((w, h))
    radius = np.linalg.norm(disk, axis=1, keepdims=True)
    direction = disk / np.maximum(radius, 1e-9)
    center_2d, boundary = aperture
    facing = direction @ boundary[:, :2].T
    distances = np.full_like(facing, np.inf)
    np.divide(-boundary[:, 2], facing, out=distances, where=facing > 1e-9)
    maximum = distances.min(axis=1)
    maximum[radius[:, 0] < 1e-9] = 0
    projected = disk * maximum[:, None]
    # Interpolate depth at the real aperture rather than an ideal sphere.
    xy = center_2d + projected
    z = depth(center_2d + projected * 0.994) + 0.00063
    return center + xy[:, :1] * right + xy[:, 1:] * up + z[:, None] * axis


def surface_normals(points, faces):
    e = points[faces[:, 1:]] - points[faces[:, :1]]
    face_normals = np.cross(e[:, 0], e[:, 1])
    normals = np.zeros_like(points)
    for corner in faces.T:
        np.add.at(normals, corner, face_normals)
    return normalized(normals)


def membrane_geometry(editor, rig, side, bind_frame, material):
    model = editor.original
    center, axis, right, up, _ = orbital_frames(rig.centers, "red_eye_original")[side]
    eyes = next(m for m in model.doc["meshes"] if m["name"] == f"Red corneal surface {side}")
    pos = model.accessor(eyes["primitives"][0]["attributes"]["POSITION"]) + bind_frame
    xy_depth = (pos - center) @ np.stack((right, up, axis)).T
    center_2d = xy_depth[:, :2].mean(axis=0)
    aperture = (center_2d, ConvexHull(xy_depth[:, :2] - center_2d).equations)
    depth = LinearNDInterpolator(xy_depth[:, :2], xy_depth[:, 2])
    columns, rows = 33, 25
    u, v = np.meshgrid(np.linspace(-1., 1., columns), np.linspace(0., 1., rows))
    uv = np.column_stack((u.ravel(), v.ravel()))
    grid = np.arange(len(uv)).reshape(rows, columns)
    a, b, c, d = [corner.ravel() for corner in (
        grid[:-1, :-1], grid[:-1, 1:], grid[1:, 1:], grid[1:, :-1]
    )]
    faces = np.column_stack((a, b, c, a, c, d)).reshape(-1, 3)
    shapes = [
        sweep_surface(center, axis, right, up, aperture, depth, uv, level) - bind_frame
        for level in np.linspace(0., 1., MEMBRANE_STAGES + 1)
    ]
    assert np.isfinite(shapes).all()
    normals = [surface_normals(shape, faces) for shape in shapes]
    eye_node = rig.nodes[f"FX_eye.{side}"]
    slot = model.doc["skins"][0]["joints"].index(eye_node)
    joints = np.tile((slot, 0, 0, 0), (len(uv), 1))
    weights = np.tile((1, 0, 0, 0), (len(uv), 1))
    texcoord = uv * (0.5, 1) + (0.5, 0)
    attributes = {
        "POSITION": editor.append(shapes[0], "VEC3", target=34962, bounds=True),
        "NORMAL": editor.append(normals[0], "VEC3", target=34962),
        "TEXCOORD_0": editor.append(texcoord, "VEC2", target=34962),
        "JOINTS_0": editor.append(joints, "VEC4", dtype="<u2", target=34962),
        "WEIGHTS_0": editor.append(weights, "VEC4", target=34962),
    }
    targets = [
        {
            "POSITION": editor.append(shape - shapes[0], "VEC3", bounds=True),
            "NORMAL": editor.append(normal - normals[0], "VEC3"),
        }
        for shape, normal in zip(shapes[1:], normals[1:], strict=True)
    ]
    mesh_index = next(
        i for i, mesh in enumerate(editor.doc["meshes"]) if mesh["name"] == f"Mobile upper eyelid {side}"
    )
    editor.doc["meshes"][mesh_index] = {
        "name": f"Lower nictitating membrane {side}",
        "weights": [0.] * len(targets),
        "extras": {"targetNames": [f"Membrane {i:02}" for i in range(1, MEMBRANE_STAGES + 1)]},
        "primitives": [{
            "attributes": attributes,
            "indices": editor.append(faces.ravel(), "SCALAR", dtype="<u2", target=34963),
            "material": material,
            "targets": targets,
        }],
    }
    return next(i for i, n in enumerate(model.doc["nodes"]) if n.get("mesh") == mesh_index)


def stage_weights(time, amount):
    levels = np.arange(1, MEMBRANE_STAGES) / MEMBRANE_STAGES
    before, after = amount[:-1, None], amount[1:, None]
    crossing = (levels > np.minimum(before, after)) & (levels < np.maximum(before, after))
    interval, level = np.where(crossing)
    fractions = (levels[level] - amount[interval]) / (amount[interval + 1] - amount[interval])
    additional = time[interval] + fractions * (time[interval + 1] - time[interval])
    keys = np.unique(np.concatenate((time, additional)).astype("<f4"))
    strength = np.interp(keys, time, amount)
    values = np.maximum(0., 1 - np.abs(MEMBRANE_STAGES * strength[:, None] - np.arange(1, MEMBRANE_STAGES + 1)))
    return keys, values


def animate_membrane(editor, rig, side, membrane):
    model = editor.original
    lid = rig.nodes[f"Lid.{side}"]
    base = Rotation.from_quat(model.doc["nodes"][lid]["rotation"])
    recorded = []
    for clip, tracks in track_map(editor, lid):
        sampler = clip["samplers"][tracks["rotation"]["sampler"]]
        time = model.accessor(sampler["input"]).ravel()
        angles = (base.inv() * Rotation.from_quat(model.accessor(sampler["output"]))).magnitude()
        recorded.append((clip, time, angles))
    span = max(angles.max() for _, _, angles in recorded)
    for clip, time, angles in recorded:
        keys, values = stage_weights(time, np.clip(angles / span, 0, 1))
        sampler = len(clip["samplers"])
        clip["samplers"].append({
            "input": editor.append(keys[:, None], "SCALAR", bounds=True),
            "output": editor.append(values.reshape(-1, 1), "SCALAR"),
            "interpolation": "LINEAR",
        })
        clip["channels"].append({"sampler": sampler, "target": {"node": membrane, "path": "weights"}})


def refine(source, output):
    editor = Editor(source)
    model = editor.original
    extras = editor.doc["asset"]["extras"]
    if not extras.get("frog_forefoot_revision") or extras.get("frog_eye_motion_revision"):
        raise ValueError(f"{source} needs the preceding forefoot GLB")
    rig = Rig(model, source.stem)
    frame = skin_frame(model, rig.rest)
    if source.stem == "whites":
        restore_white_globes(editor, rig, frame)
        seat_white_lids(editor, rig, frame)
    else:
        material = membrane_material(editor)
        for side in SIDES:
            node = membrane_geometry(editor, rig, side, frame, material)
            animate_membrane(editor, rig, side, node)
    extras["frog_eye_motion_revision"] = 1
    editor.write(output)
    print(source.stem, flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    if args.source.resolve() == args.output.resolve():
        parser.error("Use separate source and output directories")
    args.output.mkdir(parents=True, exist_ok=True)
    for name in SPECIES:
        filename = name + ".glb"
        refine(args.source / filename, args.output / filename)


if __name__ == "__main__":
    main()
