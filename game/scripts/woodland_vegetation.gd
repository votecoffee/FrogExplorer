extends Node3D
## Batched native understory and leaf litter around the starting pond.

const Plants = preload("res://scripts/woodland_plants.gd")
const FieldGuide = preload("res://scripts/woodland_field_guide.gd")
const SHRUB_PATCHES := [
 Vector2(4.25, 1.6), Vector2(4.8, -2.05), Vector2(2.15, -3.87),
 Vector2(-.18, -4.8), Vector2(-3.05, -3.7), Vector2(-4.6, -.14),
 Vector2(-3.80, 3.18), Vector2(-1.95, 4.88), Vector2(.7, 5.2),
 Vector2(4.63, 4.37),
]
const REGIONAL_PATCHES := {
 Plants.TRILLIUM:[Vector2(-4.37,1.45),Vector2(3.48,-3.55),Vector2(4.61,2.69),Vector2(-1.59,-4.51)],
 Plants.GINGER:[Vector2(-3.85,-2.56),Vector2(4.74,-2.61),Vector2(-4.77,2.03),Vector2(.37,-4.56)],
 Plants.SENSITIVE_FERN:[Vector2(-2.9,-2.17),Vector2(2.11,2.44),Vector2(3.49,-1.18),Vector2(-1.80,2.67)],
 Plants.JEWELWEED:[Vector2(-3.79,1.11),Vector2(3.39,-1.42),Vector2(-.81,-2.81),Vector2(2.17,2.78)],
 Plants.ASTER:[Vector2(-5.09,2.85),Vector2(4.53,3.54),Vector2(2.52,-5.24),Vector2(.31,4.53)],
 Plants.DOGWOOD:[Vector2(-4.11,-1.84),Vector2(4.05,1.93),Vector2(-1.92,3.68),Vector2(2.32,-3.55)],
 Plants.STRAWBERRY:[Vector2(4.95,1.03),Vector2(5.67,-2.47),Vector2(-3.43,4.47),Vector2(1.89,4.66)],
 Plants.PARTRIDGEBERRY:[Vector2(-4.86,1.75),Vector2(-4.21,-3.03),Vector2(4.60,-2.77),Vector2(3.91,3.55)],
 Plants.SPICEBUSH:[Vector2(-5.02,1.03),Vector2(-4.32,-3.75),Vector2(.47,-4.86),Vector2(4.77,-3.49),
   Vector2(5.12,2.16),Vector2(-2.71,4.83),Vector2(-.27,5.24),Vector2(-5.3,3.6)]
}
const LITTER_COLORS := [
 Color(.16, .073, .027), Color(.25, .127, .038), Color(.125, .061, .032),
 Color(.122, .10, .052), Color(.19, .109, .053),
]
const SWALE_CENTER := Vector2(-.30,6.05)
const SWALE_RADII := Vector2(2.72,.79)
const MEADOW_DRIFTS := {
 Plants.LITTLE_BLUESTEM:[Vector2(-5.72,4.77),Vector2(-3.80,6.22),Vector2(-.73,6.83),
  Vector2(2.59,6.59),Vector2(5.46,5.92),Vector2(6.76,6.75)],
 Plants.COMMON_MILKWEED:[Vector2(-5.18,5.63),Vector2(-2.66,4.92),Vector2(.77,4.75),
  Vector2(3.86,5.65),Vector2(6.46,4.70)],
 Plants.BUTTERFLY_WEED:[Vector2(-5.65,6.60),Vector2(-.93,5.40),Vector2(2.14,5.22),
  Vector2(5.16,4.78)],
 Plants.VIRGINIA_MOUNTAIN_MINT:[Vector2(-1.97,5.80),Vector2(-1.09,6.06),
  Vector2(.33,6.27),Vector2(1.23,6.20)],
 Plants.WHITE_TURTLEHEAD:[Vector2(-1.48,5.82),Vector2(-.41,6.04),Vector2(.71,6.16),
  Vector2(1.57,6.27)]
}

var surface_at: Callable
var field_guide: FieldGuide
var arrival_point: Vector2
var tree_centers: PackedVector3Array
var meadow_flowers: Dictionary = {}
var wetland_shoots: Dictionary
var _rng := RandomNumberGenerator.new()

static func swale_weight(point: Vector2) -> float:
 var offset := point-SWALE_CENTER
 if absf(offset.x)>=SWALE_RADII.x or absf(offset.y)>1.02:
  return 0.0
 var curve := .17*sin(offset.x*.87)+.055*sin(offset.x*2.1)
 var profile := Vector2(offset.x,offset.y-curve)/SWALE_RADII
 return 1.0-smoothstep(.24,1.0,profile.length())

