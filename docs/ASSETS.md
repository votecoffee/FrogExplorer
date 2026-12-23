# Runtime assets and optional source files

The public game includes six animated frog GLBs, five Woodland mammal and reptile GLBs and all 16 runtime world tile packs, alongside starter frogs, vehicles, synthesized audio and the pond. `config/runtime_assets.lock.json` identifies the published files and their source notices. The installer verifies this inventory before importing Godot resources. Run `python scripts/runtime_assets.py` to check it manually.

The red-eyed species uses the original MIT `red_eye_original.glb`. The earlier
third-party `red_eye.glb` and its derived shape passes remain local authoring
archives under their original terms. Original world GLBs, texture authoring
files and previous tile builds remain local development inputs.

## Import the existing reference set

```powershell
.\scripts\install_windows.ps1 -AssetSource "D:\path\to\existing\FrogExplorer" -Test
# Or, after installing Godot:
python scripts\manage_assets.py "D:\path\to\existing\FrogExplorer"
```

Linux uses `bash scripts/install_linux.sh --asset-source /path/to/project --test`. After importing manually, rerun the installer to import Godot resources. Source paths may identify a project, its `game` folder or its `game/assets` folder.

`config/assets.lock.json` identifies the previously prepared reference files by path, size and SHA-256. Every source file is checked before copying starts. Differing existing destination files cause a refusal rather than being overwritten. Original files stay intact. The importer records its source only in ignored `.local/assets.json`.

The reference lock does not grant redistribution rights. The separate runtime inventory and narrow ignore exceptions define the reviewed files committed to Git. Do not add original full scenes, raw downloads, intermediate glTF buffers or the restricted red-eyed model. Both inventories preserve their own purpose: the original reference set supports local authoring; the runtime inventory supports public installation.

## Rebuild the bundled deer and rabbit

The game includes the fitted doe, buck and eastern cottontail. See the
[model credits and modifications](../ASSET_CREDITS.md) for the original
downloads and licenses. To reproduce the meshes, keep the original
`white-tailed-doe.glb`, `white-tailed-deer-buck.glb` and `rabbit.zip`
in a folder outside the checkout. The ZIP contains `source/rabbit.zip`
with Dakota.Hinkle's skinned model. Leave the archive intact.

```powershell
python scripts/animals/build_woodland_grazers.py "$env:USERPROFILE/Downloads/Models"
python scripts/runtime_assets.py
& $env:GODOT_BIN --headless --path game --import
& $env:GODOT_BIN --headless --path game --script res://scripts/woodland_rodent_smoke.gd -- --test-session --no-ros
```

The builder checks each source hash. It keeps the coat textures embedded,
adds 24 joints to each deer, and retains the rabbit's 29 joint influences
and separate eye surface. The smoke test loads all seven residents and
checks the feeding distances on their routes, hoof contact and alert poses.

## Rebuild the bundled squirrel and chipmunk

