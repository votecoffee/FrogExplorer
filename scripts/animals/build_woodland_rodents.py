"""Fit the two Mint rodents to game scale and separate the food from their paws."""
from collections import defaultdict
import hashlib
import json
import math
from pathlib import Path
import struct
import sys


# Each source is a single continuous surface, even under the chin. These
# edge loops follow the left fingers, right fingers and chin around the nut.
# Indices identify positions (several GLB vertices can share a UV seam).
GRAY = "gray-squirrel"
CHIP = "eastern-chipmunk"
SOURCES = {
    GRAY: ("7bd4651f1e27c2993c9e826a38e2b1b80674d3e694cf7391b8b9d78b784e75d1", .19, 14351, [
        [10888, 10886, 10885, 11132, 10880, 10597, 10595, 10277, 9940, 9939, 9938, 9937,
         9827, 9695, 9342, 8995, 8663, 8661, 8660, 8656, 303, 251, 254, 8600,
         8957, 8958, 9294, 9639, 9961, 10290, 10610],
        [10820, 11090, 10816, 10513, 10197, 9616, 9270, 8939, 8582, 3049, 2813, 2596,
         2554, 2543, 2540, 2568, 2566, 2776, 2773, 3014, 3012, 8547, 9729, 9852,
         9850, 9848, 10206, 10524, 10520],
        [9901, 9897, 9892, 9764, 8516, 8511, 2971, 2967, 2760, 2525, 2346, 2173,
         353, 357, 358, 2190, 2364, 2617, 2834, 3072, 3067, 8676, 9032, 9377,
         9376, 9373, 9370, 9777]
    ]),
    CHIP: ("9d692e496ace7c3538a87f10bcd579e827d8caffd4f54c5b4ab32bdce1870259", .105, 9029, [
        [11456, 11455, 11200, 10913, 9897, 9899, 9602, 9606, 9267, 3678, 3520, 3350,
         3177, 2979, 2740, 2739, 2360, 2359, 2235, 2162, 2158, 2174, 2177, 2179,
         2182, 2085, 2188, 2276, 2279, 2614, 2617, 2900, 3121, 3320, 3319, 3486,
         3624, 9277, 9618, 9914, 9912, 9909, 10917, 11202],
        [10880, 10879, 10878, 9859, 9546, 9202, 8881, 8518, 8519, 8163, 7806, 3766,
         3594, 3439, 3286, 3082, 2852, 2585, 2586, 2589, 2593, 2427, 2431, 2436,
         2445, 2448, 2785, 2789, 3030, 3221, 3400, 3570, 3741, 7832, 8186, 8536,
         8891, 8894, 8896, 9216, 9551, 9552, 9862],
        [4940, 4936, 4932, 4929, 4924, 4920, 4749, 4576, 4389, 4175, 3962, 3872,
         2024, 2026, 2030, 2038, 2033, 3829, 3927, 4011, 4213, 4417, 4414, 4589,
         4761]
    ]),
}


def detach(points, faces, seed, rims):
    borders = set()
    for ring in rims:
        for i, a in enumerate(ring):
            borders.add(frozenset((points[a], points[ring[i-1]])))
    adjacent = defaultdict(list)
    for i, face in enumerate(faces):
        for j, a in enumerate(face):
            edge = frozenset((points[a], points[face[j-1]]))
            if edge not in borders:
                adjacent[edge].append(i)
    graph = defaultdict(list)
    for neighbors in adjacent.values():
        if len(neighbors) == 2:
            a, b = neighbors
            graph[a].append(b)
            graph[b].append(a)
    food, pending = {seed}, [seed]
    while pending:
        for neighbor in graph[pending.pop()]:
            if neighbor not in food:
                pending.append(neighbor)
                food.add(neighbor)
    if not 600 < len(food) < 1600:
        raise ValueError("Acorn boundary is open")
    return food


