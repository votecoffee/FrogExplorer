extends Node3D

const Trees = preload("res://scripts/woodland_trees.gd")
const Forms = preload("res://scripts/woodland_forms.gd")
const Plants = preload("res://scripts/woodland_plants.gd")
const Deadwood = preload("res://scripts/woodland_deadwood.gd")
const Fungi = preload("res://scripts/woodland_fungi.gd")
const FernMoss = preload("res://scripts/woodland_fern_moss.gd")
const GroundCover = preload("res://scripts/woodland_ground_cover.gd")
const Vines = preload("res://scripts/woodland_vines.gd")
const Bog = preload("res://scripts/woodland_bog.gd")

const AREA := Rect2(3.95,-55.0,30.85,36.1)
const GRADING_BOUNDS := Rect2(-.8,-60.0,40.6,44.0)
const MARSH := Vector2(25.0,-27.55)
const SWAMP := Vector2(13.65,-32.1)
const SWAMP_BACKWATER := Vector2(7.46,-34.64)
const CHANNEL := Vector2(19.46,-30.15)
const REED_BED := Vector2(24.93,-24.55)
const REED_LOOKOUT := Vector2(27.12,-22.90)
const REED_RADII := Vector2(2.21,.92)
const REED_ROTATION := .24
const MARSH_RADII := Vector2(6.65,5.0)
const SWAMP_RADII := Vector2(7.05,5.85)
const TRAIL := [Vector2(28.0,-12.93),Vector2(28.68,-16.75),Vector2(28.54,-20.24),REED_LOOKOUT]
const TRAIL_HEIGHTS := [1.51,1.43,.99,.27]
const TRAIL_REGION := Rect2(25.4,-24.6,5.6,13.8)
const WATER_DEPTH_RANGE := .80
const BOG_DEPTH_RESOLUTION := Vector2i(344,357)
const WAVE_SCALE := .72
const WATER_GRID := Vector2i(64,55)
const LEAF_TRAPS := [
 Vector4(15.74,-34.04,.51,-.37),Vector4(14.10,-33.12,.57,.16),
 Vector4(9.75,-33.90,.62,1.21),Vector4(10.03,-35.27,.53,.97),
 Vector4(11.45,-30.86,.49,-.13),Vector4(8.22,-34.72,.45,.69)
]
const REFLECTION_SOURCES := 1 << 12
const REFLECTION_WATER := 1 << 11

# Tree locations and the radius and rise of their root mounds.
const ROOT_MOUNDS := [
 Vector4(10.16,-30.04,1.05,.59), Vector4(12.42,-29.25,1.14,.64),
 Vector4(15.31,-29.63,.98,.58), Vector4(16.74,-32.46,1.14,.64),
 Vector4(14.66,-33.83,1.17,.66), Vector4(10.68,-34.82,1.12,.60),
 Vector4(13.17,-36.25,1.15,.62), Vector4(18.33,-33.62,1.03,.55),
 Vector4(9.10,-32.75,1.04,.55),Vector4(6.43,-40.1,1.30,.65),
 Vector4(8.8,-43.2,1.36,.61),Vector4(11.2,-40.1,1.16,.57),
 Vector4(6.0,-45.2,1.26,.59),Vector4(9.5,-46.2,1.11,.57)
]
const FERN_MOSS_BANKS := [
 Vector4(14.94,-34.32,.38,.23),Vector4(13.54,-36.65,.37,.23),
 Vector4(10.29,-35.00,.32,.25),Vector4(9.29,-33.15,.36,.29),
 Vector4(16.96,-32.91,.36,.25),Vector4(12.52,-29.77,.36,.22)
]
const FLOODED_WILLOWS := [Vector2(21.65,-28.82),Vector2(26.47,-30.65)]
const SNAG_SITES := [
 Vector2(13.38,-34.66),Vector2(12.02,-31.76),Vector2(15.96,-33.74)
]

var terrain_at: Callable
var batch_at: Callable
var trail_cover: Callable
var water_material: ShaderMaterial
var canopy_material: Material
var deadwood_bark: Material
var fungi: Fungi
var bark_color: Texture2D
var bark_normal: Texture2D
var bark_moss: Texture2D
var blackbird_perches: Array[Dictionary] = []

static func _outline(point: Vector2, center: Vector2, radii: Vector2, tilt: float, phase: float) -> float:
 var delta := (point-center).rotated(-tilt)/radii
 var angle := delta.angle()
 return delta.length()/(1.0+.085*sin(3.0*angle+phase)+.053*cos(5.0*angle-phase))

static func basins(point: Vector2) -> Vector3:
 var swamp := minf(_outline(point,SWAMP,SWAMP_RADII,-.29,2.27),
  _outline(point,SWAMP_BACKWATER,Vector2(1.82,1.30),.25,1.17))
 swamp = minf(swamp,_outline(point,Vector2(8.0,-41.3),Vector2(4.6,6.1),-.29,.84))
 var marsh := minf(_outline(point,MARSH,MARSH_RADII,.20,.60),
  _outline(point,Vector2(24.0,-32.9),Vector2(5.7,3.82),.12,1.49))
 return Vector3(marsh,
  swamp,
  _outline(point,CHANNEL,Vector2(4.35,1.98),.43,3.35))

static func _nearest(basin: Vector3) -> float:
 return minf(basin.x,minf(basin.y,basin.z))

static func contains_surface(point: Vector2) -> bool:
 return AREA.has_point(point) and (Bog.contains_surface(point) or _nearest(basins(point))<1.10)

