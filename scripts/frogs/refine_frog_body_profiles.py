"""Refine the two tree frogs' torso, limb contours and crouched idle."""

import argparse
from pathlib import Path

import numpy as np
from scipy.spatial.transform import Rotation

from refine_frog_contours import MODELS, skin_frame, smooth
from refine_frog_limbs import BODY, groups, joint_name, skin_vectors, welded_graph, window
from reshape_frogs import Editor, Rig, normalized, rounded_geometry


SPECIES = ("whites", "red_eye_original")
SIDES = ("L", "R")


def torso(points, axial, species):
    """Sculpt in bind space, in millimetres, and taper into the head and limbs."""
    x, y, z = points.T
    half = np.abs(x)
    flank = np.column_stack((half, y, z))
    offset = np.zeros_like(points)
    if species == "whites":
        # Raise the shoulder mantle and keep the back's high point behind it.
        mantle = window(points, (0, 51, 15), (33, 18, 32))
        front = 1 - smooth(21, 36, z)
        dorsal = smooth(43, 50, y)
        offset[:, 1] += 4.3 * mantle * front * dorsal
        breadth = window(flank, (22, 48, -2), (19, 17, 35))
        offset[:, 0] += np.sign(x) * 2.9 * breadth * smooth(0, 15, half) * front * dorsal
        # Bring the belly-side of the rump forward into the fold of the legs.
        rump = window(points, (0, 28, -36), (25, 20, 20))
        offset[:, 2] += 2.4 * rump
        offset[:, 1] += 1.6 * rump
    else:
        # The crown of the back rises from the flank and tapers into the pelvis.
        arch = window(points, (0, 55, -8), (34, 23, 53))
        offset[:, 1] += 5.7 * arch * (1 - smooth(21, 42, z))
        waist = window(flank, (23, 44, -13), (18, 22, 43))
        offset[:, 0] -= np.sign(x) * 2.1 * waist
    return offset * axial[:, None]


def limb_contours(points, weights, centers, species):
    offset = np.zeros_like(points)
    for side in SIDES:
        arm, leg = weights[side]
        if species == "whites":
            sections = (
                ("upper_arm", "forearm", arm[0] + arm[1], -0.16, .92, .46),
                ("forearm", "hand", arm[0] + arm[1], -0.15, .33, .55),
            )
        else:
            sections = (
                ("upper_arm", "forearm", arm[0] + arm[1], -0.13, .88, .50),
                ("thigh", "shin", leg[0], .20, .43, .64),
                ("shin", "tarsus", leg[1], -.12, .70, .45),
            )
        for start, end, support, amount, peak, radius in sections:
            center = centers[joint_name(start, side)]
            axis = centers[joint_name(end, side)] - center
            along = (points - center) @ axis / (axis @ axis)
            radial = points - center - along[:, None] * axis
            envelope = 1 - smooth(.10, 1.0, np.abs(along - peak) / radius)
            envelope *= 1 - smooth(11, 24, np.linalg.norm(radial, axis=1))
            offset += radial * (amount * envelope * support)[:, None]
    if species == "whites":
        # The inner shoulder folds into the chest during swimming and feeding.
        # Keep the new contour concentrated on the exposed arm.
        offset *= smooth(30, 38, np.abs(points[:, 0]))[:, None]
    return offset


def round_pelvis(points, normals, tangents, frame):
    # Translate the tiny caudal cap as a whole, then blend into the trunk
    # with a monotonic deformation. Its dense tip should not move unevenly.
    width = 0.027
    blend = np.clip((-points[:, 2] - frame[2] - 0.027) / width, 0, 1)
    travel = np.array((-0.0014, 0.0064))
    points[:, 1:] += smooth(0, 1, blend)[:, None] * travel
    slope = -6 * blend * (1 - blend) / width
    shear = travel[0] * slope
    stretch = 1 + travel[1] * slope
    normals[:, 2] = (normals[:, 2] - shear * normals[:, 1]) / stretch
    normals[:] = normalized(normals)
    if tangents is not None:
        tangents[:, 1] += shear * tangents[:, 2]
        tangents[:, 2] *= stretch
        tangents[:, :3] = normalized(tangents[:, :3])


def update_meshes(editor, rig, species):
    model = editor.original
    frame = skin_frame(model, rig.rest)
    names = [rig.names[i] for i in model.doc["skins"][0]["joints"]]
    centers = {name: point * 1000 for name, point in rig.centers.items()}
    for mesh in model.doc["meshes"]:
        for part in mesh["primitives"]:
            body = mesh["name"] == MODELS[species][0] and part["material"] == BODY[species]
            limb = species == "red_eye_original" and mesh["name"].startswith(
                ("Continuous arm ", "Continuous leg ")
            )
            if not (body or limb):
                continue
            attrs = part["attributes"]
            points = model.accessor(attrs["POSITION"])
            _, _, dense = skin_vectors(names, attrs, model)
            weights = groups(names, dense)
            bind = (points + frame) * 1000
            offset = limb_contours(bind, weights, centers, species)
            if body:
                offset += torso(bind, weights["axial"], species)
            faces = model.accessor(part["indices"]).reshape(-1, 3)
            tangents = model.accessor(attrs["TANGENT"]) if "TANGENT" in attrs else None
            graph, first, weld = welded_graph(points, faces)
            # Spread small corrections across the scan's uneven triangulation
            # and share them across the duplicated UV vertices.
            shared = np.zeros_like(offset[first])
            np.add.at(shared, weld, offset)
            shared /= np.bincount(weld)[:, None]
            for _ in range(4):
                shared += 0.4 * (graph @ shared - shared)
            updated, normal, tangent, _ = rounded_geometry(
                points, points + shared[weld] * 0.001, faces,
                model.accessor(attrs["NORMAL"]), tangents, weld=weld,
            )
            if body and species == "red_eye_original":
                round_pelvis(updated, normal, tangent, frame)
            editor.overwrite(attrs["POSITION"], updated, bounds=True)
            editor.overwrite(attrs["NORMAL"], normal)
            if tangents is not None:
                editor.overwrite(attrs["TANGENT"], tangent)


