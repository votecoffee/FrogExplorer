extends Node3D

const LakeWildlife = preload("res://scripts/lake_wildlife.gd")
const Trees = preload("res://scripts/woodland_trees.gd")
const Forms = preload("res://scripts/woodland_forms.gd")
const Plants = preload("res://scripts/woodland_plants.gd")
const MountainAsh = preload("res://scripts/woodland_mountain_ash.gd")
const Hobblebush = preload("res://scripts/woodland_hobblebush.gd")
const StripedMaple = preload("res://scripts/woodland_striped_maple.gd")
const WaterLily = preload("res://scripts/woodland_water_lily.gd")
const Stone = preload("res://scripts/woodland_stone.gd")
const Creek = preload("res://scripts/woodland_creek.gd")
const Gorge = preload("res://scripts/woodland_gorge.gd")
const Wetlands = preload("res://scripts/woodland_wetlands.gd")
const Fen = preload("res://scripts/woodland_fen.gd")
const GroundCover = preload("res://scripts/woodland_ground_cover.gd")
const FieldGuide = preload("res://scripts/woodland_field_guide.gd")
const Deadwood = preload("res://scripts/woodland_deadwood.gd")
const WoodlandFungi = preload("res://scripts/woodland_fungi.gd")
const Landforms = preload("res://scripts/woodland_landforms.gd")
const Trails = preload("res://scripts/woodland_trails.gd")
const Waypost = preload("res://scripts/woodland_waypost.gd")
const Wilds = preload("res://scripts/woodland_wilds.gd")
const PLAY_HALF := 210.0
const TILE_SIZE := Trails.TILE_SIZE
const TILE_HALF := TILE_SIZE / 2.0
const STEPS := 16
const CLEARING_STEPS := 128
const STEP := TILE_SIZE / STEPS
const LAKE_CENTER := Vector2(62, -22)
const LAKE_RADII := Vector2(29, 24)
const LAKE_EXTENT := LAKE_RADII * 1.16
const LAKE_REFLECTION_SOURCES := 1 << 15
const LAKE_DEPTH := 7.12
const LAKE_WAVE_SCALE := .84
const LILY_LANDING_CLEARANCE := .64
const LAKE_LILY_INNER_EDGE := .80
const LILY_COVES := [
 [&"WestInlet",3.16,8], [&"NorthBay",4.44,7], [&"EastCove",5.76,8],
 [&"SouthShallows",1.15,7], [&"SouthwestBend",2.19,6]
]
# Shore angle and the half-length and width of each reed bed in metres.
const POND_WETLANDS := [Vector3(.08,.52,.22),Vector3(.91,.64,.19),Vector3(1.94,.52,.22),
 Vector3(2.53,.43,.18),Vector3(-2.31,.60,.24),Vector3(-1.07,.47,.20)]
const LAKE_WETLANDS := [Vector3(2.75,1.46,.57),Vector3(2.32,1.15,.55),Vector3(1.94,1.33,.59),
 Vector3(1.42,1.24,.55),Vector3(.81,1.55,.60),Vector3(.08,.93,.43),Vector3(-.79,1.31,.56),
 Vector3(-1.48,1.46,.60),Vector3(-2.28,1.72,.57),Vector3(-2.51,1.02,.49)]
const POND_SPATTERDOCK_COVES := [.30,1.04,1.83,2.80,-1.63,-.88]
const LAKE_SPATTERDOCK_COVES := [2.83,2.41,1.71,1.13,.45,-.56,-1.32,-2.24,-2.63]
const REGIONAL_AQUATIC_BEDS := {
 Plants.BUR_REED:{"pond":[.22,1.92,-1.78], "lake":[2.98,1.62,-2.16,-.66,.42],
  "depths":Vector2(.14,.19),"depth_range":.13},
 Plants.STARGRASS:{"pond":[.73,2.63,-.65,-2.11], "lake":[3.22,2.49,1.41,-.39,5.68],
  "depths":Vector2(.33,.43),"depth_range":.18},
 Plants.PONDWEED:{"pond":[.42,1.72,-2.48,-.97], "lake":[2.78,1.29,-2.64,-.32],
  "depths":Vector2(.74,1.16),"depth_range":.23},
 Plants.WATERWEED:{"pond":[.18,1.43,2.93,-1.14], "lake":[3.31,1.78,-1.57,-.41,.49],
  "depths":Vector2(.62,.91),"depth_range":.22},
 Plants.COONTAIL:{"pond":[.67,2.23,-1.34], "lake":[2.35,3.55,1.03,-.70,.16],
  "depths":Vector2(.93,1.43),"depth_range":.27},
 Plants.BULRUSH:{"pond":[.38,1.41,-1.86,-.45], "lake":[3.30,2.60,1.12,-1.75,-.44,.28],
  "depths":Vector2(.39,.56),"depth_range":.19},
 Plants.WATER_PLANTAIN:{"pond":[.66,2.21,-2.66,-1.38], "lake":[2.93,1.82,.63,-.24,-2.04,-2.85],
  "depths":Vector2(.14,.20),"depth_range":.13},
 Plants.WATER_MARIGOLD:{"pond":[.98,2.86,-.21,-2.44], "lake":[3.08,2.32,1.25,-2.78,-.57],
  "depths":Vector2(.50,.62),"depth_range":.165}
}
const OAK_POINT := Vector2(24, -12.7)
const RIDGE_FIR_YAW := -1.12
const TRAIL := Trails.LAKE_TRAIL
const TRAIL_WORK_AREA := Rect2(5.0,-20.6,31.5,23.2)
# Downstream position, bank offset, size, and heading of the large stones.
const CREEK_STONES := [Vector4(20.8,.86,.653522,3.316867),Vector4(22.35,-.93,.899503,5.210468),
 Vector4(24.95,.92,.625972,.525216),Vector4(25.52,-.66,.682342,1.044495),
 Vector4(28.5,1.03,.643697,5.099941),Vector4(29.63,.67,.734939,2.403261),
 Vector4(30.16,-.85,.949575,.159981),Vector4(32.37,1.03,.677741,4.081293),
 Vector4(34.16,-.78,.771749,2.376603)]
# Center, bed width scale, and stone type for the lakeside formations.
const OUTCROP_SITES := [Vector4(47.8,-49.35,2.45,2),Vector4(57.2,-51.65,2.8,2),
 Vector4(75.42,-46.62,2.05,1),Vector4(85.4,-41.25,1.9,1),Vector4(95.6,-27.75,2.35,1)]
const LAKE_GROUND_COVER := Rect2(19.0,-65.0,88.0,82.0)
const GROUND_COVER_TEXELS := 256
const SAPLING_PLOTS := {
 Trees.BEECH:[Vector2(-7.8,4.5),Vector2(11.7,1.9),Vector2(18.9,-13.8),Vector2(27.1,-17.0),Vector2(50.2,-49.4)],
 Trees.HEMLOCK:[Vector2(-8.8,-4.5),Vector2(13.0,-15.6),Vector2(26.8,-11.5),Vector2(42.6,-30.9)],
 Trees.BIRCH:[Vector2(-7.6,.6),Vector2(10.1,4.3),Vector2(22.1,-.4),Vector2(41.4,-4.7),Vector2(56.0,6.0)],
 Trees.MAPLE:[Vector2(-6.9,-1.8),Vector2(18.9,-.9),Vector2(32.1,-6.5),Vector2(37.6,-11.7),Vector2(81.6,-10.1),
  Vector2(14.5,-21.4),Vector2(21.4,-19.8)]
}

var ground_at: Callable
var surface_water_at: Callable
var pond_shoreline_at: Callable
var ridge_spruce_perches: Array[Transform3D] = []
var ridge_scree: Array[Transform3D] = []
var cove_rock_footprints: Array[Rect2] = []
var ridge_rock_footprints: Array[Rect2] = []
var lily_landing_center := Vector2.INF
var field_guide: FieldGuide
var fungi: WoodlandFungi
var floor_material: Material
var canopy_material: Material
var mountain_lake_material: ShaderMaterial
var bark_color: Texture2D
var bark_normal: Texture2D
var bark_moss: Texture2D
var deadwood_bark: Material
var rng := RandomNumberGenerator.new()
var litter_sites: Array[Dictionary] = []
var ridge_litter_sites: Array[Dictionary] = []
var ridge_canopy: Array[Vector2] = []
const COVE_NURSE_LOG := [Vector2(58.50,140.40),Vector2(60.0,142.90)]
var lake_wildlife: LakeWildlife
var wildlife_habitats: RefCounted
var darner_grips := {}
var jewelwing_perches: Array[Transform3D] = []
var wetlands: Wetlands
var fen: Fen

static func lake_radius(point: Vector2) -> float:
 var relative := (point - LAKE_CENTER) / LAKE_RADII
 var radius := relative.length()
 if radius > 1.20:
  return radius
 var angle := relative.angle()
 return radius / (1.0 + .058 * sin(angle * 3.0) + .042 * cos(angle * 5.0))

static func shoreline_at(angle: float) -> Vector2:
 var radial := Vector2.from_angle(angle)*LAKE_RADII
 return LAKE_CENTER+radial/lake_radius(LAKE_CENTER+radial)

static func height_at(x: float, z: float) -> float:
 var point := Vector2(x,z)
 var dry := 1.12+.48*sin(x*.048)*cos(z*.057)
 dry += .23*sin(x*.119+z*.095)+.17*cos(z*.165-x*.076)
 var basin := lake_radius(point)
 var landform := 2.7*sin(.038*x+.025*z)*sin(.043*z-.019*x)
 landform += 1.45*sin(.087*x+.069*z)+.9*cos(.071*z-.043*x)
 landform += _knoll(point,Vector2(-22,-32),Vector2(24,29),5.1)
 landform += _knoll(point,Vector2(-26,26),Vector2(22,21),4.0)
 landform += _knoll(point,Vector2(31,9),Vector2(24,18),5.1)
 landform += _knoll(point,Vector2(51,-52),Vector2(31,23),7.4)
 landform += _knoll(point,Vector2(94,-12),Vector2(32,36),8.0)
 landform -= _knoll(point,Vector2(1,-22),Vector2(12,28),1.9)
 var shoreline_grade := 1.47+.13*sin(point.x*.097+point.y*.084)
 var relief := smoothstep(7.3,22.0,point.length())*smoothstep(1.060,shoreline_grade,basin)
 var across := INF
 if Rect2(4,-23,37,28).has_point(point):
  across = _trail_offset(point)
  relief *= lerpf(.63,1.0,smoothstep(1.0,8.0,absf(across)))
 dry += relief*landform
 if basin<1.12:
  var bed := -6.4*(1.0-smoothstep(.14,.84,basin))-.72*(1.0-smoothstep(.73,1.06,basin))
  dry = lerpf(bed,dry,smoothstep(.94,1.10,basin))
 dry = Landforms.mountain_height(point,dry)
 dry = Landforms.coast_height(point,dry)
 dry = Wetlands.terrain_height(point,Creek.carve(point,dry-trail_cut(point,across)))
 return Trails.wetland_tread(point,Gorge.terrain_height(point,Fen.terrain_height(point,dry)))

static func _knoll(point: Vector2, center: Vector2, spread: Vector2, rise: float) -> float:
 return rise*(1.0-smoothstep(0.0,1.0,((point-center)/spread).length_squared()))

static func seam_height(point: Vector2, x_edge: bool, z_edge: bool, sample: Callable) -> float:
 if x_edge == z_edge:
  return sample.call(point.x, point.y)
 var along := point.y if x_edge else point.x
 var start := floorf((along + TILE_HALF) / STEP) * STEP - TILE_HALF
 var t := (along - start) / STEP
 if x_edge:
  return lerpf(sample.call(point.x, start), sample.call(point.x, start + STEP), t)
 return lerpf(sample.call(start, point.y), sample.call(start + STEP, point.y), t)

static func trail_distance(point: Vector2) -> float:
 return absf(_trail_offset(point))

static func _trail_offset(point: Vector2) -> float:
 var distance := INF
 var side := 1.0
 for index in range(1, TRAIL.size()):
  var nearest := Geometry2D.get_closest_point_to_segment(point, TRAIL[index - 1], TRAIL[index])
  var delta := point-nearest
  var squared := delta.length_squared()
  if squared<distance:
   distance = squared
   var tangent: Vector2 = TRAIL[index]-TRAIL[index-1]
   side = -1.0 if delta.cross(tangent)<0.0 else 1.0
 return side*sqrt(distance)

static func _trail_width(x: float) -> float:
 var along: float = x-TRAIL[0].x
 return .96+.18*sin(along*.58+.31)+.095*cos(along*1.19)

static func trail_cut(point: Vector2, across := INF) -> float:
 if not TRAIL_WORK_AREA.has_point(point):
  return 0.0
 if is_inf(across):
  across = _trail_offset(point)
 var end_fade := smoothstep(6.0,8.25,point.x)*(1.0-smoothstep(32.7,34.5,point.x))
 var depth := .040+.036*(.5+.5*sin(point.x*.82))
 # The uphill shoulder is worn back a little more on the descent to the lake.
 var bench := smoothstep(28.9,31.4,point.x)*smoothstep(-.24,.59,across)*.102
 return end_fade*(depth+bench)*(1.0-smoothstep(.26,1.36,absf(across)/_trail_width(point.x)))

func _ready() -> void:
 rng.seed = 450176
 var terrain := Node3D.new()
 terrain.name = "TerrainTiles"
 add_child(terrain)
 for row in range(-6, 7):
  for column in range(-6, 7):
   if row == 0 and column == 0:
    continue
   var center := Vector2(column, row) * TILE_SIZE
   var area := Rect2(center - Vector2.ONE * TILE_HALF, Vector2.ONE * TILE_SIZE)
   _terrain_tile(terrain, area.position, _terrain_steps(area))
 _forest()
 _saplings()
 _rocks()
 _regional_rock_fields()
 _creek()
 _river_gorge()
 _understory()
 _regional_plants()
 _backshore_plants()
 _mountain_meadow_grass()
 _trail_margins()
 _wetlands()
 _fen()
 mountain_lake_material = Wilds.build(self,terrain_pose)
 _lake_ground_cover()
 var log_paths := _fallen_wood()
 Deadwood.add_hollow_trunk(self,terrain_pose(Vector2(26.5,-8.6)).origin,2.95)
 var cover := GroundCover.new()
 cover.name = "GroundCover"
 cover.surface_at = terrain_pose
 cover.shoreline_at = shoreline_at
 cover.pond_shoreline_at = pond_shoreline_at
 cover.waterline_point = shore_height_point
 cover.lake_center = LAKE_CENTER
 cover.bark_color = bark_color
 cover.deadwood_bark = deadwood_bark
 cover.tree_sites = litter_sites
 cover.ridge_litter_sites = ridge_litter_sites
 cover.log_paths = log_paths
 cover.trail_distance = trail_distance
 if floor_material is ShaderMaterial:
  cover.moss_texture = floor_material.get_shader_parameter("moss_texture")
 add_child(cover)
 _mist()
 _wayposts()
 _regional_landmarks()
 _add_sign(Vector2(29.6,-20.8), "Woodland Marsh\nReed-bed lookout ahead")
 _add_sign(Vector2(20.20,-38.22), "Sphagnum Bog\nPitcher plants & peat pools")
 _add_sign(Vector2(14.15,-37.90), "Maple Swamp Lookout\nFlooded roots and shallow pools")
 _add_sign(Vector2(3.83,-34.1), "Cedar Swamp Lookout\nWatch the shaded pools")
 _add_sign(Vector2(24.56,-5.45), "Woodland Creek Lookout\nWatch the riffles from the bank")
 _add_sign(Vector2(123.1,9.3), "Barrier Bay Lookout\nSheltered shallows and open water")
 lake_wildlife = LakeWildlife.new()
 lake_wildlife.name = "LakeWildlife"
 lake_wildlife.use_woodland_waterfowl_models = true
 lake_wildlife.position = Vector3(LAKE_CENTER.x, 0, LAKE_CENTER.y)
 lake_wildlife.wildlife_habitats = wildlife_habitats
 lake_wildlife.ground_at = ground_at
 lake_wildlife.shoreline_at = shoreline_at
 for bank: Vector2 in [Vector2(126,13),Vector2(131,19)]:
  lake_wildlife.bay_feeding_sites.append(shore_height_point(Landforms.BAY_CENTER,bank,-.45))
 add_child(lake_wildlife)

static func _terrain_steps(area: Rect2) -> int:
 if area.intersects(Creek.REACH) or area.intersects(Wetlands.AREA) or area.intersects(Fen.AREA):
  return 80
 if area.intersects(Gorge.AREA):
  return 72
 if area.intersects(Fen.TRAIL_BOUNDS):
  return 48
 if area.intersects(Landforms.MOUNTAIN_BOUNDS) or area.intersects(Landforms.BAY_BOUNDS) or area.intersects(Landforms.BACKSHORE_BOUNDS):
  return 48
 if Trails.crosses_tile(area):
  return 48
 var lake_bounds := Rect2(LAKE_CENTER-LAKE_EXTENT,LAKE_EXTENT*2.0).grow(4.0)
 return STEPS*2 if lake_bounds.intersects(area) else STEPS

func _vertex_height(corner: Vector2, grid: Vector2i, steps: int, step: float) -> float:
 var point := corner+Vector2(grid)*step
 return seam_height(point,grid.x==0 or grid.x==steps,grid.y==0 or grid.y==steps,ground_at)

func terrain_pose(point: Vector2) -> Transform3D:
 # Sample the same triangles used for drawing and collision, including tile seams.
 var tile_index := ((point+Vector2.ONE*TILE_HALF)/TILE_SIZE).floor()
 var corner := tile_index*TILE_SIZE-Vector2.ONE*TILE_HALF
 var steps := CLEARING_STEPS if tile_index.is_zero_approx() else _terrain_steps(Rect2(corner,Vector2.ONE*TILE_SIZE))
 var step := TILE_SIZE/steps
 var grid := (point-corner)/step
 var cell := Vector2i(grid.floor()).clamp(Vector2i.ZERO,Vector2i(steps-1,steps-1))
 var inside := grid-Vector2(cell)
 var upper_right := _vertex_height(corner,cell+Vector2i.RIGHT,steps,step)
 var lower_left := _vertex_height(corner,cell+Vector2i.DOWN,steps,step)
 var elevation: float
 var dx: float
 var dz: float
 if inside.x+inside.y<=1.0:
  var upper_left := _vertex_height(corner,cell,steps,step)
  dx = upper_right-upper_left
  dz = lower_left-upper_left
  elevation = upper_left+dx*inside.x+dz*inside.y
 else:
  var lower_right := _vertex_height(corner,cell+Vector2i.ONE,steps,step)
  dx = lower_right-lower_left
  dz = lower_right-upper_right
  elevation = lower_right-dx*(1.0-inside.x)-dz*(1.0-inside.y)
 var normal := Vector3(-dx,step,-dz).normalized()
 return Transform3D(Basis(Quaternion(Vector3.UP,normal)),Vector3(point.x,elevation,point.y))

func _terrain_tile(parent: Node3D, corner: Vector2, steps: int) -> void:
 var vertices := PackedVector3Array()
 var normals := PackedVector3Array()
 var colors := PackedColorArray()
 var uvs := PackedVector2Array()
 var ground_masks := PackedVector2Array()
 var indices := PackedInt32Array()
 var area := Rect2(corner,Vector2.ONE*TILE_SIZE)
 var creek_tile := area.intersects(Creek.REACH)
 var gorge_tile := area.intersects(Gorge.AREA)
 var wetland_tile := area.intersects(Wetlands.AREA)
 var fans := PackedVector4Array()
 for site: Vector4 in OUTCROP_SITES:
  var origin := Vector2(site.x,site.y)
  if area.grow(site.z*3.6).has_point(origin):
   var axis := _outcrop_axes(origin).z*site.z
   fans.append(Vector4(site.x,site.y,axis.x,axis.z))
 var step := TILE_SIZE / steps
 var side := steps + 1
 var use_fallback := not floor_material is ShaderMaterial
 for row in side:
  for column in side:
   var local := Vector2(column, row) * step
   var point := corner + local
   var elevation := _vertex_height(corner,Vector2i(column,row),steps,step)
   vertices.append(Vector3(local.x, elevation, local.y))
   var dx: float = ground_at.call(point.x - .15, point.y) - ground_at.call(point.x + .15, point.y)
   var dz: float = ground_at.call(point.x, point.y - .15) - ground_at.call(point.x, point.y + .15)
   normals.append(Vector3(dx, .30, dz).normalized())
   uvs.append(point)
   if creek_tile or gorge_tile or not fans.is_empty():
    var mask := Creek.sediment(point,elevation) if creek_tile else Vector2.ZERO
    if Gorge.contains(point):
     mask = Gorge.sediment(point,elevation)
    if mask==Vector2.ZERO and not fans.is_empty():
     # Negative density marks dry talus and positive density marks creek gravel.
     mask.y = -_talus_soil(point,fans)
    ground_masks.append(mask)
   var wetland_mask := Wetlands.sediment(point,elevation) if wetland_tile else Vector2.ZERO
   var bog_cover := Wetlands.Bog.mat_cover(point) if wetland_tile else 0.0
   var fen_soil := Fen.soil_cover(point)
   var cedar_duff := Fen.cedar_duff(point,elevation) if fen_soil.x>.035 else 0.0
   var trail_cover := maxf(Trails.cover(point),maxf(Landforms.trail_cover(point),Fen.trail_cover(point)))
   if gorge_tile:
    trail_cover = maxf(trail_cover,Gorge.trail_cover(point))
   if use_fallback:
    var variation := .5+.5*sin(point.x*.413)*cos(point.y*.347)
    var grass := Color(.24,.35,.17).lerp(Color(.53,.62,.37),variation)
    var bank := Color(.38,.27,.16)
    var color := bank.lerp(grass,smoothstep(.08,.62,elevation))
    if Rect2(4,-22,36,26).has_point(point):
     color = color.lerp(bank,1.0-smoothstep(.60,1.8,trail_distance(point)))
    color = color.lerp(Color(.66,.59,.43),Landforms.sand_cover(point))
    color = color.lerp(Color(.42,.43,.40),Landforms.mountain_weight(point)*smoothstep(15.0,31.0,elevation))
    color = color.lerp(bank,trail_cover)
    color = color.lerp(Color(.20,.16,.099),wetland_mask.x)
    color = color.lerp(Color(.42,.43,.22),bog_cover)
    var mineral := Color(.16,.14,.09).lerp(Color(.54,.52,.40),fen_soil.y)
    mineral = mineral.lerp(Color(.29,.205,.12),cedar_duff*(1.0-trail_cover))
    colors.append(color.lerp(mineral,fen_soil.x))
   elif Fen.AREA.has_point(point):
    colors.append(Color(fen_soil.x,fen_soil.y,trail_cover,cedar_duff))
   elif Wetlands.AREA.has_point(point):
    colors.append(Color(trail_cover,wetland_mask.x,wetland_mask.y,bog_cover))
   elif Creek.REACH.has_point(point):
    var depth := Creek.grade(point.x)-elevation
    colors.append(Color(clampf(.5+depth,0.0,1.0),wetland_mask.x,wetland_mask.y,bog_cover))
   elif Gorge.AREA.has_point(point):
    var depth := Gorge.grade(point.y)-elevation
    colors.append(Color(clampf(.5+.15*depth,0.0,1.0),Landforms.sand_cover(point),
     trail_cover,float(Gorge.contains(point))))
   else:
    var grassland := maxf(Landforms.backshore_cover(point),
     maxf(Landforms.opening_weight(point,Landforms.OAK_OPENING_CENTER,Landforms.OAK_OPENING_RADII),
      Landforms.opening_weight(point,Landforms.LARGE_ANIMAL_MEADOW,Landforms.LARGE_ANIMAL_RADII)))
    colors.append(Color(Landforms.mountain_weight(point),Landforms.sand_cover(point),trail_cover,grassland))
   if row < steps and column < steps:
    var a := row * side + column
    indices.append_array(PackedInt32Array([a, a + 1, a + side, a + 1, a + side + 1, a + side]))
 var arrays := []
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX] = vertices
 arrays[Mesh.ARRAY_NORMAL] = normals
 arrays[Mesh.ARRAY_COLOR] = colors
 arrays[Mesh.ARRAY_TEX_UV] = uvs
 if not ground_masks.is_empty():
  arrays[Mesh.ARRAY_TEX_UV2] = ground_masks
 arrays[Mesh.ARRAY_INDEX] = indices
 var mesh := ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
 var tile := MeshInstance3D.new()
 tile.mesh = mesh
 tile.material_override = floor_material
 tile.position = Vector3(corner.x, 0, corner.y)
 var center := corner+Vector2.ONE*TILE_HALF
 if center.distance_to(LAKE_CENTER)<88.0 or center.distance_to(Landforms.BAY_CENTER)<49.0:
  tile.layers |= LAKE_REFLECTION_SOURCES
 if wetland_tile:
  tile.layers |= Wetlands.REFLECTION_SOURCES
 parent.add_child(tile)
 tile.create_trimesh_collision()