static func habitat_contains(point: Vector2, id: StringName) -> bool:
 if not AREA.has_point(point):
  return false
 var peatland := Bog.basin_radius(point)<1.34
 if id==&"sphagnum_bog" or peatland:
  return id==&"sphagnum_bog" and peatland
 var shape := basins(point)
 if _nearest(shape)>=1.22:
  return false
 var marsh_side := shape.x<=shape.y
 return marsh_side if id==&"woodland_marsh" else not marsh_side

static func path_distance(point: Vector2) -> float:
 if not TRAIL_REGION.has_point(point):
  return INF
 var distance := INF
 for index in range(1,TRAIL.size()):
  var projected := Geometry2D.get_closest_point_to_segment(point,TRAIL[index-1],TRAIL[index])
  distance = minf(distance,point.distance_squared_to(projected))
 return sqrt(distance)

static func terrain_height(point: Vector2, height: float) -> float:
 return Bog.height_at(point,_approach_height(point,_basin_height(point,height)))

static func _approach_height(point: Vector2, height: float) -> float:
 if not TRAIL_REGION.has_point(point):
  return height
 var distance := INF
 var grade := height
 for index in range(1,TRAIL.size()):
  var a: Vector2 = TRAIL[index-1]
  var b: Vector2 = TRAIL[index]
  var tangent := b-a
  var along := clampf((point-a).dot(tangent)/tangent.length_squared(),0.0,1.0)
  var offset := point-a-tangent*along
  if offset.length_squared()<distance:
   distance = offset.length_squared()
   grade = lerpf(TRAIL_HEIGHTS[index-1],TRAIL_HEIGHTS[index],along)+offset.dot(tangent.normalized().orthogonal())*.073
 var entry := smoothstep(13.12,14.65,-point.y)
 var finish := 1.0-smoothstep(22.95,23.9,-point.y)
 return lerpf(height,grade,entry*finish*(1.0-smoothstep(.46,1.55,sqrt(distance))))

static func _basin_height(point: Vector2, height: float) -> float:
 if not GRADING_BOUNDS.has_point(point):
  return height
 var basin := basins(point)
 var near := _nearest(basin)
 if near>1.68:
  return height
 var marsh_bed := -.63+.92*smoothstep(.27,1.10,basin.x)
 var swamp_bed := -.36+.67*smoothstep(.27,1.10,basin.y)
 var connector := -.26+.58*smoothstep(.22,1.09,basin.z)
 var bed := minf(marsh_bed,minf(swamp_bed,connector))
 bed += .038*sin(point.x*1.97+point.y*1.36)+.024*cos(point.x*3.85-point.y*.93)
 if basin.y<1.24:
  for mound: Vector4 in ROOT_MOUNDS:
   var radius := point.distance_to(Vector2(mound.x,mound.y))/mound.z
   bed += mound.w*(1.0-smoothstep(.13,1.0,radius))
 # End the shallows inside the water bounds and grade the dry bank beyond them.
 var water_rim := minf(point.x-AREA.position.x,AREA.end.x-point.x)
 water_rim = minf(water_rim,minf(point.y-AREA.position.y,AREA.end.y-point.y))
 bed = lerpf(maxf(.085,bed),bed,smoothstep(0.0,.72,water_rim))
 var rim := minf(point.x-GRADING_BOUNDS.position.x,GRADING_BOUNDS.end.x-point.x)
 rim = minf(rim,minf(point.y-GRADING_BOUNDS.position.y,GRADING_BOUNDS.end.y-point.y))
 var apron := 1.0-smoothstep(1.09,1.68,near)
 return lerpf(height,bed,apron*smoothstep(0.0,2.1,rim))

static func sediment(point: Vector2, elevation: float) -> Vector2:
 if not AREA.has_point(point):
  return Vector2.ZERO
 var basin := basins(point)
 var wet := (1.0-smoothstep(.85,1.20,_nearest(basin)))*(1.0-smoothstep(.07,.40,elevation))
 var wooded := 1.0-smoothstep(.65,1.37,basin.y)
 return Vector2(wet,wooded*wet)

func _ready() -> void:
 _water()
 var meadow := Node3D.new()
 meadow.name = "OpenMarsh"
 add_child(meadow)
 var woods := Node3D.new()
 woods.name = "MapleSwamp"
 add_child(woods)
 _plant_wetlands(meadow,woods)
 var root_sites: Array[Vector2] = []
 for mound: Vector4 in ROOT_MOUNDS:
  root_sites.append(Vector2(mound.x,mound.y))
 _wetland_trees(woods,root_sites)
 _wetland_trees(meadow,FLOODED_WILLOWS,true)
 var moss_skin := StandardMaterial3D.new()
 moss_skin.vertex_color_use_as_albedo = true
 moss_skin.vertex_color_is_srgb = true
 moss_skin.cull_mode = BaseMaterial3D.CULL_DISABLED
 moss_skin.roughness = .92
 var moss_mats: Array[ArrayMesh] = []
 for variant in FernMoss.TONES.size():
  moss_mats.append(FernMoss.mat(variant,moss_skin))
 _fern_moss_banks(woods,moss_mats)
 _swamp_deadwood(woods,moss_mats)
 _swamp_snags(woods)
 _swamp_litter(woods)
 _swamp_wrack(woods)
 var open_bog := func(point: Vector2) -> bool:
  return not habitat_contains(point,&"maple_swamp") and not habitat_contains(point,&"woodland_marsh")
 var bladderwort := _floating_skin()
 bladderwort.set_shader_parameter("wind_strength",.018)
 bladderwort.set_shader_parameter("leaf_gloss",.28)
 Bog.plant(self,terrain_at,batch_at,REFLECTION_SOURCES,open_bog,deadwood_bark,trail_cover,bladderwort,canopy_material)

