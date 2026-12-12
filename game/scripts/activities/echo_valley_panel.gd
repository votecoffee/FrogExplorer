extends Control

signal dismissed
signal beacon_changed(color: Color)

const Curriculum = preload("res://scripts/activities/echo_valley_lessons.gd")
const Journal = preload("res://scripts/activities/echo_valley_progress.gd")
const Microphone = preload("res://scripts/activities/echo_valley_microphone.gd")
const TITLES := {
 "lesson":"Learning Center", "placement":"Placement", "review":"Review",
 "crossing":"Lily Pad Crossing", "forge":"Word Forge", "speech":"Speech Laboratory",
 "arcade":"Practice Arcade", "shop":"Reward Shop", "journal":"Progress"
}
const MINT := Color("#a8e1c0")
const GOLD := Color("#f1c682")

var curriculum := Curriculum.new()
var journal := Journal.new()
var microphone: Node
var audio_reference: AudioStreamPlayer
var body: VBoxContainer
var balance: Label
var section_title: Label
var back_button: Button
var footer: Label
var feedback: Label
var listen: Button
var mode := ""
var selected := 0
var round_questions: Array[Dictionary] = []
var cursor := 0
var correct := 0
var independent := 0
var first_gap := -1
var assisted := false
var revealed := false
var selected_tiles: Array[int] = []
var tile_bar: HBoxContainer
var built_word: Label
var check_word: Button
var undo_tile: Button

func _ready() -> void:
 set_anchors_and_offsets_preset(PRESET_FULL_RECT)
 theme = Theme.new()
 theme.default_font_size = 19
 theme.set_stylebox("normal", "Button", _surface("#203d3c", "#45625b"))
 theme.set_stylebox("hover", "Button", _surface("#30564b", "#87c4a3"))
 theme.set_stylebox("pressed", "Button", _surface("#326650", "#a8e1c0"))
 theme.set_stylebox("disabled", "Button", _surface("#182b2d", "#2d4342"))
 var focus := _surface("#00000000", "#f1c682", 2)
 focus.draw_center = false
 theme.set_stylebox("focus", "Button", focus)
 var dim := ColorRect.new()
 dim.color = Color("#09171cc9")
 add_child(dim)
 dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
 var panel := PanelContainer.new()
 panel.add_theme_stylebox_override("panel", _surface("#112624", "#678c7b", 2, 24))
 add_child(panel)
 panel.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
 panel.offset_left = 202
 panel.offset_right = -202
 panel.offset_top = 54
 panel.offset_bottom = -56
 var layout := VBoxContainer.new()
 layout.add_theme_constant_override("separation", 12)
 panel.add_child(layout)
 var top := _row(layout)
 var heading := VBoxContainer.new()
 heading.size_flags_horizontal = SIZE_EXPAND_FILL
 top.add_child(heading)
 _label(heading, "Echo Valley", 34, GOLD)
 section_title = _label(heading, "", 18, MINT)
 balance = _label(top, "", 19, GOLD)
 balance.autowrap_mode = TextServer.AUTOWRAP_OFF
 balance.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 back_button = _button(top, "Close", _back)
 layout.add_child(HSeparator.new())
 var scroll := ScrollContainer.new()
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 scroll.follow_focus = true
 scroll.size_flags_vertical = SIZE_EXPAND_FILL
 layout.add_child(scroll)
 body = VBoxContainer.new()
 body.size_flags_horizontal = SIZE_EXPAND_FILL
 body.add_theme_constant_override("separation", 12)
 scroll.add_child(body)
 layout.add_child(HSeparator.new())
 footer = _label(layout, "Arrows or D-pad to move · Enter or A to select · Esc or B to go back", 15, MINT)
 audio_reference = AudioStreamPlayer.new()
 add_child(audio_reference)
 microphone = Microphone.new()
 add_child(microphone)
 hide()

func _surface(fill: String, edge: String, width := 1, padding := 12) -> StyleBoxFlat:
 var style := StyleBoxFlat.new()
 style.bg_color = Color(fill)
 style.border_color = Color(edge)
 style.set_border_width_all(width)
 style.set_corner_radius_all(9)
 style.content_margin_top = padding
 style.content_margin_bottom = padding
 style.content_margin_left = padding
 style.content_margin_right = padding
 return style

