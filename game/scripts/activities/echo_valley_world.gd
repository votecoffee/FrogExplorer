extends RefCounted

const Crossing = preload("res://scripts/activities/echo_valley_crossing.gd")
const WordForge = preload("res://scripts/activities/echo_valley_word_forge.gd")
const StoryWalk = preload("res://scripts/activities/echo_valley_story_walk.gd")
const Lookout = preload("res://scripts/activities/echo_valley_lookout.gd")
const Journal = preload("res://scripts/activities/echo_valley_progress.gd")
const DEFAULT_BEACON := Color("#8ccae0")
const CRYSTAL_ENTRANCE := Vector3(0, 0, -3.8)
const CRYSTAL_CENTER := Vector3(0, 0, -5.65)
const DORMANT_CRYSTAL := Color("#546961")
const DOOR_ENTRY_RADIUS := 1.05
const DOOR_EXIT_RADIUS := 1.55
const STATIONS := {
 "lesson": {"title":"Learning Center", "at":Vector3(-7.5, 0, -6.5), "trim":"#e9bc7c"},
 "speech": {"title":"Speech Laboratory", "at":Vector3(7.5, 0, -6.5), "trim":"#9aafd5"},
 "arcade": {"title":"Practice Arcade", "at":Vector3(-7.5, 0, 5.5), "trim":"#7aa997"},
 "spelling_bee": {"title":"Spelling Bee", "at":Vector3(0, 0, 12.8)},
 "shop": {"title":"Reward Shop", "at":Vector3(7.5, 0, 5.5), "trim":"#ca8d71"}
}

static func nearest(point: Vector3) -> String:
 for id in STATIONS:
  if point.distance_squared_to(doorway_center(id)) < 9.0:
   return id
 if point.distance_squared_to(CRYSTAL_ENTRANCE) < 5.3:
  return "crystals"
 if point.y >= Lookout.DECK_HEIGHT - .14 and point.distance_squared_to(Lookout.READING_BENCH) < 2.25:
  return "lookout"
 return ""

static func doorway_center(id: String) -> Vector3:
 var center: Vector3 = STATIONS[id].at
 return center - center.normalized() * 2.8

static func doorway_at(point: Vector3, held := "") -> String:
 if point.y < -.15 or point.y > .8:
  return ""
 for id: String in STATIONS:
  var door := doorway_center(id)
  var radius := DOOR_EXIT_RADIUS if id == held else DOOR_ENTRY_RADIUS
  if Vector2(point.x - door.x, point.z - door.z).length_squared() <= radius * radius:
   return id
 return ""

static func station_title(id: String) -> String:
 match id:
  "crystals": return "Crystal Garden"
  "lookout": return "Story Trail"
  _: return STATIONS[id].title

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
  if id == "spelling_bee":
   _bee_pavilion(world, timber)
  else:
   _station(world, id, loam, stone, timber, beacon)
 _crystal_garden(world, stone)
 world.echo_lookout = Lookout.new()
 world.add_child(world.echo_lookout)
 world.echo_lookout.build(world, loam)
 _grove(world)
 world.echo_crossing = Crossing.new()
 world.add_child(world.echo_crossing)
 world.echo_crossing.build(world)
 world.echo_forge = WordForge.new()
 world.add_child(world.echo_forge)
 world.echo_forge.build(world)
 world.echo_story_walk = StoryWalk.new()
 world.add_child(world.echo_story_walk)
 world.echo_story_walk.build(world)
 return beacon

static func _crystal_garden(world, stone: Material) -> void:
 var court := CylinderMesh.new()
 court.top_radius = 2.64
 court.bottom_radius = 2.74
 court.height = .045
 court.radial_segments = 32
 world.mesh_instance(court, stone, CRYSTAL_CENTER + Vector3.UP * .023)
 var inlay := TorusMesh.new()
 inlay.inner_radius = 2.16
 inlay.outer_radius = 2.21
 inlay.rings = 48
 inlay.ring_segments = 6
 world.echo_crystal_ring = world.material("echo_crystal_ring", Color("#56665e"))
 world.mesh_instance(inlay, world.echo_crystal_ring, CRYSTAL_CENTER + Vector3.UP * .055)
 var shaft := CylinderMesh.new()
 shaft.height = .62
 shaft.top_radius = .19
 shaft.bottom_radius = .23
 shaft.radial_segments = 6
 var tip := CylinderMesh.new()
 tip.height = .39
 tip.top_radius = 0
 tip.bottom_radius = shaft.top_radius
 tip.radial_segments = 6
 var positions := [Vector3(-1.52, 0, .03), Vector3(0, 0, -1.11), Vector3(1.52, 0, .03)]
 var footing: StandardMaterial3D = world.material("echo_crystal_footing", Color("#3f5753"))
 for index in Journal.CRYSTALS.size():
  var crystal: Dictionary = Journal.CRYSTALS[index]
  var center: Vector3 = CRYSTAL_CENTER + positions[index]
  var base := Node3D.new()
  world.add_child(base)
  base.position = center
  world._box(Vector3.UP * .15, Vector3(.96, .30, .86), footing, 0, true, base)
  world._box(Vector3.UP * .325, Vector3(.81, .07, .73), stone, 0, false, base)
  var glow: StandardMaterial3D = world.material("echo_crystal_" + str(crystal.id), DORMANT_CRYSTAL, .42)
  glow.emission = Color(crystal.color)
  _crystal_point(world, base, shaft, tip, glow, Vector3.UP * .36, 1, index * .32, 0)
  _crystal_point(world, base, shaft, tip, glow, Vector3(-.24, .36, .12), .50, -.54, .30)
  _crystal_point(world, base, shaft, tip, glow, Vector3(.24, .36, .15), .61, .54, -.33)
  var light := OmniLight3D.new()
  light.light_color = Color(crystal.color)
  light.light_energy = .6
  light.omni_range = 1.65
  light.position = Vector3.UP * .63
  light.hide()
  base.add_child(light)
  world._label(crystal.title, Vector3(0, 1.56, .04), .012, base)
  world.echo_crystals[crystal.id] = {"material":glow, "light":light}