func _water() -> void:
 var extent := AREA.size*.5
 var center := AREA.get_center()
 var sheet := PlaneMesh.new()
 sheet.size = AREA.size
 sheet.subdivide_width = WATER_GRID.x
 sheet.subdivide_depth = WATER_GRID.y
 var surface := MeshInstance3D.new()
 surface.name = "WetlandSurface"
 surface.mesh = sheet
 surface.position = Vector3(center.x,.002,center.y)
 surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 water_material = ShaderMaterial.new()
 water_material.shader = preload("res://shaders/water.gdshader")
 water_material.set_shader_parameter("bed_depth",_depth_texture())
 water_material.set_shader_parameter("bog_bed_depth",_bog_depth_texture())
 water_material.set_shader_parameter("bog_bed_region",Vector4(Bog.REGION.position.x,Bog.REGION.position.y,
  Bog.REGION.size.x,Bog.REGION.size.y))
 water_material.set_shader_parameter("pond_half_extent",extent)
 water_material.set_shader_parameter("ripple_origin",center)
 water_material.set_shader_parameter("depth_range",WATER_DEPTH_RANGE)
 water_material.set_shader_parameter("wave_scale",WAVE_SCALE)
 water_material.set_shader_parameter("wind_strength",.37)
 water_material.set_shader_parameter("shallow_color",Color(.32,.36,.23))
 water_material.set_shader_parameter("deep_color",Color(.14,.21,.15))
 water_material.set_shader_parameter("absorption_strength",1.23)
 water_material.set_shader_parameter("wetland_optics",true)
 surface.material_override = water_material
 add_child(surface)
 var reflection := ReflectionProbe.new()
 reflection.name = "WetlandReflection"
 reflection.position = Vector3(center.x,.26,center.y)
 reflection.size = Vector3(AREA.size.x+2.0,3.6,AREA.size.y+2.0)
 reflection.box_projection = true
 reflection.update_mode = ReflectionProbe.UPDATE_ONCE
 reflection.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
 reflection.cull_mask = REFLECTION_SOURCES
 reflection.reflection_mask = REFLECTION_WATER
 reflection.max_distance = 40.0
 reflection.intensity = .70
 surface.layers |= REFLECTION_WATER
 add_child(reflection)

func _depth_texture() -> ImageTexture:
 const RESOLUTION := Vector2i(156,138)
 var texture := Image.create_empty(RESOLUTION.x,RESOLUTION.y,false,Image.FORMAT_RGBA8)
 for row in RESOLUTION.y:
  for column in RESOLUTION.x:
   var point := AREA.position+(Vector2(column,row)+Vector2.ONE*.5)/Vector2(RESOLUTION)*AREA.size
   var bog := Bog.contains_surface(point)
   var basin := basins(point)
   if not bog and _nearest(basin)>=1.10:
    continue
   var floor: Transform3D = terrain_at.call(point)
   var depth := sqrt(clampf(-floor.origin.y/WATER_DEPTH_RANGE,0.0,1.0))
   var peat := Bog.mat_cover(point)
   var shade := (1.0-smoothstep(.64,1.19,basin.y))*(1.0-peat)
   if depth>0.0:
    texture.set_pixel(column,row,Color(depth,peat,shade,0.0))
 return ImageTexture.create_from_image(texture)

func _bog_depth_texture() -> ImageTexture:
 var texture := Image.create_empty(BOG_DEPTH_RESOLUTION.x,BOG_DEPTH_RESOLUTION.y,false,Image.FORMAT_RGBA8)
 var step := Bog.REGION.size/Vector2(BOG_DEPTH_RESOLUTION)
 for row in BOG_DEPTH_RESOLUTION.y:
  for column in BOG_DEPTH_RESOLUTION.x:
   var point := Bog.REGION.position+(Vector2(column,row)+Vector2.ONE*.5)*step
   var mask := 1.0-smoothstep(1.12,1.21,Bog.basin_radius(point))
   if mask<=0.0:
    continue
   var bed: Transform3D = terrain_at.call(point)
   var depth := sqrt(clampf(-bed.origin.y/WATER_DEPTH_RANGE,0.0,1.0))
   var bank_slope := Vector2(bed.basis.y.x,bed.basis.y.z).length()/maxf(.20,bed.basis.y.y)
   # Store dry pixels inside the mask as zero depth to clear the old coarse shoreline.
   texture.set_pixel(column,row,Color(depth,Bog.mat_cover(point),minf(bank_slope,1.0),mask))
 return ImageTexture.create_from_image(texture)

