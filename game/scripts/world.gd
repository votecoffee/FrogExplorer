class_name WoodlandWorld
extends Node3D

const WATER = 0.0
const POND = Vector2(3.45,2.7)
const POND_START := Vector2(.54,2.84)
const TERRAIN_HALF_EXTENT := 18.0
const FLOOR_REGION_SIZE := 192
const FLOOR_TEXTURES := {
 "grass_texture":"res://assets/woodland/leafy_grass.jpg",
 "mud_texture":"res://assets/woodland/forest_mud.jpg",
 "moss_texture":"res://assets/woodland/moss_floor.jpg",
 "bedrock_texture":"res://assets/woodland/stone_fractured.png",
}
const BARK_TEXTURE := "res://assets/woodland/bark_color.jpg"
const BARK_NORMAL := "res://assets/woodland/bark_normal.png"
const WEST_SHELF_CENTER=Vector2(-2.55,-.72)
const WEST_SHELF_RADII=Vector2(.96,.78)
const WEST_SHELF_DEPTH=.055
const UPPER_PERCH_TREE=14
const FlyFlight := preload("res://scripts/woodland_insect_flight.gd")
const FLY_ORBIT=Vector3(.16,.08,.14)
const FLY_ORBIT_RATES=Vector3(2.3,3.7,2.7)
const FLY_DART_RATE=1.9
const FLY_DART_AMPLITUDE=.36
const FLY_WING_RATE=18.5
const LILY_FLY_CYCLE=6.5
const LILY_FLY_REST=1.60
const LILY_FLY_TRANSITION=.44
const POND_RIPPLE_LIMIT=12 # water.gdshader has the same uniform capacity.
const POND_DEPTH_MAP_SIZE := Vector2i(96, 80)
const POND_DEPTH_RANGE := 1.20
# Keep the capture set and its receiving surface on separate rendering layers.
const WATER_MESH_LIFT := .004
const POND_REFLECTION_SOURCES := 1 << 13
const POND_REFLECTION_WATER := 1 << 14
const POND_RIPPLE_LIFE=1.15
const POND_SWIM_KICK_PHASE=.22
const POND_SWIM_WAKE_START_RADIUS=.035
const POND_DROPLET_LIMIT=96
const POND_DROPLET_GRAVITY=9.0
const POND_AMBIENCE_BUS=&"Pond Ambience"
const POND_SPLASH_VOICES=8
const POND_PLIP=preload("res://assets/audio/pond_plip.tres")
const POND_SPLASH=preload("res://assets/audio/pond_splash.tres")
const PondWildlife = preload("res://scripts/pond_wildlife.gd")
const WoodlandVegetation = preload("res://scripts/woodland_vegetation.gd")
const WoodlandExpansion = preload("res://scripts/woodland_expansion.gd")
const WoodlandLandforms = preload("res://scripts/woodland_landforms.gd")
const WoodlandHabitats = preload("res://scripts/woodland_habitats.gd")
const HabitatPopulation = preload("res://scripts/woodland_habitat_population.gd")
const WoodlandCreek = preload("res://scripts/woodland_creek.gd")
const WoodlandGorge = preload("res://scripts/woodland_gorge.gd")
const WoodlandWetlands = preload("res://scripts/woodland_wetlands.gd")
const WoodlandFen = preload("res://scripts/woodland_fen.gd")
const WoodlandVisitors = preload("res://scripts/woodland_visitors.gd")
const WoodlandEdgeFauna = preload("res://scripts/woodland_edge_fauna.gd")
const WoodlandShoreGulls = preload("res://scripts/woodland_shore_gulls.gd")
const WoodlandCormorants = preload("res://scripts/woodland_cormorants.gd")
const WoodlandTerns = preload("res://scripts/woodland_terns.gd")
const WoodlandHarrier = preload("res://scripts/woodland_harrier.gd")
const WoodlandPlover = preload("res://scripts/woodland_plover.gd")
const PondFrogLife = preload("res://scripts/pond_frog_life.gd")
const FieldGuide = preload("res://scripts/woodland_field_guide.gd")
const Deadwood = preload("res://scripts/woodland_deadwood.gd")
const WoodlandFungi = preload("res://scripts/woodland_fungi.gd")
const WaterLily = preload("res://scripts/woodland_water_lily.gd")
const WoodlandLandFauna = preload("res://scripts/woodland_land_fauna.gd")
const WoodlandSmallFauna = preload("res://scripts/woodland_small_fauna.gd")
const CreekJewelwings = preload("res://scripts/woodland_ebony_jewelwings.gd")
const MarshBlackbirds = preload("res://scripts/woodland_marsh_blackbirds.gd")
const CedarWaterthrush = preload("res://scripts/woodland_cedar_waterthrush.gd")
const BogSalamanders = preload("res://scripts/woodland_four_toed_salamander.gd")
const DownloadedModel = preload("res://scripts/woodland_downloaded_model.gd")
const Forms = preload("res://scripts/woodland_forms.gd")
const Trees = preload("res://scripts/woodland_trees.gd")
const BarkDetail = preload("res://scripts/woodland_bark_detail.gd")
const BARK_FLAKE_SHADER = preload("res://shaders/woodland_bark_flakes.gdshader")
const Plants = preload("res://scripts/woodland_plants.gd")
const Stone = preload("res://scripts/woodland_stone.gd")
const CLEARING_HARDWOODS := {4:Trees.SYCAMORE,5:Trees.BASSWOOD,7:Trees.BEECH,11:Trees.SUGAR_MAPLE,16:Trees.HICKORY,19:Trees.TULIP}
var trees: Array[Dictionary] = []
const Forage = preload("res://scripts/woodland_forage.gd")
var forage: Forage
var flies: Array[Dictionary] = []
var elapsed = 0.0
var rng = RandomNumberGenerator.new()
var environment: Environment
var fly_mesh: Mesh
var lily_fly_pad:MeshInstance3D
var stone_mesh: Mesh
var materials = {}
var staging=false
var spawn_point=Vector3(POND_START.x,.2,POND_START.y)
var spawn_heading=PI
var recovery_points:Array[Vector3]=[]
var travel_bounds=Rect2(-10.5,-10.5,21,21)
var camera_far=65.0
var overhead_view_offset := Vector3(0, 5.2, 2)
var dry_fog_density=.0054
var dry_fog_color=Color(.59,.69,.75)
var surface_top=150.0
var surface_bottom=-100.0
var recovery_floor=-60.0
var flight_ceiling=120.0
var pond_water_enabled=false
var pond_material:ShaderMaterial
var lake_material:ShaderMaterial
var wetland_material:ShaderMaterial
var fen_material:ShaderMaterial
var mountain_lake_material:ShaderMaterial
var pond_reflection: ReflectionProbe
var pond_tracks:Dictionary={}
var pond_ripples:Array[Dictionary]=[]
var pond_spray:MultiMesh
var pond_droplets:Array[Dictionary]=[]
var pond_splash_voices:Array[AudioStreamPlayer3D]=[]
var next_pond_splash_voice=0
var wildlife: PondWildlife
var lake_wildlife: Node3D
var bird_perches: Array[Transform3D] = []
var vegetation: WoodlandVegetation
var foreground_bark: Material
var canopy_material: ShaderMaterial
var climbable_canopy_material: ShaderMaterial
var twig_material: StandardMaterial3D
var shoot_material: ShaderMaterial
var tree_fruit_material: StandardMaterial3D
var visitors: WoodlandVisitors
var edge_fauna: WoodlandEdgeFauna
var shore_gulls: WoodlandShoreGulls
var coastal_cormorants: WoodlandCormorants
var coastal_terns: WoodlandTerns
var backshore_harrier: WoodlandHarrier
var beach_plover: WoodlandPlover
var frog_life: PondFrogLife
var field_guide: FieldGuide
var wildlife_habitats: WoodlandHabitats
var habitat_population: HabitatPopulation
var fungi: WoodlandFungi
var land_fauna: WoodlandLandFauna
var small_fauna: WoodlandSmallFauna
var cedar_waterthrush: CedarWaterthrush
var bog_salamanders: BogSalamanders
var creek_jewelwings: CreekJewelwings
var marsh_blackbirds: MarshBlackbirds
var _woodland_surface: Callable
var _wildlife_observers := PackedVector3Array()
static var _daylight_sky: Sky
static var _baked_lake_depth: ImageTexture

func activate():
 staging=false
 if environment==null:_lighting()

func set_collision_layers(layer:int,node:Node=self):
 if node is CollisionObject3D:node.collision_layer=layer
 for child in node.get_children():set_collision_layers(layer,child)


func material(key, color, roughness=0.9):
 if materials.has(key): return materials[key]
 var mat = StandardMaterial3D.new()
 mat.albedo_color = color
 mat.roughness = roughness
 materials[key] = mat
 return mat

func noise_texture(noise:FastNoiseLite,width:int,height:int,gradient:Gradient):
 # Generate synchronously so a short headless run cannot exit with texture
 # worker resources still pending.
 var image=noise.get_image(width,height)
 image.convert(Image.FORMAT_RGB8)
 for y in range(height):
  for x in range(width):image.set_pixel(x,y,gradient.sample(image.get_pixel(x,y).r))
 return ImageTexture.create_from_image(image)

func pond_radius(x: float,z: float):
 var angle = atan2(z/POND.y,x/POND.x)
 return Vector2(x/POND.x,z/POND.y).length()/(1+0.045*sin(angle*3)+0.025*cos(angle*5))

func _pond_shoreline(angle: float) -> Vector2:
 var radial := Vector2.from_angle(angle)*POND
 return radial/float(pond_radius(radial.x,radial.y))

func ground_height(x: float,z: float):
 var edge := maxf(absf(x), absf(z))
 if edge >= TERRAIN_HALF_EXTENT:
  return WoodlandExpansion.height_at(x,z)
 var r = pond_radius(x,z)
 var point := Vector2(x,z)
 var land = 0.13+0.065*sin(x*0.8)*cos(z*0.7)+0.025*sin(x*2+z)+.65*smoothstep(7.5,16.0,point.length())
 # An uneven dry rise frames the basin on the lake side, with a lower grade along the footpath.
 var rim := ((point-Vector2(9.3,-4.7))/Vector2(5.7,5.5)).length_squared()
 if rim<1.0:
  var trail := WoodlandExpansion.trail_distance(point)
  land += 1.35*(1.0-smoothstep(0.0,1.0,rim))*smoothstep(4.6,7.0,point.length())*lerpf(.34,1.0,smoothstep(.64,2.8,trail))
 var bed = -1.18*(1-smoothstep(0.18,1.0,r))+0.10*smoothstep(0.88,1.15,r)
 var height=lerpf(bed,land,smoothstep(1.0,1.28,r))
 var swale := WoodlandVegetation.swale_weight(point)
 height = lerpf(height,minf(height,.040),swale)
 if height < -WEST_SHELF_DEPTH:
  var offset=point-WEST_SHELF_CENTER
  var blend=1.0-smoothstep(.48,1.0,(offset/WEST_SHELF_RADII).length())
  # The shelf slopes down into the pond at its inner edge.
  var shelf=-WEST_SHELF_DEPTH-.45*maxf(0.0,offset.x-.35)
  height=lerpf(height,maxf(height,shelf),blend)
 height-=WoodlandExpansion.trail_cut(Vector2(x,z))
 if edge > 11.5:
  height=lerpf(height,WoodlandExpansion.height_at(x,z),smoothstep(11.5,TERRAIN_HALF_EXTENT,edge))
 return height

# Water providers report surface elevation in the active gameplay frame.
func water_level_at(x:float,z:float)->float:
 if not pond_water_enabled:return -INF
 var offset=global_position
 var point=Vector2(x-offset.x,z-offset.z)
 if WoodlandLandforms.mountain_lake_contains(point):
  var shore: Transform3D = _woodland_surface.call(point)
  if shore.origin.y<WoodlandLandforms.MOUNTAIN_LAKE_LEVEL:
   return offset.y+WoodlandLandforms.MOUNTAIN_LAKE_LEVEL
 if WoodlandFen.wet_at(point,_woodland_surface):
  return offset.y+WoodlandFen.grade(point.y)
 if WoodlandGorge.water_possible(point):
  var river_bed: Transform3D = _woodland_surface.call(point)
  var river_level := WoodlandGorge.grade(point.y)
  if river_bed.origin.y<river_level:
   return offset.y+river_level
 if WoodlandCreek.contains_surface(point):
  var level := WoodlandCreek.grade(point.x)
  var bed: Transform3D = _woodland_surface.call(point)
  if bed.origin.y<level:
   return offset.y+level
 if WoodlandLandforms.coast_water_possible(point):
  var bed: Transform3D = _woodland_surface.call(point)
  return offset.y+WATER if bed.origin.y<WATER else -INF
 if WoodlandWetlands.contains_surface(point):
  var floor: Transform3D = _woodland_surface.call(point)
  return offset.y+WATER if floor.origin.y<WATER else -INF
 if (point/POND).length_squared()>=1.0 and WoodlandExpansion.lake_radius(point)>=1.11:return -INF
 return offset.y+WATER if ground_height(point.x,point.y)<WATER else -INF

func water_depth_at(point:Vector3)->float:
 return water_level_at(point.x,point.z)-point.y

func water_tannin_at(point: Vector3) -> float:
 if not wetland_material:
  return 0.0
 var local := point-global_position
 var position := Vector2(local.x,local.z)
 return WoodlandWetlands.Bog.mat_cover(position)

func in_water(p: Vector3):
 return water_depth_at(p)>-.10

func mesh_instance(mesh: Mesh,mat: Material,p: Vector3,scale_value=Vector3.ONE,parent:Node=self):
 var n = MeshInstance3D.new()
 n.mesh=mesh;n.material_override=mat;n.position=p;n.scale=scale_value;parent.add_child(n)
 return n

