"""Convert the two reviewed Mint GLBs while preserving embedded textures."""
import hashlib
import json
import math
from pathlib import Path
import struct


def vector_accessor(document, accessor_index):
    accessor = document["accessors"][accessor_index]
    view = document["bufferViews"][accessor["bufferView"]]
    offset = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
    return accessor, offset, view.get("byteStride", 12)


def convert(source: Path, destination: Path, checksum, mesh_name, scale, transform):
    data = source.read_bytes()
    if hashlib.sha256(data).hexdigest() != checksum:
        raise ValueError(f"Model does not match the reviewed Mint download for {mesh_name}.")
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
        point, angle = transform(struct.unpack_from("<3f", binary, source_address))
        x, y, z = struct.unpack_from("<3f", binary, normal_address)
        x, y, z = -x / scale[0], y / scale[1], -z / scale[2]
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
    document["nodes"][0]["name"] = mesh_name
    document["asset"]["extras"] = {"source_sha256": checksum, "adaptation": "FrogExplorer bind pose"}
    header = json.dumps(document, separators=(",", ":")).encode("utf-8")
    header += b" " * (-len(header) % 4)
    destination.parent.mkdir(parents=True, exist_ok=True)
    with destination.open("wb") as output:
        output.write(struct.pack("<4sII", b"glTF", 2, 28 + len(header) + len(binary)))
        output.write(struct.pack("<I4s", len(header), b"JSON"))
        output.write(header)
        output.write(struct.pack("<I4s", len(binary), b"BIN\0"))
        output.write(binary)
