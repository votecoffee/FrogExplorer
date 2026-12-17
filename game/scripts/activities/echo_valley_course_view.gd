extends RefCounted

const State = preload("res://scripts/activities/echo_valley_course_state.gd")
const SecondaryView = preload("res://scripts/activities/echo_valley_secondary_view.gd")
const VisitGuideView = preload("res://scripts/activities/echo_valley_visit_guide_view.gd")
const PlayView = preload("res://scripts/activities/echo_valley_play_view.gd")
const FirstStepsView = preload("res://scripts/activities/echo_valley_first_steps_view.gd")
const SyllableView = preload("res://scripts/activities/echo_valley_syllable_view.gd")
const EndingView = preload("res://scripts/activities/echo_valley_ending_view.gd")
const DerivationView = preload("res://scripts/activities/echo_valley_derivation_view.gd")
const AlternativeView = preload("res://scripts/activities/echo_valley_alternative_view.gd")
const VowelView = preload("res://scripts/activities/echo_valley_vowel_view.gd")
const ConsonantView = preload("res://scripts/activities/echo_valley_consonant_view.gd")
const EaFamilyView = preload("res://scripts/activities/echo_valley_ea_family_view.gd")
const PracticeFinder = preload("res://scripts/activities/echo_valley_practice_finder.gd")
const WordFamilyView = preload("res://scripts/activities/echo_valley_word_family_view.gd")
const TOPICS := {
 "F050.read":{"activity":"decode","topic":"long-a-ai"},
 "F050.spell":{"activity":"dictation","topic":"long-a-ai"},
}
const LABELS := {"read":"Reading", "spell":"Spelling", "meaning":"Written choice", "guided":"Guided practice"}
const FOCUSED_MENUS := {
 "course_focused":{"title":"Focused checks", "kinds":["pattern", "join", "ownership"],
  "instruction":"Choose one skill to practice or sample with a helper."},
 "course_applications":{"title":"Word applications", "kinds":["application"],
  "instruction":"Choose a short reading or spelling activity."},
 "course_recall":{"title":"Word recall", "kinds":["recall"],
  "instruction":"Helper, face the screen toward yourself before choosing a word."},
}
const KEY_HINTS := {
 "F050":"Listen for long A together, or look for ai in the spelling.",
 "F089":"Check that both closed parts stay in order. Allow the learner’s usual pronunciation.",
}

var panel: Control
var chapter := ""
var lesson_id := ""
var lesson_parent := "course"
var lesson_stage := "model"
var check_targets: Array[String] = []
var check_chapter := 0
var form_parent := "course"
var focused_form_id := ""
var recall_direction := "read"
var result_checks: Dictionary = {}
var result_mixed_title := ""
var results_from_history := false
var return_to_review_visit: Callable
var return_from_guided_practice: Callable
var secondary := SecondaryView.new()
var starter := VisitGuideView.new()
var play := PlayView.new()
var first_steps := FirstStepsView.new()
var syllables := SyllableView.new()
var endings := EndingView.new()
var derivation := DerivationView.new()
var alternatives := AlternativeView.new()
var vowels := VowelView.new()
var consonants := ConsonantView.new()
var ea_family := EaFamilyView.new()
var finder := PracticeFinder.new()
var family_view := WordFamilyView.new()

func show_home() -> void:
 panel._begin_screen("course", "Word Study Course")
 panel.back_button.text = "Learning Center"
 var state: State = panel.journal.course
 if not state.available():
  var message := state.catalog.error
  if message.is_empty():
   message = "This player’s course save uses a different version."
  panel._label(panel.body, message)
  panel.back_button.grab_focus()
  return
 _button("Browse word lessons", _show_chapters).grab_focus()
 starter.panel = panel
 if starter.has_activities():
  _button("Plan a first visit · with a helper",starter.enter)
 _button("My Course Plan", _show_plan)
 _button("Find practice", _open_practice_finder)
 family_view.panel = panel
 _button("Word families · read and build", family_view.show_menu)
 if not state.catalog.play_cards.is_empty():
  play.panel = panel
  _button("Story and sound play · with a helper", play.show_menu)
 if not state.catalog.first_letters.is_empty() or not state.catalog.first_words.is_empty():
  first_steps.panel = panel
  _button("Letters and first words · with a helper", first_steps.enter)
 if not state.catalog.consonant_cards.is_empty():
  consonants.panel = panel
  _button("Consonants and spelling choices · with a helper", consonants.enter)
 if not state.catalog.vowel_cards.is_empty():
  vowels.panel = panel
  _button("Long vowels and final e checks · with a helper", vowels.enter)
 if not state.catalog.alternative_cards.is_empty():
  alternatives.panel = panel
  _button("Alternating vowels and r checks · with a helper", alternatives.enter)
 if not state.catalog.syllable_cards.is_empty():
  syllables.panel = panel
  _button("Syllables and longer words · with a helper", syllables.enter)
 if not state.catalog.ending_cards.is_empty():
  endings.panel = panel
  _button("Word endings and contractions · with a helper", endings.enter)
 if not state.catalog.derivation_cards.is_empty():
  derivation.panel = panel
  _button("Prefixes and word families · with a helper", derivation.enter)
 if not state.catalog.review_cards.is_empty():
  _button("Guided practice · with a helper", _show_guided_practice)
  for source: String in GUIDED_SECTIONS:
   if state.catalog.review_cards.values().any(func(card: Dictionary) -> bool: return card.get("source") == source):
    _button(GUIDED_SECTIONS[source] + " · with a helper", _show_guided_practice.bind("",source))
 if not state.catalog.secondary_cards.is_empty():
  secondary.panel = panel
  secondary.return_to_course = show_home
  secondary.return_to_visit = Callable()
  _button("Subject vocabulary · with a helper", secondary.show_menu)
 if not state.catalog.ea_families.is_empty() or not state.ea_observations.is_empty():
  ea_family.panel = panel
  ea_family.return_to_course = show_home
  ea_family.open_practice = _show_guided_card.bind("F077", ea_family.show_menu, "Reserve an ea family")
  _button("Reserve an ea family · with a helper", ea_family.show_menu)
 if state.draft.is_empty():
  _button("Choose a course check · with a helper", _start_picker)
  for mode: String in FOCUSED_MENUS:
   if not _focused_menu_entries(state, mode).is_empty():
    _button(FOCUSED_MENUS[mode].title + " · with a helper", _show_focused_checks.bind("", mode))
  if not state.catalog.mixed_visits.is_empty():
   _button("Mixed visits · with a helper", _show_mixed_visits)
 else:
  _button("Resume course check · Form " + str(state.draft.form), _show_prompt)
  if not state.completed_checks().is_empty():
   _button("Finish with completed checks", _finish_visit.bind(true))
  _button("Discard unfinished course check", _confirm_discard)
 if not state.observations.is_empty() or not state.focused_visits.is_empty():
  _button("Saved course check results", _show_history)