func _label(parent: Control, value: String, size := 19, color := Color("#e3ece7")) -> Label:
 var label := Label.new()
 label.text = value
 label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 label.add_theme_font_size_override("font_size", size)
 label.add_theme_color_override("font_color", color)
 parent.add_child(label)
 return label

func _button(parent: Control, value: String, action: Callable) -> Button:
 var button := Button.new()
 button.text = value
 button.custom_minimum_size.y = 43
 button.pressed.connect(action)
 parent.add_child(button)
 return button

func _row(parent: Control) -> HBoxContainer:
 var row := HBoxContainer.new()
 row.add_theme_constant_override("separation", 12)
 parent.add_child(row)
 return row

func open_station(station := "") -> void:
 show()
 match station:
  "lesson": _learning_center()
  "speech": _speech()
  "arcade": _arcade()
  "shop": _shop()
  _: _hub()

func close() -> void:
 if not visible:
  return
 microphone.clear()
 audio_reference.stop()
 hide()
 dismissed.emit()

const PAD_SIDES := {
 JOY_BUTTON_DPAD_LEFT:SIDE_LEFT, JOY_BUTTON_DPAD_UP:SIDE_TOP,
 JOY_BUTTON_DPAD_RIGHT:SIDE_RIGHT, JOY_BUTTON_DPAD_DOWN:SIDE_BOTTOM
}

func _input(event: InputEvent) -> void:
 if not visible or (event is InputEventKey and event.echo):
  return
 if event is InputEventJoypadButton:
  var button: JoyButton = event.button_index
  if button in PAD_SIDES or button in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_Y]:
   get_viewport().set_input_as_handled()
   if event.pressed:
    _gamepad(button)
 elif event.is_action_pressed("ui_cancel"):
  get_viewport().set_input_as_handled()
  _back()
 elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_L:
  get_viewport().set_input_as_handled()
  _replay()

func _gamepad(button: JoyButton) -> void:
 var focus := get_viewport().gui_get_focus_owner()
 if button == JOY_BUTTON_B:
  _back()
 elif button == JOY_BUTTON_Y:
  _replay()
 elif button == JOY_BUTTON_A and focus is Button and not focus.disabled:
  if focus is OptionButton:
   focus.show_popup()
  else:
   focus.pressed.emit()
 elif focus != null and button in PAD_SIDES:
  if focus is OptionButton and button in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
   var step := 1 if button == JOY_BUTTON_DPAD_RIGHT else -1
   var index := posmod(focus.selected + step, focus.item_count)
   focus.select(index)
   focus.item_selected.emit(index)
  else:
   var neighbor := focus.find_valid_focus_neighbor(PAD_SIDES[button])
   if neighbor != null:
    neighbor.grab_focus()

func _replay() -> void:
 if is_instance_valid(listen) and not listen.disabled:
  listen.pressed.emit()

func _back() -> void:
 if mode.is_empty():
  close()
 else:
  _hub()

func _begin_screen(next_mode: String, subtitle := "") -> void:
 mode = next_mode
 microphone.clear()
 audio_reference.stop()
 listen = null
 for child in body.get_children():
  body.remove_child(child)
  child.queue_free()
 var scroll := body.get_parent() as ScrollContainer
 scroll.set_deferred("scroll_vertical", 0)
 section_title.text = subtitle if not subtitle.is_empty() else TITLES.get(mode, "Woodland Outpost")
 balance.text = "%d fireflies" % journal.fireflies
 back_button.text = "Close" if mode.is_empty() else "Outpost"
 footer.text = "Arrows or D-pad to move · Enter or A to select · Esc or B to go back"

func _save_progress() -> void:
 if journal.save() != OK:
  footer.text = "Progress could not be saved. This session can still be played."

func _now() -> int:
 return int(Time.get_unix_time_from_system())

func _hub() -> void:
 _begin_screen("")
 _label(body, "Choose a station", 28)
 for id in ["lesson", "arcade", "speech", "shop", "journal"]:
  var button := _button(body, TITLES[id], open_station.bind(id) if id != "journal" else _progress_screen)
  if id == "lesson":
   button.grab_focus()
 if journal.load_failed:
  footer.text = "The existing progress file could not be opened. Practice is available for this session."

