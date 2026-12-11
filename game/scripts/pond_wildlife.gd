extends Node3D
## Small, non-colliding animals authored at pond scale.

const SQUIRREL_PATH := [
 Vector2(1.60, 3.24), Vector2(.95, 3.74), Vector2(.22, 4.13), Vector2(-.72, 4.02), Vector2(-1.55, 4.36),
]
const DRAGONFLY_HOMES := [
 Vector3(1.25, .48, 1.33), Vector3(-1.45, .42, -.95), Vector3(.82, .51, -1.78), Vector3(2.48, .38, -.30),
]
const BASK_POINT := Vector2(2.79, 1.12)
const CALLS := [
 ["Crickets", preload("res://assets/audio/pond_cricket.tres"), Vector3(1.62, .21, 2.55), 1.3, 4.6, 8.2, -15.0],
 ["FrogCalls", preload("res://assets/audio/pond_frogs.tres"), Vector3(-2.15, .14, -1.16), 3.4, 9.5, 15.0, -11.0],
 ["Birdsong", preload("res://assets/audio/pond_bird.tres"), Vector3(2.62, 2.35, -.91), .7, 12.0, 18.0, -11.0],
]

var ground_at: Callable
var ambience_bus: StringName
var birds: Array[Node3D] = []
var dragonflies: Array[Node3D] = []
var swimming_turtle: Node3D
var basking_turtle: Node3D
var squirrel: Node3D
var time := 0.0
var next_wake := .8
var _wake: MeshInstance3D
var _wake_material: StandardMaterial3D
var _materials := {}
var _body := SphereMesh.new()
var _calls: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _audio_enabled := false


func _ready() -> void:
 _body.radial_segments = 10
 _body.rings = 6
 _rng.seed = 1374
 _audio_enabled = DisplayServer.get_name() != "headless"
 for cue in CALLS:
  var voice := AudioStreamPlayer3D.new()
  voice.name = cue[0]
  voice.stream = cue[1]
  voice.position = cue[2]
  voice.bus = ambience_bus
  voice.unit_size = 3.5
  voice.max_distance = 17.0
  voice.volume_db = cue[6]
  add_child(voice)
  _calls.append({"voice":voice, "at":cue[3], "interval":Vector2(cue[4], cue[5])})
 for i in 2:
  birds.append(_bird("Chickadee%d" % (i + 1)))
 for i in DRAGONFLY_HOMES.size():
  dragonflies.append(_dragonfly("Dragonfly%d" % (i + 1)))
 swimming_turtle = _turtle("SwimmingTurtle")
 _make_wake()
 basking_turtle = _turtle("BaskingTurtle")
 var bask := BASK_POINT
 basking_turtle.position = Vector3(bask.x, maxf(.035, ground_at.call(bask.x, bask.y)) + .055, bask.y)
 basking_turtle.rotation.y = -.81
 squirrel = _squirrel()
 _process(0.0)


func _animal(label: String) -> Node3D:
 var root := Node3D.new()
 root.name = label
 add_child(root)
 return root


func _paint(color: Color, sheet := false) -> StandardMaterial3D:
 if _materials.has(color):
  return _materials[color]
 var material := StandardMaterial3D.new()
 material.albedo_color = color
 material.roughness = .85
 if sheet:
  material.cull_mode = BaseMaterial3D.CULL_DISABLED
 _materials[color] = material
 return material


