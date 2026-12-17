"""Shape the White's tree frog brow and shorten the red-eyed frog's snout."""

import argparse
from pathlib import Path

import numpy as np

from refine_frog_contours import MODELS, bump, eardrums, skin_frame, smooth
from reshape_frogs import Editor, Rig, rounded_geometry


HEAD_MESHES = {
    "whites": (
        "Closed_Oral_Pouch", "FrogTongue", "Sphere.001", "Whites_V12_Nostril_",
        "Whites_V12_UpperLip",
    ),
    "red_eye_original": (
        "Articulated jaw and recessed oral floor", "Articulated tongue",
        "Recessed curved palate", "Mouth commissure", "Soft mouth corner",
    ),
}


def white_profile(points, ears, eyes):
    x, y, z = points.T
    side = np.abs(x)
    snout = smooth(0.046, 0.058, z) * smooth(0.031, 0.037, y)
    bridge = smooth(0.039, 0.049, y) * (1 - smooth(0.010, 0.025, side))
    rim = smooth(0.007, 0.024, side)
    delta = np.column_stack((
        -0.049 * x * snout,
        0.00095 * snout * bridge,
        -snout * (0.00072 + 0.00064 * rim),
    ))

    for sign, ear in ears.items():
        eye = eyes[sign]
        near = smooth(0.008, 0.017, sign * x)
        along = np.clip((eye[2] + 0.002 - z) / 0.032, 0.0, 1.0)
        taper = smooth(0.0, 0.13, along) * (1 - smooth(0.72, 1.0, along))
        width = np.interp(along, (0, 1), (abs(eye[0]) + 0.003, abs(ear[0]) + 0.005))
        level = np.interp(along, (0, 1), (eye[1] + 0.0049, ear[1] + 0.0048))
        # The glandular fold runs back from the upper orbit and over the ear.
        # The central tympanum stays recessed below its lower edge.
        fold = taper * near * smooth(ear[1] + 0.0020, ear[1] + 0.0055, y)
        fold *= np.exp(-((side - width) / 0.0075) ** 2 - ((y - level) / 0.0049) ** 2)
        delta += fold[:, None] * (sign * 0.00165, 0.00205, 0.00012)

        tip = np.exp(-((x - eye[0]) / 0.0087) ** 2 - ((z - eye[2]) / 0.0108) ** 2)
        delta[:, 1] -= 0.00215 * near * tip * smooth(eye[1] + 0.0044, eye[1] + 0.0073, y)

    crown = bump(points, (0, 0.054, 0.037), (0.019, 0.010, 0.013))
    delta[:, 1] += 0.00210 * crown * smooth(0.046, 0.052, y)
    return delta


def red_profile(points):
    x, y, z = points.T
    front = smooth(0.053, 0.0755, z)
    # Move the leading lip farther back than the upper nasal bridge to
    # round off the projection. Use the same field on the oral surfaces.
    upper = smooth(0.044, 0.056, y)
    shoulder = 1 - smooth(0.012, 0.028, np.abs(x))
    return np.column_stack((
        0.043 * x * front,
        0.00148 * front * upper * shoulder,
        -front * (0.00408 - 0.00139 * upper),
    ))


def reshape_head(editor, species, rig, frame):
    model = editor.original
    body = next(mesh for mesh in model.doc["meshes"] if mesh["name"] == MODELS[species][0])
    white = species == "whites"
    if white:
        ears = {
            side: center for side, (center, _) in eardrums(model, body, MODELS[species][1], frame).items()
        }
        eyes = {side: rig.centers["FX_eye." + name] for side, name in ((1, "L"), (-1, "R"))}
    for mesh in model.doc["meshes"]:
        if mesh is not body and not mesh["name"].startswith(HEAD_MESHES[species]):
            continue
        for part in mesh["primitives"]:
            attrs = part["attributes"]
            p, n = (model.accessor(attrs[name]) for name in ("POSITION", "NORMAL"))
            t = model.accessor(attrs["TANGENT"]) if "TANGENT" in attrs else None
            points = p + frame
            delta = white_profile(points, ears, eyes) if white else red_profile(points)
            if not delta.any():
                continue
            faces = model.accessor(part["indices"]).reshape(-1, 3)
            moved, normal, tangent, (strength, attenuated) = rounded_geometry(
                p, p + delta, faces, n, t,
            )
            if strength < 1.0 or attenuated:
                raise ValueError(f"{mesh['name']} has an unstable head deformation")
            editor.overwrite(attrs["POSITION"], moved, bounds=True)
            editor.overwrite(attrs["NORMAL"], normal)
            if tangent is not None:
                editor.overwrite(attrs["TANGENT"], tangent)


def refine(source, destination):
    editor = Editor(source)
    extras = editor.doc["asset"]["extras"]
    if extras.get("frog_orbit_revision") != 1 or extras.get("frog_head_profile_revision"):
        raise ValueError(f"{source} needs the preceding orbital GLB")
    species = source.stem
    rig = Rig(editor.original, species)
    reshape_head(editor, species, rig, skin_frame(editor.original, rig.rest))
    extras["frog_head_profile_revision"] = 1
    editor.write(destination)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    for species in HEAD_MESHES:
        name = f"{species}.glb"
        refine(args.source / name, args.output / name)


if __name__ == "__main__":
    main()
