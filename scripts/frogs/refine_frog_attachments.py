"""Shape and reweight the proximal limb attachments on the two tree frogs."""

import argparse
from pathlib import Path

import numpy as np

from refine_frog_contours import MODELS, skin_frame, smooth
from refine_frog_limbs import BODY, joint_name, skin_vectors, welded_graph, window
from reshape_frogs import Editor, Rig, rounded_geometry


SPECIES = ("whites", "red_eye_original")
ATTACHMENTS = {
    "arm": ("upper_arm", (0.012, 0.010, 0.014), 0.00225, 0.24),
    "leg": ("thigh", (0.014, 0.012, 0.015), 0.00260, 0.28),
}


def write_weights(editor, attrs, joints, weights, dense, selected):
    """Keep the glTF four-influence limit and leave the rest of the mesh intact."""
    ranked = np.argsort(-dense[selected], axis=1, kind="stable")[:, :4]
    active = np.take_along_axis(dense[selected], ranked, axis=1)
    joints = joints.copy()
    weights = weights.copy()
    joints[selected] = ranked
    weights[selected] = active / active.sum(axis=1, keepdims=True)
    editor.overwrite(attrs["JOINTS_0"], joints)
    editor.overwrite(attrs["WEIGHTS_0"], weights)


def diffuse_shoulder_weights(positions, faces, points, weights):
    # The folded medial shoulder has much denser triangles than the outside
    # of the arm. Work on welded surface neighbours so the chest and upper
    # arm weights vary smoothly over the fold and across UV splits.
    graph, first, weld = welded_graph(positions, faces)
    mirrored = points[first].copy()
    mirrored[:, 0] = np.abs(mirrored[:, 0])
    mask = window(mirrored, (0.0285, 0.0305, 0.0102), (0.009, 0.013, 0.012))
    support = np.flatnonzero(mask > 0)
    local = graph[support][:, support].tocsr()
    total = np.bincount(weld)
    averaged = np.zeros_like(weights[first])
    np.add.at(averaged, weld, weights)
    averaged /= total[:, None]
    original = averaged[support]
    outside = (graph[support] @ averaged) - (local @ original)
    filtered = original.copy()
    for _ in range(32):
        filtered = local @ filtered + outside
    averaged[support] = original + (filtered - original) * mask[support, None]
    selected = mask[weld] > 0.001
    return averaged[weld], selected, weld