func back() -> void:
 if panel.mode.begins_with("course_starter_"):
  starter.back()
  return
 if panel.mode.begins_with("course_syllable_"):
  syllables.back()
  return
 if panel.mode.begins_with("course_ending_"):
  endings.back()
  return
 if panel.mode.begins_with("course_derivation_"):
  derivation.back()
  return
 if panel.mode.begins_with("course_alternative_"):
  alternatives.back()
  return
 if panel.mode.begins_with("course_vowel_"):
  vowels.back()
  return
 if panel.mode.begins_with("course_consonant_"):
  consonants.back()
  return
 if panel.mode.begins_with("course_first_"):
  first_steps.back()
  return
 if panel.mode.begins_with("course_play_"):
  play.back()
  return
 if panel.mode.begins_with("course_family_"):
  family_view.back()
  return
 if panel.mode.begins_with("course_secondary_"):
  secondary.back()
  return
 if panel.mode.begins_with("course_ea_"):
  ea_family.back()
  return
 match panel.mode:
  "course":
   panel._learning_center()
  "course_chapter":
   _show_chapters()
  "course_prompt", "course_check_break":
   show_home()
   panel._save_progress()
  "course_form":
   match form_parent:
    "course_picker": _show_picker()
    "course_focused", "course_applications": _show_focused_checks(focused_form_id, form_parent)
    _: _show_lesson(lesson_id, lesson_parent)
  "course_recall_form":
   _show_focused_checks(focused_form_id, "course_recall")
  "course_recall_confirm":
   _show_recall_form(focused_form_id, recall_direction)
  "course_mixed_form":
   _show_mixed_visits(focused_form_id)
  "course_results":
   if results_from_history:
    _show_history()
   else:
    show_home()
  "course_focus_visits":
   _show_results()
  "course_turn_review":
   return_to_review_visit.call()
  "course_guided_card":
   return_from_guided_practice.call()
  "course_lesson":
   if lesson_stage != "model":
    _show_lesson(lesson_id, lesson_parent)
   elif lesson_parent == "course_plan":
    _show_plan(lesson_id)
   elif lesson_parent == "course_find_practice":
    finder.show()
   else:
    _show_chapter(chapter)
  "course_focus_practice":
   match lesson_parent:
    "course_plan": _show_plan(lesson_id)
    "course_results": _show_results()
    "course_recall_form": _show_recall_form(lesson_id, recall_direction)
    "course_find_practice": finder.show()
    _: _choose_form([lesson_id], form_parent)
  _:
   show_home()

func _show_chapters() -> void:
 _begin("course_chapters", "Browse word lessons", "Word Study Course")
 var state: State = panel.journal.course
 var catalog := state.catalog
 var first: Button
 for entry: Dictionary in catalog.chapters:
  var button := _button(entry.name, _show_chapter.bind(entry.id))
  if first == null:
   first = button
 first.grab_focus()

func _show_chapter(id: String) -> void:
 chapter = id
 var state: State = panel.journal.course
 var catalog := state.catalog
 var title := "Word lessons"
 for entry: Dictionary in catalog.chapters:
  if entry.id == chapter:
   title = entry.name
   break
 _begin("course_chapter", title, "Chapters")
 var first: Button
 for lesson: Dictionary in catalog.lessons.values():
  if lesson.chapter != chapter:
   continue
  var button := _button(lesson.title, _show_lesson.bind(lesson.id, "course_chapter"))
  if first == null:
   first = button
 if first != null:
  first.grab_focus()

func _show_lesson(id: String, parent: String, stage := "model") -> void:
 lesson_id = id
 lesson_parent = parent
 lesson_stage = stage
 var state: State = panel.journal.course
 var lesson: Dictionary = state.catalog.lessons[id]
 var back_text: String = "Lesson" if stage != "model" else (
  {"course_plan":"My Course Plan", "course_find_practice":"Find practice"}.get(parent, "Chapter"))
 _begin("course_lesson", lesson.title, back_text)
 var visible_words := ""
 match stage:
  "model":
   visible_words = lesson.model + " " + " · ".join(lesson.guide)
   panel._label(panel.body, lesson.model, 23)
   panel._label(panel.body, "Try together", 21, panel.GOLD)
   panel._label(panel.body, "     ".join(lesson.guide), 32)
   _button("Try reading", _show_lesson.bind(id, parent, "read")).grab_focus()
   _button("Try spelling with a helper", _show_lesson.bind(id, parent, "spell"))
   _button("Read a sentence", _show_lesson.bind(id, parent, "sentence"))
   if state.catalog.review_cards.has(id):
    _button("Open guided practice", _show_guided_card.bind(id, _show_lesson.bind(id, parent), "Lesson"))
   if parent != "course_plan":
    for direction: String in State.Catalog.DIRECTIONS:
     var button := _button("Keep %s in My Course Plan" % LABELS[direction].to_lower(),
      _save_goal.bind(id, direction, false))
     button.disabled = id + "." + direction in state.goals
   if state.catalog.checks.has(id) and state.draft.is_empty():
    _button("Check this lesson · with a helper", _choose_form.bind([id], "course_lesson"))
  "read":
   visible_words = lesson.read
   panel._label(panel.body, "Read this word aloud.", 21)
   panel._label(panel.body, lesson.read, 42, panel.GOLD)
   _button("Read a sentence", _show_lesson.bind(id, parent, "sentence")).grab_focus()
  "spell":
   panel._label(panel.body, "Helper, keep the word private while you dictate. Ask the learner to write it on paper.", 22)
   _button("Show helper word", _show_lesson.bind(id, parent, "spell_key")).grab_focus()
  "spell_key":
   visible_words = lesson.spell
   panel._label(panel.body, "Say the word, then ask the learner to read back what they wrote.", 22)
   panel._label(panel.body, lesson.spell, 38, panel.GOLD)
   _button("Read a sentence", _show_lesson.bind(id, parent, "sentence")).grab_focus()
  "sentence":
   visible_words = lesson.sentence
   panel._label(panel.body, "Read the sentence aloud.", 22)
   panel._label(panel.body, lesson.sentence, 31)
   _button("Back to the lesson", _show_lesson.bind(id, parent)).grab_focus()
 if state.record_exposure(visible_words):
  panel._save_progress()

func _show_plan(selected_unit := "") -> void:
 _begin("course_plan", "My Course Plan", "Word Study Course")
 var state: State = panel.journal.course
 var units := state.practice_units()
 var chosen: Button
 starter.panel = panel
 if starter.has_records():
  chosen = _button("Review first visits · with a helper",starter.enter.bind(true))
 if not state.play.choices.is_empty():
  chosen = _button("Chosen play activities", play.show_choices)
 for section in [first_steps,consonants,vowels,alternatives,syllables,endings,derivation]:
  if not state[section.section].choices.is_empty():
   var button := _button(section.plan_heading, section.show_choices)
   if chosen == null:
    chosen = button
 if units.is_empty():
  if chosen != null:
   chosen.grab_focus()
   return
  panel._label(panel.body, "Choose practice from a lesson or your check results.")
  _button("Browse word lessons", _show_chapters).grab_focus()
  return
 panel._label(panel.body, "Up next", 21, panel.GOLD)
 var first: Button
 var selected: Button
 var navigation: Array[Button] = []
 for index in units.size():
  var unit: Dictionary = units[index]
  if index == State.NEXT_PRACTICE_LIMIT:
   panel._label(panel.body, "Saved for later", 21, panel.MINT)
  var box := VBoxContainer.new()
  panel.body.add_child(box)
  var task := _show_practice_unit(unit, box, navigation)
  if first == null:
   first = task
  if unit.key == selected_unit:
   selected = task
  var can_defer := index < State.NEXT_PRACTICE_LIMIT and units.size() > State.NEXT_PRACTICE_LIMIT
  if index > 0 or can_defer:
   var controls: HBoxContainer = panel._row(box)
   var promote: Button
   if index > 0:
    promote = panel._button(controls, "Practice next", _move_practice_unit.bind(unit.key, true))
    promote.name = "PracticeNext_" + unit.key.replace(":", "_").replace(".", "_")
    navigation.append(promote)
   if can_defer:
    var later: Button = panel._button(controls, "Move to later", _move_practice_unit.bind(unit.key, false))
    later.name = "PracticeLater_" + unit.key.replace(":", "_").replace(".", "_")
    if promote == null:
     navigation.append(later)
    else:
     promote.focus_neighbor_right = promote.get_path_to(later)
     later.focus_neighbor_left = later.get_path_to(promote)
 _link_practice_rows(navigation)
 if selected != null:
  _restore_focused_button(selected)
 else:
  first.grab_focus()

