"""Refine feature contours on FrogExplorer's rigged anatomy assets."""

import argparse
import re
from itertools import pairwise
from pathlib import Path

import numpy as np
from frog_hind_feet import FootMesh, membrane, unit
from reshape_frogs import Editor, rounded_geometry

MODELS = {
    "whites": ("Whites_V12_ContinuousBody.004", 3),
    "bullfrog": ("American_Bullfrog_LoftedSkin.004", 1),
    "red_eye_original": ("Original continuous trunk and muzzle", None),
    "american_toad": ("Q11761-1all-3.001", None),
}
FINGERS = ("index", "middle", "ring", "pinky")
DIGIT_PAD = re.compile(r"(hand|foot) adhesive disc (\d) ([LR])")


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def bump(p, center, radius):
    return np.exp(-np.sum(((p - center) / radius) ** 2, axis=1))


def skin_frame(model, transforms):
    skin = model.doc["skins"][0]
    inverse = model.accessor(skin["inverseBindMatrices"]).reshape(-1, 4, 4)
    frames = transforms[skin["joints"]] @ inverse.transpose(0, 2, 1)
    frame = np.median(frames, axis=0)
    if not np.allclose(frames, frame, atol=3e-5) or not np.allclose(
        frame[:3, :3], np.eye(3), atol=1e-5
    ):
        raise ValueError("Unexpected bind space")
    return frame[:3, 3]


def eardrums(model, mesh, material, frame):
    part = next(p for p in mesh["primitives"] if p["material"] == material)
    points = model.accessor(part["attributes"]["POSITION"]) + frame
    features = {}
    for side in (1, -1):
        local = points[points[:, 0] * side > 0]
        low, high = local.min(axis=0), local.max(axis=0)
        center = (low + high) / 2
        center[0] = np.median(local[:, 0])
        features[side] = center, (high[1:] - low[1:]) / 2
    return features


def ear_shape(p, ears, species):
    result = np.zeros_like(p)
    bullfrog = species == "bullfrog"
    for side, (center, radius) in ears.items():
        relative = p - center
        height, forward = (relative[:, 1:] / radius).T
        distance = np.hypot(height, forward)
        face = p[:, 0] * side > 0
        # Deform the membrane and adjacent cheek through the same field.
        # Compress lateral depth monotonically so overlapping source
        # surfaces retain their front-to-back order.
        middle = (1 - smooth(0.48, 0.99, distance)) * face
        if bullfrog:
            flatten = np.clip(0.00068 + 0.27 * side * relative[:, 0], -0.002, 0.00132)
        else:
            flatten = 0.0004
        result[:, 0] -= side * flatten * middle
        angle = np.arctan2(height, forward) % (2 * np.pi)
        if bullfrog:
            # From just behind the eye, over the ear and down its back rim.
            sweep = smooth(0.50, 0.93, angle) * (1 - smooth(3.10, 3.63, angle))
            ridge = np.exp(-(((distance - 1.25) / 0.22) ** 2))
            depth = 0.00183
        else:
            # The White's fold is heavier above the ear and runs caudally.
            sweep = smooth(0.32, 0.71, angle) * (1 - smooth(2.43, 3.20, angle))
            ridge = np.exp(-(((distance - 1.33) / 0.29) ** 2))
            depth = 0.00119
        ridge *= sweep * smooth(1.02, 1.15, distance)
        ridge *= np.exp(-((relative[:, 0] / 0.0041) ** 2)) * face
        result[:, 0] += side * depth * ridge
        result[:, 1] += 0.00066 * ridge * np.maximum(np.sin(angle), 0)

        if not bullfrog:
            # Fill the shoulder root in front of the humerus so the flank
            # rolls toward the forelimb instead of stopping at a sharp edge.
            x, y, z = center
            mantle = bump(p, (x, y - 0.008, z - 0.010), (0.008, 0.008, 0.011))
            result[:, 0] += side * 0.0011 * mantle
            result[:, 1] += 0.0006 * mantle
    return result