The Woodland Pond NPCs use fitted copies of Mint’s
[gray squirrel](https://mint.gg/free-3d-models/gray-squirrel) and
[eastern chipmunk](https://mint.gg/free-3d-models/eastern-chipmunk)
under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).
Players get both animals with the game. To rebuild the skin weights or acorn
seams, put the original `gray-squirrel.glb` and `eastern-chipmunk.glb` in
Downloads and run the following commands from the repository root.

```powershell
python scripts/animals/build_woodland_rodents.py "$env:USERPROFILE/Downloads"
python scripts/prepare_runtime_assets.py
& $env:GODOT_BIN --headless --editor --path game --import
& $env:GODOT_BIN --headless --path game --script res://scripts/woodland_rodent_smoke.gd -- --test-session --no-ros
```

The builder checks both source hashes before using the indexed seams. Godot
shares each imported mesh and animates a separate skeleton per animal.
Keep the original downloads and Godot’s extracted textures out of Git.

## Rebuild the bundled turtle and opossum

Woodland Pond and the character picker share the textured models from Mint.
The [painted turtle](https://mint.gg/free-3d-models/painted-turtle) and
[Virginia opossum](https://mint.gg/free-3d-models/virginia-opossum) are
[CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Both fitted
GLBs ship in `game/assets/woodland`. Players need no extra downloads.

To rebuild from the original downloads, run these commands at the repository root.

```powershell
python scripts/animals/build_painted_turtle.py "$env:USERPROFILE/Downloads/painted-turtle.glb" game/assets/woodland/painted_turtle.glb
python scripts/animals/build_virginia_opossum.py "$env:USERPROFILE/Downloads/virginia-opossum.glb" game/assets/woodland/virginia_opossum.glb
```

Both builders verify the source SHA-256 before fitting the mesh to its
skeleton. Keep the originals outside the project. Reimport the Godot project
and run the character smoke test to check both skins. Godot extracts textures
locally. A procedural model remains available if an import fails.

## Rebuild world packs from sources

Blender and Python GIS/image dependencies are development tools, not runtime game dependencies:

```powershell
python -m venv tools/world_data_env
.\tools\world_data_env\Scripts\python.exe -m pip install -r scripts/worlds/requirements.txt
.\tools\world_data_env\Scripts\python.exe scripts/worlds/prepare_world_cities.py --blender "C:\path\to\blender.exe"
# Optional: --city tokyo_imperial_palace for one pack. The validator below checks all six.
```

The six international-city recipes in `config/worlds/` record approximate scale, reviewed arrival area, triangle budget, source credits and exclusions. Originals, packed Blender files and receipts are cached under ignored `data/world_sources/`. Downloads verify archive size/MD5 and retain SHA-256 identities. Optional country packs originate from their linked public Zenodo/Sketchfab archives; source licenses vary.

Other exporters are `prepare_landmarks.py`, `prepare_us_cities.py` and `prepare_helsinki.py`. Their generated GLBs go under ignored `game/assets/worlds/`. Review generated `catalog_entry.json` against the matching `game/data/travel_places.json` entry; bounds/spawns must match the actual export. Then run Godot import and the relevant physics harness. Rebuilding a source does not automatically qualify Linux/Pi or rendered performance.

```powershell
.\tools\world_data_env\Scripts\python.exe scripts/worlds/validate_world_cities.py
# Engine path shown as an example; GODOT_BIN can point to another installation.
& .\tools\godot\Godot_v4.7.2-stable_win64.exe --headless --editor --path game --import
& .\tools\godot\Godot_v4.7.2-stable_win64.exe --headless --path game --script res://scripts/world_city_smoke.gd -- --test-session --no-ros
```

World scenes have finite edges, missing geometry and varying close-up detail. Models without a verified geographic transform explicitly use `LOCAL_MODEL` and approximate scale. A photograph of a tree, river, bridge or doorway does not supply corresponding gameplay semantics.

All 16 exports can be split into streaming packs without modifying their original GLBs. See [tile building and validation](TILING.md). The original reference lock and asset importer continue to describe the original assets. `python scripts/prepare_runtime_assets.py` inventories completed tiles and updates the Git ignore exceptions after a reviewed rebuild; it does not stage files or delete prior local packs.

## Rebuild original small assets

`python scripts/make_audio.py` regenerates croak/woodland synthesis. The separate authored American-toad trill is included as a small audio asset. Run `scripts/rides/build_props.py` in Blender to rebuild the balloon, convertible and parachute. `game/scripts/starter_frog.gd` creates its own primitive geometry and simple animation keys at runtime; Blender is not required for starter play.

The [credited woodland recordings](../ASSET_CREDITS.md#woodland-pond-recordings)
are shipped as native audio resources. To regenerate the excerpts, download
the original files to a work folder as `bird.wav`, `frog.wav`, and `cricket.ogg`,
then run `python scripts/make_audio.py --pond-recordings <folder> --ffmpeg <ffmpeg>`.

The [woodland ground textures](../ASSET_CREDITS.md#woodland-pond-ground-textures)
use the 1K JPG color maps, downsampled to 512 × 512 and saved as JPGs with quality 92.
Godot imports them with the other game resources. The terrain generates its
own blend map when the pond loads.

Woodland Pond uses the [credited bark](../ASSET_CREDITS.md#woodland-pond-bark)
from the 1K JPG diffuse and 1K PNG OpenGL normal maps, downsampled to
512 × 512. The normal map is renormalized and stored as a PNG. The material
generates the exposed end grain directly on the fallen log.

The earlier third-party frog retargeting/sculpting source archives are outside this code repository. Import their prepared GLBs to retain the established skins, rigs and 28-clip libraries. The starter path runs only when a species GLB is absent, or when the explicit development flag `--starter-models` is supplied.

## Rebuild the original red-eyed tree frog

The original model has a continuous lofted head/trunk, slender articulated
limbs, four fingers per hand, five toes per foot, eighteen adhesive discs,
scalloped partial webbing, a jaw, oral surfaces, tongue, gular sac and moving
eyelids. The builder authors its own painted color/normal/roughness maps,
red iris with a vertical pupil, 61-joint rig, skin weights and 28 action clips.
Blender 5.0.1 was used for this build. Blender and NumPy are authoring tools;
they are not required to play the published asset.

```powershell
& "C:\path\to\blender.exe" --background --threads 1 --python-exit-code 1 --python scripts/frogs/build_original_red_eye.py -- --output .local/red_eye_original/candidate
python scripts/frogs/validate_original_red_eye.py .local/red_eye_original/candidate/red_eye_original.glb
& "C:\path\to\blender.exe" --background --python-exit-code 1 --python scripts/frogs/check_original_gait.py -- --input .local/red_eye_original/candidate/Original_Red_Eyed_Tree_Frog.blend --report state/original_gait.json
& "C:\path\to\blender.exe" --background --python-exit-code 1 --python scripts/frogs/check_original_attachments.py -- --input .local/red_eye_original/candidate/Original_Red_Eyed_Tree_Frog.blend --report state/original_attachments.json
& "C:\path\to\blender.exe" --background --python-exit-code 1 --python scripts/frogs/check_original_locomotion.py -- --input .local/red_eye_original/candidate/Original_Red_Eyed_Tree_Frog.blend --report state/original_locomotion.json
& "C:\path\to\blender.exe" --background --python-exit-code 1 --python scripts/frogs/check_original_transitions.py -- --input .local/red_eye_original/candidate/Original_Red_Eyed_Tree_Frog.blend --report state/original_transitions.json
& "C:\path\to\blender.exe" --background --python-exit-code 1 --python scripts/frogs/check_original_face.py -- --input .local/red_eye_original/candidate/Original_Red_Eyed_Tree_Frog.blend --report state/original_face.json
& "C:\path\to\blender.exe" --background --python scripts/frogs/preview_original_red_eye.py -- --input .local/red_eye_original/candidate/Original_Red_Eyed_Tree_Frog.blend --output outputs/red_eye_review.png
```

The builder starts with an empty Blender scene and opens no source asset.
Apply the [photo-referenced surface maps](FROG_APPEARANCE.md#rebuild-the-surface-maps)
and the [anatomy pass](FROG_ANATOMY.md#rebuild-the-anatomy-candidates)
to the candidate GLB to match the published model.
Use Blender 5.0.1 and one thread when checking byte-for-byte GLB output.
A threaded export can round a surface tangent differently.
It writes a packed editable Blender file, self-contained GLB and a receipt
with source-script and output hashes. Review clay, skin and animated poses
before copying a candidate to `game/assets/frogs/red_eye_original.glb`; then
update the public inventory with `python scripts/prepare_runtime_assets.py`
and rerun the installer with `-Test`. Earlier models stay untouched.
The historical reference lock continues to describe its own older file set.

The current authored revision is **original-red-eye-v49**. During a short hop,
the foredigits curl slightly in flight and open as the front pads reach.
The hind feet stay raised while the front pads lower, then fold under the
body as it returns to the resting crouch.

In v48, during the big jump,
the front pads reach forward before the hind feet tuck underneath. The first
and last poses match the resting crouch so the game can blend into and out of
the jump.

In v47 the skin
support at each hind ankle slides slightly as the joint straightens,
smoothing the calf-to-foot contour through the swim and jump clips.

In v46 a shallower
hind-knee crease and a tighter skin-weight transition smooth the
thigh-to-calf contour when the leg extends.

In v45 the rump
tapers to a lower, narrower end and extends 4.9 mm less behind the
hips at the authored scale.

In v44 the
haunch rounds into the top of the hind thigh. The flank near the hip
follows part of the thigh rotation as the leg folds and extends.

In v43 a shallow
contour in the outer chest and a tapered upper-arm edge soften the
shoulder join. Skin near the join partly follows the upper arm during
each reach.

In v42 support
joints rotate by half the elbow and wrist bend angles to
reduce pinching in the exported forelimbs. In the face-wipe clip,
the thinnest sampled elbow section retains about 87 percent of its
resting thickness.

In v41 the front
hands have shorter inner digits, flatter pads, and shallow webbing
anchored to the fingers. The fingers curl and gather as the hands
lift in the walk and climb cycles, then spread for the next plant.

In v40 the
hind feet have an uneven toe fan, a tapered heel, and flatter adhesive
pads. The webbing follows the toes as they spread for the swim power
stroke and draw together during recovery.

In v39 four
additional skin joints follow the knee and ankle bends through the
exported animations. During the swim kick and big jump, the thinnest
sampled ankle section retains about 85 percent of its resting diameter.

In v38 the trunk
rounds over the hips, ending 9.5 mm farther forward at the authored scale.
At mid-thigh, the modeled cross-section is about 15 percent narrower and
25 percent shallower. Forearms and calves have fuller muscle bellies
near the elbow and knee and taper into narrower wrists and ankles.

In v37 fuller corneal
shoulders surround a slightly flatter center. Radial iris pigment warms
toward a tapered pupil and deepens toward the edge. The cornea carries a
softer highlight, and both eyelids fit the new profile through the blink.

In v36 the tongue
narrows through the shaft and widens into a rounded contact pad. A baked
color gradient and fine stipple define the pad, with softer highlights.
The pad profile takes cues from the soft tissue in
[high-speed horned-frog feeding footage](https://pmc.ncbi.nlm.nih.gov/articles/PMC4593688/).

In v35 a shallow ridge followed the inside of the lower lip. Warm
pigment defines the ridge and fades toward the back of the mouth, with
less gloss on the oral floor.

In v34 the lower jaw rolled inward beneath the lip and gained a shallower
chin. Olive pigment along the closing edge fades into the pale underside.

In v33 a raised nasal bridge rounded the snout above the upper lip.
The slanted nostrils and their rims are sculpted into the head, with
pigment aligned to each recess.

In v32 a broader crown and lower brow peaks softened the slope into the
snout. The socket folds taper into the cheek with a thin, painted eyelid
margin.

In v31 the ear disk and its shallow rim were sculpted into the cheek. Subtle
changes in skin pigment and roughness define the disk in profile.

In v30 the palate gained paired shallow ridges behind the upper lip.
A continuous lining extends into the rear of the mouth, with a texture
that darkens toward the throat. Figure 178 of [The Anatomy of the Frog](https://mirrors.xmission.com/gutenberg/7/7/5/6/77560/77560-h/77560-h.htm)
guided the placement of the lip folds.

In v29 the inner and
outer surfaces of each mouth corner meet at a rounded lip fold. The middle
of the fold draws farther into the cheek as the jaw opens.

In v28 flexible skin
at each rear lip connects the cheek to the lower jaw when the mouth
opens. The rounded front edge folds inward, exposing the existing
mouth lining, and the tissue seats beneath the cheek at rest.

In v27 the outer
lower jaw has a rounder chin and a fuller sidewall that rolls into the
throat. The inner floor and lip opening retain their geometry.

In v26 one continuous
tongue surface carries the jaw attachment, flexible shaft and rounded
pad. The tip leads the strike and curls inward as the shaft shortens
below the palate during retraction.
The face check samples the tongue against the front of the muzzle and
the lower jaw throughout all three feeding clips.

In v25 the mouth
a recessed floor and a raised inner rim. The tongue narrows into a
rounded pad that flips forward over the lower lip in the three feeding
clips. The face check verifies tongue clearance at the strike and while
tucked into the closed mouth. The projection uses the forward flip
documented in [high-speed frog feeding research](https://pmc.ncbi.nlm.nih.gov/articles/PMC4593688/).

In v24 the throat
curves under the lower jaw and tapers into the neck. The edges follow the
jaw while the center expands during a croak. The face check measures
expansion on the deformed skin and checks for throat obstruction in the
fly-catching pose.

In v23 the nose bridge
is fuller at the front and tapers to a rounded point above the lower
lip. The front of the jaw is shallower, leaving a thinner pale edge
while the mouth is closed.

In v22 the upper
orbital ridge rises into the brow and fades into the forehead. The
socket wall sits deeper in the head, and the narrow eyelid margin
tapers along the lower edge of the iris.

In v21 each upper eyelid
has a curved crease, a raised edge and a flatter crown. The lids gain
clearance over the corneas mid-blink and settle back into the sockets as
they close.

In v20 a rounder
corneal surface faces slightly farther forward. The socket, rim and
eyelid follow the revised eye shape. The blink rotation and eye retraction
use the same eye axis as the geometry.

In v19 a shallow dome
between the brows fills out the forehead. It fades into the nose and rear
skull, with the strongest change in the front view.

In v18 the muzzle
tapers more gradually in the overhead view and ends in a rounded tip.
The upper and lower surfaces share the taper. The lower lip seats into
the muzzle at rest, with additional mesh rows at the front of both surfaces.

In v17 a lower brow
extends farther behind the eye and joins a fuller rear crown. The taper
toward the shoulders is more gradual in profile, following the supplied
side photographs.

In v16 the mouth
corner turns up into the cheek fold. The lower jaw is rounder under the
front of the muzzle and shallower near the hinge. The throat surface is
wider and sits farther forward under the chin. The head and lower jaw use
the same mouth corner contour so the lip follows the cheek when it closes.

The v15 eye socket has
a thinner upper rim and a fuller lower rim that joins the cheek. A rounded
tympanic membrane sits in the cheek behind each eye and follows the surface
at its edges. The fold behind it curves toward the mouth corner. The face
check tests the socket as well as the eyelid and cranial skin for obstruction
of the open iris.

The v14 head mesh introduced a
defined ridge from the brow toward each naris, a steeper cheek below the ridge,
and a rounded lower eye socket. The nares sit in depressions in the muzzle, with
five additional mesh rings in that area. The export has 97,808 triangles. The
shapes follow the supplied photographs and the credited Sartore profile.

The v13 pass used the supplied frog photographs to guide a shorter muzzle with
a tapered tip, a fuller forehead between the eyes, and lower brow contours.
The lower lip follows the muzzle's
underside and the throat blends into the chin. The throat skin sits below the
oral floor during feeding. The 28 clip durations, 61-joint hierarchy and the
v12 limb surfaces are retained.

The v12 pass revised the resting
pose follows the crouch in the supplied frog photographs, with the front feet
closer under the shoulders, the knees folded forward and the ankles tucked
closer to the flanks. The forearms have a fuller muscle belly. Walking, climbing,
turning and Swamp Shuffle give the forward-reaching knees room behind the elbows.
The original 28 clip names and durations are retained, along with all twelve
texture images.
The export has 75 mesh objects, 61 joints and 96,848 triangles.

The v11 pass used real photographs as the primary shape reference:
the supplied front, side and overhead views, plus the credited photographer/zoo
photographs. They guide a shallower cheek below the eye, a more tapered snout,
repositioned nares, a rising mouth line, a rounder rump and a rounded ankle fold.
The slim thighs are retained; the calf has a modest muscle belly and the ankle
skin has a lateral soft-tissue roll with denser longitudinal samples.

The jaw, tongue and throat pivots are refitted to the higher mouth floor.
The palate follows the closing jaw width rather than a fixed ellipse, and
the rear oral surface is enclosed at rest.
The existing rig hierarchy, clip timing and eleven painted images are retained;
the trunk naris marks follow the revised snout and body UV range. These are
authored interpretations across different photographic poses and perspectives,
rather than a calibrated reconstruction from the photographs.

The v10 pass used a visual review of the earlier local frog to guide
a broader proportion pass: a narrower skull and waist, smaller forward-facing
eyes in cranial recesses, fitted brows, a leaner belly/rump, a more compact
forelimb stance, shorter digits and smaller palms and pads. The body uses one
continuous loft profile rather than blending revised facial sections back into
the older bulky head profile. Subtle dorsal relief gives the back more shape.
The v10 export had 75 mesh objects, 61 joints, 92,176 triangles, twelve
embedded images and 28 clips.

The 61 joint names/hierarchy, 75 mesh part names, 28 clip durations and 7,140
animation-channel key times remain compatible. Most joint landmarks and the
IK curve values are regenerated for the new proportions; the paired kick and
swimming hand targets are adjusted with the stance. Eleven painted images are
identical to v9; the trunk albedo's naris marks follow the new head width.
The builder still opens no reference model. The earlier frog is retained only
as a local visual reference, with its original terms and files kept separate.

The v9 pass slimmed and flattened the hind thighs, reduced the
knee/calf bulk and tapered the ankle while retaining the terminal foot surfaces.
At the middle of each rest-mesh thigh, the major cross-section diameter is
38 percent smaller and the minor diameter 45 percent smaller than v8. These
measure the model change, rather than dimensions calibrated from photographs.
The face has a shallower lower cheek and a higher, flatter resting throat.
A flush cheek membrane uses the surrounding skin map and a tapered upper
fold, with skin weights following the torso instead of a rigid circular rim.
All 61 joint rests, all 7,140 animation curves, 46 unchanged forelimb/foot
contact meshes, the posterior trunk and all twelve painted images are retained.
Only the two continuous hind-limb skins change among the 48 contact meshes.

The v8 pass narrowed the anterior muzzle into a tapered
wedge, brought the snout forward, and gave the forehead a flatter roof with
beveled transitions into angled cheeks. A finer canthus ridge runs toward
each nostril. The closing jaw and mouth seam follow the tapered upper lip;
interpolated jaw widths stay inside it at the rear mouth corners.
All 61 joint rests, all 7,140 v7 animation curves, all 48 limb/contact meshes,
the posterior trunk and eleven painted images are retained. Only the trunk
albedo's naris marks move to follow the changed muzzle proportions.

The v7 facial pass shortened and flattened the muzzle,
reduced the jaw depth, lowered and recessed the eyes, and added fitted nostrils
and subtle cheek surfaces. Irregular iris fibers and crypts surround a wider
vertical pupil; finer head pigment and less uniform gloss break up the skin.
Open eyelids sit behind the cornea, then close over it with slight eye
retraction. `Croak` uses a closed jaw and throat inflation. The v7 export had
75 mesh objects, 61 joints, 92,082 triangles, 12 embedded images and 28 clips.

The face work preserves all 48 limb/contact meshes, the posterior trunk,
seven limb/digital/orbital images and 57 joint rest transforms. Only the four
eye/lid rests move. Lid curves, added eye-retraction curves and the `Croak`
jaw rotation change; all other 6,744 existing curves are retained, including
the v5/v6 locomotion. Photographs guide proportions rather than supplying
geometry, texture pixels or measured motion. These remain authored likenesses.

The v6 pass replaced `Hop`, `Water_Entry` and `Shore_Exit`
with coordinated foot paths and gradual changes between the resting and active
limb bend planes. Hop returns to idle; water entry connects idle to the first
swim pose; shore exit connects that swim pose to idle. All v5 meshes, painted
pixels, joint rests and curves in the other 25 clips are retained, including
the v5 walking, jumping and swimming work.

Pond crossings now select the existing entry/exit clip for every frog, played
over 0.60 seconds. Movement and diving continue during transitions. Action
buttons interrupt them; an already-running action is preserved, and a rapid
shoreline reversal replaces the previous transition. These animations do not
change the physical water/shore detection or create water in imported maps.

The v5 pass replaced `Slow_Walk`, `Big_Jump` and `Swim` with
authored foot paths and parent-aware limb IK. Walking uses a shorter 40-frame
cycle, rearward hind-foot placement and constant stance travel: 0.072 m/s at
authored scale, approximately 0.20 m/s at the game's 2.8 model scale. Jumping
extends the hind feet behind the torso before recovery; swimming has a paired
power stroke, glide and slower recovery. These are artistic interpretations
of general frog locomotion research, not captured red-eyed frog measurements.
All v4 meshes, painted pixels and joint rests are retained, as are the curves
in the other 25 clips. Godot still supplies world travel and jump height.
The receipt records source hashes and the largest IK target residual.

### Ground cadence measurements

The Godot gait suite samples four forefoot and hindfoot markers on each
imported rig at 90 Hz and default game scale. For each marker, it measures
the longest low rearward stroke in `Slow_Walk` and takes the median across the
four markers. The joint positions estimate foot travel before world movement.
The suite also records lift spans for both turn clips and `Big_Jump`.

| Frog | Walk cycle (s) | Rearward stroke (m) | Median rearward speed (m/s) |
|---|---:|---:|---:|
| Montane brown frog | 2.400 | 0.089 | 0.050 |
| Japanese toad | 2.400 | 0.056 | 0.031 |
| American bullfrog | 2.400 | 0.068 | 0.048 |
| White’s tree frog | 2.400 | 0.035 | 0.030 |
| Red-eyed tree frog | 1.333 | 0.146 | 0.201 |
| American toad | 2.400 | 0.056 | 0.031 |

The red-eyed model uses a reference of 0.2016 m/s based on its authored stance.
The five older imported clips provide baselines for the runtime strides
below. Each rig now has a fitted walk cycle for the 0.52 m/s crawl cap.

The imported turn clips return their toe markers to the starting positions.
On the five legacy rigs, `Turn_Left` leans about 4.6° toward the frog's right
and `Turn_Right` leans the other way. The original red-eyed clips lean about
10.2° in the direction of their names. The game chooses the clip by the
measured direction and plays one cycle per 60° of in-place pivot, up to
3× playback. It uses the walk cycle once the frog is moving across the ground.

### Red-eyed tree frog foot planting

During `Slow_Walk`, each foot samples the ground beneath its middle toe at
the start of its stance phase. The foot holds that world position until swing.
Forefeet and hindfeet alternate in diagonal pairs, using the same phases in
reverse when backing up. The post-animation solve preserves segment lengths
and the authored bend direction. It blends out excessive corrections at the
edge of a limb's reach. Changing clips, resizing, recovering or switching
species clears the old ground targets.

The gait suite compares unmodified and planted toe markers during forward
movement with light strafe on level ground and backward movement on a
9-degree slope. These measurements cover the middle toe of each foot during
fully weighted stance. Pad contact across every toe, balance and tall-step
negotiation remain separate from this solve.

### American bullfrog and White’s tree frog strides

The bullfrog uses a 25 cm body-travel cycle and a 14 cm stance stroke at
default size. White’s tree frog uses a 20 cm cycle and an 11 cm stance
stroke. White’s forefeet and hindfeet rest closer together, so its hind-foot
targets sit farther back to give the feet room to pass. Both frogs alternate
diagonal foot pairs, and their swing curves match the stance velocity at
touchdown and lift-off.

The shared contact solver uses the shoulder, elbow, wrist, hip,
knee and ankle chains. It applies the longer stride over the imported pose
and anchors the toe markers to the ground during stance. LAN clients
reconstruct the stride from the synchronized walk phase. The gait suite
checks forward travel, reversing on a slope, and foot placement at twice
the default size. It also measures the distance between the forefoot and
hindfoot markers on each side through each sampled step.

### American and Japanese toad strides

The two rigs have matching foot positions and limb reach in their imported
walking poses. They share a 15 cm body-travel cycle at default size. The
feet touch down a quarter cycle apart and each foot spends 75% of the
cycle in stance. This overlapping support draws on observations of slow
common-toad walking. [Barclay, *The Mechanics of Amphibian Locomotion*](https://doi.org/10.1242/jeb.23.2.177)

The solver lowers the torso 3.6 cm during the walk and uses separate
ground offsets for the left forefoot, right forefoot and hindfeet. Those
offsets come from the lowest skinned vertices in the imported standing
pose. On level ground, samples of the moving soles during fully weighted
stance had about 4–6 mm of clearance at default size. The gait suite checks
three-foot support and toe-marker contact on level ground, on a reverse
slope and at double size.

### Montane brown frog stride

The Montane brown frog uses an 18 cm body-travel cycle and a roughly 10 cm
stance stroke at default size. During walking the torso settles 6 cm and
pitches 10° forward so the short forelimbs can reach the ground. The four
toe targets have individual height offsets based on the skinned soles in
the imported stance. The gait suite checks planted contacts at full crawl
speed, while reversing on a slope and at double size.

### Standing contacts

The five fitted-stride rigs carry their ground stance into `Living_Idle`.
When a frog stops, reachable stance feet hold their last contact and any
raised feet settle to the sampled surface over about 0.18 seconds. Idle
breathing continues through the imported pose while the limb solver holds
the feet. The gait suite checks that contacts survive braking and checks
standing both at twice the default size and on a gentle slope.

### Jump poses

The five older `Big_Jump` clips include roughly half a meter of upward
translation in the root spine at default game scale. Godot limits that
track to a small amount of posture movement and supplies the jump height
through the collision body. The older rigs get a shallow crouch before
push-off. The original red-eyed rig uses its authored crouch and brace.

The jump samples the authored pose through ascent and descent using
vertical velocity. It holds the brace near the end of a long fall and
starts recovery on floor contact. Landing brakes toward the player's
requested ground speed during the recovery pose. Jump height and the
impulse at launch use the frog's launch size. The gait suite exercises
this timing on all six models and checks that a long drop keeps the
airborne pose.

The v4 pass refined the shoulder and hip attachments with
buried root rims and a gradual blend from torso skin weights into the upper
limbs. Tapered calves, narrower ankles and softer joint folds distinguish the
folded leg segments. The v3 face, feet, webbing and painted pixels are preserved,
as are all 61 joint rest transforms and all 28 motion clips. The triangle count
is unchanged. The receipt and public inventory identify the exact exported file.

The v3 pass added individually sized adhesive pads aligned
with each toe, flatter pad soles, finer digital skin, and partial webbing that
deforms with the adjacent digits. Flatter wrists/ankles and softer joint folds
refine the folded limbs while preserving the v2 head, trunk, mouth and eyes.

The v2 pass established the continuous brow/muzzle, oval corneal surfaces and
fitted orbital skin, slimmer torso, tapered limb muscles, closing jaw rim,
recessed palate and throat. The v7 face revises its eye/lid pivots and lid curves
while retaining the throat pivot and locomotion joints.

After the installer imports the published GLB, run its native rig/animation
check with Godot (use `scripts/wait_engine.py` when launching the Windows exe):

```powershell
python scripts/wait_engine.py --log state/original_frog.log -- tools/godot/Godot_v4.7.2-stable_win64.exe --headless --path game --script res://scripts/original_frog_probe.gd -- --test-session --no-ros
```

The native check samples all 29 published clips and checks joint transforms, skin bindings
and all eighteen terminal digit joints. The Blender gait check measures the
evaluated pad, digit, palm, web and limb surfaces between keys during walking
and climbing. It also checks planted-pad clearance, using a 0.45 mm penetration
tolerance and a 0.9 mm maximum stance gap at the authored metre scale; joint
positions alone would miss skin crossing the support plane. These are sampled
geometry checks against a flat plane, separate from world collision testing.
The check also rejects intersections between the forelimb and hind limb skin
on either side in the sampled walk and climb poses.
For walking, it also checks the evaluated pad stance speed against the travel
calibration, with a 0.007 m/s error tolerance. The locomotion check samples 48
poses in each revised clip for distal skin/trunk intrusion, fore/hind pad
clearance and hind feet crossing forward into the head region. It does not
prove absence of all mesh self-intersections or continuous-time collisions.
The attachment check samples the four proximal limb rims against the evaluated
torso in nine poses per clip. It detects exposed root caps with a 0.45 mm
tolerance; this is separate from checking mesh union or all self-intersections.
The transition check compares all evaluated meshes at six endpoints against
the neighboring idle/swim poses, with a 0.25 mm displacement tolerance. It
checks all eighteen pads in 44 planted-phase poses using the same contact
tolerances as the gait check. The locomotion check includes both the v5 and
v6 clips by default; `--clips` selects a smaller explicit set for diagnosis.
The face check ray-tests the central 92 percent corneal radius in an open and
closed blink: at most two percent lid or cranial-skin occlusion when open,
at least 98 percent lid coverage when closed. This detects head skin cutting
through the iris as eye size or placement changes. Seventeen `Croak` poses check a closed jaw and throat
inflation. This measures sampled geometry and animation behavior, not realism.
Closed-palate vertices are also checked against the nearest oriented head/jaw
surfaces, with a 0.20 mm exposure tolerance, to detect oral surfaces spilling
through a narrowed or raised cheek while the mouth is closed.
At the sampled open feeding pose, the face check also casts rays toward the
oral floor to detect throat skin showing through it by more than 0.20 mm.
Use `--face` on the preview tool for matched face close-ups, and `--clay` to
separate silhouette changes from skin and eye shading.
`--hindlegs` frames the right folded thigh, calf and ankle with a fixed camera
for skin/clay comparisons. Full-body animated previews still fit the sampled
motion so extended legs and toes stay visible.
Use the preview tool's `--lift 0.08` option to suspend the frog and camera for
inspection of swimming or jumping poses away from the studio floor.
`--span 0.44` provides a wider minimum frame; animated full-body previews fit
the sampled motion with a steady camera so extended toes remain visible.
Headless checks and offscreen renders
do not measure interactive FPS or qualify Linux/Pi rendering.

## Larger municipal scenery

The [city pack guide](CITY_PACKS.md) prepares an optional 4 x 4 km Helsinki area
and photographed Lyon/Strasbourg samples from municipal data. Native resources,
source caches and intermediates remain ignored. These entries are excluded
from the public runtime inventory. Rebuild ROS after installing them locally.

## Archived local red-eyed shape work

The following older passes refine the historical third-party model. They are
separate from the original builder and do not modify the new default model.

`scripts/frogs/refine_red_eye_shape.py` applies a conservative rest-mesh pass to
the previously prepared skin/eyes v2 Blender model (111 joints, 28 actions).
It narrows the trunk, tapers arm/leg cross-sections around their existing bones,
softens the muzzle/brow contour with a protected eye-socket band, and refines
terminal toe-pad profiles. It preserves topology, UVs, skin weights, packed
images, eye/lid/tongue geometry, joint rest transforms and animation curves.

```powershell
& "C:\path\to\blender.exe" --background --python scripts/frogs/refine_red_eye_shape.py -- --input "D:\local\Red_Eyed_Tree_Frog_Animated.blend" --output .local/red_eye_shape_v3/candidate
```

Keep a verified backup and review the exported GLB in neutral clay, with its
skin, and in motion before installing it as `game/assets/frogs/red_eye.glb`.
The script saves a new packed Blender file, self-contained GLB and preservation
report. `--strength` ranges from 0 to 1. The original reference lock remains a
baseline; it does not describe this later local override. The reference importer
will preserve/refuse an existing differing model rather than overwrite it.

Shape changes remain derived from the source model and do not remove its
redistribution restrictions. Only the sculpting code is published; the revised
red-eyed GLB stays local. Reference photographs guide proportions and are not
sampled into the skin: [Smithsonian active/sleeping frogs](https://nationalzoo.si.edu/animals/news/new-zoo-red-eyed-tree-frogs)
and [STRI's species description](https://panamabiota.org/portal/taxa/index.php?clid=0&taxauthid=1&tid=10678).

To continue from the saved **v3** Blender model, use the separate contour pass:

```powershell
& "C:\path\to\blender.exe" --background --python scripts/frogs/refine_red_eye_contours.py -- --input .local/red_eye_shape_v3/candidate/Red_Eyed_Tree_Frog_Shape_v3.blend --output .local/red_eye_shape_v4/candidate
```

This v4 pass refines the muzzle roof and ventral chin, narrows digit stems,
rounds all 18 terminal pad outlines, and retracts the shared web slightly.
Localized smoothing polishes the pad contours without smoothing the whole
animal. It preserves the v3 body proportions, skin, eye/lid geometry and motion
library. Review open/closed eyes, mouth actions and planted feet before local
installation. [Additional reference photographs](https://exo-terra.com/explore/care-guides/frogs-toads/agalychnis-callidryas/)
guide shape only; no photo pixels are included in the skin.

The next pass continues **v4**, concentrating on anatomical transitions:

```powershell
& "C:\path\to\blender.exe" --background --python scripts/frogs/refine_red_eye_anatomy.py -- --input .local/red_eye_shape_v4/candidate/Red_Eyed_Tree_Frog_Shape_v4.blend --output .local/red_eye_shape_v5/candidate
```

Shape v5 tapers the limb ends around retained muscle bellies, reduces projecting
elbow/knee/ankle caps, and blends the rear cheek into the shoulder. A shared
upper/lower-lip mask softens the exaggerated upturn at the mouth corners. It
keeps v4's trunk and toe-pad work, separate eyes/lids/tongue, skin textures,
topology, UVs, weights, skeleton and all 28 actions. Masked surface fairing and
an orientation guard protect local transitions; review the exported model in
climbing, swimming, jumping and mouth poses before installing it. These shape
choices use the photographs linked above and [Smithsonian's active frog](https://nationalzoo.si.edu/animals/news/new-zoo-red-eyed-tree-frogs),
without embedding the photographs in the asset.

## Install optional Woodland Pond wildlife models

```powershell
python scripts/animals/install_woodland_models.py "$HOME/Downloads/Models"
# To use a different folder:
python scripts/animals/install_woodland_models.py "D:\path\to\model downloads"
```

Run the script in the FrogExplorer checkout you play from, then open that checkout's Godot project to import the models. For command-line use, run Godot with `--headless --editor --path game --import` before launching the game.

The installer accepts the local GLBs identified in `config/woodland_models.lock.json` and supports a folder containing only a subset. It copies them into the ignored `game/assets/local_woodland_models/` directory.

The character picker adds up to 63 playable types from this pack. The mallard and Canada goose use the optional meshes in their existing slots. The gray squirrel and chipmunk are bundled. See [playable wildlife](PLAYABLE_WILDLIFE.md) for controls and verification.

Installed models upgrade existing Woodland Pond mallard drakes, Canada geese, ants, earthworms, luna moths, Eastern tiger swallowtails and houseflies. They keep their existing positions and routes. The built-in visuals remain available when a download is missing.

The downloads are static textured meshes. FrogExplorer supplies movement such as walking, swimming, flapping, hovering and pecking at runtime. The reusable NPC profiles cover land animals and birds, shoreline wildlife and fish, and small invertebrates. The fox squirrel handles an acorn, and the beaver chews a twig. FrogExplorer removes the beaver's molded display base, cleans up the barn owl's stand and rejoins the kestrel and peregrine tail pieces when it loads those meshes.

The optional `red-squirrel` profile fits the downloaded model to an American red squirrel, shortening the ear tufts and narrowing the plume. It rolls a spruce cone between its paws, pauses to watch an approaching player and gives a synthesized descending trill. The player can hear it once per encounter. [SUNY ESF · feeding and identification](https://www.esf.edu/aec/adks/mammals/redsquirrel.php) · [Kluane Red Squirrel Project · territorial calls](https://pmc.ncbi.nlm.nih.gov/articles/PMC9832554/)

The caribou is available as a preconfigured NPC at `res://animals/caribou.tscn`. The scene faces local −Z and its origin is at hoof level. Its fitted walk and trot use positional hoof clicks. Resident caribou can graze during stops and lift their heads when approached. The movement-driven visual rig is also available as `res://animals/caribou_rig.tscn`.

The garden snail glides with a rigid shell, and the grasshopper launches by straightening its hind legs before landing.

#### Reusable Woodland NPC scene

Place `res://animals/woodland_npc.tscn` under Woodland Pond and set its `species` to a model name from `config/woodland_models.lock.json` without the extension. The scene covers all 72 reviewed models, including visual variants such as bull and cow moose. It starts its own motions and remains inactive if the download is absent. The root is the position and orientation chosen by the map. The scene leaves placement, paths between habitats and creature collisions to the map. The optional eastern diamondback uses `diamondback-rattlesnake` from the Downloads model inventory. Its NPC settles into a coil and rattles when approached. The optional American robin uses the local `robin.glb` geometry with in-game American robin markings. The Belted kingfisher uses the optional local `common-kingfisher.glb` with fitted Belted kingfisher plumage; the bundled bird is available as a fallback. The Cecropia moth uses the local `atlas-moth.glb` mesh with fitted native wing markings and articulated legs and antennae. The monarch uses the optional `blue-morpho-butterfly.glb` mesh, fitted to native wing markings and a working proboscis.

Ground NPCs look for a surface and avoid standing water. Fish, waterfowl and otters use the containing world's water level, and cranes can wade in the shallows. Place perch, bark and host species at their contact point with local −Z facing forward. Place web spiders at the web hub and, optionally, supply three local `web_anchors` before adding the scene. Place fliers at their starting flight height. Each profile supplies a roaming radius in meters, and the map can override it with `roam_radius`. Use `variation` to offset otherwise identical NPCs.

NPCs discover Woodland Pond's player-position feed through their parent world. A nearby player can cause a perched animal to turn and watch, a flier to dart away, or a swimmer to retreat or dive. Moving NPCs respect their roaming radius and surface limits during a retreat, then resume normal activity. The map can still pass custom disturbances to `notice()`. The woodpecker profiles play short synthesized taps during their pecking bouts.

The mallard drake, Canada goose and wood duck drake have separate synthesized calls and raise their heads to call. These sounds play intermittently or on a fresh disturbance after a cooldown. The calls follow the descriptions in the field references. [Mallard](https://www.allaboutbirds.org/guide/Mallard/sounds) · [Canada goose](https://www.allaboutbirds.org/guide/Canada_Goose/lifehistory) · [Wood duck](https://nationalzoo.si.edu/animals/wood-duck)

Woodland fish have distinct motions and positional cues. A channel catfish sweeps one pectoral fin forward and rasps on a close underwater approach. Bass make a surface strike, pike approach slowly and surge to leave a shallow swirl, trout rise to sip, and sturgeon occasionally leap before splashing down. Each surface cue leaves an expanding ring at contact, and a fish abandons its rise when disturbed. The four water cues use pitch and level variations of the game's synthesized splash and plip. [Channel catfish fins](https://pubmed.ncbi.nlm.nih.gov/8873247/) · [Bass](https://wildlife.ca.gov/Fishing/Inland/Black-Bass) · [Pike](https://www.dnr.state.mn.us/minnaqua/speciesprofile/northern_pike.html) · [Trout](https://www.vtfishandwildlife.com/learn-more/vermont-critters/fish/rainbow-trout) · [Lake sturgeon](https://dnr.wisconsin.gov/topic/Fishing/sturgeon/LakeSturgeon.html)

The four optional Woodland waterfowl use species-specific feeding poses. The mallard tips up, the wood duck makes two quick surface pecks, the Canada goose stretches below the surface, and the Mute swan grazes with a longer reach. The birds slow their paddling to feed, lift their bills when disturbed, and make a quiet local ripple and sound at each water contact. An upending bout requires enough depth and a reachable water surface. The existing lake mallard and goose models use the same fitted neck motion and put their feeding ripples at the visible bill. [Mallard feeding](https://www.allaboutbirds.org/guide/Mallard/lifehistory) · [Wood duck feeding](https://www.nrcs.usda.gov/sites/default/files/2023-08/NRCS-Wetland-Management-for-Waterfowl-Handbook.pdf#page=60) · [Canada goose feeding](https://www.allaboutbirds.org/guide/Canada_Goose/lifehistory) · [Mute swan feeding](https://www.allaboutbirds.org/guide/Mute_Swan/lifehistory)

The offline Field Guide includes illustrated identification and habitat cards for the five fish profiles, American mink, North American beaver, and wood duck. The sturgeon card uses a juvenile lake sturgeon photograph as a Great Lakes example of the family. Image credits and source links are stored with each card.

A house cricket emits groups of short chirps while resting, and a perched cicada gives an annual-cicada-style buzz. Movement or a disturbance quiets their sounds. A honey bee's buzz follows flight effort. Enable `flower_landing` when placing a honey bee at a flower contact point so it can land, fold its wings, and fall silent before taking off again. Sound references include [house cricket song](https://sina.orthsoc.org/487a.htm), [cicada sound production](https://ask.ifas.ufl.edu/publication/in602), and [honey bee wingbeat measurements](https://pubmed.ncbi.nlm.nih.gov/16330767/).

The Field Guide also includes illustrated entries for American black bear, bobcat, Canada lynx, elk, gray wolf, moose, cicada, honey bee, and house cricket. The moose card shows both sexes. Image credits link to the public-domain or CC0 source for each photograph.

Northern cardinals, Eastern bluebirds, blue jays and crows have species-specific synthesized calls. A bird pauses and raises its head in time with each note. A nearby player interrupts the calm call, and the bird can give an alarm when it next touches down. The guide uses the American crow as a reference for the generic crow model. [Cardinal](https://blog.allaboutbirds.org/guide/Northern_Cardinal/sounds) · [Bluebird](https://www.allaboutbirds.org/guide/Eastern_Bluebird/sounds) · [Blue jay](https://www.allaboutbirds.org/guide/blue_jay/sounds) · [American crow](https://www.allaboutbirds.org/guide/American_Crow/sounds)

Groundhogs give a warning whistle and briefly hold their stance before retreating. Raccoons growl and red foxes bark as they move away. A gray wolf plants its feet and raises its muzzle for an occasional howl. An approach interrupts the howl. These are synthesized positional sounds. [Groundhog](https://www.pa.gov/agencies/pgc/wildlife/discover-pa-wildlife/woodchuck) · [Raccoon](https://www.dnr.state.mn.us/mammals/raccoon.html) · [Red fox](https://www.dnr.state.mn.us/mcvmagazine/issues/2021/jan-feb/yn.html) · [Gray wolf](https://nationalzoo.si.edu/animals/news/why-do-wolves-howl-and-other-top-wolf-questions-answered)

Elk and moose have different calls for bulls and cows. They pause to call and go quiet when approached. A black bear huffs as it retreats and a striped skunk gives two warning foot stamps before retreating. The river otter can chirp once after a dive, and the beaver and Eastern fox squirrel make close-range feeding sounds timed to their jaw motion. These cues are synthesized and positional. [Elk calls](https://www.parks.canada.ca/pn-np/ab/banff/nature/faune-wildlife/mammal/ongules/cervids/wapiti) · [Elk bugle acoustics](https://pubmed.ncbi.nlm.nih.gov/27103677/) · [Moose calls](https://www.nps.gov/articles/denali-moose-rut.htm) · [Black bear warning sounds](https://www.nps.gov/lacl/planyourvisit/bear-safety.htm) · [Skunk warning display](https://www.fws.gov/story/living-skunks) · [Otter sounds](https://home.nps.gov/subjects/sound/sounds-otter.htm) · [Beaver feeding](https://www.nps.gov/mnrr/learn/nature/beaver.htm)

The American mink gives warning squeaks, the bobcat hisses, the Canada lynx growls, the field mouse gives high chits, and the pine marten huffs. The North American porcupine briefly plants its feet and clacks its teeth before retreating. These synthesized cues play once when an observer closes in during an encounter. All 20 mammal types in the optional NPC roster now have positional audio. [Mink](https://academic.oup.com/mspecies/article-pdf/doi/10.2307/3504420/8071509/608-1.pdf) · [Bobcat](https://ielc.libguides.com/sdzg/factsheets/bobcat/behavior) · [Canada lynx](https://pmc.ncbi.nlm.nih.gov/articles/PMC7149466/) · [White-footed mouse](https://pmc.ncbi.nlm.nih.gov/articles/PMC9613845/) · [American marten](https://www.nps.gov/articles/000/american-marten.htm) · [North American porcupine](https://www.nps.gov/whsa/learn/nature/porcupine.htm)

The optional coyote patrols and shifts to a trot when it retreats. It can pause to listen, make a short pounce across dry ground and sniff at the landing. A separate planted contact call starts with two yips and rises into a brief howl. An approaching player interrupts the call or listening pose. [Coyote hunting and communication](https://www.nps.gov/cuva/planyourvisit/coexisting-with-coyotes.htm) · [Coyote call pattern](https://mdc.mo.gov/discover-nature/field-guide/coyote)

All 20 mammal types in the optional NPC roster have illustrated Field Guide entries. The field mouse and pine marten cards use identified North American examples for those common names.

Grasshoppers make short rasps with small hind-leg strokes, and katydids give a longer, pulsed call with forewing motion. Both call at rest and quiet down when disturbed. Houseflies and mosquitoes have separate positional wing buzzes. Enable `rest_landing` on either NPC and author the scene origin at the contact point to let it land, fold its wings and fall quiet before flying again. [Grasshopper calls](https://mdc.mo.gov/blogs/discover-nature-notes/grasshopper-calling) · [Common true katydid](https://arthropod.uark.edu/true-katydid/) · [Fly wingbeat measurements](https://pmc.ncbi.nlm.nih.gov/articles/PMC9504876/) · [Mosquito flight tones](https://pubmed.ncbi.nlm.nih.gov/25234901/)

Swallowtails and luna moths make faint air sounds on the downstroke. A swallowtail can fold its wings over an authored flower contact, and a luna moth can settle with its wings spread at a rest perch. Wolf spiders give a short leaf-borne vibration modeled on the courtship of some species, and yellow garden spiders pluck or flex the web with the hub moving while the anchors stay fixed. Lady and jewel beetles make faint contact sounds during their walking cycle. These synthesized close-range cues represent movement or substrate vibration. [Swallowtail](https://ask.ifas.ufl.edu/publication/IN218) · [Luna moth](https://ask.ifas.ufl.edu/publication/in737) · [Wolf spider vibration](https://www.isv2013.org/ISV_files/ISV2013%20Abstract%20Book%20Final_web.pdf#page=62) · [Yellow garden spider](https://ask.ifas.ufl.edu/publication/IN1273)

Acorn weevils pause to lower the rostrum with a faint surface contact. Ants sweep their antennae and mantises shift their heads while they scan, with small contact sounds timed to their steps. Aphids give a brief hind-leg flick on close approach. Earthworms alternate between anchoring and advancing with a quiet litter rustle. Garden snails make a tiny grazing rasp and pull in their feelers when disturbed. These sounds model nearby surface contact. All 65 character types in the optional Woodland NPC roster now have motions, behaviors, dedicated positional sound cues and illustrated Field Guide entries. [Acorn weevil](https://content.ces.ncsu.edu/acorn-weevil) · [Black garden ant](https://link.springer.com/article/10.1007/s00040-026-01106-9) · [Aphid defense](https://pmc.ncbi.nlm.nih.gov/articles/PMC5036285/) · [Earthworm locomotion](https://ask.ifas.ufl.edu/publication/IN946) · [Garden snail grazing](https://pmc.ncbi.nlm.nih.gov/articles/PMC6689628/) · [Mantis head movements](https://www.sciencedirect.com/science/article/pii/S0376635798000072)

All 19 invertebrate types in the optional NPC roster have illustrated Field Guide entries. Several cards use a named species as a reference for the broader in-game label.

Barn owls and Eastern screech owls call from their perches and fall quiet when disturbed. Sandhill cranes pause their wading to call, and a mute swan dips its head and hisses on a fresh approach. House sparrows have separate contact and alarm calls with a bill movement for each note. [American barn owl](https://www.allaboutbirds.org/guide/barn_owl/sounds) · [Eastern screech owl](https://www.allaboutbirds.org/guide/Eastern_Screech-Owl/sounds) · [Sandhill crane](https://www.allaboutbirds.org/guide/Sandhill_Crane/sounds) · [Mute swan](https://www.allaboutbirds.org/guide/Mute_Swan/sounds) · [House sparrow](https://blog.allaboutbirds.org/guide/House_Sparrow/sounds)

All 65 types in the optional Woodland NPC roster have illustrated Field Guide entries. The Eastern screech owl entry shows both gray and reddish forms. The generic quail entry uses Northern bobwhites as its North American example.

Each of the 21 bird types now has a positional sound. Barn swallows call in cruising flight and Red-tailed hawks call while gliding. Perched kestrels and Bald eagles have distinct calls, and the Peregrine falcon gives an alarm on a fresh approach. Quail pause to whistle, with Northern bobwhite as the sound reference. The Ruby-throated hummingbird has a wing hum that varies with flight effort. Set `rest_landing` and author its origin at the perch contact point for a quiet rest with the wings tucked.

For Field Guide tracking, register `field_subject()` after adding the scene. An empty result means the species or model could not be loaded.

The source and redistribution license for these local downloads are pending identification. Their original files and Godot-generated textures stay outside the public runtime asset inventory.
