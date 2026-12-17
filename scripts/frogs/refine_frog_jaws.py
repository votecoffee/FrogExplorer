"""Refine animated tongue projection and lower-jaw deformation in the tree frogs."""

import argparse
from pathlib import Path

import numpy as np
from scipy.spatial.transform import Rotation, Slerp

from refine_frog_contours import skin_frame, smooth
from refine_frog_eye_motion import track_map
from reshape_frogs import Editor, Rig, normalized, rounded_geometry


SPECIES = ("whites", "red_eye_original")
RED_JAW = "Articulated jaw and recessed oral floor"
RED_CORNERS = "Soft mouth corner "


def tongue_pad(model, tip):
    mesh = next(m for m in model.doc["meshes"] if m["name"].startswith("FrogTongue."))
    attrs = mesh["primitives"][0]["attributes"]
    skin = model.doc["skins"][0]
    slots = skin["joints"]
    slot = slots.index(tip)
    p = model.accessor(attrs["POSITION"])
    j = model.accessor(attrs["JOINTS_0"])
    w = model.accessor(attrs["WEIGHTS_0"])
    support = (w * (j == slot)).sum(axis=1)
    distal = (p[:, 2] < np.quantile(p[:, 2], 0.11)) & (support > 0.99)
    inverse = model.accessor(skin["inverseBindMatrices"]).reshape(-1, 4, 4)[slot].T
    return inverse @ np.r_[p[distal].mean(axis=0), 1.0]


def strike_pitch(pose, rig, head, jaw):
    skull = pose[head, :3, :3] @ np.linalg.inv(rig.rest[head, :3, :3])
    lower = pose[jaw, :3, :3] @ np.linalg.inv(rig.rest[jaw, :3, :3])
    axis, up, upper = normalized(skull.T)
    lower = lower[:, 2]
    return axis, up, upper, 0.63 * lower + 0.37 * upper


def white_tongue(editor, rig):
    model = editor.original
    root = rig.nodes["FX_tongue_1"]
    tip = rig.nodes["FX_tongue_2"]
    jaw = rig.nodes["FX_jaw"]
    head = rig.nodes["FX_gape_lift"]
    pad = tongue_pad(model, tip)

    for clip, tracks in track_map(editor, root):
        scale = clip["samplers"][tracks["scale"]["sampler"]]
        length = model.accessor(scale["output"])
        if length.max() < 0.05:
            continue
        rotation = clip["samplers"][tracks["rotation"]["sampler"]]
        scale_time = model.accessor(scale["input"]).ravel()
        rotation_time = model.accessor(rotation["input"]).ravel()
        times = np.union1d(scale_time, rotation_time)
        active = np.interp(times, scale_time, length[:, 0]) > 0.05
        stride = (times[:-1] + times[1:]) * 0.5
        times = np.union1d(times, stride[active[:-1] | active[1:]])
        rotations = Slerp(rotation_time, Rotation.from_quat(model.accessor(rotation["output"])))(
            np.clip(times, rotation_time[0], rotation_time[-1])
        ).as_quat()
        scales = np.column_stack([np.interp(times, scale_time, v) for v in length.T])
        end = max(model.accessor(s["input"])[-1, 0] for s in clip["samplers"])
        exposed = smooth(0.04, 0.54, scales[:, 0])

        for index in np.flatnonzero(exposed):
            pose = model.transforms(clip["name"], times[index] / end)
            observed = (pose[tip] @ pad)[:3] - pose[root, :3, 3]
            axis, up, forward, target = strike_pitch(pose, rig, head, jaw)
            current = np.arctan2(observed @ up, observed @ forward)
            desired = np.arctan2(target @ up, target @ forward)
            pitch = (current - desired + np.pi) % (2 * np.pi) - np.pi

            # Rotate around the existing anterior tongue root. The player also
            # uses this joint's position as the origin of the aimed tongue.
            parent = Rotation.from_matrix(pose[jaw, :3, :3])
            local_axis = parent.inv().apply(axis)
            correction = Rotation.from_rotvec(local_axis * (pitch * exposed[index]))
            rotations[index] = (correction * Rotation.from_quat(rotations[index])).as_quat()
        scales *= (1 - 0.19 * exposed)[:, None]

        for path, output, kind in (("rotation", rotations, "VEC4"), ("scale", scales, "VEC3")):
            track = tracks[path]
            track["sampler"] = len(clip["samplers"])
            clip["samplers"].append({
                "input": editor.append(times[:, None], "SCALAR", bounds=True),
                "output": editor.append(output, kind),
                "interpolation": "LINEAR",
            })