def landmarks(chip):
    # Local landmarks in the upright source pose, before conversion to -Z.
    bones = {
        "Haunch": (0, -.46, 0),
        "Chest": (0, .11, .21) if chip else (0, -.02, .27),
        "Head": (0, .50, .41) if chip else (0, .214, .49),
        "Tail": (0, -.36, -.42),
        "Brush": (0, .14, -.53) if chip else (0, .13, -.61),
        "Acorn": (0, .047, .749) if chip else (0, -.10, .741),
    }
    for name, side in (("Left", 1), ("Right", -1)):
        bones[name+"Hand"] = (.25*side, .021, .753) if chip else (.148*side, -.15, .748)
        bones[name+"Foot"] = (.347*side, -.876, .221) if chip else (.26*side, -.78, .185)
    return bones


def blend(a, b, value):
    t = min(1., max(0., (value-a)/(b-a)))
    return t*t*(3.-2.*t)


def weights(point, chip):
    x, y, z = point
    side = "Left" if x > 0 else "Right"
    # Keep the silhouette of the raised plume and the rounded haunch separate.
    # The tip curls over the back. Follow the air gap between the two
    # surfaces instead of cutting the tail at a fixed depth.
    if chip:
        tail = blend(-.175, -.524, z-.37*y)
        fore = blend(.28, .55, z) * blend(.185, .075, y) * blend(-.245, -.12, y)
        fore *= blend(.035, .17, abs(x))
        head = blend(.14, .405, y+.53*(z-.32))
        foot = blend(-.55, -.854, y) * blend(.09, .235, abs(x))
        chest = blend(-.49, .20, y)
    else:
        tail = blend(-.296, -.442, z-.76*max(0., y+.13))
        fore = blend(.29, .614, z) * blend(.032, -.092, y) * blend(-.41, -.26, y)
        fore *= blend(.021, .061, abs(x))
        fore = max(fore, blend(.536, .665, z) * blend(-.016, -.069, y) * blend(-.39, -.245, y))
        head = blend(-.065, .227, y+.70*(z-.34))
        foot = blend(-.52, -.788, y) * blend(.068, .216, abs(x))
        chest = blend(-.53, .13, y)
    tip = blend(-.14, .42, y)
    trunk = (1.-fore)*(1.-head)*(1.-foot)
    pose = {side+"Hand": fore, "Head": (1.-fore)*head, side+"Foot": foot,
            "Chest": trunk*chest, "Haunch": trunk*(1.-chest)}
    return {**{k: v*(1-tail) for k, v in pose.items()}, "Tail": tail*(1-tip), "Brush": tail*tip}


def skin_weights(points, faces, chip):
    # Smooth along the surface, welding coincident UV seams but never across
    # an air gap (between fingers and chin or between the tail and spine).
    neighbors = defaultdict(set)
    for face in faces:
        for i, a in enumerate(face):
            neighbors[points[a]].update((points[face[i-1]], points[face[i-2]]))
    field = {p: weights(p, chip) for p in neighbors}
    for _ in range(7):
        result = {}
        for p, adjacent in neighbors.items():
            mix = defaultdict(float)
            for q in adjacent:
                for key, weight in field[q].items():
                    if weight > .0001:
                        mix[key] += weight/len(adjacent)
            result[p] = mix
        field = result
    return field


def cheek_weight(point, side):
    """Keep the eye, nose, lower lip and forepaws clear of the pouch."""
    x, y, z = point
    radius = math.sqrt(((side*x-.025)/.034)**2 + ((y-.145)/.026)**2 + ((z+.057)/.031)**2)
    return (1. - blend(0., 1., radius)) * blend(.006, .019, side*x)


