"""Sculpt oral surfaces and drive the calling throat from its recorded timing."""

import argparse
from pathlib import Path

import numpy as np
from scipy.spatial import ConvexHull, cKDTree

from refine_frog_contours import MODELS, skin_frame, smooth
from reshape_frogs import Editor, rounded_geometry


# Centre, width, length and maximum depth of the outer throat in metres.
THROATS = {
    "whites": (0.034, 0.026, 0.021, 0.0105),
    "bullfrog": (0.034, 0.029, 0.023, 0.0062),
}


def joint_influence(model, part, bone):
    attrs = part["attributes"]
    joint = next(i for i, node in enumerate(model.doc["nodes"]) if node["name"] == bone)
    slot = model.doc["skins"][0]["joints"].index(joint)
    joints = model.accessor(attrs["JOINTS_0"])
    weights = model.accessor(attrs["WEIGHTS_0"])
    return np.sum(weights * (joints == slot), axis=1)


def surface_data(model, part):
    a = part["attributes"]
    p, n, t = (model.accessor(a[k]) for k in ("POSITION", "NORMAL", "TANGENT"))
    f = model.accessor(part["indices"]).reshape(-1, 3)
    return p, n, t, f


def write_surface(editor, part, p, n, t):
    a = part["attributes"]
    editor.overwrite(a["POSITION"], p, bounds=True)
    editor.overwrite(a["NORMAL"], n)
    editor.overwrite(a["TANGENT"], t)


def deepened_pouch(editor, mesh, frame, species):
    model = editor.original
    (part,) = mesh["primitives"]
    p, n, t, faces = surface_data(model, part)
    q = p + frame
    plane = q[:, (0, 2)]
    extent = ConvexHull(plane).equations
    inset = -np.max(plane @ extent[:, :2].T + extent[:, 2], axis=1)
    margin = smooth(0.00115, 0.0078, inset)
    # Leave the cuff where it meets both jaws intact. Recess the roof and
    # dish the floor deeper inside the mouth, before the hinge transition.
    upper = smooth(0.39, 0.84, joint_influence(model, part, "FX_gape_lift"))
    lower = smooth(0.39, 0.84, joint_influence(model, part, "FX_jaw"))
    fore = smooth(0.031, 0.041, q[:, 2])
    shifts = np.zeros_like(q)
    roof, floor = (0.00245, 0.00190) if species == "whites" else (0.0028, 0.00205)
    shifts[:, 1] = fore * margin * (upper * roof - lower * floor)
    moved, norm, tangent, _ = rounded_geometry(p, p + shifts, faces, n, t)
    write_surface(editor, part, moved, norm, tangent)


def white_lip_field(editor, points, frame):
    """Trace the old lip guide and sculpt its crease into the continuous skin."""
    model = editor.original
    lip_node = next(i for i, n in enumerate(model.doc["nodes"]) if n["name"] == "Whites_V12_UpperLip")
    (ribbon,) = model.doc["meshes"][model.doc["nodes"][lip_node]["mesh"]]["primitives"]
    guide = model.accessor(ribbon["attributes"]["POSITION"]) + frame
    pivot = np.array((0, 0.022))
    planar = guide[:, (0, 2)] - pivot
    angle = np.arctan2(planar[:, 0], planar[:, 1])
    samples = []
    for target in np.linspace(angle.min() + 0.02, angle.max() - 0.02, 97):
        near = np.argsort(np.abs(angle - target))[:15]
        samples.append(np.median(guide[near], axis=0))
    samples = np.asarray(samples)
    distance, nearest = cKDTree(samples[:, (0, 2)]).query(points[:, (0, 2)])
    profile = samples[nearest]
    tangent_height = points[:, 1] - profile[:, 1]
    # The crease recedes behind a soft upper rim. Taper the correction toward
    # the corners where the upper and lower skin already move together.
    center = 0.82 + 0.18 * np.cos(np.pi * (nearest - 48) / 48)
    near = (1 - smooth(0.0012, 0.0048, distance)) * center
    crease = -0.00082 * np.exp(-(tangent_height / 0.00076) ** 2)
    roll = 0.00031 * np.exp(-((tangent_height - 0.00128) / 0.00081) ** 2)
    outside = points[:, (0, 2)] - pivot
    outside /= np.maximum(np.linalg.norm(outside, axis=1), 1e-9)[:, None]
    result = np.zeros_like(points)
    result[:, (0, 2)] = (near * (crease + roll))[:, None] * outside
    # This narrow guide used to be a second surface over the same lip.
    del editor.doc["nodes"][lip_node]["mesh"]
    del editor.doc["nodes"][lip_node]["skin"]
    return result


