extends Node3D

const LakeWildlife = preload("res://scripts/lake_wildlife.gd")
const Trees = preload("res://scripts/woodland_trees.gd")
const Forms = preload("res://scripts/woodland_forms.gd")
const Plants = preload("res://scripts/woodland_plants.gd")
const WaterLily = preload("res://scripts/woodland_water_lily.gd")
const Stone = preload("res://scripts/woodland_stone.gd")
const Creek = preload("res://scripts/woodland_creek.gd")
const GroundCover = preload("res://scripts/woodland_ground_cover.gd")
const FieldGuide = preload("res://scripts/woodland_field_guide.gd")
const Deadwood = preload("res://scripts/woodland_deadwood.gd")
const WoodlandFungi = preload("res://scripts/woodland_fungi.gd")
const Landforms = preload("res://scripts/woodland_landforms.gd")
const PLAY_HALF := 210.0
const TILE_SIZE := 36.0
const TILE_HALF := TILE_SIZE / 2.0
const STEPS := 16
const CLEARING_STEPS := 128
const STEP := TILE_SIZE / STEPS
const LAKE_CENTER := Vector2(62, -22)
const LAKE_RADII := Vector2(29, 24)
const LAKE_EXTENT := LAKE_RADII * 1.16
const LAKE_REFLECTION_SOURCES := 1 << 15
const LAKE_DEPTH := 7.12
const LILY_LANDING_CLEARANCE := .64
const LAKE_LILY_INNER_EDGE := .80
const LILY_COVES := [
 [&"WestInlet",3.16,8], [&"NorthBay",4.44,7], [&"EastCove",5.76,8],
 [&"SouthShallows",1.15,7], [&"SouthwestBend",2.19,6]
]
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
  "depths":Vector2(.93,1.43),"depth_range":.27}
}
const OAK_POINT := Vector2(24, -12.7)
const TRAIL := [Vector2(7, 0), Vector2(17, -5), Vector2(22, -9.5), Vector2(29, -13.5), Vector2(33.7, -18.2)]
const CREEK_STONES := [Vector2(20.8,.86),Vector2(22.35,-.93),Vector2(24.95,.92),Vector2(25.52,-.66),
 Vector2(28.5,1.03),Vector2(29.63,.67),Vector2(30.16,-.85),Vector2(32.37,1.03),Vector2(34.16,-.78)]