func _show_practice_unit(unit: Dictionary, box: Control, navigation: Array[Button]) -> Button:
 var state: State = panel.journal.course
 var id: String = unit.id
 var title: String = state.catalog.secondary_cards[id].title if unit.subject else state.catalog.title(id)
 var multiple: bool = unit.tasks.size() > 1
 if multiple:
  panel._label(box, title, 20, panel.MINT)
 var back_to_plan := _show_plan.bind(unit.key)
 var first: Button
 for goal: String in unit.tasks:
  var caption := title
  var action: Callable
  if unit.subject:
   action = secondary.show_practice.bind(id, back_to_plan)
  else:
   var direction := goal.rsplit(".", true, 1)[1]
   caption = LABELS[direction] if multiple else "%s · %s" % [title, LABELS[direction]]
   if direction == "guided":
    if not multiple:
     caption = "%s · %s" % [state.catalog.review_cards[id].get("title", title), LABELS[direction]]
    action = _show_guided_card.bind(id, back_to_plan, "My Course Plan")
   elif state.catalog.focused_checks.has(id):
    action = _show_focus_practice.bind(id, "course_plan", direction)
   else:
    action = _show_lesson.bind(id, "course_plan", direction)
  var row: HBoxContainer = panel._row(box)
  var practice: Button = panel._button(row, caption, action)
  practice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  var remove: Button = panel._button(row, "Remove", _remove_goal.bind(goal, unit.subject, unit.key))
  var suffix := ("subject_" if unit.subject else "") + goal.replace(".", "_")
  remove.name = "PracticeRemove_" + suffix
  remove.tooltip_text = "Remove %s from My Course Plan" % caption
  practice.focus_neighbor_right = practice.get_path_to(remove)
  remove.focus_neighbor_left = remove.get_path_to(practice)
  navigation.append(practice)
  if first == null:
   first = practice
 return first

func _link_practice_rows(rows: Array[Button]) -> void:
 for index in range(1, rows.size()):
  var above := rows[index - 1]
  var below := rows[index]
  above.focus_neighbor_bottom = above.get_path_to(below)
  below.focus_neighbor_top = below.get_path_to(above)
  if not above.focus_neighbor_right.is_empty():
   var right := above.get_node(above.focus_neighbor_right) as Button
   right.focus_neighbor_bottom = right.get_path_to(below)
  if not below.focus_neighbor_right.is_empty():
   var right := below.get_node(below.focus_neighbor_right) as Button
   right.focus_neighbor_top = right.get_path_to(above)

func _move_practice_unit(key: String, next: bool) -> void:
 var state: State = panel.journal.course
 var order := state.practice_order.duplicate()
 if state.move_practice_unit(key, next):
  if _save_selection():
   _show_plan(key if next else "")
  else:
   state.practice_order = order

func _save_goal(lesson: String, direction: String, from_results: bool) -> void:
 if _commit_goal(lesson, direction):
  if from_results:
   _show_results()
  else:
   _show_lesson(lesson, lesson_parent)

func _commit_goal(lesson: String, direction: String) -> bool:
 var state: State = panel.journal.course
 var order := state.practice_order.duplicate()
 if not state.add_goal(lesson, direction):
  return false
 if _save_selection():
  return true
 state.goals.erase(lesson + "." + direction)
 state.practice_order = order
 return false

func _remove_goal(goal: String, subject_vocabulary: bool, unit_key: String) -> void:
 var state: State = panel.journal.course
 var goals := state.secondary_goals if subject_vocabulary else state.goals
 var index := goals.find(goal)
 if index < 0:
  return
 var order := state.practice_order.duplicate()
 goals.remove_at(index)
 state.refresh_practice_order()
 if not _save_selection():
  goals.insert(index, goal)
  state.practice_order = order
  return
 _show_plan(unit_key)

const GUIDED_SECTIONS := {"vowels":"Long vowels & final e","alternatives":"Alternating vowels and r practice",
 "syllables":"Longer word practice","endings":"Word ending practice",
 "derivation":"Prefix and suffix practice"}

func _show_guided_practice(selected := "", source := "") -> void:
 var heading: String = GUIDED_SECTIONS.get(source,"Guided practice")
 _begin("course_guided_menu", heading, "Word Study Course")
 panel._label(panel.body, "Choose a skill to model and practice together.", 21)
 var state: State = panel.journal.course
 var first: Button
 var previous: Button
 for group: Dictionary in state.catalog.chapters:
  var ids := state.catalog.review_cards.keys().filter(func(id: String) -> bool:
   var same_chapter: bool = state.catalog.lessons[id].chapter == group.id
   return same_chapter and (source.is_empty() or state.catalog.review_cards[id].get("source") == source))
  if ids.is_empty():
   continue
  panel._label(panel.body, group.name, 19, panel.MINT)
  for id: String in ids:
   var title: String = state.catalog.review_cards[id].get("title", state.catalog.title(id))
   var button := _button(title, _show_guided_card.bind(id, _show_guided_practice.bind(id, source), heading))
   if first == null:
    first = button
   if id == selected:
    previous = button
 if previous != null:
  _restore_focused_button(previous)
 elif first != null:
  first.grab_focus()

func _show_guided_card(id: String, parent: Callable, back_text: String, helper := false) -> void:
 return_from_guided_practice = parent
 var state: State = panel.journal.course
 var card: Dictionary = state.catalog.review_cards[id]
 _begin("course_guided_card", card.get("title", state.catalog.title(id)), back_text)
 if card.has("line"):
  panel._label(panel.body, "Read the sentence", 20, panel.MINT)
  panel._label(panel.body, card.line, 28)
  _button("Hide helper notes" if helper else "Show helper notes", _show_guided_card.bind(id, parent, back_text, not helper))
  if helper:
   for section: Array in [["Model",card.look],["Practice together",card.teach],["If the reader gets stuck",card.repair],["Try next",card.apply]]:
    panel._label(panel.body, section[0], 20, panel.GOLD)
    panel._label(panel.body, section[1], 22)
   var words: String = card.look + " " + card.teach + " " + card.repair + " " + card.apply
   _button("Record all examples as shared", panel._record_course_print.bind(words))
  panel._record_course_print(card.line)
 else:
  panel._label(panel.body, "What to look for", 20, panel.MINT)
  panel._label(panel.body, card.look, 21)
  panel._label(panel.body, "Model and compare", 20, panel.GOLD)
  panel._label(panel.body, card.teach, 22)
  panel._label(panel.body, "Try it in context", 20, panel.GOLD)
  panel._label(panel.body, card.apply, 22)
  panel._record_course_print(card.look + " " + card.teach + " " + card.apply)
 var saved := id + ".guided" in state.goals
 var pin := _button("Saved in My Course Plan" if saved else "Keep guided practice in My Course Plan",
  _keep_guided_card.bind(id, parent, back_text, helper))
 pin.disabled = saved
 panel.back_button.grab_focus()

func _keep_guided_card(id: String, parent: Callable, back_text: String, helper: bool) -> void:
 if _commit_goal(id, "guided"):
  _show_guided_card(id, parent, back_text, helper)

func _open_practice_finder() -> void:
 finder.panel = panel
 finder.open_entry = _open_found_practice
 finder.show(true)

func _open_found_practice(kind: String, id: String) -> void:
 match kind:
  "lesson": _show_lesson(id, "course_find_practice")
  "guided": _show_guided_card(id, finder.show, "Find practice")
  "focus": _show_focus_practice(id, "course_find_practice")
  "subject": secondary.show_practice(id, finder.show)

func _start_picker() -> void:
 check_targets.clear()
 check_chapter = 0
 _show_picker()