def throat_expansion(points, norms, species):
    center, width, length, depth = THROATS[species]
    x, y, z = points.T
    radial = np.hypot(x / width, (z - center) / length)
    belly = 1 - smooth(0.12, 1.0, radial)
    facing = smooth(0.10, 0.67, -norms[:, 1])
    throat = smooth(0.013, 0.018, y) * (1 - smooth(0.028, 0.039, y))
    mask = belly * facing * throat
    # The call lifts a broad flexible throat surface in place. Expansion
    # tapers into the chin, the jaw corners, and the breast.
    return np.column_stack((0.12 * x * mask, -depth * mask, 0.11 * depth * mask))


def add_throat_animation(editor, body_node, sac_node):
    samples = {}
    model = editor.original
    for action in editor.doc["animations"]:
        source = next(
            c for c in action["channels"]
            if c["target"] == {"node": sac_node, "path": "scale"}
        )
        sampler = action["samplers"][source["sampler"]]
        y_scale = model.accessor(sampler["output"])[:, 1]
        # Old clips suppress the separate sac at scale .001 and reach about 9
        # at the largest puff. Keep that timing with zero as the skin's rest.
        values = np.clip((y_scale - 0.12) / (9.0 - 0.12), 0, 1) ** 0.80
        key = values.tobytes()
        if key not in samples:
            samples[key] = editor.append(values, "SCALAR")
        new_sampler = len(action["samplers"])
        action["samplers"].append(
            {"input": sampler["input"], "output": samples[key], "interpolation": "LINEAR"}
        )
        action["channels"].append(
            {"sampler": new_sampler, "target": {"node": body_node, "path": "weights"}}
        )


def sculpt_throat(editor, body_index, species, frame):
    model = editor.original
    mesh = editor.doc["meshes"][body_index]
    body, *other_parts = mesh["primitives"]
    p, n, t, faces = surface_data(model, body)
    old_sac = joint_influence(model, body, "FX_vocal_sac") > 0.95
    sac_faces = old_sac[faces]
    if not sac_faces.any() or np.any(sac_faces.any(axis=1) != sac_faces.all(axis=1)):
        raise ValueError("Expected a separate vocal sac shell within the body primitive")
    kept = faces[~sac_faces.all(axis=1)]
    body["indices"] = editor.append(kept.ravel(), "SCALAR", dtype="<u4", target=34963)
    if species == "whites":
        shifts = white_lip_field(editor, p + frame, frame)
        p, n, t, _ = rounded_geometry(p, p + shifts, kept, n, t)
        # Round to the actual stored base mesh before calculating its target.
        p, n, t = [v.astype("f4") for v in (p, n, t)]
        write_surface(editor, body, p, n, t)

    delta = throat_expansion(p + frame, n, species)
    delta[old_sac] = 0
    moved, normals, tangents, _ = rounded_geometry(p, p + delta, kept, n, t)
    body["targets"] = [{
        "POSITION": editor.append(moved - p, "VEC3", bounds=True),
        "NORMAL": editor.append(normals - n, "VEC3"),
        "TANGENT": editor.append(tangents[:, :3] - t[:, :3], "VEC3"),
    }]
    for part in other_parts:
        count = len(model.accessor(part["attributes"]["POSITION"]))
        zeros = editor.append(np.zeros((count, 3), "f4"), "VEC3", bounds=True)
        part["targets"] = [{"POSITION": zeros, "NORMAL": zeros, "TANGENT": zeros}]
    mesh["weights"] = [0]
    mesh.setdefault("extras", {})["targetNames"] = ["Throat inflation"]
    body_node = next(i for i, n in enumerate(editor.doc["nodes"]) if n.get("mesh") == body_index)
    sac_node = next(i for i, n in enumerate(editor.doc["nodes"]) if n["name"] == "FX_vocal_sac")
    add_throat_animation(editor, body_node, sac_node)
    return np.linalg.norm(moved - p, axis=1).max()


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    species = source.stem
    if model.doc["asset"]["extras"]["frog_anatomy_revision"] != 4:
        raise ValueError(f"{source} needs the revision 4 muzzle pass")
    frame = skin_frame(model, model.transforms(None, 0))
    body = next(i for i, m in enumerate(model.doc["meshes"]) if m["name"] == MODELS[species][0])
    pouch = next(m for m in model.doc["meshes"] if m["name"].startswith("Closed_Oral_Pouch"))
    deepened_pouch(editor, pouch, frame, species)
    depth = sculpt_throat(editor, body, species, frame)
    editor.doc["asset"]["extras"]["frog_anatomy_revision"] = 5
    editor.write(destination)
    print(f"{species}: sculpted oral lining and {depth * 1000:.2f} mm throat expansion", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("species", nargs="*", metavar="SPECIES")
    args = parser.parse_args()
    if args.source.resolve() == args.output.resolve():
        parser.error("Use separate source and output directories")
    unknown = set(args.species) - THROATS.keys()
    if unknown:
        parser.error("Unknown species: " + ", ".join(sorted(unknown)))
    args.output.mkdir(parents=True, exist_ok=True)
    for species in args.species or THROATS:
        filename = species + ".glb"
        refine(args.source / filename, args.output / filename)


if __name__ == "__main__":
    main()
