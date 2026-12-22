extends Node3D
## Woodland sites, plant beds and small patrols follow the actual terrain and water.
const Plants = preload("res://scripts/woodland_plants.gd")
const Vegetation = preload("res://scripts/woodland_vegetation.gd")
const Habitats = preload("res://scripts/woodland_habitats.gd")
const Landforms = preload("res://scripts/woodland_landforms.gd")
const Creek = preload("res://scripts/woodland_creek.gd")
const Gorge = preload("res://scripts/woodland_gorge.gd")
const Wetlands = preload("res://scripts/woodland_wetlands.gd")
const Fen = preload("res://scripts/woodland_fen.gd")
const Trails = preload("res://scripts/woodland_trails.gd")
const Models = preload("res://scripts/woodland_downloaded_model.gd")
const NPC = preload("res://animals/woodland_npc.tscn")
const GOLDEN_ANGLE := 2.399963

enum Medium { DRY, BANK, WATER }

var habitats: Habitats
var trail_distance: Callable
var cove_rock_footprints: Array[Rect2] = []
var ridge_rock_footprints: Array[Rect2] = []
var plant_beds: Array[Dictionary] = []
var animal_sites := {}
var optional_actors := {}
var field_animals: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

func populate(pond_edge: Callable, lake_edge: Callable, lake_center: Vector2,
              ridge_spruce: Array[Dictionary] = [], ridge_canopy: Array[Vector2] = []) -> Dictionary:
 _rng.seed = 813071
 var bay := Landforms.BAY_CENTER
 var shoreline := [
  # Habitat, species, seed, spread, medium, elevation or depth band, and count.
  [&"pond_marsh",Plants.ARROWHEAD,pond_edge.call(.86),Vector2(.93,.73),Medium.WATER,Vector2(.075,.22),17],
  [&"pond_marsh",Plants.PICKEREL,Vector2(.24,-2.16),Vector2(1.25,.85),Medium.WATER,Vector2(.14,.32),15],
  [&"pond_marsh",Plants.MARIGOLD,pond_edge.call(2.74),Vector2(.84,.62),Medium.BANK,Vector2(.02,.24),11],
  [&"pond_meadow",Plants.BUTTERFLY_WEED,Vector2(2.55,6.54),Vector2(1.22,.70),Medium.DRY,Vector2(.11,1.30),16],
  [&"pond_meadow",Plants.ASTER,Vector2(-3.05,6.55),Vector2(.99,.59),Medium.DRY,Vector2(.03,.62),13],
  [&"woodland_creek",Plants.SENSITIVE_FERN,Vector2(26.92,-4.68),Vector2(1.22,.79),Medium.BANK,Vector2(.055,.40),15],
  [&"woodland_creek",Plants.DOGWOOD,_creek_side(29.6,1.20),Vector2(1.55,.65),Medium.BANK,Vector2(.10,.55),9],
  [&"woodland_lakeshore",Plants.BUR_REED,lake_center.lerp(lake_edge.call(2.31),.98),Vector2(2.4,1.2),Medium.WATER,Vector2(.12,.35),20],
  [&"woodland_lakeshore",Plants.CELERY,lake_center.lerp(lake_edge.call(2.31),.91),Vector2(2.25,1.30),Medium.WATER,Vector2(.44,1.28),24],
  [&"woodland_lakeshore",Plants.DOGWOOD,lake_center.lerp(lake_edge.call(-1.88),1.03),Vector2(1.7,.95),Medium.BANK,Vector2(.10,.56),10],
  [&"ontario_barrier_bay",Plants.ARROWHEAD,bay+Vector2(-28.7,6.7),Vector2(2.9,1.6),Medium.WATER,Vector2(.07,.24),22],
  [&"ontario_barrier_bay",Plants.PICKEREL,bay+Vector2(-23.5,12.5),Vector2(2.5,2.1),Medium.WATER,Vector2(.14,.36),22],
  [&"ontario_barrier_bay",Plants.CELERY,bay+Vector2(-22.2,9.3),Vector2(3.1,2.95),Medium.WATER,Vector2(.50,1.37),26],
  [&"ontario_barrier_bay",Plants.COONTAIL,bay+Vector2(-19.6,9.4),Vector2(3.2,2.85),Medium.WATER,Vector2(.72,1.78),23],
  [&"ontario_backshore_meadow",Plants.COMMON_MILKWEED,Vector2(112.8,18.9),Vector2(1.45,1.0),Medium.DRY,Vector2(.18,2.3),18],
  [&"ontario_backshore_meadow",Plants.ASTER,Vector2(118.1,20.6),Vector2(1.65,1.15),Medium.DRY,Vector2(.02,.95),22],
  [&"ontario_barrier_beach",Plants.BEACHGRASS,Vector2(162.68,-16.04),Vector2(2.6,1.05),Medium.DRY,Vector2(.27,1.80),11],
  [&"ontario_dune_woodland",Plants.BLUEBERRY,_coast_at(122.0,9.70),Vector2(2.7,1.25),Medium.DRY,Vector2(.28,3.5),22],
  [&"ontario_dune_woodland",Plants.BLUEBERRY,_coast_at(198.4,9.30),Vector2(2.7,1.32),Medium.DRY,Vector2(.28,3.5),19],
  [&"adirondack_ridge",Plants.FERN,Landforms.ridge_site(Vector2(-133.2,-145.6)),Vector2(2.75,2.0),Medium.DRY,Vector2(2.5,17.0),18],
  [&"hardwood_forest",Plants.GINGER,Vector2(-9.0,-7.2),Vector2(1.6,1.28),Medium.DRY,Vector2(.10,2.8),20],
  [&"hardwood_forest",Plants.FERN,Vector2(17.6,-13.2),Vector2(2.15,1.3),Medium.DRY,Vector2(.16,2.8),19],
 ]
 var layout := {}
 for plot in shoreline:
  _plant_plot(plot,layout)
 var ridge_plots := [
  [Landforms.RIDGE_MIXED,Plants.BUNCHBERRY,Landforms.ridge_site(Vector2(-138.1,-148.2)),Vector2(2.5,1.55),Medium.DRY,Vector2(4.0,13.5),26],
  [Landforms.RIDGE_MIXED,Plants.DRY_SEDGE,Landforms.ridge_site(Vector2(-129.2,-141.3)),Vector2(2.4,1.65),Medium.DRY,Vector2(3.0,11.0),24],
  [Landforms.RIDGE_CONIFERS,Plants.BUNCHBERRY,Landforms.ridge_site(Vector2(-152.1,-158.3)),Vector2(2.9,1.85),Medium.DRY,Vector2(16.0,26.6),32],
  [Landforms.RIDGE_CONIFERS,Plants.BUNCHBERRY,Landforms.ridge_site(Vector2(-164.2,-154.2)),Vector2(2.65,1.78),Medium.DRY,Vector2(17.0,28.0),30],
  [Landforms.RIDGE_CONIFERS,Plants.BLUEBERRY,Landforms.ridge_site(Vector2(-161.9,-147.6)),Vector2(2.6,1.65),Medium.DRY,Vector2(18.0,26.3),20],
  [Landforms.RIDGE_LEDGE,Plants.BLUEBERRY,Landforms.ridge_site(Vector2(-172.3,-162.4)),Vector2(2.85,1.70),Medium.DRY,Vector2(28.5,33.7),15],
  [Landforms.RIDGE_LEDGE,Plants.BLUEBERRY,Landforms.ridge_site(Vector2(-177.1,-171.7)),Vector2(2.75,1.85),Medium.DRY,Vector2(28.5,33.4),12],
  [Landforms.RIDGE_CONIFERS,Plants.BOG_BILBERRY,Landforms.BILBERRY_SLOPE,Vector2(1.65,1.30),Medium.DRY,Vector2(20.5,28.4),16],
  [Landforms.RIDGE_LEDGE,Plants.BOG_BILBERRY,Landforms.BILBERRY_LEDGE,Vector2(1.65,1.25),Medium.DRY,Vector2(28.5,33.7),14],
 ]
 for plot in ridge_plots:
  _plant_plot(plot,layout)
 _site(&"bay_strider_west",&"ontario_barrier_bay",bay+Vector2(-27.1,8.0),3.2,.33,Medium.WATER,Vector2(.04,.46))
 _site(&"bay_strider_south",&"ontario_barrier_bay",bay+Vector2(-11.5,16.3),3.1,.38,Medium.WATER,Vector2(.04,.54))
 _site(&"creek_strider_pool",&"woodland_creek",_creek_side(27.65,.39),1.9,.19,Medium.WATER,Vector2(.04,.40))
 _site(&"bay_muskrat",&"ontario_barrier_bay",bay+Vector2(-24.5,8.9),4.3,1.04,Medium.WATER,Vector2(.32,1.67))
 _site(&"backshore_rabbit",&"ontario_backshore_meadow",Vector2(110.4,22.1),4.2,1.16,Medium.DRY,Vector2(.14,2.7))
 _site(&"mountain_meadow_rabbit",Landforms.RIDGE_MEADOW,Vector2(105.8,67.8),1.3,1.16,Medium.DRY,Vector2(2.0,8.8))
 _site(&"dune_ant_west",&"ontario_dune_woodland",_coast_at(124.3,9.8),2.6,.70,Medium.DRY,Vector2(.30,3.8))
 _site(&"dune_ant_east",&"ontario_dune_woodland",_coast_at(196.7,9.2),2.6,.70,Medium.DRY,Vector2(.30,3.8))
 _site(&"wood-duck",&"ontario_barrier_bay",bay+Vector2(-15.5,10.1),6.6,1.75,Medium.WATER,Vector2(.22,1.08))
 _site(&"north-american-beaver",&"woodland_lakeshore",lake_center.lerp(lake_edge.call(-1.02),1.05),
  5.0,0.0,Medium.BANK,Vector2(.065,.46))
 _site(&"american-mink",&"woodland_lakeshore",lake_center.lerp(lake_edge.call(2.58),1.03),
  5.0,.57,Medium.BANK,Vector2(.06,.61))
 _site(&"northern-pike",&"woodland_lakeshore",lake_center.lerp(lake_edge.call(1.10),.81),
  7.0,1.75,Medium.WATER,Vector2(.68,3.7))
 _site(&"green-grasshopper",&"ontario_backshore_meadow",Vector2(112.1,18.25),3.0,.46,Medium.DRY,Vector2(.10,2.6))
 _site(&"wild-coyote",&"hardwood_forest",Vector2(18.8,-16.0),6.8,3.5,Medium.DRY,Vector2(.30,3.6))
 _site(&"cow-moose",Landforms.RIDGE_MEADOW,Landforms.LARGE_ANIMAL_MEADOW+Vector2(-9,0),
  4.5,7.2,Medium.DRY,Vector2(2.0,8.8))
 _site(&"elk-range",Landforms.RIDGE_MEADOW,Landforms.LARGE_ANIMAL_MEADOW+Vector2(10,1.0),
  4.5,7.8,Medium.DRY,Vector2(2.0,8.8))
 _site(&"ridge_tiger_lower",Landforms.RIDGE_MIXED,Landforms.ridge_site(Vector2(-136.6,-145.8)),5.2,1.16,Medium.DRY,Vector2(4.0,13.5))
 _site(&"ridge_tiger_upper",Landforms.RIDGE_CONIFERS,Landforms.ridge_site(Vector2(-158.0,-153.3)),6.2,1.16,Medium.DRY,Vector2(17.0,26.6))
 _ridge_squirrel_site(ridge_spruce)
 _habitat_extensions(layout)
 _ridge_bluebead_beds(layout,ridge_canopy)
 _ridge_wood_fern_beds(layout,ridge_canopy)
 # Low colonies occupy soil pockets between the trees and woody shrubs.
 for center: Vector2 in [Vector2(138.08,158.93),Vector2(137.47,148.16),Vector2(124.69,145.71),
  Vector2(128.44,132.49),Vector2(120.71,113.92),Vector2(116.51,106.99)]:
  _plant_plot([Landforms.RIDGE_MIXED,Plants.CANADA_MAYFLOWER,center,
   Vector2(.94,.72),Medium.DRY,Vector2(.95,13.35),22],layout)
 # Painted trillium occurs in small groups scattered below the spruce and fir.
 for center: Vector2 in [Vector2(103.37,98.96),Vector2(94.55,97.37),Vector2(99.50,105.20),
  Vector2(95.43,121.48),Vector2(89.89,129.15),Vector2(80.05,123.88)]:
  _plant_plot([Landforms.RIDGE_CONIFERS,Plants.PAINTED_TRILLIUM,center,
   Vector2(.49,.43),Medium.DRY,Vector2(14.12,27.81),3],layout)
 # Cinnamon fern crowns grow on the damp flanks of raised swamp mounds.
 for center: Vector2 in [Vector2(10.28,-29.36),Vector2(12.54,-28.57),Vector2(15.839,-29.186),
  Vector2(17.269,-32.904),Vector2(19.02,-33.62),Vector2(11.37,-34.82),
  Vector2(14.035,-35.935),Vector2(8.571,-32.306),Vector2(6.31,-39.42),
  Vector2(9.49,-43.2),Vector2(11.32,-39.42),Vector2(6.12,-44.52),Vector2(9.62,-45.52)]:
  _plant_plot([&"maple_swamp",Plants.CINNAMON_FERN,center,
   Vector2(.19,.16),Medium.BANK,Vector2(.06,.34),1],layout)
 # These tall composites occupy damp swale and bank pockets beyond the tread.
 for center: Vector2 in [Vector2(-1.496,6.14),Vector2(-.848,6.34),Vector2(-.2,6.34),
  Vector2(.448,6.54),Vector2(-1.28,5.54),Vector2(-.632,5.54)]:
  _plant_plot([&"pond_meadow",Plants.SPOTTED_JOE_PYE,center,
   Vector2(.16,.11),Medium.DRY,Vector2(.021,.35),1],layout)
 for center: Vector2 in [Vector2(21.2,-24.98),Vector2(19.93,-26.89),Vector2(28.63,-31.37),
  Vector2(26.0,-35.99)]:
  _plant_plot([&"woodland_marsh",Plants.SPOTTED_JOE_PYE,center,
   Vector2(.86,.64),Medium.BANK,Vector2(.045,.32),5],layout)
 # Buttonbush roots in shallow shelves in the lee of the barrier.
 for bed: Vector4 in [Vector4(128.75,7.05,.78,1.6),Vector4(139.20,24.08,1.50,.82),
  Vector4(153.80,24.58,1.76,.73),Vector4(174.02,19.91,1.44,1.03)]:
  _plant_plot([&"ontario_barrier_bay",Plants.BUTTONBUSH,Vector2(bed.x,bed.y),
   Vector2(bed.z,bed.w),Medium.WATER,Vector2(.035,.176),3],layout)
 # Bergamot forms small colonies on sunny ground above the damp swale.
 for center: Vector2 in [Vector2(-1.91,7.66),Vector2(.31,9.40),
  Vector2(4.08,7.56),Vector2(5.78,8.75)]:
  _plant_plot([&"pond_meadow",Plants.WILD_BERGAMOT,center,
   Vector2(.80,.58),Medium.DRY,Vector2(.09,1.15),4],layout)
 # The low swale and rooted marsh edges both stay moist through summer.
 for center: Vector2 in [Vector2(-2.05,6.01),Vector2(-.05,5.76),Vector2(1.00,5.97)]:
  _plant_plot([&"pond_meadow",Plants.BONESET,center,
   Vector2(.52,.35),Medium.DRY,Vector2(.034,.29),3],layout)
 for center: Vector2 in [Vector2(19.80,-25.50),Vector2(28.00,-35.70),Vector2(29.20,-29.10)]:
  _plant_plot([&"woodland_marsh",Plants.BONESET,center,
   Vector2(.73,.66),Medium.BANK,Vector2(.032,.25),4],layout)
 # Dropseed is scattered across the sunny interior between the mature oaks.
 for center: Vector2 in [Vector2(-58.9,78.5),Vector2(-62.1,74.9),
  Vector2(-48.1,78.2),Vector2(-56.9,83.2)]:
  _plant_plot([Landforms.OAK_OPENING,Plants.PRAIRIE_DROPSEED,center,
   Vector2(1.28,.87),Medium.DRY,Vector2(.30,5.70),5],layout)
 # Late-blooming asters occupy sunny soil above the swale and between the oaks.
 for center: Vector2 in [Vector2(-4.15,7.78),Vector2(.80,10.25)]:
  _plant_plot([&"pond_meadow",Plants.SMOOTH_ASTER,center,
   Vector2(.72,.54),Medium.DRY,Vector2(.10,1.15),4],layout)
 for center: Vector2 in [Vector2(-53.4,79.0),Vector2(-60.8,80.8),Vector2(-48.6,73.0)]:
  _plant_plot([Landforms.OAK_OPENING,Plants.SMOOTH_ASTER,center,
   Vector2(.91,.66),Medium.DRY,Vector2(.30,5.70),5],layout)
 # Scattered pockets of leaf litter on the wooded banks above the vernal pool.
 for center: Vector2 in [Vector2(-8.4,-3.45),Vector2(-6.4,-5.7),Vector2(7.4,-5.5),Vector2(10.0,-4.9)]:
  _plant_plot([&"hardwood_forest",Plants.RED_TRILLIUM,center,
   Vector2(.81,.68),Medium.DRY,Vector2(.05,1.8),4],layout)
 return layout

