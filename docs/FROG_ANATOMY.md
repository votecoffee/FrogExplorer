# Playable frog anatomy

FrogExplorer uses separate head, trunk, and limb proportions for the four
species below. The landmarks are artist-authored in model space, with the
live photographs and identification references guiding the silhouette.

| Species | Sculpt and rig updates | References |
| --- | --- | --- |
| White’s tree frog | Blunter face, fuller flanks and shoulders, different elbow and knee positions, and a medial hind toe with an adhesive disc and partial webbing on each foot | User-supplied perched adult photo, [Australian Museum species profile and specimen scan](https://australian.museum/learn/animals/frogs/green-tree-frog/), [tree frog grasping study](https://doi.org/10.1111/j.1469-7580.2008.00929.x) |
| Red-eyed tree frog | More tapered rump, revised cheeks and muzzle, slimmer wrist transitions, and revised limb and finger placement | [Project Anuran photographs and species account](https://biology.ed.ac.uk/sites/default/files/2024-06/Anuran%20Davis%202003.pdf#page=27), [Wildlife Conservation Society photograph](https://blog.wcs.org/photo/2020/11/30/living-color-red-eyed-tree-frog-amphbian/) |
| American bullfrog | Broader, rounder muzzle, fuller hindlimbs, and webbing between five digits, with the long toe extending past the membrane | [Missouri Department of Conservation profile and footage](https://mdc.mo.gov/discover-nature/field-guide/north-american-bullfrog), [USGS identification profile](https://nas.er.usgs.gov/queries/FactSheet.aspx?speciesID=71), [rear-foot photograph](https://www.gt-ibma.eu/wp-content/uploads/2017/08/eee-vol-2-complet-12-10-16-1.pdf#page=154) |
| American toad | Lower stance, shorter fingers, broader cranial shape, and paired raised parotoid glands separated from the crests | [USFWS eastern American toad portrait](https://www.fws.gov/media/eastern-american-toad), [Illinois Natural History Survey cranial anatomy photos](https://herpetology.inhs.illinois.edu/resources/species-lists/ilspecies/american-toad/), [Virginia Herpetological Society identification key](https://www.virginiaherpetologicalsociety.com/identification-keys/id-keys-frogs/anaxyrus-bufo.html) |

The geometry pass adjusts mesh positions and normals, joint rest positions,
inverse bind matrices, and existing animation translations. The existing
material and image bytes, clip names, key times, rotations, and original skin
weights carry through. White’s and the bullfrog have four additional bones each
for the paired toes. Their added webbing blends between the adjacent digit
bones, so it follows the foot during movement.

## Rebuild the anatomy candidates

Use Python with NumPy, SciPy, and Pillow. Start with the four GLBs from
`3e5c3be`, which already have the photo-referenced surface pass. The command
writes candidates to a separate directory. An optional list of asset stems
limits the build to selected species.

```text
python scripts/frogs/reshape_frogs.py BASE_GLB_DIR CANDIDATE_GLB_DIR
```

Review the silhouettes and foot contacts in motion. The runtime loader uses
the existing asset names, and the published checksums are in
`config/runtime_assets.lock.json`.

## Facial and digit contours

The next geometry pass sculpts White’s shoulder roll and the fold over its
eardrum. It adds forefinger membranes weighted across the existing digit
joints. In the bullfrog, the eardrum is flatter against the cheek and the
raised fold arcs over and around its rear edge. Red-eyed tree frog pads
are elongated along the digits, with their underside contact height intact.
The American toad has clearer L-shaped cranial ridges and a dip before the
paired parotoid glands.

[Australian Museum White’s tree frog profile](https://australian.museum/learn/animals/frogs/green-tree-frog/) ·
[Washington Department of Fish and Wildlife bullfrog profile](https://wdfw.wa.gov/species-habitats/invasive/rana-catesbeiana) ·
[Project Anuran red-eyed tree frog account](https://biology.ed.ac.uk/sites/default/files/2024-06/Anuran%20Davis%202003.pdf#page=27) ·
[Illinois Natural History Survey American toad photographs](https://herpetology.inhs.illinois.edu/resources/species-lists/ilspecies/american-toad/)

Use the output of the first anatomy pass, or start from the four GLBs in
commit `e8e53d1`. The contour pass keeps the animation data and embedded
textures and writes a new directory of GLBs.

```text
python scripts/frogs/refine_frog_contours.py ANATOMY_GLB_DIR FINAL_GLB_DIR
```

## Limb shaping and skinning

The third pass softens the shoulder and hip profiles and spreads skin weights
over the nearby bones at the elbows, knees, wrists, and ankles. The White’s
tree frog keeps a full folded thigh. The bullfrog keeps more thigh mass in
extension, and the red-eyed tree frog keeps narrower limbs. The American toad
keeps its heavier shoulder and hip contours.

On White’s and the bullfrog, the sculpt also uses sampled jump and swim poses
to shape the folds that open around the knees and ankles. The resulting
geometry and weights are baked into the existing meshes. The existing joints,
animation clips, UVs, materials, and embedded maps carry through.

[White’s tree frog specimen scan](https://australian.museum/learn/animals/frogs/green-tree-frog/) ·
[North American bullfrog profile and footage](https://mdc.mo.gov/discover-nature/field-guide/north-american-bullfrog) ·
[Comparative anuran hindlimb anatomy](https://doi.org/10.1111/joa.14122)

Start with the four revision 2 GLBs from commit `e78d49b`.

```text
python scripts/frogs/refine_frog_limbs.py CONTOUR_GLB_DIR LIMB_GLB_DIR
```

## Rear-foot membranes and heel tubercles

The red-eyed tree frog has four longer, scalloped membranes between the five
toes on each hind foot. The free tips and adhesive discs can still bend on
their original joints. The membrane attachments sample the shape and skin
weights of the existing toe shafts.

The American toad's existing sole has a longer inner metatarsal tubercle and
a smaller outer one on each heel. Both shapes are sculpted into the
continuous foot mesh and follow its existing skin weights.

[Biota de Panamá red-eyed tree frog account](https://panamabiota.org/portal/taxa/index.php?clid=0&taxauthid=1&tid=10678) ·
[Marine Biological Laboratory red-eyed tree frog photograph](https://www.mbl.edu/news/hop-it-whitman-fellow-studies-frogs-understand-childhood-stress) ·
[Kansas Herpetofaunal Atlas American toad photographs](https://webapps.fhsu.edu/ksherp/account.aspx?o=30&t=1) ·
[Kentucky Department of Fish & Wildlife American toad identification](https://fw.ky.gov/Wildlife/Pages/True-Toads-and-Spadefoots.aspx)

Start with the two revision 3 GLBs from commit `91abdc1`.

```text
python scripts/frogs/refine_frog_feet.py LIMB_GLB_DIR FOOT_GLB_DIR
```

## Muzzle and eye sockets

White’s tree frog has a rounded snout and a fuller upper eye fold, guided
by the supplied perch photograph. The American bullfrog has a low nasal
bridge and a shallower transition from the eye into the cheek.

The eye globes sit farther inside the sockets. The taper follows the
existing iris and rear globe across their shared material boundary, and
the eyelids retain their original joints and blink clips. Both species
have paired nostril recesses in the snout mesh. Their small inner surfaces
inherit skin weights from the underlying muzzle, so they follow the
upper jaw when it opens.

[Australian Museum White’s tree frog profile and specimen scan](https://australian.museum/learn/animals/frogs/green-tree-frog/) ·
[Litoria caerulea species-group comparison](https://connectsci.au/zo/article/68/1/25/194381/Multiple-trans-Torres-Strait-colonisations-by-tree) ·
[Missouri Department of Conservation bullfrog photographs and footage](https://mdc.mo.gov/discover-nature/field-guide/north-american-bullfrog)

Start with the White’s tree frog and bullfrog revision 3 GLBs from commit
`91abdc1`.

```text
python scripts/frogs/refine_frog_muzzles.py LIMB_GLB_DIR MUZZLE_GLB_DIR
```

## Mouth and calling throat

The oral lining follows the existing jaw and palate rig. The inside of
the palate and the tongue floor are recessed, with the skin-facing rim
held in place. White’s tree frog now has a lip crease sculpted into the
outer skin along the original mouth line.

The calling throat expands through a blend shape in the continuous skin.
White’s tree frog has a fuller throat expansion, and the bullfrog has a
shallower pouch under the chin. The blend shape uses the existing call
timing and returns to zero in breathing, feeding, and idle poses. The
tongue mesh and joint tracks carry through.

[National Park Service bullfrog vocal pouch description](https://www.nps.gov/chat/learn/nature/bullfrog.htm) ·
[Missouri Department of Conservation bullfrog footage](https://mdc.mo.gov/discover-nature/field-guide/north-american-bullfrog) ·
[Georgia Tech high-speed frog feeding footage](https://www.youtube.com/watch?v=QnSf3EPF1XE)

Start with White’s tree frog and bullfrog revision 4 GLBs from commit
`a876194`.

```text
python scripts/frogs/refine_frog_mouths.py MUZZLE_GLB_DIR MOUTH_GLB_DIR
```

## American toad and red-eyed tree frog calls

The American toad has a round throat sac anchored under the lower jaw.
It inflates once and holds through the bundled two-second trill. The
red-eyed tree frog keeps a much smaller, rounded throat expansion. Two
short pulses follow the timing of the existing playback.

The Croak clips keep their durations. The red-eyed tree frog’s calling
throat scale and blend shape move together. Feeding and swallowing use
their original throat and jaw tracks.

[Minnesota DNR American toad account](https://www.dnr.state.mn.us/reptiles_amphibians/frogs_toads/toads/american.html) ·
[Maryland DNR photograph of a calling eastern American toad](https://dnr.maryland.gov/streams/Documents/HerpKeyForWeb.pdf#page=116) ·
[Smithsonian Tropical Research Institute photograph of a calling red-eyed tree frog](https://biogeodb.stri.si.edu/bioinformatics/dfm/metas/view/6116) ·
[Project Anuran red-eyed tree frog account](https://biology.ed.ac.uk/sites/default/files/2024-06/Anuran%20Davis%202003.pdf#page=27)

Start with the two revision 4 GLBs from commit `3ef186e`.

```text
python scripts/frogs/refine_frog_calls.py FOOT_GLB_DIR CALL_GLB_DIR
```

## American toad and red-eyed tree frog faces

The American toad has a rounder nose and two small recessed nostrils on
the upper snout. The visible eyelid fold follows each existing lid bone
and sweeps across the bronze eye during a blink. The eyes and their
sockets share the neighbouring brow and cheek contours.

The red-eyed tree frog has a wider, rounded foreface and a shorter
central tip. The eye and eyelid pivots sit deeper, with the socket and
cheek wrapping up around them. The palate and lower jaw follow the
muzzle profile through feeding.

[Illinois Natural History Survey American toad photographs](https://herpetology.inhs.illinois.edu/resources/species-lists/ilspecies/american-toad/) ·
[USFWS eastern American toad portrait](https://www.fws.gov/media/eastern-american-toad) ·
[Duellman’s red-eyed tree frog species description](https://kuscholarworks.ku.edu/bitstream/1808/25332/1/Duellman_NHMUK_1970.pdf#page=118) ·
[Área de Conservación Guanacaste red-eyed tree frog photographs](https://www.acguanacaste.ac.cr/paginas-de-especies/plantas/791-phyllomedusidae/6722-agalychnis-callidryas)

Start with the two revision 5 GLBs from commit `97d4ad9`.

```text
python scripts/frogs/refine_frog_faces.py CALL_GLB_DIR FACE_GLB_DIR
```

## Climbing grip

White’s tree frog flexes the middle joints of the fingers and toes during
contact, with the terminal pads rotating back slightly as the foot
releases. The red-eyed tree frog fans its outer digits during the reach
and arches them into a grip during contact. The center pads keep their
existing bark-placement paths. Both profiles use the authored diagonal
step timing and loop at the existing clip duration.

[High-speed study of White’s tree frog hand use on branches](https://pmc.ncbi.nlm.nih.gov/articles/PMC2732040/) ·
[Tree frog grip on curved surfaces](https://pubmed.ncbi.nlm.nih.gov/29361584/) ·
[Smithsonian photograph of a red-eyed tree frog clinging to a branch](https://photocontest.smithsonianmag.com/photocontest/detail/red-eyed-tree-frog-on-a-branch/)

Use White’s tree frog and red-eyed tree frog GLBs from commit
`ebcf623`.

```text
python scripts/frogs/refine_frog_grip.py FACE_GLB_DIR GRIP_GLB_DIR
```

### Bark contact on curved trunks

White’s tree frog climbs with a shorter stroke and holds its compact body
close to the trunk. Its four central toe pads provide the contact points.
The red-eyed tree frog places its front pads closer to its shoulders
along the trunk, leaving some elbow bend when a hand takes weight.
When a sideways step brings an arm close to full extension, the hand can
turn along the bark around the planted pad, bringing the wrist closer to
the shoulder as the fingers keep their grip.
On broad trunks such as the Great Oak, the red-eyed tree frog shortens its
climbing steps as the trunk radius grows relative to its body size.
Its planted hands also turn toward the local face of the bark, with a
gradual change in pad orientation near the join between faces.
During stance, both tree frogs turn their pad faces toward the bark within
the reach of the wrist or ankle. Their outer fingers and toes also flex or
extend toward the trunk's tapered faces while the center pads carry the
footholds. During a forward stroke, White’s hind foot rolls around the
center pad to turn the sole toward the bark. During descent, the hind foot
clears the bark at the end of swing and lowers onto its foothold. A change
in climb direction eases the raised foot down over several frames. The foot
rolls around the pad to lift its outer edge, and the fifth toe lifts at
its base. A second roll pivots around the line between the ankle and
center pad. It lifts the rounded upper surface of the fifth-toe base as
far as the other pads can keep their grip. The roll builds as the center
pad takes weight and tapers off as the trunk widens relative to the frog.
When the descent moves sideways, the
hind feet reach farther around the trunk. The sole turns more gradually
when it starts pointed away from the bark, giving the toes time to settle
as the foot takes weight. Ankle reach limits the rolls, and the foot eases
into and out of contact. Local and LAN poses use the same trunk grip.

[High-speed images of White’s tree frog climbing on cylinders, figure 1](https://eprints.gla.ac.uk/156685/7/156685.pdf#page=3) ·
[Red-eyed tree frog gripping a branch, HHMI Beautiful Biology](https://www.hhmi.org/beautifulbiology/media-detail/seeing-red) ·
[Effects of branch diameter and incline on arboreal frog locomotion](https://pubmed.ncbi.nlm.nih.gov/24006344/)

## Tree frog body profiles and resting crouches

White’s tree frog has a fuller shoulder mantle, a more continuous
head-to-back curve, and less abrupt swelling at the elbow. The hindquarters
round toward the folded haunch. The supplied White’s tree frog photograph
guided the profile and the compact posture.

The red-eyed tree frog has a shallow arc through the back, a narrower
waist, a rounded rump, and a tapered thigh that stays fuller near the hip.
The cross-sections of the two models are sculpted in the bind mesh, so the
profiles carry through walking, swimming, and jumping.

The Living_Idle clip swivels the elbow and knee bends inward toward the
crouch. Wrist and ankle rotation is compensated around the existing
contact line. All four pad targets stay on their authored paths throughout
the idle cycle.

[Western Australian Museum Green Tree Frog account and photographs](https://museum.wa.gov.au/explore/frogwatch/frogs/green-tree-frog/index.html) ·
[Australian Museum Green Tree Frog photographs and specimen scan](https://australian.museum/learn/animals/frogs/green-tree-frog/) ·
[Área de Conservación Guanacaste red-eyed tree frog photographs](https://www.acguanacaste.ac.cr/paginas-de-especies/plantas/791-phyllomedusidae/6722-agalychnis-callidryas) ·
[Ecos del Bosque red-eyed tree frog resting photographs](https://ecosdelbosque.com/fauna/agalychnis-callidryas)

Start with the two climbing-grip GLBs from commit `df53b66`.

```text
python scripts/frogs/refine_frog_body_profiles.py GRIP_GLB_DIR PROFILE_GLB_DIR
```

## Tree frog shoulder and hip attachments

White’s tree frog uses a shoulder blend shape through its Living_Idle
crouch. It distributes the compression across the medial shoulder
crease as the elbow tucks in. The correction is baked from a smoother
skin-weight field sampled in the crouch and expressed in the existing
mesh’s bind space. The throat inflation channel retains its animation.

The red-eyed tree frog has a wider transition from the chest to the
upper arm and from the flank into the upper thigh. The hidden ends of
the limb meshes sit deeper inside the torso. The local skin weights
share more of the bend across the overlapping surfaces as the forelimb
reaches and the hind leg extends.

[Manzano et al. high-speed White’s tree frog forelimb sequence](https://onlinelibrary.wiley.com/doi/10.1111/j.1469-7580.2008.00929.x) ·
[Project Anuran red-eyed tree frog branch photographs](https://biology.ed.ac.uk/sites/default/files/2024-06/Anuran%20Davis%202003.pdf#page=27)

Start with the tree frog body-profile GLBs from commit `2087ce2`.

```text
python scripts/frogs/refine_frog_attachments.py PROFILE_GLB_DIR ATTACHMENT_GLB_DIR
```

## Tree frog ankles and heels

White’s tree frog has a fuller upper calf that tapers toward the ankle
and a shallow rounded contour over the proximal foot. The red-eyed
tree frog has a narrower heel with less bunching where the calf
transitions into the elongated tarsus.

When the game places the red-eyed tree frog’s pads against bark, the
skin-support bones follow half of the solved local limb bend. The
modifier carries the authored correction into the solved pose and
chooses the nearest rotation branch through the bend.

[Western Australian Museum White’s tree frog profile](https://museum.wa.gov.au/explore/frogwatch/frogs/green-tree-frog/) ·
[EcoRegistros red-eyed tree frog climbing photograph](https://www.ecoregistros.org/site_en/imagen.php?id=590133) ·
[Comparative anuran pelvic and hindlimb anatomy](https://doi.org/10.1093/icb/icaa043)

Start with the tree frog limb-attachment GLBs from commit `8e337bf`.

```text
python scripts/frogs/refine_frog_heels.py ATTACHMENT_GLB_DIR HEEL_GLB_DIR
```

## Forefoot contours and landing brace

White’s tree frog has a fuller palm where the wrist meets the fan of
fingers. An oval cushion sits on the underside near the first finger,
and smaller cushions sit beneath the finger joints. The red-eyed tree
frog has a smoother wrist-to-palm transition and more discreet rounded
cushions along the finger shafts.

In Big_Jump the front digits spread as the frog braces on descent and
relax through recovery. The wrist and the red-eye’s central contact ray
keep their authored paths through the brace.

[White’s tree frog forelimb and hand anatomy](https://doi.org/10.1111/j.1469-7580.2008.00929.x) ·
[Duellman’s red-eyed tree frog hand description](https://kuscholarworks.ku.edu/bitstream/1808/25332/1/Duellman_NHMUK_1970.pdf#page=121) ·
[High-speed study of an arboreal frog landing on a branch](https://link.springer.com/article/10.1007/s00359-016-1069-0)

Start with the tree frog heel-profile GLBs from commit `7354ab2`.

```text
python scripts/frogs/refine_frog_forefeet.py HEEL_GLB_DIR FOREFOOT_GLB_DIR
```

## Eye retraction and the nictitating membrane

White’s tree frog retracts the eye into its socket as the lid settles.
The blink uses globe translation with only a small reduction in its
radius, and the lid follows the inward motion. The opening and
recovery still follow the authored timing, including during swallowing.

The red-eyed tree frog’s translucent nictitating membrane rises from
the lower rim. The membrane is fitted to the cornea and follows the eye
through its motion. Intermediate blend shapes keep it curved as it
passes over the pupil. Its gold reticulation is an original procedural
pattern based on the appearance of the real membrane.

[HHMI red-eyed tree frog eye and membrane macrophotographs](https://www.beautifulbiology.org/media-detail/eye-trees) ·
[Australian Museum White’s tree frog profile](https://australian.museum/learn/animals/frogs/green-tree-frog/) ·
[High-speed study of eye retraction during leopard frog swallowing](https://doi.org/10.1242/jeb.00885)

Start with the tree frog forefoot GLBs from commit `ae41ec8`.

```text
python scripts/frogs/refine_frog_eye_motion.py FOREFOOT_GLB_DIR EYE_GLB_DIR
```

## Orbital contours and the White’s eyelid

White’s original rigid eyelid patch now lines the inside of the orbit.
A fitted lower lid sweeps over the iris while the globe retracts. Ten
intermediate shapes preserve its curved surface through the blink.
The lid starts to rise before the globe pulls inward, using the
existing eyelid rotation and eye retraction tracks.

The red-eyed tree frog has a narrower orbital collar behind the
cornea. The upper cheek rises into the collar to soften the step
visible in profile. The fitted membrane and cornea still follow the
existing eye motion.

[Australian Museum Green Tree Frog photographs](https://australian.museum/learn/animals/frogs/green-tree-frog/) ·
[Hans Hillewaert’s red-eyed tree frog close-up](https://commons.wikimedia.org/wiki/File:Agalychnis_callidryas_(eye_detail).jpg)

Start with the tree frog eye-motion GLBs from commit `68b73d2`.

```text
python scripts/frogs/refine_frog_orbits.py EYE_GLB_DIR ORBIT_GLB_DIR
```

## Tree frog brow and snout profiles

White’s tree frog has a broader crown and a fleshy fold that runs back
from the eye over the eardrum. The fold rises above the ear and tapers
into the neck. The rounded muzzle, nostrils, and oral pouch share the
front of the head’s deformation.

The red-eyed tree frog’s shorter snout has a rounder leading edge and
a gentler slope from its brow. The same deformation shapes the jaw,
palate, and mouth corners so their edges track the muzzle during gape.

[Australian Green Tree Frog identification and photographs](https://www.mccallwildlifephotography.com/frogs/litoria-caerulea/) ·
[Área de Conservación Guanacaste field photographs of Agalychnis callidryas](https://www.acguanacaste.ac.cr/paginas-de-especies/plantas/791-phyllomedusidae/6722-agalychnis-callidryas)

Start with the tree frog orbital GLBs from commit `cec4f7f`.

```text
python scripts/frogs/refine_frog_head_profiles.py ORBIT_GLB_DIR HEAD_GLB_DIR
```

## Tongue strike and lower-jaw deformation

White’s tree frog rotates its tongue pad forward through the open
mouth in the three authored strike clips. The tongue shortens during
projection around its attachment to the front of the mandible. The
gape provides the direction, and the tongue joint remains the game's
aimed-tongue anchor.

The red-eyed tree frog’s lower jaw rounds out underneath as it opens.
The mouth corners flex inward between the jaw and cheek. The
existing jaw angle drives the shape keys, which return to zero at
rest. The inner oral floor sits inside the deeper jaw.

[White’s tree frog slow-motion feeding footage](https://www.youtube.com/watch?v=ajSimT9pXW4&t=21s) ·
[White’s tree frog high-speed feeding sequence in Figure 1](https://in.nau.edu/wp-content/uploads/sites/44/2018/08/Mallett-et-al.-2001-ek.pdf#page=2) ·
[Smithsonian Tropical Research Institute red-eyed tree frog feeding photograph](https://biogeodb.stri.si.edu/bioinformatics/dfm/metas/view/6111)

Start with the tree frog head-profile GLBs from commit `66d79ac`.

```text
python scripts/frogs/refine_frog_jaws.py HEAD_GLB_DIR JAW_GLB_DIR
```

### Red-eyed tree frog face shape

Field photographs of live *Agalychnis callidryas* show the eyes above the
nasal bridge in profile, rounded cheeks, and a broad snout with a blunt
leading edge. The face sculpt raises the corneas, sockets, and blinking
membranes together. It rolls the cheeks down into the snout and rounds
the leading lip. The jaw, palate, and throat share the lip deformation
through the resting, feeding, and croaking poses.

[Roberto Fernández's profile at Estación Biológica Caribe, figure 1](https://www.acguanacaste.ac.cr/paginas-de-especies/plantas/791-phyllomedusidae/6722-agalychnis-callidryas) ·
[Matt Brown's elevated front view at Braulio Carrillo](https://www.flickr.com/photos/38376251@N07/54755270400) ·
[Geoff Gallice's low three-quarter photograph](https://commons.wikimedia.org/wiki/File:Red-eyed_Tree_Frog_(Agalychnis_callidryas)_1.png)

Start with `game/assets/frogs/red_eye_original.glb` from commit `23f1f0d5`.

```text
python scripts/frogs/refine_red_eye_face_shape.py INPUT_GLB OUTPUT_GLB
```

The next pass raises a shallow rim around each nostril and curves the
lip up into the cheek just behind the eye. It rounds the junction of
the lower jaw and throat, and tucks the palate farther inside the
closed mouth. The throat's inner surface stays below the jaw's oral
floor through its opening and inflation poses.

[Hans Hillewaert's close-up from Las Horquetas](https://commons.wikimedia.org/wiki/File:Agalychnis_callidryas_(eye_detail).jpg) ·
[Field profile from Tortuguero](https://commons.wikimedia.org/wiki/File:Red-eyed_tree_frog_(Agalychnis_callidryas).jpg)

Start with `game/assets/frogs/red_eye_original.glb` from commit `47ee553b`.

```text
python scripts/frogs/refine_red_eye_jawline.py INPUT_GLB OUTPUT_GLB
```

The cheek pass seats the visible eardrum on the side of the head,
slightly below and behind the eye. A shallow skin fold runs from the
back of the eye over the disk and turns down behind it. The back of
the eyelid rim tapers into the cheek while the cornea and blinking
membrane retain their fitted shapes.

[Hans Hillewaert's eye and eardrum close-up](https://commons.wikimedia.org/wiki/File:Agalychnis_callidryas_(eye_detail).jpg) ·
[Duellman's species description](https://kuscholarworks.ku.edu/bitstream/1808/25332/1/Duellman_NHMUK_1970.pdf#page=118)

Start with `game/assets/frogs/red_eye_original.glb` from commit `f786cfa1`.

```text
python scripts/frogs/refine_red_eye_orbital_cheek.py INPUT_GLB OUTPUT_GLB
```

The brow pass rounds the ridge between each eye and nostril. The nasal
bridge is fuller ahead of the eyes, and the center of the crown slopes
more gently into the nape. The geometry tapers around the fitted eye
openings and the lip.

[Bernard Gagnon's live frog profile from Horquetas de Sarapiquí](https://commons.wikimedia.org/wiki/File:Red-eyed_tree_frog_in_Costa_Rica_01.jpg) ·
[Duellman's description of the head and snout](https://kuscholarworks.ku.edu/bitstream/1808/25332/1/Duellman_NHMUK_1970.pdf#page=118)

Start with `game/assets/frogs/red_eye_original.glb` from commit `c79b8977`.

```text
python scripts/frogs/refine_red_eye_brow.py INPUT_GLB OUTPUT_GLB
```

The chin pass rounds the underside of the lower jaw and seats the thin
lower lip inside the upper one. The front of the throat sac tucks
behind the chin, and the palate follows the inward curve of the lip.
The jaw and throat use the sculpt in the base mesh and through their
existing feeding and inflation shapes.

[Geoff Gallice's low-angle photograph of a live red-eyed tree frog](https://commons.wikimedia.org/wiki/File:Red-eyed_Tree_Frog_(Agalychnis_callidryas)_3.jpg)

Start with `game/assets/frogs/red_eye_original.glb` from commit `cd9270cf`.

```text
python scripts/frogs/refine_red_eye_chin.py INPUT_GLB OUTPUT_GLB
```

The nostril pass brings the two openings closer to the center of the
snout. The skin around each opening rises into a clearer rim while the
center stays recessed. The original pigment follows the moved mesh.

[Marco Anfossi's head-on photograph from Costa Rica](https://www.nationalgeographic.com/photo-of-the-day/photo/costa-rica-tree-frog) ·
[Matt Brown's elevated front view at Braulio Carrillo](https://www.flickr.com/photos/38376251@N07/54755270400) ·
[Anthony Baloyes's close profile from Las Quebradas](https://www.ecoregistros.org/site/imagen.php?id=590133)

Start with `game/assets/frogs/red_eye_original.glb` from commit `2eb83ea6`.

```text
python scripts/frogs/refine_red_eye_nares.py INPUT_GLB OUTPUT_GLB
```

The nose-height pass raises both nostril openings and their recessed
surfaces on a fuller upper snout. In profile the raised nose projects
slightly forward and rolls down into the leading lip. The openings
keep the spacing established by the preceding face pass.

[Bernard Gagnon's profile in Horquetas de Sarapiquí](https://commons.wikimedia.org/wiki/File:Red-eyed_tree_frog_in_Costa_Rica_01.jpg) ·
[Anthony Baloyes's profile of a wild frog at Las Quebradas](https://www.ecoregistros.org/site/imagen.php?id=590133)

Start with `game/assets/frogs/red_eye_original.glb` from commit `8f05bf17`.

```text
python scripts/frogs/refine_red_eye_nose_height.py INPUT_GLB OUTPUT_GLB
```

The lower-orbit pass rounds the cheek under both eyes and tapers the
lower eyelid shoulder into it. The cheek has less projection directly
below the iris, exposing more of its rounded lower edge. The cornea
and moving eyelid keep their existing positions and animation.

[Bernard Gagnon's profile in Horquetas de Sarapiquí](https://commons.wikimedia.org/wiki/File:Red-eyed_tree_frog_in_Costa_Rica_01.jpg) ·
[Hans Hillewaert's live eye detail](https://commons.wikimedia.org/wiki/File:Agalychnis_callidryas_(eye_detail).jpg) ·
[Anthony Baloyes's close profile from Las Quebradas](https://www.ecoregistros.org/site/imagen.php?id=590133)

Start with `game/assets/frogs/red_eye_original.glb` from commit `44acf933`.

```text
python scripts/frogs/refine_red_eye_lower_orbit.py INPUT_GLB OUTPUT_GLB
```

The skin bake adds fine surface grain and leaf-green mottling to the
red-eyed tree frog. The trunk and head grain follows the 3D mesh through
the snout and cheek UVs. The blue and cream flank bars and orange toes
carry their own tone variation. Separate normal and roughness maps
control the fine relief and the way highlights break up under moving light.

[Bernard Gagnon's profile in Horquetas de Sarapiquí](https://commons.wikimedia.org/wiki/File:Red-eyed_tree_frog_in_Costa_Rica_01.jpg) ·
[Hans Hillewaert's eye and cheek close-up](https://commons.wikimedia.org/wiki/File:Agalychnis_callidryas_(eye_detail).jpg) ·
[Anthony Baloyes's close profile at Las Quebradas](https://www.ecoregistros.org/site/imagen.php?id=590133) ·
[Smithsonian Tropical Research Institute species account](https://panamabiota.org/portal/taxa/index.php?clid=0&taxauthid=1&tid=10678)

Start with `game/assets/frogs/red_eye_original.glb` from commit `2ec78bf3`.
The offscreen bake uses Python with NumPy, Pillow, SciPy and ModernGL.
The reference photographs guide the authored texture maps.

```text
python scripts/frogs/refine_red_eye_skin.py INPUT_GLB OUTPUT_GLB
```

The nostril direction pass turns the rims and recesses toward the tip
of the snout. The openings keep their spacing and sit high on the nose
with enough forward exposure to read in a level front view. The updated
skin pigment follows the sculpted openings.

[Marco Anfossi's head-on photograph](https://www.nationalgeographic.com/photo-of-the-day/photo/costa-rica-tree-frog) ·
[Matt Brown's elevated front view at Braulio Carrillo](https://www.flickr.com/photos/38376251@N07/54755270400) ·
[Bernard Gagnon's side profile in Horquetas de Sarapiquí](https://commons.wikimedia.org/wiki/File:Red-eyed_tree_frog_in_Costa_Rica_01.jpg)

Start with `game/assets/frogs/red_eye_original.glb` from commit `116744c0`.

```text
python scripts/frogs/refine_red_eye_naris_direction.py INPUT_GLB OUTPUT_GLB
```

The muzzle-length pass extends the snout, mouth line, and rounded chin
forward together. The palate, oral floor, and lower-lip morphs follow
the longer jaw. The smaller rims sit nearly flush with the snout,
and the shallow openings face slightly downward.

[Bernard Gagnon's side profile in Horquetas de Sarapiquí](https://commons.wikimedia.org/wiki/File:Red-eyed_tree_frog_in_Costa_Rica_01.jpg) ·
[Anthony Baloyes's close profile at Las Quebradas](https://www.ecoregistros.org/site/imagen.php?id=590133) ·
[Marco Anfossi's head-on photograph](https://www.nationalgeographic.com/photo-of-the-day/photo/costa-rica-tree-frog)

Start with `game/assets/frogs/red_eye_original.glb` from commit `57877358`.

```text
python scripts/frogs/refine_red_eye_muzzle_length.py INPUT_GLB OUTPUT_GLB
```

The eye-height pass raises both eyes and their blinking membranes by
2.9 mm relative to the mouth line. The skin around each socket follows
the higher eye into the brow. A thin lower lid meets a more gently
sloping cheek, with the greatest relief immediately around the eye.

[Bernard Gagnon's profile in Horquetas de Sarapiquí](https://commons.wikimedia.org/wiki/File:Red-eyed_tree_frog_in_Costa_Rica_01.jpg) ·
[Hans Hillewaert's eye and lower eyelid close-up](https://commons.wikimedia.org/wiki/File:Agalychnis_callidryas_(eye_detail).jpg) ·
[Anthony Baloyes's close profile in Las Quebradas](https://www.ecoregistros.org/site/imagen.php?id=590133)

Start with `game/assets/frogs/red_eye_original.glb` from commit `44c395c0`.

```text
python scripts/frogs/refine_red_eye_eye_height.py INPUT_GLB OUTPUT_GLB
```

The pebbled-skin pass adds closely spaced rounded bumps over the
snout, cheeks and eyelid skin. The back and limbs carry lower relief.
The normal and roughness maps make highlights break over the raised
crowns as the lighting moves. The grain follows the face and the
curved limbs through their UVs. The supplied macro and full-body
photographs guided the scale and regional strength of the grain.

[Hans Hillewaert's live eye and cheek detail](https://commons.wikimedia.org/wiki/File:Agalychnis_callidryas_(eye_detail).jpg) ·
[Área de Conservación Guanacaste species field photographs](https://www.acguanacaste.ac.cr/paginas-de-especies/plantas/791-phyllomedusidae/6722-agalychnis-callidryas)

Start with `game/assets/frogs/red_eye_original.glb` from commit `1609ad1f`.
The offscreen bake uses Python with NumPy, Pillow, SciPy and ModernGL.

```text
python scripts/frogs/refine_red_eye_pebbles.py INPUT_GLB OUTPUT_GLB
```

The snout-slope pass adds 4.3 mm to the tip and carries the upper
surface down from the brow through the shallow nostril recesses.
The cheek draws inward in a narrow strip above the mouth line.
The upper and lower lip and the oral floor follow the same stretch
through the existing jaw motion.

[Anthony Baloyes's live side view at Las Quebradas](https://www.ecoregistros.org/site/imagen.php?id=590133) ·
[Bernard Gagnon's profile in Horquetas de Sarapiquí](https://commons.wikimedia.org/wiki/File:Red-eyed_tree_frog_in_Costa_Rica_01.jpg) ·
[Live frog profile from Tortuguero](https://commons.wikimedia.org/wiki/File:Red-eyed_tree_frog_(Agalychnis_callidryas).jpg)

Start with `game/assets/frogs/red_eye_original.glb` from commit `fe892f43`.

```text
python scripts/frogs/refine_red_eye_snout_slope.py INPUT_GLB OUTPUT_GLB
```

The mouth pass shapes a shallow muzzle with a narrow, squared tip and
draws both lips inward at the sides. The chin tapers into a single lip
line, with the front of the throat fitted under the chin. Padding the
nose-to-rump texture axis keeps the far end of the map from bleeding
into the middle of the upper lip.

A compact, rounded mound behind each eye joins the shallow tympanic
disk. The blinking membrane uses larger translucent windows and wider
gold strands, guided by the supplied close-up of a partly closed eye.

[Bernard Gagnon's live profile](https://commons.wikimedia.org/wiki/File:Red-eyed_tree_frog_in_Costa_Rica_01.jpg) ·
[Stephanie LeBlanc's three-quarter view at La Paz](https://unsplash.com/photos/JLMEZxBcXCU) ·
[Eric De Vries's live profile near Jacó](https://commons.wikimedia.org/wiki/File:Red_eyed_tree_frog.jpg) ·
[Hans Hillewaert's eye and cheek detail](https://commons.wikimedia.org/wiki/File:Agalychnis_callidryas_(eye_detail).jpg) ·
[Igor Siwanowicz's blink detail](https://www.beautifulbiology.org/media-detail/eye-trees)

Start with the original red-eyed tree frog GLB from commit `e9b4a499`.
The sculpt and texture bake use Python with NumPy, SciPy, and Pillow.

```text
python scripts/frogs/refine_red_eye_blink_and_contour.py INPUT_GLB OUTPUT_GLB
```

The center of the upper lip uses a planar texture island. The closed
end of the muzzle loft originally sampled one column of the trunk
texture across its whole front, which stretched the skin grain. The
new island samples the same procedural pebble field as the adjacent
skin. It uses the existing lip triangles and skin weights.

Start with the original red-eyed tree frog GLB from the toe and
folded-rest commit `9fd0aeb0`.

```text
python scripts/frogs/refine_red_eye_lip_uv.py INPUT_GLB OUTPUT_GLB
```

The front of the snout is taller, with a short, slightly squared tip
and rounded corners. Above the lip, the cheek curves inward into the
side of the nose. Behind each eye the orbital shoulder turns into the
head over a shorter distance. The center-lip UV seam stays welded
through the shape change.

Live footage guided the profile and cheek contours at [3:09](https://www.youtube.com/watch?v=U135TuhzKMg&t=189s)
and [6:08](https://www.youtube.com/watch?v=U135TuhzKMg&t=368s). The rear
three-quarter view at [4:36](https://www.youtube.com/watch?v=U135TuhzKMg&t=276s)
shows the tighter join behind the eyes. The supplied low-poly red-eyed
tree frog helped compare the nose tip and cheek contours against those
views. The two supplied green tree frog scans also show how the cheeks
turn into the mouth edge.

[Bernard Gagnon's live profile](https://commons.wikimedia.org/wiki/File:Red-eyed_tree_frog_in_Costa_Rica_01.jpg) ·
[Hans Hillewaert's eye and cheek detail](https://commons.wikimedia.org/wiki/File:Agalychnis_callidryas_(eye_detail).jpg)

Start with the original red-eyed tree frog GLB from the center-lip UV
commit `f77ef094`.

```text
python scripts/frogs/refine_red_eye_sculpt.py INPUT_GLB OUTPUT_GLB
```

The cheek hollow in front of each eye is shallower and blends into the
side of the snout, with a slight tuck directly above the lip. The nasal
openings are less flattened, and the brow of skin over each recess sits
lower on the forward slope. The close-ups at
[3:09](https://www.youtube.com/watch?v=U135TuhzKMg&t=189s) and
[5:31](https://www.youtube.com/watch?v=U135TuhzKMg&t=331s) guided the
cheek and nostril shapes, and the supplied low-poly red-eyed tree frog
provided a second view of the snout from the front.

Start with the original red-eyed tree frog GLB from commit `2d6bb6e9`.

```text
python scripts/frogs/refine_red_eye_face_contour.py INPUT_GLB OUTPUT_GLB
```

The cheek now blends into the side of the nose and tucks in just above
the lip. The upper anchors of the flexible mouth corners sit below the
outer cheek skin, so the edges of those meshes stay inside the closed
mouth silhouette. Behind the eyes, the socket and brow turn into the
head over a shorter curve. The profile at
[3:09](https://www.youtube.com/watch?v=U135TuhzKMg&t=189s), the rear
view at [4:36](https://www.youtube.com/watch?v=U135TuhzKMg&t=276s), and
the supplied tree frog models guided those transitions.

Start with the original red-eyed tree frog GLB from commit `3c91d808`.

```text
python scripts/frogs/refine_red_eye_cheek_orbit.py INPUT_GLB OUTPUT_GLB
```

## Red-eyed tree frog toes and folded rest

The forefeet have four distinct digit lengths and the hind feet have
five. The innermost digits are shorter, with forefinger three and hind
toe four reaching farthest. The pads keep their shape and the webbing
follows the resized shafts through their existing bend joints. The
user's underside photographs guided the relative lengths.

After six quiet seconds on nearly level land, the red-eyed tree frog
settles its belly, gathers both sets of toes beneath it, folds the thighs
and shins alongside the flanks, and closes its upper eyelids. The limbs
cover the pads and most flank markings from above. The foot pads seat
against the support plane as the fold settles. Movement and other
activities return the frog to an open pose.

[Bernard Dupont's photo of a resting red-eyed tree frog](https://commons.wikimedia.org/wiki/File:Red-eyed_Tree_Frog_(Agalychnis_callidryas)_sleeping_..._(52372824366).jpg) ·
[Wildlife Conservation Society's resting and active color reference](https://blog.wcs.org/photo/2020/11/30/living-color-red-eyed-tree-frog-amphbian/)

Start with the original red-eyed tree frog GLB from commit `6bbaf3d1`.

```text
python scripts/frogs/refine_red_eye_rest.py INPUT_GLB OUTPUT_GLB
```

## Red-eyed tree frog body and joint placement

The shoulder and hip pivots sit farther inside the torso. The elbows
and knees follow their revised pivots with the original bone lengths.
The back arch and rump blend into the flank, and the shins settle lower
alongside the body at the end of folded rest. The animation retarget
keeps the original pad paths, with a small shoulder or hip shift at
full extension where needed to reach them.

The [rear three-quarter clip at 4:36](https://www.youtube.com/watch?v=U135TuhzKMg&t=276s)
shows the shoulder and back in extension, and the
[perched view at 6:08](https://www.youtube.com/watch?v=U135TuhzKMg&t=368s)
shows how the folded thigh sits along the flank. The supplied underside
photos guided the folded knee position. The supplied low-poly red-eyed
tree frog provided a second check on shoulder and hip placement.

[Hans Hillewaert's dorsal photograph](https://commons.wikimedia.org/wiki/File:Agalychnis_callidryas_(dorsal).jpg) ·
[Stephanie LeBlanc's perched photograph](https://unsplash.com/photos/JLMEZxBcXCU)

Start with the video-guided red-eyed tree frog GLB from commit `ed5672de`.

```text
python scripts/frogs/refine_red_eye_body_joints.py INPUT_GLB OUTPUT_GLB
```

## Tree frog touchdown and recovery

The sampled `Big_Jump` clip reaches with the forefeet on descent.
At the gameplay brace phase, the central pair of pads on each
forefoot holds its position relative to the rig. The elbows flex
while the shoulders and chest settle, then the forefeet release
into the recovery pose. The solver retains the existing upper-arm
and forearm lengths. The red-eye's outer pads receive a small lift
as the brace releases.

The times and displacements are authored for the game's level
landing pose. High-speed footage of an Amazon milk frog reaching
for a branch provides the pad-contact reference. The forelimb
cushioning sequence uses comparative observations of level landings.

[Manzano et al. forelimb and hand movements in White’s tree frogs](https://doi.org/10.1111/j.1469-7580.2008.00929.x) ·
[Bijma et al. high-speed branch landing, supplementary video 5](https://link.springer.com/article/10.1007/s00359-016-1069-0) ·
[Nauwelaerts and Aerts on take-off and landing forces](https://repository.uantwerpen.be/docman/irua/3d1fd8/4569.pdf)

Start with the tree frog feeding-mechanics GLBs from commit `600a378`.

```text
python scripts/frogs/refine_frog_landings.py JAW_GLB_DIR LANDING_GLB_DIR
```

## Hind-leg tuck and rear pad contact

White’s tree frog carries its rear pads above the level landing
plane through forefoot touchdown. Its knees have room to finish
folding as the rear pads come down into the crouch. The red-eyed
tree frog turns its knees outward through the tightest part of
the ankle fold, then sets its rear pads into the standing pose
earlier in the recovery.

The hind-leg solver preserves the upper and lower leg lengths
and uses the standing positions of the central rear pads as the
endpoints. The front and rear contacts are timed in the same
`Big_Jump` clip.

[Leopard frog hind-limb flexion during hopping and landing](https://onlinelibrary.wiley.com/doi/abs/10.1002/%28SICI%291097-4687%28199610%29230%3A1%3C1%3A%3AAID-JMOR1%3E3.0.CO%3B2-N) ·
[Bijma et al. Amazon milk frog branch landing, supplementary video 4](https://link.springer.com/article/10.1007/s00359-016-1069-0)

Start with the tree frog forelimb landing GLBs from commit `788957f`.

```text
python scripts/frogs/refine_frog_hind_recovery.py LANDING_GLB_DIR HIND_GLB_DIR
```

## Crouch and takeoff

During the loaded part of `Big_Jump`, the forefeet support the
crouch and then lift as the pelvis rises and travels forward.
The rear pads stay over their standing contact points until
the end of push-off. The heels rise during the push and the
red-eyed tree frog flexes its distal toe joints to keep the
broad pad faces level. The hind legs release into the airborne
extension as the clip passes the game's launch pose at 20%.

The red-eyed tree frog footage shows rear pad contact and
release on a leaf. The White’s tree frog takeoff uses the
sequence visible in high-speed footage of Cuban tree frogs,
adapted to White’s broader stance and the game's level surface.

[Red-eyed tree frog slow-motion takeoff](https://www.youtube.com/watch?v=5SIgsyBBRo0&t=50s) ·
[Astley et al. high-speed tree frog takeoff sequence, Figure 1](https://blogs.uakron.edu/astleylab/wp-content/uploads/sites/1471/2018/10/Astley-et-al-2015-Robust-jumping-performance-and-elastic-energy-recovery-from-compliant-perches-in-tree-frogs.pdf#page=3)

Start with the tree frog hind-leg recovery GLBs from commit `a4a8ba3`.

```text
python scripts/frogs/refine_frog_takeoff.py HIND_GLB_DIR TAKEOFF_GLB_DIR
```

## Forelimb reach and hind-leg tuck in flight

White’s tree frog sweeps its forearms and fingers forward over a
longer part of the descent. Its compact tuck opens progressively
into the brace. The red-eyed tree frog reaches forward as the
knees and long rear feet start to fold after the apex. Its legs
retain full extension at the apex and rejoin the existing rig
pose by the time the front pads touch down.

The timing is adapted for the game's level jump from high-speed
footage of the red-eyed tree frog's launch and the Amazon milk
frog's forward reach toward a branch. The retiming applies to
limb rotations in `Big_Jump`.

[Red-eyed tree frog launch footage](https://www.youtube.com/watch?v=5SIgsyBBRo0&t=56s) ·
[Bijma et al. forward-reaching Amazon milk frog, supplementary video 5](https://link.springer.com/article/10.1007/s00359-016-1069-0)

Start with the tree frog takeoff GLBs from commit `b93052c`.

```text
python scripts/frogs/refine_frog_flight.py TAKEOFF_GLB_DIR FLIGHT_GLB_DIR
```

## Walking wrist and finger motion

During `Slow_Walk`, the forefoot modifier flexes the wrist in the
first half of the swing and opens it before contact. White’s tree
frog also draws the outer fingers inward and bends the knuckles as
the hand passes under the shoulder. The red-eyed tree frog layers
the wrist motion onto the finger movement in its existing clip.

The timing comes from high-speed recordings of White’s tree frog
walking on a narrow perch. The level-ground motion gives the
folded pads extra clearance during the swing and uses the
original contact positions. Forward, backward, and remote walking
use the same stride phase to time the motion.

[Manzano et al. high-speed White’s tree frog hand sequence, Figure 5](https://onlinelibrary.wiley.com/doi/pdfdirect/10.1111/j.1469-7580.2008.00929.x#page=7)

### Foot placement on branches

As a locally controlled tree frog steps down from a trunk or walks along
a branch, its central toe pads look for support on the curved bark. A
wide foot placement moves inward across the branch when it needs a
foothold. The wrist or ankle turns the planted pad toward the bark
within the reach of the limb.

Once the center pad lands, the articulated outer digits flex or extend
independently to follow the curvature at each pad. White’s fingers have a
smaller range of closure. The correction fades as the foot leaves the
branch, and the center digit continues to carry the limb target.

[White’s tree frog filmed walking on a narrow dowel, figure 5](https://pmc.ncbi.nlm.nih.gov/articles/PMC2732040/#fig05) ·
[HHMI photographs of a red-eyed tree frog gripping a branch](https://www.beautifulbiology.org/media-detail/seeing-red)

## Standing contacts during resizing

As a standing tree frog changes size, each contact is checked
against the reach of its own shoulder or hip chain. The check
includes the offset from the wrist or ankle to the pad. When the
shrinking limb can no longer reach its old contact, the modifier
probes the surface beneath its resting foot position and settles
the pad onto the new contact.

## Swimming kick and recovery

The hind toes spread as both tree frogs kick and draw together
into the glide and recovery. White’s tree frog turns its hind
feet edge-on as they travel forward. The red-eyed tree frog
tilts its soles across the early power stroke, then rotates them
aft as the legs extend. The clip retains its duration and the
game's existing glide timing.

The foot sequence adapts the filmed leopard frog kick to the
two tree frog rigs. [Johansson and Lauder high-speed kick sequence, Figure 2](https://bpb-us-e1.wpmucdn.com/sites.harvard.edu/dist/6/58/files/2022/03/Johansson.Lauder.2004.pdf#page=4)

Start with the tree frog GLBs from commit `7e89186`.

```text
python scripts/frogs/refine_frog_swim.py FLIGHT_GLB_DIR SWIM_GLB_DIR
```
