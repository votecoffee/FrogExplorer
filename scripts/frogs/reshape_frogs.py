"""Reshape FrogExplorer's skinned assets through their existing glTF rigs."""

import argparse
import copy
import json
import struct
from collections import Counter
from pathlib import Path

import numpy as np
from frog_anatomy_profiles import (
    LANDMARKS,
    limb_offset,
    tissue_offset,
    white_face_attachment,
)
from frog_hind_feet import add_feet
from frog_surface_gltf import Model
from scipy.ndimage import gaussian_filter, map_coordinates


class Editor:
    """Replace binary accessors and preserve opaque material and image bytes."""

    def __init__(self, path):
        self.original = Model(path)
        self.doc = copy.deepcopy(self.original.doc)
        self.data = bytearray(self.original.data)

    def overwrite(self, index, array, bounds=False):
        source = self.original.accessor(index)
        target = np.ndarray(
            source.shape,
            source.dtype,
            self.data,
            self.offset(index),
            source.strides,
        )
        if target.shape != array.shape:
            raise ValueError(f"Unexpected accessor shape for {index}: {array.shape}")
        target[:] = array
        if bounds:
            self.doc["accessors"][index].update(
                min=target.min(axis=0).tolist(), max=target.max(axis=0).tolist()
            )

    def offset(self, index):
        accessor = self.doc["accessors"][index]
        view = self.doc["bufferViews"][accessor["bufferView"]]
        return view.get("byteOffset", 0) + accessor.get("byteOffset", 0)

    def append(self, array, kind, dtype="<f4", target=None, bounds=False):
        array = np.asarray(array, dtype=dtype)
        kind_type = {"<f4": 5126, "<u2": 5123, "<u4": 5125}
        data = array.tobytes()
        self.data.extend(b"\0" * (-len(self.data) % 4))
        view = {"buffer": 0, "byteOffset": len(self.data), "byteLength": len(data)}
        if target:
            view["target"] = target
        number = len(self.doc["bufferViews"])
        self.doc["bufferViews"].append(view)
        self.data.extend(data)
        accessor = {
            "bufferView": number,
            "componentType": kind_type[dtype],
            "count": len(array),
            "type": kind,
        }
        if bounds:
            accessor.update(
                min=array.min(axis=0).tolist(), max=array.max(axis=0).tolist()
            )
        self.doc["accessors"].append(accessor)
        return len(self.doc["accessors"]) - 1

    def write(self, path):
        self.data.extend(b"\0" * (-len(self.data) % 4))
        self.doc["buffers"][0]["byteLength"] = len(self.data)
        raw = json.dumps(self.doc, separators=(",", ":")).encode("utf-8")
        raw += b" " * (-len(raw) % 4)
        with path.open("wb") as stream:
            stream.write(
                struct.pack(
                    "<4sIII4s",
                    b"glTF",
                    2,
                    28 + len(raw) + len(self.data),
                    len(raw),
                    b"JSON",
                )
            )
            stream.write(raw)
            stream.write(struct.pack("<I4s", len(self.data), b"BIN\0"))
            stream.write(self.data)