func _part(parent: Node3D, center: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
 var part := MeshInstance3D.new()
 part.mesh = _body
 part.material_override = _paint(color)
 part.position = center
 part.scale = size
 # The animals are small enough that separate moving shadows add little.
 part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(part)
 return part


func _wing(parent: Node3D, side: int, outline: PackedVector2Array, color: Color) -> Node3D:
 var pivot := Node3D.new()
 pivot.position.x = side * .022
 parent.add_child(pivot)
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(1, outline.size() - 1):
  for p in [outline[0], outline[i], outline[i + 1]]:
   surface.set_normal(Vector3.UP)
   surface.add_vertex(Vector3(side * p.x, 0.0, p.y))
 var wing := MeshInstance3D.new()
 wing.mesh = surface.commit()
 wing.material_override = _paint(color, true)
 wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 pivot.add_child(wing)
 return pivot


func _bird(label: String) -> Node3D:
 var bird := _animal(label)
 var slate := Color("#626864")
 var black := Color("#23272a")
 var cream := Color("#e3dfc3")
 _part(bird, Vector3(0, -.009, .014), Vector3(.083, .081, .162), cream)
 _part(bird, Vector3(0, .020, .017), Vector3(.083, .055, .152), slate)
 _part(bird, Vector3(0, .036, -.061), Vector3(.054, .057, .067), black)
 _part(bird, Vector3(0, .028, -.098), Vector3(.022, .017, .034), black)
 _part(bird, Vector3(0, .006, .100), Vector3(.044, .018, .114), slate)
 var pivots: Array[Node3D] = []
 for side in [-1, 1]:
  _part(bird, Vector3(.019 * side, .029, -.064), Vector3(.019, .026, .044), Color("#efe9d5"))
  pivots.append(_wing(bird, side, PackedVector2Array([
   Vector2(0, -.046), Vector2(.080, -.085), Vector2(.171, -.068), Vector2(.156, -.012),
   Vector2(.125, .036), Vector2(.072, .059), Vector2(0, .053),
  ]), Color("#424b4d")))
 bird.set_meta("wings", pivots)
 return bird


func _dragonfly(label: String) -> Node3D:
 var insect := _animal(label)
 _part(insect, Vector3(0, 0, .030), Vector3(.018, .021, .133), Color("#2e797b"))
 _part(insect, Vector3(0, 0, -.037), Vector3(.033, .026, .052), Color("#32665a"))
 _part(insect, Vector3(0, .009, -.065), Vector3(.039, .024, .025), Color("#294c42"))
 var pivots: Array[Node3D] = []
 for side in [-1, 1]:
  pivots.append(_wing(insect, side, PackedVector2Array([
   Vector2(0, -.032), Vector2(.083, -.058), Vector2(.111, -.047), Vector2(.087, -.026), Vector2(0, -.018),
  ]), Color("#adcbd0")))
  pivots.append(_wing(insect, side, PackedVector2Array([
   Vector2(0, -.013), Vector2(.092, .005), Vector2(.118, .023), Vector2(.068, .034), Vector2(0, .001),
  ]), Color("#b8d0c9")))
 insect.set_meta("wings", pivots)
 return insect


func _turtle(label: String) -> Node3D:
 var turtle := _animal(label)
 var olive := Color("#49614a")
 var bronze := Color("#ab8150")
 _part(turtle, Vector3(0, .006, 0), Vector3(.233, .057, .323), bronze)
 _part(turtle, Vector3(0, .039, .006), Vector3(.224, .105, .308), Color("#514936"))
 _part(turtle, Vector3(0, .044, -.173), Vector3(.062, .068, .103), olive)
 _part(turtle, Vector3(0, .029, -.116), Vector3(.049, .046, .119), olive)
 _part(turtle, Vector3(0, -.012, .167), Vector3(.034, .027, .071), olive)
 var legs: Array[Node3D] = []
 for side in [-1, 1]:
  _part(turtle, Vector3(.025 * side, .041, -.191), Vector3(.012, .012, .041), Color("#d7af61"))
  _part(turtle, Vector3(.025 * side, .057, -.197), Vector3(.011, .011, .010), Color("#242822"))
  for z in [-.085, .090]:
   var flipper := _part(turtle, Vector3(.106 * side, -.012, z), Vector3(.082, .034, .041), olive)
   legs.append(flipper)
 turtle.set_meta("legs", legs)
 return turtle


func _make_wake() -> void:
 # Separate decoration from the player ripple budget and splash physics.
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 24:
  var a := Vector3(cos(i * TAU / 24), 0, sin(i * TAU / 24))
  var b := Vector3(cos((i + 1) * TAU / 24), 0, sin((i + 1) * TAU / 24))
  for v in [a * .13, a * .16, b * .16, a * .13, b * .16, b * .13]:
   surface.set_normal(Vector3.UP)
   surface.add_vertex(v)
 _wake_material = StandardMaterial3D.new()
 _wake_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 _wake_material.cull_mode = BaseMaterial3D.CULL_DISABLED
 _wake_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 _wake = MeshInstance3D.new()
 _wake.name = "TurtleWake"
 _wake.mesh = surface.commit()
 _wake.material_override = _wake_material
 _wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 _wake.hide()
 add_child(_wake)


func _squirrel() -> Node3D:
 var animal := _animal("BankSquirrel")
 var russet := Color("#815134")
 var pale := Color("#ceac80")
 _part(animal, Vector3(0, .098, .013), Vector3(.126, .141, .237), russet)
 _part(animal, Vector3(0, .062, -.030), Vector3(.097, .091, .141), pale)
 _part(animal, Vector3(0, .135, -.126), Vector3(.099, .097, .117), russet)
 _part(animal, Vector3(0, .113, -.187), Vector3(.053, .043, .059), pale)
 _part(animal, Vector3(0, .122, -.211), Vector3(.025, .020, .022), Color("#272321"))
 for side in [-1, 1]:
  _part(animal, Vector3(.030 * side, .181, -.103), Vector3(.032, .056, .038), russet)
  _part(animal, Vector3(.041 * side, .146, -.154), Vector3(.012, .014, .011), Color("#272321"))
  for z in [-.099, .075]:
   _part(animal, Vector3(.046 * side, .023, z), Vector3(.053, .048, .071), russet)
 var tail := Node3D.new()
 tail.position = Vector3(0, .10, .10)
 animal.add_child(tail)
 var base := _part(tail, Vector3(0, .065, .077), Vector3(.106, .185, .215), Color("#71462e"))
 base.rotation.x = -.67
 var tip := _part(tail, Vector3(0, .185, .127), Vector3(.120, .203, .164), russet)
 tip.rotation.x = .25
 animal.set_meta("tail", tail)
 return animal


func _bird_position(t: float, phase: float) -> Vector3:
 var a := t * .72 + phase
 return Vector3(3.83 * cos(a), 1.12 + .34 * sin(a * 2.0 + phase), 2.80 * sin(a) - .48)


func _insect_position(t: float, index: int) -> Vector3:
 var phase := index * 1.97
 var stretch := sin(t * 1.22 + phase)
 return DRAGONFLY_HOMES[index] + Vector3(.48 * stretch * absf(stretch), .12 * sin(t * 4.6 + phase), .36 * sin(t * 2.23 + phase))


func _face(node: Node3D, towards: Vector3) -> void:
 node.rotation.y = atan2(-towards.x, -towards.z)


func _process(delta: float) -> void:
 time += delta
 for call in _calls:
  if time < call.at:
   continue
  if _audio_enabled:
   call.voice.pitch_scale = _rng.randf_range(.94, 1.06)
   call.voice.play()
  call.at = time + _rng.randf_range(call.interval.x, call.interval.y)
 for i in birds.size():
  var bird := birds[i]
  var phase := i * 2.04
  bird.position = _bird_position(time, phase)
  _face(bird, _bird_position(time + .04, phase) - bird.position)
  bird.rotation.z = -.21
  var amplitude := .24 + .63 * smoothstep(-.45, .75, sin(time * 2.45 + phase))
  var wings: Array = bird.get_meta("wings")
  wings[0].rotation.z = sin(time * 38.0 + phase) * amplitude
  wings[1].rotation.z = -wings[0].rotation.z
 for i in dragonflies.size():
  var insect := dragonflies[i]
  insect.position = _insect_position(time, i)
  _face(insect, _insect_position(time + .06, i) - insect.position)
  var wings: Array = insect.get_meta("wings")
  for n in wings.size():
   wings[n].rotation.z = sin(time * 84.0 - n * .55 + i) * .45 * (-1.0 if n >= 2 else 1.0)
 _update_turtles()
 _update_squirrel()

func stop_calls() -> void:
 _audio_enabled = false
 for call in _calls:
  call.voice.stop()


func _update_turtles() -> void:
 var a := time * .34 + .68
 var p := Vector3(.32 + 1.12 * cos(a), -.036 + .012 * sin(time * 3.0), .48 + .68 * sin(a))
 swimming_turtle.position = p
 _face(swimming_turtle, Vector3(-1.12 * sin(a), 0, .68 * cos(a)))
 var legs: Array = swimming_turtle.get_meta("legs")
 for i in legs.size():
  legs[i].rotation.y = (.24 if i < 2 else -.24) * sin(time * 4.1 + i * 1.5)
 if time >= next_wake:
  _wake.position = Vector3(p.x, .011, p.z)
  _wake.show()
  next_wake = time + 1.25
 if _wake.visible:
  var progress := clampf(1.0 - (next_wake - time) / 1.25, 0, 1)
  _wake.scale = Vector3.ONE * lerpf(.88, 2.65, progress)
  _wake_material.albedo_color = Color(.63, .76, .71, .27 * (1.0 - progress))
 basking_turtle.rotation.x = .038 + .015 * sin(time * 1.65)


func _update_squirrel() -> void:
 var count := SQUIRREL_PATH.size() - 1
 var stride := fposmod(time * .63 + .16, float(2 * count))
 var segment := int(stride)
 var progress := fposmod(stride, 1.0)
 var reverse := segment >= count
 var from_index := 2 * count - segment if reverse else segment
 var to_index := from_index - 1 if reverse else from_index + 1
 var start: Vector2 = SQUIRREL_PATH[from_index]
 var finish: Vector2 = SQUIRREL_PATH[to_index]
 var moving := smoothstep(.17, .94, progress)
 var p := start.lerp(finish, moving)
 var bound := sin(minf(moving * PI * 3.0, PI * 3.0))
 squirrel.position = Vector3(p.x, ground_at.call(p.x, p.y) + .043 * bound * bound, p.y)
 _face(squirrel, Vector3(finish.x - start.x, 0.0, finish.y - start.y))
 var tail: Node3D = squirrel.get_meta("tail")
 tail.rotation.x = .19 * sin(time * 7.8) + .08 * bound
 tail.rotation.z = .14 * sin(time * 4.1)
