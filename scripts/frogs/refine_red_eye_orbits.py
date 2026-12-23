"""Round the red-eyed tree frog's eye surrounds and fit the folded lids."""
import argparse
from functools import partial
from pathlib import Path

import numpy as np

from refine_frog_contours import skin_frame, smooth
from refine_frog_faces import orbital_frames
from refine_frog_landings import store_track
from refine_red_eye_blink_and_contour import GUTTER_DIVISOR, ear_frames
from refine_red_eye_face_shape import REVISION, SPECIES, deform_part
from refine_red_eye_orbital_cheek import COLLAR, MUZZLE
from reshape_frogs import Editor, Rig


MOVING_EYE = ("Red corneal surface ", "Lower nictitating membrane ", "Upper resting eyelid ")
REST_DEPTH = .00275


def eye_shape(points, mesh, orbits, ears):
    delta = np.zeros_like(points)
    for side in orbits if mesh == MUZZLE else (mesh[-1],):
        center, outward, right, up, _ = orbits[side]
        across, height, depth = ((points - center) @ np.stack((right, up, outward)).T).T
        horizontal = (.038 * across)[:, None] * right
        dome = (.240 * (depth - .00215) - .00027)[:, None] * outward
        if mesh.startswith(MOVING_EYE):
            # All three moving surfaces share this affine map in the same
            # eye joint. Interpolated blink stages still fit the globe.
            if mesh.startswith("Upper resting eyelid "):
                # The lid overlaps the globe at the rim as it settles.
                cover = (.053 * across)[:, None] * right + (.058 * height)[:, None] * up
                return horizontal + dome + cover + .00017 * outward
            return horizontal + dome

        radius = np.hypot(across, height)
        if mesh.startswith(COLLAR):
            # Enlarge the fitted rim and blend its shoulder into the cheek.
            rim = smooth(-.0050, .0008, depth) * (1 - smooth(.0085, .0104, radius))
            delta += rim[:, None] * (horizontal + dome)
            under = smooth(.0018, .0072, -height) * smooth(.0074, .0096, radius)
            under *= 1 - smooth(-.0034, -.0006, depth)
            delta -= (.00048 * under)[:, None] * outward

            # Trim the rear skirt to a short curved seam into the head.
            # The front rim still rides against the corneal edge.
            rear = smooth(.0030, .0076, across * np.sign(center[0]))
            rear *= smooth(.0078, .0094, radius) * (1 - smooth(.00030, .0026, depth))
            radial = across[:, None] * right + height[:, None] * up
            delta -= rear[:, None] * (.072 * radial + .00056 * outward)
            continue

        x, y, z = points.T
        # Carry the green dome behind the iris down into the temple.
        # Fade around the lower lid and forward slope of the muzzle.
        sidewall = smooth(.020, .033, x * np.sign(center[0]))
        distance = np.hypot((y - center[1] - .0013) / .0083,
                            (z - center[2] + .0074) / .0086)
        temple = (1 - smooth(.20, 1., distance)) * sidewall
        temple *= 1 - smooth(.0435, .049, z)
        delta[:, 0] += np.sign(center[0]) * .00104 * temple
        delta[:, 1] += .00026 * temple

    if mesh == MUZZLE:
        for center, outward in ears:
            relative = points - center
            depth = relative @ outward
            tangent = relative - depth[:, None] * outward
            radius = np.linalg.norm(tangent, axis=1) / .00425
            # Shape the shallow tympanum and its fine border within the
            # existing cheek relief where the authored disk sits.
            disk = .00025 * (1 - smooth(.35, .88, radius))
            border = .00038 * np.exp(-((radius - 1.0) / .17) ** 2)
            gate = smooth(-.0026, -.00065, depth) * (1 - smooth(.0016, .0034, depth))
            delta += ((disk - border) * gate)[:, None] * outward
    return delta


def retract_at_rest(editor, rig, orbits):
    model = editor.original
    clip = next(a for a in editor.doc["animations"] if a["name"] == "Folded_Rest")
    time_key = clip["samplers"][0]["input"]
    timestamps = model.accessor(time_key).ravel()
    depth = REST_DEPTH * smooth(.45, .92, timestamps / timestamps[-1])

    for side, (_, outward, *_axes) in orbits.items():
        for prefix in ("FX_eye.", "Lid."):
            joint = rig.nodes[prefix + side]
            parent = rig.parents[joint]
            initial = np.linalg.solve(rig.rest[parent], rig.rest[joint])[:3, 3]
            direction = np.linalg.solve(rig.rest[parent, :3, :3], outward)
            channel = {"target": {"node": joint, "path": "translation"}, "sampler": 0}
            values = initial - depth[:, None] * direction
            store_track(editor, clip, channel, time_key, values)
            clip["channels"].append(channel)


def refine(source, destination):
    editor = Editor(source)
    model = editor.original
    extras = editor.doc["asset"]["extras"]
    if extras.get(REVISION) != 15 or extras.get("red_eye_rest_revision") != 1:
        raise ValueError(f"{source} needs the red-eyed tree frog after the face profile pass")
    rig = Rig(model, SPECIES)
    frame = skin_frame(model, rig.rest)
    orbits = orbital_frames(rig.centers, SPECIES)
    inset = 1 / (GUTTER_DIVISOR + 2)
    ears = ear_frames(model, frame, longitudinal_inset=inset)
    sculpt = partial(eye_shape, orbits=orbits, ears=ears)
    for mesh in model.doc["meshes"]:
        name = mesh["name"]
        if name == MUZZLE or name.startswith((COLLAR, *MOVING_EYE)):
            for part in mesh["primitives"]:
                deform_part(editor, name, part, frame, sculpt)
    retract_at_rest(editor, rig, orbits)
    extras[REVISION] = 16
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