func _ready():
 field_guide = FieldGuide.new()
 fungi = WoodlandFungi.new()
 fungi.name = "WoodlandFungi"
 fungi.field_guide = field_guide
 add_child(fungi)
 spawn_point=Vector3(POND_START.x,ground_height(POND_START.x,POND_START.y)+.04,POND_START.y)
 spawn_heading=atan2(-POND_START.x,-POND_START.y)
 for p in [Vector2(0,5),Vector2(-2,4),Vector2(4.5,0),Vector2(0,0)]:recovery_points.append(Vector3(p.x,ground_height(p.x,p.y),p.y))
 rng.seed=7102026
 _lighting()
 var terrain := _terrain()
 var expansion := WoodlandExpansion.new()
 expansion.ground_at = ground_height
 expansion.surface_water_at = _wildlife_water_at
 expansion.pond_shoreline_at = _pond_shoreline
 _woodland_surface = expansion.terrain_pose
 wildlife_habitats = WoodlandHabitats.new()
 wildlife_habitats.world = self
 wildlife_habitats.terrain_at = _woodland_surface
 wildlife_habitats.water_at = _wildlife_water_at
 wildlife_habitats.bed_at = func(point: Vector2) -> float: return ground_height(point.x,point.y)
 # The upstream reach includes its banks. At the inlet the lake takes over.
 wildlife_habitats.register_region(&"woodland_creek","rocky_creek",func(point: Vector2) -> bool:
  return point.x<WoodlandCreek.MOUTH-4.0 and WoodlandCreek.bank_distance(point)<1.55)
 wildlife_habitats.register_region(&"woodland_marsh","emergent_marsh",
  WoodlandWetlands.habitat_contains.bind(&"woodland_marsh"))
 wildlife_habitats.register_region(&"maple_swamp","wooded_swamp",
  WoodlandWetlands.habitat_contains.bind(&"maple_swamp"))
 wildlife_habitats.register_region(&"sphagnum_bog","peatland",
  WoodlandWetlands.habitat_contains.bind(&"sphagnum_bog"))
 wildlife_habitats.register_region(WoodlandFen.MARL,"marl_fen",WoodlandFen.habitat_contains.bind(WoodlandFen.MARL))
 wildlife_habitats.register_region(WoodlandFen.CEDARS,"cedar_swamp",WoodlandFen.habitat_contains.bind(WoodlandFen.CEDARS))
 wildlife_habitats.register_region(WoodlandGorge.REGION,"river_gorge",WoodlandGorge.contains)
 wildlife_habitats.register_region(WoodlandLandforms.RIDGE_MIXED,"northern_mixed_forest",
  WoodlandLandforms.ridge_contains.bind(_woodland_surface,WoodlandLandforms.RIDGE_MIXED))
 wildlife_habitats.register_region(WoodlandLandforms.RIDGE_CONIFERS,"mountain_spruce_fir",
  WoodlandLandforms.ridge_contains.bind(_woodland_surface,WoodlandLandforms.RIDGE_CONIFERS))
 wildlife_habitats.register_region(WoodlandLandforms.RIDGE_LEDGE,"exposed_ridge_ledge",
  WoodlandLandforms.ridge_contains.bind(_woodland_surface,WoodlandLandforms.RIDGE_LEDGE))
 wildlife_habitats.register_region(WoodlandLandforms.RIDGE_LAKE,"mountain_lake",WoodlandLandforms.mountain_lake_contains)
 wildlife_habitats.register_region(WoodlandLandforms.RIDGE_MEADOW,"mountain_meadow",WoodlandLandforms.mountain_meadow_contains)
 wildlife_habitats.register_region(WoodlandLandforms.OAK_OPENING,"oak_savanna",WoodlandLandforms.oak_opening_contains)
 wildlife_habitats.register_region(&"ontario_quiet_shore","sand_and_cobble_beach",WoodlandLandforms.plover_beach_contains)
 wildlife_habitats.register_region(&"ontario_dune_woodland","great_lakes_dune_woodland",WoodlandLandforms.dune_woodland_contains)
 wildlife_habitats.register_region(&"ontario_barrier_beach","barrier_beach",WoodlandLandforms.beach_contains)
 wildlife_habitats.register_region(&"ontario_backshore_meadow","coastal_grassland",WoodlandLandforms.backshore_contains)
 wildlife_habitats.register_region(&"ontario_barrier_bay","coastal_bay",WoodlandLandforms.bay_contains)
 wildlife_habitats.register_region(&"lake_ontario_shore","great_lakes_nearshore",WoodlandLandforms.shore_contains)
 wildlife_habitats.read_regions()
 expansion.wildlife_habitats = wildlife_habitats
 _pond(_woodland_surface)
 expansion.lily_landing_center = Vector2(lily_fly_pad.position.x,lily_fly_pad.position.z)
 _woodland(expansion)
 _cover_terrain(terrain)
 _details(expansion)
 _pond_gravel(expansion)
 forage = Forage.new()
 add_child(forage)
 forage.populate(_woodland_surface,_pond_shoreline,field_guide.lily_cover)
 _flies()
 _pond_margin(expansion)
 vegetation = WoodlandVegetation.new()
 vegetation.name = "WoodlandVegetation"
 vegetation.surface_at = expansion.terrain_pose
 vegetation.field_guide = field_guide
 vegetation.arrival_point = Vector2(spawn_point.x,spawn_point.z)
 vegetation.wetland_shoots = expansion.wetland_placements(false)
 for tree in trees:
  vegetation.tree_centers.append(tree.center)
 add_child(vegetation)
 _pond_reflection()
 wildlife = PondWildlife.new()
 wildlife.name = "PondWildlife"
 wildlife.wildlife_habitats = wildlife_habitats
 wildlife.ground_at = ground_height
 wildlife.ambience_bus = POND_AMBIENCE_BUS
 wildlife.bird_perches = bird_perches
 add_child(wildlife)
 var outer := WoodlandExpansion.PLAY_HALF
 travel_bounds = Rect2(-outer,-outer,outer*2.0,outer*2.0)
 camera_far = 265.0
 _expand_woodland(expansion,terrain.material_override)

func _expand_woodland(expansion: WoodlandExpansion, clearing_material: Material) -> void:
 expansion.name = "WoodlandExpansion"
 expansion.field_guide = field_guide
 expansion.fungi = fungi
 expansion.canopy_material = canopy_material
 expansion.deadwood_bark = foreground_bark
 expansion.floor_material = clearing_material
 if clearing_material is ShaderMaterial:
  expansion.floor_material = clearing_material.duplicate()
  expansion.floor_material.set_shader_parameter("exterior_tile",true)
  expansion.floor_material.set_shader_parameter("wetland_trail",PackedVector2Array(WoodlandWetlands.TRAIL))
  var plot := WoodlandWetlands.AREA
  expansion.floor_material.set_shader_parameter("wetland_region",Vector4(plot.position.x,plot.position.y,plot.end.x,plot.end.y))
  var fen_area := WoodlandFen.AREA
  expansion.floor_material.set_shader_parameter("fen_region",Vector4(fen_area.position.x,fen_area.position.y,fen_area.end.x,fen_area.end.y))
  var reach := WoodlandCreek.REACH
  expansion.floor_material.set_shader_parameter("creek_region",Vector4(reach.position.x,reach.position.y,reach.end.x,reach.end.y))
  var gorge := WoodlandGorge.AREA
  expansion.floor_material.set_shader_parameter("gorge_region",Vector4(gorge.position.x,gorge.position.y,gorge.end.x,gorge.end.y))
 if foreground_bark is ShaderMaterial:
  expansion.bark_color = foreground_bark.get_shader_parameter("bark_color")
  expansion.bark_normal = foreground_bark.get_shader_parameter("bark_normal")
  expansion.bark_moss = foreground_bark.get_shader_parameter("moss_color")
 add_child(expansion)
 wildlife.add_boreal_perches(expansion.ridge_spruce_perches)
 fungi.bake()
 lake_wildlife = expansion.lake_wildlife
 wetland_material = expansion.wetlands.water_material
 fen_material = expansion.fen.water_material
 mountain_lake_material = expansion.mountain_lake_material
 var lake := _large_lake()
 expansion.add_aquatic_plants(_pond_shoreline,water_level_at,POND_REFLECTION_SOURCES,lake,WATER_MESH_LIFT)
 expansion.add_riparian_plants(water_level_at)
 habitat_population = HabitatPopulation.new()
 habitat_population.name = "HabitatWildlife"
 habitat_population.habitats = wildlife_habitats
 habitat_population.trail_distance = WoodlandExpansion.trail_distance
 habitat_population.cove_rock_footprints = expansion.cove_rock_footprints
 habitat_population.ridge_rock_footprints = expansion.ridge_rock_footprints
 add_child(habitat_population)
 var habitat_flowers := expansion.add_habitat_plant_beds(habitat_population.populate(
  _pond_shoreline,WoodlandExpansion.shoreline_at,WoodlandExpansion.LAKE_CENTER,
  expansion.ridge_litter_sites,expansion.ridge_canopy))
 wildlife.add_habitat_darners(expansion.darner_grips)
 lake_wildlife.use_bay_coontail(habitat_population.plant_beds)
 habitat_population.spawn_optional_models()
 field_guide.add_animals(habitat_population.field_animals)
 _add_frog_clutches(expansion)
 _add_great_oak(expansion)
 visitors = WoodlandVisitors.new()
 visitors.name = "WoodlandVisitors"
 visitors.wildlife_habitats = wildlife_habitats
 visitors.terrain_at = expansion.terrain_pose
 visitors.shoreline_at = WoodlandExpansion.shoreline_at
 visitors.dry_at = wildlife_ground_dry
 visitors.water_at = _wildlife_water_at
 visitors.strider_ripple_at = water_strider_contact
 visitors.lake_center = WoodlandExpansion.LAKE_CENTER
 visitors.habitat_sites = habitat_population.animal_sites
 add_child(visitors)
 land_fauna = WoodlandLandFauna.new()
 land_fauna.name = "WoodlandLandFauna"
 land_fauna.wildlife_habitats = wildlife_habitats
 land_fauna.terrain_at = expansion.terrain_pose
 land_fauna.dry_at = wildlife_ground_dry
 land_fauna.bark_at = bark_point
 land_fauna.perch_trees.assign([trees[0],trees.back()])
 add_child(land_fauna)
 small_fauna = WoodlandSmallFauna.new()
 small_fauna.name = "WoodlandSmallFauna"
 small_fauna.wildlife_habitats = wildlife_habitats
 small_fauna.terrain_at = expansion.terrain_pose
 small_fauna.shoreline_at = WoodlandExpansion.shoreline_at
 small_fauna.lake_center = WoodlandExpansion.LAKE_CENTER
 small_fauna.meadow_flowers = vegetation.meadow_flowers
 small_fauna.habitat_flowers = habitat_flowers
 small_fauna.habitat_sites = habitat_population.animal_sites
 small_fauna.fen = expansion.fen
 add_child(small_fauna)
 creek_jewelwings = CreekJewelwings.new()
 creek_jewelwings.name = "CreekJewelwings"
 creek_jewelwings.wildlife_habitats = wildlife_habitats
 creek_jewelwings.perches = expansion.jewelwing_perches
 add_child(creek_jewelwings)
 marsh_blackbirds = MarshBlackbirds.new()
 marsh_blackbirds.name = "MarshBlackbirds"
 marsh_blackbirds.perches = expansion.wetlands.blackbird_perches
 marsh_blackbirds.ambience_bus = POND_AMBIENCE_BUS
 marsh_blackbirds.wildlife_habitats = wildlife_habitats
 add_child(marsh_blackbirds)
 cedar_waterthrush = CedarWaterthrush.new()
 cedar_waterthrush.name = "CedarWaterthrush"
 cedar_waterthrush.wildlife_habitats = wildlife_habitats
 cedar_waterthrush.terrain_at = expansion.terrain_pose
 cedar_waterthrush.fen = expansion.fen
 cedar_waterthrush.ambience_bus = POND_AMBIENCE_BUS
 add_child(cedar_waterthrush)
 bog_salamanders = BogSalamanders.new()
 bog_salamanders.name = "BogSalamanders"
 bog_salamanders.terrain_at = expansion.terrain_pose
 bog_salamanders.water_at = _wildlife_water_at
 bog_salamanders.wildlife_habitats = wildlife_habitats
 bog_salamanders.bark = expansion.deadwood_bark
 add_child(bog_salamanders)
 edge_fauna = WoodlandEdgeFauna.new()
 edge_fauna.name = "WoodlandEdgeFauna"
 edge_fauna.wildlife_habitats = wildlife_habitats
 edge_fauna.terrain_at = expansion.terrain_pose
 edge_fauna.shoreline_at = WoodlandExpansion.shoreline_at
 edge_fauna.water_at = water_level_at
 edge_fauna.lake_center = WoodlandExpansion.LAKE_CENTER
 edge_fauna.habitat_sites = habitat_population.animal_sites
 add_child(edge_fauna)
 shore_gulls = WoodlandShoreGulls.new()
 shore_gulls.name = "WoodlandShoreGulls"
 shore_gulls.wildlife_habitats = wildlife_habitats
 shore_gulls.terrain_at = expansion.terrain_pose
 shore_gulls.water_at = _wildlife_water_at
 add_child(shore_gulls)
 coastal_cormorants = WoodlandCormorants.new()
 coastal_cormorants.name = "WoodlandCormorants"
 coastal_cormorants.wildlife_habitats = wildlife_habitats
 coastal_cormorants.terrain_at = expansion.terrain_pose
 coastal_cormorants.water_at = _wildlife_water_at
 add_child(coastal_cormorants)
 coastal_terns = WoodlandTerns.new()
 coastal_terns.name = "WoodlandTerns"
 coastal_terns.wildlife_habitats = wildlife_habitats
 coastal_terns.terrain_at = expansion.terrain_pose
 coastal_terns.water_at = _wildlife_water_at
 coastal_terns.ripple_at = _add_pond_ripple
 add_child(coastal_terns)
 backshore_harrier = WoodlandHarrier.new()
 backshore_harrier.name = "WoodlandHarrier"
 backshore_harrier.wildlife_habitats = wildlife_habitats
 backshore_harrier.terrain_at = expansion.terrain_pose
 add_child(backshore_harrier)
 beach_plover = WoodlandPlover.new()
 beach_plover.name = "WoodlandPlover"
 beach_plover.wildlife_habitats = wildlife_habitats
 beach_plover.terrain_at = expansion.terrain_pose
 add_child(beach_plover)
 for herd in [wildlife,lake_wildlife,visitors,land_fauna,small_fauna,creek_jewelwings,marsh_blackbirds,cedar_waterthrush,bog_salamanders,edge_fauna,shore_gulls,coastal_cormorants,coastal_terns,backshore_harrier,beach_plover,frog_life]:
  field_guide.add_animals(herd.field_animals)
 var center := WoodlandExpansion.LAKE_CENTER
 for p: Vector2 in [Vector2(38,-14), WoodlandExpansion.OAK_POINT + Vector2(-4,3), center + Vector2(7,26)]:
  recovery_points.append(Vector3(p.x,ground_height(p.x,p.y)+.04,p.y))

