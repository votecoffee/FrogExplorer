
"""Fit the red-eyed tree frog's limb pivots and body to live references."""

import argparse
from pathlib import Path

import numpy as np
from scipy.spatial.transform import Rotation

from refine_frog_contours import skin_frame, smooth
from refine_frog_landings import arm_bend, sampled_track, solve_limb, store_track
from refine_red_eye_face_shape import REVISION, SPECIES, deform_part
from refine_red_eye_nares import MUZZLE
from reshape_frogs import Editor, Rig, smooth_skin_displacement


# Positions are symmetric in the bind frame. The palm and tarsus stay
# at their authored reach while the girdles move in under the torso.
JOINT_MOVES = {
    "upper_arm": (-.0033, -.00165, -.0017),
    "forearm": (-.0034, .0008, -.00115),
    "thigh": (-.00315, -.00105, -.0012),
    "shin": (-.0018, .00165, -.0020),
}
CHAINS = (
    (("upper_arm", "forearm", "hand"), ("elbow", "wrist")),
    (("thigh", "shin", "tarsus"), ("knee", "ankle")),
)


def pivot_offsets(rig):
    rig.moves.fill(0)
    limbs = []
    for side in ("L", "R"):
        mirror = np.array((1 if side == "R" else -1, 1, 1))
        for stem, offset in JOINT_MOVES.items():
            rig.moves[rig.nodes[f"DEF-{stem}.{side}"]] = mirror * offset
        for names, supports in CHAINS:
            chain = [rig.nodes[f"DEF-{stem}.{side}"] for stem in names]
            helpers = [rig.nodes[f"DEF-{stem}_skin.{side}"] for stem in supports]
            root, middle, end = rig.rest[chain, :3, 3]
            shift = rig.moves[chain[0]]
            wanted_middle = middle + rig.moves[chain[1]]
            # Fit the new bend to both original segment lengths. This
            # keeps the shoulder and hip moves from shortening reach.
            bent, _ = arm_bend(
                root + shift, middle + shift, end + shift,
                end, wanted_middle - (root + shift),
            )
            rig.moves[chain[1]] = bent - middle
            for joint, helper in zip(chain[1:], helpers, strict=True):
                rig.moves[helper] = rig.moves[joint]
            limbs.append((chain, helpers))
    rig.new_rest = rig.rest.copy()
    rig.new_rest[:, :3, 3] += rig.moves
    return limbs


def torso_contour(points):
    x, y, z = points.T
    side = np.abs(x)
    torso = smooth(-.052, -.032, z) * (1 - smooth(.010, .036, z))
    crown = smooth(.041, .0565, y) * (1 - smooth(.012, .029, side))
    rear = (1 - smooth(-.052, -.027, z)) * smooth(.029, .042, y)
    taper = smooth(.007, .023, side)
    return np.column_stack((
        -np.sign(x) * taper * (.00070 * torso + .00175 * rear),
        -.00265 * torso * crown - .00082 * rear,
        (.00130 + .00125 * taper) * rear,
    ))


def sculpt_skin(editor, rig):
    model = editor.original
    frame = skin_frame(model, rig.rest)
    skin = model.doc["skins"][0]["joints"]
    joint_shift = rig.moves[skin]
    for mesh in model.doc["meshes"]:
        name = mesh["name"]
        trunk = name == MUZZLE
        if not trunk and not name.startswith(("Continuous arm ", "Continuous leg ")):
            continue
        for part in mesh["primitives"]:
            attrs = part["attributes"]
            bones = model.accessor(attrs["JOINTS_0"])
            weights = model.accessor(attrs["WEIGHTS_0"])
            shifts = np.sum(joint_shift[bones] * weights[:, :, None], axis=1)
            if not trunk:
                p = model.accessor(attrs["POSITION"]) + frame
                side = name[-1]
                end = "hand" if name.startswith("Continuous arm ") else "tarsus"
                distal = rig.centers[f"DEF-{end}.{side}"]
                fade = smooth(.0035, .011, np.linalg.norm(p - distal, axis=1))
                shifts = smooth_skin_displacement(p, shifts, .0029) * fade[:, None]

            def sculpt(points, _mesh):
                if trunk:
                    return torso_contour(points) + .45 * shifts
                return shifts

            deform_part(editor, name, part, frame, sculpt)


def limb_poses(model, rig, action, times, joint_ids):
    """Sample the original root-to-limb paths on a shared time grid."""
    tracks = {(c["target"]["node"], c["target"]["path"]): c for c in action["channels"]}
    pose = np.broadcast_to(np.eye(4), (len(times), len(rig.names), 4, 4)).copy()
    evaluated = set()

    def fill(node):
        if node in evaluated:
            return
        parent = rig.parents.get(node)
        rest = rig.rest[node] if parent is None else np.linalg.solve(rig.rest[parent], rig.rest[node])
        local = np.broadcast_to(rest, (len(times), 4, 4)).copy()

        rotation = tracks.get((node, "rotation"))
        if rotation is not None:
            local[:, :3, :3] = Rotation.from_quat(sampled_track(model, action, rotation, times)).as_matrix()
        translation = tracks.get((node, "translation"))
        if translation is not None:
            local[:, :3, 3] = sampled_track(model, action, translation, times)
        scale = tracks.get((node, "scale"))
        if scale is not None:
            local[:, :3, :3] *= sampled_track(model, action, scale, times)[:, None, :]

        if parent is None:
            pose[:, node] = local
        else:
            fill(parent)
            pose[:, node] = pose[:, parent] @ local
        evaluated.add(node)

    for joint in joint_ids:
        fill(joint)
    return pose