func _habitat_extensions(layout: Dictionary) -> void:
 var plots := [
  [Landforms.OAK_OPENING,Plants.LITTLE_BLUESTEM,Vector2(-60,75),Vector2(12,9),Medium.DRY,Vector2(-1,9),115],
  [Landforms.OAK_OPENING,Plants.LITTLE_BLUESTEM,Vector2(-50,81),Vector2(10,8),Medium.DRY,Vector2(-1,9),80],
  [Landforms.OAK_OPENING,Plants.BUTTERFLY_WEED,Vector2(-58,70),Vector2(8,5),Medium.DRY,Vector2(-1,9),37],
  [Landforms.OAK_OPENING,Plants.COMMON_MILKWEED,Vector2(-52,77),Vector2(8,7),Medium.DRY,Vector2(-1,9),26],
  [Landforms.OAK_OPENING,Plants.ASTER,Vector2(-65,82),Vector2(7,5),Medium.DRY,Vector2(-1,9),32],
  [Landforms.OAK_OPENING,Plants.DRY_SEDGE,Vector2(-45,74),Vector2(9,6),Medium.DRY,Vector2(-1,9),54],
  [Landforms.RIDGE_MEADOW,Plants.DRY_SEDGE,Vector2(118,77),Vector2(19,13),Medium.DRY,Vector2(2,9),85],
  [Landforms.RIDGE_MEADOW,Plants.ASTER,Vector2(106,70),Vector2(7,6),Medium.DRY,Vector2(2,9),34],
  [Landforms.RIDGE_MEADOW,Plants.LITTLE_BLUESTEM,Vector2(122,84),Vector2(17,9),Medium.DRY,Vector2(2,9),90],
  [Landforms.RIDGE_LAKE,Plants.BUR_REED,Vector2(42,169),Vector2(13,5),Medium.WATER,Vector2(.10,.40),30],
  [Landforms.RIDGE_LAKE,Plants.SEDGE,Vector2(20,151),Vector2(5,11),Medium.BANK,Vector2(.025,.48),36],
  [Landforms.RIDGE_LAKE,Plants.DOGWOOD,Vector2(48,134),Vector2(12,4),Medium.BANK,Vector2(.035,.78),26],
  [&"woodland_marsh",Plants.BULRUSH,Vector2(24,-34.5),Vector2(4.6,3),Medium.WATER,Vector2(.12,.48),54],
  [&"woodland_marsh",Plants.CATTAIL,Vector2(25,-36),Vector2(6,2.3),Medium.WATER,Vector2(.05,.37),52],
  [&"maple_swamp",Plants.SENSITIVE_FERN,Vector2(8,-43),Vector2(6,6),Medium.BANK,Vector2(.04,.40),49],
  [Fen.MARL,Plants.CRAWES_SEDGE,Vector2(-7,-26),Vector2(6,4),Medium.BANK,Vector2(.01,.24),49],
  [Fen.CEDARS,Plants.SENSITIVE_FERN,Vector2(-8,-37),Vector2(8,5),Medium.BANK,Vector2(.035,.45),49],
  [&"pond_meadow",Plants.LITTLE_BLUESTEM,Vector2(-4.45,9.43),Vector2(2.18,1.1),Medium.DRY,Vector2(.10,1.15),29],
  [&"pond_meadow",Plants.LITTLE_BLUESTEM,Vector2(4.73,9.79),Vector2(2.44,1.06),Medium.DRY,Vector2(.10,1.3),32],
  [&"pond_meadow",Plants.COMMON_MILKWEED,Vector2(2.12,8.47),Vector2(1.63,.89),Medium.DRY,Vector2(.13,1.1),14],
  [&"pond_meadow",Plants.ASTER,Vector2(2.38,10.35),Vector2(1.65,.82),Medium.DRY,Vector2(.07,1.2),19],
  [&"pond_meadow",Plants.DRY_SEDGE,Vector2(-5.54,7.66),Vector2(1.40,.72),Medium.DRY,Vector2(.08,1.15),16],
  [&"woodland_marsh",Plants.IRIS,Vector2(27.73,-24.8),Vector2(1.7,.91),Medium.BANK,Vector2(.03,.38),12],
  [&"woodland_marsh",Plants.BUR_REED,Vector2(24.5,-23.35),Vector2(2.45,1.35),Medium.WATER,Vector2(.12,.39),14],
  [&"maple_swamp",Plants.SENSITIVE_FERN,Vector2(11.96,-29.28),Vector2(2.15,1.15),Medium.BANK,Vector2(.07,.48),18],
  [&"maple_swamp",Plants.JEWELWEED,Vector2(14.82,-33.82),Vector2(1.58,1.1),Medium.BANK,Vector2(.055,.39),17],
  [&"maple_swamp",Plants.CABBAGE,Vector2(11.13,-33.97),Vector2(1.54,1.2),Medium.BANK,Vector2(.025,.31),11],
  [Fen.MARL,Plants.CRAWES_SEDGE,Vector2(.54,-27.3),Vector2(1.38,1.28),Medium.BANK,Vector2(.012,.18),17],
  [Fen.CEDARS,Plants.SENSITIVE_FERN,Vector2(.65,-36.76),Vector2(1.44,1.20),Medium.BANK,Vector2(.04,.31),15],
  [Landforms.RIDGE_MIXED,Plants.FERN,Landforms.ridge_site(Vector2(-132.0,-147.9)),Vector2(2.63,2.0),Medium.DRY,Vector2(4.0,13.5),24],
  [Landforms.RIDGE_CONIFERS,Plants.BUNCHBERRY,Landforms.ridge_site(Vector2(-155.0,-165.2)),Vector2(3.3,2.4),Medium.DRY,Vector2(14.3,28.0),30],
  [Gorge.REGION,Plants.WATER_WILLOW,Gorge.bank_point(-97.0,.91),Vector2(.83,2.2),Medium.WATER,Vector2(.065,.29),21],
  [Gorge.REGION,Plants.SCOURING_RUSH,Gorge.bank_point(-88.2,-1.22),Vector2(.87,2.13),Medium.BANK,Vector2(.035,.39),20],
  [Gorge.REGION,Plants.CARDINAL,Gorge.bank_point(-74.8,-1.22),Vector2(.91,2.2),Medium.BANK,Vector2(.05,.49),14],
  [Gorge.REGION,Plants.DOGWOOD,Gorge.bank_point(-63.4,1.31),Vector2(1.3,2.28),Medium.BANK,Vector2(.07,.58),12],
  [Gorge.REGION,Plants.SENSITIVE_FERN,Gorge.bank_point(-84.2,-1.34),Vector2(1.25,2.38),Medium.BANK,Vector2(.06,.47),21],
  [Gorge.REGION,Plants.FERN,Gorge.bank_point(-79.4,3.16),Vector2(1.5,2.65),Medium.DRY,Vector2(4.6,10.8),19],
  [Gorge.REGION,Plants.GINGER,Gorge.bank_point(-68.7,3.28),Vector2(1.48,2.34),Medium.DRY,Vector2(4.6,11.6),16],
  [&"pond_meadow",Plants.LITTLE_BLUESTEM,Vector2(-1.73,10.27),Vector2(1.98,.85),Medium.DRY,Vector2(.14,1.20),24],
  [&"pond_meadow",Plants.LITTLE_BLUESTEM,Vector2(6.68,7.63),Vector2(1.30,.91),Medium.DRY,Vector2(.14,1.24),18],
  [Landforms.RIDGE_LAKE,Plants.BUR_REED,Vector2(60.35,146.9),Vector2(1.18,1.15),Medium.WATER,Vector2(.12,.43),15],
  [Landforms.RIDGE_LAKE,Plants.BUR_REED,Vector2(60.1,151.25),Vector2(1.05,1.18),Medium.WATER,Vector2(.12,.44),14],
  [Landforms.RIDGE_LAKE,Plants.SPATTERDOCK,Vector2(57.8,147.0),Vector2(2.05,1.42),Medium.WATER,Vector2(.42,.93),13],
  [Landforms.RIDGE_LAKE,Plants.SPATTERDOCK,Vector2(57.5,152.1),Vector2(2.12,1.51),Medium.WATER,Vector2(.43,.95),16],
  [Landforms.RIDGE_LAKE,Plants.IRIS,Vector2(61.5,151.65),Vector2(1.44,1.65),Medium.BANK,Vector2(.035,.36),16],
  [Landforms.RIDGE_MEADOW,Plants.WHITE_ASTER,Landforms.MEADOW_FLOWERS,Vector2(2.7,1.4),Medium.DRY,Vector2(2.1,6.1),32],
  [Landforms.RIDGE_MEADOW,Plants.WHITE_ASTER,Vector2(110.8,65.7),Vector2(3.2,1.9),Medium.DRY,Vector2(2.1,6.1),38],
  [Landforms.RIDGE_MEADOW,Plants.ASTER,Landforms.MEADOW_FLOWERS+Vector2(1.12,.38),Vector2(1.72,.92),Medium.DRY,Vector2(2.1,6.4),18],
  [Landforms.RIDGE_MEADOW,Plants.SEDGE,Landforms.MEADOW_SWALE,Vector2(6.3,2.28),Medium.DRY,Vector2(2.1,6.1),77],
  [Landforms.RIDGE_MEADOW,Plants.SEDGE,Vector2(109.9,67.2),Vector2(3.1,2.0),Medium.DRY,Vector2(2.1,6.1),46],
  [Landforms.RIDGE_MEADOW,Plants.DOGWOOD,Vector2(104.6,65.73),Vector2(2.4,1.32),Medium.DRY,Vector2(2.1,6.1),16],
  [Landforms.RIDGE_MEADOW,Plants.DOGWOOD,Vector2(109.0,64.45),Vector2(2.4,1.35),Medium.DRY,Vector2(2.1,6.1),17],
  [Landforms.RIDGE_MEADOW,Plants.LITTLE_BLUESTEM,Vector2(129.6,67.45),Vector2(5.36,2.7),Medium.DRY,Vector2(2.1,7.8),42],
  [Landforms.RIDGE_MEADOW,Plants.BOTTLEBRUSH_GRASS,Vector2(132.55,66.35),Vector2(2.75,2.2),Medium.DRY,Vector2(.95,4.0),43],
  [Landforms.RIDGE_MIXED,Plants.BOTTLEBRUSH_GRASS,Vector2(138.4,64.42),Vector2(2.9,2.6),Medium.DRY,Vector2(.75,4.8),38],
  [Landforms.RIDGE_MIXED,Plants.BOTTLEBRUSH_GRASS,Vector2(142.35,79.25),Vector2(2.9,2.25),Medium.DRY,Vector2(.72,3.8),32],
  [Landforms.RIDGE_MIXED,Plants.FERN,Vector2(140.4,63.55),Vector2(2.3,2.1),Medium.DRY,Vector2(.74,4.1),22],
  [Landforms.RIDGE_MIXED,Plants.PARTRIDGEBERRY,Vector2(140.2,66.55),Vector2(2.18,1.65),Medium.DRY,Vector2(.72,3.9),27],
  [Landforms.OAK_OPENING,Plants.BOTTLEBRUSH_GRASS,Vector2(-66.2,84.05),Vector2(2.85,2.2),Medium.DRY,Vector2(.82,5.0),44],
  [Landforms.OAK_OPENING,Plants.BOTTLEBRUSH_GRASS,Vector2(-70.75,85.2),Vector2(2.27,1.8),Medium.DRY,Vector2(.68,4.6),31],
  [Landforms.OAK_OPENING,Plants.BLUEBERRY,Vector2(-68.4,85.75),Vector2(3.7,2.25),Medium.DRY,Vector2(.78,4.1),20],
  [Landforms.RIDGE_LAKE,Plants.PIPEWORT,Vector2(59.16,145.65),Vector2(.74,.61),Medium.WATER,Vector2(.105,.39),23],
  [Landforms.RIDGE_LAKE,Plants.PIPEWORT,Vector2(60.84,147.18),Vector2(.38,.52),Medium.WATER,Vector2(.105,.32),17],
  [Landforms.RIDGE_LAKE,Plants.PIPEWORT,Vector2(60.12,152.01),Vector2(.61,.55),Medium.WATER,Vector2(.105,.36),22],
  [Landforms.RIDGE_LAKE,Plants.PIPEWORT,Vector2(60.88,155.50),Vector2(.47,.85),Medium.WATER,Vector2(.105,.43),24],
  [Landforms.RIDGE_LAKE,Plants.WATERSHIELD,Vector2(52.92,144.22),Vector2(1.33,.92),Medium.WATER,Vector2(.72,1.52),19],
  [Landforms.RIDGE_LAKE,Plants.WATERSHIELD,Vector2(55.14,145.52),Vector2(.99,.83),Medium.WATER,Vector2(.72,1.52),15],
  [Landforms.RIDGE_LAKE,Plants.WATERSHIELD,Vector2(58.62,156.49),Vector2(1.11,.97),Medium.WATER,Vector2(.72,1.52),18],
  [Landforms.RIDGE_LAKE,Plants.WATERSHIELD,Vector2(57.72,159.48),Vector2(1.36,1.08),Medium.WATER,Vector2(.72,1.52),22],
 ]
 for plot in plots:
  _plant_plot(plot,layout)
 _site(&"meadow_cricket",&"pond_meadow",Vector2(-3.9,9.04),1.05,.47,Medium.DRY,Vector2(.11,1.10))
 _site(&"maple_swamp_strider",&"maple_swamp",Wetlands.SWAMP_BACKWATER,1.35,.23,Medium.WATER,Vector2(.065,.38))
 _site(&"bog_strider",&"sphagnum_bog",Wetlands.Bog.CENTER,1.0,.18,Medium.WATER,Vector2(.08,.28))
 _site(&"gorge_strider",Gorge.REGION,Gorge.bank_point(-96.4,-.55),1.55,.27,Medium.WATER,Vector2(.21,.96))
 _site(&"mountain_cove_strider_inlet",Landforms.RIDGE_LAKE,Vector2(59.85,145.25),1.3,.37,Medium.WATER,Vector2(.13,.64))
 _site(&"mountain_cove_strider_shelf",Landforms.RIDGE_LAKE,Vector2(60.25,150.0),1.35,.46,Medium.WATER,Vector2(.19,.63))
 _site(&"gorge_perch",Gorge.REGION,Gorge.bank_point(-80.3,1.21),1.0,0.0,Medium.BANK,Vector2(.08,.52))
 _site(&"gorge_strike",Gorge.REGION,Gorge.bank_point(-80.3,.34),1.14,0.0,Medium.WATER,Vector2(.33,1.15))