func _add_frog_clutches(expansion: WoodlandExpansion) -> void:
 frog_life = PondFrogLife.new()
 frog_life.name = "PondFrogLife"
 frog_life.wildlife_habitats = wildlife_habitats
 frog_life.terrain_at = expansion.terrain_pose
 add_child(frog_life)
 for large: bool in [false,true]:
  var center := WoodlandExpansion.LAKE_CENTER if large else Vector2.ZERO
  var angles := [2.68,1.93,-.47] if large else [1.02,-.81,2.34]
  var ages := [0.0,195.0,421.0] if large else [0.0,310.0,565.0]
  for index in angles.size():
   var angle: float = angles[index]
   var edge := WoodlandExpansion.shoreline_at(angle) if large else _pond_shoreline(angle)
   var pool := expansion.shore_height_point(center,edge,-.26)
   var bank := expansion.shore_height_point(center,edge,.18)
   if not large and index==0:
    # Keep the first raft visible through the gap between the emergent plants.
    pool = pool.move_toward(center,.32)
   var point := to_global(Vector3(pool.x,0,pool.y))
   var water := water_level_at(point.x,point.z)-global_position.y
   if is_finite(water):
    frog_life.add_clutch(pool,bank,water,ages[index],not large)
    if large and index==0:
     wildlife.green_frog_call.position = Vector3(pool.x,water+.15,pool.y)
 for pool: Vector2 in [Vector2(.98,1.71),Vector2(-1.28,1.41)]:
  var point := to_global(Vector3(pool.x,0,pool.y))
  var water := water_level_at(point.x,point.z)-global_position.y
  if is_finite(water):
   frog_life.add_caller(pool,water,POND_AMBIENCE_BUS)
 frog_life.pose_at(0.0,false)

func _lighting():
 if staging:return
 environment=Environment.new()
 environment.background_mode=Environment.BG_SKY
 if _daylight_sky==null:
  var clouds := ShaderMaterial.new()
  clouds.shader = preload("res://shaders/woodland_sky.gdshader")
  _daylight_sky = Sky.new()
  _daylight_sky.sky_material = clouds
  _daylight_sky.radiance_size = Sky.RADIANCE_SIZE_512
  _daylight_sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
 environment.sky = _daylight_sky
 environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 environment.ambient_light_color = Color(.72,.81,.89)
 environment.ambient_light_energy = .72
 environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
 environment.fog_enabled = true
 environment.fog_light_color = dry_fog_color
 environment.fog_density = dry_fog_density
 environment.fog_aerial_perspective = .22
 environment.fog_sun_scatter = .13
 environment.fog_sky_affect = .14
 var env := WorldEnvironment.new()
 env.environment = environment
 add_child(env)
 var sun := DirectionalLight3D.new()
 sun.rotation_degrees = Vector3(-54,-35,0)
 sun.light_color = Color(1.0,.94,.82)
 sun.light_energy = 1.19
 sun.shadow_enabled = true
 sun.directional_shadow_max_distance = 25
 add_child(sun)

func _terrain() -> MeshInstance3D:
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var size := TERRAIN_HALF_EXTENT
 var steps := WoodlandExpansion.CLEARING_STEPS
 var side := steps+1
 var step := size*2.0/steps
 # Each grid vertex supplies the same height, color, and normal to all adjacent triangles.
 for row in side:
  for column in side:
   var point := Vector2(-size+column*step,-size+row*step)
   var height := WoodlandExpansion.seam_height(point,column==0 or column==steps,row==0 or row==steps,ground_height)
   var radius: float = pond_radius(point.x,point.y)
   var noise := .5+.5*sin(point.x*5.3+cos(point.y*3.7))*cos(point.y*6.1)
   var green := Color(.12,.22,.085).lerp(Color(.24,.32,.12),noise)
   var color := Color(.20,.16,.095).lerp(green,smoothstep(.95,1.38,radius))
   if height<-.1:
    color = Color(.12,.16,.11).lerp(Color(.24,.23,.15),noise)
   var dx: float = ground_height(point.x-.02,point.y)-ground_height(point.x+.02,point.y)
   var dz: float = ground_height(point.x,point.y-.02)-ground_height(point.x,point.y+.02)
   surface.set_color(color)
   surface.set_uv(point*.3)
   var trail_cover := maxf(WoodlandLandforms.trail_cover(point),WoodlandFen.trail_cover(point))
   trail_cover = maxf(trail_cover,WoodlandExpansion.Trails.cover(point))
   surface.set_uv2(Vector2(0.0,trail_cover))
   surface.set_normal(Vector3(dx,.04,dz).normalized())
   surface.add_vertex(Vector3(point.x,height,point.y))
 for row in steps:
  for column in steps:
   var corner := row*side+column
   for index: int in [corner,corner+1,corner+side,corner+1,corner+side+1,corner+side]:
    surface.add_index(index)
 var mesh := surface.commit()
 var ground: MeshInstance3D = mesh_instance(mesh,null,Vector3.ZERO)
 ground.name = "PondGround"
 var body=StaticBody3D.new();body.collision_layer=1;var collision=CollisionShape3D.new();var shape=mesh.create_trimesh_shape();shape.backface_collision=true;collision.shape=shape;body.add_child(collision);ground.add_child(body)
 return ground

func _cover_terrain(ground: MeshInstance3D) -> void:
 var floor_material := ShaderMaterial.new()
 floor_material.shader = preload("res://shaders/woodland_floor.gdshader")
 for parameter: String in FLOOR_TEXTURES:
  var path: String = FLOOR_TEXTURES[parameter]
  if not ResourceLoader.exists(path):
   # Fresh headless runs may start before Godot has imported the photographs.
   ground.material_override = _procedural_ground_material()
   return
  floor_material.set_shader_parameter(parameter, _scenery_texture(path))
 floor_material.set_shader_parameter("floor_regions", _floor_regions())
 floor_material.set_shader_parameter("terrain_half_extent", TERRAIN_HALF_EXTENT)
 floor_material.set_shader_parameter("exterior_tile",false)
 floor_material.set_shader_parameter("trail",PackedVector2Array(WoodlandExpansion.TRAIL))
 floor_material.set_shader_parameter("oak_position",WoodlandExpansion.OAK_POINT)
 floor_material.set_shader_parameter("pond_half_extent",POND)
 floor_material.set_shader_parameter("lake_center",WoodlandExpansion.LAKE_CENTER)
 floor_material.set_shader_parameter("lake_extent",WoodlandExpansion.LAKE_EXTENT)
 ground.material_override = floor_material

func _scenery_texture(path: String, normal_map := false) -> Texture2D:
 var texture := load(path) as Texture2D
 if DisplayServer.get_name() == "headless":
  return texture
 var image := texture.get_image()
 if image == null or image.is_empty() or image.has_mipmaps():
  return texture
 if image.is_compressed() and image.decompress() != OK:
  return texture
 # These maps are assigned by code, so the importer may have left out 3D mipmaps.
 return ImageTexture.create_from_image(image) if image.generate_mipmaps(normal_map) == OK else texture

func _procedural_ground_material() -> StandardMaterial3D:
 var mat := StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo = true
 mat.roughness = 1
 mat.cull_mode = BaseMaterial3D.CULL_DISABLED
 var dirt=FastNoiseLite.new();dirt.seed=19;dirt.frequency=.10;dirt.fractal_octaves=4
 var tones=Gradient.new();tones.set_color(0,Color(.50,.50,.50));tones.set_color(1,Color(1,1,1));mat.albedo_texture=noise_texture(dirt,256,256,tones)
 return mat

func _floor_regions() -> ImageTexture:
 var image := Image.create_empty(FLOOR_REGION_SIZE, FLOOR_REGION_SIZE, false, Image.FORMAT_RGBA8)
 var noise := FastNoiseLite.new()
 noise.seed = 614
 noise.frequency = .40
 noise.fractal_octaves = 3
 var step := 2.0 * TERRAIN_HALF_EXTENT / FLOOR_REGION_SIZE
 for row in FLOOR_REGION_SIZE:
  var z := (row + .5) * step - TERRAIN_HALF_EXTENT
  for column in FLOOR_REGION_SIZE:
   var x := (column + .5) * step - TERRAIN_HALF_EXTENT
   var broad := noise.get_noise_2d(x, z)
   var detail := noise.get_noise_2d(x * 2.65 + 16.0, z * 2.65 - 19.0)
   var shore: float = pond_radius(x, z) + .085 * broad + .11 * detail
   var submerged := 1.0 - smoothstep(-.045, .045, ground_height(x, z))
   var swale := WoodlandVegetation.swale_weight(Vector2(x,z))
   # The root stamps use this mask to keep moss off the soaked bank.
   var damp := maxf(swale*.78,maxf(submerged,1.0-smoothstep(1.02,1.23,shore)))
   var bank := 1.0 - smoothstep(1.06, 1.39, shore)
   var clearing := smoothstep(.04, .53, broad + .36 * detail) * .73
   var soil := maxf(swale*.73,maxf(bank,maxf(submerged,clearing)))
   image.set_pixel(column, row, Color(soil, 0.0, damp, .54 + .45 * broad))
 for tree in trees:
  _stamp_root_moss(image, Vector2(tree.center.x, tree.center.z), float(tree.radius), step, noise)
 return ImageTexture.create_from_image(image)

func _stamp_root_moss(image: Image, root: Vector2, trunk_radius: float, step: float, noise: FastNoiseLite) -> void:
 var span := .63 + 1.4 * trunk_radius
 var center := Vector2i((root + Vector2.ONE * TERRAIN_HALF_EXTENT) / step)
 var reach := ceili((span + .26) / step)
 for row in range(maxi(0, center.y - reach), mini(FLOOR_REGION_SIZE, center.y + reach + 1)):
  for column in range(maxi(0, center.x - reach), mini(FLOOR_REGION_SIZE, center.x + reach + 1)):
   var p := (Vector2(column, row) + Vector2(.5, .5)) * step - Vector2.ONE * TERRAIN_HALF_EXTENT
   var fringe := .27 * noise.get_noise_2d(p.x * 3.8, p.y * 3.8)
   var distance := p.distance_to(root) + fringe
   var mask := image.get_pixel(column, row)
   var moss := (1.0 - smoothstep(span * .28, span, distance)) * (1.0 - mask.b)
   mask.g = maxf(mask.g, moss)
   image.set_pixel(column, row, mask)

func _pond_surface_mesh() -> ArrayMesh:
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 surface.set_normal(Vector3.UP)
 surface.set_uv(Vector2.ZERO)
 surface.add_vertex(Vector3.UP*WATER_MESH_LIFT)
 const RINGS := 16
 const SECTORS := 128
 # Interior vertices let the ripple height change across the pond, close to the floating leaves.
 for ring in range(1,RINGS+1):
  for sector in SECTORS:
   var point := Vector2.from_angle(sector*TAU/SECTORS)*POND*(float(ring)/RINGS)
   surface.set_uv(point)
   surface.add_vertex(Vector3(point.x,WATER_MESH_LIFT,point.y))
 for sector in SECTORS:
  var next := (sector+1)%SECTORS
  for index: int in [0,1+next,1+sector]:
   surface.add_index(index)
  for ring in range(1,RINGS):
   var inner := 1+(ring-1)*SECTORS
   var outer := inner+SECTORS
   for index: int in [inner+sector,outer+next,outer+sector,inner+sector,inner+next,outer+next]:
    surface.add_index(index)
 return surface.commit()

