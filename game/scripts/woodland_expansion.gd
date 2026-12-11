extends Node3D

const LakeWildlife = preload("res://scripts/lake_wildlife.gd")
const PLAY_HALF := 210.0
const TILE_SIZE := 36.0
const TILE_HALF := TILE_SIZE / 2.0
const STEPS := 16
const STEP := TILE_SIZE / STEPS
const LAKE_CENTER := Vector2(62, -22)
const LAKE_RADII := Vector2(29, 24)
const LAKE_EXTENT := LAKE_RADII * 1.16
const LAKE_DEPTH := 7.12
const OAK_POINT := Vector2(24, -12.7)
const TRAIL := [Vector2(7, 0), Vector2(17, -5), Vector2(22, -9.5), Vector2(29, -13.5), Vector2(37, -18)]

var ground_at: Callable
var forest_floor: Texture2D
var rng := RandomNumberGenerator.new()

static func lake_radius(point: Vector2) -> float:
 var relative := (point - LAKE_CENTER) / LAKE_RADII
 var radius := relative.length()
 if radius > 1.20:
  return radius
 var angle := relative.angle()
 return radius / (1.0 + .058 * sin(angle * 3.0) + .042 * cos(angle * 5.0))

static func height_at(x: float, z: float) -> float:
 var dry := 1.12 + .48 * sin(x * .048) * cos(z * .057)
 dry += .23 * sin(x * .119 + z * .095) + .17 * cos(z * .165 - x * .076)
 var basin := lake_radius(Vector2(x, z))
 if basin >= 1.12:
  return dry
 var bed := -6.4 * (1.0 - smoothstep(.14, .84, basin)) - .72 * (1.0 - smoothstep(.73, 1.06, basin))
 return lerpf(bed, dry, smoothstep(.94, 1.10, basin))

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
 var floor_material := StandardMaterial3D.new()
 floor_material.vertex_color_use_as_albedo = true
 floor_material.albedo_texture = forest_floor
 floor_material.roughness = .94
 var terrain := Node3D.new()
 terrain.name = "TerrainTiles"
 add_child(terrain)
 var lake_bounds := Rect2(LAKE_CENTER - LAKE_EXTENT, LAKE_EXTENT * 2.0).grow(4.0)
 for row in range(-6, 7):
  for column in range(-6, 7):
   if row == 0 and column == 0:
    continue
   var center := Vector2(column, row) * TILE_SIZE
   var area := Rect2(center - Vector2.ONE * TILE_HALF, Vector2.ONE * TILE_SIZE)
   var steps := STEPS * 2 if lake_bounds.intersects(area) else STEPS
   _terrain_tile(terrain, area.position, steps, floor_material)
 _forest()
 _rocks()
 _shore_reeds()
 _mist()
 _add_sign(Vector2(5.4, 1.9), "Great Oak  •  Woodland Lake\nNortheast  ↗")
 _add_sign(Vector2(22.5, -8.2), "Great Oak  •  Woodland Lake\nFollow the shore trail  →")
 var wildlife := LakeWildlife.new()
 wildlife.name = "LakeWildlife"
 wildlife.position = Vector3(LAKE_CENTER.x, 0, LAKE_CENTER.y)
 wildlife.ground_at = ground_at
 add_child(wildlife)