func _forest() -> void:
 var grove := Node3D.new()
 grove.name = "MixedForest"
 add_child(grove)
 var distant_foliage := Plants.distant_material(Plants.crown_texture())
 var detailed_meshes: Dictionary = {}
 var simple_meshes: Dictionary = {}
 var roots: Dictionary[StringName, SurfaceTool] = {}
 for species: StringName in Trees.SPECIES:
  var bark := Trees.bark_material(species,bark_color,bark_normal)
  var detailed_bark := Trees.bark_material(species,bark_color,bark_normal,bark_moss,true)
  detailed_meshes[species] = Trees.prototype(species,detailed_bark,canopy_material,true)
  simple_meshes[species] = Trees.prototype(species,bark,distant_foliage,false)
 var pine: ArrayMesh = detailed_meshes[Trees.PINE]
 var old_pine := Trees.prototype(Trees.PINE,pine.surface_get_material(0),canopy_material,true,true)
 var distant_pine: ArrayMesh = simple_meshes[Trees.PINE]
 var distant_old_pine := Trees.prototype(Trees.PINE,distant_pine.surface_get_material(0),distant_foliage,false,true)
 var trailside_meshes := detailed_meshes.duplicate()
 trailside_meshes[Trees.PINE] = old_pine
 var trailside := _trail_groves(grove,trailside_meshes,roots)
 litter_sites.append({"point":OAK_POINT,"species":Trees.OAK,"spread":4.1})
 for row in range(-3, 4):
  for column in range(-3, 4):
   var center := Vector2(column,row)*63.0
   var tall_forest := Node3D.new()
   tall_forest.name = "Grove_%d_%d"%[column+3,row+3]
   grove.add_child(tall_forest)
   var batches: Dictionary = {}
   for species: StringName in Trees.SPECIES:
    batches[species] = []
   for index in 58:
    var point := center+Vector2(rng.randf_range(-31,31),rng.randf_range(-31,31))
    var shore := lake_radius(point)
    if maxf(absf(point.x),absf(point.y))<12.4 or shore<1.053:
     continue
    if point.distance_to(OAK_POINT)<7.8 or trail_distance(point)<2.25:
     continue
    var species := _grove_species(shore,rng.randf())
    var tree := _tree_placement(point,species)
    if Trails.connector_distance(point)<1.35:
     continue
    if Creek.bank_distance(point)<1.42 or Wetlands.contains_surface(point):
     continue
    if Gorge.contains(point) or Gorge.trail_cover(point)>.07:
     continue
    if Wetlands.path_distance(point)<1.67 or Fen.trail_cover(point)>.06:
     continue
    if Fen.habitat_contains(point,Fen.MARL) or Fen.habitat_contains(point,Fen.CEDARS):
     continue
    if (Landforms.mountain_contains(point) or Landforms.backshore_contains(point) or Landforms.trail_cover(point)>.14
     or Landforms.oak_opening_contains(point) or Landforms.mountain_meadow_contains(point)
     or Wetlands.Bog.mat_cover(point)>.28 or Fen.soil_cover(point).x>.48):
     continue
    if Landforms.dune_woodland_contains(point):
     continue
    if Landforms.shore_contains(point) and tree.origin.y<1.46:
     continue
    batches[species].append(tree)
    if index%2==0 and (point.distance_squared_to(LAKE_CENTER)<43.0*43.0 or trail_distance(point)<8.0):
     litter_sites.append({"point":point,"species":species,"spread":1.65})
   var detailed := center.length()<30.0 or center.distance_to(LAKE_CENTER)<43.0
   var meshes := detailed_meshes if detailed else simple_meshes
   var older_pines := posmod(row*11+column*7,3)==2
   for species: StringName in Trees.SPECIES:
    var mesh: ArrayMesh = meshes[species]
    if older_pines and species==Trees.PINE:
     mesh = old_pine if detailed else distant_old_pine
    _batch(tall_forest,species,mesh,batches[species])
    if detailed:
     _tree_roots(roots,species,batches[species])
 _mountain_groves(grove,detailed_meshes,simple_meshes,roots)
 _mountain_lake_grove(grove,detailed_meshes,roots)
 var opening := Node3D.new()
 opening.name = "OakOpeningTrees"
 grove.add_child(opening)
 var oak_sites: Array[Vector2] = []
 for offset: Vector2 in [Vector2(-11,6),Vector2(-3,-9),Vector2(6,7),Vector2(13,-4),Vector2(-14,-4),Vector2(5,-11)]:
  oak_sites.append(Landforms.OAK_OPENING_CENTER+offset)
 _add_specimens(opening,detailed_meshes,{Trees.OAK:oak_sites},roots)
 _gorge_grove(grove,detailed_meshes,roots)
 _dune_cottonwoods(trailside,detailed_meshes[Trees.COTTONWOOD],roots)
 var pond_woodland := Node3D.new()
 pond_woodland.name = "VernalPondWoodland"
 grove.add_child(pond_woodland)
 var forest_seed := rng.state
 _add_specimens(pond_woodland,detailed_meshes,{
  Trees.HEMLOCK:[Vector2(4.6,-7.3),Vector2(8.4,-6.2),Vector2(10.5,-.4)],
  Trees.BEECH:[Vector2(7.1,-8.7),Vector2(11.7,-6.5)],
  Trees.SUGAR_MAPLE:[Vector2(.7,-9.9),Vector2(5.8,-5.7)],
 },roots)
 rng.state = forest_seed
 var rooted := Node3D.new()
 rooted.name = "ForestSurfaceRoots"
 add_child(rooted)
 for species in roots:
  var root_mesh := MeshInstance3D.new()
  root_mesh.name = species
  root_mesh.mesh = Forms.finish(roots[species],null,true)
  root_mesh.material_override = detailed_meshes[species].surface_get_material(0)
  root_mesh.layers |= LAKE_REFLECTION_SOURCES
  rooted.add_child(root_mesh)

func _mountain_groves(forest: Node3D, detailed: Dictionary, simple: Dictionary,
                      roots: Dictionary[StringName, SurfaceTool]) -> void:
 var mountain := Node3D.new()
 mountain.name = "AdirondackRidgeForest"
 forest.add_child(mountain)
 var original_seed := rng.state
 rng.seed = 705513
 var young_fir: Array[Transform3D] = []
 var grove := {Trees.FIR:[],Trees.SPRUCE:[],Trees.BIRCH:[],Trees.HEMLOCK:[],Trees.SUGAR_MAPLE:[],Trees.BEECH:[]}
 var spruce_trailside: Array[Transform3D] = []
 var fir_regrowth: Array[Transform3D] = []
 var perch_choices: Array[Transform3D] = []
 for row in 28:
  for column in 31:
   var point := Landforms.MOUNTAIN_CENTER+6.1*Vector2(column-15.0,row-13.5)
   point += Vector2(rng.randf_range(-2.9,2.9),rng.randf_range(-2.9,2.9))
   if (not Landforms.mountain_contains(point) or Landforms.trail_cover(point)>.09
    or Landforms.mountain_lake_radius(point)<1.18 or Landforms.mountain_meadow_contains(point)):
    continue
   var support := terrain_pose(point)
   var height := support.origin.y
   if support.basis.y.y<.59 or height>35.0 or point.distance_to(Landforms.OVERLOOK)<6.2:
    continue
   var habitat := Landforms.ridge_habitat(height)
   var roll := rng.randf()
   var species := Trees.FIR
   if habitat==Landforms.RIDGE_MIXED:
    var hardwoods := [Trees.BIRCH,Trees.HEMLOCK,Trees.SUGAR_MAPLE,Trees.BEECH,Trees.FIR,Trees.SPRUCE]
    species = hardwoods[mini(floori(roll*hardwoods.size()),hardwoods.size()-1)]
   elif habitat==Landforms.RIDGE_CONIFERS:
    var spruce_share := lerpf(.79,.21,smoothstep(19.0,Landforms.LEDGE_HEIGHT,height))
    species = Trees.SPRUCE if roll<spruce_share else Trees.FIR
   elif roll>.62:
    continue
   var placement := _tree_placement(point,species)
   if habitat==Landforms.RIDGE_LEDGE:
    var spread := rng.randf_range(.79,1.16)
    var slope := support.basis.get_rotation_quaternion()
    var tilt := Basis(Quaternion.IDENTITY.slerp(slope,.65))
    var yaw := RIDGE_FIR_YAW+.19*sin(point.x*.71+point.y*.46)
    var stature := .70+.31*placement.basis.y.length()
    var frame := (tilt*Basis(Vector3.UP,yaw)).scaled_local(Vector3(spread,stature,spread))
    young_fir.append(Transform3D(frame,support.origin-Vector3.UP*.032))
   elif species==Trees.SPRUCE and Landforms.ridge_trail_distance(point)<7.0:
    spruce_trailside.append(placement)
   else:
    grove[species].append(placement)
 _ridge_regrowth(grove,spruce_trailside,fir_regrowth)
 for pose: Transform3D in grove[Trees.SPRUCE]+grove[Trees.FIR]+spruce_trailside:
  ridge_canopy.append(Vector2(pose.origin.x,pose.origin.z))
 for placement in spruce_trailside:
  var perch: Transform3D = placement*Trees.SPRUCE_PERCH
  var perch_point := Vector2(perch.origin.x,perch.origin.z)
  var floor := terrain_pose(perch_point).origin.y
  if Landforms.ridge_habitat(floor)==Landforms.RIDGE_CONIFERS and perch.origin.y-floor>.65:
   perch_choices.append(perch)
 for index in range(0,spruce_trailside.size(),3):
  var base := spruce_trailside[index].origin
  ridge_litter_sites.append({"point":Vector2(base.x,base.z),"species":Trees.SPRUCE,"spread":1.32})
 for stands: Array in [grove[Trees.FIR],fir_regrowth]:
  for index in range(0,stands.size(),5):
   var base: Vector3 = stands[index].origin
   ridge_litter_sites.append({"point":Vector2(base.x,base.z),"species":Trees.FIR,"spread":1.23})
 var cone_firs: Array[Transform3D] = []
 var fir_sites: Array = grove[Trees.FIR]
 var near_switchbacks: Array[Dictionary] = []
 for pose: Transform3D in fir_sites:
  var distance := Landforms.ridge_trail_distance(Vector2(pose.origin.x,pose.origin.z))
  if distance<14.0 and Landforms.ridge_habitat(pose.origin.y)==Landforms.RIDGE_CONIFERS:
   near_switchbacks.append({"pose":pose,"distance":distance})
 near_switchbacks.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return a.distance<b.distance)
 for index in mini(5,near_switchbacks.size()):
  var pose: Transform3D = near_switchbacks[index].pose
  cone_firs.append(pose)
  fir_sites.erase(pose)
 for species: StringName in grove:
  _batch(mountain,species,simple[species],grove[species])
 if not cone_firs.is_empty():
  var fir: ArrayMesh = detailed[Trees.FIR]
  var cone_crown := Trees.cone_bearing_fir(fir.surface_get_material(0),fir.surface_get_material(1))
  _batch(mountain,&"ConeBearingBalsamFir",cone_crown,cone_firs,Trees.FIR)
  _tree_roots(roots,Trees.FIR,cone_firs)
 _batch(mountain,&"TrailsideRedSpruce",detailed[Trees.SPRUCE],spruce_trailside,Trees.SPRUCE)
 _batch(mountain,&"SpruceFirRegrowth",detailed[Trees.FIR],fir_regrowth,Trees.FIR)
 _ridge_krummholz(mountain,young_fir)
 _upper_mountain_ash(mountain)
 _ridge_hobblebush(mountain)
 _ridge_striped_maples(mountain)
 _tree_roots(roots,Trees.SPRUCE,spruce_trailside)
 _tree_roots(roots,Trees.FIR,fir_regrowth)
 for site: Vector2 in [Landforms.ridge_site(Vector2(-150.5,-168.0)),Landforms.ridge_site(Vector2(-163.5,-151.2))]:
  var nearest := INF
  var chosen := Transform3D.IDENTITY
  for option in perch_choices:
   if ridge_spruce_perches.any(func(pose: Transform3D) -> bool: return pose.origin.distance_to(option.origin)<5.0):
    continue
   var distance := site.distance_squared_to(Vector2(option.origin.x,option.origin.z))
   if distance<nearest:
    nearest = distance
    chosen = option
  if is_finite(nearest):
   ridge_spruce_perches.append(chosen)
 rng.state = original_seed

func _ridge_krummholz(mountain: Node3D, candidates: Array[Transform3D]) -> void:
 var ledges := Node3D.new()
 ledges.name = "WindStuntedFir"
 mountain.add_child(ledges)
 var foliage := canopy_material.duplicate() as ShaderMaterial
 foliage.set_shader_parameter("wind_strength",.034)
 var skin := Trees.bark_material(Trees.FIR,bark_color,bark_normal,bark_moss,true)
 if skin is ShaderMaterial:
  skin.set_shader_parameter("bark_photo_strength",.40)
 var labels: Array[StringName] = [&"FirMat",&"CrookedFir",&"FlagFir"]
 for form in labels.size():
  var mesh := Trees.krummholz_fir(skin,foliage,form)
  var bounds := mesh.get_aabb()
  var poses: Array[Transform3D] = []
  for index in range(form,candidates.size(),labels.size()):
   var pose := candidates[index]
   var clear := true
   # Include the leeward branch tips when checking clearance.
   for x: float in [bounds.position.x,bounds.get_center().x,bounds.end.x]:
    for z: float in [bounds.position.z,bounds.get_center().z,bounds.end.z]:
     var at := pose*Vector3(x,0,z)
     var point := Vector2(at.x,at.z)
     clear = clear and Landforms.trail_cover(point)<.10 and Trails.cover(point)<.10
     clear = clear and point.distance_squared_to(Landforms.FIRE_TOWER)>3.82*3.82
   if clear:
    poses.append(pose)
  _batch(ledges,labels[form],mesh,poses,Trees.FIR)

func _upper_mountain_ash(mountain: Node3D) -> void:
 var grove := Node3D.new()
 grove.name = "MountainAshGrove"
 mountain.add_child(grove)
 var bark := ShaderMaterial.new()
 bark.shader = preload("res://shaders/woodland_mountain_ash_bark.gdshader")
 var leaves := Plants.material()
 leaves.set_shader_parameter("attached_leaf",true)
 leaves.set_shader_parameter("wind_strength",.012)
 var fruit := StandardMaterial3D.new()
 fruit.vertex_color_use_as_albedo = true
 fruit.roughness = .61
 var singles: Array[Transform3D] = []
 var forks: Array[Transform3D] = []
 # These openings sit beside the switchbacks and clear the spruce and fir trunks.
 var sites := [Vector2(87,137),Vector2(102,107),Vector2(92,136),Vector2(90,137)]
 for index in sites.size():
  var point: Vector2 = sites[index]
  var support := terrain_pose(point)
  if Landforms.ridge_habitat(support.origin.y)!=Landforms.RIDGE_CONIFERS:
   continue
  if ridge_canopy.any(func(trunk: Vector2) -> bool: return point.distance_squared_to(trunk)<6.25):
   continue
  var stature: float = [.96,.87,.82,1.08][index]
  var pose := Transform3D(Basis(Vector3.UP,index*2.399963).scaled_local(Vector3.ONE*stature),
   support.origin-Vector3.UP*.028)
  if index%2==0:
   singles.append(pose)
  else:
   forks.append(pose)
 for form in 2:
  var mesh := MountainAsh.mesh_for(form==1,bark,leaves,fruit)
  var label := &"SingleStem" if form==0 else &"ForkedStems"
  var trees := _batch(grove,label,mesh,singles if form==0 else forks,MountainAsh.SPECIES)
  if trees:
   trees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func _ridge_hobblebush(mountain: Node3D) -> void:
 var stand := Node3D.new()
 stand.name = "HobblebushThickets"
 mountain.add_child(stand)
 var stems := StandardMaterial3D.new()
 stems.vertex_color_use_as_albedo = true
 stems.roughness = .72
 var foliage := Plants.material()
 foliage.set_shader_parameter("attached_leaf",true)
 foliage.set_shader_parameter("hobblebush_leaf",true)
 foliage.set_shader_parameter("leaf_gloss",.18)
 foliage.set_shader_parameter("wind_strength",.016)
 # Gaps in the mixed woodland within sight of the lower switchbacks.
 var sites := [Vector2(141.65,152.45),Vector2(138.40,149.05),Vector2(134.34,155.05),
  Vector2(128.07,135.98),Vector2(115.36,106.53),Vector2(111.66,100.28)]
 for index in sites.size():
  var point: Vector2 = sites[index]
  if not Landforms.ridge_contains(point,terrain_pose,Landforms.RIDGE_MIXED):
   continue
  var soil := terrain_pose(point)
  var scale: float = [.94,1.02,.90,1.09,.95,.89][index]
  var away := Vector2.RIGHT
  var distance := INF
  for segment in range(1,Landforms.RIDGE_PATH.size()):
   var foot := Geometry2D.get_closest_point_to_segment(point,Landforms.RIDGE_PATH[segment-1],
    Landforms.RIDGE_PATH[segment])
   var clearance := point.distance_squared_to(foot)
   if clearance<distance:
    distance = clearance
    away = (point-foot).normalized()
  var pose := Transform3D(Basis(Vector3.UP,-away.angle()).scaled_local(Vector3.ONE*scale),soil.origin)
  var ground_at := func(local: Vector3) -> float:
   var at := pose*local
   return (terrain_pose(Vector2(at.x,at.z)).origin.y-pose.origin.y)/scale
  var bush := MeshInstance3D.new()
  bush.name = "Hobblebush%d"%(index+1)
  bush.mesh = Hobblebush.shrub(380113+index*287,index%2==0,index%3!=1,ground_at,stems,foliage)
  bush.transform = pose
  stand.add_child(bush)
  if field_guide:
   var bounds := bush.mesh.get_aabb()
   var width := maxf(bounds.size.x,bounds.size.z)*.33
   field_guide.add_plant(Hobblebush.SPECIES,pose.origin,bounds.end.y*scale,width*scale)

func _ridge_striped_maples(mountain: Node3D) -> void:
 var grove := Node3D.new()
 grove.name = "StripedMapleGrove"
 mountain.add_child(grove)
 var bark := ShaderMaterial.new()
 bark.shader = preload("res://shaders/woodland_striped_maple_bark.gdshader")
 var foliage := Plants.material()
 foliage.set_shader_parameter("attached_leaf",true)
 foliage.set_shader_parameter("striped_maple_leaf",true)
 foliage.set_shader_parameter("leaf_gloss",.14)
 foliage.set_shader_parameter("wind_strength",.014)
 var wings := StandardMaterial3D.new()
 wings.vertex_color_use_as_albedo = true
 wings.cull_mode = BaseMaterial3D.CULL_DISABLED
 wings.roughness = .76
 var forms: Array[ArrayMesh] = []
 for variant in 3:
  forms.append(StripedMaple.sapling(variant,bark,foliage,wings))
 # Small understory trees spaced along the mixed forest below the spruce–fir band.
 var sites := [Vector2(137.16,158.01),Vector2(134.98,142.06),Vector2(125.61,145.21),
  Vector2(127.13,133.23),Vector2(119.59,114.34)]
 for index in sites.size():
  var point: Vector2 = sites[index]
  if not Landforms.ridge_contains(point,terrain_pose,Landforms.RIDGE_MIXED):
   continue
  var soil := terrain_pose(point)
  var stature: float = [.93,1.06,.78,.94,.89][index]
  var variant: int = [0,1,2,0,2][index]
  var frame := Basis(Vector3.UP,.41+2.399963*index).scaled_local(Vector3.ONE*stature)
  var tree := MeshInstance3D.new()
  tree.name = "StripedMaple%d"%(index+1)
  tree.mesh = forms[variant]
  tree.transform = Transform3D(frame,soil.origin-Vector3.UP*.021)
  grove.add_child(tree)
  if field_guide:
   var bounds := tree.mesh.get_aabb()
   field_guide.add_plant(StripedMaple.SPECIES,tree.position,bounds.end.y*stature,.36*stature)

func _ridge_regrowth(grove: Dictionary, spruce: Array[Transform3D], fir: Array[Transform3D]) -> void:
 var occupied: Array[Vector2] = []
 for pose: Transform3D in grove[Trees.SPRUCE]+grove[Trees.FIR]+spruce:
  occupied.append(Vector2(pose.origin.x,pose.origin.z))
 for source: Vector2 in [Vector2(-147.9,-163.0),Vector2(-157.4,-155.1),Vector2(-165.6,-153.0)]:
  var center := Landforms.ridge_site(source)
  var count := 0
  for candidate in 95:
   var point := center+Vector2.from_angle(candidate*2.399963)*6.4*sqrt((candidate+.5)/95.0)
   if Landforms.ridge_trail_distance(point)<2.3:
    continue
   var support := terrain_pose(point)
   if Landforms.ridge_habitat(support.origin.y)!=Landforms.RIDGE_CONIFERS or support.basis.y.y<.74:
    continue
   if occupied.any(func(existing: Vector2) -> bool: return point.distance_squared_to(existing)<6.5):
    continue
   var species := Trees.SPRUCE if count<2 else Trees.FIR
   var pose := _tree_placement(point,species)
   pose.origin.y -= .11+.22*(1.0-support.basis.y.y)
   if count>=2:
    pose.basis = pose.basis.scaled_local(Vector3(.77,.49,.77))
   if species==Trees.SPRUCE:
    spruce.append(pose)
   else:
    fir.append(pose)
   occupied.append(point)
   count += 1
   if count==5:
    break
