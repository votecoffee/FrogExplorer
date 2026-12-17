"""Blend White's eyelid into its orbit and seat the red-eye's orbital collar."""

import argparse
from pathlib import Path

import numpy as np
from scipy.interpolate import LinearNDInterpolator
from scipy.spatial import ConvexHull

from refine_frog_contours import MODELS, skin_frame, smooth
from refine_frog_eye_motion import MEMBRANE_STAGES, stage_weights, surface_normals, sweep_surface, track_map
from refine_frog_faces import orbital_frames
from refine_frog_muzzles import orbit_landmarks
from reshape_frogs import Editor, Rig, rounded_geometry


SPECIES = ("whites", "red_eye_original")
SIDES = ("L", "R")
LID_STAGES = MEMBRANE_STAGES


def bind_slots(model):
    skin = model.doc["skins"][0]
    inverse = model.accessor(skin["inverseBindMatrices"]).reshape(-1, 4, 4)
    return skin["joints"], inverse.transpose(0, 2, 1)


def fit_white_lid(editor, rig, side, orbit, frame, material, color_uv):
    model = editor.original
    globe, center, axis, right, up, _ = orbit
    iris = next(p for p in model.doc["meshes"][globe]["primitives"] if p["material"] == 4)
    points = model.accessor(iris["attributes"]["POSITION"]) + frame
    xyz = (points - center) @ np.stack((right, up, axis)).T
    centroid = (xyz[:, :2].max(axis=0) + xyz[:, :2].min(axis=0)) / 2
    aperture = (centroid, ConvexHull(xyz[:, :2] - centroid).equations)
    depth = LinearNDInterpolator(xyz[:, :2], xyz[:, 2])

    columns, rows = 31, 23
    u, v = np.meshgrid(np.linspace(-1.0, 1.0, columns), np.linspace(0.0, 1.0, rows))
    uv = np.column_stack((u.ravel(), v.ravel()))
    cells = np.arange(len(uv)).reshape(rows, columns)
    a, b, c, d = [indices.ravel() for indices in (
        cells[:-1, :-1], cells[:-1, 1:], cells[1:, 1:], cells[1:, :-1]
    )]
    triangles = np.column_stack((a, b, c, a, c, d)).reshape(-1, 3)
    shapes = []
    for level in np.linspace(0.0, 1.0, LID_STAGES + 1):
        position = sweep_surface(center, axis, right, up, aperture, depth, uv, 0.94 * level)
        # Keep the open lip below the iris. As the globe retracts, let the
        # visible lid roll inward more slowly and flatten into the orbital rim.
        exposed = smooth(0.015, 0.24, level)
        depth_from_orbit = (position - center) @ axis
        ease = smooth(0.32, 1.0, level)
        reach = -0.00076 + 0.00089 * exposed + ease * (
            0.0052 - 0.52 * np.maximum(depth_from_orbit, 0.0)
        )
        edge = 0.00018 * exposed * smooth(0.81, 1.0, uv[:, 1]) * (1.0 - uv[:, 0] ** 4)
        shapes.append(position + (reach + edge)[:, None] * axis - frame)
    if not np.isfinite(shapes).all():
        raise ValueError("Unable to fit White's eyelid to the iris")
    normals = [surface_normals(s, triangles) for s in shapes]
    eye = rig.nodes[f"FX_eye.{side}"]
    slots, _ = bind_slots(model)
    texcoord = color_uv + uv * (0.013, 0.016) - (0.0, 0.008)
    part = {
        "attributes": {
            "POSITION": editor.append(shapes[0], "VEC3", target=34962, bounds=True),
            "NORMAL": editor.append(normals[0], "VEC3", target=34962),
            "TEXCOORD_0": editor.append(texcoord, "VEC2", target=34962),
            "JOINTS_0": editor.append(np.tile((slots.index(eye), 0, 0, 0), (len(uv), 1)),
                                      "VEC4", dtype="<u2", target=34962),
            "WEIGHTS_0": editor.append(np.tile((1, 0, 0, 0), (len(uv), 1)), "VEC4", target=34962),
        },
        "indices": editor.append(triangles.ravel(), "SCALAR", dtype="<u2", target=34963),
        "material": material,
        "targets": [
            {
                "POSITION": editor.append(p - shapes[0], "VEC3", bounds=True),
                "NORMAL": editor.append(n - normals[0], "VEC3"),
            }
            for p, n in zip(shapes[1:], normals[1:], strict=True)
        ],
    }
    doc = editor.doc
    root = doc["scenes"][doc.get("scene", 0)]["nodes"][0]
    node = len(doc["nodes"])
    label = f"Fitted lower eyelid {side}"
    doc["nodes"][root]["children"].append(node)
    doc["nodes"].append({"name": label, "mesh": len(doc["meshes"]), "skin": 0})
    doc["meshes"].append({
        "name": label,
        "weights": [0.0] * LID_STAGES,
        "extras": {"targetNames": [f"Lid bend {i:02}" for i in range(1, LID_STAGES + 1)]},
        "primitives": [part],
    })
    return node