func planting_layout() -> Dictionary:
 var rng := RandomNumberGenerator.new()
 rng.seed = 64197
 var marsh := {}
 var swamp := {}
 var marsh_occupied := PackedVector2Array()
 var swamp_occupied := PackedVector2Array()
 var reeds := _reed_layout(marsh_occupied)
 # Inner pool bulrush, cattail belts, and lower sedges and irises on the shoreline.
 for species: StringName in [Plants.BULRUSH,Plants.CATTAIL,Plants.WATER_PLANTAIN,Plants.SEDGE,Plants.IRIS,Plants.MARIGOLD]:
  var band := Vector2(-.49,-.14)
  var count := 350
  match species:
   Plants.CATTAIL:
    band = Vector2(-.32,-.034)
    count = 390
   Plants.WATER_PLANTAIN:
    band = Vector2(-.14,-.036)
    count = 195
   Plants.SEDGE:
    band = Vector2(-.076,.112)
    count = 220
   Plants.IRIS:
    band = Vector2(.020,.17)
    count = 168
   Plants.MARIGOLD:
    band = Vector2(.014,.19)
    count = 160
  var poses: Array[Transform3D] = []
  var phase := rng.randf_range(0.0,TAU)
  for sample in count:
   var angle := rng.randf_range(0.0,TAU)
   if sin(5.0*angle+phase)+.54*cos(9.0*angle-phase)<-.25:
    continue
   var drift := rng.randf_range(.52,1.11)
   var point := MARSH+(Vector2.from_angle(angle)*MARSH_RADII*drift).rotated(.20)
   if point.distance_squared_to(REED_BED)<1.15*1.15:
    continue
   var foot: Transform3D = terrain_at.call(point)
   if foot.origin.y<band.x or foot.origin.y>band.y or foot.basis.y.y<.81:
    continue
   if path_distance(point)<.78 or not _room(point,marsh_occupied,.31 if species==Plants.CATTAIL else .25):
    continue
   var scale := rng.randf_range(.71,1.16)
   poses.append(Plants.planting_pose(foot,rng.randf_range(0.0,TAU),scale,.011))
  marsh[species] = poses
 marsh[Plants.CHOKEBERRY] = _chokeberry_layout()

 for species: StringName in [Plants.JACK_IN_PULPIT,Plants.CABBAGE,Plants.SENSITIVE_FERN,Plants.SEDGE,Plants.DOGWOOD,Plants.MARIGOLD]:
  var poses: Array[Transform3D] = []
  var band := Vector2(-.068,.23) if species==Plants.SEDGE else Vector2(.021,.39)
  if species in Plants.UNDERSTORY_HABITAT:
   var habitat: Vector3 = Plants.UNDERSTORY_HABITAT[species]
   band.x = maxf(band.x,habitat.y)
   band.y = minf(band.y,habitat.z)
  for sample in 92:
   var angle := rng.randf_range(0.0,TAU)
   var patch := rng.randf_range(.30,1.13)
   var point := SWAMP+(Vector2.from_angle(angle)*SWAMP_RADII*patch).rotated(-.29)
   if species==Plants.JACK_IN_PULPIT:
    var mound: Vector4 = ROOT_MOUNDS[sample%ROOT_MOUNDS.size()]
    point = Vector2(mound.x,mound.y)+Vector2.from_angle(angle)*mound.z*rng.randf_range(.43,.81)
   var at: Transform3D = terrain_at.call(point)
   if at.origin.y<band.x or at.origin.y>band.y or at.basis.y.y<.75:
    continue
   if ROOT_MOUNDS.any(func(mound: Vector4) -> bool: return point.distance_squared_to(Vector2(mound.x,mound.y))<.47*.47):
    continue
   if _room(point,swamp_occupied,.36 if species==Plants.DOGWOOD else .26):
    poses.append(Plants.planting_pose(at,rng.randf_range(0.0,TAU),rng.randf_range(.65,1.07),.010))
  swamp[species] = poses
 return {&"OpenMarsh":marsh,&"MapleSwamp":swamp,&"DenseReedBed":reeds}

func _chokeberry_layout() -> Array[Transform3D]:
 var rng := RandomNumberGenerator.new()
 rng.seed = 88319
 var occupied := PackedVector2Array()
 var poses: Array[Transform3D] = []
 # Shrubs spread in small stands on the moist bank above the emergent belt.
 for phase: float in [.22,.88,1.62,2.42,3.40,4.19,5.10,5.73]:
  var placed := 0
  for attempt in 42:
   var angle := phase+rng.randf_range(-.21,.21)
   var drift := rng.randf_range(.83,1.22)
   var point := MARSH+(Vector2.from_angle(angle)*MARSH_RADII*drift).rotated(.20)
   if path_distance(point)<1.48 or point.distance_squared_to(REED_BED)<3.61:
    continue
   if FLOODED_WILLOWS.any(func(willow: Vector2) -> bool: return willow.distance_squared_to(point)<1.05):
    continue
   var foot: Transform3D = terrain_at.call(point)
   if foot.origin.y<.063 or foot.origin.y>.44 or foot.basis.y.y<.78:
    continue
   if not _room(point,occupied,.92):
    continue
   var scale := rng.randf_range(.75,1.16)
   poses.append(Plants.planting_pose(foot,rng.randf_range(0.0,TAU),scale,.013))
   placed += 1
   if placed==3:
    break
 return poses

static func reed_bed_contains(point: Vector2) -> bool:
 return ((point-REED_BED).rotated(-REED_ROTATION)/REED_RADII).length_squared()<=1.0

func _reed_layout(occupied: PackedVector2Array) -> Dictionary:
 var rng := RandomNumberGenerator.new()
 rng.seed = 66271
 var reeds := {Plants.CATTAIL:[],Plants.BULRUSH:[]}
 for index in 340:
  var angle := rng.randf_range(0.0,TAU)
  var reach := sqrt(rng.randf_range(.0,1.0))
  var offset := (Vector2.from_angle(angle)*REED_RADII*reach).rotated(REED_ROTATION)
  var point := REED_BED+offset
  var foot: Transform3D = terrain_at.call(point)
  if foot.origin.y>-.034 or foot.origin.y<-.49 or foot.basis.y.y<.79:
   continue
  var spacing := lerpf(.16,.24,reach)
  if not _room(point,occupied,spacing):
   continue
  var species := Plants.CATTAIL if foot.origin.y>-.28 and rng.randf()<.77 else Plants.BULRUSH
  var scale := rng.randf_range(.76,1.19)*lerpf(1.04,.84,reach)
  reeds[species].append(Plants.planting_pose(foot,rng.randf_range(0.0,TAU),scale,.010))
 return reeds

static func _room(point: Vector2, occupied: PackedVector2Array, spacing: float) -> bool:
 for other in occupied:
  if point.distance_squared_to(other)<spacing*spacing:
   return false
 occupied.append(point)
 return true