def retarget_clips(editor, rig, limbs):
    model = editor.original
    local_shift = {
        node: np.linalg.solve(rig.rest[parent, :3, :3], rig.moves[node] - rig.moves[parent])
        for node, parent in rig.parents.items()
    }
    driven_nodes = {node for chain, helpers in limbs for node in (*chain, *helpers)}
    for action in editor.doc["animations"]:
        clip = action["name"]
        original = next(a for a in model.doc["animations"] if a["name"] == clip)
        duration = float(max(model.accessor(s["input"])[-1, 0] for s in original["samplers"]))
        # Preserve authored key times and sample between them where the
        # existing contact paths curve through a reach or landing.
        key_times = [model.accessor(s["input"]).ravel() for s in original["samplers"]]
        regular = np.linspace(0, duration, max(2, round(duration * 34) + 1))
        times = np.unique(np.concatenate([*key_times, regular]).astype("<f4"))
        curves = {node: np.empty((len(times), 4)) for node in sorted(driven_nodes)}
        girdles = {chain[0]: np.empty((len(times), 3)) for chain, _ in limbs}
        glides = set()

        for i, pose in enumerate(limb_poses(model, rig, original, times, driven_nodes)):
            moved = pose.copy()
            rotations = Rotation.from_matrix(pose[:, :3, :3])
            for chain, helpers in limbs:
                for node in chain:
                    parent = rig.parents[node]
                    moved[node, :3, 3] += (
                        moved[parent, :3, 3] - pose[parent, :3, 3]
                        + pose[parent, :3, :3] @ local_shift[node]
                    )
                root, _, end = chain
                target = pose[end, :3, 3]
                ray = target - moved[root, :3, 3]
                distance = np.linalg.norm(ray)
                lengths = np.linalg.norm(np.diff(moved[chain, :3, 3], axis=0), axis=1)
                travel = max(0.0, distance - (lengths.sum() - .00062))
                if travel:
                    # At full extension let the girdle follow the reach
                    # instead of dragging a planted pad off its path.
                    moved[chain, :3, 3] += ray * (travel / distance)
                    glides.add(root)
                parent = moved[rig.parents[root]]
                girdles[root][i] = np.linalg.solve(parent[:3, :3], moved[root, :3, 3] - parent[:3, 3])

                bend = None
                if clip == "Folded_Rest" and rig.names[chain[0]].startswith("DEF-thigh."):
                    # Let the shin settle alongside the lower flank as
                    # the knee finishes folding around its pinned ankle.
                    amount = .082 * smooth(.22, .90, times[i] / duration)
                    axis = pose[chain[-1], :3, 3] - moved[chain[0], :3, 3]
                    sign = np.sign(rig.rest[chain[0], 0, 3])
                    bend = Rotation.from_rotvec(axis * (sign * amount / np.linalg.norm(axis)))
                solved = solve_limb(moved, rig, chain, target, bend_rotation=bend)
                for node, rotation in zip(chain, solved, strict=True):
                    curves[node][i] = rotation
                # The skin supports share the same parent and use half
                # of the change in the associated joint's local bend.
                for joint, helper in zip(chain[1:], helpers, strict=True):
                    parent_inv = rotations[rig.parents[joint]].inv()
                    original_joint = parent_inv * rotations[joint]
                    authored_helper = parent_inv * rotations[helper]
                    target = Rotation.from_quat(curves[joint][i])
                    half = Rotation.from_rotvec(.5 * (target * original_joint.inv()).as_rotvec())
                    curves[helper][i] = (half * authored_helper).as_quat()

        tracks = {(c["target"]["node"], c["target"]["path"]): c for c in action["channels"]}
        time_key = editor.append(times[:, None], "SCALAR", bounds=True)
        values = {(node, "rotation"): quats for node, quats in curves.items()}
        values.update({(node, "translation"): girdles[node] for node in sorted(glides)})
        for (node, path), samples in values.items():
            track = tracks.get((node, path))
            if track is None:
                track = {"target": {"node": node, "path": path}, "sampler": 0}
                action["channels"].append(track)
            store_track(editor, action, track, time_key, samples)


def refine(source, destination):
    editor = Editor(source)
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 15 or extras.get("red_eye_rest_revision") != 1:
        raise ValueError(f"{source} needs the video-guided red-eyed tree frog")
    if extras.get("red_eye_body_joint_revision"):
        raise ValueError(f"{source} already has the body and joint fit")
    rig = Rig(editor.original, SPECIES)
    limbs = pivot_offsets(rig)
    rig.apply(editor)
    sculpt_skin(editor, rig)
    retarget_clips(editor, rig, limbs)
    extras["red_eye_body_joint_revision"] = 1
    editor.write(destination)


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
