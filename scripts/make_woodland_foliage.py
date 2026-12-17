
"""Build the original woodland branch-spray atlas with Pillow.

Run from any directory with: python scripts/make_woodland_foliage.py
"""

import json
from math import cos, hypot, pi, sin
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

PLATE = 256
TILE = 512
SUPERSAMPLE = 3
# Tile order matches SPECIES in woodland_trees.gd.
SPECIES = ("oak", "pine", "birch", "willow", "maple", "hemlock", "cedar",
           "sugar_maple", "beech", "hickory", "tulip", "sycamore", "fir", "cottonwood", "spruce", "basswood")
COLUMNS, ROWS = 8, 4
VARIANTS = 2

# Coordinates run from the petiole to the tip, with signed half-width.
# White oak leaves taper to a wedge at the stalk. Rounded lobes may be deeply or shallowly cut.
OAK_WIDTH = .298
OAK_SHALLOW_WIDTH = .328
OAK = ((0, 0), (.087, .147), (.166, .302), (.232, .594), (.281, .733), (.319, .687),
       (.345, .475), (.378, .270), (.413, .537), (.463, .852), (.513, .969), (.555, .925),
       (.577, .656), (.612, .327), (.654, .625), (.706, .844), (.748, .882), (.781, .764),
       (.807, .540), (.841, .351), (.887, .530), (.933, .450), (.968, .289), (.993, .139), (1, 0))
OAK_SHALLOW = ((0, 0), (.075, .122), (.137, .245), (.197, .449), (.235, .556), (.274, .492),
               (.310, .378), (.352, .648), (.393, .802), (.426, .780), (.451, .640),
               (.486, .518), (.526, .776), (.572, .954), (.607, .956), (.633, .823),
               (.660, .589), (.709, .803), (.749, .850), (.788, .767), (.818, .586),
               (.848, .486), (.891, .526), (.936, .460), (.976, .281), (.995, .126), (1, 0))
# Red maple has triangular lobes separated by sharp sinuses. The second form has basal lobes.
MAPLE_WIDTH = .548
MAPLE_FIVE_WIDTH = .574
MAPLE = ((0, 0), (.013, .16), (.048, .39), (.133, .60), (.258, .75), (.416, .83),
         (.514, .924), (.551, .990), (.538, .897), (.521, .634), (.492, .378),
         (.620, .365), (.751, .267), (.865, .174), (.927, .100), (1, 0))
MAPLE_FIVE = ((0, 0), (.018, .215), (.087, .47), (.163, .563), (.192, .636), (.193, .548), (.220, .410),
              (.338, .652), (.456, .790), (.547, .913), (.586, .985), (.555, .899), (.532, .681), (.493, .390),
              (.632, .387), (.763, .291), (.887, .169), (.945, .090), (1, 0))
BIRCH = ((0, 0), (.08, .31), (.17, .52), (.25, .65), (.33, .68),
         (.46, .54), (.61, .42), (.78, .25), (1, 0))
WILLOW = ((0, 0), (.11, .56), (.23, .84), (.36, 1), (.48, .89),
          (.65, .66), (.81, .36), (1, 0))
# The petiole meets the blade between the drooping basal lobes.
SUGAR_MAPLE_BASE = .112
SUGAR_MAPLE_WIDTH = .56
SUGAR_MAPLE_SHADE_WIDTH = .62
SUGAR_MAPLE = (
    (.112, 0), (.093, .100), (.060, .226), (.019, .379), (.005, .487),
    (.009, .578), (.037, .699), (.037, .799), (.023, .891), (.074, .820),
    (.107, .735), (.144, .674), (.177, .589), (.214, .586), (.242, .633),
    (.274, .729), (.316, .792), (.330, .816), (.363, .763), (.391, .769),
    (.460, .830), (.470, .845), (.470, .788), (.553, .822), (.619, .866),
    (.605, .768), (.600, .620), (.572, .531), (.530, .460), (.521, .378),
    (.530, .303), (.558, .251), (.591, .240), (.628, .262), (.684, .266),
    (.744, .277), (.795, .290), (.860, .342), (.833, .262), (.847, .186),
    (.888, .125), (.898, .066), (.944, .021), (1, 0),
)
SUGAR_MAPLE_RIGHT = (
    (.112, 0), (.084, .114), (.051, .219), (.028, .349), (.042, .466),
    (.065, .559), (.112, .695), (.144, .797), (.158, .873), (.181, .792),
    (.209, .703), (.223, .630), (.223, .514), (.209, .414), (.214, .307),
    (.237, .292), (.265, .328), (.307, .422), (.326, .531), (.312, .646),
    (.330, .746), (.372, .832), (.428, .928), (.456, .988), (.460, .873),
    (.474, .800), (.502, .810), (.549, .864), (.609, .902), (.637, .937),
    (.619, .853), (.674, .899), (.712, .951), (.735, .995), (.730, .854),
    (.712, .753), (.674, .651), (.674, .626), (.702, .645), (.735, .681),
    (.702, .587), (.656, .500), (.609, .422), (.591, .346), (.591, .297),
    (.614, .266), (.656, .269), (.707, .273), (.772, .270), (.819, .283),
    (.874, .345), (.837, .251), (.828, .192), (.847, .144), (.884, .114),
    (.921, .093), (.912, .042), (.958, .021), (1, 0),
)