func _mountain_lake_grove(forest: Node3D, meshes: Dictionary, roots: Dictionary[StringName, SurfaceTool]) -> void:
 var group := Node3D.new()
 group.name = "MountainLakeWoodland"
 forest.add_child(group)
 var sites := {Trees.HEMLOCK:[],Trees.SPRUCE:[],Trees.FIR:[]}
 var occupied: Array[Vector2] = []
 var samples := RandomNumberGenerator.new()
 samples.seed = 160931
 for cluster: float in [-2.84,-2.18,-1.55,2.65]:
  var count := 0
  for attempt in 42:
   var angle := cluster+samples.randf_range(-.29,.27)
   var radius := samples.randf_range(1.09,1.174)
   var center := Landforms.MOUNTAIN_LAKE
   var ray := (Vector2.from_angle(angle)*Landforms.MOUNTAIN_LAKE_RADII).rotated(.21)
   var point := center+ray*radius/Landforms.mountain_lake_radius(center+ray)
   var floor := terrain_pose(point)
   if floor.origin.y<Landforms.MOUNTAIN_LAKE_LEVEL+.42 or floor.basis.y.y<.69 or Trails.cover(point)>.06:
    continue
   if occupied.any(func(other: Vector2) -> bool: return other.distance_squared_to(point)<5.25):
    continue
   var species: StringName = [Trees.HEMLOCK,Trees.SPRUCE,Trees.FIR][(count+roundi(absf(cluster)*3.0))%3]
   occupied.append(point)
   sites[species].append(point)
   count += 1
   if count==5:
    break
 var old_seed := rng.state
 rng.seed = 417353
 _add_specimens(group,meshes,sites,roots)
 var cove := Node3D.new()
 cove.name = "CoveConifers"
 group.add_child(cove)
 var flanks := {
  Trees.HEMLOCK:[Vector2(60.30,142.15),Vector2(66.48,151.18)],
  Trees.SPRUCE:[Vector2(68.22,154.30)],
  Trees.FIR:[Vector2(69.03,158.25)],
 }
 _add_specimens(cove,meshes,flanks,roots)
 for marks: Array in flanks.values():
  occupied.append_array(marks)
 _mountain_lake_regrowth(group,sites[Trees.HEMLOCK]+flanks[Trees.HEMLOCK],occupied,samples)
 rng.state = old_seed

func _mountain_lake_regrowth(grove: Node3D, parents: Array, trunks: Array[Vector2],
 samples: RandomNumberGenerator) -> void:
 var group := Node3D.new()
 group.name = "HemlockUnderstory"
 grove.add_child(group)
 var young: Array[Array] = [[],[]]
 var shoots: Array[Vector2] = []
 var carpet := {Plants.BUNCHBERRY:[],Plants.PARTRIDGEBERRY:[]}
 var plants: Array[Vector2] = []
 var patches := PackedVector4Array()
 for parent: Vector2 in parents:
  var below := parent.direction_to(Landforms.MOUNTAIN_LAKE)
  var pocket := parent+below*.51
  patches.append(Vector4(pocket.x,pocket.y,samples.randf_range(2.6,3.3),samples.randf_range(.65,.89)))
  var phase := samples.randf_range(0.0,TAU)
  var count := 0
  for index in 38:
   var offset := Vector2.from_angle(phase+index*2.399963)
   var point := pocket+offset*lerpf(.74,2.48,sqrt((index+.55)/38.0))
   var bed := _mountain_lake_woodland_bed(point)
   if bed.origin==Vector3.INF:
    continue
   if trunks.any(func(at: Vector2) -> bool: return point.distance_squared_to(at)<.84*.84) \
     or shoots.any(func(at: Vector2) -> bool: return point.distance_squared_to(at)<.74*.74):
    continue
   var age := count%2
   var size := samples.randf_range(.75,1.14)
   var pose := Plants.planting_pose(bed,samples.randf_range(0.0,TAU),size,.024)
   young[age].append(pose)
   shoots.append(point)
   count += 1
   if count>=4:
    break
  for lobe in 2:
   var center := pocket+Vector2.from_angle(phase+1.45*lobe)*(1.04+.35*lobe)
   var species := Plants.BUNCHBERRY if lobe==0 else Plants.PARTRIDGEBERRY
   var planted := 0
   for index in 44:
    var offset := Vector2.from_angle(phase+index*2.399963)*1.29*sqrt((index+.28)/44.0)
    var point := center+offset
    var bed := _mountain_lake_woodland_bed(point)
    if bed.origin==Vector3.INF:
     continue
    if trunks.any(func(at: Vector2) -> bool: return point.distance_squared_to(at)<.56*.56) \
      or shoots.any(func(at: Vector2) -> bool: return point.distance_squared_to(at)<.29*.29) \
      or plants.any(func(at: Vector2) -> bool: return point.distance_squared_to(at)<.27*.27):
     continue
    carpet[species].append(Plants.planting_pose(bed,samples.randf_range(0.0,TAU),samples.randf_range(.73,1.20),.012))
    plants.append(point)
    planted += 1
    if planted>=13:
     break
 var young_bark := Trees.bark_material(Trees.HEMLOCK,bark_color,bark_normal,bark_moss,true)
 for age in 2:
  var mesh := Trees.sapling(Trees.HEMLOCK,young_bark,canopy_material,age)
  var saplings := _batch(group,StringName("HemlockRegrowth%d"%age),mesh,young[age],Trees.HEMLOCK)
  if saplings:
   saplings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 var leaves := Plants.material()
 leaves.set_shader_parameter("wind_strength",.038)
 for species: StringName in carpet:
  for batch in Plants.planting_batches(species,carpet[species],leaves):
   _batch(group,batch.label,batch.mesh,batch.poses,species)
 if floor_material is ShaderMaterial:
  var rect := Wilds.LAKE_RECT
  floor_material.set_shader_parameter("mountain_duff_bounds",Vector4(rect.position.x,rect.position.y,rect.end.x,rect.end.y))
  floor_material.set_shader_parameter("mountain_duff_level",Landforms.MOUNTAIN_LAKE_LEVEL)
  floor_material.set_shader_parameter("mountain_duff_count",mini(8,patches.size()))
  patches.resize(8)
  floor_material.set_shader_parameter("mountain_duff_patches",patches)

func _mountain_lake_woodland_bed(point: Vector2) -> Transform3D:
 if not Landforms.mountain_lake_contains(point) or Trails.cover(point)>.02 \
   or Landforms.trail_cover(point)>.03 or point.distance_to(Landforms.MOUNTAIN_COVE_LANDING)<4.0:
  return Transform3D(Basis.IDENTITY,Vector3.INF)
 var downed := Geometry2D.get_closest_point_to_segment(point,COVE_NURSE_LOG[0],COVE_NURSE_LOG[1])
 if point.distance_squared_to(downed)<.57*.57:
  return Transform3D(Basis.IDENTITY,Vector3.INF)
 var bed := terrain_pose(point)
 if bed.origin.y<Landforms.MOUNTAIN_LAKE_LEVEL+.40 or bed.basis.y.y<.74:
  return Transform3D(Basis.IDENTITY,Vector3.INF)
 return bed

func _saplings() -> void:
 var forest := Node3D.new()
 forest.name = "YoungTrees"
 add_child(forest)
 var bark := StandardMaterial3D.new()
 bark.vertex_color_use_as_albedo = true
 bark.roughness = .91
 var young_birch := Trees.bark_material(Trees.BIRCH,bark_color,bark_normal,null,true) as ShaderMaterial
 young_birch.set_shader_parameter("juvenile_bark",true)
 var skins := {
  Trees.BIRCH:young_birch,
  Trees.MAPLE:Trees.bark_material(Trees.MAPLE,bark_color,bark_normal,bark_moss,true),
  Trees.HEMLOCK:Trees.bark_material(Trees.HEMLOCK,bark_color,bark_normal,bark_moss,true),
  Trees.BEECH:Trees.bark_material(Trees.BEECH,bark_color,bark_normal,bark_moss,true)
 }
 var layout := sapling_placements()
 for species: StringName in Trees.SAPLING_SPECIES:
  for variant in 2:
   var label := species if variant==0 else StringName("%sSaplings"%species)
   var stem_skin: Material = skins.get(species,bark)
   var mesh := Trees.sapling(species,stem_skin,canopy_material,variant)
   var young := _batch(forest,label,mesh,layout[species][variant],species)
   if young:
    young.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func sapling_placements() -> Dictionary:
 var planting := RandomNumberGenerator.new()
 planting.seed = 540231
 var occupied: Array[Vector2] = []
 var layout := {}
 for species: StringName in Trees.SAPLING_SPECIES:
  var ages: Array[Array] = [[],[]]
  for center: Vector2 in SAPLING_PLOTS[species]:
   var phase := planting.randf_range(0.0,TAU)
   var patch_size := planting.randf_range(1.05,2.20)
   for sample in 10:
    var offset := Vector2.from_angle(phase+sample*2.39996)*patch_size*sqrt(planting.randf())
    var point := center+offset
    var bed := terrain_pose(point)
    var grade := Creek.grade(point.x) if Creek.bank_distance(point)<2.0 else 0.0
    if bed.origin.y<grade+.16 or bed.basis.y.y<.78 or Creek.bank_distance(point)<1.53:
     continue
    if trail_distance(point)<2.25 or point.distance_squared_to(OAK_POINT)<4.55*4.55:
     continue
    if Wetlands.path_distance(point)<1.46 or Wetlands.contains_surface(point):
     continue
    if occupied.any(func(sapling: Vector2) -> bool: return sapling.distance_squared_to(point)<.68*.68):
     continue
    if litter_sites.any(func(adult: Dictionary) -> bool: return point.distance_squared_to(adult.point)<1.06*1.06):
     continue
    var scale := Vector3(planting.randf_range(.79,1.17),planting.randf_range(.77,1.22),planting.randf_range(.78,1.15))
    var yaw := Basis(Vector3.UP,planting.randf_range(0.0,TAU))
    var tilt := Quaternion.IDENTITY.slerp(bed.basis.get_rotation_quaternion(),.23)
    var basis := (Basis(tilt)*yaw).scaled_local(scale)
    ages[sample%2].append(Transform3D(basis,bed.origin-Vector3.UP*.022))
    occupied.append(point)
  layout[species] = ages
 return layout

func _tree_roots(surfaces: Dictionary[StringName, SurfaceTool], species: StringName, trees: Array) -> void:
 if trees.is_empty():
  return
 if not surfaces.has(species):
  surfaces[species] = Forms.start()
 var bed := func(x: float,z: float) -> float: return terrain_pose(Vector2(x,z)).origin.y
 var shape: Vector3 = Trees.ROOT_PROFILES[species]
 shape.x *= .85
 for tree: Transform3D in trees:
  var foot := tree.origin
  var width := (tree.basis.x.length()+tree.basis.z.length())*.5
  var radius: float = Trees.TRUNK_RADII[species]*width
  var seed := 5537+roundi(foot.x*421.0)+roundi(foot.z*719.0)+Trees.SPECIES.find(species)*631
  Forms.roots(surfaces[species],foot,radius,Trees.ROOT_COUNTS[species],seed,bed,Color(.62,.60,.45),shape)

func _grove_species(shore: float, roll: float) -> StringName:
 if shore<1.24:
  if roll<.26:
   return Trees.CEDAR
  if roll<.49:
   return Trees.WILLOW
  if roll<.79:
   return Trees.SYCAMORE
 if shore<1.50 and roll<.14:
  return Trees.TULIP
 if shore>=1.24 and shore<1.57 and roll>=.23 and roll<.29:
  return Trees.BASSWOOD
 # The forest interior mixes mesic hardwoods and conifers.
 const WOODS := [Trees.OAK,Trees.SUGAR_MAPLE,Trees.BEECH,Trees.MAPLE,Trees.HICKORY,Trees.TULIP,
  Trees.BIRCH,Trees.HEMLOCK,Trees.PINE,Trees.HEMLOCK]
 return WOODS[mini(int(roll*WOODS.size()),WOODS.size()-1)]

func _trail_groves(grove: Node3D, meshes: Dictionary, roots: Dictionary[StringName, SurfaceTool]) -> Node3D:
 var specimens := {
  Trees.OAK:[Vector2(15,-12),Vector2(38,-9),Vector2(65,8)],
  Trees.PINE:[Vector2(12.8,5),Vector2(-12,2),Vector2(17,6),Vector2(29,-23)],
  Trees.BIRCH:[Vector2(13,-6),Vector2(15.4,-7.9),Vector2(27,-3.7),Vector2(33,-12.05),Vector2(40,-12.4)],
  Trees.WILLOW:[Vector2(37,-26.7),Vector2(49,-43.7),Vector2(76,1.0),Vector2(86,-9.7)]
 }
 var trailside := Node3D.new()
 trailside.name = "TrailsideTrees"
 grove.add_child(trailside)
 _add_specimens(trailside,meshes,specimens,roots)
 var landscape_seed := rng.state
 var cedars: Array[Vector2] = []
 for angle: float in [2.43,1.65,-2.58,-1.76]:
  cedars.append(LAKE_CENTER.lerp(shoreline_at(angle),1.076))
 _add_specimens(trailside,meshes,{
  Trees.MAPLE:[Vector2(10.1,-4.4),Vector2(21.5,-5.35),Vector2(31.3,-4.8)],
  Trees.HEMLOCK:[Vector2(16.3,-15.0),Vector2(15.6,-1.2),Vector2(40,-2)],
  Trees.CEDAR:cedars
 },roots)
 var sycamores: Array[Vector2] = []
 for angle: float in [2.98,1.93,3.87,5.71]:
  sycamores.append(LAKE_CENTER.lerp(shoreline_at(angle),1.064))
 _add_specimens(trailside,meshes,{
  Trees.SUGAR_MAPLE:[Vector2(10.8,-8.2),Vector2(18.8,-3.25),Vector2(31.0,-11.1)],
  Trees.BEECH:[Vector2(11.5,.5),Vector2(18.8,-12.8),Vector2(27.2,-17.6)],
  Trees.HICKORY:[Vector2(12.4,-10.9),Vector2(22.7,-5.1),Vector2(32.7,-6.7)],
  Trees.TULIP:[Vector2(14.2,.8),Vector2(24.95,-6.7),Vector2(31.4,-20.9)],
  Trees.SYCAMORE:sycamores,
  Trees.BASSWOOD:[Vector2(17.6,-11.0),Vector2(24.75,-16.9),Vector2(27.35,-9.14),Vector2(41.2,-42.3)]
 },roots)
 rng.state = landscape_seed
 return trailside

func _dune_cottonwoods(trailside: Node3D, crown: ArrayMesh, roots: Dictionary[StringName, SurfaceTool]) -> void:
 # Pairs are metres along the shore and inland from the lake-facing waterline.
 var mature_sites := [Vector2(115.3,8.5),Vector2(120.8,9.6),Vector2(125.5,8.6),Vector2(130.4,7.8),
  Vector2(187.9,9.2),Vector2(192.1,9.8),Vector2(196.8,9.4),Vector2(199.3,8.1)]
 var sapling_sites := [Vector2(113.5,6.4),Vector2(117.7,6.3),Vector2(122.5,6.7),Vector2(127.4,6.3),
  Vector2(130.4,5.8),Vector2(186.1,6.0),Vector2(190.2,6.8),Vector2(195.0,6.6),
  Vector2(197.9,6.0),Vector2(200.6,6.8)]
 var landscape_seed := rng.state
 rng.seed = 531205
 var mature := _cottonwood_placements(mature_sites,false)
 var saplings := _cottonwood_placements(sapling_sites,true)
 rng.state = landscape_seed
 _batch(trailside,Trees.COTTONWOOD,crown,mature)
 var young_crown := crown.duplicate() as ArrayMesh
 var bark := crown.surface_get_material(0) as ShaderMaterial
 if bark:
  var young_bark := bark.duplicate() as ShaderMaterial
  young_bark.set_shader_parameter("cottonwood_sapling",true)
  young_crown.surface_set_material(0,young_bark)
 _batch(trailside,&"DuneCottonwoodSaplings",young_crown,saplings,Trees.COTTONWOOD)
 _tree_roots(roots,Trees.COTTONWOOD,mature)

func _cottonwood_placements(sites: Array, sapling: bool) -> Array[Transform3D]:
 var placements: Array[Transform3D] = []
 for offset: Vector2 in sites:
  var point := Vector2(offset.x,Landforms.open_shore_z(offset.x)+offset.y)
  var foot := terrain_pose(point)
  if not Landforms.dune_woodland_contains(point) or foot.origin.y<.40 or foot.basis.y.y<.79:
   continue
  if Landforms.trail_cover(point)>.11:
   continue
  var placement := _tree_placement(point,Trees.COTTONWOOD)
  if sapling:
   placement.basis = placement.basis.scaled_local(Vector3(.44,.44,.44))
  placements.append(placement)
  litter_sites.append({"point":point,"species":Trees.COTTONWOOD,"spread":1.12 if sapling else 2.35})
 return placements

func _regional_landmarks() -> void:
 _add_sign(Landforms.OVERLOOK+Vector2(-1.3,.45),"Adirondack Ridge\nBedrock overlook")
 _add_sign(Vector2(130.63,-12.60),"Quiet Shore\nWatch for piping plovers from the dunes")
 _add_sign(Landforms.BARRIER_BEACH+Vector2(.32,.86),"Barrier Beach\nLake Ontario on the north shore")

func _regional_rock_fields() -> void:
 var group := Node3D.new()
 group.name = "RidgeAndShoreStones"
 add_child(group)
 var samples := RandomNumberGenerator.new()
 samples.seed = 365836
 for index in 220:
  var point := Landforms.MOUNTAIN_CENTER+Vector2(samples.randf_range(-30.0,30.0),samples.randf_range(-32.0,32.0))
  var support := terrain_pose(point)
  if support.origin.y<19.0 or support.basis.y.y<.57 or Landforms.trail_cover(point)>.035:
   continue
  var size := samples.randf_range(.19,1.2)
  var turn := support.basis*Basis(Vector3.UP,samples.randf_range(0.0,TAU))
  var scale := Vector3(size*1.81,size*.73,size*1.13)
  ridge_scree.append(Transform3D(turn.scaled_local(scale),support.origin+Vector3.UP*size*.12))
 var slab := Stone.rock_mesh(0,3.6,2)
 slab.surface_set_material(0,Stone.material(0,.19))
 _batch(group,&"RidgeGranite",slab,ridge_scree)
 var bounds := slab.get_aabb()
 for pose in ridge_scree:
  _record_ridge_rock(pose*bounds)
 _summit_pockets(group,bounds)
 _map_lichen_ledges(group)
 _polypody_boulders(group)
 _cove_stones(group)
 var beach: Array[Transform3D] = []
 for cluster in 22:
  var center := Vector2(samples.randf_range(119.0,197.0),samples.randf_range(-20.0,-9.5))
  for index in 16:
   var point := center+Vector2(samples.randf_range(-1.5,1.5),samples.randf_range(-.42,.42))
   var support := terrain_pose(point)
   if support.origin.y<-.06 or support.origin.y>.29 or Landforms.sand_cover(point)<.7:
    continue
   var size := samples.randf_range(.028,.164)
   var turn := support.basis*Basis(Vector3.UP,samples.randf_range(0.0,TAU))
   beach.append(Transform3D(turn.scaled_local(Vector3(size*1.3,size*.61,size)),support.origin+Vector3.UP*size*.24))
 var cobble := Stone.rock_mesh(0,16.25,2)
 cobble.surface_set_material(0,Stone.material(0,.0,-100.0,0.0,true))
 _batch(group,&"BeachCobble",cobble,beach)
 var pebbles: Array[Transform3D] = []
 for patch in 16:
  var x := samples.randf_range(Landforms.PLOVER_BEACH_WEST,Landforms.PLOVER_BEACH_EAST)
  var center := Vector2(x,Landforms.open_shore_z(x)+samples.randf_range(2.10,4.4))
  for pebble in 11:
   var point := center+Vector2(samples.randf_range(-.59,.59),samples.randf_range(-.25,.25))
   if not Landforms.plover_beach_contains(point):
    continue
   var support := terrain_pose(point)
   var size := samples.randf_range(.014,.051)
   var turn := support.basis*Basis(Vector3.UP,samples.randf_range(0.0,TAU))
   pebbles.append(Transform3D(turn.scaled_local(Vector3(1.2,.53,.86)*size),support.origin+Vector3.UP*size*.09))
 var beach_gravel := Stone.rock_mesh(0,20.5,2)
 var gravel_material := Stone.material(0,.0,-100.0,0.0,true)
 gravel_material.set_shader_parameter("base_tone",Color("#756b5e"))
 beach_gravel.surface_set_material(0,gravel_material)
 _batch(group,&"QuietShorePebbles",beach_gravel,pebbles)

func _map_lichen_ledges(group: Node3D) -> void:
 var ledges := Node3D.new()
 ledges.name = "MapLichenLedges"
 group.add_child(ledges)
 var shelves := [
  [Vector2(57.0,111.2),Vector3(.72,.224,.51),.89,Vector4(-.16,.07,.23,.15)],
  [Vector2(68.4,107.4),Vector3(1.01,.32,.73),-.38,Vector4(.05,-.10,.39,.27)],
  [Vector2(70.2,116.65),Vector3(.87,.30,.60),1.75,Vector4(.17,-.03,.25,.21)],
 ]
 for index in shelves.size():
  var shelf: Array = shelves[index]
  var bed := terrain_pose(shelf[0])
  var slab := MeshInstance3D.new()
  slab.name = "GraniteShelf%d"%index
  slab.mesh = Stone.rock_mesh(0,7.52+index*8.35,3,shelf[1])
  slab.transform = bed.rotated_local(Vector3.UP,float(shelf[2]))
  slab.position -= bed.basis.y*.036
  var patch: Vector4 = shelf[3]
  ledges.add_child(slab)
  _record_ridge_rock(slab.transform*slab.get_aabb())
  var material := Stone.material(0,.09,to_global(bed.origin).y,global_position.y)
  material.set_shader_parameter("map_lichen_patch",patch)
  slab.material_override = material
  slab.create_trimesh_collision()
  if field_guide:
   var anchor := _rock_surface_contact(slab.mesh.get_faces(),Vector3(patch.x,1.0,patch.y))
   if is_finite(anchor.origin.y):
    var point := slab.transform*anchor.origin
    field_guide.add_fungus(FieldGuide.MAP_LICHEN,point,.018,maxf(patch.z,patch.w))

func _polypody_boulders(group: Node3D) -> void:
 var boulders := Node3D.new()
 boulders.name = "PolypodyBoulders"
 group.add_child(boulders)
 var pockets := [
  [Vector2(122.24,121.11),Vector3(.70,.40,.55),1.44],
  [Vector2(112.21,101.01),Vector3(1.04,.57,.71),-.36],
  [Vector2(99.32,98.98),Vector3(.83,.46,.63),.66],
 ]
 var patches: Array[Transform3D] = []
 var random := RandomNumberGenerator.new()
 random.seed = 619435
 var foliage := Plants.material()
 foliage.set_shader_parameter("wind_strength",.033)
 for index in pockets.size():
  var site: Array = pockets[index]
  var bed := terrain_pose(site[0])
  var size: Vector3 = site[1]
  var rock := MeshInstance3D.new()
  rock.name = "FernBoulder%d"%index
  rock.mesh = Stone.rock_mesh(0,12.1+index*7.2,3,size)
  rock.material_override = Stone.material(0,.86,to_global(bed.origin).y,global_position.y)
  rock.transform = bed.rotated_local(Vector3.UP,float(site[2]))
  rock.position -= bed.basis.y*size.y*.12
  boulders.add_child(rock)
  _record_ridge_rock(rock.transform*rock.get_aabb())
  rock.create_trimesh_collision()
  var faces := PackedVector3Array()
  for corner in rock.mesh.get_faces():
   faces.append(rock.transform*corner)
  var first := patches.size()
  for candidate in 80:
   var offset := Vector2.from_angle(2.399963*candidate+index)
   offset *= Vector2(size.x*.89,size.z*.88)*sqrt((candidate+.34)/80.0)
   var sample := rock.transform*Vector3(offset.x,0,offset.y)
   var point := Vector2(sample.x,sample.z)
   if Landforms.trail_cover(point)>=.04 or Trails.cover(point)>=.04:
    continue
   var support := _rock_surface_contact(faces,sample+Vector3.UP*2.0)
   if support.origin.y<terrain_pose(point).origin.y+.067 or support.basis.y.y<.61:
    continue
   if patches.any(func(pose: Transform3D) -> bool: return pose.origin.distance_squared_to(support.origin)<.129*.129):
    continue
   patches.append(Plants.planting_pose(support,random.randf_range(0.0,TAU),random.randf_range(.78,1.14),.003))
   if patches.size()-first==20:
    break
 for batch in Plants.planting_batches(Plants.ROCK_POLYPODY,patches,foliage):
  _batch(boulders,batch.label,batch.mesh,batch.poses,Plants.ROCK_POLYPODY)

