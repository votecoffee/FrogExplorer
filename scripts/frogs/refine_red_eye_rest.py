"""Fit the original red-eyed tree frog's digit proportions and folded rest."""
import argparse
import copy
from dataclasses import dataclass
from pathlib import Path
from tempfile import TemporaryDirectory

import numpy as np
from scipy.spatial.transform import Rotation

from refine_frog_contours import skin_frame, smooth
from refine_frog_landings import align, solve_limb, store_track
from refine_red_eye_face_shape import deform_part
from reshape_frogs import Editor, Rig

SPECIES = "red_eye_original"
CLIP = "Folded_Rest"
DURATION = 1.28
SIDES = "LR"
UP = np.array((0., 1., 0.))
LENGTH = {"hand": (0.81, 0.92, 1.0, 0.98), "foot": (0.78, 0.85, 1.0, 1.035, 0.91)}


@dataclass(frozen=True)
class Digit:
    root: np.ndarray
    axis: np.ndarray
    length: float
    change: float
    slots: tuple[int, int]

    def offset(self, points):
        distance = np.clip((points - self.root) @ self.axis, 0, self.length)
        return distance[:, None] * (self.change * self.axis)


def fit_digits(editor):
    model = editor.original
    rig = Rig(model, SPECIES)
    rig.moves.fill(0)
    joints = model.doc["skins"][0]["joints"]
    frame = skin_frame(model, rig.rest)
    meshes = {m["name"]: m["primitives"][0] for m in model.doc["meshes"]}
    for kind, lengths in LENGTH.items():
        for side in SIDES:
            digits = []
            for index, scale in enumerate(lengths, 1):
                joint = f"Digit_{kind}_{index}.{side}"
                shaft = f"{kind} digit {index} {side}"
                disc = f"{kind} adhesive disc {index} {side}"
                center = model.accessor(meshes[disc]["attributes"]["POSITION"]).mean(axis=0) + frame
                root = rig.centers[joint]
                ray = center - root
                ray[1] = 0
                length = np.linalg.norm(ray)
                slots = tuple(joints.index(rig.nodes[name]) for name in (joint, joint + "_tip"))
                digit = Digit(root, ray / length, length, scale - 1, slots)
                digits.append(digit)
                tip = rig.nodes[joint + "_tip"]
                rig.moves[tip] = digit.offset(rig.rest[tip:tip + 1, :3, 3])[0]
                if scale == 1:
                    continue
                deform_part(editor, shaft, meshes[shaft], frame, lambda points, _: digit.offset(points))
                translation = ray * digit.change
                deform_part(editor, disc, meshes[disc], frame,
                            lambda points, _: np.broadcast_to(translation, points.shape))

            web = f"Scalloped {kind} webbing {side}"
            part = meshes[web]
            indices = model.accessor(part["attributes"]["JOINTS_0"])
            weights = model.accessor(part["attributes"]["WEIGHTS_0"])

            def web_offset(points, _):
                delta = np.zeros_like(points)
                for digit in digits:
                    support = np.sum(weights * np.isin(indices, digit.slots), axis=1)
                    delta += support[:, None] * digit.offset(points)
                return delta

            deform_part(editor, web, part, frame, web_offset)

    rig.new_rest = rig.rest.copy()
    rig.new_rest[:, :3, 3] += rig.moves
    rig.apply(editor)