func _plant_wetlands(meadow: Node3D, woods: Node3D) -> void:
 var beds := planting_layout()
 var reeds := Node3D.new()
 reeds.name = "DenseReedBed"
 meadow.add_child(reeds)
 var leaves := Plants.material()
 leaves.set_shader_parameter("wind_strength",.085)
 var shrub_leaves := Plants.material()
 shrub_leaves.set_shader_parameter("wind_strength",.064)
 shrub_leaves.set_shader_parameter("leaf_gloss",.64)
 for habitat in [meadow,woods,reeds]:
  var group: Dictionary = beds[habitat.name]
  for species: StringName in group:
   var material := shrub_leaves if species==Plants.CHOKEBERRY else leaves
   for batch in Plants.planting_batches(species,group[species],material):
    if habitat==reeds and species==Plants.CATTAIL:
     _cattail_perches(reeds,batch)
    _reed_batch(habitat,batch.label,batch.mesh,batch.poses,species)

func _reed_batch(parent: Node3D, label: StringName, mesh: Mesh, poses: Array,
 species: StringName) -> MultiMeshInstance3D:
 if poses.is_empty():
  return null
 var cluster: MultiMeshInstance3D = batch_at.call(parent,label,mesh,poses,species)
 cluster.layers |= REFLECTION_SOURCES
 cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 return cluster

func _cattail_perches(reeds: Node3D, batch: Dictionary) -> void:
 var still := Plants.material()
 still.set_shader_parameter("wind_strength",0.0)
 var stems: ArrayMesh = batch.mesh.duplicate()
 stems.surface_set_material(0,still)
 var grips: PackedVector3Array = stems.get_meta("stalk_grips",PackedVector3Array())
 var selected := []
 # The male is exposed beside the lookout. The female uses a lower grip toward cover.
 for sex in 2:
  var male := sex==0
  var target := REED_BED+ (Vector2(1.25,.48) if male else Vector2(-.66,-.32))
  var best := INF
  var index := -1
  var contact := Vector3.ZERO
  for slot in batch.poses.size():
   if slot in selected:
    continue
   var pose: Transform3D = batch.poses[slot]
   for grip_index in range(sex,grips.size(),2):
    var grip := pose*grips[grip_index]
    var point := Vector2(grip.x,grip.z)
    if not habitat_contains(point,&"woodland_marsh") or not contains_surface(point):
     continue
    var score := point.distance_squared_to(target)+absf(grip.y-(1.05 if male else .66))*.82
    if score<best:
     best = score
     index = slot
     contact = grip
  if index<0:
   continue
  selected.append(index)
  var root: Transform3D = batch.poses[index]
  var label := StringName("%s_Perch%d"%[batch.label,sex+1])
  var plant := _reed_batch(reeds,label,stems,[root],Plants.CATTAIL)
  blackbird_perches.append({"plant":plant,"root":root.origin,"grip":contact,"male":male})
 selected.sort()
 selected.reverse()
 for index: int in selected:
  batch.poses.remove_at(index)

func _wetland_trees(habitat: Node3D, sites: Array, flooded := false) -> void:
 var trees := Node3D.new()
 trees.name = "FloodplainTrees"
 habitat.add_child(trees)
 var groups := {}
 var root_meshes := {}
 var rng := RandomNumberGenerator.new()
 rng.seed = 409318
 for index in sites.size():
  var species := Trees.WILLOW if flooded or index in [0,3,7] else Trees.MAPLE
  var contact: Transform3D = terrain_at.call(sites[index])
  var turn := Basis(Vector3.UP,rng.randf_range(0.0,TAU))
  var height := rng.randf_range(.53,.86)
  var spread := rng.randf_range(.70,.95)
  if flooded:
   height *= .84
   spread *= .85
  var at := contact.origin-Vector3.UP*.058
  var pose := Transform3D(turn.scaled_local(Vector3(spread,height,spread)),at)
  if not groups.has(species):
   groups[species] = []
   root_meshes[species] = Forms.start()
  groups[species].append(pose)
  var soil := func(x: float,z: float) -> float: return terrain_at.call(Vector2(x,z)).origin.y
  var radius: float = Trees.TRUNK_RADII[species]*spread
  Forms.roots(root_meshes[species],at,radius,Trees.ROOT_COUNTS[species],1307+index*61,soil,
   Color(.61,.55,.40),Trees.ROOT_PROFILES[species])
  var trunk := StaticBody3D.new()
  trunk.name = "SwampTrunk_%02d"%index
  trunk.position = at
  var cylinder := CylinderShape3D.new()
  cylinder.radius = radius*.87
  cylinder.height = 3.7*height
  var shape := CollisionShape3D.new()
  shape.shape = cylinder
  shape.position.y = cylinder.height*.5
  trunk.add_child(shape)
  trees.add_child(trunk)
 for species: StringName in groups:
  var bark := Trees.bark_material(species,bark_color,bark_normal,bark_moss,true)
  var tree := Trees.prototype(species,bark,canopy_material,true)
  var poses: Array = groups[species]
  if species==Trees.WILLOW:
   # One female tree in each wetland grove carries the ripening capsules.
   var female := Trees.fruiting_willow(bark,canopy_material)
   var seed_tree: MultiMeshInstance3D = batch_at.call(trees,&"BlackWillowFruiting",female,[poses.pop_front()],species)
   seed_tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
   seed_tree.layers |= REFLECTION_SOURCES
   for crown: MeshInstance3D in seed_tree.get_children():
    crown.layers = seed_tree.layers
  var stand: MultiMeshInstance3D = batch_at.call(trees,species,tree,poses,species)
  if stand:
   stand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
   stand.layers |= REFLECTION_SOURCES
   for crown: MeshInstance3D in stand.get_children():
    crown.layers = stand.layers
  var roots := MeshInstance3D.new()
  roots.name = StringName("%sRoots"%species)
  roots.mesh = Forms.finish(root_meshes[species],null,true)
  roots.material_override = bark
  roots.layers |= REFLECTION_SOURCES
  trees.add_child(roots)