# Each side has a basal rib and a lateral rib that fork toward the larger points.
# The coordinates are along the blade and across its half-width.
SUGAR_VEINS = (
    (
        (.91, .0078, ((.112, 0), (.196, .21), (.287, .40), (.427, .60), (.552, .745), (.61, .842))),
        (.76, .0056, ((.112, 0), (.129, .21), (.113, .45), (.096, .658), (.031, .858))),
        (.58, .0044, ((.286, .40), (.252, .51), (.219, .58))),
        (.57, .0043, ((.399, .56), (.371, .637), (.354, .75), (.339, .804))),
        (.56, .0039, ((.466, .647), (.484, .716), (.477, .81))),
        (.54, .0041, ((.147, 0), (.196, .101), (.206, .231), (.267, .367))),
        (.58, .0041, ((.279, 0), (.332, .090), (.405, .153), (.492, .266))),
        (.64, .0043, ((.484, 0), (.536, .087), (.672, .161), (.785, .233), (.846, .31))),
        (.57, .0041, ((.738, 0), (.793, .082), (.867, .108), (.890, .090))),
        (.37, .0022, ((.113, .45), (.065, .414), (.035, .367))),
        (.41, .0028, ((.126, .285), (.092, .231), (.069, .193))),
        (.33, .0021, ((.548, .741), (.565, .713), (.589, .665))),
        (.35, .0023, ((.202, .16), (.236, .126), (.256, .087))),
    ),
    (
        (.91, .0078, ((.112, 0), (.232, .204), (.322, .34), (.476, .48), (.622, .726), (.728, .978))),
        (.76, .0056, ((.112, 0), (.143, .22), (.130, .45), (.138, .66), (.155, .848))),
        (.61, .0045, ((.230, .20), (.285, .29), (.323, .51))),
        (.65, .0046, ((.340, .357), (.381, .508), (.395, .70), (.451, .962))),
        (.60, .0042, ((.444, .449), (.483, .548), (.510, .695), (.546, .847))),
        (.62, .0043, ((.536, .58), (.620, .620), (.700, .662))),
        (.59, .0042, ((.325, 0), (.391, .090), (.485, .147), (.534, .187), (.593, .277))),
        (.65, .0045, ((.648, 0), (.735, .078), (.810, .163), (.861, .307))),
        (.40, .0023, ((.142, .239), (.098, .204), (.058, .231))),
        (.38, .0024, ((.134, .432), (.083, .403), (.048, .365))),
        (.38, .0023, ((.389, .605), (.365, .649), (.342, .685))),
        (.36, .0022, ((.615, .711), (.647, .754), (.698, .768))),
    ),
)
# Broadly wedge-shaped base, long acuminate tip. Every lateral vein ends at a tooth.
BEECH = ((0, 0), (.054, .23), (.15, .53), (.27, .79), (.43, .96), (.54, .95),
         (.66, .83), (.75, .66), (.83, .45), (.90, .26), (.96, .10), (1, 0))
BEECH_FIRST_VEIN = .047
BEECH_VEIN_SPACING = .068
BEECH_VEIN_SLOPE = .117

def beech_veins():
    result = []
    for index in range(12):
        foot = BEECH_FIRST_VEIN + index * BEECH_VEIN_SPACING
        sample = foot + .08
        for (a, lo), (b, hi) in zip(BEECH, BEECH[1:]):
            if a <= sample <= b:
                width = lo + (hi - lo) * (sample - a) / (b - a) + .035
                result.append((foot, foot + BEECH_VEIN_SLOPE * width, width))
                break
    return result

BEECH_VEINS = beech_veins()
HICKORY_WIDTH = .262
HICKORY_LATERAL_WIDTH = .234
HICKORY = ((0, 0), (.080, .21), (.192, .51), (.340, .787), (.490, .94), (.625, 1.0),
           (.752, .870), (.850, .568), (.930, .225), (1, 0))
HICKORY_LATERAL = ((0, 0), (.060, .24), (.151, .49), (.292, .773), (.444, .944),
                   (.569, .984), (.690, .854), (.811, .579), (.926, .214), (1, 0))
# Broad basal lobes and pointed upper corners enclose a wide, truncated notch.
TULIP = ((0, 0), (.038, .24), (.117, .48), (.25, .73), (.41, .92), (.517, 1.0),
         (.527, .90), (.493, .67), (.499, .572), (.533, .548), (.591, .585),
         (.707, .70), (.86, .772), (1.0, .758), (.944, .592), (.871, .386),
         (.812, .202), (.781, 0))
# Broad, shallow clefts with scattered teeth rather than a uniformly serrated margin.
SYCAMORE = ((0, 0), (.008, .30), (.047, .57), (.117, .76), (.180, .88),
            (.213, .81), (.284, .910), (.310, .86), (.403, 1), (.436, .864),
            (.476, .772), (.506, .723), (.544, .68), (.577, .629), (.621, .607),
            (.668, .655), (.702, .53), (.758, .49), (.795, .385), (.851, .34),
            (.877, .239), (.947, .131), (1, 0))