func _show_picker() -> void:
 _begin("course_picker", "Choose course check patterns", "Word Study Course")
 var state: State = panel.journal.course
 panel._label(panel.body, "Pick up to two patterns to sample with a helper.", 21)
 var chapters := OptionButton.new()
 chapters.name = "CheckChapter"
 chapters.custom_minimum_size.y = 43
 for entry: Dictionary in state.catalog.chapters:
  chapters.add_item(entry.name)
 chapters.select(check_chapter)
 panel.body.add_child(chapters)
 var lessons := OptionButton.new()
 lessons.name = "CheckPattern"
 lessons.custom_minimum_size.y = 43
 panel.body.add_child(lessons)
 var add := _button("Add pattern", _add_check_target.bind(lessons))
 chapters.item_selected.connect(_fill_check_patterns.bind(lessons, add))
 _fill_check_patterns(check_chapter, lessons, add)
 for target: String in check_targets:
  var row: HBoxContainer = panel._row(panel.body)
  var label: Label = panel._label(row, state.catalog.lessons[target].title, 20)
  label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  var remove: Button = panel._button(row, "Remove", _remove_check_target.bind(target))
  remove.tooltip_text = "Remove " + state.catalog.lessons[target].title
 var next := _button("Continue with selected patterns", _choose_form.bind(check_targets.duplicate(), "course_picker"))
 next.disabled = check_targets.is_empty()
 _button("Check ai and two closed parts", _choose_form.bind(State.Catalog.PILOT_LESSONS, "course_picker"))
 if check_targets.is_empty():
  chapters.grab_focus()
 else:
  next.grab_focus()

func _fill_check_patterns(index: int, picker: OptionButton, add: Button) -> void:
 check_chapter = index
 var state: State = panel.journal.course
 var id: String = state.catalog.chapters[index].id
 picker.clear()
 for lesson: Dictionary in state.catalog.lessons.values():
  if lesson.chapter == id and lesson.id not in check_targets:
   picker.add_item(lesson.title)
   picker.set_item_metadata(picker.item_count - 1, lesson.id)
 picker.disabled = picker.item_count == 0 or check_targets.size() >= State.MAX_TARGETS
 if picker.item_count > 0:
  picker.select(0)
 add.disabled = picker.disabled

func _add_check_target(picker: OptionButton) -> void:
 if picker.selected >= 0 and check_targets.size() < State.MAX_TARGETS:
  var id: String = picker.get_selected_metadata()
  if id not in check_targets:
   check_targets.append(id)
   _show_picker()

func _remove_check_target(id: String) -> void:
 check_targets.erase(id)
 _show_picker()

func _focused_menu_entries(state: State, mode: String) -> Array:
 var kinds: Array = FOCUSED_MENUS[mode].kinds
 return state.catalog.focused_checks.keys().filter(func(id: String) -> bool:
  return state.catalog.focused_checks[id].kind in kinds)

func _show_focused_checks(selected := "", mode := "course_focused") -> void:
 var menu: Dictionary = FOCUSED_MENUS[mode]
 _begin(mode, menu.title, "Word Study Course")
 panel._label(panel.body, menu.instruction, 21)
 var state: State = panel.journal.course
 var first: Button
 var previous: Button
 for id: String in _focused_menu_entries(state, mode):
  var action := _show_recall_form.bind(id) if mode == "course_recall" else _choose_form.bind([id], mode)
  var button := _button(state.catalog.title(id), action)
  if first == null:
   first = button
  if id == selected:
   previous = button
 if previous != null:
  _restore_focused_button(previous)
 elif first != null:
  first.grab_focus()

func _show_recall_form(id: String, direction := "read") -> void:
 focused_form_id = id
 var state: State = panel.journal.course
 _begin("course_recall_form", state.catalog.title(id), "Word recall")
 panel._label(panel.body, "Choose one direction for this word. The helper records one attempt.", 22)
 var modes := OptionButton.new()
 modes.name = "RecallDirections"
 modes.custom_minimum_size.y = 43
 _add_check_mode(modes, "Reading aloud", ["read"])
 _add_check_mode(modes, "Spelling on paper", ["spell"])
 modes.select(0 if direction == "read" else 1)
 panel.body.add_child(modes)
 _button("First sample · Form A", func() -> void: _start_recall(id, "A", modes.get_selected_metadata()[0]))
 var later := _button("Later-day recall · Form B",
  func() -> void: _confirm_recall(id, modes.get_selected_metadata()[0]))
 var date_note: Label = panel._label(panel.body, "", 17, panel.MINT)
 var update_later := func(_index: int) -> void:
  recall_direction = modes.get_selected_metadata()[0]
  var earlier := state.earlier_recall_day(id, recall_direction)
  later.disabled = earlier.is_empty()
  date_note.text = "Earlier Form A sample · %s" % earlier if not earlier.is_empty() else (
   "Form B opens on a later day after a Form A attempt in this direction.")
 modes.item_selected.connect(update_later)
 update_later.call(modes.selected)
 _button("Open this practice with a helper",
  func() -> void: _show_focus_practice(id, "course_recall_form", recall_direction))
 modes.grab_focus()

func _confirm_recall(id: String, direction: String) -> void:
 var state: State = panel.journal.course
 var earlier := state.earlier_recall_day(id, direction)
 if earlier.is_empty():
  _show_recall_form(id, direction)
  return
 recall_direction = direction
 _begin("course_recall_confirm", "Later-day recall · " + LABELS[direction], "Word recall setup")
 panel._label(panel.body, "Earlier Form A sample · %s" % earlier, 21, panel.MINT)
 panel._label(panel.body, "Offer one unaided attempt. If the word was already seen or cued today, mark it as rehearsal.", 21)
 _button("Confirm later day and start Form B", _start_recall.bind(id, "B", direction, true))
 panel.back_button.grab_focus()

func _start_recall(id: String, form: String, direction: String, later_confirmed := false) -> void:
 if panel.journal.course.start_recall(id, form, direction, later_confirmed):
  _show_prompt()

func _show_mixed_visits(selected := "") -> void:
 _begin("course_mixed", "Mixed visits", "Word Study Course")
 panel._label(panel.body, "Choose a short set of related checks to try with a helper.", 21)
 var state: State = panel.journal.course
 var first: Button
 var previous: Button
 for id: String in state.catalog.mixed_visits:
  var entry: Dictionary = state.catalog.mixed_visits[id]
  var button := _button(entry.title, _show_mixed_form.bind(id))
  if first == null:
   first = button
  if id == selected:
   previous = button
 if previous != null:
  _restore_focused_button(previous)
 elif first != null:
  first.grab_focus()

func _show_mixed_form(id: String) -> void:
 focused_form_id = id
 var state: State = panel.journal.course
 _begin("course_mixed_form", state.catalog.mixed_visits[id].title, "Mixed visits")
 panel._label(panel.body, "Choose one direction for this visit. The helper records each check as you go.", 22)
 var modes := OptionButton.new()
 modes.name = "MixedDirections"
 modes.custom_minimum_size.y = 43
 _add_check_mode(modes, "Reading aloud", ["read"])
 _add_check_mode(modes, "Spelling on paper", ["spell"])
 modes.select(0)
 panel.body.add_child(modes)
 _add_comparison_notice(modes, state.catalog.mixed_visits[id])
 _button("Start mixed Form A", _start_mixed.bind(id, "A", modes)).grab_focus()
 _button("Start mixed Form B", _start_mixed.bind(id, "B", modes))

func _start_mixed(id: String, form: String, picker: OptionButton) -> void:
 if panel.journal.course.start_mixed(id, form, picker.get_selected_metadata()[0]):
  _show_prompt()

