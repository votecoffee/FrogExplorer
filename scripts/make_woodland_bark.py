"""Build Woodland bark surfaces from the credited Field Guide photographs.

Run with Pillow and NumPy installed. RGB holds the de-lit bark color and alpha
holds an approximate relief map for the bark shader. The source photos and
the resulting textures retain the terms listed in ASSET_CREDITS.md.
"""

from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter, ImageOps

SIZE = 384
# Filename, normalized trunk-only crop (left, top, right, bottom), median color.
PHOTOS = {
    "white-oak": ("white-oak-bark-closeup", (.21, .10, .75, .71), (127, 121, 110)),
    "eastern-white-pine": ("eastern-white-pine-bark", (.08, .07, .90, .88), (113, 103, 91)),
    "paper-birch": ("paper-birch-bark-closeup", (.11, .20, .62, .55), (181, 175, 158)),
    "black-willow": ("black-willow-bark", (.28, .07, .82, .89), (101, 92, 79)),
    "red-maple": ("red-maple-bark-closeup", (.08, .08, .93, .90), (111, 107, 100)),
    "eastern-hemlock": ("eastern-hemlock-bark", (.20, .06, .90, .89), (105, 89, 76)),
    "northern-white-cedar": ("northern-white-cedar-bark-closeup", (.15, .08, .91, .90), (126, 111, 88)),
    "sugar-maple": ("sugar-maple-bark", (.34, .12, .70, .62), (118, 108, 98)),
    "american-beech": ("american-beech-bark-closeup", (.67, .26, .96, .66), (145, 151, 150)),
    "shagbark-hickory": ("shagbark-hickory-bark", (.40, .26, .69, .84), (127, 117, 100)),
    "tulip-tree": ("tulip-tree-bark", (.17, .43, .72, .96), (124, 119, 107)),
    "american-sycamore": ("american-sycamore-bark", (.07, .10, .90, .87), (151, 142, 121)),
    "balsam-fir": ("balsam-fir-bark", (.292, .28, .577, .68), (138, 137, 119)),
    "eastern-cottonwood": ("eastern-cottonwood-bark", (.52, .20, .78, .66), (108, 102, 94)),
    "red-spruce": ("red-spruce-bark", (.08, .05, .92, .49), (119, 104, 93)),
    "black-spruce": ("black-spruce-bark", (.18, .44, .83, .94), (111, 102, 92)),
    "american-basswood": ("american-basswood-bark", (.11, .16, .83, .86), (119, 112, 101)),
}


def tile_edges(values):
    """Feather each pair of borders into a continuous section of the same crop."""
    distance = np.minimum(np.arange(SIZE) + .5, SIZE - np.arange(SIZE) - .5)
    border = np.clip(1.0 - distance / (SIZE * .18), 0.0, 1.0)
    border = border * border * (3.0 - 2.0 * border)
    across = border[None, :, None]
    down = border[:, None, None]
    values = values * (1 - across) + np.roll(values, SIZE // 2, axis=1) * across
    return values * (1 - down) + np.roll(values, SIZE // 2, axis=0) * down


def bark_texture(path, crop, target):
    with Image.open(path) as source:
        source = ImageOps.exif_transpose(source).convert("RGB")
        width, height = source.size
        crop = tuple(round(edge * scale) for edge, scale in zip(crop, (width, height) * 2))
        photo = source.crop(crop).resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    pixels = np.asarray(photo, dtype=np.float32)
    light = photo.convert("L")
    exposure = np.asarray(light.filter(ImageFilter.GaussianBlur(SIZE * .095)), dtype=np.float32)
    median = float(np.median(exposure))
    # Remove the large lighting gradient across a curved trunk. Fine, dark
    # cracks and the color difference between real plates remain in the image.
    correction = (median - exposure) * .88
    local = pixels + correction[:, :, None]
    channels = local - np.median(local, axis=(0, 1))
    gray = channels @ np.array((.25, .57, .18), dtype=np.float32)
    color = np.array(target) + .90 * gray[:, :, None] + .70 * (channels - gray[:, :, None])
    relaxed = np.asarray(light.filter(ImageFilter.GaussianBlur(1.25)), dtype=np.float32)
    relief = 126 + 1.36 * (relaxed - exposure)
    surface = np.dstack((np.clip(color, 24, 232), np.clip(relief, 36, 218)))
    return Image.fromarray(np.uint8(np.round(tile_edges(surface))))


def main():
    woodland = Path(__file__).resolve().parents[1] / "game/assets/woodland"
    output = woodland / "tree_bark"
    output.mkdir(exist_ok=True)
    for species, (photo, crop, target) in PHOTOS.items():
        bark_texture(woodland / "field_guide" / f"{photo}.jpg", crop, target).save(
            output / f"{species}.png", optimize=True
        )


if __name__ == "__main__":
    main()