var ground_at: Callable
var pond_shoreline_at: Callable
var ridge_spruce_perches: Array[Transform3D] = []
var ridge_scree: Array[Transform3D] = []
var lily_landing_center := Vector2.INF
var field_guide: FieldGuide
var fungi: WoodlandFungi
var floor_material: Material
var canopy_material: Material
var bark_color: Texture2D
var bark_normal: Texture2D
var bark_moss: Texture2D
var deadwood_bark: Material
var rng := RandomNumberGenerator.new()
var litter_sites: Array[Dictionary] = []
var ridge_litter_sites: Array[Dictionary] = []
var lake_wildlife: LakeWildlife
var wildlife_habitats: RefCounted
var darner_grips := {}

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
 if Rect2(4,-23,37,28).has_point(point):
  relief *= lerpf(.63,1.0,smoothstep(1.0,8.0,trail_distance(point)))
 dry += relief*landform
 if basin<1.12:
  var bed := -6.4*(1.0-smoothstep(.14,.84,basin))-.72*(1.0-smoothstep(.73,1.06,basin))
  dry = lerpf(bed,dry,smoothstep(.94,1.10,basin))
 dry = Landforms.mountain_height(point,dry)
 dry = Landforms.coast_height(point,dry)
 return Creek.carve(point,dry)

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
 var distance := INF
 for index in range(1, TRAIL.size()):
  var nearest := Geometry2D.get_closest_point_to_segment(point, TRAIL[index - 1], TRAIL[index])
  distance = minf(distance, point.distance_squared_to(nearest))
 return sqrt(distance)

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
 _rocks()
 _regional_rock_fields()
 _creek()
 _understory()
 _regional_plants()
 _backshore_plants()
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
 _add_sign(Vector2(5.4, 1.9), "Great Oak  •  Woodland Lake\nNortheast  ↗")
 _add_sign(Vector2(22.5, -8.2), "Great Oak  •  Woodland Lake\nFollow the shore trail  →")
 _regional_landmarks()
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
 if area.intersects(Creek.REACH):
  return 80
 if area.intersects(Landforms.MOUNTAIN_BOUNDS) or area.intersects(Landforms.BAY_BOUNDS) or area.intersects(Landforms.BACKSHORE_BOUNDS):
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
 var sediment := PackedVector2Array()
 var indices := PackedInt32Array()
 var creek_tile := Rect2(corner,Vector2.ONE*TILE_SIZE).intersects(Creek.REACH)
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
   if creek_tile:
    sediment.append(Vector2(Creek.sediment(point,elevation),0.0))
   if use_fallback:
    var variation := .5+.5*sin(point.x*.413)*cos(point.y*.347)
    var grass := Color(.24,.35,.17).lerp(Color(.53,.62,.37),variation)
    var bank := Color(.38,.27,.16)
    var color := bank.lerp(grass,smoothstep(.08,.62,elevation))
    if Rect2(4,-22,36,26).has_point(point):
     color = color.lerp(bank,1.0-smoothstep(.60,1.8,trail_distance(point)))
    color = color.lerp(Color(.66,.59,.43),Landforms.sand_cover(point))
    color = color.lerp(Color(.42,.43,.40),Landforms.mountain_weight(point)*smoothstep(15.0,31.0,elevation))
    color = color.lerp(bank,Landforms.trail_cover(point))
    colors.append(color)
   else:
    colors.append(Color(Landforms.mountain_weight(point),Landforms.sand_cover(point),
     Landforms.trail_cover(point),Landforms.backshore_cover(point)))
   if row < steps and column < steps:
    var a := row * side + column
    indices.append_array(PackedInt32Array([a, a + 1, a + side, a + 1, a + side + 1, a + side]))
 var arrays := []
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX] = vertices
 arrays[Mesh.ARRAY_NORMAL] = normals
 arrays[Mesh.ARRAY_COLOR] = colors
 arrays[Mesh.ARRAY_TEX_UV] = uvs
 if creek_tile:
  arrays[Mesh.ARRAY_TEX_UV2] = sediment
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
 var trailside := _trail_groves(grove,detailed_meshes,roots)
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
    if Creek.bank_distance(point)<1.42:
     continue
    if Landforms.mountain_contains(point) or Landforms.backshore_contains(point) or Landforms.trail_cover(point)>.14:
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
   for species: StringName in Trees.SPECIES:
    _batch(tall_forest,species,meshes[species],batches[species])
    if detailed:
     _tree_roots(roots,species,batches[species])
 _mountain_groves(grove,detailed_meshes,simple_meshes,roots)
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
 for row in 22:
  for column in 22:
   var point := Landforms.MOUNTAIN_CENTER+6.1*Vector2(column-10.5,row-10.5)
   point += Vector2(rng.randf_range(-2.9,2.9),rng.randf_range(-2.9,2.9))
   if not Landforms.mountain_contains(point) or Landforms.trail_cover(point)>.09:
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
    placement.basis = placement.basis.scaled_local(Vector3(.82,rng.randf_range(.19,.38),.72))
    young_fir.append(placement)
   elif species==Trees.SPRUCE and Landforms.ridge_trail_distance(point)<7.0:
    spruce_trailside.append(placement)
   else:
    grove[species].append(placement)
 _ridge_regrowth(grove,spruce_trailside,fir_regrowth)
 for placement in spruce_trailside:
  var perch: Transform3D = placement*Trees.SPRUCE_PERCH
  var perch_point := Vector2(perch.origin.x,perch.origin.z)
  var floor := terrain_pose(perch_point).origin.y
  if Landforms.ridge_habitat(floor)==Landforms.RIDGE_CONIFERS and perch.origin.y-floor>.65:
   perch_choices.append(perch)
 for index in range(0,spruce_trailside.size(),3):
  var base := spruce_trailside[index].origin
  ridge_litter_sites.append({"point":Vector2(base.x,base.z),"species":Trees.SPRUCE,"spread":1.32})
 for species: StringName in grove:
  _batch(mountain,species,simple[species],grove[species])
 _batch(mountain,&"TrailsideRedSpruce",detailed[Trees.SPRUCE],spruce_trailside,Trees.SPRUCE)
 _batch(mountain,&"SpruceFirRegrowth",detailed[Trees.FIR],fir_regrowth,Trees.FIR)
 _batch(mountain,&"WindStuntedFir",detailed[Trees.FIR],young_fir,Trees.FIR)
 _tree_roots(roots,Trees.SPRUCE,spruce_trailside)
 _tree_roots(roots,Trees.FIR,fir_regrowth)
 for site: Vector2 in [Vector2(-150.5,-168.0),Vector2(-163.5,-151.2)]:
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