static func _rock_surface_contact(faces: PackedVector3Array, above: Vector3) -> Transform3D:
 var top := Vector3(above.x,-INF,above.z)
 var normal := Vector3.UP
 for index in range(0,faces.size(),3):
  var a := faces[index]
  var b := faces[index+1]
  var c := faces[index+2]
  var slope := (c-a).cross(b-a).normalized()
  if slope.y<.36:
   continue
  var hit: Variant = Geometry3D.ray_intersects_triangle(above,Vector3.DOWN,a,b,c)
  if hit!=null and hit.y>top.y:
   top = hit
   normal = slope
 return Transform3D(Basis(Quaternion(Vector3.UP,normal)),top)

func _cove_stones(group: Node3D) -> void:
 var cove := Landforms.MOUNTAIN_COVE_LANDING
 var samples := RandomNumberGenerator.new()
 samples.seed = 385385
 var cobbles: Array[Transform3D] = []
 var skin := Stone.material(0,.12,-100.0,Landforms.MOUNTAIN_LAKE_LEVEL)
 var mesh := Stone.rock_mesh(0,41.6,2)
 mesh.surface_set_material(0,skin)
 for index in 220:
  var point := cove+Vector2(samples.randf_range(-5.8,.35),samples.randf_range(-5.4,5.4))
  var support := terrain_pose(point)
  var relative := support.origin.y-Landforms.MOUNTAIN_LAKE_LEVEL
  if relative<-.43 or relative>.62 or Trails.cover(point)>.28:
   continue
  var size := samples.randf_range(.055,.37)
  var yaw := samples.randf_range(0.0,TAU)
  var turn := support.basis*Basis(Vector3.UP,yaw)
  var pose := Transform3D(turn.scaled_local(Vector3(size*1.48,size*.66,size)),support.origin)
  cobbles.append(pose)
  _record_cove_rock(pose*mesh.get_aabb())
 _batch(group,&"MountainCoveCobble",mesh,cobbles)
 for point: Vector2 in [Vector2(59.3,144.42),Vector2(60.2,153.48),Vector2(62.17,153.24)]:
  var slab := MeshInstance3D.new()
  slab.name = "MountainCoveGranite"
  slab.mesh = Stone.rock_mesh(0,point.x*.41,3,Vector3(.69,.42,.56))
  slab.material_override = skin
  slab.transform = terrain_pose(point).rotated_local(Vector3.UP,point.y)
  _record_cove_rock(slab.transform*slab.get_aabb())
  group.add_child(slab)
  slab.create_trimesh_collision()

func _record_ridge_rock(bounds: AABB) -> void:
 var foot := Vector2(bounds.position.x,bounds.position.z)
 var span := Vector2(bounds.size.x,bounds.size.z)
 # Leave room for the bracts as well as the stem at each soil contact.
 ridge_rock_footprints.append(Rect2(foot,span).grow(.15))

func _record_cove_rock(bounds: AABB) -> void:
 var base := Vector2(bounds.position.x,bounds.position.z)
 var span := Vector2(bounds.size.x,bounds.size.z)
 cove_rock_footprints.append(Rect2(base,span).grow(.035))

func _regional_plants() -> void:
 var group := Node3D.new()
 group.name = "MountainAndCoastalPlants"
 add_child(group)
 var original_seed := rng.state
 rng.seed = 119305
 var beds := {Plants.BEACHGRASS:[],Plants.BUR_REED:[],Plants.WATERWEED:[],Plants.SEDGE:[],Plants.BLUEBERRY:[]}
 # Leave the active swash and the mouth of the channel open.
 for cluster in 106:
  var center := Vector2(rng.randf_range(119.0,225.0),rng.randf_range(-23.0,-6.0))
  for plant in rng.randi_range(6,11):
   var point := center+Vector2(rng.randf_range(-2.0,2.0),rng.randf_range(-.72,.72))
   var support := terrain_pose(point)
   if Landforms.beach_contains(point) and Landforms.trail_cover(point)<.22 and support.origin.y>.22 and support.origin.y<1.37:
    var size := rng.randf_range(.67,1.30)
    var turn := rng.randf_range(0.0,TAU)
    if not Landforms.plover_beach_contains(point):
     beds[Plants.BEACHGRASS].append(Plants.planting_pose(support,turn,size,.012))
 # Beds are placed on the bay floor behind the barrier, away from the inlet.
 for cluster in 31:
  var center := Landforms.BAY_CENTER+Vector2.from_angle(rng.randf_range(.10,PI*1.50))*Landforms.BAY_RADII
  for plant in 15:
   var point := center+Vector2(rng.randf_range(-4.8,4.8),rng.randf_range(-3.0,3.0))
   var support := terrain_pose(point)
   var height := support.origin.y
   if not Landforms.bay_contains(point) or Landforms.inlet_distance(point)<6.5:
    continue
   if height>-.25 and height<.12:
    _plant(beds[Plants.BUR_REED] if height<.036 else beds[Plants.SEDGE],support,rng.randf_range(.81,1.24))
   elif height> -1.3 and height<-.52:
    _plant(beds[Plants.WATERWEED],support,rng.randf_range(.61,.91))
 for species: StringName in beds:
  var leaves := Plants.material()
  leaves.set_shader_parameter("wind_strength",.19 if species==Plants.BEACHGRASS else .061)
  for batch in Plants.planting_batches(species,beds[species],leaves):
   _batch(group,batch.label,batch.mesh,batch.poses,species)
 rng.state = original_seed

func _summit_pockets(stones: Node3D, bounds: AABB) -> void:
 var pockets := Node3D.new()
 pockets.name = "SummitSoilPockets"
 stones.add_child(pockets)
 var samples := RandomNumberGenerator.new()
 samples.seed = 712034
 var beds := {Plants.MOUNTAIN_SANDWORT:[],Plants.TOOTHED_CINQUEFOIL:[]}
 var extents := bounds.size*.5
 for rock in ridge_scree:
  var center := Vector2(rock.origin.x,rock.origin.z)
  if center.distance_to(Landforms.OVERLOOK)>22.0 or terrain_pose(center).origin.y<Landforms.LEDGE_HEIGHT:
   continue
  var species := Plants.MOUNTAIN_SANDWORT if beds[Plants.MOUNTAIN_SANDWORT].size()<=beds[Plants.TOOTHED_CINQUEFOIL].size() \
   else Plants.TOOTHED_CINQUEFOIL
  if beds[species].size()>=46:
   continue
  var start := samples.randf_range(0.0,TAU)
  var frame := rock.basis.inverse()
  var normal := rock.basis.y.normalized()
  for side in 5:
   var outward := Vector2.from_angle(start+side*2.399963)
   var tangent := outward.orthogonal()
   var rise := -(normal.x*outward.x+normal.z*outward.y)/normal.y
   var local_ray := frame*Vector3(outward.x,rise,outward.y)
   var footprint := minf(extents.x/maxf(.001,absf(local_ray.x)),extents.z/maxf(.001,absf(local_ray.z)))
   var count := 0
   for plant in 7:
    var gap := samples.randf_range(.125,.34)
    var point := center+outward*(footprint+gap)+tangent*samples.randf_range(-.27,.27)
    if point.distance_to(Landforms.OVERLOOK)<2.1 or Landforms.trail_cover(point)>.08:
     continue
    var ground := terrain_pose(point)
    if ground.origin.y<Landforms.LEDGE_HEIGHT or ground.basis.y.y<.72:
     continue
    var offset := frame*(ground.origin-rock.origin)
    if absf(offset.x)<extents.x+.025 and absf(offset.z)<extents.z+.025:
     continue
    var gap_to_rock := Vector3(maxf(0.0,absf(offset.x)-extents.x),0,maxf(0.0,absf(offset.z)-extents.z))
    if (rock.basis*gap_to_rock).length()>.54:
     continue
    if beds[species].any(func(pose: Transform3D) -> bool: return pose.origin.distance_squared_to(ground.origin)<.017):
     continue
    var angle := samples.randf_range(0.0,TAU)
    var size := samples.randf_range(.72,1.17)
    var frame_on_ground := ground.basis*Basis(Vector3.UP,angle)
    beds[species].append(Transform3D(frame_on_ground.scaled_local(Vector3.ONE*size),ground.origin+ground.basis.y*.0015))
    count += 1
   if count>1:
    break
 var leaves := Plants.material()
 leaves.set_shader_parameter("wind_strength",.074)
 for species: StringName in beds:
  for batch in Plants.planting_batches(species,beds[species],leaves):
   _batch(pockets,batch.label,batch.mesh,batch.poses,species)

func _mountain_meadow_grass() -> void:
 var samples := RandomNumberGenerator.new()
 samples.seed = 423761
 var surface := Forms.start()
 for blade in 14:
  var lean := Vector3(cos(blade*2.399963),0.0,sin(blade*2.399963))
  var root := lean*samples.randf_range(.02,.14)
  var length := samples.randf_range(.064,.205)
  var tip := root+Vector3.UP*length+lean*length*samples.randf_range(.24,.62)
  var color := Color("#647b3d").lerp(Color("#a19858"),samples.randf_range(.0,.71))
  Forms.leaflet(surface,root,tip,lean.cross(Vector3.UP),length*.047,length*.22,color)
 var skin := Plants.material()
 skin.set_shader_parameter("wind_strength",.033)
 var grass := Forms.finish(surface)
 grass.surface_set_material(0,skin)
 var poses: Array[Transform3D] = []
 var center := Landforms.LARGE_ANIMAL_MEADOW
 for row in 52:
  for column in 72:
   var point := center+Vector2(column-35.5,row-25.5)*.76
   point += Vector2(samples.randf_range(-.32,.32),samples.randf_range(-.32,.32))
   if not Landforms.mountain_meadow_contains(point) or Trails.cover(point)>.41:
    continue
   var drift := .56+.19*sin(point.x*.66+point.y*.81)+.15*cos(point.x*.39-point.y*.48)
   if samples.randf()>drift:
    continue
   var floor := terrain_pose(point)
   var scale := Vector3(samples.randf_range(.87,1.34),samples.randf_range(.72,1.32),1.0)
   var frame := floor.basis*Basis(Vector3.UP,samples.randf_range(0.0,TAU))
   poses.append(Transform3D(frame.scaled_local(scale),floor.origin-Vector3.UP*.014))
 _batch(self,&"MountainMeadowGrass",grass,poses)

func _backshore_plants() -> void:
 var group := Node3D.new()
 group.name = "BackshoreMeadow"
 add_child(group)
 var original_seed := rng.state
 rng.seed = 774093
 var drifts := {Plants.LITTLE_BLUESTEM:[],Plants.SEDGE:[],Plants.COMMON_MILKWEED:[],Plants.ASTER:[]}
 # The grassy rise gives way to damp patches of tussock sedge on the bay side.
 for cluster in 142:
  var radial := Vector2.from_angle(rng.randf_range(0,TAU))*sqrt(rng.randf())
  var center := Landforms.BACKSHORE_CENTER+radial*Landforms.BACKSHORE_RADII
  var milkweed := cluster%13==0 and Landforms.bay_distance(center)>9.0
  for sample in rng.randi_range(6,11):
   var point := center+Vector2.from_angle(rng.randf_range(0,TAU))*rng.randf_range(.20,1.74)
   if not Landforms.backshore_contains(point) or Landforms.trail_cover(point)>.15:
    continue
   var support := terrain_pose(point)
   if support.origin.y<.12 or support.basis.y.y<.83:
    continue
   var damp := Landforms.bay_distance(point)<7.8 and support.origin.y<1.44
   var species := Plants.SEDGE if damp else (Plants.COMMON_MILKWEED if milkweed else Plants.LITTLE_BLUESTEM)
   if cluster%7==0 and damp and sample%3!=0:species = Plants.ASTER
   _plant(drifts[species],support,rng.randf_range(.66,1.15))
 for species: StringName in drifts:
  var leaves := Plants.material()
  leaves.set_shader_parameter("wind_strength",.14 if species==Plants.LITTLE_BLUESTEM else .08)
  for batch in Plants.planting_batches(species,drifts[species],leaves):
   _batch(group,batch.label,batch.mesh,batch.poses,species)
 rng.state = original_seed

func _add_specimens(trailside: Node3D, meshes: Dictionary, specimens: Dictionary,
                    roots: Dictionary[StringName, SurfaceTool]) -> void:
 for species: StringName in specimens:
  var transforms := []
  for point: Vector2 in specimens[species]:
   var place := _tree_placement(point,species)
   if terrain_pose(point).origin.y>-.12 and Creek.bank_distance(point)>1.40:
    transforms.append(place)
    litter_sites.append({"point":point,"species":species,"spread":2.35})
  _batch(trailside,species,meshes[species],transforms)
  _tree_roots(roots,species,transforms)

func _tree_placement(point: Vector2, species: StringName) -> Transform3D:
 var height := rng.randf_range(.62,1.49)
 if species==Trees.PINE or species==Trees.HEMLOCK:
  height *= 1.21
 var width := (height*.40+.60)*rng.randf_range(.58,1.35)
 if species==Trees.CEDAR:
  width *= .83
 var yaw := Basis(Vector3.UP,rng.randf_range(0,TAU))
 var scale := Vector3(width,height,width*rng.randf_range(.86,1.17))
 var support := terrain_pose(point)
 var incline := support.basis.get_rotation_quaternion()
 var tilt := minf(.34,.15/maxf(.001,incline.get_angle()))
 var roots := Basis(Quaternion.IDENTITY.slerp(incline,tilt))
 var embed := .022+minf(.19,(1.0-support.basis.y.y)*1.2*width)
 if support.basis.y.y<.95 and not Landforms.dune_woodland_contains(point):
  var downhill := Vector2(support.basis.y.x,support.basis.y.z).normalized()
  var rim := 1.32*float(Trees.TRUNK_RADII[species])*maxf(scale.x,scale.z)
  var lower_soil := terrain_pose(point+downhill*rim).origin.y
  # Bury the exposed downhill side of the collar, even on a steep bank.
  embed = maxf(embed,support.origin.y-lower_soil-.08*height+.028)
 var foot := support.origin-Vector3.UP*embed
 return Transform3D((roots*yaw).scaled_local(scale),foot)

func _gorge_grove(forest: Node3D, meshes: Dictionary, roots: Dictionary[StringName, SurfaceTool]) -> void:
 var grove := Node3D.new()
 grove.name = "GeneseeGorgeWoods"
 forest.add_child(grove)
 var state := rng.state
 _add_specimens(grove,meshes,{
  Trees.HEMLOCK:[Gorge.bank_point(-102.6,3.22),Gorge.bank_point(-94.1,-3.07),
   Gorge.bank_point(-82.2,3.08),Gorge.bank_point(-70.1,3.20),Gorge.bank_point(-63.7,-3.15)],
  Trees.SUGAR_MAPLE:[Gorge.bank_point(-98.0,-2.96),Gorge.bank_point(-91.3,3.15),
   Gorge.bank_point(-76.8,-3.32),Gorge.bank_point(-65.8,3.12),Gorge.bank_point(-58.6,-3.19)],
  Trees.BASSWOOD:[Gorge.bank_point(-105.6,-2.9),Gorge.bank_point(-87.2,3.12),Gorge.bank_point(-73.4,3.25)],
  Trees.WILLOW:[Gorge.bank_point(-96.6,1.30),Gorge.bank_point(-86.1,-1.43),Gorge.bank_point(-58.3,1.33)],
  Trees.SYCAMORE:[Gorge.bank_point(-84.1,1.50),Gorge.bank_point(-76.1,1.29),Gorge.bank_point(-64.5,1.39)]
 },roots)
 rng.state = state

func _river_gorge() -> void:
 var gorge := Node3D.new()
 gorge.name = "GeneseeRiverGorge"
 add_child(gorge)
 var river := MeshInstance3D.new()
 river.name = "RiverFlow"
 river.mesh = Gorge.water_mesh(terrain_pose)
 var material := ShaderMaterial.new()
 material.shader = preload("res://shaders/woodland_creek.gdshader")
 material.set_shader_parameter("whitewater_gain",2.50)
 material.set_shader_parameter("plunge",Vector4(0,Gorge.FALLS_TOE-Gorge.HEAD,2.70,4.60))
 river.material_override = material
 river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 gorge.add_child(river)
 _gorge_rapid_rocks(gorge,material)
 _gorge_rock_shelves(gorge)
 _gorge_talus(gorge)
 var falls := MeshInstance3D.new()
 falls.name = "WaterfallCurtain"
 falls.mesh = Gorge.falls_mesh()
 var curtain := ShaderMaterial.new()
 curtain.shader = preload("res://shaders/woodland_waterfall.gdshader")
 curtain.render_priority = 1
 falls.material_override = curtain
 falls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 gorge.add_child(falls)
 _gorge_falls_mist(gorge)
 _add_sign(Gorge.OVERLOOK+Vector2(.2,.88),"Genesee River Gorge\nFollow rim trail to Gorge Falls")
 _add_sign(Gorge.FALLS_OVERLOOK+Vector2(.1,.88),"Gorge Falls Overlook\nPlunge pool and rapids below")

func _gorge_rock_shelves(gorge: Node3D) -> void:
 var crest := Gorge.grade(Gorge.FALLS_LIP)
 var cap := Vector3(Gorge.center(Gorge.FALLS_LIP),crest-.37,Gorge.FALLS_LIP-.70)
 _gorge_shelf(gorge,"SandstoneCap",cap,Basis.IDENTITY,Vector3(6.6,.66,1.03),2,1.76,crest)
 var shelves := [Vector4(-89.1,-1.90,4.6,.73),Vector4(-86.7,1.67,4.5,.68),
  Vector4(-78.3,-1.92,3.6,.63),Vector4(-74.7,1.82,3.4,.55),
  Vector4(-65.1,1.78,3.7,.61),Vector4(-59.1,-1.69,3.3,.51)]
 var exposed: Array[MeshInstance3D] = []
 for index in shelves.size():
  var site: Vector4 = shelves[index]
  var point := Gorge.bank_point(site.x,site.y)
  var bed := terrain_pose(point)
  # Keep the strata level and face the slabs toward the channel.
  var downhill := Vector3(-signf(site.y),0.0,.19*sin(index*1.9)).normalized()
  var axes := Basis(Vector3.UP.cross(downhill),Vector3.UP,downhill)
  var base := bed.origin-Vector3.UP*site.w*.13
  var shelf := _gorge_shelf(gorge,"ShaleShelf_%02d"%index,base,axes,Vector3(site.z,site.w,1.10),
   1,4.27+index*1.31,Gorge.grade(site.x))
  if index in [0,2,3,5]:
   exposed.append(shelf)
 _gorge_harebells(gorge,exposed)

func _gorge_shelf(gorge: Node3D, label: String, base: Vector3, axes: Basis, size: Vector3,
 kind: int, phase: float, water: float) -> MeshInstance3D:
 var support := func(local: Vector2) -> float:
  var at := base+axes*Vector3(local.x,0.0,local.y)
  # Seat each block in the cliff without letting a steep drop stretch its underside.
  return maxf(terrain_pose(Vector2(at.x,at.z)).origin.y-base.y,-size.y*.67)
 var shelf := MeshInstance3D.new()
 shelf.name = label
 shelf.mesh = Stone.ledge_mesh(size,phase,15,support)
 var skin := Stone.material(kind,.33,-100.0,global_position.y+water)
 skin.set_shader_parameter("bedded_outcrop",true)
 skin.set_shader_parameter("bedding_plane",Vector4(-.012,1.0,.017,global_position.y))
 shelf.material_override = skin
 shelf.transform = Transform3D(axes,base)
 gorge.add_child(shelf)
 shelf.create_trimesh_collision()
 return shelf

func _gorge_harebells(gorge: Node3D, shelves: Array[MeshInstance3D]) -> void:
 var roots: Array[Transform3D] = []
 var scatter := RandomNumberGenerator.new()
 scatter.seed = 485079
 for shelf in shelves:
  var faces := PackedVector3Array()
  for corner in shelf.mesh.get_faces():
   faces.append(shelf.transform*corner)
  var bounds := shelf.get_aabb()
  # Allow a few shoots on each raised slab, where thin soil can collect.
  for pocket: Vector2 in [Vector2(-.24,-.11),Vector2(.17,.19)]:
   var start := roots.size()
   var count := 2+scatter.randi_range(0,1)
   for attempt in 38:
    var along := pocket.x*bounds.size.x+scatter.randf_range(-.32,.32)
    var across := pocket.y*bounds.size.z+scatter.randf_range(-.18,.18)
    var search := shelf.transform*Vector3(along,bounds.end.y+1.0,across)
    var point := Vector2(search.x,search.z)
    if Gorge.path_pose(point).x<1.42 or not Gorge.contains(point):
     continue
    var support := _rock_surface_contact(faces,search)
    if support.basis.y.y<.74 or support.origin.y<Gorge.grade(point.y)+.60:
     continue
    if support.origin.y<terrain_pose(point).origin.y+.044:
     continue
    if roots.any(func(pose: Transform3D) -> bool: return pose.origin.distance_squared_to(support.origin)<.13*.13):
     continue
    roots.append(Plants.planting_pose(support,scatter.randf_range(0.0,TAU),scatter.randf_range(.79,1.13),.008))
    if roots.size()-start>=count:
     break
 var group := Node3D.new()
 group.name = "HarebellShelves"
 gorge.add_child(group)
 var leaves := Plants.material()
 leaves.set_shader_parameter("wind_strength",.032)
 leaves.set_shader_parameter("leaf_gloss",.20)
 leaves.set_shader_parameter("harebell",true)
 for batch in Plants.planting_batches(Plants.HAREBELL,roots,leaves):
  _batch(group,batch.label,batch.mesh,batch.poses,Plants.HAREBELL)

