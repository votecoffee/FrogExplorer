extends Node3D

signal completed(total: int, independent: int)
signal print_shown(text: String)

const Voice = preload("res://scripts/activities/echo_valley_voice.gd")
const VIEW_OFFSET := Vector3(0, 5.4, 3.85)
const START := Vector3(0, .04, 3.25)
const CLEARING := Vector3(0, .04, -2.51)
const SIGN_Z := [2.30, 1.05, -.20, -1.45]
const ANSWER_X := [-1.36, 0.0, 1.36]
const ANSWER_Z := -3.57
const CONTINUE_Z := -4.58
const INK := Color("#fff3bd")
const VISITED := Color("#bbeacb")
const CLUE := Color("#ffcc81")

var signs: Array[Label3D] = []
var markers: Array[MeshInstance3D] = []
var choices: Array[Label3D] = []
var next_sign: Label3D
var trail_sign: Node3D
var idle: Material
var open_marker: Material
var right_marker: Material
var wrong_marker: Material
var voice: Voice
var player: FrogPilot
var tasks: Array[Dictionary] = []
var story: Dictionary = {}
var seen: Array[int] = []
var cursor := 0
var independent := 0
var sign_index := -1
var printed_prompt := -1
var clue_signs: Array[int] = []
var lines_per_post := 1
var previous_choice := -1
var assisted := false
var report_review_steps: Array[String] = []
var heard_story := false
var answered := false
var running := false
var finished := false
var feedback := ""

func build(world) -> void:
 position = Vector3(16.1, 0, 4.6)
 var path: Material = world.material("echo_trail", Color("#756553"))
 var timber: Material = world.material("echo_story_post", Color("#624935"))
 var edge: Material = world.material("echo_story_edge", Color("#708078"))
 idle = world.material("echo_story_idle", Color("#4e6260"))
 open_marker = world.material("echo_story_choice", Color("#427265"))
 right_marker = world._light("echo_story_right", Color("#75ba7d"))
 wrong_marker = world.material("echo_story_retry", Color("#a15a46"))
 world._box(Vector3(0, .014, .79), Vector3(2.1, .028, 6.22), path, 0, false, self)
 world._box(Vector3(0, .016, -3.64), Vector3(4.10, .032, 2.70), edge, 0, false, self)
 for index in SIGN_Z.size():
  var side := -1.0 if index % 2 == 0 else 1.0
  var at := Vector3(side * .91, 0, SIGN_Z[index])
  world._box(at + Vector3.UP * .36, Vector3(.11, .72, .11), timber, 0, false, self)
  world._box(at + Vector3.UP * .73, Vector3(.44, .36, .16), timber, 0, false, self)
  signs.append(_label_at(str(index + 1), at + Vector3(0, 1.03, .09), .0042))
 for lane: float in ANSWER_X:
  var at := Vector3(lane, .065, ANSWER_Z)
  markers.append(world._box(at, Vector3(1.07, .075, .68), idle, 0, false, self))
  choices.append(_label_at("", at + Vector3.UP * .34, .0042))
  choices[-1].hide()
 var next_at := Vector3(0, .07, CONTINUE_Z)
 world._box(next_at, Vector3(1.35, .07, .57), timber, 0, false, self)
 next_sign = _label_at("Continue", next_at + Vector3.UP * .35, .0046)
 next_sign.hide()
 trail_sign = Node3D.new()
 add_child(trail_sign)
 world._label("STORY TRAIL", Vector3(0, .95, 3.65), .014, trail_sign)
 voice = Voice.new()
 add_child(voice)

func _label_at(text: String, at: Vector3, pixel: float) -> Label3D:
 var label := Label3D.new()
 label.text = text
 label.position = at
 label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
 label.font_size = 50
 label.pixel_size = pixel
 label.outline_size = 12
 label.modulate = INK
 add_child(label)
 return label

func supports(questions: Array[Dictionary], passage: Dictionary) -> bool:
 var count := int(passage.get("sentences_per_post", 1))
 return count > 0 and passage.sentences.size() == SIGN_Z.size() * count and not questions.is_empty() and questions.all(func(task: Dictionary) -> bool:
  return task.choices.size() == ANSWER_X.size() and not task.evidence.is_empty()
 )

func begin(pilot: FrogPilot, questions: Array[Dictionary], passage: Dictionary) -> void:
 stop()
 player = pilot
 tasks = questions
 story = passage
 lines_per_post = int(passage.get("sentences_per_post", 1))
 seen.clear()
 cursor = 0
 printed_prompt = -1
 independent = 0
 clue_signs.clear()
 assisted = false
 heard_story = false
 report_review_steps.clear()
 feedback = ""
 running = true
 trail_sign.hide()
 reset_player()