func _ridge_bluebead_beds(layout: Dictionary, conifers: Array[Vector2]) -> void:
 var planted: Array[Vector2] = []
 var height_band := Vector2(14.1,28.2)
 for trunk in conifers:
  var distance := Landforms.ridge_trail_distance(trunk)
  if distance<1.0 or distance>10.7:
   continue
  if habitats.region_at(trunk)!=Landforms.RIDGE_CONIFERS:
   continue
  for edge in 8:
   var offset := Vector2.from_angle(float(edge)*GOLDEN_ANGLE+trunk.x*.27)*1.43
   var center := trunk+offset
   var clearance := Landforms.ridge_trail_distance(center)
   if clearance<2.50 or clearance>9.3:
    continue
   if planted.any(func(other: Vector2) -> bool: return center.distance_squared_to(other)<4.6*4.6):
    continue
   var soil := contact(center,Landforms.RIDGE_CONIFERS,Medium.DRY,height_band)
   if soil.origin==Vector3.INF or soil.basis.y.y<.82:
    continue
   var before := plant_beds.size()
   _plant_plot([Landforms.RIDGE_CONIFERS,Plants.BLUEBEAD_LILY,center,
    Vector2(.94,.79),Medium.DRY,height_band,13],layout)
   if plant_beds.size()>before:
    planted.append(center)
    break
  if planted.size()==5:
   return