SYCAMORE_FIVE = ((0, 0), (.011, .29), (.047, .53), (.115, .731), (.155, .855),
                 (.184, .731), (.212, .665), (.252, .684), (.301, .799), (.327, .765),
                 (.427, 1), (.457, .859), (.507, .779), (.543, .715), (.587, .636),
                 (.620, .610), (.670, .666), (.705, .52), (.750, .47), (.798, .367),
                 (.842, .315), (.876, .23), (.945, .126), (1, 0))
COTTONWOOD = ((0, 0), (.045, .38), (.10, .74), (.16, .91), (.24, .95),
              (.36, .81), (.48, .66), (.61, .46), (.75, .26), (.86, .14), (1, 0))
# The stalk joins between an overlapping shoulder and a shallower, offset shoulder.
BASSWOOD_BASE = .117
BASSWOOD_WIDTH = .52
BASSWOOD = ((.117, 0), (.048, .19), (.012, .38), (.019, .58), (.079, .78),
            (.186, .930), (.307, .98), (.444, .928), (.565, .802), (.690, .604),
            (.795, .368), (.854, .178), (.925, .072), (1, 0))
BASSWOOD_RIGHT = ((.117, 0), (.093, .165), (.068, .341), (.084, .537), (.152, .722),
                  (.247, .823), (.362, .847), (.499, .796), (.620, .687), (.743, .512),
                  (.827, .289), (.877, .160), (.944, .057), (1, 0))
LEAF_OUTLINES = {
    "oak": OAK, "maple": MAPLE, "birch": BIRCH, "willow": WILLOW,
    "sugar_maple": SUGAR_MAPLE, "beech": BEECH, "hickory": HICKORY,
    "tulip": TULIP, "sycamore": SYCAMORE, "cottonwood": COTTONWOOD, "basswood": BASSWOOD,
}
LEAF_DIMENSIONS = {
    "oak": (31, 31 * OAK_WIDTH), "maple": (27, 27 * MAPLE_WIDTH), "birch": (20, 10.3), "willow": (30, 3.5),
    "sugar_maple": (29, 29 * SUGAR_MAPLE_WIDTH), "beech": (25, 9.8), "hickory": (33, 33 * HICKORY_WIDTH),
    "tulip": (29, 17.5), "sycamore": (30, 18.8), "cottonwood": (23, 14.1), "basswood": (26, 26 * BASSWOOD_WIDTH),
}
PETIOLES = {"oak": .105, "maple": .65, "sugar_maple": .49, "beech": .089, "tulip": .53, "sycamore": .47, "cottonwood": .51,
            "basswood": .37, "hickory": .051}
# The close tree shoots use the same outline proportions as the canopy atlas.
TREE_BLADES = {
    "oak": ("WhiteOak", .148),
    "birch": ("PaperBirch", .067),
    "willow": ("BlackWillow", .103),
    "maple": ("RedMaple", .097),
    "sugar_maple": ("SugarMaple", .121),
    "beech": ("AmericanBeech", .094),
    "hickory": ("ShagbarkHickory", .139),
    "tulip": ("TulipTree", .147),
    "sycamore": ("AmericanSycamore", .154),
    "cottonwood": ("EasternCottonwood", .108),
    "basswood": ("AmericanBasswood", .130),
}


def gray(value):
    value = int(max(0, min(255, value)))
    return (value, value, value, 255)


def pixels(points):
    return [(round(x * SUPERSAMPLE), round(y * SUPERSAMPLE)) for x, y in points]


def line(draw, points, shade, width):
    draw.line(pixels(points), fill=gray(shade), width=max(1, round(width * SUPERSAMPLE)), joint="curve")


def sawtooth_margin(points, half_width, spacing=.069):
    toothed = [points[0]]
    for segment, ((a, width_a), (b, width_b)) in enumerate(zip(points, points[1:])):
        along, across = b - a, (width_b - width_a) * half_width
        edge_length = hypot(along, across)
        if segment < 2 or edge_length < .066 or b == 1:
            toothed.append((b, width_b))
            continue
        teeth = max(1, round(edge_length / spacing))
        for tooth in range(teeth):
            peak = (tooth + .62 + .055 * sin(segment * 8.4 + tooth * 5.3)) / teeth
            end = (tooth + 1) / teeth
            depth = min(.024, .32 * edge_length / teeth) * (.85 + .14 * sin(segment * 3.2 + tooth * 7.6))
            toothed.extend((
                (a + along * peak - across / edge_length * depth,
                 width_a + (across * peak + along / edge_length * depth) / half_width),
                (a + along * end, width_a + across * end / half_width),
            ))
    return toothed