func _pond(terrain_at: Callable):
 pond_water_enabled=true
 pond_material=ShaderMaterial.new()
 pond_material.shader=load("res://shaders/water.gdshader")
 pond_material.set_shader_parameter("bed_depth", _pond_depth_texture())
 pond_material.set_shader_parameter("pond_half_extent", POND)
 pond_material.set_shader_parameter("depth_range", POND_DEPTH_RANGE)
 pond_material.set_shader_parameter("wind_strength",.32)
 pond_material.set_shader_parameter("shallow_color",Color(.30,.27,.18))
 pond_material.set_shader_parameter("deep_color",Color(.13,.18,.16))
 var surface: MeshInstance3D = mesh_instance(_pond_surface_mesh(),pond_material,Vector3.ZERO)
 surface.name = "PondSurface"
 surface.layers |= POND_REFLECTION_WATER
 surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 _create_pond_spray()
 _create_pond_splash_audio()
 var leaves: Array[ArrayMesh] = [WaterLily.leaf(0),WaterLily.leaf(1),WaterLily.leaf(2)]
 var blossom := WaterLily.blossom()
 var pad_mat := WaterLily.leaf_material()
 var blossom_material := WaterLily.flower_material()
 var flight_area=WEST_SHELF_CENTER+Vector2(.65,0)
 var nearest_pad=INF
 var pads: Array[MeshInstance3D] = []
 var stalk_tips := PackedVector3Array()
 for i in range(17):
  var angle := rng.randf_range(0,TAU)
  var radius := rng.randf_range(.15,.80)
  var at := Vector3(cos(angle)*POND.x*radius,.015,sin(angle)*POND.y*radius)
  var size := rng.randf_range(.12,.26)
  var pad := mesh_instance(leaves[i%leaves.size()],pad_mat,at,Vector3(size,1,size*.92)) as MeshInstance3D
  pad.name = "WaterLilyPad%02d" % i
  pads.append(pad)
  pad.rotation.y = angle*1.83
  if i%5==0:
   var flower_at := at+Vector3(sin(angle)*size*.64,.026,-cos(angle)*size*.64)
   var flower := mesh_instance(blossom,blossom_material,flower_at) as MeshInstance3D
   flower.name = "WaterLilyFlower%02d" % i
   flower.rotation.y = angle
   stalk_tips.append(flower_at)
  else:
   var distance := flight_area.distance_squared_to(Vector2(at.x,at.z))
   if distance<nearest_pad:
    nearest_pad=distance
    lily_fly_pad=pad

 # Give the fly's leaf a full-width surface with an unscaled collision hull.
 var landing_pad := CylinderMesh.new()
 landing_pad.top_radius=WaterLily.LANDING_RADIUS
 landing_pad.bottom_radius=WaterLily.LANDING_RADIUS
 landing_pad.height=.018
 landing_pad.radial_segments=20
 lily_fly_pad.name="WestLilyPad"
 # Leave the shallow route straight off the west shelf open for wading.
 lily_fly_pad.position.y=.025
 lily_fly_pad.position.z=WEST_SHELF_CENTER.y-.55
 lily_fly_pad.mesh=landing_pad
 lily_fly_pad.scale=Vector3.ONE
 lily_fly_pad.rotation.y = 0
 lily_fly_pad.layers = 0
 _add_solid(lily_fly_pad)
 var leaf_radius := WaterLily.LANDING_LEAF_RADIUS
 var landing_leaf := mesh_instance(WaterLily.leaf(0,true),pad_mat,Vector3.ZERO,
  Vector3(leaf_radius,1,leaf_radius),lily_fly_pad) as MeshInstance3D
 landing_leaf.name = "Leaf"
 landing_leaf.rotation.y = -Vector2(lily_fly_pad.position.x,lily_fly_pad.position.z).angle()
 for leaf in pads:
  var playable := leaf==lily_fly_pad
  stalk_tips.append(leaf.position+Vector3.UP*(.009 if playable else .002))
  field_guide.add_plant(WaterLily.SPECIES,leaf.position,.05,leaf_radius if playable else leaf.scale.x)
 var stalks := mesh_instance(WaterLily.stalks(stalk_tips,terrain_at),blossom_material,Vector3.ZERO) as MeshInstance3D
 stalks.name = "WaterLilyStalks"
 stalks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _large_lake() -> MeshInstance3D:
 var bounds := WoodlandLandforms.WATER_BOUNDS
 var center := bounds.get_center()
 var extent := bounds.size*.5
 var plane := PlaneMesh.new()
 # Continue the northern and eastern water past the terrain tiles for the view offshore.
 # The bathymetry texture clamps to the last in-map depth along those edges.
 plane.size = bounds.size+Vector2.ONE*236.0
 plane.center_offset = Vector3(118.0,0,-118.0)
 plane.subdivide_width = 188
 plane.subdivide_depth = 240
 lake_material = ShaderMaterial.new()
 lake_material.shader = pond_material.shader
 lake_material.set_shader_parameter("pond_half_extent",extent)
 lake_material.set_shader_parameter("ripple_origin",center)
 lake_material.set_shader_parameter("wave_scale",WoodlandExpansion.LAKE_WAVE_SCALE)
 lake_material.set_shader_parameter("wind_strength",.82)
 var mouth_x := WoodlandCreek.MOUTH-1.75
 var mouth := Vector2(mouth_x,WoodlandCreek.center(mouth_x))
 var stream_heading := mouth.direction_to(Vector2(mouth_x+1.0,WoodlandCreek.center(mouth_x+1.0)))
 var inlet := mouth-center
 lake_material.set_shader_parameter("creek_inlet",Vector4(inlet.x,inlet.y,stream_heading.x,stream_heading.y))
 lake_material.set_shader_parameter("depth_range",WoodlandExpansion.LAKE_DEPTH)
 # This bathymetry is derived from the same fixed terrain on every Woodland visit.
 if _baked_lake_depth==null:
  _baked_lake_depth = _pond_depth_texture(center,extent,WoodlandExpansion.LAKE_DEPTH,Vector2i(704,864))
 lake_material.set_shader_parameter("bed_depth",_baked_lake_depth)
 lake_material.set_shader_parameter("shallow_color",Color(.24,.33,.26))
 lake_material.set_shader_parameter("deep_color",Color(.063,.14,.17))
 var bay := WoodlandLandforms.BAY_CENTER-center
 lake_material.set_shader_parameter("sheltered_water",Vector4(bay.x,bay.y,36.0,24.0))
 var lake: MeshInstance3D = mesh_instance(plane,lake_material,Vector3(center.x,WATER_MESH_LIFT,center.y))
 lake.name = "WoodlandLake"
 lake.layers |= POND_REFLECTION_WATER
 lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var woodland_lake := WoodlandExpansion.LAKE_CENTER
 var reflection := _water_reflection("LakeReflection", Vector3(woodland_lake.x,.26,woodland_lake.y),
  Vector3(WoodlandExpansion.LAKE_EXTENT.x*2.1,2.6,WoodlandExpansion.LAKE_EXTENT.y*2.1), WoodlandExpansion.LAKE_REFLECTION_SOURCES)
 reflection.max_distance = 89.0
 reflection.origin_offset = Vector3.UP*.19
 reflection.intensity = .88
 add_child(reflection)
 var bay_reflection := _water_reflection("BarrierBayReflection",Vector3(WoodlandLandforms.BAY_CENTER.x,.24,WoodlandLandforms.BAY_CENTER.y),
  Vector3(74.0,2.6,59.0),WoodlandExpansion.LAKE_REFLECTION_SOURCES)
 bay_reflection.max_distance = 77.0
 bay_reflection.intensity = .82
 add_child(bay_reflection)
 return lake

func _pond_depth_texture(center := Vector2.ZERO, extent := POND, depth_range := POND_DEPTH_RANGE,
                        resolution := POND_DEPTH_MAP_SIZE) -> ImageTexture:
 # Sample bathymetry in pond-local coordinates so it follows a moved pond.
 var image := Image.create_empty(resolution.x, resolution.y, false, Image.FORMAT_R8)
 for row in resolution.y:
  var z := center.y + ((float(row) + .5) / resolution.y * 2.0 - 1.0) * extent.y
  for column in resolution.x:
   var x := center.x + ((float(column) + .5) / resolution.x * 2.0 - 1.0) * extent.x
   if depth_range==WoodlandExpansion.LAKE_DEPTH:
    var point := Vector2(x,z)
    if not WoodlandLandforms.coast_water_possible(point) and WoodlandExpansion.lake_radius(point)>=1.13:
     continue
   var bed: float = ground_height(x,z)
   if depth_range==POND_DEPTH_RANGE or absf(bed-WATER)<1.4:
    # Near shore, follow the same terrain triangles used for collision.
    var contact: Transform3D = _woodland_surface.call(Vector2(x,z))
    bed = contact.origin.y
   var depth := clampf((WATER-bed)/depth_range,0.0,1.0)
   # Square-root encoding saves precision in the shallows within a single texture channel.
   image.set_pixel(column,row,Color(sqrt(depth),0,0))
 return ImageTexture.create_from_image(image)

func _pond_reflection() -> void:
 # Capture the static tree line once. Dynamic actors and the water are excluded.
 for layer: MultiMeshInstance3D in vegetation.get_children():
  layer.layers |= POND_REFLECTION_SOURCES
 pond_reflection = _water_reflection("PondReflection",Vector3(0,.20,0),Vector3(8.5,2.9,7.0),POND_REFLECTION_SOURCES)
 pond_reflection.max_distance = 22.0
 pond_reflection.origin_offset = Vector3.UP*.37
 pond_reflection.intensity = .79
 add_child(pond_reflection)

func _water_reflection(label: String, center: Vector3, size: Vector3, source_layers: int) -> ReflectionProbe:
 var reflection := ReflectionProbe.new()
 reflection.name = label
 reflection.position = center
 reflection.size = size
 reflection.box_projection = true
 reflection.update_mode = ReflectionProbe.UPDATE_ONCE
 reflection.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
 reflection.cull_mask = source_layers
 reflection.reflection_mask = POND_REFLECTION_WATER
 return reflection

func _create_pond_spray():
 var droplet=SphereMesh.new()
 droplet.radius=.5;droplet.height=1.25;droplet.radial_segments=6;droplet.rings=3
 pond_spray=MultiMesh.new()
 pond_spray.transform_format=MultiMesh.TRANSFORM_3D
 pond_spray.mesh=droplet
 pond_spray.instance_count=POND_DROPLET_LIMIT
 pond_spray.visible_instance_count=0
 # Cover the entire pond and all spray arcs without rebuilding bounds each frame.
 pond_spray.custom_aabb=AABB(Vector3(-POND.x-4.0,0,-POND.y-4.0),Vector3(2*POND.x+8.0,2.0,2*POND.y+8.0))
 var lake := WoodlandLandforms.WATER_BOUNDS
 pond_spray.custom_aabb = pond_spray.custom_aabb.merge(AABB(Vector3(lake.position.x,0,lake.position.y),Vector3(lake.size.x,2.0,lake.size.y)))
 var upland := WoodlandExpansion.Wilds.LAKE_RECT
 var height := WoodlandLandforms.MOUNTAIN_LAKE_LEVEL
 pond_spray.custom_aabb = pond_spray.custom_aabb.merge(
  AABB(Vector3(upland.position.x,height,upland.position.y),Vector3(upland.size.x,4.0,upland.size.y)))
 var spray=MultiMeshInstance3D.new()
 spray.name="PondSpray"
 spray.multimesh=pond_spray
 spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 spray.material_override=material("pond_spray",Color(.57,.86,.81),.23)
 add_child(spray)

func _create_pond_splash_audio():
 for _index in POND_SPLASH_VOICES:
  var voice=AudioStreamPlayer3D.new()
  voice.bus=POND_AMBIENCE_BUS
  voice.unit_size=3.5
  voice.max_distance=14.0
  add_child(voice)
  pond_splash_voices.append(voice)

func _play_pond_splash(at:Vector3,size_scale:float,power:float,trim_db:=0.0):
 var voice=pond_splash_voices[next_pond_splash_voice]
 next_pond_splash_voice=(next_pond_splash_voice+1)%POND_SPLASH_VOICES
 voice.stop()
 voice.position=at+Vector3.UP*.018
 voice.stream=POND_PLIP if power<.50 else POND_SPLASH
 voice.volume_db=lerpf(-10.0,-1.5,power)+trim_db
 voice.pitch_scale=clampf(lerpf(1.10,.95,power)/sqrt(size_scale),.65,1.38)
 voice.play()

func wading_footfalls(contacts:PackedVector3Array,size:float)->bool:
 if not pond_material:return false
 var scale_at_water=clampf(sqrt(size),.5,2.5)
 var first_wet_contact=Vector3.INF
 for floor_point in contacts:
  var surface=water_level_at(floor_point.x,floor_point.z)
  var depth=surface-floor_point.y
  if depth<=.009*size or depth>.20*size:continue
  var center=to_local(Vector3(floor_point.x,surface,floor_point.z))
  _add_pond_ripple(Vector2(center.x,center.z),.48*scale_at_water,.25,.022)
  if not first_wet_contact.is_finite():first_wet_contact=center
 if not first_wet_contact.is_finite():return false
 # Two feet can plant on the same beat. Give them separate rings and one tap.
 _play_pond_splash(first_wet_contact,scale_at_water,0.0,-7.0)
 return true

func turtle_surface_ripple(nose:Vector3,size:float)->void:
 if not pond_material:return
 var surface := water_level_at(nose.x,nose.z)
 if not is_finite(surface) or nose.y<surface:return
 var center := to_local(Vector3(nose.x,surface,nose.z))
 var scale_at_water := clampf(sqrt(size),.5,2.5)
 _add_pond_ripple(Vector2(center.x,center.z),.56*scale_at_water,.25,.018)
 _play_pond_splash(center,scale_at_water,0.0,-12.0)

func turtle_dive_ripple(contact:Vector3,size:float)->void:
 if not pond_material:return
 var center := to_local(contact)
 var scale_at_water := clampf(sqrt(size),.5,2.5)
 _add_pond_ripple(Vector2(center.x,center.z),.76*scale_at_water,.50,.036)
 _play_pond_splash(center,scale_at_water,.28,-5.)

func retriever_lap_ripple(tip:Vector3,size:float)->void:
 if not pond_material:return
 var surface := water_level_at(tip.x,tip.z)
 if not is_finite(surface) or tip.y<surface-.025*size or tip.y>surface+.004*size:return
 var center := to_local(Vector3(tip.x,surface,tip.z))
 var scale_at_water := clampf(sqrt(size),.5,2.5)
 _add_pond_ripple(Vector2(center.x,center.z),.43*scale_at_water,.21,.015)
 _play_pond_splash(center,scale_at_water,0.0,-10.0)