def cheek_targets(points, normals, joints, acorn):
    epsilon = .00012
    for side in (-1, 1):
        direction = (.021*side, -.005, .004)
        offsets, tilts = [], []
        for point, normal, bones in zip(points, normals, joints):
            weight = 0. if bones[0] == acorn else cheek_weight(point, side)
            offsets.append(tuple(component*weight for component in direction))
            if weight == 0.:
                tilts.append((0., 0., 0.))
                continue
            # Transform normals by the inverse transpose of the local deformation.
            gradient = []
            for axis in range(3):
                low, high = list(point), list(point)
                low[axis] -= epsilon
                high[axis] += epsilon
                gradient.append((cheek_weight(high, side)-cheek_weight(low, side))/(2.*epsilon))
            denominator = 1. + sum(x*y for x, y in zip(direction, gradient))
            factor = sum(x*y for x, y in zip(direction, normal))/max(.25, denominator)
            bent = [x-factor*y for x, y in zip(normal, gradient)]
            length = math.sqrt(sum(v*v for v in bent))
            tilts.append(tuple(v/length-base for v, base in zip(bent, normal)))
        yield offsets, tilts


def build(source, destination, species):
    checksum, scale, seed, rims = SOURCES[species]
    data = source.read_bytes()
    if hashlib.sha256(data).hexdigest() != checksum:
        raise ValueError(f"Expected the reviewed Mint {species} model")
    size = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20+size])
    raw = data[28+size:]

    def view(index):
        block = doc["bufferViews"][index]
        start = block["byteOffset"]
        return raw[start:start+block["byteLength"]]

    points = list(struct.iter_unpack("<3f", view(0)))
    normals = list(struct.iter_unpack("<3f", view(1)))
    uvs = list(struct.iter_unpack("<2f", view(2)))
    triangles = list(struct.iter_unpack("<3I", view(3)))
    food = detach(points, triangles, seed, rims)
    chip = species == CHIP
    field = skin_weights(points, (f for i, f in enumerate(triangles) if i not in food), chip)
    floor = min(p[1] for p in points)

    def fit(p):
        return (-p[0]*scale, (p[1]-floor)*scale, -p[2]*scale)

    bones = landmarks(chip)
    names = ["Root", *bones]
    positions, directions, texture, joints, influences, indices = [], [], [], [], [], []
    remap = {}

    def vertex(key, point, normal, uv, nut):
        if key not in remap:
            remap[key] = len(positions)
            # Round the underside of the chin where the acorn stem was fused.
            x, y, z = point
            if not nut and z > .56:
                jaw = blend(.56, .68, z)*blend(.157, .045, abs(x))
                if chip and .21 < y < .375:
                    y += jaw * max(0., .342-y)
                if not chip and -.05 < y < .095:
                    y += jaw * max(0., .044-y)
            positions.append(fit((x, y, z)))
            directions.append((-normal[0], normal[1], -normal[2]))
            texture.append(uv)
            values = {"Acorn": 1.} if nut else field[point]
            top = sorted(values.items(), key=lambda pair: -pair[1])[:4]
            total = sum(v for _, v in top)
            top += [("Root", 0.)]*(4-len(top))
            joints.append(tuple(names.index(k) for k, _ in top))
            influences.append(tuple(v/total for _, v in top))
        return remap[key]

    for i, face in enumerate(triangles):
        nut = i in food
        indices.append(tuple(vertex((a, nut), points[a], normals[a], uvs[a], nut) for a in face))

    # Close both sides of each opening. Use a texel on the matching adjacent
    # surface so the underside is still shaded when a paw leaves the acorn.
    for number, ring in enumerate(rims):
        center = tuple(sum(axis)/len(ring) for axis in zip(*(points[a] for a in ring)))
        for nut in (False, True):
            sign = 1 if nut else -1
            axis = [(sign*-1, 0, 0), (sign, 0, 0), (0, sign, 0)][number]
            target = tuple(c+.018*n for c, n in zip(center, axis))
            sample = min((a for a, part in remap if part == nut and isinstance(a, int)),
                         key=lambda a: math.dist(points[a], center if nut else tuple(c-.094*n for c, n in zip(center, axis))))
            uv = uvs[sample]
            if not nut:
                field[target] = field[points[ring[len(ring)//2]]]
            hub = vertex((("center", number), nut), target, axis, uv, nut)
            border = [vertex((("rim", a), nut), points[a], axis, uv, nut) for a in ring]
            for i, a in enumerate(border):
                b = border[i-1]
                indices.append((a, b, hub) if nut else (b, a, hub))

    # Write native glTF skin data once. Godot shares one mesh and textures
    # among all residents, with independent poses and no per-frame mesh edits.
    images = [view(item["bufferView"]) for item in doc["images"]]
    doc["accessors"], doc["bufferViews"] = [], []
    binary = bytearray()

    def append(payload):
        index = len(doc["bufferViews"])
        doc["bufferViews"].append({"buffer": 0, "byteOffset": len(binary), "byteLength": len(payload)})
        binary.extend(payload)
        binary.extend(bytes(-len(binary) % 4))
        return index

    def accessor(values, fmt, kind, component=5126):
        index = len(doc["accessors"])
        payload = b"".join(struct.pack("<"+fmt, *value) for value in values)
        doc["accessors"].append({"bufferView": append(payload), "componentType": component,
                                 "count": len(values), "type": kind})
        return index

    attrs = {"POSITION": accessor(positions, "3f", "VEC3"), "NORMAL": accessor(directions, "3f", "VEC3"),
             "TEXCOORD_0": accessor(texture, "2f", "VEC2"), "JOINTS_0": accessor(joints, "4B", "VEC4", 5121),
             "WEIGHTS_0": accessor(influences, "4f", "VEC4")}
    for label, function in (("min", min), ("max", max)):
        doc["accessors"][0][label] = [function(axis) for axis in zip(*positions)]
    primitive = doc["meshes"][0]["primitives"][0]
    primitive["attributes"] = attrs
    primitive["indices"] = accessor([(i,) for face in indices for i in face], "H", "SCALAR", 5123)
    if chip:
        primitive["targets"] = []
        for offsets, tilts in cheek_targets(positions, directions, joints, names.index("Acorn")):
            target = accessor(offsets, "3f", "VEC3")
            doc["accessors"][target]["min"] = [min(axis) for axis in zip(*offsets)]
            doc["accessors"][target]["max"] = [max(axis) for axis in zip(*offsets)]
            primitive["targets"].append({"POSITION": target, "NORMAL": accessor(tilts, "3f", "VEC3")})
        doc["meshes"][0]["weights"] = [0., 0.]
        doc["meshes"][0].setdefault("extras", {})["targetNames"] = ["LeftPouch", "RightPouch"]
    for image, payload in zip(doc["images"], images):
        image["bufferView"] = append(payload)
    nodes = [{"name": "Coat", "mesh": 0, "skin": 0},
             {"name": "Root", "children": list(range(2, len(names)+1))}]
    inverse = []
    for name in names:
        x, y, z = fit(bones[name]) if name in bones else (0., 0., 0.)
        if name != "Root":
            nodes.append({"name": name, "translation": [x, y, z]})
        inverse.append((1., 0., 0., 0., 0., 1., 0., 0., 0., 0., 1., 0., -x, -y, -z, 1.))
    doc["skins"] = [{"skeleton": 1, "joints": list(range(1, len(nodes))),
                     "inverseBindMatrices": accessor(inverse, "16f", "MAT4")}]
    doc["nodes"] = nodes
    doc["scenes"][0]["nodes"] = [0, 1]
    doc["materials"][0]["pbrMetallicRoughness"].update(metallicFactor=0., roughnessFactor=.9)
    doc["asset"]["extras"] = {"source_sha256": checksum, "adaptation": "FrogExplorer rodent rig"}
    doc["buffers"][0]["byteLength"] = len(binary)
    header = json.dumps(doc, separators=(",", ":")).encode()
    header += b" " * (-len(header) % 4)
    with destination.open("wb") as stream:
        stream.write(struct.pack("<4sII", b"glTF", 2, 28+len(header)+len(binary)))
        for kind, payload in ((b"JSON", header), (b"BIN\0", binary)):
            stream.write(struct.pack("<I4s", len(payload), kind))
            stream.write(payload)


if __name__ == "__main__":
    directory = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.home()/"Downloads"
    target = Path(__file__).resolve().parents[2]/"game/assets/woodland"
    for animal in SOURCES:
        build(directory/(animal+".glb"), target/(animal.replace("-", "_")+".glb"), animal)