def oak_margin(anchors):
    # Keep the tips and sinuses while easing the corners between them.
    rounded = [anchors[0]]
    for before, joint, after in zip(anchors, anchors[1:], anchors[2:]):
        for t in (0, .50, 1):
            rounded.append(tuple(round(b + .28 * ((1 - t) ** 2 * (a - b) + t * t * (c - b)), 4)
                                 for a, b, c in zip(before, joint, after)))
    return rounded + [anchors[-1]]


def leaf_outline(species):
    if species == "oak":
        return oak_margin(OAK)
    if species == "beech":
        serrated = [(0, 0), (.044, .191)]
        for _, along, width in BEECH_VEINS:
            serrated.extend(((along - .021, width - .074), (along, width),
                             (along + .023, width - .083)))
        return serrated + [(.884, .287), (.932, .158), (.971, .066), (1, 0)]
    if species in ("birch", "cottonwood", "willow"):
        # The coarse cottonwood teeth stand out against its triangular blade.
        points = LEAF_OUTLINES[species]
        tooth, notch = {"birch": (.095, .035), "cottonwood": (.075, .040),
                        "willow": (.053, .023)}.get(species, (.063, .024))
        serrated = [points[0]]
        for (a, width_a), (b, width_b) in zip(points, points[1:]):
            span = b - a
            width = (width_a + width_b) / 2
            serrated.extend(((a + .46 * span, width + tooth),
                             (a + .71 * span, width - notch),
                             (b, width_b)))
        return serrated
    if species == "maple":
        return sawtooth_margin(MAPLE, MAPLE_WIDTH)
    if species == "basswood":
        return sawtooth_margin(BASSWOOD, BASSWOOD_WIDTH, .060)
    if species == "hickory":
        return sawtooth_margin(HICKORY, HICKORY_WIDTH, .057)
    return LEAF_OUTLINES[species]


OUTLINES = {species: leaf_outline(species) for species in LEAF_OUTLINES}
OAK_SHALLOW_OUTLINE = oak_margin(OAK_SHALLOW)
MAPLE_FIVE_OUTLINE = [(round(t, 4), round(w, 4)) for t, w in sawtooth_margin(MAPLE_FIVE, MAPLE_WIDTH)]
BASSWOOD_OTHER_OUTLINE = [(round(t, 4), round(w, 4))
                         for t, w in sawtooth_margin(BASSWOOD_RIGHT, BASSWOOD_WIDTH, .056)]
HICKORY_LATERAL_OUTLINE = [(round(t, 4), round(w, 4))
                          for t, w in sawtooth_margin(HICKORY_LATERAL, HICKORY_LATERAL_WIDTH, .052)]