def toad_head(p, centers):
    result = np.zeros_like(p)
    for side in ("L", "R"):
        eye = centers[f"FX_eye.{side}"]
        sign = np.sign(eye[0])
        mirror = np.array((sign, 1, 1))
        # The crest starts forward and medial to the eye and turns outward.
        # The raised gland begins beyond the short intervening depression.
        points = (
            (
                eye + mirror * (-0.004, 0.004, 0.007),
                (0.0036, 0.0041, 0.0060),
                mirror * (0.0, 0.00089, 0.0),
            ),
            (
                eye + mirror * (-0.003, 0.005, 0.000),
                (0.0032, 0.0038, 0.0066),
                mirror * (-0.00024, 0.0011, 0.0),
            ),
            (
                eye + mirror * (0.001, 0.004, -0.007),
                (0.0048, 0.0045, 0.0035),
                mirror * (0.00029, 0.00117, 0.0),
            ),
            (
                eye + mirror * (0.007, 0.000, -0.015),
                (0.0081, 0.0076, 0.0050),
                mirror * (-0.00018, -0.00185, 0.0),
            ),
            (
                eye + mirror * (0.008, 0.001, -0.024),
                (0.0075, 0.0077, 0.0105),
                mirror * (0.00121, 0.0024, -0.0001),
            ),
            (
                eye + mirror * (0.013, 0.000, -0.033),
                (0.0065, 0.0074, 0.0082),
                mirror * (0.00113, 0.00191, 0.0004),
            ),
        )
        for center, radius, offset in points:
            result += bump(p, center, radius)[:, None] * offset
    return result


def red_muzzle(p, centers):
    offsets = np.zeros_like(p)
    for side in ("L", "R"):
        eye = centers[f"FX_eye.{side}"]
        sign = np.sign(eye[0])
        # Carry the cheek under the orbit toward the corner of the mouth.
        cheek = eye + (sign * -0.003, -0.012, 0.004)
        mask = bump(p, cheek, (0.010, 0.006, 0.017))
        offsets[:, 0] += sign * 0.00074 * mask
        offsets[:, 1] -= 0.00048 * mask
    return offsets


def red_pad(p, mesh_name, centers):
    pad = DIGIT_PAD.fullmatch(mesh_name)
    kind, number, side = pad.groups()
    bone = f"Digit_{kind}_{number}.{side}"
    origin = centers[bone]
    tip = centers[bone + "_tip"]
    direction = unit((tip - origin) * (1, 0, 1))
    lateral = np.cross(direction, (0, 1, 0))
    center = (p.max(axis=0) + p.min(axis=0)) / 2
    local = p - center
    long = local @ direction
    width = local @ lateral
    face = smooth(long.min(), 0.0002, long)
    # Round and lengthen the adhesive pad in the direction of its digit
    # while protecting the plantar contact plane and proximal attachment.
    offset = (
        0.19 * long[:, None] * direction - 0.12 * width[:, None] * lateral
    ) * face[:, None]
    offset[:, 1] += 0.14 * (p[:, 1] - p[:, 1].min()) * face
    return offset