class Rig:
    def __init__(self, model, species):
        self.species = species
        self.rest = model.transforms(None, 0)
        self.names = [node["name"] for node in model.doc["nodes"]]
        self.nodes = {name: i for i, name in enumerate(self.names)}
        self.parents = {
            child: i
            for i, node in enumerate(model.doc["nodes"])
            for child in node.get("children", [])
        }
        self.centers = dict(zip(self.names, self.rest[:, :3, 3], strict=True))
        self.moves = self.landmark_moves()
        self.new_rest = self.rest.copy()
        self.new_rest[:, :3, 3] += self.moves

    def landmark_moves(self):
        recipe = LANDMARKS[self.species]
        if self.species == "red_eye_original":
            targets = {
                "DEF-spine.003": np.array((0.0, 1.1, 1.0)),
                "Head": np.array((0.0, 0.6, -0.7)),
            }
        else:
            spine = ["DEF-spine", *(f"DEF-spine.{i:03d}" for i in range(1, 7))]
            targets = {
                name: np.array(move)
                for name, move in zip(spine, recipe["spine"], strict=True)
            }
        for side in ("L", "R"):
            mirror = np.array((np.sign(self.centers[f"DEF-hand.{side}"][0]), 1, 1))
            for chain, poses in (
                (("DEF-upper_arm", "DEF-forearm", "DEF-hand"), recipe["fore"]),
                (("DEF-thigh", "DEF-shin", "DEF-foot"), recipe["hind"]),
            ):
                for name, target in zip(chain, poses, strict=True):
                    targets[f"{name}.{side}"] = np.asarray(target) * mirror
                for index, name in enumerate(chain[:2]):
                    halfway = 0.5 * (
                        np.array(poses[index]) + np.array(poses[index + 1])
                    )
                    targets[f"{name}.{side}.001"] = halfway * mirror
            for helper, joint in (
                ("DEF-elbow_skin", "DEF-forearm"),
                ("DEF-wrist_skin", "DEF-hand"),
                ("DEF-knee_skin", "DEF-shin"),
                ("DEF-ankle_skin", "DEF-tarsus"),
            ):
                if f"{helper}.{side}" in self.nodes:
                    if joint == "DEF-tarsus":
                        targets[f"{joint}.{side}"] = (
                            np.asarray(recipe["hind"][-1]) * mirror
                        )
                    targets[f"{helper}.{side}"] = targets[f"{joint}.{side}"]

            # Eyes and animated lids share the same relocated pivot.
            parent = "Head" if self.species == "red_eye_original" else "DEF-spine.006"
            move = targets[parent] + np.asarray(recipe["eye"]) * mirror
            for stem in ("FX_eye", "FX_lid", "Lid"):
                targets[f"{stem}.{side}"] = move

            # Shorten the projecting toad fingers and fan the arboreal hands.
            if self.species == "red_eye_original":
                for i in range(1, 5):
                    name = f"Digit_hand_{i}.{side}"
                    displacement = np.array(((i - 2.5) * 0.31, 0.0, 0.0)) * mirror
                    targets[name] = targets[f"DEF-hand.{side}"] + displacement
                    targets[name + "_tip"] = targets[name] + displacement
            else:
                hand_move = targets[f"DEF-hand.{side}"]
                palm = self.centers[f"DEF-hand.{side}"]
                foot_move = targets[f"DEF-foot.{side}"]
                for number, digit in enumerate(("index", "middle", "ring", "pinky")):
                    for segment in (1, 2):
                        finger = f"DEF-f_{digit}.{segment:03d}.{side}"
                        if finger not in self.nodes:
                            continue
                        if self.species == "american_toad":
                            vector = (self.centers[finger] - palm) * 1000
                            vector[1] = 0
                            targets[finger] = hand_move - 0.16 * vector
                        elif self.species == "whites":
                            targets[finger] = (
                                hand_move
                                + np.array(
                                    (
                                        (number - 1.5) * segment * 0.47,
                                        0.0,
                                        -0.42 * segment,
                                    )
                                )
                                * mirror
                            )
                        if self.species == "bullfrog" and digit == "ring":
                            name = f"DEF-r_{digit}.{segment:03d}.{side}"
                            targets[name] = foot_move + np.array((0, 0, 1.6 * segment))

        if self.species == "american_toad":
            # The inherited idle clip folds the scanned limbs toward the floor
            # after binding. Set the stance height after that articulation.
            stance_shift_mm = np.array((0.0, -4.75, 0.0))
            targets = {name: delta + stance_shift_mm for name, delta in targets.items()}

        resolved = {}

        def move(index):
            if index not in resolved:
                name = self.names[index]
                if name in targets:
                    resolved[index] = targets[name] * 0.001
                elif index in self.parents:
                    resolved[index] = move(self.parents[index])
                else:
                    resolved[index] = np.zeros(3)
            return resolved[index]

        return np.array([move(i) for i in range(len(self.names))])

    def apply(self, editor):
        changed = {}
        for index, node in enumerate(editor.doc["nodes"]):
            parent = self.parents.get(index)
            if parent is None:
                continue
            relative = self.moves[index] - self.moves[parent]
            if not np.any(relative):
                continue
            delta = np.linalg.solve(self.rest[parent, :3, :3], relative)
            if "matrix" in node:
                raise ValueError("Expected a joint with decomposed transforms")
            node["translation"] = (
                np.asarray(node.get("translation", (0, 0, 0))) + delta
            ).tolist()
            changed[index] = delta
        self.translate_animation(editor, changed)
        for skin in editor.doc["skins"]:
            index = skin["inverseBindMatrices"]
            old = editor.original.accessor(index).reshape(-1, 4, 4).transpose(0, 2, 1)
            bind_frame = self.rest[skin["joints"]] @ old
            revised = np.linalg.inv(self.new_rest[skin["joints"]]) @ bind_frame
            editor.overwrite(index, revised.transpose(0, 2, 1).reshape(-1, 16))
        return len(changed)

    @staticmethod
    def translate_animation(editor, deltas):
        # An accessor can be shared between multiple channels. Rewrite unique
        # outputs in-place and clone shared ones when their joint moves.
        outputs = Counter(
            sampler["output"]
            for action in editor.doc["animations"]
            for sampler in action["samplers"]
        )
        copies = {}
        for action in editor.doc["animations"]:
            usage = Counter(track["sampler"] for track in action["channels"])
            for channel in action["channels"]:
                target = channel["target"]
                if target["path"] != "translation" or target["node"] not in deltas:
                    continue
                sampler_index = channel["sampler"]
                sampler = action["samplers"][sampler_index]
                original_index = sampler["output"]
                delta = deltas[target["node"]]
                values = editor.original.accessor(original_index).copy()
                if sampler.get("interpolation") == "CUBICSPLINE":
                    values[1::3] += delta
                else:
                    values += delta
                if usage[sampler_index] == 1 and outputs[original_index] == 1:
                    editor.overwrite(original_index, values)
                else:
                    key = original_index, tuple(delta)
                    if key not in copies:
                        copies[key] = editor.append(values, "VEC3")
                    if usage[sampler_index] > 1:
                        sampler = dict(sampler)
                        channel["sampler"] = len(action["samplers"])
                        action["samplers"].append(sampler)
                    sampler["output"] = copies[key]


