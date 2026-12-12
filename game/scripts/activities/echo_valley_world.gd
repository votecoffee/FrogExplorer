extends RefCounted

const Crossing = preload("res://scripts/activities/echo_valley_crossing.gd")
const DEFAULT_BEACON := Color("#8ccae0")
const STATIONS := {
 "lesson": {"title":"Learning Center", "at":Vector3(-7.5, 0, -6.5), "trim":"#e9bc7c"},
 "speech": {"title":"Speech Laboratory", "at":Vector3(7.5, 0, -6.5), "trim":"#9aafd5"},
 "arcade": {"title":"Practice Arcade", "at":Vector3(-7.5, 0, 5.5), "trim":"#7aa997"},
 "shop": {"title":"Reward Shop", "at":Vector3(7.5, 0, 5.5), "trim":"#ca8d71"}
}

static func nearest(point: Vector3) -> String:
 for id in STATIONS:
  var center: Vector3 = STATIONS[id].at
  var porch := center - center.normalized() * 2.8
  if point.distance_squared_to(porch) < 9.0:
   return id
 return ""

static func build(world) -> StandardMaterial3D:
 world.travel_bounds = Rect2(-27, -24, 54, 48)
 world.spawn_point = Vector3(0, 0.04, 4.2)
 world.spawn_heading = PI
 world.recovery_points.append(world.spawn_point)
 world.camera_far = 100
 world.overhead_view_offset = Vector3(0, 17, 11)
 world.dry_fog_density = 0.007
 var meadow: StandardMaterial3D = world.material("echo_meadow", Color("#6c805d"))
 _ground_material(world, meadow, WoodlandWorld.FLOOR_TEXTURES.grass_texture, .88)
 world._floor("echo_meadow", meadow.albedo_color)
 var loam: StandardMaterial3D = world.material("echo_trail", Color("#988c72"))
 _ground_material(world, loam, WoodlandWorld.FLOOR_TEXTURES.mud_texture, 1.35)
 var stone: StandardMaterial3D = world.material("echo_stone", Color("#6a7772"))
 var timber: StandardMaterial3D = world.material("echo_timber", Color("#6e4b38"))
 var beacon: StandardMaterial3D = world._light("echo_beacon", DEFAULT_BEACON)
 beacon.albedo_color = Color("#d9f5f1")
 world._box(Vector3(0, 0.006, 0), Vector3(3.4, 0.018, 32), loam)
 world._box(Vector3(0, 0.012, -.5), Vector3(17, 0.018, 2.8), loam)
 var flagstone := CylinderMesh.new()
 flagstone.top_radius = 2.15
 flagstone.bottom_radius = 2.25
 flagstone.height = 0.075
 flagstone.radial_segments = 12
 world.mesh_instance(flagstone, stone, Vector3(0, .027, 0))
 var crystal := PrismMesh.new()
 crystal.size = Vector3(.55, .9, .5)
 world.mesh_instance(crystal, beacon, Vector3(0, .73, 0))
 world._label("ECHO VALLEY", Vector3(0, 2.3, 0), .037)
 for id in STATIONS:
  _station(world, id, loam, stone, timber, beacon)
 _grove(world)
 world.echo_crossing = Crossing.new()
 world.add_child(world.echo_crossing)
 world.echo_crossing.build(world)
 return beacon

static func _ground_material(world, mat: StandardMaterial3D, texture_path: String, repeat_scale: float) -> void:
 if ResourceLoader.exists(texture_path):
  mat.albedo_texture = world._scenery_texture(texture_path)
  mat.uv1_triplanar = true
  mat.uv1_world_triplanar = true
  mat.uv1_scale = Vector3.ONE * repeat_scale
  mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