def broad_leaf(draw, species, joint, angle, length, width, rng, variant=0):
    origin_x, origin_y = joint
    dx, dy = cos(angle), sin(angle)
    stem = length * PETIOLES.get(species, .15)
    sugar = species == "sugar_maple"
    basswood = species == "basswood"
    blade_base = SUGAR_MAPLE_BASE if sugar else BASSWOOD_BASE if basswood else 0.0
    if sugar and variant:
        width *= SUGAR_MAPLE_SHADE_WIDTH / SUGAR_MAPLE_WIDTH
    if species == "maple" and variant:
        width *= MAPLE_FIVE_WIDTH / MAPLE_WIDTH
    if species == "oak" and variant:
        width *= OAK_SHALLOW_WIDTH / OAK_WIDTH

    def at(t, side=0):
        along = stem + length * (t - blade_base)
        across = width * (side + .11 * sin(pi * (t - blade_base)))
        return origin_x + dx * along - dy * across, origin_y + dy * along + dx * across

    tone = rng.randint(146, 225)
    line(draw, [joint, at(blade_base)], tone - 36, .63)
    shading = rng.uniform(.83, 1.11)
    outline = OUTLINES[species]
    if variant and species == "oak":
        outline = OAK_SHALLOW_OUTLINE
    if variant and species == "maple":
        outline = MAPLE_FIVE_OUTLINE
    if variant and species == "sycamore":
        outline = SYCAMORE_FIVE
    if variant and species == "hickory":
        outline = HICKORY_LATERAL_OUTLINE
    for side in (-1, 1):
        margin = outline
        if side == 1:
            if sugar:
                margin = SUGAR_MAPLE_RIGHT
            if basswood:
                margin = BASSWOOD_OTHER_OUTLINE
        half = [at(t, w * side) for t, w in margin]
        base_tone = tone * (shading if side == 1 else .93)
        draw.polygon(pixels(half + [at(.52), at(blade_base)]), fill=gray(base_tone * .92))
        if sugar:
            line(draw, [at(blade_base), at(.52), at(.96)], base_tone + 24, .46)
            for strength, _, path in SUGAR_VEINS[int(side == 1)]:
                if strength >= .5:
                    line(draw, [at(t, w * side) for t, w in path], base_tone + 26 * strength, .38)
            continue
        if basswood:
            line(draw, [at(blade_base), at(.49), at(.96)], base_tone + 25, .48)
            for foot, along, width in ((blade_base, .17, .69), (blade_base, .38, .84),
                                       (.28, .56, .72), (.48, .75, .43), (.69, .87, .23)):
                line(draw, [at(foot), at((foot+along)/2, width * .47 * side),
                            at(along, width * side)], base_tone + 22, .35)
            continue
        if species == "oak":
            line(draw, [at(0), at(.54), at(.99)], base_tone + 24, .39)
            lobes = ((.19,.232,.56),(.32,.393,.77),(.46,.58,.93),(.64,.75,.82)) if variant else (
                     (.19,.281,.70),(.37,.513,.93),(.58,.748,.85))
            for base, along, reach in lobes:
                line(draw, [at(base), at((base+along)*.52,reach*.44*side), at(along,reach*side)],
                     base_tone + 22, .34)
            continue
        if species == "hickory":
            line(draw, [at(0), at(.49), at(.99)], base_tone + 24, .40)
            for foot, along, width in ((.12,.27,.67),(.26,.46,.90),(.43,.63,.94),(.61,.79,.73),(.75,.875,.48)):
                line(draw, [at(foot), at((foot+along)*.54,width*.51*side),at(along,width*side)],
                     base_tone + 18, .28)
            continue
        mid = at(.43, side * (.055 if species == "willow" else .13))
        for blade in range(len(half) - 1):
            t = (.5 + blade) / len(half)
            brightness = base_tone * (1.02 + .09 * sin(t * pi) + .050 * sin(t * 18) + rng.uniform(-.034, .034))
            draw.polygon(pixels([mid, half[blade], half[blade + 1]]), fill=gray(brightness))
        if species == "maple":
            lateral = (.586, .985) if variant else (.551, .990)
            for along, spread in ((.191, .58 if variant else .44), lateral):
                line(draw, [at(0), at(along * .46, side * spread * .50),
                            at(along, side * spread)], base_tone + 21, .42)
            continue
        if species == "beech":
            for foot, along, width in BEECH_VEINS:
                line(draw, [at(foot), at(foot + .028 * width, side * width * .25),
                            at(along, side * width)], base_tone - 27, .32)
            continue
        if species == "tulip":
            line(draw, [at(0), at(.234, side * .52), at(.511, side * .93)], base_tone + 23, .43)
            line(draw, [at(.37), at(.61, side * .43), at(.968, side * .725)], base_tone + 19, .37)
            line(draw, [at(.14, side * .32), at(.27, side * .51), at(.36, side * .79)], base_tone + 13, .24)
            continue
        if species == "sycamore":
            line(draw, [at(0), at(.16, side * .47), at(.417, side * .95)], base_tone + 22, .43)
            line(draw, [at(0), at(.056, side * .40), at(.165, side * .81)], base_tone + 14, .29)
            line(draw, [at(.37), at(.51, side * .29), at(.66, side * .547)], base_tone + 15, .31)
            line(draw, [at(.158, side * .46), at(.266, side * .62), at(.316, side * .81)], base_tone + 12, .27)
            continue
        if species == "cottonwood":
            line(draw, [at(0), at(.16, side * .48), at(.23, side * .78)], base_tone + 24, .42)
        veins = (.16, .26, .37, .48, .58, .68, .76) if species in ("beech", "birch") else (.21, .36, .50, .65)
        for t in veins:
            line(draw, [at(t), at(t + .063, side * .21), at(t + .12, side * .33)], base_tone + 19, .30)
    end = .781 if species == "tulip" else .93
    line(draw, [at(0), at(.43), at(end)], tone + 15, .49)


def hickory_leaf(draw, joint, angle, length, width, rng):
    dx, dy = cos(angle), sin(angle)

    def at(t):
        return joint[0] + dx * length * t, joint[1] + dy * length * t

    line(draw, [joint, at(.70)], 170, .76)
    for distance, size, reach in ((.255, .282, 1.21), (.525, .417, .74)):
        for side in (-1, 1):
            spread = reach + rng.uniform(-.09, .09)
            broad_leaf(draw, "hickory", at(distance), angle + side * spread,
                       length * size, width * size * (HICKORY_LATERAL_WIDTH / HICKORY_WIDTH), rng, 1)
    broad_leaf(draw, "hickory", at(.688), angle, length * .475, width * .475, rng)