def normals_for(points, triangles):
    edges = points[triangles[:, 1:]] - points[triangles[:, :1]]
    return np.cross(edges[:, 0], edges[:, 1])


def normalized(rows):
    return rows / np.maximum(np.linalg.norm(rows, axis=1)[:, None], 1e-24)


def smooth_skin_displacement(points, shifts, spacing):
    """Interpolate a displacement field through a densely sampled scan."""
    coordinates = (points - points.min(axis=0)) / spacing + 4
    cells = np.rint(coordinates).astype(int)
    shape = tuple(cells.max(axis=0) + 5)
    density = np.zeros(shape, dtype="f4")
    np.add.at(density, tuple(cells.T), 1)
    density = map_coordinates(gaussian_filter(density, 0.98), coordinates.T, order=1)
    values = []
    for axis in range(3):
        grid = np.zeros(shape, dtype="f4")
        np.add.at(grid, tuple(cells.T), shifts[:, axis])
        values.append(
            map_coordinates(gaussian_filter(grid, 0.98), coordinates.T, order=1)
        )
    return np.asarray(values).T / np.maximum(density[:, None], 1e-10)


def rounded_geometry(source, requested, triangles, normals, tangents, *, weld=None):
    # Keep duplicated UV seam positions together while attenuating any local
    # triangle turn-over. The original authored normals retain their shading.
    if weld is None:
        _, weld = np.unique(np.round(source, 7), axis=0, return_inverse=True)
    old_face = normals_for(source, triangles)
    area = np.linalg.norm(old_face, axis=1)
    count = int(weld.max()) + 1
    shared = np.zeros((count, 3))
    np.add.at(shared, weld, requested - source)
    offsets = (shared / np.bincount(weld)[:, None])[weld]
    weld_faces = weld[triangles]
    neighbors = np.concatenate(
        (weld_faces[:, (0, 1)], weld_faces[:, (1, 2)], weld_faces[:, (2, 0)])
    )
    edges = source[triangles[:, 1:]] - source[triangles[:, :1]]
    area_threshold = np.maximum(1e-10, np.max(np.sum(edges**2, axis=2), axis=1) * 0.025)
    valid = area > area_threshold

    def flipped(faces):
        return valid & (np.sum(faces * old_face, axis=1) < area**2 * 0.018)

    # Reset local attenuation when a target is too aggressive. Carrying a
    # dense collection of pinched vertices through every retry sculpts ridges
    # into what should be a smooth muzzle or shoulder.
    for strength in (1.0, 0.85, 0.72, 0.61, 0.50, 0.38, 0.25, 0.15):
        factors = np.full(count, strength)
        for _ in range(16):
            new = source + offsets * factors[weld, None]
            faces = normals_for(new, triangles)
            folded = flipped(faces)
            if not folded.any():
                break
            affected = np.unique(weld[triangles[folded]])
            near = neighbors[np.isin(neighbors, affected).any(axis=1)].ravel()
            factors[np.unique(near)] *= 0.91
            factors[affected] *= 0.72
        if not flipped(faces).any():
            break
    else:
        raise ValueError("A requested shape still flips triangles")

    def weld_normals(face):
        components = np.zeros((len(factors), 3))
        face = normalized(face) * np.sqrt(np.linalg.norm(face, axis=1))[:, None]
        for corner in triangles.T:
            np.add.at(components, weld[corner], face)
        return normalized(components)[weld]

    a, b = weld_normals(old_face), weld_normals(faces)
    v = np.cross(a, b)
    c = np.sum(a * b, axis=1)

    def rotate(axes):
        cross = np.cross(v, axes)
        return normalized(
            axes + cross + np.cross(v, cross) / np.maximum(1 + c, 0.05)[:, None]
        )

    n = rotate(normals)
    if tangents is not None:
        tangent = rotate(tangents[:, :3])
        tangent = normalized(tangent - np.sum(tangent * n, axis=1)[:, None] * n)
        tangents = np.column_stack((tangent, tangents[:, 3]))
    return (
        new,
        n,
        tangents,
        (strength, int(np.count_nonzero(factors < strength - 0.001))),
    )