func _picker(index: int) -> OptionButton:
 var chooser := OptionButton.new()
 chooser.custom_minimum_size.y = 43
 for lesson in curriculum.lessons:
  chooser.add_item("%s  ·  %s" % [lesson.title, lesson.unit])
 chooser.select(index)
 chooser.item_selected.connect(func(value: int) -> void: selected = value)
 body.add_child(chooser)
 return chooser

func _learning_center() -> void:
 _begin_screen("lesson")
 selected = journal.suggested(curriculum.lessons, _now())
 var index := _checkpoint_index()
 if index >= 0:
  _button(body, "Resume " + str(curriculum.lessons[index].title), _start_round.bind("lesson", index, true)).grab_focus()
 _label(body, "Choose a lesson or check where to start.", 26)
 _picker(selected)
 var lesson_button := _button(body, "Open lesson", func() -> void: _introduction(selected))
 if index < 0:
  lesson_button.grab_focus()
 _button(body, "Check where to start", _start_round.bind("placement", 0))
 var due := int(journal.record(curriculum.lessons[selected].id).get("due", 0))
 _button(body, "Review due: " + str(curriculum.lessons[selected].title), _start_round.bind("review", selected)).visible = due > 0 and due <= _now()

func _introduction(index: int) -> void:
 _begin_screen("lesson", "Learning Center  /  " + str(curriculum.lessons[index].title))
 var lesson: Dictionary = curriculum.lessons[index]
 _label(body, lesson.title, 31, GOLD)
 _label(body, lesson.rule, 22)
 listen = _button(body, "Listen · " + str(lesson.example), _play.bind(lesson.example))
 listen.grab_focus()
 if lesson.id == "silent-e":
  var pair := _row(body)
  for word in ["cap", "cape", "hop", "hope"]:
   _button(pair, word, _play.bind(word)).size_flags_horizontal = SIZE_EXPAND_FILL
 _button(body, "Start lesson", _start_round.bind("lesson", index))
 if journal.record(lesson.id).get("completed", false):
  _button(body, "Practice review", _start_round.bind("review", index))

func _arcade() -> void:
 _begin_screen("arcade")
 _label(body, "Pick a pattern for the outpost games.", 25)
 _picker(journal.suggested(curriculum.lessons, _now()))
 _button(body, "Lily Pad Crossing · match the word you hear", func() -> void: _start_round("crossing", selected)).grab_focus()
 _button(body, "Word Forge · build the word from tiles", func() -> void: _start_round("forge", selected))
 _button(body, "Echo Chamber · read a word and listen back", _speech)

func _checkpoint_index() -> int:
 var id: String = str(journal.checkpoint.get("lesson", ""))
 return curriculum.lessons.find_custom(func(lesson: Dictionary) -> bool: return lesson.id == id)

func _start_round(kind: String, index: int, resume := false) -> void:
 selected = index
 round_questions = curriculum.questions(kind, index)
 if round_questions.is_empty():
  _hub()
  return
 cursor = 0
 correct = 0
 independent = 0
 first_gap = -1
 assisted = false
 if resume:
  cursor = clampi(int(journal.checkpoint.get("cursor", 0)), 0, round_questions.size() - 1)
  correct = clampi(int(journal.checkpoint.get("correct", 0)), 0, cursor)
  independent = clampi(int(journal.checkpoint.get("independent", 0)), 0, correct)
  assisted = bool(journal.checkpoint.get("assisted", false))
 _question(kind)