def rest_eyelids(editor, time_key, phases, clip):
    model = editor.original
    matrices = model.transforms(None, 0)
    frame = skin_frame(model, matrices)
    nodes = {n["name"]: i for i, n in enumerate(model.doc["nodes"])}
    parents = {child: i for i, n in enumerate(model.doc["nodes"]) for child in n.get("children", ())}
    orbital = next(i for i, m in enumerate(model.doc["materials"]) if m["name"] == "Green orbital skin")
    amount = smooth(0.23, 0.87, phases)
    weight_key = editor.append(amount[:, None], "SCALAR")
    reset = editor.append(np.zeros((2, 1)), "SCALAR")
    durations = {}
    timelines = {}
    for action in model.doc["animations"]:
        finish = max(model.accessor(s["input"])[-1, 0] for s in action["samplers"])
        if finish not in durations:
            durations[finish] = editor.append(np.array([[0], [finish]]), "SCALAR", bounds=True)
        timelines[action["name"]] = durations[finish]
    for side in SIDES:
        name = f"Red corneal surface {side}"
        source_node = nodes[name]
        node = copy.deepcopy(editor.doc["nodes"][source_node])
        part = copy.deepcopy(editor.doc["meshes"][node["mesh"]]["primitives"][0])
        attr = part["attributes"]
        points = model.accessor(attr["POSITION"])
        pivot = matrices[nodes[f"FX_eye.{side}"], :3, 3] - frame
        outward = np.array((1.0 if side == "R" else -1.0, 0.10, 0.96))
        outward /= np.linalg.norm(outward)
        # Recess the lid inside the globe while active. During the fold,
        # move the green lid across the iris, following its spherical surface.
        hidden = pivot + 0.43 * (points - pivot) - 0.0012 * outward
        closed = pivot + 1.028 * (points - pivot) + 0.00068 * outward
        attr["POSITION"] = editor.append(hidden, "VEC3", target=34962, bounds=True)
        part["material"] = orbital
        part["targets"] = [{"POSITION": editor.append(closed - hidden, "VEC3", target=34962, bounds=True)}]
        label = f"Upper resting eyelid {side}"
        node["name"] = label
        node["mesh"] = len(editor.doc["meshes"])
        editor.doc["meshes"].append({
            "name": label, "primitives": [part], "weights": [0.0],
            "extras": {"targetNames": ["Close upper lid"]},
        })
        target = len(editor.doc["nodes"])
        editor.doc["nodes"].append(node)
        editor.doc["nodes"][parents[source_node]]["children"].append(target)
        # Explicit opening tracks also reset the lid on a blend into any
        # activity. Keep each original clip's duration and timeline intact.
        for action in editor.doc["animations"]:
            add_weight(action, target, timelines[action["name"]], reset)
        add_weight(clip, target, time_key, weight_key)


def add_weight(clip, node, times, values):
    clip["channels"].append({"target": {"node": node, "path": "weights"},
                             "sampler": len(clip["samplers"])})
    clip["samplers"].append({"input": times, "output": values, "interpolation": "LINEAR"})


class Pose:
    def __init__(self, model, rig, baseline):
        self.rig = rig
        self.nodes = model.doc["nodes"]
        self.world = baseline.copy()
        self.local = baseline.copy()
        for i, parent in rig.parents.items():
            self.local[i] = np.linalg.solve(baseline[parent], baseline[i])
        self.changed = set()

    def update(self, i):
        parent = self.rig.parents[i]
        self.world[i] = self.world[parent] @ self.local[i]
        for child in self.nodes[i].get("children", ()):
            self.update(child)

    def rotate(self, joint, rotation):
        self.local[joint, :3, :3] = rotation.as_matrix()
        self.changed.add((joint, "rotation"))
        self.update(joint)

    def translate(self, joint, delta):
        parent = self.rig.parents[joint]
        self.local[joint, :3, 3] += np.linalg.solve(self.world[parent, :3, :3], delta)
        self.changed.add((joint, "translation"))
        self.update(joint)

    def pivot(self, joint, rotation):
        parent = self.rig.parents[joint]
        basis = Rotation.from_matrix(self.world[parent, :3, :3])
        local = Rotation.from_matrix(self.local[joint, :3, :3])
        self.rotate(joint, basis.inv() * rotation * basis * local)