def reshape_meshes(editor, rig):
    model = editor.original
    identity = np.eye(4)
    visited = set()
    moved = damped = 0
    for node in model.doc["nodes"]:
        if "mesh" not in node or "skin" not in node:
            continue
        skin = model.doc["skins"][node["skin"]]
        joint_nodes = np.asarray(skin["joints"])
        mesh = model.doc["meshes"][node["mesh"]]
        inverse = (
            model.accessor(skin["inverseBindMatrices"])
            .reshape(-1, 4, 4)
            .transpose(0, 2, 1)
        )
        frames = rig.rest[joint_nodes] @ inverse
        frame = np.median(frames, axis=0)
        if not np.allclose(frames, frame, atol=3e-5) or not np.allclose(
            frame[:3, :3], identity[:3, :3], atol=1e-5
        ):
            raise ValueError(f"Unexpected mesh bind space for {mesh['name']}")
        for material in mesh["primitives"]:
            ids = material["attributes"]
            pos = ids["POSITION"]
            if pos in visited:
                raise ValueError("Unexpected mesh reuse in geometry pass")
            visited.add(pos)
            weights = model.accessor(ids["WEIGHTS_0"])
            joints = joint_nodes[model.accessor(ids["JOINTS_0"])]
            lookup = np.asarray(rig.names)[joints]
            p = model.accessor(pos).astype("f8")
            world = p + frame[:3, 3]
            shifts = np.einsum("vi,vij->vj", weights, rig.moves[joints])
            shifts += limb_offset(world, rig.centers, lookup, weights, rig.species)
            if len(p) > 40000:
                shifts = smooth_skin_displacement(world, shifts, 0.0015)
            if rig.species == "whites":
                attachment = white_face_attachment(world)[:, None]
                head = rig.moves[rig.nodes["DEF-spine.006"]]
                shifts += attachment * (head - shifts)
                if mesh["name"].startswith("Closed_Oral_Pouch"):
                    # Keep the inner pouch behind the lip corners at rest.
                    shifts[:, 0] -= world[:, 0] * 0.14
                if mesh["name"] in ("Sphere.002", "Sphere.003"):
                    side = "L" if world[:, 0].mean() > 0 else "R"
                    eye_center = rig.centers[f"FX_eye.{side}"]
                    shifts += 0.04 * (world - eye_center)
            shifts += tissue_offset(world, rig.species)
            normal = model.accessor(ids["NORMAL"])
            tangent = model.accessor(ids["TANGENT"]) if "TANGENT" in ids else None
            triangles = model.accessor(material["indices"]).reshape(-1, 3)
            try:
                p, normal, tangent, corrected = rounded_geometry(
                    p, p + shifts, triangles, normal, tangent
                )
            except ValueError as error:
                raise ValueError(f"{rig.species} / {mesh['name']}: {error}") from error
            moved += int(np.count_nonzero(np.linalg.norm(shifts, axis=1) > 0.0002))
            strength, local_count = corrected
            if strength < 0.70 and len(p) > 20000:
                print(
                    f"{rig.species} / {mesh['name']}: global displacement scaled to {strength:.0%}"
                )
            damped += local_count
            editor.overwrite(pos, p, bounds=True)
            editor.overwrite(ids["NORMAL"], normal)
            if tangent is not None:
                editor.overwrite(ids["TANGENT"], tangent)
    return moved, damped


def reshape(source, destination):
    editor = Editor(source)
    name = source.stem
    if editor.doc["asset"].get("extras", {}).get("frog_anatomy_revision"):
        raise ValueError(f"{source} has already received the anatomy pass")
    rig = Rig(editor.original, name)
    moved, damped = reshape_meshes(editor, rig)
    joints = rig.apply(editor)
    toes = add_feet(editor, rig)
    editor.doc["asset"].setdefault("extras", {})["frog_anatomy_revision"] = 1
    editor.write(destination)
    print(
        f"{name}: {moved:,} vertices moved over 0.2 mm, {joints} joint offsets, "
        f"{damped:,} vertices attenuated to preserve triangle winding, "
        f"{toes // 2} medial hind toes added",
        flush=True,
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("species", nargs="*", metavar="SPECIES")
    args = parser.parse_args()
    unknown = set(args.species) - LANDMARKS.keys()
    if unknown:
        parser.error("Unknown species: " + ", ".join(sorted(unknown)))
    if args.source.resolve() == args.output.resolve():
        parser.error("Use separate source and output directories")
    args.output.mkdir(parents=True, exist_ok=True)
    for name in args.species or LANDMARKS:
        reshape(args.source / (name + ".glb"), args.output / (name + ".glb"))


if __name__ == "__main__":
    main()