func _ridge_regrowth(grove: Dictionary, spruce: Array[Transform3D], fir: Array[Transform3D]) -> void:
 var occupied: Array[Vector2] = []
 for pose: Transform3D in grove[Trees.SPRUCE]+grove[Trees.FIR]+spruce:
  occupied.append(Vector2(pose.origin.x,pose.origin.z))
 for center: Vector2 in [Vector2(-147.9,-163.0),Vector2(-157.4,-155.1),Vector2(-165.6,-153.0)]:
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
  Trees.SYCAMORE:sycamores
 },roots)
 rng.state = landscape_seed
 return trailside

func _dune_cottonwoods(trailside: Node3D, crown: ArrayMesh, roots: Dictionary[StringName, SurfaceTool]) -> void:
 # Pairs are metres along the shore and inland from the lake-facing waterline.
 var mature_sites := [Vector2(115.3,8.5),Vector2(120.8,9.6),Vector2(125.5,8.6),Vector2(130.4,7.8),
  Vector2(187.9,9.2),Vector2(195.1,9.8),Vector2(202.7,9.4),Vector2(211.5,10.1)]
 var sapling_sites := [Vector2(113.5,6.4),Vector2(117.7,6.3),Vector2(122.5,6.7),Vector2(127.4,6.3),
  Vector2(130.4,5.8),Vector2(186.1,6.0),Vector2(192.3,6.8),Vector2(199.4,6.6),
  Vector2(206.0,6.0),Vector2(214.1,6.8)]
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
 _add_sign(Vector2(-7.4,-3.1),"Adirondack Ridge\nFollow the northwest trail")
 _add_sign(Vector2(-133,-145),"Adirondack Ridge\nSwitchbacks to the overlook")
 _add_sign(Landforms.OVERLOOK+Vector2(-1.3,.45),"Adirondack Ridge\nBedrock overlook")
 _add_sign(Vector2(15.5,-3.3),"Barrier Bay\nTake the trail around the south shore")
 _add_sign(Vector2(42,2.2),"Lake Ontario Shore\nFollow the trail east to Barrier Bay")
 _add_sign(Vector2(108.3,5.0),"Backshore meadow\nWatch for the northern harrier")
 _add_sign(Vector2(118.7,.5),"Barrier Bay\nSand beach  •  Lake Ontario")
 _add_sign(Vector2(132.0,-13.0),"Quiet shore\nWatch for piping plovers from the dunes")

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
 _summit_pockets(group,slab.get_aabb())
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
  if center.distance_to(Landforms.OVERLOOK)>19.0 or terrain_pose(center).origin.y<Landforms.LEDGE_HEIGHT:
   continue
  var species := Plants.MOUNTAIN_SANDWORT if beds[Plants.MOUNTAIN_SANDWORT].size()<=beds[Plants.TOOTHED_CINQUEFOIL].size() \
   else Plants.TOOTHED_CINQUEFOIL
  if beds[species].size()>=34:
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
   if place.origin.y>-.12 and Creek.bank_distance(point)>1.40:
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
 var foot := support.origin-Vector3.UP*embed
 return Transform3D((roots*yaw).scaled_local(scale),foot)

