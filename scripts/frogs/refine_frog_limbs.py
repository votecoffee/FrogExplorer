"""Refine proximal limb shape and skinning on the revision 2 frog meshes."""

import argparse
from pathlib import Path

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

from refine_frog_contours import MODELS, skin_frame, smooth
from reshape_frogs import Editor, rounded_geometry


# Radii at shoulder, hip, elbow, knee, wrist and ankle in millimetres.
# The wrist and ankle receive shorter blends to keep the pads stable.
RADII = {
    "whites": (12, 15, 9, 12, 5.0, 7.0),
    "red_eye_original": (10, 12, 7, 10, 4.5, 5.0),
    "bullfrog": (12, 17, 9, 14, 5.0, 7.0),
    "american_toad": (12, 15, 9, 13, 5.0, 8.0),
}

# Shoulder and hip fill, followed by thigh taper, in millimetres.
# Retain a heavier upper leg on the bullfrog and a narrower red-eye shoulder.
PROFILE = {
    "whites": (1.6, 2.2, 1.8),
    "red_eye_original": (1.3, 2.0, 0.3),
    "bullfrog": (1.7, 3.4, 1.7),
    "american_toad": (1.5, 1.7, 0.9),
}

BODY = {"whites": 2, "bullfrog": 0, "american_toad": 0, "red_eye_original": 8}
SIDES = ("L", "R")


def joint_name(bone, side):
    return f"DEF-{bone}.{side}"


def window(points, center, radius):
    return 1 - smooth(0.20, 1.0, np.linalg.norm((points - center) / radius, axis=1))


def limb_fields(points, weights, centers, species):
    red_eye = species == "red_eye_original"
    radii = np.array(RADII[species]) * 0.001
    shoulder_fill, hip_fill, thigh_taper = np.array(PROFILE[species]) * 0.001
    shifts = np.zeros_like(points)
    strength = np.zeros(len(points))
    bends = np.zeros_like(strength)
    for side in SIDES:
        shoulder, elbow, wrist, hip, knee, ankle = [
            centers[joint_name(bone, side)]
            for bone in (
                "upper_arm",
                "forearm",
                "hand",
                "thigh",
                "shin",
                "tarsus" if red_eye else "foot",
            )
        ]
        outward = np.array([np.sign(shoulder[0]), 0, 0])
        axial = weights["axial"] * smooth(0.004, 0.015, points @ outward)
        arm, leg = weights[side]
        upper, fore, hand, thigh, shin, foot = arm + leg

        # Shape the skin near the proximal attachment on both sides of the
        # join. On the limb side, draw the cap inward and up into the flank.
        # On the torso side, let the flank follow the root a short distance.
        shoulder_roll = outward + (0, -0.45, 0)
        roots = (
            (shoulder, radii[0], 0.45 * shoulder_fill, upper, shoulder_roll, shoulder_roll),
            (
                hip, radii[1], hip_fill, thigh,
                outward + (0, -0.32, -0.20), -outward + (0, 0.44, 0),
            ),
        )
        for root, radius, fill, limb, torso_direction, limb_direction in roots:
            fade = window(points, root, radius * np.array((1.1, 1.15, 1.35)))
            limb_support = limb * fade
            torso_support = axial * fade
            shifts += fill * (
                torso_support[:, None] * torso_direction
                + limb_support[:, None] * limb_direction
            )
            strength = np.maximum(strength, fade * (limb + axial) * 0.75)

        # Soften the barrel-shaped portion of the thigh toward the knee.
        # Using the skeletal axis keeps the longitudinal reach of the leg.
        thigh_axis = knee - hip
        along = np.clip((points - hip) @ thigh_axis / (thigh_axis @ thigh_axis), 0, 1)
        radial = points - hip - along[:, None] * thigh_axis
        tapered = smooth(0.16, 0.49, along) * (1 - smooth(0.58, 0.99, along))
        shifts -= (
            thigh_taper * tapered * thigh
        )[:, None] * radial / np.maximum(np.linalg.norm(radial, axis=1)[:, None], 0.006)

        for center, radius, support, amount in (
            (elbow, radii[2], upper + fore, 0.81),
            (knee, radii[3], thigh + shin, 0.95),
            (wrist, radii[4], fore + hand, 0.62),
            (ankle, radii[5], shin + foot, 0.65),
        ):
            blend = window(points, center, radius) * support * amount
            strength = np.maximum(strength, blend)
            bends = np.maximum(bends, blend)
    return shifts, strength, bends


