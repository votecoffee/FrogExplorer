"""Skinned medial hind toes and scalloped interdigital membranes."""

from itertools import pairwise

import numpy as np

FOOT = {
    # Webbing terminates before the largest pads, or before the longest
    # terminal phalanx in the bullfrog. Dimensions are in GLB metres.
    "whites": {
        "material": 2,
        "reach": 0.71,
        "scallop": 0.23,
        "length": 0.0097,
        "pad": True,
    },
    "bullfrog": {
        "material": 0,
        "reach": 0.91,
        "scallop": 0.15,
        "length": 0.0101,
        "pad": False,
    },
}


def unit(value):
    return value / max(np.linalg.norm(value), 1e-12)


class FootMesh:
    def __init__(self, editor, uv):
        self.editor = editor
        self.uv = uv
        self.positions = []
        self.weights = []
        self.joints = []
        self.triangles = []

    def point(self, position, blend):
        index = len(self.positions)
        values = sorted(blend.items(), key=lambda item: -item[1])[:4]
        joint, weight = zip(*values)
        total = sum(weight)
        self.positions.append(position)
        self.joints.append([*joint, *([joint[0]] * (4 - len(joint)))])
        self.weights.append(
            [*(w / total for w in weight), *([0.0] * (4 - len(weight)))]
        )
        return index

    def quad(self, a, b, c, d, reverse=False):
        triangles = [(a, b, c), (a, c, d)]
        self.triangles.extend(
            [item[::-1] for item in triangles] if reverse else triangles
        )

    def primitive(self, material):
        p = np.asarray(self.positions)
        faces = np.asarray(self.triangles)
        edges = p[faces[:, 1:]] - p[faces[:, :1]]
        face_normals = np.cross(edges[:, 0], edges[:, 1])
        if np.any(np.linalg.norm(face_normals, axis=1) < 1e-11):
            raise ValueError("Degenerate hind-foot geometry")
        normals = np.zeros_like(p)
        for corner in faces.T:
            np.add.at(normals, corner, face_normals)
        normals /= np.maximum(np.linalg.norm(normals, axis=1)[:, None], 1e-20)
        uv = self.uv + (p[:, (0, 2)] - p[:, (0, 2)].mean(axis=0)) * 0.12
        return {
            "attributes": {
                "POSITION": self.editor.append(p, "VEC3", target=34962, bounds=True),
                "NORMAL": self.editor.append(normals, "VEC3", target=34962),
                "TEXCOORD_0": self.editor.append(uv, "VEC2", target=34962),
                "TEXCOORD_1": self.editor.append(uv, "VEC2", target=34962),
                "JOINTS_0": self.editor.append(
                    self.joints, "VEC4", dtype="<u2", target=34962
                ),
                "WEIGHTS_0": self.editor.append(self.weights, "VEC4", target=34962),
            },
            "indices": self.editor.append(
                faces.ravel(), "SCALAR", dtype="<u2", target=34963
            ),
            "material": material,
        }


def evaluate(ray, parameter):
    positions, joints = ray
    start = 0 if parameter < 0.5 else 1
    weight = 2 * parameter - start
    point = positions[start] * (1 - weight) + positions[start + 1] * weight
    return point, {joints[start]: 1 - weight, joints[start + 1]: weight}


def combine(left, right, fraction):
    result = {joint: (1 - fraction) * weight for joint, weight in left.items()}
    for joint, weight in right.items():
        result[joint] = result.get(joint, 0.0) + fraction * weight
    return result


def membrane(mesh, left, right, reach, scallop, mirror):
    # Joined double surfaces give the web volume visible from below in Swim.
    num_length, num_width = 10, 8
    grids = []
    for top in (True, False):
        grid = np.empty((num_length + 1, num_width + 1), dtype=int)
        for row in range(num_length + 1):
            u = row / num_length
            for column in range(num_width + 1):
                v = column / num_width
                bowed = np.sin(np.pi * v)
                taper = reach - scallop * bowed
                along = 0.10 + (taper - 0.10) * u
                p, a = evaluate(left, along)
                q, b = evaluate(right, along)
                point = p * (1 - v) + q * v
                point[1] += 0.00016 * bowed * (1 - 0.53 * u)
                thickness = 0.00021 * (1 - 0.60 * u)
                point[1] += thickness if top else -thickness
                grid[row, column] = mesh.point(point, combine(a, b, v))
        for row in range(num_length):
            for column in range(num_width):
                mesh.quad(
                    grid[row, column],
                    grid[row + 1, column],
                    grid[row + 1, column + 1],
                    grid[row, column + 1],
                    reverse=top != (mirror > 0),
                )
        grids.append(grid)
    top, bottom = grids
    edges = (np.s_[0, :], np.s_[-1, ::-1], np.s_[::-1, 0], np.s_[:, -1])
    for edge in edges:
        for a, b, c, d in zip(
            top[edge][:-1],
            top[edge][1:],
            bottom[edge][1:],
            bottom[edge][:-1],
            strict=True,
        ):
            mesh.quad(a, b, c, d, reverse=mirror < 0)