func _batch(parent: Node3D, label: StringName, mesh: Mesh, transforms: Array, species: StringName = &"") -> void:
 if transforms.is_empty():
  return
 var batch := MultiMesh.new()
 batch.transform_format = MultiMesh.TRANSFORM_3D
 batch.mesh = mesh
 batch.instance_count = transforms.size()
 for index in transforms.size():
  batch.set_instance_transform(index, transforms[index])
 var instance := MultiMeshInstance3D.new()
 instance.name = label
 instance.multimesh = batch
 instance.extra_cull_margin = .20
 instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var taxon := label if species.is_empty() else species
 if taxon in Trees.SPECIES:
  instance.layers |= LAKE_REFLECTION_SOURCES
 parent.add_child(instance)
 if field_guide and FieldGuide.PLANT_NAMES.has(taxon):
  field_guide.add_batch(taxon,transforms,mesh.get_aabb(),taxon in Trees.SPECIES)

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
   "base":.190,"tip":.104,"decay":.84,"moss":.42}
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
  if fungi:
   var profile := Vector4(length,site.base,site.tip,decay)
   match index:
    0:
     fungi.mount(log,profile,wood_seed,WoodlandFungi.OYSTER,.56,.38)
    1:
     fungi.mount(log,profile,wood_seed,WoodlandFungi.TURKEY_TAIL,.34,.56)
     fungi.mount(log,profile,wood_seed,WoodlandFungi.PUFFBALL,.69,PI*.5)
    2:
     fungi.mount(log,profile,wood_seed,WoodlandFungi.OYSTER,.64,.47)
 return paths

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
 _rock_outcrops(chips,fragments)
 var skirts := Node3D.new()
 skirts.name = "LakeRockFragments"
 add_child(skirts)
 for kind in Stone.NAMES.size():
  var chip := Stone.rock_mesh(kind,19.34+kind*3.51,2)
  chip.surface_set_material(0,Stone.material(kind,.20,-100.0,global_position.y))
  _batch(skirts,Stone.NAMES[kind],chip,chips[kind])

func _rock_outcrops(chips: Array[Array], fragments: RandomNumberGenerator) -> void:
 var outcrops := Node3D.new()
 outcrops.name = "LakesideOutcrops"
 add_child(outcrops)
 # Align each group of shelves roughly along a contour on the exposed slope.
 var sites := [Vector4(47.8,-49.35,2.45,2),Vector4(57.2,-51.65,2.8,2),
  Vector4(85.4,-41.25,1.9,1),Vector4(95.6,-27.75,2.35,1)]
 for index in sites.size():
  var site: Vector4 = sites[index]
  var point := Vector2(site.x,site.y)
  var normal := terrain_pose(point).basis.y
  var downslope := Vector2(normal.x,normal.z).normalized()
  var strike := downslope.orthogonal()
  var kind := int(site.w)
  for layer in 3:
   var shift := float(layer-1)
   var contact := point+strike*shift*site.z*.64+downslope*shift*site.z*.21
   var bed := terrain_pose(contact).origin
   var size := site.z*(1.0-.16*absf(shift)+.05*sin(index+layer*2.1))
   var scale := Vector3(size*1.48,size*(.68+.17*cos(index+layer)),size*.95)
   var yaw := atan2(-strike.y,strike.x)+.08*shift
   var shelf := MeshInstance3D.new()
   shelf.name = "%s_%02d_%02d"%[Stone.NAMES[kind],index,layer]
   shelf.mesh = Stone.rock_mesh(kind,33.41+index*1.6+layer*.49)
   shelf.material_override = Stone.material(kind,.29+.095*layer,global_position.y+bed.y,global_position.y)
   var basis := Basis.from_euler(Vector3(.08*sin(index),yaw,.12+shift*.034)).scaled_local(scale)
   shelf.transform = Transform3D(basis,bed-Vector3.UP*scale.y*.19)
   shelf.layers |= LAKE_REFLECTION_SOURCES
   outcrops.add_child(shelf)
   shelf.create_convex_collision()
   _rock_fragments(chips[kind],contact+downslope*.58,scale,fragments)

