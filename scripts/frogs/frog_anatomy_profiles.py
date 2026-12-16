"""Reference-pose landmark and soft-tissue corrections in GLB metres."""

import numpy as np

# x is lateral, y is up, z is toward the snout. Paired x offsets are outward
# positive. Zero wrist/toe heights keep the feet on their original rest plane.
LANDMARKS = {
    "whites": {
        "spine": (
            (0, 3, 5),
            (0, 4, 4),
            (0, 4, 2),
            (0, 2, 0),
            (0, 0, -1),
            (0, 0, -1),
            (0, 0, -2),
        ),
        "fore": ((1, 1, 0), (-6, 2, 4), (-1, 0, -2)),
        "hind": ((2, 2, 3), (-2, 2, 4), (1, 0, 3)),
        "eye": (0.0, 0.0, 0.0),
    },
    "red_eye_original": {
        "spine": ((0, 2, 5), (0, 2, 3), (0, 1, 1), (0, 1, -1)),
        "fore": ((0, 1, 0), (-3.5, 2.2, 2.5), (0, 0, -1)),
        "hind": ((-0.8, 1.8, 3), (1.6, 2.1, 1.5), (-1, 0, 1.5)),
        "eye": (0.6, -0.65, 0.75),
    },
    "bullfrog": {
        "spine": (
            (0, 0, 1),
            (0, -2, 1),
            (0, -2, 0),
            (0, -2, 0),
            (0, -2, 0),
            (0, -2, -0.8),
            (0, -2, -0.8),
        ),
        "fore": ((1, -1, 0), (-3.0, -1, 0), (-1.5, 0, -2)),
        "hind": ((2, 1.5, 0), (1.5, 1.5, 1.2), (0, 0, 0.3)),
        "eye": (2.5, -0.4, 0.25),
    },
    "american_toad": {
        "spine": (
            (0, -3, 5),
            (0, -5, 4),
            (0, -6, 2),
            (0, -8, 0),
            (0, -8, -2),
            (0, -8, -2),
            (0, -8, -2),
        ),
        "fore": ((1, -8, -3), (-5, -4, 1.5), (-2.5, 0, -4)),
        "hind": ((1.5, -3, 4), (1, -3.5, 6), (-1, 0, 4)),
        "eye": (2, -0.45, -0.5),
    },
}


# Start with broad head, flank and rump volumes, then shape the orbit, jaw,
# and species-specific folds. Entries are center, width, displacement and
# lateral symmetry, in millimetres. Negative forward values shorten a muzzle.
SOFT_TISSUE = {
    "whites": [
        ((20, 43, -16), (23, 15, 41), (4.2, 2.4, 0), True),
        ((14, 39, 42), (18, 18, 20), (3.5, -0.3, -1.1), True),
        ((0, 43, 61), (22, 14, 10), (0, -1.7, -3.0), False),
        ((19, 55, 41), (12, 6, 14), (0, -2.3, 0), True),
        ((25, 44, 26), (9, 4, 16), (1.8, 1.6, 0), True),
        ((13, 32, 43), (21, 8, 22), (1.4, -2.2, 0), True),
    ],
    "red_eye_original": [
        ((21, 50, -41), (17, 16, 20), (-3.8, -0.6, 3.4), True),
        ((18, 48, -17), (19, 17, 23), (1.0, 1.7, -0.4), True),
        ((22, 48, 27), (13, 13, 19), (2.1, 0.9, 0.5), True),
        ((31, 52, 48), (10, 10, 14), (1.1, -0.3, 0), True),
        ((11, 43, 71), (19, 8, 13), (-1.2, -0.35, 1.9), True),
        ((0, 34, 36), (24, 10, 21), (0, -1.4, 0), False),
    ],
    "bullfrog": [
        ((20, 47, 40), (15, 13, 28), (4.2, -0.2, 0), True),
        ((12, 42, 64), (12, 10, 13), (2.8, -0.7, -2.0), True),
        ((26, 43, 25), (7, 8, 10), (1.75, 0.45, 0.1), True),
        ((18, 34, 38), (19, 9, 25), (1.5, -2.1, 0), True),
        ((23, 49, -29), (22, 17, 26), (2.9, 1.1, 0), True),
    ],
    "american_toad": [
        ((20, 69, 30), (15, 13, 29), (4.0, 0.2, -1.7), True),
        ((0, 67, 58), (22, 12, 14), (0, -0.8, -3.1), False),
        ((22, 74, 16), (7, 12, 13), (3.8, 4.4, -0.4), True),
        ((26, 71, 6), (7, 10, 13), (2.45, 3.6, 0), True),
        ((10, 77, 34), (5, 8, 13), (0.6, 2.5, 0), True),
        ((17, 75, 26), (4, 9, 6), (-0.2, -1.55, 0), True),
        ((19, 53, -22), (23, 21, 34), (3.3, 0.2, 2.0), True),
    ],
}

# The terms scale the radial envelope about the existing skeletal segments.
# Distal taper and individual digital animation are carried by the old mesh.
LIMB_VOLUME = {
    "whites": (0.29, 0.22, 0.17, 0.13),
    "red_eye_original": (0.09, 0.11, 0.11, 0.08),
    "bullfrog": (0.10, 0.09, 0.31, 0.23),
    "american_toad": (0.12, -0.02, 0.11, 0.12),
}


def tissue_offset(points, species):
    result = np.zeros_like(points)
    for center, width, shift, paired in SOFT_TISSUE[species]:
        c, r, d = [np.asarray(value) * 0.001 for value in (center, width, shift)]
        for sign in (1, -1) if paired else (1,):
            mirror = np.array((sign, 1, 1))
            distance = (points - c * mirror) / r
            result += np.exp(-np.sum(distance**2, axis=1))[:, None] * (d * mirror)
    if species == "bullfrog":
        # Round the tapered tip in plan view without inflating the cheek.
        x, y, z = points.T
        nose = np.clip((z - 0.042) / 0.023, 0, 1)
        nose = nose * nose * (3 - 2 * nose)
        nose *= np.exp(-(((y - 0.040) / 0.020) ** 2))
        result[:, 0] += x * (0.20 * nose)
        result[:, 2] -= 0.0032 * nose * np.exp(-((x / 0.012) ** 2))
    return result


def white_face_attachment(points):
    """Blend the divided jaw, orbit and facial shell through one head field."""
    front = np.clip((points[:, 2] - 0.023) / 0.008, 0, 1)
    above_wrists = np.clip((points[:, 1] - 0.019) / 0.010, 0, 1)
    return front**2 * (3 - 2 * front) * above_wrists**2 * (3 - 2 * above_wrists)


def limb_offset(points, centers, names, weights, species):
    result = np.zeros_like(points)
    ankle = "DEF-tarsus" if species == "red_eye_original" else "DEF-foot"
    segments = (
        ("DEF-upper_arm", "DEF-forearm"),
        ("DEF-forearm", "DEF-hand"),
        ("DEF-thigh", "DEF-shin"),
        ("DEF-shin", ankle),
    )
    for side in ("L", "R"):
        for (start, end), amount in zip(segments, LIMB_VOLUME[species], strict=True):
            name = f"{start}.{side}"
            a = centers[name]
            axis = centers[f"{end}.{side}"] - a
            fraction = np.clip((points - a) @ axis / (axis @ axis), 0, 1)
            radial = points - (a + fraction[:, None] * axis)
            blend = np.sum(weights * np.isin(names, (name, name + ".001")), axis=1)
            envelope = np.sin(np.pi * fraction) ** 1.1
            result += radial * (amount * blend * envelope)[:, None]
    return result