def broad_spray(draw, species, rng, variant):
    leaf_size = LEAF_DIMENSIONS[species]
    forks = [(28, -1, 1.03, 62), (54, 1, .88, 74), (80, -1, .81, 80),
             (107, 1, .75, 78), (136, -1, .61, 72), (162, 1, .53, 55), (182, -1, .50, 44)]
    if variant:
        forks = [(38, 1, .77, 50), (55, -1, 1.13, 67), (94, -1, .66, 65),
                 (115, 1, 1.01, 57), (155, 1, .51, 51), (178, -1, .78, 41)]
    leaves = []
    opposite = species in ("maple", "sugar_maple")
    if opposite:
        stations = ((31, 62), (79, 71), (133, 55), (177, 40)) if not variant else (
            (38, 66), (94, 57), (148, 45), (185, 31))
        forks = [(x, side, rng.uniform(.66, 1.04), length * rng.uniform(.78, 1.13))
                 for x, length in stations for side in (-1, 1)]
    for i, (x, side, angle, length) in enumerate(forks):
        angle *= side
        y = 135 - x * .035
        tip = (x + cos(angle) * length, y + sin(angle) * length)
        elbow = (x * .53 + tip[0] * .47, y * .44 + tip[1] * .56 + 3 * side)
        line(draw, [(x, y), elbow, tip], 139 + i * 4, 2.3 - i * .20)
        nodes = 6 if species == "willow" else (3 if opposite else 4)
        for row in range(nodes):
            t = .19 + .72 * row / (nodes - 1)
            joint = (x + (tip[0] - x) * t, y + (tip[1] - y) * t + sin(pi * t) * 4 * side)
            directions = (-1, 1) if opposite else ((-1 if row % 2 else 1),)
            for direction in directions:
                turn = angle + direction * rng.uniform(.49, 1.13)
                scale = rng.uniform(.79, 1.17) * (1.08 - t * .29)
                leaves.append((joint, turn, leaf_size[0] * scale, leaf_size[1] * scale * rng.uniform(.82, 1.06)))
        leaves.append((tip, angle, leaf_size[0] * .72, leaf_size[1] * .68))
    line(draw, [(16, 136), (92, 132), (152, 130), (225, 117)], 151, 2.9)
    for x in (55, 99, 151, 190, 213):
        leaves.append(((x, 137 - x * .072), rng.uniform(-.8, .73), *leaf_size))
    for joint, angle, length, width in sorted(leaves, key=lambda leaf: leaf[0][0]):
        if species == "hickory":
            hickory_leaf(draw, joint, angle, length, width, rng)
        else:
            broad_leaf(draw, species, joint, angle, length, width, rng, variant)


def needle(draw, joint, angle, reach, width, curve, tone, blunt=False):
    dx, dy = cos(angle), sin(angle)

    def point(t, cross=0):
        offset = width * cross + curve * t * t
        return joint[0] + dx * reach * t - dy * offset, joint[1] + dy * reach * t + dx * offset

    end = .34 if blunt else 0
    edge = [point(0), point(.22, .74), point(.65, 1), point(.94, end),
            point(1), point(.93, -end), point(.65, -.73), point(.22, -.53)]
    draw.polygon(pixels(edge), fill=gray(tone))
    line(draw, [point(.10), point(.44, .16), point(.81, .14)], tone + 23, .34)


def cedar_scales(draw, start, angle, length, size, tone):
    dx, dy = cos(angle), sin(angle)
    end = (start[0] + dx * length, start[1] + dy * length)
    line(draw, [start, end], tone - 29, size * 1.42)
    ranks = max(3, round(length / (2.3 * size)))
    for row in range(ranks):
        stride = row / ranks
        width = size * (1.55 - .77 * stride ** 2)
        reach = min(length * (1.0 - stride), size * 5.2)
        x = start[0] + dx * stride * length
        y = start[1] + dy * stride * length

        def point(t, side):
            return x + dx * t * reach - dy * side * width, y + dy * t * reach + dx * side * width

        edge = [point(0, -.56), point(.47, -1.0), point(1, -.37), point(.77, 0),
                point(1, .37), point(.47, 1.0), point(0, .56)]
        draw.polygon(pixels(edge), fill=gray(tone - 13 + round(11 * stride)))
        face = [point(.09, 0), point(.35, -.47), point(.76, 0), point(.35, .47)]
        draw.polygon(pixels(face), fill=gray(tone + 6 + round(18 * stride)))


def cedar_spray(draw, rng, variant):
    angle = -.11 if variant == 0 else .13
    center = (17, 138 if variant == 0 else 104)
    main = 218
    cedar_scales(draw, center, angle, main, 1.48, 163)
    for pair in range(5):
        for side in (-1, 1):
            t = .10 + pair * .176 + side * .017
            joint = (center[0] + cos(angle) * t * main, center[1] + sin(angle) * t * main)
            bearing = angle + side * rng.uniform(.61, 1.01)
            length = (90 - pair * 10.7) * rng.uniform(.87, 1.11)
            cedar_scales(draw, joint, bearing, length, 1.24, rng.randint(159, 191))
            for branch in range(7 - pair):
                u = .23 + branch * .107
                start = (joint[0] + cos(bearing) * u * length, joint[1] + sin(bearing) * u * length)
                turn = -1 if branch % 2 else 1
                tilt = bearing + turn * rng.uniform(.35, .67)
                reach = (27.0 - 13.0 * u) * rng.uniform(.85, 1.10)
                cedar_scales(draw, start, tilt, reach, .86, rng.randint(172, 204))
                split = (start[0] + .47 * cos(tilt) * reach, start[1] + .47 * sin(tilt) * reach)
                cedar_scales(draw, split, tilt - turn * .56, reach * .62, .68, rng.randint(177, 215))


