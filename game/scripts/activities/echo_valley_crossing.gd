extends Node3D

signal completed(total: int, independent: int)

const WaterLily = preload("res://scripts/woodland_water_lily.gd")
const Curriculum = preload("res://scripts/activities/echo_valley_lessons.gd")
const ROWS := 3
const ROW_DISTANCE := 1.75
const PAD_RADIUS := 0.51
const PAD_SPACING := 0.66
const DECK_HEIGHT := 0.25
const POOL := Rect2(-1.59, -4.77, 3.18, 6.02)
const VIEW_OFFSET := Vector3(0, 4.8, 3.6)
const WORD_COLOR := Color("#fff3bd")
const RIGHT_COLOR := Color("#bdffa6")
const RETRY_COLOR := Color("#ffb38a")

var pads: Array[Array] = []
var tasks: Array[Dictionary] = []
var player: FrogPilot
var voice: AudioStreamPlayer
var sign: Node3D
var cursor := 0
var independent := 0
var retried := false
var running := false
var finished := false
var status := ""

func build(world) -> void:
 position = Vector3(-14.7, 0, 5.5)
 var water: StandardMaterial3D = world.material("echo_crossing_water", Color("#285e5b"), .37)
 var stone: StandardMaterial3D = world.material("echo_crossing_bank", Color("#657872"), .94)
 var lumber: StandardMaterial3D = world.material("echo_crossing_wood", Color("#957557"))
 var rim: StandardMaterial3D = world.material("echo_crossing_leaf_rim", Color("#345536"))
 var leaf_material := WaterLily.leaf_material()
 var middle: Vector2 = POOL.get_center()
 world._box(Vector3(middle.x, .025, middle.y), Vector3(POOL.size.x, .05, POOL.size.y), water, 0, false, self)
 for side in [-1, 1]:
  world._box(Vector3(side * 1.66, .075, middle.y), Vector3(.17, .15, 6.16), stone, 0, false, self)
 for edge in [POOL.position.y, POOL.end.y]:
  world._box(Vector3(0, .075, edge), Vector3(3.44, .15, .17), stone, 0, false, self)
 for row in ROWS + 1:
  var at := Vector3(0, 0, _dock_z(row))
  world._box(at + Vector3.UP * .105, Vector3(3.05, .21, .50), lumber, 0, true, self)
  for board in 3:
   var stripe := at + Vector3(0, .23, .16 * (board - 1))
   world._box(stripe, Vector3(3.06, .04, .15), lumber, 0, false, self)
  # The continuous surface keeps the launch position clear of plank seams.
  world._box(at + Vector3.UP * .23, Vector3(3.02, .04, .48), lumber, 0, true, self)
 for row in ROWS:
  var labels: Array[Label3D] = []
  for side in [-1, 1]:
   var at := Vector3(side * PAD_SPACING, DECK_HEIGHT, -row * ROW_DISTANCE)
   var edge := CylinderMesh.new()
   edge.height = .12
   edge.top_radius = PAD_RADIUS
   edge.bottom_radius = PAD_RADIUS * .92
   edge.radial_segments = 32
   world.mesh_instance(edge, rim, at - Vector3.UP * .06, Vector3.ONE, self)
   var leaf := WaterLily.leaf(row, true)
   world.mesh_instance(leaf, leaf_material, at, Vector3(PAD_RADIUS * 1.03, 1, PAD_RADIUS * 1.03), self)
   _pad_surface(at)
   var label := Label3D.new()
   label.position = at + Vector3.UP * .42
   label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
   label.font_size = 57
   label.pixel_size = .0060
   label.outline_size = 13
   add_child(label)
   labels.append(label)
  pads.append(labels)
 sign = Node3D.new()
 add_child(sign)
 world._label("LILY PAD CROSSING", Vector3(0, 1.17, 1.72), .010, sign)
 voice = AudioStreamPlayer.new()
 add_child(voice)

func _pad_surface(at: Vector3) -> void:
 var body := StaticBody3D.new()
 body.position = at - Vector3.UP * .06
 add_child(body)
 var hitbox := CollisionShape3D.new()
 var cylinder := CylinderShape3D.new()
 cylinder.radius = PAD_RADIUS
 cylinder.height = .12
 hitbox.shape = cylinder
 body.add_child(hitbox)

func _dock_z(row: int) -> float:
 return (.5 - row) * ROW_DISTANCE

func dock_point(row: int) -> Vector3:
 return to_global(Vector3(0, DECK_HEIGHT + .035, _dock_z(row)))

func supports(questions: Array[Dictionary]) -> bool:
 return questions.size() == ROWS and questions.all(func(task: Dictionary) -> bool: return task.choices.size() == 2)

func reset_player() -> void:
 player.arrive_at_default_size(dock_point(cursor))

func begin(pilot: FrogPilot, questions: Array[Dictionary]) -> void:
 stop()
 player = pilot
 tasks = questions
 running = true
 sign.hide()
 cursor = 0
 independent = 0
 retried = false
 status = "Land on the pad with the word you hear."
 reset_player()
 _prompt()

func stop() -> void:
 running = false
 finished = false
 sign.show()
 voice.stop()
 for labels in pads:
  for label in labels:
   label.hide()

func replay() -> void:
 if not running or finished:
  return
 var path := Curriculum.audio_path(tasks[cursor].word)
 if ResourceLoader.exists(path):
  voice.stream = load(path)
  voice.play()

func _prompt() -> void:
 var choices: Array = tasks[cursor].choices
 for index in choices.size():
  var label: Label3D = pads[cursor][index]
  label.text = choices[index]
  label.modulate = WORD_COLOR
  label.show()
 replay()

func tick() -> void:
 if not running or finished or player.paused or not player.is_on_floor():
  return
 var local := to_local(player.global_position)
 if local.y < .08 and POOL.has_point(Vector2(local.x, local.z)):
  status = "Back on the dock. Try another hop."
  player.reset_position(dock_point(cursor))
  return
 if absf(local.y - DECK_HEIGHT) > .045:
  return
 for index in pads[cursor].size():
  var side := -PAD_SPACING if index == 0 else PAD_SPACING
  if Vector2(local.x - side, local.z + ROW_DISTANCE * cursor).length_squared() <= PAD_RADIUS * PAD_RADIUS:
   _land(index)
   return

func _land(index: int) -> void:
 var task := tasks[cursor]
 var label: Label3D = pads[cursor][index]
 if task.choices[index] != task.word:
  retried = true
  status = "Try again. Listen for the sound that differs."
  label.modulate = RETRY_COLOR
  player.reset_position(dock_point(cursor))
  return
 label.modulate = RIGHT_COLOR
 pads[cursor][1 - index].hide()
 if not retried:
  independent += 1
 retried = false
 cursor += 1
 player.reset_position(dock_point(cursor))
 if cursor == tasks.size():
  finished = true
  voice.stop()
  completed.emit(tasks.size(), independent)
 else:
  status = "Good landing. Listen for the next word."
  _prompt()