func _terrain_tile(parent: Node3D, corner: Vector2, steps: int, floor_material: Material) -> void:
 var vertices := PackedVector3Array()
 var normals := PackedVector3Array()
 var colors := PackedColorArray()
 var uvs := PackedVector2Array()
 var indices := PackedInt32Array()
 var step := TILE_SIZE / steps
 var side := steps + 1
 var path_area := Rect2(5, -22, 36, 26)
 for row in side:
  for column in side:
   var local := Vector2(column, row) * step
   var point := corner + local
   var elevation := seam_height(point, column == 0 or column == steps, row == 0 or row == steps, ground_at)
   vertices.append(Vector3(local.x, elevation, local.y))
   var dx: float = ground_at.call(point.x - .15, point.y) - ground_at.call(point.x + .15, point.y)
   var dz: float = ground_at.call(point.x, point.y - .15) - ground_at.call(point.x, point.y + .15)
   normals.append(Vector3(dx, .30, dz).normalized())
   uvs.append(point * .43)
   var variation := .5 + .5 * sin(point.x * .413) * cos(point.y * .347)
   var green := Color(.39, .51, .30).lerp(Color(.74, .78, .52), variation)
   var bank := Color(.48, .37, .245)
   var color := bank.lerp(green, smoothstep(.08, .62, elevation))
   if path_area.has_point(point):
    var distance := trail_distance(point) + variation * .55
    color = color.lerp(Color(.95, .77, .48), 1.0 - smoothstep(.7, 2.4, distance))
   colors.append(color)
   if row < steps and column < steps:
    var a := row * side + column
    indices.append_array(PackedInt32Array([a, a + 1, a + side, a + 1, a + side + 1, a + side]))
 var arrays := []
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX] = vertices
 arrays[Mesh.ARRAY_NORMAL] = normals
 arrays[Mesh.ARRAY_COLOR] = colors
 arrays[Mesh.ARRAY_TEX_UV] = uvs
 arrays[Mesh.ARRAY_INDEX] = indices
 var mesh := ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
 var tile := MeshInstance3D.new()
 tile.mesh = mesh
 tile.material_override = floor_material
 tile.position = Vector3(corner.x, 0, corner.y)
 parent.add_child(tile)
 tile.create_trimesh_collision()

func _forest() -> void:
 var trunk := CylinderMesh.new()
 trunk.bottom_radius = .5
 trunk.top_radius = .29
 trunk.height = 1.0
 trunk.radial_segments = 5
 var crown := SphereMesh.new()
 crown.radial_segments = 8
 crown.rings = 4
 var bark := _material(Color(.19, .12, .066))
 var leaves := _material(Color.WHITE)
 leaves.vertex_color_use_as_albedo = true
 var colors := [Color(.15,.25,.10), Color(.22,.29,.14), Color(.10,.22,.14), Color(.25,.32,.14)]
 for row in range(-3, 4):
  for column in range(-3, 4):
   var stems: Array[Transform3D] = []
   var crowns: Array[Transform3D] = []
   var tints: Array[Color] = []
   for index in 58:
    var point := Vector2(column, row) * 63.0 + Vector2(rng.randf_range(-31, 31), rng.randf_range(-31, 31))
    if maxf(absf(point.x), absf(point.y)) < 12.4 or lake_radius(point) < 1.055:
     continue
    if point.distance_to(OAK_POINT) < 8.0 or trail_distance(point) < 2.25:
     continue
    var height := rng.randf_range(3.4, 12.5)
    var width := rng.randf_range(.32, .74) * height
    var base := Vector3(point.x, ground_at.call(point.x, point.y) - .16, point.y)
    var lean := Basis.from_euler(Vector3(rng.randf_range(-.13,.13),0,rng.randf_range(-.13,.13)))
    stems.append(Transform3D(lean.scaled_local(Vector3(.083*height,height,.083*height)),base+lean.y*height*.50))
    var top := base+lean.y*height*.87
    var tone: Color = colors[rng.randi_range(0, colors.size()-1)]
    var near_lake := point.distance_squared_to(LAKE_CENTER) < 72.0*72.0 or point.distance_squared_to(OAK_POINT)<26.0*26.0
    var broadleaf := index%4 != 1
    var shape := Vector3(width,height*(.39 if broadleaf else .64),width*(1.0 if broadleaf else .65))
    crowns.append(Transform3D(lean.scaled_local(shape),top))
    tints.append(tone)
    if near_lake:
     var angle := rng.randf_range(0, TAU)
     for lobe in 2:
      var radial := Vector3(cos(angle+lobe*2.7),0,sin(angle+lobe*2.7))
      var branch := radial*(width*.41)+Vector3.UP*(height*(-.10+.075*lobe))
      crowns.append(Transform3D(lean.scaled_local(shape*(.64+.13*lobe)), top+branch))
      tints.append(tone.lightened(.045*lobe))
      var joint := base+lean.y*height*.54
      var axis := top+branch-joint
      var limb := Basis(Quaternion(Vector3.UP,axis.normalized())).scaled_local(Vector3(.041*height,axis.length(),.041*height))
      stems.append(Transform3D(limb,joint+axis*.5))
   _forest_batch(trunk, bark, stems)
   _forest_batch(crown, leaves, crowns, tints)