func _emit_pond_splash(at:Vector3,size_scale:float,power:float):
 _play_pond_splash(at,size_scale,power)
 var count=4+roundi(8.0*power)
 for _discard in maxi(0,pond_droplets.size()+count-POND_DROPLET_LIMIT):
  pond_droplets.pop_front()
 for i in count:
  var angle=i*2.4+at.x+at.z
  var variation=fposmod(i*.618,1.0)
  var outward=Vector3(cos(angle),0.0,sin(angle))
  var spread=lerpf(.30,1.00,power)*lerpf(.72,1.22,variation)
  var lift=lerpf(.52,1.67,power)*lerpf(.80,1.20,variation)
  var velocity=(outward*spread+Vector3.UP*lift)*size_scale
  var origin=at+outward*(.045*size_scale)+Vector3.UP*.018
  var diameter=lerpf(.011,.024,power)*size_scale*lerpf(.75,1.20,variation)
  pond_droplets.append({"position":origin,"velocity":velocity,"diameter":diameter,"surface":at.y})

func _update_pond_spray(delta:float):
 if pond_droplets.is_empty():return
 var remaining:Array[Dictionary]=[]
 var gravity=Vector3.DOWN*POND_DROPLET_GRAVITY
 for drop in pond_droplets:
  drop.position+=(drop.velocity+.5*gravity*delta)*delta
  drop.velocity+=gravity*delta
  var height:float=drop.position.y-drop.surface
  if height<=0.0:continue
  # Shrink the last part of each arc as the droplet rejoins the pond.
  var fade=smoothstep(0.0,.030,height) if drop.velocity.y<0.0 else 1.0
  var basis=Basis.from_scale(Vector3.ONE*(drop.diameter*fade))
  pond_spray.set_instance_transform(remaining.size(),Transform3D(basis,drop.position))
  remaining.append(drop)
 pond_droplets=remaining
 pond_spray.visible_instance_count=remaining.size()

func _wildlife_water_at(point: Vector2) -> float:
 return water_level_at(point.x+global_position.x,point.y+global_position.z)-global_position.y

func wildlife_ground_dry(point: Vector2) -> bool:
 return not is_finite(_wildlife_water_at(point))

func wildlife_observers() -> PackedVector3Array:
 return _wildlife_observers

func update_wildlife_players(players: Array[Dictionary]) -> void:
 if not is_instance_valid(wildlife) and not is_instance_valid(land_fauna) \
  and not is_instance_valid(lake_wildlife) and not is_instance_valid(visitors) and not is_instance_valid(edge_fauna):
  return
 var positions := PackedVector3Array()
 for player in players:
  var frog: Node3D = player.slot.pilot
  if is_instance_valid(frog) and frog.is_visible_in_tree():
   positions.append(frog.global_position)
 _wildlife_observers = positions
 if is_instance_valid(land_fauna):
  land_fauna.frog_positions = positions
 if is_instance_valid(wildlife):
  wildlife.frog_positions = positions
 if is_instance_valid(visitors):
  visitors.frog_positions = positions
 if small_fauna:
  small_fauna.frog_observers = positions
 if is_instance_valid(edge_fauna):
  edge_fauna.frog_positions = positions
 if is_instance_valid(lake_wildlife):
  lake_wildlife.track_frogs(positions)

func update_pond_ripples(players:Array[Dictionary],delta:float):
 if not pond_material:return
 # Sample both authoritative frogs and the poses rendered for LAN replicas.
 var next_tracks:Dictionary={}
 var sample_duration=maxf(delta,1.0/Engine.physics_ticks_per_second)
 for record in players:
  var frog=record.slot.pilot
  if frog.rides.active() or frog.mode=="CLIMB":continue
  var key:int=frog.get_instance_id()
  var at=to_local(frog.global_position)
  var size:float=frog.metrics.factor
  var swimming:bool=frog.mode=="SWIM" and frog.current_clip=="Swim" and frog.swim_kick_power>0.0
  var vertical_speed:float=frog.velocity.y
  var stride=0.0
  var previous:Dictionary=pond_tracks.get(key,{})
  if not previous.is_empty() and is_equal_approx(size,previous.size):
   var from:Vector3=previous.position
   # Skip resets and teleports before sampling contact or kick motion.
   if at.distance_to(from)<=.26*maxf(1.0,size):
    var surface := water_level_at(frog.global_position.x,frog.global_position.z)-global_position.y
    if is_finite(surface):
     # Sliding along a pad rim can lower the capsule even with zero vertical velocity.
     var downward_motion=(from.y-at.y)/sample_duration
     var impact_speed=maxf(downward_motion,-minf(vertical_speed,previous.vertical_speed))
     var wade_fallback:bool=frog.mode=="WADE" and not frog.foot_plant
     stride=_pond_ripple_step(at,from,size,wade_fallback,previous.stride,impact_speed,surface)
     if swimming and previous.swimming:_swim_wake_step(frog,(surface-at.y)/size,previous.swim_phase)
  next_tracks[key]={"position":at,"size":size,"stride":stride,"vertical_speed":vertical_speed,
   "swimming":swimming,"swim_phase":frog.swim_phase}
 pond_tracks=next_tracks

 _update_pond_spray(delta)
 if pond_ripples.is_empty():return
 var shader_ripples:Array[Vector4]=[]
 shader_ripples.resize(POND_RIPPLE_LIMIT)
 while not pond_ripples.is_empty() and pond_ripples.front().age+delta>=POND_RIPPLE_LIFE:
  pond_ripples.pop_front()
 for index in pond_ripples.size():
  var ripple=pond_ripples[index]
  var progress:float=ripple.age/POND_RIPPLE_LIFE
  var radius:float=ripple.radius+progress*.55*ripple.scale
  var strength:float=ripple.strength*(1.0-smoothstep(.08,1.0,progress))
  shader_ripples[index]=Vector4(ripple.center.x,ripple.center.y,radius,strength)
  ripple.age+=delta
 pond_material.set_shader_parameter("pond_ripple_count",pond_ripples.size())
 if not pond_ripples.is_empty():pond_material.set_shader_parameter("pond_ripples",shader_ripples)
 if lake_material:
  lake_material.set_shader_parameter("pond_ripple_count",pond_ripples.size())
  if not pond_ripples.is_empty():lake_material.set_shader_parameter("pond_ripples",shader_ripples)
 for material: ShaderMaterial in [wetland_material,fen_material,mountain_lake_material]:
  if material:
   material.set_shader_parameter("pond_ripple_count",pond_ripples.size())
   if not pond_ripples.is_empty():material.set_shader_parameter("pond_ripples",shader_ripples)

func water_strider_contact(points: PackedVector3Array, scale_factor: float) -> void:
 for point in points:
  var level := water_level_at(point.x,point.z)
  if not is_finite(level) or absf(level-point.y)>.013*scale_factor:continue
  var local := to_local(point)
  _add_pond_ripple(Vector2(local.x,local.z),.16*scale_factor,.18,.009*scale_factor)


func _swim_wake_step(frog,depth:float,previous_phase:float):
 if depth>=.18:return
 if frog.animal_avatar and frog.animal_avatar.animal is WoodlandVisitors.Strider:return
 var phase:float=frog.swim_phase
 var advance=phase-previous_phase
 if advance<=0.0 or advance>.40:return
 var strokes_per_cycle := 2 if frog.animal_avatar and frog.animal_avatar.alternating_paddles() else 1
 var stroke := floori((phase-POND_SWIM_KICK_PHASE)*strokes_per_cycle)
 if stroke==floori((previous_phase-POND_SWIM_KICK_PHASE)*strokes_per_cycle):return
 var fade=1.0-smoothstep(.09,.18,depth)
 var strength=lerpf(.24,.42,frog.swim_kick_power)*fade
 if frog.animal_avatar and frog.animal_avatar.profile.id==&"GoldenRetriever":
  strength*=lerpf(.40,1.,smoothstep(.22,.64,frog.swim_kick_power))
 var radius_scale=clampf(sqrt(frog.metrics.factor),.5,2.5)
 # Waterfowl and muskrats alternate feet. Frogs and turtles leave paired wakes at the rear.
 var points: PackedVector3Array=frog.swim_wake_feet()
 for index in points.size():
  if strokes_per_cycle==2 and index!=posmod(stroke,2):continue
  var point := points[index]
  if not is_finite(water_level_at(point.x,point.z)):continue
  var local=to_local(point)
  _add_pond_ripple(Vector2(local.x,local.z),radius_scale*.80,strength,POND_SWIM_WAKE_START_RADIUS)

func _pond_ripple_step(at:Vector3,from:Vector3,size:float,wade_fallback:bool,stride:float,
 impact_speed:float,surface:float)->float:
 var travel=at-from
 var center=Vector2(at.x,at.z)
 var radius_scale=clampf(sqrt(size),.5,2.5)
 if travel.y<0.0 and impact_speed>.30*sqrt(size):
  if from.y>surface and at.y<=surface:
   var entry=from.lerp(at,inverse_lerp(from.y,at.y,surface))
   var power=smoothstep(.65,3.0,impact_speed/sqrt(size))
   _add_pond_ripple(Vector2(entry.x,entry.z),radius_scale*lerpf(.68,1.20,power),lerpf(.40,.92,power))
   _emit_pond_splash(entry,radius_scale,power)
   return 0.0
  var pad=lily_fly_pad.position
  var leaf=lily_fly_pad.get_aabb().end
  var top=pad.y+leaf.y
  var contact=top+.007*sqrt(size)
  if from.y>contact and at.y<=contact and at.y>=top-.003 and center.distance_squared_to(Vector2(pad.x,pad.z))<leaf.x*leaf.x:
   _add_pond_ripple(center,radius_scale,.52,leaf.x)
   return 0.0

 if not wade_fallback or surface-at.y>.18*size:return 0.0
 stride+=Vector2(travel.x,travel.z).length()
 var spacing=.24*size
 if stride>=spacing:
  _add_pond_ripple(center,radius_scale,.28)
  stride=fposmod(stride,spacing)
 return stride

func _add_pond_ripple(center:Vector2,radius_scale:float,strength:float,radius:=.045):
 if pond_ripples.size()>=POND_RIPPLE_LIMIT:pond_ripples.pop_front()
 pond_ripples.append({"center":center,"radius":radius,"scale":radius_scale,"strength":strength,"age":0.0})

const TRUNK_SIDES=12
const TRUNK_TOP_RATIO=.70

static func trunk_local_point(tree:Dictionary,point:Vector3)->Vector3:
 return tree.basis.transposed()*(point-tree.center)

static func trunk_point(tree:Dictionary,local:Vector3)->Vector3:
 return tree.center+tree.basis*local

static func trunk_radius_at(tree:Dictionary,height:float)->float:
 var fraction=clampf(height/tree.bark_height,0.0,1.0)
 return float(tree.radius)*lerpf(1.0,TRUNK_TOP_RATIO,fraction)

static func bark_point(tree:Dictionary,point:Vector3,clearance:float)->Vector3:
 var local=trunk_local_point(tree,point)
 var y=clampf(local.y,0.0,tree.bark_height)
 var angle=atan2(local.x,local.z)
 var radius:=Forms.trunk_facet_radius(trunk_radius_at(tree,y),angle,PI/TRUNK_SIDES)+clearance
 return trunk_point(tree,Vector3(radius*sin(angle),y,radius*cos(angle)))

