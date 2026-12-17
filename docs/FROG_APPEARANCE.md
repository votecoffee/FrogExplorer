# Frog appearance references

The surface pass established colors and materials for four playable frogs.
The [anatomy pass](FROG_ANATOMY.md) describes their subsequent mesh and rig
updates.
Reference photographs and footage were used to observe living animals.

| Playable frog | Features carried into the model | Visual references |
| --- | --- | --- |
| White’s tree frog | Sage crown, blue-green flanks, warm iris and eardrum, pale pads and a soft sheen | User-supplied perched adult photo, [Australian Museum species profile](https://australian.museum/learn/animals/frogs/green-tree-frog/), [GreenScreen Animals reference footage](https://greenscreenanimals.com/footage/clip/2569/f/green-screen-video-of-white%E2%80%99s-tree-frog-crawling-forward) |
| Red-eyed tree frog | Leaf-green dorsum, a blue-violet flank with unequal cream-yellow bars, and moist orange pads | [Smithsonian’s National Zoo photographs](https://nationalzoo.si.edu/animals/news/new-zoo-red-eyed-tree-frogs), [Wildlife Conservation Society photographs](https://blog.wcs.org/photo/2020/11/30/living-color-red-eyed-tree-frog-amphbian/), [GreenScreen Animals reference footage](https://greenscreenanimals.com/footage/clip/2492/f/green-screen-video-of-red-eyed-tree-frog-turning-left-then-hopping-and-exiting) |
| American bullfrog | Warmer green muzzle, olive back, brown bars on the folded hind legs and a defined tympanum | [Missouri Department of Conservation photos and footage](https://mdc.mo.gov/discover-nature/field-guide/north-american-bullfrog) |
| American toad | Dark pigment around dorsal warts, spotted breast and sides, and a more matte finish | [USFWS portrait by Grayson Smith](https://www.fws.gov/media/eastern-american-toad), [Illinois Natural History Survey head and gland photographs](https://herpetology.inhs.illinois.edu/resources/species-lists/ilspecies/american-toad/), [Missouri Department of Conservation photos and footage](https://mdc.mo.gov/discover-nature/field-guide/american-toad) |

The field guide includes the public-domain USFWS American toad portrait.
The frog texture maps were painted procedurally. The runtime inventory retains
each model’s existing source and license.

## Rebuild the surface maps

Use Python with NumPy, SciPy, Pillow, and ModernGL on a machine with an
OpenGL 3.3 context. Export the four base GLBs from commit
`d13959a45671a4fadc8edd89a3262914cc667bd8` into an input directory. The
authoring command writes a separate candidate directory and accepts an
optional list of model stems such as `red_eye_original`.

```text
python scripts/frogs/refine_frog_surfaces.py BASE_GLB_DIR CANDIDATE_GLB_DIR
```

The Red-eyed tree frog can also be built from its Blender source before
running the surface pass. Follow the [red-eyed model build guide](ASSETS.md#rebuild-the-original-red-eyed-tree-frog).
