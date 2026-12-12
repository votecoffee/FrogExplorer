
"""Build the original woodland branch-spray atlas with Pillow.

Run from any directory with: python scripts/make_woodland_foliage.py
"""

from math import cos, pi, sin
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

TILE = 256
SUPERSAMPLE = 3
# Tile order matches SPECIES in woodland_trees.gd.
SPECIES = ("oak", "pine", "birch", "willow", "maple", "hemlock", "cedar")

# Coordinates run from the petiole to the tip, with signed half-width.
OAK = ((0, 0), (.13, .27), (.25, .51), (.35, .29), (.43, .76),
       (.54, .30), (.63, .76), (.72, .40), (.81, .54), (.91, .34), (1, 0))
MAPLE = ((0, 0), (.09, .35), (.13, .60), (.27, .78), (.37, 1),
         (.43, .65), (.54, .52), (.67, .63), (.62, .30), (.78, .28), (1, 0))
BIRCH = ((0, 0), (.08, .31), (.17, .52), (.25, .65), (.33, .68),
         (.46, .54), (.61, .42), (.78, .25), (1, 0))
WILLOW = ((0, 0), (.11, .56), (.23, .84), (.36, 1), (.48, .89),
          (.65, .66), (.81, .36), (1, 0))
LEAF_OUTLINES = {"oak": OAK, "maple": MAPLE, "birch": BIRCH, "willow": WILLOW}


def gray(value):
    return (value, value, value, 255)


def pixels(points):
    return [(round(x * SUPERSAMPLE), round(y * SUPERSAMPLE)) for x, y in points]


def line(draw, points, shade, width):
    draw.line(pixels(points), fill=gray(shade), width=max(1, round(width * SUPERSAMPLE)), joint="curve")


def leaf_outline(species):
    if species == "oak":
        # Round each lobe and sinus without rounding the petiole or terminal tip.
        points = OAK
        rounded = [points[0]]
        for before, joint, after in zip(points, points[1:], points[2:]):
            for t in (0, .25, .50, .75, 1):
                rounded.append(tuple(
                    (1 - t) ** 2 * (a + b) / 2 + 2 * (1 - t) * t * b + t * t * (b + c) / 2
                    for a, b, c in zip(before, joint, after)
                ))
        return rounded + [points[-1]]
    if species == "birch":
        # Double teeth are strongest on the wide shoulder.
        serrated = [BIRCH[0]]
        for (a, width_a), (b, width_b) in zip(BIRCH, BIRCH[1:]):
            span = b - a
            serrated.extend(((a + .46 * span, (width_a + width_b) / 2 + .095),
                             (a + .71 * span, (width_a + width_b) / 2 - .035),
                             (b, width_b)))
        return serrated
    return LEAF_OUTLINES[species]


OUTLINES = {species: leaf_outline(species) for species in LEAF_OUTLINES}


def broad_leaf(draw, species, joint, angle, length, width, rng):
    origin_x, origin_y = joint
    dx, dy = cos(angle), sin(angle)
    stem = length * .13

    def at(t, side=0):
        along = stem + length * t
        across = width * (side + .11 * sin(pi * t))
        return origin_x + dx * along - dy * across, origin_y + dy * along + dx * across

    tone = rng.randint(167, 239)
    line(draw, [joint, at(.16)], tone - 49, 1.0)
    for side in (-1, 1):
        half = [at(t, w * side) for t, w in OUTLINES[species]]
        draw.polygon(pixels(half + [at(.52), at(0)]), fill=gray(tone + side * 10))
        if species == "willow":
            continue
        for t in (.19, .35, .50, .66):
            line(draw, [at(t), at(t + .13, side * .34)], tone + 11, .36)
    line(draw, [at(0), at(.48), at(.93)], tone + 13, .60)