func _question(kind: String) -> void:
 var task := round_questions[cursor]
 var lesson: Dictionary = curriculum.lessons[task.lesson]
 var show_skill := kind != "placement"
 _begin_screen(kind, "%s  /  %s" % [TITLES[kind], lesson.title] if show_skill else "Placement")
 revealed = false
 selected_tiles.clear()
 _label(body, "Exercise %d of %d" % [cursor + 1, round_questions.size()], 17, MINT)
 _label(body, "Build the word you hear." if task.kind == "build" else "Which word did you hear?", 29)
 listen = _button(body, "Listen  ·  L / Y", _play.bind(task.word))
 listen.grab_focus()
 if task.kind == "build":
  built_word = _label(body, "□ ".repeat(task.tiles.size()).strip_edges(), 34, GOLD)
  tile_bar = _row(body)
  for i in task.choices.size():
   var button := _button(tile_bar, task.choices[i], _add_tile.bind(i))
   button.size_flags_horizontal = SIZE_EXPAND_FILL
   button.add_theme_font_size_override("font_size", 26)
  var actions := _row(body)
  undo_tile = _button(actions, "Undo tile", _remove_tile)
  undo_tile.disabled = true
  check_word = _button(actions, "Check word", _check_tiles)
  check_word.disabled = true
 else:
  var choices := _row(body)
  for word in task.choices:
   var pick := _button(choices, word, _answer.bind(word))
   pick.size_flags_horizontal = SIZE_EXPAND_FILL
   pick.add_theme_font_size_override("font_size", 30)
   pick.custom_minimum_size.y = 70
   if kind == "crossing":
    pick.add_theme_stylebox_override("normal", _surface("#2b5141", "#78a384", 2, 15))
    pick.add_theme_stylebox_override("hover", _surface("#396d4a", "#a8e1c0", 2, 15))
 feedback = _label(body, "", 20, MINT)
 var controls := _row(body)
 if kind != "placement":
  _button(controls, "Hint", _hint.bind(lesson.rule))
 _button(controls, "Skip", _skip)
 _checkpoint()

func _play(word: String) -> void:
 var path := Curriculum.audio_path(word)
 if not ResourceLoader.exists(path):
  footer.text = "This recording is unavailable."
  return
 microphone.stop_playback()
 audio_reference.stream = load(path)
 audio_reference.play()
 if AudioServer.is_bus_mute(0):
  footer.text = "Game audio is muted. Close the outpost and press M to unmute."

func _add_tile(index: int) -> void:
 if not index in selected_tiles and selected_tiles.size() < round_questions[cursor].tiles.size():
  selected_tiles.append(index)
  _show_tiles()

func _remove_tile() -> void:
 if not selected_tiles.is_empty():
  selected_tiles.pop_back()
  _show_tiles()

func _show_tiles() -> void:
 var task := round_questions[cursor]
 var letters: Array[String] = []
 for index in selected_tiles:
  letters.append(task.choices[index])
 for blank in range(letters.size(), task.tiles.size()):
  letters.append("□")
 built_word.text = "  ".join(letters)
 for index in tile_bar.get_child_count():
  var button: Button = tile_bar.get_child(index)
  button.disabled = index in selected_tiles or selected_tiles.size() == task.tiles.size()
 undo_tile.disabled = selected_tiles.is_empty()
 check_word.disabled = selected_tiles.size() != task.tiles.size()
 if not check_word.disabled:
  check_word.grab_focus()
 else:
  for child in tile_bar.get_children():
   if not child.disabled:
    child.grab_focus()
    break

func _check_tiles() -> void:
 var task := round_questions[cursor]
 var spelling := ""
 for index in selected_tiles:
  spelling += task.choices[index]
 _answer(spelling)

func _hint(rule: String) -> void:
 if not revealed:
  feedback.text = rule
  assisted = true
  _checkpoint()

func _answer(word: String) -> void:
 if revealed:
  return
 var task := round_questions[cursor]
 var is_correct: bool = word == task.word
 if mode != "placement" and not is_correct:
  feedback.text = "Listen again. Try another spelling."
  assisted = true
  _checkpoint()
  listen.grab_focus()
  return
 if is_correct:
  correct += 1
  if not assisted:
   independent += 1
 elif first_gap < 0:
  first_gap = cursor
 if mode == "placement":
  _advance()
  return
 revealed = true
 feedback.text = "That's right. The word is " + word + "."
 for child in body.find_children("*", "Button", true, false):
  if child != listen:
   child.disabled = true
 _button(body, "Continue", _advance).grab_focus()

func _skip() -> void:
 if first_gap < 0:
  first_gap = cursor
 _advance()

func _advance() -> void:
 var kind := mode
 cursor += 1
 assisted = false
 if cursor < round_questions.size():
  _question(kind)
 else:
  _finish(kind)

func _checkpoint() -> void:
 if mode == "lesson":
  journal.checkpoint = {
   "lesson":curriculum.lessons[selected].id, "cursor":cursor,
   "correct":correct, "independent":independent, "assisted":assisted
  }
  _save_progress()

