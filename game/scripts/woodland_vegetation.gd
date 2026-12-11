extends Node3D
## Visual woodland layers. The backdrop lies beyond the walkable boundary;
## understory and leaf litter sit on the existing terrain without collision.

const FOREST_RING_COUNT := 32
const SHRUB_PATCHES := [
 Vector2(4.25, 1.6), Vector2(4.8, -2.05), Vector2(2.15, -3.87),
 Vector2(-.18, -4.8), Vector2(-3.05, -3.7), Vector2(-4.6, -.14),
 Vector2(-3.80, 3.18), Vector2(-1.95, 4.88), Vector2(.7, 5.2),
 Vector2(4.63, 4.37),
]
const CANOPY_COLORS := [
 Color(.53, .68, .51), Color(.66, .73, .47), Color(.71, .76, .57), Color(.52, .66, .59),
]
const LITTER_COLORS := [
 Color(.16, .073, .027), Color(.25, .127, .038), Color(.125, .061, .032),
 Color(.122, .10, .052), Color(.19, .109, .053),
]

var ground_at: Callable
var tree_centers: PackedVector3Array
var travel_bounds: Rect2
var backdrop_bark: StandardMaterial3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
 _rng.seed = 319374
 _build_backdrop()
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


func _build_backdrop() -> void:
 var stems: Array[Transform3D] = []
 var stem_colors := PackedColorArray()
 var crowns: Array[Transform3D] = []
 var crown_colors := PackedColorArray()
 for layer in 2:
  for i in FOREST_RING_COUNT:
   var angle := (float(i) + .5 * layer + _rng.randf_range(-.32, .32)) * TAU / FOREST_RING_COUNT
   var radial := Vector2.from_angle(angle)
   # Sample a rounded square outside the playable square but on the terrain.
   var distance := _rng.randf_range(11.85, 13.5) if layer == 0 else _rng.randf_range(14.45, 16.7)
   var p := radial * (distance / maxf(absf(radial.x), absf(radial.y)))
   if travel_bounds.grow(.6).has_point(p):
    continue
   var base := _ground(p)
   var height := _rng.randf_range(4.2, 7.2) if i % 4 != 0 else _rng.randf_range(2.1, 3.9)
   var radius := _rng.randf_range(.12, .23)
   var lean := Basis(Vector3.BACK, _rng.randf_range(-.095, .095))
   stems.append(Transform3D(lean.scaled_local(Vector3(radius, height, radius)),
                            base + lean.y * height * .5))
   stem_colors.append(Color(.55, .49, .42).lerp(Color(.82, .79, .72), _rng.randf()))
   var spread := _rng.randf_range(.95, 1.22)
   var center := base + lean.y * (height - .33)
   var tone: Color = CANOPY_COLORS[(i + layer) % CANOPY_COLORS.size()]
   crowns.append(Transform3D(Basis.IDENTITY.scaled_local(Vector3(2.65, 2.45, 2.4) * spread), center))
   crown_colors.append(tone)
   for lobe in 4:
    var offset := Vector3(cos(lobe * TAU * .25 + angle), _rng.randf_range(-.28, .8),
                          sin(lobe * TAU * .25 + angle)) * spread
    var b := Basis(Vector3.UP, angle + float(lobe)).scaled_local(Vector3(1.95, 1.75, 1.91) * spread)
    crowns.append(Transform3D(b, center + offset))
    crown_colors.append(tone.lerp(CANOPY_COLORS[(i + lobe + 1) % CANOPY_COLORS.size()], .32))
 var cylinder := CylinderMesh.new()
 cylinder.top_radius = .48
 cylinder.bottom_radius = 1.0
 cylinder.height = 1.0
 cylinder.radial_segments = 7
 cylinder.rings = 0
 var crown := SphereMesh.new()
 crown.radial_segments = 9
 crown.rings = 5
 var bark: StandardMaterial3D = backdrop_bark.duplicate()
 bark.vertex_color_use_as_albedo = true
 bark.albedo_color = Color("#969c89")
 _batch("DistantTrunks", cylinder, bark, stems, stem_colors)
 _batch("DistantCrowns", crown, _plant_material(Color("#526f43")), crowns, crown_colors)


func _build_understory() -> void:
 var greenery: Array[Transform3D] = []
 var colors := PackedColorArray()
 for center in SHRUB_PATCHES:
  for i in 4:
   var p: Vector2 = center + Vector2.from_angle(_rng.randf_range(0, TAU)) * _rng.randf_range(.16, .69)
   _place_shrub(p, _rng.randf_range(.55, 1.05), greenery, colors)
 for i in 42:
  var a := i * TAU / 42.0 + _rng.randf_range(-.08, .08)
  var p := Vector2.from_angle(a) * _rng.randf_range(7.5, 12.7)
  _place_shrub(p, _rng.randf_range(.95, 1.70), greenery, colors)
 # Lower foliage fills the gaps beneath the distant crowns.
 for i in 28:
  var ray := Vector2.from_angle((float(i) + _rng.randf()) * TAU / 28.0)
  var p := ray * (_rng.randf_range(13.05, 15.6) / maxf(absf(ray.x), absf(ray.y)))
  _place_shrub(p, _rng.randf_range(1.45, 1.95), greenery, colors)
 _batch("UnderstoryShrubs", _shrub_mesh(), _plant_material(Color("#687e47")), greenery, colors)


func _place_shrub(p: Vector2, scale_value: float, transforms: Array[Transform3D], colors: PackedColorArray) -> void:
 var scale_axes := Vector3(1.0, _rng.randf_range(.76, 1.28), 1.0) * scale_value
 var b := Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled_local(scale_axes)
 transforms.append(Transform3D(b, _ground(p, -.035)))
 colors.append(Color(.62, .79, .67).lerp(Color(.97, .95, .72), _rng.randf()))


func _shrub_mesh() -> ArrayMesh:
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for sprig in 10:
  var azimuth := float(sprig) * 2.40
  var outward := Vector3(cos(azimuth), .0, sin(azimuth))
  var side := outward.cross(Vector3.UP)
  var reach := .44 + .15 * sin(sprig * 1.82)
  var tip := outward * reach + Vector3.UP * (.59 + .25 * cos(sprig * 2.16))
  var stem := Vector3.UP * .022
  _triangle(surface, stem - side*.018, stem + side*.018, tip, Color(.35, .27, .12))
  for n in range(2, 7):
   var t := n / 7.0
   var anchor := stem.lerp(tip, t)
   for handedness: float in [-1.0, 1.0]:
    var axis := (outward * .55 + side * handedness + Vector3.UP * (.22 - t*.43)).normalized()
    var blade := lerpf(.31, .12, t)
    var tone := Color(.68, .81, .54).lerp(Color(.94, .99, .79), .5 + .5 * sin(sprig + n*2.13))
    var roll := handedness * (.62 + .48 * sin(sprig * 1.53 + n * 1.86))
    _leaf(surface, anchor, axis, blade, tone, roll)
  _leaf(surface, tip, (tip - stem).normalized(), .115, Color(.91, .98, .71))
 return surface.commit()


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