def tuck_limb(matrices, rig, chain, tuck, turn_limit):
    """Swivel the bend about the line from the limb root to its planted end."""
    root, middle, end = chain
    inv = np.linalg.inv(matrices[:, rig.parents[root]])
    local = inv[:, None] @ matrices[:, chain, :, :]
    start, bend, tip = local[:, :, :3, 3].transpose(1, 0, 2)
    axis = tip - start
    axis /= np.linalg.norm(axis, axis=1, keepdims=True)
    elbow = bend - start
    wanted = elbow + np.einsum("nij,j->ni", inv[:, :3, :3], tuck * .001)
    elbow -= (elbow * axis).sum(axis=1, keepdims=True) * axis
    wanted -= (wanted * axis).sum(axis=1, keepdims=True) * axis
    angle = np.arctan2(
        (axis * np.cross(elbow, wanted)).sum(axis=1), (elbow * wanted).sum(axis=1)
    )
    turn = Rotation.from_rotvec(np.clip(angle, -turn_limit, turn_limit)[:, None] * axis)
    upper = Rotation.from_matrix(local[:, 0, :3, :3])
    # Counter-rotate the distal joint in its own parent frame so the hand
    # and foot keep the orientation as well as the location of contact.
    end_parent = Rotation.from_matrix((inv @ matrices[:, rig.parents[end]])[:, :3, :3])
    end_local = Rotation.from_matrix(
        (np.linalg.inv(matrices[:, rig.parents[end]]) @ matrices[:, end])[:, :3, :3]
    )
    return turn * upper, end_parent.inv() * turn.inv() * end_parent * end_local


def update_idle(editor, rig, species):
    model = editor.original
    idle = next(clip for clip in editor.doc["animations"] if clip["name"] == "Living_Idle")
    tracks = {
        c["target"]["node"]: c
        for c in idle["channels"] if c["target"]["path"] == "rotation"
    }
    duration = max(model.accessor(s["input"])[-1, 0] for s in idle["samplers"])
    count = round(duration * 60) + 1
    times = np.linspace(0, duration, count, dtype="<f4")
    time_key = editor.append(times[:, None], "SCALAR", bounds=True)
    matrices = np.array([model.transforms("Living_Idle", t) for t in np.linspace(0, 1, count)])
    if species == "whites":
        profiles = (
            (("upper_arm", "forearm", "hand"), (-7, 2, -6), 17),
            (("thigh", "shin", "foot"), (-6, 6, 1), 17),
        )
    else:
        profiles = (
            (("upper_arm", "forearm", "hand"), (-11, 2, -2), 27),
            (("thigh", "shin", "tarsus"), (-10, 10, 1), 24),
        )
    for side in SIDES:
        for names, offset, degrees in profiles:
            chain = [rig.nodes[joint_name(name, side)] for name in names]
            tuck = np.array(offset) * (np.sign(rig.centers[joint_name(names[0], side)][0]), 1, 1)
            rotations = tuck_limb(matrices, rig, chain, tuck, np.deg2rad(degrees))
            for node, rotation in zip((chain[0], chain[-1]), rotations, strict=True):
                keys = rotation.as_quat()
                signs = np.where((keys[1:] * keys[:-1]).sum(axis=1) < 0, -1, 1)
                keys[1:] *= np.cumprod(signs)[:, None]
                tracks[node]["sampler"] = len(idle["samplers"])
                idle["samplers"].append({
                    "input": time_key, "output": editor.append(keys, "VEC4"),
                    "interpolation": "LINEAR",
                })


def refine(source, destination):
    editor = Editor(source)
    extras = editor.doc["asset"]["extras"]
    if not extras.get("frog_climb_grip_revision") or extras.get("frog_body_profile_revision"):
        raise ValueError(f"{source} needs the preceding climbing-grip GLB")
    rig = Rig(editor.original, source.stem)
    update_meshes(editor, rig, source.stem)
    update_idle(editor, rig, source.stem)
    extras["frog_body_profile_revision"] = 1
    editor.write(destination)
    print(source.stem, flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    if args.source.resolve() == args.output.resolve():
        parser.error("Use separate source and output directories")
    args.output.mkdir(parents=True, exist_ok=True)
    for species in SPECIES:
        filename = species + ".glb"
        refine(args.source / filename, args.output / filename)


if __name__ == "__main__":
    main()
