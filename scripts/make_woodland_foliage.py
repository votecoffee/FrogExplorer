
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
SPECIES = ("oak", "pine", "birch", "willow", "maple", "hemlock", "cedar",
           "sugar_maple", "beech", "hickory", "tulip", "sycamore", "basswood")
VARIANTS = 2
COLUMNS = 6
ROWS = (len(SPECIES) * VARIANTS + COLUMNS - 1) // COLUMNS

# Coordinates run from the petiole to the tip, with signed half-width.
OAK = ((0, 0), (.13, .27), (.25, .51), (.35, .29), (.43, .76),
       (.54, .30), (.63, .76), (.72, .40), (.81, .54), (.91, .34), (1, 0))
MAPLE = ((0, 0), (.09, .35), (.13, .60), (.27, .78), (.37, 1),
         (.43, .65), (.54, .52), (.67, .63), (.62, .30), (.78, .28), (1, 0))
BIRCH = ((0, 0), (.08, .31), (.17, .52), (.25, .65), (.33, .68),
         (.46, .54), (.61, .42), (.78, .25), (1, 0))
WILLOW = ((0, 0), (.11, .56), (.23, .84), (.36, 1), (.48, .89),
          (.65, .66), (.81, .36), (1, 0))
SUGAR_MAPLE = ((0, 0), (.10, .28), (.19, .62), (.29, .73), (.28, .44), (.36, .39),
               (.48, .68), (.57, 1), (.56, .60), (.60, .30), (.74, .42), (.80, .34), (1, 0))
BEECH = ((0, 0), (.09, .36), (.21, .68), (.37, .87), (.52, .82),
         (.67, .64), (.80, .41), (.91, .18), (1, 0))
HICKORY = ((0, 0), (.11, .24), (.28, .62), (.44, .91), (.56, .95),
           (.69, .72), (.82, .46), (.93, .20), (1, 0))
TULIP = ((0, 0), (.10, .34), (.25, .68), (.40, .95), (.46, .67),
         (.56, .66), (.76, .83), (.91, .78), (.87, .47), (.79, .24), (.74, 0))
SYCAMORE = ((0, 0), (.04, .31), (.13, .64), (.14, .89), (.29, .75), (.36, 1),
            (.48, .70), (.53, .46), (.64, .48), (.82, .34), (.78, .24), (1, 0))
BASSWOOD = ((0, 0), (-.106, .34), (-.092, .63), (.037, .86), (.21, .93),
            (.37, .89), (.54, .71), (.67, .53), (.82, .28), (.93, .12), (1, 0))