func _creek() -> void:
 var site := Node3D.new()
 site.name = "WoodlandCreek"
 add_child(site)
 var water := MeshInstance3D.new()
 water.name = "Flow"
 water.mesh = Creek.water_mesh(terrain_pose)
 var material := ShaderMaterial.new()
 material.shader = preload("res://shaders/woodland_creek.gdshader")
 water.material_override = material
 water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 site.add_child(water)

 var stones := RandomNumberGenerator.new()
 stones.seed = 858930
 var gravel: Array[Array] = [[],[],[]]
 for index in 168:
  var x := stones.randf_range(20.3,35.4)
  var offset := stones.randf_range(-1.29,1.29)*Creek.width(x)
  var point := Vector2(x,Creek.center(x)+offset)
  var bed := terrain_pose(point)
  var size := stones.randf_range(.060,.24)*(1.0+.35*absf(offset))
  var axes := Vector3(1.27,.57,.86)*size
  var basis := bed.basis*Basis(Vector3.UP,stones.randf_range(0.0,TAU))
  if bed.basis.y.y>.72:
   var base := bed.origin-bed.basis.y*size*.075
   gravel[index%gravel.size()].append(Transform3D(basis.scaled_local(axes),base))
 for kind in Stone.NAMES.size():
  var mesh := Stone.rock_mesh(kind,18.61+float(kind)*3.1,2)
  mesh.surface_set_material(0,Stone.material(kind,.12,-100.0,global_position.y+.88))
  _batch(site,Stone.NAMES[kind],mesh,gravel[kind])

 var wakes := PackedVector4Array()
 for index in CREEK_STONES.size():
  var x: float = CREEK_STONES[index].x
  var side: float = CREEK_STONES[index].y
  var point := _creek_bank_point(x,side)
  var bed := terrain_pose(point)
  var kind := (index+1)%Stone.NAMES.size()
  var stone := MeshInstance3D.new()
  stone.name = "CreekStone_%02d"%index
  stone.mesh = Stone.rock_mesh(kind,27.0+float(index)*1.9)
  var size := stones.randf_range(.58,1.04)
  var axes := Vector3(1.15,.65,.91)*size
  var basis := Basis(Vector3.UP,stones.randf_range(0.0,TAU)).scaled_local(axes)
  stone.transform = Transform3D(basis,bed.origin+Vector3.UP*.084)
  stone.material_override = Stone.material(kind,.23,global_position.y+bed.origin.y,
   global_position.y+Creek.grade(x))
  stone.layers |= LAKE_REFLECTION_SOURCES
  site.add_child(stone)
  stone.create_convex_collision()
  var top := stone.get_aabb().end.y*axes.y+stone.position.y
  if absf(side)<.96 and top>Creek.grade(x)-.043:
   var wave_radius := .43*size
   wakes.append(Vector4(point.y-Creek.center(x),x-Creek.SOURCE,wave_radius,1.30+size*.84))
 material.set_shader_parameter("wake_count",wakes.size())
 wakes.resize(CREEK_STONES.size())
 material.set_shader_parameter("rock_wakes",wakes)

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
   if point.distance_to(TRAIL[-1])<3.75 or elevation<-.39:
    continue
   var species := Plants.SEDGE
   if elevation<-.05:
    species = Plants.CATTAIL
   elif roll<.20:
    species = Plants.IRIS
   elif roll<.42 and elevation>.06:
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
 var leaves := Plants.material()
 for species: StringName in Plants.SPECIES:
  for sample in Plants.planting_batches(species,clusters[species],leaves):
   _batch(group,sample.label,sample.mesh,sample.poses,species)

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
   Vector2(33.11,-17.14),Vector2(39.05,-16.1)]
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
 var trail_clearance := func(point: Vector2) -> float:
  return minf(trail_distance(point),2.04*Creek.bank_distance(point))
 for species: StringName in Plants.REGIONAL_UNDERSTORY:
  clusters[species].append_array(Plants.understory_colonies(
   species,woodland[species],terrain_pose,815321,trail_clearance))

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