def groups(names, weights):
    def total(mask):
        return weights[:, mask].sum(axis=1)

    axial = np.array(
        [
            name.startswith(("DEF-spine", "DEF-belly", "DEF-pelvis.C"))
            for name in names
        ]
    )
    result = {"axial": total(axial)}
    for side in SIDES:
        def side_group(*bones):
            roots = tuple(joint_name(bone, side) for bone in bones)
            return total(
                np.array(
                    [
                        name.startswith(roots) and f".{side}" in name
                        for name in names
                    ]
                )
            )

        result[side] = (
            (
                side_group("shoulder", "upper_arm"),
                side_group("forearm", "elbow_skin"),
                side_group("hand", "wrist_skin"),
            ),
            (
                side_group("pelvis", "thigh"),
                side_group("shin", "knee_skin"),
                side_group("foot", "tarsus", "ankle_skin"),
            ),
        )
    return result


def change_attach(points, joint_groups, centers, species, weights, indices):
    """Paint a shallow transition from the flank into the moving limb root."""
    weight_delta = np.zeros_like(weights)
    for side in SIDES:
        for bone, limb, radius, amount in (
            ("upper_arm", 0, RADII[species][0], 0.16),
            ("thigh", 1, RADII[species][1], 0.38),
        ):
            name = joint_name(bone, side)
            root = centers[name]
            outward_sign = np.sign(root[0])
            outward = smooth(-radius * 0.001, 0.004, (points[:, 0] - root[0]) * outward_sign)
            falloff = window(points, root, radius * 0.001 * np.array((1.2, 1.2, 1.5)))
            lateral = smooth(0.003, 0.014, points[:, 0] * outward_sign)
            axial = joint_groups["axial"]
            existing = joint_groups[side][limb][0]
            paint = amount * falloff * outward * lateral * (1 - existing)
            paint *= smooth(0.25, 0.9, axial)
            weight_delta -= weights * paint[:, None]
            weight_delta[:, indices[name]] += paint
    return weight_delta


def welded_graph(points, faces):
    """Share neighbours across UV splits while keeping separate shells apart."""
    # Greater precision than the surface sampling to distinguish touching shells.
    _, first, inverse = np.unique(
        np.rint(points / 0.000001).astype(np.int32),
        axis=0,
        return_index=True,
        return_inverse=True,
    )
    # A seam can straddle a quantisation cell even at sub-micrometre spacing.
    nearby = cKDTree(points[first]).query_pairs(0.000001, output_type="ndarray")
    coincident = coo_matrix(
        (np.ones(len(nearby)), nearby.T), shape=(len(first), len(first))
    ).tocsr()
    _, clustered = connected_components(coincident, directed=False)
    inverse = clustered[inverse]
    rows = np.full(len(first), len(points))
    np.minimum.at(rows, clustered, first)
    first = rows[rows < len(points)]

    welded = inverse[faces]
    edges = welded[:, ((0, 1), (1, 2), (2, 0))].reshape(-1, 2)
    edges.sort(axis=1)
    edges = np.unique(edges[edges[:, 0] != edges[:, 1]], axis=0)
    a, b = first[edges].T
    distance = np.linalg.norm(points[a] - points[b], axis=1)
    # A fixed-length neighbourhood avoids excessive diffusion on coarse faces.
    value = np.exp(-np.square(distance / 0.004))
    row, col = np.concatenate((edges, edges[:, ::-1]), axis=0).T
    adjacency = coo_matrix(
        (np.tile(value, 2), (row, col)), shape=(len(first), len(first))
    ).tocsr()
    degree = np.maximum(np.asarray(adjacency.sum(axis=1)).ravel(), 1e-8)
    return adjacency.multiply(1 / degree[:, None]).tocsr(), first, inverse


def surface_average(graph, weights, strength):
    adjacency, first, inverse = graph
    counts = np.bincount(inverse)
    original = np.zeros((len(first), weights.shape[1]), dtype=weights.dtype)
    np.add.at(original, inverse, weights)
    original /= counts[:, None]
    active = strength[first]
    delta = np.zeros_like(original)
    for _ in range(5):
        current = original + delta
        average = adjacency @ current
        delta = 0.64 * active[:, None] * (average - original)
    return delta[inverse]


def fair_extended_bends(points, joints, weights, graph, strength, poses):
    """Round the compression ridges seen after the knee and ankle unfold."""
    adjacency, first, inverse = graph
    strength = strength[first]
    active = np.flatnonzero(strength > 0.03)
    correction = np.zeros_like(points[first])
    for joint_matrices in poses:
        transform = np.einsum(
            "vw,vwij->vij", weights[first], joint_matrices[joints[first]]
        )
        linear = transform[:, :3, :3]
        posed = np.einsum("vij,vj->vi", linear, points[first]) + transform[:, :3, 3]
        fair = posed.copy()
        # A local pass in pose space cuts the ridges left by exactly where
        # one segment starts rotating away from the next.
        for _ in range(6):
            fair += 0.61 * strength[:, None] * (adjacency @ fair - fair)
        delta = fair[active] - posed[active]
        local = np.linalg.solve(linear[active], delta[..., None])[..., 0]
        limit = 0.0025
        correction[active] += local * np.minimum(
            1, limit / np.maximum(np.linalg.norm(local, axis=1), 1e-8)
        )[:, None]
    return correction[inverse] / len(poses)