LEAF_OUTLINES = {
    "oak": OAK, "maple": MAPLE, "birch": BIRCH, "willow": WILLOW,
    "sugar_maple": SUGAR_MAPLE, "beech": BEECH, "hickory": HICKORY,
    "tulip": TULIP, "sycamore": SYCAMORE, "basswood": BASSWOOD,
}
LEAF_DIMENSIONS = {
    "oak": (24, 13), "maple": (25, 15), "birch": (22, 13), "willow": (35, 4.4),
    "sugar_maple": (24, 16), "beech": (24, 10.5), "hickory": (32, 4.8),
    "tulip": (26, 15), "sycamore": (28, 18), "basswood": (26, 14.5),
}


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
    if species in ("birch", "beech", "hickory", "basswood"):
        # Beech and hickory have finer teeth than the double-toothed birch.
        points = LEAF_OUTLINES[species]
        tooth = .095 if species in ("birch", "basswood") else .065
        notch = .035 if species == "birch" else .024
        serrated = [points[0]]
        for (a, width_a), (b, width_b) in zip(points, points[1:]):
            span = b - a
            width = (width_a + width_b) / 2
            serrated.extend(((a + .46 * span, width + tooth),
                             (a + .71 * span, width - notch),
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

    tone = rng.randint(151, 225)
    curled = rng.uniform(.81, 1.08)
    weathered = rng.random() < .19
    outline = OUTLINES[species]
    line(draw, [joint, at(.14)], tone - 38, .83)
    # The blade curves into a beveled midrib. Overlapping bands keep that relief in small mips.
    for side in (-1, 1):
        half_tone = tone + side * 7
        edge = [(t, w * side * (curled if side < 0 else 1.0)) for t, w in outline]
        if species == "basswood":
            edge = [(t + side * .068 * max(0.0, 1.0 - abs(t) * 3.3) * abs(w), w) for t, w in edge]
        for amount in (1.0, .84, .57, .28):
            band = [at(t, w * amount * (1.0 + .06 * sin(t * 11.0))) for t, w in edge]
            shade = half_tone + round((1.0 - amount) * 24)
            shade -= 17 if weathered and amount == 1.0 else 0
            draw.polygon(pixels(band + [at(.52), at(0)]), fill=gray(shade))
        if species == "basswood":
            for t, span in ((.13, .77), (.31, .74), (.48, .62), (.65, .44)):
                line(draw, [at(0), at(t * .64, side * span * .57), at(t, side * span)],
                     half_tone + 15, .33)
        elif species in ("maple", "sugar_maple", "sycamore", "tulip"):
            for t, span in ((.34, .59), (.55, .47), (.68, .22)):
                line(draw, [at(.06), at(t * .71, side * span * .64), at(t, side * span)],
                     half_tone + 13, .34)
        elif species != "willow":
            veins = (.17, .28, .40, .51, .62, .71) if species == "beech" else (.18, .32, .47, .59, .71)
            for t in veins:
                line(draw, [at(t), at(t + .095, side * .22), at(t + .14, side * .35)],
                     half_tone + 13, .30)
    end = .73 if species == "tulip" else .93
    line(draw, [at(0), at(.48), at(end)], tone + 19, .55)


def hickory_leaf(draw, joint, angle, length, width, rng):
    dx, dy = cos(angle), sin(angle)

    def at(t):
        return joint[0] + dx * length * t, joint[1] + dy * length * t

    line(draw, [joint, at(.83)], 162, .76)
    for distance, size in ((.24, .40), (.52, .51)):
        for side in (-1, 1):
            spread = .97 - distance * .29 + rng.uniform(-.13, .13)
            broad_leaf(draw, "hickory", at(distance), angle + side * spread,
                       length * size, width * size * 1.67, rng)
    broad_leaf(draw, "hickory", at(.67), angle, length * .47, width * 1.12, rng)


def broad_spray(draw, species, rng, variant):
    leaf_size = LEAF_DIMENSIONS[species]
    if variant == 0:
        forks = [(28, -1, 1.03, 62), (54, 1, .88, 74), (80, -1, .81, 80),
                 (107, 1, .75, 78), (136, -1, .61, 72), (162, 1, .53, 55), (182, -1, .50, 44)]
    else:
        # An open side shoot with shorter branchlets and visible gaps near the stem.
        forks = [(38, 1, .77, 50), (55, -1, 1.13, 67), (94, -1, .66, 65),
                 (115, 1, 1.01, 57), (155, 1, .51, 51), (178, -1, .78, 41)]
    leaves = []
    for i, (x, side, angle, length) in enumerate(forks):
        angle = (angle + rng.uniform(-.09, .11)) * side
        length *= rng.uniform(.84, 1.10)
        y = 135 - x * .035
        tip = (x + cos(angle) * length, y + sin(angle) * length)
        elbow = (x * .53 + tip[0] * .47, y * .44 + tip[1] * .56 + 3 * side)
        line(draw, [(x, y), elbow, tip], 139 + i * 4, 2.3 - i * .20)
        count = (6 if species == "willow" else 5) - variant
        for row in range(count):
            t = .18 + .76 * row / (count - 1) + rng.uniform(-.042, .039)
            joint = (x + (tip[0] - x) * t, y + (tip[1] - y) * t + sin(pi * t) * 4 * side)
            turn = angle + (-1 if row % 2 else 1) * rng.uniform(.36, 1.14)
            scale = rng.uniform(.77, 1.31) * (1.09 - t * .32) * (1.0 - variant * .11)
            leaves.append((joint, turn, leaf_size[0] * scale, leaf_size[1] * scale))
        leaves.append((tip, angle, leaf_size[0] * .72, leaf_size[1] * .68))
    line(draw, [(16, 136), (92, 132), (152, 130), (225, 117)], 151, 2.9)
    for x in (55, 99, 151, 190, 213):
        leaves.append(((x, 137 - x * .072), rng.uniform(-.8, .73), *leaf_size))
    for joint, angle, length, width in sorted(leaves, key=lambda leaf: leaf[0][0]):
        if species == "hickory":
            hickory_leaf(draw, joint, angle, length, width, rng)
        else:
            broad_leaf(draw, species, joint, angle, length, width, rng)


def conifer_spray(draw, species, rng, variant):
    # Pine fascicles flare around the shoot. Hemlock lies in one plane.
    # Cedar branches divide repeatedly into flat fans of overlapping scales.
    line(draw, [(16, 136), (94, 133), (168, 118), (222, 114)], 150, 3.7)
    for index in range(11 - 2 * variant):
        x = 31 + index * (15.5 + 3.3 * variant)
        y = 139 - x * .11
        side = -1 if (index + variant) % 2 == 0 else 1
        angle = side * rng.uniform(.56, 1.20)
        reach = (68 - index * 3.0 - 8.0 * variant) * rng.uniform(.80, 1.14)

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
                    length = rng.uniform(14, 28) * (.98 - index * .024)
                    width = rng.uniform(.97, 1.71)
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
    atlas = Image.new("RGBA", (COLUMNS * TILE, ROWS * TILE))
    for index, species in enumerate(SPECIES):
        for variant in range(VARIANTS):
            plate = Image.new("RGBA", (TILE * SUPERSAMPLE,) * 2)
            draw = ImageDraw.Draw(plate)
            rng = Random(7813 + 79 * index + 7351 * variant)
            if species in LEAF_OUTLINES:
                broad_spray(draw, species, rng, variant)
            else:
                conifer_spray(draw, species, rng, variant)
            # Keep an empty border so neighboring mips stay in their own tiles.
            tile = plate.resize((TILE - 16, TILE - 16), Image.Resampling.LANCZOS)
            slot = index * VARIANTS + variant
            atlas.paste(tile, (TILE * (slot % COLUMNS) + 8, TILE * (slot // COLUMNS) + 8))
    root = Path(__file__).resolve().parents[1]
    atlas.save(root / "game/assets/woodland/branch_sprays.png", optimize=True)


if __name__ == "__main__":
    main()