func _restore_focused_button(button: Button) -> void:
 # Wait for the rebuilt list to lay out before scrolling to the selected skill.
 await panel.get_tree().process_frame
 if not is_instance_valid(button) or not button.is_inside_tree():
  return
 button.grab_focus()
 var scroll := panel.body.get_parent() as ScrollContainer
 scroll.ensure_control_visible(button)

func _show_focus_practice(id: String, parent: String, direction := "") -> void:
 lesson_id = id
 lesson_parent = parent
 var state: State = panel.journal.course
 var entry: Dictionary = state.catalog.focused_checks[id]
 var caption: String = entry.title
 if not direction.is_empty():
  caption += " · " + LABELS[direction]
 var back_text: String = {"course_plan":"My Course Plan", "course_results":"Check results",
  "course_find_practice":"Find practice"}.get(parent, "Check setup")
 _begin("course_focus_practice", caption, back_text)
 panel._label(panel.body, "Practice together", 21, panel.GOLD)
 panel._label(panel.body, entry.teach, 23)
 var practice_label := "Try it in another word"
 if state.catalog.is_application(id):
  practice_label = "Try it in context"
 elif state.catalog.is_recall(id):
  practice_label = "Practice remembering this word"
 panel._label(panel.body, practice_label, 21, panel.GOLD)
 panel._label(panel.body, entry.transfer, 23)
 var first: Button
 if parent == "course_find_practice":
  for option: String in state.catalog.directions_for(id):
   var saved := id + "." + option in state.goals
   var label: String = LABELS[option].to_lower()
   var button := _button("Saved %s in My Course Plan" % label if saved else "Keep %s in My Course Plan" % label,
    _keep_found_focus.bind(id, option))
   button.disabled = saved
   if first == null and not saved:
    first = button
 if first == null:
  panel.back_button.grab_focus()
 else:
  first.grab_focus()
 if state.record_exposure(entry.teach + " " + entry.transfer):
  panel._save_progress()

func _keep_found_focus(id: String, direction: String) -> void:
 if _commit_goal(id, direction):
  _show_focus_practice(id, "course_find_practice")

func _choose_form(targets: Array, parent: String) -> void:
 form_parent = parent
 if parent in ["course_focused", "course_applications"]:
  focused_form_id = targets[0]
 var application := parent == "course_applications"
 var back_text: String = {"course_lesson":"Lesson", "course_applications":"Word applications"}.get(parent, "Patterns")
 _begin("course_form", "Choose how to practice" if application else "Choose what to check", back_text)
 var state: State = panel.journal.course
 var ownership := targets.size() == 1 and state.catalog.is_ownership(targets[0])
 var introduction := "Choose reading, spelling on paper, or both. A second word follows when the first needed help."
 if application:
  introduction = "Try one example per direction. The helper records each attempt so you can choose what to practice."
 elif ownership:
  introduction = "Choose a written choice, spelling on paper, or both. The helper checks number and ownership separately."
 panel._label(panel.body, introduction, 22)
 for id: String in targets:
  panel._label(panel.body, state.catalog.title(id), 18, panel.MINT)
  if state.catalog.is_join(id):
   panel._label(panel.body, "Start with the whole word. Check the parts separately after a difficulty.", 17, panel.MINT)
  elif state.catalog.observation_lessons.has(id):
   panel._label(panel.body, "Observe each word separately. This lesson uses more than one pattern.", 17, panel.MINT)
 var modes := OptionButton.new()
 modes.name = "CheckDirections"
 modes.custom_minimum_size.y = 43
 if ownership:
  _add_check_mode(modes, "Written choice and spelling", ["spell", "meaning"])
  _add_check_mode(modes, "Written choice only", ["meaning"])
 elif targets.any(func(id: String) -> bool: return "read" in state.catalog.directions_for(id)):
  _add_check_mode(modes, "Reading and spelling", ["spell", "read"])
  _add_check_mode(modes, "Reading only", ["read"])
 _add_check_mode(modes, "Spelling only", ["spell"])
 modes.select(0)
 panel.body.add_child(modes)
 if "F109" in targets:
  panel._label(panel.body, "Possessive punctuation is sampled only when spelling is selected.", 17, panel.MINT)
 _add_comparison_notice(modes, {"A":targets,"B":targets})
 _button("Start course Form A", _start_form.bind("A", targets, modes)).grab_focus()
 _button("Start course Form B", _start_form.bind("B", targets, modes))
 if parent in ["course_focused", "course_applications"]:
  _button("Open this practice with a helper", _show_focus_practice.bind(targets[0], "course_form"))

func _add_check_mode(picker: OptionButton, title: String, directions: Array) -> void:
 picker.add_item(title)
 picker.set_item_metadata(picker.item_count - 1, directions)

func _add_comparison_notice(picker: OptionButton, forms: Dictionary) -> void:
 var notice: Label = panel._label(panel.body, "", 17, panel.MINT)
 notice.name = "CourseComparisonHistory"
 picker.item_selected.connect(_update_comparison_notice.bind(picker, forms, notice))
 _update_comparison_notice(picker.selected, picker, forms, notice)

func _update_comparison_notice(index: int, picker: OptionButton, forms: Dictionary, notice: Label) -> void:
 var state: State = panel.journal.course
 var messages := PackedStringArray()
 for form: String in State.Catalog.FORMS:
  for direction: String in picker.get_item_metadata(index):
   var history := state.comparison_history(forms[form], form, direction)
   var caption := "Form %s · %s" % [form, LABELS[direction]]
   if history.exact:
    messages.append(caption + " · An exact word already appeared")
   if history.related:
    messages.append(caption + " · A related word already appeared")
 notice.text = "\n".join(messages)
 notice.visible = not messages.is_empty()

func _start_form(form: String, targets: Array, picker: OptionButton) -> void:
 _start(form, targets, picker.get_selected_metadata())

func _start(form: String, targets: Array, directions: Array = State.Catalog.DIRECTIONS) -> void:
 if panel.journal.course.start(form, targets, directions):
  _show_prompt()