func _fern_moss_banks(woods: Node3D, mats: Array[ArrayMesh]) -> void:
 var rng := RandomNumberGenerator.new()
 rng.seed = 57106
 var batches := [[],[],[]]
 for site: Vector4 in FERN_MOSS_BANKS:
  var center := Vector2(site.x,site.y)
  var occupied := PackedVector2Array()
  var orientation := rng.randf_range(-.32,.32)
  for attempt in 86:
   var ray := Vector2.from_angle(rng.randf_range(0,TAU))*sqrt(rng.randf())
   var point := center+(ray*Vector2(site.z,site.w)).rotated(orientation)
   if not habitat_contains(point,&"maple_swamp") or float(trail_cover.call(point))>.13:
    continue
   var bed: Transform3D = terrain_at.call(point)
   if bed.origin.y<.061 or bed.origin.y>.43 or bed.basis.y.y<.69:
    continue
   if not _room(point,occupied,.056):
    continue
   var variant := rng.randi_range(0,mats.size()-1)
   var scale := rng.randf_range(.67,1.14)
   var pose := Plants.planting_pose(bed,rng.randf_range(0,TAU),scale,.0027)
   batches[variant].append(pose)
   if occupied.size()==23:
    break
 _batch_moss(woods,"FernMossRootMounds",batches,mats)

func _fern_moss_on_log(log: MeshInstance3D, profile: Vector4, seed: int,
 batches: Array, fungus_site: Vector2) -> void:
 var rng := RandomNumberGenerator.new()
 rng.seed = seed+8413
 var up := log.basis.inverse()*Vector3.UP
 var bearing := atan2(up.x,up.z)
 var planted := PackedVector2Array()
 for attempt in 125:
  var t := rng.randf_range(.085,.59)
  var angle := bearing+rng.randf_range(-.82,.75)
  # Leave the mushroom shelves and the ruptured ends exposed.
  if absf(t-fungus_site.x)<.11 and absf(angle-fungus_site.y)<.48:
   continue
  var surface := log.transform*Deadwood.bark_contact(profile,seed,t,angle)
  if surface.origin.y<.055 or surface.basis.y.y<.45:
   continue
  var point := Vector2(surface.origin.x,surface.origin.z)
  var bed: Transform3D = terrain_at.call(point)
  if surface.origin.y-bed.origin.y<.035:
   continue
  if not _room(Vector2(t*profile.x,angle*profile.y),planted,.064):
   continue
  var variant := rng.randi_range(0,batches.size()-1)
  var scale := rng.randf_range(.66,.96)
  var turn := Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*scale)
  batches[variant].append(surface*Transform3D(turn,Vector3.DOWN*.0023))
  if planted.size()==15:
   break

func _batch_moss(woods: Node3D, label: String, groups: Array, mats: Array[ArrayMesh]) -> void:
 var habitat := Node3D.new()
 habitat.name = label
 woods.add_child(habitat)
 for variant in mats.size():
  if groups[variant].is_empty():
   continue
  var batch: MultiMeshInstance3D = batch_at.call(habitat,StringName("%s_%02d"%[FernMoss.SPECIES,variant]),
   mats[variant],groups[variant],FernMoss.SPECIES)
  batch.visibility_range_end = 11.5
  batch.visibility_range_end_margin = 1.2

func _swamp_deadwood(woods: Node3D, moss_mats: Array[ArrayMesh]) -> void:
 var ends := [
  [Vector2(15.28,-33.56),Vector2(12.85,-33.26)],
  [Vector2(9.54,-33.68),Vector2(10.55,-35.46)]
 ]
 var vine_leaves := Plants.material()
 vine_leaves.set_shader_parameter("wind_strength",.032)
 var vine_root := [Vector2(14.54,-33.82),Vector2(10.37,-34.36)]
 var young_root := [Vector2(14.88,-33.94),Vector2(10.51,-34.54)]
 var moss_batches := [[],[],[]]
 for index in ends.size():
  var feet: Transform3D = terrain_at.call(ends[index][0])
  var tip: Transform3D = terrain_at.call(ends[index][1])
  var base := feet.origin+Vector3.UP*.119
  var end := tip.origin+Vector3.UP*.076
  var axis := end-base
  var length := axis.length()
  var profile := Vector4(length,.181,.102,.68)
  var seed := 1701+index*211
  var log := Deadwood.add_piece(woods,"SwampDeadfall_%02d"%index,base,end,profile,seed,.64,
   deadwood_bark,REFLECTION_SOURCES)
  log.create_convex_collision()
  var mushroom_site := Vector2(.44,2.10) if index==0 else Vector2(.36,-.14)
  _fern_moss_on_log(log,profile,seed,moss_batches,mushroom_site)
  if fungi:
   var species := Fungi.TURKEY_TAIL if index==0 else Fungi.OYSTER
   fungi.mount(log,profile,seed,species,mushroom_site.x,mushroom_site.y,0,global_position.y)
  if index==0:
   var root_plate := MeshInstance3D.new()
   root_plate.name = "UprootedMapleRootPlate"
   root_plate.mesh = Deadwood.root_plate(profile,seed,log.basis.inverse()*Vector3.UP)
   var skin := ShaderMaterial.new()
   skin.shader = Deadwood.WET_ORGANIC_SHADER
   root_plate.material_override = skin
   root_plate.layers |= REFLECTION_SOURCES
   log.add_child(root_plate)
   root_plate.create_trimesh_collision()
  _allegheny_vine(woods,log.transform,profile,seed,index,vine_root[index],vine_leaves)
  var soil: Transform3D = terrain_at.call(young_root[index])
  if soil.origin.y>.043:
   var seedling := Plants.planting_pose(soil,.81+index*2.4,.88,.009)
   _vine_batch(woods,"AlleghenyRosette_%02d"%index,Vines.rosette(vine_leaves,seed),seedling)
 _batch_moss(woods,"FernMossOnDeadwood",moss_batches,moss_mats)