def white_hand_webbing(editor, model, main, centers, frame):
    doc = editor.doc
    skin = doc["skins"][0]
    indices = {doc["nodes"][node]["name"]: i for i, node in enumerate(skin["joints"])}
    root = doc["scenes"][doc.get("scene", 0)]["nodes"][0]
    body = next(part for part in main["primitives"] if part["material"] == 2)
    p = model.accessor(body["attributes"]["POSITION"]) + frame
    uv = model.accessor(body["attributes"]["TEXCOORD_0"])
    for side in ("L", "R"):
        rays = []
        for number, digit in enumerate(FINGERS, start=1):
            names = (
                f"DEF-f_palm.{number:03d}.{side}",
                f"DEF-f_{digit}.001.{side}",
                f"DEF-f_{digit}.002.{side}",
            )
            rays.append(
                ([centers[name] for name in names], [indices[name] for name in names])
            )
        # Sample the existing dorsal hand material between the middle fingers.
        sample = (rays[1][0][0] + rays[2][0][0]) / 2 + (0, 0.0013, 0.0007)
        nearest = np.argmin(np.linalg.norm(p - sample, axis=1))
        mesh = FootMesh(editor, uv[nearest])
        for left, right in pairwise(rays):
            across = right[0][0][0] - left[0][0][0]
            membrane(mesh, left, right, 0.60, 0.19, np.sign(across))
        name = f"Forefoot interdigital webbing {side}"
        mesh.positions = np.asarray(mesh.positions) - frame
        doc["meshes"].append({"name": name, "primitives": [mesh.primitive(2)]})
        doc["nodes"][root].setdefault("children", []).append(len(doc["nodes"]))
        doc["nodes"].append({"name": name, "mesh": len(doc["meshes"]) - 1, "skin": 0})


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    species = source.stem
    if model.doc["asset"].get("extras", {}).get("frog_anatomy_revision") != 1:
        raise ValueError("Use the output from the first anatomy pass")
    body, ear = MODELS[species]
    main = next(mesh for mesh in model.doc["meshes"] if mesh["name"] == body)
    transforms = model.transforms(None, 0)
    centers = {
        node["name"]: transforms[i, :3, 3] for i, node in enumerate(model.doc["nodes"])
    }
    frame = skin_frame(model, transforms)
    ears = eardrums(model, main, ear, frame) if ear is not None else {}
    changed = 0
    for mesh in model.doc["meshes"]:
        name = mesh["name"]
        if name != body and not (
            species == "red_eye_original" and DIGIT_PAD.fullmatch(name)
        ):
            continue
        for primitive in mesh["primitives"]:
            a = primitive["attributes"]
            positions = model.accessor(a["POSITION"]).astype("f8")
            points = positions + frame
            if ear is not None:
                delta = ear_shape(points, ears, species)
            elif species == "american_toad":
                delta = toad_head(points, centers)
            elif name == body:
                delta = red_muzzle(points, centers)
            else:
                delta = red_pad(points, name, centers)
            normal = model.accessor(a["NORMAL"])
            tangent = model.accessor(a["TANGENT"]) if "TANGENT" in a else None
            faces = model.accessor(primitive["indices"]).reshape(-1, 3)
            updated, normal, tangent, correction = rounded_geometry(
                positions, positions + delta, faces, normal, tangent
            )
            if correction[0] < 0.72:
                raise ValueError(
                    f"Contour displacement reduced too far: {species} / {name}"
                )
            editor.overwrite(a["POSITION"], updated, bounds=True)
            editor.overwrite(a["NORMAL"], normal)
            if tangent is not None:
                editor.overwrite(a["TANGENT"], tangent)
            changed += int(
                np.count_nonzero(np.linalg.norm(updated - positions, axis=1) >= 0.0001)
            )
    if species == "whites":
        white_hand_webbing(editor, model, main, centers, frame)
    editor.doc["asset"]["extras"]["frog_anatomy_revision"] = 2
    editor.write(destination)
    print(f"{species}: {changed:,} contour vertices moved at least 0.10 mm", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("species", nargs="*", metavar="SPECIES")
    args = parser.parse_args()
    if args.source.resolve() == args.output.resolve():
        parser.error("Use separate source and output directories")
    unknown = set(args.species) - MODELS.keys()
    if unknown:
        parser.error("Unknown species: " + ", ".join(sorted(unknown)))
    args.output.mkdir(parents=True, exist_ok=True)
    for name in args.species or MODELS:
        filename = name + ".glb"
        refine(args.source / filename, args.output / filename)


if __name__ == "__main__":
    main()