func _show_prompt(show_key := false, show_parts := false) -> void:
 var state: State = panel.journal.course
 var item := state.next_prompt()
 if item.is_empty():
  _finish_visit()
  return
 if state.needs_break():
  _show_check_break()
  return
 var spelling: bool = item.direction == "spell"
 var written: bool = item.direction == "meaning"
 var joining := state.catalog.is_join(item.lesson)
 var ownership := state.catalog.is_ownership(item.lesson)
 var kind := "Dictation" if spelling else ("Written choice" if written else "Read aloud")
 var phase := " · Follow-up" if item.index == 1 else ""
 var title := "Course check · Form %s · %s%s" % [state.draft.form, kind, phase]
 if state.catalog.is_recall(item.lesson):
  title = "Word recall · Form %s · %s" % [state.draft.form, kind]
 if not state.mixed_group().is_empty():
  var position: int = state.draft.lessons.find(item.lesson) + 1
  title = "Mixed visit · Form %s · %s · %d of %d%s" % [state.draft.form, kind, position, state.draft.lessons.size(), phase]
 _begin("course_prompt", title, "Save and pause")
 if spelling:
  panel._label(panel.body, "Helper, face the screen toward yourself. Say the word, use the phrase, and repeat the word.", 21)
 elif written:
  panel._label(panel.body, "Choose the spelling that fits the sentence.", 21)
  panel._label(panel.body, item.word, 31, panel.GOLD)
 else:
  var lines: Array = item.get("lines", [])
  if lines.is_empty():
   panel._label(panel.body, "Read this word aloud.", 21)
   panel._label(panel.body, item.word, 42, panel.GOLD)
  else:
   var pair: bool = item.lesson.get_slice(".", 0) in ["F122", "F123"]
   panel._label(panel.body, "Read both words aloud." if pair else "Read the sentences aloud.", 21)
   for line: String in lines:
    panel._label(panel.body, line, 29)
 if not spelling or show_key:
  state.present()
 if state.rehearsal(item):
  panel._label(panel.body, "Rehearsal · This word has appeared before.", 17, panel.MINT)
 var focus: Button
 if show_key:
  var context: String = item.context
  var source: String = item.get("source_word", "")
  if not source.is_empty() and source in state.catalog.tokens(context):
   context = ("Use a familiar phrase that keeps the comparison word covered." if spelling
    else "Ask what the word means in this sentence.")
  if spelling:
   panel._label(panel.body, item.word, 33, panel.GOLD)
   panel._label(panel.body, context, 21)
  if state.catalog.focused_checks.has(item.lesson):
   if not spelling:
    panel._label(panel.body, context, 18, panel.MINT)
   panel._label(panel.body, state.catalog.focused_checks[item.lesson].criterion, 18, panel.MINT)
   if not state.rehearsal(item) and state.has_related_exposure(item):
    panel._label(panel.body, "A related word appeared earlier. Note any clue or support the learner used.", 17, panel.MINT)
   if ownership and state.open_ownership_key(item):
    focus = _show_ownership_key(state, item, written)
  elif item.lesson == "F057" and item.word == "cereal":
   panel._label(panel.body, "Listening comparison only. Cereal has no written i. Check the spelling separately in F057 medial i.", 18, panel.MINT)
  elif item.lesson == "F069" and item.word == "loin":
   panel._label(panel.body, "Observation only. This means a cut of meat. Skip an unfamiliar word and try the simpler oi check.", 18, panel.MINT)
  elif item.lesson == "F081" and item.word == "perfect":
   panel._label(panel.body, "Observation only. Both stress patterns are possible here. Try the complete sentences in F081.", 18, panel.MINT)
  elif item.lesson in ["F070","F082"] and item.word in ["ploy","soy","girth","twirl"]:
   panel._label(panel.body, "Check spoken familiarity. Skip an unfamiliar word and try a simpler example before a blend.", 18, panel.MINT)
  elif state.catalog.observation_lessons.has(item.lesson):
   var card: Dictionary = state.catalog.review_cards.get(item.lesson, {})
   panel._label(panel.body, card.get("look", "Notice which part of the word needed help."), 18, panel.MINT)
  else:
   var lesson: Dictionary = state.catalog.lessons[item.lesson]
   panel._label(panel.body, KEY_HINTS.get(item.lesson, lesson.model), 18, panel.MINT)
 elif written:
  focus = _show_written_choices(state, item)
 else:
  var caption := "Show helper word" if spelling else ("Check parts privately" if joining else "Show helper note")
  focus = _button(caption, _show_prompt.bind(true, joining and not spelling))
  if not spelling:
   focus.tooltip_text = "Read the helper note privately after the learner has tried."
 if joining and show_key:
  if show_parts and state.check_parts():
   var instruction := "Say each part separately with the spelling covered." if spelling else "Show one written part at a time on paper."
   panel._label(panel.body, instruction, 18, panel.MINT)
   panel._label(panel.body, " · ".join(item.parts), 27, panel.GOLD)
  else:
   focus = _button("Check parts privately", _show_prompt.bind(true, true))
 panel._label(panel.body, "Helper, mark the first unaided attempt. Skip if the response is uncertain.", 17)
 var options := state.mark_options(item.lesson)
 for code: String in options:
  var button := _button(options[code], _mark.bind(code))
  button.disabled = not state.can_mark(item, code) or (spelling and not show_key and code != "S")
  if joining and State.JOIN_MARKS.has(code) and not show_parts:
   button.disabled = true
  if ownership and code in ["I","H"] and not show_key:
   button.disabled = true
  if focus == null and not button.disabled:
   focus = button
 if not state.completed_checks().is_empty():
  _button("Finish with completed checks", _finish_visit.bind(true))
 if focus != null:
  focus.grab_focus()
 panel._save_progress()

func _show_check_break() -> void:
 _begin("course_check_break", "Take a break?", "Save and pause")
 panel._label(panel.body, "The next word will be here when you’re ready.", 21)
 var resume := _button("Continue check", _continue_check)
 if not panel.journal.course.completed_checks().is_empty():
  _button("Finish with completed checks", _finish_visit.bind(true))
 resume.grab_focus()
 panel._save_progress()

func _continue_check() -> void:
 if panel.journal.course.continue_after_break():
  _show_prompt()

func _finish_visit(completed_only := false) -> void:
 var state: State = panel.journal.course
 var group := state.mixed_group()
 var completed := state.completed_checks()
 if completed.is_empty() or (not completed_only and not state.next_prompt().is_empty()):
  return
 result_checks = completed
 result_mixed_title = state.catalog.mixed_visits[group].title if not group.is_empty() else ""
 results_from_history = false
 var rehearsal := state.completed_rehearsal(completed)
 var changed := state.finish(panel._now(), completed_only)
 var focused := result_checks.keys().any(func(id: String) -> bool: return state.catalog.focused_checks.has(id))
 var message := "" if changed or focused else "Your saved course observations are still available."
 if rehearsal:
  message = "Rehearsal words count as practice. Saved observations use fresh words."
 _show_results(message)
 panel._save_progress()

func _show_written_choices(state: State, item: Dictionary) -> Button:
 var group := ButtonGroup.new()
 var selected := state.written_choice(item)
 var locked := state.ownership_key_opened(item)
 var first: Button
 for option: String in item.options:
  var button := _button(option, _select_written_option.bind(option))
  button.toggle_mode = true
  button.button_group = group
  button.set_pressed_no_signal(option == selected)
  button.disabled = locked
  if first == null:
   first = button
 var reveal := _button("Show helper key", _show_prompt.bind(true))
 reveal.name = "CourseOwnershipKey"
 reveal.disabled = selected.is_empty()
 return reveal if locked else first

func _select_written_option(option: String) -> void:
 if panel.journal.course.choose_written_option(option):
  (panel.body.get_node("CourseOwnershipKey") as Button).disabled = false
  panel._save_progress()

func _show_ownership_key(state: State, item: Dictionary, written: bool) -> Button:
 if written:
  panel._label(panel.body, "Learner chose %s" % state.written_choice(item), 20)
  panel._label(panel.body, "Written answer · %s" % item.answer, 20, panel.GOLD)
 if state.meaning_confirmed(item):
  panel._label(panel.body, "Number and ownership confirmed.", 17, panel.MINT)
  return null
 return _button("Confirm number and ownership", _confirm_ownership)

func _confirm_ownership() -> void:
 if panel.journal.course.confirm_ownership_meaning():
  _show_prompt(true)

func _mark(code: String) -> void:
 if panel.journal.course.mark(code):
  _show_prompt()

func _confirm_discard() -> void:
 _begin("course_discard", "Discard the unfinished course check?", "Word Study Course")
 _button("Keep unfinished check", show_home).grab_focus()
 _button("Discard this course check", _discard)

func _discard() -> void:
 var state: State = panel.journal.course
 var draft := state.draft
 state.draft = {}
 if not _save_selection():
  state.draft = draft
  return
 show_home()

func _show_history() -> void:
 _begin("course_history", "Saved course results", "Word Study Course")
 var state: State = panel.journal.course
 var titles := {}
 for key: String in state.observations:
  titles[key.rsplit(".", true, 1)[0]] = true
 for key: String in state.focused_visits:
  titles[key.rsplit(".", true, 1)[0]] = true
 var first: Button
 for id: String in state.catalog.lessons.keys() + state.catalog.focused_checks.keys():
  if not titles.has(id):
   continue
  var button := _button(state.catalog.title(id), _show_lesson_results.bind(id))
  if first == null:
   first = button
 if first != null:
  first.grab_focus()