func _woodland(expansion: WoodlandExpansion) -> void:
 var distant_bark=material("bark",Color.WHITE)
 var noise=FastNoiseLite.new();noise.seed=72;noise.frequency=.055;noise.fractal_octaves=4
 var gradient=Gradient.new();gradient.set_color(0,Color(.10,.065,.03));gradient.set_color(1,Color(.35,.25,.13));distant_bark.albedo_texture=noise_texture(noise,128,256,gradient);distant_bark.uv1_scale=Vector3(2,5,1)
 foreground_bark = _wood_material(distant_bark)
 var bark := foreground_bark
 canopy_material = Plants.canopy_material(Plants.crown_texture())
 climbable_canopy_material = canopy_material.duplicate() as ShaderMaterial
 twig_material = StandardMaterial3D.new()
 twig_material.vertex_color_use_as_albedo = true
 twig_material.roughness = .87
 shoot_material = Plants.material()
 shoot_material.set_shader_parameter("attached_leaf",true)
 shoot_material.set_shader_parameter("sugar_maple_tissue",Trees.Shoots.sugar_maple_tissue())
 shoot_material.set_shader_parameter("wind_strength",.069)
 tree_fruit_material = StandardMaterial3D.new()
 tree_fruit_material.vertex_color_use_as_albedo = true
 tree_fruit_material.cull_mode = BaseMaterial3D.CULL_DISABLED
 tree_fruit_material.roughness = .77
 var bark_plates := {}
 var roots := {}
 var soil := func(x: float,z: float) -> float: return expansion.terrain_pose(Vector2(x,z)).origin.y
 var shared_bark := _shared_bark()
 var species_bark := {}
 var species_tubes := {}
 for species: StringName in Trees.SPECIES:
  species_bark[species] = _species_wood(species,false)
  species_tubes[species] = _species_wood(species,true)
  if species in [Trees.BIRCH,Trees.HICKORY,Trees.SYCAMORE]:
   var flakes := ShaderMaterial.new()
   flakes.shader = BARK_FLAKE_SHADER
   flakes.set_shader_parameter("bark_photo",Trees.bark_photo(species))
   if species==Trees.HICKORY:
    flakes.set_shader_parameter("photo_relief",.97)
   bark_plates[species] = flakes
 var positions=[Vector2(3.6,3.4),Vector2(-3.9,2.5),Vector2(4.2,-1.4),Vector2(-3.5,-3.5)]
 var choices := [Trees.OAK,Trees.PINE,Trees.BIRCH,Trees.MAPLE,Trees.HEMLOCK,Trees.CEDAR]
 for i in range(22):
  var a=i*TAU/22;var r=rng.randf_range(5.2,9.7);positions.append(Vector2(cos(a)*r,sin(a)*r))
 for i in range(positions.size()):
  var p=positions[i];var h=rng.randf_range(3.5,5.0);var radius=rng.randf_range(.18,.29);var base=Vector3(p.x,ground_height(p.x,p.y),p.y)
  var landmark := i in [0,1,UPPER_PERCH_TREE]
  var species: StringName = Trees.OAK if landmark else choices[i%choices.size()]
  var basis := Basis(Vector3.BACK,deg_to_rad(10.0)) if i==1 else Basis.IDENTITY
  if not landmark:
   radius *= .70+.70*absf(sin(i*1.754))
   h *= 1.16 if species==Trees.PINE or species==Trees.HEMLOCK else .93+.16*sin(i*2.7)
   basis = Basis.from_euler(Vector3(.085*sin(i*3.61),0,.068*cos(i*1.9)))
  # New bark and crowns fit the established climbable columns.
  species = CLEARING_HARDWOODS.get(i,species)
  var tree=Node3D.new();tree.name="ClimbableTree_%02d"%i
  tree.transform=Transform3D(basis,base)
  add_child(tree)
  var trunk=CylinderMesh.new()
  trunk.top_radius=radius*TRUNK_TOP_RATIO;trunk.bottom_radius=radius;trunk.height=h;trunk.radial_segments=TRUNK_SIDES
  var trunk_bark: Material = species_bark.get(species,bark)
  var trunk_instance=mesh_instance(trunk,trunk_bark,Vector3(0,h*.5,0),Vector3.ONE,tree)
  _set_wood_profile(trunk_instance, trunk, Vector2(.85, 0.0), false)
  trunk_instance.layers |= POND_REFLECTION_SOURCES
  var trunk_collider=_add_solid(trunk_instance)
  if not roots.has(species):
   roots[species] = Forms.start()
  var profile: Vector3 = Trees.ROOT_PROFILES[species]
  var layout := Forms.roots(roots[species],base,radius,Trees.ROOT_COUNTS[species],457+i,soil,
   Color(.68,.63,.46),profile)
  var frame: Transform3D = tree.transform
  var local_soil := func(x: float,z: float) -> float: return _tree_soil_height(frame,soil,x,z)
  trunk_instance.mesh = Forms.rooted_trunk(radius,h,TRUNK_TOP_RATIO,TRUNK_SIDES,layout,local_soil,profile.y)
  if bark_plates.has(species):
   _add_trunk_bark_detail(trunk_instance,trunk,species,bark_plates[species],14783+i*2099)
  # Keep the seeded scenery sequence used by the fly and shoreline placements.
  for j in range(4):
   rng.randf_range(-.3,.3)
  var crown := Trees.starter_crown(species,h,radius,737+i,TRUNK_TOP_RATIO)
  var forks: MeshInstance3D = mesh_instance(crown[0],species_tubes[species],Vector3.ZERO,Vector3.ONE,tree)
  forks.layers |= POND_REFLECTION_SOURCES
  var canopy: MeshInstance3D = mesh_instance(crown[1],climbable_canopy_material,Vector3.ZERO,Vector3.ONE,tree)
  canopy.extra_cull_margin = .20
  canopy.layers |= POND_REFLECTION_SOURCES
  var shoots := _close_tree_shoots(tree,crown[2])
  var record={"center":base,"basis":basis,"radius":radius,"height":h-.45,"bark_height":h,"canopy":[canopy,forks,shoots],"collider":trunk_collider,"species":species}
  record.canopy.append(Trees.Crown.add_instance(tree,crown[1],canopy.transform,canopy.layers))
  if i==1:record.perch=_west_bank_perch(tree,bark)
  if i==UPPER_PERCH_TREE:record.perch=_upper_west_bank_perch(tree,bark)
  if i in [0,2]:
   _pond_bird_perch(tree,shared_bark,i==0)
  trees.append(record)
  field_guide.add_plant(species,base,h,radius)
 var roots_layer := Node3D.new()
 roots_layer.name = "ClearingTreeRoots"
 add_child(roots_layer)
 for species: StringName in roots:
  var mesh := Forms.finish(roots[species],null,true)
  var root_batch: MeshInstance3D = mesh_instance(mesh,_species_wood(species,true,.54),Vector3.ZERO,Vector3.ONE,roots_layer)
  root_batch.name = species
  root_batch.layers |= POND_REFLECTION_SOURCES

func _add_trunk_bark_detail(trunk: MeshInstance3D, cylinder: CylinderMesh, species: StringName,
                            material: ShaderMaterial, seed: int) -> void:
 var profile := Vector4(cylinder.bottom_radius,cylinder.height,TRUNK_TOP_RATIO,PI/TRUNK_SIDES)
 var rng := RandomNumberGenerator.new()
 rng.seed = seed
 var surface: ArrayMesh
 match species:
  Trees.BIRCH: surface = BarkDetail.birch(profile,rng)
  Trees.SYCAMORE: surface = BarkDetail.sycamore(profile,rng)
  _: surface = BarkDetail.hickory(profile,rng)
 var detail: MeshInstance3D = mesh_instance(surface,material,Vector3.DOWN*cylinder.height*.5,Vector3.ONE,trunk)
 detail.name = "BarkDetail"
 detail.visibility_range_end = 16.0
 detail.visibility_range_end_margin = 2.0
 detail.layers = trunk.layers

func _close_tree_shoots(tree: Node3D, mesh: ArrayMesh) -> MeshInstance3D:
 mesh.surface_set_material(0,twig_material)
 mesh.surface_set_material(1,shoot_material)
 if mesh.get_surface_count()>2:
  mesh.surface_set_material(2,tree_fruit_material)
 var instance: MeshInstance3D = mesh_instance(mesh,null,Vector3.ZERO,Vector3.ONE,tree)
 instance.name = "DetailedTreeShoots"
 instance.visibility_range_end = 11.5
 instance.visibility_range_end_margin = 1.4
 instance.extra_cull_margin = .09
 instance.layers |= POND_REFLECTION_SOURCES
 return instance

func _tree_soil_height(frame: Transform3D, bed: Callable, x: float, z: float) -> float:
 var at := frame*Vector3(x,0,z)
 var axis := frame.basis.y
 var local_y := 0.0
 for pass_index in 3:
  var slanted := at+axis*local_y
  local_y = (float(bed.call(slanted.x,slanted.z))-at.y)/axis.y
 return local_y

func _pond_bird_perch(tree: Node3D, bark: Material, south_bank: bool) -> void:
 var height := 1.54 if south_bank else 1.70
 var shoulder := Vector3(-.12,height-.13,-.06)
 var elbow := Vector3(-.59,height,.025)
 var tip := Vector3(-1.14,height+.11,.17)
 _branch(tree,bark,shoulder,elbow,.073)
 var twig := _branch(tree,bark,elbow,tip,.038)
 twig.name = "ChickadeePerch"
 twig.layers |= POND_REFLECTION_SOURCES
 _branch(tree,bark,elbow.lerp(tip,.32),Vector3(-.99,height+.28,-.20),.022)
 const GRIP := .77
 var surface := elbow.lerp(tip,GRIP)+Vector3.UP*lerpf(.038,.038*.65,GRIP)
 var forward := Vector3.FORWARD if south_bank else Vector3.BACK
 bird_perches.append(tree.transform*Transform3D(Basis.looking_at(forward),surface))

func _west_bank_perch(tree:Node3D,bark:Material)->Dictionary:
 var shoulder=Vector3(-.52,2.44,0)
 _branch(tree,bark,Vector3(-.08,2.31,0),shoulder,.26)
 # The branch ends within jumping distance of the neighboring trunk.
 var tip=Vector3(-2.18,2.66,-.15)
 var perch=_build_branch_perch(tree,bark,"WestBankBranch",shoulder,tip)
 _branch(tree,bark,Vector3(-1.45,2.60,.035),Vector3(-1.97,2.85,.48),.055)
 return perch

func _upper_west_bank_perch(tree:Node3D,bark:Material)->Dictionary:
 var shoulder=Vector3(0,3.13,-.49)
 var tip=Vector3(-.12,3.28,-1.94)
 _branch(tree,bark,Vector3(0,2.95,-.05),shoulder,.23)
 var perch=_build_branch_perch(tree,bark,"UpperWestBankBranch",shoulder,tip)
 perch.fly_home=shoulder.lerp(tip,.81)+Vector3.UP*.44
 _branch(tree,bark,Vector3(-.07,3.22,-1.35),Vector3(-.45,3.42,-1.75),.045)
 return perch

func _build_branch_perch(tree:Node3D,bark:Material,branch_name:String,shoulder:Vector3,tip:Vector3,radius:=.205)->Dictionary:
 var perch=_branch(tree,bark,shoulder,tip,radius)
 perch.name=branch_name
 return {"collider":_add_solid(perch),"entry":shoulder.lerp(tip,.09),"probe_height":maxf(.35,radius+.10)}

func _add_great_oak(expansion: WoodlandExpansion) -> void:
 var point := WoodlandExpansion.OAK_POINT
 var base := Vector3(point.x,ground_height(point.x,point.y)-.08,point.y)
 var tree := Node3D.new()
 tree.name = "GreatOak"
 tree.position = base
 add_child(tree)
 const HEIGHT := 18.4
 const RADIUS := 1.64
 var trunk := CylinderMesh.new()
 trunk.height = HEIGHT
 trunk.bottom_radius = RADIUS
 trunk.top_radius = RADIUS * TRUNK_TOP_RATIO
 trunk.radial_segments = TRUNK_SIDES
 var bark := _species_wood(Trees.OAK,false)
 var stem: MeshInstance3D = mesh_instance(trunk,bark,Vector3(0,HEIGHT*.5,0),Vector3.ONE,tree)
 _set_wood_profile(stem,trunk,Vector2(1.1,0),false)
 var collider := _add_solid(stem)
 var limbs := bark
 var shoulder := Vector3(1.36,4.5,.10)
 var perch_tip := Vector3(5.6,5.3,.65)
 _branch(tree,limbs,Vector3(.3,4.20,0),shoulder,.59)
 var record := {"center":base,"basis":Basis.IDENTITY,"radius":RADIUS,"height":HEIGHT-.45,
  "bark_height":HEIGHT,"canopy":[],"collider":collider,"species":Trees.OAK,
  "perch":_build_branch_perch(tree,limbs,"GreatOakPerch",shoulder,perch_tip,.52)}
 var roots := Forms.start()
 var bed := func(x: float,z: float) -> float: return expansion.terrain_pose(Vector2(x,z)).origin.y
 var root_layout := Forms.roots(roots,base,RADIUS,8,55827,bed,Color(.69,.70,.51))
 var local_bed := func(x: float,z: float) -> float: return bed.call(base.x+x,base.z+z)-base.y
 stem.mesh = Forms.rooted_trunk(RADIUS,HEIGHT,TRUNK_TOP_RATIO,TRUNK_SIDES,root_layout,local_bed)
 var root_mesh: MeshInstance3D = mesh_instance(Forms.finish(roots,null,true),_species_wood(Trees.OAK,true,.72),-base,Vector3.ONE,tree)
 root_mesh.name = "SurfaceRoots"
 var main_fork := Forms.start()
 Forms.tube(main_fork,[Vector3(.12,5.6,0),Vector3(.64,8.7,-.07),Vector3(1.72,12.1,-.80),Vector3(3.1,15.1,-1.62),Vector3(3.55,17.0,-2.16)],
  [1.02,.91,.64,.39,.13],Color.WHITE,12,1.0,.047,true)
 var foliage_rng := RandomNumberGenerator.new()
 foliage_rng.seed = 10799
 var shoot_rng := RandomNumberGenerator.new()
 shoot_rng.seed = 429813
 var fruit_rng := RandomNumberGenerator.new()
 fruit_rng.seed = 93173
 var twig_mesh := Forms.start()
 var blade_mesh := Forms.start()
 var fruit_mesh := Forms.start()
 var oak_leaves: Color = Trees.LEAF_TONES[Trees.OAK]
 for side: float in [-1.0,1.0]:
  # Keep the middle of the landing branch open. These twigs grow off its sides.
  var joint := shoulder.lerp(perch_tip,.80+side*.078)+Vector3(0,.10,side*.17)
  var middle := joint+Vector3(.27,.18,side*.43)
  var tip := middle+Vector3(.34,.15,side*.49)
  Forms.tube(twig_mesh,[joint,middle,tip],[.061,.036,.009],Color("#706142"),7)
  var heading := Vector3(.12,.14,side*.81)
  var fruit_joint := Trees.Shoots.append(twig_mesh,blade_mesh,middle,heading,Trees.OAK,oak_leaves,shoot_rng)
  Trees.Fruit.append(fruit_mesh,Trees.OAK,fruit_joint,heading,fruit_rng)
  Trees.Shoots.append(twig_mesh,blade_mesh,tip,tip-middle,Trees.OAK,oak_leaves,shoot_rng)
 for index in 14:
  var a := (index+.61)*2.39996
  var outward := Vector3(cos(a),0,sin(a))
  var sideways := Vector3(-outward.z,0,outward.x)
  var h := 5.6+index*.69
  var spread := (1.0-smoothstep(5.0,17.0,h))*3.8+2.7
  var shoulder_point := Vector3.UP*h+outward*.62+Vector3(maxf(0.0, h-7.0)*.164,0,maxf(0.0, 7.0-h)*-.07)
  var bend := shoulder_point+outward*spread*.57+Vector3.UP*(.49+.12*(index%4))
  var tip := bend+outward*spread*.57+sideways*(.55*cos(index*1.4))+Vector3.UP*(1.38+.18*(index%3))
  var radius := maxf(.24,.54-index*.018)
  if index<6:
   var support := _branch(tree,limbs,shoulder_point,bend,radius)
   support.name = "CrownLimbSupport_%02d" % index
   _add_solid(support)
   support.hide()
  var elbow := bend.lerp(tip,.55)+sideways*sin(index*.71)*.22-Vector3.UP*.24
  var limb := [shoulder_point-outward*.37,shoulder_point,shoulder_point.lerp(bend,.51),
   bend,elbow,elbow.lerp(tip,.63),tip]
  Forms.tube(main_fork,limb,[radius*1.05,radius,radius*.82,radius*.65,radius*.46,radius*.26,.034],
   Color.WHITE,11,1.0,.045,true)
  for side: float in [-1.0,1.0]:
   var fork := bend.lerp(elbow,.64)
   var end: Vector3 = tip+sideways*side*(1.35+.55*sin(index))+Vector3.UP*(.69+.16*side)
   var joint := fork.lerp(end,.61)+sideways*side*.27-Vector3.UP*.19
   Forms.tube(main_fork,[fork,joint,joint.lerp(end,.67),end],[.182,.136,.073,.019],Color.WHITE,8,1.0,.055,true)
   var stem_tip := end+(end-joint).normalized()*.31+Vector3.UP*.24
   var lateral := joint.lerp(end,.66)+sideways*side*.45+Vector3.UP*.48
   Forms.tube(main_fork,[joint.lerp(end,.57),end,stem_tip],[.056,.031,.008],Color.WHITE,6,1.0,.06,true)
   Forms.tube(main_fork,[joint.lerp(end,.40),joint.lerp(lateral,.61),lateral],[.043,.022,.008],Color.WHITE,6,1.0,.06,true)
   var shape := Vector3(1.80+.28*sin(index*2.3),.96+.36*cos(index),1.5+.24*cos(index*1.9))
   var foliage := Forms.start()
   Trees.leaf_bough(foliage,Vector3.ZERO,shape,foliage_rng,true,Trees.OAK)
   var crown: MeshInstance3D = mesh_instance(Trees.Crown.finish_cards(foliage),climbable_canopy_material,
    end+Vector3.UP*.53,Vector3.ONE,tree)
   crown.extra_cull_margin = .20
   record.canopy.append(crown)
   var detail_pose := Transform3D(Basis.IDENTITY,end+Vector3.UP*.23)
   record.canopy.append(Trees.Crown.add_instance(tree,crown.mesh,detail_pose,crown.layers))
   if index<5:
    var contact := fork.lerp(end,.86)
    var heading: Vector3 = (end-fork).normalized()+sideways*side*.47
    var fruit_joint := Trees.Shoots.append(twig_mesh,blade_mesh,contact,heading,Trees.OAK,oak_leaves,shoot_rng)
    if index%2==0 and side==1:
     Trees.Fruit.append(fruit_mesh,Trees.OAK,fruit_joint,heading,fruit_rng)
    Trees.Shoots.append(twig_mesh,blade_mesh,lateral,lateral-joint,Trees.OAK,oak_leaves,shoot_rng)
 var outer_branches: MeshInstance3D = mesh_instance(Forms.finish(main_fork,null,true),
  _species_wood(Trees.OAK,true),Vector3.ZERO,Vector3.ONE,tree)
 outer_branches.name = "OuterBranches"
 var top := Forms.start()
 Trees.leaf_bough(top,Vector3.ZERO,Vector3(2.7,1.4,2.48),foliage_rng,true,Trees.OAK)
 var crown: MeshInstance3D = mesh_instance(Trees.Crown.finish_cards(top),climbable_canopy_material,
  Vector3(1.1,18.1,-.75),Vector3.ONE,tree)
 crown.extra_cull_margin = .20
 record.canopy.append(crown)
 record.canopy.append(Trees.Crown.add_instance(tree,crown.mesh,crown.transform,crown.layers))
 record.canopy.append(_close_tree_shoots(tree,Trees.Shoots.finish(twig_mesh,blade_mesh,fruit_mesh)))
 trees.append(record)
 field_guide.add_plant(Trees.OAK,base,HEIGHT,RADIUS)