func _gorge_talus(gorge: Node3D) -> void:
 var talus := Node3D.new()
 talus.name = "TalusFans"
 gorge.add_child(talus)
 var scatter := RandomNumberGenerator.new()
 scatter.seed = 933128
 var gravel := [[],[]]
 var wetness := [PackedColorArray(),PackedColorArray()]
 for fan: Vector4 in Gorge.TALUS_FANS:
  for sample in 66:
   var along := (scatter.randf()+scatter.randf()-1.0)*fan.z*.61
   var band := 1.07+.71*pow(scatter.randf(),1.30)
   var point := Gorge.bank_point(fan.x+along,fan.y*band)
   var bed := terrain_pose(point)
   var level := Gorge.grade(point.y)
   if bed.basis.y.y<.57 or bed.origin.y<level-.19 or Gorge.path_pose(point).x<1.72:
    continue
   var size := lerpf(.08,.43,pow(scatter.randf(),1.85))
   var kind := 1 if scatter.randf()<.76 else 0
   var yaw := Basis(Vector3.UP,scatter.randf_range(0.0,TAU))
   var scale := Vector3(1.23,.57,.88)*size
   var basis := bed.basis*yaw.scaled_local(scale)
   var footing := bed.origin-Vector3.UP*(.027+.22*size*(1.0-bed.basis.y.y))
   gravel[kind].append(Transform3D(basis,footing))
   wetness[kind].append(Color(level-footing.y,0.0,scatter.randf_range(.80,1.16)))
  var point := Gorge.bank_point(fan.x,fan.y*1.26)
  var bed := terrain_pose(point)
  if bed.basis.y.y>.57 and Gorge.path_pose(point).x>1.72:
   var block := MeshInstance3D.new()
   block.name = "FallenSlab_%02d"%talus.get_child_count()
   block.mesh = Stone.rock_mesh(1,64.9+fan.x)
   block.material_override = Stone.material(1,.42,global_position.y+bed.origin.y-.13,
    global_position.y+Gorge.grade(point.y))
   var scale := Vector3(1.31,1.06,.94)*fan.w
   var basis := Basis.from_euler(Vector3(.23,fan.x,.14*fan.y)).scaled_local(scale)
   block.transform = Transform3D(basis,bed.origin-Vector3.UP*.072*fan.w)
   talus.add_child(block)
   block.create_convex_collision()
 for kind in [0,1]:
  var mesh := Stone.rock_mesh(kind,54.53+kind,2)
  var skin := Stone.material(kind,.17,-100.0,0.0,true)
  skin.set_shader_parameter("creek_pebbles",true)
  mesh.surface_set_material(0,skin)
  _batch(talus,StringName(Stone.NAMES[kind]),mesh,gravel[kind],&"",wetness[kind])

func _gorge_rapid_rocks(gorge: Node3D, water: ShaderMaterial) -> void:
 var sites := [Vector4(-103.4,.78,.52,.47),Vector4(-82.4,-.68,.74,.59),Vector4(-81.1,.73,.65,.50),
  Vector4(-70.6,.68,.83,.54),Vector4(-69.6,-.75,.71,.42),Vector4(-64.8,.71,.64,.56),
  Vector4(-56.1,-.76,.71,.48)]
 var wakes := PackedVector4Array()
 for index in sites.size():
  var site: Vector4 = sites[index]
  var point := Gorge.bank_point(site.x,site.y)
  var level := Gorge.grade(point.y)
  var bed := terrain_pose(point).origin.y
  var axes := Vector3(site.z,maxf(.51,level-bed+.17),site.w)
  var kind := index%2
  var stone := MeshInstance3D.new()
  stone.name = "RapidBoulder_%02d"%index
  stone.mesh = Stone.rock_mesh(kind,48.7+index*2.93)
  stone.material_override = Stone.material(kind,.21,global_position.y+bed,global_position.y+level)
  var basis := Basis(Vector3.UP,.34*sin(index*2.4)).scaled_local(axes)
  var base := level+.105-stone.get_aabb().end.y*axes.y
  stone.transform = Transform3D(basis,Vector3(point.x,base,point.y))
  gorge.add_child(stone)
  stone.create_convex_collision()
  wakes.append(Vector4(point.x-Gorge.center(point.y),point.y-Gorge.HEAD,axes.x*.82,axes.z*.82))
 water.set_shader_parameter("wake_count",wakes.size())
 wakes.resize(9)
 water.set_shader_parameter("rock_wakes",wakes)

func _gorge_falls_mist(gorge: Node3D) -> void:
 var fade := Gradient.new()
 fade.offsets = PackedFloat32Array([0.0,.23,1.0])
 fade.colors = PackedColorArray([Color(1,1,1,0),Color(1,1,1,.30),Color(1,1,1,0)])
 var lifetime := GradientTexture1D.new()
 lifetime.gradient = fade
 var process := ParticleProcessMaterial.new()
 process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
 process.emission_box_extents = Vector3(1.18,.09,.20)
 process.direction = Vector3(0,.68,.73)
 process.spread = 56.0
 process.initial_velocity_min = .64
 process.initial_velocity_max = 2.1
 process.gravity = Vector3(.07,.17,.11)
 process.scale_min = .55
 process.scale_max = 1.72
 process.color_ramp = lifetime
 var feather := Gradient.new()
 feather.colors = PackedColorArray([Color(.89,.94,.95,.74),Color(.89,.94,.95,0)])
 var soft := GradientTexture2D.new()
 soft.gradient = feather
 soft.fill = GradientTexture2D.FILL_RADIAL
 soft.fill_from = Vector2(.50,.50)
 soft.fill_to = Vector2(1.0,.50)
 var mist_skin := StandardMaterial3D.new()
 mist_skin.albedo_texture = soft
 mist_skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 mist_skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 mist_skin.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
 mist_skin.vertex_color_use_as_albedo = true
 var cloud := QuadMesh.new()
 cloud.size = Vector2(1.34,.82)
 cloud.material = mist_skin
 var mist := GPUParticles3D.new()
 mist.name = "ImpactMist"
 mist.amount = 52
 mist.lifetime = 2.25
 mist.preprocess = 2.25
 mist.visibility_aabb = AABB(Vector3(-5,-1,-3),Vector3(10,9,12))
 mist.process_material = process
 mist.draw_pass_1 = cloud
 mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 mist.position = Vector3(Gorge.center(Gorge.FALLS_TOE),Gorge.lower_grade(Gorge.FALLS_TOE)+.18,Gorge.FALLS_TOE)
 gorge.add_child(mist)

func _batch(parent: Node3D, label: StringName, mesh: Mesh, transforms: Array,
 species: StringName = &"", custom := PackedColorArray(), tints := PackedColorArray()) -> MultiMeshInstance3D:
 if transforms.is_empty():
  return null
 var batch := MultiMesh.new()
 batch.transform_format = MultiMesh.TRANSFORM_3D
 batch.use_custom_data = not custom.is_empty()
 batch.use_colors = not tints.is_empty()
 batch.mesh = mesh
 batch.instance_count = transforms.size()
 for index in transforms.size():
  batch.set_instance_transform(index, transforms[index])
  if batch.use_custom_data:
   batch.set_instance_custom_data(index,custom[index])
  if batch.use_colors:
   batch.set_instance_color(index,tints[index])
 var instance := MultiMeshInstance3D.new()
 instance.name = label
 instance.multimesh = batch
 instance.extra_cull_margin = .20
 instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var taxon := label if species.is_empty() else species
 if taxon in Trees.SPECIES:
  instance.layers |= LAKE_REFLECTION_SOURCES
 parent.add_child(instance)
 if mesh.has_meta(Trees.Crown.CROWN):
  for pose: Transform3D in transforms:
   Trees.Crown.add_instance(instance,mesh,pose,instance.layers)
 if field_guide and FieldGuide.PLANT_NAMES.has(taxon):
  var bounds := mesh.get_aabb()
  if taxon==Plants.CELERY:
   var width := maxf(bounds.size.x,bounds.size.z)*.35
   for pose: Transform3D in transforms:
    var bed := pose*(Vector3.DOWN*Plants.CELERY_STEM_DEPTH)
    var height := (Plants.CELERY_STEM_DEPTH+bounds.end.y)*pose.basis.y.length()
    field_guide.add_plant(taxon,bed,height,width*pose.basis.x.length())
  else:
   field_guide.add_batch(taxon,transforms,bounds,taxon in Trees.SPECIES)
 return instance

func _fallen_wood() -> Array[PackedVector2Array]:
 var paths: Array[PackedVector2Array] = []
 var stand := Node3D.new()
 stand.name = "WoodlandDeadwood"
 add_child(stand)
 var angle := 3.50
 var shore := shoreline_at(angle)
 var along := shore.direction_to(shoreline_at(angle+.10))
 var bench := shore_height_point(LAKE_CENTER,shore,.38)
 var specimens := [
  {"label":&"TrailsideLog","a":Vector2(13.36,-9.28),"b":Vector2(16.42,-10.49),
   "base":.242,"tip":.139,"decay":.37,"moss":.31},
  {"label":&"OakGroveLog","a":Vector2(22.85,-15.05),"b":Vector2(19.62,-15.87),
   "base":.322,"tip":.210,"decay":.68,"moss":.85},
  {"label":&"LakesideLog","a":bench-along*1.39,"b":bench+along*1.16,
   "base":.190,"tip":.104,"decay":.84,"moss":.42},
  {"label":&"MountainCoveLog","a":Vector2(62,151.65),"b":Vector2(58.8,153.75),
   "base":.21,"tip":.11,"decay":.66,"moss":.42},
  {"label":&"CoveNurseLog","a":COVE_NURSE_LOG[0],"b":COVE_NURSE_LOG[1],
   "base":.31,"tip":.184,"decay":.83,"moss":.79}
 ]
 for index in specimens.size():
  var site: Dictionary = specimens[index]
  paths.append(PackedVector2Array([site.a,site.b]))
  var decay: float = site.decay
  var lift := lerpf(.72,.38,decay)
  var foot := terrain_pose(site.a).origin+Vector3.UP*float(site.base)*lift
  var end := terrain_pose(site.b).origin+Vector3.UP*float(site.tip)*lift
  var axis := end-foot
  var length := axis.length()
  var forward := axis.normalized()
  var crown := (Vector3.UP-forward*forward.y).normalized()
  var log := MeshInstance3D.new()
  log.name = site.label
  log.transform = Transform3D(Basis(crown,forward,crown.cross(forward)),(foot+end)*.5)
  var wood_seed := 891+index*127
  log.mesh = Deadwood.mesh(length,site.base,site.tip,wood_seed,decay)
  log.material_override = deadwood_bark
  if site.label==&"CoveNurseLog":
   log.material_override = Trees.bark_material(Trees.HEMLOCK,bark_color,bark_normal,bark_moss)
  Deadwood.configure(log,length,site.base,site.tip,decay,site.moss)
  stand.add_child(log)
  var obstacle := StaticBody3D.new()
  obstacle.collision_layer = 1
  obstacle.collision_mask = 0
  var shape := CollisionShape3D.new()
  shape.shape = log.mesh.create_convex_shape()
  obstacle.add_child(shape)
  log.add_child(obstacle)
  if decay<.78:
   _snapped_limb(log,length,site.base,site.tip,decay,1392+index)
  var profile := Vector4(length,site.base,site.tip,decay)
  if site.label==&"CoveNurseLog":
   _nurse_log_growth(stand,log,profile,wood_seed)
  if fungi:
   match index:
    0:
     fungi.mount(log,profile,wood_seed,WoodlandFungi.OYSTER,.56,.38)
    1:
     fungi.mount(log,profile,wood_seed,WoodlandFungi.TURKEY_TAIL,.34,.56)
     fungi.mount(log,profile,wood_seed,WoodlandFungi.PUFFBALL,.69,PI*.5)
    2:
     fungi.mount(log,profile,wood_seed,WoodlandFungi.OYSTER,.64,.47)
 return paths

func _nurse_log_growth(stand: Node3D, log: MeshInstance3D, profile: Vector4, seed: int) -> void:
 var moss := MeshInstance3D.new()
 moss.name = "LogMoss"
 moss.mesh = Deadwood.moss_cushions(profile,seed)
 var moss_skin := ShaderMaterial.new()
 moss_skin.shader = preload("res://shaders/woodland_moss.gdshader")
 if floor_material is ShaderMaterial:
  moss_skin.set_shader_parameter("moss_texture",floor_material.get_shader_parameter("moss_texture"))
 moss.material_override = moss_skin
 log.add_child(moss)

 var young: Array[Transform3D] = []
 for mark: Vector3 in [Vector3(.25,-.18,.26),Vector3(.52,.12,.36),Vector3(.73,-.24,.21)]:
  var root := log.transform*Deadwood.bark_contact(profile,seed,mark.x,PI*.5+mark.y)
  var seat := root.origin+root.basis.y*.009
  var upright := Basis(Vector3.UP,mark.x*TAU).scaled_local(Vector3.ONE*mark.z)
  young.append(Transform3D(upright,seat))
 var skin := Trees.bark_material(Trees.HEMLOCK,bark_color,bark_normal,bark_moss,true)
 var seedlings := Trees.sapling(Trees.HEMLOCK,skin,canopy_material,0)
 _batch(stand,&"NurseLogHemlocks",seedlings,young,Trees.HEMLOCK)

 var samples := RandomNumberGenerator.new()
 samples.seed = seed+713
 var planting: Array[Transform3D] = []
 var along: Vector2 = COVE_NURSE_LOG[0].direction_to(COVE_NURSE_LOG[1])
 for pocket: Vector2 in [Vector2(.17,.74),Vector2(.46,-.85),Vector2(.74,.82),Vector2(.94,-.72)]:
  var center: Vector2 = COVE_NURSE_LOG[0].lerp(COVE_NURSE_LOG[1],pocket.x)+along.orthogonal()*pocket.y
  var count := 0
  for index in 32:
   var offset := Vector2.from_angle(index*2.399963+seed)*.66*sqrt((index+.20)/32.0)
   var point := center+offset
   var bed := _mountain_lake_woodland_bed(point)
   if bed.origin==Vector3.INF:
    continue
   if planting.any(func(pose: Transform3D) -> bool: return bed.origin.distance_squared_to(pose.origin)<.135*.135):
    continue
   var pose := Plants.planting_pose(bed,samples.randf_range(0.0,TAU),samples.randf_range(.80,1.18),.007)
   planting.append(pose)
   count += 1
   if count==15:
    break
 var leaves := Plants.material()
 leaves.set_shader_parameter("wind_strength",.041)
 for batch in Plants.planting_batches(Plants.WOODSORREL,planting,leaves):
  _batch(stand,batch.label,batch.mesh,batch.poses,Plants.WOODSORREL)

func _snapped_limb(log: MeshInstance3D, length: float, base: float, tip: float,
 decay: float, seed: int) -> void:
 var radial := Vector3(.45,0,.89).normalized()
 var join := radial*lerpf(base,tip,.37)*.79+Vector3.DOWN*(length*.13)
 var branch := radial*(.29-decay*.21)+Vector3.UP*.07
 var radius := lerpf(.072,.041,decay)
 var remnant := MeshInstance3D.new()
 remnant.name = "SnappedLimb"
 remnant.position = join+branch*.5
 remnant.quaternion = Quaternion(Vector3.UP,branch.normalized())
 remnant.mesh = Deadwood.mesh(branch.length(),radius,radius*.57,seed,decay)
 remnant.material_override = deadwood_bark
 Deadwood.configure(remnant,branch.length(),radius,radius*.57,decay,.19)
 log.add_child(remnant)

func _rocks() -> void:
 var formation := Node3D.new()
 formation.name = "LakeBoulders"
 add_child(formation)
 var chips: Array[Array] = [[],[],[]]
 var fragments := RandomNumberGenerator.new()
 fragments.seed = 93152
 var quarry := [Vector3(38, 2.2, -34), Vector3(41, 1.3, -36), Vector3(45, 3.3, -46),
  Vector3(68, 3.8, -47), Vector3(71, 2.7, -49), Vector3(81, 1.9, -40),
  Vector3(91, 2.0, -26), Vector3(86, 3.2, -11), Vector3(87.5, 1.7, -7.4),
  Vector3(61, 2.8, 2.7), Vector3(57.5, 1.9, 4.4), Vector3(44, 2.3, -1.6),
  Vector3(26, 2.9, -18.5), Vector3(-22, 3.5, 14), Vector3(-50, 3, -38)]
 for index in quarry.size():
  var rock: Vector3 = quarry[index]
  var kind := index%Stone.NAMES.size()
  var scale := Vector3(rock.y*(1.32+.29*sin(index)),rock.y*(.95+.27*cos(index*2.1)),rock.y)
  var mesh := MeshInstance3D.new()
  mesh.name = "%s_%02d"%[Stone.NAMES[kind],index]
  mesh.mesh = Stone.rock_mesh(kind,float(index)*1.9)
  var bed := terrain_pose(Vector2(rock.x,rock.z)).origin.y
  var moss := .42+.31*sin(index*1.7+.6)
  mesh.material_override = Stone.material(kind,moss,global_position.y+bed,global_position.y)
  var basis := Basis.from_euler(Vector3(.19*sin(index*1.72),index*2.4,.26*cos(index))).scaled_local(scale)
  mesh.transform = Transform3D(basis,Vector3(rock.x,bed+scale.y*.14,rock.z))
  mesh.layers |= LAKE_REFLECTION_SOURCES
  formation.add_child(mesh)
  mesh.create_convex_collision()
  _rock_fragments(chips[kind],Vector2(rock.x,rock.z),scale,fragments)
 _rock_outcrops()
 var skirts := Node3D.new()
 skirts.name = "LakeRockFragments"
 add_child(skirts)
 for kind in Stone.NAMES.size():
  var chip := Stone.rock_mesh(kind,19.34+kind*3.51,2)
  chip.surface_set_material(0,Stone.material(kind,.20,-100.0,global_position.y))
  _batch(skirts,Stone.NAMES[kind],chip,chips[kind])

func _rock_outcrops() -> void:
 var outcrops := Node3D.new()
 outcrops.name = "LakesideOutcrops"
 add_child(outcrops)
 for index in OUTCROP_SITES.size():
  var site: Vector4 = OUTCROP_SITES[index]
  var point := Vector2(site.x,site.y)
  var axes := _outcrop_axes(point)
  var strike := Vector2(axes.x.x,axes.x.z)
  var downslope := Vector2(axes.z.x,axes.z.z)
  var kind := int(site.w)
  var anchor := to_global(terrain_pose(point).origin)
  var normal := Vector3(.030*sin(index*1.66),1.0,.030+.013*cos(index)).normalized()
  var bedding := Vector4(normal.x,normal.y,normal.z,normal.dot(anchor)-.193*index)
  for layer in 3:
   var shift := float(layer-1)
   var contact := point+strike*site.z*(.15*shift+.12*cos(index+layer))
   contact += downslope*shift*site.z*.69
   var bed := terrain_pose(contact)
   var width := site.z*(2.23-.24*absf(shift)+.13*sin(index+layer*2.1))
   var thickness := site.z*(.32+.05*cos(index+layer))
   var reach := site.z*(.92+.13*sin(layer*2.1+index))
   var root := bed.origin-Vector3.UP*thickness*.18
   var floor_at := func(local: Vector2) -> float:
    var at := root+axes*Vector3(local.x,0.0,local.y)
    return terrain_pose(Vector2(at.x,at.z)).origin.y-root.y
   var shelf := MeshInstance3D.new()
   var rock_name := "Shale" if kind==1 else "Sandstone"
   shelf.name = "%s_%02d_%02d"%[rock_name,index,layer]
   shelf.mesh = Stone.ledge_mesh(Vector3(width,thickness,reach),index*1.71+layer*.83,14,floor_at)
   var contact_world := to_global(bed.origin)
   var skin := Stone.material(kind,.27+.08*layer,contact_world.y,global_position.y)
   if kind==1:
    skin.set_shader_parameter("base_tone",Color("#666c66"))
   skin.set_shader_parameter("bedded_outcrop",true)
   skin.set_shader_parameter("bedding_plane",bedding)
   var grade := -Vector2(bed.basis.y.x,bed.basis.y.z)/maxf(bed.basis.y.y,.1)
   skin.set_shader_parameter("ground_grade",Vector4(contact_world.x,contact_world.z,grade.x,grade.y))
   shelf.material_override = skin
   shelf.transform = Transform3D(axes,root)
   shelf.layers |= LAKE_REFLECTION_SOURCES
   outcrops.add_child(shelf)
   shelf.create_trimesh_collision()
 _outcrop_talus()

func _outcrop_axes(point: Vector2) -> Basis:
 var normal := terrain_pose(point).basis.y
 var downslope := Vector3(normal.x,0,normal.z).normalized()
 return Basis(Vector3.UP.cross(downslope),Vector3.UP,downslope)

static func _talus_soil(point: Vector2, fans: PackedVector4Array) -> float:
 var density := 0.0
 for fan: Vector4 in fans:
  var offset := point-Vector2(fan.x,fan.y)
  var axis := Vector2(fan.z,fan.w)
  var scale := axis.length_squared()
  var along := offset.dot(axis)/scale
  if along<.62 or along>3.46:
   continue
  var across := absf(offset.cross(axis))/scale
  var width := lerpf(.55,1.33,smoothstep(.85,3.17,along))
  var edge := 1.0-smoothstep(width*.40,width,across)
  var ends := smoothstep(.62,1.12,along)*(1.0-smoothstep(2.42,3.46,along))
  density = maxf(density,edge*ends)
 return density

func _outcrop_talus() -> void:
 var beds := Node3D.new()
 beds.name = "LakesideTalus"
 add_child(beds)
 var layout := talus_placements()
 for kind in [1,2]:
  for coarse in 2:
   var mesh := Stone.ledge_mesh(Vector3(1.05+coarse*.15,.52+coarse*.24,.87),kind*1.3+coarse*.67,5)
   var skin := Stone.material(kind,.12+.054*coarse,-100.0,global_position.y)
   if kind==1:
    skin.set_shader_parameter("base_tone",Color("#717770"))
   mesh.surface_set_material(0,skin)
   var rock_name := "Shale" if kind==1 else "Sandstone"
   var label := StringName("%s_%d"%[rock_name,coarse])
   var batch := _batch(beds,label,mesh,layout[(kind-1)*2+coarse])
   if batch and coarse==1:
    batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
    batch.layers |= LAKE_REFLECTION_SOURCES

func talus_placements() -> Array[Array]:
 var layout: Array[Array] = [[],[],[],[]]
 var fragments := RandomNumberGenerator.new()
 fragments.seed = 165417
 for site: Vector4 in OUTCROP_SITES:
  var center := Vector2(site.x,site.y)
  var axes := _outcrop_axes(center)
  var strike := Vector2(axes.x.x,axes.x.z)
  var downslope := Vector2(axes.z.x,axes.z.z)
  var kind := int(site.w)
  for sample in 49:
   var distance := lerpf(1.12,3.22,pow(fragments.randf(),1.42))
   var spread := lerpf(.61,1.39,smoothstep(1.11,3.22,distance))
   var lateral := fragments.randf_range(-spread,spread)+.21*sin(distance*6.3+site.x)
   var point := center+site.z*(downslope*distance+strike*lateral)
   var bed := terrain_pose(point)
   if bed.origin.y<.089 or bed.basis.y.y<.62 or trail_distance(point)<2.2:
    continue
   var scale := lerpf(.085,.48,pow(fragments.randf(),1.43))
   scale *= lerpf(.74,1.27,smoothstep(1.12,3.22,distance))
   var basis := bed.basis*Basis(Vector3.UP,fragments.randf_range(0.0,TAU))
   var dimensions := Vector3(1.09,fragments.randf_range(.76,1.18),fragments.randf_range(.62,1.17))*scale
   var root := bed.origin-Vector3.UP*scale*.105
   var coarse := int(scale>.23)
   layout[(kind-1)*2+coarse].append(Transform3D(basis.scaled_local(dimensions),root))
 return layout

