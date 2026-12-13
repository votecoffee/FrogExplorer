"""Normalize the supplied painted turtle GLB to FrogExplorer's rig coordinates.

Usage: python scripts/animals/build_painted_turtle.py SOURCE.glb OUTPUT.glb
The runtime attaches the converted mesh to the painted turtle rig.
"""
import hashlib
import json
import math
from pathlib import Path
import struct
import sys


EXPECTED_SHA256 = "297c10ca0a28e973c2e237f89474e306b837fdc84e7aadd4f5f8ebc0ed80c1d9"
SCALE = (0.207, 0.117, 0.205)


def smooth(low, high, value):
    fraction = max(0.0, min(1.0, (value - low) / (high - low)))
    return fraction * fraction * (3.0 - 2.0 * fraction)


def transform_positions(raw):
    x, y, z = raw
    point = [-x * SCALE[0], (y + 0.443) * SCALE[1] + 0.001, -(z + 0.170) * SCALE[2]]
    # Relax the raised head in the supplied mesh to align it with the resting pose.
    length = smooth(0.51, 0.87, z) * (1.0 - smooth(0.17, 0.28, abs(x)))
    relative_y, relative_z = point[1] - 0.057, point[2] + 0.148
    angle = -0.28 * length
    cosine, sine = math.cos(angle), math.sin(angle)
    point[1] = 0.057 + cosine * relative_y - sine * relative_z
    point[2] = -0.148 + sine * relative_y + cosine * relative_z
    return point, angle


def vector_accessor(document, accessor_index):
    accessor = document["accessors"][accessor_index]
    view = document["bufferViews"][accessor["bufferView"]]
    offset = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
    return accessor, offset, view.get("byteStride", 12)


def build(source: Path, destination: Path):
    data = source.read_bytes()
    if hashlib.sha256(data).hexdigest() != EXPECTED_SHA256:
        raise ValueError("Use the supplied painted-turtle.glb with the matching bind pose.")
    magic, version, _, size, kind = struct.unpack_from("<4sIIII", data)
    if (magic, version, kind) != (b"glTF", 2, 0x4E4F534A):
        raise ValueError("Expected a glTF 2.0 binary")
    document = json.loads(data[20:20 + size])
    binary = bytearray(data[28 + size:])
    attributes = document["meshes"][0]["primitives"][0]["attributes"]
    position, position_offset, position_step = vector_accessor(document, attributes["POSITION"])
    _, normal_offset, normal_step = vector_accessor(document, attributes["NORMAL"])
    minimum, maximum = [math.inf] * 3, [-math.inf] * 3
    for vertex in range(position["count"]):
        source_address = position_offset + vertex * position_step
        normal_address = normal_offset + vertex * normal_step
        point, angle = transform_positions(struct.unpack_from("<3f", binary, source_address))
        x, y, z = struct.unpack_from("<3f", binary, normal_address)
        x, y, z = -x / SCALE[0], y / SCALE[1], -z / SCALE[2]
        cosine, sine = math.cos(angle), math.sin(angle)
        normal = (x, cosine * y - sine * z, sine * y + cosine * z)
        length = math.sqrt(sum(value * value for value in normal))
        struct.pack_into("<3f", binary, source_address, *point)
        struct.pack_into("<3f", binary, normal_address, *(value / length for value in normal))
        minimum = [min(a, b) for a, b in zip(minimum, point, strict=True)]
        maximum = [max(a, b) for a, b in zip(maximum, point, strict=True)]
    position.update({"min": minimum, "max": maximum})
    material = document["materials"][0]["pbrMetallicRoughness"]
    material["metallicFactor"] = 0.0
    material["roughnessFactor"] = 0.88
    document["nodes"][0]["name"] = "PaintedTurtleMesh"
    document["asset"]["extras"] = {"source_sha256": EXPECTED_SHA256, "adaptation": "FrogExplorer bind pose"}
    header = json.dumps(document, separators=(",", ":")).encode("utf-8")
    header += b" " * (-len(header) % 4)
    destination.parent.mkdir(parents=True, exist_ok=True)
    with destination.open("wb") as output:
        output.write(struct.pack("<4sII", b"glTF", 2, 28 + len(header) + len(binary)))
        output.write(struct.pack("<I4s", len(header), b"JSON"))
        output.write(header)
        output.write(struct.pack("<I4s", len(binary), b"BIN\0"))
        output.write(binary)


if __name__ == "__main__":
    build(*map(Path, sys.argv[1:]))