func _show_lesson_results(id: String) -> void:
 result_checks = {}
 result_checks[id] = panel.journal.course.catalog.directions_for(id)
 result_mixed_title = ""
 results_from_history = true
 _show_results()

func _sample_note(id: String, direction: String, form: String, marks: Array) -> String:
 # F081 B starts with perch. The stress ambiguity applies only when the
 # learner actually reached the second word.
 if id == "F057" and direction == "read" and form == "A":
  return "Cereal has no written i. Use F057 medial i to check the letters."
 if id == "F069" and direction == "spell" and form == "A":
  return "Check the meaning of loin before drawing conclusions about oi."
 if id == "F081" and direction == "read" and form == "B" and marks.size() > 1:
  return "Perfect needs a sentence to distinguish its two stress patterns."
 return ""

func _show_results(message := "") -> void:
 var title := "Course check results" if result_mixed_title.is_empty() else result_mixed_title
 _begin("course_results", title, "Saved results" if results_from_history else "Word Study Course")
 var state: State = panel.journal.course
 if not message.is_empty():
  panel._label(panel.body, message, 19, panel.MINT)
 _button("Open My Course Plan", _show_plan).grab_focus()
 for id: String in result_checks:
  var focused := state.catalog.focused_checks.has(id)
  var broad_observation := state.catalog.observation_lessons.has(id)
  for direction: String in result_checks[id]:
   if direction not in state.catalog.directions_for(id):
    continue
   var key := id + "." + direction
   var result: Dictionary = state.observations.get(key, {})
   var visits: Array = state.focused_visits.get(key, [])
   if results_from_history and result.is_empty() and visits.is_empty():
    continue
   panel._label(panel.body, "%s · %s" % [state.catalog.title(id), LABELS[direction]], 22, panel.GOLD)
   if not visits.is_empty():
    var caption := "View focused visits"
    if visits.any(func(visit: Variant) -> bool: return visit is Dictionary and (
     not state.review_turn(visit, 0).is_empty() or not state.review_turn(visit, 1).is_empty())):
     caption = "View focused visits and review responses"
    _button(caption, _show_focused_visits.bind(id, direction))
    _add_subject_link(id, direction, visits.size() - 1, visits.back(), false)
   if state.catalog.prompt_count(id) == 1:
    if not visits.is_empty():
     _show_word_outcome(state, id, direction, visits.back())
    continue
   var part_review := state.catalog.is_join(id) and _latest_visit_has_mark(visits, "C")
   var meaning_review := state.catalog.is_ownership(id) and _latest_visit_has_mark(visits, "M")
   if part_review:
    panel._label(panel.body, "Latest visit · One part needs checking. Try each part on its own before sampling the join again.", 17, panel.MINT)
   if meaning_review:
    panel._label(panel.body, "Latest visit · Meaning unclear. Ask who owns what and how many there are before sampling the written form again.", 17, panel.MINT)
   if result.is_empty():
    if not part_review and not meaning_review:
     panel._label(panel.body, "No saved observation.", 17)
    continue
   var marks: Array = result.marks
   var reason := "The follow-up did not confirm the first difficulty."
   match marks:
    ["H", "H"]:
     reason = "Helper observation · Two words were marked for review."
     if state.catalog.is_join(id):
      reason = "Both parts worked alone in two words. The helper marked difficulty putting them together."
     elif state.catalog.is_ownership(id):
      reason = "The helper confirmed the meaning and marked the written form for review on two items."
     elif focused:
      reason = "The helper marked two difficulties with this same spelling pattern."
     elif id in State.Catalog.PILOT_LESSONS:
      reason = "The target needed help on two words."
    ["H", "I"]: reason = "One word needed help and one was independent."
    ["I"]: reason = "Independent on this sample."
    ["O"]: reason = "A different difficulty came up."
   var date := Time.get_date_string_from_unix_time(result.at)
   var observation := _sample_note(id,direction,result.form,marks)
   if not observation.is_empty():
    panel._label(panel.body, "Form %s · %s · Observation only. %s" % [result.form,date,observation], 17)
    continue
   var label := " · Lesson observation" if broad_observation else ""
   panel._label(panel.body, "Form %s · %s%s\n%s" % [result.form, date, label, reason], 17)
   if broad_observation or marks != ["H", "H"]:
    continue
   var saved := key in state.goals
   var caption := "Choose practice for My Course Plan" if id not in State.Catalog.PILOT_LESSONS else "Add to My Course Plan"
   var pin := _button("Saved in My Course Plan" if saved else caption, _save_goal.bind(id, direction, true))
   pin.name = "CourseGoal_" + id.replace(".", "_") + "_" + direction
   pin.disabled = saved
   if TOPICS.has(key):
    var topic: Dictionary = TOPICS[key]
    var journal = panel.journal
    if journal.lesson_index(panel._study_topics(topic.activity), topic.topic) >= 0:
     var added: bool = topic in journal.study_focus
     var exact := _button("Saved in Word Study Focus" if added else "Add matching game activity to Word Study Focus",
      _pin_legacy.bind(topic))
     exact.name = "CourseFocus_" + id + "_" + direction
     exact.disabled = added
  if state.catalog.review_cards.has(id):
   _button("Open guided practice", _show_guided_card.bind(id, _show_results, "Check results"))

func _show_word_outcome(state: State, id: String, direction: String, visit: Variant) -> void:
 if visit is Dictionary and visit.get("items") is Array and visit.items.size() == 1:
  var item: Variant = visit.items[0]
  if item is Dictionary:
   var outcome: String = state.mark_options(id).get(item.get("mark"), "")
   if item.get("rehearsal") == true:
    outcome = "Rehearsal"
   if not outcome.is_empty():
    var caption := "Latest visit"
    if state.catalog.is_recall(id):
     caption = "Later word recall" if visit.get("form") == "B" else "First word sample"
    panel._label(panel.body, "%s · %s" % [caption, outcome], 17, panel.MINT)
    if visit.has("earlier_sample_day"):
     panel._label(panel.body, "Earlier Form A sample · %s" % visit.earlier_sample_day, 17)
 _button("Open guided practice", _show_focus_practice.bind(id, "course_results", direction))
 var saved := id + "." + direction in state.goals
 var keep := _button("Saved in My Course Plan" if saved else "Keep this activity in My Course Plan", _save_goal.bind(id, direction, true))
 keep.disabled = saved

func _latest_visit_has_mark(visits: Array, code: String) -> bool:
 if visits.is_empty() or not visits.back() is Dictionary:
  return false
 var items: Variant = visits.back().get("items")
 return items is Array and items.any(func(item: Variant) -> bool:
  return item is Dictionary and item.get("mark") == code and item.get("rehearsal") != true)

func _add_subject_link(id: String, direction: String, index: int, visit: Variant, history: bool) -> void:
 var state: State = panel.journal.course
 var card := state.subject_transfer(id, direction, visit)
 if card.is_empty():
  return
 var form: String = visit.form
 var draft := state.secondary_draft
 var caption := "Try a subject passage"
 if not draft.is_empty():
  if draft.id != card or draft.form != form:
   panel._label(panel.body, "Another subject visit is paused. Finish it in Subject vocabulary to open this passage.", 17, panel.MINT)
   return
  caption = "Resume subject passage"
 elif not state.secondary_result(card, form).is_empty():
  caption = "Review subject observations"
 var key := "Transfer_%s_%s_%d" % [id.replace(".", "_"), direction, index]
 var back_to := _return_from_transfer.bind(id, direction, history, key)
 var button := _button(caption + " · Form " + form, secondary.open_transfer.bind(card, form, back_to))
 button.name = key
 button.accessibility_name = "%s · %s · %s" % [button.text, state.catalog.title(id), LABELS[direction]]

