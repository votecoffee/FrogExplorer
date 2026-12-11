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
const LITTER_COLORS := [
 Color(.16, .073, .027), Color(.25, .127, .038), Color(.125, .061, .032),
 Color(.122, .10, .052), Color(.19, .109, .053),
]

var ground_at: Callable
var field_guide: FieldGuide
var tree_centers: PackedVector3Array
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
 _rng.seed = 319374
 _build_understory()
 _build_litter()


func _batch(label: String, mesh: Mesh, material: Material,
            transforms: Array[Transform3D], colors: PackedColorArray) -> void:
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
 batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(batch)


func _plant_material(tint: Color) -> StandardMaterial3D:
 var material := StandardMaterial3D.new()
 material.albedo_color = tint
 material.vertex_color_use_as_albedo = true
 material.cull_mode = BaseMaterial3D.CULL_DISABLED
 material.roughness = .94
 return material


func _ground(p: Vector2, lift := 0.0) -> Vector3:
 return Vector3(p.x, float(ground_at.call(p.x, p.y)) + lift, p.y)


func _build_understory() -> void:
 var palette := Plants.material()
 var plantings := {
  Plants.FERN:[Vector2(4.5,2.8),Vector2(3.4,-2.8),Vector2(-2.9,-3.7),Vector2(-4.7,2.4),Vector2(-.60,4.5),Vector2(7,-4),Vector2(-7,-4)],
  Plants.BLUEBERRY:SHRUB_PATCHES,
  Plants.CABBAGE:[Vector2(-2.3,2.62),Vector2(3.23,-1.74),Vector2(-3.51,-.82)],
  Plants.IRIS:[Vector2(-1.65,2.57),Vector2(2.17,-2.45),Vector2(3.33,1.22)],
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
    var foot := _ground(point,-.018)
    if foot.y<-.08:
     continue
    var size := _rng.randf_range(.65,1.17)
    var pose := Basis(Vector3.UP,_rng.randf_range(0,TAU)).scaled_local(Vector3.ONE*size)
    transforms.append(Transform3D(pose,foot))
    colors.append(Color(1.0,.99,.95).darkened(_rng.randf_range(.0,.13)))
  var mesh := Plants.mesh_for(species,palette)
  _batch(String(species),mesh,palette,transforms,colors)
  if field_guide:
   field_guide.add_batch(species,transforms,mesh.get_aabb())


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
   var at := _ground(p, .012 + _rng.randf_range(0, .006))
   if at.y < .082:
    continue
   var n := Vector3(float(ground_at.call(p.x - .04, p.y)) - float(ground_at.call(p.x + .04, p.y)), .08,
                    float(ground_at.call(p.x, p.y - .04)) - float(ground_at.call(p.x, p.y + .04))).normalized()
   var b := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, _rng.randf_range(0, TAU))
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