func _swamp_snags(woods: Node3D) -> void:
 var group := Node3D.new()
 group.name = "StandingDeadwood"
 woods.add_child(group)
 var sizes := [Vector3(3.52,.267,.181),Vector3(4.83,.211,.102),Vector3(.91,.223,.194)]
 var fracture := [.70,.83,.66]
 var lean := [Vector2(.16,.11),Vector2(-.28,-.15),Vector2(.064,.028)]
 var bearings := [-.24,.37,-.68]
 for index in SNAG_SITES.size():
  var point: Vector2 = SNAG_SITES[index]
  var bed: Transform3D = terrain_at.call(point)
  var base := bed.origin-Vector3.UP*.084
  var drift: Vector2 = lean[index]
  var spec: Vector3 = sizes[index]
  var axis := Vector3(drift.x,spec.x,drift.y).normalized()
  var profile := Vector4(spec.x,spec.y,spec.z,fracture[index])
  var seed := 5091+index*886
  var snag := MeshInstance3D.new()
  snag.name = ["CavitySnag","WeatheredSnag","BrokenStump"][index]
  snag.mesh = Deadwood.snag_mesh(profile,seed,index==0)
  snag.material_override = deadwood_bark
  snag.position = base+axis*(profile.x*.50)
  snag.basis = Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,bearings[index])
  snag.layers |= REFLECTION_SOURCES
  Deadwood.configure(snag,profile.x,profile.y,profile.z,profile.w,.18)
  snag.set_instance_shader_parameter("flood_height",-base.y)
  group.add_child(snag)
  snag.create_trimesh_collision()
  if fungi and index!=2:
   var species := Fungi.TURKEY_TAIL if index==0 else Fungi.OYSTER
   fungi.mount(snag,profile,seed,species,.23,3.11,0,global_position.y,true)
  if index==2:
   continue
  for arm in 2:
   var angle := arm*PI+.42+index*1.44
   var push := Vector3(cos(angle),0,sin(angle))
   var foot := base+axis*(profile.x*(.54+.23*arm))+push*.057
   var broken := foot+push*(.45+.19*(1-arm))+Vector3.UP*(.24+.14*arm)
   var branch := Vector4(foot.distance_to(broken),spec.y*.42,spec.y*.25,.79)
   Deadwood.add_piece(group,"BrokenLimb",foot,broken,branch,seed+arm*743,.04,deadwood_bark,REFLECTION_SOURCES)

func _swamp_litter(woods: Node3D) -> void:
 var random := RandomNumberGenerator.new()
 random.seed = 682947
 var poses: Array[Transform3D] = []
 var colors := PackedColorArray()
 for mound: Vector4 in ROOT_MOUNDS:
  var center := Vector2(mound.x,mound.y)
  for attempt in 92:
   var spread := Vector2.from_angle(random.randf_range(-PI,PI))*mound.z*random.randf_range(.34,1.32)
   var point := center+spread
   if not habitat_contains(point,&"maple_swamp") or float(trail_cover.call(point))>.19:
    continue
   var soil: Transform3D = terrain_at.call(point)
   if soil.origin.y<.014 or soil.origin.y>.36 or soil.basis.y.y<.75:
    continue
   var age := random.randf()
   var radius := random.randf_range(.061,.128)
   var axes := Vector3(radius*random.randf_range(.82,1.11),radius*.54,radius)
   var turn := Basis(Vector3.UP,random.randf_range(-PI,PI))
   poses.append(Transform3D((soil.basis*turn).scaled_local(axes),soil.origin+soil.basis.y*.005))
   var stain := 1.0-smoothstep(.03,.28,soil.origin.y)
   var dry := Color("#a1764f").lerp(Color("#774f38"),age)
   colors.append(dry.lerp(Color("#4e3224"),stain*random.randf_range(.34,.79)))
 if poses.is_empty():
  return
 var skin := StandardMaterial3D.new()
 skin.vertex_color_use_as_albedo = true
 skin.vertex_color_is_srgb = true
 skin.cull_mode = BaseMaterial3D.CULL_DISABLED
 skin.roughness = .76
 var leaf := GroundCover.litter_mesh(Trees.MAPLE)
 leaf.surface_set_material(0,skin)
 var cover: MultiMeshInstance3D = batch_at.call(woods,&"WaterloggedMapleLitter",leaf,poses,&"",
  PackedColorArray(),colors)
 cover.layers |= REFLECTION_SOURCES
 cover.visibility_range_end = 18.0
 cover.visibility_range_end_margin = 2.0