func _ridge_wood_fern_beds(layout: Dictionary, conifers: Array[Vector2]) -> void:
 var cover: Dictionary = layout.get(Landforms.RIDGE_CONIFERS,{})
 var occupied: Array[Vector2] = []
 for species: StringName in [Plants.BLUEBEAD_LILY,Plants.BLUEBERRY,Plants.BOG_BILBERRY]:
  for pose: Transform3D in cover.get(species,[]):
   occupied.append(Vector2(pose.origin.x,pose.origin.z))
 var band := Vector2(15.5,27.8)
 # Sample beneath nearby conifers at intervals along the switchbacks.
 var anchors := [Vector2(97,102),Vector2(103,116),Vector2(92,126),
  Vector2(98,134),Vector2(89,142),Vector2(81,128)]
 for anchor: Vector2 in anchors:
  var best := 8.5*8.5
  var chosen := Vector2.INF
  for trunk in conifers:
   if trunk.distance_squared_to(anchor)>117.0:
    continue
   for edge in 18:
    var reach := 1.46 if edge%2==0 else 2.63
    var center := trunk+Vector2.from_angle(GOLDEN_ANGLE*edge+trunk.y*.22)*reach
    var trail := Landforms.ridge_trail_distance(center)
    var score := center.distance_squared_to(anchor)
    if score>=best or trail<2.36 or trail>6.8 or Landforms.trail_cover(center)>.018:
     continue
    if occupied.any(func(other: Vector2) -> bool: return other.distance_squared_to(center)<1.32*1.32):
     continue
    var soil := contact(center,Landforms.RIDGE_CONIFERS,Medium.DRY,band)
    if soil.origin==Vector3.INF or soil.basis.y.y<.80:
     continue
    best = score
    chosen = center
  if chosen!=Vector2.INF:
   _plant_plot([Landforms.RIDGE_CONIFERS,Plants.INTERMEDIATE_FERN,chosen,
    Vector2(.88,.79),Medium.DRY,band,5],layout)
   occupied.append(chosen)