func add_aquatic_plants(pond_bank: Callable, water_at: Callable) -> void:
 var beds := Node3D.new()
 beds.name = "AquaticPlants"
 add_child(beds)
 var leaf_material := Plants.material()
 var submerged := Plants.material()
 submerged.set_shader_parameter("wind_strength",.060)
 var meshes := {}
 for species: StringName in Plants.AQUATIC_SPECIES:
  var material: Material = leaf_material
  if species in Plants.SUBMERGED_HEIGHTS or species in Plants.SURFACE_STEM_DEPTHS:
   material = submerged
  elif species==Plants.DUCKWEED:
   material = Plants.distant_material()
  meshes[species] = Plants.mesh_for(species,material)
 var layout := aquatic_placements(pond_bank,water_at)
 for pool_name: StringName in layout:
  var waterbody := Node3D.new()
  waterbody.name = pool_name
  beds.add_child(waterbody)
  for species: StringName in Plants.AQUATIC_SPECIES:
   _batch(waterbody,species,meshes[species],layout[pool_name][species])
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
 for region: StringName in layout:
  var group := Node3D.new()
  group.name = region
  cover.add_child(group)
  for species: StringName in layout[region]:
   var forage := species in [Plants.ASTER,Plants.COMMON_MILKWEED,Plants.BUTTERFLY_WEED,Plants.BOG_BILBERRY]
   var grips := PackedVector3Array()
   var host := (region==&"ontario_barrier_bay" and species==Plants.PICKEREL) \
    or (region==&"woodland_lakeshore" and species==Plants.BUR_REED)
   var centers := PackedVector3Array()
   for batch in Plants.planting_batches(species,layout[region][species],forage_leaves if forage or host else leaves):
    _batch(group,batch.label,batch.mesh,batch.poses,species)
    if forage:
     for pose: Transform3D in batch.poses:
      for anchor: Vector3 in batch.mesh.get_meta("nectar",PackedVector3Array()):
       centers.append(pose*anchor)
    if host:
     for pose: Transform3D in batch.poses:
      for anchor: Vector3 in batch.mesh.get_meta("darner_grips",PackedVector3Array()):
       grips.append(pose*anchor)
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
 for species: StringName in Plants.RIPARIAN_SPECIES:
  var leaves := Plants.material()
  leaves.set_shader_parameter("wind_strength",.085 if species==Plants.WATER_WILLOW else .058)
  for plant in Plants.planting_batches(species,layout[species],leaves):
   _batch(band,plant.label,plant.mesh,plant.poses,species)

func riparian_placements(water_at: Callable) -> Dictionary:
 var planting := RandomNumberGenerator.new()
 planting.seed = 674815
 var layout: Dictionary = {Plants.SCOURING_RUSH:[],Plants.WATER_WILLOW:[]}
 var stones: Array[Vector2] = []
 for site: Vector2 in CREEK_STONES:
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
    var shoal := _creek_shoal_point(x,site.y,grade-water_depth)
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