func _shared_bark() -> Material:
 if not foreground_bark is ShaderMaterial:
  return materials["bark"]
 var surface := Trees.bark_material(Trees.OAK,foreground_bark.get_shader_parameter("bark_color"),
  foreground_bark.get_shader_parameter("bark_normal")) as StandardMaterial3D
 surface.uv1_scale = Vector3(1.18,1.18,1.18)
 surface.uv1_triplanar = true
 surface.uv1_world_triplanar = true
 return surface

func _wood_material(fallback: Material) -> Material:
 var moss_path: String = FLOOR_TEXTURES["moss_texture"]
 if not ResourceLoader.exists(BARK_TEXTURE) or not ResourceLoader.exists(BARK_NORMAL) or not ResourceLoader.exists(moss_path):
  return fallback
 var deadwood := Trees.bark_material(Trees.OAK,_scenery_texture(BARK_TEXTURE),_scenery_texture(BARK_NORMAL,true),
  _scenery_texture(moss_path))
 if deadwood is ShaderMaterial:
  deadwood.set_shader_parameter("hardwood_bark",0)
 return deadwood

func _species_wood(species: StringName, tubes: bool, moss := 0.0) -> Material:
 if not foreground_bark is ShaderMaterial:
  return Trees.bark_material(species,null,null)
 var wood := Trees.bark_material(species,foreground_bark.get_shader_parameter("bark_color"),
  foreground_bark.get_shader_parameter("bark_normal"),foreground_bark.get_shader_parameter("moss_color"),tubes)
 if wood is ShaderMaterial and wood.shader==Trees.BARK_SHADER:
  wood.set_shader_parameter("tube_moss",moss)
 if wood is ShaderMaterial and wood.shader==Trees.BIRCH_SHADER:
  wood.set_shader_parameter("root_bark",moss)
 return wood

func _set_wood_profile(part: MeshInstance3D, cylinder: CylinderMesh, moss: Vector2, cut_ends: bool) -> void:
 var coating := part.material_override as ShaderMaterial
 if coating==null:
  return
 if coating.shader==Trees.BARK_SHADER:
  part.set_instance_shader_parameter("wood_size", Vector3(cylinder.height, cylinder.bottom_radius, cylinder.top_radius))
  part.set_instance_shader_parameter("moss_profile", moss)
  part.set_instance_shader_parameter("cut_ends", cut_ends)
 elif coating.shader==Trees.BIRCH_SHADER:
  part.set_instance_shader_parameter("trunk_height",cylinder.height)

func _branch(parent,mat,a:Vector3,b:Vector3,radius:float,moss:=Vector2.ZERO,cut_ends:=false)->MeshInstance3D:
 var axis=b-a
 var mesh=CylinderMesh.new();mesh.top_radius=.65*radius;mesh.bottom_radius=radius;mesh.height=axis.length();mesh.radial_segments=7
 var branch=mesh_instance(mesh,mat,(a+b)*.5,Vector3.ONE,parent)
 branch.basis=Basis(Quaternion(Vector3.UP,axis.normalized()))
 _set_wood_profile(branch, mesh, moss, cut_ends)
 return branch

func _add_solid(instance:MeshInstance3D)->StaticBody3D:
 var body=StaticBody3D.new()
 body.collision_layer=1;body.collision_mask=0
 var collision=CollisionShape3D.new()
 collision.shape=instance.mesh.create_convex_shape()
 body.add_child(collision)
 instance.add_child(body)
 return body

func _shore_objects():
 var log=_branch(self,foreground_bark,
  Vector3(-1.5,ground_height(-1.5,3.25)+.126,3.25),Vector3(.2,ground_height(.2,3.55)+.082,3.55),.14,Vector2(0.0,.92),true)
 log.name="FallenLog"
 _add_solid(log)
 log.layers |= POND_REFLECTION_SOURCES
 # Shape the visible fracture around the existing landing surface.
 var cylinder := log.mesh as CylinderMesh
 log.mesh = Deadwood.mesh(cylinder.height,cylinder.bottom_radius,cylinder.top_radius,417,.46,cylinder.radial_segments)
 Deadwood.configure(log,cylinder.height,cylinder.bottom_radius,cylinder.top_radius,.46,.92)
 var profile := Vector4(cylinder.height,cylinder.bottom_radius,cylinder.top_radius,.46)
 fungi.mount(log,profile,417,WoodlandFungi.TURKEY_TAIL,.29,-.08,cylinder.radial_segments)
 fungi.mount(log,profile,417,WoodlandFungi.PUFFBALL,.65,-PI*.5,cylinder.radial_segments)

 var bed: float = ground_height(-2.85,.68)
 var mesh := Stone.rock_mesh(0,1.41,3,Vector3(.385,.316,.355))
 var stone: MeshInstance3D = mesh_instance(mesh,Stone.material(0,.67,global_position.y+bed,global_position.y+WATER),
  Vector3(-2.85,bed+.037,.68))
 stone.name="BankBoulder"
 _add_solid(stone)
 _bank_ledge()

func _bank_ledge():
 # Keep the walkable top and outer silhouette while cutting visible recesses between beds.
 var outline=PackedVector2Array([Vector2(-.62,-.39),Vector2(.40,-.48),Vector2(.66,-.26),
  Vector2(.64,.28),Vector2(.35,.43),Vector2(-.33,.51),Vector2(-.71,.31),Vector2(-.79,-.04)])
 var heights=[-.74,-.515,-.478,-.437,-.269,-.228,-.126,-.093,.028,.071,.17,.24]
 var widths=[1.09,1.058,1.015,1.055,1.026,.987,1.018,.981,1.007,.967,1.0,.87]
 var rings:Array[PackedVector3Array]=[]
 for tier in heights.size():
  var ring=PackedVector3Array()
  for side in outline.size():
   var point: Vector2 = outline[side]
   var edge_height: float = heights[tier]
   if tier>0 and tier<heights.size()-2:
    edge_height += .014*sin(side*1.87+tier*.37)
   ring.append(Vector3(point.x*widths[tier],edge_height,point.y*widths[tier]))
  rings.append(ring)
 var tool=SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 tool.set_smooth_group(-1)
 for side in outline.size():
  var next=(side+1)%outline.size()
  for tier in heights.size()-1:
   var low=rings[tier]
   var high=rings[tier+1]
   var low_color=Color(.18,.20,.15) if tier==0 else Color(.34,.35,.28)
   var high_color=Color(.34,.35,.28) if tier==0 else Color(.46,.47,.32)
   for vertex in [low[side],low[next],high[side],high[side],low[next],high[next]]:
    tool.set_color(high_color if vertex.y>heights[tier] else low_color)
    tool.set_uv(Vector2(vertex.x+vertex.z,vertex.y)*1.8)
    tool.add_vertex(vertex)
  var top=rings[-1]
  for vertex in [Vector3(0,heights[-1],0),top[side],top[next]]:
   tool.set_color(Color(.39,.43,.25) if vertex.x<0.0 else Color(.47,.49,.33))
   tool.set_uv(Vector2(vertex.x,vertex.z)*1.8)
   tool.add_vertex(vertex)
 tool.generate_normals()
 var rock := Stone.material(1,.56,-100.0,global_position.y+WATER)
 var ledge=mesh_instance(tool.commit(),rock,Vector3(-1.32,0,-2.42))
 ledge.name="BankLedge"
 _add_solid(ledge)

func _details(expansion: WoodlandExpansion):
 stone_mesh=Stone.rock_mesh(0,.38,2,Vector3(.46,.42,.48))
 var stones: Array[Transform3D] = []
 var hues := PackedColorArray()
 for i in range(130):
  var a=rng.randf_range(0,TAU);var r=rng.randf_range(.98,1.30);var x=cos(a)*POND.x*r;var z=sin(a)*POND.y*r;var s=rng.randf_range(.035,.13)
  var support := expansion.terrain_pose(Vector2(x,z))
  var stretch := Vector3(s,s*(.53+.18*sin(i*1.17)),s*(1.02+.34*sin(i*2.86)))
  var basis := (support.basis*Basis(Vector3.UP,i*2.40)).scaled_local(stretch)
  stones.append(Transform3D(basis,support.origin+support.basis.y*s*.11))
  hues.append([Color("#686762"),Color("#50565a"),Color("#827862")][i%3].lightened(.13*sin(i*2.17)))
 _small_stones("PondBankPebbles",stones,hues)
 var mm:=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=Plants.mesh_for(Plants.DRY_SEDGE,Plants.material())
 mm.instance_count=650
 for i in range(650):
  var a=rng.randf_range(0,TAU);var r=rng.randf_range(1.03,2.9);var x=cos(a)*POND.x*r;var z=sin(a)*POND.y*r;var scale_value=rng.randf_range(.45,1.3)
  var basis:=Basis(Vector3.UP,a+rng.randf()).scaled_local(Vector3.ONE*scale_value)
  mm.set_instance_transform(i,Transform3D(basis,Vector3(x,ground_height(x,z)-.014,z)))
 var sedges:=MultiMeshInstance3D.new()
 sedges.name="PennsylvaniaSedge"
 sedges.multimesh=mm
 sedges.extra_cull_margin=.16
 sedges.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(sedges)
 _shore_objects()

func _pond_gravel(expansion: WoodlandExpansion) -> void:
 var gravel_rng := RandomNumberGenerator.new()
 gravel_rng.seed = 7031
 var stones: Array[Transform3D] = []
 var hues := PackedColorArray()
 for i in 155:
  var angle := gravel_rng.randf_range(0.0, TAU)
  var radial := gravel_rng.randf_range(.69, .995)
  var x := cos(angle) * POND.x * radial
  var z := sin(angle) * POND.y * radial
  var support := expansion.terrain_pose(Vector2(x,z))
  var bed := support.origin.y
  var depth := WATER - bed
  if depth < .024 or depth > .33:
   continue
  var size := lerpf(.028, .17, pow(gravel_rng.randf(), 1.9))
  var axes := Vector3(size, size * .53, size * gravel_rng.randf_range(.75, 1.34))
  var basis := (support.basis*Basis(Vector3.UP,gravel_rng.randf_range(0,TAU))).scaled_local(axes)
  stones.append(Transform3D(basis,support.origin+support.basis.y*.105*size))
  hues.append(Color("#4d5654").lerp(Color("#83775e"),gravel_rng.randf()))
 _small_stones("PondGravel",stones,hues)