func _ridge_squirrel_site(spruces: Array[Dictionary]) -> void:
 for spruce in spruces:
  var tree: Vector2 = spruce.point
  if habitats.region_at(tree)!=Landforms.RIDGE_CONIFERS:
   continue
  for edge in 12:
   var direction := Vector2.from_angle(edge*2.399963)
   var point := tree+direction*1.10
   if Landforms.ridge_trail_distance(point)<2.0:
    continue
   _site(&"red-squirrel",Landforms.RIDGE_CONIFERS,point,0.0,0.0,Medium.DRY,Vector2(16.0,28.5))
   if animal_sites.has(&"red-squirrel"):
    return

static func _creek_side(x: float, bank_offset: float) -> Vector2:
 return Vector2(x,Creek.center(x)+Creek.width(x)*bank_offset)

static func _coast_at(x: float, sand_offset: float) -> Vector2:
 return Vector2(x,Landforms.open_shore_z(x)+sand_offset)

func _plant_plot(plot: Array, layout: Dictionary) -> void:
 var region: StringName = plot[0]
 var species: StringName = plot[1]
 var center: Vector2 = plot[2]
 var spread: Vector2 = plot[3]
 var medium: int = plot[4]
 var band: Vector2 = plot[5]
 var count: int = plot[6]
 var planting: Array[Transform3D] = []
 var separation := .30 if species==Plants.DOGWOOD else .14
 if species==Plants.BLUEBEAD_LILY:
  separation = .245
 elif species==Plants.INTERMEDIATE_FERN:
  separation = .48
 elif species==Plants.CANADA_MAYFLOWER:
  separation = .117
 elif species in [Plants.PAINTED_TRILLIUM,Plants.RED_TRILLIUM]:
  separation = .275
 elif species==Plants.SPOTTED_JOE_PYE:
  separation = .51
 elif species==Plants.BUTTONBUSH:
  separation = 1.03
 elif species in [Plants.WILD_BERGAMOT,Plants.BONESET]:
  separation = .39
 elif species==Plants.PRAIRIE_DROPSEED:
  separation = .58
 if species in [Plants.WHITE_ASTER,Plants.BOTTLEBRUSH_GRASS,Plants.SMOOTH_ASTER]:
  separation = .37
 var floating_depth := 0.0
 if species==Plants.SPATTERDOCK:
  separation = .73
  floating_depth = Plants.SPATTERDOCK_STEM_DEPTH
 elif species==Plants.WATERSHIELD:
  separation = .42
  floating_depth = Plants.WATERSHIELD_STEM_DEPTH
 var azimuth := _rng.randf_range(0.0,TAU)
 for index in 116:
  var radial := Vector2.from_angle(azimuth+GOLDEN_ANGLE*index)*sqrt((float(index)+.2)/116.0)
  var point := center+radial*spread
  if medium!=Medium.WATER and (trail_distance.call(point)<.85 or Landforms.trail_cover(point)>.45
    or Gorge.trail_cover(point)>.12 or Fen.trail_cover(point)>.12 or Wetlands.path_distance(point)<.79
    or Trails.connector_distance(point)<.68):
   continue
  if (species in [Plants.BLUEBEAD_LILY,Plants.INTERMEDIATE_FERN,Plants.CANADA_MAYFLOWER,Plants.PAINTED_TRILLIUM]
    and Landforms.trail_cover(point)>.06):
   continue
  if species==Plants.PAINTED_TRILLIUM and ridge_rock_footprints.any(func(rock: Rect2) -> bool:
   return rock.has_point(point)):
   continue
  if species==Plants.PIPEWORT and cove_rock_footprints.any(func(rock: Rect2) -> bool: return rock.has_point(point)):
   continue
  if species==Plants.SPOTTED_JOE_PYE:
   if Trails.connector_distance(point)<.96 or Wetlands.path_distance(point)<.96:
    continue
   if region==&"pond_meadow" and Vegetation.swale_weight(point)<.54:
    continue
  if species==Plants.WILD_BERGAMOT and Vegetation.swale_weight(point)>.32:
   continue
  if species==Plants.BONESET and region==&"pond_meadow" and Vegetation.swale_weight(point)<.43:
   continue
  if species==Plants.PRAIRIE_DROPSEED and (Landforms.trail_cover(point)>.12
   or Trails.connector_distance(point)<1.10):
   continue
  if species==Plants.SMOOTH_ASTER and region==&"pond_meadow" and Vegetation.swale_weight(point)>.30:
   continue
  var support := contact(point,region,medium,band)
  if support.origin==Vector3.INF:continue
  if species==Plants.BUTTONBUSH and (support.basis.y.y<.89 or Landforms.inlet_distance(point)<7.0
   or Trails.connector_distance(point)<1.50):
   continue
  var planting_origin := support.origin
  if species==Plants.CELERY or floating_depth>0.0:
   planting_origin.y = habitats.water_at.call(point)
  if planting.any(func(pose: Transform3D) -> bool: return pose.origin.distance_squared_to(planting_origin)<separation*separation):
   continue
  var size := _rng.randf_range(.68,1.16)
  var yaw := _rng.randf_range(0.0,TAU)
  var embed := .012
  if region==Landforms.RIDGE_MEADOW and species==Plants.SEDGE:
   embed = size*(.119+.024*sin(point.x*2.61+point.y*1.98))
  var pose := Plants.wild_celery_pose(support.origin,planting_origin.y,yaw,size) if species==Plants.CELERY \
   else Plants.planting_pose(support,yaw,size,embed)
  if floating_depth>0.0:
   var depth := planting_origin.y-support.origin.y
   var shape := Vector3(size,depth/floating_depth,size)
   pose = Transform3D(Basis(Vector3.UP,yaw).scaled_local(shape),planting_origin)
  elif species==Plants.PIPEWORT:
   # Rosettes stay rooted in the shelf. Longer stalks reach the air in deeper water.
   var depth: float = habitats.water_at.call(point)-support.origin.y
   var stalk := (depth+.094*size+embed)/Plants.PIPEWORT_SCAPE_HEIGHT
   var shape := Vector3(size,stalk,size)
   pose = Transform3D(Basis(Vector3.UP,yaw).scaled_local(shape),planting_origin-Vector3.UP*embed)
  pose.origin.x = point.x
  pose.origin.z = point.y
  if species in Plants.SUBMERGED_HEIGHTS:
   var depth: float = habitats.water_at.call(point)-support.origin.y
   var lift := Plants.COONTAIL_BED_CLEARANCE if species==Plants.COONTAIL else 0.0
   pose.origin.y += lift
   var height := minf(size,(depth-lift-.10)/float(Plants.SUBMERGED_HEIGHTS[species]))
   pose.basis.y = Vector3.UP*height
  planting.append(pose)
  if planting.size()>=count:break
 if planting.is_empty():return
 if not layout.has(region):layout[region] = {}
 if not layout[region].has(species):layout[region][species] = []
 layout[region][species].append_array(planting)
 plant_beds.append({"region":region,"species":species,"medium":medium,"band":band,"plants":planting})