static func _station(world, id: String, path: Material, stone: Material, wood: Material, glow: Material) -> void:
 var station: Dictionary = STATIONS[id]
 var position: Vector3 = station.at
 var facing := -position.normalized()
 var along := Vector3(facing.x, 0.0, facing.z)
 var walk := position + along * 4.1
 world._box(walk + Vector3(0, .02, 0), Vector3(1.55, .028, 5.6), path, atan2(along.x, along.z))
 var cabin := Node3D.new()
 cabin.name = id.capitalize().replace(" ", "")
 world.add_child(cabin)
 cabin.position = position
 cabin.rotation.y = atan2(along.x, along.z)
 var wall: StandardMaterial3D = world.material("echo_wall_" + id, Color(station.trim).darkened(.21))
 var roof: StandardMaterial3D = world.material("echo_roof_" + id, Color(station.trim).darkened(.60))
 var window: StandardMaterial3D = world._light("echo_window_" + id, Color(station.trim))
 world._box(Vector3(0, .19, 0), Vector3(4.65, .37, 3.9), stone, 0, true, cabin)
 world._box(Vector3(0, 1.38, 0), Vector3(4.2, 2.1, 3.5), wall, 0, true, cabin)
 for height in [.57, .91, 1.25, 1.59, 1.93, 2.27]:
  world._box(Vector3(0, height, 1.755), Vector3(4.24, .022, .034), wood, 0, false, cabin)
 for side in [-1, 1]:
  var x: float = side * 2.12
  world._box(Vector3(x, 1.38, 1.78), Vector3(.14, 2.1, .16), wood, 0, false, cabin)
  world._box(Vector3(side * 1.33, 1.57, 1.784), Vector3(.76, .81, .083), wood, 0, false, cabin)
  world._box(Vector3(side * 1.33, 1.57, 1.832), Vector3(.61, .66, .018), window, 0, false, cabin)
  world._box(Vector3(side * 1.33, 1.57, 1.849), Vector3(.065, .67, .025), wood, 0, false, cabin)
  var slope: MeshInstance3D = world._box(Vector3(side * 1.12, 2.98, 0), Vector3(2.73, .19, 4.08), roof, 0, false, cabin)
  slope.rotation.z = side * -.40
 world._box(Vector3(0, 1.18, 1.803), Vector3(1.03, 1.67, .145), wood, 0, false, cabin)
 world._box(Vector3(0, .125, 2.09), Vector3(1.75, .235, .72), stone, 0, true, cabin)
 world._box(Vector3(0, 2.31, 1.9), Vector3(2.85, .34, .12), wood, 0, false, cabin)
 world._label(station.title, Vector3(0, 3.83, 2.17), .023, cabin)
 world._box(Vector3(-1.66, .65, 2.69), Vector3(.16, 1.3, .16), wood, 0, false, cabin)
 world._box(Vector3(-1.66, 1.36, 2.69), Vector3(.32, .29, .32), glow, 0, false, cabin)

static func _grove(world) -> void:
 var random := RandomNumberGenerator.new()
 random.seed = 1815
 var bark: StandardMaterial3D = world.material("echo_bark", Color("#5b4e3b"))
 var leaves: Array[Material] = []
 for color in ["#2b5846", "#376950", "#438367"]:
  leaves.append(world.material("echo_leaf_" + color, Color(color)))
 var trunk := CylinderMesh.new()
 trunk.top_radius = .066
 trunk.bottom_radius = .18
 trunk.height = 2.55
 trunk.radial_segments = 7
 var twig := CylinderMesh.new()
 twig.top_radius = .14
 twig.bottom_radius = 1.32
 twig.height = 2.52
 twig.radial_segments = 8
 for i in 40:
  var angle := i * TAU / 40 + random.randf_range(-.042, .042)
  var point := Vector3(cos(angle) * random.randf_range(20, 29), 0, sin(angle) * random.randf_range(16, 23))
  var scale: float = random.randf_range(.72, 1.47)
  world.mesh_instance(trunk, bark, point + Vector3.UP * scale * 1.25, Vector3.ONE * scale)
  for layer in 3:
   var width := 1.1 - .21 * layer
   var crown: MeshInstance3D = world.mesh_instance(twig, leaves[(i + layer) % leaves.size()],
     point + Vector3.UP * scale * (2.1 + layer * .99), Vector3(width, 1, width) * scale)
   crown.rotation.y = angle + .31 * layer