def hemlock_spray(draw, rng, variant):
    line(draw, [(14, 138), (82, 134), (150, 126), (230, 119)], 151, 2.6)
    for index in range(10 - variant):
        x = 33 + index * (18.1 + 2.0 * variant)
        y = 139 - x * .087
        side = -1 if index % 2 == 0 else 1
        angle = side * rng.uniform(.86, 1.29)
        length = (98 - 5.7 * index) * rng.uniform(.82, 1.10)
        dx, dy = cos(angle), sin(angle)

        def point(t):
            bend = side * (2.6 * sin(pi * t) + 4.0 * t * t)
            return x + dx * length * t - dy * bend, y + dy * length * t + dx * bend

        line(draw, [point(0), point(.48), point(.77), point(1)], 155, 1.65)
        rows = max(9, round(length / 4.8))
        for row in range(rows):
            t = .11 + .85 * row / (rows - 1)
            lateral = -1 if row % 2 == 0 else 1
            shorter = .72 if row % 6 == 3 else 1.0
            tilt = angle + lateral * rng.uniform(.90, 1.38) * shorter
            needle(draw, point(t), tilt, rng.uniform(9.1, 13.8) * (1.0 - .37*t*t) * shorter,
                   rng.uniform(.80, 1.19), rng.uniform(-.74, .74), rng.randint(149, 204) + 7 * variant, True)
        for lateral in (-1, 1):
            base = point(.42 + .14*lateral)
            twig_angle = angle + lateral * rng.uniform(.57, .85)
            twig_dx, twig_dy = cos(twig_angle), sin(twig_angle)
            twig_length = length * rng.uniform(.26, .38)
            line(draw, [base,(base[0]+twig_dx*twig_length,base[1]+twig_dy*twig_length)], 156, .96)
            for row in range(8):
                t = (row+.86)/9.0
                origin = (base[0]+twig_dx*twig_length*t,base[1]+twig_dy*twig_length*t)
                rank = -1 if row % 2 == 0 else 1
                needle(draw, origin, twig_angle+rank*rng.uniform(.99, 1.31),
                       rng.uniform(7.5, 10.6)*(1.0-.29*t), .81, rank*.43, rng.randint(154, 221), True)


def white_pine_spray(draw, rng, variant):
    line(draw, [(15, 146), (85, 140), (155, 123), (228, 113)], 155, 2.7)
    for index in range(9):
        x = 24 + 23 * index
        y = 151 - x * .16
        side = -1 if (index+variant) % 2 == 0 else 1
        angle = side * rng.uniform(.65, 1.05)
        length = (83 - 5.3 * index) * rng.uniform(.88, 1.10)
        dx, dy = cos(angle), sin(angle)

        def point(t):
            bend = side * (3.0 * t + 6.0 * t * t)
            return x + dx * length * t - dy * bend, y + dy * length * t + dx * bend

        line(draw, [point(0), point(.47), point(.79), point(1)], 157, 1.54)
        group_count = 7 if index < 6 else 5
        for group in range(group_count):
            step = (group+.66) / group_count
            t = .17 + .77 * step ** .74
            base = point(t)
            fan = angle + (-1 if group % 2 else 1) * rng.uniform(.19, .60)
            scale = rng.uniform(.86, 1.14) * (1.0 - .23 * t)
            for finger in range(5):
                sweep = (finger-2) * .185 + rng.uniform(-.055,.055)
                curl = side * rng.uniform(1.4,3.2) + sweep * 2.7
                needle(draw,base,fan+sweep,rng.uniform(29,39)*scale,rng.uniform(.38,.56),
                       curl,rng.randint(148,214))


def conifer_spray(draw, species, rng, variant):
    if species == "cedar":
        cedar_spray(draw, rng, variant)
        return
    if species == "hemlock":
        hemlock_spray(draw, rng, variant)
        return
    if species == "pine":
        white_pine_spray(draw, rng, variant)
        return
    line(draw, [(15, 136), (92, 133), (166, 118), (220, 113)], 147, 3.0)
    for index in range(11 - 2 * variant):
        x = 29 + index * (16.0 + 3.1 * variant)
        y = 139 - x * .107
        side = -1 if index % 2 == 0 else 1
        angle = side * rng.uniform(.63, 1.18)
        reach = (69 - index * 3.1 - 7 * variant) * rng.uniform(.83, 1.14)

        def at(t, offset=0):
            return x + cos(angle) * t * reach - sin(angle) * offset, y + sin(angle) * t * reach + cos(angle) * offset

        line(draw, [at(0), at(.56, side * 3), at(1)], 151, 2.0 - .08 * index)
        for row in range(11):
            t = .12 + row * .083
            joint = at(t, side * 3 * sin(t * pi))
            if species == "spruce":
                for lateral in (-1, 0, 1):
                    tilt = angle + lateral * rng.uniform(.77, 1.28)
                    needle(draw, joint, tilt, rng.uniform(9, 15) * (1 - .27 * t),
                           rng.uniform(.62, .9), 0.2 * lateral, rng.randint(143, 208))
            else:
                # Fir carries longer, broad, blunt needles. Upper needles
                # turn forward over the twig between the two swept ranks.
                for lateral in (-1, 1):
                    tilt = angle + lateral * rng.uniform(.53, 1.16)
                    needle(draw, joint, tilt, rng.uniform(12, 19) * (1 - .30 * t),
                           rng.uniform(.78, 1.26), lateral * -.70, rng.randint(144, 203), True)
                if row % 2 == 0:
                    needle(draw, joint, angle + side * .21, rng.uniform(10, 15),
                           1.04, side * .39, rng.randint(167, 221), True)