func _creek() -> void:
 var site := Node3D.new()
 site.name = "WoodlandCreek"
 add_child(site)
 var water := MeshInstance3D.new()
 water.name = "Flow"
 water.mesh = Creek.water_mesh(terrain_pose)
 var material := ShaderMaterial.new()
 material.shader = preload("res://shaders/woodland_creek.gdshader")
 material.set_shader_parameter("spring_impacts",Vector4(Creek.SPRING_OUTLETS[0].x,Creek.SPRING_OUTLETS[1].x,
  Creek.SPRING_OUTLETS[2].x,Creek.SPRING_POOL+.03-Creek.SOURCE))
 water.material_override = material
 water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 site.add_child(water)

 _creek_gravel(site)
 var wakes := PackedVector4Array()
 for index in CREEK_STONES.size():
  var layout: Vector4 = CREEK_STONES[index]
  var x := layout.x
  var side := layout.y
  var point := _creek_bank_point(x,side)
  var bed := terrain_pose(point)
  var kind := (index+1)%Stone.NAMES.size()
  var stone := MeshInstance3D.new()
  stone.name = "CreekStone_%02d"%index
  stone.mesh = Stone.rock_mesh(kind,27.0+float(index)*1.9)
  var size := layout.z
  var axes := Vector3(1.15,.65,.91)*size
  var basis := Basis(Vector3.UP,layout.w).scaled_local(axes)
  var normal := bed.basis.y
  var fall_line := Vector2(normal.x,normal.z)
  var base := bed.origin.y+.084
  if normal.y<.95:
   var down := fall_line.normalized()*size*.49
   var lower_bank := terrain_pose(point+down).origin.y
   base -= clampf(.65*(bed.origin.y-lower_bank),0.0,.29*size)
  stone.transform = Transform3D(basis,Vector3(point.x,base,point.y))
  var stone_skin := Stone.material(kind,.23,global_position.y+bed.origin.y,global_position.y+Creek.grade(x))
  var slope := (Creek.grade(x+.12)-Creek.grade(x-.12))/.24
  stone_skin.set_shader_parameter("water_grade",Vector2(global_position.x+x,slope))
  var grade := -fall_line/maxf(normal.y,.15)
  stone_skin.set_shader_parameter("ground_grade",Vector4(global_position.x+x,global_position.z+point.y,grade.x,grade.y))
  stone.material_override = stone_skin
  stone.layers |= LAKE_REFLECTION_SOURCES
  site.add_child(stone)
  stone.create_convex_collision()
  var top := stone.get_aabb().end.y*axes.y+stone.position.y
  if absf(side)<.96 and top>Creek.grade(x)-.043:
   var center_slope := (Creek.center(x+.12)-Creek.center(x-.12))/.24
   var across := Vector3(-center_slope,0.0,1.0)
   var half := stone.get_aabb().size*.5
   var radius := absf(across.dot(basis.x))*half.x+absf(across.dot(basis.z))*half.z
   var length := absf(basis.x.x)*half.x+absf(basis.z.x)*half.z
   wakes.append(Vector4(point.y-Creek.center(x),x-Creek.SOURCE,
    clampf(radius*.83,.13,.67),clampf(length*.84,.12,.71)))
 material.set_shader_parameter("wake_count",wakes.size())
 wakes.resize(CREEK_STONES.size())
 material.set_shader_parameter("rock_wakes",wakes)
 _creek_spring(site,material.shader)

func _creek_spring(creek: Node3D, water_shader: Shader) -> void:
 var spring := Node3D.new()
 spring.name = "SpringHeadwater"
 creek.add_child(spring)
 var face := Creek.SPRING_FACE
 var span := Creek.center(face)
 var grade := Creek.grade(face)
 var downhill := Vector3(.46,0.0,Creek.center(face+.23)-Creek.center(face-.23)).normalized()
 var axes := Basis(Vector3.UP.cross(downhill),Vector3.UP,downhill)
 var waterlines := Vector3(Creek.SPRING_OUTLETS[0].x,Creek.SPRING_OUTLETS[1].x,Creek.SPRING_OUTLETS[2].x)
 waterlines += Vector3.ONE*(global_position.z+span)
 var faces := PackedVector3Array()
 var bands := [
  {"x":-.025,"height":.063,"shift":.049,"size":Vector3(1.44,.243,.81),"stone":1,"name":"LowerShale"},
  {"x":-.167,"height":.223,"shift":-.037,"size":Vector3(1.63,.221,.87),"stone":1,"name":"FracturedShale"},
  {"x":-.395,"height":.397,"shift":.012,"size":Vector3(1.72,.236,.91),"stone":2,"name":"SandstoneCap"}
 ]
 for index in bands.size():
  var band: Dictionary = bands[index]
  var base := Vector3(face+float(band.x),grade+float(band.height),span+float(band.shift))
  var terrain := func(local: Vector2) -> float:
   var at := base+axes*Vector3(local.x,0.0,local.y)
   return terrain_pose(Vector2(at.x,at.z)).origin.y-base.y
  var ledge := MeshInstance3D.new()
  ledge.name = band.name
  ledge.mesh = Stone.ledge_mesh(band.size,1.22+index*1.13,11,terrain)
  ledge.transform = Transform3D(axes,base)
  var skin := Stone.material(int(band.stone),.56,global_position.y+grade+.07,global_position.y+grade)
  if int(band.stone)==1:
   skin.set_shader_parameter("base_tone",Color("#666d62"))
  skin.set_shader_parameter("bedded_outcrop",true)
  var the_plane := Vector3(.025,1.0,-.038).normalized()
  skin.set_shader_parameter("bedding_plane",Vector4(the_plane.x,the_plane.y,the_plane.z,the_plane.dot(to_global(base))))
  skin.set_shader_parameter("spring_channels",Vector4(waterlines.x,waterlines.y,waterlines.z,.81))
  ledge.material_override = skin
  spring.add_child(ledge)
  ledge.create_trimesh_collision()
  for point in ledge.mesh.get_faces():
   faces.append(ledge.transform*point)
 var rills := MeshInstance3D.new()
 rills.name = "SeepRills"
 rills.mesh = Creek.spring_rills(terrain_pose,faces)
 var film := ShaderMaterial.new()
 film.shader = water_shader
 film.set_shader_parameter("seep_film",true)
 film.render_priority = 1
 rills.material_override = film
 rills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 spring.add_child(rills)
 _spring_margin_plants(spring)

func _spring_margin_plants(spring: Node3D) -> void:
 var planting := RandomNumberGenerator.new()
 planting.seed = 786093
 var palette := Plants.material()
 for species: StringName in [Plants.MARIGOLD,Plants.SENSITIVE_FERN,Plants.FERN]:
  var band := Vector2(.016,.67)
  if species==Plants.MARIGOLD:
   band.y = .33
  elif species==Plants.SENSITIVE_FERN:
   var habitat: Vector3 = Plants.UNDERSTORY_HABITAT[species]
   band = Vector2(habitat.y,habitat.z)
  var poses: Array[Transform3D] = []
  for index in 24:
   var side := -1.0 if index%2==0 else 1.0
   var x := planting.randf_range(Creek.SPRING_FACE-.13,Creek.SPRING_POOL+.55)
   var reach := planting.randf_range(.79,1.51) if species==Plants.MARIGOLD else planting.randf_range(.94,1.62)
   var point := _creek_bank_point(x,reach*side)
   var bed := terrain_pose(point)
   var bank_height := bed.origin.y-Creek.grade(x)
   if bank_height<band.x or bank_height>band.y:
    continue
   if bed.basis.y.y<.73 or trail_distance(point)<2.10:
    continue
   if poses.any(func(plant: Transform3D) -> bool: return plant.origin.distance_squared_to(bed.origin)<.18*.18):
    continue
   var size := planting.randf_range(.54,.91)
   poses.append(Plants.planting_pose(bed,planting.randf_range(0.0,TAU),size,.012))
  for batch in Plants.planting_batches(species,poses,palette):
   _batch(spring,batch.label,batch.mesh,batch.poses,species)

func _wetlands() -> void:
 wetlands = Wetlands.new()
 wetlands.name = "WoodlandWetlands"
 wetlands.terrain_at = terrain_pose
 wetlands.batch_at = _batch
 wetlands.trail_cover = Trails.cover
 wetlands.canopy_material = canopy_material
 wetlands.deadwood_bark = deadwood_bark
 wetlands.fungi = fungi
 wetlands.bark_color = bark_color
 wetlands.bark_normal = bark_normal
 wetlands.bark_moss = bark_moss
 add_child(wetlands)

func _fen() -> void:
 fen = Fen.new()
 fen.name = "WoodlandFen"
 fen.terrain_at = terrain_pose
 fen.batch_at = _batch
 fen.route_cover = Trails.cover
 fen.field_guide = field_guide
 fen.cedar_bark = Trees.bark_material(Trees.CEDAR,bark_color,bark_normal,bark_moss,true)
 fen.canopy_material = canopy_material
 fen.floor_material = floor_material
 add_child(fen)
 _add_sign(Vector2(3.76,-8.45),"Marl Fen & Cedar Swamp\nFollow the low trail")
 _add_sign(Vector2(4.27,-21.49),"Marl Fen\nCedar swamp beyond the seep")

func _trail_margins() -> void:
 var track := Node3D.new()
 track.name = "TrailMargins"
 add_child(track)
 var layout := trail_margin_layout()
 for kind in [1,2]:
  var mesh := Stone.rock_mesh(kind,34.9+kind*2.10,2)
  mesh.surface_set_material(0,Stone.material(kind,.09,-100.0,-100.0,true))
  var tints := PackedColorArray()
  var mineral: Color = Stone.TONES[kind]
  for pose: Transform3D in layout.chips[kind-1]:
   var coating := .26+.21*sin(pose.origin.x*13.2+pose.origin.z*17.4)
   tints.append(mineral.lerp(Color("#76624c"),coating))
  _batch(track,StringName("%sChips"%Stone.NAMES[kind]),mesh,layout.chips[kind-1],&"",PackedColorArray(),tints)
 for batch in Plants.planting_batches(Plants.DRY_SEDGE,layout.sedges,Plants.material()):
  _batch(track,batch.label,batch.mesh,batch.poses,Plants.DRY_SEDGE)

func trail_margin_layout() -> Dictionary:
 var chips := [[],[]]
 var sedges: Array[Transform3D] = []
 var scatter := RandomNumberGenerator.new()
 scatter.seed = 502681
 for index in range(1,TRAIL.size()):
  var start: Vector2 = TRAIL[index-1]
  var finish: Vector2 = TRAIL[index]
  var side := start.direction_to(finish).orthogonal()
  var samples := ceili(start.distance_to(finish)*9.5)
  for sample in samples:
   var center := start.lerp(finish,(sample+scatter.randf())/samples)
   var width := _trail_width(center.x)
   var shoulder := scatter.randf()<.69
   var reach := scatter.randf_range(.57,1.46) if shoulder else scatter.randf_range(.04,.62)
   var point := center+side*width*reach*(-1.0 if scatter.randf()<.5 else 1.0)
   var bed := terrain_pose(point)
   if bed.origin.y<.095 or bed.basis.y.y<.77 or Creek.bank_distance(point)<1.27:
    continue
   var coarse := .61+.39*sin(center.x*1.45+point.y)
   var limit := lerpf(.092,.159,coarse) if shoulder else .082
   var size := lerpf(.025,limit,pow(scatter.randf(),1.82))
   var shape := Vector3(scatter.randf_range(1.05,1.53),scatter.randf_range(.34,.59),
    scatter.randf_range(.65,.97))*size
   var basis := (bed.basis*Basis(Vector3.UP,scatter.randf_range(0.0,TAU))).scaled_local(shape)
   var kind := 0 if scatter.randf()<.66 else 1
   if trail_distance(point)<.53 and shape.y>.056:
    basis.y *= .056/shape.y
   chips[kind].append(Transform3D(basis,bed.origin-Vector3.UP*size*.094))
  # Small drifts break up the margin without closing the walkable tread.
  for patch in ceili(start.distance_to(finish)*.91):
   var center := start.lerp(finish,scatter.randf_range(.065,.935))
   var bank := (-1.0 if patch%2==0 else 1.0)*side
   center += bank*scatter.randf_range(1.04,1.56)
   for shoot in scatter.randi_range(1,3):
    var point := center+Vector2.from_angle(scatter.randf_range(0.0,TAU))*scatter.randf_range(.04,.23)
    var bed := terrain_pose(point)
    if trail_distance(point)<1.0 or bed.origin.y<.14 or bed.basis.y.y<.80:
     continue
    if point.distance_to(OAK_POINT)<2.34 or Creek.bank_distance(point)<1.43:
     continue
    if sedges.any(func(pose: Transform3D) -> bool: return pose.origin.distance_squared_to(bed.origin)<.16*.16):
     continue
    sedges.append(Plants.planting_pose(bed,scatter.randf_range(0.0,TAU),scatter.randf_range(.36,.58),.009))
 return {"chips":chips,"sedges":sedges}

func _creek_gravel(site: Node3D) -> void:
 var beds := Node3D.new()
 beds.name = "GravelBeds"
 site.add_child(beds)
 var gravel := creek_gravel_placements()
 for kind in Stone.NAMES.size():
  var skin := Stone.material(kind,.11,-100.0,0.0,true)
  skin.set_shader_parameter("creek_pebbles",true)
  for coarse in 2:
   var mesh := Stone.rock_mesh(kind,18.61+kind*3.10+coarse*1.64,2)
   mesh.surface_set_material(0,skin)
   var group: Dictionary = gravel[kind*2+coarse]
   var label := StringName("%s_%d"%[Stone.NAMES[kind],coarse])
   _batch(beds,label,mesh,group.poses,&"",PackedColorArray(group.custom))

func creek_gravel_placements() -> Array[Dictionary]:
 var gravel: Array[Dictionary] = []
 for batch in Stone.NAMES.size()*2:
  gravel.append({"poses":[],"custom":[]})
 var pebbles := RandomNumberGenerator.new()
 pebbles.seed = 858930
 var cobbles := PackedVector3Array()
 for index in 132:
  var x := pebbles.randf_range(20.36,35.38)
  var offset := pebbles.randf_range(-1.30,1.30)
  var size := pebbles.randf_range(.026,.086)
  _add_creek_pebble(gravel,cobbles,_creek_bank_point(x,offset),size,pebbles)
 for riffle: Vector2 in Creek.RIFFLES:
  var phase := pebbles.randf_range(0.0,TAU)
  const RIFFLE_CLASTS := 92
  for index in RIFFLE_CLASTS:
   var fan := Vector2.from_angle(phase+index*2.39996)*sqrt((float(index)+.44)/RIFFLE_CLASTS)
   var offset := fan.y*.86 + .15*sin(fan.x*2.81+phase)
   var x := riffle.x+(fan.x*.94+offset*.29)*riffle.y
   var size := lerpf(.043,.243,pow(pebbles.randf(),1.65))
   _add_creek_pebble(gravel,cobbles,_creek_bank_point(x,offset),size,pebbles)
 for bar: Vector3 in Creek.GRAVEL_BARS:
  var phase := pebbles.randf_range(0.0,TAU)
  const CLASTS := 77
  for index in CLASTS:
   var radius := sqrt((float(index)+.5)/CLASTS)
   var direction := Vector2.from_angle(phase+index*2.39996)
   var x := bar.x+direction.x*bar.z*radius
   var offset := bar.y*(.95+direction.y*.43*radius+.06*direction.x)
   var coarse_limit := lerpf(.231,.092,smoothstep(-.90,.93,(x-bar.x)/bar.z))
   var size := lerpf(.036,coarse_limit,pow(pebbles.randf(),1.57))*(1.0-.16*radius)
   _add_creek_pebble(gravel,cobbles,_creek_bank_point(x,offset),size,pebbles)
  # Broken strips of small shingle follow the grade above the water at the bends.
  for index in 29:
   var x := bar.x+pebbles.randf_range(-.86,1.01)*bar.z
   var height := Creek.grade(x)+pebbles.randf_range(.037,.173)
   var bank := Creek.bank_height_point(x,bar.y,height,terrain_pose,Vector2(.58,1.43))
   var size := pebbles.randf_range(.024,.077)
   _add_creek_pebble(gravel,cobbles,bank,size,pebbles)
 for index in 48:
  var x := pebbles.randf_range(Creek.SPRING_POOL-.10,Creek.SPRING_POOL+.66)
  var side := pebbles.randf_range(-1.06,1.06)
  var size := lerpf(.034,.146,pow(pebbles.randf(),1.65))
  _add_creek_pebble(gravel,cobbles,_creek_bank_point(x,side),size,pebbles)
 return gravel

func _add_creek_pebble(gravel: Array[Dictionary], cobbles: PackedVector3Array, point: Vector2, size: float,
 pebbles: RandomNumberGenerator) -> void:
 var bed := terrain_pose(point)
 var depth := Creek.grade(point.x)-bed.origin.y
 if bed.basis.y.y<.75 or depth<-.22 or depth>.41 or trail_distance(point)<1.95:
  return
 if size>.103:
  for clast in cobbles:
   if point.distance_squared_to(Vector2(clast.x,clast.z))<pow((size+clast.y)*.67,2.0):
    return
  cobbles.append(Vector3(point.x,size,point.y))
 var grade_slope := (Creek.grade(point.x+.12)-Creek.grade(point.x-.12))/.24
 var bend := Creek.center(point.x+.22)-Creek.center(point.x-.22)
 var kind := pebbles.randi_range(0,Stone.NAMES.size()-1)
 var yaw := -atan2(bend,.44)+pebbles.randf_range(-.56,.56)
 var pitch := pebbles.randf_range(-.11,.11)
 if kind>0 and size>.103:
  # Flat cobbles overlap with their low edges facing back into the current.
  pitch += pebbles.randf_range(.10,.25)
 var scale := Vector3(pebbles.randf_range(1.19,1.72),pebbles.randf_range(.50,.86),
  pebbles.randf_range(.68,1.04))*size
 var basis := (bed.basis*Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,pitch)).scaled_local(scale)
 var base := bed.origin-Vector3.UP*size*pebbles.randf_range(.072,.156)
 var group := gravel[kind*2+int(size>.103)]
 group.poses.append(Transform3D(basis,base))
 var wetness := Creek.grade(point.x)-base.y
 var tone := pebbles.randf_range(.75,1.16)
 group.custom.append(Color(wetness,tone,grade_slope,1.0))

func _rock_fragments(placements: Array, center: Vector2, host_scale: Vector3,
                     fragments: RandomNumberGenerator) -> void:
 # Short fans of chips collect next to exposed rocks on the bank.
 var side := fragments.randf_range(0.0,TAU)
 for index in 7:
  var direction := Vector2.from_angle(side+index*.47+fragments.randf_range(-.30,.30))
  var distance := fragments.randf_range(.57,1.04)*maxf(host_scale.x,host_scale.z)
  var point := center+direction*distance
  if trail_distance(point)<2.1:
   continue
  var bed := terrain_pose(point)
  if bed.origin.y<-.38:
   continue
  var size := fragments.randf_range(.15,.54)*(1.0-.35*index/7.0)
  var rock_basis := bed.basis*Basis(Vector3.UP,fragments.randf_range(0.0,TAU))
  var axes := Vector3(1.25,.46+.25*fragments.randf(),.71+.41*fragments.randf())*size
  placements.append(Transform3D(rock_basis.scaled_local(axes),bed.origin+bed.basis.y*size*.06))

func _mist() -> void:
 var patches := Node3D.new()
 patches.name = "LakeMist"
 add_child(patches)
 var material := ShaderMaterial.new()
 material.shader = preload("res://shaders/lake_mist.gdshader")
 for index in 4:
  var mesh := PlaneMesh.new()
  mesh.size = Vector2(32.0 - index * 1.7, 11.5 + index * 1.8)
  var instance := MeshInstance3D.new()
  instance.mesh = mesh
  instance.material_override = material
  instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  instance.position = Vector3(51 + index * 6.7, .70 + index * .23, -39 + .95 * index)
  instance.rotation = Vector3(.108 + (index % 2)*.055, .07 * index, -.025)
  patches.add_child(instance)

func _understory() -> void:
 var group := Node3D.new()
 group.name = "NativeUnderstory"
 add_child(group)
 var clusters := {}
 for species: StringName in Plants.SPECIES:
  clusters[species] = []
 for clump in 90:
  var angle := rng.randf_range(-PI,PI)
  var bank := shoreline_at(angle)
  var roll := rng.randf()
  for index in rng.randi_range(3,7):
   var point := bank+Vector2(rng.randf_range(-1.75,1.75),rng.randf_range(-1.75,1.75))
   var support := terrain_pose(point)
   var elevation := support.origin.y
   if point.distance_to(TRAIL[-1])<3.75 or elevation<-.04:
    continue
   var species := Plants.SEDGE
   if roll<.42 and elevation>.06:
    species = Plants.CABBAGE
   _plant(clusters[species],support,rng.randf_range(.57,1.12))
 for clump in 110:
  var along_trail := clump<40
  var center := Vector2(14,-6).lerp(Vector2(36,-16),rng.randf()) if along_trail else LAKE_CENTER+Vector2(rng.randf_range(-45,45),rng.randf_range(-37,37))
  var offset := rng.randf_range(2.4,6.3) if along_trail else rng.randf_range(.54,2.1)
  var dry_species := [Plants.FERN,Plants.BLUEBERRY,Plants.DRY_SEDGE]
  var species: StringName = dry_species[clump%dry_species.size()]
  for index in 4:
   var point := center+Vector2.from_angle(rng.randf_range(0,TAU))*rng.randf_range(.94,1.34)*offset
   var support := terrain_pose(point)
   if trail_distance(point)>1.83 and support.origin.y>.26 and Creek.bank_distance(point)>1.1:
    _plant(clusters[species],support,rng.randf_range(.55,1.20))
 for index in 27:
  var heading := float(index)*2.39996
  var wet := shore_height_point(LAKE_CENTER,shoreline_at(heading),.20)
  var path: Vector2 = TRAIL[index%TRAIL.size()]
  var off_path := path+Vector2.from_angle(heading)*rng.randf_range(3.4,7.0)
  for patch: Vector2 in [wet,off_path]:
   for count in 3:
    var point := patch+Vector2.from_angle(heading+count*2.4)*rng.randf_range(.20,.65)
    var support := terrain_pose(point)
    if support.origin.y<.015 or trail_distance(point)<1.90:
     continue
    var species: StringName = Plants.MAYAPPLE if patch==off_path else Plants.MARIGOLD if index%2==0 else Plants.CARDINAL
    _plant(clusters[species],support,rng.randf_range(.70,1.19))
 _clearing_edge_plants(clusters)
 _creek_bank_plants(clusters)
 _regional_understory(clusters)
 var wetland := wetland_placements(true)
 for species: StringName in wetland:
  clusters[species] = wetland[species]
 for species: StringName in clusters:
  clusters[species] = clusters[species].filter(func(pose: Transform3D) -> bool:
   return Trails.connector_distance(Vector2(pose.origin.x,pose.origin.z))>=.62)
 var leaves := Plants.material()
 for species: StringName in Plants.SPECIES:
  var stand: Array = clusters[species]
  if species not in wetland:
   stand = stand.filter(func(plant: Transform3D) -> bool:
    var point := Vector2(plant.origin.x,plant.origin.z)
    return not Wetlands.contains_surface(point) and Wetlands.path_distance(point)>.98)
  for sample in Plants.planting_batches(species,stand,leaves):
   var batch := _batch(group,sample.label,sample.mesh,sample.poses,species)
   if species in wetland:
    batch.layers |= LAKE_REFLECTION_SOURCES
   if species in wetland or species in Plants.CREEPING_SPECIES or species==Plants.SPICEBUSH:
    batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func _clearing_edge_plants(clusters: Dictionary) -> void:
 # Feather the pond clearing into the forest in colonies of mixed age and height.
 var patches := RandomNumberGenerator.new()
 patches.seed = 173403
 for index in 76:
  var azimuth := index*2.399963+patches.randf_range(-.23,.23)
  var center := Vector2.from_angle(azimuth)*patches.randf_range(6.2,25.0)
  var patch_width := patches.randf_range(.42,1.65)
  var accent := Plants.FERN if index%4==0 else Plants.BLUEBERRY
  for stem in patches.randi_range(3,6):
   var spread := Vector2.from_angle(patches.randf_range(0,TAU))*patches.randf_range(.09,patch_width)
   var point := center+spread
   if trail_distance(point)<2.0 or point.distance_to(OAK_POINT)<2.25:
    continue
   var bed := terrain_pose(point)
   if bed.origin.y<.16 or bed.basis.y.y<.84:
    continue
   var species := accent if stem==0 and index%2==0 else Plants.DRY_SEDGE
   var size := patches.randf_range(.66,1.26)
   clusters[species].append(Plants.planting_pose(bed,patches.randf_range(0,TAU),size,.012))

