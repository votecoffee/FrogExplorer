"""Normalize the supplied painted turtle GLB to FrogExplorer's rig coordinates.

Usage: python scripts/animals/build_painted_turtle.py SOURCE.glb OUTPUT.glb
The runtime attaches the converted mesh to the painted turtle rig.
"""
import math
from pathlib import Path
import sys

from mint_mesh import convert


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


def build(source: Path, destination: Path):
    convert(source, destination, EXPECTED_SHA256, "PaintedTurtleMesh", SCALE, transform_positions)


if __name__ == "__main__":
    build(*map(Path, sys.argv[1:]))
