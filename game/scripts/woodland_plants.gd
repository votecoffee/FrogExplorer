extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const WetlandPlants = preload("res://scripts/woodland_wetland_plants.gd")
const MeadowHeads = preload("res://scripts/woodland_meadow_heads.gd")
const SwaleFlowers = preload("res://scripts/woodland_swale_flowers.gd")
const SummitPlants = preload("res://scripts/woodland_summit_plants.gd")
const FenFlowers = preload("res://scripts/woodland_fen_flowers.gd")
const BRANCH_SPRAYS = preload("res://assets/woodland/branch_sprays.png")
static var _mipmapped_crown: Texture2D
static var _plant_templates: Dictionary[Vector2i, ArrayMesh] = {}
const FERN := &"ChristmasFern"
const BLUEBERRY := &"LowbushBlueberry"
const CABBAGE := &"SkunkCabbage"
const SEDGE := &"TussockSedge"
const CRAWES_SEDGE := &"CrawesSedge"
const CATTAIL := &"BroadleafCattail"
const IRIS := &"NorthernBlueFlag"
const DRY_SEDGE := &"PennsylvaniaSedge"
const MAYAPPLE := &"Mayapple"
const MARIGOLD := &"MarshMarigold"
const CARDINAL := &"CardinalFlower"
const TRILLIUM := &"WhiteTrillium"
const GINGER := &"WildGinger"
const SENSITIVE_FERN := &"SensitiveFern"
const JEWELWEED := &"SpottedJewelweed"
const ASTER := &"NewEnglandAster"
const WHITE_ASTER := &"FlatToppedWhiteAster"
const DOGWOOD := &"RedOsierDogwood"
const SPICEBUSH := &"NorthernSpicebush"
const STRAWBERRY := &"WildStrawberry"
const PARTRIDGEBERRY := &"Partridgeberry"
const PICKEREL := &"Pickerelweed"
const SPATTERDOCK := &"Spatterdock"
const WATERSHIELD := &"Watershield"
const CELERY := &"WildCelery"
const ARROWHEAD := &"BroadleafArrowhead"
const DUCKWEED := &"CommonDuckweed"
const BUR_REED := &"GiantBurReed"
const STARGRASS := &"WaterStargrass"
const PONDWEED := &"LargeLeafPondweed"
const WATERWEED := &"CommonWaterweed"
const COONTAIL := &"Coontail"
const BULRUSH := &"SoftstemBulrush"
const WATER_PLANTAIN := &"NorthernWaterPlantain"
const WATER_MARIGOLD := &"BecksWaterMarigold"
const JACK_IN_PULPIT := &"JackInThePulpit"
const CHOKEBERRY := &"BlackChokeberry"
const SCOURING_RUSH := &"ScouringRush"
const WATER_WILLOW := &"AmericanWaterWillow"
const LITTLE_BLUESTEM := &"LittleBluestem"
const BOTTLEBRUSH_GRASS := &"BottlebrushGrass"
const WOODSORREL := &"MountainWoodsorrel"
const ROCK_POLYPODY := &"RockPolypody"
const BLUEBEAD_LILY := &"BluebeadLily"
const INTERMEDIATE_FERN := &"IntermediateWoodFern"
const CANADA_MAYFLOWER := &"CanadaMayflower"
const PAINTED_TRILLIUM := &"PaintedTrillium"
const CINNAMON_FERN := &"CinnamonFern"
const PIPEWORT := &"NorthernPipewort"
const PIPEWORT_SCAPE_HEIGHT := .35
const COMMON_MILKWEED := &"CommonMilkweed"
const BUTTERFLY_WEED := &"ButterflyWeed"
const VIRGINIA_MOUNTAIN_MINT := &"VirginiaMountainMint"
const WHITE_TURTLEHEAD := &"WhiteTurtlehead"
const BUNCHBERRY := &"Bunchberry"
const MOUNTAIN_SANDWORT := &"MountainSandwort"
const TOOTHED_CINQUEFOIL := &"ThreeToothedCinquefoil"
const BOG_BILBERRY := &"BogBilberry"
const KALMS_LOBELIA := &"KalmsLobelia"
const SMALL_WHITE_SLIPPER := &"SmallWhiteLadysSlipper"
const FEN_PARNASSIA := &"FenGrassOfParnassus"
const SPOTTED_JOE_PYE := &"SpottedJoePyeWeed"
const BUTTONBUSH := &"CommonButtonbush"
const WILD_BERGAMOT := &"WildBergamot"
const BONESET := &"CommonBoneset"
const PRAIRIE_DROPSEED := &"PrairieDropseed"
const SMOOTH_ASTER := &"SmoothBlueAster"
const HAREBELL := &"Harebell"
const RED_TRILLIUM := &"RedTrillium"
const SHOWY_SLIPPER := &"ShowyLadysSlipper"
const RAMS_HEAD_SLIPPER := &"RamsHeadLadysSlipper"
const FEN_FLOWERS := [KALMS_LOBELIA,SMALL_WHITE_SLIPPER,FEN_PARNASSIA,SHOWY_SLIPPER]
const BEACHGRASS := &"AmericanBeachgrass"
const RIPARIAN_SPECIES := [SCOURING_RUSH,WATER_WILLOW]
const BASE_UNDERSTORY := [FERN,BLUEBERRY,CABBAGE,SEDGE,CATTAIL,IRIS,DRY_SEDGE,MAYAPPLE,MARIGOLD,CARDINAL]
const REGIONAL_UNDERSTORY := [TRILLIUM,GINGER,SENSITIVE_FERN,JEWELWEED,ASTER,DOGWOOD]
const CREEPING_SPECIES := [STRAWBERRY,PARTRIDGEBERRY]
const COLONY_SPECIES := REGIONAL_UNDERSTORY+CREEPING_SPECIES+[SPICEBUSH]
const SPECIES := BASE_UNDERSTORY+COLONY_SPECIES
const AQUATIC_DEPTHS := {PICKEREL:.22,CELERY:.79,ARROWHEAD:.14}
const REGIONAL_AQUATIC_SPECIES := [BUR_REED,STARGRASS,PONDWEED,WATERWEED,COONTAIL]
const EMERGENT_SPECIES := [BULRUSH,WATER_PLANTAIN]
const BASE_AQUATIC_SPECIES := [PICKEREL,SPATTERDOCK,CELERY,ARROWHEAD,DUCKWEED]+REGIONAL_AQUATIC_SPECIES
const AQUATIC_SPECIES := BASE_AQUATIC_SPECIES+EMERGENT_SPECIES+[WATER_MARIGOLD]
const AQUATIC_VARIANTS := EMERGENT_SPECIES+[SPATTERDOCK,DUCKWEED,PONDWEED,WATER_MARIGOLD,PICKEREL,ARROWHEAD,STARGRASS,WATERWEED,COONTAIL,CELERY,BUR_REED,PIPEWORT,WATERSHIELD]
const SWALE_SPECIES := [VIRGINIA_MOUNTAIN_MINT,WHITE_TURTLEHEAD]
const MEADOW_SPECIES := [LITTLE_BLUESTEM,COMMON_MILKWEED,BUTTERFLY_WEED]+SWALE_SPECIES
const VARIED_SPECIES := [FERN,BLUEBERRY,CABBAGE,IRIS,DRY_SEDGE,MAYAPPLE,MARIGOLD,CARDINAL,TRILLIUM,
 GINGER,SENSITIVE_FERN,JEWELWEED,DOGWOOD,ASTER,WHITE_ASTER]+MEADOW_SPECIES+CREEPING_SPECIES+[SPICEBUSH,BEACHGRASS,BUNCHBERRY,MOUNTAIN_SANDWORT,TOOTHED_CINQUEFOIL,BOG_BILBERRY,BOTTLEBRUSH_GRASS,WOODSORREL,ROCK_POLYPODY,BLUEBEAD_LILY,INTERMEDIATE_FERN,CANADA_MAYFLOWER,PAINTED_TRILLIUM,CINNAMON_FERN,SPOTTED_JOE_PYE,BUTTONBUSH,WILD_BERGAMOT,BONESET,PRAIRIE_DROPSEED,SMOOTH_ASTER,HAREBELL,RED_TRILLIUM,RAMS_HEAD_SLIPPER]
# Patch radius, minimum elevation above the water, and maximum elevation.
const UNDERSTORY_HABITAT := {
 TRILLIUM:Vector3(.49,.085,2.5), GINGER:Vector3(.42,.085,2.5),
 SENSITIVE_FERN:Vector3(.43,.055,.44), JEWELWEED:Vector3(.49,.052,.455),
 ASTER:Vector3(.58,.115,2.5), DOGWOOD:Vector3(.58,.128,.65),
 STRAWBERRY:Vector3(.62,.098,5.0), PARTRIDGEBERRY:Vector3(.54,.14,4.0),
 SPICEBUSH:Vector3(1.15,.10,3.15)
}
const SPATTERDOCK_STEM_DEPTH := .92
const WATERSHIELD_STEM_DEPTH := .90
const STARGRASS_STEM_DEPTH := .72
const PONDWEED_STEM_DEPTH := 1.04
const WATER_MARIGOLD_STEM_DEPTH := .68
const CELERY_STEM_DEPTH := .79
const SURFACE_STEM_DEPTHS := {SPATTERDOCK:SPATTERDOCK_STEM_DEPTH,STARGRASS:STARGRASS_STEM_DEPTH,
 PONDWEED:PONDWEED_STEM_DEPTH,WATER_MARIGOLD:WATER_MARIGOLD_STEM_DEPTH,CELERY:CELERY_STEM_DEPTH}
const SUBMERGED_HEIGHTS := {WATERWEED:.55,COONTAIL:.64}
const COONTAIL_BED_CLEARANCE := .12
const COONTAIL_RADIUS := .34
const SHORE_PLANT_RADII := {SPATTERDOCK:.40,BUR_REED:.40,STARGRASS:.24,PONDWEED:.38,
 BULRUSH:.28,WATER_PLANTAIN:.30,WATER_MARIGOLD:.23,CELERY:.25}
const DUCKWEED_PATCH_RADIUS := .145
# Fronds ride a little above the rendered water surface. Roots hang below it.
const DUCKWEED_FROND_HEIGHT := .00135
const SOIL_TONE := Color(.165,.115,.073)
const CARDINAL_LEAF := [
 Vector2(0,0),Vector2(.40,.12),Vector2(.61,.21),Vector2(.56,.26),Vector2(.93,.34),
 Vector2(.82,.38),Vector2(1.0,.45),Vector2(.86,.49),Vector2(.92,.57),Vector2(.71,.59),
 Vector2(.73,.67),Vector2(.49,.69),Vector2(.54,.76),Vector2(.29,.80),Vector2(.29,.87),Vector2(0,1),
 Vector2(-.23,.87),Vector2(-.30,.80),Vector2(-.39,.77),Vector2(-.47,.69),Vector2(-.62,.66),
 Vector2(-.64,.59),Vector2(-.80,.56),Vector2(-.84,.48),Vector2(-.96,.45),Vector2(-.84,.38),
 Vector2(-.91,.33),Vector2(-.61,.26),Vector2(-.64,.21),Vector2(-.38,.12)
]
const FERN_PINNA := [
 Vector2(0,0),Vector2(-.56,.15),Vector2(-.81,.235),Vector2(-.76,.27),
 Vector2(-1,.35),Vector2(-.86,.41),Vector2(-.99,.48),Vector2(-.84,.53),
 Vector2(-.88,.60),Vector2(-.70,.65),Vector2(-.70,.71),Vector2(-.50,.76),
 Vector2(-.44,.82),Vector2(-.23,.91),Vector2(0,1),Vector2(.26,.90),
 Vector2(.36,.85),Vector2(.47,.80),Vector2(.53,.77),Vector2(.67,.70),
 Vector2(.58,.68),Vector2(.77,.59),Vector2(.67,.56),Vector2(.81,.47),
 Vector2(.70,.43),Vector2(.83,.35),Vector2(.70,.30),Vector2(.91,.22),
 Vector2(1.55,.125),Vector2(1.29,.066),Vector2(.64,.032)
]
# Fine teeth sit above the tapered base of each narrow, alternate blade.
const BLUEBERRY_LEAF := [
 Vector2(0,0),Vector2(-.43,.10),Vector2(-.73,.21),Vector2(-.77,.27),
 Vector2(-.89,.31),Vector2(-.84,.36),Vector2(-.98,.40),Vector2(-.91,.45),
 Vector2(-1,.49),Vector2(-.90,.54),Vector2(-.95,.58),Vector2(-.83,.63),
 Vector2(-.85,.67),Vector2(-.71,.71),Vector2(-.70,.75),Vector2(-.55,.79),
 Vector2(-.53,.83),Vector2(-.31,.90),Vector2(0,1),Vector2(.31,.90),
 Vector2(.52,.84),Vector2(.54,.80),Vector2(.70,.76),Vector2(.69,.72),
 Vector2(.84,.68),Vector2(.82,.64),Vector2(.94,.59),Vector2(.89,.55),
 Vector2(.99,.50),Vector2(.90,.46),Vector2(.98,.41),Vector2(.84,.37),
 Vector2(.90,.32),Vector2(.77,.28),Vector2(.71,.21),Vector2(.43,.10)
]
const BLUEBERRY_BELL_UV := -1.32
const BLUEBERRY_FRUIT_UV := Forms.BERRY_BLOOM_UV
# The middle tooth is shorter than the flanking teeth on Virginia strawberry.
const STRAWBERRY_LEAF := [
 Vector2(0,0),Vector2(-.46,.15),Vector2(-.69,.265),Vector2(-.55,.29),
 Vector2(-.85,.395),Vector2(-.72,.42),Vector2(-.97,.52),Vector2(-.83,.55),
 Vector2(-1.0,.645),Vector2(-.87,.655),Vector2(-.94,.758),Vector2(-.78,.75),
 Vector2(-.76,.866),Vector2(-.64,.823),Vector2(-.55,.958),Vector2(-.41,.893),
 Vector2(-.28,1.0),Vector2(-.16,.899),Vector2(0,.952),Vector2(.14,.897),
 Vector2(.275,.992),Vector2(.40,.881),Vector2(.54,.942),Vector2(.62,.824),
 Vector2(.76,.863),Vector2(.75,.757),Vector2(.94,.771),Vector2(.821,.66),
 Vector2(1.0,.654),Vector2(.856,.556),Vector2(.97,.535),Vector2(.76,.446),
 Vector2(.843,.411),Vector2(.562,.30),Vector2(.686,.273),Vector2(.44,.15)
]
const STRAWBERRY_FRUIT_UV := -1.36
const STRAWBERRY_NODE := Color("#8a5c4e")
const STRAWBERRY_PETAL := Color("#edeae0")
const MAYAPPLE_PETAL_UV := -1.37
const MAYAPPLE_FRUIT_UV := -1.41
const JACK_SPATHE_UV := -1.65
const JACK_FRUIT_UV := -1.46
const MARIGOLD_SEPAL_UV := -1.43
const MARIGOLD_BUD_UV := -1.45
const MARIGOLD_POD_UV := -1.47
const MARIGOLD_SEED_UV := -1.49
const GINGER_RIM_SIDES := 24
const GINGER_FLOWER_UV := -1.26
const GINGER_CAPSULE_UV := -1.27
const GINGER_SEED_UV := -1.28
const SENSITIVE_FIDDLE_UV := -1.24
const SENSITIVE_BEAD_UV := -1.23
const SENSITIVE_WING_UV := 2.0
const JEWELWEED_STEM_UV := -1.30
const JEWELWEED_CAPSULE_UV := -1.31
const JEWELWEED_VALVE_UV := -1.35
const JEWELWEED_SPUR_UV := -1.40
const JEWELWEED_SEPAL_UV := -14.0
const ASTER_STEM_UV := -1.74
const SPATTERDOCK_SUBMERGED_UV := 2.0
const SPATTERDOCK_OUTER_SEPAL_UV := -1.20
const SPATTERDOCK_INNER_SEPAL_UV := -1.22
const SPATTERDOCK_DISK_UV := -1.98
const SPATTERDOCK_FRUIT_UV := -1.97
const SPATTERDOCK_BUD_UV := -1.99
const STARGRASS_TEPAL_UV := -2.23
const STARGRASS_CLOSED_UV := -2.24
const STARGRASS_CAPSULE_UV := -2.25
const WATERWEED_ROOT_UV := -2.26
const WATERWEED_BUD_UV := 2.0
const WATERWEED_PAIR_UV := 4.0
const WATERWEED_BLADE_PROFILE := [.19,.58,.86,.99,.92,.67,.18]
const COONTAIL_DENTICLE_UV := -2.27
const COONTAIL_ANTHER_UV := -2.28
const COONTAIL_PISTIL_UV := -2.29
const COONTAIL_ACHENE_UV := -2.30
const COONTAIL_SPINE_UV := -2.31
const PONDWEED_STIPULE_UV := -2.32
const PONDWEED_FLOWER_UV := -2.33
const PONDWEED_FRUIT_UV := -2.34
const PONDWEED_FLOATING_UV := 2.0
const BULRUSH_CULM_UV := -2.36
const BULRUSH_SHEATH_UV := -2.37
const BULRUSH_BRACT_UV := -2.38
const BULRUSH_FLOWER_UV := -2.39
const BULRUSH_ACHENE_UV := -2.40
const BULRUSH_BRISTLE_UV := -2.41
const BULRUSH_SPIKE_UV := -2.42
const BULRUSH_SCALE_UV := 2.0
const PLANTAIN_PETIOLE_UV := -2.43
const PLANTAIN_BRACT_UV := -2.44
const PLANTAIN_PETAL_UV := -2.45
const PLANTAIN_ANTHER_UV := -2.46
const PLANTAIN_BUD_UV := -2.47
const PLANTAIN_ACHENE_UV := -2.48
const WATER_MARIGOLD_FAN_UV := -2.49
const WATER_MARIGOLD_TRANSITION_UV := -2.50
const WATER_MARIGOLD_BRACT_UV := -2.51
const WATER_MARIGOLD_BUD_UV := -2.52
const WATER_MARIGOLD_DISC_UV := -2.53
const WATER_MARIGOLD_RAY_UV := -2.54
const WATER_MARIGOLD_FRUIT_UV := -2.55
const WATER_MARIGOLD_AWN_UV := -2.56
const WATER_MARIGOLD_BARB_UV := -2.57
const WATER_MARIGOLD_STEM_UV := -2.58
const CELERY_MALE_SPATHE_UV := -2.59
const CELERY_MALE_FLOWER_UV := -2.60
const CELERY_STALK_UV := -2.61
const CELERY_FEMALE_FLOWER_UV := -2.62
const CELERY_COIL_UV := -2.63
const CELERY_FRUIT_UV := -2.64
const DUCKWEED_POCKET_UV := -2.74
const DUCKWEED_JOIN_UV := -2.75
const DUCKWEED_ROOT_UV := -2.76
const DUCKWEED_ROOT_CAP_UV := -2.77
const CARDINAL_PETAL_UV := -3.10
const CARDINAL_ANTHER_UV := -1.93
const CARDINAL_CAPSULE_UV := -1.94
const CARDINAL_VALVE_UV := -1.95
const CARDINAL_SEED_UV := -1.96
const ARROWHEAD_STAMEN_UV := -1.65
const ARROWHEAD_CARPEL_UV := -1.66
const ARROWHEAD_ACHENE_UV := -1.67
const PICKEREL_BUD_UV := -1.56
const PICKEREL_FRUIT_UV := -1.55
const PICKEREL_LOBE_UV := -1.58
const PICKEREL_GUIDE_UV := -2.10
const TRILLIUM_PETAL_UV := -1.80
const TRILLIUM_SEPAL_UV := 3.0
const TRILLIUM_FRUIT_UV := -1.53
const PARTRIDGEBERRY_LEAF := [
 Vector2(0,.077),Vector2(-.35,.009),Vector2(-.63,.056),Vector2(-.86,.17),
 Vector2(-.99,.36),Vector2(-.97,.57),Vector2(-.81,.755),Vector2(-.55,.897),
 Vector2(-.24,.972),Vector2(0,1),Vector2(.27,.968),Vector2(.56,.889),
 Vector2(.80,.742),Vector2(.96,.55),Vector2(.98,.35),Vector2(.87,.166),
 Vector2(.62,.055),Vector2(.34,.006)
]
const PARTRIDGEBERRY_ROOT := Color("#785b43")
const PARTRIDGEBERRY_FLOWER_UV := -1.38
const PARTRIDGEBERRY_FRUIT_UV := -1.39
# Blade coordinates relative to the petiole and midrib.
const ARROWHEAD_LEAF := [
 Vector2(0,1),Vector2(.055,.86),Vector2(.118,.71),Vector2(.194,.55),
 Vector2(.272,.36),Vector2(.361,.14),Vector2(.421,-.079),Vector2(.449,-.28),
 Vector2(.441,-.456),Vector2(.396,-.59),Vector2(.38,-.62),Vector2(.31,-.478),
 Vector2(.222,-.307),Vector2(.104,-.184),Vector2(0,-.112),
 Vector2(-.11,-.181),Vector2(-.234,-.328),Vector2(-.332,-.50),Vector2(-.401,-.59),
 Vector2(-.429,-.48),Vector2(-.455,-.301),Vector2(-.441,-.07),Vector2(-.368,.131),
 Vector2(-.288,.335),Vector2(-.207,.514),Vector2(-.131,.68),Vector2(-.059,.849)
]
# Coordinates start on one side of the basal cleft and end on the other.
const SPATTERDOCK_LEAF := [
 Vector2(-.012,-.055),Vector2(-.039,-.24),Vector2(-.080,-.43),Vector2(-.17,-.55),
 Vector2(-.28,-.55),Vector2(-.38,-.45),Vector2(-.43,-.27),Vector2(-.45,-.04),
 Vector2(-.43,.24),Vector2(-.37,.52),Vector2(-.28,.75),Vector2(-.15,.94),Vector2(0,1.0),
 Vector2(.17,.93),Vector2(.30,.77),Vector2(.41,.53),Vector2(.46,.26),Vector2(.47,-.04),
 Vector2(.45,-.28),Vector2(.38,-.46),Vector2(.29,-.55),Vector2(.18,-.55),Vector2(.084,-.42),
 Vector2(.043,-.22),Vector2(.014,-.055)
]
const GINGER_EDGE := [
 Vector2(-.044,-.035),Vector2(-.10,-.19),Vector2(-.22,-.34),Vector2(-.39,-.38),
 Vector2(-.56,-.31),Vector2(-.65,-.14),Vector2(-.68,.051),Vector2(-.61,.26),
 Vector2(-.45,.49),Vector2(-.23,.64),Vector2(0,.72),Vector2(.22,.64),
 Vector2(.43,.49),Vector2(.61,.26),Vector2(.66,.055),Vector2(.65,-.15),
 Vector2(.55,-.30),Vector2(.39,-.37),Vector2(.23,-.34),Vector2(.12,-.21),Vector2(.049,-.039)
]
const JEWELWEED_LEAF := [
 Vector2(0,0),Vector2(-.44,.124),Vector2(-.59,.22),Vector2(-.73,.284),Vector2(-.67,.30),
 Vector2(-.88,.379),Vector2(-.78,.39),Vector2(-.93,.472),Vector2(-.87,.495),Vector2(-.891,.574),
 Vector2(-.79,.602),Vector2(-.80,.674),Vector2(-.57,.71),Vector2(-.58,.765),Vector2(-.34,.83),
 Vector2(-.24,.896),Vector2(0,1),Vector2(.27,.891),Vector2(.34,.846),Vector2(.52,.78),
 Vector2(.49,.746),Vector2(.719,.680),Vector2(.66,.649),Vector2(.89,.586),Vector2(.78,.555),
 Vector2(.923,.49),Vector2(.857,.444),Vector2(.866,.384),Vector2(.72,.35),Vector2(.751,.29),
 Vector2(.581,.22),Vector2(.421,.13)
]

const SPICEBUSH_LEAF := [
 Vector2(0,0),Vector2(.32,.13),Vector2(.70,.32),Vector2(.96,.51),Vector2(.94,.66),
 Vector2(.68,.79),Vector2(.29,.90),Vector2(0,1),Vector2(-.27,.90),Vector2(-.65,.80),
 Vector2(-.92,.67),Vector2(-.95,.52),Vector2(-.71,.33),Vector2(-.34,.15)
]
const CHOKEBERRY_LEAF := [
 Vector2(0,0),Vector2(.35,.16),Vector2(.64,.30),Vector2(.84,.426),Vector2(.77,.44),
 Vector2(.95,.52),Vector2(.85,.535),Vector2(1.0,.60),Vector2(.88,.62),Vector2(.94,.68),
 Vector2(.79,.699),Vector2(.82,.755),Vector2(.65,.771),Vector2(.62,.836),Vector2(.42,.866),Vector2(0,1),
 Vector2(-.39,.868),Vector2(-.61,.837),Vector2(-.65,.77),Vector2(-.81,.753),Vector2(-.78,.701),
 Vector2(-.94,.68),Vector2(-.87,.62),Vector2(-1.0,.60),Vector2(-.85,.535),Vector2(-.94,.518),
 Vector2(-.77,.441),Vector2(-.84,.423),Vector2(-.65,.29),Vector2(-.35,.16)
]
const WATER_MARIGOLD_LEAF := [
 Vector2(0,0),Vector2(.61,.19),Vector2(.95,.34),Vector2(.70,.38),Vector2(.96,.49),
 Vector2(.67,.53),Vector2(.85,.64),Vector2(.49,.67),Vector2(.57,.78),Vector2(.25,.82),Vector2(0,1),
 Vector2(-.23,.82),Vector2(-.57,.78),Vector2(-.46,.67),Vector2(-.85,.64),Vector2(-.64,.53),
 Vector2(-.93,.49),Vector2(-.69,.38),Vector2(-.95,.33),Vector2(-.63,.18)
]

static func planting_pose(support: Transform3D, yaw: float, size: float, embed: float) -> Transform3D:
 # The roots follow the bank, while the leaves and stems stay closer to upright.
 var incline := support.basis.get_rotation_quaternion()
 var tilt := minf(.70,.34/maxf(.001,incline.get_angle()))
 var bank := Basis(Quaternion.IDENTITY.slerp(incline,tilt))
 var turn := bank*Basis(Vector3.UP,yaw)
 return Transform3D(turn.scaled_local(Vector3.ONE*size),support.origin-bank.y*embed)

static func wild_celery_pose(bed: Vector3, surface: float, yaw: float, size: float) -> Transform3D:
 # Stretch the waterline-based mesh to the sediment without widening the blades.
 var depth := surface-bed.y
 var basis := Basis(Vector3.UP,yaw).scaled_local(Vector3(size,depth/CELERY_STEM_DEPTH,size))
 return Transform3D(basis,Vector3(bed.x,surface,bed.z))

static func understory_colonies(species: StringName, centers: Array, surface_at: Callable,
                                seed: int, away_from_path := Callable()) -> Array[Transform3D]:
 var poses: Array[Transform3D] = []
 var rng := RandomNumberGenerator.new()
 rng.seed = seed+COLONY_SPECIES.find(species)*617
 var habitat: Vector3 = UNDERSTORY_HABITAT[species]
 var creeping := species in CREEPING_SPECIES
 var spicebush := species==SPICEBUSH
 var shoots := 3 if spicebush else (4 if species==DOGWOOD else 6)
 var clearance := 2.32 if spicebush else 1.84
 for center: Vector2 in centers:
  var phase := rng.randf_range(0.0,TAU)
  for shoot in shoots:
   var offset := Vector2.from_angle(phase+shoot*2.399963)*habitat.x*rng.randf_range(.17,1.0)
   var point := center+offset
   if away_from_path.is_valid() and float(away_from_path.call(point))<clearance:
    continue
   var foot: Transform3D = surface_at.call(point)
   if foot.origin.y<habitat.y or foot.origin.y>habitat.z or foot.basis.y.y<(.90 if creeping else .80):
    continue
   if spicebush and poses.any(func(plant: Transform3D) -> bool: return plant.origin.distance_squared_to(foot.origin)<.94*.94):
    continue
   var size := rng.randf_range(.75,1.16)
   if species==DOGWOOD:
    size *= .85
   var yaw := rng.randf_range(0.0,TAU)
   if creeping:
    # Low runners follow the soil plane. Their leaves and fruit sit only a few centimeters above it.
    var basis := (foot.basis*Basis(Vector3.UP,yaw)).scaled_local(Vector3.ONE*size)
    poses.append(Transform3D(basis,foot.origin))
   else:
    poses.append(planting_pose(foot,yaw,size,.008))
 return poses

static func material() -> ShaderMaterial:
 var leaves := ShaderMaterial.new()
 leaves.shader = preload("res://shaders/woodland_foliage.gdshader")
 return leaves

static func canopy_material(pattern: Texture2D) -> ShaderMaterial:
 var leaves := material()
 leaves.set_shader_parameter("canopy",true)
 leaves.set_shader_parameter("fade_close_atlas",true)
 leaves.set_shader_parameter("crown_card_fade",preload("res://scripts/woodland_crown_detail.gd").FADE)
 leaves.set_shader_parameter("wind_strength",.19)
 leaves.set_shader_parameter("crown_leaves",pattern)
 return leaves

static func distant_material(atlas: Texture2D) -> ShaderMaterial:
 var leaves := ShaderMaterial.new()
 leaves.shader = preload("res://shaders/woodland_distant_crown.gdshader")
 leaves.set_shader_parameter("crown_leaves",atlas)
 leaves.set_shader_parameter("crown_card_fade",preload("res://scripts/woodland_crown_detail.gd").FADE)
 return leaves

static func crown_texture() -> Texture2D:
 if _mipmapped_crown == null:
  var plate := BRANCH_SPRAYS.get_image()
  if not plate.has_mipmaps():
   plate.generate_mipmaps()
  _mipmapped_crown = ImageTexture.create_from_image(plate)
 return _mipmapped_crown

static func planting_batches(species: StringName, poses: Array, leaves: Material,
 tints := PackedColorArray(), variant_limit := 3) -> Array[Dictionary]:
 var groups: Array[Dictionary] = []
 var varied := (species in VARIED_SPECIES or species in RIPARIAN_SPECIES
  or species in AQUATIC_VARIANTS or species in FEN_FLOWERS or species in [CRAWES_SEDGE,JACK_IN_PULPIT,CHOKEBERRY])
 var variants := mini(variant_limit if varied else 1,poses.size())
 for variant in variants:
  var sample: Array[Transform3D] = []
  var colors := PackedColorArray()
  for index in range(variant,poses.size(),variants):
   sample.append(poses[index])
   if not tints.is_empty():
    colors.append(tints[index])
  var label := species if variant==0 else StringName("%s_%d" % [species,variant+1])
  groups.append({"label":label,"mesh":mesh_for(species,leaves,variant),"poses":sample,"colors":colors})
 return groups

static func mesh_for(species: StringName, leaves: Material, variant: int = 0) -> ArrayMesh:
 # The regional additions follow the existing models so their seeds stay stable.
 var index := (BASE_UNDERSTORY+BASE_AQUATIC_SPECIES+REGIONAL_UNDERSTORY+RIPARIAN_SPECIES
  +MEADOW_SPECIES+[BEACHGRASS,BUNCHBERRY,MOUNTAIN_SANDWORT,TOOTHED_CINQUEFOIL,BOG_BILBERRY]
  +CREEPING_SPECIES+EMERGENT_SPECIES+[SPICEBUSH,WATER_MARIGOLD,JACK_IN_PULPIT,CHOKEBERRY]+[KALMS_LOBELIA,SMALL_WHITE_SLIPPER,CRAWES_SEDGE,WHITE_ASTER,BOTTLEBRUSH_GRASS,PIPEWORT,WATERSHIELD,WOODSORREL,ROCK_POLYPODY,BLUEBEAD_LILY,INTERMEDIATE_FERN,CANADA_MAYFLOWER,PAINTED_TRILLIUM,CINNAMON_FERN,FEN_PARNASSIA,SPOTTED_JOE_PYE,BUTTONBUSH,WILD_BERGAMOT,BONESET,PRAIRIE_DROPSEED,SMOOTH_ASTER,HAREBELL,RED_TRILLIUM,SHOWY_SLIPPER,RAMS_HEAD_SLIPPER]).find(species)
 var slot := Vector2i(index,variant)
 if not _plant_templates.has(slot):
  _plant_templates[slot] = _plant_shape(species,slot)
 # The clearing, forest and water can set wind independently on the same geometry.
 var mesh := _plant_templates[slot].duplicate() as ArrayMesh
 if (leaves is ShaderMaterial and species in [IRIS,DRY_SEDGE,BOTTLEBRUSH_GRASS,PRAIRIE_DROPSEED,BUNCHBERRY,BLUEBEAD_LILY,CANADA_MAYFLOWER,SPOTTED_JOE_PYE,BUTTONBUSH,WILD_BERGAMOT,BONESET,SMOOTH_ASTER,DOGWOOD,FERN,BLUEBERRY,
   TOOTHED_CINQUEFOIL,BOG_BILBERRY,PARTRIDGEBERRY,MAYAPPLE,JACK_IN_PULPIT,MARIGOLD,GINGER,SENSITIVE_FERN,
   JEWELWEED,TRILLIUM,PAINTED_TRILLIUM,RED_TRILLIUM,PICKEREL,ARROWHEAD,CARDINAL,SPATTERDOCK,WATERSHIELD,ASTER,STARGRASS,WATERWEED,COONTAIL,PONDWEED,BULRUSH,WATER_PLANTAIN,WATER_MARIGOLD,CELERY,BUR_REED,DUCKWEED]):
  var detailed := leaves.duplicate() as ShaderMaterial
  if species in [IRIS,DRY_SEDGE,BOTTLEBRUSH_GRASS,PRAIRIE_DROPSEED]:
   detailed.set_shader_parameter("parallel_veins",true)
  elif species==SPOTTED_JOE_PYE:
   detailed.set_shader_parameter("spotted_joe_pye",true)
   detailed.set_shader_parameter("leaf_gloss",.21)
  elif species==BUTTONBUSH:
   detailed.set_shader_parameter("leaf_gloss",.42)
   detailed.set_shader_parameter("wind_strength",.021)
  elif species in [WILD_BERGAMOT,BONESET]:
   detailed.set_shader_parameter("leaf_gloss",.20)
  elif species==FERN:
   detailed.set_shader_parameter("christmas_fern",true)
   detailed.set_shader_parameter("leaf_gloss",.22)
  elif species==MAYAPPLE:
   detailed.set_shader_parameter("mayapple_leaf",true)
   detailed.set_shader_parameter("leaf_gloss",.16)
  elif species==ASTER:
   detailed.set_shader_parameter("new_england_aster",true)
   detailed.set_shader_parameter("leaf_gloss",.09)
  elif species==SMOOTH_ASTER:
   detailed.set_shader_parameter("leaf_gloss",.28)
  elif species==WATERSHIELD:
   detailed.set_shader_parameter("watershield_leaf",true)
   detailed.set_shader_parameter("leaf_gloss",.66)
   detailed.set_shader_parameter("wind_strength",.015)
  elif species==SPATTERDOCK:
   detailed.set_shader_parameter("spatterdock_leaf",true)
   detailed.set_shader_parameter("leaf_gloss",.69)
  elif species==STARGRASS:
   detailed.set_shader_parameter("water_stargrass",true)
   detailed.set_shader_parameter("leaf_gloss",.22)
   detailed.set_shader_parameter("underwater_current",true)
   detailed.set_shader_parameter("submerged_stem_depth",STARGRASS_STEM_DEPTH)
   detailed.set_shader_parameter("wind_strength",.024)
  elif species==WATERWEED:
   detailed.set_shader_parameter("waterweed_leaf",true)
   detailed.set_shader_parameter("underwater_current",true)
   detailed.set_shader_parameter("wind_strength",.041)
   detailed.set_shader_parameter("leaf_gloss",.40)
  elif species==COONTAIL:
   detailed.set_shader_parameter("coontail_leaf",true)
   detailed.set_shader_parameter("underwater_current",true)
   detailed.set_shader_parameter("loose_stems",true)
   detailed.set_shader_parameter("wind_strength",.051)
   detailed.set_shader_parameter("leaf_gloss",.36)
  elif species==PONDWEED:
   detailed.set_shader_parameter("pondweed_leaf",true)
   detailed.set_shader_parameter("underwater_current",true)
   detailed.set_shader_parameter("submerged_stem_depth",PONDWEED_STEM_DEPTH)
   detailed.set_shader_parameter("wind_strength",.029)
   detailed.set_shader_parameter("leaf_gloss",.24)
  elif species==BUR_REED:
   detailed.set_shader_parameter("bur_reed",true)
   detailed.set_shader_parameter("leaf_gloss",.31)
  elif species==BULRUSH:
   detailed.set_shader_parameter("bulrush_surface",true)
  elif species==WATER_PLANTAIN:
   detailed.set_shader_parameter("water_plantain_leaf",true)
   detailed.set_shader_parameter("parallel_veins",true)
   detailed.set_shader_parameter("leaf_gloss",.29)
  elif species==DUCKWEED:
   detailed.set_shader_parameter("duckweed_frond",true)
   detailed.set_shader_parameter("leaf_gloss",.56)
  elif species==CELERY:
   detailed.set_shader_parameter("wild_celery",true)
   detailed.set_shader_parameter("underwater_current",true)
   detailed.set_shader_parameter("submerged_stem_depth",CELERY_STEM_DEPTH)
   detailed.set_shader_parameter("wind_strength",.043)
   detailed.set_shader_parameter("leaf_gloss",.25)
  elif species==WATER_MARIGOLD:
   detailed.set_shader_parameter("water_marigold",true)
   detailed.set_shader_parameter("leaf_gloss",.29)
  elif species==CARDINAL:
   detailed.set_shader_parameter("cardinal_flower",true)
   detailed.set_shader_parameter("leaf_gloss",.25)
  elif species==ARROWHEAD:
   detailed.set_shader_parameter("arrowhead_leaf",true)
   detailed.set_shader_parameter("leaf_gloss",.29)
  elif species==PICKEREL:
   detailed.set_shader_parameter("pickerelweed",true)
   detailed.set_shader_parameter("leaf_gloss",.56)
  elif species in [TRILLIUM,PAINTED_TRILLIUM,RED_TRILLIUM]:
   detailed.set_shader_parameter("trillium_leaf",true)
   if species==PAINTED_TRILLIUM:
    detailed.set_shader_parameter("painted_trillium",true)
   detailed.set_shader_parameter("leaf_gloss",.33)
  elif species==JEWELWEED:
   detailed.set_shader_parameter("jewelweed",true)
   detailed.set_shader_parameter("leaf_gloss",.27)
  elif species==SENSITIVE_FERN:
   detailed.set_shader_parameter("sensitive_fern",true)
   detailed.set_shader_parameter("leaf_gloss",.18)
  elif species==GINGER:
   detailed.set_shader_parameter("ginger_leaf",true)
   detailed.set_shader_parameter("leaf_gloss",.18)
  elif species==MARIGOLD:
   detailed.set_shader_parameter("marigold_leaf",true)
   detailed.set_shader_parameter("leaf_gloss",.67)
  elif species==JACK_IN_PULPIT:
   detailed.set_shader_parameter("jack_leaf",true)
   detailed.set_shader_parameter("leaf_gloss",.26)
  elif species==PARTRIDGEBERRY:
   detailed.set_shader_parameter("partridgeberry_leaf",true)
   detailed.set_shader_parameter("leaf_gloss",.61)
  elif species==BOG_BILBERRY:
   detailed.set_shader_parameter("glaucous_leaf_underside",true)
  elif species==CANADA_MAYFLOWER:
   detailed.set_shader_parameter("arcuate_vein_pairs",3)
   detailed.set_shader_parameter("leaf_gloss",.31)
   detailed.set_shader_parameter("wind_strength",.061)
  elif species==BLUEBEAD_LILY:
   detailed.set_shader_parameter("arcuate_vein_pairs",2)
   detailed.set_shader_parameter("leaf_gloss",.49)
  elif species in [BLUEBERRY,TOOTHED_CINQUEFOIL]:
   detailed.set_shader_parameter("leaf_gloss",.47 if species==TOOTHED_CINQUEFOIL else .27)
  else:
   detailed.set_shader_parameter("arcuate_vein_pairs",3 if species==BUNCHBERRY else 5)
   if species==BUNCHBERRY:
    detailed.set_shader_parameter("leaf_gloss",.24)
  mesh.surface_set_material(0,detailed)
 else:
  mesh.surface_set_material(0,leaves)
 return mesh

static func _plant_shape(species: StringName, slot: Vector2i) -> ArrayMesh:
 var surface := Forms.start()
 var nectar := PackedVector3Array()
 var grips := PackedVector3Array()
 var host_leaf := PackedVector3Array()
 var leaf_perches: Array[Transform3D] = []
 var stalk_grips := PackedVector3Array()
 var rng := RandomNumberGenerator.new()
 var variant := slot.y
 rng.seed = 202067+slot.x*137+variant*419
 match species:
  FERN: _fern(surface,rng,variant)
  BLUEBERRY: _blueberry(surface,rng,variant)
  CABBAGE: _cabbage(surface,rng,variant)
  SEDGE: WetlandPlants.sedge(surface,rng)
  CRAWES_SEDGE: WetlandPlants.crawe_sedge(surface,rng,variant)
  CATTAIL: stalk_grips = WetlandPlants.cattail(surface,rng)
  IRIS: _iris(surface,rng,variant)
  DRY_SEDGE: _dry_sedge(surface,rng,variant)
  MAYAPPLE: _mayapple(surface,rng,variant)
  MARIGOLD: _marigold(surface,rng,variant)
  CARDINAL: _cardinal(surface,rng,variant)
  PICKEREL: grips = _pickerelweed(surface,rng,variant)
  TRILLIUM: _trillium(surface,rng,variant)
  GINGER: _wild_ginger(surface,rng,variant)
  SENSITIVE_FERN: _sensitive_fern(surface,rng,variant)
  JEWELWEED: _jewelweed(surface,rng,variant)
  ASTER: nectar = _new_england_aster(surface,rng,variant)
  WHITE_ASTER: nectar = _flat_topped_white_aster(surface,rng,variant)
  DOGWOOD: _dogwood(surface,rng,variant)
  SPICEBUSH: _spicebush(surface,rng,variant)
  CHOKEBERRY: _black_chokeberry(surface,rng,variant)
  STRAWBERRY: _strawberry(surface,rng,variant)
  PARTRIDGEBERRY: _partridgeberry(surface,rng,variant)
  SPATTERDOCK: _spatterdock(surface,rng,variant)
  WATERSHIELD: _watershield(surface,rng,variant)
  CELERY: _wild_celery(surface,rng,variant)
  ARROWHEAD: _arrowhead(surface,rng,variant)
  DUCKWEED: _duckweed(surface,rng,variant)
  BUR_REED: grips = WetlandPlants.bur_reed(surface,rng,variant)
  STARGRASS: _stargrass(surface,rng,variant)
  PONDWEED: _pondweed(surface,rng,variant)
  WATER_MARIGOLD: _water_marigold(surface,rng,variant)
  JACK_IN_PULPIT: _jack_in_the_pulpit(surface,rng,variant)
  WATERWEED: _waterweed(surface,rng,variant)
  COONTAIL: _coontail(surface,rng,variant)
  BULRUSH: _bulrush(surface,rng,variant)
  WATER_PLANTAIN: _water_plantain(surface,rng,variant)
  SCOURING_RUSH: _scouring_rush(surface,rng,variant)
  WATER_WILLOW: leaf_perches = _water_willow(surface,rng,variant)
  LITTLE_BLUESTEM: _little_bluestem(surface,rng,variant)
  BOTTLEBRUSH_GRASS: _bottlebrush_grass(surface,rng,variant)
  PIPEWORT: _northern_pipewort(surface,rng,variant)
  COMMON_MILKWEED: nectar = _common_milkweed(surface,rng,variant)
  BUTTERFLY_WEED: nectar = _butterfly_weed(surface,rng,variant)
  VIRGINIA_MOUNTAIN_MINT: nectar = _virginia_mountain_mint(surface,rng,variant)
  WHITE_TURTLEHEAD: host_leaf = _white_turtlehead(surface,rng,variant)
  BUNCHBERRY: _bunchberry(surface,rng,variant)
  WOODSORREL: _mountain_woodsorrel(surface,rng,variant)
  ROCK_POLYPODY: _rock_polypody(surface,rng,variant)
  BLUEBEAD_LILY: _bluebead_lily(surface,rng,variant)
  INTERMEDIATE_FERN: preload("res://scripts/woodland_intermediate_fern.gd").grow(surface,rng,variant)
  CANADA_MAYFLOWER: preload("res://scripts/woodland_mayflower.gd").grow(surface,rng,variant)
  PAINTED_TRILLIUM: _painted_trillium(surface,rng,variant)
  RED_TRILLIUM: _red_trillium(surface,rng,variant)
  CINNAMON_FERN: preload("res://scripts/woodland_cinnamon_fern.gd").grow(surface,rng,variant)
  MOUNTAIN_SANDWORT: SummitPlants.sandwort(surface,rng,variant)
  TOOTHED_CINQUEFOIL: SummitPlants.cinquefoil(surface,rng,variant)
  BOG_BILBERRY: nectar = SummitPlants.bilberry(surface,rng,variant)
  KALMS_LOBELIA: FenFlowers.lobelia(surface,rng,variant)
  SMALL_WHITE_SLIPPER: FenFlowers.lady_slipper(surface,rng,variant)
  SHOWY_SLIPPER: FenFlowers.showy_lady_slipper(surface,rng,variant)
  RAMS_HEAD_SLIPPER: FenFlowers.rams_head_lady_slipper(surface,rng,variant)
  FEN_PARNASSIA: FenFlowers.parnassia(surface,rng,variant)
  SPOTTED_JOE_PYE: preload("res://scripts/woodland_spotted_joe_pye.gd").grow(surface,rng,variant)
  BUTTONBUSH: preload("res://scripts/woodland_buttonbush.gd").grow(surface,rng,variant)
  WILD_BERGAMOT: nectar = preload("res://scripts/woodland_wild_bergamot.gd").grow(surface,rng,variant)
  BONESET: preload("res://scripts/woodland_boneset.gd").grow(surface,rng,variant)
  PRAIRIE_DROPSEED: preload("res://scripts/woodland_prairie_dropseed.gd").grow(surface,rng,variant)
  SMOOTH_ASTER: nectar = preload("res://scripts/woodland_smooth_aster.gd").grow(surface,rng,variant)
  HAREBELL: preload("res://scripts/woodland_harebell.gd").grow(surface,rng,variant)
  BEACHGRASS: _beachgrass(surface,rng,variant)
 var mesh := Forms.finish(surface)
 if not nectar.is_empty():
  mesh.set_meta("nectar",nectar)
 if not grips.is_empty():
  mesh.set_meta("darner_grips",grips)
 if not host_leaf.is_empty():
  mesh.set_meta("host_leaf",host_leaf)
 if not leaf_perches.is_empty():
  mesh.set_meta("leaf_perches",leaf_perches)
 if not stalk_grips.is_empty():
  mesh.set_meta("stalk_grips",stalk_grips)
 return mesh

static func _radial(angle: float) -> Vector3:
 return Vector3(cos(angle),0,sin(angle))

static func _ribbon(surface: SurfaceTool, path: PackedVector3Array, width: float,
                    across: Vector3, tone: Color, ribbed: bool = false, veined: bool = true, tag := -1.0) -> void:
 var rows: Array[PackedVector3Array] = []
 var segments := 6 if ribbed else 2
 var ends := path.size()-1
 var backward := across.cross(Vector3.UP)
 for row in path.size():
  var t := float(row)/ends
  var profile := pow(sin(PI*t),.64)
  if ribbed:
   # Broad shoulders sweep back around the petiole, creating a heart-shaped base.
   profile = pow(sin(PI*pow(t,.58)),.88)*(1.0+.068*sin(t*57.0))
  var spread := width*(.025+.975*profile)*(1.16-.41*t)
  var pleat := sin(t*43.0)*width*.075 if ribbed else 0.0
  var cross_section := PackedVector3Array()
  for edge in range(segments+1):
   var side := 2.0*edge/segments-1.0
   var bend := pow(absf(side),1.55)
   var camber := (spread*.29+pleat)*bend if ribbed else spread*.15*bend
   var point := path[row]+across*spread*side-Vector3.UP*camber
   if ribbed:
    point += backward*spread*.62*bend*(1.0-smoothstep(.08,.49,t))
    point.y += (sin(t*13.0)+.42)*spread*.13*side
   cross_section.append(point)
  rows.append(cross_section)
 for row in ends:
  var v0 := float(row)/ends if veined else tag
  var v1 := float(row+1)/ends if veined else tag
  for edge in segments:
   var u0 := float(edge)/segments
   var u1 := float(edge+1)/segments
   Forms.leaf_triangle(surface,rows[row][edge],rows[row+1][edge],rows[row][edge+1],
    Vector2(u0,v0),Vector2(u0,v1),Vector2(u1,v0),tone)
   Forms.leaf_triangle(surface,rows[row+1][edge],rows[row+1][edge+1],rows[row][edge+1],
    Vector2(u0,v1),Vector2(u1,v1),Vector2(u1,v0),tone)

static func _outline_leaf(surface: SurfaceTool, outline: Array, foot: Vector3, tip: Vector3,
 width_axis: Vector3, camber: float, tint: Color, folded := true) -> void:
 var center := foot.lerp(tip,.39)+Vector3.UP*camber
 var hub_uv := Vector2(.5,.39)
 var margin := PackedVector3Array()
 var fold := PackedVector3Array()
 var texcoords := PackedVector2Array()
 for marker: Vector2 in outline:
  var base := foot.lerp(tip,marker.y)+width_axis*marker.x
  var scallop := sin(marker.y*PI*7.0)*absf(marker.x)
  var edge := base+Vector3.UP*camber*(.15*marker.x-.28*absf(marker.x)+.10*scallop)
  margin.append(edge)
  if folded:
   fold.append(center.lerp(edge,.54)+Vector3.UP*camber*.15*(1.0-absf(marker.x)))
  texcoords.append(Vector2(clampf(.5+marker.x*.45,0.0,1.0),marker.y))
 for edge in outline.size():
  var next := (edge+1)%outline.size()
  if not folded:
   Forms.leaf_triangle(surface,margin[edge],margin[next],center,texcoords[edge],texcoords[next],hub_uv,tint)
   continue
  var near_uv := hub_uv.lerp(texcoords[edge],.54)
  var far_uv := hub_uv.lerp(texcoords[next],.54)
  Forms.leaf_triangle(surface,fold[edge],fold[next],center,near_uv,far_uv,hub_uv,tint)
  Forms.leaf_triangle(surface,margin[edge],margin[next],fold[next],texcoords[edge],texcoords[next],far_uv,tint)
  Forms.leaf_triangle(surface,margin[edge],fold[next],fold[edge],texcoords[edge],far_uv,near_uv,tint)

static func _fern_arc(direction: Vector3, unit: float, reach: float, lift: float, upright: bool) -> Vector3:
 var rise := lift*sin(unit*(1.59 if upright else 2.55))
 return direction*pow(unit,1.37)*reach+Vector3.UP*(rise-.011)

static func _fern(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.031,.165,6,17+variant,SOIL_TONE)
 var stems := 5+variant
 var phase := rng.randf_range(0,TAU)
 for stem in stems:
  var angle := phase+float(stem)*TAU/stems+rng.randf_range(-.26,.24)
  var fertile := variant==2 and stem in [0,2]
  _fern_frond(surface,rng,_radial(angle),fertile,stem%2==0)
 if variant==0:
  _fern_fiddlehead(surface,rng,_radial(phase+.81))
  _fern_fiddlehead(surface,rng,_radial(phase+3.32)*.82)

static func _fern_frond(surface: SurfaceTool, rng: RandomNumberGenerator,
                       direction: Vector3, fertile: bool, weathered: bool) -> void:
 var side := direction.cross(Vector3.UP)
 var reach := rng.randf_range(.29,.45) if fertile else rng.randf_range(.38,.62)
 var lift := rng.randf_range(.38,.54) if fertile else rng.randf_range(.20,.34)
 var axis := PackedVector3Array()
 var radii := PackedFloat32Array()
 for row in 13:
  var t := row/12.0
  axis.append(_fern_arc(direction,t,reach,lift,fertile))
  radii.append(lerpf(.0037,.00045,t))
 Forms.tube(surface,axis,radii,Color("#697348"),5,.94,.025)
 for index in 18:
  var t := lerpf(.045,.41,index/17.0)
  var joint := _fern_arc(direction,t,reach,lift,fertile)
  var tangent := joint.direction_to(_fern_arc(direction,t+.024,reach,lift,fertile))
  var ray := side.rotated(tangent,index*2.399963)
  var base := joint+ray*lerpf(.0034,.0021,t)
  var length := rng.randf_range(.004,.011)*(1.10-.76*t)
  _fern_scale(surface,base,tangent,ray,length,Color("#ad865d").darkened(rng.randf_range(0,.27)))
 var pinnae := rng.randi_range(40,49)
 var green := Color("#396137").lerp(Color("#4d6b39"),rng.randf())
 for index in pinnae:
  var t := lerpf(.245,.986,(float(index)+.23+.19*rng.randf())/float(pinnae))
  var root := _fern_arc(direction,t,reach,lift,fertile)
  var tangent := root.direction_to(_fern_arc(direction,minf(t+.014,1.0),reach,lift,fertile))
  var hand := side*(1.0 if index%2==0 else -1.0)
  var pinna_size := .046+.009*sin(PI*t)
  pinna_size *= lerpf(.84,1.0,smoothstep(.24,.38,t))*(1.0-.82*smoothstep(.69,1.0,t))
  pinna_size *= rng.randf_range(.89,1.10)*(1.0-.50*smoothstep(.67,.735,t) if fertile else 1.0)
  var spread := (hand+tangent*(.08+.29*t)-Vector3.UP*rng.randf_range(.035,.19)).normalized()
  var tint := green.lightened(rng.randf_range(-.09,.12))
  if weathered and index<5 and not fertile:
   tint = tint.lerp(Color("#787b44"),.27)
  _fern_pinna(surface,root,spread,tangent,pinna_size,tint,fertile and t>.705)
 var end := axis[-1]
 var tangent := axis[-2].direction_to(end)
 _fern_pinna(surface,end-tangent*.009,tangent,side,.019 if not fertile else .014,green,fertile)

static func _fern_pinna(surface: SurfaceTool, base: Vector3, direction: Vector3, tangent: Vector3,
                       length: float, tone: Color, has_sori: bool) -> void:
 var across := (tangent-direction*tangent.dot(direction)).normalized()
 var normal := across.cross(direction)
 if normal.y<0:
  normal = -normal
 var half_width := length*(.129 if has_sori else .122)
 var center := base+direction*length*.42+normal*length*.037
 var band := 2.0 if has_sori else 0.0
 var previous := Vector3.ZERO
 var uv_previous := Vector2.ZERO
 for index in FERN_PINNA.size()+1:
  var shape: Vector2 = FERN_PINNA[index%FERN_PINNA.size()]
  var edge := shape.x*(.82 if has_sori and shape.x>1.0 else 1.0)
  var point := base+direction*length*shape.y+across*edge*half_width
  point -= normal*(absf(edge)*.00104+shape.y*shape.y*length*.049)
  var uv := Vector2(clampf(.5+shape.x*.36,0.0,1.0),band+shape.y)
  if index>0:
   var winding := (point-previous).cross(center-previous).dot(normal)
   var mid := Vector2(.5,band+.42)
   if winding>0.0:
    Forms.leaf_triangle(surface,point,previous,center,uv,uv_previous,mid,tone)
   else:
    Forms.leaf_triangle(surface,previous,point,center,uv_previous,uv,mid,tone)
  previous = point
  uv_previous = uv

static func _fern_scale(surface: SurfaceTool, base: Vector3, direction: Vector3, outward: Vector3,
                        length: float, tone: Color) -> void:
 var center := base+(direction*.58+outward*.17)*length
 var edge := direction.cross(outward)*length*.15
 var rib := center+outward*length*.10
 var tip := base+(direction*.91+outward*.49)*length
 Forms.triangle(surface,base,center-edge,rib,tone.darkened(.10))
 Forms.triangle(surface,base,rib,center+edge,tone)
 Forms.triangle(surface,rib,center-edge,tip,tone.lightened(.09))
 Forms.triangle(surface,rib,tip,center+edge,tone.darkened(.15))

static func _fern_fiddlehead(surface: SurfaceTool, rng: RandomNumberGenerator, ray: Vector3,
                                sensitive := false, foot := Vector3.ZERO) -> void:
 var side := ray.normalized().cross(Vector3.UP)
 var scale := ray.length()
 var center := foot+ray*.042+Vector3.UP*.140*scale
 var points := PackedVector3Array([foot+ray*.007-Vector3.UP*.016,foot+ray*.014+Vector3.UP*.044*scale,
  foot+ray*.019+Vector3.UP*.091*scale])
 var radii := PackedFloat32Array([.0035,.0032,.0029])
 for index in 20:
  var t := index/19.0
  var angle := PI-t*TAU*1.02
  var radius := lerpf(.018,.0028,t)
  points.append(center+(ray*cos(angle)+Vector3.UP*sin(angle)*scale)*radius)
  radii.append(lerpf(.0029,.0013,t))
 var color := Color("#8c4a4a") if sensitive else Color("#859268")
 if sensitive:
  surface.set_uv2(Vector2(.5,SENSITIVE_FIDDLE_UV))
 Forms.tube(surface,points,radii,color,7,.92,.024)
 for index in range(1,points.size()-1,2 if sensitive else 1):
  var direction := points[index-1].direction_to(points[index+1])
  for side_sign: float in [-1.0,1.0]:
   var base := points[index]+side*radii[index]*.74*side_sign
   var out := (side*side_sign+direction.cross(side)*rng.randf_range(-.75,.75)).normalized()
   var tone := Color("#bcb29a").lightened(rng.randf_range(-.11,.14))
   var length := rng.randf_range(.0033,.0075)*(0.47 if sensitive else 1.0)
   _fern_scale(surface,base,direction,out,length,tone)
 if sensitive:
  surface.set_uv2(Vector2(-1,-1))

static func _bluebead_lily(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var leaf_count := 2+variant
 for index in leaf_count:
  var heading := _radial(phase+index*TAU/leaf_count+rng.randf_range(-.34,.34))
  var size := Vector3(rng.randf_range(.145,.229),rng.randf_range(.032,.047),rng.randf_range(.048,.108))
  _bluebead_leaf(surface,heading,size,phase+index,
   Color("#284c2d").lerp(Color("#486a3e"),rng.randf_range(.15,.72)))
 # Some rosettes remain vegetative while nearby plants carry summer fruit.
 if variant==2:
  return
 var stalk_height := rng.randf_range(.19,.315)
 var lean := _radial(phase+.45)
 var hub := lean*.022+Vector3.UP*stalk_height
 Forms.tube(surface,[Vector3.DOWN*.016,hub*.37-lean*.004,hub*.72,hub],
  [.0019,.00158,.00125,.00096],Color("#71804b"),6,.96,.038)
 var count := rng.randi_range(3,5)
 for index in count:
  var ray := _radial(phase+index*TAU/count+rng.randf_range(-.22,.22))
  var stem := hub-Vector3.UP*(.002+.010*index/count)
  var center := hub+ray*rng.randf_range(.010,.022)+Vector3.UP*rng.randf_range(.008,.022)
  var berry := rng.randf_range(.0035,.0046)
  var axis := (ray*.24+Vector3.UP).normalized()
  Forms.tube(surface,[stem,stem.lerp(center,.53)-Vector3.UP*.003,center-axis*berry*.86],
   [.00083,.00067,.00046],Color("#627147"),5)
  var pigment := Color("#235198").lerp(Color("#396ab8"),rng.randf_range(.19,.78))
  if variant==1 and index==count-1:
   pigment = Color("#bbcbb2")
  surface.set_uv2(Vector2(.15,-1.42))
  Forms.cluster(surface,center,Vector3(berry,berry*1.12,berry),phase+index,pigment,15,10,.12)
  surface.set_uv2(Vector2(-1,-1))
  var scar := center+Vector3.UP*berry*1.11
  Forms.cluster(surface,scar,Vector3(.00052,.00012,.00048),phase,Color("#37414a"),6,3,.04)

static func _bluebead_leaf(surface: SurfaceTool, heading: Vector3, size: Vector3,
 phase: float, green: Color) -> void:
 var across := heading.cross(Vector3.UP)
 var grid := PackedVector3Array()
 var texcoords := PackedVector2Array()
 const ROWS := 14
 const COLUMNS := 7
 for row in ROWS:
  var along := row/float(ROWS-1)
  var blade := pow(sin(PI*along),.85)*lerpf(.64,1.11,along)
  var center := heading*(size.x*along)+Vector3.UP*(size.z*sin(along*PI*.71)-.007)
  center += across*(.008*sin(phase)*along*along)
  var lift := Vector3.UP.lerp(-heading,.29*(1.0-along)).normalized()
  for column in COLUMNS:
   var width := column/float(COLUMNS-1)
   var signed := width*2.0-1.0
   var margin := (1.0+.035*sin(14.0*along+phase))*size.y*blade
   var fold := (-.011*absf(signed)+.014*signed*signed)*blade
   grid.append(center+across*(signed*margin)+lift*fold)
   texcoords.append(Vector2(width,along))
 for row in ROWS-1:
  var tint := green.lightened(.055*sin(PI*row/float(ROWS-1)))
  for column in COLUMNS-1:
   var a := row*COLUMNS+column
   var b := a+1
   var c := a+COLUMNS
   var d := c+1
   if row>0:
    Forms.leaf_triangle(surface,grid[a],grid[c],grid[b],texcoords[a],texcoords[c],texcoords[b],tint)
   if row<ROWS-2:
    Forms.leaf_triangle(surface,grid[b],grid[c],grid[d],texcoords[b],texcoords[c],texcoords[d],tint)

static func _rock_polypody(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var count := 4+variant%2
 for frond in count:
  var yaw := phase+TAU*frond/count+rng.randf_range(-.26,.26)
  var direction := Vector3(cos(yaw),0,sin(yaw))
  var side := direction.cross(Vector3.UP)
  var base := direction*rng.randf_range(.008,.033)
  var reach := rng.randf_range(.135,.265)
  var lift := rng.randf_range(.060,.123)
  var end_height := rng.randf_range(.016,.092)
  var rachis := func(t: float) -> Vector3:
   return base+direction*reach*t+Vector3.UP*(lift*sin(PI*t*.86)+end_height*t)
  var axis := PackedVector3Array()
  var radii := PackedFloat32Array()
  for index in 12:
   var t := index/11.0
   axis.append(rachis.call(t))
   radii.append(lerpf(.00125,.00036,t))
  Forms.tube(surface,axis,radii,Color("#728552"),5,.96,.03)
  var green := Color("#3d653a").lerp(Color("#668846"),rng.randf_range(.12,.77))
  var pairs := rng.randi_range(10,13)
  # A narrow green strip joins the lobes along the blade and tapers to the tip.
  var margin := PackedVector3Array()
  for row in 22:
   var t := lerpf(.275,1.0,row/21.0)
   var center: Vector3 = rachis.call(t)
   var width := reach*.022*lerpf(.20,1.0,smoothstep(.26,.38,t))*(1.0-.95*smoothstep(.71,1.0,t))
   margin.append_array([center-side*width,center+side*width])
  for row in range(0,margin.size()-2,2):
   Forms.triangle(surface,margin[row],margin[row+1],margin[row+2],green)
   Forms.triangle(surface,margin[row+1],margin[row+3],margin[row+2],green)
  for pair in pairs:
   for hand: float in [-1.0,1.0]:
    var t := lerpf(.285,.977,(pair+.18+.13*hand)/pairs)
    var joint: Vector3 = rachis.call(t)
    var tangent := joint.direction_to(rachis.call(t+.025))
    var spread := (side*hand+tangent*(.28+.34*t)-Vector3.UP*(.10+.24*t)).normalized()
    var length := reach*.228*lerpf(.79,1.0,smoothstep(.30,.51,t))
    length *= 1.0-.84*smoothstep(.55,1.0,t)
    var half_width := reach*.031*(1.0-.67*smoothstep(.67,1.0,t))
    _polypody_lobe(surface,joint,spread,tangent,Vector2(length,half_width),
     green.lightened(rng.randf_range(-.055,.075)),frond==variant and pair>0 and pair<pairs-1)
  var tip := axis[-2].direction_to(axis[-1])
  _polypody_lobe(surface,axis[-1]-tip*.017,tip,side,Vector2(.021,.0037),green,false)

static func _polypody_lobe(surface: SurfaceTool, root: Vector3, lengthwise: Vector3,
 tangent: Vector3, size: Vector2, color: Color, fertile: bool) -> void:
 var across := (tangent-lengthwise*tangent.dot(lengthwise)).normalized()
 var up := across.cross(lengthwise).normalized()
 if up.y<0.0:
  up = -up
 # The lobes share the blade along the rachis. The outside tips are rounded.
 var outline := [Vector2(-.035,-.93),Vector2(.25,-1.0),Vector2(.70,-.78),Vector2(.94,-.46),
  Vector2(1.0,-.08),Vector2(.97,.35),Vector2(.76,.72),Vector2(.34,.96),Vector2(-.065,1.02)]
 var center := root+lengthwise*size.x*.43+up*.00088
 for index in outline.size():
  var a: Vector2 = outline[index]*size
  var b: Vector2 = outline[(index+1)%outline.size()]*size
  var first := root+lengthwise*a.x+across*a.y
  var next := root+lengthwise*b.x+across*b.y
  if (first-center).cross(next-center).dot(up)>0.0:
   Forms.triangle(surface,center,next,first,color)
  else:
   Forms.triangle(surface,center,first,next,color)
 if not fertile:
  return
 # Round sori sit in two rows on the lower face, either side of the lobe midvein.
 for slot in 4:
  var t := .25+slot*.15
  var radius := minf(.00165,size.y*.28)*(1.0-.07*slot)
  for hand: float in [-1.0,1.0]:
   var base := root+lengthwise*size.x*t+across*size.y*.45*hand-up*.00031
   var peak := base-up*radius*.42
   for edge in 7:
    var a := Vector2.from_angle(edge*TAU/7.0)*radius
    var b := Vector2.from_angle((edge+1)*TAU/7.0)*radius
    Forms.triangle(surface,peak,base+lengthwise*a.x+across*a.y,
     base+lengthwise*b.x+across*b.y,Color("#ad6c38").darkened(float(edge%3)*.065))

static func _mountain_woodsorrel(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var foliage := Color("#4b733f")
 var stem := Color("#68523b")
 for leaf in 5+variant:
  var heading := _radial(phase+leaf*2.399963)
  var root := heading*rng.randf_range(.003,.028)+Vector3.DOWN*.005
  var length := rng.randf_range(.024,.057)
  var joint := root+heading*rng.randf_range(.019,.044)+Vector3.UP*length
  var elbow := root.lerp(joint,.55)-heading*.003
  Forms.tube(surface,[root,elbow,joint],[.00088,.00069,.00043],stem,5,.92,.031)
  var lean := .53 if variant==1 and leaf%3==0 else rng.randf_range(.07,.27)
  var turn := phase+.59*leaf
  for leaflet in 3:
   var inward := _radial(turn+leaflet*TAU/3.0)
   var axis := (inward+Vector3.DOWN*lean).normalized()
   var extent := rng.randf_range(.0063,.0125)
   _woodsorrel_leaflet(surface,joint,axis,extent,foliage.lightened(rng.randf_range(-.14,.13)))
 for bloom in (1 if variant==2 else 2):
  var heading := _radial(phase+.32+2.17*bloom)
  var root := heading*.018+Vector3.DOWN*.005
  var crest := root+heading*.031+Vector3.UP*rng.randf_range(.067,.102)
  var end := crest+heading*.006+Vector3.DOWN*.0036
  Forms.tube(surface,[root,root.lerp(crest,.59)-heading*.004,crest,end],
   [.00103,.00084,.00070,.00059],Color("#88684c"),6)
  var face := (Vector3.UP*.85+heading*.57).normalized()
  _woodsorrel_flower(surface,end,face,phase+bloom,variant)

static func _woodsorrel_leaflet(surface: SurfaceTool, base: Vector3, direction: Vector3,
 radius: float, green: Color) -> void:
 # The broad notch is opposite the attachment on each of the three heart-shaped leaflets.
 const EDGE := [
  Vector2(0,0), Vector2(.35,.12), Vector2(.68,.35), Vector2(.89,.60),
  Vector2(.84,.85), Vector2(.58,.996), Vector2(.30,.973), Vector2(.13,.875),
  Vector2(0,.766), Vector2(-.13,.875), Vector2(-.31,.979), Vector2(-.54,.993),
  Vector2(-.79,.86), Vector2(-.87,.62), Vector2(-.69,.34), Vector2(-.34,.12),
 ]
 var cross := direction.cross(Vector3.UP).normalized()
 var up := cross.cross(direction)
 var crease := base+direction*radius*.51+up*radius*.065
 for edge in EDGE.size():
  var a: Vector2 = EDGE[edge]
  var b: Vector2 = EDGE[(edge+1)%EDGE.size()]
  var rim_a := base+radius*(cross*a.x+direction*a.y+up*(.098*absf(a.x)-.020*a.y))
  var rim_b := base+radius*(cross*b.x+direction*b.y+up*(.098*absf(b.x)-.020*b.y))
  var inner_a := crease.lerp(rim_a,.56)+up*radius*.014
  var inner_b := crease.lerp(rim_b,.56)+up*radius*.014
  var ink := green.lightened(.016*sin(edge*1.2))
  Forms.triangle(surface,crease,inner_a,inner_b,ink)
  Forms.triangle(surface,inner_a,rim_a,rim_b,ink)
  Forms.triangle(surface,inner_a,rim_b,inner_b,ink)
  if edge in [0,3,6,8,11,14]:
   var branch := crease.lerp(rim_a,.75)+up*.00013
   var fine := cross*.00014
   Forms.triangle(surface,crease+up*.00013-fine,branch,crease+up*.00013+fine,green.lightened(.19))

static func _woodsorrel_flower(surface: SurfaceTool, center: Vector3, face: Vector3,
 phase: float, stage: int) -> void:
 var side := face.cross(Vector3.RIGHT).normalized()
 var up := side.cross(face)
 for petal in 5:
  var ray := side.rotated(face,phase+petal*TAU/5.0)
  var across := ray.cross(face)
  Forms.leaflet(surface,center-face*.001,center+ray*.0027+face*.0015,across,.00052,.00023,Color("#6e7b41"))
  if stage==2:
   continue
  var length := .0087 if stage==0 else .0073
  var spread := .0038 if stage==0 else .0028
  var previous := PackedVector3Array()
  for row in 9:
   var t := row/8.0
   var rounded := 1.0-.79*smoothstep(.73,1.0,t)
   var width := spread*lerpf(.09,1.0,pow(sin(t*PI*.67),.79))*rounded
   var sites := PackedVector3Array()
   for col in 5:
    var cross := (col-2)*.5
    var notch := (1.0-absf(cross))*.00029*pow(t,8.0)
    var lip := ray*(length*t-notch)+across*width*cross
    var cup := face*(.0026*t+.0011*t*t*cross*cross)
    sites.append(center+lip+cup)
   if row>0:
    var milk := Color("#eee7e1").lerp(Color("#f4e98b"),maxf(0.0,1.0-t*3.7))
    for edge in 4:
     Forms.triangle(surface,previous[edge],sites[edge],previous[edge+1],milk)
     Forms.triangle(surface,previous[edge+1],sites[edge],sites[edge+1],milk)
    if row>1:
     for vein: int in [1,2,3]:
      var start := previous[vein]+face*.00007
      var end := sites[vein]+face*.00007
      var fine := across*(.000120-.000052*t)
      var pink := Color("#a75583").lerp(milk,t*.39)
      Forms.triangle(surface,start-fine,end,start+fine,pink)
      Forms.triangle(surface,start+fine,end,end+fine*.58,pink)
   previous = sites
 if stage==2:
  Forms.cluster(surface,center+face*.0036,Vector3(.0027,.0044,.0025),phase,Color("#7a8b52"),10,5,.33)
  for lobe in 5:
   var radial := side.rotated(face,phase+lobe*TAU/5.0)
   var mid := center+face*.0035+radial*.0026
   Forms.triangle(surface,center+radial*.0012,mid+up*.00038,center+face*.0073+radial*.0012,Color("#99a06b"))
 else:
  Forms.cluster(surface,center+face*.0019,Vector3(.00125,.00135,.00125),phase,Color("#c4ab58"),8,4)

static func _bunchberry(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var axis := _radial(phase)
 var side := axis.cross(Vector3.UP)
 var root := Vector3.DOWN*.040
 var stems := [Vector3.ZERO,axis*.072-side*.034,-axis*.057+side*.049]
 var rhizome := Color("#694d3b")
 for index in range(1,stems.size()):
  var foot: Vector3 = stems[index]+Vector3.DOWN*.043
  Forms.tube(surface,[root,root.lerp(foot,.58)-Vector3.UP*.011,foot],[.00175,.00140,.0010],rhizome,6)
 for index in stems.size():
  var mature := index==0 or (variant>0 and index==1)
  var height := rng.randf_range(.115,.158) if mature else rng.randf_range(.064,.107)
  var angle := phase+index*2.399963+rng.randf_range(-.21,.21)
  _bunchberry_shoot(surface,rng,stems[index],angle,height,mature,variant,index)

static func _bunchberry_shoot(surface: SurfaceTool, rng: RandomNumberGenerator, foot: Vector3, phase: float,
                             height: float, mature: bool, stage: int, index: int) -> void:
 var crown := foot+_radial(phase)*rng.randf_range(.008,.019)+Vector3.UP*height
 var knee := foot.lerp(crown,.47)-_radial(phase)*.005
 var stem := Color("#607552")
 Forms.tube(surface,[foot-Vector3.UP*.047,knee,crown],[.00195,.00145,.00095],stem,6)
 var green := Color("#325633").lerp(Color("#42643a"),rng.randf())
 if stage==2:
  green = green.lerp(Color("#783b4a"),rng.randf_range(.19,.55) if index>0 else .14)
 for side: float in [-1.0,1.0]:
  var heading := _radial(phase+PI*.37)*side
  _bunchberry_leaf(surface,knee,heading,rng.randf_range(.009,.016),green.darkened(.06),rng)
 for pair in (3 if mature else 2):
  var yaw := phase+pair*PI/(3.0 if mature else 2.0)
  var joint := crown-Vector3.UP*(.0011*pair)
  for side: float in [-1.0,1.0]:
   var heading := _radial(yaw+rng.randf_range(-.14,.14))*side
   var reach := rng.randf_range(.039,.062)*(1.0 if mature else .78)
   var tint := green.lightened(rng.randf_range(-.08,.13))
   if stage==2 and (pair+index)%3==2:
    tint = tint.lerp(Color("#763d42"),.43)
   _bunchberry_leaf(surface,joint,heading,reach,tint,rng)
 if not mature:
  return
 var receptacle := crown+Vector3.UP*rng.randf_range(.019,.024)+_radial(phase+.64)*.004
 Forms.tube(surface,[crown,crown.lerp(receptacle,.59),receptacle],[.00124,.00102,.00079],stem,6)
 if stage==2:
  _bunchberry_fruit(surface,receptacle,phase,rng)
 else:
  _bunchberry_flowerhead(surface,receptacle,phase,stage==1,rng)

static func _bunchberry_leaf(surface: SurfaceTool, joint: Vector3, heading: Vector3,
                            length: float, tint: Color, rng: RandomNumberGenerator) -> void:
 const OUTLINE := [Vector2(0,0),Vector2(-.59,.11),Vector2(-.93,.27),Vector2(-1,.44),
  Vector2(-.91,.60),Vector2(-.67,.76),Vector2(-.27,.92),Vector2(0,1),Vector2(.21,.92),
  Vector2(.60,.78),Vector2(.90,.62),Vector2(1,.45),Vector2(.91,.28),Vector2(.55,.12)]
 var base := joint+heading*length*.078+Vector3.UP*.0017
 var tip := base+heading*length+Vector3.UP*length*rng.randf_range(-.17,.07)
 var across := heading.cross(Vector3.UP)*length*rng.randf_range(.245,.313)
 Forms.tube(surface,[joint,base],[.00069,.00053],tint.lightened(.11),5)
 _outline_leaf(surface,OUTLINE,base,tip,across,length*.074,tint)

static func _bunchberry_flowerhead(surface: SurfaceTool, base: Vector3, phase: float, open: bool,
                                 rng: RandomNumberGenerator) -> void:
 var white := Color("#eae9d6") if open else Color("#dadfbd")
 for bract in 4:
  var facing := _radial(phase+bract*PI*.5)
  var across := facing.cross(Vector3.UP)
  var length := rng.randf_range(.0145,.0203)*(1.10 if bract%2==0 else .86)
  var width := length*rng.randf_range(.30,.41)
  var heel := base+facing*.0024
  var crest := heel+facing*length*.39+Vector3.UP*.0026
  var tip := heel+facing*length+Vector3.UP*rng.randf_range(.0007,.0030)
  var points := [heel,heel+facing*length*.29-across*width*.88,heel+facing*length*.61-across*width,
   tip-facing*length*.20-across*width*.66,tip-facing*length*.095-across*width*.31,tip,
   tip-facing*length*.086+across*width*.31,tip-facing*length*.20+across*width*.64,
   heel+facing*length*.62+across*width,heel+facing*length*.30+across*width*.88]
  for edge in points.size():
   var color := white.lightened(.06 if edge in [1,2,3] else -.035)
   if edge in [4,5] and not open:
    color = white.lerp(Color("#a0ae6b"),.32)
   Forms.triangle(surface,crest,points[edge],points[(edge+1)%points.size()],color)
 for floret in 19:
  var progress := sqrt((floret+.43)/19.0)
  var angle := phase+floret*2.399963
  var radial := _radial(angle)
  var joint := base+radial*progress*.0066
  var heart := joint+Vector3.UP*(.0024+.0034*(1.0-progress))
  var green := Color("#8c9a59").lightened(.13*sin(floret*1.47))
  Forms.tube(surface,[joint,heart],[.00057,.00071],green,5)
  if not open and floret%4!=1:
   Forms.tube(surface,[heart,heart+Vector3.UP*.0011,heart+Vector3.UP*.0021],
    [.00069,.00086,.00031],Color("#c0c494"),5)
   continue
  for petal in 4:
   var face := _radial(angle+petal*PI*.5)
   var across := face.cross(Vector3.UP)*.00053
   var shoulder := heart+face*.00086+Vector3.UP*.00026
   var tip := heart+face*.00145+Vector3.UP*.00076
   var ivory := Color("#efedd8").darkened(.095*sin(petal*1.83+floret))
   Forms.triangle(surface,heart,shoulder-across,tip,ivory)
   Forms.triangle(surface,heart,tip,shoulder+across,ivory)
   var anther := heart+Vector3.UP*.0014+face*.00067
   Forms.triangle(surface,heart,anther+across*.26,anther-across*.26,Color("#bc9f59"))

static func _bunchberry_fruit(surface: SurfaceTool, base: Vector3, phase: float, rng: RandomNumberGenerator) -> void:
 var count := rng.randi_range(8,11)
 for index in count:
  var radial := _radial(phase+index*2.399963)
  var ring := sqrt((index+.33)/count)
  var center := base+radial*(ring*.0102)+Vector3.UP*(.0067+.0072*(1.0-ring))
  var size := rng.randf_range(.0032,.00415)
  var tint := Color("#a71e25").lerp(Color("#d93625"),rng.randf_range(.1,.82))
  Forms.tube(surface,[base,center-Vector3.UP*size*.56],[.00064,.00041],Color("#825343"),5)
  surface.set_uv2(Vector2(-1,-1.42))
  Forms.cluster(surface,center,Vector3(size,size*.97,size),float(index),tint,9,6,.25)
  surface.set_uv2(Vector2(-1,-1))
  var scar := center+(Vector3.UP+radial*.30).normalized()*size*.985
  Forms.cluster(surface,scar,Vector3(.00041,.00014,.00038),phase,Color("#693629"),6,3,.13)

static func _blueberry(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.049,.212,7,19+variant,SOIL_TONE)
 var phase := rng.randf_range(0,TAU)
 for stem in 5+variant:
  var outward := _radial(phase+stem*2.4+rng.randf_range(-.26,.26))
  var side := outward.cross(Vector3.UP)
  var top := outward*rng.randf_range(.115,.245)+Vector3.UP*rng.randf_range(.18,.40)
  var bend := top*.56+outward*.057
  Forms.tube(surface,[Vector3.DOWN*.026,bend,top],[.0049,.0026,.00072],Color("#725341"),5)
  _blueberry_leaves(surface,rng,bend,top,outward,7+variant)
  if stem%2==0:
   var short_shoot := bend*.70+outward*.052+side*.032+Vector3.UP*.041
   Forms.tube(surface,[bend*.50,bend*.79+outward*.018,short_shoot],[.0019,.0014,.00057],
    Color("#785d49"),5)
   _blueberry_leaves(surface,rng,bend*.79+outward*.018,short_shoot,outward,5)
  for branch in 1+stem%2:
   var heading := (outward+side*float(branch*2-1)*.83).normalized()
   var fork := bend.lerp(top,.10+branch*.34)
   var twig := fork+heading*rng.randf_range(.055,.113)+Vector3.UP*rng.randf_range(.047,.097)
   var elbow := fork.lerp(twig,.54)+heading*.009
   Forms.tube(surface,[fork,elbow,twig],[.0022,.0014,.00055],Color("#77614c"),5)
   _blueberry_leaves(surface,rng,elbow,twig,heading,5)
   if (stem+branch)%2==0:
    _blueberry_raceme(surface,rng,twig,heading,variant)
  if stem%3!=2:
   _blueberry_raceme(surface,rng,top,outward,variant)

static func _blueberry_leaves(surface: SurfaceTool, rng: RandomNumberGenerator, foot: Vector3,
 tip: Vector3, outward: Vector3, count: int) -> void:
 var side := outward.cross(Vector3.UP)
 var phase := rng.randf_range(0,TAU)
 for row in count:
  var around := phase+float(row)*2.40
  var along := (row+.20)/count
  var joint := foot.lerp(tip,along)
  var lift := rng.randf_range(-.16,.39)+along*.24
  var heading := (side*sin(around)+outward*cos(around)+Vector3.UP*lift).normalized()
  var length := rng.randf_range(.019,.033)*(1.0-.27*pow(along,3.0))
  var blade := joint+heading*.0028
  var green := Color("#375e28").lerp(Color("#779343"),rng.randf_range(.12,.82))
  Forms.tube(surface,[joint,blade],[.00074,.00048],Color("#7c7947"),4)
  _outline_leaf(surface,BLUEBERRY_LEAF,blade,blade+heading*length,
   heading.cross(Vector3.UP).normalized()*length*rng.randf_range(.22,.27),length*.072,green,false)

static func _blueberry_raceme(surface: SurfaceTool, rng: RandomNumberGenerator, tip: Vector3,
 outward: Vector3, stage: int) -> void:
 var side := outward.cross(Vector3.UP)
 var axis := (outward*.83+Vector3.UP*.55).normalized()
 var length := rng.randf_range(.016,.026)
 var count := rng.randi_range(4,6)
 var stalk := Color("#827550") if stage==0 else Color("#6f794a")
 var elbow := tip+axis*length*.48
 var apex := tip+axis*length-outward*.003-Vector3.UP*.003
 Forms.tube(surface,[tip,elbow,apex],[.00074,.00047,.00024],stalk,4)
 for flower in count:
  var along := (flower+rng.randf_range(.24,.66))/count
  var angle := flower*2.4+rng.randf_range(-.40,.40)
  var spread := side*cos(angle)+outward*sin(angle)*.77
  var joint := tip.lerp(elbow,along*2.0) if along<.50 else elbow.lerp(apex,along*2.0-1.0)
  var reach := rng.randf_range(.0055,.010)
  var turn := joint+spread*reach*.40+Vector3.UP*.0011
  var pedicel := joint+spread*reach+Vector3.DOWN*rng.randf_range(.0025,.005)
  Forms.tube(surface,[joint,turn,pedicel],[.00048,.00038,.00028],stalk,4)
  var heading := (pedicel-turn+Vector3.DOWN*.002).normalized()
  if stage==0:
   _blueberry_bell(surface,rng,pedicel,heading)
  else:
   var ripeness := rng.randf_range(.75,1.0) if stage==2 else rng.randf_range(.0,.34)
   _blueberry_berry(surface,rng,pedicel,heading,ripeness)

static func _blueberry_bell(surface: SurfaceTool, rng: RandomNumberGenerator, base: Vector3,
 axis: Vector3) -> void:
 const SIDES := 15
 var across := Vector3.UP.cross(axis).normalized()
 var other := axis.cross(across)
 var size := rng.randf_range(.0045,.0063)
 var blush := rng.randf_range(.0,.54)
 var petal := Color("#fcf5df").lerp(Color("#e7b3c0"),blush)
 # A swollen corolla narrows to an open mouth with five slightly curled lobes.
 var profile := [Vector2(.14,.11),Vector2(.31,.27),Vector2(.34,.56),
  Vector2(.24,.84),Vector2(.235,1.0),Vector2(.125,.94),Vector2(.083,.69)]
 var rings: Array[PackedVector3Array] = []
 for row in profile.size():
  var section: Vector2 = profile[row]
  var ring := PackedVector3Array()
  for edge in SIDES:
   var angle := float(edge)*TAU/SIDES
   var lobe := cos(angle*5.0) if row in [4,5] else 0.0
   var radial := across*cos(angle)+other*sin(angle)
   ring.append(base+size*(axis*(section.y+lobe*.033)+radial*(section.x+lobe*.022)))
  rings.append(ring)
 surface.set_uv2(Vector2(0,BLUEBERRY_BELL_UV))
 for edge in SIDES:
  var next := (edge+1)%SIDES
  var calyx_tip := rings[0][edge]+size*(axis*.15+
   (rings[0][edge]-base-axis*size*.11).normalized()*.076)
  if edge%3==0:
   Forms.triangle(surface,base,calyx_tip,rings[0][next],Color("#99a765"))
  for row in range(1,rings.size()):
   var tint := petal.lightened(.028*cos(edge*TAU/3.0)+.024*row)
   if row>=5:
    tint = petal.darkened(.18 if row==5 else .32)
   Forms.triangle(surface,rings[row-1][edge],rings[row][edge],rings[row-1][next],tint)
   Forms.triangle(surface,rings[row-1][next],rings[row][edge],rings[row][next],tint)
  Forms.triangle(surface,rings[-1][edge],base+axis*size*.65,rings[-1][next],Color("#ad9465"))
 surface.set_uv2(Vector2(-1,-1))
 Forms.tube(surface,[base+axis*size*.65,base+axis*size*.99],[size*.032,size*.057],Color("#c5c78c"),5)

static func _blueberry_berry(surface: SurfaceTool, rng: RandomNumberGenerator, base: Vector3,
 axis: Vector3, ripeness: float) -> void:
 const SIDES := 15
 var across := Vector3.UP.cross(axis).normalized()
 var other := axis.cross(across)
 var radius := rng.randf_range(.00335,.00485)*lerpf(.84,1.0,ripeness)
 var bloom := smoothstep(.38,.93,ripeness)
 var green := Color("#b6be77").lerp(Color("#c99499"),smoothstep(.10,.35,ripeness))
 var blue := Color("#41557d").lerp(Color("#839dbd"),bloom*rng.randf_range(.56,.93))
 var skin := green.lerp(blue,smoothstep(.48,.73,ripeness))
 # The final two rings form the persistent calyx around a recessed flower scar.
 var profile := [Vector2(.29,.03),Vector2(.78,.27),Vector2(1.0,.77),
  Vector2(.91,1.23),Vector2(.58,1.54),Vector2(.36,1.64),Vector2(.23,1.43)]
 var rings: Array[PackedVector3Array] = []
 for row in profile.size():
  var section: Vector2 = profile[row]
  var ring := PackedVector3Array()
  for edge in SIDES:
   var angle := TAU*edge/SIDES
   var tooth := cos(edge*TAU/3.0) if row==5 else 0.0
   var radial := across*cos(angle)+other*sin(angle)
   ring.append(base+radius*(axis*(section.y+tooth*.105)+radial*(section.x+tooth*.10)))
  rings.append(ring)
 surface.set_uv2(Vector2(bloom,BLUEBERRY_FRUIT_UV))
 for edge in SIDES:
  var next := (edge+1)%SIDES
  Forms.triangle(surface,base,rings[0][edge],rings[0][next],skin)
  for row in range(1,rings.size()):
   var shade := skin if row<5 else skin.darkened(.12 if row==5 else .43)
   Forms.triangle(surface,rings[row-1][edge],rings[row][edge],rings[row-1][next],shade)
   Forms.triangle(surface,rings[row-1][next],rings[row][edge],rings[row][next],shade)
  Forms.triangle(surface,rings[-1][edge],base+axis*radius*1.40,rings[-1][next],skin.darkened(.53))
 surface.set_uv2(Vector2(-1,-1))

static func _cabbage(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.005,.044,.204,7,23+variant,SOIL_TONE)
 for stem in 4+variant*2:
  var direction := _radial(stem*2.4+rng.randf_range(-.26,.24))
  var across := Vector3(-direction.z,0,direction.x)
  var inner := (stem%3)==0
  var height := rng.randf_range(.26,.43)*(1.2 if inner else .81)
  var reach := rng.randf_range(.28,.47)*(.75 if inner else 1.13)
  var start := direction*.083+Vector3.UP*height*.48
  var tip := start+Vector3.UP*height*.42+direction*reach
  Forms.tube(surface,[Vector3.DOWN*.022,start*.54,start,start.lerp(tip,.28)],
   [.014,.011,.008,.003],Color("#536a40"),6)
  var strip := PackedVector3Array()
  var tip_drop := rng.randf_range(.02,.13) if not inner else 0.0
  for row in 15:
   var t := row/14.0
   var bend := sin(t*PI)*.145-tip_drop*t*t
   strip.append(start.lerp(tip,t)+Vector3.UP*bend+across*.042*sin(PI*t)*float(stem%2*2-1))
  var color := Color("#416533").lerp(Color("#7b9854"),rng.randf_range(.0,.68) if inner else rng.randf_range(.0,.28))
  _ribbon(surface,strip,rng.randf_range(.105,.166)*(.85 if inner else 1.0),across,color,true)

static func _dry_sedge(surface: SurfaceTool, rng: RandomNumberGenerator, stage: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var offset := _radial(phase)*rng.randf_range(.038,.052)
 var root := Vector3.DOWN*.039
 Forms.tube(surface,[root,root+offset*.56-Vector3.UP*.006,root+offset],
  [.00145,.00125,.00090],Color("#805b44"),5,1.0,.05)
 for fan in 2:
  var center := offset*fan
  var count := 11 if fan==0 else 8
  for blade in count:
   var angle := phase+blade*2.399963+fan*1.64+rng.randf_range(-.33,.33)
   var direction := _radial(angle)
   var across := direction.cross(Vector3.UP)
   var root_shoot := center+direction*rng.randf_range(.002,.012)-Vector3.UP*.033
   var old := blade in [3,7]
   var upright := blade<4 and not old
   var length := rng.randf_range(.141,.303)*(.81 if stage==1 or upright else 1.0)
   var height := rng.randf_range(.077,.176)*(.52 if old else 1.0)
   var curl := rng.randf_range(2.55,2.98) if not upright else rng.randf_range(1.63,2.28)
   var path := PackedVector3Array()
   for row in 8:
    var t := float(row)/7.0
    var rise := height*sin(t*curl)
    path.append(root_shoot+direction*length*pow(t,1.65)+across*.034*sin(t*2.45)*t+Vector3.UP*rise)
   var green := Color("#4c703b").lerp(Color("#79934f"),rng.randf_range(.07,.73))
   var tone := Color("#a08c59").lightened(rng.randf_range(-.07,.12)) if old else green
   _ribbon(surface,path,rng.randf_range(.00100,.00173)*(.76 if old else 1.0),across,tone,false,not old)
  # The short reddish lower sheaths split into fine strands at the base.
  var sheath := Color("#774b41")
  Forms.tube(surface,[center-Vector3.UP*.035,center+Vector3.UP*.009,center+Vector3.UP*.033],
   [.0041,.0049,.0023],sheath,7,.83,.11)
  for strand in 5:
   var ray := _radial(phase+strand*2.399963)
   var foot := center+ray*.0044
   var tip := foot+ray*.014+Vector3.UP*rng.randf_range(.012,.024)
   var edge := ray.cross(Vector3.UP)*.00073
   Forms.triangle(surface,foot-edge,foot+edge,tip,sheath.lightened(.20+.18*rng.randf()))
 if stage==0:
  return
 for culm in 2:
  _dry_sedge_culm(surface,rng,offset*culm,phase+culm*2.17,stage==1)

static func _dry_sedge_culm(surface: SurfaceTool, rng: RandomNumberGenerator, root: Vector3,
                            phase: float, flowering: bool) -> void:
 var heading := _radial(phase)
 var spike_base := root+heading*rng.randf_range(.026,.060)+Vector3.UP*rng.randf_range(.174,.252)
 var bend := root.lerp(spike_base,.57)-heading*.013+heading.cross(Vector3.UP)*.0042
 var axis := bend.direction_to(spike_base)
 var green := Color("#688147")
 Forms.tube(surface,[root-Vector3.UP*.023,bend,spike_base],
  [.00120,.00092,.00059],green,3,1.0,0.0)
 _dry_sedge_terminal(surface,spike_base,axis,heading,phase,rng.randf_range(.014,.022),flowering)
 var lateral := heading.cross(axis).normalized()
 var count := rng.randi_range(2,3)
 for spike in count:
  var ray := lateral.rotated(axis,phase+spike*2.62)
  var joint := spike_base-axis*(.005+spike*.008)
  var outward := (axis+ray*.52).normalized()
  var foot := joint+ray*(.0016+.0009*spike)+axis*.0008
  Forms.tube(surface,[joint,foot],[.00055,.00036],green,4,1.0,0.0)
  var length := rng.randf_range(.0064,.0102)
  Forms.tube(surface,[foot,foot+outward*length],[.00064,.00027],green.darkened(.18),5)
  for floret in rng.randi_range(5,8):
   var t := (floret+.4)/8.0
   var normal := ray.rotated(outward,floret*2.399963+phase)
   var base := foot+outward*(length*t)+normal*.00056
   var face := (normal*.68+outward).normalized()
   _dry_sedge_sac(surface,base,face,normal,phase+floret,flowering,rng)
  if spike==count-1:
   var tip := joint+ray*.013+axis*.022
   Forms.leaflet(surface,joint,tip,axis.cross(ray),.00074,.00060,green.darkened(.08))

static func _dry_sedge_terminal(surface: SurfaceTool, base: Vector3, axis: Vector3, heading: Vector3,
                                phase: float, length: float, flowering: bool) -> void:
 var side := axis.cross(heading).normalized()
 var tip := base+axis*length
 var chestnut := Color("#644941") if flowering else Color("#6b574b")
 Forms.tube(surface,[base,base.lerp(tip,.15),base.lerp(tip,.74),tip],
  [.00061,.00098,.00087,.00022],chestnut,6,1.0,0.0)
 for floret in 20:
  var t := (floret+.6)/20.0
  var ray := side.rotated(axis,phase+floret*2.399963)
  var root := base.lerp(tip,t)+ray*.00077
  var width := axis.cross(ray)*.00064
  var crest := root+axis*.00140+ray*.00083
  var end := root+axis*.00238+ray*.00041
  Forms.triangle(surface,root,crest-width,end,chestnut.lightened(.18))
  Forms.triangle(surface,root,end,crest+width,chestnut.lightened(.11*sin(floret*3.2)))
  Forms.triangle(surface,crest+width,crest+width*.74+ray*.00018,end,Color("#b9a588"))
  if not flowering or floret>15 or floret%3==0:
   continue
  var filament := crest+ray*.00160+axis*.00049
  Forms.triangle(surface,crest-width*.10,crest+width*.10,filament,Color("#e6d5a3"))
  var anther := filament-axis*(.0019+.00038*sin(floret*1.81))+ray*.00067
  Forms.tube(surface,[filament,filament.lerp(anther,.31),anther],
   [.00016,.00033,.00016],Color("#ead58e"),5,1.0,.02)

static func _dry_sedge_sac(surface: SurfaceTool, base: Vector3, axis: Vector3, outward: Vector3,
                           phase: float, flowering: bool, rng: RandomNumberGenerator) -> void:
 var size := rng.randf_range(.0029,.0040)*(.69 if flowering else 1.0)
 var tip := base+axis*size
 var tone := Color("#8a9052").lerp(Color("#b0a16c"),rng.randf_range(.17,.82))
 if flowering:
  tone = tone.darkened(.18)
 Forms.tube(surface,[base,base+axis*size*.22,base+axis*size*.57,base+axis*size*.75,tip],
  [size*.10,size*.26,size*.23,size*.12,size*.040],tone,6,.81,.03)
 var edge := outward.cross(axis).normalized()
 var shoulder := base+axis*size*.40+outward*size*.27
 var scale_tip := base+axis*size*.89+outward*size*.41
 var scale := Color("#81584e").lightened(.13*sin(phase*2.61))
 Forms.triangle(surface,base,shoulder-edge*size*.21,scale_tip,scale.lightened(.10))
 Forms.triangle(surface,base,scale_tip,shoulder+edge*size*.21,scale)
 if flowering:
  for arm in 3:
   var ray := edge.rotated(axis,(arm-1)*.94)
   var fork := tip+axis*.00083+ray*.00048
   var curve := tip+axis*.00141+ray*.00142
   var end := curve-axis*.00038+ray*.00064
   var half_width := axis.cross(ray)*.000079
   var ivory := Color("#efe6cf")
   Forms.triangle(surface,tip-half_width,tip+half_width,fork,ivory)
   Forms.triangle(surface,fork-half_width,fork+half_width,curve,ivory)
   Forms.triangle(surface,curve-half_width,curve+half_width,end,ivory)
 else:
  var seam := edge*size*.041
  for side: float in [-1.0,1.0]:
   var tooth := tip+axis*.00038+seam*side*1.5
   Forms.triangle(surface,tip-seam,tip+seam,tooth,Color("#b4a077"))
  for hair in 6:
   var normal := edge.rotated(axis,(hair+phase)*2.399963)
   var root := base+axis*size*(.28+.081*hair)+normal*size*.18
   var end := root+axis*.00029+normal*.00017
   var width := axis.cross(normal)*.000055
   Forms.triangle(surface,root-width,root+width,end,tone.lightened(.20))

static func _iris(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.008,.039,.165,7,43,SOIL_TONE)
 var phase := rng.randf_range(0,TAU)
 var axis := _radial(phase)
 for fan in 2:
  var base := axis*float(fan)*.079
  var side := axis.rotated(Vector3.UP,.46*fan)
  for blade in 6:
   var reach := (blade-2.6)*rng.randf_range(.055,.080)
   var height := rng.randf_range(.43,.63)-.31*absf(reach)
   var tint := Color("#537854").lerp(Color("#688765"),rng.randf())
   _iris_blade(surface,base+side*((blade-2.6)*.004),side,height,reach,tint)
 for stem in 2:
  var base := axis*stem*.079
  var tip := base+axis*(.033+stem*.044)+Vector3.UP*rng.randf_range(.59,.73)
  var branch := base.lerp(tip,.87)
  var leaf_green := Color("#587b4d")
  Forms.tube(surface,[base-Vector3.UP*.013,base.lerp(tip,.54),branch,tip],[.0060,.0050,.0037,.0027],leaf_green,6)
  var bloom_size := rng.randf_range(.86,1.06)
  var bud_direction := _radial(phase+.92+stem*2.8)
  if variant==2 or (variant==1 and stem==0):
   var ripe := variant==2 and stem==0
   _iris_pod(surface,tip,bud_direction,bloom_size,ripe)
   continue
  _iris_bloom(surface,tip,phase+stem*1.21,bloom_size)
  var bud := branch+bud_direction*.041+Vector3.UP*.036
  Forms.tube(surface,[branch,branch.lerp(bud,.46),bud],[.0031,.0028,.0016],leaf_green,5)
  var end := bud+bud_direction*.021+Vector3.UP*.027
  _rounded_lobe(surface,bud-Vector3.UP*.009,end,bud_direction.cross(Vector3.UP)*.008,Vector3.UP*.002,leaf_green)
  Forms.tube(surface,[bud,bud.lerp(end,.46),end],[.0044,.0060,.0007],Color("#8175b2"),7)

static func _iris_blade(surface: SurfaceTool, base: Vector3, axis: Vector3, height: float,
                        reach: float, green: Color) -> void:
 var previous := PackedVector3Array([base-axis*.003,base,base+axis*.003])
 var fold := axis.cross(Vector3.UP)
 for row in range(1,10):
  var t := row/9.0
  var middle := base+Vector3.UP*height*sin(t*1.67)+axis*reach*t*t
  var width := .0125*lerpf(.40,1.0,smoothstep(0.0,.20,t))*(1.0-.98*pow(t,3.1))
  var current := PackedVector3Array([middle-axis*width,middle+fold*width*.24,middle+axis*width])
  for side in 2:
   var tone := green.lightened(.095 if side==0 else -.083)
   var u0 := side*.5
   var u1 := (side+1)*.5
   var v0 := t-1.0/9.0
   Forms.leaf_triangle(surface,previous[side],current[side],previous[side+1],
    Vector2(u0,v0),Vector2(u0,t),Vector2(u1,v0),tone)
   Forms.leaf_triangle(surface,previous[side+1],current[side],current[side+1],
    Vector2(u1,v0),Vector2(u0,t),Vector2(u1,t),tone)
  previous = current

static func _iris_pod(surface: SurfaceTool, base: Vector3, heading: Vector3, scale: float, ripe: bool) -> void:
 var axis := (Vector3.UP+heading*.42).normalized()
 var across := heading.cross(axis).normalized()
 var length := .047*scale
 var skin := Color("#92724b") if ripe else Color("#718147")
 var sheath := Color("#97855f") if ripe else Color("#748358")
 for side: float in [-1.0,1.0]:
  _rounded_lobe(surface,base-axis*.017,base+axis*.012+across*side*.008,
   heading*.0046,across*side*.0029,sheath)
 for valve in 3:
  var ridge := across.rotated(axis,valve*TAU/3.0)
  var previous := PackedVector3Array()
  for row in 9:
   var t := row/8.0
   var profile := sin(PI*lerpf(.12,1.0,t))
   var radius := (.0011+.0107*pow(profile,.62))*scale
   var spread := .012*scale*smoothstep(.25,1.0,t) if ripe else 0.0
   var round := base+axis*(length*t)+ridge*spread
   var rim := PackedVector3Array()
   for slot in 5:
    var offset := (slot-2.0)*PI/6.0
    var angle := ridge.rotated(axis,offset)
    var edge := radius*lerpf(1.0,.73,absf(offset)*3.0/PI)
    rim.append(round+angle*edge)
   if row>0:
    for slot in 4:
     var shade := skin.lightened(.038 if slot in [1,2] else -.06)
     Forms.triangle(surface,previous[slot],rim[slot],previous[slot+1],shade)
     Forms.triangle(surface,rim[slot],rim[slot+1],previous[slot+1],shade)
    if ripe:
     var center := round-ridge*.0016
     var back := center-axis*length/8.0
     for edge in [0,4]:
      var margin := Color("#ccb08c").darkened(.075*float(edge==0))
      Forms.triangle(surface,previous[edge],back,rim[edge],margin)
      Forms.triangle(surface,back,center,rim[edge],margin)
   previous = rim
  if ripe:
   for row in 4:
    var t := .32+row*.132
    var seat := base+axis*length*t+ridge*(.003+.004*t)*scale
    var seed := Color("#74503b").lightened(.031*sin(row*2.3+valve))
    Forms.cluster(surface,seat,Vector3(.0028,.00215,.0026)*scale,float(row+valve),seed,7,5,.14)

static func _iris_bloom(surface: SurfaceTool, receptacle: Vector3, phase: float, scale: float) -> void:
 for part in 3:
  var facing := _radial(phase+part*TAU/3.0)
  _iris_tepal(surface,receptacle,facing,scale,Color("#6551ad").lightened(.09*sin(part*2.7+phase)),true)
  # Above each fall is the pale style arm. The upright standards alternate with the falls.
  _rounded_lobe(surface,receptacle+Vector3.UP*.001,receptacle+(facing*.027+Vector3.UP*.014)*scale,
   facing.cross(Vector3.UP)*.0060*scale,Vector3.UP*.003*scale,Color("#b5a2d6"))
  var inner := facing.rotated(Vector3.UP,TAU/6.0)
  _iris_tepal(surface,receptacle,inner,scale,Color("#8673c6"),false)

static func _iris_tepal(surface: SurfaceTool, base: Vector3, facing: Vector3, scale: float,
                        tone: Color, fall: bool) -> void:
 var across := facing.cross(Vector3.UP)
 var points: Array[PackedVector3Array] = []
 for row in 13:
  var t := row/12.0
  var forward := .053*t if fall else .036*pow(t,1.45)
  var rise := .009*sin(PI*t)-.022*smoothstep(.54,1.0,t) if fall else .034*sin(t*1.66)
  var center := base+(facing*forward+Vector3.UP*rise)*scale
  var spread := scale*(.0165 if fall else .0118)*(.05+.95*pow(sin(PI*pow(t,1.78)),.42))
  var rail := PackedVector3Array()
  for col in 5:
   var u := col/2.0-1.0
   var ruffle := absf(u)*absf(u)*t*(.0029*sin(t*26.0+u*4.0)+.005*t)
   rail.append(center+across*u*spread+Vector3.UP*ruffle*scale)
  points.append(rail)
 for row in 12:
  # Only the falls use the petal markings in the foliage material.
  var v0 := -4.0-row/12.0 if fall else -1.0
  var v1 := -4.0-(row+1)/12.0 if fall else -1.0
  for col in 4:
   var u0 := col*.25
   var u1 := (col+1)*.25
   Forms.leaf_triangle(surface,points[row][col],points[row+1][col],points[row][col+1],
    Vector2(u0,v0),Vector2(u0,v1),Vector2(u1,v0),tone)
   Forms.leaf_triangle(surface,points[row][col+1],points[row+1][col],points[row+1][col+1],
    Vector2(u1,v0),Vector2(u0,v1),Vector2(u1,v1),tone)

static func _blade(surface: SurfaceTool, direction: Vector3, base: Vector3, height: float, length: float,
                   width: float, tone: Color, droop: bool) -> void:
 var path := PackedVector3Array()
 for row in 6:
  var t := row/5.0
  var rise := sin(t*(2.43 if droop else 1.68))*height
  path.append(base+direction*pow(t,1.9)*length+Vector3.UP*rise)
 _ribbon(surface,path,width,Vector3(-direction.z,0,direction.x),tone)

static func _mayapple(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.004,.019,.142,6,36+variant,SOIL_TONE)
 var lean := _radial(rng.randf_range(0,TAU))
 var foot := Vector3.DOWN*.017
 var stem := Color("#677d48") if variant!=2 else Color("#868a51")
 if variant==0:
  var crown := lean*rng.randf_range(.015,.041)+Vector3.UP*rng.randf_range(.322,.413)
  Forms.tube(surface,[foot,crown*.36-lean*.010,crown*.73-lean*.004,crown],
   [.0072,.0061,.0044,.0032],stem,8,1.0,.024)
  _mayapple_blade(surface,crown,lean,rng.randf_range(.158,.189),rng.randi_range(7,8),false,false)
  return
 var fork := lean*.028+Vector3.UP*rng.randf_range(.205,.280)
 Forms.tube(surface,[foot,fork*.47-lean*.012,fork],[.0081,.0067,.0051],stem,8,1.0,.026)
 for leaf in 2:
  var out := lean.rotated(Vector3.UP,leaf*PI+rng.randf_range(-.20,.21))
  var reach := rng.randf_range(.059,.089)+leaf*.025
  var rise := rng.randf_range(.083,.124)-leaf*.016
  var crown := fork+out*reach+Vector3.UP*rise
  var knee := fork.lerp(crown,.48)-out*.008+Vector3.UP*.008
  Forms.tube(surface,[fork,knee,crown],[.0050,.0039,.0027],stem.lightened(.063),7,1.0,.028)
  _mayapple_blade(surface,crown,out,rng.randf_range(.122,.157),5+leaf,true,variant==2)
 var outward := lean.cross(Vector3.UP)
 var hanging := fork+outward*rng.randf_range(.024,.038)-Vector3.UP*rng.randf_range(.021,.041)
 var crook := fork+outward*.014+Vector3.UP*.006
 var curve := crook.lerp(hanging,.67)+Vector3.UP*.004
 var face := (hanging-curve+Vector3.DOWN*.010).normalized()
 Forms.tube(surface,[fork,crook,curve,hanging],[.0033,.0027,.0022,.00185],stem.lightened(.08),7,1.0,.02)
 if variant==1:
  _mayapple_flower(surface,hanging,face,outward,rng.randf_range(.0207,.0268))
 else:
  _mayapple_fruit(surface,hanging,face,outward,rng.randf_range(.0137,.0187),rng.randf_range(.038,.052))

static func _mayapple_blade(surface: SurfaceTool, crown: Vector3, heading: Vector3, span: float,
 lobes: int, fan: bool, aging: bool) -> void:
 # The sterile umbrella is centered on its stalk. A paired leaf fans out from the stalk.
 var opening := TAU if not fan else 4.06
 var side := heading.cross(Vector3.UP)
 var tints := Color("#365c33").lerp(Color("#668343"),.36 if fan else .23)
 var margin := [0.0,.48,.69,.83,.94,.91,1.0,.918,.985,.89,.94,.80,.68,.43,0.0]
 var depths := [.27,.54,.78,1.0]
 var edges := margin.size()-1
 for lobe in lobes:
  var previous := PackedVector3Array()
  var vein := PackedVector3Array([crown-Vector3.UP*.0007])
  for row in depths.size():
   var t: float = depths[row]
   var current := PackedVector3Array()
   for edge in margin.size():
    var across := float(edge)/edges
    var position := (lobe+across)/lobes
    var angle := (position-.50)*opening
    var ray := heading*cos(angle)+side*sin(angle)
    var flare: float = margin[edge]
    var fullness := .24+.76*flare
    if fan:
     fullness *= .60+.42*sin(PI*position)
     fullness *= smoothstep(.0,.12,position)*smoothstep(.0,.12,1.0-position)*.91+.09
    var uneven := 1.0+.064*sin(angle*3.0+.44)+.042*cos(angle*5.0)
    var primary := sin(across*PI)
    var rib := span*.028*primary*sin(t*PI)
    var slope := -.12*t*t-.15*flare*t*t+.034*sin(angle*2.0)*t
    var point := crown+ray*span*fullness*uneven*t+Vector3.UP*(span*slope+rib)
    current.append(point)
   var mid := current[edges>>1]
   vein.append(mid-Vector3.UP*lerpf(.00136,.00030,t))
   for edge in edges:
    var u0 := float(edge)/edges
    var u1 := float(edge+1)/edges
    var tint := tints.lightened(.033*sin(lobe*2.13)+.028*sin(edge*.69+row))
    if aging:
     var brass := smoothstep(.58,1.0,t)*(.08+.26*pow(maxf(0.0,sin(lobe*1.77+edge*.32)),2.0))
     tint = tint.lerp(Color("#989744"),brass)
    if row==0:
     Forms.leaf_triangle(surface,crown,current[edge],current[edge+1],Vector2(.5,0),
      Vector2(u0,t),Vector2(u1,t),tint)
    else:
     var inner: float = depths[row-1]
     Forms.leaf_triangle(surface,previous[edge],current[edge],current[edge+1],
      Vector2(u0,inner),Vector2(u0,t),Vector2(u1,t),tint)
     Forms.leaf_triangle(surface,previous[edge],current[edge+1],previous[edge+1],
      Vector2(u0,inner),Vector2(u1,t),Vector2(u1,inner),tint)
   previous = current
  Forms.tube(surface,vein,[.00161,.00125,.00096,.00067,.00028],Color("#8d9d55"),5,1.0,.019)

static func _mayapple_flower(surface: SurfaceTool, base: Vector3, face: Vector3,
 heading: Vector3, radius: float) -> void:
 var first := heading.cross(face).normalized()
 Forms.cluster(surface,base+face*.0020,Vector3(.0035,.0027,.0035),.84,Color("#a2a273"),8,5,.13)
 surface.set_uv2(Vector2(0,MAYAPPLE_PETAL_UV))
 var profile := [Vector2(.117,.10),Vector2(.226,.29),Vector2(.375,.52),Vector2(.44,.71),
  Vector2(.395,.87),Vector2(.250,.970),Vector2(.021,1.0)]
 for petal in 6:
  var out := first.rotated(face,TAU*petal/6.0+.21)
  var side := face.cross(out)
  var breadth := .94+.092*sin(petal*2.31)
  var crimp := sin(petal*2.76)*.051
  var previous := PackedVector3Array()
  for row in profile.size():
   var sample: Vector2 = profile[row]
   var current := PackedVector3Array()
   var t := sample.y
   for column in 9:
    var edge := column/4.0-1.0
    var lift := .13*t+.14*t*t+cos(edge*TAU*1.6+t*PI+petal*.53)*.011
    lift += (.074+.02*crimp)*edge*edge + crimp*t
    current.append(base+radius*(out*t+side*sample.x*edge*breadth+face*lift))
   if row>0:
    for edge in 8:
     var tint := Color("#eeeae0").darkened(.047*(1.0-t)).lightened(.026*sin(edge*1.17+petal*.9))
     Forms.triangle(surface,previous[edge],current[edge+1],current[edge],tint)
     Forms.triangle(surface,previous[edge],previous[edge+1],current[edge+1],tint)
   previous = current
 surface.set_uv2(Vector2(-1,-1))
 var ovary := base+face*.0070
 Forms.tube(surface,[base,base+face*.0028,ovary],[.0025,.00425,.00310],Color("#b7b976"),10,1.0,.10)
 var style := ovary+face*.0014
 Forms.tube(surface,[ovary,style],[.00158,.00124],Color("#c8c78c"),7)
 Forms.cluster(surface,style+face*.00129,Vector3(.00286,.00205,.00255),1.1,Color("#d7c888"),9,5,.33)
 for part in 12:
  var out := first.rotated(face,TAU*part/12.0)
  var side := face.cross(out)
  var foot := base+out*.0042+face*.0014
  var joint := base+out*(.0053+.0012*sin(part*2.21))+face*(.0049+.0008*cos(part))
  Forms.tube(surface,[foot,joint],[.00057,.00044],Color("#e6ddbb"),5)
  var anther := joint+face*(.0057+.00082*cos(part*2.9))+out*.00125
  for half: float in [-1.0,1.0]:
   var lobe := side*half*.00039
   Forms.tube(surface,[joint+lobe,joint.lerp(anther,.38)+lobe,anther+lobe*.71],
    [.00042,.00061,.00031],Color("#d6b851").lightened(.056*half),6,1.0,.09)

static func _mayapple_fruit(surface: SurfaceTool, stem_tip: Vector3, axis: Vector3, heading: Vector3,
 radius: float, length: float) -> void:
 const SIDES := 20
 var first := heading.cross(axis).normalized()
 var profile := [Vector2(.30,.05),Vector2(.65,.12),Vector2(.88,.26),Vector2(1.0,.44),
  Vector2(.94,.62),Vector2(.75,.78),Vector2(.47,.91),Vector2(.19,.97)]
 var rings: Array[PackedVector3Array] = []
 for row in profile.size():
  var sample: Vector2 = profile[row]
  var ring := PackedVector3Array()
  for side in SIDES:
   var angle := TAU*side/SIDES
   var radial := first.rotated(axis,angle)
   var shape := 1.0+.031*sin(angle*3.0+.7)+.025*cos(angle*2.0-row*.20)
   ring.append(stem_tip+axis*length*sample.y+radial*radius*sample.x*shape)
  rings.append(ring)
 var apex := stem_tip+axis*length*.993
 surface.set_uv2(Vector2(0,MAYAPPLE_FRUIT_UV))
 for side in SIDES:
  var next := (side+1)%SIDES
  var gold := Color("#c4ae66").lerp(Color("#e4ca8a"),.55+.31*sin(side*TAU/SIDES))
  Forms.triangle(surface,stem_tip,rings[0][side],rings[0][next],Color("#9da260"))
  for row in range(1,rings.size()):
   var shoulder := .34*(1.0-smoothstep(0,4.0,row))
   var shade := gold.lerp(Color("#acaf6e"),shoulder).darkened(.019*cos(side*1.73+row*1.99))
   Forms.triangle(surface,rings[row-1][side],rings[row][side],rings[row-1][next],shade)
   Forms.triangle(surface,rings[row-1][next],rings[row][side],rings[row][next],shade)
  Forms.triangle(surface,rings[-1][side],apex,rings[-1][next],gold.darkened(.066))
 surface.set_uv2(Vector2(-1,-1))
 # A short, withered stigma remains at the tip of the berry.
 Forms.tube(surface,[apex,apex+axis*.00145,apex+axis*.0019+first*.00025],[.00129,.00068,.00037],
  Color("#877043"),7,1.0,.15)

static func _marigold(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.024,.112,6,47,SOIL_TONE)
 var phase := rng.randf_range(0,TAU)
 var stem_tone := Color("#648538")
 for index in 8:
  var heading := _radial(phase+index*2.399963)
  var joint := heading*rng.randf_range(.034,.121)+Vector3.UP*rng.randf_range(.064,.151)
  var base := heading*.011-Vector3.UP*.013
  Forms.tube(surface,[base,base.lerp(joint,.52)+Vector3.UP*.018,joint],[.0037,.0032,.0023],stem_tone,7)
  var size := rng.randf_range(.061,.106)*(1.13 if variant==2 else 1.0)
  var green := Color("#3b6932").lerp(Color("#648645"),rng.randf_range(.05,.58))
  _marigold_leaf(surface,joint,heading,size,green,phase+index)

 # Leafy shoots divide into thinner, bare stalks carrying the flowers or fruit.
 for shoot in 3:
  var heading := _radial(phase+.73+shoot*TAU/3.0)
  var base := heading*.012-Vector3.UP*.014
  var fork := heading*rng.randf_range(.043,.073)+Vector3.UP*rng.randf_range(.120,.181)
  Forms.tube(surface,[base,base.lerp(fork,.46)-heading*.012,fork],[.0050,.0042,.0034],stem_tone,8)
  var leaf_heading := heading.rotated(Vector3.UP,-.74)
  var joint := fork+leaf_heading*.020+Vector3.UP*.010
  Forms.tube(surface,[fork,joint],[.00255,.00165],stem_tone,6)
  _marigold_leaf(surface,joint,leaf_heading,rng.randf_range(.036,.051),Color("#547c40"),phase+shoot)
  for branch in (1 if shoot==2 else 2):
   var ray := heading.rotated(Vector3.UP,-.46+1.14*branch)
   var height := rng.randf_range(.071,.143)-.032*branch+.023*variant
   var crown := fork+ray*rng.randf_range(.033,.074)+Vector3.UP*height
   var elbow := fork.lerp(crown,.47)-ray*.012
   Forms.tube(surface,[fork,elbow,crown],[.0032,.00255,.00185],stem_tone.lightened(.045*branch),7)
   var face := (Vector3.UP+ray*rng.randf_range(.18,.47)).normalized()
   var flower_phase := phase+1.39*shoot-.52*branch
   var size := rng.randf_range(.0155,.0215)
   if variant==2:
    _marigold_follicles(surface,crown,face,ray,flower_phase,shoot!=1 and branch==0,rng)
   else:
    var bud := (variant==1 and branch==1) or (variant==0 and shoot==2)
    _marigold_bloom(surface,crown,face,ray,size,flower_phase,bud,rng)

static func _marigold_leaf(surface: SurfaceTool, joint: Vector3, heading: Vector3,
                           size: float, green: Color, phase: float) -> void:
 var across := heading.cross(Vector3.UP)
 var rim := PackedVector3Array()
 var interior := PackedVector3Array()
 var uvs := PackedVector2Array()
 var center_uv := Vector2(.5,.41)
 for index in 56:
  var angle := index*TAU/56.0
  var scallop := 1.0+.024*cos(17.0*angle+phase)+.013*sin(9.0*angle+phase)
  var notch := .201*pow(maxf(0.0,-cos(angle)),23.0)
  var xy := Vector2(.575*sin(angle)*scallop,.348+.535*cos(angle)*scallop+notch)
  xy.x *= 1.0+.085*sin(angle+phase)
  var tilt := -.141*xy.y-.078*absf(xy.x)+.025*xy.x*cos(phase)+.023*sin(angle*3.0+phase)
  var margin := joint+(across*xy.x+heading*xy.y+Vector3.UP*tilt)*size
  rim.append(margin)
  interior.append(joint.lerp(margin,.58)+Vector3.UP*size*(.057+.018*sin(5.0*angle+phase)))
  uvs.append(center_uv+Vector2(xy.x*.71,xy.y*.606))
 for index in rim.size():
  var next := (index+1)%rim.size()
  var a := center_uv.lerp(uvs[index],.58)
  var b := center_uv.lerp(uvs[next],.58)
  var shade := green.lightened(.045*sin(index*1.62+phase))
  Forms.leaf_triangle(surface,joint,interior[index],interior[next],center_uv,a,b,green.lightened(.059))
  Forms.leaf_triangle(surface,interior[index],rim[index],rim[next],a,uvs[index],uvs[next],shade)
  Forms.leaf_triangle(surface,interior[index],rim[next],interior[next],a,uvs[next],b,shade)

static func _marigold_bloom(surface: SurfaceTool, crown: Vector3, face: Vector3, heading: Vector3,
                            size: float, phase: float, bud: bool, rng: RandomNumberGenerator) -> void:
 var plane := heading.slide(face).normalized()
 var sepals := 5 if rng.randf()<.7 else rng.randi_range(6,7)
 for index in sepals:
  var outward := plane.rotated(face,phase+index*TAU/sepals)
  var span := size*rng.randf_range(.88,1.10)
  var tone := Color("#f6c919").lightened(.093*sin(index*2.13+phase))
  _marigold_sepal(surface,crown,outward,face,span,tone,phase+index*1.43,bud)
 if bud:
  return
 var foot := crown+face*size*.065
 Forms.cluster(surface,foot,Vector3(.22,.14,.22)*size,phase,Color("#9c9c3e"),8,4)
 for pistil in 7:
  var ray := plane.rotated(face,pistil*TAU/7.0)
  var base := foot+ray*size*.089
  var tip := base+ray*size*.105+face*size*(.205+.025*sin(pistil))
  Forms.tube(surface,[base,base.lerp(tip,.58)-ray*.00055,tip],
   [size*.055,size*.052,size*.016],Color("#a9aa49"),6)
 for stamen in 35:
  var ray := plane.rotated(face,phase+stamen*2.399963)
  var ring := sqrt((stamen+.5)/35.0)
  var from := foot+ray*size*(.12+.19*ring)
  var tip := foot+ray*size*(.184+.304*ring)+face*size*(.27-.11*ring+.055*cos(stamen*5.1))
  var bend := from.lerp(tip,.62)+face*size*.036
  Forms.tube(surface,[from,bend,tip],[.00031,.00029,.00022],Color("#efc44d"),4)
  var end := tip+(tip-bend).normalized()*.00158
  Forms.tube(surface,[tip,tip.lerp(end,.46),end],[.00041,.00070,.00038],
   Color("#ecad25").lightened(.069*sin(stamen*2.6)),6,1.0,.05)

static func _marigold_sepal(surface: SurfaceTool, crown: Vector3, ray: Vector3, face: Vector3,
                            span: float, tone: Color, phase: float, bud: bool) -> void:
 var across := face.cross(ray)
 var prior := PackedVector3Array()
 const COLS := 6
 const ROWS := 12
 var tag := MARIGOLD_BUD_UV if bud else MARIGOLD_SEPAL_UV
 for row in ROWS+1:
  var t := float(row)/ROWS
  var profile := .024+.976*pow(sin(PI*pow(t,1.53)),.64)
  var width := span*profile*(.217 if bud else .342)
  var reach := span*(.064+.31*sin(t*2.51)) if bud else span*(.10+.90*t)
  var lift := span*(.78*t) if bud else span*(.113*sin(2.6*t)+.085*t*t)
  var center := crown+ray*reach+face*lift
  var band := PackedVector3Array()
  for col in COLS+1:
   var u := 2.0*col/COLS-1.0
   var curl := u*u*span*(.087*sin(PI*t)-.024*t)+width*.06*sin(u*5.0+t*19.0+phase)
   var fold := .94+.083*cos(t*4.3+phase+u*2.7)
   band.append(center+across*u*width*fold+face*curl)
  if row>0:
   for col in COLS:
    var u := (col+.5)/COLS
    var shade := tone.darkened(.064*sin(u*24.0+.52*cos(t*5.0+phase)))
    if bud:
     shade = Color("#8b9a42").lerp(tone,smoothstep(.33,.80,t))
    else:
     shade = shade.lerp(Color("#d6a316"),.45*(1.0-smoothstep(.09,.51,t)))
    surface.set_uv2(Vector2(t,tag))
    Forms.triangle(surface,prior[col],band[col],prior[col+1],shade)
    Forms.triangle(surface,prior[col+1],band[col],band[col+1],shade)
  prior = band
 surface.set_uv2(Vector2(-1,-1))

static func _marigold_follicles(surface: SurfaceTool, crown: Vector3, face: Vector3, heading: Vector3,
                                phase: float, split: bool, rng: RandomNumberGenerator) -> void:
 var plate := heading.slide(face).normalized()
 var count := rng.randi_range(6,10)
 Forms.cluster(surface,crown+face*.0009,Vector3(.0036,.0027,.0036),phase,Color("#849043"),9,4)
 for pod in count:
  var ray := plate.rotated(face,phase+pod*TAU/count)
  var span := rng.randf_range(.0088,.0137)
  var foot := crown+face*.001+ray*.0022
  _marigold_pod(surface,foot,ray,face,span,split,phase+pod)

static func _marigold_pod(surface: SurfaceTool, foot: Vector3, ray: Vector3, face: Vector3,
                            span: float, split: bool, phase: float) -> void:
 var across := face.cross(ray)
 var prior := PackedVector3Array()
 const RINGS := 8
 const SIDES := 8
 var green := Color("#639345").lerp(Color("#91a957"),.4+.32*sin(phase*3.5))
 var shell := Color("#809442").lerp(Color("#a39150"),.43+.38*sin(phase*2.6)) if split else green
 for row in RINGS+1:
  var t := float(row)/RINGS
  var depth := span*(.028+.172*pow(sin(PI*t),.76))
  var width := span*(.021+.163*pow(sin(PI*t),.91))
  var reach := span*(.92*t+.11*t*t) if split else span*(.39*t+.15*pow(t,2.7))
  var lift := span*(.43*t+.17*sin(PI*t)) if split else span*(.96*t+.061*sin(PI*t))
  var center := foot+ray*reach+face*lift
  var seam := .96*pow(sin(PI*t),1.19) if split else 0.0
  var band := PackedVector3Array()
  for col in SIDES+1:
   var theta := lerpf(PI*.5+seam,PI*2.5-seam,float(col)/SIDES)
   band.append(center+across*cos(theta)*width+face*sin(theta)*depth)
  if row>0:
   for col in SIDES:
    var edge := 1.0-2.0*minf((col+.5)/SIDES,1.0-(col+.5)/SIDES)
    var shade := shell.lightened(.16*pow(edge,4.0)+.041*sin(phase+col*1.29+t*8.0))
    surface.set_uv2(Vector2(float(split),MARIGOLD_POD_UV))
    Forms.triangle(surface,prior[col],band[col],prior[col+1],shade)
    Forms.triangle(surface,prior[col+1],band[col],band[col+1],shade)
  prior = band
 surface.set_uv2(Vector2(-1,-1))
 if split:
  surface.set_uv2(Vector2(.5,MARIGOLD_SEED_UV))
  for i in 2:
   var t := .43+.19*i
   var seed := foot+ray*span*(.92*t+.11*t*t)+face*span*(.43*t+.17*sin(PI*t)+.09)
   seed += across*sin(i*3.2+phase)*span*.048
   Forms.cluster(surface,seed,Vector3(.0010,.00062,.00079),phase,Color("#4a3f2a"),6,3,.3)
  surface.set_uv2(Vector2(-1,-1))


static func _cardinal(surface: SurfaceTool, rng: RandomNumberGenerator, stage: int) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.008,.029,.17,6,83,SOIL_TONE)
 var phase := rng.randf_range(0,TAU)
 for stem in 2:
  var heading := _radial(phase+stem*2.7)
  var base := heading*.029-Vector3.UP*.014
  var height := rng.randf_range(.81,1.04)*(1.0-.18*stem)
  var top := heading*rng.randf_range(.074,.127)+Vector3.UP*height
  var green := Color("#556d3b").lerp(Color("#605943"),.32*stage)
  Forms.tube(surface,[base,base.lerp(top,.38),base.lerp(top,.72),top],
   [.0062,.0047,.0032,.0011],green,7,.94,.067)
  for leaf in 10:
   var joint := base.lerp(top,.10+.061*leaf)
   var facing := _radial(phase+leaf*2.399963+stem*1.8)
   var length := lerpf(.152,.052,leaf/9.0)*rng.randf_range(.83,1.16)
   var blade := joint+facing*lerpf(.011,.002,leaf/9.0)
   var tip := blade+facing*length+Vector3.UP*length*rng.randf_range(-.23,.29)
   var dye := Color("#416b3c").lerp(Color("#75914c"),rng.randf_range(.1,.46)+.09*stage)
   Forms.tube(surface,[joint,blade],[.0021,.0013],green,5)
   _outline_leaf(surface,CARDINAL_LEAF,blade,tip,facing.cross(Vector3.UP)*length*rng.randf_range(.158,.212),
    length*.092,dye)
  for flower in (16-stem*2):
   var t := float(flower)/(15-stem*2)
   var joint := base.lerp(top,lerpf(.686,.99,t))
   var facing := _radial(phase+flower*2.399963+stem*1.52+rng.randf_range(-.11,.11))
   var scale := lerpf(1.04,.61,t)*rng.randf_range(.87,1.14)
   var heel := _cardinal_calyx(surface,joint,facing,scale,stage==2)
   if stage==2 or (stage==1 and flower<5):
    _cardinal_capsule(surface,heel,facing,scale,stage==2 and flower<10,phase+flower)
   else:
    _cardinal_bloom(surface,heel,facing,scale,flower>=11-stem,stage==1 and flower<9)

static func _cardinal_calyx(surface: SurfaceTool, joint: Vector3, facing: Vector3, scale: float,
                            dry: bool) -> Vector3:
 var across := facing.cross(Vector3.UP)
 var axis := (facing+Vector3.UP*.42).normalized()
 var heel := joint+axis*.0128*scale
 var color := Color("#69814a") if not dry else Color("#8c8350")
 Forms.tube(surface,[joint,joint.lerp(heel,.58),heel],
  [.00142*scale,.00138*scale,.0025*scale],color,6,.94,.055)
 Forms.leaflet(surface,joint,joint+(Vector3.UP*.019-facing*.001)*scale,across,.0026*scale,.0017*scale,color)
 Forms.cluster(surface,heel,Vector3(.0032,.0033,.0032)*scale,facing.x*1.9,color,7,4,.11)
 for sepal in 5:
  var ray := across.rotated(axis,TAU*sepal/5.0+.37)
  var root := heel+(axis*.0007+ray*.0026)*scale
  var tip := root+(axis*.0088+ray*(.0049+.0012*sin(sepal)))*scale
  Forms.leaflet(surface,root,tip,ray.cross(axis),.00085*scale,.00040*scale,color.lightened(.10))
 return heel

static func _cardinal_bloom(surface: SurfaceTool, base: Vector3, facing: Vector3,
                            scale: float, bud: bool, stigma: bool) -> void:
 var up := Vector3.UP
 var across := facing.cross(up)
 var red := Color("#cd262f").lerp(Color("#e83132"),.43+.25*sin(base.y*47.0+facing.x))
 var mouth := base+(facing*.021+up*.0077)*scale
 if bud:
  Forms.tube(surface,[base,base.lerp(mouth,.54),mouth,mouth+(facing*.0043+up*.0027)*scale],
   [.00205*scale,.0028*scale,.00315*scale,.00038*scale],red.darkened(.16),8,.82,.055)
  return

 # The upper wall opens along the tube, below the projecting filament column.
 var prior := PackedVector3Array()
 const ROWS := 7
 const SIDES := 12
 for row in ROWS+1:
  var t := float(row)/ROWS
  var radius := scale*lerpf(.00205,.00375,t)
  var center := base+(facing*.021*t+up*.0077*t*t)*scale
  var gap := .10+.53*smoothstep(.14,.69,t)
  var ring := PackedVector3Array()
  for col in SIDES+1:
   var angle := lerpf(gap,TAU-gap,float(col)/SIDES)
   ring.append(center+(up*cos(angle)+across*.92*sin(angle))*radius)
  if row>0:
   var tint := red.darkened(.23*(1.0-t))
   for col in SIDES:
    Forms.triangle(surface,prior[col],ring[col],prior[col+1],tint)
    Forms.triangle(surface,prior[col+1],ring[col],ring[col+1],tint)
  prior = ring

 for lobe: float in [-1.0,0.0,1.0]:
  var root := mouth+(across*lobe*.00225-up*(.0033-.0008*absf(lobe)))*scale
  var reach := (facing*(.010-.0024*absf(lobe))-up*(.014-.0031*absf(lobe))+across*lobe*.012)*scale
  _cardinal_lobe(surface,root,reach,facing,scale*(.0040-.00048*absf(lobe)),red,base.y*33.0+lobe)
 for side: float in [-1.0,1.0]:
  var root := mouth+(across*side*.0023+up*.00238)*scale
  var reach := (up*.013+across*side*.0076+facing*.0026)*scale
  _cardinal_lobe(surface,root,reach,facing,.00102*scale,red.lightened(.044),base.y*37.0+side)

 var column := mouth+(up*.0089+facing*.0064)*scale
 var toe := column+(up*.0021+facing*.0041)*scale
 var anther_tip := toe+(facing*.0026-up*.00105)*scale
 Forms.tube(surface,[base+up*.0017*scale,base.lerp(mouth,.65)+up*.0033*scale,column,toe],
  [.00078*scale,.00115*scale,.00132*scale,.00112*scale],red.darkened(.17),7,1.0,.028)
 surface.set_uv2(Vector2(.5,CARDINAL_ANTHER_UV))
 Forms.tube(surface,[column,toe,anther_tip],[.00118*scale,.00151*scale,.00089*scale],
  Color("#524654"),8,.92,.035)
 surface.set_uv2(Vector2(-1,-1))
 for hair in 6:
  var spread := float(hair)/5.0-.5
  var point := anther_tip+(across*spread*.00162-up*.00058)*scale
  var end := point+(facing*.00137+across*spread*.00083-up*.00036)*scale
  Forms.triangle(surface,point-across*.00016*scale,end,point+across*.00016*scale,Color("#eddfd0"))
 if stigma:
  var stalk := anther_tip+(facing*.00165-up*.00061)*scale
  Forms.tube(surface,[anther_tip,stalk],[.00039*scale,.00033*scale],Color("#d9a39c"),6)
  for side: float in [-1.0,1.0]:
   Forms.tube(surface,[stalk,stalk+(across*side*.00079+facing*.00038)*scale],
    [.00037*scale,.00020*scale],Color("#e8b1a5"),5)

static func _cardinal_lobe(surface: SurfaceTool, base: Vector3, reach: Vector3, facing: Vector3,
                            width: float, tint: Color, phase: float) -> void:
 var across := reach.cross(facing).normalized()
 var prior := PackedVector3Array()
 const ROWS := 8
 const COLS := 4
 for row in ROWS+1:
  var t := float(row)/ROWS
  var breadth := width*(.017+.983*pow(maxf(0.0,sin(PI*pow(t+.00001,.73))),.67))
  breadth += width*.37*(1.0-smoothstep(0.0,.32,t))
  var center := base+reach*t+facing*reach.length()*(.12*sin(PI*t)-.092*t*t)
  var band := PackedVector3Array()
  for col in COLS+1:
   var u := 2.0*col/COLS-1.0
   var curl := breadth*u*u*(.19+.095*sin(t*14.0+phase+u*.8))
   band.append(center+across*u*breadth+facing*curl)
  if row>0:
   var u0 := CARDINAL_PETAL_UV+.10*float(row-1)/ROWS
   var u1 := CARDINAL_PETAL_UV+.10*t
   for col in COLS:
    var left := float(col)/COLS
    var right := float(col+1)/COLS
    Forms.leaf_triangle(surface,prior[col],band[col],prior[col+1],
     Vector2(left,u0),Vector2(left,u1),Vector2(right,u0),tint)
    Forms.leaf_triangle(surface,prior[col+1],band[col],band[col+1],
     Vector2(right,u0),Vector2(left,u1),Vector2(right,u1),tint)
  prior = band

static func _cardinal_capsule(surface: SurfaceTool, base: Vector3, facing: Vector3,
                              scale: float, open: bool, phase: float) -> void:
 var axis := (facing+Vector3.UP*.63).normalized()
 var across := facing.cross(Vector3.UP)
 var normal := across.cross(axis)
 var length := .0090*scale
 var tint := Color("#9c9b56").lerp(Color("#a48758"),.85 if open else .12)
 var mark := CARDINAL_VALVE_UV if open else CARDINAL_CAPSULE_UV
 const RADII := [.00230,.00351,.00336,.00263,.0018,.0007]
 for valve in 2:
  var prior := PackedVector3Array()
  var hand := 1.0 if valve==0 else -1.0
  for row in RADII.size():
   var t := float(row)/(RADII.size()-1)
   var peel := smoothstep(.39,1.0,t) if open else 0.0
   var center := base+axis*length*(t-.16*peel*peel)+across*hand*.0037*scale*peel
   var radius: float = lerpf(RADII[row],.00145,peel*.55)*scale
   var band := PackedVector3Array()
   for col in 8:
    var angle := PI*float(col)/7.0+PI*valve
    band.append(center+(normal*cos(angle)+across*.83*sin(angle))*radius)
   if row>0:
    var uv0 := Vector2(float(row-1)/(RADII.size()-1),mark)
    var uv1 := Vector2(t,mark)
    for col in 7:
     Forms.leaf_triangle(surface,prior[col],band[col],prior[col+1],uv0,uv1,uv0,tint)
     Forms.leaf_triangle(surface,prior[col+1],band[col],band[col+1],uv0,uv1,uv1,tint)
   prior = band
 if open:
  surface.set_uv2(Vector2(.45,CARDINAL_SEED_UV))
  var heart := base+axis*length*.47
  Forms.cluster(surface,heart,Vector3(.00225,.00245,.00225)*scale,phase,Color("#6d4e30"),7,4,.14)
  for seed in 11:
   var angle := phase+seed*2.39996
   var offset := (normal*cos(angle)+across*sin(angle))*.0016*sqrt((seed+.6)/11.0)
   var point := heart+(axis*(.00183+.00048*sin(seed))+offset)*scale
   Forms.cluster(surface,point,Vector3(.00031,.00036,.00024)*scale,angle,
    Color("#b5834c").lightened(.16*sin(seed)),4,2,.0)
  surface.set_uv2(Vector2(-1,-1))
 else:
  var tip := base+axis*length
  Forms.tube(surface,[tip,tip+(axis*.0019+normal*.00065)*scale],
   [.00059*scale,.00015*scale],tint.darkened(.20),5)

static func _pickerelweed(surface: SurfaceTool, rng: RandomNumberGenerator, stage: int) -> PackedVector3Array:
 var grips := PackedVector3Array()
 Forms.plant_roots(surface,Vector3.DOWN*.011,.031,.191,7,112,SOIL_TONE)
 var phase := rng.randf_range(0,TAU)
 var stem_tone := Color("#5b793c")
 for leaf in 6:
  var heading := _radial(phase+leaf*2.399963)
  var root := heading*.022-Vector3.UP*.019
  var point := heading*rng.randf_range(.078,.20)+Vector3.UP*rng.randf_range(.38,.60)
  Forms.tube(surface,[root,root.lerp(point,.48)-heading*.025,point],[.006,.0048,.0034],stem_tone,6)
  _pickerel_leaf(surface,point,heading,rng.randf_range(.146,.213),rng.randf_range(.24,.35),
   rng.randf_range(.41,1.34),phase+leaf*.93)
 for shoot in 2:
  var heading := _radial(phase+shoot*2.72+.71)
  var root := heading*.060-Vector3.UP*.019
  var joint := heading*.106+Vector3.UP*rng.randf_range(.58,.76)
  var head := joint+Vector3.UP*.076+heading*.022
  Forms.tube(surface,[root,root.lerp(joint,.54),joint,head],[.008,.0064,.0047,.0034],stem_tone,7)
  grips.append(joint.lerp(head,.62))
  _pickerel_leaf(surface,joint,heading,rng.randf_range(.141,.17),.30,.83,phase+shoot*1.6)
  # One sheathing bract sits below the spiral clusters on the flower axis.
  Forms.leaflet(surface,head-Vector3.UP*.027,head+Vector3.UP*.013+heading*.011,
   heading.cross(Vector3.UP),.007,.002,Color("#8d9c50"))
  _pickerel_spike(surface,rng,head,heading,phase+shoot*1.29,stage)
 return grips

static func _pickerel_leaf(surface: SurfaceTool, joint: Vector3, heading: Vector3, length: float,
                           ratio: float, tilt: float, phase: float) -> void:
 var along := (heading+Vector3.UP*tilt).normalized()
 var across := heading.cross(Vector3.UP).normalized()
 var normal := across.cross(along)
 var previous := PackedVector3Array()
 const ROWS := 15
 const COLS := 8
 var green := Color("#3a6739").lerp(Color("#618546"),.28+.25*sin(phase))
 for row in ROWS+1:
  var t := float(row)/ROWS
  var reach := length*t
  var width := length*ratio*(.014+.986*pow(maxf(0.0,sin(PI*pow(.15+.85*t,.69))),.78))
  var band := PackedVector3Array()
  for col in COLS+1:
   var u := 2.0*col/COLS-1.0
   var edge := absf(u)
   var lobe := length*.28*pow(sin(PI*.71*edge),1.68)*exp(-t*8.1)
   var cupping := length*(.095*sin(PI*t)-.087*t*t)-.236*width*edge*edge
   var rim := .039*sin(19.0*t+phase+u*.9)*edge*edge
   band.append(joint+along*(reach-lobe)+across*(width*u*(1.0+rim))+normal*cupping)
  if row>0:
   var lower := float(row-1)/ROWS
   for col in COLS:
    var left := float(col)/COLS
    var right := float(col+1)/COLS
    Forms.leaf_triangle(surface,previous[col],band[col],previous[col+1],
     Vector2(left,lower),Vector2(left,t),Vector2(right,lower),green)
    Forms.leaf_triangle(surface,previous[col+1],band[col],band[col+1],
     Vector2(right,lower),Vector2(left,t),Vector2(right,t),green)
  previous = band

static func _pickerel_spike(surface: SurfaceTool, rng: RandomNumberGenerator, base: Vector3,
                            heading: Vector3, phase: float, stage: int) -> void:
 var rise := rng.randf_range(.105,.145)
 var lean := rng.randf_range(.009,.017) if stage<2 else rng.randf_range(.024,.037)
 var top := base+Vector3.UP*rise+heading*lean
 var bend := base.lerp(top,.56)-heading*lean*.19
 Forms.tube(surface,[base,bend,top],[.0040,.0028,.0009],Color("#69794b"),7)
 for tier in 14:
  var t := (tier+.23)/14.0
  var joint := base.lerp(top,t)+heading*lean*(t*t-t)*.62
  var scale := lerpf(1.0,.48,smoothstep(.49,1.0,t))
  for index in (3 if tier>=11 else 4):
   var yaw := phase+index*TAU/(3 if tier>=11 else 4)+tier*.98+rng.randf_range(-.15,.15)
   var facing := _radial(yaw)
   var level := joint+Vector3.UP*rng.randf_range(-.0016,.0016)
   var size := scale*rng.randf_range(.85,1.13)
   if stage==2 or (stage==1 and tier<4):
    var ripe := (1.0-.58*t) if stage==2 else .0
    _pickerel_fruit(surface,level,facing,size,ripe)
   else:
    var upper_buds := 6 if stage==0 else 11
    _pickerel_floret(surface,level,facing,size,tier>=upper_buds)

static func _pickerel_floret(surface: SurfaceTool, level: Vector3, facing: Vector3, scale: float, bud: bool) -> void:
 var up := Vector3.UP
 var across := up.cross(facing)
 var opening := level+(facing*.0078+up*.0049)*scale
 var neck := level.lerp(opening,.61)-up*.0011*scale
 var violet := Color("#796cbf").lerp(Color("#a49adc"),.43+.31*sin(level.y*72.0+facing.x*2.8))
 if bud:
  surface.set_uv2(Vector2(0.5,PICKEREL_BUD_UV))
  Forms.tube(surface,[level,neck,opening,opening+(up*.0043+facing*.0021)*scale],
   [.00083*scale,.00143*scale,.00204*scale,.00022*scale],violet,7,.93,.055)
  surface.set_uv2(Vector2(-1,-1))
  return
 Forms.tube(surface,[level,neck,opening],[.0010*scale,.00155*scale,.00235*scale],violet.darkened(.15),8)
 for tip in 6:
  var upper := tip<3
  var side := float(tip%3-1)
  var aim := (up*(1.0 if upper else -.84)+across*side*(1.36 if upper else 1.52)).normalized()
  var guide := tip==1
  var length := (.0082 if guide else (.0065 if upper else .0072))*scale
  var width := (.00223 if upper else .00169)*scale
  var tint := violet.lerp(Color("#d1c6f0"),.40 if upper else .52)
  var root := opening+aim*.00182*scale
  _pickerel_lobe(surface,root,aim,facing,length,width,tint,guide)
 for line in 3:
  var shift := across*float(line-1)*.00071*scale
  var base := opening+shift-up*.0013*scale
  var tip := base+(facing*.0034+up*.00091)*scale
  Forms.tube(surface,[base,tip],[.00029*scale,.00020*scale],Color("#ccc3e0"),4,1.0,.01)

static func _pickerel_lobe(surface: SurfaceTool, root: Vector3, direction: Vector3, facing: Vector3,
                           length: float, width: float, tint: Color, guide: bool) -> void:
 var across := direction.cross(facing)
 var previous := PackedVector3Array()
 const ROWS := 5
 for row in ROWS+1:
  var t := float(row)/ROWS
  var spread := width*(.10+.90*pow(maxf(0.0,sin(PI*pow(t,.71))),.71))
  spread += length*.177*(1.0-smoothstep(0.0,.5,t))
  var curl := length*(.37*t+.11*sin(PI*t))
  var center := root+direction*length*t+facing*curl
  var band := PackedVector3Array([center-across*spread,center+facing*spread*.14,center+across*spread])
  if row>0:
   var lower := PICKEREL_GUIDE_UV+.10*float(row-1)/ROWS if guide else PICKEREL_LOBE_UV
   var upper := PICKEREL_GUIDE_UV+.10*t if guide else PICKEREL_LOBE_UV
   for col in 2:
    var left := .5*col
    var right := left+.5
    Forms.leaf_triangle(surface,previous[col],band[col],previous[col+1],
     Vector2(left,lower),Vector2(left,upper),Vector2(right,lower),tint)
    Forms.leaf_triangle(surface,previous[col+1],band[col],band[col+1],
     Vector2(right,lower),Vector2(left,upper),Vector2(right,upper),tint)
  previous = band

static func _pickerel_fruit(surface: SurfaceTool, base: Vector3, facing: Vector3, scale: float, ripe: float) -> void:
 var axis := (facing+Vector3.UP*.41).normalized()
 var across := axis.cross(Vector3.UP).normalized()
 var previous := PackedVector3Array()
 var hue := Color("#81985d").lerp(Color("#a69b67"),ripe)
 const SIDES := 12
 const RADII := [.13,.62,1.0,.80,.12]
 for row in RADII.size():
  var t := float(row)/(RADII.size()-1)
  var center := base+axis*t*.0083*scale
  var band := PackedVector3Array()
  for col in SIDES:
   var angle := col*TAU/SIDES
   var rib := (1.0 if col%2==0 else .71)+.063*sin(3.0*angle+t*2.9)
   band.append(center+across.rotated(axis,angle)*.0033*scale*RADII[row]*rib)
  if row>0:
   var lower := Vector2(float(row-1)/(RADII.size()-1),PICKEREL_FRUIT_UV)
   var upper := Vector2(t,PICKEREL_FRUIT_UV)
   for col in SIDES:
    var next := (col+1)%SIDES
    Forms.leaf_triangle(surface,previous[col],band[col],previous[next],lower,upper,lower,hue)
    Forms.leaf_triangle(surface,previous[next],band[col],band[next],lower,upper,upper,hue)
  previous = band
 var neck := base+axis*.0083*scale
 var tip := neck+(axis*.0024+Vector3.UP*.0013)*scale
 Forms.tube(surface,[neck,neck.lerp(tip,.61)+across*.0006*scale,tip],
  [.00064*scale,.00042*scale,.00016*scale],Color("#836744"),5,.9,.06)

static func _trillium(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var forward := _radial(phase)
 var head := forward*rng.randf_range(.016,.032)+Vector3.UP*(.224+.025*variant)
 var root := Vector3.DOWN*.013
 var knee := root.lerp(head,.47)-forward*.007
 Forms.tube(surface,[root,knee,head],[.0049,.0040,.00315],Color("#607b47"),8)
 for bract in 3:
  var ray := _radial(phase+bract*TAU/3.0+rng.randf_range(-.097,.096))
  var length := rng.randf_range(.118,.154)*(1.0+.035*variant)
  var green := Color("#496f3e").lerp(Color("#64874b"),rng.randf_range(.10,.62))
  var joint := head+ray*.0028
  _trillium_blade(surface,joint,ray,Vector3.UP,length,length*.344,phase+bract*.83,green,false)

 var bloom := head+forward*(.023+.009*variant)+Vector3.UP*(.057-.005*variant)
 var bend := head.lerp(bloom,.61)-forward*.0047
 Forms.tube(surface,[head,bend,bloom],[.0028,.0020,.00169],Color("#71894d"),7)
 var face := (Vector3.UP+forward*(.62+.15*variant)).normalized()
 var across := forward.cross(Vector3.UP)
 var plane := across.cross(face).normalized()
 var twist := phase*.29+.52
 for part in 3:
  var ray := plane.rotated(face,part*TAU/3.0+twist)
  var sepal := ray.rotated(face,PI/3.0)
  var size := rng.randf_range(.029,.039)
  var green := Color("#668249").lerp(Color("#899657"),.32 if variant==2 else .10)
  _trillium_blade(surface,bloom,sepal,face,size,size*.207,phase+part*.74,green,true)
  if variant<2:
   var pink := variant==1
   var length := rng.randf_range(.039,.051)
   var tone := Color("#cc95ae") if pink else Color("#f2eee5")
   var attachment := bloom+face*part*.00071
   _trillium_petal(surface,attachment,ray,face,length,tone,phase+part*1.9,pink)
 if variant==2:
  _trillium_capsule(surface,bloom,face,plane,twist,rng.randf_range(.014,.019))
 else:
  _trillium_center(surface,bloom,face,plane,twist)

static func _red_trillium(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var forward := _radial(phase)
 var root := Vector3.DOWN*.014
 var hub := forward*rng.randf_range(.016,.035)+Vector3.UP*rng.randf_range(.219,.303)
 Forms.tube(surface,[root,hub*.51-forward*.011,hub],[.0042,.0034,.0029],Color("#596748"),8)
 for part in 3:
  var ray := _radial(phase+part*TAU/3.0+rng.randf_range(-.088,.088))
  var normal := Vector3.UP.rotated(ray,rng.randf_range(-.19,.19))
  var length := rng.randf_range(.119,.167)
  var green := Color("#46683b").lerp(Color("#738b4c"),rng.randf_range(.22,.68))
  _trillium_blade(surface,hub,ray,normal,length,length*.42,phase+part*.91,green,false)

 var fruiting := variant==2
 var stem_length := rng.randf_range(.039,.062)
 var bloom := hub+forward*(.021+.015*variant)+Vector3.UP*stem_length
 var bend := hub.lerp(bloom,.57)-forward*.005
 Forms.tube(surface,[hub,bend,bloom],[.00255,.00207,.00176],Color("#6c7545"),7)
 var face := (Vector3.UP+forward*(.75+.28*variant)).normalized()
 var plane := forward.cross(Vector3.UP).cross(face).normalized()
 var twist := .17+phase*.44
 for part in 3:
  var ray := plane.rotated(face,part*TAU/3.0+twist)
  var sepal := ray.rotated(face,PI/3.0)
  var length := rng.randf_range(.029,.039)
  var green := Color("#73834c").lerp(Color("#865447"),.26+.13*variant)
  _trillium_blade(surface,bloom,sepal,face,length,length*.145,phase+part*.87,green,true)
  if not fruiting:
   var tint := Color("#992d4c") if variant==0 else Color("#7d2948")
   _trillium_petal(surface,bloom+face*.001,ray,face,length*1.17,
    tint,phase+part*1.22,false,true)

 if fruiting:
  _trillium_capsule(surface,bloom,face,plane,twist,.017,true)
  return

 # The dark ovary remains visible between the six pale anthers.
 var ovary := bloom+face*.0047
 Forms.cluster(surface,ovary,Vector3(.00335,.0038,.00335),phase,Color("#532234"),8,5,.13)
 for style in 3:
  var ray := plane.rotated(face,twist+style*TAU/3.0)
  var foot := ovary+face*.0023+ray*.0015
  var bend_out := foot+face*.0036+ray*.001
  Forms.tube(surface,[foot,bend_out,bend_out+ray*.002-face*.0008],
   [.00066,.00047,.00028],Color("#662b48"),6)
 for stamen in 6:
  var ray := plane.rotated(face,twist+.24+stamen*TAU/6.0)
  var foot := bloom+ray*.0029+face*.0029
  var anther := foot+face*.0038+ray*.0012
  Forms.tube(surface,[foot,anther],[.00059,.00047],Color("#b58483"),5)
  for side: float in [-1.0,1.0]:
   var start := anther+face.cross(ray)*(side*.00049)
   Forms.tube(surface,[start,start+face*.0029+ray*.00074,start+face*.0058+ray*.00164],
    [.00056,.00066,.00030],Color("#e9cb9e"),6)

static func _painted_trillium(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var forward := _radial(phase)
 var root := Vector3.DOWN*.016
 var hub := forward*rng.randf_range(.008,.023)+Vector3.UP*rng.randf_range(.171,.224)
 var knee := hub*.51-forward*.007
 Forms.tube(surface,[root,knee,hub],[.0036,.0031,.00245],Color("#648255"),8)
 for part in 3:
  var ray := _radial(phase+part*TAU/3.0+rng.randf_range(-.09,.092))
  var length := rng.randf_range(.083,.119)
  var petiole := hub+(ray-Vector3.UP*.17)*rng.randf_range(.012,.020)
  Forms.tube(surface,[hub,petiole],[.00191,.00126],Color("#70866a"),6)
  var tint := Color("#456b57").lerp(Color("#70906b"),rng.randf_range(.10,.62))
  _trillium_blade(surface,petiole,ray,Vector3.UP,length,length*.355,phase+part*.91,tint,false)
 if variant==2:
  return

 var top := hub+forward*rng.randf_range(.011,.023)+Vector3.UP*rng.randf_range(.027,.045)
 Forms.tube(surface,[hub,hub.lerp(top,.52)-forward*.004,top],[.00234,.00184,.00136],Color("#7c8961"),7)
 var face := (Vector3.UP+forward*(.39+.31*variant)).normalized()
 var plane := forward.cross(Vector3.UP).cross(face).normalized()
 var spin := .42+phase*.38
 for part in 3:
  var ray := plane.rotated(face,part*TAU/3.0+spin)
  var sepal := ray.rotated(face,PI/3.0)
  var length := rng.randf_range(.022,.031)
  var tint := Color("#6d7854").lerp(Color("#86656d"),rng.randf_range(.19,.59))
  _trillium_blade(surface,top,sepal,face,length,length*.16,phase+part*.88,tint,true)
  _painted_trillium_petal(surface,top+face*.001,ray,face,rng.randf_range(.036,.047),phase+part*1.21)
 _painted_trillium_center(surface,top,face,plane,spin)

static func _painted_trillium_petal(surface: SurfaceTool, base: Vector3, ray: Vector3, face: Vector3,
                                    length: float, phase: float) -> void:
 const ROWS := 24
 const COLS := 8
 var across := ray.cross(face)
 var prior := PackedVector3Array()
 for row in ROWS+1:
  var t := float(row)/ROWS
  var outline := .032+.968*pow(maxf(0.0,sin(PI*pow(t,1.19))),.75)
  var width := outline*length*(.221+.021*sin(phase))
  var flare := smoothstep(.32,.65,t)
  var lift := length*(.257*sin(t*PI)-.181*t*t)
  var middle := base+ray*length*(.025+.975*pow(t,1.22))+face*lift
  var band := PackedVector3Array()
  for col in COLS+1:
   var u := 2.0*col/COLS-1.0
   var edge := pow(absf(u),2.3)
   var ripple := sin(22.7*t+2.16*u+phase)*flare*edge
   var roll := width*(.090-.232*t)*edge
   band.append(middle+across*width*(u*(1.0+.151*ripple)+.092*t*t*sin(phase))
    +face*(roll+width*.31*ripple))
  if row>0:
   var y0 := TRILLIUM_PETAL_UV-.10*float(row-1)/ROWS
   var y1 := TRILLIUM_PETAL_UV-.10*t
   var color := Color("#efeeeb").lerp(Color("#eedbe0"),.3*(1.0-smoothstep(.01,.57,t)))
   for col in COLS:
    var a := Vector2(float(col)/COLS,y0)
    var b := Vector2(a.x,y1)
    var c := Vector2(float(col+1)/COLS,y0)
    var d := Vector2(c.x,y1)
    Forms.leaf_triangle(surface,prior[col],band[col],prior[col+1],a,b,c,color)
    Forms.leaf_triangle(surface,prior[col+1],band[col],band[col+1],c,b,d,color)
  prior = band

static func _painted_trillium_center(surface: SurfaceTool, base: Vector3, face: Vector3,
                                     plane: Vector3, phase: float) -> void:
 var ovary := base+face*.0059
 for lobe in 3:
  var ray := plane.rotated(face,phase+lobe*TAU/3.0)
  Forms.cluster(surface,ovary+ray*.00154,Vector3(.0029,.0039,.0029),phase+lobe,
   Color("#efddd8"),8,5,.12)
  var start := ovary+ray*.0012+face*.0021
  var bend := start+ray*.0016+face*.0044
  var tip := bend+ray*.0026-face*.00136
  Forms.tube(surface,[start,bend,tip],[.00072,.00051,.00034],Color("#f3e9dc"),6,.89,.10)
 for stamen in 6:
  var ray := plane.rotated(face,phase+.21+stamen*TAU/6.0)
  var across := face.cross(ray)
  var foot := base+ray*.00325+face*.0031
  var top := foot+ray*.00167+face*.0056
  Forms.tube(surface,[foot,top],[.00055,.00043],Color("#e6c4ca"),5)
  for hand: float in [-1,1]:
   var offset := hand*across*.00047
   Forms.tube(surface,[top+offset,top+offset+face*.0022+ray*.00038,
    top+offset+face*.00435+ray*.00080],[.00067,.00072,.00036],Color("#ead8b4"),6,.86,.085)

static func _trillium_blade(surface: SurfaceTool, base: Vector3, ray: Vector3, normal: Vector3,
                            length: float, width: float, phase: float, tone: Color, sepal: bool) -> void:
 var across := ray.cross(normal).normalized()
 var prior := PackedVector3Array()
 var rows := 9 if sepal else 16
 var columns := 4 if sepal else 8
 var tag := TRILLIUM_SEPAL_UV if sepal else 0.0
 for row in rows+1:
  var t := float(row)/rows
  var profile := .018+.982*pow(maxf(0.0,sin(PI*pow(t,.78))),.73)
  var spread := width*profile
  var lift := length*(.063*sin(PI*t)-.184*t*t)
  if sepal:
   lift -= length*.088*sin(PI*t)
  var middle := base+ray*length*t+normal*lift
  var band := PackedVector3Array()
  for col in columns+1:
   var u := 2.0*col/columns-1.0
   var margin := u*u
   var wave := (.065*cos(t*23.0+phase+u*.73)+.026*sin(t*46.0+phase))*margin
   var skew := spread*.092*sin(t*PI)*cos(phase)
   var pocket := spread*(.20*margin+.078*sin(t*26.0+u*7.0)*margin)
   band.append(middle+across*(spread*u*(1.0+wave)+skew)-normal*pocket)
  if row>0:
   var v0 := float(row-1)/rows+tag
   var v1 := t+tag
   for col in columns:
    var u0 := float(col)/columns
    var u1 := float(col+1)/columns
    var ink := tone.darkened(.036+.035*cos(t*19.0+phase+col*.61))
    Forms.leaf_triangle(surface,prior[col],band[col],prior[col+1],
     Vector2(u0,v0),Vector2(u0,v1),Vector2(u1,v0),ink)
    Forms.leaf_triangle(surface,prior[col+1],band[col],band[col+1],
     Vector2(u1,v0),Vector2(u0,v1),Vector2(u1,v1),ink)
  prior = band

static func _trillium_petal(surface: SurfaceTool, base: Vector3, ray: Vector3, face: Vector3,
                            length: float, tone: Color, phase: float, pink: bool, red := false) -> void:
 var across := ray.cross(face)
 var prior := PackedVector3Array()
 const ROWS := 24
 const COLS := 8
 for row in ROWS+1:
  var t := float(row)/ROWS
  var profile := .027+.973*pow(maxf(0.0,sin(PI*pow(t,1.19))),.59)
  var width := length*(.401+.025*sin(phase))*profile
  var reach := length*(.042+.958*pow(t,1.56))
  var lift := length*(.50*sin(t*PI*.83)-.207*t*t)
  if red:
   var taper := pow(maxf(0.0,sin(PI*pow(t,.86))),.91)
   width = length*(.24+.021*sin(phase))*(.018+.982*taper)
   reach = length*(.022+.978*t)
   lift = length*(.096*sin(t*PI)-.085*t*t)
  elif pink:
   lift -= length*.081*t*t
  var center := base+ray*reach+face*lift
  var band := PackedVector3Array()
  for col in COLS+1:
   var u := 2.0*col/COLS-1.0
   var edge := u*u
   var frill := smoothstep(.34,.74,t)*edge
   var ripple := sin(t*29.0+phase+2.13*u)*(.023 if red else .057+.031*float(pink))*frill
   var curl := width*(.134*edge+.058*cos(t*3.7+u*6.2)*(1.0-edge))*(1.0-.38*t)
   var camber := curl+width*ripple*1.31
   band.append(center+across*(u*width*(1.0+ripple)+width*.105*t*sin(phase))+face*camber)
  if row>0:
   var u_low := TRILLIUM_PETAL_UV-.10*float(row-1)/ROWS
   var u_high := TRILLIUM_PETAL_UV-.10*t
   var throat := 1.0-smoothstep(.02,.36,t)
   var tint := tone.lerp(Color("#e3dfb4") if not pink else Color("#edd9cc"),.44*throat)
   if red:
    tint = tone.lerp(Color("#4e1a32"),.44*throat+.08*t)
   for col in COLS:
    var left := float(col)/COLS
    var right := float(col+1)/COLS
    var c0 := Vector2(left,u_low)
    var c1 := Vector2(left,u_high)
    var c2 := Vector2(right,u_low)
    var c3 := Vector2(right,u_high)
    var paper := tint
    if pink:
     var margin := absf(left+right-1.0)
     var fading := .17*t+.36*smoothstep(.46,.92,margin)+.075*sin(t*14.0+phase+margin*9.0)
     paper = tint.lerp(Color("#e5d9dc"),clampf(fading,0.0,.54))
    Forms.leaf_triangle(surface,prior[col],band[col],prior[col+1],c0,c1,c2,paper)
    Forms.leaf_triangle(surface,prior[col+1],band[col],band[col+1],c2,c1,c3,paper)
  prior = band

static func _trillium_center(surface: SurfaceTool, base: Vector3, face: Vector3, plane: Vector3, phase: float) -> void:
 var ovary := base+face*.0078
 Forms.cluster(surface,ovary,Vector3(.0045,.0048,.0045),phase,Color("#d9dea5"),9,5,.21)
 for style in 3:
  var ray := plane.rotated(face,phase+style*TAU/3.0)
  var root := ovary+ray*.0017+face*.0027
  var shoulder := root+ray*.0017+face*.0064
  var tip := shoulder+ray*.0029+face*.0011
  Forms.tube(surface,[root,shoulder,tip],[.00086,.00069,.00040],Color("#e2e9bc"),6,.88,.13)
 for stamen in 6:
  var ray := plane.rotated(face,phase+.27+stamen*TAU/6.0)
  var side := face.cross(ray)
  var foot := base+ray*.0032+face*.0051
  var start := base+ray*.00465+face*.0102
  Forms.tube(surface,[foot,foot.lerp(start,.58),start],[.00066,.00061,.00052],Color("#e8d68b"),5)
  var span := .0095+.0021*sin(stamen*2.13+phase)
  var bend := start+face*span*.59+ray*.00137
  var end := start+face*span+ray*.00264
  # The two pollen-bearing sides of each anther leave a narrow line down the middle.
  for hand: float in [-1.0,1.0]:
   var offset := side*hand*.00058
   var gold := Color("#e5b22c").lightened(.075*sin(phase+stamen*.94+hand))
   Forms.tube(surface,[start+offset,bend+offset,end+offset],
    [.00070,.00082,.00040],gold,6,.76,.11)

static func _trillium_capsule(surface: SurfaceTool, base: Vector3, face: Vector3, plane: Vector3,
                              phase: float, length: float, red := false) -> void:
 var prior := PackedVector3Array()
 const ROWS := 13
 const SIDES := 36
 for row in ROWS+1:
  var t := float(row)/ROWS
  var shoulder := pow(maxf(0.0,sin(PI*pow(t,1.02 if red else 1.16))),.66)
  var width := length*(.10+(.422 if red else .386)*shoulder)
  if row==ROWS:
   width = length*.063
  var center := base+face*length*t
  var band := PackedVector3Array()
  for col in SIDES:
   var angle := col*TAU/SIDES
   var ray := plane.rotated(face,phase+angle)
   var rib := pow(.5+.5*cos(angle*6.0),1.37)
   var belly := width*(.84+(.139 if red else .231)*rib+.031*sin(angle*1.93+t*5.8))
   band.append(center+ray*belly)
  if row>0:
   for col in SIDES:
    var next := (col+1)%SIDES
    var ridge := pow(.5+.5*cos((col+.5)*TAU/6.0),1.42)
    var tint := Color("#a1ac71").lerp(Color("#c2cfa0"),.29+.30*t+.22*ridge)
    tint = tint.lerp(Color("#a89256"),.24*smoothstep(.81,1.0,t))
    if red:
     tint = Color("#692439").lerp(Color("#a84460"),.16+.37*t+.19*ridge)
    surface.set_uv2(Vector2(ridge,TRILLIUM_FRUIT_UV))
    Forms.triangle(surface,prior[col],band[col],prior[next],tint)
    Forms.triangle(surface,prior[next],band[col],band[next],tint)
  prior = band
 for col in SIDES:
  var tip := base+face*length*1.011
  Forms.triangle(surface,prior[col],tip,prior[(col+1)%SIDES],Color("#58303c") if red else Color("#acaa60"))
 surface.set_uv2(Vector2(-1,-1))
 for part in 3:
  var ray := plane.rotated(face,phase+part*TAU/3.0)
  var start := base+face*length*.986
  var end := start+(ray*.0031+face*.0025)
  Forms.tube(surface,[start,start.lerp(end,.58)+face*.0016,end],[.00105,.00079,.00039],
   Color("#69423f") if red else Color("#997c4b"),6,.8,.08)


static func _wild_ginger(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var root := Vector3.DOWN*.010
 Forms.plant_roots(surface,root,.019,.108,5,158,SOIL_TONE)
 for leaf in 2:
  var heading := _radial(phase+(leaf*2.0-1.0)*rng.randf_range(1.01,1.23))
  var height := .112+.026*leaf+.009*variant
  var seat := heading*rng.randf_range(.056,.084)+Vector3.UP*height
  var knee := root.lerp(seat,.33)-heading*.012
  var shoulder := root.lerp(seat,.77)-heading*.009
  var stalk := Color("#748250").lerp(Color("#8d9063"),.15+.25*leaf)
  Forms.tube(surface,[root,knee,shoulder,seat],[.0042,.0039,.0031,.00245],stalk,8)
  var hair := Color("#c4b891")
  _ginger_hairs(surface,root,knee,.0042,.0039,hair,phase)
  _ginger_hairs(surface,knee,shoulder,.0039,.0031,hair,phase+leaf)
  _ginger_hairs(surface,shoulder,seat,.0031,.00245,hair,phase+leaf+1.83)
  var size := rng.randf_range(.087,.109)*(1.0+.077*variant)
  var green := Color("#54794a").darkened(.065*leaf)
  _ginger_leaf(surface,seat,heading,size,green,phase+1.86*leaf)
 var out := _radial(phase+.20)
 var heel := out*rng.randf_range(.040,.058)+Vector3.UP*.011
 var axis := (out*.67+Vector3.UP*.74).normalized()
 var path := PackedVector3Array()
 var radii := PackedFloat32Array()
 for i in 7:
  var t := i/6.0
  path.append(root.bezier_interpolate(out*.010+Vector3.UP*.010,heel-out*.018+Vector3.UP*.008,heel,t))
  radii.append(lerpf(.0037,.0031,t))
 Forms.tube(surface,path,radii,Color("#897a59"),8)
 _ginger_hairs(surface,path[3],heel,.0034,.0031,Color("#c3b595"),phase+.54)
 if variant==0:
  _ginger_calyx(surface,heel,axis,phase)
 else:
  _ginger_capsule(surface,heel,axis,phase,variant==2)

static func _ginger_leaf(surface: SurfaceTool, seat: Vector3, heading: Vector3, size: float,
                         green: Color, phase: float) -> void:
 var across := heading.cross(Vector3.UP)
 var outline := PackedVector2Array()
 for i in GINGER_EDGE.size()-1:
  var a: Vector2 = GINGER_EDGE[i]
  var b: Vector2 = GINGER_EDGE[i+1]
  var prior: Vector2 = GINGER_EDGE[maxi(0,i-1)]
  var next: Vector2 = GINGER_EDGE[mini(i+2,GINGER_EDGE.size()-1)]
  outline.append(a)
  outline.append(a.cubic_interpolate(b,prior,next,.5))
 outline.append(GINGER_EDGE[-1])
 var rim := PackedVector3Array()
 var inner := PackedVector3Array()
 var coords := PackedVector2Array()
 var center_uv := Vector2(.5,.41)
 for i in outline.size():
  var xy := outline[i]
  xy.x *= 1.0+.075*sin(phase+xy.y*4.1)
  var roll := .066*absf(xy.x)-.13*xy.y+.052*xy.x*cos(phase)
  roll += .023*cos(phase+i*.38)+.009*sin(1.69*i+phase)
  var margin := seat+size*(heading*xy.y+across*xy.x+Vector3.UP*roll)
  rim.append(margin)
  inner.append(seat.lerp(margin,.60)+Vector3.UP*size*(.035+.018*sin(i*.42+phase)))
  coords.append(center_uv+Vector2(xy.x*.64,xy.y*.65))
 for i in rim.size()-1:
  var next := i+1
  var a := center_uv.lerp(coords[i],.60)
  var b := center_uv.lerp(coords[next],.60)
  var tone := green.darkened(.040+.019*cos(i*1.63+phase))
  Forms.leaf_triangle(surface,seat,inner[i],inner[next],center_uv,a,b,green.lightened(.045))
  Forms.leaf_triangle(surface,inner[i],rim[i],rim[next],a,coords[i],coords[next],tone)
  Forms.leaf_triangle(surface,inner[i],rim[next],inner[next],a,coords[next],b,tone)
 for i in range(1,rim.size()-1,2):
  var edge := rim[i]
  var outward := (edge-seat).slide(Vector3.UP).normalized()
  var tangent := (rim[i+1]-rim[i-1]).normalized()*.00008
  var tip := edge+outward*.00040+Vector3.UP*(.00053+.00022*sin(i*2.8))
  Forms.triangle(surface,edge-tangent,edge+tangent,tip,green.lightened(.31))

static func _ginger_calyx(surface: SurfaceTool, heel: Vector3, axis: Vector3, phase: float) -> void:
 var plane := axis.cross(Vector3.RIGHT).normalized()
 var mouth := heel+axis*.0148
 var wall: Array[PackedVector3Array] = []
 var lining: Array[PackedVector3Array] = []
 var dimensions := [Vector2(.0038,0),Vector2(.0081,.0045),Vector2(.0104,.0097),Vector2(.0113,.0148)]
 for row in dimensions.size():
  var width: Vector2 = dimensions[row]
  var outside := PackedVector3Array()
  var inside := PackedVector3Array()
  for column in GINGER_RIM_SIDES:
   var angle := phase+TAU*column/GINGER_RIM_SIDES
   var ray := plane.rotated(axis,angle)
   var radius := width.x*(1.0+.044*cos((angle-phase)*3.0+.19*row))
   var center := heel+axis*width.y
   outside.append(center+ray*radius)
   inside.append(center+ray*(radius*.84)-axis*.00052)
  wall.append(outside)
  lining.append(inside)
 surface.set_uv2(Vector2(.5,GINGER_FLOWER_UV))
 for column in GINGER_RIM_SIDES:
  var next := (column+1)%GINGER_RIM_SIDES
  for row in range(1,dimensions.size()):
   var shade := Color("#a09065").lerp(Color("#763549"),float(row)/3.0).lightened(.043*sin(column*1.97+phase))
   _ginger_wall_quad(surface,wall[row-1][column],wall[row-1][next],wall[row][column],wall[row][next],shade)
   var throat := Color("#d9cea9").lerp(Color("#63263d"),smoothstep(.18,.85,float(row)/3.0))
   _ginger_wall_quad(surface,lining[row-1][next],lining[row-1][column],lining[row][next],lining[row][column],throat)
  _ginger_wall_quad(surface,wall[-1][column],wall[-1][next],lining[-1][column],lining[-1][next],Color("#823d4d"))
  Forms.triangle(surface,heel+axis*.002,lining[0][next],lining[0][column],Color("#d1bc93"))
 var lobes := Color("#702e42")
 _ginger_calyx_lobes(surface,wall[-1],axis,plane,phase,lobes,1.0)
 surface.set_uv2(Vector2(-1,-1))
 var well := heel+axis*.005
 for branch in 6:
  var outward := plane.rotated(axis,branch*TAU/6.0+phase)
  var tip := well+outward*.0039+axis*.0047
  Forms.tube(surface,[well,well.lerp(tip,.62)+axis*.0018,tip],[.0016,.00092,.00050],
   Color("#ad7e72").lightened(.043*sin(branch)),5)
 for stamen in 12:
  var out := plane.rotated(axis,stamen*TAU/12.0+phase+.13)
  var base := well+out*.0035-axis*.0014
  var head := base+out*.0030+axis*(.0036+.00052*sin(stamen*2.4))
  Forms.tube(surface,[base,head],[.00045,.00029],Color("#c9ac72"),4)
  Forms.cluster(surface,head,Vector3(.00109,.00127,.00098),phase+stamen,Color("#dab97a"),6,3,.26)
 _ginger_hairs(surface,heel+axis*.0025,mouth-axis*.0018,.0068,.0106,Color("#c0ad8e"),phase+.85)

static func _ginger_wall_quad(surface: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,tone: Color) -> void:
 Forms.triangle(surface,a,c,b,tone)
 Forms.triangle(surface,b,c,d,tone)

static func _ginger_calyx_lobes(surface: SurfaceTool, rim: PackedVector3Array,
                                axis: Vector3, plane: Vector3, phase: float, tint: Color, span: float) -> void:
 const HALF_LOBE := 4
 for lobe in 3:
  var first := lobe*HALF_LOBE*2
  var heading := plane.rotated(axis,phase+(lobe+.5)*TAU/3)
  var center := rim[first+HALF_LOBE]
  var prior := PackedVector3Array()
  for i in 12:
   var t := i/11.0
   var row := PackedVector3Array()
   var reach := .0185*pow(t,1.32)*(1.0+.17*sin(lobe*2.31+phase))*span
   var lift := (.0082*sin(t*PI)-.0133*pow(t,2.6))*span
   for column in HALF_LOBE*2+1:
    var u := float(column)/HALF_LOBE-1.0
    var start := rim[(first+column)%GINGER_RIM_SIDES]-center
    var fold := (u*u*sin(t*PI)*.0037+.0026*u*sin(t*4.2+phase))*span
    row.append(center+heading*reach+axis*(lift-fold)+start*pow(1.0-t,1.28))
   if i>0:
    var shade := tint.lightened(.068*sin(t*PI)+.041*cos(lobe*2.16+phase))
    for column in HALF_LOBE*2:
     Forms.triangle(surface,prior[column],row[column],prior[column+1],shade)
     if i<11:
      Forms.triangle(surface,prior[column+1],row[column],row[column+1],shade)
   prior = row

static func _ginger_capsule(surface: SurfaceTool, heel: Vector3, axis: Vector3, phase: float, split: bool) -> void:
 var plane := axis.cross(Vector3.RIGHT).normalized()
 var crown := heel+axis*.0165
 var bands: Array[PackedVector3Array] = []
 var profiles := [Vector2(.0045,0.0),Vector2(.0092,.0038),Vector2(.0106,.0097),
  Vector2(.0101,.0145),Vector2(.0079,.0180),Vector2(.0045,.0203)]
 var tag := Vector2(float(split),GINGER_CAPSULE_UV)
 surface.set_uv2(tag)
 for i in profiles.size():
  var row := PackedVector3Array()
  var profile: Vector2 = profiles[i]
  var t := float(i)/(profiles.size()-1)
  for column in GINGER_RIM_SIDES:
   var angle := phase+column*TAU/GINGER_RIM_SIDES
   var heading := plane.rotated(axis,angle)
   var furrow := pow(.5+.5*cos((angle-phase)*6.0),3.0)
   var radius := profile.x*(1.0-.16*furrow)
   var height := profile.y
   if split:
    radius += .0044*t*t*(.83+.38*sin(angle*3.0+phase))
    height -= .0062*t*t*(.95+.42*sin(angle*4.0+phase))
   row.append(heel+axis*height+heading*radius)
  bands.append(row)
 for i in range(1,bands.size()):
  var tint := Color("#9a8c57") if split else Color("#8e8d57").lerp(Color("#beaa84"),float(i)/6.0)
  for segment in GINGER_RIM_SIDES:
   var next := (segment+1)%GINGER_RIM_SIDES
   var shade := tint.lightened(.076*sin(segment*1.19+i*.56+phase))
   _ginger_wall_quad(surface,bands[i-1][segment],bands[i-1][next],bands[i][segment],bands[i][next],shade)
   if split and i==bands.size()-1:
    var under := bands[i][segment].lerp(crown,.16)-axis*.002
    var beside := bands[i][next].lerp(crown,.16)-axis*.002
    _ginger_wall_quad(surface,bands[i][next],bands[i][segment],beside,under,Color("#b7a771"))
    Forms.triangle(surface,under,beside,heel+axis*.006,Color("#938050"))
  if not split and i==bands.size()-1:
   for segment in GINGER_RIM_SIDES:
    var next := (segment+1)%GINGER_RIM_SIDES
    Forms.triangle(surface,bands[i][segment],crown+axis*.004,bands[i][next],tint)
 var dry := Color("#a48655") if split else Color("#8b515c")
 _ginger_calyx_lobes(surface,bands[4],axis,plane,phase,dry,.70 if split else .51)
 surface.set_uv2(Vector2(-1,-1))
 _ginger_hairs(surface,heel+axis*.004,crown-axis*.002,.0091,.0097,Color("#cbbc97"),phase+.94)
 if not split:
  return
 for seed in 9:
  var angle := phase+seed*2.399963
  var outward := plane.rotated(axis,angle)
  var position := heel+axis*(.0136+.0029*sqrt((seed+.5)/9.0))+outward*(.0011+.00080*seed)
  surface.set_uv2(Vector2(0,GINGER_SEED_UV))
  Forms.tube(surface,[position-outward*.0019,position-outward*.00075,position+outward*.0010,
   position+outward*.0021],[.00050,.00120,.00118,.00042],Color("#573e29").lightened(.109*sin(seed*2.1)),8,.76,.09)
  surface.set_uv2(Vector2(1,GINGER_SEED_UV))
  Forms.cluster(surface,position+outward*.00148+axis*.00068,Vector3(.00086,.00069,.00082),angle,Color("#dfcc9d"),7,4,.39)
 surface.set_uv2(Vector2(-1,-1))

static func _ginger_hairs(surface: SurfaceTool, base: Vector3, tip: Vector3, from: float,
                          to: float, tone: Color, phase: float) -> void:
 var axis := (tip-base).normalized()
 var side := axis.cross(Vector3.RIGHT).normalized()
 var across := axis.cross(side)
 var count := 67 if from>.005 else 38
 for hair in count:
  var t := (hair+.5)/count
  var angle := hair*2.399963+phase
  var out := side*cos(angle)+across*sin(angle)
  var at := base.lerp(tip,t)+out*lerpf(from,to,t)*.96
  var width := axis.cross(out)*.000103
  var length := .00111+.00055*sin(hair*3.63+phase)
  var end := at+(out*.81+axis*.61)*length
  Forms.triangle(surface,at-width,at+width,end,tone.darkened(.12*sin(hair*2.1)))


static func _sensitive_fern(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var axis := _radial(phase)
 var crown := Vector3.DOWN*.011
 Forms.plant_roots(surface,crown,.026,.143,5,159,SOIL_TONE)
 Forms.tube(surface,[crown-axis*.049,crown,crown+axis*.061],[.0049,.0058,.0045],Color("#4a3629"),7)
 var count := [2,4,3][variant] as int
 for stalk in count:
  var direction := _radial(phase+stalk*2.399963+rng.randf_range(-.19,.17))
  var foot := crown+axis*rng.randf_range(-.042,.051)
  var size := rng.randf_range(.77,.95) if variant==0 else rng.randf_range(.91,1.09)
  var green := Color("#568142").lerp(Color("#778f43"),rng.randf_range(.06,.67))
  if variant==2 and stalk==1:
   green = green.lerp(Color("#ac984c"),.63)
  _sensitive_frond(surface,foot,direction,size,phase+stalk*.63,green,rng)
 if variant==0:
  _fern_fiddlehead(surface,rng,_radial(phase+1.65)*.94,true,crown-axis*.024)
  _fern_fiddlehead(surface,rng,_radial(phase-1.07)*.72,true,crown+axis*.031)
 var fertile_heading := _radial(phase+.79)
 var fertile_height := rng.randf_range(.267,.365)
 _sensitive_fertile(surface,crown+axis*.016,fertile_heading,fertile_height,phase,variant,rng)

static func _sensitive_spine(foot: Vector3, heading: Vector3, reach: float, height: float, t: float) -> Vector3:
 return foot+heading*reach*pow(t,1.77)+Vector3.UP*height*(sin(t*1.81)-.16*pow(t,3.0))

static func _sensitive_frond(surface: SurfaceTool, foot: Vector3, heading: Vector3, size: float,
                             phase: float, green: Color, rng: RandomNumberGenerator) -> void:
 var reach := rng.randf_range(.278,.403)*size
 var height := rng.randf_range(.39,.531)*size
 var across := heading.cross(Vector3.UP)
 var path := PackedVector3Array()
 var radii := PackedFloat32Array()
 for i in 23:
  var t := i/22.0
  path.append(_sensitive_spine(foot,heading,reach,height,t))
  radii.append(lerpf(.0044,.00082,t))
 # The dark, flattened foot passes into the paler exposed stalk.
 var pale := Color("#829253")
 for i in 4:
  var tint := Color("#4e3f32").lerp(pale,smoothstep(.0,4.1,float(i)))
  Forms.tube(surface,path.slice(i,i+2),radii.slice(i,i+2),tint,7,.84,.043)
 Forms.tube(surface,path.slice(4),radii.slice(4),pale,7,.87,.044)
 for i in [1,2,3,5,8]:
  var direction := path[i-1].direction_to(path[i+1])
  var ray := across.rotated(direction,phase+i*2.399963)
  _fern_scale(surface,path[i]+ray*radii[i]*.84,direction,ray,size*.0066,Color("#a08359").darkened(.09*i/8.0))
 _sensitive_wing(surface,foot,heading,reach,height,green)
 var pairs := rng.randi_range(7,9)
 for rank in pairs:
  var taper := float(rank)/(pairs-1)
  var at := lerpf(.416,.946,taper)
  for hand: float in [-1.0,1.0]:
   var down := at+.012*hand*sin(phase+rank*2.41)
   var joint := _sensitive_spine(foot,heading,reach,height,down)
   var tangent := joint.direction_to(_sensitive_spine(foot,heading,reach,height,down+.026))
   var ray := (across*hand+tangent*lerpf(-.29,.67,taper)-Vector3.UP*.12).normalized()
   var blade := joint+ray*(size*.0088 if rank==0 else size*.0012)
   if rank==0:
    Forms.tube(surface,[joint,blade],[.00145,.00094],Color("#93a06a"),5)
   var span := size*lerpf(.183,.041,pow(taper,.82))*rng.randf_range(.89,1.10)
   var width := span*lerpf(.197,.126,taper)
   var tone := green.lightened(.06*sin(rank*1.73+phase+hand)+.06*taper)
   _sensitive_pinna(surface,blade,ray,tangent,span,width,1.0-taper,phase+rank*.46+hand,tone)
 var point := path[-1]
 var tangent := path[-3].direction_to(point)
 _sensitive_pinna(surface,point-tangent*size*.044,tangent,across,size*.073,size*.014,.25,phase,green.lightened(.07))

static func _sensitive_wing(surface: SurfaceTool, foot: Vector3, heading: Vector3, reach: float,
                            height: float, green: Color) -> void:
 var across := heading.cross(Vector3.UP)
 var prior := PackedVector3Array()
 const STEPS := 24
 for i in STEPS+1:
  var t := float(i)/STEPS
  var at := lerpf(.467,1.0,t)
  var center := _sensitive_spine(foot,heading,reach,height,at)+Vector3.UP*.00055
  var width := reach*(.012+.030*pow(t,.86))*lerpf(.43,1.0,smoothstep(.0,.25,t))
  width *= 1.0-smoothstep(.90,1.0,t)
  var slope := width*(.10+.11*cos(t*TAU*7.0))
  var row := PackedVector3Array([center-across*width-Vector3.UP*slope,center,center+across*width-Vector3.UP*slope])
  if i>0:
   var bottom := SENSITIVE_WING_UV+float(i-1)/STEPS
   var top := SENSITIVE_WING_UV+t
   for column in 2:
    var u := column*.5
    var tone := green.lightened(.1+.049*cos(t*TAU*6.0))
    Forms.leaf_triangle(surface,prior[column],row[column],prior[column+1],
     Vector2(u,bottom),Vector2(u,top),Vector2(u+.5,bottom),tone)
    if i<STEPS:
     Forms.leaf_triangle(surface,prior[column+1],row[column],row[column+1],
      Vector2(u+.5,bottom),Vector2(u,top),Vector2(u+.5,top),tone)
  prior = row

static func _sensitive_pinna(surface: SurfaceTool, root: Vector3, heading: Vector3, tangent: Vector3,
                             span: float, half_width: float, lobing: float, phase: float, green: Color) -> void:
 var side := tangent.slide(heading).normalized()
 var normal := side.cross(heading)
 if normal.y<0.0:
  normal = -normal
 var prior := PackedVector3Array()
 var rows := 20 if lobing>.40 else 14
 var columns := 4 if lobing>.40 else 2
 for row in rows+1:
  var t := float(row)/rows
  var center := root+heading*span*t+normal*span*(.10*sin(PI*t)-.14*t*t)
  var contour := .018+.982*pow(maxf(0.0,sin(PI*pow(t,.81))),.69)
  var width := half_width*contour
  var band := PackedVector3Array()
  for col in columns+1:
   var u := 2.0*col/columns-1.0
   var edge := absf(u)
   var scallop := .5+.5*cos(t*TAU*(2.4+1.8*lobing)+.83*phase+u*.87)
   var wave := 1.0-scallop*scallop*(.095+.24*lobing)*edge+.058*sin(19.0*t+phase)*u
   var pleat := width*edge*edge*(.13+.17*scallop)
   band.append(center+side*(u*width*wave)-normal*pleat)
  if row>0:
   var v0 := float(row-1)/rows
   for col in columns:
    var u0 := float(col)/columns
    var u1 := float(col+1)/columns
    var tint := green.lightened(.036*sin(t*14.0+phase+col*.52)-.041*absf(u0-.5))
    var a := prior[col]
    var b := band[col]
    var c := prior[col+1]
    var d := band[col+1]
    if (b-a).cross(c-a).dot(normal)>0.0:
     Forms.leaf_triangle(surface,a,c,b,Vector2(u0,v0),Vector2(u1,v0),Vector2(u0,t),tint)
     Forms.leaf_triangle(surface,c,d,b,Vector2(u1,v0),Vector2(u1,t),Vector2(u0,t),tint)
    else:
     Forms.leaf_triangle(surface,a,b,c,Vector2(u0,v0),Vector2(u0,t),Vector2(u1,v0),tint)
     Forms.leaf_triangle(surface,c,b,d,Vector2(u1,v0),Vector2(u0,t),Vector2(u1,t),tint)
  prior = band

static func _sensitive_fertile(surface: SurfaceTool, foot: Vector3, heading: Vector3, height: float,
                               phase: float, stage: int, rng: RandomNumberGenerator) -> void:
 var across := heading.cross(Vector3.UP)
 var tip := foot+Vector3.UP*height+heading*.057
 var stem := Color("#809458") if stage==1 else Color("#594331")
 Forms.tube(surface,[foot,foot.lerp(tip,.44)-heading*.011,foot.lerp(tip,.78)-heading*.006,tip],
  [.0026,.0019,.00146,.00077],stem,7,.91,.06)
 surface.set_uv2(Vector2(float(stage),SENSITIVE_BEAD_UV))
 var ranks := rng.randi_range(7,9)
 for rank in ranks:
  var t := float(rank)/(ranks-1)
  var joint := foot.lerp(tip,lerpf(.56,.968,t))-heading*.008*(1.0-t)
  for side: float in [-1.0,1.0]:
   var outward := (across*side+heading*.22*sin(phase+rank*.81+side)).normalized()
   var reach := lerpf(.027,.008,pow(t,.78))*rng.randf_range(.91,1.08)
   var elbow := joint+outward*lerpf(.0069,.0021,t)+Vector3.UP*.0052
   var branch := elbow+Vector3.UP*reach+outward*reach*.29
   Forms.tube(surface,[joint,elbow,branch],[.00082,.00060,.00034],stem,5)
   var direction := elbow.direction_to(branch)
   var side_axis := direction.cross(outward).normalized()
   var pairs := roundi(lerpf(6.0,2.0,t))
   for index in pairs:
    var u := (index+.31)/pairs
    for row: float in [-1.0,1.0]:
     var position := elbow.lerp(branch,u+.069*row)
     var bead := position+side_axis*row*lerpf(.00139,.00098,u)
     var radius := rng.randf_range(.00134,.00192)*(1.0-.19*t)
     var roll := outward.rotated(direction,.49*row+phase*.13)
     var open := stage==0 and (rank+index+int(row))%4!=0
     surface.set_uv2(Vector2(.25 if open else float(stage),SENSITIVE_BEAD_UV))
     _sensitive_pinnule(surface,bead,direction,roll,radius,stage,open,phase+index+rank*.53)
     surface.set_uv2(Vector2(float(stage),SENSITIVE_BEAD_UV))
 surface.set_uv2(Vector2(-1,-1))

static func _sensitive_pinnule(surface: SurfaceTool, center: Vector3, axis: Vector3, face: Vector3,
                               radius: float, stage: int, open: bool, phase: float) -> void:
 var side := axis.cross(face)
 var prior := PackedVector3Array()
 var tones := [Color("#514032"),Color("#9ca958"),Color("#4f352d")]
 const ROWS := 4
 var edges := 8 if open else 6
 for row in ROWS+1:
  var t := float(row)/ROWS
  var profile := .084+.916*pow(maxf(0.0,sin(t*PI)),.64)
  var gap := .51*sin(t*PI) if open else .058
  var ring := PackedVector3Array()
  for col in edges+1:
   var angle := lerpf(gap,TAU-gap,float(col)/edges)
   var bend := 1.0+.10*cos(row*1.21+col*2.78+phase)
   var cross := face*cos(angle)*.83+side*sin(angle)
   ring.append(center+axis*(2.0*t-1.0)*radius*1.21+cross*radius*profile*bend)
  if row>0:
   for col in edges:
    var lip := .22 if open and col in [0,edges-1] else 0.0
    var color: Color = tones[stage].lightened(lip+.056*cos(col*1.35+phase+row*.71))
    Forms.triangle(surface,prior[col],ring[col],prior[col+1],color)
    Forms.triangle(surface,prior[col+1],ring[col],ring[col+1],color)
  prior = ring
 if open:
  var sorus := center+face*radius*.29
  Forms.cluster(surface,sorus,Vector3.ONE*radius*.48,phase,Color("#998051"),5,3,.43)


static func _jewelweed(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var foot := Vector3.DOWN*.013
 Forms.plant_roots(surface,foot,.020,.126,5,163+variant,SOIL_TONE)
 var phase := rng.randf_range(0.0,TAU)
 var direction := _radial(phase)
 var lift := rng.randf_range(.65,.802)
 var reach := rng.randf_range(.064,.102)
 _jewelweed_shoot(surface,rng,foot,direction,lift,reach,8,phase,variant)
 for shoot in 2:
  var joint := _jewelweed_stem_at(foot,direction,lift,reach,.37+.20*shoot)
  var outward := _radial(phase+1.64+shoot*2.67)
  _jewelweed_shoot(surface,rng,joint,outward,lift*(.52-.15*shoot),.143+.019*shoot,5,phase+shoot*1.83,variant)

static func _jewelweed_stem_at(foot: Vector3, direction: Vector3, lift: float, reach: float, t: float) -> Vector3:
 return foot+direction*reach*pow(t,1.49)+Vector3.UP*lift*t

static func _jewelweed_shoot(surface: SurfaceTool, rng: RandomNumberGenerator, foot: Vector3,
                             direction: Vector3, lift: float, reach: float, nodes: int,
                             phase: float, variant: int) -> void:
 var sap := Color("#7c9e52").lerp(Color("#9aab65"),rng.randf_range(.13,.68))
 var stem_base := .0096 if nodes==8 else .0059
 var step := .100 if nodes==8 else .163
 var path := PackedVector3Array([foot])
 var radii := PackedFloat32Array([stem_base])
 for node in nodes:
  var t := .17+node*step
  for near: float in [-.021,0.0,.020]:
   var at := t+near
   path.append(_jewelweed_stem_at(foot,direction,lift,reach,at))
   var swelling := 1.13 if is_zero_approx(near) else 1.0
   radii.append(stem_base*lerpf(.97,.20,at)*swelling)
 var growing_tip := _jewelweed_stem_at(foot,direction,lift,reach,1.0)
 path.append(growing_tip)
 radii.append(stem_base*.15)
 surface.set_uv2(Vector2(.0,JEWELWEED_STEM_UV))
 Forms.tube(surface,path,radii,sap,9,.97,.025)
 surface.set_uv2(Vector2(-1,-1))

 for node in nodes:
  var t := .17+node*step
  var joint := _jewelweed_stem_at(foot,direction,lift,reach,t)
  var heading := _radial(phase+node*2.399963)
  var petiole := rng.randf_range(.020,.039)*lerpf(1.09,.68,t)
  var blade := joint+heading*petiole+Vector3.UP*.007
  var length := rng.randf_range(.060,.108)*lerpf(1.18,.62,t)
  var end := blade+(heading-Vector3.UP*rng.randf_range(.06,.19))*length
  Forms.tube(surface,[joint,joint.lerp(blade,.53)+Vector3.UP*.0025,blade],[.00225,.00166,.00116],sap,6)
  var green := Color("#54804b").lerp(Color("#739566"),rng.randf_range(.07,.58))
  _outline_leaf(surface,JEWELWEED_LEAF,blade,end,heading.cross(Vector3.UP)*length*.35,length*.073,green)
  if node<2 or (node%2==1 and node!=nodes-1):
   continue

  var flower_ray := heading.rotated(Vector3.UP,rng.randf_range(-.72,.92))
  var shoulder := joint+flower_ray*.017+Vector3.UP*.012
  var hang := joint+flower_ray*rng.randf_range(.034,.064)-Vector3.UP*rng.randf_range(.025,.039)
  Forms.tube(surface,[joint,shoulder,shoulder.lerp(hang,.50)+Vector3.UP*.007,hang],
   [.00151,.00126,.00094,.00074],sap.lightened(.066),6)
  if variant==2 and node==nodes-1:
   _jewelweed_open_capsule(surface,hang,flower_ray,phase)
  elif variant==2 or (variant==1 and node<nodes-2):
   _jewelweed_capsule(surface,hang,flower_ray,rng.randf_range(.020,.027),phase+node)
  elif variant==0 and node==nodes-1:
   _jewelweed_bud(surface,hang,flower_ray,rng.randf_range(.0089,.0115))
  else:
   _jewelweed_bloom(surface,hang,flower_ray,rng.randf_range(.0175,.0226))

static func _jewelweed_bud(surface: SurfaceTool, seat: Vector3, heading: Vector3, size: float) -> void:
 var axis := (Vector3.DOWN+heading*.55).normalized()
 Forms.tube(surface,[seat,seat+axis*size*.30,seat+axis*size*.69,seat+axis*size],
  [size*.21,size*.40,size*.36,size*.098],Color("#d79733"),10,.91,.068)
 var side := heading.cross(Vector3.UP)
 for hand: float in [-1.0,1.0]:
  var tip := seat+axis*size*.66+side*hand*size*.28
  Forms.leaflet(surface,seat,tip,axis.cross(side),size*.14,size*.047,Color("#c4b565"))

static func _jewelweed_bloom(surface: SurfaceTool, center: Vector3, heading: Vector3, size: float) -> void:
 var across := heading.cross(Vector3.UP)
 var forward := (heading*.93-Vector3.UP*.36).normalized()
 var up := across.cross(forward).normalized()
 center -= up*size*.32
 var mouth := center+forward*size*.47
 var gold := Color("#eba42f")
 # The inflated lower sepal grades from the spotted outer wall into a narrow shaded throat.
 var profile := [Vector4(-.64,-.085,.065,.083),Vector4(-.53,-.035,.222,.243),
  Vector4(-.34,-.006,.345,.347),Vector4(-.10,.024,.432,.420),Vector4(.15,.025,.448,.423),
  Vector4(.35,.009,.400,.367),Vector4(.47,0,.334,.316),Vector4(.47,0,.298,.280),
  Vector4(.33,-.014,.251,.232),Vector4(.11,-.014,.169,.160),Vector4(-.12,-.021,.071,.065)]
 var prior := PackedVector3Array()
 const SIDES := 20
 for row in profile.size():
  var section: Vector4 = profile[row]
  var joint := center+size*(forward*section.x+up*section.y)
  var ring := PackedVector3Array()
  for index in SIDES:
   var angle := index*TAU/SIDES
   ring.append(joint+size*(across*section.z*cos(angle)+up*section.w*sin(angle)))
  if row>0:
   var t0 := float(row-1)/(profile.size()-1)
   var t1 := float(row)/(profile.size()-1)
   var shade := gold.lerp(Color("#ad6022"),smoothstep(5.1,10.0,row)*.71)
   for index in SIDES:
    var next := (index+1)%SIDES
    var a := float(index)/SIDES
    var b := float(index+1)/SIDES
    var lo := JEWELWEED_SEPAL_UV-t0
    var hi := JEWELWEED_SEPAL_UV-t1
    Forms.leaf_triangle(surface,prior[index],ring[index],prior[next],Vector2(a,lo),Vector2(a,hi),Vector2(b,lo),shade)
    Forms.leaf_triangle(surface,prior[next],ring[index],ring[next],Vector2(b,lo),Vector2(a,hi),Vector2(b,hi),shade)
  prior = ring
 _jewelweed_spur(surface,center,forward,up,size)
 var hood := mouth+up*size*.187
 _jewelweed_upper_petal(surface,hood,forward,up,across,size)
 var cap := mouth+(up*.191-forward*.114)*size
 Forms.cluster(surface,cap,Vector3(size*.103,size*.068,size*.114),size,Color("#eacc77"),8,4,.38)
 for side: float in [-1.0,1.0]:
  var calyx := mouth+size*(across*side*.165+up*.313-forward*.516)
  var sepal := calyx+size*(across*side*.239+up*.060+forward*.230)
  Forms.leaflet(surface,calyx,sepal,up,size*.087,size*.025,Color("#c9ad59"))
  # Each lateral petal is a pair with a broad lower lobe and a smaller shoulder.
  var attachment := mouth+size*(across*side*.217-up*.052)
  var end := mouth+size*(across*side*.345+forward*.55-up*.665)
  _jewelweed_lip(surface,attachment,end,forward,across*size*.287,Color("#f28c31"),side)
  var shoulder := mouth+size*(across*side*.472+forward*.338+up*.118)
  var width := (across*side*.29-up*.96).normalized()*size*.155
  _jewelweed_lip(surface,attachment,shoulder,forward,width,Color("#f6aa3b"),side)

static func _jewelweed_upper_petal(surface: SurfaceTool, base: Vector3, forward: Vector3,
                                   up: Vector3, across: Vector3, size: float) -> void:
 var lower := PackedVector3Array()
 const ROWS := 11
 const COLS := 10
 for row in ROWS+1:
  var t := float(row)/ROWS
  var width := size*(.052+.266*pow(maxf(0.0,sin(t*PI*.84)),.61))
  var center := base+size*(forward*(.44*t+.065*sin(t*PI))+up*(.35*sin(t*2.23)))
  var ring := PackedVector3Array()
  for col in COLS+1:
   var u := 2.0*col/COLS-1.0
   var notch := .104*pow(t,4.0)*exp(-pow(u/.25,2.0))
   var curl := .084*u*u*sin(PI*t)+.025*sin(u*5.4)*t
   ring.append(center+across*u*width+size*(up*(curl-notch*.54)-forward*notch))
  if row>0:
   for col in COLS:
    var tint := Color("#fbb63d").darkened(.10*pow(absf((col+.5)/5.0-1.0),1.6))
    Forms.triangle(surface,lower[col],ring[col],lower[col+1],tint)
    Forms.triangle(surface,lower[col+1],ring[col],ring[col+1],tint)
  lower = ring

static func _jewelweed_spur(surface: SurfaceTool, center: Vector3, forward: Vector3, up: Vector3, size: float) -> void:
 var heel := center-(forward*.595+up*.085)*size
 var elbow := heel-(forward*.327+up*.528)*size
 var end := elbow+(forward*.539+up*.065)*size
 var path := PackedVector3Array()
 var radii := PackedFloat32Array()
 for row in 17:
  var t := float(row)/16.0
  var at := heel.bezier_interpolate(heel-forward*size*.202,elbow-forward*size*.157,elbow,t*2.0)
  if t>.5:
   at = elbow.bezier_interpolate(elbow+forward*size*.15,elbow+(forward*.51-up*.16)*size,end,(t-.5)*2.0)
  path.append(at)
  radii.append(size*lerpf(.118,.016,pow(t,.72)))
 surface.set_uv2(Vector2(.5,JEWELWEED_SPUR_UV))
 Forms.tube(surface,path,radii,Color("#e9a036"),9,.94,.035)
 surface.set_uv2(Vector2(-1,-1))

static func _jewelweed_capsule(surface: SurfaceTool, seat: Vector3, heading: Vector3, length: float, phase: float) -> void:
 var axis := (heading*.28+Vector3.DOWN).normalized()
 var across := axis.cross(heading)
 const ROWS := 12
 const COLS := 5
 for section in 5:
  var prior := PackedVector3Array()
  for row in ROWS+1:
   var t := float(row)/ROWS
   var center := seat+axis*length*t+heading*length*.075*sin(PI*t)
   var width := length*(.018+.096*pow(maxf(0.0,sin(PI*pow(t,.85))),.68))
   var band := PackedVector3Array()
   for col in COLS+1:
    var u := float(col)/COLS
    var ray := across.rotated(axis,(section+u)*TAU/5.0+phase)
    var rib := (1.0+.13*sin(u*PI))*(.98+.04*cos(phase+section*1.95))
    band.append(center+ray*width*rib)
   if row>0:
    var tint := Color("#82a444").lerp(Color("#a6b760"),.35+.19*sin(phase+section*2.4+t))
    tint = tint.darkened(.18*pow(t,7.0))
    for col in COLS:
     var a := Vector2(float(col)/COLS,JEWELWEED_CAPSULE_UV)
     var b := Vector2(float(col+1)/COLS,JEWELWEED_CAPSULE_UV)
     Forms.leaf_triangle(surface,prior[col],band[col],prior[col+1],a,a,b,tint)
     Forms.leaf_triangle(surface,prior[col+1],band[col],band[col+1],b,a,b,tint)
   prior = band

static func _jewelweed_open_capsule(surface: SurfaceTool, seat: Vector3, heading: Vector3, phase: float) -> void:
 var axis := (heading*.23+Vector3.DOWN).normalized()
 var basis := axis.cross(heading)
 Forms.cluster(surface,seat+axis*.0007,Vector3(.0017,.0015,.0016),phase,Color("#83964e"),7,4,.24)
 for valve in 5:
  var ray := basis.rotated(axis,phase+valve*TAU/5.0)
  var side := axis.cross(ray)
  var base := seat+ray*.00086+axis*.00072
  var scale := .92+.15*sin(phase+valve*1.93)
  var prior := PackedVector3Array()
  const ROWS := 24
  const COLS := 4
  for row in ROWS+1:
   var t := float(row)/ROWS
   var angle := t*TAU*(1.32+.19*sin(phase+valve*2.41))
   var radius := lerpf(.00412,.00116,t)*scale
   var center := base+ray*(.00412*scale-radius*cos(angle))+axis*(radius*sin(angle)+.0014*t)
   center += side*.00128*t*sin(phase+valve)
   var width := (.00024+.00101*pow(maxf(0.0,sin(PI*t)),.57))*scale
   var curved_side := (ray*cos(angle)-axis*sin(angle)).normalized()
   var band := PackedVector3Array()
   for col in COLS+1:
    var u := 2.0*col/COLS-1.0
    band.append(center+side*u*width+curved_side*u*u*width*.44)
   if row>0:
    var color := Color("#8dae56").lerp(Color("#c3cd80"),.32+.28*t+.091*sin(phase+valve))
    for col in COLS:
     var u0 := float(col)/COLS
     var u1 := float(col+1)/COLS
     var a := Vector2(u0,JEWELWEED_VALVE_UV)
     var b := Vector2(u1,JEWELWEED_VALVE_UV)
     Forms.leaf_triangle(surface,prior[col],band[col],prior[col+1],a,a,b,color)
     Forms.leaf_triangle(surface,prior[col+1],band[col],band[col+1],b,a,b,color)
   prior = band


static func _jewelweed_lip(surface: SurfaceTool, root: Vector3, tip: Vector3, face: Vector3,
                           width_axis: Vector3, orange: Color, side: float) -> void:
 var previous := PackedVector3Array()
 var last := -10.0
 for row in 14:
  var t := 1.0-pow(1.0-row/13.0,1.46)
  var center := root.lerp(tip,t)+face*width_axis.length()*.16*sin(PI*t)
  var closure := sqrt(1.0-pow(smoothstep(.64,1.0,t),2.0))
  var spread := lerpf(.145,1.0,smoothstep(.02,.46,t))*maxf(.032,closure)
  var band := PackedVector3Array()
  for column in 7:
   var u := column/3.0-1.0
   var ruffle := .094*sin(t*9.0+side*u*1.62)*u*u
   band.append(center+width_axis*u*spread*(1.0+ruffle)+face*width_axis.length()*.18*u*u)
  var end := -10.0-t
  if row>0:
   var tone := orange.lerp(Color("#e46f27"),t*.53)
   for column in 6:
    var west := column/6.0
    var east := (column+1)/6.0
    Forms.leaf_triangle(surface,previous[column],band[column],previous[column+1],
     Vector2(west,last),Vector2(west,end),Vector2(east,last),tone)
    Forms.leaf_triangle(surface,previous[column+1],band[column],band[column+1],
     Vector2(east,last),Vector2(west,end),Vector2(east,end),tone)
  previous = band
  last = end

static func _new_england_aster(surface: SurfaceTool, rng: RandomNumberGenerator, stage: int) -> PackedVector3Array:
 var nectar := PackedVector3Array()
 var phase := rng.randf_range(0.0,TAU)
 Forms.plant_roots(surface,Vector3.DOWN*.007,.020,.132,6,29,SOIL_TONE)
 for stem in 3:
  var direction := _radial(stem*2.399963+phase)
  var height := rng.randf_range(.61,.88)
  var foot := Vector3.DOWN*.008+direction*.019
  var top := Vector3.UP*height+direction*rng.randf_range(.094,.171)
  var elbow := foot.lerp(top,.47)-direction*.022
  var stalk := Color("#577342").lerp(Color("#745747"),rng.randf_range(.19,.53)+.11*stage)
  surface.set_uv2(Vector2(.5,ASTER_STEM_UV))
  Forms.tube(surface,[foot,elbow,top],[.0071,.0050,.0026],stalk,7,.97,.035)
  surface.set_uv2(Vector2(-1,-1))
  for rank in range(stage,10):
   var t := .103+rank*.077
   var joint := foot.lerp(elbow,t/.47) if t<.47 else elbow.lerp(top,(t-.47)/.53)
   var bearing := direction.rotated(Vector3.UP,rank*2.399963)
   var length := (.121-.062*t)*rng.randf_range(.87,1.15)
   var tint := Color("#496f3d").lerp(Color("#799654"),.24+.17*sin(rank*1.73+phase)+.075*stage)
   _aster_clasping_leaf(surface,joint,bearing,length,lerpf(.0066,.0033,t),tint)
  for rank in 3:
   var head := top+Vector3.UP*.007
   if rank>0:
    var bearing := direction.rotated(Vector3.UP,rank*2.399963+.52)
    var joint := elbow.lerp(top,.55+rank*.138)
    head = top+bearing*(.061+.017*rank)+Vector3.UP*(.046-rank*.034)
    var bend := joint.lerp(head,.62)+Vector3.UP*.008
    surface.set_uv2(Vector2(.5,ASTER_STEM_UV))
    Forms.tube(surface,[joint,bend,head-Vector3.UP*.006],[.0031,.0024,.0018],stalk,6,.96,.061)
    surface.set_uv2(Vector2(-1,-1))
   var size := rng.randf_range(.017,.025)
   var twist := phase+stem*.87+rank*1.79
   if stage==2 and ((rank+stem)%4)>=2:
    MeadowHeads.aster_seed_head(surface,head,size,twist)
   else:
    var older := (rank+stem)%4>=(3 if stage==0 else 2)
    var perch := MeadowHeads.aster_head(surface,head,size,twist,older)
    if not older:
     nectar.append(perch)
 return nectar

static func _flat_topped_white_aster(surface: SurfaceTool, rng: RandomNumberGenerator,
 stage: int) -> PackedVector3Array:
 var nectar := PackedVector3Array()
 var phase := rng.randf_range(0.0,TAU)
 var height := rng.randf_range(.83,1.21)
 var facing := _radial(phase)
 var base := Vector3.DOWN*.012
 var bend := Vector3.UP*height*.57+facing*.028
 var crown := Vector3.UP*height*.88+facing*rng.randf_range(.07,.13)
 var green := Color("#687d4c")
 Forms.plant_roots(surface,Vector3.ZERO,.019,.15,6,263+stage,SOIL_TONE)
 Forms.tube(surface,[base,bend,crown],[.0053,.0035,.0017],green,7)
 for rank in range(stage,12):
  var t := lerpf(.18,.86,rank/11.0)
  var joint := base.lerp(bend,t/.57) if t<.57 else bend.lerp(crown,(t-.57)/.31)
  var heading := _radial(phase+rank*2.399963)
  var length := lerpf(.152,.076,t)*rng.randf_range(.85,1.16)
  var tint := Color("#466e42").lerp(Color("#789758"),rng.randf_range(.19,.72)+.10*stage)
  var blade := PackedVector3Array()
  for sample in 8:
   var along := sample/7.0
   var droop := length*(.18*sin(PI*along)-.49*along*along)
   blade.append(joint+heading*length*along+Vector3.UP*droop)
  _ribbon(surface,blade,length*.113,heading.cross(Vector3.UP),tint)
 # Longer outer peduncles bring the little flower heads up to a common plane.
 for branch in 5:
  var heading := _radial(phase+branch*2.399963)
  var fork := crown.lerp(bend,.10+.12*branch)
  var radius := rng.randf_range(.061,.146)
  var joint := Vector3(crown.x,height-.025,crown.z)+heading*radius
  Forms.tube(surface,[fork,fork.lerp(joint,.55)-heading*.014,joint],[.0025,.0015,.0010],green,5)
  for rank in 4:
   var wing := _radial(phase+rank*PI*.5+branch*.93)
   var head := joint+wing*rng.randf_range(.012,.035)+Vector3.UP*rng.randf_range(.011,.036)
   Forms.tube(surface,[joint,head-Vector3.UP*.0032],[.00106,.00057],green,5)
   var size := rng.randf_range(.0078,.0106)
   var twist := phase+branch*.81+rank*1.21
   if stage==2 and (rank+branch)%4!=1:
    MeadowHeads.aster_seed_head(surface,head,size,twist,16)
   else:
    var rays := rng.randi_range(5,10)
    nectar.append(MeadowHeads.flat_topped_aster_head(surface,head,size,twist,rays))
 return nectar

static func _aster_clasping_leaf(surface: SurfaceTool, joint: Vector3, heading: Vector3,
                                 length: float, stem_radius: float, tint: Color) -> void:
 var side := heading.cross(Vector3.UP)
 var prior := PackedVector3Array()
 const ROWS := 10
 const COLS := 6
 for row in ROWS+1:
  var t := float(row)/ROWS
  var ear := 1.0-smoothstep(0.0,.23,t)
  var profile := .025+.975*pow(maxf(0.0,sin(PI*pow(t,1.12))),.68)
  var width := length*.133*profile+stem_radius*(1.12+.22*sin(t*22.0))*ear
  var center := joint+heading*(stem_radius*.89+length*t)+Vector3.UP*length*(.129*sin(PI*t)-.143*t*t)
  var band := PackedVector3Array()
  for i in COLS+1:
   var u := 2.0*i/COLS-1.0
   var span := absf(u)
   var wrap := stem_radius*1.42*ear*span*span
   var margin := width*(.081*sin(t*28.0+u*.71)+.055*sin(t*14.0))*span*span
   band.append(center+side*(u*width)-heading*wrap+Vector3.UP*(margin-span*span*width*.29))
  if row>0:
   var bottom := float(row-1)/ROWS
   for i in COLS:
    var left := float(i)/COLS
    var right := float(i+1)/COLS
    Forms.leaf_triangle(surface,prior[i],band[i],prior[i+1],
     Vector2(left,bottom),Vector2(left,t),Vector2(right,bottom),tint)
    Forms.leaf_triangle(surface,prior[i+1],band[i],band[i+1],
     Vector2(right,bottom),Vector2(left,t),Vector2(right,t),tint)
  prior = band

static func _dogwood(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.041,.203,7,173+variant,SOIL_TONE)
 for cane in 4+variant:
  var direction := _radial(cane*2.399963+variant*.72)
  var height := rng.randf_range(.53,.85)
  var reach := rng.randf_range(.26,.41)
  var joint := direction*reach*.34+Vector3.UP*height*.55
  var end := direction*reach+Vector3.UP*height
  var bark := Color("#713a3d").lerp(Color("#a74541"),rng.randf_range(.08,.62))
  Forms.tube(surface,[Vector3.DOWN*.009,joint,end],[.015,.009,.0046],bark,6)
  _dogwood_leaves(surface,rng,joint,end,direction,bark,variant,5)
  var out := direction.rotated(Vector3.UP,1.15 if cane%2==0 else -1.15)
  var start := joint.lerp(end,.17)
  var fork := start+out*.128+direction*.049+Vector3.UP*.19
  Forms.tube(surface,[start,start.lerp(fork,.60),fork],[.0060,.0046,.0026],bark.lightened(.10),5)
  _dogwood_leaves(surface,rng,start.lerp(fork,.36),fork,out,bark,variant,4)
  if variant==0 or cane%3==2:
   continue
  var cluster := end+Vector3.UP*.032
  Forms.tube(surface,[end,cluster],[.0027,.0018],bark,5)
  for fruit in 9:
   var outward := _radial(fruit*2.399963)
   var berry := cluster+outward*rng.randf_range(.011,.043)+Vector3.UP*rng.randf_range(.005,.022)
   Forms.tube(surface,[cluster,berry],[.0014,.0008],bark.lightened(.20),4)
   var size := rng.randf_range(.0046,.0068)
   Forms.cluster(surface,berry,Vector3(size,size*.91,size),fruit,Color("#dcd7b8").lightened(.13*cos(fruit)),7,3)

static func _dogwood_leaves(surface: SurfaceTool, rng: RandomNumberGenerator, root: Vector3, end: Vector3,
                            direction: Vector3, bark: Color, variant: int, count: int) -> void:
 for row in count:
  var t := (row+.18)/(count-.19)
  var node := root.lerp(end,t)
  var wing := direction.rotated(Vector3.UP,.68+row*1.18)
  for side: float in [-1.0,1.0]:
   var heading := wing*side
   var blade := node+heading*.024+Vector3.UP*.010
   var tip := blade+heading*rng.randf_range(.076,.127)+Vector3.UP*rng.randf_range(-.013,.044)
   Forms.tube(surface,[node,blade],[.0031,.0017],bark,4)
   var green := Color("#4b6f3b").lerp(Color("#789048"),rng.randf_range(.10,.79))
   if variant==2:
    green = green.lerp(Color("#996b55"),rng.randf_range(.13,.42))
   _ribbon(surface,[blade,blade.lerp(tip,.38)+Vector3.UP*.012,blade.lerp(tip,.73),tip],
    .036,heading.cross(Vector3.UP),green)

static func _spicebush(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.044,.21,6,771+variant,SOIL_TONE)
 var phase := rng.randf_range(0.0,TAU)
 var shoots := 4 if variant==1 else 3
 for shoot in shoots:
  var heading := _radial(phase+shoot*2.399963+rng.randf_range(-.28,.28))
  var base := heading*rng.randf_range(.021,.087)+Vector3.DOWN*.013
  var height := rng.randf_range(.88,1.34)+.23*variant
  var spread := rng.randf_range(.29,.53)*lerpf(1.24,.91,variant*.5)
  var arc := heading.cross(Vector3.UP)*rng.randf_range(-.084,.084)
  var elbow := base+heading*spread*.25+Vector3.UP*height*.48+arc
  var crown := base+heading*spread*.66+Vector3.UP*height*.78
  var tip := base+heading*spread+Vector3.UP*height
  var bark := Color("#4f4733").lerp(Color("#77714f"),rng.randf_range(.07,.63))
  Forms.tube(surface,[base,elbow,crown,tip],[.019,.012,.006,.0019],bark,7)
  _spicebush_twig(surface,rng,crown,tip,heading,variant,6)
  for fork in 3:
   var at := elbow.lerp(crown,(fork+.12)/3.0)
   var side := -1.0 if fork%2==0 else 1.0
   var outward := heading.rotated(Vector3.UP,side*rng.randf_range(.58,1.43))
   var reach := rng.randf_range(.23,.41)
   var bend := at+outward*reach*.59+Vector3.UP*reach*.53
   var finish := at+outward*reach+Vector3.UP*reach*rng.randf_range(.72,1.23)
   Forms.tube(surface,[at,bend],[.0069-.0011*fork,.0042],bark.lightened(.09),6)
   _spicebush_twig(surface,rng,bend,finish,outward,variant,5)
   if fork>0:
    var spray := outward.rotated(Vector3.UP,-side*rng.randf_range(.89,1.51))
    var sprig := bend+spray*rng.randf_range(.13,.22)+Vector3.UP*rng.randf_range(-.008,.072)
    _spicebush_twig(surface,rng,bend,sprig,spray,variant,4)

static func _spicebush_twig(surface: SurfaceTool, rng: RandomNumberGenerator, root: Vector3, tip: Vector3,
                           heading: Vector3, variant: int, buds: int) -> void:
 var bend := root.lerp(tip,.46)+Vector3.UP*.012
 var stem := Color("#746f48")
 Forms.tube(surface,[root,bend,tip],[.0041,.0026,.00125],stem,5)
 for leaf in buds:
  var t := (leaf+.23)/(buds-.54)
  var node := root.lerp(bend,t/.46) if t<.46 else bend.lerp(tip,(t-.46)/.54)
  var side := -1.0 if leaf%2==0 else 1.0
  var forward := heading.rotated(Vector3.UP,side*rng.randf_range(.67,1.49))
  var start := node+forward*rng.randf_range(.009,.017)+Vector3.UP*.004
  var span := rng.randf_range(.081,.153)*lerpf(1.0,.67,smoothstep(.72,1.0,t))
  var end := start+forward*span+Vector3.UP*span*rng.randf_range(-.36,.44)
  var across := forward.cross(Vector3.UP).rotated(forward,rng.randf_range(-.39,.42))
  var green := Color("#3b5e32").lerp(Color("#748e43"),rng.randf_range(.08,.78))
  Forms.tube(surface,[node,start],[.0015,.00085],stem.lightened(.10),4)
  _outline_leaf(surface,SPICEBUSH_LEAF,start,end,across*span*.224,span*.069,green)
  if variant==0 or leaf>=buds-2 or rng.randf()>(.47 if variant==1 else .27):
   continue
  # The short fruit stalk grows out of the same node as the leaf petiole.
  var fruit := node+forward*rng.randf_range(.012,.023)-Vector3.UP*rng.randf_range(.009,.019)
  Forms.tube(surface,[node,fruit],[.00124,.00071],stem,4)
  var size := rng.randf_range(.0039,.0053)
  var tint := Color("#aa3329").lerp(Color("#c7482a"),rng.randf_range(.05,.82))
  if variant==2:
   tint = tint.lerp(Color("#9e8841"),rng.randf_range(.52,.94))
  surface.set_uv2(Vector2(0,-2))
  Forms.cluster(surface,fruit,Vector3(size,size*1.58,size*.94),t*13.0,tint,8,5)
  surface.set_uv2(Vector2(-1,-1))

static func _black_chokeberry(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.055,.177,7,811+variant,SOIL_TONE)
 var phase := rng.randf_range(0.0,TAU)
 for cane in 7+variant:
  var heading := _radial(phase+cane*2.39996+rng.randf_range(-.30,.30))
  var base := heading*rng.randf_range(.024,.135)+Vector3.DOWN*.017
  var outer := cane%3!=0
  var lift := rng.randf_range(.59,.86)+.10*variant+(.21 if not outer else 0.0)
  var reach := rng.randf_range(.28,.49) if outer else rng.randf_range(.13,.26)
  var curve := heading.cross(Vector3.UP)*rng.randf_range(-.066,.068)
  var elbow := base+heading*reach*.26+Vector3.UP*lift*.30+curve
  var crown := base+heading*reach*.67+Vector3.UP*lift*.70+curve*.58
  var tip := base+heading*reach+Vector3.UP*lift
  var bark := Color("#493f37").lerp(Color("#75644d"),rng.randf_range(.14,.65))
  var autumn := .0
  if variant==2:
   autumn = rng.randf_range(.48,1.0) if outer else rng.randf_range(.03,.28)
  Forms.tube(surface,[base,elbow,crown],[.011,.007,.0038],bark,6)
  _chokeberry_twig(surface,rng,crown,tip,heading,8,autumn)
  if variant>0 and cane%2==0:
   _chokeberry_fruit(surface,rng,tip,heading,variant)
  for fork in 4:
   var at := elbow.lerp(crown,(fork+.34)/4.0)
   var side := -1.0 if (fork+cane)%2==0 else 1.0
   var outward := heading.rotated(Vector3.UP,side*rng.randf_range(.66,1.33))
   var span := rng.randf_range(.16,.30)
   var end := at+outward*span+Vector3.UP*span*rng.randf_range(.50,1.03)
   _chokeberry_twig(surface,rng,at,end,outward,6,autumn)
   var spray := outward.rotated(Vector3.UP,-side*rng.randf_range(.95,1.65))
   var joint := at.lerp(end,.49)+Vector3.UP*.013
   var spur := joint+spray*rng.randf_range(.105,.177)+Vector3.UP*rng.randf_range(.058,.138)
   _chokeberry_twig(surface,rng,joint,spur,spray,5,autumn*.88)
   if variant>0 and (cane+fork)%4==0:
    _chokeberry_fruit(surface,rng,end,outward,variant)

static func _chokeberry_twig(surface: SurfaceTool, rng: RandomNumberGenerator, root: Vector3, tip: Vector3,
 heading: Vector3, count: int, autumn: float) -> void:
 var bend := root.lerp(tip,.48)+Vector3.UP*.021
 var stem := Color("#756147").lerp(Color("#824337"),autumn)
 Forms.tube(surface,[root,bend,tip],[.0038,.0023,.00105],stem,5)
 for leaf in count:
  var t := (leaf+.32)/count
  var node := root.lerp(bend,t/.48) if t<.48 else bend.lerp(tip,(t-.48)/.52)
  var side := -1.0 if leaf%2==0 else 1.0
  var bearing := heading.rotated(Vector3.UP,side*rng.randf_range(.57,1.61))
  var foot := node+bearing*rng.randf_range(.006,.012)+Vector3.UP*.0025
  var span := rng.randf_range(.051,.089)*lerpf(1.0,.68,smoothstep(.62,1.0,t))
  var end := foot+bearing*span+Vector3.UP*span*rng.randf_range(-.62,.75)
  var across := bearing.cross(Vector3.UP).rotated(bearing,rng.randf_range(-.76,.84))
  var green := Color("#34502b").lerp(Color("#748b43"),rng.randf_range(.10,.82))
  var blush := Color("#8e3538").lerp(Color("#b36636"),rng.randf_range(.08,.72))
  var tint := green.lerp(blush,smoothstep(.18,.86,autumn*rng.randf_range(.58,1.41)))
  Forms.tube(surface,[node,foot],[.00123,.00068],stem,4)
  _outline_leaf(surface,CHOKEBERRY_LEAF,foot,end,across*span*.255,span*.059,tint,span>=.070)

static func _chokeberry_fruit(surface: SurfaceTool, rng: RandomNumberGenerator, tip: Vector3,
 heading: Vector3, variant: int) -> void:
 var stalk := Color("#884f45")
 var fork := tip+heading*.027+Vector3.UP*.021
 Forms.tube(surface,[tip,fork],[.00115,.00081],stalk,4)
 var phase := rng.randf_range(0.0,TAU)
 for fruit in rng.randi_range(4,7):
  var ray := _radial(phase+fruit*2.39996+rng.randf_range(-.15,.15))
  var reach := rng.randf_range(.009,.033)
  var joint := fork+ray*reach*.43+Vector3.UP*rng.randf_range(.008,.021)
  var center := fork+ray*reach+Vector3.UP*rng.randf_range(-.014,.014)
  var size := rng.randf_range(.0041,.0064)
  var axis := joint.direction_to(center)
  Forms.tube(surface,[fork,joint,center-axis*size*.78],[.00072,.00052,.00042],stalk,4)
  var tone := Color("#252037").lerp(Color("#514157"),rng.randf_range(.08,.67))
  if variant==1:
   tone = tone.lerp(Color("#79474d"),rng.randf_range(.12,.66))
  surface.set_uv2(Vector2(0,-2))
  Forms.cluster(surface,center,Vector3(size,size*.94,size),fruit*.56,tone,9,6,.24)
  surface.set_uv2(Vector2(-1,-1))
  var eye := center+axis*size
  var side := ray.cross(axis).normalized()*size*.36
  for lobe in 5:
   var lobe_angle := lobe*TAU/5
   Forms.triangle(surface,eye,eye+side.rotated(axis,lobe_angle)-axis*size*.12,
    eye+side.rotated(axis,lobe_angle+.56)*.53-axis*size*.074,Color("#211b22"))

static func _strawberry(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0,TAU)
 var crown := Vector3.UP*.005
 Forms.plant_roots(surface,crown,.012,.083,5,106+variant,SOIL_TONE)
 _strawberry_rosette(surface,rng,crown,phase,6,1.0)
 for runner in (2 if variant==0 else 1):
  var heading := _radial(phase+1.3+runner*2.58)
  var across := heading.cross(Vector3.UP)
  var reach := rng.randf_range(.247,.349)
  var knee := crown+heading*reach*.48+across*.020+Vector3.UP*.009
  var tip := crown+heading*reach+across*rng.randf_range(-.028,.013)-Vector3.UP*.001
  var red := Color("#97564c")
  Forms.tube(surface,[crown,knee,tip],[.00140,.00103,.00086],red,5)
  Forms.cluster(surface,knee+Vector3.UP*.00035,Vector3(.00152,.00110,.00152),0,STRAWBERRY_NODE,7,4,0)
  Forms.cluster(surface,tip+Vector3.UP*.0013,Vector3(.0032,.0024,.0032),0,STRAWBERRY_NODE,8,4,0)
  _strawberry_hairs(surface,crown,knee,.00122,.00155,5,phase)
  Forms.plant_roots(surface,tip,.0055,.040,5,89+runner,SOIL_TONE)
  _strawberry_rosette(surface,rng,tip,phase+.59+runner,4,.49+.11*runner)
  if variant==0 and runner==0:
   # The first rooted node can send another runner past its own leaves.
   var follow := heading.rotated(Vector3.UP,-.43)
   var daughter := tip+follow*.106+across*.017
   Forms.tube(surface,[tip,tip.lerp(daughter,.51)+Vector3.UP*.010,daughter],
    [.00086,.00071,.00055],red,5)
   Forms.cluster(surface,daughter+Vector3.UP*.0010,Vector3(.0023,.0018,.0023),0,STRAWBERRY_NODE,7,4,0)
   Forms.plant_roots(surface,daughter,.0038,.024,4,109,SOIL_TONE)
   _strawberry_rosette(surface,rng,daughter,phase+2.8,3,.32)
 if variant!=0:
  _strawberry_cyme(surface,rng,crown,_radial(phase-.84),variant==2)

static func _strawberry_rosette(surface: SurfaceTool, rng: RandomNumberGenerator, crown: Vector3,
 phase: float, count: int, scale_factor: float) -> void:
 for leaf in count:
  var heading := _radial(phase+leaf*2.399963+rng.randf_range(-.24,.24))
  var span := rng.randf_range(.045,.068)*scale_factor
  var rise := rng.randf_range(.76,1.77)*span
  var joint := crown+heading*span*rng.randf_range(.78,1.26)+Vector3.UP*rise
  var knee := crown.lerp(joint,.55)-heading*.010*scale_factor+Vector3.UP*.003
  var green := Color("#315d36").lerp(Color("#639052"),rng.randf_range(.12,.67))
  var stalk := Color("#748250").lerp(Color("#8a7451"),rng.randf_range(.08,.67))
  Forms.tube(surface,[crown,knee,joint],[.0020*scale_factor,.00164*scale_factor,.00103*scale_factor],stalk,6)
  _strawberry_hairs(surface,crown,knee,.00181*scale_factor,.0021*scale_factor,8,leaf*2.37)
  _strawberry_hairs(surface,knee,joint,.00134*scale_factor,.0017*scale_factor,7,leaf*1.63)
  for side: float in [-1.0,1.0]:
   var flank := heading.rotated(Vector3.UP,side*1.15)
   var bract := crown+flank*.0030*scale_factor+Vector3.UP*.0056*scale_factor
   Forms.leaflet(surface,crown,bract,flank.cross(Vector3.UP),.00095*scale_factor,
    .00044*scale_factor,stalk.lightened(.15))
  for leaflet: float in [-1.0,0.0,1.0]:
   var central := leaflet==0.0
   var direction := heading.rotated(Vector3.UP,leaflet*rng.randf_range(.94,1.23))
   var heel := joint+direction*span*(.107 if central else .046)
   var tip := heel+direction*span*(1.0 if central else .83)+Vector3.UP*span*rng.randf_range(-.14,.17)
   var across := direction.cross(Vector3.UP)
   Forms.tube(surface,[joint,heel],[.00095*scale_factor,.00074*scale_factor],stalk.lightened(.11),4)
   _outline_leaf(surface,STRAWBERRY_LEAF,heel,tip,across*span*(.302 if central else .278),
    span*.072,green.lightened(.065*leaflet),false)

static func _strawberry_hairs(surface: SurfaceTool, base: Vector3, tip: Vector3, radius: float,
 length: float, count: int, phase: float) -> void:
 var axis := (tip-base).normalized()
 var across := axis.cross(Vector3.RIGHT).normalized()
 for hair in count:
  var radial := across.rotated(axis,phase+hair*2.399963)
  var along := (hair+.43)/count
  var foot := base.lerp(tip,along)+radial*radius*lerpf(1.0,.79,along)
  var width := axis.cross(radial)*length*.065
  var end := foot+radial*length*(.72+.29*sin(hair*2.9))+axis*length*.28
  Forms.triangle(surface,foot-width,foot+width,end,Color("#a8a485"))

static func _strawberry_cyme(surface: SurfaceTool, rng: RandomNumberGenerator, crown: Vector3,
 heading: Vector3, fruiting: bool) -> void:
 var stem := Color("#718252")
 for stalk in 2:
  var out := heading.rotated(Vector3.UP,stalk*2.24)
  var base := crown+out*.004
  var arch := base+out*rng.randf_range(.053,.074)+Vector3.UP*rng.randf_range(.061,.087)
  var knee := base.lerp(arch,.45)+Vector3.UP*.007
  Forms.tube(surface,[base,knee,arch],[.0017,.00124,.00099],stem,6)
  _strawberry_hairs(surface,base,knee,.00148,.00176,8,stalk)
  _strawberry_hairs(surface,knee,arch,.00112,.00162,6,stalk+.6)
  for branch in (2 if stalk==0 or not fruiting else 1):
   var spread := out.rotated(Vector3.UP,float(branch*2-1)*.60)
   var end := arch+spread*rng.randf_range(.022,.037)+Vector3.UP*(rng.randf_range(.004,.012) if not fruiting else -.030)
   var bend := arch.lerp(end,.58)+Vector3.UP*.007
   var face := (end-bend+Vector3.UP*(-.009 if fruiting else .018)).normalized()
   Forms.tube(surface,[arch,bend,end],[.00098,.00077,.00062],stem,5)
   _strawberry_hairs(surface,bend,end,.00071,.00116,5,branch*1.9)
   if fruiting:
    var is_ripe := branch==0
    var radius := rng.randf_range(.0065,.0094)*(.88 if not is_ripe else 1.0)
    _strawberry_calyx(surface,end,face,spread,radius,.76 if is_ripe else .91)
    _strawberry_fruit(surface,end,face,spread,radius,rng.randf_range(.92,1.11),is_ripe)
   else:
    var size := rng.randf_range(.0078,.0116)*(1.0 if branch==0 else .90)
    _strawberry_calyx(surface,end,face,spread,size,.13)
    _strawberry_flower(surface,end+face*.0011,face,spread,size)

static func _strawberry_calyx(surface: SurfaceTool, center: Vector3, face: Vector3, heading: Vector3,
 size: float, clasp: float) -> void:
 var across := heading.cross(face).normalized()
 for sepal in 5:
  var ray := across.rotated(face,TAU*sepal/5.0+.52)
  var start := center+ray*size*.12
  var shoulder := start+ray*size*.41+face*size*clasp*.41
  var point := start+ray*size*.62+face*size*clasp
  var width := face.cross(ray)*size*.14
  Forms.triangle(surface,start,shoulder-width,point,Color("#627948"))
  Forms.triangle(surface,start,point,shoulder+width,Color("#527140"))
  var outer := ray.rotated(face,PI/5.0)
  var heel := center+outer*size*.15
  var middle := heel+outer*size*.27
  var tip := heel+outer*size*.45+face*size*clasp*.38
  var edge := face.cross(outer)*size*.062
  Forms.triangle(surface,heel,middle-edge,tip,Color("#526c40"))
  Forms.triangle(surface,heel,tip,middle+edge,Color("#637449"))

static func _strawberry_flower(surface: SurfaceTool, center: Vector3, face: Vector3,
 heading: Vector3, size: float) -> void:
 const PETAL := [Vector2(0,.13),Vector2(-.241,.37),Vector2(-.340,.62),Vector2(-.285,.84),
  Vector2(-.162,.962),Vector2(0,1),Vector2(.167,.97),Vector2(.287,.852),
  Vector2(.339,.65),Vector2(.264,.42)]
 var across := heading.cross(face).normalized()
 for petal in 5:
  var ray := across.rotated(face,petal*TAU/5.0)
  var side := face.cross(ray)
  var ridge := center+size*(ray*.60+face*.091)
  var lift := .17+.076*sin(petal*2.017)
  for edge in PETAL.size():
   var from: Vector2 = PETAL[edge]
   var to: Vector2 = PETAL[(edge+1)%PETAL.size()]
   var a := center+size*(ray*from.y+side*from.x+face*from.y*lift)
   var b := center+size*(ray*to.y+side*to.x+face*to.y*lift)
   Forms.triangle(surface,ridge,b,a,STRAWBERRY_PETAL)
 Forms.cluster(surface,center+face*size*.12,Vector3(.19,.15,.19)*size,.59,Color("#b8a747"),10,5,.12)
 for part in 22:
  var ray := across.rotated(face,TAU*part/22.0)
  var foot := center+ray*size*.115+face*size*.046
  var head := center+ray*size*(.241+.046*(part%2))+face*size*(.191+.064*(part%3))
  Forms.tube(surface,[foot,head],[size*.011,size*.008],Color("#ded5a9"),4)
  Forms.cluster(surface,head,Vector3(.032,.023,.029)*size,part,Color("#dab350"),6,3,.14)
 for pistil in 14:
  var ray := across.rotated(face,pistil*2.399963)
  var foot := center+ray*size*.127*sqrt(pistil/14.0)+face*size*.219
  Forms.tube(surface,[foot,foot+face*size*.058+ray*size*.018],[size*.009,size*.007],
   Color("#c5ba55"),4)

static func _strawberry_fruit(surface: SurfaceTool, stalk: Vector3, axis: Vector3, heading: Vector3,
 radius: float, fullness: float, ripe: bool) -> void:
 const SIDES := 12
 var across := heading.cross(axis).normalized()
 var profile := [Vector2(.31,.04),Vector2(.72,.23),Vector2(.97,.55),Vector2(1.0,.90),
  Vector2(.88,1.20),Vector2(.65,1.48),Vector2(.34,1.68)]
 var rings: Array[PackedVector3Array] = []
 for row in profile.size():
  var station: Vector2 = profile[row]
  var ring := PackedVector3Array()
  for side in SIDES:
   var angle := TAU*(side+.43*row)/SIDES
   var swell := 1.0+.034*sin(angle*3.0+row*.32)
   ring.append(stalk+radius*(across.rotated(axis,angle)*station.x*swell+axis*station.y*fullness))
  rings.append(ring)
 var skin := Color("#c03b32") if ripe else Color("#bbbd78")
 var seed := Color("#ad734c") if ripe else Color("#939350")
 surface.set_uv2(Vector2(0,STRAWBERRY_FRUIT_UV))
 for side in SIDES:
  var next := (side+1)%SIDES
  Forms.triangle(surface,stalk,rings[0][side],rings[0][next],skin)
  Forms.triangle(surface,rings[-1][side],stalk+axis*radius*1.76*fullness,rings[-1][next],skin)
 for row in range(1,rings.size()):
  for side in SIDES:
   var next := (side+1)%SIDES
   var panel := [rings[row-1][side],rings[row][side],rings[row][next],rings[row-1][next]]
   var mid: Vector3 = (panel[0]+panel[1]+panel[2]+panel[3])*.25
   var radial := (mid-stalk).slide(axis).normalized()
   var along := (axis+radial*((2.5-row)*.21)).normalized()
   var face := along.cross(axis.cross(radial)).normalized()
   var pit := mid+face*radius*.083
   var rim := PackedVector3Array()
   var border := PackedVector3Array()
   for edge in 4:
    var a: Vector3 = panel[edge]
    var b: Vector3 = panel[(edge+1)%4]
    border.append(a)
    border.append(a.lerp(b,.5))
    rim.append(mid.lerp(a,.47)+face*radius*.017)
    rim.append(mid.lerp(a.lerp(b,.5),.69)+face*radius*.019)
   var blush := skin.lightened(.025*sin(side*2.46+row*1.32))
   if not ripe:
    blush = blush.lerp(Color("#d28566"),float(row)*.051+.047*sin(side))
   surface.set_uv2(Vector2(0,STRAWBERRY_FRUIT_UV))
   for edge in 8:
    var to := (edge+1)%8
    Forms.triangle(surface,border[edge],border[to],rim[edge],blush)
    Forms.triangle(surface,rim[edge],border[to],rim[to],blush)
   surface.set_uv2(Vector2(1,STRAWBERRY_FRUIT_UV))
   for edge in 8:
    Forms.triangle(surface,rim[edge],rim[(edge+1)%8],pit,blush.darkened(.10))
   surface.set_uv2(Vector2(2,STRAWBERRY_FRUIT_UV))
   var seed_face := -face
   var width := along.cross(seed_face)*radius*.056
   var ridge := pit+seed_face*radius*.038
   var tip := pit+along*radius*.100
   var heel := pit-along*radius*.076
   Forms.triangle(surface,tip,pit-width,ridge,seed)
   Forms.triangle(surface,tip,ridge,pit+width,seed.lightened(.07))
   Forms.triangle(surface,heel,ridge,pit-width,seed.darkened(.09))
   Forms.triangle(surface,heel,pit+width,ridge,seed.darkened(.04))
 surface.set_uv2(Vector2(-1,-1))

static func _partridgeberry(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0,TAU)
 # Two unconnected rooted stocks let the mat show both flower morphs.
 for stock in 2:
  var outward := _radial(phase+stock*PI)
  var base := outward*.052+Vector3.UP*.0035
  for stem in 3:
   var direction := outward.rotated(Vector3.UP,(stem-1.0)*1.47+rng.randf_range(-.24,.24))
   var side := direction.cross(Vector3.UP)
   var reach := rng.randf_range(.139,.208)
   var arc := rng.randf_range(-.040,.047)
   var path := PackedVector3Array([base])
   var radii := PackedFloat32Array([.00136])
   var nodes := rng.randi_range(7,9)
   for node in nodes:
    var along := (node+1.0)/nodes
    path.append(base+direction*reach*along+side*arc*sin(PI*along)+Vector3.UP*(.0028+.0030*sin(node*1.74+stem)))
    radii.append(lerpf(.00128,.00063,along))
   Forms.tube(surface,path,radii,Color("#68664a"),6,1.0,.08)
   for node in range(1,path.size()):
    var joint := path[node]
    var tangent := (path[node]-path[node-1]).slide(Vector3.UP).normalized()
    var leaf_size := lerpf(1.0,.71,smoothstep(.64,1.0,float(node)/nodes))
    _partridgeberry_leaf_pair(surface,rng,joint,tangent,leaf_size)
    if node%2==1 and node!=nodes:
     _partridgeberry_roots(surface,joint,tangent,stem+node)
    if node==4 and stem!=1:
     var fork := tangent.rotated(Vector3.UP,-.84 if stem==2 else .84)
     var branch := joint+fork*.023+Vector3.UP*.007
     var tip := branch+fork*.024-Vector3.UP*.002
     Forms.tube(surface,[joint,branch,tip],[.00097,.00079,.00056],Color("#6a694a"),5)
     _partridgeberry_leaf_pair(surface,rng,branch,fork,.86)
     _partridgeberry_leaf_pair(surface,rng,tip,fork,.67)
     if variant>0 and stem==2:
      _partridgeberry_tip(surface,rng,tip,fork,variant,stock==0)
   if variant>0:
    _partridgeberry_tip(surface,rng,path[-1],direction,variant,stock==0)

static func _partridgeberry_leaf_pair(surface: SurfaceTool, rng: RandomNumberGenerator,
 joint: Vector3, tangent: Vector3, scale_factor: float) -> void:
 var across := tangent.cross(Vector3.UP).rotated(Vector3.UP,rng.randf_range(-.20,.20))
 for sign_value: float in [-1.0,1.0]:
  var out := across*sign_value
  var length := rng.randf_range(.0125,.0205)*scale_factor
  var heel := joint+out*rng.randf_range(.0021,.0036)+Vector3.UP*.0014
  var tip := heel+out*length+Vector3.UP*rng.randf_range(.0005,.0075)
  var tint := Color("#234739").lerp(Color("#5c7845"),rng.randf_range(.10,.68))
  Forms.tube(surface,[joint,heel+out*length*.074],[.00072,.00050],Color("#748256"),4)
  _outline_leaf(surface,PARTRIDGEBERRY_LEAF,heel,tip,out.cross(Vector3.UP)*length*rng.randf_range(.43,.55),
   length*.088,tint)

static func _partridgeberry_roots(surface: SurfaceTool, joint: Vector3, tangent: Vector3, phase: int) -> void:
 var across := tangent.cross(Vector3.UP)
 for root: float in [-1.0,1.0]:
  var bend := joint+across*root*.0029-Vector3.UP*.0044
  var tip := bend+across*root*.0045+tangent*.003*cos(phase)-Vector3.UP*.010
  Forms.tube(surface,[joint,bend,tip],[.00065,.00046,.00024],PARTRIDGEBERRY_ROOT,5)

static func _partridgeberry_tip(surface: SurfaceTool, rng: RandomNumberGenerator, node: Vector3,
 heading: Vector3, variant: int, high_style: bool) -> void:
 var across := heading.cross(Vector3.UP)
 var base := node+heading*.004+Vector3.UP*.005
 Forms.tube(surface,[node,base],[.00088,.00066],Color("#738354"),5)
 if variant==2:
  _partridgeberry_fruit(surface,base,heading,rng.randf_range(.0046,.0058))
  return
 var ovary := base+Vector3.UP*.00064
 Forms.cluster(surface,ovary,Vector3(.00180,.00136,.00242),0,Color("#839260"),10,5,.13)
 for side: float in [-1.0,1.0]:
  var axis := (Vector3.UP+across*side*rng.randf_range(.47,.66)+heading*.16).normalized()
  var neck := ovary+across*.00157*side+Vector3.UP*.00049
  var length := rng.randf_range(.0066,.0086)
  _partridgeberry_flower(surface,neck,axis,heading,length,rng.randf_range(.28,.78),high_style)

static func _partridgeberry_flower(surface: SurfaceTool, base: Vector3, axis: Vector3, heading: Vector3,
 length: float, blush: float, high_style: bool) -> void:
 const SIDES := 16
 var across := heading.cross(axis).normalized()
 var petal := Color("#e1decc")
 var outer := petal.lerp(Color("#d1a19f"),blush)
 var morph := 1.0 if high_style else -1.0
 var profile := [Vector2(.135,0),Vector2(.154,.25),Vector2(.197,.62),Vector2(.279,.94),
  Vector2(.234,1.0),Vector2(.174,.79),Vector2(.106,.33)]
 var rings: Array[PackedVector3Array] = []
 for row in profile.size():
  var sample: Vector2 = profile[row]
  var ring := PackedVector3Array()
  for edge in SIDES:
   var angle := TAU*edge/SIDES
   var radial := across.rotated(axis,angle)
   var flare := cos(4.0*angle) if row in [3,4] else 0.0
   ring.append(base+length*(radial*(sample.x+.016*flare)+axis*(sample.y+.028*flare)))
  rings.append(ring)
 surface.set_uv2(Vector2(morph,PARTRIDGEBERRY_FLOWER_UV))
 for edge in SIDES:
  var next := (edge+1)%SIDES
  for row in range(1,rings.size()):
   var color := outer.lerp(petal,float(row)*.20) if row<5 else petal.darkened(.08+.07*(row-4))
   Forms.triangle(surface,rings[row-1][edge],rings[row][edge],rings[row-1][next],color)
   Forms.triangle(surface,rings[row-1][next],rings[row][edge],rings[row][next],color)
  Forms.triangle(surface,rings[-1][edge],base+axis*length*.26,rings[-1][next],Color("#a6a572"))
 for lobe in 4:
  var out := across.rotated(axis,TAU*lobe/4.0)
  var width := axis.cross(out)*length
  var heel := rings[3][lobe*4]
  var shape: Array[PackedVector3Array] = []
  var initial := PackedVector3Array()
  for column in 5:
   initial.append(rings[3][posmod(lobe*4+column-2,SIDES)])
  shape.append(initial)
  # Carry the corolla rim into four broad lobes that curl back at their ends.
  var silhouette := [Vector2(.17,.20),Vector2(.18,.39),Vector2(.12,.54),Vector2(.016,.63)]
  for row in silhouette.size():
   var section: Vector2 = silhouette[row]
   var splay := section.y/.63
   var previous := shape[-1]
   var next := PackedVector3Array()
   for column in 5:
    var edge := .5*column-1.0
    var crown := (.037+.019*sin(lobe*1.41))*(1.0-edge*edge)
    var lift := .11*sin(splay*PI)-.18*splay*splay+crown
    next.append(heel+length*(out*section.y+axis*lift)+width*edge*section.x)
   for column in 4:
    Forms.triangle(surface,previous[column],next[column+1],next[column],petal)
    Forms.triangle(surface,previous[column],previous[column+1],next[column+1],petal)
   shape.append(next)
  # Attach the short hairs to the inner petal surface.
  for hair in 25:
   var track := .12+3.69*(hair+.4)/25.0
   var lane := .13+3.74*fposmod(hair*.61803398875,.99)
   var row := floori(track)
   var column := floori(lane)
   var foot := shape[row][column].lerp(shape[row][column+1],lane-column)
   var far := shape[row+1][column].lerp(shape[row+1][column+1],lane-column)
   foot = foot.lerp(far,track-row)+axis*.00006
   var tuft := foot+axis*length*(.042+.034*cos(hair*2.4))+out*length*.048
   var edge := width*.0083
   Forms.triangle(surface,foot-edge,foot+edge,tuft,Color("#f4f1e6"))
 for hair in SIDES:
  var radial := across.rotated(axis,TAU*hair/SIDES)
  var foot := rings[4][hair].lerp(rings[5][hair],.45)
  var edge := axis.cross(radial)*length*.011
  var tip := foot+length*(axis*.16-radial*.080)
  Forms.triangle(surface,foot-edge,foot+edge,tip,Color("#e8e3cd"))
 surface.set_uv2(Vector2(-1,-1))
 var style_height := 1.31 if high_style else .72
 var stamen_height := .74 if high_style else 1.14
 var style := base+axis*length*style_height
 Forms.tube(surface,[base+axis*length*.27,style],[length*.012,length*.009],Color("#ddd3aa"),5)
 for part in 4:
  var ray := across.rotated(axis,TAU*(part+.5)/4.0)
  var stigma := style+length*(ray*.070+axis*.036)
  Forms.tube(surface,[style,stigma],[length*.012,length*.009],Color("#dcd3a4"),4)
  var filament := base+length*(axis*.67+ray*.164)
  var anther := base+length*(axis*stamen_height+ray*.131)
  Forms.tube(surface,[filament,anther],[length*.012,length*.009],Color("#f0ead8"),4)
  Forms.cluster(surface,anther,Vector3(.024,.032,.025)*length,part,Color("#bca875"),6,3,.07)

static func _partridgeberry_fruit(surface: SurfaceTool, base: Vector3, heading: Vector3, radius: float) -> void:
 const SIDES := 24
 const BANDS := 19
 var across := heading.cross(Vector3.UP)
 var center := base+Vector3.UP*radius*.67
 var skin := Color("#b93529")
 var shade := Color("#713426")
 var previous := PackedVector3Array()
 var previous_depth := PackedFloat32Array()
 surface.set_uv2(Vector2(0,PARTRIDGEBERRY_FRUIT_UV))
 for band in range(1,BANDS):
  var latitude := PI*(1.0-float(band)/BANDS)
  var height := cos(latitude)*.79
  var spread := sin(latitude)
  var ring := PackedVector3Array()
  var depth := PackedFloat32Array()
  for edge in SIDES:
   var angle := TAU*edge/SIDES
   var x := cos(angle)*spread
   var z := sin(angle)*spread*.89
   # Two fused flowers leave separate concavities in the same fruit body.
   var distance := Vector2(absf(x)-.315,z).length()
   var recess := (1.0-smoothstep(.027,.214,distance))*smoothstep(.46,.73,height)
   ring.append(center+radius*(across*x+heading*z+Vector3.UP*(height-.186*recess)))
   depth.append(recess)
  for edge in SIDES:
   var next := (edge+1)%SIDES
   if band==1:
    Forms.triangle(surface,center-Vector3.UP*radius*.79,ring[edge],ring[next],skin)
   else:
    var stain := maxf(depth[edge],previous_depth[next])
    var color := skin.lerp(shade,stain*.81)
    Forms.triangle(surface,previous[edge],ring[edge],ring[next],color)
    Forms.triangle(surface,previous[edge],ring[next],previous[next],color)
  previous = ring
  previous_depth = depth
 for edge in SIDES:
  Forms.triangle(surface,previous[edge],center+Vector3.UP*radius*.79,previous[(edge+1)%SIDES],skin)
 for sign_value: float in [-1.0,1.0]:
  var scar := center+radius*(across*.315*sign_value+Vector3.UP*.566)
  surface.set_uv2(Vector2(sign_value,PARTRIDGEBERRY_FRUIT_UV))
  for part in 4:
   var ray := across.rotated(Vector3.UP,TAU*(part+.5)/4.0)
   var side := ray.cross(Vector3.UP)*radius*.034
   var foot := scar+ray*radius*.129+Vector3.UP*radius*.078
   var tip := scar+ray*radius*.036+Vector3.UP*radius*.035
   Forms.triangle(surface,foot-side,foot+side,tip,shade)
 surface.set_uv2(Vector2(-1,-1))

static func _watershield(surface: SurfaceTool, rng: RandomNumberGenerator, stage: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var root := Vector3.DOWN*WATERSHIELD_STEM_DEPTH
 var leader := _radial(phase)*.067+Vector3.DOWN*.31
 var joint := root.lerp(leader,.48)+_radial(phase-1.0)*.029
 var stem := Color("#784a43")
 Forms.tube(surface,[root,joint,leader],[.0043,.0035,.0026],stem.darkened(.11),7)
 for leaf in 5+stage:
  var heading := _radial(phase+leaf*2.399963)
  var hub := heading*rng.randf_range(.086,.219)+Vector3.UP*rng.randf_range(.009,.015)
  var base := joint.lerp(leader,.13+.12*leaf)
  var arc := base.lerp(hub,.46)+heading*.026+Vector3.DOWN*.026
  Forms.tube(surface,[base,arc,hub-Vector3.UP*.003,hub],[.0028,.0022,.0014,.0013],stem,6)
  var radius := rng.randf_range(.043,.066)
  var pigment := Color("#466343").lerp(Color("#71834a"),rng.randf_range(.09,.65))
  if leaf==0 and stage!=1:
   pigment = Color("#796a46").lerp(Color("#856854"),stage*.32)
  _watershield_blade(surface,hub,heading.rotated(Vector3.UP,rng.randf_range(-.77,.77)),radius,pigment,phase+leaf)

 var heading := _radial(phase+.69)
 var seat := heading*.081+Vector3.UP*(.051 if stage==0 else .069)
 if stage==2:
  seat.y = -.052
 Forms.tube(surface,[leader,leader.lerp(seat,.56)+heading*.011,seat],[.0033,.0025,.0019],
  stem.lightened(.05),7)
 if stage==2:
  for fruit in 8:
   var radial := _radial(phase+fruit*2.399963)
   var tip := seat+radial*(.003+(.0015 if fruit%2==0 else .0))+Vector3.UP*(.003+.0015*sin(fruit))
   Forms.cluster(surface,tip,Vector3(.00165,.00365,.0018),phase+fruit,Color("#584044"),6,4)
 else:
  _watershield_flower(surface,seat,phase,stage==1)

static func _watershield_blade(surface: SurfaceTool, hub: Vector3, lengthwise: Vector3,
 radius: float, tone: Color, phase: float) -> void:
 # An uninterrupted oval with the petiole at the center of the blade.
 const SIDES := 24
 var across := lengthwise.cross(Vector3.UP)
 var inner := PackedVector3Array()
 var rim := PackedVector3Array()
 var uv_inner := PackedVector2Array()
 var uv_rim := PackedVector2Array()
 for edge in SIDES:
  var angle := float(edge)*TAU/SIDES
  var u := cos(angle)
  var v := sin(angle)
  var outline := Vector2(u,v)
  var contour := 1.0+.026*sin(3.0*angle+phase)+.011*cos(7.0*angle+phase)
  var tip := hub+radius*contour*(lengthwise*u+across*v*.59)
  var lift := .0019+.0011*sin(3.0*angle+phase)+.0014*u*u
  rim.append(tip+Vector3.UP*lift)
  inner.append(hub.lerp(tip,.52)+Vector3.UP*(.0007+.36*lift))
  uv_rim.append(Vector2(.5,.5)+outline*.5)
  uv_inner.append(Vector2(.5,.5)+outline*.26)
 for edge in SIDES:
  var next := (edge+1)%SIDES
  var shade := tone.lightened(.046*sin(edge*.66+phase))
  Forms.leaf_triangle(surface,hub,inner[edge],inner[next],Vector2(.5,.5),uv_inner[edge],uv_inner[next],shade)
  Forms.leaf_triangle(surface,inner[edge],rim[edge],rim[next],uv_inner[edge],uv_rim[edge],uv_rim[next],shade)
  Forms.leaf_triangle(surface,inner[edge],rim[next],inner[next],uv_inner[edge],uv_rim[next],uv_inner[next],shade)

static func _watershield_flower(surface: SurfaceTool, seat: Vector3, phase: float, pollen: bool) -> void:
 var claret := Color("#893b44")
 Forms.cluster(surface,seat,Vector3(.0042,.0023,.0042),phase,claret.darkened(.22),8,4)
 for part in 6:
  var heading := _radial(phase+part*PI/3.0)
  var length := .0107 if part%2==0 else .0087
  var dye := Color("#b58f87").lerp(Color("#8d6871"),float(part%2)*.42)
  var arc := PackedVector3Array()
  for sample in 7:
   var t := sample/6.0
   var curl := (.0037 if pollen else .0068)*sin(PI*t*.83)-.0048*pow(t,3.0)
   arc.append(seat+heading*length*t+Vector3.UP*curl)
  _ribbon(surface,arc,.0029,heading.cross(Vector3.UP),dye,false,false)
 for filament in (24 if pollen else 10):
  var radial := _radial(phase+filament*2.399963)
  var base := seat+radial*(.0015+.0011*sin(filament))+Vector3.UP*.0015
  var tip := base+radial*(.0047 if pollen else .0010)+Vector3.UP*(.0067 if pollen else .0079)
  Forms.tube(surface,[base,tip],[.00029,.00020],claret if pollen else Color("#c1818b"),4)
  if pollen:
   Forms.cluster(surface,tip,Vector3(.00053,.00119,.00057),phase+filament,Color("#732936"),5,3)

static func _spatterdock(surface: SurfaceTool, rng: RandomNumberGenerator, stage: int) -> void:
 var root := Vector3.DOWN*SPATTERDOCK_STEM_DEPTH
 var phase := rng.randf_range(0,TAU)
 var stem := Color("#5d7641")
 for leaf in 4:
  var heading := _radial(phase+leaf*2.399963)
  var joint := heading*rng.randf_range(.122,.236)+Vector3.UP*rng.randf_range(.022,.033)
  var bend := root.lerp(joint,.66)+heading*.041
  _spatterdock_petiole(surface,[root,bend,bend.lerp(joint,.64),joint],heading.cross(Vector3.UP),stem)
  var length := rng.randf_range(.137,.179)
  var tint := Color("#3e663a").lerp(Color("#72934b"),rng.randf_range(.12,.59))
  _spatterdock_leaf(surface,joint,heading,length,tint,phase+leaf*.8,false)

 if stage!=2:
  var bearing := _radial(phase+1.64)
  var joint := bearing*.089+Vector3.DOWN*.39
  Forms.tube(surface,[root,root.lerp(joint,.54)+bearing*.027,joint],[.0049,.0037,.0023],
   Color("#647c4e"),6,.72,.03)
  _spatterdock_leaf(surface,joint,(bearing+Vector3.UP*.53).normalized(),.117,
   Color("#627d49"),phase+1.7,true)

 var stalk := _radial(phase+.67)*.079+Vector3.UP*(.083 if stage==2 else .106)
 Forms.tube(surface,[root,root.lerp(stalk,.55),stalk],[.0098,.0073,.0046],stem,8,.98,.026)
 if stage==2:
  _spatterdock_fruit(surface,stalk,phase,rng.randf_range(.015,.018),14)
 else:
  _spatterdock_bloom(surface,stalk,phase,rng.randf_range(.019,.023),false)
  if stage==1:
   var joint := _radial(phase+3.60)*.121+Vector3.UP*.069
   Forms.tube(surface,[root,root.lerp(joint,.63),joint],[.0078,.0061,.0039],stem,7,.98,.035)
   _spatterdock_bloom(surface,joint,phase+2.74,.0164,true)

static func _spatterdock_petiole(surface: SurfaceTool, path: PackedVector3Array, side: Vector3,
                                 color: Color) -> void:
 # The petiole has a flat face, a raised midline, and narrow wings at its edges.
 const SECTION := [Vector2(-1.36,.21),Vector2(-.68,.38),Vector2(0,.54),Vector2(.68,.38),
  Vector2(1.36,.21),Vector2(.74,-.45),Vector2(0,-.69),Vector2(-.74,-.45)]
 var prior := PackedVector3Array()
 for row in path.size():
  var axis := (path[mini(row+1,path.size()-1)]-path[maxi(row-1,0)]).normalized()
  var flat := side.cross(axis)
  var width := lerpf(.0085,.0042,float(row)/(path.size()-1))
  var ring := PackedVector3Array()
  for point: Vector2 in SECTION:
   ring.append(path[row]+width*(side*point.x+flat*point.y))
  if row>0:
   for i in SECTION.size():
    var next := (i+1)%SECTION.size()
    var ink := color.lightened(.058 if i<4 else -.044)
    Forms.triangle(surface,prior[i],ring[i],prior[next],ink)
    Forms.triangle(surface,prior[next],ring[i],ring[next],ink)
  prior = ring

static func _spatterdock_leaf(surface: SurfaceTool, joint: Vector3, heading: Vector3,
                              length: float, tint: Color, phase: float, submerged: bool) -> void:
 var across := heading.cross(Vector3.UP).normalized()
 var normal := across.cross(heading)
 var tag := SPATTERDOCK_SUBMERGED_UV if submerged else 0.0
 var hub := Vector2(.5,.355+tag)
 var prior := PackedVector3Array()
 var prior_uv := PackedVector2Array()
 const RINGS := 5
 for row in range(1,RINGS+1):
  var t := float(row)/RINGS
  var ring := PackedVector3Array()
  var coords := PackedVector2Array()
  for i in SPATTERDOCK_LEAF.size():
   var p: Vector2 = SPATTERDOCK_LEAF[i]
   var edge_wave := .014*sin(i*.81+phase)+.007*sin(i*1.51-phase)
   var curl := (.075 if submerged else .009)*sin(i*1.33+phase)*t*t+.016*sin(t*PI)
   var stretch := 1.09 if not submerged else .89
   var point := joint+(heading*p.y+across*p.x*stretch)*length*t*(1.0+edge_wave*t)
   ring.append(point+normal*length*curl)
   var uv := Vector2(.5+p.x*.96,(p.y+.55)/1.55+tag)
   coords.append(hub.lerp(uv,t))
  for i in range(ring.size()-1):
   if row==1:
    Forms.leaf_triangle(surface,joint,ring[i],ring[i+1],hub,coords[i],coords[i+1],tint)
   else:
    Forms.leaf_triangle(surface,prior[i],ring[i],ring[i+1],prior_uv[i],coords[i],coords[i+1],tint)
    Forms.leaf_triangle(surface,prior[i],ring[i+1],prior[i+1],prior_uv[i],coords[i+1],prior_uv[i+1],tint)
  prior = ring
  prior_uv = coords

static func _spatterdock_bloom(surface: SurfaceTool, base: Vector3, phase: float,
                               radius: float, bud: bool) -> void:
 # The depth fit compresses vertical dimensions at the surface.
 var rise := Vector3.UP*1.94
 for index in 6:
  var direction := _radial(phase+index*TAU/6.0)
  var size := radius*(1.0+.055*sin(phase+index*2.61))
  _spatterdock_sepal(surface,base,direction,rise,size,phase+index,bud,index%2==0)
 if bud:
  # The tips of the six overlapping sepals cover the center of a closed bud.
  surface.set_uv2(Vector2(.5,SPATTERDOCK_BUD_UV))
  Forms.cluster(surface,base+rise*radius*.99,Vector3(.27,.29,.27)*radius,
   phase,Color("#b5a74c"),9,5,.16)
  surface.set_uv2(Vector2(-1,-1))
  return

 var disk := base+rise*radius*.83
 Forms.tube(surface,[base,base.lerp(disk,.52),disk],
  [radius*.23,radius*.24,radius*.392],Color("#8d994f"),14,1.0,.017)
 _spatterdock_disk(surface,disk,phase,radius*.394,rise*.00085,14)
 # Small fleshy true petals sit below the conspicuous ring of yellow-orange anthers.
 for petal in 17:
  var ray := _radial(phase+petal*TAU/17.0)
  var foot := base+radius*(ray*.47+rise*.19)
  var tip := base+radius*(ray*(.69+.04*sin(petal))+rise*.44)
  _rounded_lobe(surface,foot,tip,ray.cross(Vector3.UP)*radius*.052,rise*radius*.016,Color("#e9bd42"))
 for stamen in 36:
  var angle := phase+float(stamen)*2.399963
  var ray := _radial(angle)
  var band := .57 if stamen%2==0 else .70
  var foot := base+radius*(ray*band*.76+rise*.25)
  var seam := base+radius*(ray*band+rise*(.56+.055*sin(angle*3.1)))
  var shoulder := seam+radius*(ray*.060+rise*.121)
  var tip := shoulder+radius*(ray*.129-rise*.014)
  Forms.tube(surface,[foot,foot.lerp(seam,.59),seam],[radius*.021,radius*.032,radius*.021],
   Color("#b98c24"),4,.82,.033)
  Forms.tube(surface,[seam,shoulder,tip],[radius*.040,radius*.056,radius*.034],
   Color("#eac34d").lerp(Color("#c2912e"),.20+.22*sin(stamen*4.6)),5,.61,.03)

static func _spatterdock_sepal(surface: SurfaceTool, base: Vector3, heading: Vector3, rise: Vector3,
                               radius: float, phase: float, bud: bool, outer: bool) -> void:
 var side := heading.cross(Vector3.UP)
 var outward := (heading-Vector3.UP*.22).normalized()
 var outside := PackedVector3Array()
 var inside := PackedVector3Array()
 const ROWS := 13
 const COLS := 8
 for row in ROWS+1:
  var t := float(row)/ROWS
  var wrap := sin(PI*pow(t,.83))*.70
  var reach := .20+wrap+.57*t
  if bud:
   reach = .16+wrap-.036*t
  # Keep the lower, outer sepals outside the inner whorl where their rims overlap.
  reach *= 1.12 if outer else .94
  var height := (1.055 if outer else 1.25)*t
  var center := base+radius*(heading*reach+rise*height)
  var shoulder := pow(maxf(0.0,sin(PI*t*.86)),.78)
  var width := radius*(.014+.688*shoulder)*(1.0 if outer else .89)
  if bud:
   width *= 1.0-.43*smoothstep(.79,1.0,t)
  var face := PackedVector3Array()
  var lining := PackedVector3Array()
  for col in COLS+1:
   var u := 2.0*col/COLS-1.0
   var shape := absf(u)*(.86+.12*u*u)
   var bend := radius*(.14*shape+.039*sin(phase+u*3.1+t*14.9))*shape
   var rounded := .192*shape*shape*smoothstep(.62,1.0,t)
   var point := center+side*width*u-outward*bend-rise*radius*rounded
   face.append(point)
   lining.append(point-outward*(.00061+.0011*sin(PI*t)))
  if row>0:
   var before := float(row-1)/ROWS
   var green := Color("#75854a") if outer else Color("#98a251")
   var edge := Vector2(before,SPATTERDOCK_OUTER_SEPAL_UV)
   var tip := Vector2(t,SPATTERDOCK_OUTER_SEPAL_UV)
   var inner_edge := Vector2(before,SPATTERDOCK_INNER_SEPAL_UV)
   var inner_tip := Vector2(t,SPATTERDOCK_INNER_SEPAL_UV)
   for col in COLS:
    Forms.leaf_triangle(surface,outside[col],face[col],outside[col+1],edge,tip,edge,green)
    Forms.leaf_triangle(surface,outside[col+1],face[col],face[col+1],edge,tip,tip,green)
    Forms.leaf_triangle(surface,inside[col],inside[col+1],lining[col],inner_edge,inner_edge,inner_tip,Color("#eac448"))
    Forms.leaf_triangle(surface,inside[col+1],lining[col+1],lining[col],inner_edge,inner_tip,inner_tip,Color("#eac448"))
   Forms.leaf_triangle(surface,outside[0],inside[0],face[0],edge,edge,tip,green)
   Forms.leaf_triangle(surface,inside[0],lining[0],face[0],edge,tip,tip,green)
   Forms.leaf_triangle(surface,outside[-1],face[-1],inside[-1],edge,tip,edge,green)
   Forms.leaf_triangle(surface,inside[-1],face[-1],lining[-1],edge,tip,tip,green)
  outside = face
  inside = lining
 # Close the rounded lip between the two surfaces.
 for col in COLS:
  surface.set_uv2(Vector2(1.0,SPATTERDOCK_OUTER_SEPAL_UV))
  Forms.triangle(surface,outside[col],inside[col],outside[col+1],Color("#a0a35a"))
  Forms.triangle(surface,outside[col+1],inside[col],inside[col+1],Color("#a0a35a"))
 surface.set_uv2(Vector2(-1,-1))

static func _spatterdock_disk(surface: SurfaceTool, center: Vector3, phase: float, radius: float,
                              cup: Vector3, rays: int) -> void:
 var disk := Color("#abb86a")
 surface.set_uv2(Vector2(.5,SPATTERDOCK_DISK_UV))
 for part in rays:
  var angle := phase+part*TAU/rays
  var direction := _radial(angle)
  var before := _radial(angle-PI/rays)
  var after := _radial(angle+PI/rays)
  var shoulder := center+direction*radius+cup
  var left := center+before*radius*.94+cup*.77
  var right := center+after*radius*.94+cup*.77
  Forms.triangle(surface,center,left,shoulder,disk)
  Forms.triangle(surface,center,shoulder,right,disk)
  var side := direction.cross(Vector3.UP)*radius*.055
  var ray_base := center+direction*radius*.26+cup*.26+Vector3.UP*.00020
  var tip := shoulder-direction*radius*.056+Vector3.UP*.00028
  Forms.triangle(surface,ray_base-side,ray_base+side,tip,Color("#899b51"))
 surface.set_uv2(Vector2(-1,-1))

static func _spatterdock_fruit(surface: SurfaceTool, base: Vector3, phase: float, width: float, ribs: int) -> void:
 var heading := _radial(phase+1.16)
 var length := width*3.22
 var prior := PackedVector3Array()
 const ROWS := 12
 var columns := ribs*3
 var purple := Color("#75505c").lerp(Color("#887152"),.20+.18*sin(phase))
 for row in ROWS+1:
  var t := float(row)/ROWS
  var bulge := pow(maxf(0.0,sin(PI*pow(t,.78))),.63)
  var neck := smoothstep(.65,.92,t)
  var radius := width*(.26+.74*bulge)*(1.0-.30*neck)+width*.251*neck
  var center := base+Vector3.UP*length*t+heading*length*.117*t*t
  var band := PackedVector3Array()
  for col in columns:
   var angle := TAU*float(col)/columns
   var groove := (.845+.195*pow(.5+.5*cos(angle*ribs),.89))*(1.0+.023*sin(phase+angle*3.0+t))
   band.append(center+_radial(phase+angle)*radius*groove)
  if row>0:
   for col in columns:
    var next := col+1
    for point: Vector2i in [Vector2i(col,0),Vector2i(col,1),Vector2i(next,0),
     Vector2i(next,0),Vector2i(col,1),Vector2i(next,1)]:
     var along := float(row-1+point.y)/ROWS
     var stripe := float(point.x)/columns
     surface.set_uv(Vector2(stripe,along))
     surface.set_uv2(Vector2(along,SPATTERDOCK_FRUIT_UV))
     surface.set_color(purple)
     surface.add_vertex((prior if point.y==0 else band)[point.x%columns])
  prior = band
 surface.set_uv(Vector2.ZERO)
 surface.set_uv2(Vector2(-1,-1))
 _spatterdock_disk(surface,base+Vector3.UP*length+heading*length*.117,phase,width*.49,
  Vector3.UP*.002,ribs)

static func _wild_celery(surface: SurfaceTool, rng: RandomNumberGenerator, stage: int) -> void:
 var root := Vector3.DOWN*CELERY_STEM_DEPTH
 var phase := rng.randf_range(0.0,TAU)
 var runner := _radial(phase)
 Forms.plant_roots(surface,root,.018,.124,7,113,SOIL_TONE)
 Forms.tube(surface,[root-runner*.077-Vector3.UP*.009,root-runner*.027-Vector3.UP*.007,root+runner*.024],
  [.0028,.0043,.0033],Color("#777954"),6)
 for leaf in 11:
  var heading := _radial(phase+leaf*2.399963+rng.randf_range(-.17,.17))
  var outer := leaf<7
  var height := rng.randf_range(.35,.56) if outer else rng.randf_range(.14,.32)
  var reach := rng.randf_range(.082,.23) if outer else rng.randf_range(.026,.11)
  var width := rng.randf_range(.0047,.0089)*(1.0 if outer else .83)
  var color := Color("#39633b").lerp(Color("#738b48"),rng.randf_range(.09,.69))
  _celery_ribbon(surface,root+heading*.0032,heading,Vector3(height,reach,width),color,phase+leaf*1.9)
 match stage:
  0: _celery_male(surface,root,runner,phase)
  1: _celery_surface_flower(surface,root,runner,phase)
  2: _celery_coiled_fruit(surface,root,runner,phase)

static func _celery_ribbon(surface: SurfaceTool, base: Vector3, heading: Vector3, shape: Vector3,
                           tint: Color, phase: float) -> void:
 var across := heading.cross(Vector3.UP)
 var previous := PackedVector3Array()
 const ROWS := 27
 const COLUMNS := 6
 for row in ROWS+1:
  var t := 1.0-pow(1.0-float(row)/ROWS,1.32)
  var angle := t*(1.75+.39*sin(phase))
  var sweep := shape.y*t*t
  var center := base+heading*sweep+Vector3.UP*shape.x*sin(angle)
  center += across*.022*sin(t*6.8+phase)*t*t
  var tangent := (heading*(.016+2.0*shape.y*t)+Vector3.UP*shape.x*cos(angle)*1.75).normalized()
  var side := across.rotated(tangent,t*(.33+.73*sin(t*4.7+phase)))
  var closing := sqrt(maxf(.0007,1.0-pow(smoothstep(.955,1.0,t),2.0)))
  var width := shape.z*closing*lerpf(.61,1.0,smoothstep(.02,.18,t))
  width *= 1.0+.025*sin(29.0*t+phase)*smoothstep(.48,.94,t)
  var band := PackedVector3Array()
  for col in COLUMNS+1:
   var u := 2.0*col/COLUMNS-1.0
   var cupping := width*(.11-.19*u*u+.060*u*sin(21.0*t+phase))
   band.append(center+side*width*u+tangent.cross(side)*cupping)
  if row>0:
   var lower := float(row-1)/ROWS
   var hue := tint.lerp(Color("#b1aa73"),.35*(1.0-smoothstep(.02,.16,t)))
   for col in COLUMNS:
    var left := float(col)/COLUMNS
    var right := float(col+1)/COLUMNS
    Forms.leaf_triangle(surface,previous[col],band[col],previous[col+1],
     Vector2(left,lower),Vector2(left,t),Vector2(right,lower),hue)
    Forms.leaf_triangle(surface,previous[col+1],band[col],band[col+1],
     Vector2(right,lower),Vector2(left,t),Vector2(right,t),hue)
  previous = band

static func _celery_male(surface: SurfaceTool, root: Vector3, heading: Vector3, phase: float) -> void:
 var across := heading.cross(Vector3.UP)
 var seat := root+heading*.014+Vector3.UP*.044
 var stem := Color("#79894f")
 surface.set_uv2(Vector2(.5,CELERY_MALE_SPATHE_UV))
 Forms.tube(surface,[root,root.lerp(seat,.55)-heading*.004,seat],[.0015,.00132,.00119],stem,5)
 var axis := (Vector3.UP+heading*.73).normalized()
 var top := seat+axis*.0147
 var sheath := stem.lerp(Color("#b2ad74"),.36)
 Forms.tube(surface,[seat,seat.lerp(top,.25),seat.lerp(top,.55),seat.lerp(top,.84),top],
  [.00114,.00292,.00364,.00263,.00104],sheath,10,.78,.07)
 for side: float in [-1.0,1.0]:
  var base := seat.lerp(top,.64)+across*side*.00175
  var lip := top+across*side*.00217+axis*.00188
  var edge := axis.cross(across)*.00164
  Forms.triangle(surface,base-edge,base+edge,lip,sheath.lightened(.14))
 for bud in 8:
  var ray := _radial(phase+bud*2.399963)
  var at := top-axis*(.0007+.0011*sqrt((bud+.4)/8.0))+ray*.00113
  Forms.cluster(surface,at,Vector3(.00057,.00059,.00057),phase+bud,Color("#c1bf91"),4,2,.11)
 # Released flowers drift at the surface, separate from the stalk and sheath.
 surface.set_uv2(Vector2(.5,CELERY_MALE_FLOWER_UV))
 for floret in 6:
  var ray := _radial(phase+floret*2.399963)
  var center := ray*(.049+.081*sqrt((floret+.5)/6.0))+Vector3.UP*.006
  for part in 3:
   var out := ray.rotated(Vector3.UP,part*TAU/3.0)
   var tangent := out.cross(Vector3.UP)*.00046
   Forms.triangle(surface,center,center+out*.00096+tangent,center+out*.00096-tangent,Color("#dbd9b5"))
  for anther: float in [-1.0,1.0]:
   Forms.cluster(surface,center+across*.00023*anther+Vector3.UP*.00062,
    Vector3(.00025,.00033,.00025),phase,Color("#e3d899"),4,2,.05)
 surface.set_uv2(Vector2(-1,-1))

static func _celery_surface_flower(surface: SurfaceTool, root: Vector3, heading: Vector3, phase: float) -> void:
 var side := heading.cross(Vector3.UP)
 var mouth := heading*.124+side*.014+Vector3.UP*.0067
 var sheath := mouth-Vector3.UP*.023-heading*.006
 var stalk := PackedVector3Array()
 var radii := PackedFloat32Array()
 for row in 17:
  var t := row/16.0
  var lean := side*.044*sin(t*PI)+heading*.036*sin(t*PI*1.95)*sin(t*PI)
  stalk.append(root.lerp(sheath,t)+lean)
  radii.append(lerpf(.00103,.00066,t))
 surface.set_uv2(Vector2(.5,CELERY_STALK_UV))
 Forms.tube(surface,stalk,radii,Color("#74884f"),5)
 Forms.tube(surface,[sheath,sheath.lerp(mouth,.47),mouth],
  [.00119,.00231,.00199],Color("#92975b"),8,.95,.065)
 surface.set_uv2(Vector2(-1,-1))
 _celery_female_flower(surface,mouth,phase)

static func _celery_female_flower(surface: SurfaceTool, mouth: Vector3, phase: float) -> void:
 var rim := mouth+Vector3.UP*.0015
 var sepal := Color("#b6b68b")
 var outline := [Vector2(0.0,.02),Vector2(-.62,.24),Vector2(-.91,.55),Vector2(-.86,.77),
  Vector2(-.56,.95),Vector2(-.22,1.0),Vector2(.20,1.0),Vector2(.56,.96),Vector2(.87,.79),
  Vector2(.91,.55),Vector2(.67,.26)]
 for index in 3:
  var ray := _radial(phase+index*TAU/3.0)
  var side := ray.cross(Vector3.UP)
  var hub := rim+ray*.00275+Vector3.UP*.0010
  var contour := PackedVector3Array()
  for mark: Vector2 in outline:
   var bowl := .00129*mark.y+.00041*mark.x*mark.x
   contour.append(mouth+ray*.0057*mark.y+side*.00262*mark.x+Vector3.UP*bowl)
  surface.set_uv2(Vector2(.5,CELERY_FEMALE_FLOWER_UV))
  for edge in contour.size():
   Forms.triangle(surface,hub,contour[edge],contour[(edge+1)%contour.size()],sepal)
  var between := ray.rotated(Vector3.UP,PI/3.0)
  var edge := between.cross(Vector3.UP)*.00052
  var petal := rim+between*.00178+Vector3.UP*.00082
  Forms.triangle(surface,rim,petal-edge,petal+edge,Color("#e5e7c9"))
  # Two curled white lobes follow the rim of each of the three sepals.
  for fork: float in [-1.0,1.0]:
   var foot := rim+ray*.00056
   var elbow := rim+ray*.00213+side*fork*.00148+Vector3.UP*.00111
   var shoulder := rim+ray*.00371+side*fork*.00131+Vector3.UP*.00141
   var end := rim+ray*.00423+side*fork*.00031+Vector3.UP*.00113
   Forms.tube(surface,[foot,elbow,shoulder,end],[.00043,.00064,.00070,.00033],
    Color("#f0f0d6"),7,.53,.065)
 surface.set_uv2(Vector2(-1,-1))

static func _celery_coiled_fruit(surface: SurfaceTool, root: Vector3, heading: Vector3, phase: float) -> void:
 var side := heading.cross(Vector3.UP)
 var axis := (Vector3.UP+heading*.27).normalized()
 var flat := axis.cross(side)
 var start := root+heading*.078+side*.026+Vector3.UP*.136
 var path := PackedVector3Array([root,root.lerp(start,.38)-heading*.018,root.lerp(start,.79)])
 var widths := PackedFloat32Array([.00135,.00121,.00108])
 const COIL_SEGMENTS := 105
 for part in COIL_SEGMENTS+1:
  var t := float(part)/COIL_SEGMENTS
  var yaw := phase+TAU*7.45*t*(.83+.17*t)
  var radius := lerpf(.017,.011,t)*(1.0+.085*sin(t*TAU*1.5))
  path.append(start+axis*.222*t+(side*cos(yaw)+flat*sin(yaw))*radius)
  widths.append(lerpf(.00105,.00085,t))
 var seat := path[-1]+axis*.012
 path.append(seat)
 widths.append(.00118)
 surface.set_uv2(Vector2(.5,CELERY_COIL_UV))
 Forms.tube(surface,path,widths,Color("#a5a782"),7,1.0,.054)
 var fruit_axis := (heading*.84+Vector3.UP*.82).normalized()
 var length := .083+.011*sin(phase)
 var bend := side*.011+Vector3.UP*.018
 surface.set_uv2(Vector2(.5,CELERY_FRUIT_UV))
 var skin := Color("#8d8660").lerp(Color("#aa8270"),.33+.21*sin(phase))
 var fruit := PackedVector3Array()
 for segment in 8:
  var t := segment/7.0
  fruit.append(seat+fruit_axis*length*t+bend*sin(t*PI*.83))
 Forms.tube(surface,fruit,[.0015,.0033,.0037,.00386,.00382,.0035,.00286,.00162],skin,10,.93,.052)
 Forms.cluster(surface,fruit[-1],Vector3(.00122,.00155,.00145),phase,skin.darkened(.17),6,3,.042)
 surface.set_uv2(Vector2(-1,-1))

static func _arrowhead(surface: SurfaceTool, rng: RandomNumberGenerator, stage: int) -> void:
 var stalk := Color("#678149")
 var phase := rng.randf_range(0.0,TAU)
 Forms.plant_roots(surface,Vector3.ZERO,.025,.17,7,145,SOIL_TONE)
 for leaf in 6+stage%2:
  var heading := _radial(phase+leaf*2.39996+rng.randf_range(-.12,.12))
  var length := rng.randf_range(.136,.201)
  var height := rng.randf_range(.31,.57)
  var joint := heading*rng.randf_range(.076,.171)+Vector3.UP*height
  Forms.tube(surface,[heading*.017,joint*.52+Vector3.UP*.031,joint],
   [.0075,.0053,.00265],stalk.lightened(.05*sin(leaf)),5,.92,.029)
  _arrowhead_blade(surface,joint,heading,length,rng.randf_range(.76,1.13),
   rng.randf_range(.49,1.51),phase+leaf*.83)

 var direction := _radial(phase+.69)
 var base := direction*.052+Vector3.UP*rng.randf_range(.53,.61)
 var whorls := PackedVector3Array()
 var rise := rng.randf_range(.193,.223)
 for tier in 5:
  var t := tier/4.0
  whorls.append(base+Vector3.UP*rise*t+direction*(.038*t*t if stage==2 else .021*t*t))
 var spine := PackedVector3Array([direction*.029,base*.53])
 spine.append_array(whorls)
 var tip := whorls[-1]+Vector3.UP*.018
 spine.append(tip)
 Forms.tube(surface,spine,[.0072,.0052,.0035,.0030,.0026,.0022,.0019,.0009],stalk,6,.97,.042)
 for tier in whorls.size():
  var joint := whorls[tier]
  for part in 3:
   var bearing := _radial(phase+part*TAU/3.0+tier*.93)
   var bract_tip := joint+bearing*.0092+Vector3.UP*.0068
   Forms.leaflet(surface,joint,bract_tip,bearing.cross(Vector3.UP),.0029,.0014,Color("#81915a"))
   var lower := tier<2
   var length := (.039 if lower else .026)*rng.randf_range(.87,1.12)
   if stage==2 and not lower:
    Forms.tube(surface,[joint,joint+bearing*.010+Vector3.UP*.003],[.00126,.00069],stalk.darkened(.27),4)
    continue
   var flower := joint+bearing*length+Vector3.UP*(.013 if lower else .015)
   var shoulder := joint.lerp(flower,.54)+Vector3.UP*.0008
   Forms.tube(surface,[joint,shoulder,flower],[.0022,.0016,.0013],stalk,5,.91,.06)
   var face := (Vector3.UP+bearing*(.38+.08*tier)).normalized()
   var plane := face.cross(bearing.cross(Vector3.UP)).normalized()
   var turn := phase+part*.72+.22*tier
   var scale := rng.randf_range(.89,1.16)
   if lower and stage>0:
    var ripe := (.74 if tier==0 else .25) if stage==2 else .03
    _arrowhead_fruit(surface,flower,face,plane,turn,scale*(.72 if stage==1 else 1.0),ripe)
   else:
    # The lower pistillate whorls have already closed when the upper flowers open.
    var bud := not lower and (stage==0 or tier>2)
    _arrowhead_bloom(surface,flower,face,plane,turn,scale,lower,bud)

static func _arrowhead_blade(surface: SurfaceTool, base: Vector3, facing: Vector3, length: float,
                             spread: float, tilt: float, phase: float) -> void:
 var along := (facing+Vector3.UP*tilt).normalized()
 var across := facing.cross(Vector3.UP)
 var normal := across.cross(along)
 var green := Color("#426e37").lerp(Color("#63924b"),.36+.22*sin(phase))
 var prior := PackedVector3Array()
 const RINGS := 5
 for ring in range(1,RINGS+1):
  var fraction := float(ring)/RINGS
  var edge := PackedVector3Array()
  for marker: Vector2 in ARROWHEAD_LEAF:
   var x := marker.x*fraction
   var y := marker.y*fraction
   var radial := Vector2(x,y).length()
   var fold := length*(.13*radial-.39*x*x-.114*y*y)
   var ripple := length*.018*fraction*fraction*sin(y*19.0+x*9.0+phase)
   edge.append(base+along*y*length+across*x*length*spread+normal*(fold+ripple))
  for side in edge.size():
   var next := (side+1)%edge.size()
   var left: Vector2 = ARROWHEAD_LEAF[side]*Vector2(.87,.61)
   var right: Vector2 = ARROWHEAD_LEAF[next]*Vector2(.87,.61)
   var hub := Vector2(.5,.386)
   var u := hub+left*fraction
   var v := hub+right*fraction
   if ring==1:
    Forms.leaf_triangle(surface,base,edge[side],edge[next],hub,u,v,green)
   else:
    var inner := float(ring-1)/RINGS
    var u0 := hub+left*inner
    var v0 := hub+right*inner
    Forms.leaf_triangle(surface,prior[side],edge[side],edge[next],u0,u,v,green)
    Forms.leaf_triangle(surface,prior[side],edge[next],prior[next],u0,v,v0,green)
  prior = edge

static func _arrowhead_sepals(surface: SurfaceTool, base: Vector3, face: Vector3, plane: Vector3,
                              phase: float, scale: float, fruit: bool) -> void:
 for member in 3:
  var ray := plane.rotated(face,phase+(member+.5)*TAU/3.0)
  var tip := base+(ray*.0087+face*(-.0041 if fruit else .0010))*scale
  Forms.leaflet(surface,base,tip,ray.cross(face),.0026*scale,.0013*scale,Color("#688443"))

static func _arrowhead_bloom(surface: SurfaceTool, base: Vector3, face: Vector3, plane: Vector3,
                             phase: float, scale: float, pistillate: bool, bud: bool) -> void:
 _arrowhead_sepals(surface,base,face,plane,phase,scale,false)
 if bud:
  Forms.tube(surface,[base,base+face*.0044*scale,base+face*.0095*scale],
   [.0028*scale,.0042*scale,.00025*scale],Color("#d5dcad"),7,.94,.048)
  return
 for member in 3:
  var ray := plane.rotated(face,phase+member*TAU/3.0)
  var length := scale*(.0135+.00125*sin(member+phase))
  _arrowhead_petal(surface,base+ray*.0014*scale,ray,face,length,phase+member)
 if pistillate:
  surface.set_uv2(Vector2(.5,ARROWHEAD_CARPEL_UV))
  Forms.cluster(surface,base+face*.0033*scale,Vector3(.0045,.0038,.0045)*scale,
   phase,Color("#8fa959"),9,5,.15)
  for carpel in 22:
   var t := (carpel+.4)/22.0
   var ray := plane.rotated(face,phase+carpel*2.39996)
   var top := base+(ray*.00425*sqrt(1.0-t*t)+face*(.0031+.0035*t))*scale
   Forms.cluster(surface,top,Vector3(.00073,.00079,.00072)*scale,phase+carpel,
    Color("#b6c271").lightened(.075*sin(carpel)),4,2,.13)
 else:
  surface.set_uv2(Vector2(.5,ARROWHEAD_STAMEN_UV))
  for stamen in 27:
   var ray := plane.rotated(face,phase+stamen*2.39996)
   var reach := .0052*sqrt((stamen+.6)/27.0)
   var top := base+(ray*reach+face*(.0041+.00063*sin(stamen)))*scale
   var root := base+(ray*reach*.54+face*.0007)*scale
   Forms.tube(surface,[root,top],[.00031*scale,.00025*scale],Color("#c7b160"),4,1.0,.04)
   Forms.cluster(surface,top,Vector3(.00065,.00091,.00065)*scale,phase+stamen,
    Color("#e4b53a").lightened(.11*sin(stamen)),4,2,.12)
 surface.set_uv2(Vector2(-1,-1))

static func _arrowhead_petal(surface: SurfaceTool, base: Vector3, ray: Vector3, face: Vector3,
                              length: float, phase: float) -> void:
 var across := ray.cross(face)
 var prior := PackedVector3Array()
 const ROWS := 12
 const COLS := 6
 for row in ROWS+1:
  var t := float(row)/ROWS
  var width := length*(.012+.68*pow(maxf(0.0,sin(PI*pow(t,1.05))),.52))
  var center := base+ray*length*(.045+.955*t)+face*length*(.115*sin(PI*t)+.15*t*t)
  var band := PackedVector3Array()
  for col in COLS+1:
   var u := 2.0*col/COLS-1.0
   var wave := u*u*sin(t*18.0+phase+u*.65)
   band.append(center+across*u*width*(1.0+.026*wave)+face*width*(.16*u*u+.076*wave))
  if row>0:
   var tint := Color("#f2f0e5").lerp(Color("#e8e6d5"),.30*(1.0-t))
   for col in COLS:
    Forms.triangle(surface,prior[col],band[col],prior[col+1],tint)
    Forms.triangle(surface,prior[col+1],band[col],band[col+1],tint)
  prior = band

static func _arrowhead_fruit(surface: SurfaceTool, base: Vector3, face: Vector3, plane: Vector3,
                             phase: float, scale: float, ripe: float) -> void:
 _arrowhead_sepals(surface,base,face,plane,phase,scale,true)
 var middle := base+face*.0093*scale
 var tone := Color("#72913e").lerp(Color("#a18c52"),ripe)
 surface.set_uv2(Vector2(.5,ARROWHEAD_ACHENE_UV))
 Forms.cluster(surface,middle,Vector3(.0071,.0074,.0071)*scale,phase,tone,9,6,.10)
 for fruit in 71:
  var height := lerpf(-.90,1.0,(fruit+.5)/71.0)
  var around := plane.rotated(face,phase+fruit*2.39996)
  var out := face*height+around*sqrt(1.0-height*height)
  var sideways := out.cross(around.cross(face)).normalized()
  var flatten := out.cross(sideways)
  var center := middle+out*.00815*scale
  var lower := center-(sideways*.00157+out*.0020)*scale
  var tip := center+(sideways*.00124-out*.00015)*scale
  var rib := center+out*.00072*scale
  var left := center-(flatten*.00118+out*.0009)*scale
  var right := center+(flatten*.00118-out*.0009)*scale
  var beak := tip+(out*.00082-sideways*.00021)*scale
  var shoulder := tip-out*.00143*scale
  var ink := tone.lightened(.13+.11*sin(fruit*6.7+phase))
  Forms.triangle(surface,lower,left,rib,ink)
  Forms.triangle(surface,lower,rib,right,ink)
  Forms.triangle(surface,left,tip,rib,ink)
  Forms.triangle(surface,rib,tip,right,ink)
  Forms.triangle(surface,left,shoulder,tip,ink.darkened(.08))
  Forms.triangle(surface,tip,shoulder,right,ink.darkened(.08))
  Forms.triangle(surface,tip,beak,rib,ink.darkened(.14))
 surface.set_uv2(Vector2(-1,-1))

static func _duckweed(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var islets := 6 if variant!=2 else 5
 for islet in islets:
  var t := float(islet)/(islets-1)
  var angle := phase+islet*2.399963
  var center := _radial(angle)*(.011+.073*sqrt(t))
  var span := rng.randf_range(.020,.029)
  var colonies := 30 if variant==0 else 21
  if variant==0:
   span *= .73
  elif variant==1:
   # Windrows form along the sheltered shore, with clear slots between them.
   center = Vector3(lerpf(-.102,.102,t),0.0,.019*sin(t*TAU+phase))
   span *= .88
  elif variant==2:
   span *= .82
   colonies = 14
  for colony in colonies:
   var radial := span*sqrt((colony+.38)/colonies)
   var yaw := angle+colony*2.399963+rng.randf_range(-.22,.22)
   var offset := _radial(yaw)*radial
   offset.z *= (.56 if variant==1 else .74)
   var at := center+offset+Vector3.UP*DUCKWEED_FROND_HEIGHT
   var heading := _radial(yaw+rng.randf_range(-1.1,1.1))
   var length := rng.randf_range(.0030,.0047)
   var tone := Color("#628345").lerp(Color("#98aa55"),rng.randf_range(.12,.78))
   _duckweed_colony(surface,rng,at,heading,length,tone,variant==2)

static func _duckweed_colony(surface: SurfaceTool, rng: RandomNumberGenerator, base: Vector3,
                              heading: Vector3, length: float, tint: Color, sparse: bool) -> void:
 _duckweed_frond(surface,rng,base,heading,length,tint)
 var side := heading.cross(Vector3.UP)
 var first_side := -1.0 if rng.randf()<.5 else 1.0
 for slot in 2:
  var chance := .76 if slot==0 else .30
  if rng.randf()>=chance*(.76 if sparse else 1.0):
   continue
  var branch_side := first_side if slot==0 else -first_side
  var pocket := base+heading*length*.22+side*branch_side*length*.213
  var out := (-heading*.38+side*branch_side*.93).normalized()
  var child := length*rng.randf_range(.43,.81)
  var offset := out*(.00068+.17*child)
  var foot := pocket+offset+Vector3.UP*.00006
  # Daughter fronds push out of one of two pouches near the parent's base.
  var edge := out.cross(Vector3.UP)
  surface.set_uv2(Vector2(.5,DUCKWEED_POCKET_UV))
  Forms.triangle(surface,pocket+edge*.00029,pocket-edge*.00029,pocket+heading*.00071,tint.darkened(.18))
  surface.set_uv2(Vector2(.5,DUCKWEED_JOIN_UV))
  Forms.triangle(surface,pocket-edge*.00013,pocket+edge*.00013,foot+out*.00021,tint.lightened(.10))
  surface.set_uv2(Vector2(-1,-1))
  _duckweed_frond(surface,rng,foot,out.rotated(Vector3.UP,branch_side*.19),child,tint.lightened(.12+.040*slot))

static func _duckweed_frond(surface: SurfaceTool, rng: RandomNumberGenerator, base: Vector3,
                             heading: Vector3, length: float, tint: Color) -> void:
 # The broad, rounded tip and narrower base give the frond its obovate outline.
 var outline := [Vector2(-.14,.012),Vector2(-.66,.16),Vector2(-.92,.39),
  Vector2(-1.0,.61),Vector2(-.80,.82),Vector2(-.45,.96),Vector2(0.0,1.00),
  Vector2(.46,.956),Vector2(.80,.825),Vector2(.97,.60),Vector2(.90,.40),Vector2(.58,.16)]
 var side := heading.cross(Vector3.UP)
 var width := length*rng.randf_range(.302,.403)
 var skew := rng.randf_range(-.12,.10)
 var ridge := base+heading*length*.43
 var depth := length*rng.randf_range(.087,.113)
 var top := ridge+Vector3.UP*depth*.52
 var lower := ridge-Vector3.UP*depth*.48
 var edge := PackedVector3Array()
 var uv := PackedVector2Array()
 for mark: Vector2 in outline:
  var point := base+heading*length*mark.y+side*width*(mark.x+skew*sin(PI*mark.y))
  edge.append(point-Vector3.UP*depth*.16*mark.y*mark.y)
  uv.append(Vector2(.5+mark.x*.49,mark.y))
 var center_uv := Vector2(.5,.43)
 var underside := tint.lerp(Color("#b6bd7c"),.31)
 var back := Vector2(0,2.0)
 for i in edge.size():
  var next := (i+1)%edge.size()
  Forms.leaf_triangle(surface,top,edge[i],edge[next],center_uv,uv[i],uv[next],tint)
  Forms.leaf_triangle(surface,lower,edge[next],edge[i],center_uv+back,uv[next]+back,uv[i]+back,underside)
 var node := base+heading*length*.30+side*width*skew*.60-Vector3.UP*depth*.47
 var root_length := rng.randf_range(.020,.047)*clampf(length/.0037,.48,1.06)
 var flex := (.0030+.0021*rng.randf())*(1.0 if rng.randf()<.5 else -1.0)
 _duckweed_root(surface,node,heading*flex,side,root_length)

static func _duckweed_root(surface: SurfaceTool, base: Vector3, bend: Vector3, side: Vector3, length: float) -> void:
 # A single unbranched root ends in a small, rounded cap.
 var points := PackedVector3Array([base,base+Vector3.DOWN*length*.29+bend*.074,
  base+Vector3.DOWN*length*.69+bend*.49,base+Vector3.DOWN*length+bend])
 var widths := PackedFloat32Array([.000147,.000100,.000065,.000043])
 surface.set_uv2(Vector2(.5,DUCKWEED_ROOT_UV))
 for section in 3:
  var a := points[section]
  var b := points[section+1]
  var lower := side*widths[section]
  var upper := side*widths[section+1]
  var tint := Color("#79896c").darkened(.08*section)
  Forms.triangle(surface,a-lower,a+lower,b+upper,tint)
  Forms.triangle(surface,a-lower,b+upper,b-upper,tint)
 surface.set_uv2(Vector2(.5,DUCKWEED_ROOT_CAP_UV))
 Forms.cluster(surface,points[-1]-Vector3.UP*.00015,Vector3(.000111,.00027,.000111),
  .41,Color("#8e8d66"),4,2,.052)
 surface.set_uv2(Vector2(-1,-1))

static func _bulrush(surface: SurfaceTool, rng: RandomNumberGenerator, stage: int) -> void:
 var rhizome := Vector3.DOWN*.026
 Forms.plant_roots(surface,rhizome,.024,.15,6,281+stage,Color("#605740"))
 var phase := rng.randf_range(0.0,TAU)
 for shoot in (4 if stage==0 else 5):
  var facing := _radial(phase+shoot*2.39996+rng.randf_range(-.21,.21))
  var foot := facing*rng.randf_range(.028,.115)-Vector3.UP*.011
  var height := rng.randf_range(.90,1.23) if stage==0 else rng.randf_range(1.05,1.44)
  var bend := facing*rng.randf_range(.054,.128)
  var width := rng.randf_range(.0084,.0116)
  var tone := Color("#4f796b").lerp(Color("#7b9075"),rng.randf_range(.15,.79))
  var fertile := stage>0 and shoot!=3
  var top := foot+Vector3.UP*height+bend
  var shoulder := foot+Vector3.UP*height*.74+bend*.47
  var middle := foot+Vector3.UP*height*.41+bend*.17
  Forms.tube(surface,[rhizome,rhizome.lerp(foot,.61)-Vector3.UP*.009,foot],
   [width*.57,width*.45,width*.34],Color("#735c41"),6)
  surface.set_uv2(Vector2(.5,BULRUSH_CULM_UV))
  Forms.tube(surface,[foot,foot.lerp(middle,.42),middle,shoulder,top],
   [width,width*.94,width*.85,width*.67,width*(.46 if fertile else .065)],tone,10,1.0,.025)
  surface.set_uv2(Vector2(-1,-1))
  _bulrush_sheath(surface,foot,foot.lerp(middle,.62),facing,width,.39)
  _bulrush_sheath(surface,foot,foot.lerp(middle,.39),-facing,width*1.08,.91)
  if not fertile:
   continue
  # The upright bract looks like the end of the culm. The head branches to one side beneath it.
  var axis := (top-shoulder).normalized()
  var length := rng.randf_range(.032,.071)
  var end := top+axis*length-facing*.014
  surface.set_uv2(Vector2(.5,BULRUSH_BRACT_UV))
  Forms.tube(surface,[top-axis*.004,top.lerp(end,.45),end],[width*.51,width*.32,width*.044],
   tone.lightened(.033),8,.84,.018)
  surface.set_uv2(Vector2(-1,-1))
  _bulrush_head(surface,top,facing,rng,stage)

static func _bulrush_sheath(surface: SurfaceTool, foot: Vector3, top: Vector3,
 facing: Vector3, width: float, dry: float) -> void:
 var side := facing.cross(Vector3.UP)
 var before := PackedVector3Array()
 var tone := Color("#859479").lerp(Color("#8b6048"),dry)
 for row in 7:
  var t := row/6.0
  var radius := width*(1.12-.16*t)
  var center := foot.lerp(top,t)
  var ring := PackedVector3Array()
  for edge in 9:
   var bank := float(edge)/8.0
   var angle := lerpf(.08+.75*t*t,TAU-.07-.18*t,bank)
   var flare := 1.0+.42*pow(t,5.0)*(1.0-bank)
   var point := center+radius*flare*(facing*cos(angle)+side*sin(angle))
   point.y += (bank-.46)*.035*t*t*t
   ring.append(point)
  if row>0:
   var shade := tone.lerp(Color("#744c37"),.26*smoothstep(.55,1.0,t))
   for edge in 8:
    var uv := Vector2(t,BULRUSH_SHEATH_UV)
    Forms.leaf_triangle(surface,before[edge],ring[edge],before[edge+1],uv,uv,uv,shade)
    Forms.leaf_triangle(surface,ring[edge],ring[edge+1],before[edge+1],uv,uv,uv,shade)
  before = ring

static func _bulrush_head(surface: SurfaceTool, top: Vector3, facing: Vector3,
 rng: RandomNumberGenerator, stage: int) -> void:
 var base := top+facing*.012+Vector3.UP*.002
 var straw := Color("#86754d") if stage==1 else Color("#82634a")
 Forms.tube(surface,[top,base],[.0030,.0022],straw,6)
 for ray in 7:
  var turn := lerpf(-1.36,1.38,ray/6.0)+rng.randf_range(-.17,.17)
  var heading := facing.rotated(Vector3.UP,turn)
  var length := rng.randf_range(.05,.124)*(1.12 if ray==1 or ray==5 else .82)
  var rise := rng.randf_range(.025,.064)
  var sag := rng.randf_range(-.031,.026)+rise*.61
  var middle := base+heading*length*.52+Vector3.UP*rise
  var tip := base+heading*length+Vector3.UP*sag
  var control := middle*2.0-base.lerp(tip,.5)
  var path := PackedVector3Array()
  var radii := PackedFloat32Array()
  for sample in 6:
   var t := sample/5.0
   path.append(base.lerp(control,t).lerp(control.lerp(tip,t),t))
   radii.append(lerpf(.00151,.00049,t))
  Forms.tube(surface,path,radii,straw,5)
  var axis := (Vector3.UP*(.79-.052*ray)+heading*.56).normalized()
  var size := rng.randf_range(.0108,.0164)
  var visible := ray==1
  _bulrush_spikelet(surface,tip,axis,heading,size,stage,visible)
  # Most tips carry one spikelet. Several rays divide into a loose pair or small group.
  var spurs := 2 if ray==1 else (0 if ray==3 or ray==5 else 1)
  for spur in spurs:
   var side := heading.rotated(Vector3.UP,1.03 if (ray+spur)%2==0 else -1.08)
   var joint := path[2+spur+(ray%2)]
   var end := joint+side*rng.randf_range(.012,.030)+Vector3.UP*rng.randf_range(-.008,.020)
   Forms.tube(surface,[joint,joint.lerp(end,.56)+Vector3.UP*.0037,end],
    [.00081,.00057,.00032],straw,5)
   _bulrush_spikelet(surface,end,(axis+side*.49).normalized(),side,size*.80,stage,false)

static func _bulrush_spikelet(surface: SurfaceTool, base: Vector3, axis: Vector3,
 facing: Vector3, length: float, stage: int, visible: bool) -> void:
 var radial := (facing-axis*axis.dot(facing)).normalized()
 var radius := length*.195
 var tone := Color("#97834e") if stage==1 else Color("#896143")
 if not visible:
  surface.set_uv2(Vector2(length,BULRUSH_SPIKE_UV))
  Forms.tube(surface,[base,base+axis*length*.18,base+axis*length*.52,base+axis*length*.82,base+axis*length],
   [radius*.22,radius*.74,radius,radius*.59,radius*.11],tone.darkened(.056),8)
  surface.set_uv2(Vector2(-1,-1))
  return
 Forms.tube(surface,[base,base+axis*length*.18,base+axis*length*.52,base+axis*length*.82,base+axis*length],
  [radius*.22,radius*.60,radius*.75,radius*.51,radius*.080],tone.darkened(.19),7)
 for scale in 18:
  var t := float(scale)/18.0
  var heading := radial.rotated(axis,scale*2.399963)
  var roundness := .33+.67*sin(PI*pow(t,.77))
  var center := base+axis*length*(.060+t*.78)+heading*radius*roundness*.69
  var span := length*lerpf(.29,.175,smoothstep(.56,1.0,t))
  var exposed := scale==9
  var lift := 1.70 if exposed else 1.0
  var tint := tone.lightened(.11*sin(scale*2.13)+.15*(1.0-t))
  _bulrush_scale(surface,center,axis,heading,span,lift,tint)
  if exposed:
   var floret := center+axis*span*.47+heading*span*.30
   if stage==1:
    _bulrush_flower(surface,floret,axis,heading)
   else:
    _bulrush_achene(surface,floret,axis,heading)

static func _bulrush_scale(surface: SurfaceTool, base: Vector3, axis: Vector3, heading: Vector3,
 length: float, lift: float, tone: Color) -> void:
 var side := axis.cross(heading).normalized()
 var waist := base+axis*length*.25+heading*length*.085*lift
 var shoulder := base+axis*length*.56+heading*length*.125*lift
 var neck := base+axis*length*.75+heading*length*.148*lift
 var peak := base+axis*length*.88+heading*length*.167*lift
 var rim := side*length*.345
 var lip := side*length*.161
 var tip := peak+axis*length*.145+heading*length*.035
 var low := Vector2(.5,BULRUSH_SCALE_UV)
 var hub := Vector2(.5,BULRUSH_SCALE_UV+.51)
 var end := Vector2(.5,BULRUSH_SCALE_UV+.95)
 for edge: float in [-1.0,1.0]:
  var lower := waist+rim*edge*.79-heading*length*.055
  var wing := shoulder+rim*edge-heading*length*.083
  var midrim := neck+rim*edge*.81-heading*length*.058
  var upper := peak+lip*edge-heading*length*.014
  var uv_mid := Vector2(.5,BULRUSH_SCALE_UV+.24)
  var uv_lower := Vector2(.5+edge*.39,BULRUSH_SCALE_UV+.24)
  var uv_wing := Vector2(.5+edge*.5,BULRUSH_SCALE_UV+.55)
  var uv_neck := Vector2(.5,BULRUSH_SCALE_UV+.75)
  var uv_rim := Vector2(.5+edge*.41,BULRUSH_SCALE_UV+.75)
  var uv_lip := Vector2(.5+edge*.24,BULRUSH_SCALE_UV+.89)
  Forms.leaf_triangle(surface,base,waist,lower,low,uv_mid,uv_lower,tone.darkened(.04))
  Forms.leaf_triangle(surface,waist,shoulder,lower,uv_mid,hub,uv_lower,tone)
  Forms.leaf_triangle(surface,shoulder,wing,lower,hub,uv_wing,uv_lower,tone)
  Forms.leaf_triangle(surface,shoulder,neck,wing,hub,uv_neck,uv_wing,tone.lightened(.032))
  Forms.leaf_triangle(surface,neck,midrim,wing,uv_neck,uv_rim,uv_wing,tone.lightened(.036))
  Forms.leaf_triangle(surface,neck,peak,midrim,uv_neck,end,uv_rim,tone.lightened(.052))
  Forms.leaf_triangle(surface,midrim,peak,upper,uv_rim,end,uv_lip,tone)
  Forms.leaf_triangle(surface,upper,peak,tip,uv_lip,end,Vector2(.5,BULRUSH_SCALE_UV+.99),
   tone.lightened(.10))

static func _bulrush_flower(surface: SurfaceTool, base: Vector3, axis: Vector3, facing: Vector3) -> void:
 # Three anthers project past the scale. The style ends in two threadlike branches.
 var side := axis.cross(facing).normalized()
 surface.set_uv2(Vector2(.5,BULRUSH_FLOWER_UV))
 for stamen in 3:
  var ray := side.rotated(axis,stamen*TAU/3.0+.59)
  var joint := base+ray*.00033
  var foot := joint+ray*.00056+axis*.00148
  var tip := foot+axis*.00156+ray*.00018
  Forms.tube(surface,[joint,joint.lerp(foot,.57)-ray*.00019,foot],
   [.00011,.00010,.000067],Color("#b0a26a"),4)
  Forms.tube(surface,[foot,foot.lerp(tip,.17),foot.lerp(tip,.51),foot.lerp(tip,.83),tip],
   [.000115,.000229,.00027,.00021,.000087],Color("#bca371").lightened(.059*cos(stamen*2.41)),7,.75)
 var fork := base+axis*.00208
 Forms.tube(surface,[base,base.lerp(fork,.51)+facing*.00014,fork],[.000095,.000089,.000058],Color("#baaa82"),6)
 for half: float in [-1.0,1.0]:
  var end := fork+side*half*.00069+axis*.00109
  var elbow := fork+side*half*.00042+axis*.00037+facing*.00024
  Forms.tube(surface,[fork,elbow,elbow.lerp(end,.57)+facing*.000072,end],
   [.000074,.000070,.000043,.000014],Color("#d0c6a1"),6)
 surface.set_uv2(Vector2(-1,-1))

static func _bulrush_achene(surface: SurfaceTool, base: Vector3, axis: Vector3, facing: Vector3) -> void:
 var side := axis.cross(facing).normalized()
 var tip := base+axis*.00226
 var tone := Color("#503c32")
 surface.set_uv2(Vector2(.5,BULRUSH_ACHENE_UV))
 Forms.tube(surface,[base,base.lerp(tip,.16),base.lerp(tip,.39),base.lerp(tip,.62),base.lerp(tip,.84),tip],
  [.00021,.00056,.00089,.00102,.00071,.00010],tone,12,.58,.018)
 surface.set_uv2(Vector2(.5,BULRUSH_BRISTLE_UV))
 for bristle in 6:
  var ray := side.rotated(axis,bristle*TAU/6.0)
  var foot := base+ray*.00026
  var shoulder := base+ray*.00087+axis*.00108
  var end := base+ray*(.00062+.00036*absf(sin(bristle*2.1)))+axis*.00233
  var bend := shoulder.lerp(end,.54)+ray*.000105
  Forms.tube(surface,[foot,foot.lerp(shoulder,.51)+ray*.00014,shoulder,bend,end],
   [.000064,.000058,.000049,.000039,.000018],Color("#947457").lightened(.072*sin(bristle)),5)
  for tooth in 2:
   var at := shoulder.lerp(end,.23+.31*tooth)
   Forms.triangle(surface,at,at+ray*.00013-axis*.00015,at-axis*.00013,Color("#9a7f60"))
 surface.set_uv2(Vector2(-1,-1))

static func _northern_pipewort(surface: SurfaceTool, rng: RandomNumberGenerator, stage: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var olive := Color("#657344").lerp(Color("#79834c"),stage*.28)
 for leaf in rng.randi_range(9,15):
  var heading := _radial(phase+leaf*2.399963)
  var length := rng.randf_range(.044,.112)
  var lift := rng.randf_range(.023,.058)
  var root := heading*rng.randf_range(.001,.006)
  var path := PackedVector3Array()
  for sample in 7:
   var t := sample/6.0
   path.append(root+heading*length*pow(t,1.20)+Vector3.UP*lift*sin(PI*t*.59))
  _ribbon(surface,path,rng.randf_range(.0011,.0021),heading.cross(Vector3.UP),
   olive.lightened(rng.randf_range(-.12,.12)),false,false)
 for scape in 1+int(stage==1)+int(stage==2):
  var direction := _radial(phase+scape*2.399963)
  var base := direction*(.003+.006*scape)
  var lean := rng.randf_range(.009,.024)
  var height := PIPEWORT_SCAPE_HEIGHT*(1.0-.035*scape)
  var tip := base+Vector3.UP*height+direction*lean
  Forms.tube(surface,[base,base.lerp(tip,.45)-direction*.004,tip],
   [.00110,.00094,.00069],olive.lightened(.06),7)
  var old := stage==2 and scape==0
  var bract := Color("#635e53") if old else Color("#55584d")
  var radius := rng.randf_range(.0027,.0036)
  Forms.cluster(surface,tip,Vector3(radius,radius*.61,radius),phase,bract,8,4)
  var pale := Color("#af9b7b") if old else Color("#e7e6d5")
  var cap := tip+Vector3.UP*radius*.31
  Forms.cluster(surface,cap,Vector3(radius*.90,radius*.37,radius*.90),phase,pale.darkened(.10),8,4)
  for floret in 13:
   var rise := .12+.85*float(floret)/12.0
   var radial := _radial(phase+floret*2.399963)
   var crown := tip+Vector3.UP*(radius*.66*rise)+radial*radius*sqrt(1.0-rise*rise)
   var tuft := Vector3(.00045,.00052,.00045)*(1.16-.28*rise)
   Forms.cluster(surface,crown,tuft,phase,pale.lightened(rng.randf_range(-.22,.028)),5,3)

static func _water_plantain(surface: SurfaceTool, rng: RandomNumberGenerator, stage: int) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.008,.029,.14,6,361+stage,Color("#5e573a"))
 var phase := rng.randf_range(0.0,TAU)
 for leaf in 7:
  var bearing := _radial(phase+leaf*2.399963+rng.randf_range(-.18,.18))
  var foot := bearing*rng.randf_range(.009,.030)-Vector3.UP*.011
  var outer := leaf<4
  var height := rng.randf_range(.233,.347) if outer else rng.randf_range(.335,.465)
  var reach := rng.randf_range(.122,.192) if outer else rng.randf_range(.049,.104)
  var joint := foot+bearing*reach+Vector3.UP*height
  var span := rng.randf_range(.123,.200)*(1.0 if outer else .78)
  var elevation := span*(rng.randf_range(-.19,.22) if outer else rng.randf_range(.32,.78))
  var tip := joint+bearing*span+Vector3.UP*elevation
  var tint := Color("#406c3f").lerp(Color("#718b4b"),rng.randf_range(.11,.72))
  _plantain_petiole(surface,foot,joint,bearing,rng.randf_range(.0051,.0072),tint)
  _plantain_blade(surface,joint,tip,bearing,span*rng.randf_range(.238,.297),tint,phase+leaf*.78)
 if stage>0:
  _plantain_panicle(surface,rng,phase,stage)

static func _plantain_petiole(surface: SurfaceTool, foot: Vector3, joint: Vector3,
 bearing: Vector3, width: float, tone: Color) -> void:
 # The rounded shoulders of the petiole border a shallow channel.
 var profile := [Vector2(-.79,.35),Vector2(-.38,.59),Vector2(0,.30),Vector2(.38,.59),
  Vector2(.79,.35),Vector2(.78,-.35),Vector2(0,-.60),Vector2(-.78,-.35)]
 var middle := foot.lerp(joint,.52)-bearing*.047
 var side := bearing.cross(Vector3.UP)
 var before := PackedVector3Array()
 for row in 8:
  var t := row/7.0
  var center := foot.lerp(middle,t).lerp(middle.lerp(joint,t),t)
  var tangent := (middle-foot).lerp(joint-middle,t).normalized()
  var axis := tangent.cross(side).normalized()
  var radius := width*lerpf(1.16,.46,t)
  var ring := PackedVector3Array()
  for sample: Vector2 in profile:
   ring.append(center+radius*(side*sample.x+axis*sample.y))
  if row>0:
   var tint := tone.lerp(Color("#81845a"),.26+.19*exp(-7.0*t))
   for edge in ring.size():
    var next := (edge+1)%ring.size()
    var uv := Vector2(float(edge)/ring.size(),PLANTAIN_PETIOLE_UV)
    Forms.leaf_triangle(surface,before[edge],ring[edge],before[next],uv,uv,uv,tint)
    Forms.leaf_triangle(surface,ring[edge],ring[next],before[next],uv,uv,uv,tint)
  before = ring

static func _plantain_blade(surface: SurfaceTool, joint: Vector3, tip: Vector3,
 bearing: Vector3, width: float, tint: Color, phase: float) -> void:
 var side := bearing.cross(Vector3.UP)
 var before := PackedVector3Array()
 const ROWS := 20
 const COLUMNS := 6
 for row in ROWS+1:
  var t := float(row)/ROWS
  var spine := joint.lerp(tip,t)+Vector3.UP*width*(.45*sin(t*PI)-.24*t*t)
  spine += side*width*.15*sin(PI*t)*sin(phase)
  var half_width := width*(.018+.982*pow(sin(PI*pow(t,.80)),.81))*(1.10-.25*t)
  var line := PackedVector3Array()
  for column in COLUMNS+1:
   var u := 2.0*column/COLUMNS-1.0
   var bank := pow(absf(u),1.55)
   var wave := sin(t*17.0+u*1.85+phase)
   var curl := half_width*bank*(.061*wave-.19)+.075*u*half_width*sin(t*PI+phase)
   line.append(spine+side*half_width*u+Vector3.UP*curl)
  if row>0:
   var a := float(row-1)/ROWS
   var tone := tint.lightened(.028*sin(t*14.0+phase)-.028*t)
   for column in COLUMNS:
    var u := float(column)/COLUMNS
    var v := float(column+1)/COLUMNS
    Forms.leaf_triangle(surface,before[column],line[column],before[column+1],
     Vector2(u,a),Vector2(u,t),Vector2(v,a),tone)
    Forms.leaf_triangle(surface,line[column],line[column+1],before[column+1],
     Vector2(u,t),Vector2(v,t),Vector2(v,a),tone)
  before = line

static func _plantain_panicle(surface: SurfaceTool, rng: RandomNumberGenerator, phase: float, stage: int) -> void:
 var heading := _radial(phase+.91)
 var height := rng.randf_range(.81,.98)
 var foot := Vector3.DOWN*.008
 var first := heading*.039+Vector3.UP*height*.46
 var top := heading*.084+Vector3.UP*height
 var tone := Color("#778054")
 Forms.tube(surface,[foot,foot.lerp(first,.48)-heading*.018,first,first.lerp(top,.54),top],
  [.0050,.0044,.0036,.0022,.00091],tone.lerp(Color("#836f54"),.27),7,.86)
 for tier in 5:
  var t := tier/5.0
  var hub := first.lerp(top,t)
  for branch in 3:
   var bearing := _radial(phase+branch*TAU/3.0+tier*.59+rng.randf_range(-.12,.12))
   var length := lerpf(.215,.053,t)*rng.randf_range(.82,1.07)
   var elbow := hub+bearing*length*.42+Vector3.UP*rng.randf_range(.018,.035)
   var reach := hub+bearing*length+Vector3.UP*rng.randf_range(.042,.083)
   Forms.tube(surface,[hub,hub.lerp(elbow,.48),elbow,elbow.lerp(reach,.57)+Vector3.UP*.006,reach],
    [.00193,.0015,.00105,.00073,.00036],tone,5)
   surface.set_uv2(Vector2(.5,PLANTAIN_BRACT_UV))
   var bract := hub+bearing*.012+Vector3.UP*.027
   Forms.triangle(surface,hub-bearing.cross(Vector3.UP)*.0022,bract,
    hub+bearing.cross(Vector3.UP)*.0022,Color("#85916a"))
   surface.set_uv2(Vector2(-1,-1))
   _plantain_head(surface,reach,bearing,stage,stage==1 and (tier+branch)%3==1)
   if tier<3:
    for branchlet: float in [-1.0,1.0]:
     var radial := bearing.rotated(Vector3.UP,branchlet*rng.randf_range(.53,.88))
     var side_tip := elbow+radial*length*.35+Vector3.UP*rng.randf_range(.021,.063)
     Forms.tube(surface,[elbow,elbow.lerp(side_tip,.50)+Vector3.UP*.006,side_tip],
      [.00091,.00056,.00033],tone,4)
     _plantain_head(surface,side_tip,radial,stage,branchlet<0.0 and tier%2==0)
 _plantain_head(surface,top,heading,stage,true)

static func _plantain_head(surface: SurfaceTool, center: Vector3, facing: Vector3, stage: int, closed: bool) -> void:
 var green := Color("#829555") if stage==1 else Color("#8a7851")
 for sepal in 3:
  var out := facing.rotated(Vector3.UP,sepal*TAU/3.0)
  var base := center-Vector3.UP*(.00028 if stage==2 else 0.0)
  var lift := .00031 if stage==2 else .00090
  Forms.leaflet(surface,base,base+out*.00215+Vector3.UP*lift,out.cross(Vector3.UP),
   .00096,.00031,green)
 if stage==2:
  _plantain_fruit_ring(surface,center,facing)
 elif closed:
  surface.set_uv2(Vector2(.5,PLANTAIN_BUD_UV))
  Forms.cluster(surface,center+Vector3.UP*.00174,
   Vector3(.00184,.00218,.00184),.29,Color("#dad5b9"),7,4,.17)
  surface.set_uv2(Vector2(-1,-1))
 else:
  _plantain_open_flower(surface,center,facing)

static func _plantain_open_flower(surface: SurfaceTool, center: Vector3, facing: Vector3) -> void:
 # The thin white petals widen toward their faintly ragged outer edges.
 var outline := [Vector2(0.0,.08),Vector2(-.46,.26),Vector2(-.77,.48),Vector2(-.83,.68),
  Vector2(-.69,.86),Vector2(-.47,.96),Vector2(-.20,.991),Vector2(.0,1.014),
  Vector2(.22,.990),Vector2(.43,.969),Vector2(.69,.866),Vector2(.82,.70),
  Vector2(.79,.50),Vector2(.46,.28)]
 for petal in 3:
  var ray := facing.rotated(Vector3.UP,petal*TAU/3.0+.44)
  var across := ray.cross(Vector3.UP)
  var length := .0046*(1.0+.054*sin(petal*2.3))
  var shoulder := center+ray*length*.56+Vector3.UP*.00093
  var points := PackedVector3Array()
  var uvs := PackedVector2Array()
  var white := Color("#f7eee7").lerp(Color("#e7d6e9"),.27+.22*sin(petal*2.2))
  for edge: Vector2 in outline:
   var rise := .00033+.00052*sin(PI*clampf(edge.y,0.0,1.0))+.00035*edge.x*edge.x
   points.append(center+ray*length*edge.y+across*length*.52*edge.x+Vector3.UP*rise)
   uvs.append(Vector2(edge.y,PLANTAIN_PETAL_UV))
  var hub := Vector2(.56,PLANTAIN_PETAL_UV)
  for edge in points.size():
   var next := (edge+1)%points.size()
   Forms.leaf_triangle(surface,shoulder,points[edge],points[next],hub,uvs[edge],uvs[next],white)
 surface.set_uv2(Vector2(.5,PLANTAIN_ANTHER_UV))
 for pair in 3:
  for offset: float in [-.21,.21]:
   var ray := facing.rotated(Vector3.UP,pair*TAU/3.0+offset+.56)
   var foot := center+ray*.00101+Vector3.UP*.00072
   var head := foot+ray*.00028+Vector3.UP*.00111
   Forms.tube(surface,[foot,foot.lerp(head,.63)-ray*.00014,head],
    [.000106,.000089,.000062],Color("#e4d5a4"),4)
   Forms.cluster(surface,head,Vector3(.00027,.00045,.00025),.59,Color("#e0ba61"),6,3,.15)
 surface.set_uv2(Vector2(-1,-1))
 for pistil in 16:
  var ray := facing.rotated(Vector3.UP,pistil*TAU/16.0)
  var ovary := center+ray*.00073+Vector3.UP*.00098
  Forms.cluster(surface,ovary,Vector3(.00017,.00029,.00016),.2,Color("#9fab64"),5,2,.08)

static func _plantain_fruit_ring(surface: SurfaceTool, center: Vector3, facing: Vector3) -> void:
 # A single wheel of compressed achenes leaves the middle of the receptacle open.
 Forms.cluster(surface,center+Vector3.UP*.00035,
  Vector3(.00195,.00037,.00195),.43,Color("#716148"),9,3,.06)
 for achene in 17:
  var ray := facing.rotated(Vector3.UP,achene*TAU/17.0)
  var cross := Vector3.UP.cross(ray)
  var lift := .00010*sin(achene*2.47)
  var inner := center+ray*.00096+Vector3.UP*(.00095+lift)
  var neck := center+ray*.00163+Vector3.UP*(.00107+lift)
  var back := center+ray*.00255+Vector3.UP*(.00088+lift)
  var outer := center+ray*.00318+Vector3.UP*(.00066+lift)
  var tint := Color("#69563f").lerp(Color("#a58c66"),.34+.27*sin(achene*2.3))
  var narrow := PackedVector3Array()
  var broad := PackedVector3Array()
  const SIDES := 8
  for face in SIDES:
   var angle := face*TAU/SIDES
   var ridge := cos(angle)
   var profile := Vector3.UP*(ridge-.11*pow(maxf(ridge,0.0),8.0))
   narrow.append(neck+profile*.00043+cross*sin(angle)*.00034)
   broad.append(back+profile*.00065+cross*sin(angle)*.00047)
  for face in SIDES:
   var next := (face+1)%SIDES
   var u := Vector2(float(face)/SIDES,PLANTAIN_ACHENE_UV)
   var v := Vector2(float(face+1)/SIDES,PLANTAIN_ACHENE_UV)
   var middle := u.lerp(v,.5)
   Forms.leaf_triangle(surface,inner,narrow[face],narrow[next],middle,u,v,tint.darkened(.13))
   Forms.leaf_triangle(surface,narrow[face],broad[face],narrow[next],u,u,v,tint)
   Forms.leaf_triangle(surface,broad[face],broad[next],narrow[next],u,v,v,tint)
   Forms.leaf_triangle(surface,broad[face],outer,broad[next],u,middle,v,tint.darkened(.12))


static func _stargrass(surface: SurfaceTool, rng: RandomNumberGenerator, stage: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var flow := _radial(phase)
 for stem in 5:
  var bearing := _radial(phase+stem*2.399963)
  var root := Vector3.DOWN*STARGRASS_STEM_DEPTH+bearing*rng.randf_range(.017,.049)
  var flowering := (stage==0 and stem<4) or (stage==1 and stem%2==0)
  var tip_y := rng.randf_range(-.048,-.022) if flowering else rng.randf_range(-.157,-.082)
  var tip := bearing*rng.randf_range(.051,.117)+flow*.065+Vector3.UP*tip_y
  var green := Color("#4d7439").lerp(Color("#839f55"),rng.randf_range(.12,.85))
  var nodes := _stargrass_shoot(surface,rng,root,tip,flow,green,13,.0025)
  if stem%2==0:
   var fork := nodes[7]
   var branch := tip+bearing*.038+flow*.036-Vector3.UP*rng.randf_range(.09,.146)
   _stargrass_shoot(surface,rng,fork,branch,flow.rotated(Vector3.UP,.26),green.lightened(.055),7,.0015)
  if flowering:
   _stargrass_flower(surface,tip,bearing,rng.randf_range(.0105,.014),phase+stem*.73)
  elif stage<2:
   _stargrass_spathe(surface,tip,bearing,STARGRASS_CLOSED_UV)
  else:
   _stargrass_capsule(surface,tip,bearing,stem%2==0)

static func _stargrass_shoot(surface: SurfaceTool, rng: RandomNumberGenerator, root: Vector3,
 tip: Vector3, flow: Vector3, tone: Color, segments: int, radius: float) -> PackedVector3Array:
 var points := PackedVector3Array()
 var radii := PackedFloat32Array()
 for row in segments+1:
  var t := float(row)/segments
  points.append(root.lerp(tip,t)+flow*sin(t*PI)*radius*15.0)
  radii.append(radius*lerpf(1.0,.44,t))
 Forms.tube(surface,points,radii,tone.darkened(.13),5)
 # The stalkless blades alternate at the nodes and sweep downstream.
 for node in range(1,segments):
  var side := 1.0 if node%2==0 else -1.0
  var heading := flow.rotated(Vector3.UP,side*rng.randf_range(.36,1.30))
  var base := points[node]
  var length := rng.randf_range(.052,.106)
  var reach := base+heading*length*.56+flow*length*.28
  reach.y += rng.randf_range(-.016,.009)
  var middle := base.lerp(reach,.42)+heading*length*.095+Vector3.UP*.014
  var shoulder := base.lerp(middle,.52)+Vector3.UP*.004
  var bend := middle.lerp(reach,.59)+heading*length*.062
  var across := heading.cross(Vector3.UP).rotated(heading,side*rng.randf_range(.14,.84))
  _ribbon(surface,[base,shoulder,middle,bend,reach],rng.randf_range(.0016,.0024),
   across,tone.lightened(rng.randf_range(-.065,.082)))
 return points

static func _stargrass_spathe(surface: SurfaceTool, base: Vector3, heading: Vector3,
 tag := -1.0) -> Vector3:
 var across := heading.cross(Vector3.UP)
 var hood := base+heading*.004+Vector3.UP*.019
 var rings: Array[PackedVector3Array] = []
 # A curved, folded bract wraps around the flower with a slit between its lips.
 for row in 6:
  var t := row/5.0
  var width := .0033*(.035+.965*pow(sin(PI*t),.85))
  var center := base.lerp(hood,t)-heading*sin(PI*t)*.002
  var ring := PackedVector3Array()
  for edge in 7:
   var angle := lerpf(.26,TAU-.26,edge/6.0)
   ring.append(center+width*(heading*cos(angle)*.71+across*sin(angle)))
  rings.append(ring)
 for row in 5:
  for edge in 6:
   var uv := Vector2((edge+.5)/6.0,tag)
   var tint := Color("#748d4c").lightened(.088*cos(edge*TAU/6.0))
   Forms.leaf_triangle(surface,rings[row][edge],rings[row+1][edge],rings[row][edge+1],uv,uv,uv,tint)
   Forms.leaf_triangle(surface,rings[row+1][edge],rings[row+1][edge+1],rings[row][edge+1],uv,uv,uv,tint)
 return base+heading*.002+Vector3.UP*.010

static func _stargrass_flower(surface: SurfaceTool, base: Vector3, heading: Vector3,
 size: float, phase: float) -> void:
 var lip := _stargrass_spathe(surface,base,heading)
 var center := Vector3(lip.x,lerpf(.072,.096,(size-.0105)/.0035),lip.z)+heading*.017
 var throat := center-Vector3.UP*.005
 Forms.tube(surface,[lip,lip.lerp(throat,.39)-heading*.005,throat,center],
  [.0011,.0008,.0010,.0018],Color("#baba62"),6)
 var yellow := Color("#f2d655")
 for tepal in 6:
  var ray := _radial(phase+tepal*TAU/6)
  var length := size*(.96+.04*cos(tepal*2.1))
  var foot := center+ray*.0008
  var shoulder := foot+ray*length*.29+Vector3.UP*size*.066
  var middle := foot+ray*length*.58+Vector3.UP*size*.13
  var end := foot+ray*length+Vector3.UP*size*.07
  _ribbon(surface,[foot,shoulder,middle,middle.lerp(end,.53)+Vector3.UP*size*.05,end],
   size*.137,ray.cross(Vector3.UP),yellow.lightened(.055*sin(tepal*1.8)),false,false,STARGRASS_TEPAL_UV)
 for stamen in 3:
  var ray := _radial(phase+stamen*TAU/3)
  var foot := center+ray*size*.127
  var anther := foot+ray*size*.075+Vector3.UP*size*.23
  Forms.tube(surface,[foot,anther],[size*.024,size*.016],Color("#edd996"),4)
  Forms.cluster(surface,anther,Vector3(.00058,.00134,.00058),phase,Color("#dfb147"),5,3,.19)
 Forms.tube(surface,[center,center+Vector3.UP*size*.31],[size*.024,size*.038],Color("#f4e6a0"),5)

static func _stargrass_capsule(surface: SurfaceTool, base: Vector3, heading: Vector3,
 ripe: bool) -> void:
 var lip := _stargrass_spathe(surface,base,heading)
 var foot := lip-heading*.001-Vector3.UP*.006
 var body := foot+heading*.003+Vector3.UP*.006
 var tip := foot+heading*.007+Vector3.UP*.013
 var tone := Color("#51413a") if ripe else Color("#9a9d59")
 surface.set_uv2(Vector2(.5,STARGRASS_CAPSULE_UV))
 Forms.tube(surface,[foot,foot.lerp(body,.5),body,body.lerp(tip,.58),tip],
  [.0008,.0023,.0026,.0018,.00018],tone,9,.86,.04)
 surface.set_uv2(Vector2(-1,-1))

static func _jack_in_the_pulpit(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var face := _radial(phase-.84)
 var base := Vector3.DOWN*.012
 var top := face*.027+Vector3.UP*(.217+.027*variant)
 var stalk_color := Color("#788049") if variant<2 else Color("#8a8853")
 Forms.tube(surface,[base,top*.49-face*.013,top],[.0049,.0038,.0028],stalk_color,8)
 if variant==2:
  _jack_berries(surface,rng,top,face,phase)
  return

 for leaf in variant+1:
  var heading := _radial(phase+leaf*2.49)
  var fork := heading*(.066+.023*leaf)+Vector3.UP*(.317+.057*variant-.061*leaf)
  var petiole := rng.randf_range(.92,1.10)
  Forms.tube(surface,[base,base.lerp(fork,.55)-heading*.017,fork],[.0045,.0037,.0022],
   Color("#74864d"),7)
  for leaflet in 3:
   var central := leaflet==1
   var side := float(leaflet-1)
   var ray := heading.rotated(Vector3.UP,side*rng.randf_range(1.36,1.75))
   var foot := fork+ray*(.017 if central else .006)
   var span := petiole*rng.randf_range(.129,.163)*(1.0 if central else .81)
   var tip := foot+ray*span+Vector3.UP*span*rng.randf_range(-.24,-.05)
   var width := span*(.283 if central else .307)
   Forms.tube(surface,[fork,foot],[.0018,.0013],Color("#829651"),5)
   var green := Color("#4e763e").lightened(rng.randf_range(-.042,.11)+.053*leaf)
   var outline: Array = []
   for sample in 20:
    var theta := TAU*sample/20.0
    var t := .5-.5*cos(theta)
    var asymmetry := 1.0+side*.23*sin(theta)*(1.0-.56*t)
    var shoulder := pow(absf(sin(theta)),1.26)*(1.20-.45*t)
    outline.append(Vector2(signf(sin(theta))*shoulder*asymmetry,t))
   _outline_leaf(surface,outline,foot,tip,ray.cross(Vector3.UP)*width,span*.061,green)
 _jack_spathe(surface,top,face,variant==1)

static func _jack_spathe(surface: SurfaceTool, foot: Vector3, face: Vector3, striped: bool) -> void:
 var side := face.cross(Vector3.UP)
 var rings: Array[PackedVector3Array] = []
 const SPATHE_SLICES := 56
 const TUBE_ROWS := 9
 const HOOD_ROWS := 12
 const MOUTH_ARC := 1.89
 const MOUTH_RADIUS := .020
 const MOUTH_HEIGHT := .049
 for row in TUBE_ROWS+1:
  var t := float(row)/TUBE_ROWS
  var flare := smoothstep(.63,1.0,t)
  var ring := PackedVector3Array()
  var radius := lerpf(.0034,MOUTH_RADIUS,.51*sin(t*PI*.5)+.49*pow(t,2.6))
  for col in SPATHE_SLICES+1:
   var u := 2.0*col/SPATHE_SLICES-1.0
   var angle := u*lerpf(3.12,MOUTH_ARC,flare)
   var rim := -face*cos(angle)+side*sin(angle)*1.06
   var pleat := 1.0+.032*cos(u*TAU*5.0)*t
   ring.append(foot+rim*radius*pleat+Vector3.UP*(MOUTH_HEIGHT*t-.014*flare*pow(absf(u),1.4)))
  rings.append(ring)

 # The open sides of the sheath run continuously into the overhanging hood.
 var hood_root := foot-face*MOUTH_RADIUS+Vector3.UP*MOUTH_HEIGHT
 var hood_peak := foot-face*.026+Vector3.UP*.099
 var hood_brow := foot+face*.043+Vector3.UP*.095
 var hood_tip := foot+face*.056+Vector3.UP*.041+side*.005
 for row in range(1,HOOD_ROWS+1):
  var t := float(row)/HOOD_ROWS
  var center := hood_root.bezier_interpolate(hood_peak,hood_brow,hood_tip,t)
  var width := (.022+.011*sin(PI*t))*(1.0-pow(t,2.25))
  var band := PackedVector3Array()
  for col in SPATHE_SLICES+1:
   var u := 2.0*col/SPATHE_SLICES-1.0
   var original := rings[TUBE_ROWS][col]-hood_root
   var roll := -.009*pow(absf(u),1.6)*sin(PI*t)+.0028*u*u*u*sin(2.0*PI*t)
   var drape := side*u*width+Vector3.UP*roll
   band.append(center+original.lerp(drape,smoothstep(0.0,.38,t)))
  rings.append(band)

 var stripe_offset := 2.0 if striped else 0.0
 var tint := Color("#81934e") if striped else Color("#9bac59")
 for row in rings.size()-1:
  for col in SPATHE_SLICES:
   var a := rings[row][col]
   var b := rings[row+1][col]
   var c := rings[row][col+1]
   var d := rings[row+1][col+1]
   var low := Vector2(float(col)/SPATHE_SLICES,float(row)/(TUBE_ROWS+HOOD_ROWS))
   var high := Vector2(float(col+1)/SPATHE_SLICES,float(row+1)/(TUBE_ROWS+HOOD_ROWS))
   var uv_a := Vector2(low.x+stripe_offset,JACK_SPATHE_UV-.08*low.y)
   var uv_b := Vector2(low.x+stripe_offset,JACK_SPATHE_UV-.08*high.y)
   var uv_c := Vector2(high.x+stripe_offset,JACK_SPATHE_UV-.08*low.y)
   var uv_d := Vector2(high.x+stripe_offset,JACK_SPATHE_UV-.08*high.y)
   Forms.leaf_triangle(surface,a,b,c,uv_a,uv_b,uv_c,tint)
   if row<rings.size()-2:
    Forms.leaf_triangle(surface,c,b,d,uv_c,uv_b,uv_d,tint)

 var jack := foot+face*.003
 var jack_tint := Color("#776057") if striped else Color("#9baa5e")
 Forms.tube(surface,[jack,jack+Vector3.UP*.019,jack+Vector3.UP*.043,jack+Vector3.UP*.054],
  [.0045,.0050,.0064,.0058],jack_tint,11)
 Forms.cluster(surface,jack+Vector3.UP*.054,Vector3(.0058,.0033,.0058),.5,jack_tint.lightened(.028),11,5,.2)
 for floret in 13:
  var ray := _radial(floret*2.399963)
  var floret_at := jack+ray*.0043+Vector3.UP*(.006+.022*floret/13.0)
  Forms.cluster(surface,floret_at,Vector3(.0013,.00175,.0013),floret,jack_tint.lightened(.17),5,3,.3)

static func _jack_berries(surface: SurfaceTool, rng: RandomNumberGenerator, foot: Vector3,
                          face: Vector3, phase: float) -> void:
 var top := foot+Vector3.UP*.054+face*.011
 Forms.tube(surface,[foot,foot.lerp(top,.56),top],[.0058,.0055,.0025],Color("#857540"),7)
 var stem_dry := Color("#8a754a")
 var remnants := foot+Vector3.UP*.007
 var strip := face.cross(Vector3.UP)*.0054
 var bend := remnants-face*.008-Vector3.UP*.012
 var tip := remnants-face*.020-Vector3.UP*.024
 Forms.triangle(surface,remnants,bend-strip,bend+strip,stem_dry)
 Forms.triangle(surface,bend-strip,tip,bend+strip,stem_dry.darkened(.13))
 var fruit_rings := [Vector2(.008,4),Vector2(.013,7),Vector2(.015,8),Vector2(.014,8),
  Vector2(.011,7),Vector2(.008,5),Vector2(.004,3)]
 surface.set_uv2(Vector2(.5,JACK_FRUIT_UV))
 for row in fruit_rings.size():
  var ring: Vector2 = fruit_rings[row]
  var t := float(row)/(fruit_rings.size()-1)
  var axis := foot.lerp(top,t)
  for berry in int(ring.y):
   var angle := phase+(berry+.5*(row%2))*TAU/ring.y+rng.randf_range(-.083,.083)
   var offset := _radial(angle)*ring.x*rng.randf_range(.92,1.1)
   var center := axis+offset+Vector3.UP*rng.randf_range(-.0013,.0013)
   var radius := rng.randf_range(.0046,.0058)
   var tint := Color("#b52e1e").lerp(Color("#dc4c24"),rng.randf_range(.05,.90))
   Forms.cluster(surface,center,Vector3(radius,radius*rng.randf_range(1.06,1.32),radius),
    angle,tint,10,6,.27)
 surface.set_uv2(Vector2(-1,-1))

static func _water_marigold(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var lean := _radial(phase)
 var bank := lean.cross(Vector3.UP)
 var reach := rng.randf_range(.044,.088)
 var leaf_hue := Color("#486c32").lerp(Color("#71883f"),rng.randf_range(.14,.65))
 var stem := Color("#637842")
 var path := PackedVector3Array()
 var radii := PackedFloat32Array()
 for row in 8:
  var t := row/7.0
  var y := lerpf(-WATER_MARIGOLD_STEM_DEPTH,-.058,pow(t,.87))
  var at := Vector3.UP*y+lean*reach*t+bank*.026*sin(t*PI*1.2)
  path.append(at)
  radii.append(lerpf(.0035,.0019,t))
  if row>0:
   var fan := (.035+.029*sin(t*PI*.82))*rng.randf_range(.87,1.14)
   _water_marigold_fans(surface,at,phase+row*PI*.5+.12*sin(row),fan,leaf_hue.lightened(.09*t))
 var seam := path[-1]
 var transition := seam+lean*.008+Vector3.UP*.048
 path.append(transition)
 radii.append(.00186)
 for side in 2:
  _water_marigold_transition(surface,transition,_radial(phase+side*PI+.51),leaf_hue)
 for row in 2:
  var at := seam+lean*(.009+.012*row)+Vector3.UP*(.093+.057*row)
  path.append(at)
  radii.append(.0018-.00021*row)
  var leaf_phase := phase+.51+(row+1)*PI*.5
  for side in 2:
   var ray := _radial(leaf_phase+side*PI)
   var length := rng.randf_range(.032,.044)*lerpf(1.0,.81,float(row))
   var blade := at+ray*length+Vector3.UP*length*(.17-.16*row)
   _outline_leaf(surface,WATER_MARIGOLD_LEAF,at,blade,ray.cross(Vector3.UP)*length*.218,
    length*.054,leaf_hue.lightened(.10))
 var tip := path[-1]+lean*(.015+.004*variant)+Vector3.UP*(.045+.010*variant)
 path.append(tip)
 radii.append(.00134)
 surface.set_uv2(Vector2(.5,WATER_MARIGOLD_STEM_UV))
 Forms.tube(surface,path,radii,stem,7)
 surface.set_uv2(Vector2(-1,-1))
 _water_marigold_head(surface,tip,phase,variant)

static func _water_marigold_fans(surface: SurfaceTool, node: Vector3, phase: float,
                                length: float, tint: Color) -> void:
 # Two opposite leaves divide at the stem into six main lobes.
 for leaf in 2:
  for lobe in 3:
   var ray := _radial(phase+leaf*PI+(lobe-1)*.87)
   var edge := ray.cross(Vector3.UP)
   var lift := .15*cos(phase+lobe*1.3+leaf)
   var root_ray := ray+Vector3.UP*lift
   var lobe_length := length*(.87+.13*cos((lobe-1)*1.1))
   var middle := node+root_ray*lobe_length*.53+Vector3.UP*lobe_length*.061
   var tip := node+root_ray*lobe_length-Vector3.UP*lobe_length*.14
   _water_marigold_thread(surface,node,middle,.00053,tint)
   _water_marigold_thread(surface,middle,tip,.00035,tint.lightened(.06))
   for fork in 4:
    var reach := (fork+.81)/5.0
    var point := node.lerp(middle,reach/.53) if reach<.53 else middle.lerp(tip,(reach-.53)/.47)
    for side: float in [-1.0,1.0]:
     var prong := (ray*.68+edge*side*.66+Vector3.UP*(lift+.083*side)).normalized()
     var elbow := point+prong*length*(.19-.021*fork)
     var end := elbow+(prong*.90+ray*.10-Vector3.UP*.15)*length*(.22-.026*fork)
     _water_marigold_thread(surface,point,elbow,.00032,tint)
     _water_marigold_thread(surface,elbow,end,.00023,tint.lightened(.10))
     var branch := elbow+(prong*.62+ray*.42+edge*.22*side+Vector3.UP*.14)*length*.14
     _water_marigold_thread(surface,elbow,branch,.00019,tint)

static func _water_marigold_thread(surface: SurfaceTool, base: Vector3, tip: Vector3,
                                   width: float, tint: Color) -> void:
 # A shallow fold gives the capillary tips a silhouette from above and below.
 var side := (tip-base).cross(Vector3.UP).normalized()
 var ridge := base.lerp(tip,.38)+Vector3.UP*width*.28
 var left := ridge-side*width
 var right := ridge+side*width
 var uv := Vector2(.5,WATER_MARIGOLD_FAN_UV)
 Forms.leaf_triangle(surface,base,left,ridge,uv,uv,uv,tint)
 Forms.leaf_triangle(surface,base,ridge,right,uv,uv,uv,tint)
 Forms.leaf_triangle(surface,left,tip,ridge,uv,uv,uv,tint)
 Forms.leaf_triangle(surface,ridge,tip,right,uv,uv,uv,tint)

static func _water_marigold_transition(surface: SurfaceTool, joint: Vector3, ray: Vector3, tint: Color) -> void:
 var across := ray.cross(Vector3.UP)
 var blade := joint+ray*.025+Vector3.UP*.011
 var seam := joint.lerp(blade,.52)+Vector3.UP*.001
 var uv := Vector2(.5,WATER_MARIGOLD_TRANSITION_UV)
 # The first solid blade is cleft almost to the midrib near the waterline.
 for side: float in [-1.0,1.0]:
  var current := joint
  for i in 4:
   var t := .20+.17*i
   var width := .0073*(1.0-.16*i)
   var tooth := joint.lerp(blade,t+.066)+across*side*width
   var notch := joint.lerp(blade,t+.12)+across*side*width*.29
   Forms.leaf_triangle(surface,current,tooth,seam,uv,uv,uv,tint)
   Forms.leaf_triangle(surface,tooth,notch,seam,uv,uv,uv,tint)
   current = notch
  Forms.leaf_triangle(surface,current,blade,seam,uv,uv,uv,tint)

static func _water_marigold_head(surface: SurfaceTool, at: Vector3, phase: float, variant: int) -> void:
 var green := Color("#647747") if variant<2 else Color("#7c714a")
 var throat := at+Vector3.UP*.0047
 Forms.cluster(surface,throat,Vector3(.0059,.0048,.0059),phase,green.darkened(.07),11,4)
 surface.set_uv2(Vector2(.5,WATER_MARIGOLD_BRACT_UV))
 for bract in 8:
  var ray := _radial(phase+bract*TAU/8.0)
  var base := at+ray*.0016
  var tip := at+ray*(.0033 if variant==0 else .0060)+Vector3.UP*(.0103 if variant==0 else .0071)
  _water_marigold_bract(surface,base,tip,ray,.00215,green.lightened(.18))
 for bract in 6:
  var ray := _radial(phase+.31+bract*TAU/6.0)
  var lift := .0062 if variant==0 else .0027
  _water_marigold_bract(surface,at,at+ray*.0067+Vector3.UP*lift,ray,.00188,green.lightened(.06))
 surface.set_uv2(Vector2(-1,-1))
 match variant:
  0:
   surface.set_uv2(Vector2(.5,WATER_MARIGOLD_BUD_UV))
   Forms.cluster(surface,throat+Vector3.UP*.004,Vector3(.00455,.0043,.00455),
    phase,Color("#a4a358"),10,5,.083)
   surface.set_uv2(Vector2(-1,-1))
  1:
   _water_marigold_bloom(surface,throat,phase)
  2:
   _water_marigold_fruit_head(surface,throat,phase)

static func _water_marigold_bract(surface: SurfaceTool, base: Vector3, tip: Vector3,
                                 ray: Vector3, width: float, tint: Color) -> void:
 var side := ray.cross(Vector3.UP)*width
 var shoulder := base.lerp(tip,.61)
 var ridge := shoulder+ray*.00065
 var left := shoulder-side
 var right := shoulder+side
 Forms.triangle(surface,base,left,ridge,tint.darkened(.09))
 Forms.triangle(surface,left,tip,ridge,tint.darkened(.05))
 Forms.triangle(surface,base,ridge,right,tint)
 Forms.triangle(surface,ridge,tip,right,tint.lightened(.08))

static func _water_marigold_bloom(surface: SurfaceTool, throat: Vector3, phase: float) -> void:
 var disc := throat+Vector3.UP*.0032
 Forms.cluster(surface,disc,Vector3(.00545,.0019,.00545),phase,Color("#bd8c2d"),12,4)
 for floret in 25:
  var angle := phase+floret*2.39996
  var ray := _radial(angle)
  var radius := sqrt((floret+.44)/25.0)
  var base := disc+ray*.0048*radius-Vector3.UP*.00060
  var shoulder := base+Vector3.UP*(.0032+.00065*(1.0-radius))
  surface.set_uv2(Vector2(.5,WATER_MARIGOLD_DISC_UV))
  var tint := Color("#d6a12e").lerp(Color("#edbc39"),radius)
  Forms.tube(surface,[base,shoulder],[.00030,.00070],tint,5)
  for tooth in 5:
   var out := _radial(angle+tooth*TAU/5.0)
   var side := out.cross(Vector3.UP)
   var rim := shoulder+out*.00061
   Forms.triangle(surface,rim-side*.00038,rim+side*.00038,
    rim+out*.00030+Vector3.UP*.00048,tint.lightened(.11))
  surface.set_uv2(Vector2(-1,-1))
 for index in 8:
  var angle := phase+index*TAU/8.0+.063*sin(index*4.03)
  var ray := _radial(angle)
  var base := disc+ray*.00465-Vector3.UP*.00075
  _water_marigold_ray(surface,base,ray,.0127+.00175*sin(index*4.8+phase),index)

static func _water_marigold_ray(surface: SurfaceTool, base: Vector3, ray: Vector3,
                                length: float, index: int) -> void:
 # The oblong ray widens at its end, with small notches in the rounded rim.
 var across := ray.cross(Vector3.UP)
 var outline := [Vector2(-.14,.03),Vector2(-.54,.26),Vector2(-.83,.51),Vector2(-.95,.74),
  Vector2(-.79,.90),Vector2(-.48,.982),Vector2(-.26,.963),Vector2(0.0,1.005),
  Vector2(.28,.977),Vector2(.49,.984),Vector2(.78,.938),Vector2(.96,.77),
  Vector2(.88,.53),Vector2(.56,.27),Vector2(.16,.036)]
 var color := Color("#efbe24").lerp(Color("#f7d547"),.28+.24*sin(index*2.1))
 var hub := base+ray*length*.61+Vector3.UP*.00135
 var points := PackedVector3Array()
 for mark: Vector2 in outline:
  var cup := .00145*sin(mark.y*PI*.66)+.00074*mark.x*mark.x+.00092*sin(index*2.9)*mark.y
  points.append(base+ray*length*mark.y+across*mark.x*length*.183+Vector3.UP*cup)
 var uv := Vector2(.61,WATER_MARIGOLD_RAY_UV)
 for edge in points.size():
  var next := (edge+1)%points.size()
  surface.set_uv(Vector2(.5,.61))
  surface.set_uv2(uv)
  surface.set_color(color)
  surface.add_vertex(hub)
  for margin: int in [edge,next]:
   var mark: Vector2 = outline[margin]
   surface.set_uv(Vector2(.5+.5*mark.x,mark.y))
   surface.set_uv2(Vector2(mark.y,WATER_MARIGOLD_RAY_UV))
   surface.add_vertex(points[margin])
 surface.set_uv(Vector2.ZERO)
 surface.set_uv2(Vector2(-1,-1))

static func _water_marigold_fruit_head(surface: SurfaceTool, center: Vector3, phase: float) -> void:
 const FRUITS := 14
 for fruit in FRUITS:
  var angle := phase+fruit*2.39996
  var radial := _radial(angle)
  var reach := sqrt((fruit+.5)/FRUITS)
  var seat := center+radial*.0045*reach+Vector3.UP*.0019*(1.0-reach)
  var axis := (Vector3.UP.lerp(radial,.52*reach)).normalized()
  var end := seat+axis*(.0109+.0014*sin(angle*3.9))
  var tone := Color("#635039").lerp(Color("#99805a"),.37+.24*sin(angle*4.2))
  surface.set_uv2(Vector2(.5,WATER_MARIGOLD_FRUIT_UV))
  Forms.tube(surface,[seat,seat.lerp(end,.22),seat.lerp(end,.85),end],
   [.00055,.00105,.00099,.00080],tone,6,.86,.056)
  Forms.cluster(surface,end,Vector3(.00068,.00027,.00068),angle,tone.lightened(.05),6,2,.0)
  var across := radial.cross(axis).normalized()
  var tangent := axis.cross(across).normalized()
  var awns := 3+fruit%3
  for awn in awns:
   var yaw := angle+TAU*awn/awns
   var outward := tangent*cos(yaw)+across*sin(yaw)
   var base := end+outward*.00058
   var length := .0159+.0038*sin(yaw*2.14+fruit)
   var curve := base+(axis*.27+outward*.13)*length
   var hinge := base+(axis*.52+outward*.355)*length
   var tip := base+(axis*.75+outward*(.66+.064*sin(yaw*1.8)))*length
   var awn_tone := tone.lerp(Color("#b59a6d"),.39)
   surface.set_uv2(Vector2(.5,WATER_MARIGOLD_AWN_UV))
   Forms.tube(surface,[base,curve,hinge,tip],[.00016,.000145,.000108,.000049],awn_tone,4)
   surface.set_uv2(Vector2(.5,WATER_MARIGOLD_BARB_UV))
   # The hooks are restricted to the distal quarter and point back toward the fruit.
   var back := (hinge-tip).normalized()
   var barb_side := outward.cross(back).normalized()
   for barb in 3:
    var point := hinge.lerp(tip,.53+.18*barb)
    var offset := barb_side*(.00036 if barb%2==0 else -.00036)
    Forms.triangle(surface,point,point+back*.00023,
     point+back*.00054+offset,awn_tone.darkened(.14))
  surface.set_uv2(Vector2(-1,-1))


static func _pondweed(surface: SurfaceTool, rng: RandomNumberGenerator, stage: int) -> void:
 var root := Vector3.DOWN*PONDWEED_STEM_DEPTH
 var phase := rng.randf_range(0.0,TAU)
 Forms.plant_roots(surface,root+Vector3.UP*.008,.014,.078,5,47+stage,Color("#666248"))
 for shoot in (2 if stage==0 else 3):
  var direction := _radial(shoot*2.399963+phase)
  var side := direction.cross(Vector3.UP)
  var stem := direction*rng.randf_range(.078,.155)-Vector3.UP*rng.randf_range(.028,.065)
  var green := Color("#526741").lerp(Color("#758355"),rng.randf_range(.16,.89))
  var axis := PackedVector3Array([root+direction*.018])
  var radii := PackedFloat32Array([.0038])
  for node in range(1,11):
   var t := float(node)/10.0
   var bend := (side*.064+direction*.033)*sin(PI*t)
   axis.append(root.lerp(stem,t)+bend)
   radii.append(lerpf(.0038,.0020,t))
  Forms.tube(surface,axis,radii,green.lerp(Color("#65533d"),.27),6)
  for node in range(2,axis.size()-1):
   var at := axis[node]
   var turn := float(node%2*2-1)*rng.randf_range(.65,1.37)
   var heading := direction.rotated(Vector3.UP,turn)
   var foot := at+heading*rng.randf_range(.008,.024)+Vector3.UP*rng.randf_range(.004,.018)
   var span := rng.randf_range(.105,.153)*(1.0-.15*smoothstep(7.0,9.0,node))
   var tip := foot+heading*span-Vector3.UP*rng.randf_range(.010,.023)
   var tint := green.lerp(Color("#8e6d48"),rng.randf_range(.09,.54))
   Forms.tube(surface,[at,at.lerp(foot,.54)+Vector3.UP*.003,foot],
    [.00195,.0017,.00118],green.darkened(.08),5)
   _pondweed_blade(surface,foot,tip,heading,span*rng.randf_range(.205,.274),tint,phase+node*.68,false)
   var growth := (axis[node+1]-axis[node-1]).normalized()
   _pondweed_stipule(surface,at,growth,heading,rng.randf_range(.029,.056),node%3==0)
  if shoot==0 or stage==1 or (stage==2 and shoot==2):
   var bearing := direction.rotated(Vector3.UP,rng.randf_range(-.58,.65))
   var petiole := stem+bearing*rng.randf_range(.023,.045)
   petiole.y = rng.randf_range(.016,.023)
   Forms.tube(surface,[stem,stem.lerp(petiole,.48)-bearing*.012,petiole],
    [.00232,.0019,.00133],green,6)
   var span := rng.randf_range(.068,.096)
   _pondweed_blade(surface,petiole,petiole+bearing*span,bearing,span*.236,
    green.lerp(Color("#496b3b"),.72),phase+shoot*.77,true)
  if shoot==0:
   _pondweed_spike(surface,stem,direction,green,stage)

static func _pondweed_stipule(surface: SurfaceTool, joint: Vector3, axis: Vector3,
 heading: Vector3, length: float, old: bool) -> void:
 # The stipule is a pale rolled sheath, separate from the leaf stalk.
 var side := axis.cross(heading).normalized()
 var tint := Color("#b0a583") if old else Color("#c1c4a1")
 var previous := PackedVector3Array()
 for row in 6:
  var t := row/5.0
  var radius := .0032*(1.0-.90*pow(t,1.7))
  var center := joint+axis*length*t+heading*length*.22*t*t
  var row_points := PackedVector3Array()
  for edge in 6:
   var angle := lerpf(.31,TAU-.31,edge/5.0)+t*.25
   row_points.append(center+radius*(heading*cos(angle)+side*sin(angle)))
  if row>0:
   for edge in 5:
    var uv := Vector2(float(edge)/4.0,PONDWEED_STIPULE_UV)
    var tone := tint.lightened(.045*sin(edge*1.26))
    Forms.leaf_triangle(surface,previous[edge],row_points[edge],previous[edge+1],uv,uv,uv,tone)
    Forms.leaf_triangle(surface,row_points[edge],row_points[edge+1],previous[edge+1],uv,uv,uv,tone)
  previous = row_points

static func _pondweed_blade(surface: SurfaceTool, foot: Vector3, tip: Vector3, heading: Vector3,
 width: float, tone: Color, phase: float, floating: bool) -> void:
 var side := heading.cross(Vector3.UP)
 var before := PackedVector3Array()
 const LAST_ROW := 20
 const COLUMNS := 6
 var tag := PONDWEED_FLOATING_UV if floating else 0.0
 for row in LAST_ROW+1:
  var t := float(row)/LAST_ROW
  var rise := .004*sin(PI*t) if floating else .043*sin(PI*t)-.021*t*t
  var spine := foot.lerp(tip,t)+Vector3.UP*rise
  if not floating:
   spine += side*width*.43*sin(PI*t+.36)*sin(PI*t)
  var progress := pow(t,.80) if floating else t
  var power := .69 if floating else .79
  var spread := width*(.016+.984*pow(sin(PI*progress),power))
  var edges := PackedVector3Array()
  for column in COLUMNS+1:
   var bank := float(column)/COLUMNS*2.0-1.0
   var wave := sin(t*26.0+bank*1.65+phase)+.14*sin(t*43.0-bank*1.3)
   var curl := pow(absf(bank),2.05)
   var lift := curl*(.0008*wave-.0013) if floating else curl*(.0064*wave+.46*spread)
   var twist := bank*sin(PI*t+phase)*spread*.16 if not floating else 0.0
   var ruffle := .0012*wave*curl*signf(bank) if not floating else 0.0
   edges.append(spine+side*(spread*bank+ruffle)+Vector3.UP*(lift+twist))
  if row>0:
   var a := tag+float(row-1)/LAST_ROW*.99
   var b := tag+t*.99
   var local_tone := tone.lightened(.059*sin(t*14.0+phase)+.035*t)
   for column in COLUMNS:
    var u := float(column)/COLUMNS
    var next := float(column+1)/COLUMNS
    Forms.leaf_triangle(surface,before[column],edges[column],before[column+1],
     Vector2(u,a),Vector2(u,b),Vector2(next,a),local_tone)
    Forms.leaf_triangle(surface,edges[column],edges[column+1],before[column+1],
     Vector2(u,b),Vector2(next,b),Vector2(next,a),local_tone)
  before = edges

static func _pondweed_spike(surface: SurfaceTool, stem: Vector3, direction: Vector3,
 green: Color, stage: int) -> void:
 var base := stem-direction*.029+Vector3.UP*.155
 var axis := (Vector3.UP+direction*.18).normalized()
 var top := base+axis*(.044 if stage==2 else .033)
 Forms.tube(surface,[stem,stem.lerp(base,.43)-direction*.014,base,top],
  [.0019,.00225,.00223,.00122],green.darkened(.11),7)
 const RINGS := 9
 for row in RINGS:
  var t := float(row)/(RINGS-1)
  for flower in 4:
   var heading := _radial(flower*TAU/4.0+row*.78)
   var joint := base.lerp(top,t)+heading*(.00252+.00059*sin(t*PI))
   if stage==2:
    _pondweed_fruit_group(surface,joint,heading,t)
   else:
    _pondweed_spike_flower(surface,joint,heading,stage==0 and row>=5)

static func _pondweed_spike_flower(surface: SurfaceTool, joint: Vector3, heading: Vector3,
 closed: bool) -> void:
 var face := (heading+Vector3.UP*.41).normalized()
 var side := face.cross(Vector3.UP).normalized()
 var tone := Color("#88834b") if closed else Color("#a99a64")
 var cup := joint+face*.00084
 # Four rounded, spoon-shaped appendages sit tightly around each flower's styles.
 surface.set_uv2(Vector2(.5,PONDWEED_FLOWER_UV))
 Forms.tube(surface,[joint-face*.00164,joint,cup],[.00081,.00126,.00103],tone.darkened(.19),7,.94,.04)
 Forms.cluster(surface,cup,Vector3(.00119,.00127,.00119),.4,tone.darkened(.10),7,4,.14)
 for part in 4:
  var radial := side.rotated(face,part*TAU/4.0+.61)
  var foot := cup-face*.00046+radial*.00027
  var reach := .00146 if closed else .00202
  var tip := cup+face*(.00086 if closed else .00029)+radial*reach
  _rounded_lobe(surface,foot,tip,radial.cross(face)*.00080,face*.00038,
   tone.lightened(.085*sin(part*2.13)))
  if not closed:
   var style := cup+face*.00103+radial*.00030
   Forms.tube(surface,[style,style+face*.00049+radial*.00032],[.00013,.000048],Color("#ac7961"),5)
 surface.set_uv2(Vector2(-1,-1))

static func _pondweed_fruit_group(surface: SurfaceTool, joint: Vector3, heading: Vector3,
 age: float) -> void:
 var face := (heading+Vector3.UP*.30).normalized()
 var across := face.cross(Vector3.UP).normalized()
 surface.set_uv2(Vector2(.5,PONDWEED_FRUIT_UV))
 for fruit in 4:
  var radial := across.rotated(face,fruit*TAU/4.0+.5)
  var axis := (face*.68+radial*.55+Vector3.UP*.21).normalized()
  var base := joint+radial*.00065
  var top := base+axis*lerpf(.0045,.0034,age)
  var belly := base.lerp(top,.54)
  var keel := axis.cross(radial).normalized()
  var tint := Color("#856443").lerp(Color("#8e8655"),age)
  Forms.tube(surface,[base,base.lerp(top,.22),belly,base.lerp(top,.83),top],
   [.00039,.00113,.00151,.00102,.00031],tint.lightened(.035*sin(fruit*2.1)),8,.68,.028)
  var ridge := belly+keel*.00150
  Forms.triangle(surface,base.lerp(top,.13),ridge,base.lerp(top,.82)+keel*.0006,tint.lightened(.09))
  Forms.tube(surface,[top,top+axis*.00043+radial*.00015,top+axis*.00072+radial*.00032],
   [.00029,.00014,.000024],tint.lightened(.12),5)
 surface.set_uv2(Vector2(-1,-1))

static func _waterweed(surface: SurfaceTool, rng: RandomNumberGenerator, stage: int) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.003,.014,.053,4,113,Color("#796c51"))
 var phase := rng.randf_range(0.0,TAU)
 var flow := _radial(phase)
 for stem in 3:
  var heading := _radial(phase+stem*2.399963)
  var root := heading*.024-Vector3.UP*.004
  var trailing := stage==1
  var height := rng.randf_range(.22,.35) if trailing else rng.randf_range(.35,.47)
  var offset := rng.randf_range(.117,.188) if trailing else rng.randf_range(.060,.137)
  var tip := heading*offset+flow*.031+Vector3.UP*height
  var green := Color("#386137").lerp(Color("#618349"),rng.randf_range(.14,.76))
  var axis := _waterweed_stem(surface,root,tip,flow,green,rng,stage==2 and stem!=2)
  var join := axis[floori(axis.size()*.30)+stem]
  var side := heading.rotated(Vector3.UP,rng.randf_range(1.01,1.73))
  var end := join+side*rng.randf_range(.054,.105)+Vector3.UP*rng.randf_range(.116,.169)
  _waterweed_stem(surface,join,end,side,green.lightened(.046),rng,false)
  _waterweed_node_roots(surface,axis[3+stem],heading,rng)

static func _waterweed_stem(surface: SurfaceTool, root: Vector3, tip: Vector3, heading: Vector3,
 tone: Color, rng: RandomNumberGenerator, winter_bud: bool) -> PackedVector3Array:
 var nodes := clampi(roundi(root.distance_to(tip)/.022),7,23)
 var axis := PackedVector3Array()
 var radii := PackedFloat32Array()
 for row in nodes+1:
  var unit := float(row)/nodes
  var t := 1.0-pow(1.0-unit,1.64)
  var lean := heading*sin(t*PI)*.23*root.distance_to(tip)
  axis.append(root.lerp(tip,t)-lean)
  radii.append(lerpf(.00123,.00047,t))
 Forms.tube(surface,axis,radii,tone.darkened(.135),5,1.0,.03)
 var bearing := rng.randf_range(0.0,TAU)
 for row in range(1,axis.size()):
  var growth := float(row)/nodes
  var joint := axis[row]
  var tangent := (axis[mini(row+1,nodes)]-axis[row-1]).normalized()
  var radial := tangent.cross(Vector3.RIGHT).normalized()
  var paired := row<=2
  var leaves := 2 if paired else 3
  if paired:
   bearing += PI*.5
  else:
   bearing += rng.randf_range(.52,1.01)
  # Near the terminal bud, the youngest blades are shorter and hug the stem.
  var bud := smoothstep(.61,1.0,growth)
  var base_size := (.58 if paired else 1.0)*lerpf(1.0,.58,bud)
  for leaf in leaves:
   var ray := radial.rotated(tangent,bearing+leaf*TAU/leaves)
   var length := rng.randf_range(.010,.0165)*base_size
   var width := length*rng.randf_range(.12,.16)
   var rise := lerpf(-.28,.44,bud)+rng.randf_range(-.10,.10)
   var tint := tone.lightened(.10*growth+.032*cos(leaf*2.4+row))
   _waterweed_blade(surface,joint,ray,tangent,Vector2(length,width),rise,tint,
    WATERWEED_PAIR_UV if paired else 0.0)
 if winter_bud:
  var tangent := (tip-axis[nodes-2]).normalized()
  _waterweed_winter_bud(surface,tip,tangent,bearing,tone)
 return axis

static func _waterweed_blade(surface: SurfaceTool, joint: Vector3, ray: Vector3,
 axis: Vector3, size: Vector2, rise: float, tone: Color, tag: float) -> void:
 var cross := ray.cross(axis)
 var spine := PackedVector3Array()
 var left := PackedVector3Array()
 var right := PackedVector3Array()
 var rows := WATERWEED_BLADE_PROFILE.size()-1
 for row in rows+1:
  var t := float(row)/rows
  var span := size.y*float(WATERWEED_BLADE_PROFILE[row])
  var center := joint+size.x*(ray*t*(1.0-.27*maxf(rise,0.0))
   +axis*(rise*t*t+.117*sin(t*PI)))+cross*size.y*.30*t*t
  var curl := axis*span*(.23*sin(PI*t))
  var twist := axis*span*t*.29
  spine.append(center)
  left.append(center-cross*span-curl-twist)
  right.append(center+cross*span-curl+twist)
 for row in rows:
  var prev := tag+float(row)/rows*.99
  var next := tag+float(row+1)/rows*.99
  Forms.leaf_triangle(surface,left[row],left[row+1],spine[row],Vector2(0,prev),
   Vector2(0,next),Vector2(.5,prev),tone)
  Forms.leaf_triangle(surface,spine[row],left[row+1],spine[row+1],Vector2(.5,prev),
   Vector2(0,next),Vector2(.5,next),tone)
  Forms.leaf_triangle(surface,spine[row],spine[row+1],right[row],Vector2(.5,prev),
   Vector2(.5,next),Vector2(1,prev),tone)
  Forms.leaf_triangle(surface,right[row],spine[row+1],right[row+1],Vector2(1,prev),
   Vector2(.5,next),Vector2(1,next),tone)

static func _waterweed_winter_bud(surface: SurfaceTool, node: Vector3, axis: Vector3,
 phase: float, tone: Color) -> void:
 var radial := axis.cross(Vector3.RIGHT).normalized()
 var crown := node+axis*.014
 Forms.tube(surface,[node,node.lerp(crown,.56),crown],
  [.0011,.00093,.00018],tone.darkened(.08),6)
 # A winter bud is a compact stack of fleshy leaves along a short shoot.
 for tier in 5:
  var t := tier/4.0
  var joint := node+axis*.011*t
  for blade in 3:
   var ray := radial.rotated(axis,phase+blade*TAU/3.0+tier*1.09)
   var size := Vector2(lerpf(.0064,.0037,t),lerpf(.00175,.00069,t))
   var tint := tone.lerp(Color("#7e8c48"),.25+.38*t)
   _waterweed_blade(surface,joint,ray,axis,size,.91,tint,WATERWEED_BUD_UV)

static func _waterweed_node_roots(surface: SurfaceTool, node: Vector3, heading: Vector3,
 rng: RandomNumberGenerator) -> void:
 surface.set_uv2(Vector2(.5,WATERWEED_ROOT_UV))
 for root in 2:
  var ray := heading.rotated(Vector3.UP,root*2.19+rng.randf_range(-.42,.42))
  var length := rng.randf_range(.039,.085)
  var tip := node+ray*length*.43-Vector3.UP*length
  var elbow := node+ray*length*.19-Vector3.UP*length*.16
  Forms.tube(surface,[node,elbow,elbow.lerp(tip,.57)-ray*length*.11,tip],
   [.00065,.00042,.00029,.00010],Color("#a09173"),5)
 surface.set_uv2(Vector2(-1,-1))

static func _coontail(surface: SurfaceTool, rng: RandomNumberGenerator, stage: int) -> void:
 var flow := _radial(rng.randf_range(0.0,TAU))
 # Each stem is suspended independently. The longer shoots lean into the current.
 for stem in 3:
  var heading := flow.rotated(Vector3.UP,stem*2.399963+rng.randf_range(-.33,.33))
  var root := heading*rng.randf_range(.01,.053)
  var height := rng.randf_range(.39,.55) if stem!=1 else rng.randf_range(.29,.38)
  var reach := heading*rng.randf_range(.086,.177)+flow*rng.randf_range(.032,.075)
  var tip := root+reach+Vector3.UP*height
  var green := Color("#375331").lerp(Color("#697f43"),rng.randf_range(.16,.85))
  var nodes := _coontail_shoot(surface,rng,root,tip,flow,green)
  if stem!=1:
   var joint := nodes[5+stem]
   var fork := heading.rotated(Vector3.UP,1.29+stem*.57)
   var side_tip := joint+fork*rng.randf_range(.079,.145)+Vector3.UP*rng.randf_range(.105,.171)
   _coontail_shoot(surface,rng,joint,side_tip,fork,green.lightened(.046))
  if stage==1 and stem==0:
   _coontail_flower(surface,nodes[9],heading,true)
   _coontail_flower(surface,nodes[8],-heading,false)
  elif stage==2 and stem==1:
   _coontail_achene(surface,nodes[6],heading,true)
   _coontail_achene(surface,nodes[8],-heading,false)

static func _coontail_shoot(surface: SurfaceTool, rng: RandomNumberGenerator, base: Vector3,
 tip: Vector3, flow: Vector3, tone: Color) -> PackedVector3Array:
 var axis := PackedVector3Array()
 var radii := PackedFloat32Array()
 var length := base.distance_to(tip)
 var nodes := clampi(roundi(length/.032),8,19)
 for row in nodes+1:
  var unit := float(row)/nodes
  var t := 1.0-pow(1.0-unit,1.77)
  axis.append(base.lerp(tip,t)-flow*length*.14*sin(t*PI))
  radii.append(lerpf(.00155,.00048,t))
 Forms.tube(surface,axis,radii,Color("#716d43").lerp(tone,.52),6,1.0,.06)
 var rotation := rng.randf_range(0.0,TAU)
 for row in range(1,axis.size()):
  var t := float(row)/nodes
  var pole := (axis[mini(row+1,nodes)]-axis[row-1]).normalized()
  var radial := pole.cross(Vector3.RIGHT).normalized()
  var count := rng.randi_range(5,8) if t<.52 else rng.randi_range(7,10)
  rotation += rng.randf_range(.49,.88)
  for leaf in count:
   var ray := radial.rotated(pole,rotation+leaf*TAU/count+rng.randf_range(-.12,.12))
   var span := rng.randf_range(.014,.028)*lerpf(.65,1.0,smoothstep(.0,.43,t))
   span *= 1.0-.48*smoothstep(.75,1.0,t)
   var tint := tone.lightened(.127*t+.042*cos(leaf*2.37+row))
   var forks := 2 if (row+leaf)%3==0 else 1
   _coontail_leaf(surface,axis[row],ray,pole,span,tint,0 if row==1 else forks)
 return axis

static func _coontail_leaf(surface: SurfaceTool, base: Vector3, facing: Vector3, pole: Vector3,
 length: float, tone: Color, forks: int) -> void:
 var side := facing.cross(pole).normalized()
 var stem := base+length*(facing*.29+pole*.17)
 if forks==0:
  _coontail_segment(surface,base,base+length*.72*(facing+pole*.32),side,.00045,tone,0)
  return
 _coontail_segment(surface,base,stem,side,.00059,tone.lerp(Color("#918355"),.25),0,.65)
 for half: float in [-1.0,1.0]:
  var direction := (facing+side*half*.42+pole*(.43+.10*half)).normalized()
  var join := stem-direction*.00039
  var end := stem+direction*length*.73
  var width := .00047*(1.0+.12*half)
  if forks==1:
   _coontail_segment(surface,join,end,direction.cross(pole).normalized(),width,tone,4)
  else:
   var split := stem.lerp(end,.53)
   _coontail_segment(surface,join,split,direction.cross(pole).normalized(),width,tone,2,.66)
   for lobe: float in [-1.0,1.0]:
    var prong := end+length*(side*lobe*.123+pole*lobe*.043)
    var lobe_axis := (prong-split).normalized()
    _coontail_segment(surface,split-lobe_axis*.00032,prong,lobe_axis.cross(pole).normalized(),
     width*.74,tone.lightened(.037),3)

static func _coontail_segment(surface: SurfaceTool, base: Vector3, tip: Vector3, side: Vector3,
 width: float, tone: Color, teeth: int, tip_width := 0.0) -> void:
 var bend := base.lerp(tip,.48)+side*width*.23
 var left := bend-side*width
 var right := bend+side*width
 var foot := side*width*.72
 var u0 := Vector2(0.0,0.0)
 var u1 := Vector2(1.0,0.0)
 var um0 := Vector2(0.0,.48)
 var um1 := Vector2(1.0,.48)
 Forms.leaf_triangle(surface,base-foot,left,base+foot,u0,um0,u1,tone)
 Forms.leaf_triangle(surface,base+foot,left,right,u1,um0,um1,tone)
 var edge_tip := tip+side*width*tip_width
 var brighter := tone.lightened(.055)
 if tip_width>0.0:
  var far_tip := tip-side*width*tip_width
  var uv_left := Vector2(0.0,1.0)
  var uv_right := Vector2(1.0,1.0)
  Forms.leaf_triangle(surface,left,far_tip,right,um0,uv_left,um1,brighter)
  Forms.leaf_triangle(surface,right,far_tip,edge_tip,um1,uv_left,uv_right,brighter)
 else:
  Forms.leaf_triangle(surface,left,tip,right,um0,Vector2(.5,1.0),um1,brighter)
 for tooth in teeth:
  # Each denticle sweeps toward the lobe tip and projects from one edge.
  var t := (tooth+.32)/teeth
  var at := right.lerp(edge_tip,t)
  var heel := right.lerp(edge_tip,t+.48/teeth)
  var point := at.lerp(heel,.74)+side*width*(1.20-.52*t)
  var uv := Vector2(t,COONTAIL_DENTICLE_UV)
  Forms.leaf_triangle(surface,at,point,heel,uv,uv,uv,tone.lightened(.12))

static func _coontail_flower(surface: SurfaceTool, node: Vector3, heading: Vector3, male: bool) -> void:
 var axis := (heading+Vector3.UP*.57).normalized()
 var side := axis.cross(Vector3.UP).normalized()
 var base := node+axis*.0013
 var bract := Color("#687545")
 # The flowers are sessile. A small green crown of bracts encloses each cluster.
 for blade in 10:
  var ray := side.rotated(axis,blade*TAU/10.0)
  var foot := base+ray*.00051
  var tip := foot+ray*(.00059 if male else .00033)+axis*(.0017+.00037*sin(blade*2.3))
  _coontail_segment(surface,foot,tip,axis.cross(ray),.00025,bract.lightened(.066*sin(blade)),0)
 if male:
  var pollen := Color("#a99a67")
  Forms.cluster(surface,base+axis*.00086,Vector3(.00088,.00059,.00088),.31,bract,7,3,.20)
  surface.set_uv2(Vector2(.5,COONTAIL_ANTHER_UV))
  for stamen in 13:
   var ray := side.rotated(axis,stamen*2.399963)
   var spread := .00089*sqrt((stamen+.5)/13.0)
   var foot := base+ray*spread+axis*(.0018-.00055*stamen/13.0)
   var head := foot+axis*.00079+ray*.00025
   var tone := pollen.lightened(.10*sin(stamen*2.12))
   Forms.tube(surface,[foot,foot.lerp(head,.41),foot.lerp(head,.76),head],
    [.00008,.00021,.00023,.00011],tone,7)
   var cross := axis.cross(ray)
   for edge: float in [-1.0,1.0]:
    var horn := head+cross*edge*.000076
    Forms.tube(surface,[horn,horn+axis*.00014+cross*edge*.000019],[.000069,.000012],
     tone.lightened(.08),4)
 else:
  surface.set_uv2(Vector2(.5,COONTAIL_PISTIL_UV))
  var ovary := base+axis*.00067
  var bend := base+axis*.00255+Vector3.UP*.00032
  var tip := base+axis*.00388+Vector3.UP*.00039
  Forms.tube(surface,[base,ovary,base+axis*.00132,bend,tip],
   [.00026,.00046,.00025,.00012,.000025],Color("#a3915a"),6)
 surface.set_uv2(Vector2(-1,-1))

static func _coontail_achene(surface: SurfaceTool, node: Vector3, heading: Vector3, mature: bool) -> void:
 var axis := (heading*.81+Vector3.UP).normalized()
 var side := axis.cross(Vector3.FORWARD).normalized()
 var base := node+axis*.00117
 var tip := base+axis*(.0057 if mature else .0043)
 var tint := Color("#674239") if mature else Color("#9b6251")
 surface.set_uv2(Vector2(.5,COONTAIL_ACHENE_UV))
 Forms.tube(surface,[base,base.lerp(tip,.22),base.lerp(tip,.50),base.lerp(tip,.78),tip],
  [.00049,.00144,.00180,.00137,.00048],tint,10,.68,.045)
 surface.set_uv2(Vector2(.5,COONTAIL_SPINE_UV))
 var hook := tip+axis*(.0044 if mature else .0024)
 var end := hook+side*.00068
 Forms.tube(surface,[tip,tip.lerp(hook,.38),tip.lerp(hook,.77)+side*.00017,end],
  [.00038,.00026,.000122,.000018],tint.lightened(.14),7)
 for direction: float in [-1.0,1.0]:
  var origin := base+axis*.0010+side*direction*.00078
  var length := (.0046 if mature else .0025)*lerpf(.87,1.07,(direction+1.0)*.5)
  var knee := origin+side*direction*length*.63-axis*length*.24
  var spine_end := origin+side*direction*length*.85-axis*length*.69
  Forms.tube(surface,[origin,knee,spine_end],[.00034,.00016,.00002],tint.lightened(.10),6)
 surface.set_uv2(Vector2(-1,-1))

static func _scouring_rush(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 for stem in 4+variant:
  var direction := _radial(stem*2.39996+rng.randf_range(-.27,.27))
  var foot := direction*rng.randf_range(.008,.073)-Vector3.UP*.033
  var height := rng.randf_range(.23,.70)*(1.0 if stem<2 else .86)
  var reach := rng.randf_range(.012,.084)
  var radius := rng.randf_range(.0037,.0061)
  var tone := Color("#446a39").lightened(rng.randf_range(-.08,.17))
  var joints := clampi(roundi(height/.082),4,10)
  var points := PackedVector3Array()
  var radii := PackedFloat32Array()
  for joint in joints+1:
   var t := float(joint)/joints
   points.append(foot+Vector3.UP*height*t+direction*reach*t*t)
   radii.append(radius*(1.0-.38*t))
  Forms.tube(surface,points,radii,tone,7,1.0,.05)
  for joint in range(1,joints):
   var at := points[joint]
   var axis := points[joint-1].direction_to(points[joint+1])
   var cuff := radii[joint]*1.16
   Forms.tube(surface,[at-axis*.005,at+axis*.005],[cuff*.95,cuff],Color("#343d29"),7)
   Forms.tube(surface,[at-axis*.0025,at+axis*.0029],[cuff,cuff*1.045],Color("#9eaa82"),7)
  if (stem+variant)%3==1:
   Forms.cluster(surface,points[-1]+Vector3.UP*.009,Vector3(radius*1.31,.012,radius*1.30),
    .80+stem,Color("#777347"),7,4)

static func _water_willow(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> Array[Transform3D]:
 var perches: Array[Transform3D] = []
 for stem in (1 if variant==0 else 2):
  var heading := _radial(stem*2.55+rng.randf_range(-.6,.6))
  var foot := heading*(.018+.045*stem)-Vector3.UP*.024
  var height := rng.randf_range(.41,.66)*(1.0-.24*stem)
  var lean := rng.randf_range(.028,.110)
  var top := foot+Vector3.UP*height+heading*lean
  var lower := foot.lerp(top,.46)-heading*lean*.28
  var green := Color("#557c45").lightened(rng.randf_range(-.035,.10))
  Forms.tube(surface,[foot,lower,top],[.0041,.0031,.0019],green.darkened(.15),6,.88)
  var phase := rng.randf_range(0.0,TAU)
  for node in 6:
   var t := float(node)/5.0
   var join := lower.lerp(top,.06+.91*t)
   var direction := _radial(phase+node*.91)
   for side: float in [-1.0,1.0]:
    var facing := direction*side
    var length := rng.randf_range(.070,.126)*(1.0-.47*t)
    var tip := join+facing*length+Vector3.UP*(.026-.041*t)
    var rib := join.lerp(tip,.47)+Vector3.UP*.009
    var tone := green.lightened(rng.randf_range(-.085,.060))
    _ribbon(surface,[join,join.lerp(rib,.5),rib,rib.lerp(tip,.53),tip],length*.104,
     facing.cross(Vector3.UP),tone)
    if node>=4:
     # On an upper leaf, face the stem so the abdomen extends toward the open tip.
     var forward := (join-tip).normalized()
     var across := forward.cross(Vector3.UP).normalized()
     perches.append(Transform3D(Basis(across,across.cross(forward),-forward),rib))
  if variant==0:
   continue
  for stalk in 1+variant:
   var direction := _radial(phase+stalk*2.39996)
   var joint := lower.lerp(top,.57+.12*stalk)
   var head := joint+direction*rng.randf_range(.043,.085)+Vector3.UP*rng.randf_range(.066,.108)
   Forms.tube(surface,[joint,joint.lerp(head,.56),head],[.0019,.0014,.0011],green,5)
   for bud in 4:
    var facing := _radial(phase+float(bud)*1.61)
    var bud_tip := head+facing*(.006-.00088*bud)+Vector3.UP*(.0042*bud)
    Forms.cluster(surface,bud_tip,Vector3(.0029,.0051,.0029),float(bud),Color("#637d4a"),5,3)
    if bud<2:
     _water_willow_bloom(surface,bud_tip,facing,rng.randf_range(.008,.011))
 return perches

static func _water_willow_bloom(surface: SurfaceTool, flower: Vector3, facing: Vector3, size: float) -> void:
 var side := facing.cross(Vector3.UP)
 var throat := flower+facing*size*.35
 Forms.tube(surface,[flower,throat],[size*.21,size*.32],Color("#dcc5e4"),5)
 for direction: float in [-1.0,1.0]:
  var upper := throat+(Vector3.UP*.73+side*direction*.29+facing*.59)*size
  var lobe := throat+(Vector3.DOWN*.15+side*direction*.81+facing*.65)*size
  Forms.leaflet(surface,throat,upper,side,size*.24,size*.10,Color("#f3e9f4"))
  Forms.leaflet(surface,throat,lobe,Vector3.UP,size*.29,size*.08,Color("#e9d6ed"))
 var lip := throat+(Vector3.DOWN*.63+facing*.91)*size
 Forms.leaflet(surface,throat,lip,side,size*.40,size*.07,Color("#f3e6f0"))
 var mark := throat+facing*size*.11+Vector3.UP*size*.095
 Forms.leaflet(surface,mark,mark.lerp(lip,.56),side,size*.17,size*.06,Color("#735080"))

static func _heart_leaf(surface: SurfaceTool, base: Vector3, heading: Vector3, size: float,
                        tone: Color, cleft := .30, lift := 0.0, width_scale := 1.0) -> void:
 var across := heading.cross(Vector3.UP)
 var border := PackedVector3Array()
 for edge in 16:
  var angle := edge*TAU/16
  var forward := cos(angle)
  var contour := .72+.23*forward
  var tip := (forward*1.10+.33)*size
  var notch := cleft*smoothstep(.8,1.0,-forward)*absf(cos(angle))*size
  border.append(base+heading*(tip+notch)+across*(sin(angle)*contour*size*width_scale)
   +Vector3.UP*(.013*forward+(tip+notch)*lift))
 for edge in border.size():
  var tint := tone.lightened(.07*sin(edge*1.46))
  var first := border[edge]-base
  var second := border[(edge+1)%border.size()]-base
  var first_uv := Vector2(.5+first.dot(across)/(2.1*size),clampf((first.dot(heading)/size+.45)/1.94,0,1))
  var second_uv := Vector2(.5+second.dot(across)/(2.1*size),clampf((second.dot(heading)/size+.45)/1.94,0,1))
  Forms.leaf_triangle(surface,base+Vector3.UP*.014,base+first,base+second,Vector2(.5,.23),first_uv,second_uv,tint)

static func _rounded_lobe(surface: SurfaceTool, base: Vector3, tip: Vector3,
                          half_width: Vector3, camber: Vector3, tint: Color) -> void:
 var rounded := base.lerp(tip,.86)
 var shoulder := base.lerp(tip,.59)
 var center := shoulder+camber
 var outline := PackedVector3Array([base,base.lerp(shoulder,.47)-half_width*.53,
  shoulder-half_width,rounded-half_width*.67,tip-half_width*.23,tip+half_width*.23,
  rounded+half_width*.67,shoulder+half_width,base.lerp(shoulder,.47)+half_width*.53])
 for index in outline.size():
  var shade := .065*sin(PI*index/(outline.size()-1))
  Forms.triangle(surface,center,outline[index],outline[(index+1)%outline.size()],tint.lightened(shade))

static func _beachgrass(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var grass := Color("#889260").lerp(Color("#9c9260"),variant*.20)
 for leaf in 24+variant*3:
  var heading := _radial(leaf*2.399963)
  var root := heading*rng.randf_range(.02,.125)
  var height := rng.randf_range(.25,.58)
  var spread := rng.randf_range(.07,.34)
  var path := PackedVector3Array()
  for node in 7:
   var t := node/6.0
   path.append(root+heading*(spread*pow(t,1.8))+Vector3.UP*height*sin(t*1.77))
  _ribbon(surface,path,rng.randf_range(.0045,.008),heading.cross(Vector3.UP),
   grass.lightened(rng.randf_range(-.20,.14)),false,false)
 for stalk in 4+variant:
  var heading := _radial(stalk*2.399963+variant)
  var foot := heading*rng.randf_range(.026,.094)
  var tip := foot+heading*.11+Vector3.UP*rng.randf_range(.57,.84)
  var shoulder := foot.lerp(tip,.56)
  Forms.tube(surface,[foot,shoulder,tip],[.0033,.0022,.0012],grass,4)
  var head := tip+Vector3.UP*rng.randf_range(.10,.17)+heading*.024
  for floret in 19:
   var unit := (floret+.5)/19.0
   var outward := _radial(floret*2.399963)
   var seat := tip.lerp(head,unit)+outward*.008*sin(unit*PI)
   var husk := Color("#bda36a").lightened(rng.randf_range(-.15,.13))
   Forms.leaflet(surface,seat,seat+Vector3.UP*.021+outward*.004,outward.cross(Vector3.UP),.0044,.0012,husk)

static func _little_bluestem(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var blue_green := Color("#59795d").lerp(Color("#48796d"),variant*.36)
 var copper := Color("#a7794d")
 for blade in 29:
  var heading := _radial(blade*2.399963)
  var height := rng.randf_range(.17,.56)
  var reach := rng.randf_range(.08,.27)
  var root := heading*rng.randf_range(.012,.076)
  var path := PackedVector3Array()
  for node in 7:
   var t := node/6.0
   var lift := height*(1.45*t-.45*t*t)-height*.16*pow(t,4.0)
   path.append(root+heading*reach*(.27*t+.73*t*t)+Vector3.UP*lift)
  var tint := blue_green.lightened(rng.randf_range(-.14,.13))
  if variant==2 or (variant==1 and blade%4==0):
   tint = tint.lerp(copper,rng.randf_range(.55,.92))
  _ribbon(surface,path,rng.randf_range(.0017,.0030),heading.cross(Vector3.UP),tint,false,false)
 for culm in 6+variant:
  var heading := _radial(culm*2.399963+variant)
  var height := rng.randf_range(.56,.87)
  var foot := heading*rng.randf_range(.016,.062)
  var knee := foot+heading*.04+Vector3.UP*height*.54
  var tip := foot+heading*rng.randf_range(.085,.175)+Vector3.UP*height
  var stem_tone := blue_green.lerp(copper,.76 if variant==2 else .15)
  Forms.tube(surface,[foot,knee,tip],[.0026,.0019,.00091],stem_tone.darkened(.09),5)
  # Individual racemes rise from narrow leaf sheaths on the upper stem.
  for joint in 2+culm%2:
   var at := knee.lerp(tip,.12+.34*joint)
   var side := _radial(culm*1.63+joint*2.08)
   _ribbon(surface,[at,at+side*.009+Vector3.UP*.025,at+side*.043+Vector3.UP*.059],
    .0025,side.cross(Vector3.UP),stem_tone,false,false)
   MeadowHeads.bluestem_raceme(surface,at,side,rng,variant==2)

static func _bottlebrush_grass(surface: SurfaceTool, rng: RandomNumberGenerator, stage: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var green := Color("#537246").lerp(Color("#839154"),stage*.26)
 for blade in 9:
  var facing := _radial(phase+blade*2.399963)
  var root := facing*rng.randf_range(.006,.063)
  _bottlebrush_blade(surface,root,facing,rng.randf_range(.17,.31),rng.randf_range(.005,.008),green)
 for culm in 4+stage:
  var heading := _radial(phase+culm*2.399963)
  var height := rng.randf_range(.56,.88)+stage*.038
  var foot := heading*rng.randf_range(.019,.072)+Vector3.DOWN*.009
  var joint := foot+Vector3.UP*height*.56+heading*.026
  var base := foot+Vector3.UP*height+heading*rng.randf_range(.059,.145)
  Forms.tube(surface,[foot,joint,base],[.0029,.0022,.0015],green,6)
  for rank in 4:
   var t := .17+rank*.173
   var seat := foot.lerp(joint,t/.56) if t<.56 else joint.lerp(base,(t-.56)/.44)
   var outward := heading.rotated(Vector3.UP,rank*2.399963)
   var radius := lerpf(.0028,.0018,t)
   var blade := seat+outward*radius
   Forms.tube(surface,[seat-Vector3.UP*.066,seat-Vector3.UP*.018,seat],
    [radius*.92,radius*1.12,radius*1.13],green.lightened(.09),6)
   var across := outward.cross(Vector3.UP)
   for side: float in [-1.0,1.0]:
    var rim := blade+across*radius*side
    Forms.triangle(surface,rim,seat+across*radius*side-Vector3.UP*.0007,
     seat+across*radius*side*.49+Vector3.UP*.0025,Color("#acb082"))
   var length := rng.randf_range(.166,.276)*(1.07-.30*t)
   _bottlebrush_blade(surface,blade,outward,length,rng.randf_range(.004,.0075),
    green.lightened(rng.randf_range(-.07,.15)))
  MeadowHeads.bottlebrush_spike(surface,base,heading,rng,stage)

static func _bottlebrush_blade(surface: SurfaceTool, base: Vector3, heading: Vector3,
 length: float, width: float, green: Color) -> void:
 var blade := PackedVector3Array()
 var across := heading.cross(Vector3.UP)
 for sample in 8:
  var t := sample/7.0
  var lift := length*(.53*sin(PI*t*.82)-.41*t*t)
  blade.append(base+heading*length*t+Vector3.UP*lift+across*length*.07*sin(PI*t)*t)
 _ribbon(surface,blade,width,across,green)

static func _common_milkweed(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> PackedVector3Array:
 var nectar := PackedVector3Array()
 var stem := Color("#687850")
 var height := rng.randf_range(.82,1.19)
 var bend := _radial(rng.randf_range(0,TAU))*rng.randf_range(.02,.054)
 var crown := bend+Vector3.UP*height
 Forms.tube(surface,[Vector3.DOWN*.018,crown*.34,crown*.68,crown*.928,crown*.954],
  [.009,.008,.0055,.0028,.00064],stem,7)
 for pair in 7:
  var fraction := minf(.23+pair*.122,.934)
  var joint := crown*fraction
  var axis := _radial(pair*1.45+variant*.70)
  for sign_value: float in [-1.0,1.0]:
   var facing := axis*sign_value
   var base := joint+facing*.014
   var length := rng.randf_range(.17,.234)*(1.0-.43*smoothstep(.65,1.0,fraction))
   var width := length*rng.randf_range(.209,.250)
   var tip := base+facing*length+Vector3.UP*rng.randf_range(-.047,.048)
   var drape := PackedVector3Array()
   for node in 7:
    var t := node/6.0
    drape.append(base.lerp(tip,t)+Vector3.UP*sin(t*PI)*length*.16)
   Forms.tube(surface,[joint,base],[.0030,.0018],stem.lightened(.05),5)
   _ribbon(surface,drape,width,facing.cross(Vector3.UP),
    Color("#487245").lightened(rng.randf_range(-.11,.12)))
 for branch in (2 if variant==0 else 3):
  var joint := crown*(.90-.095*branch)
  var outward := _radial(variant*.91+branch*2.28)
  var head := joint+outward*(.085+branch*.023)+Vector3.UP*(.062-.012*branch)
  Forms.tube(surface,[joint,joint.lerp(head,.58)+Vector3.UP*.018,head],[.0037,.0027,.0019],stem,5)
  if variant<2 or branch==0:
   nectar.append(_milkweed_umbel(surface,head,rng,Color("#bd859e"),Color("#ddbdc6")))
  else:
   MeadowHeads.milkweed_pod(surface,head,outward,Vector2(.102 if branch==1 else .115,.018),true,branch==2)
 return nectar

static func _milkweed_umbel(surface: SurfaceTool, head: Vector3, rng: RandomNumberGenerator,
 petals: Color, hoods: Color, flat := false) -> Vector3:
 var phase := rng.randf_range(0.0,TAU)
 var summit := head
 var florets := 30 if flat else 48
 var head_radius := rng.randf_range(.027,.036) if flat else rng.randf_range(.033,.043)
 for floret in florets:
  var t := (floret+.5)/florets
  var y := .994-1.40*t
  var horizontal := _radial(phase+floret*2.399963)
  var facing := horizontal*sqrt(1.0-y*y)+Vector3.UP*y
  var spread := head_radius*rng.randf_range(.88,1.058)
  var flower := head+facing*spread
  if flat:
   var radius := sqrt(t)*spread
   flower = head+horizontal*radius+Vector3.UP*(.022-.006*t+rng.randf_range(-.0024,.0024))
   facing = (Vector3.UP+horizontal*(.11+.26*t)).normalized()
  var stalk := Color("#7d8348") if flat else Color("#826c61")
  Forms.tube(surface,[head,head.lerp(flower,.55)+Vector3.UP*.003,flower],[.00077,.00053,.00037],stalk,4)
  var side := horizontal.cross(Vector3.UP)
  var tint := petals.lightened(rng.randf_range(-.126,.104))
  var flower_top := MeadowHeads.milkweed_floret(surface,flower,facing,side,tint,hoods)
  if flower_top.y>summit.y:
   summit = flower_top
 return summit

static func _butterfly_weed(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> PackedVector3Array:
 var nectar := PackedVector3Array()
 var stem := Color("#758250")
 var petals := Color("#e86b2d").lerp(Color("#db952f"),variant*.45)
 for shoot in 3:
  var outward := _radial(shoot*2.399963+variant)
  var height := rng.randf_range(.35,.56)
  var crown := outward*rng.randf_range(.093,.15)+Vector3.UP*height
  var fork := crown*.66
  Forms.tube(surface,[outward*.014,crown*.32,fork,crown],[.0044,.0038,.0024,.0016],stem,5)
  for leaf in 12:
   var fraction := .12+leaf*.066
   var joint := crown*fraction
   var facing := _radial(shoot*2.31+leaf*2.399963+variant*.47)
   var length := rng.randf_range(.067,.112)*(1.0-fraction*.44)
   var tip := joint+facing*length+Vector3.UP*rng.randf_range(-.026,.023)
   _ribbon(surface,[joint,joint.lerp(tip,.35)+Vector3.UP*.014,
    joint.lerp(tip,.74)+Vector3.UP*.012,tip],length*.128,
    facing.cross(Vector3.UP),Color("#4c7744").lightened(rng.randf_range(-.08,.13)))
  nectar.append(_milkweed_umbel(surface,crown,rng,petals,Color("#f29f39"),true))
  var side := outward.rotated(Vector3.UP,1.32)
  var side_head := crown+side*.086-Vector3.UP*.041
  Forms.tube(surface,[fork,fork.lerp(side_head,.61),side_head],[.0024,.0019,.0013],stem,5)
  if shoot>0 or variant<2:
   nectar.append(_milkweed_umbel(surface,side_head,rng,petals.darkened(.09),Color("#ed9733"),true))
  else:
   MeadowHeads.milkweed_pod(surface,side_head,side,Vector2(.132,.0058),false,false)
 return nectar

static func _virginia_mountain_mint(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> PackedVector3Array:
 var nectar := PackedVector3Array()
 var stem := Color("#63774d")
 var foliage := Color("#517747")
 for shoot in 4+variant%2:
  var phase := shoot*2.399963+variant*.71
  var outward := _radial(phase)
  var foot := outward*rng.randf_range(.022,.058)
  var height := rng.randf_range(.45,.77)
  var crown := outward*rng.randf_range(.049,.121)+Vector3.UP*height
  Forms.tube(surface,[foot,foot.lerp(crown,.52),crown],[.0029,.0023,.0012],stem,4,1.0,.025)
  for pair in 8:
   var fraction := .12+pair*.101
   var joint := foot.lerp(crown,fraction)
   var axis := _radial(phase+pair*PI*.5)
   for side: float in [-1.0,1.0]:
    var heading := axis*side
    var reach := rng.randf_range(.040,.067)*(1.0-.36*fraction)
    var tip := joint+heading*reach+Vector3.UP*rng.randf_range(-.009,.020)
    _ribbon(surface,[joint,joint.lerp(tip,.58)+Vector3.UP*.005,tip],reach*.070,
     heading.cross(Vector3.UP),foliage.lightened(rng.randf_range(-.09,.12)))
  nectar.append(SwaleFlowers.mountain_mint_head(surface,crown,phase,false))
  for fork in 2:
   var joint := foot.lerp(crown,.72+.095*fork)
   var direction := _radial(phase+fork*2.39)
   var head := joint+direction*rng.randf_range(.038,.064)+Vector3.UP*(height*(.235-.09*fork))
   Forms.tube(surface,[joint,joint.lerp(head,.61),head],[.0017,.0013,.0009],stem,4,1.0,.02)
   var perch := SwaleFlowers.mountain_mint_head(surface,head,phase+fork,variant==2 and fork==1)
   if perch.is_finite():
    nectar.append(perch)
 return nectar

static func _white_turtlehead(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> PackedVector3Array:
 var host_leaf := PackedVector3Array()
 var stem := Color("#536747")
 var foliage := Color("#416a3d")
 var outline: Array[Vector2] = [Vector2.ZERO]
 for tooth in range(1,20):
  var t := tooth/20.0
  outline.append(Vector2(-pow(sin(PI*t),.83)*(1.0-.44*t)*(.90 if tooth%2==0 else 1.0),t))
 outline.append(Vector2(0,1))
 for tooth in range(19,0,-1):
  var t := tooth/20.0
  outline.append(Vector2(pow(sin(PI*t),.83)*(1.0-.44*t)*(.90 if tooth%2==0 else 1.0),t))
 for shoot in 2+variant%2:
  var phase := shoot*2.399963+variant
  var outward := _radial(phase)
  var foot := outward*.034
  var crown := outward*rng.randf_range(.032,.081)+Vector3.UP*rng.randf_range(.54,.82)
  Forms.tube(surface,[foot,foot.lerp(crown,.44),crown],[.0050,.0038,.0015],stem,4,1.0,.025)
  for pair in 6:
   var fraction := .17+pair*.111
   var joint := foot.lerp(crown,fraction)
   var axis := _radial(phase+pair*PI*.5)
   for side: float in [-1.0,1.0]:
    var heading := axis*side
    var base := joint+heading*.0026
    var reach := rng.randf_range(.076,.143)*(1.0-fraction*.49)
    var tip := base+heading*reach+Vector3.UP*rng.randf_range(-.009,.034)
    _outline_leaf(surface,outline,base,tip,heading.cross(Vector3.UP)*reach*.145,.006,
     foliage.lightened(rng.randf_range(-.075,.13)))
    if shoot==0 and pair==3 and side>0.0:
     host_leaf = PackedVector3Array([base,base.lerp(tip,.39)+Vector3.UP*.006,tip])
  var blush := .10+.41*variant
  for level in 5:
   var joint := foot.lerp(crown,.798+level*.044)
   var axis := _radial(phase+level*PI*.5)
   for side: float in [-1.0,1.0]:
    var heading := axis*side
    var heel := joint+heading*.0026
    var size := 1.0-.061*level
    var seed_levels := (2+shoot) if variant==2 else 0
    if level<seed_levels:
     SwaleFlowers.turtlehead_capsule(surface,heel,heading,size,phase+level,level==0)
    elif level>=3:
     SwaleFlowers.turtlehead_bud(surface,heel,heading,size,phase+level)
    else:
     SwaleFlowers.turtlehead_flower(surface,heel,heading,size,blush)
  SwaleFlowers.turtlehead_bud(surface,crown,outward,.53,phase)
 return host_leaf