def sugar_maple_tissue():
    """Pack vein intensity, fall-color variation and fine surface grain into RGB."""
    size = 384
    raster_size = size * 2
    veins = Image.new("L", (raster_size, raster_size))
    draw = ImageDraw.Draw(veins)

    def stroke(path, strength, width):
        coords = [(round(x * (raster_size - 1)), round(y * (raster_size - 1))) for x, y in path]
        for i, (a, b) in enumerate(zip(coords, coords[1:])):
            progress = i / (len(coords) - 1)
            draw.line((a, b), fill=round(255 * strength * (1 - .36 * progress)),
                      width=max(1, round(raster_size * width * (1 - .52 * progress))))

    # Draw the fine veins first so the main ribs remain continuous at the forks.
    for side, veins_on_side in zip((-1, 1), SUGAR_VEINS):
        for strength, width, path in reversed(veins_on_side):
            stroke([(.5 + side * .49 * across, along) for along, across in path], strength, width)
    stroke([(.5, t) for t in (SUGAR_MAPLE_BASE, .23, .38, .56, .75, .90, .998)], .96, .008)
    rng = Random(50912)

    def noise(grid):
        image = Image.new("L", (grid, grid))
        image.putdata([rng.randrange(256) for _ in range(grid * grid)])
        return image.resize((size, size), Image.Resampling.BICUBIC)

    fall = Image.blend(noise(11), noise(33), .35)
    skin = Image.blend(noise(62), noise(173), .46)
    return Image.merge("RGB", (veins.resize((size, size), Image.Resampling.LANCZOS), fall, skin))


def main():
    atlas = Image.new("RGBA", (COLUMNS * TILE, ROWS * TILE))
    for index, species in enumerate(SPECIES):
        for variant in range(VARIANTS):
            plate = Image.new("RGBA", (PLATE * SUPERSAMPLE,) * 2)
            draw = ImageDraw.Draw(plate)
            rng = Random(7813 + 79 * index + 7351 * variant)
            if species in LEAF_OUTLINES:
                broad_spray(draw, species, rng, variant)
            else:
                conifer_spray(draw, species, rng, variant)
            # Keep the outer texels empty so neighboring alpha masks stay separate.
            margin = TILE // 32
            tile = plate.resize((TILE - 2 * margin,) * 2, Image.Resampling.LANCZOS)
            slot = index * VARIANTS + variant
            atlas.paste(tile, (TILE * (slot % COLUMNS) + margin, TILE * (slot // COLUMNS) + margin))
    root = Path(__file__).resolve().parents[1]
    atlas.save(root / "game/assets/woodland/branch_sprays.png", optimize=True)
    sugar_maple_tissue().save(root / "game/assets/woodland/sugar_maple_tissue.png", optimize=True)
    profiles = {
        species: {
            "length": length,
            "half_width": round(LEAF_DIMENSIONS[name][1] / LEAF_DIMENSIONS[name][0], 4),
            "petiole": PETIOLES.get(name, .15),
            "outline": [[round(along, 4), round(width, 4)] for along, width in OUTLINES[name]],
        }
        for name, (species, length) in TREE_BLADES.items()
    }
    profiles["SugarMaple"]["opposite_outline"] = SUGAR_MAPLE_RIGHT
    profiles["SugarMaple"]["blade_base"] = SUGAR_MAPLE_BASE
    profiles["SugarMaple"]["shade_half_width"] = SUGAR_MAPLE_SHADE_WIDTH
    profiles["RedMaple"]["alternate_outline"] = MAPLE_FIVE_OUTLINE
    profiles["RedMaple"]["alternate_half_width"] = MAPLE_FIVE_WIDTH
    profiles["AmericanSycamore"]["alternate_outline"] = SYCAMORE_FIVE
    profiles["AmericanSycamore"]["alternate_half_width"] = .676
    profiles["AmericanBasswood"]["blade_base"] = BASSWOOD_BASE
    profiles["AmericanBasswood"]["opposite_outline"] = BASSWOOD_OTHER_OUTLINE
    profiles["WhiteOak"]["alternate_outline"] = OAK_SHALLOW_OUTLINE
    profiles["WhiteOak"]["alternate_half_width"] = OAK_SHALLOW_WIDTH
    profiles["ShagbarkHickory"]["alternate_outline"] = HICKORY_LATERAL_OUTLINE
    profiles["ShagbarkHickory"]["alternate_half_width"] = HICKORY_LATERAL_WIDTH
    # Keep each complete outline on a line so changes to the profiles are easy to compare.
    entries = [f"  {json.dumps(species)}: {json.dumps(profile)}" for species, profile in profiles.items()]
    (root / "game/data/woodland_tree_blades.json").write_text(
        "{\n" + ",\n".join(entries) + "\n}\n", encoding="utf-8", newline="\n"
    )


if __name__ == "__main__":
    main()