def animate_white_lid(editor, eye, lid, node):
    model = editor.original
    rest = np.asarray(model.doc["nodes"][lid]["rotation"])
    for clip, tracks in track_map(editor, eye):
        sampler = clip["samplers"][tracks["scale"]["sampler"]]
        angle_track = next(c for c in clip["channels"] if c["target"] == {"node": lid, "path": "rotation"})
        angle = clip["samplers"][angle_track["sampler"]]
        rotation_time = model.accessor(angle["input"]).ravel()
        rotations = model.accessor(angle["output"])
        cos_half_angle = np.abs(rotations @ rest)
        closure = np.clip(2 * np.arccos(np.clip(cos_half_angle, 0.0, 1.0)) / np.deg2rad(153), 0.0, 1.0)
        scale_time = model.accessor(sampler["input"]).ravel()
        times = np.union1d(scale_time, rotation_time)
        scale = model.accessor(sampler["output"])[:, 0]
        retraction = np.clip(np.interp(times, scale_time, (1.0 - scale) / 0.144), 0.0, 1.0)
        # The lid starts rolling over the eye before the globe pulls inward.
        amount = 0.58 * np.interp(times, rotation_time, closure) + 0.42 * retraction
        keys, values = stage_weights(times, amount)
        index = len(clip["samplers"])
        clip["samplers"].append({
            "input": editor.append(keys[:, None], "SCALAR", bounds=True),
            "output": editor.append(values.reshape(-1, 1), "SCALAR"),
            "interpolation": "LINEAR",
        })
        clip["channels"].append({"sampler": index, "target": {"node": node, "path": "weights"}})


def white_orbits(editor, rig, frame):
    model = editor.original
    body = next(m for m in model.doc["meshes"] if m["name"] == MODELS["whites"][0])
    part = next(p for p in body["primitives"] if p["material"] == 2)
    a = part["attributes"]
    original_joints = model.accessor(a["JOINTS_0"])
    joints = original_joints.copy()
    weights = model.accessor(a["WEIGHTS_0"])
    uv = model.accessor(a["TEXCOORD_0"])
    slots, inverse = bind_slots(model)
    for side, orbit in orbit_landmarks(model, "whites", frame, rig.centers).items():
        lid = rig.nodes[f"FX_lid.{side}"]
        eye = rig.nodes[f"FX_eye.{side}"]
        parent = rig.parents[lid]
        old_slot, new_slot = slots.index(lid), slots.index(parent)
        influenced = (original_joints == old_slot) & (weights > 0)
        if not np.allclose(rig.rest[lid] @ inverse[old_slot], rig.rest[parent] @ inverse[new_slot], atol=2e-7):
            raise ValueError("White's orbital lining has a different bind frame")
        # The old rigid patch remains as the lining behind the new moving lid.
        # Its existing skin UVs provide a matching patch for the moving surface.
        joints[influenced] = new_slot
        node = fit_white_lid(editor, rig, side, orbit, frame, part["material"],
                             np.median(uv[influenced.any(axis=1)], axis=0))
        animate_white_lid(editor, eye, lid, node)
    editor.overwrite(a["JOINTS_0"], joints)


def red_orbits(editor, rig, frame):
    model = editor.original
    orbit = orbital_frames(rig.centers, "red_eye_original")
    body = MODELS["red_eye_original"][0]
    for mesh in model.doc["meshes"]:
        name = mesh["name"]
        collar = name.startswith("Green orbital socket ")
        if name != body and not collar:
            continue
        for part in mesh["primitives"]:
            a = part["attributes"]
            q = model.accessor(a["POSITION"])
            p = q + frame
            delta = np.zeros_like(p)
            for side in (name[-1],) if collar else SIDES:
                center, axis, right, up, _ = orbit[side]
                x, h, depth = ((p - center) @ np.stack((right, up, axis)).T).T
                radius = np.hypot(x, h)
                if collar:
                    # Slim the exposed shoulder behind the lid, preserving the
                    # attachment rim where it meets the corneal aperture.
                    taper = (1.0 - smooth(-0.004, 0.0004, depth)) * smooth(0.003, 0.0085, radius)
                    delta -= (0.15 * taper)[:, None] * (x[:, None] * right + h[:, None] * up)
                    delta -= (0.00065 * taper)[:, None] * axis
                else:
                    # The cheek should rise into the rear of the orbital rim.
                    # Fade out before the cornea, the upper snout, and the lip.
                    base = np.exp(-((radius - 0.0094) / 0.0040) ** 2)
                    base *= smooth(-0.010, -0.005, depth) * (1.0 - smooth(-0.001, 0.0015, depth))
                    upper = 0.55 + 0.45 * smooth(-0.005, 0.007, h)
                    delta += (0.00190 * base * upper)[:, None] * axis
            n = model.accessor(a["NORMAL"])
            t = model.accessor(a["TANGENT"]) if "TANGENT" in a else None
            faces = model.accessor(part["indices"]).reshape(-1, 3)
            p, normal, tangent, _ = rounded_geometry(q, q + delta, faces, n, t)
            editor.overwrite(a["POSITION"], p, bounds=True)
            editor.overwrite(a["NORMAL"], normal)
            if t is not None:
                editor.overwrite(a["TANGENT"], tangent)


def refine(source, output):
    editor = Editor(source)
    extras = editor.doc["asset"]["extras"]
    if extras.get("frog_eye_motion_revision") != 1 or extras.get("frog_orbit_revision"):
        raise ValueError(f"{source} needs the preceding eye-motion GLB")
    rig = Rig(editor.original, source.stem)
    frame = skin_frame(editor.original, rig.rest)
    if source.stem == "whites":
        white_orbits(editor, rig, frame)
    else:
        red_orbits(editor, rig, frame)
    extras["frog_orbit_revision"] = 1
    editor.write(output)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    for species in SPECIES:
        name = f"{species}.glb"
        refine(args.source / name, args.output / name)


if __name__ == "__main__":
    main()
