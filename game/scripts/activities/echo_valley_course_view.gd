extends RefCounted

const State = preload("res://scripts/activities/echo_valley_course_state.gd")
const TOPICS := {
 "F050.read":{"activity":"decode","topic":"long-a-ai"},
 "F050.spell":{"activity":"dictation","topic":"long-a-ai"},
}
const LABELS := {"read":"Reading", "spell":"Spelling"}
const KEY_HINTS := {
 "F050":"Listen for long A together, or look for ai in the spelling.",
 "F089":"Check that both closed parts stay in order. Allow the learner’s usual pronunciation.",
}

var panel: Control
var chapter := ""
var lesson_id := ""
var lesson_parent := "course"
var lesson_stage := "model"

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
 _button("My Course Plan", _show_plan)
 if state.draft.is_empty():
  _button("Check ai and two closed parts · with a helper", _choose_form.bind(State.Catalog.CHECK_LESSONS))
 else:
  _button("Resume course check · Form " + str(state.draft.form), _show_prompt)
  _button("Discard unfinished course check", _confirm_discard)
 if not state.observations.is_empty():
  _button("Saved course check results", _show_results)

func back() -> void:
 match panel.mode:
  "course":
   panel._learning_center()
  "course_chapter":
   _show_chapters()
  "course_prompt":
   show_home()
   panel._save_progress()
  "course_lesson":
   if lesson_stage != "model":
    _show_lesson(lesson_id, lesson_parent)
   elif lesson_parent == "course_plan":
    _show_plan()
   else:
    _show_chapter(chapter)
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
 var back_text := "Lesson" if stage != "model" else ("My Course Plan" if parent == "course_plan" else "Chapter")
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
   if parent != "course_plan":
    for direction: String in State.Catalog.DIRECTIONS:
     var button := _button("Keep %s in My Course Plan" % LABELS[direction].to_lower(),
      _save_goal.bind(id, direction, false))
     button.disabled = id + "." + direction in state.goals
   if id in State.Catalog.CHECK_LESSONS and state.draft.is_empty():
    _button("Check this lesson · with a helper", _choose_form.bind([id]))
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

func _show_plan() -> void:
 _begin("course_plan", "My Course Plan", "Word Study Course")
 var state: State = panel.journal.course
 if state.goals.is_empty():
  panel._label(panel.body, "Choose practice from a lesson or your check results.")
  _button("Browse word lessons", _show_chapters).grab_focus()
  return
 var first: Button
 for goal: String in state.goals:
  var id := goal.get_slice(".", 0)
  var direction := goal.get_slice(".", 1)
  var lesson: Dictionary = state.catalog.lessons[id]
  var row: HBoxContainer = panel._row(panel.body)
  var lesson_button: Button = panel._button(row, "%s · %s" % [lesson.title, LABELS[direction]],
   _show_lesson.bind(id, "course_plan", direction))
  lesson_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  panel._button(row, "Remove", _remove_goal.bind(goal))
  if first == null:
   first = lesson_button
 first.grab_focus()

func _save_goal(lesson: String, direction: String, from_results: bool) -> void:
 var state: State = panel.journal.course
 if state.add_goal(lesson, direction):
  if not _save_selection():
   state.goals.erase(lesson + "." + direction)
   return
  if from_results:
   _show_results()
  else:
   _show_lesson(lesson, lesson_parent)

func _remove_goal(goal: String) -> void:
 var goals: Array[String] = panel.journal.course.goals
 var index := goals.find(goal)
 if index < 0:
  return
 goals.remove_at(index)
 if not _save_selection():
  goals.insert(index, goal)
  return
 _show_plan()

func _choose_form(targets: Array) -> void:
 _begin("course_form", "Choose a course check form", "Word Study Course")
 panel._label(panel.body, "Spell on paper first, then read aloud. A second word follows an attempt that needed help with the same pattern.", 22)
 for id: String in targets:
  panel._label(panel.body, panel.journal.course.catalog.lessons[id].title, 18, panel.MINT)
 _button("Start course Form A", _start.bind("A", targets)).grab_focus()
 _button("Start course Form B", _start.bind("B", targets))

func _start(form: String, targets: Array) -> void:
 if panel.journal.course.start(form, targets):
  _show_prompt()

func _show_prompt(show_key := false) -> void:
 var state: State = panel.journal.course
 var item := state.next_prompt()
 if item.is_empty():
  var changed := state.finish(panel._now())
  _show_results("" if changed else "Your saved course observations are still available.")
  panel._save_progress()
  return
 var spelling: bool = item.direction == "spell"
 var kind := "Dictation" if spelling else "Read aloud"
 var phase := " · Follow-up" if item.index == 1 else ""
 _begin("course_prompt", "Course check · Form %s · %s%s" % [state.draft.form, kind, phase], "Save and pause")
 if spelling:
  panel._label(panel.body, "Helper, face the screen toward yourself. Say the word, use the phrase, and repeat the word.", 21)
 else:
  panel._label(panel.body, "Read this word aloud.", 21)
  panel._label(panel.body, item.word, 42, panel.GOLD)
 if not spelling or show_key:
  state.present()
 if state.rehearsal(item):
  panel._label(panel.body, "Rehearsal · This word has appeared before.", 17, panel.MINT)
 var focus: Button
 if show_key:
  if spelling:
   panel._label(panel.body, item.word, 33, panel.GOLD)
   panel._label(panel.body, item.context, 21)
  panel._label(panel.body, KEY_HINTS[item.lesson], 18, panel.MINT)
 else:
  var caption := "Show helper word" if spelling else "Show helper note"
  focus = _button(caption, _show_prompt.bind(true))
  if not spelling:
   focus.tooltip_text = "Read the helper note privately after the learner has tried."
 panel._label(panel.body, "Helper, mark the first unaided attempt. Skip if the response is uncertain.", 17)
 for code: String in State.MARKS:
  var button := _button(State.MARKS[code], _mark.bind(code))
  button.disabled = spelling and not show_key and code != "S"
  if focus == null:
   focus = button
 focus.grab_focus()
 panel._save_progress()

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

func _show_results(message := "") -> void:
 _begin("course_results", "Course check results", "Word Study Course")
 var state: State = panel.journal.course
 if not message.is_empty():
  panel._label(panel.body, message, 19, panel.MINT)
 _button("Open My Course Plan", _show_plan).grab_focus()
 for id: String in State.Catalog.CHECK_LESSONS:
  var lesson: Dictionary = state.catalog.lessons[id]
  for direction: String in State.Catalog.DIRECTIONS:
   var key := id + "." + direction
   var result: Dictionary = state.observations.get(key, {})
   panel._label(panel.body, "%s · %s" % [lesson.title, LABELS[direction]], 22, panel.GOLD)
   if result.is_empty():
    panel._label(panel.body, "No saved observation.", 17)
    continue
   var marks: Array = result.marks
   var reason := "The follow-up did not confirm the first difficulty."
   match marks:
    ["H", "H"]: reason = "The target needed help on two words."
    ["H", "I"]: reason = "One word needed help and one was independent."
    ["I"]: reason = "Independent on this sample."
    ["O"]: reason = "A different difficulty came up."
   var date := Time.get_date_string_from_unix_time(result.at)
   panel._label(panel.body, "Form %s · %s\n%s" % [result.form, date, reason], 17)
   if marks != ["H", "H"]:
    continue
   var saved := key in state.goals
   var pin := _button("Saved in My Course Plan" if saved else "Add to My Course Plan", _save_goal.bind(id, direction, true))
   pin.name = "CourseGoal_" + id + "_" + direction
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
