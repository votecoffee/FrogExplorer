"""GLB textures and skinned mesh evaluation for the frog surface bake."""

import io
import json
import struct

import numpy as np
from PIL import Image
from scipy.interpolate import CubicHermiteSpline
from scipy.spatial.transform import Rotation, Slerp


class Model:
    def __init__(self, path):
        self.path = path
        raw = path.read_bytes()
        (length,) = struct.unpack_from("<I", raw, 12)
        self.doc = json.loads(raw[20 : 20 + length])
        self.data = raw[28 + length :]

    def accessor(self, index):
        a = self.doc["accessors"][index]
        v = self.doc["bufferViews"][a["bufferView"]]
        dtype = np.dtype(
            {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]]
        )
        columns = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
        offset = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        result = np.ndarray(
            (a["count"], columns),
            dtype,
            self.data,
            offset,
            (v.get("byteStride", columns * dtype.itemsize), dtype.itemsize),
        )
        return result

    def image(self, view):
        v = self.doc["bufferViews"][view]
        start = v.get("byteOffset", 0)
        return Image.open(
            io.BytesIO(self.data[start : start + v["byteLength"]])
        ).convert("RGB")

    def transforms(self, clip, fraction):
        nodes = self.doc["nodes"]
        parents = {
            child: i
            for i, node in enumerate(nodes)
            for child in node.get("children", [])
        }
        channels = {}
        animations = self.doc.get("animations", [])
        if clip and animations:
            action = next(a for a in animations if a["name"] == clip)
            end = max(
                float(self.accessor(s["input"])[-1, 0]) for s in action["samplers"]
            )
            for track in action["channels"]:
                s = action["samplers"][track["sampler"]]
                t = self.accessor(s["input"])[:, 0]
                values = self.accessor(s["output"])
                target = track["target"]
                path = target["path"]
                if path == "weights":
                    continue
                pos = np.clip(end * fraction, t[0], t[-1])
                if len(t) == 1:
                    value = values[0]
                elif path == "rotation":
                    value = Slerp(t, Rotation.from_quat(values))(pos).as_quat()
                else:
                    value = [np.interp(pos, t, channel) for channel in values.T]
                channels.setdefault(target["node"], {})[path] = value
        absolute = {}

        def matrix(i):
            if i in absolute:
                return absolute[i]
            node = nodes[i] | channels.get(i, {})
            if "matrix" in node:
                local = np.reshape(node["matrix"], (4, 4)).T
            else:
                local = np.eye(4)
                local[:3, :3] = Rotation.from_quat(
                    node.get("rotation", (0, 0, 0, 1))
                ).as_matrix()
                local[:3, :3] *= node.get("scale", (1, 1, 1))
                local[:3, 3] = node.get("translation", (0, 0, 0))
            absolute[i] = matrix(parents[i]) @ local if i in parents else local
            return absolute[i]

        return np.array([matrix(i) for i in range(len(nodes))])

    def morph_weights(self, clip, fraction):
        if not clip:
            return {}
        action = next(
            (a for a in self.doc.get("animations", []) if a["name"] == clip), None
        )
        if action is None:
            return {}
        tracks = [c for c in action["channels"] if c["target"]["path"] == "weights"]
        if not tracks:
            return {}
        time = fraction * max(
            self.accessor(s["input"])[-1, 0] for s in action["samplers"]
        )
        result = {}
        for track in tracks:
            node = track["target"]["node"]
            mesh = self.doc["meshes"][self.doc["nodes"][node]["mesh"]]
            count = len(mesh["primitives"][0]["targets"])
            sampler = action["samplers"][track["sampler"]]
            keys = self.accessor(sampler["input"])[:, 0]
            values = self.accessor(sampler["output"]).reshape(-1, count)
            sample = np.clip(time, keys[0], keys[-1])
            interpolation = sampler.get("interpolation", "LINEAR")
            if interpolation == "CUBICSPLINE":
                incoming, pose, outgoing = values.reshape(
                    len(keys), 3, count
                ).transpose(1, 0, 2)
                if len(keys) == 1:
                    weights = pose[0]
                else:
                    k = min(np.searchsorted(keys, sample, side="right") - 1, len(keys) - 2)
                    weights = CubicHermiteSpline(
                        keys[k : k + 2], pose[k : k + 2], [outgoing[k], incoming[k + 1]]
                    )(sample)
            elif interpolation == "STEP":
                weights = values[np.searchsorted(keys, sample, side="right") - 1]
            else:
                weights = [np.interp(sample, keys, column) for column in values.T]
            result[node] = weights
        return result

    def surfaces(self, clip, fraction, *, mesh_name=None):
        matrices = self.transforms(clip, fraction)
        morphs = self.morph_weights(clip, fraction)
        for i, node in enumerate(self.doc["nodes"]):
            if "mesh" not in node:
                continue
            mesh = self.doc["meshes"][node["mesh"]]
            if mesh_name is not None and mesh.get("name") != mesh_name:
                continue
            weights = morphs.get(i, node.get("weights", mesh.get("weights", [])))
            for part in mesh["primitives"]:
                a = {name: self.accessor(n) for name, n in part["attributes"].items()}
                for weight, target in zip(weights, part.get("targets", [])):
                    if not weight:
                        continue
                    for name, accessor in target.items():
                        delta = self.accessor(accessor) * weight
                        if name == "TANGENT":
                            delta = np.pad(delta, ((0, 0), (0, 1)))
                        a[name] = a[name] + delta
                p = a["POSITION"]
                n = a["NORMAL"]
                tangent = a.get("TANGENT", np.zeros((len(p), 4), "f4"))
                if "skin" in node:
                    skin = self.doc["skins"][node["skin"]]
                    inverse = (
                        self.accessor(skin["inverseBindMatrices"])
                        .reshape(-1, 4, 4)
                        .transpose(0, 2, 1)
                    )
                    joint_matrices = matrices[skin["joints"]] @ inverse
                    weight = a["WEIGHTS_0"]
                    transform = np.einsum(
                        "vw,vwij->vij", weight, joint_matrices[a["JOINTS_0"]]
                    )
                    p = (
                        np.einsum("vij,vj->vi", transform[:, :3, :3], p)
                        + transform[:, :3, 3]
                    )
                    n = np.einsum("vij,vj->vi", transform[:, :3, :3], n)
                    xyz = np.einsum("vij,vj->vi", transform[:, :3, :3], tangent[:, :3])
                else:
                    transform = matrices[i]
                    p = p @ transform[:3, :3].T + transform[:3, 3]
                    n = n @ np.linalg.inv(transform[:3, :3])
                    xyz = tangent[:, :3] @ transform[:3, :3].T
                uv0 = a.get("TEXCOORD_0", np.zeros((len(p), 2), "f4"))
                uv1 = a.get("TEXCOORD_1", uv0)
                yield (
                    p,
                    n,
                    np.column_stack((xyz, tangent[:, 3])),
                    uv0,
                    uv1,
                    self.accessor(part["indices"]).ravel(),
                    part["material"],
                )
