"""Fit the Mint Virginia opossum to the local frame of its Godot skeleton."""
from pathlib import Path
import sys

from mint_mesh import convert


EXPECTED_SHA256 = "f15b2284922a6cb8b80b318fee70eb8fecb2bec7fc93a611c2111569fd5f2293"
SCALE = (0.235, 0.266, 0.370)


def transform_positions(raw):
    x, y, z = raw
    return [-x * SCALE[0] - 0.032, y * SCALE[1] + 0.16032, -z * SCALE[2] + 0.009], 0.0


def build(source: Path, destination: Path):
    convert(source, destination, EXPECTED_SHA256, "VirginiaOpossumMesh", SCALE, transform_positions)


if __name__ == "__main__":
    build(*map(Path, sys.argv[1:]))