def white_idle_shape(editor, rig, mesh_index, frame):
    model = editor.original
    mesh = editor.doc["meshes"][mesh_index]
    skin = model.doc["skins"][0]
    names = [rig.names[i] for i in skin["joints"]]
    inverse = model.accessor(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    matrices = model.transforms("Living_Idle", 0.25)[skin["joints"]] @ inverse
    for part in mesh["primitives"]:
        attrs = part["attributes"]
        positions = model.accessor(attrs["POSITION"])
        if part["material"] == BODY["whites"]:
            faces = model.accessor(part["indices"]).reshape(-1, 3)
            _, _, dense = skin_vectors(names, attrs, model)
            smooth_weights, active, weld = diffuse_shoulder_weights(
                positions, faces, positions + frame, dense
            )
            original = np.einsum("vj,jkl->vkl", dense[active], matrices)
            fair = np.einsum("vj,jkl->vkl", smooth_weights[active], matrices)
            difference = fair - original
            delta = (
                np.einsum("vij,vj->vi", difference[:, :3, :3], positions[active])
                + difference[:, :3, 3]
            )
            # Convert from the crouch back into the mesh's blend-shape space.
            # This correction is only active where the idle swivel compresses
            # the shoulder. Walking and reaching keep their calibrated skinning.
            local = np.linalg.solve(original[:, :3, :3], delta[:, :, None])[:, :, 0]
            limit = np.maximum(np.linalg.norm(local, axis=1), 0.0012)
            request = positions.copy()
            request[active] += local * (0.0012 / limit)[:, None]
            normals = model.accessor(attrs["NORMAL"])
            tangents = model.accessor(attrs["TANGENT"])
            moved, normal, tangent, _ = rounded_geometry(
                positions, request, faces, normals, tangents, weld=weld
            )
            # Allow a little extra clearance at the ends of the breathing cycle.
            relief = 1.05
            target = {
                "POSITION": editor.append(relief * (moved - positions), "VEC3", bounds=True),
                "NORMAL": editor.append(relief * (normal - normals), "VEC3"),
                "TANGENT": editor.append(relief * (tangent[:, :3] - tangents[:, :3]), "VEC3"),
            }
        else:
            zero = editor.append(np.zeros_like(positions), "VEC3", bounds=True)
            target = {"POSITION": zero, "NORMAL": zero, "TANGENT": zero}
        part["targets"].append(target)

    mesh["weights"].append(0.0)
    mesh["extras"]["targetNames"].append("Shoulder crouch")
    mesh_node = next(i for i, n in enumerate(model.doc["nodes"]) if n.get("mesh") == mesh_index)
    output = {}
    for clip in editor.doc["animations"]:
        track = next(
            channel for channel in clip["channels"]
            if channel["target"] == {"node": mesh_node, "path": "weights"}
        )
        index = track["sampler"]
        old = clip["samplers"][index]
        key = old["output"], clip["name"] == "Living_Idle"
        if key not in output:
            throat = model.accessor(key[0])
            combined = np.column_stack((throat[:, 0], np.full(len(throat), key[1])))
            output[key] = editor.append(combined.reshape(-1, 1), "SCALAR")
        old["output"] = output[key]


def transfer(weights, fraction, destination):
    """Move a controlled share of skin support onto an attachment."""
    weights *= 1 - fraction[:, None]
    weights[:, destination] += fraction


def red_trunk(points, weights, centers, indices):
    offset = np.zeros_like(points)
    selected = np.zeros(len(points), dtype=bool)
    for side in ("L", "R"):
        for name, radii, depth, paint in ATTACHMENTS.values():
            bone = joint_name(name, side)
            center = centers[bone]
            sign = np.sign(center[0])
            # Carry the upper arm into the shoulder and the thigh into the
            # haunch. The crest of each contour is above the limb exit.
            raised = center + (-sign * 0.0025, 0.0020, 0.0010)
            fade = window(points, raised, np.array(radii))
            fade *= smooth(0.011, 0.024, points[:, 0] * sign)
            offset += np.array((sign * depth, -0.00062, 0.00025)) * fade[:, None]
            transfer(weights, paint * fade, indices[bone])
            selected |= fade > 0.0001
    return offset, selected


def red_root(weights, centers, indices, uv, kind, side):
    bone = joint_name(ATTACHMENTS[kind][0], side)
    center = centers[bone]
    sign = np.sign(center[0])
    span = uv[:, 0] * (3 if kind == "arm" else 4)
    cap = 1 - smooth(0.10, 0.55, span)
    offset = np.array((-sign * 0.00155, 0.00080, 0)) * cap[:, None]
    # Retain the head-to-trunk blend at the arm root and let the limb take
    # over gradually after it emerges from the flank.
    shoulder = weights[:, indices["Head"]].copy()
    spine = weights[:, indices["DEF-spine.003"]].copy()
    torso = shoulder + spine
    extra = 0.22 * smooth(0, 0.12, span) * (1 - smooth(0.30, 0.71, span))
    extra *= weights[:, indices[bone]]
    head = shoulder / np.maximum(torso, 1e-8)
    weights[:, indices[bone]] -= extra
    weights[:, indices["Head"]] += extra * head
    weights[:, indices["DEF-spine.003"]] += extra * (1 - head)
    return offset, cap + extra > 0.0001


def update_red(editor, rig):
    model = editor.original
    frame = skin_frame(model, rig.rest)
    names = [rig.names[i] for i in model.doc["skins"][0]["joints"]]
    indices = {name: row for row, name in enumerate(names)}
    for mesh in model.doc["meshes"]:
        for part in mesh["primitives"]:
            body = (
                mesh["name"] == MODELS["red_eye_original"][0]
                and part["material"] == BODY["red_eye_original"]
            )
            red_limb = mesh["name"].startswith(("Continuous arm ", "Continuous leg "))
            if not (body or red_limb):
                continue
            attrs = part["attributes"]
            positions = model.accessor(attrs["POSITION"])
            joints, weights, dense = skin_vectors(names, attrs, model)
            faces = model.accessor(part["indices"]).reshape(-1, 3)
            points = positions + frame
            if red_limb:
                _, kind, side = mesh["name"].split()
                uv = model.accessor(attrs["TEXCOORD_0"])
                offset, selected = red_root(dense, rig.centers, indices, uv, kind, side)
            else:
                offset, selected = red_trunk(points, dense, rig.centers, indices)
            tangents = model.accessor(attrs["TANGENT"]) if "TANGENT" in attrs else None
            updated, normals, tangent, _ = rounded_geometry(
                positions, positions + offset, faces,
                model.accessor(attrs["NORMAL"]), tangents,
            )
            editor.overwrite(attrs["POSITION"], updated, bounds=True)
            editor.overwrite(attrs["NORMAL"], normals)
            if tangents is not None:
                editor.overwrite(attrs["TANGENT"], tangent)
            write_weights(editor, attrs, joints, weights, dense, selected)


def refine(source, destination):
    editor = Editor(source)
    extras = editor.doc["asset"]["extras"]
    if not extras.get("frog_body_profile_revision") or extras.get("frog_attachment_revision"):
        raise ValueError(f"{source} needs the preceding body-profile GLB")
    rig = Rig(editor.original, source.stem)
    if source.stem == "whites":
        mesh_index = next(
            i for i, mesh in enumerate(editor.doc["meshes"]) if mesh["name"] == MODELS["whites"][0]
        )
        white_idle_shape(editor, rig, mesh_index, skin_frame(editor.original, rig.rest))
    else:
        update_red(editor, rig)
    extras["frog_attachment_revision"] = 1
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