def folded_limb(pose, baseline, side, fold, kind):
    right = 1 if side == "R" else -1
    mirror = np.array((right, 1, 1))
    arm = kind == "hand"
    rig = pose.rig
    joints = ("upper_arm", "forearm", "hand") if arm else ("thigh", "shin", "tarsus")
    chain = [rig.nodes[f"DEF-{name}.{side}"] for name in joints]
    end = chain[-1]
    original = baseline[end, :3, 3]
    # Metres in the animal's ground frame. Fold the elbows backwards
    # and bring the knees forward against the abdomen.
    if arm:
        target = np.array((.0206, .00378, .023 + .0043 * right)) * mirror
        pole = np.array((.025, .013, .005)) * mirror
    else:
        target = np.array((.034, .01565, -.0543)) * mirror
        pole = np.array((.0345, .0205, .008)) * mirror
    lift = np.sin(np.pi*fold)*(.003 if arm else .001)
    target = original + fold * (target - original) + lift * UP
    root, middle, distal = pose.world[chain, :3, 3]
    current_axis = distal - root
    goal_axis = target - root
    goal_axis /= np.linalg.norm(goal_axis)
    current_pole = middle - root
    current_pole -= (current_pole @ current_axis) / (current_axis @ current_axis) * current_axis
    goal_pole = (1 - fold) * current_pole + fold * (pole - root)
    goal_pole -= (goal_pole @ goal_axis) * goal_axis
    bend = align(current_pole, goal_pole)
    current_end = Rotation.from_matrix(pose.world[end,:3,:3])
    initial_end = Rotation.from_matrix(baseline[end,:3,:3])
    if arm:
        planned = Rotation.from_euler("y", -right * 30 * fold, degrees=True) * initial_end
    else:
        foot = rig.nodes[f"DEF-foot.{side}"]
        orig_ankle_ray = baseline[foot,:3,3] - baseline[end,:3,3]
        ankle_ray = (1-fold)*orig_ankle_ray + fold*np.array((-.008, -.01205, .0314))*mirror
        planned = align(orig_ankle_ray,ankle_ray)*initial_end
    rotations = solve_limb(pose.world, rig, chain, target, planned*current_end.inv(), bend)
    for i, quaternion in zip(chain, rotations, strict=True):
        pose.rotate(i,Rotation.from_quat(quaternion))
    helpers = ("elbow", "wrist") if arm else ("knee", "ankle")
    for driver, name in zip(chain[1:], helpers, strict=True):
        helper = rig.nodes[f"DEF-{name}_skin.{side}"]
        parent = rig.parents[driver]
        before = Rotation.from_matrix(np.linalg.solve(baseline[parent],baseline[driver])[:3,:3])
        after = Rotation.from_matrix(pose.local[driver,:3,:3])
        mid = Rotation.from_rotvec(.5*(after*before.inv()).as_rotvec())
        # The helper and driver have the same parent and rest axes.
        rotation = Rotation.from_matrix(pose.local[helper,:3,:3])
        pose.rotate(helper,mid*rotation)
    if not arm:
        foot = rig.nodes[f"DEF-foot.{side}"]
        wanted = Rotation.from_euler("y",-right*30*fold,degrees=True)*Rotation.from_matrix(baseline[foot,:3,:3])
        pose.rotate(foot,Rotation.from_matrix(pose.world[end,:3,:3]).inv()*wanted)
    for digit in range(1, 5 if arm else 6):
        root = rig.nodes[f"Digit_{kind}_{digit}.{side}"]
        spread = 2.5 if arm else 3
        degrees = -right * (digit - spread) * (19 if arm else 14)
        if digit == (4 if arm else 5):
            degrees -= right * 10
        pose.pivot(root, Rotation.from_euler("y", degrees * fold, degrees=True))


def resting_pose(model, rig, baseline, phase):
    pose = Pose(model, rig, baseline)
    spine = rig.nodes["DEF-spine.003"]
    head = rig.nodes["Head"]
    fold = float(smooth(.05,.90,phase))
    pose.translate(spine, (0, -.020 * fold, .002 * fold))
    pose.pivot(spine, Rotation.from_euler("x", .075 * fold))
    pose.translate(head, (0, -.0018 * fold, 0))
    pose.pivot(head, Rotation.from_euler("x", .247 * fold))
    for kind in ("hand","foot"):
        for side in SIDES:
            start, finish = (.06, .81) if kind == "hand" else (.18, .92)
            limb_fold = float(smooth(start, finish, phase))
            folded_limb(pose, baseline, side, limb_fold, kind)
    return pose


def add_rest(editor):
    model = editor.original
    rig = Rig(model, SPECIES)
    baseline = model.transforms("Living_Idle", 0)
    times = np.linspace(0, DURATION, 39, dtype="<f4")
    poses = [resting_pose(model, rig, baseline, float(t) / DURATION) for t in times]
    tracks = sorted(poses[-1].changed)
    clip = {"name": CLIP, "channels": [], "samplers": []}
    time_key = editor.append(times[:, None], "SCALAR", bounds=True)
    for joint, path in tracks:
        matrices = np.stack([p.local[joint] for p in poses])
        if path == "rotation":
            values = Rotation.from_matrix(matrices[:, :3, :3]).as_quat()
        else:
            values = matrices[:, :3, 3]
        channel = {"target": {"node": joint, "path": path}, "sampler": 0}
        store_track(editor, clip, channel, time_key, values)
        clip["channels"].append(channel)
    rest_eyelids(editor, time_key, times / DURATION, clip)
    editor.doc["animations"].append(clip)


def refine(source, destination):
    with TemporaryDirectory(dir=destination.parent) as temporary:
        stage = Path(temporary) / "digits.glb"
        editor = Editor(source)
        extras = editor.doc["asset"]["extras"]
        if extras.get("red_eye_face_shape_revision") != 14 or extras.get("red_eye_rest_revision"):
            raise ValueError("Use the original red-eyed tree frog after the muzzle and blink pass")
        fit_digits(editor)
        editor.write(stage)
        editor = Editor(stage)
        add_rest(editor)
        editor.doc["asset"]["extras"]["red_eye_rest_revision"] = 1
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