func lake_ground_cover_placements() -> Dictionary:
 var planting := RandomNumberGenerator.new()
 planting.seed = 345913
 var soil := FastNoiseLite.new()
 soil.seed = 68321
 soil.frequency = .082
 soil.fractal_octaves = 2
 var stones: Array[Rect2] = []
 for group: String in ["LakesideOutcrops","LakeBoulders"]:
  for rock: MeshInstance3D in get_node(group).get_children():
   var bounds := rock.transform*rock.get_aabb()
   stones.append(Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z).grow(.20))
 var sectors := {}
 const SPACING := 2.65
 var grid := Vector2i((LAKE_GROUND_COVER.size/SPACING).ceil())
 for row in grid.y:
  for column in grid.x:
   var stagger := Vector2(planting.randf_range(.05,.96),planting.randf_range(.05,.96))
   var center := LAKE_GROUND_COVER.position+(Vector2(column,row)+stagger)*SPACING
   var band := lake_radius(center)
   if band<1.077 or band>1.69:
    continue
   var ground := terrain_pose(center)
   var soil_cover := smoothstep(-.43,.43,soil.get_noise_2dv(center))
   var grade_support := smoothstep(.64,.97,ground.basis.y.y)
   var chance := (.50+.47*soil_cover)*lerpf(.69,1.0,grade_support)
   if ground.origin.y<.39 or trail_distance(center)<1.72 or planting.randf()>chance:
    continue
   var phase := planting.randf_range(0,TAU)
   var grade := Vector2(ground.basis.y.x,ground.basis.y.z)
   var contour := (grade.orthogonal()+Vector2.from_angle(phase)*.19).normalized()
   var width := planting.randf_range(1.14,2.44)*lerpf(.86,1.20,soil_cover)
   var count := planting.randi_range(9,17)
   var under_trees := litter_sites.any(func(tree: Dictionary) -> bool: return center.distance_squared_to(tree.point)<24.0)
   var fern := under_trees or ground.origin.y<2.15
   var accent := Plants.FERN if fern else Plants.BLUEBERRY
   for shoot in count:
    var spread := Vector2.from_angle(phase+shoot*2.399963)*sqrt((float(shoot)+.51)/count)
    var point := center+(contour*spread.x+contour.orthogonal()*spread.y*.66)*width
    _add_slope_plant(sectors,stones,planting,point,accent if shoot<2 else Plants.DRY_SEDGE)
 return sectors

func _lake_ground_cover() -> void:
 var sectors := lake_ground_cover_placements()
 var cover := Node3D.new()
 cover.name = "LakesideGroundCover"
 add_child(cover)
 var carpet := Image.create_empty(GROUND_COVER_TEXELS,GROUND_COVER_TEXELS,false,Image.FORMAT_R8)
 var leaves := Plants.material()
 for sector: Vector2i in sectors:
  var plot := Node3D.new()
  plot.name = "Slope_%d_%d"%[sector.x,sector.y]
  cover.add_child(plot)
  for species: StringName in sectors[sector]:
   var poses: Array = sectors[sector][species]
   # Keep the extensive slope carpet on the light foliage mesh. Nearby trail beds carry spikes.
   var variant_limit := 1 if species==Plants.DRY_SEDGE else 3
   for sample in Plants.planting_batches(species,poses,leaves,PackedColorArray(),variant_limit):
    var batch := _batch(plot,sample.label,sample.mesh,sample.poses,species)
    if species!=Plants.DRY_SEDGE:
     batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
     batch.layers |= LAKE_REFLECTION_SOURCES
   for pose: Transform3D in poses:
    _stamp_ground_cover(carpet,Vector2(pose.origin.x,pose.origin.z),pose.basis.y.length(),species==Plants.DRY_SEDGE)
 if floor_material is ShaderMaterial:
  carpet.generate_mipmaps()
  var bounds := LAKE_GROUND_COVER
  floor_material.set_shader_parameter("lake_plant_cover",ImageTexture.create_from_image(carpet))
  floor_material.set_shader_parameter("lake_plant_region",Vector4(bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y))

func _add_slope_plant(sectors: Dictionary, stones: Array[Rect2], planting: RandomNumberGenerator,
 point: Vector2, species: StringName) -> void:
 if not LAKE_GROUND_COVER.has_point(point) or lake_radius(point)<1.070 or trail_distance(point)<2.16:
  return
 if Creek.bank_distance(point)<1.66 or stones.any(func(bounds: Rect2) -> bool: return bounds.has_point(point)):
  return
 if litter_sites.any(func(tree: Dictionary) -> bool: return point.distance_squared_to(tree.point)<.47*.47):
  return
 var bed := terrain_pose(point)
 var minimum_up := .66 if species==Plants.DRY_SEDGE else .75
 if bed.origin.y<.36 or bed.basis.y.y<minimum_up:
  return
 var axes := Vector2i(((point-LAKE_GROUND_COVER.position)/25.0).floor())
 if not sectors.has(axes):
  sectors[axes] = {}
 if not sectors[axes].has(species):
  sectors[axes][species] = []
 var size := planting.randf_range(.66,1.38)*lerpf(.90,1.14,smoothstep(.82,.97,bed.basis.y.y))
 var embed := .012+(1.0-bed.basis.y.y)*.085
 sectors[axes][species].append(Plants.planting_pose(bed,planting.randf_range(0.0,TAU),size,embed))

func _stamp_ground_cover(image: Image, point: Vector2, size: float, sedge: bool) -> void:
 var step := LAKE_GROUND_COVER.size/float(GROUND_COVER_TEXELS)
 var center := (point-LAKE_GROUND_COVER.position)/step-Vector2.ONE*.5
 var reach := Vector2.ONE*((1.28 if sedge else 1.02)*size)/step
 var first := Vector2i((center-reach).floor()).max(Vector2i.ZERO)
 var last := Vector2i((center+reach).ceil()).min(Vector2i.ONE*(GROUND_COVER_TEXELS-1))
 for row in range(first.y,last.y+1):
  for column in range(first.x,last.x+1):
   var radial := ((Vector2(column,row)-center)/reach).length_squared()
   var coverage := (1.0-smoothstep(.12,1.0,radial))*(.86 if sedge else .64)
   if coverage>0.0:
    var prior := image.get_pixel(column,row).r
    image.set_pixel(column,row,Color(1.0-(1.0-prior)*(1.0-coverage),0.0,0.0))

func _creek_bank_plants(clusters: Dictionary) -> void:
 var planting := RandomNumberGenerator.new()
 planting.seed = 76193
 for patch in 23:
  var x := lerpf(20.6,33.8,float(patch)/22.0)+planting.randf_range(-.20,.20)
  var side := -1.0 if patch%2==0 else 1.0
  var offset := side*Creek.width(x)*planting.randf_range(1.03,1.45)
  var center := Vector2(x,Creek.center(x)+offset)
  for stem in planting.randi_range(2,4):
   var point := center+Vector2(planting.randf_range(-.27,.27),planting.randf_range(-.20,.20))
   var bed := terrain_pose(point)
   if bed.origin.y<Creek.grade(point.x)+.035 or bed.basis.y.y<.81:
    continue
   var species := Plants.SEDGE if stem%3!=1 else Plants.FERN
   var size := planting.randf_range(.43,.91)
   var embed := .014+(1.0-bed.basis.y.y)*.13
   clusters[species].append(Plants.planting_pose(bed,planting.randf_range(0.0,TAU),size,embed))

func _regional_understory(clusters: Dictionary) -> void:
 var woodland := {
  Plants.TRILLIUM:[Vector2(10.66,-5.38),Vector2(13.24,-8.15),Vector2(19.12,-3.44),Vector2(25.4,-6.82),
   Vector2(28.95,-17.24),Vector2(37.7,-8.68)],
  Plants.GINGER:[Vector2(12.39,-.16),Vector2(14.48,-7.28),Vector2(16.69,-10.40),Vector2(22.64,-6.34),
   Vector2(26.27,-16.2),Vector2(31.27,-10.4)],
  Plants.ASTER:[Vector2(10.26,.35),Vector2(17.35,-1.60),Vector2(21.13,-5.61),Vector2(29.7,-10.3),
   Vector2(33.11,-17.14),Vector2(39.05,-16.1)],
  Plants.STRAWBERRY:[Vector2(9.94,1.25),Vector2(12.8,-.48),Vector2(16.67,-1.88),Vector2(24.18,-7.92),
   Vector2(28.19,-9.75),Vector2(34.6,-12.65),Vector2(40.08,-14.51)],
  Plants.PARTRIDGEBERRY:[Vector2(11.45,-6.8),Vector2(15.74,-9.97),Vector2(20.45,-12.27),
   Vector2(24.52,-5.39),Vector2(27.6,-16.79),Vector2(32.3,-9.44),Vector2(40.16,-7.46)]
 }
 var banks := {
  Plants.SENSITIVE_FERN:[2.86,3.55,1.97,1.49,-2.29,-.34],
  Plants.JEWELWEED:[3.04,3.74,2.24,1.30,-2.47,-.57],
  Plants.DOGWOOD:[3.25,3.83,2.17,1.07,-2.68,-.42]
 }
 for species: StringName in banks:
  var damper: Array[Vector2] = []
  var elevation := .39 if species==Plants.DOGWOOD else .22
  for angle: float in banks[species]:
   damper.append(shore_height_point(LAKE_CENTER,shoreline_at(angle),elevation))
  for x: float in [29.8,31.1,32.4,33.55]:
   var side := 1.0 if species==Plants.SENSITIVE_FERN else -1.0
   var offset := side*Creek.width(x)*(1.38 if species==Plants.DOGWOOD else 1.19)
   damper.append(Vector2(x,Creek.center(x)+offset))
  woodland[species] = damper
 var shrub_sites := [Vector2(11.7,-5.65),Vector2(15.7,-.75),Vector2(24.3,-6.15),Vector2(29.3,-17.5),
  shoreline_at(3.51).lerp(LAKE_CENTER,-.07),shoreline_at(2.62).lerp(LAKE_CENTER,-.06)]
 for bank: Vector2 in [Vector2(21.17,1.87),Vector2(22.5,-1.85),Vector2(25.2,1.64),
   Vector2(28.35,-1.64),Vector2(31.03,1.85),Vector2(33.51,1.82)]:
  shrub_sites.append(_creek_bank_point(bank.x,bank.y))
 woodland[Plants.SPICEBUSH] = shrub_sites
 var trail_clearance := func(point: Vector2) -> float:
  return minf(trail_distance(point),2.04*Creek.bank_distance(point))
 var shrub_clearance := func(point: Vector2) -> float:
  if litter_sites.any(func(tree: Dictionary) -> bool: return point.distance_squared_to(tree.point)<.76*.76):
   return 0.0
  return trail_clearance.call(point)
 for species: StringName in Plants.COLONY_SPECIES:
  var clearance := shrub_clearance if species==Plants.SPICEBUSH else trail_clearance
  clusters[species].append_array(Plants.understory_colonies(
   species,woodland[species],terrain_pose,815321,clearance))

func _plant(batch: Array, support: Transform3D, size: float) -> void:
 batch.append(Plants.planting_pose(support,rng.randf_range(0,TAU),size,.012))

func shore_height_point(center: Vector2, bank: Vector2, elevation: float) -> Vector2:
 # Both basins rise toward the bank. Use the rendered terrain triangles at the waterline.
 var lower := .54
 var upper := 1.27
 for step in 14:
  var middle := (lower+upper)*.5
  if terrain_pose(center.lerp(bank,middle)).origin.y<elevation:
   lower = middle
  else:
   upper = middle
 return center.lerp(bank,(lower+upper)*.5)

func wetland_placements(large: bool) -> Dictionary:
 var planting := RandomNumberGenerator.new()
 planting.seed = 460917 if large else 653371
 var center := LAKE_CENTER if large else Vector2.ZERO
 var sites := LAKE_WETLANDS if large else POND_WETLANDS
 var layout := {Plants.CATTAIL:[],Plants.IRIS:[]}
 for site: Vector3 in sites:
  var bank: Vector2 = shoreline_at(site.x) if large else pond_shoreline_at.call(site.x)
  var normal := center.direction_to(bank)
  var tangent := normal.orthogonal()
  var phase := planting.randf_range(0.0,TAU)
  for species: StringName in layout:
   var cattail := species==Plants.CATTAIL
   var bed_height := -.142 if cattail else .110
   var lip := shore_height_point(center,bank,bed_height)
   var shift := .20*site.y*sin(site.x*4.7)
   if not cattail:
    lip += tangent*shift
   for sample in (19 if large else 13):
    var polar := Vector2.from_angle(phase+sample*2.39996)
    var radius := sqrt(planting.randf_range(.04,1.0))
    var offset := tangent*polar.x*radius*site.y+normal*polar.y*radius*site.z
    var size := planting.randf_range(.72,1.20)*(1.0-.12*radius)
    _add_wetland_shoot(layout[species],lip+offset,0.0,cattail,size,planting)
 if large:
  # The shallow creek shelves above the mouth support a few iris fans.
  for site: Vector2 in [Vector2(31.63,1),Vector2(33.22,-1)]:
   for sample in 13:
    var x := site.x+planting.randf_range(-.62,.62)
    var grade := Creek.grade(x)
    var shelf := Creek.bank_height_point(x,site.y,grade+.102,terrain_pose)
    shelf.y += planting.randf_range(-.10,.15)*site.y
    _add_wetland_shoot(layout[Plants.IRIS],shelf,grade,false,planting.randf_range(.63,.91),planting)
 return layout

func _add_wetland_shoot(shoots: Array, point: Vector2, level: float, cattail: bool,
 size: float, planting: RandomNumberGenerator) -> void:
 if trail_distance(point)<2.16 or point.distance_to(lily_landing_center)<LILY_LANDING_CLEARANCE+.42:
  return
 var bed := terrain_pose(point)
 var height := bed.origin.y-level
 var band := Vector2(-.31,-.046) if cattail else Vector2(.038,.261)
 if height<band.x or height>band.y or bed.basis.y.y<.76:
  return
 # Use the same water surface as swimming and aquatic wildlife.
 if is_finite(surface_water_at.call(point))!=cattail:
  return
 var gap := .205 if cattail else .222
 for existing: Transform3D in shoots:
  if point.distance_squared_to(Vector2(existing.origin.x,existing.origin.z))<gap*gap:
   return
 var pose := Plants.planting_pose(bed,planting.randf_range(0.0,TAU),size,.009)
 pose.origin.x = point.x
 pose.origin.z = point.y
 shoots.append(pose)

func _water_mesh_material(large: bool) -> ShaderMaterial:
 var center := Landforms.WATER_BOUNDS.get_center() if large else Vector2.ZERO
 var origin := to_global(Vector3(center.x,0.0,center.y))
 var material := Plants.material()
 material.set_shader_parameter("water_wave_origin",Vector2(origin.x,origin.z))
 material.set_shader_parameter("water_wave_scale",LAKE_WAVE_SCALE if large else 1.0)
 return material

func add_aquatic_plants(pond_bank: Callable, water_at: Callable, pond_reflection_layer: int,
                       lake: MeshInstance3D, pond_render_lift: float) -> void:
 var beds := Node3D.new()
 beds.name = "AquaticPlants"
 add_child(beds)
 var leaf_material := Plants.material()
 var emergent := Plants.material()
 emergent.set_shader_parameter("wind_strength",.080)
 var submerged := Plants.material()
 submerged.set_shader_parameter("underwater_current",true)
 submerged.set_shader_parameter("wind_strength",.077)
 var layout := aquatic_placements(pond_bank,water_at)
 var lake_plane := lake.mesh as PlaneMesh
 var grid_begin := Vector2(lake_plane.center_offset.x,lake_plane.center_offset.z)-lake_plane.size*.5
 var cell := lake_plane.size/Vector2(lake_plane.subdivide_width+1,lake_plane.subdivide_depth+1)
 var lake_wave_grid := Vector4(grid_begin.x,grid_begin.y,cell.x,cell.y)
 for pool_name: StringName in layout:
  var waterbody := Node3D.new()
  waterbody.name = pool_name
  beds.add_child(waterbody)
  var large := pool_name==&"WoodlandLake"
  var center := LAKE_CENTER if large else Vector2.ZERO
  var origin := to_global(Vector3(center.x,0.0,center.y))
  var wave_scale := LAKE_WAVE_SCALE if large else 1.0
  var surface_leaves := Plants.material()
  surface_leaves.set_shader_parameter("wind_strength",.052)
  surface_leaves.set_shader_parameter("water_wave_origin",Vector2(origin.x,origin.z))
  surface_leaves.set_shader_parameter("water_wave_scale",wave_scale)
  var marigold := surface_leaves.duplicate() as ShaderMaterial
  marigold.set_shader_parameter("underwater_current",true)
  marigold.set_shader_parameter("submerged_stem_depth",Plants.WATER_MARIGOLD_STEM_DEPTH)
  var floating := _water_mesh_material(large)
  floating.set_shader_parameter("water_surface_lift",lake.position.y if large else pond_render_lift)
  floating.set_shader_parameter("water_wave_grid",lake_wave_grid if large else Vector4.ZERO)
  floating.set_shader_parameter("wind_strength",0.0)
  floating.set_shader_parameter("free_floating",true)
  var celery := _water_mesh_material(large)
  for species: StringName in Plants.AQUATIC_SPECIES:
   var material: Material = leaf_material
   if species in Plants.SUBMERGED_HEIGHTS:
    material = submerged
   elif species==Plants.WATER_MARIGOLD:
    material = marigold
   elif species==Plants.CELERY:
    material = celery
   elif species in Plants.SURFACE_STEM_DEPTHS:
    material = surface_leaves
   elif species==Plants.DUCKWEED:
    material = floating
   elif species in Plants.EMERGENT_SPECIES:
    material = emergent
   for sample in Plants.planting_batches(species,layout[pool_name][species],material):
    var stand := _batch(waterbody,sample.label,sample.mesh,sample.poses,species)
    if species in Plants.EMERGENT_SPECIES or species==Plants.WATER_MARIGOLD:
     stand.layers |= LAKE_REFLECTION_SOURCES if large else pond_reflection_layer
     stand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 _lake_water_lilies(beds.get_node("WoodlandLake"),water_at)

static func _creek_bank_point(x: float, side: float) -> Vector2:
 return Vector2(x,Creek.center(x)+side*Creek.width(x))

func add_habitat_plant_beds(layout: Dictionary) -> Dictionary:
 var cover := Node3D.new()
 cover.name = "HabitatPlantBeds"
 add_child(cover)
 var leaves := Plants.material()
 leaves.set_shader_parameter("wind_strength",.067)
 var forage_leaves := Plants.material()
 forage_leaves.set_shader_parameter("wind_strength",.006)
 var flowers := {}
 var celery := _water_mesh_material(true)
 var mountain_leaves := Plants.material()
 var lake_origin := to_global(Vector3(Landforms.MOUNTAIN_LAKE.x,0.0,Landforms.MOUNTAIN_LAKE.y))
 mountain_leaves.set_shader_parameter("water_wave_origin",Vector2(lake_origin.x,lake_origin.z))
 mountain_leaves.set_shader_parameter("water_wave_scale",Landforms.MOUNTAIN_LAKE_WAVE)
 var watershield_leaves := mountain_leaves.duplicate() as ShaderMaterial
 var lake_size := Wilds.LAKE_RECT.size
 var cell := lake_size/Vector2(Wilds.LAKE_SUBDIVISIONS+Vector2i.ONE)
 watershield_leaves.set_shader_parameter("water_wave_grid",Vector4(-lake_size.x*.5,-lake_size.y*.5,cell.x,cell.y))
 for region: StringName in layout:
  var group := Node3D.new()
  group.name = region
  cover.add_child(group)
  for species: StringName in layout[region]:
   var forage := species in [Plants.ASTER,Plants.WHITE_ASTER,Plants.SMOOTH_ASTER,
    Plants.COMMON_MILKWEED,Plants.BUTTERFLY_WEED,Plants.BOG_BILBERRY,Plants.WILD_BERGAMOT]
   var grips := PackedVector3Array()
   var host := (region==&"ontario_barrier_bay" and species==Plants.PICKEREL) \
    or (region in [&"woodland_lakeshore",Landforms.RIDGE_LAKE] and species==Plants.BUR_REED)
   var centers := PackedVector3Array()
   var material := forage_leaves if forage or host else leaves
   if region==Landforms.RIDGE_LAKE:
    if species==Plants.SPATTERDOCK:
     material = mountain_leaves
    elif species==Plants.WATERSHIELD:
     material = watershield_leaves
   if species==Plants.CELERY:
    material = celery
   for batch in Plants.planting_batches(species,layout[region][species],material):
    var stand := _batch(group,batch.label,batch.mesh,batch.poses,species)
    if species==Plants.BUTTONBUSH:
     stand.layers |= LAKE_REFLECTION_SOURCES
     stand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
    if forage:
     for pose: Transform3D in batch.poses:
      for anchor: Vector3 in batch.mesh.get_meta("nectar",PackedVector3Array()):
       centers.append(pose*anchor)
    if host:
     for pose: Transform3D in batch.poses:
      for anchor: Vector3 in batch.mesh.get_meta("darner_grips",PackedVector3Array()):
       var grip := pose*anchor
       if region!=Landforms.RIDGE_LAKE or Landforms.MOUNTAIN_COVE_BOUNDS.has_point(Vector2(grip.x,grip.z)):
        grips.append(grip)
   if not centers.is_empty():
    if not flowers.has(region):flowers[region] = {}
    flowers[region][species] = centers
   if not grips.is_empty():darner_grips[region] = grips
 return flowers

