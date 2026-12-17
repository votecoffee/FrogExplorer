"""Refine the heel and tarsal mesh on the two tree frogs."""

import argparse
from pathlib import Path

import numpy as np

from frog_hind_feet import unit
from refine_frog_contours import MODELS, skin_frame, smooth
from refine_frog_limbs import (
    BODY,
    fair_extended_bends,
    groups,
    joint_name,
    skin_vectors,
    welded_graph,
    window,
)
from reshape_frogs import Editor, Rig, rounded_geometry


SPECIES = ("whites", "red_eye_original")
def white_calves(points, weights, centers):
    offset = np.zeros_like(points)
    for side in ("L", "R"):
        knee = centers[joint_name("shin", side)]
        heel = centers[joint_name("foot", side)]
        distal = centers[f"DEF-foot.{side}.001"]
        _, (_, shin, foot) = weights[side]
        shank = heel - knee
        phase = (points - knee) @ shank / (shank @ shank)
        radial = points - knee - phase[:, None] * shank
        # Let the lower calf taper into the ankle. The larger volume is
        # proximal, and the last section of the heel is already tightly folded.
        taper = smooth(0.43, 0.72, phase) * (1 - smooth(0.77, 0.99, phase))
        taper *= smooth(0.5, 0.96, shin)
        offset -= radial * (0.16 * taper)[:, None]
        tarsus = distal - heel
        phase = (points - heel) @ tarsus / (tarsus @ tarsus)
        radial = points - heel - phase[:, None] * tarsus
        dorsal = np.maximum(radial[:, 1], 0)
        roll = smooth(0.08, 0.34, phase) * (1 - smooth(0.49, 0.91, phase))
        roll *= smooth(0.5, 0.95, foot)
        offset[:, 1] += np.minimum(0.46 * dorsal, 0.00062) * roll
    return offset


def red_heel(points, weights, centers):
    offset = np.zeros_like(points)
    fair = np.zeros(len(points))
    for side in ("L", "R"):
        ankle = centers[joint_name("tarsus", side)]
        knee = centers[joint_name("shin", side)]
        tarsus_end = centers[joint_name("foot", side)]
        _, (thigh, shin, foot) = weights[side]
        relative = points - ankle
        positive = unit(unit(knee - ankle) + unit(tarsus_end - ankle))
        across = unit(np.cross(knee - ankle, tarsus_end - ankle))
        side_distance = relative @ across
        radial = side_distance[:, None] * across
        radial += np.minimum(relative @ positive, 0)[:, None] * positive
        exposed = radial / np.maximum(np.linalg.norm(radial, axis=1)[:, None], 0.003)
        foot_support = smooth(0.15, 0.93, shin + foot) * (1 - thigh)
        local = window(points, ankle, np.array((0.0075, 0.0075, 0.012)))
        plantar = smooth(0.0028, 0.0068, points[:, 1])
        active = local * foot_support * plantar
        back = 1 - smooth(-0.006, 0.002, relative @ positive)
        # Round the sides of the slender heel and draw the rear tip inward.
        offset += active[:, None] * (0.00080 * exposed + 0.00093 * back[:, None] * positive)
        fair = np.maximum(fair, active)
    return offset, fair


def joint_matrices(model, skin):
    inverse = model.accessor(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    return [
        model.transforms(clip, phase)[skin["joints"]] @ inverse
        for clip, phase in (("Big_Jump", 0.44), ("Big_Jump", 0.60), ("Swim", 0.26), ("Swim", 0.52))
    ]


def refine_part(editor, part, rig, frame, names, poses, species):
    model = editor.original
    attrs = part["attributes"]
    points = model.accessor(attrs["POSITION"])
    faces = model.accessor(part["indices"]).reshape(-1, 3)
    joints, weights, dense = skin_vectors(names, attrs, model)
    bind = points + frame
    limb_weights = groups(names, dense)
    graph = welded_graph(points, faces)
    if species == "whites":
        offset = white_calves(bind, limb_weights, rig.centers)
    else:
        offset, fair = red_heel(bind, limb_weights, rig.centers)
        # De-bunch the transition in extended poses, then bake back to bind
        # space using the same skin weights that drive the calf and tarsus.
        offset += 0.55 * fair_extended_bends(
            points + offset, joints, weights, graph, fair, poses,
        )
    tangents = model.accessor(attrs["TANGENT"]) if "TANGENT" in attrs else None
    moved, normals, tangent, _ = rounded_geometry(
        points, points + offset, faces, model.accessor(attrs["NORMAL"]), tangents, weld=graph[2],
    )
    editor.overwrite(attrs["POSITION"], moved, bounds=True)
    editor.overwrite(attrs["NORMAL"], normals)
    if tangents is not None:
        editor.overwrite(attrs["TANGENT"], tangent)


def refine(source, target):
    editor = Editor(source)
    model = editor.original
    species = source.stem
    extras = editor.doc["asset"]["extras"]
    if not extras.get("frog_attachment_revision") or extras.get("frog_heel_revision"):
        raise ValueError(f"{source} needs the preceding limb-attachment GLB")
    rig = Rig(model, species)
    skin = model.doc["skins"][0]
    frame = skin_frame(model, rig.rest)
    names = [rig.names[index] for index in skin["joints"]]
    poses = joint_matrices(model, skin) if species == "red_eye_original" else ()
    for mesh in model.doc["meshes"]:
        for part in mesh["primitives"]:
            white = (
                species == "whites" and mesh["name"] == MODELS[species][0]
                and part["material"] == BODY[species]
            )
            red = species == "red_eye_original" and mesh["name"].startswith("Continuous leg ")
            if white or red:
                refine_part(editor, part, rig, frame, names, poses, species)
    extras["frog_heel_revision"] = 1
    editor.write(target)
    print(species, flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    if args.source.resolve() == args.output.resolve():
        parser.error("Use separate source and output directories")
    args.output.mkdir(parents=True, exist_ok=True)
    for name in SPECIES:
        filename = f"{name}.glb"
        refine(args.source / filename, args.output / filename)


if __name__ == "__main__":
    main()