func _ready() -> void:
 _rng.seed = 319374
 _build_understory()
 _build_litter()
 _build_meadow()


func _batch(label: String, mesh: Mesh, material: Material,
            transforms: Array[Transform3D], colors: PackedColorArray, cast_shadows := false) -> void:
 var instances := MultiMesh.new()
 instances.transform_format = MultiMesh.TRANSFORM_3D
 instances.use_colors = true
 instances.mesh = mesh
 instances.instance_count = transforms.size()
 for i in transforms.size():
  instances.set_instance_transform(i, transforms[i])
  instances.set_instance_color(i, colors[i])
 var batch := MultiMeshInstance3D.new()
 batch.name = label
 batch.multimesh = instances
 batch.material_override = material
 batch.extra_cull_margin = .16
 batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(batch)


func _plant_material(tint: Color) -> StandardMaterial3D:
 var material := StandardMaterial3D.new()
 material.albedo_color = tint
 material.vertex_color_use_as_albedo = true
 material.cull_mode = BaseMaterial3D.CULL_DISABLED
 material.roughness = .94
 return material


func _build_understory() -> void:
 var palette := Plants.material()
 var plantings := {
  Plants.FERN:[Vector2(4.5,2.8),Vector2(3.4,-2.8),Vector2(-2.9,-3.7),Vector2(-4.7,2.4),Vector2(-.60,4.5),Vector2(7,-4),Vector2(-7,-4)],
  Plants.BLUEBERRY:SHRUB_PATCHES,
  Plants.CABBAGE:[Vector2(-2.3,2.62),Vector2(3.23,-1.74),Vector2(-3.51,-.82)],
  Plants.MAYAPPLE:[Vector2(4.91,2.65),Vector2(-4.5,1.45),Vector2(-1.21,-4.25)],
  Plants.MARIGOLD:[Vector2(1.62,2.68),Vector2(2.96,1.60),Vector2(-1.54,-2.61)],
  Plants.CARDINAL:[Vector2(3.57,1.06),Vector2(-3.62,.66),Vector2(.54,-2.85)]
 }
 for species: StringName in plantings:
  var transforms: Array[Transform3D] = []
  var colors := PackedColorArray()
  for center: Vector2 in plantings[species]:
   for index in 4:
    var point := center+Vector2.from_angle(_rng.randf_range(0,TAU))*_rng.randf_range(.03,.47)
    var foot: Transform3D = surface_at.call(point)
    if foot.origin.y<-.062:
     continue
    var size := _rng.randf_range(.65,1.17)
    transforms.append(Plants.planting_pose(foot,_rng.randf_range(0,TAU),size,.009))
    colors.append(Color(1.0,.99,.95).darkened(_rng.randf_range(.0,.13)))
  _add_plant_batches(species,transforms,palette,colors)
 for species: StringName in Plants.COLONY_SPECIES:
  var clearance := _spicebush_clearance if species==Plants.SPICEBUSH else Callable()
  var poses := Plants.understory_colonies(species,REGIONAL_PATCHES[species],surface_at,248317,clearance)
  var colors := PackedColorArray()
  for index in poses.size():
   colors.append(Color(1.0,.99,.96).darkened(.043+.036*cos(index*2.399963)))
  _add_plant_batches(species,poses,palette,colors)
 for species: StringName in wetland_shoots:
  var poses: Array = wetland_shoots[species]
  var colors := PackedColorArray()
  for index in poses.size():
   colors.append(Color(1.0,1.0,.98).darkened(.038+.036*cos(index*2.399963)))
  _add_plant_batches(species,poses,palette,colors)


func _spicebush_clearance(point: Vector2) -> float:
 for trunk in tree_centers:
  if point.distance_squared_to(Vector2(trunk.x,trunk.z))<.76*.76:
   return 0.0
 return point.distance_to(arrival_point)


func _add_plant_batches(species: StringName, poses: Array, palette: Material, colors: PackedColorArray) -> void:
 for sample in Plants.planting_batches(species,poses,palette,colors):
  var casts_shadow := species in wetland_shoots or species in Plants.CREEPING_SPECIES or species==Plants.SPICEBUSH
  var foliage: Material = sample.mesh.surface_get_material(0)
  _batch(String(sample.label),sample.mesh,foliage,sample.poses,sample.colors,casts_shadow)
  if field_guide:
   field_guide.add_batch(species,sample.poses,sample.mesh.get_aabb())
  if sample.mesh.has_meta("nectar"):
   var anchors: PackedVector3Array = sample.mesh.get_meta("nectar")
   var flowers: PackedVector3Array = meadow_flowers.get(species,PackedVector3Array())
   for pose: Transform3D in sample.poses:
    for anchor in anchors:
     flowers.append(pose*anchor)
   meadow_flowers[species] = flowers