def red_lower_jaw_delta(model, part):
    uv = model.accessor(part["attributes"]["TEXCOORD_0"])
    length, around = uv.T
    # glTF flips the authored ring's vertical UV. The oral floor is on the
    # negative half of this exported ring and the chin is on the positive.
    ring = np.sin(2 * np.pi * around.astype(np.float64))
    middle = smooth(0.015, 0.18, length) * (1 - smooth(0.57, 0.92, length))
    # Thicken the underside through the chin, keeping the floor and lip fixed.
    outside = smooth(0.07, 0.87, ring)
    depth = 0.00315 * middle * outside
    return np.column_stack((np.zeros(len(uv)), -depth, np.zeros(len(uv))))


def red_corner_delta(model, part, points, slot):
    attrs = part["attributes"]
    weights = model.accessor(attrs["WEIGHTS_0"])
    joints = model.accessor(attrs["JOINTS_0"])
    support = (weights * (joints == slot)).sum(axis=1)
    # Tuck the soft hinge between jaw and cheek. Both attachment edges stay
    # on their own supports, while the middle rounds inward during gape.
    stretch = 4.0 * support * (1.0 - support)
    along = smooth(0.027, 0.035, points[:, 2])
    sign = np.sign(points[:, 0])
    return (stretch * along)[:, None] * np.column_stack((
        -0.00084 * sign, np.full(len(points), 0.000435), np.full(len(points), -0.00101),
    ))


def add_jaw_morph(editor, part, updated, delta):
    model = editor.original
    attrs = part["attributes"]
    p, n = (model.accessor(attrs[name]) for name in ("POSITION", "NORMAL"))
    t = model.accessor(attrs["TANGENT"]) if "TANGENT" in attrs else None
    faces = model.accessor(part["indices"]).reshape(-1, 3)
    q, normals, tangents, (strength, attenuated) = rounded_geometry(p, p + delta, faces, n, t)
    if strength < 1.0 or attenuated:
        raise ValueError("The lower-jaw shape needs a smoother displacement near its rim")
    target = {
        "POSITION": editor.append(q - p, "VEC3", bounds=True),
        "NORMAL": editor.append(normals - n, "VEC3"),
    }
    if t is not None:
        target["TANGENT"] = editor.append(tangents[:, :3] - t[:, :3], "VEC3")
    updated["targets"] = [target]


def red_jaw(editor, rig):
    model = editor.original
    jaw = rig.nodes["FX-jaw"]
    frame = skin_frame(model, rig.rest)
    slot = model.doc["skins"][0]["joints"].index(jaw)
    nodes = []
    for index, mesh in enumerate(model.doc["meshes"]):
        lower = mesh["name"] == RED_JAW
        if not lower and not mesh["name"].startswith(RED_CORNERS):
            continue
        output = editor.doc["meshes"][index]
        for original, updated in zip(mesh["primitives"], output["primitives"], strict=True):
            if lower:
                delta = red_lower_jaw_delta(model, original)
            else:
                points = model.accessor(original["attributes"]["POSITION"]) + frame
                delta = red_corner_delta(model, original, points, slot)
            add_jaw_morph(editor, original, updated, delta)
        output["weights"] = [0.0]
        output["extras"] = {"targetNames": ["Open jaw contour"]}
        nodes.append(next(i for i, node in enumerate(model.doc["nodes"]) if node.get("mesh") == index))

    neutral = Rotation.from_quat(model.doc["nodes"][jaw]["rotation"])
    for clip, tracks in track_map(editor, jaw):
        rotation = clip["samplers"][tracks["rotation"]["sampler"]]
        q = Rotation.from_quat(model.accessor(rotation["output"]))
        strength = smooth(np.deg2rad(2), np.deg2rad(32), (neutral.inv() * q).magnitude())
        index = len(clip["samplers"])
        clip["samplers"].append({
            "input": rotation["input"],
            "output": editor.append(strength[:, None], "SCALAR"),
            "interpolation": "LINEAR",
        })
        for node in nodes:
            clip["channels"].append({"sampler": index, "target": {"node": node, "path": "weights"}})


def refine(source, output):
    editor = Editor(source)
    extras = editor.doc["asset"]["extras"]
    if extras.get("frog_head_profile_revision") != 1 or extras.get("frog_jaw_revision"):
        raise ValueError(f"{source} needs the preceding head-profile GLB")
    rig = Rig(editor.original, source.stem)
    if source.stem == "whites":
        white_tongue(editor, rig)
    else:
        red_jaw(editor, rig)
    extras["frog_jaw_revision"] = 1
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