func _swamp_wrack(woods: Node3D) -> void:
 var random := RandomNumberGenerator.new()
 random.seed = 512079
 var poses: Array[Transform3D] = []
 var colors := PackedColorArray()
 for pocket: Vector4 in LEAF_TRAPS:
  var center := Vector2(pocket.x,pocket.y)
  var forward := Vector2.from_angle(pocket.w)
  var sideways := forward.orthogonal()
  var count := 0
  for index in 97:
   var offset := Vector2.from_angle(index*2.399963)*sqrt(float(index)/97.0)
   var point := center+forward*offset.x*pocket.z+sideways*offset.y*pocket.z*.48
   if not habitat_contains(point,&"maple_swamp") or not contains_surface(point) or float(trail_cover.call(point))>.12:
    continue
   var heading := pocket.w+random.randf_range(-1.4,1.4)
   var direction := Vector2.from_angle(heading)
   var size := random.randf_range(.065,.116)
   var bed: Transform3D = terrain_at.call(point)
   var tip_point := point+direction*size
   var tip: Transform3D = terrain_at.call(tip_point)
   if bed.origin.y>-.025 or bed.origin.y<-.34 or tip.origin.y>-.021 or not contains_surface(tip_point):
    continue
   if poses.any(func(pose: Transform3D) -> bool:
    return Vector2(pose.origin.x,pose.origin.z).distance_squared_to(point)<.046*.046):
    continue
   var axes := Vector3(size*random.randf_range(.76,1.10),size*.46,size)
   var turn := Basis(Vector3.UP,PI*.5-heading)
   poses.append(Transform3D(turn.scaled_local(axes),Vector3(point.x,.0031,point.y)))
   colors.append(Color(.19,.080,.036).lerp(Color(.34,.201,.081),random.randf()))
   count += 1
   if count>=18:
    break
 if poses.is_empty():
  return
 var leaf := GroundCover.litter_mesh(Trees.MAPLE)
 var skin := _floating_skin()
 skin.set_shader_parameter("wind_strength",0.0)
 skin.set_shader_parameter("leaf_gloss",.34)
 leaf.surface_set_material(0,skin)
 var caught: MultiMeshInstance3D = batch_at.call(woods,&"FloatingMapleWrack",leaf,poses,&"",
  PackedColorArray(),colors)
 caught.visibility_range_end = 15.0
 caught.visibility_range_end_margin = 1.5

func _floating_skin() -> ShaderMaterial:
 var skin := Plants.material()
 var center := AREA.get_center()
 var origin := to_global(Vector3(center.x,0,center.y))
 var spacing := AREA.size/Vector2(WATER_GRID+Vector2i.ONE)
 skin.set_shader_parameter("water_wave_origin",Vector2(origin.x,origin.z))
 skin.set_shader_parameter("water_wave_grid",Vector4(-AREA.size.x*.5,-AREA.size.y*.5,spacing.x,spacing.y))
 skin.set_shader_parameter("water_wave_scale",WAVE_SCALE)
 skin.set_shader_parameter("free_floating",true)
 return skin

func _allegheny_vine(woods: Node3D, log: Transform3D, profile: Vector4, seed: int,
 index: int, root: Vector2, leaves: Material) -> void:
 var soil: Transform3D = terrain_at.call(root)
 if soil.origin.y<.043:
  return
 var local_up := log.basis.inverse()*Vector3.UP
 var angle := atan2(local_up.x,local_up.z)
 var start := soil.origin-Vector3.UP*.007
 var at := PackedVector3Array([Vector3.ZERO])
 var first := log*Deadwood.bark_contact(profile,seed,.418,angle)
 for slice in range(1,5):
  var t := slice/5.0
  var point := start.lerp(first.origin,t)
  var floor: Transform3D = terrain_at.call(Vector2(point.x,point.z))
  point.y = maxf(point.y,floor.origin.y)+.025*sin(t*PI*.80)
  at.append(point-start)
 var branch_origin := Vector3.ZERO
 for step in 3:
  var contact := log*Deadwood.bark_contact(profile,seed,.418+step*.025,angle+.14*step)
  branch_origin = contact.origin
  at.append(contact.origin+contact.basis.y*.021-start)
 # The two broken limbs carry the vine above the log and out over the bank.
 var lateral := log.basis.y.cross(Vector3.UP).normalized()*(1.0 if index==0 else -1.0)
 var branch_base := branch_origin-Vector3.UP*.036
 var branch_end := branch_base+Vector3.UP*(.67-.08*index)+lateral*.22+log.basis.y*.23
 var twig := Vector4(branch_base.distance_to(branch_end),.035,.012,.61)
 var branch := Deadwood.add_piece(woods,"VineSnag_%02d"%index,branch_base,branch_end,twig,seed+19,.51,
  deadwood_bark,REFLECTION_SOURCES)
 var fork_base := branch_base.lerp(branch_end,.47)
 var fork_end := fork_base-lateral*.24+Vector3.UP*.23+log.basis.y*.081
 var fork := Vector4(fork_base.distance_to(fork_end),.022,.007,.72)
 var fork_piece := Deadwood.add_piece(woods,"VineSnagFork_%02d"%index,fork_base,fork_end,fork,seed+23,.47,
  deadwood_bark,REFLECTION_SOURCES)
 var branch_pose := branch.transform
 var fork_pose := fork_piece.transform
 branch_pose.origin -= start
 fork_pose.origin -= start
 var branch_at := func(t: float, yaw: float) -> Transform3D:
  return branch_pose*Deadwood.bark_contact(twig,seed+19,t,yaw)
 var fork_at := func(t: float, yaw: float) -> Transform3D:
  return fork_pose*Deadwood.bark_contact(fork,seed+23,t,yaw)
 var mesh := Vines.climbing_form(at,branch_at,fork_at,leaves,seed+33)
 _vine_batch(woods,"AlleghenyVine_%02d"%index,mesh,Transform3D(Basis.IDENTITY,start))

func _vine_batch(woods: Node3D, label: String, mesh: ArrayMesh, pose: Transform3D) -> void:
 var plant: MultiMeshInstance3D = batch_at.call(woods,StringName(label),mesh,[pose],Vines.ALLEGHENY)
 plant.layers |= REFLECTION_SOURCES
 plant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