func _small_stones(label: String, stones: Array[Transform3D], hues: PackedColorArray) -> void:
 var gravel := MultiMesh.new()
 gravel.transform_format = MultiMesh.TRANSFORM_3D
 gravel.use_colors = true
 gravel.mesh = stone_mesh
 gravel.instance_count = stones.size()
 for i in stones.size():
  gravel.set_instance_transform(i, stones[i])
  gravel.set_instance_color(i, hues[i])
 var bed_stones := MultiMeshInstance3D.new()
 bed_stones.name = label
 bed_stones.multimesh = gravel
 var moss := .0 if label=="PondGravel" else .13
 bed_stones.material_override = Stone.material(0,moss,-100.0,global_position.y+WATER,true)
 bed_stones.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(bed_stones)

func _pond_margin(expansion: WoodlandExpansion) -> void:
 # Break up the bank into stands, leaving open gaps on the approach routes.
 var patches := [Vector2(2.62, -1.49), Vector2(1.07, -2.42), Vector2(-.64, -2.58),
                 Vector2(-2.51, -1.74), Vector2(-2.75, 1.54), Vector2(-1.21, 2.48)]
 var sedge_material := Plants.material()
 var plants := MultiMesh.new()
 plants.transform_format = MultiMesh.TRANSFORM_3D
 plants.mesh = Plants.mesh_for(Plants.SEDGE,sedge_material)
 var poses: Array[Transform3D] = []
 var margin_rng := RandomNumberGenerator.new()
 margin_rng.seed = 817
 for i in patches.size()*13:
  var p: Vector2 = patches[int(i / 13.0)] + Vector2(margin_rng.randfn(0, .21), margin_rng.randfn(0, .13)).limit_length(.52)
  var size := margin_rng.randf_range(.69, 1.22)
  var yaw := margin_rng.randf_range(0,TAU)
  var soil := expansion.terrain_pose(p)
  if soil.origin.y<-.16 or p.distance_squared_to(expansion.lily_landing_center)<expansion.LILY_LANDING_CLEARANCE*expansion.LILY_LANDING_CLEARANCE:
   continue
  var pose := Plants.planting_pose(soil,yaw,size,.009)
  poses.append(pose)
 field_guide.add_batch(Plants.SEDGE,poses,plants.mesh.get_aabb())
 plants.instance_count = poses.size()
 for index in poses.size():
  plants.set_instance_transform(index,poses[index])
 var bank := MultiMeshInstance3D.new()
 bank.name = "ShorelineSedge"
 bank.multimesh = plants
 bank.material_override = sedge_material
 bank.extra_cull_margin = .16
 bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(bank)
 var bask := PondWildlife.BASK_POINT
 var slab := Stone.rock_mesh(2,6.7,3,Vector3(.48,.116,.66))
 var surface := slab.surface_get_arrays(0)
 var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = surface[Mesh.ARRAY_NORMAL]
 var crown := -INF
 for index in vertices.size():
  var point := vertices[index]
  # Tilt just the pond-facing end. Let the submerged toe rise into a broad
  # dry crown while keeping the original rock's chipped outline.
  var t := clampf((point.z+.57)/.70,0.,1.)
  point.y -= .175*(1.-smoothstep(0.,1.,t))
  var grade := 1.5*t*(1.-t)
  var normal := normals[index]
  normals[index] = Vector3(normal.x,normal.y,normal.z-grade*normal.y).normalized()
  vertices[index] = point
  if Vector2(point.x,point.z).length_squared()<.00000001:crown = maxf(crown,point.y)
 surface[Mesh.ARRAY_VERTEX] = vertices
 surface[Mesh.ARRAY_NORMAL] = normals
 var bask_mesh := ArrayMesh.new()
 bask_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
 var bask_height := maxf(.035,ground_height(bask.x,bask.y))+.055
 var rock: MeshInstance3D = mesh_instance(bask_mesh,Stone.material(2,.46,-100.0,global_position.y+WATER),
  Vector3(bask.x,bask_height-crown,bask.y))
 rock.name = "BaskingStone"
 rock.rotation.y = atan2(bask.x,bask.y)
 rock.create_trimesh_collision()

func _flies():
 for i in range(16):
  var a=i*TAU/16;var r=1.02 if i%2 else .8
  var home=Vector3(cos(a)*POND.x*r,maxf(.20,ground_height(cos(a)*POND.x*r,sin(a)*POND.y*r)+.30),sin(a)*POND.y*r)
  if i>=12:home=trunk_point(trees[i-12],Vector3(.45,1.2+float(i%2)*.7,.35))
  if i==0:home=Vector3(2.35,.42,2.75)
  _add_fly(home)
 var tree=trees[UPPER_PERCH_TREE]
 var canopy_fly=_add_fly(trunk_point(tree,tree.perch.fly_home))
 canopy_fly.name="UpperPerchFly"
 if lily_fly_pad:
  var leaf_edge=lily_fly_pad.get_aabb().end
  var landing=lily_fly_pad.position+Vector3.UP*(leaf_edge.y+.009)
  var lakeward=Vector3(-landing.x,0,-landing.z).normalized()
  landing+=lakeward*(leaf_edge.x-.025)
  var lily_fly=_add_fly(landing+Vector3.UP*.20)
  lily_fly.name="LilyPadFly"
  flies.back().landing=landing
 for fly: Dictionary in flies:
  var actor: Node3D = fly.node
  var fallback := actor.get_children()
  var model := DownloadedModel.add(actor,"common-housefly",.050,Vector3.ZERO,
   Vector3(.5,.31,.51),DownloadedModel.AERIAL)
  if model == null:
   break
  model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  for child: Node3D in fallback:
   child.hide()
  fly.model = model
  if fly.has("landing"):
   var insect := FlyFlight.new()
   insect.bind(model,FlyFlight.FLY)
   fly.insect = insect

func _add_fly(home:Vector3)->Node3D:
 var fly=make_fly_visual()
 fly.position=home
 add_child(fly)
 var resident := {"node":fly,"name":FieldGuide.ANIMAL_NAMES["Fly"],"center":0.0,"species":"Fly"}
 field_guide.animals.append(resident)
 flies.append({"node":fly,"home":home,"phase":flies.size()*2.7,"respawn":0.0,"habitat":resident,
  "left_wing":fly.get_node("LeftWing"),"right_wing":fly.get_node("RightWing")})
 return fly

func make_fly_visual()->Node3D:
 if fly_mesh==null:
  fly_mesh=SphereMesh.new();fly_mesh.radial_segments=6;fly_mesh.rings=3
 var body=material("fly",Color(.065,.045,.025));var wings=material("wing",Color(.65,.73,.65))
 var fly=Node3D.new()
 mesh_instance(fly_mesh,body,Vector3.ZERO,Vector3(.018,.015,.025),fly)
 for side in [-1.0,1.0]:
  var hinge=Node3D.new()
  hinge.name="LeftWing" if side<0.0 else "RightWing"
  hinge.position=Vector3(.006*side,.009,0)
  fly.add_child(hinge)
  mesh_instance(fly_mesh,wings,Vector3(.012*side,0,0),Vector3(.024,.003,.018),hinge)
 return fly

func _process(delta):
 elapsed+=delta
 if forage:forage.advance(delta)
 draw_flies(elapsed)
 for fly in flies:
  if fly.respawn>0:fly.respawn-=delta

func draw_flies(time:float):
 for fly in flies:
  var node:Node3D=fly.node
  node.visible=fly.respawn<=0.0
  if node.visible:
   _animate_fly(fly,time)
   if fly.get("model")!=null and not fly.has("insect"):
    var wing: Node3D = fly.left_wing
    DownloadedModel.pose(fly.model,-wing.rotation.z,-wing.rotation.y)
  elif fly.has("insect"):
   fly.insect.grooming.sample(INF)

func _lily_landing_blend(time:float)->Vector2:
 var phase=fposmod(time,LILY_FLY_CYCLE)
 var takeoff=clampf((phase-LILY_FLY_REST)/LILY_FLY_TRANSITION,0.0,1.0)
 var descent=clampf((phase-(LILY_FLY_CYCLE-LILY_FLY_TRANSITION))/LILY_FLY_TRANSITION,0.0,1.0)
 var weight=1.0-smoothstep(0.0,1.0,takeoff)+smoothstep(0.0,1.0,descent)
 # Derivative of the same easing curve, used to face the landing or takeoff path.
 var slope=6.0*(descent*(1.0-descent)-takeoff*(1.0-takeoff))/LILY_FLY_TRANSITION
 return Vector2(weight,slope)

func _animate_fly(fly:Dictionary,time:float):
 # Derive the whole flight pose from the same clock on both peers.
 var t=time+float(fly.phase)
 var dart_angle=t*FLY_DART_RATE
 var orbit_time=t+FLY_DART_AMPLITUDE*sin(dart_angle)
 var angles=FLY_ORBIT_RATES*orbit_time
 var offset=FLY_ORBIT*Vector3(sin(angles.x),sin(angles.y),cos(angles.z))
 var tangent=FLY_ORBIT*FLY_ORBIT_RATES*Vector3(cos(angles.x),cos(angles.y),-sin(angles.z))
 var acceleration=-offset*FLY_ORBIT_RATES*FLY_ORBIT_RATES
 var planar_speed=Vector2(tangent.x,tangent.z).length()
 var side_acceleration=(tangent.z*acceleration.x-tangent.x*acceleration.z)/maxf(.04,planar_speed)
 var flight_position:Vector3=fly.home+offset
 var direction=tangent
 var settled=0.0
 if fly.has("landing"):
  var landing:Vector3=fly.landing
  var blend=_lily_landing_blend(t)
  settled=blend.x
  var orbit_speed=1.0+FLY_DART_AMPLITUDE*FLY_DART_RATE*cos(dart_angle)
  direction=tangent*orbit_speed*(1.0-settled)+(landing-flight_position)*blend.y
  flight_position=flight_position.lerp(landing,settled)
 var pitch=clampf(-atan2(direction.y,Vector2(direction.x,direction.z).length()),-.35,.35)
 var bank=clampf(-.36*side_acceleration,-.40,.40)
 var heading=lerp_angle(atan2(direction.x,direction.z),0.0,settled)
 var node:Node3D=fly.node
 node.position=flight_position
 if wildlife_habitats!=null:
  wildlife_habitats.update(fly.habitat)
 node.rotation=Vector3(pitch*(1.0-settled),heading,bank*(1.0-settled))
 var flap=.72*sin(t*TAU*FLY_WING_RATE)*(1.0-settled)
 var fold=.58*settled
 fly.left_wing.rotation=Vector3(0,-fold,-flap)
 fly.right_wing.rotation=Vector3(0,fold,flap)
 if fly.has("insect"):
  var insect: FlyFlight = fly.insect
  var phase := fposmod(t,LILY_FLY_CYCLE)
  insect.sample(0.,t*TAU*FLY_WING_RATE,1.-settled,settled,0.,0.,0.)
  insect.grooming.sample(phase-.065 if phase<LILY_FLY_REST else INF)

func tongue_path_clear(from:Vector3,to:Vector3,exclude:Array[RID])->bool:
 if from.is_equal_approx(to):return true
 var ray=PhysicsRayQueryParameters3D.create(from,to,1,exclude)
 ray.hit_from_inside=true
 return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func nearest_fly(p:Vector3,range_value:float,exclude:Array[RID]=[])->int:
 var best=-1;var dist=range_value
 for i in range(flies.size()):
  if flies[i].respawn>0:continue
  var endpoint:Vector3=flies[i].node.global_position
  var d=p.distance_to(endpoint)
  if d<dist and tongue_path_clear(p,endpoint,exclude):best=i;dist=d
 return best

func catch_fly(index):
 if index<0 or index>=flies.size() or flies[index].respawn>0:return false
 flies[index].respawn=5.0;flies[index].node.visible=false
 return true

func tree_index_for_collider(collider:Object)->int:
 if collider==null:return -1
 for i in trees.size():
  if trees[i].collider==collider:return i
 return -1

func tree_index_for_perch(collider:Object)->int:
 if collider==null:return -1
 for i in trees.size():
  var perch:Dictionary=trees[i].get("perch",{})
  if perch.get("collider")==collider:return i
 return -1

func nearest_tree(p:Vector3,max_distance=.55):
 var best=-1;var distance=max_distance
 for i in range(trees.size()):
  var tree=trees[i]
  var local=trunk_local_point(tree,p)
  var d=Vector2(local.x,local.z).length()-trunk_radius_at(tree,local.y)
  if d<distance and local.y<tree.height:best=i;distance=d
 return best

# Query collision along a vertical line only once the provider's detail is ready.
func ground_hit(from:Vector3,bottom:float,mask:int,exclude:Array[RID]=[],radius:=0.0)->Dictionary:
 if not is_inside_tree() or not surface_ready(from,radius):return {}
 var ray=PhysicsRayQueryParameters3D.create(from,Vector3(from.x,bottom,from.z),mask,exclude)
 return get_world_3d().direct_space_state.intersect_ray(ray)

func surface_ready(_point:Vector3,_radius:float)->bool:return true
func allow_motion(_body:CharacterBody3D,_radius:float,_delta:float)->bool:return true
func streaming_state()->Dictionary:return {"mode":"whole_scene"}