func _return_from_transfer(id: String, direction: String, history: bool, key: String) -> void:
 if history:
  _show_focused_visits(id, direction)
 else:
  _show_results()
 var link := panel.body.get_node_or_null(key) as Button
 if link != null:
  _restore_focused_button(link)

func _show_focused_visits(id: String, direction: String, selected := Vector2i(-1, -1)) -> void:
 var state: State = panel.journal.course
 _begin("course_focus_visits", "%s · %s visits" % [state.catalog.title(id), LABELS[direction].to_lower()], "Check results")
 var visits: Array = state.focused_visits.get(id + "." + direction, [])
 var options := state.mark_options(id)
 var previous: Button
 for index in range(visits.size() - 1, -1, -1):
  var visit: Variant = visits[index]
  if not visit is Dictionary or visit.get("version") != 1 or not visit.get("items") is Array:
   continue
  var labels := PackedStringArray()
  for item: Variant in visit.items:
   if item is Dictionary and options.has(item.get("mark")):
    labels.append("Rehearsal" if item.get("rehearsal") == true else options[item.mark])
  var at: Variant = visit.get("at")
  var date: String = visit.get("day", "") if state.catalog.is_recall(id) else ""
  if date.is_empty() and (at is int or at is float):
   date = Time.get_date_string_from_unix_time(int(at))
  panel._label(panel.body, "Form %s · %s\n%s" % [visit.get("form", ""), date, " / ".join(labels)], 19)
  for turn_index in visit.items.size():
   var turn := state.review_turn(visit, turn_index)
   if not turn.is_empty():
    var cursor := Vector2i(index, turn_index)
    var button := _button("Review turn %d privately" % (turn_index + 1),
     _show_turn_review.bind(id, direction, turn, visit.get("form", ""), cursor))
    if cursor == selected:
     previous = button
  _add_subject_link(id, direction, index, visit, true)
 if previous != null:
  _restore_focused_button(previous)
 else:
  panel.back_button.grab_focus()

func _show_turn_review(id: String, direction: String, turn: Dictionary, form: String, cursor: Vector2i) -> void:
 return_to_review_visit = _show_focused_visits.bind(id, direction, cursor)
 _begin("course_turn_review", "Review response · with a helper", "Focused visits")
 var state: State = panel.journal.course
 var outcome: String = state.mark_options(id).get(turn.mark, "")
 if turn.get("rehearsal") == true:
  outcome = "Rehearsal"
 panel._label(panel.body, "Form %s · %s · %s" % [form, LABELS[direction], outcome], 20, panel.MINT)
 panel._label(panel.body, "Helper, face the screen toward yourself. Record what you heard or saw before comparing words.", 20)
 var saved: Variant = turn.get("review_notes")
 var notes: Dictionary = saved if saved is Dictionary else {}
 panel._label(panel.body, "Original response · optional, without names or personal details", 17)
 var response := LineEdit.new()
 response.name = "CourseReviewResponse"
 response.max_length = 120
 response.custom_minimum_size.y = 42
 if notes.get("response") is String:
  response.text = notes.response
 panel.body.add_child(response)
 var source: String = turn.get("source_word", "")
 var pair := state.catalog.focused_pair(id, form, turn) if direction == "read" else []
 var fields := state.review_fields(id, direction, source, not pair.is_empty())
 # Keep earlier observations under their original name, even on paired readings.
 if id.get_slice(".", 0) in ["F122", "F123"] and notes.has("base_word"):
  fields.insert(1, "base_word")
 if not pair.is_empty():
  panel._label(panel.body, "Record each word’s main beat in printed order. Accept local pronunciation.", 19, panel.MINT)
 elif fields.has("base_spelling"):
  panel._label(panel.body, "Ask for the spelling of the base before showing the comparison.", 19, panel.MINT)
 elif not source.is_empty() and id.get_slice(".", 0) not in ["F122", "F123"]:
  var word_type: String = State.REVIEW_FIELDS[state.source_review_field(id)].label.to_lower()
  panel._label(panel.body, "Ask for the %s from memory before showing the comparison." % word_type, 19, panel.MINT)
 var pickers := {}
 for field: String in fields:
  var spec: Dictionary = State.REVIEW_FIELDS[field]
  var label: String = "Reading the target part" if field == "pronunciation" and not source.is_empty() else spec.label
  if field == "pronunciation" and fields.has("other_part"):
   label = "Reading the word part"
  panel._label(panel.body, label, 19)
  var picker := OptionButton.new()
  picker.name = "Review_" + field
  picker.accessibility_name = label
  picker.custom_minimum_size.y = 42
  picker.add_item("Open")
  for option: String in spec.options:
   picker.add_item(option)
   if notes.get(field) == option:
    picker.select(picker.item_count - 1)
  pickers[field] = picker
  panel.body.add_child(picker)
 _button("Save review notes", _save_turn_review.bind(turn, response, pickers))
 var comparison := VBoxContainer.new()
 panel.body.add_child(comparison)
 _button("Show word and comparison", _reveal_review_comparison.bind(turn, comparison, pair))
 panel.back_button.grab_focus()

func _save_turn_review(turn: Dictionary, response: LineEdit, pickers: Dictionary) -> void:
 var notes := {}
 var text := response.text.strip_edges()
 if not text.is_empty():
  notes.response = text
 for field: String in pickers:
  var picker: OptionButton = pickers[field]
  if picker.selected > 0:
   notes[field] = picker.get_item_text(picker.selected)
 var previous: Variant = turn.get("review_notes")
 if notes.is_empty():
  turn.erase("review_notes")
 else:
  turn.review_notes = notes
 if _save_selection():
  panel.footer.text = "Review notes saved."
 elif previous != null:
  turn.review_notes = previous
 else:
  turn.erase("review_notes")

func _reveal_review_comparison(turn: Dictionary, comparison: VBoxContainer, pair: Array) -> void:
 if comparison.get_child_count() > 0:
  return
 var detail := State.Catalog.review_details(turn)
 var parts: Array = detail.focus_part
 var word := RichTextLabel.new()
 word.name = "CourseReviewWord"
 word.fit_content = true
 word.scroll_active = false
 word.add_theme_font_size_override("normal_font_size", 36)
 word.add_theme_font_size_override("bold_font_size", 36)
 comparison.add_child(word)
 word.add_text(parts[0])
 word.push_color(panel.GOLD)
 word.push_bold()
 word.add_text(parts[1])
 word.pop_all()
 word.add_text(parts[2])
 if not pair.is_empty():
  panel._label(comparison, "Printed order", 18, panel.MINT)
 for index: int in pair.size():
  panel._label(comparison, "%d · %s · main beat %d" % [index + 1, pair[index].word, pair[index].beat], 20, panel.MINT)
 if not pair.is_empty():
  panel._label(comparison, "The comparison below names the base first.", 17)
 var after: String = detail.get("after", "")
 if not after.is_empty():
  panel._label(comparison, after, 20)
 panel._record_course_print(turn.word + " " + after)
 await panel.get_tree().process_frame
 if is_instance_valid(comparison) and comparison.is_inside_tree():
  var scroll := panel.body.get_parent() as ScrollContainer
  scroll.ensure_control_visible(comparison)

func _pin_legacy(topic: Dictionary) -> void:
 if panel.journal.add_study_focus(topic.activity, topic.topic):
  if not _save_selection():
   panel.journal.study_focus.erase(topic)
   return
  _show_results()

func _save_selection() -> bool:
 if panel.journal.save() == OK:
  return true
 panel.footer.text = "The change could not be saved. Try again."
 return false

func _begin(mode: String, title: String, back_text: String) -> void:
 panel._begin_screen(mode, title)
 panel.back_button.text = back_text

func _button(title: String, action: Callable) -> Button:
 return panel._button(panel.body, title, action)