def broad_spray(draw, species, rng):
    leaf_size = {"oak": (24, 13), "maple": (25, 15), "birch": (22, 13), "willow": (35, 4.4)}[species]
    forks = [(28, -1, 1.03, 62), (54, 1, .88, 74), (80, -1, .81, 80),
             (107, 1, .75, 78), (136, -1, .61, 72), (162, 1, .53, 55), (182, -1, .50, 44)]
    leaves = []
    for i, (x, side, angle, length) in enumerate(forks):
        angle *= side
        y = 135 - x * .035
        tip = (x + cos(angle) * length, y + sin(angle) * length)
        elbow = (x * .53 + tip[0] * .47, y * .44 + tip[1] * .56 + 3 * side)
        line(draw, [(x, y), elbow, tip], 139 + i * 4, 2.3 - i * .20)
        for row in range(6 if species == "willow" else 5):
            t = .20 + .74 * row / (5 if species == "willow" else 4)
            joint = (x + (tip[0] - x) * t, y + (tip[1] - y) * t + sin(pi * t) * 4 * side)
            turn = angle + (-1 if row % 2 else 1) * rng.uniform(.43, 1.05)
            scale = rng.uniform(.84, 1.23) * (1.05 - t * .27)
            leaves.append((joint, turn, leaf_size[0] * scale, leaf_size[1] * scale))
        leaves.append((tip, angle, leaf_size[0] * .72, leaf_size[1] * .68))
    line(draw, [(16, 136), (92, 132), (152, 130), (225, 117)], 151, 2.9)
    for x in (55, 99, 151, 190, 213):
        leaves.append(((x, 137 - x * .072), rng.uniform(-.8, .73), *leaf_size))
    for joint, angle, length, width in sorted(leaves, key=lambda leaf: leaf[0][0]):
        broad_leaf(draw, species, joint, angle, length, width, rng)


def conifer_spray(draw, species, rng):
    # Pine fascicles flare around the shoot. Hemlock lies in one plane.
    # Cedar branches divide repeatedly into flat fans of overlapping scales.
    line(draw, [(16, 136), (94, 133), (168, 118), (222, 114)], 150, 3.7)
    for index in range(11):
        x = 31 + index * 15.5
        y = 139 - x * .11
        side = -1 if index % 2 == 0 else 1
        angle = side * rng.uniform(.64, 1.15)
        reach = (68 - index * 3.0) * rng.uniform(.86, 1.10)

        def at(t, offset=0):
            return x + cos(angle) * t * reach - sin(angle) * offset, y + sin(angle) * t * reach + cos(angle) * offset

        line(draw, [at(0), at(.64, side * 3), at(1)], 157, 2.0 - .08 * index)
        for row in range(11):
            t = .14 + row * .081
            at_x, at_y = at(t, side * 3 * sin(t * pi))
            joint = at_x, at_y
            if species == "pine" and row % 2:
                continue
            count = 5 if species == "pine" else 2
            for needle in range(count):
                if species == "pine":
                    tilt = angle + (needle - 2) * .53 + rng.uniform(-.15, .15)
                    length, width = rng.uniform(16, 27) * (.96 - index * .022), rng.uniform(1.2, 2.0)
                else:
                    tilt = angle + (1 if needle else -1) * rng.uniform(.63, 1.07)
                    length = rng.uniform(8, 14) * (1.1 - .34 * t)
                    width = 3.0 if species == "cedar" else 1.4
                dx, dy = cos(tilt) * length, sin(tilt) * length
                bx, by = -sin(tilt) * width, cos(tilt) * width
                tip = (at_x + dx, at_y + dy)
                shoulder = (at_x + .44 * dx, at_y + .44 * dy)
                points = [joint, (shoulder[0] + bx, shoulder[1] + by), tip,
                          (shoulder[0] - bx, shoulder[1] - by)]
                tone = rng.randint(154, 235)
                draw.polygon(pixels(points), fill=gray(tone))
                if species == "cedar":
                    line(draw, [joint, shoulder, tip], min(253, tone + 18), .55)
                    if row % 2 == 0:
                        # The tips of the scale-covered side fingers overlap.
                        for offset in (-1, 1):
                            fork = shoulder[0] + .62 * dx + bx * offset, shoulder[1] + .62 * dy + by * offset
                            line(draw, [joint, shoulder, fork], tone, 1.9)


def main():
    atlas = Image.new("RGBA", (4 * TILE, 2 * TILE))
    for index, species in enumerate(SPECIES):
        plate = Image.new("RGBA", (TILE * SUPERSAMPLE,) * 2)
        draw = ImageDraw.Draw(plate)
        rng = Random(7813 + 79 * index)
        if species in LEAF_OUTLINES:
            broad_spray(draw, species, rng)
        else:
            conifer_spray(draw, species, rng)
        # Keep the outer texels empty so neighboring alpha masks stay separate.
        tile = plate.resize((TILE - 16, TILE - 16), Image.Resampling.LANCZOS)
        atlas.paste(tile, (TILE * (index % 4) + 8, TILE * (index // 4) + 8))
    root = Path(__file__).resolve().parents[1]
    atlas.save(root / "game/assets/woodland/branch_sprays.png", optimize=True)


if __name__ == "__main__":
    main()