func _forest_batch(mesh: Mesh, material: Material, transforms: Array[Transform3D], colors: Array[Color] = []) -> void:
 var batch := MultiMesh.new()
 batch.transform_format = MultiMesh.TRANSFORM_3D
 batch.use_colors = not colors.is_empty()
 batch.mesh = mesh
 batch.instance_count = transforms.size()
 for index in transforms.size():
  batch.set_instance_transform(index, transforms[index])
  if batch.use_colors:
   batch.set_instance_color(index, colors[index])
 var instance := MultiMeshInstance3D.new()
 instance.multimesh = batch
 instance.material_override = material
 instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(instance)

func _rocks() -> void:
 var formation := Node3D.new()
 formation.name = "LakeBoulders"
 add_child(formation)
 var shelf := SphereMesh.new()
 shelf.radial_segments = 8
 shelf.rings = 4
 var quarry := [Vector3(38, 2.2, -34), Vector3(41, 1.3, -36), Vector3(45, 3.3, -46),
  Vector3(68, 3.8, -47), Vector3(71, 2.7, -49), Vector3(81, 1.9, -40),
  Vector3(91, 2.0, -26), Vector3(86, 3.2, -11), Vector3(87.5, 1.7, -7.4),
  Vector3(61, 2.8, 2.7), Vector3(57.5, 1.9, 4.4), Vector3(44, 2.3, -1.6),
  Vector3(26, 2.9, -18.5), Vector3(-22, 3.5, 14), Vector3(-50, 3, -38)]
 var slate := _material(Color(.29, .30, .27))
 var moss := _material(Color(.24, .29, .19))
 for index in quarry.size():
  var rock: Vector3 = quarry[index]
  var scale := Vector3(rock.y*(1.35+.38*sin(index)),rock.y*(.75+.37*cos(index*2.1)),rock.y)
  var mesh := MeshInstance3D.new()
  mesh.mesh = shelf
  mesh.material_override = moss if index % 3 == 0 else slate
  var basis := Basis.from_euler(Vector3(.19*sin(index*1.72),index*2.4,.26*cos(index))).scaled_local(scale)
  mesh.transform = Transform3D(basis, Vector3(rock.x, ground_at.call(rock.x, rock.z) + scale.y * .23, rock.z))
  formation.add_child(mesh)
  mesh.create_convex_collision()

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

func _shore_reeds() -> void:
 var blades := CylinderMesh.new()
 blades.height = 1.0
 blades.bottom_radius = .5
 blades.top_radius = .045
 blades.radial_segments = 4
 var spikes := CylinderMesh.new()
 spikes.height = 1.0
 spikes.bottom_radius = .5
 spikes.top_radius = .40
 spikes.radial_segments = 5
 var stems: Array[Transform3D] = []
 var heads: Array[Transform3D] = []
 var tints: Array[Color] = []
 var leaf := _material(Color.WHITE)
 leaf.vertex_color_use_as_albedo = true
 for clump in 150:
  var angle := rng.randf_range(-PI, PI)
  var radial := Vector2.from_angle(angle) * LAKE_RADII
  var shore := LAKE_CENTER + radial * (.985 / lake_radius(LAKE_CENTER + radial))
  if shore.distance_to(TRAIL[-1]) < 4.8:
   continue
  for index in rng.randi_range(4, 10):
   var point := shore + Vector2(rng.randf_range(-1.7, 1.7), rng.randf_range(-1.7, 1.7))
   var y: float = ground_at.call(point.x, point.y)
   if y < -.48 or y > .33:
    continue
   var base := Vector3(point.x, y -.04, point.y)
   var angle_basis := Basis.from_euler(Vector3(rng.randf_range(-.22,.22), 0, rng.randf_range(-.21,.21)))
   var height := rng.randf_range(.48, 1.31)
   stems.append(Transform3D(angle_basis.scaled_local(Vector3(.055,height,.022)), base+angle_basis.y*height*.50))
   tints.append(Color(.25,.34,.12).lerp(Color(.58,.52,.22), rng.randf()))
   if index % 3 == 0:
    heads.append(Transform3D(angle_basis.scaled_local(Vector3(.061,.19,.061)), base+angle_basis.y*(height-.047)))
 _forest_batch(blades, leaf, stems, tints)
 _forest_batch(spikes, _material(Color(.26,.145,.067)), heads)

func _add_sign(point: Vector2, words: String) -> void:
 var signpost := Node3D.new()
 signpost.position = Vector3(point.x, ground_at.call(point.x, point.y), point.y)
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
