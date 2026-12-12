extends Node3D

signal completed(total: int, independent: int)

const Curriculum = preload("res://scripts/activities/echo_valley_lessons.gd")
const VIEW_OFFSET := Vector3(0, 5.15, 3.25)
const STONES := [
 Vector2(-.94, .23), Vector2(0, .23), Vector2(.94, .23),
 Vector2(-.94, -.86), Vector2(0, -.86), Vector2(.94, -.86)
]
const CHECK_STONE := Vector2(0, 1.60)
const START := Vector3(0, .04, 1.05)
const REACH := .32
const CHECK := -2

var stones: Array[MeshInstance3D] = []
var letters: Array[Label3D] = []
var check_stone: MeshInstance3D
var check_sign: Label3D
var sign: Node3D
var idle: Material
var ready_tile: Material
var used: Material
var brass: Material
var voice: AudioStreamPlayer
var player: FrogPilot
var tasks: Array[Dictionary] = []
var draft: Array[int] = []
var previous_stone := -1
var cursor := 0
var independent := 0
var retried := false
var running := false
var finished := false
var status := ""

func build(world) -> void:
 position = Vector3(-6.4, 0, 10.9)
 var floor_mat: Material = world.material("echo_forge_floor", Color("#414e4f"))
 var border: Material = world.material("echo_forge_border", Color("#987e5a"))
 idle = world.material("echo_forge_idle", Color("#4e6260"))
 ready_tile = world.material("echo_forge_ready", Color("#449b81"))
 used = world.material("echo_forge_used", Color("#263b3b"))
 brass = world._light("echo_forge_check", Color("#e5aa5a"))
 world._box(Vector3(0, .015, -.28), Vector3(3.13, .03, 4.50), floor_mat, 0, false, self)
 for side in [-1, 1]:
  world._box(Vector3(side * 1.58, .045, -.28), Vector3(.09, .09, 4.6), border, 0, false, self)
 for z in [-2.53, 1.97]:
  world._box(Vector3(0, .045, z), Vector3(3.12, .09, .09), border, 0, false, self)
 for point: Vector2 in STONES:
  var at := Vector3(point.x, .065, point.y)
  stones.append(world._box(at, Vector3(.65, .07, .65), idle, 0, false, self))
  letters.append(_tile_label("", at + Vector3.UP * .22, .0058))
 var check_at := Vector3(CHECK_STONE.x, .065, CHECK_STONE.y)
 check_stone = world._box(check_at, Vector3(1.02, .07, .63), idle, 0, false, self)
 check_sign = _tile_label("Check", check_at + Vector3.UP * .21, .0046)
 check_sign.hide()
 sign = Node3D.new()
 add_child(sign)
 world._label("WORD FORGE", Vector3(0, .98, 2.17), .012, sign)
 voice = AudioStreamPlayer.new()
 add_child(voice)

func _tile_label(text: String, at: Vector3, pixel: float) -> Label3D:
 var label := Label3D.new()
 label.text = text
 label.position = at
 label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
 label.font_size = 54
 label.pixel_size = pixel
 label.outline_size = 12
 label.hide()
 add_child(label)
 return label

func supports(questions: Array[Dictionary]) -> bool:
 return not questions.is_empty() and questions.all(func(task: Dictionary) -> bool:
  return task.tiles.size() > 0 and task.choices.size() <= STONES.size()
 )

func begin(pilot: FrogPilot, questions: Array[Dictionary]) -> void:
 player = pilot
 tasks = questions
 cursor = 0
 independent = 0
 running = true
 finished = false
 sign.hide()
 reset_player()
 _prompt()

func stop() -> void:
 running = false
 finished = false
 voice.stop()
 sign.show()
 check_sign.hide()
 check_stone.material_override = idle
 for index in stones.size():
  stones[index].material_override = idle
  letters[index].hide()

func reset_player() -> void:
 previous_stone = -1
 player.arrive_at_default_size(to_global(START))

func replay() -> void:
 if not running or finished:
  return
 var path := Curriculum.audio_path(tasks[cursor].word)
 if ResourceLoader.exists(path):
  voice.stream = load(path)
  voice.play()

func draft_text() -> String:
 var task := tasks[cursor]
 var groups: Array[String] = []
 for index in draft:
  groups.append(task.choices[index])
 for blank in range(groups.size(), task.tiles.size()):
  groups.append("□")
 return "  ".join(groups)

func undo() -> void:
 if not running or finished or draft.is_empty():
  return
 draft.pop_back()
 status = "Step on the next letter group."
 _update_stones()

func tick() -> void:
 if not running or finished or player.paused or not player.is_on_floor():
  return
 var point := to_local(player.global_position)
 var at := Vector2(point.x, point.z)
 var stone := _stone_at(at) if absf(point.y) < .15 else -1
 if stone == previous_stone:
  return
 previous_stone = stone
 if stone == CHECK:
  _check_word()
 elif stone >= 0 and stone not in draft and draft.size() < tasks[cursor].tiles.size():
  draft.append(stone)
  status = "Step on Check when your word is ready." if draft.size() == tasks[cursor].tiles.size() else "Step on the next letter group."
  _update_stones()

func _stone_at(at: Vector2) -> int:
 if absf(at.x - CHECK_STONE.x) <= .50 and absf(at.y - CHECK_STONE.y) <= REACH:
  return CHECK
 for index in tasks[cursor].choices.size():
  var difference: Vector2 = at - STONES[index]
  if absf(difference.x) <= REACH and absf(difference.y) <= REACH:
   return index
 return -1

func _prompt() -> void:
 draft.clear()
 retried = false
 status = "Step on letter groups in order."
 _update_stones()
 replay()

func _update_stones() -> void:
 var task := tasks[cursor]
 for index in letters.size():
  var has_letter: bool = index < task.choices.size()
  letters[index].visible = has_letter
  stones[index].material_override = idle
  if has_letter:
   var taken := index in draft
   letters[index].text = task.choices[index]
   letters[index].modulate = Color("#9aaea4") if taken else Color("#fff3bd")
   stones[index].material_override = used if taken else ready_tile
 var full: bool = draft.size() == task.tiles.size()
 check_sign.text = "Check"
 check_sign.show()
 check_sign.modulate = Color("#fff3bd") if full else Color("#9aaea4")
 check_stone.material_override = brass if full else idle

func _check_word() -> void:
 var task := tasks[cursor]
 if draft.size() != task.tiles.size():
  status = "Fill the empty slots, then return to Check."
  return
 var spelled := ""
 for index in draft:
  spelled += task.choices[index]
 if spelled != task.word:
  retried = true
  status = "Listen again. Undo tiles to change your spelling."
  return
 if not retried:
  independent += 1
 cursor += 1
 if cursor == tasks.size():
  finished = true
  voice.stop()
  check_sign.text = "Done"
  completed.emit(tasks.size(), independent)
 else:
  reset_player()
  _prompt()