func add_riparian_plants(water_at: Callable) -> void:
 var band := Node3D.new()
 band.name = "RiparianPlants"
 add_child(band)
 var layout := riparian_placements(water_at)
 var rush := Plants.material()
 rush.set_shader_parameter("wind_strength",.058)
 for plant in Plants.planting_batches(Plants.SCOURING_RUSH,layout[Plants.SCOURING_RUSH],rush):
  _batch(band,plant.label,plant.mesh,plant.poses,Plants.SCOURING_RUSH)

 var leaves := Plants.material()
 leaves.set_shader_parameter("wind_strength",.085)
 var planting := Plants.planting_batches(Plants.WATER_WILLOW,layout[Plants.WATER_WILLOW],leaves)
 var occupied := {}
 for target: Vector2 in [Vector2(26.8,1.0),Vector2(31.2,-1.0)]:
  var perch := _creek_leaf_perch(planting,target,water_at,occupied)
  if perch.is_empty():
   continue
  var batch_id: int = perch.batch
  var pose_id: int = perch.index
  occupied[Vector2i(batch_id,pose_id)] = true
  jewelwing_perches.append(perch.contact)
 var sheltered_leaves := Plants.material()
 sheltered_leaves.set_shader_parameter("wind_strength",0.0)
 for batch_id in planting.size():
  var batch: Dictionary = planting[batch_id]
  var exposed: Array[Transform3D] = []
  var sheltered: Array[Transform3D] = []
  for pose_id in batch.poses.size():
   var poses := sheltered if occupied.has(Vector2i(batch_id,pose_id)) else exposed
   poses.append(batch.poses[pose_id])
  _batch(band,batch.label,batch.mesh,exposed,Plants.WATER_WILLOW)
  if not sheltered.is_empty():
   # Keep these wind-sheltered leaves still so the insect's feet stay planted.
   var mesh: ArrayMesh = batch.mesh.duplicate()
   mesh.surface_set_material(0,sheltered_leaves)
   _batch(band,StringName(str(batch.label)+"_Sheltered"),mesh,sheltered,Plants.WATER_WILLOW)

func _creek_leaf_perch(planting: Array[Dictionary], target: Vector2, water_at: Callable,
 occupied: Dictionary) -> Dictionary:
 var destination := _creek_bank_point(target.x,target.y*.83)
 var closest := 1.65*1.65
 var best := {}
 for batch_id in planting.size():
  var batch: Dictionary = planting[batch_id]
  var leaves: Array[Transform3D] = batch.mesh.get_meta("leaf_perches",[])
  for pose_id in batch.poses.size():
   var pose: Transform3D = batch.poses[pose_id]
   if absf(pose.origin.x-target.x)>1.8 or occupied.has(Vector2i(batch_id,pose_id)):
    continue
   for leaf in leaves:
    var contact := (pose*leaf).orthonormalized()
    var point := Vector2(contact.origin.x,contact.origin.z)
    var distance := destination.distance_squared_to(point)
    if distance>=closest or (point.y-Creek.center(point.x))*target.y<0.0:
     continue
    var world := to_global(contact.origin)
    var height: float = world.y-water_at.call(world.x,world.z)
    if height<.065 or height>.42:
     continue
    closest = distance
    best = {"batch":batch_id,"index":pose_id,"contact":contact}
 return best

func riparian_placements(water_at: Callable) -> Dictionary:
 var planting := RandomNumberGenerator.new()
 planting.seed = 674815
 var layout: Dictionary = {Plants.SCOURING_RUSH:[],Plants.WATER_WILLOW:[]}
 var stones: Array[Vector2] = []
 for site: Vector4 in CREEK_STONES:
  stones.append(_creek_bank_point(site.x,site.y))
 # Uneven ribbons run lengthwise along the creek while its center stays open.
 var reaches := [Vector3(22.20,1.0,.73),Vector3(23.28,-1.0,.70),Vector3(26.94,1.0,1.38),
  Vector3(28.17,-1.0,.85),Vector3(31.62,-1.0,1.07),Vector3(32.94,1.0,1.12)]
 for site: Vector3 in reaches:
  var phase := planting.randf_range(0.0,TAU)
  for sample in 39:
   var extent := sqrt(planting.randf_range(.015,1.0))
   var direction := Vector2.from_angle(phase+sample*2.39996)
   var x := site.x+site.z*extent*direction.x
   var beside := site.y*(1.04+extent*direction.y*.47)
   var point := _creek_bank_point(x,beside)
   var grade := Creek.grade(x)
   if not stones.any(func(stone: Vector2) -> bool: return stone.distance_squared_to(point)<.40*.40):
    _riparian_plant(layout,point,grade,water_at,planting)
   if sample%2==0:
    var water_depth := .12+.053*direction.y
    var shoal := Creek.bank_height_point(x,site.y,grade-water_depth,terrain_pose)
    if not stones.any(func(stone: Vector2) -> bool: return stone.distance_squared_to(shoal)<.32*.32):
     _riparian_plant(layout,shoal,grade,water_at,planting)
 # Shorter colonies fill shelves in sheltered coves. Exposed stretches stay open.
 for angle: float in [2.83,2.40,1.70,-2.24,-.56]:
  var bank := shoreline_at(angle)
  var normal := LAKE_CENTER.direction_to(bank)
  var tangent := normal.orthogonal()
  var waterline := shore_height_point(LAKE_CENTER,bank,0.0)
  var phase := planting.randf_range(0.0,TAU)
  for sample in 39:
   var direction := Vector2.from_angle(phase+sample*2.39996)
   var extent := sqrt(planting.randf_range(.022,1.0))
   var offset := tangent*(direction.x*extent*1.58)+normal*(direction.y*extent*.70)
   _riparian_plant(layout,waterline+offset,0.0,water_at,planting)
 return layout

func _riparian_plant(layout: Dictionary, point: Vector2, surface: float, water_at: Callable,
 planting: RandomNumberGenerator) -> void:
 if trail_distance(point)<2.04:
  return
 var bed := terrain_pose(point)
 var height_above_water := bed.origin.y-surface
 var species := Plants.SCOURING_RUSH
 if height_above_water<-.028 and height_above_water>-.28:
  var world := to_global(bed.origin)
  if bed.basis.y.y<.69 or not is_finite(water_at.call(world.x,world.z)):
   return
  species = Plants.WATER_WILLOW
 elif bed.basis.y.y<.78 or height_above_water<.043 or height_above_water>.43:
  return
 var stem_gap := .165 if species==Plants.SCOURING_RUSH else .151
 for neighbor: Transform3D in layout[species]:
  var base := Vector2(neighbor.origin.x,neighbor.origin.z)
  if point.distance_squared_to(base)<stem_gap*stem_gap:
   return
 var size := planting.randf_range(.66,1.21)
 var yaw := planting.randf_range(0.0,TAU)
 layout[species].append(Plants.planting_pose(bed,yaw,size,.008))

func _lake_water_lilies(lake: Node3D, water_at: Callable) -> void:
 var leaf_material := WaterLily.leaf_material()
 var flower_material := WaterLily.flower_material()
 var leaves: Array[ArrayMesh] = []
 for variant in 3:
  var mesh := WaterLily.leaf(variant)
  mesh.surface_set_material(0,leaf_material)
  leaves.append(mesh)
 var flower := WaterLily.blossom()
 flower.surface_set_material(0,flower_material)
 var beds := Node3D.new()
 beds.name = "WaterLilyBeds"
 lake.add_child(beds)
 var layout := lake_lily_placements(water_at)
 for label: StringName in layout:
  var plants: Dictionary = layout[label]
  if plants.shoots.is_empty():
   continue
  var bed := Node3D.new()
  bed.name = label
  beds.add_child(bed)
  var pads: Array[Transform3D] = plants.pads
  for variant in leaves.size():
   var batch: Array[Transform3D] = []
   for index in range(variant,pads.size(),leaves.size()):
    batch.append(pads[index])
   _batch(bed,StringName("Pads%d" % (variant+1)),leaves[variant],batch,WaterLily.SPECIES)
  _batch(bed,&"Flowers",flower,plants.flowers,WaterLily.SPECIES)
  var stalks := MeshInstance3D.new()
  stalks.name = "RootedStalks"
  stalks.mesh = WaterLily.rooted_stalks(plants.shoots)
  stalks.material_override = flower_material
  stalks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  bed.add_child(stalks)

func lake_lily_placements(water_at: Callable) -> Dictionary:
 var layout := {}
 var seed_source := RandomNumberGenerator.new()
 seed_source.seed = 1749071
 for cove: Array in LILY_COVES:
  var pads: Array[Transform3D] = []
  var flowers: Array[Transform3D] = []
  var shoots: Array[Dictionary] = []
  var occupied: Array[Vector3] = []
  var count: int = cove[2]
  for cluster in count:
   var angle: float = cove[1]+(float(cluster)-(count-1)*.5)*.028+seed_source.randf_range(-.011,.011)
   var depth := seed_source.randf_range(.44,.92)
   var at := shore_height_point(LAKE_CENTER,shoreline_at(angle),-depth)
   var bottom := terrain_pose(at).origin
   if bottom.y>-.30 or bottom.y<-1.17:
    continue
   var root := bottom-Vector3.UP*.012
   var phase := seed_source.randf_range(0,TAU)
   if cluster%3!=2:
    var scale := seed_source.randf_range(.84,1.19)
    var height := seed_source.randf_range(.033,.052)
    for attempt in 4:
     var heading := phase+.7+float(attempt)*2.39996
     var flower_point := at+Vector2.from_angle(heading)*seed_source.randf_range(.36,.74)
     var level := _lily_surface(flower_point,scale*.092,occupied,water_at)
     if not is_finite(level):
      continue
     var tip := Vector3(flower_point.x,level+height,flower_point.y)
     var basis := Basis(Vector3.UP,heading).scaled_local(Vector3.ONE*scale)
     flowers.append(Transform3D(basis,tip))
     shoots.append({"root":root,"tip":tip})
     occupied.append(Vector3(flower_point.x,scale*.092,flower_point.y))
     break
   for leaf in seed_source.randi_range(5,8):
    var spread := seed_source.randf_range(.14,.83)
    var point := at+Vector2.from_angle(phase+leaf*2.39996)*spread
    var radius := seed_source.randf_range(.092,.173)
    var level := _lily_surface(point,radius*1.04,occupied,water_at)
    if is_finite(level):
     var y := level+seed_source.randf_range(.015,.023)
     var place := Vector3(point.x,y,point.y)
     var basis := Basis(Vector3.UP,seed_source.randf_range(0,TAU)).scaled_local(Vector3(radius,1,radius))
     pads.append(Transform3D(basis,place))
     shoots.append({"root":root,"tip":place+Vector3.UP*.002})
     occupied.append(Vector3(point.x,radius,point.y))
  layout[cove[0]] = {"pads":pads,"flowers":flowers,"shoots":shoots}
 return layout

func _lily_surface(point: Vector2, radius: float, occupied: Array[Vector3], water_at: Callable) -> float:
 if lake_radius(point)<=LAKE_LILY_INNER_EDGE:
  return -INF
 for nearby in occupied:
  if point.distance_to(Vector2(nearby.x,nearby.z))<radius+nearby.y-.03:
   return -INF
 var world := to_global(Vector3(point.x,0,point.y))
 var level: float = water_at.call(world.x,world.z)-global_position.y
 if not is_finite(level):
  return -INF
 # Reject a leaf if its edge would cross the shallows onto dry ground.
 for index in 8:
  var rim := point+Vector2.from_angle(index*TAU/8)*radius
  var edge := to_global(Vector3(rim.x,0,rim.y))
  var surface: float = water_at.call(edge.x,edge.z)-global_position.y
  if not is_finite(surface) or terrain_pose(rim).origin.y>surface-.035:
   return -INF
 return level

func aquatic_placements(pond_bank: Callable, water_at: Callable) -> Dictionary:
 var layout := {}
 var seeding := RandomNumberGenerator.new()
 seeding.seed = 204917
 var arrow_seeding := RandomNumberGenerator.new()
 arrow_seeding.seed = 139537
 for large: bool in [false,true]:
  var center := LAKE_CENTER if large else Vector2.ZERO
  var waterbody := {}
  for species: StringName in Plants.AQUATIC_DEPTHS:
   var index := Plants.AQUATIC_SPECIES.find(species)
   var seed_source := arrow_seeding if species==Plants.ARROWHEAD else seeding
   var transforms: Array[Transform3D] = []
   var preferred_depth: float = Plants.AQUATIC_DEPTHS[species]
   var clumps := 17 if large else 6
   if species==Plants.ARROWHEAD:
    clumps = 10 if large else 5
   for group in clumps:
    var angle := index*.42+group*TAU/clumps
    var bank: Vector2 = shoreline_at(angle) if large else pond_bank.call(angle)
    var at := shore_height_point(center,bank,-preferred_depth)
    for sample in (4 if large else 3):
     var point := at+Vector2.from_angle(seed_source.randf_range(0.0,TAU))*seed_source.randf_range(.035,.55 if large else .18)
     var foot := terrain_pose(point).origin
     var world_point := to_global(foot)
     var surface: float = water_at.call(world_point.x,world_point.z)-global_position.y
     var depth := surface-foot.y
     var tolerance := .23 if species==Plants.CELERY else .17
     if not is_finite(depth) or depth<.025 or absf(depth-preferred_depth)>tolerance:
      continue
     var size := seed_source.randf_range(.67,1.23)
     var yaw := seed_source.randf_range(0.0,TAU)
     var clearance := LILY_LANDING_CLEARANCE
     if species==Plants.CELERY:
      clearance += float(Plants.SHORE_PLANT_RADII[species])*size
     if not large and point.distance_squared_to(lily_landing_center)<clearance*clearance:
      continue
     var pose := Plants.wild_celery_pose(foot,surface,yaw,size) if species==Plants.CELERY \
      else Transform3D(Basis(Vector3.UP,yaw).scaled_local(Vector3.ONE*size),foot)
     transforms.append(pose)
   waterbody[species] = transforms
  waterbody[Plants.SPATTERDOCK] = _spatterdock_placements(center,pond_bank,water_at,large)
  waterbody[Plants.DUCKWEED] = _duckweed_placements(center,pond_bank,water_at,large)
  _regional_aquatic_placements(waterbody,center,pond_bank,water_at,large)
  layout[&"WoodlandLake" if large else &"SmallPond"] = waterbody
 return layout

func _spatterdock_placements(center: Vector2, pond_bank: Callable, water_at: Callable,
 large: bool) -> Array[Transform3D]:
 var plants: Array[Transform3D] = []
 var occupied := PackedVector2Array()
 var seeding := RandomNumberGenerator.new()
 seeding.seed = 712039 if large else 379518
 var angles := LAKE_SPATTERDOCK_COVES if large else POND_SPATTERDOCK_COVES
 for angle: float in angles:
  var bank: Vector2 = shoreline_at(angle) if large else pond_bank.call(angle)
  var normal := center.direction_to(bank)
  var tangent := normal.orthogonal()
  var at := shore_height_point(center,bank,-.59)
  var phase := seeding.randf_range(0.0,TAU)
  for sample in (13 if large else 8):
   var turn := Vector2.from_angle(phase+sample*2.39996)
   var reach := sqrt(seeding.randf_range(.06,1.0))
   var point := at+reach*(tangent*turn.x*(1.27 if large else .48)+normal*turn.y*.36)
   var bed := terrain_pose(point).origin
   var target := to_global(bed)
   var level: float = water_at.call(target.x,target.z)-global_position.y
   var depth := level-bed.y
   var size := seeding.randf_range(.74,1.18)
   var footprint := float(Plants.SHORE_PLANT_RADII[Plants.SPATTERDOCK])*size
   if not is_finite(depth) or depth<.38 or depth>.89:
    continue
   if not _shore_plant_room(point,footprint,occupied,large) or not _water_plant_rim(point,footprint,water_at,.052):
    continue
   var shape := Vector3(size,depth/Plants.SPATTERDOCK_STEM_DEPTH,size)
   var basis := Basis(Vector3.UP,seeding.randf_range(0.0,TAU)).scaled_local(shape)
   plants.append(Transform3D(basis,Vector3(point.x,level,point.y)))
   occupied.append(point)
 return plants

func _regional_aquatic_placements(waterbody: Dictionary, center: Vector2, pond_bank: Callable,
                                   water_at: Callable, large: bool) -> void:
 var planting_rng := RandomNumberGenerator.new()
 planting_rng.seed = 627139 if large else 310413
 var occupied_surface := PackedVector2Array()
 for species: StringName in Plants.REGIONAL_AQUATIC_SPECIES+Plants.EMERGENT_SPECIES+[Plants.WATER_MARIGOLD]:
  var profile: Dictionary = REGIONAL_AQUATIC_BEDS[species]
  var angles: Array = profile.lake if large else profile.pond
  var target_depth: float = profile.depths.y if large else profile.depths.x
  var spread := .44 if large else .25
  var transforms: Array[Transform3D] = []
  var occupied_bed := PackedVector2Array()
  var footprint: float = Plants.SHORE_PLANT_RADII.get(species,0.0)
  var submerged := species in Plants.SUBMERGED_HEIGHTS
  var emergent := species in Plants.EMERGENT_SPECIES or species==Plants.WATER_MARIGOLD
  var patch_size := (10 if large else 8) if submerged else (7 if large else 5)
  for angle: float in angles:
   var spacing := (0.016 if large else 0.087)*(.83+.23*sin(angle*2.6))
   for sample in patch_size:
    var offset := (sample-(patch_size-1)*.5)*spacing
    var heading := angle+offset+planting_rng.randf_range(-.016,.016)
    var bank: Vector2 = shoreline_at(heading) if large else pond_bank.call(heading)
    var preferred := target_depth+planting_rng.randf_range(-.076,.076)
    var point := shore_height_point(center,bank,-preferred)
    point += Vector2.from_angle(planting_rng.randf_range(0.0,TAU))*planting_rng.randf_range(.015,spread)
    var foot := terrain_pose(point).origin
    var global_point := to_global(foot)
    var surface: float = water_at.call(global_point.x,global_point.z)-global_position.y
    var depth := surface-foot.y
    var spread_position := absf(sample-(patch_size-1)*.5)/((patch_size-1)*.5)
    var size := planting_rng.randf_range(.80,1.20)*lerpf(1.0,.88,spread_position)
    if not is_finite(depth) or absf(depth-target_depth)>float(profile.depth_range):
     continue
    if emergent and large and (trail_distance(point)<2.15 or Creek.bank_distance(point)<1.45):
     continue
    var shape := Vector3.ONE*size
    if submerged:
     var coontail := species==Plants.COONTAIL
     var radius := (Plants.COONTAIL_RADIUS if coontail else .19)*size
     if not _plant_spacing(point,radius,occupied_bed):
      continue
     var lift := _coontail_lift(point,foot.y,radius,planting_rng.randf_range(.0,.077)) if coontail else 0.0
     if lift>.39 or depth<lift+.19:
      continue
     foot.y += lift
     shape.y = minf(size,(depth-lift-.085)/float(Plants.SUBMERGED_HEIGHTS[species]))
     occupied_bed.append(point)
    else:
     if depth<.041 or not _shore_plant_room(point,footprint*size,occupied_surface,large):
      continue
     if species in Plants.SURFACE_STEM_DEPTHS:
      if depth<.22 or not _water_plant_rim(point,footprint*size,water_at,.031):
       continue
      foot.y = surface
      shape.y = depth/float(Plants.SURFACE_STEM_DEPTHS[species])
     occupied_surface.append(point)
    var basis := Basis(Vector3.UP,planting_rng.randf_range(0.0,TAU)).scaled_local(shape)
    transforms.append(Transform3D(basis,foot))
  waterbody[species] = transforms

func _coontail_lift(point: Vector2, bed_height: float, radius: float, extra: float) -> float:
 var crest := bed_height
 for edge in 8:
  var rim := point+Vector2.from_angle(edge*TAU/8)*radius
  crest = maxf(crest,terrain_pose(rim).origin.y)
 return maxf(Plants.COONTAIL_BED_CLEARANCE,crest-bed_height+.072)+extra

func _shore_plant_room(point: Vector2, footprint: float, occupied: PackedVector2Array, large: bool) -> bool:
 if not large and point.distance_to(lily_landing_center)<LILY_LANDING_CLEARANCE+footprint:
  return false
 return _plant_spacing(point,footprint,occupied)

static func _plant_spacing(point: Vector2, footprint: float, occupied: PackedVector2Array) -> bool:
 for at: Vector2 in occupied:
  if point.distance_squared_to(at)<footprint*footprint*.67:
   return false
 return true

func _water_plant_rim(point: Vector2, radius: float, water_at: Callable, clearance: float) -> bool:
 # The whole floating leaf or flower cluster needs water under it.
 for edge in 8:
  var rim := point+Vector2.from_angle(edge*TAU/8)*radius
  var world := to_global(Vector3(rim.x,0.0,rim.y))
  var level: float = water_at.call(world.x,world.z)-global_position.y
  if not is_finite(level) or level-terrain_pose(rim).origin.y<clearance:
   return false
 return true

func _duckweed_placements(center: Vector2, pond_bank: Callable, water_at: Callable, large: bool) -> Array[Transform3D]:
 var layouts: Array[Transform3D] = []
 var occupied := PackedVector2Array()
 var seeds := RandomNumberGenerator.new()
 seeds.seed = 980459 if large else 171143
 var coves := [2.43,3.48,4.70,5.82] if large else [.76,2.56,4.04]
 for angle: float in coves:
  var bank: Vector2 = shoreline_at(angle) if large else pond_bank.call(angle)
  var normal := center.direction_to(bank)
  var tangent := normal.orthogonal()
  var center_of_raft := shore_height_point(center,bank,-seeds.randf_range(.17,.24))
  var phase := seeds.randf_range(0.0,TAU)
  for patch in (12 if large else 10):
   var direction := Vector2.from_angle(phase+patch*2.39996)
   var reach := sqrt(seeds.randf_range(.04,1.0))
   var at := center_of_raft+reach*(tangent*direction.x*(.74 if large else .46)+normal*direction.y*.21)
   var size := seeds.randf_range(.68,1.25)
   var footprint := Plants.DUCKWEED_PATCH_RADIUS*size
   var world := to_global(Vector3(at.x,0.0,at.y))
   var level: float = water_at.call(world.x,world.z)-global_position.y
   if not is_finite(level) or not _shore_plant_room(at,footprint,occupied,large):
    continue
   if _water_plant_rim(at,footprint,water_at,.063):
    var azimuth := normal.angle()+PI*.5+seeds.randf_range(-.45,.45)
    var pose := Basis(Vector3.UP,-azimuth).scaled_local(Vector3(size,1,size))
    layouts.append(Transform3D(pose,Vector3(at.x,level,at.y)))
    occupied.append(at)
 return layouts

func _wayposts() -> void:
 var route_signs := Node3D.new()
 route_signs.name = "HabitatWayposts"
 add_child(route_signs)
 var timber := _material(Color("#4a3120"))
 for id: StringName in Trails.WAYPOSTS:
  var layout: Array = Trails.WAYPOSTS[id]
  var post := Waypost.build(layout[0],layout[2],timber)
  post.name = id
  post.position = terrain_pose(layout[1]).origin
  route_signs.add_child(post)

func _add_sign(point: Vector2, words: String) -> void:
 var signpost := Node3D.new()
 signpost.position = terrain_pose(point).origin
 signpost.rotation.y = -.34
 add_child(signpost)
 var wood := _material(Color(.22, .13, .07))
 var post := BoxMesh.new()
 post.size = Vector3(.09, 1.0, .09)
 var stake := MeshInstance3D.new()
 stake.mesh = post
 stake.material_override = wood
 stake.position.y = .49
 signpost.add_child(stake)
 var label := Label3D.new()
 label.text = words
 label.font_size = 42
 label.outline_size = 15
 label.pixel_size = .0034
 label.position = Vector3(0, 1.12, .085)
 label.modulate = Color(.96, .88, .66)
 label.outline_modulate = Color(.13, .081, .047)
 label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
 signpost.add_child(label)

func _material(color: Color) -> StandardMaterial3D:
 var material := StandardMaterial3D.new()
 material.albedo_color = color
 return material