func stop() -> void:
 running = false
 finished = false
 answered = false
 voice.stop_reference()
 trail_sign.show()
 next_sign.hide()
 for sign in signs:
  sign.modulate = INK
 for index in choices.size():
  choices[index].hide()
  markers[index].material_override = idle

func reset_player() -> void:
 sign_index = -1
 previous_choice = -1
 _color_signs()
 player.arrive_at_default_size(to_global(CLEARING if reading_complete() else START))

func reading_complete() -> bool:
 return seen.size() == SIGN_Z.size()

func replay() -> void:
 if not running or finished:
  return
 if voice.speak(Voice.Curriculum.story_speech(story), story.id):
  heard_story = true

func hint() -> void:
 if not running or finished or answered or not reading_complete():
  return
 assisted = true
 var task := tasks[cursor]
 feedback = task.hint
 print_shown.emit(feedback)
 clue_signs.clear()
 if not task.has("report_step"):
  _mark_clue_posts(task.evidence)
 _color_signs()

func _mark_clue_posts(evidence: PackedInt32Array) -> void:
 for line: int in evidence:
  var sign := floori(float(line) / lines_per_post)
  if sign not in clue_signs:
   clue_signs.append(sign)

func text_for_hud() -> String:
 if sign_index >= 0:
  return "%d. %s" % [sign_index + 1, _post_text(sign_index)]
 if not reading_complete():
  return "Walk past the numbered posts to read the story."
 var prompt: String = tasks[cursor].prompt
 if printed_prompt != cursor:
  printed_prompt = cursor
  print_shown.emit(prompt)
 return prompt if feedback.is_empty() else "%s\n%s" % [prompt, feedback]

func tick() -> void:
 if not running or finished or player.paused or not player.is_on_floor():
  return
 var point := to_local(player.global_position)
 if absf(point.y) > .17:
  return
 _read_at(point)
 if not reading_complete():
  return
 if answered:
  if absf(point.x) <= .62 and absf(point.z - CONTINUE_Z) <= .29:
   _advance()
  return
 var choice := -1
 if absf(point.z - ANSWER_Z) <= .35:
  for index in ANSWER_X.size():
   if absf(point.x - float(ANSWER_X[index])) <= .51:
    choice = index
    break
 if choice >= 0 and choice != previous_choice:
  _answer(choice)
 previous_choice = choice

func _read_at(point: Vector3) -> void:
 sign_index = -1
 if absf(point.x) > 1.14:
  return
 for index in SIGN_Z.size():
  if absf(point.z - float(SIGN_Z[index])) > .47:
   continue
  sign_index = index
  if not index in seen:
   seen.append(index)
   print_shown.emit(_post_text(index))
   _color_signs()
   if reading_complete():
    _show_question()
  return

func _post_text(index: int) -> String:
 var start := index * lines_per_post
 return " ".join(story.sentences.slice(start, start + lines_per_post))

func _color_signs() -> void:
 for index in signs.size():
  signs[index].modulate = CLUE if index in clue_signs else VISITED if index in seen else INK

func _show_question() -> void:
 var task := tasks[cursor]
 print_shown.emit(" ".join(task.choices))
 for index in choices.size():
  choices[index].text = task.choices[index]
  choices[index].pixel_size = .0032 if story.has("meaning_term") else .0042
  choices[index].show()
  markers[index].material_override = open_marker

func _answer(index: int) -> void:
 var task := tasks[cursor]
 if task.choices[index] != task.word:
  assisted = true
  feedback = task.hint if task.has("report_step") else "Reread the signs, then try again."
  if task.has("report_step"):
   print_shown.emit(feedback)
  markers[index].material_override = wrong_marker
  return
 if not assisted and not heard_story:
  independent += 1
 answered = true
 clue_signs.clear()
 markers[index].material_override = right_marker
 if task.get("report_step") == "meaning":
  feedback = "That meaning fits. Now find the line that supports it."
 else:
  feedback = task.evidence_text
  if task.get("report_step") == "clue":
   _mark_clue_posts(task.evidence)
   print_shown.emit(feedback)
 _color_signs()
 next_sign.text = "Finish" if cursor == tasks.size() - 1 else "Continue"
 next_sign.show()

func _advance() -> void:
 var step: String = tasks[cursor].get("report_step", "")
 if assisted and not step.is_empty():
  report_review_steps.append(step)
 cursor += 1
 if cursor == tasks.size():
  finished = true
  voice.stop_reference()
  next_sign.text = "Done"
  completed.emit(tasks.size(), independent)
  return
 feedback = ""
 assisted = false
 answered = false
 clue_signs.clear()
 next_sign.hide()
 reset_player()
 _show_question()