func _creek_shoal_point(x: float, side: float, height: float) -> Vector2:
 var inner := .57
 var outer := 1.15
 for step in 8:
  var middle := (inner+outer)*.5
  if terrain_pose(_creek_bank_point(x,side*middle)).origin.y<height:
   inner = middle
  else:
   outer = middle
 return _creek_bank_point(x,side*(inner+outer)*.5)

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
     var shape := Vector3.ONE*size
     if species==Plants.CELERY:
      shape.y = minf(shape.y,(depth-.075)/.56)
     if species==Plants.SPATTERDOCK:
      foot.y = surface
      shape.y = depth/Plants.SPATTERDOCK_STEM_DEPTH
     var basis := Basis(Vector3.UP,seed_source.randf_range(0.0,TAU)).scaled_local(shape)
     if not large and species!=Plants.CELERY and point.distance_squared_to(lily_landing_center)<LILY_LANDING_CLEARANCE*LILY_LANDING_CLEARANCE:
      continue
     transforms.append(Transform3D(basis,foot))
   waterbody[species] = transforms
  waterbody[Plants.DUCKWEED] = _duckweed_placements(center,pond_bank,water_at,large)
  _regional_aquatic_placements(waterbody,center,pond_bank,water_at,large)
  layout[&"WoodlandLake" if large else &"SmallPond"] = waterbody
 return layout

func _regional_aquatic_placements(waterbody: Dictionary, center: Vector2, pond_bank: Callable,
                                   water_at: Callable, large: bool) -> void:
 var planting_rng := RandomNumberGenerator.new()
 planting_rng.seed = 627139 if large else 310413
 var occupied_surface := PackedVector2Array()
 for species: StringName in Plants.REGIONAL_AQUATIC_SPECIES:
  var profile: Dictionary = REGIONAL_AQUATIC_BEDS[species]
  var angles: Array = profile.lake if large else profile.pond
  var target_depth: float = profile.depths.y if large else profile.depths.x
  var spread := .44 if large else .25
  var transforms: Array[Transform3D] = []
  var footprint: float = Plants.SHORE_PLANT_RADII.get(species,0.0)
  var patch_size := 7 if large else 5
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
    var shape := Vector3.ONE*size
    if species in Plants.SUBMERGED_HEIGHTS:
     var lift := Plants.COONTAIL_BED_CLEARANCE if species==Plants.COONTAIL else 0.0
     if depth<lift+.18:
      continue
     foot.y += lift
     shape.y = minf(size,(depth-lift-.085)/float(Plants.SUBMERGED_HEIGHTS[species]))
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

func _shore_plant_room(point: Vector2, footprint: float, occupied: PackedVector2Array, large: bool) -> bool:
 if not large and point.distance_to(lily_landing_center)<LILY_LANDING_CLEARANCE+footprint:
  return false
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
 var seeds := RandomNumberGenerator.new()
 seeds.seed = 980459 if large else 171143
 var coves := [2.43,3.48,4.70,5.82] if large else [.76,2.56,4.04]
 for angle: float in coves:
  for patch in 5:
   var heading := angle+(patch-2)*(.013 if large else .064)
   var bank: Vector2 = shoreline_at(heading) if large else pond_bank.call(heading)
   var at := shore_height_point(center,bank,-seeds.randf_range(.105,.23))
   var size := seeds.randf_range(.73,1.12)
   var level: float = water_at.call(at.x+global_position.x,at.y+global_position.z)-global_position.y
   if not is_finite(level):
    continue
   if _water_plant_rim(at,Plants.DUCKWEED_PATCH_RADIUS*size,water_at,.029):
    var pose := Basis(Vector3.UP,seeds.randf_range(0.0,TAU)).scaled_local(Vector3(size,1,size))
    layouts.append(Transform3D(pose,Vector3(at.x,level,at.y)))
 return layouts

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