def digit(mesh, ray, pads):
    """A tapering medial toe with a flattened disc only in White's tree frog."""
    rings = []
    radii = (
        (0, 0.00131),
        (0.27, 0.00113),
        (0.58, 0.00080),
        (0.80, 0.00072),
        (0.92, 0.00104 if pads else 0.00057),
        (1.0, 0.00032),
    )
    points, _ = ray
    direction = unit(points[-1] - points[0])
    across = unit(np.cross((0, 1, 0), direction))
    up = unit(np.cross(direction, across))
    for distance, radial in radii:
        center, joints = evaluate(ray, distance)
        ring = []
        for angle in np.linspace(0, 2 * np.pi, 12, endpoint=False):
            offset = radial * (np.cos(angle) * across + 0.66 * np.sin(angle) * up)
            ring.append(mesh.point(center + offset, joints))
        rings.append(ring)
    for start, stop in pairwise(rings):
        for j in range(12):
            k = (j + 1) % 12
            mesh.quad(start[j], start[k], stop[k], stop[j])
    for t, ring, invert in ((0.0, rings[0], True), (1.0, rings[-1], False)):
        p, w = evaluate(ray, t)
        cap = mesh.point(p, w)
        for j in range(12):
            triangle = cap, ring[j], ring[(j + 1) % 12]
            mesh.triangles.append(triangle[::-1] if invert else triangle)


def add_feet(editor, rig):
    if rig.species not in FOOT:
        return 0
    recipe = FOOT[rig.species]
    doc = editor.doc
    skin = doc["skins"][0]
    originals = len(skin["joints"])
    old = editor.original
    ik = old.doc["skins"][0]["inverseBindMatrices"]
    inverse = old.accessor(ik).reshape(-1, 4, 4).transpose(0, 2, 1)
    bind = rig.rest[skin["joints"]] @ inverse
    revised = list(np.linalg.inv(rig.new_rest[skin["joints"]]) @ bind)
    frame = np.median(bind, axis=0)
    world = {i: tf for i, tf in enumerate(rig.new_rest)}
    root = doc["scenes"][doc.get("scene", 0)]["nodes"][0]

    def new_bone(name, parent, origin):
        parent_world = world[parent]
        new_world = parent_world.copy()
        new_world[:3, 3] = origin
        local = np.linalg.solve(parent_world[:3, :3], origin - parent_world[:3, 3])
        node = len(doc["nodes"])
        doc["nodes"].append({"name": name, "translation": local.tolist()})
        doc["nodes"][parent].setdefault("children", []).append(node)
        world[node] = new_world
        joint = len(skin["joints"])
        skin["joints"].append(node)
        revised.append(np.linalg.inv(new_world) @ frame)
        return joint, node

    def ray_for(side, the_digit, palm):
        joints = [rig.nodes[f"DEF-r_palm.{palm:03d}.{side}"]]
        joints.extend(rig.nodes[f"DEF-r_{the_digit}.{i:03d}.{side}"] for i in (1, 2))
        return [world[i][:3, 3] for i in joints], [
            skin["joints"].index(i) for i in joints
        ]

    body = next(
        surface
        for mesh in old.doc["meshes"]
        for surface in mesh["primitives"]
        if surface["material"] == recipe["material"]
    )
    writer = editor.data
    index = body["attributes"]["POSITION"]
    accessor = old.doc["accessors"][index]
    positions = np.ndarray(
        (accessor["count"], 3),
        "<f4",
        writer,
        editor.offset(index),
        old.accessor(index).strides,
    )
    positions = positions.copy()
    uv = old.accessor(body["attributes"]["TEXCOORD_0"])

    for side in ("L", "R"):
        rays = [
            ray_for(side, digit_name, i)
            for i, digit_name in enumerate(
                ("index", "middle", "ring", "pinky"), start=1
            )
        ]
        inner = np.asarray(rays[0][0])
        sign = np.sign(inner[0, 0])
        parent = rig.nodes[f"DEF-r_palm.001.{side}"]
        origin = inner[0] + (-0.0021 * sign, -0.00018, 0.0003)
        bend = origin + (-0.0025 * sign, -0.00055, recipe["length"] * 0.53)
        tip = origin + (-0.0039 * sign, -0.00095, recipe["length"])
        first, node = new_bone(f"Medial_hind_toe.{side}", parent, bend)
        second, _ = new_bone(f"Medial_hind_toe_tip.{side}", node, tip)
        medial = (
            np.asarray((origin, bend, tip)),
            (skin["joints"].index(parent), first, second),
        )
        rays.insert(0, medial)
        sample = inner[1] + (0.0, 0.0013, -0.0024)
        nearest = np.argmin(np.linalg.norm(positions + frame[:3, 3] - sample, axis=1))
        mesh = FootMesh(editor, uv[nearest])
        digit(mesh, medial, recipe["pad"])
        for a, b in pairwise(rays):
            membrane(mesh, a, b, recipe["reach"], recipe["scallop"], sign)
        # All existing meshes and new meshes use the same imported skin.
        mesh.positions = np.asarray(mesh.positions) - frame[:3, 3]
        mesh_number = len(doc["meshes"])
        doc["meshes"].append(
            {
                "name": f"Medial toe and webbing {side}",
                "primitives": [mesh.primitive(recipe["material"])],
            }
        )
        mesh_node = len(doc["nodes"])
        doc["nodes"].append(
            {"name": f"Medial toe and webbing {side}", "mesh": mesh_number, "skin": 0}
        )
        doc["nodes"][root].setdefault("children", []).append(mesh_node)
    inverse = np.asarray(revised).transpose(0, 2, 1).reshape(-1, 16)
    skin["inverseBindMatrices"] = editor.append(inverse, "MAT4")
    return len(skin["joints"]) - originals