func _build_meadow() -> void:
 var rng := RandomNumberGenerator.new()
 rng.seed = 741063
 var trunks := Array(tree_centers)
 for species: StringName in Plants.MEADOW_SPECIES:
  var grass := species==Plants.LITTLE_BLUESTEM
  var swale_plant := species in Plants.SWALE_SPECIES
  var palette := Plants.material()
  var wind := .17 if grass else .030
  if species==Plants.VIRGINIA_MOUNTAIN_MINT:
   wind = .014 # The small flower heads stay close to the bee's landing pose.
  elif swale_plant:
   wind = .065
  palette.set_shader_parameter("wind_strength",wind)
  var radii := Vector2(.98,.71) if grass else Vector2(.62,.48)
  if swale_plant:
   radii = Vector2(.36,.20)
  var poses: Array[Transform3D] = []
  var colors := PackedColorArray()
  for center: Vector2 in MEADOW_DRIFTS[species]:
   var phase := rng.randf_range(0.0,TAU)
   var shoots := rng.randi_range(12,16) if grass else rng.randi_range(4,7)
   for shoot in shoots:
    var spread := sqrt((float(shoot)+.38)/shoots)*rng.randf_range(.76,1.04)
    var heading := Vector2.from_angle(phase+shoot*2.399963)
    var point := center+heading*spread*radii
    var foot: Transform3D = surface_at.call(point)
    var damp := swale_weight(point)
    if foot.origin.y<(.020 if swale_plant else .055) or foot.basis.y.y<.82:
     continue
    if swale_plant and damp<.50:
     continue
    if trunks.any(func(tree: Vector3) -> bool:
     return point.distance_squared_to(Vector2(tree.x,tree.z))<.46*.46):
     continue
    var size := rng.randf_range(.71,1.19)
    poses.append(Plants.planting_pose(foot,rng.randf_range(0.0,TAU),size,.012))
    colors.append(Color(1.0,.998,.967).darkened(rng.randf_range(.0,.095)))
  _add_plant_batches(species,poses,palette,colors)


func _build_litter() -> void:
 var leaves: Array[Transform3D] = []
 var colors := PackedColorArray()
 var shape := SurfaceTool.new()
 shape.begin(Mesh.PRIMITIVE_TRIANGLES)
 _leaf(shape, Vector3.ZERO, Vector3.FORWARD, 1.0, Color.WHITE)
 for tree in tree_centers:
  for i in 25:
   var radial := Vector2.from_angle(_rng.randf_range(0, TAU)) * _rng.randf_range(.34, 1.62)
   var p := Vector2(tree.x, tree.z) + radial
   var base: Transform3D = surface_at.call(p)
   var at := base.origin+base.basis.y*(.008+_rng.randf_range(0,.006))
   if at.y < .082:
    continue
   var b := base.basis * Basis(Vector3.UP, _rng.randf_range(0, TAU))
   var size := _rng.randf_range(.050, .156)
   leaves.append(Transform3D(b.scaled_local(Vector3(_rng.randf_range(.7, 1.18), .54, 1) * size), at))
   colors.append(LITTER_COLORS[_rng.randi_range(0, LITTER_COLORS.size() - 1)])
 _batch("ForestFloorLeaves", shape.commit(), _plant_material(Color.WHITE), leaves, colors)


func _leaf(surface: SurfaceTool, origin: Vector3, along: Vector3, length: float, tint: Color, roll := 0.0) -> void:
 var side := along.cross(Vector3.UP).normalized().rotated(along, roll) * length
 var blade := along * length
 var vein := origin + .48 * blade + Vector3.UP * length * .035
 var point := origin + blade + side * .040 - Vector3.UP * length * .038
 for sign_value: float in [-1.0, 1.0]:
  var edge := side * sign_value
  var shoulder := origin + .31 * blade + edge * .24
  var shoulder_tip := origin + .72 * blade + edge * .17
  var tone := tint.darkened(.18) if sign_value < 0 else tint
  _triangle(surface, origin, shoulder, vein, tone.darkened(.10))
  _triangle(surface, shoulder, shoulder_tip, vein, tone)
  _triangle(surface, shoulder_tip, point, vein, tone.lightened(.07))


func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
 var normal := (b - a).cross(c - a).normalized()
 if normal.y < 0:
  normal = -normal
 for position in [a, b, c]:
  surface.set_normal(normal)
  surface.set_color(tint)
  surface.add_vertex(position)