def skin_vectors(names, attrs, model):
    joints = model.accessor(attrs["JOINTS_0"])
    weights = model.accessor(attrs["WEIGHTS_0"])
    dense = np.zeros((len(joints), len(names)), dtype=np.float32)
    np.add.at(dense, (np.arange(len(joints))[:, None], joints), weights)
    return joints, weights, dense


def reshape_limb_part(editor, part, centers, frame, names, species, poses):
    model = editor.original
    attrs = part["attributes"]
    positions = model.accessor(attrs["POSITION"])
    faces = model.accessor(part["indices"]).reshape(-1, 3)
    points = positions + frame
    old_joints, old_weights, dense = skin_vectors(names, attrs, model)
    # Use the same aggregated, bounded influences across exact UV duplicates.
    groups_before = groups(names, dense)
    shifts, strength, bends = limb_fields(points, groups_before, centers, species)
    graph = welded_graph(points, faces)
    deltas = surface_average(graph, dense, strength)
    indices = {name: i for i, name in enumerate(names)}
    deltas += 0.65 * change_attach(
        points, groups_before, centers, species, dense, indices
    )
    active = np.max(np.abs(deltas), axis=1) >= 0.0003
    # Use a shorter blend on the densely folded White's forelimb.
    influence = 0.30 if species == "whites" else 0.55
    weights = np.maximum(dense[active] + influence * deltas[active], 0)
    selected = np.argsort(-weights, axis=1, stable=True)[:, :4]
    selected_weights = np.take_along_axis(weights, selected, axis=1)
    selected_weights /= selected_weights.sum(axis=1, keepdims=True)
    joints, new_weights = old_joints.copy(), old_weights.copy()
    joints[active] = selected
    new_weights[active] = selected_weights
    editor.overwrite(attrs["JOINTS_0"], joints)
    editor.overwrite(attrs["WEIGHTS_0"], new_weights)

    if poses:
        fairing = 0.23 if species == "whites" else 0.48
        shifts += fairing * fair_extended_bends(
            positions + shifts, joints, new_weights, graph, bends, poses
        )
    tangents = model.accessor(attrs["TANGENT"]) if "TANGENT" in attrs else None
    updated, normal, tangent, _ = rounded_geometry(
        positions,
        positions + shifts,
        faces,
        model.accessor(attrs["NORMAL"]),
        tangents,
        weld=graph[2],
    )
    editor.overwrite(attrs["POSITION"], updated, bounds=True)
    editor.overwrite(attrs["NORMAL"], normal)
    if tangent is not None:
        editor.overwrite(attrs["TANGENT"], tangent)
    sculpted = np.count_nonzero(np.linalg.norm(updated - positions, axis=1) >= 0.0001)
    return sculpted, active.sum()


def refine(source, destination):
    editor = Editor(source)
    species = source.stem
    model = editor.original
    extras = editor.doc["asset"]["extras"]
    if extras.get("frog_anatomy_revision") != 2:
        raise ValueError(f"{source} needs the revision 2 contour pass")
    transforms = model.transforms(None, 0)
    frame = skin_frame(model, transforms)
    nodes = model.doc["nodes"]
    centers = {
        node["name"]: pose[:3, 3] for node, pose in zip(nodes, transforms, strict=True)
    }
    skin = model.doc["skins"][0]
    names = [nodes[index]["name"] for index in skin["joints"]]
    poses = []
    if species in ("whites", "bullfrog"):
        inverse = (
            model.accessor(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
        )
        poses = [
            model.transforms(clip, fraction)[skin["joints"]] @ inverse
            for clip, fraction in (("Big_Jump", 0.44), ("Swim", 0.26))
        ]
    counts = np.zeros(2, dtype=int)
    for mesh in model.doc["meshes"]:
        for part in mesh["primitives"]:
            body = (
                mesh["name"] == MODELS[species][0] and part["material"] == BODY[species]
            )
            limb = species == "red_eye_original" and mesh["name"].startswith(
                ("Continuous arm ", "Continuous leg ")
            )
            if body or limb:
                counts += reshape_limb_part(editor, part, centers, frame, names, species, poses)
    extras["frog_anatomy_revision"] = 3
    editor.write(destination)
    print(
        f"{species}: {counts[0]:,} sculpted vertices and {counts[1]:,} reweighted vertices",
        flush=True,
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("species", nargs="*", metavar="SPECIES")
    args = parser.parse_args()
    if args.source.resolve() == args.output.resolve():
        parser.error("Use separate source and output directories")
    unknown = set(args.species) - RADII.keys()
    if unknown:
        parser.error("Unknown species: " + ", ".join(sorted(unknown)))
    args.output.mkdir(parents=True, exist_ok=True)
    for name in args.species or RADII:
        asset = name + ".glb"
        refine(args.source / asset, args.output / asset)


if __name__ == "__main__":
    main()