static func _crystal_point(world, base: Node3D, shaft: CylinderMesh, tip: CylinderMesh,
 glow: Material, at: Vector3, scale: float, yaw: float, tilt: float) -> void:
 var point := Node3D.new()
 base.add_child(point)
 point.position = at
 point.rotation = Vector3(0, yaw, tilt)
 point.scale = Vector3.ONE * scale
 world.mesh_instance(shaft, glow, Vector3.UP * shaft.height * .5, Vector3.ONE, point)
 world.mesh_instance(tip, glow, Vector3.UP * (shaft.height + tip.height * .5), Vector3.ONE, point)

static func set_crystals(world, lit: Array[String]) -> void:
 for crystal: Dictionary in Journal.CRYSTALS:
  var node: Dictionary = world.echo_crystals[crystal.id]
  var active: bool = crystal.id in lit
  var tint := Color(crystal.color)
  node.material.albedo_color = tint.darkened(.27) if active else DORMANT_CRYSTAL
  node.material.emission_enabled = active
  node.material.emission_energy_multiplier = .65
  node.light.visible = active
 var complete := lit.size() == Journal.CRYSTALS.size()
 var ring: StandardMaterial3D = world.echo_crystal_ring
 ring.albedo_color = Color("#e0ce8e") if complete else Color("#56665e")
 ring.emission = Color("#ffde9b")
 ring.emission_energy_multiplier = .5
 ring.emission_enabled = complete
 world.echo_lookout.set_restored(complete)

static func _ground_material(world, mat: StandardMaterial3D, texture_path: String, repeat_scale: float) -> void:
 if ResourceLoader.exists(texture_path):
  mat.albedo_texture = world._scenery_texture(texture_path)
  mat.uv1_triplanar = true
  mat.uv1_world_triplanar = true
  mat.uv1_scale = Vector3.ONE * repeat_scale
  mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

static func _bee_pavilion(world, timber: Material) -> void:
 var pavilion := Node3D.new()
 pavilion.name = "SpellingBeePavilion"
 world.add_child(pavilion)
 pavilion.position = STATIONS.spelling_bee.at
 var deck: StandardMaterial3D = world.material("echo_bee_deck", Color("#a57b48"))
 var roof: StandardMaterial3D = world.material("echo_bee_roof", Color("#c08a34"))
 var lantern: StandardMaterial3D = world._light("echo_bee_lantern", Color("#f8ce7e"))
 var platform := CylinderMesh.new()
 platform.radial_segments = 6
 platform.top_radius = 2.73
 platform.bottom_radius = 2.79
 platform.height = .07
 world.mesh_instance(platform, deck, Vector3(0, .019, 0), Vector3.ONE, pavilion)
 var canopy := CylinderMesh.new()
 canopy.radial_segments = 6
 canopy.bottom_radius = 2.92
 canopy.top_radius = .48
 canopy.height = .87
 world.mesh_instance(canopy, roof, Vector3(0, 3.13, 0), Vector3.ONE, pavilion)
 for index in 6:
  var angle := TAU * float(index) / 6.0
  var corner := Vector3(cos(angle), 0, sin(angle)) * 2.48
  world._box(corner + Vector3.UP * 1.38, Vector3(.14, 2.72, .14), timber, 0, false, pavilion)
 world._box(Vector3(0, 2.43, -2.48), Vector3(2.8, .37, .15), timber, 0, false, pavilion)
 world._label("SPELLING BEE", Vector3(0, 3.88, -2.63), .025, pavilion)
 world._box(Vector3(0, .40, 1.23), Vector3(.80, .74, .49), timber, 0, false, pavilion)
 world._box(Vector3(0, .80, 1.23), Vector3(1.04, .095, .68), deck, 0, false, pavilion)
 for side: float in [-1.0, 1.0]:
  world._box(Vector3(side * 1.65, .36, .64), Vector3(.47, .14, 1.54), timber, 0, false, pavilion)
  world._box(Vector3(side * 1.72, .86, -2.43), Vector3(.16, 1.69, .16), timber, 0, false, pavilion)
  world._box(Vector3(side * 1.72, 1.71, -2.43), Vector3(.28, .28, .28), lantern, 0, false, pavilion)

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
  if point.z < -13.5 and absf(point.x) < 3.1:
   continue
  world.mesh_instance(trunk, bark, point + Vector3.UP * scale * 1.25, Vector3.ONE * scale)
  for layer in 3:
   var width := 1.1 - .21 * layer
   var crown: MeshInstance3D = world.mesh_instance(twig, leaves[(i + layer) % leaves.size()],
     point + Vector3.UP * scale * (2.1 + layer * .99), Vector3(width, 1, width) * scale)
   crown.rotation.y = angle + .31 * layer