func contact(point: Vector2, region: StringName, medium: int, band: Vector2) -> Transform3D:
 if habitats.region_at(point)!=region:return Transform3D(Basis.IDENTITY,Vector3.INF)
 var support: Transform3D = habitats.terrain_at.call(point)
 if support.basis.y.y<(.63 if medium==Medium.WATER else .76):return Transform3D(Basis.IDENTITY,Vector3.INF)
 var level: float = habitats.water_at.call(point)
 var height := support.origin.y
 if medium==Medium.WATER:
  if not is_finite(level):return Transform3D(Basis.IDENTITY,Vector3.INF)
  height = level-support.origin.y
 else:
  if is_finite(level):return Transform3D(Basis.IDENTITY,Vector3.INF)
  if medium==Medium.BANK:
   level = _nearby_water(point)
   if not is_finite(level):return Transform3D(Basis.IDENTITY,Vector3.INF)
   height -= level
 if height<band.x or height>band.y:return Transform3D(Basis.IDENTITY,Vector3.INF)
 return support

func _nearby_water(point: Vector2) -> float:
 for reach: float in [.38,.76,1.14,1.52]:
  for ray in 8:
   var offset := Vector2.from_angle(ray*TAU/8.0)*reach
   var level: float = habitats.water_at.call(point+offset)
   if is_finite(level):return level
 return -INF