func _finish(kind: String) -> void:
 _begin_screen(kind)
 if kind == "placement":
  journal.placement = first_gap if first_gap >= 0 else curriculum.lessons.size()
  _label(body, "Placement complete", 29, GOLD)
  if first_gap >= 0:
   _label(body, "%d of %d on the first try. Start with %s." % [
    independent, round_questions.size(), curriculum.lessons[first_gap].title])
   _button(body, "Open suggested lesson", _introduction.bind(first_gap)).grab_focus()
  else:
   _label(body, "All %d patterns matched. Choose any pattern to practice." % independent)
   _button(body, "Browse all lessons", _learning_center).grab_focus()
 else:
  if kind == "lesson":
   journal.checkpoint.clear()
  var total := round_questions.size()
  var reward := journal.finish(curriculum.lessons[selected].id, kind, correct, independent, total, _now())
  balance.text = "%d fireflies" % journal.fireflies
  _label(body, "Round complete", 30, GOLD)
  _label(body, "%d of %d solved  ·  %d on the first try without hints" % [correct, total, independent])
  if reward > 0:
   _label(body, "+%d fireflies" % reward, 24, GOLD)
  if correct < total:
   _label(body, "You can revisit the pattern and try again.")
  _button(body, "Choose another pattern", _learning_center if kind in ["lesson", "review"] else _arcade).grab_focus()
  _button(body, "Try this round again", _start_round.bind(kind, selected))
 _save_progress()

func _progress_screen() -> void:
 _begin_screen("journal")
 _label(body, "Practice by pattern", 27, GOLD)
 for lesson in curriculum.lessons:
  var skill := journal.record(lesson.id)
  var total := int(skill.get("total", 0))
  var detail := "Ready to practice"
  if total > 0:
   detail = "%d%% first try · %d exercises" % [roundi(100.0 * float(skill.independent) / total), total]
  if skill.get("completed", false):
   detail += " · lesson complete"
   if _now() >= int(skill.get("due", 0)):
    detail += " · review due"
  _label(body, "%s  /  %s" % [lesson.title, detail], 17)
 _button(body, "Open Learning Center", _learning_center)
 back_button.grab_focus()

func _shop() -> void:
 _begin_screen("shop")
 _label(body, "Outpost beacons", 27, GOLD)
 _label(body, "Spend fireflies to change the color of the four station lights.")
 for id in Journal.SHOP:
  var item: Dictionary = Journal.SHOP[id]
  var state := "Equipped" if journal.beacon == id else "Equip" if id in journal.owned else "%d fireflies" % item.cost
  var buy := _button(body, "%s  ·  %s" % [item.name, state], _buy.bind(id))
  buy.disabled = journal.beacon == id or (id not in journal.owned and journal.fireflies < int(item.cost))
 back_button.grab_focus()

func _buy(id: String) -> void:
 if journal.choose_beacon(id):
  beacon_changed.emit(Color(Journal.SHOP[id].color))
  _shop()
  _save_progress()

func _speech() -> void:
 _begin_screen("speech")
 _label(body, "Echo Chamber", 28, GOLD)
 _label(body, "Read a word aloud, then compare your recording with the example. Recordings stay in this session.")
 selected = journal.suggested(curriculum.lessons, _now())
 var chooser := _picker(selected)
 var word := _label(body, str(curriculum.lessons[selected].example), 43, GOLD)
 listen = _button(body, "Hear example", func() -> void: _play(word.text))
 var row := _row(body)
 var record := _button(row, "Record", func() -> void:
  audio_reference.stop()
  microphone.toggle()
 )
 var playback := _button(row, "Play my recording", func() -> void:
  audio_reference.stop()
  microphone.play_recording()
 )
 playback.disabled = true
 var status := _label(body, "Self-review · recordings are cleared when you leave this screen.", 17, MINT)
 microphone.report = func(message: String, recording: bool, can_play: bool) -> void:
  status.text = message
  record.text = "Stop recording" if recording else "Record"
  playback.disabled = not can_play
  listen.disabled = recording
 chooser.item_selected.connect(func(index: int) -> void:
  microphone.clear_recording()
  word.text = str(curriculum.lessons[index].example)
 )
 listen.grab_focus()
