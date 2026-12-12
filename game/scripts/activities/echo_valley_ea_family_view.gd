extends RefCounted

const State = preload("res://scripts/activities/echo_valley_course_state.gd")
const DIRECTIONS := {"read":"Reading", "spell":"Spelling"}

var panel: Control
var return_to_course: Callable
var open_practice: Callable
var confirmed_root := ""

func show_menu() -> void:
 confirmed_root = ""
 _begin("menu", "Reserve an ea family", "Word Study Course")
 var state: State = panel.journal.course
 var first: Button
 if not state.ea_draft.is_empty():
  first = _button("Resume ea sample", _show_sample)
  _button("Discard unfinished ea sample", _confirm_discard)
 else:
  panel._label(panel.body, "Helper, keep this menu private. Check earlier lessons, game practice and work on paper before setting one family aside. A related word or compound counts.", 21)
  var previous: Button
  for root: String in state.catalog.ea_families:
   if state.can_reserve_ea(root):
    var option := _button("Reserve the %s family" % root, _show_models.bind(root))
    if first == null:
     first = option
    if previous != null:
     previous.focus_neighbor_bottom = previous.get_path_to(option)
     option.focus_neighbor_top = option.get_path_to(previous)
    previous = option
   else:
    panel._label(panel.body, "%s · Already encountered (%s)" % [root, state.ea_exposures.get(root, root)], 18, panel.MINT)
 if not state.ea_observations.is_empty():
  _button("Saved ea observations", _show_observations)
 _practice_button()
 if first != null:
  first.grab_focus()
 else:
  panel.back_button.grab_focus()

func back() -> void:
 if panel.mode == "course_ea_menu":
  return_to_course.call()
 else:
  show_menu()

func _show_models(root: String, history_confirmed := false) -> void:
 var state: State = panel.journal.course
 if not state.can_reserve_ea(root):
  show_menu()
  return
 confirmed_root = root if history_confirmed else ""
 _begin("models", "Teach these two ea families", "Reserve an ea family")
 panel._label(panel.body, "Use these two examples together. Confirm only if the reserved family is unfamiliar and you have checked earlier work.", 21)
 var printed := PackedStringArray()
 for sibling: String in state.catalog.ea_families:
  if sibling == root:
   continue
  var lesson: Dictionary = state.catalog.ea_families[sibling]
  panel._label(panel.body, lesson.teach, 22, panel.GOLD)
  panel._label(panel.body, lesson.transfer, 21)
  printed.append(lesson.teach)
  printed.append(lesson.transfer)
 panel._record_course_print(" ".join(printed))
 if not history_confirmed:
  _button("Confirm earlier history and these two models", _show_models.bind(root, true)).grab_focus()
 var reading := _button("Sample reading", _start.bind(root, "read"))
 var spelling := _button("Sample spelling", _start.bind(root, "spell"))
 reading.disabled = not history_confirmed
 spelling.disabled = not history_confirmed
 if history_confirmed:
  reading.focus_neighbor_bottom = reading.get_path_to(spelling)
  spelling.focus_neighbor_top = spelling.get_path_to(reading)
  reading.grab_focus()

func _start(root: String, direction: String) -> void:
 var state: State = panel.journal.course
 if _save_change(state.start_ea.bind(root, direction, confirmed_root == root)):
  _show_sample()

func _show_sample(show_key := false) -> void:
 var state: State = panel.journal.course
 var draft := state.ea_draft
 if draft.is_empty():
  show_menu()
  return
 var root: String = draft.root
 var spelling: bool = draft.direction == "spell"
 if not draft.shown and state.ea_exposures.has(root):
  _begin("blocked", "A relative appeared before this sample", "Reserve an ea family")
  _button("Discard and return", _discard).grab_focus()
  return
 if (not spelling or show_key) and not draft.shown and not _save_change(state.present_ea):
  _begin("paused", "The sample could not be opened", "Reserve an ea family")
  _button("Try opening the sample again", _show_sample.bind(show_key)).grab_focus()
  return
 var item: Dictionary = state.catalog.ea_families[root]
 _begin("sample", "Paper spelling" if spelling else "Read aloud", "Save and pause")
 var first: Button
 if spelling:
  panel._label(panel.body, "Helper, face the screen toward yourself. Say the word, its phrase, and the word again.", 21)
  if show_key:
   panel._label(panel.body, item.word, 38, panel.GOLD)
   panel._label(panel.body, item.cue, 22)
  else:
   first = _button("Show helper word", _show_sample.bind(true))
 else:
  panel._label(panel.body, item.word, 42, panel.GOLD)
 if draft.rehearsal:
  panel._label(panel.body, "Rehearsal · A word from this family appeared during the visit.", 17, panel.MINT)
 for mark: String in State.EA_MARKS:
  var mark_button := _button(State.EA_MARKS[mark], _finish.bind(mark))
  mark_button.disabled = spelling and not show_key and mark != "S"
  if not mark_button.disabled and first == null:
   first = mark_button
 first.grab_focus()

func _finish(mark: String) -> void:
 var state: State = panel.journal.course
 var shown: bool = state.ea_draft.shown
 if _save_change(state.finish_ea.bind(mark)):
  if shown:
   _show_observations()
  else:
   show_menu()

func _show_observations() -> void:
 _begin("observations", "Saved ea observations", "Reserve an ea family")
 var state: State = panel.journal.course
 for root: String in state.ea_observations:
  var observation: Dictionary = state.ea_observations[root]
  var mark: String = "Rehearsal" if observation.rehearsal else State.EA_MARKS[observation.mark]
  panel._label(panel.body, "%s · %s" % [root, DIRECTIONS[observation.direction]], 25, panel.GOLD)
  panel._label(panel.body, "Base · %s · %s" % [observation.day, mark], 20)
 _practice_button()
 panel.back_button.grab_focus()

func _confirm_discard() -> void:
 _begin("discard", "Discard this unfinished sample?", "Reserve an ea family")
 panel._label(panel.body, "Any word already opened stays in the player’s exposure history.", 21)
 _button("Keep this sample", show_menu).grab_focus()
 _button("Discard this sample", _discard)

func _discard() -> void:
 var state: State = panel.journal.course
 var clear := func() -> bool:
  state.ea_draft = {}
  return true
 if _save_change(clear):
  show_menu()

func _practice_button() -> void:
 if panel.journal.course.catalog.review_cards.has("F077"):
  _button("Open ordinary ea practice", open_practice)

func _save_change(change: Callable) -> bool:
 var state: State = panel.journal.course
 var before: Dictionary = state.snapshot().duplicate(true)
 if not change.call():
  return false
 if panel.journal.save() != OK:
  state.restore(before)
  panel.footer.text = "The change could not be saved. Try again."
  return false
 return true

func _begin(screen: String, title: String, back_text: String) -> void:
 panel._begin_screen("course_ea_" + screen, title)
 panel.back_button.text = back_text

func _button(title: String, action: Callable) -> Button:
 return panel._button(panel.body, title, action)