func _site(key: StringName, region: StringName, seed: Vector2, search: float,
            radius: float, medium: int, band: Vector2) -> void:
 for index in (128 if search>0.0 else 1):
  var offset := Vector2.from_angle(GOLDEN_ANGLE*index)*search*sqrt(float(index)/128.0)
  var center := seed+offset
  if contact(center,region,medium,band).origin==Vector3.INF:continue
  if radius>0.0 and not _patrol_fits(center,radius,region,medium,band):continue
  animal_sites[key] = {"center":center,"region":region,"radius":radius,"medium":medium,"band":band}
  return

func _patrol_fits(center: Vector2, radius: float, region: StringName, medium: int, band: Vector2) -> bool:
 for ring: float in [.52,1.0]:
  for axis in 12:
   var point := center+Vector2.from_angle(axis*TAU/12.0)*radius*ring
   if contact(point,region,medium,band).origin==Vector3.INF:return false
 return true

func spawn_optional_models() -> void:
 for source: String in ["wood-duck","north-american-beaver","american-mink","northern-pike",
                        "green-grasshopper","wild-coyote","red-squirrel","cow-moose"]:
  var key := StringName(source)
  if not animal_sites.has(key) or not ResourceLoader.exists(Models.DIRECTORY+source+".glb","PackedScene"):
   continue
  var site: Dictionary = animal_sites[key]
  var at: Transform3D = habitats.terrain_at.call(site.center)
  var animal = NPC.instantiate()
  animal.name = source.to_pascal_case()
  animal.species = source
  animal.roam_radius = site.radius
  animal.position = at.origin
  animal.ground_at = _ground_for.bind(site)
  add_child(animal)
  var entry: Dictionary = animal.field_subject()
  if entry.is_empty():
   animal.queue_free()
   continue
  entry.species = source
  entry.node.set_meta("habitat_id",site.region)
  optional_actors[key] = animal
  field_animals.append(entry)

func _ground_for(world_point: Vector3, site: Dictionary) -> Dictionary:
 var local := to_local(world_point)
 var point := Vector2(local.x,local.z)
 if point.distance_squared_to(site.center)>pow(float(site.radius)+.045,2.0):return {}
 var support := contact(point,site.region,site.medium,site.band)
 if support.origin==Vector3.INF:return {}
 return {"position":to_global(support.origin),"normal":global_basis*support.basis.y}
