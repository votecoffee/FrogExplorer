extends SceneTree
## Check every private subject reference and take representative visits through restart.
# Load only the panel and journal so a curriculum check can run before world imports.
const Journal = preload("res://scripts/activities/echo_valley_progress.gd")
const SubjectPanel = preload("res://scripts/activities/echo_valley_panel.gd")
const FIRST_VISITS := ["F121.hydro", "F123.fieldSteady", "F120.fieldPort", "F122.fieldShift", "F123.fieldShift"]
const TRANSFER_CARDS := {
 "F120.carry":"F120.fieldPort", "F120.look":"F120.fieldSpect", "F120.say":"F120.fieldDict",
 "F120.pull":"F120.fieldTract", "F120.build":"F120.fieldStruct",
 "F121.distance":"F121.fieldTele", "F121.small":"F121.fieldMicro", "F121.water":"F121.fieldHydro",
 "F121.life":"F121.fieldBio", "F121.earth":"F121.fieldGeo",
 "F122.shift":"F122.fieldShift", "F122.steady":"F122.fieldSteady",
 "F123.shift":"F123.fieldShift", "F123.steady":"F123.fieldSteady",
}
const DOMAINS := ["Spelling", "Whole-word reading", "Meaningful parts", "Stress", "Passage reading", "Meaning"]
const MARKS := ["Open", "Independent", "Needed support", "Uncertain", "Rehearsal", "Skipped"]
const ENTRIES := {"spelling":"Independent","word_reading":"Rehearsal","parts":"Uncertain",
 "stress":"Skipped","passage_reading":"Needed support"}

var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
 run.call_deferred()

func check(value: bool, message: String) -> void:
 checks += 1
 if not value:
  failures.append(message)
  print("FAIL ", message)

func find_button(panel: Control, prefix: String) -> Button:
 for button: Button in panel.body.find_children("*", "Button", true, false):
  if button.is_visible_in_tree() and button.text.begins_with(prefix):
   return button
 return null

func click(panel: Control, prefix: String) -> void:
 var button := find_button(panel, prefix)
 check(button != null and not button.disabled, "Can select " + prefix)
 if button != null and not button.disabled:
  button.pressed.emit()

func _visible_labels(panel: Control) -> Array:
 return panel.body.find_children("*", "Label", true, false).filter(
  func(label: Label) -> bool: return label.is_visible_in_tree()).map(func(label: Label) -> String: return label.text)

func _expected(id: String, form: String) -> Dictionary:
 var notes := ENTRIES.duplicate()
 if id.get_slice(".", 0) in ["F120", "F121"]:
  notes.target_letters = "Independent"
  notes.other_part = "Needed support" if form == "A" else "Uncertain"
 else:
  notes.first_reading = "Independent"
  notes.first_stress = "Uncertain"
  if form == "A":
   notes.second_reading = "Needed support"
   notes.second_stress = "Rehearsal"
 if ".field" in id:
  if form == "A":
   notes.related_word = "Needed support"
  else:
   notes.meaning = "Independent"
 return notes

func _check_forms(state: RefCounted, authored: Dictionary) -> void:
 var singles := 0
 var pairs := 0
 var builds := 0
 for id: String in authored:
  for form: String in ["A", "B"]:
   var item: Dictionary = authored[id].forms[form]
   var key: Dictionary = state.catalog.secondary_reference(id, form)
   var labels := DOMAINS.duplicate()
   if ".field" in id:
    builds += 1
    labels.append("Build a related word")
    check(key.get("build") == item.build and key.get("example") == item.example, "Private production " + id + form)
   if item.read.size() == 1:
    singles += 1
    labels.append_array(["Other word part", "Target letters in reading"])
    check(key.get("reading_parts") == item.reading_parts and "".join(item.reading_parts) == item.read[0],
     "Target letters match the complete word on " + id + form)
   else:
    pairs += 1
    labels.append_array(["First word stress", "Second word stress", "First word reading", "Second word reading"])
    check(key.get("reading_beats") == item.reading_beats, "Beat order on " + id + form)
   var domains: Dictionary = state.secondary_domains(id, form)
   check(domains.values() == labels, "Only applicable fields on " + id + form)
   var notes := {}
   for domain: String in domains:
    notes[domain] = "Independent"
   check(state.start_secondary(id, form) and state.advance_secondary() and state.advance_secondary()
    and state.advance_secondary() and state.finish_secondary(notes)
    and state.secondary_result(id, form).notes == notes, "All fields save for " + id + form)
 check(singles == 40 and pairs == 12 and builds == 28, "Coverage of the 52 forms")
 var snapshot: Dictionary = state.snapshot().duplicate(true)
 state.restore(snapshot)
 check(state.secondary_records == snapshot.secondary.records and state.secondary_records.size() == 52,
  "A journal round trip keeps every form and all its observations")

func _check_compatibility() -> void:
 var state := Journal.new().course
 var legacy := ENTRIES.duplicate()
 legacy.meaning = "Independent"
 legacy.response = "original answer"
 var row := {"day":"2026-10-01","notes":legacy}
 var active := {"id":"F122.fieldShift","form":"B","step":"observations",
  "notes":{"first_reading":"Independent","other_part":"Skipped","second_stress":true,
   "first_stress":"Open","related_word":"wrong","spelling":"Uncertain"}}
 state.restore({"version":1,"secondary":{"records":{"F120.port.A":row},"draft":active}})
 check(state.secondary_result("F120.port", "A") == row, "Six-field records retain the original response and no inferred detail")
 check(state.secondary_draft.notes == {"first_reading":"Independent","spelling":"Uncertain"},
  "Pause drops unknown marks, open fields and details for the wrong kind of card")
 var cards: Dictionary = state.catalog.secondary_cards
 cards["F120.fieldPort"].forms.A.reading_parts = ["p", "ort", "age"]
 cards["F120.fieldPort"].forms.B.example = " "
 cards["F121.hydro"].forms.B.erase("reading_parts")
 cards["F122.fieldShift"].forms.B.reading_beats = [1, 3]
 cards["F123.fieldShift"].forms.B.reading_beats = [2, true]
 cards["F123.family"].forms.A.read.reverse()
 check(state.secondary_domains("F120.fieldPort", "A").has("related_word")
  and not state.secondary_domains("F120.fieldPort", "A").has("target_letters")
  and state.secondary_domains("F120.fieldPort", "B").has("target_letters")
  and not state.secondary_domains("F120.fieldPort", "B").has("related_word"),
  "An incorrect split or missing example affects only that task on that form")
 check(state.secondary_domains("F121.hydro", "B").values() == DOMAINS
  and state.secondary_domains("F121.hydro", "A").has("target_letters")
  and state.secondary_domains("F123.family", "A").values() == DOMAINS
  and not state.secondary_domains("F123.fieldShift", "B").has("first_stress")
  and not state.secondary_domains("F122.fieldShift", "B").has("first_reading"),
  "Missing keys, reordered pairs, booleans and swapped beats withhold the affected detail")
 check(state.finish_secondary({"first_stress":"Skipped","spelling":"Independent","related_word":"Needed support"})
  and state.secondary_result("F122.fieldShift", "B").notes == {"spelling":"Independent","related_word":"Needed support"},
  "A broken reference leaves general observations and the separate production task usable")

func _open_subjects(panel: Control) -> void:
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Subject vocabulary")

func _reopen(panel: Control, path: String) -> void:
 var reopened := Journal.new()
 reopened.load_from(path)
 panel.journal = reopened
 check(not reopened.load_failed and reopened.course.available(), "Isolated journal reopens")
 _open_subjects(panel)
 click(panel, "Resume subject vocabulary")

func _press_pad(index: JoyButton) -> void:
 for pressed: bool in [true, false]:
  var event := InputEventJoypadButton.new()
  event.button_index = index
  event.pressed = pressed
  Input.parse_input_event(event)
 Input.flush_buffered_events()
 await physics_frame
 await process_frame

func _check_navigation(panel: SubjectPanel, id: String, form: String) -> void:
 await process_frame
 await process_frame
 var scroll := panel.body.get_parent() as ScrollContainer
 var fields: Array = panel.journal.course.secondary_domains(id, form).keys()
 var visited := []
 var opened := false
 for step: int in fields.size() + 6:
  var focus := root.gui_get_focus_owner()
  if focus == null:
   break
  if focus is OptionButton:
   check(scroll.get_global_rect().intersects(focus.get_global_rect()), "Focused field scrolls into view")
   visited.append(focus.name.trim_prefix("SubjectVocabulary_"))
   await _press_pad(JOY_BUTTON_DPAD_RIGHT)
   check(focus.selected == 1, "D-pad selects Independent")
   await _press_pad(JOY_BUTTON_DPAD_LEFT)
   check(focus.selected == 0, "D-pad restores Open")
  elif focus is Button and focus.text == "Show reading key privately":
   await _press_pad(JOY_BUTTON_A)
   await process_frame
   var key: Control = panel.body.get_node("SubjectReadingKey")
   opened = key.visible and key.size.y > 0 and key.get_child(0).size.y > 0
   await _press_pad(JOY_BUTTON_A)
   check(not key.visible, "Controller closes the reading key")
  elif focus is Button and focus.text == "Save observations":
   check(opened and visited == fields, "Controller reaches the key and every named field in order")
   return
  await _press_pad(JOY_BUTTON_DPAD_DOWN)
 check(false, "Controller could not reach Save observations on " + id)

func _exercise(panel: SubjectPanel, path: String, id: String, form: String) -> void:
 print("SUBJECT_VISIT ", id, " ", form)
 var card: Dictionary = panel.journal.course.catalog.secondary_cards[id]
 var item: Dictionary = card.forms[form]
 _open_subjects(panel)
 click(panel, card.title)
 click(panel, "Start Form " + form)
 var prompt: String = item.word + "\n" + item.cue
 check(prompt not in _visible_labels(panel), "Private dictation starts covered")
 click(panel, "Show dictation privately")
 check(prompt in _visible_labels(panel), "Helper can see the dictation key")
 click(panel, "Show reading words")
 check(_visible_labels(panel) == item.read and not panel.body.has_node("SubjectReadingKey")
  and find_button(panel, "Show a possible response") == null, "Words are isolated from the cues")
 click(panel, "Show passage")
 check(_visible_labels(panel) == [item.passage], "The passage has no answer or helper notes")
 _reopen(panel, path)
 check(_visible_labels(panel) == [item.passage], "The same passage resumes without the key")
 click(panel, "Return to helper")
 check(panel.mode == "course_secondary_cover" and item.question not in _visible_labels(panel),
  "The learner hands back the screen before observations")
 click(panel, "Open private observations")
 var answer: String = item.answer + "\n" + item.note
 if form == "B" and id in ["F120.fieldPort", "F122.fieldShift"]:
  await _check_navigation(panel, id, form)
 check(item.question in _visible_labels(panel) and answer not in _visible_labels(panel), "Answer remains covered")
 var key := panel.body.get_node_or_null("SubjectReadingKey") as VBoxContainer
 check(key != null and not key.visible, "Private reading reference starts covered")
 if key == null:
  return
 click(panel, "Show reading key privately")
 if item.has("reading_parts"):
  var word := key.get_child(0) as RichTextLabel
  check(word != null and word.get_parsed_text() == item.read[0]
   and _visible_labels(panel).any(func(text: String) -> bool: return text.begins_with("Listen for " + item.reading_parts[1] + " ")),
   "The helper sees the intact word and its target letters")
 else:
  for i: int in 2:
   var line := "%d · %s · main beat %d" % [i + 1, item.read[i], item.reading_beats[i]]
   check(line in _visible_labels(panel), "Display order retained for " + line)
 click(panel, "Hide reading key")
 check(not key.visible and answer not in _visible_labels(panel), "Hiding the key leaves the answer covered")
 if item.has("build"):
  check(item.build in _visible_labels(panel) and item.example not in _visible_labels(panel), "Ask before giving a possible response")
  click(panel, "Show a possible response privately")
  check(item.example in _visible_labels(panel) and answer not in _visible_labels(panel), "Only the requested response opens")
 else:
  check(not panel.body.has_node("SubjectVocabulary_related_word"), "No production mark on an initial visit")
 click(panel, "Show reading key privately")
 var expected := _expected(id, form)
 for domain: String in expected:
  var picker := panel.body.get_node_or_null("SubjectVocabulary_" + domain) as OptionButton
  if picker == null:
   check(false, "Missing subject field " + domain)
   return
  check(picker.selected == 0 and not picker.accessibility_name.is_empty(), "Named control starts open for " + domain)
  picker.select(MARKS.find(expected[domain]))
 panel.course_view.secondary.back()
 if id == FIRST_VISITS[0] and form == "A":
  var source := ProjectSettings.globalize_path(path)
  check(DirAccess.copy_absolute(source, source + ".paused") == OK, "Keep a paused copy for the restart test")
 _reopen(panel, path)
 check(panel.mode == "course_secondary_cover" and panel.journal.course.secondary_result(id, form).is_empty(),
  "An interrupted record stays a private draft")
 click(panel, "Open private observations")
 check(not panel.body.get_node("SubjectReadingKey").visible and item.get("example") not in _visible_labels(panel)
  and panel.journal.course.secondary_draft.notes == expected, "The paused marks return with both references covered")
 check((panel.body.get_node("SubjectVocabulary_passage_reading") as OptionButton).selected == 2,
  "Support survives the pause")
 click(panel, "Save observations")
 var saved := Journal.new()
 saved.load_from(path)
 check(saved.course.secondary_result(id, form).get("notes") == expected, "Only observations actually made are saved")
 if id == "F122.fieldShift" and form == "B":
  click(panel, "Review Form B observations")
  check(panel.mode == "course_secondary_cover", "Editing starts behind the helper cover")
  click(panel, "Open private observations")
  var extra := panel.body.get_node("SubjectVocabulary_second_stress") as OptionButton
  check(extra.selected == 0 and (panel.body.get_node("SubjectVocabulary_second_reading") as OptionButton).selected == 0,
   "The second word remains unasked independently of its partner")
  extra.select(1)
  click(panel, "Save observations")
  click(panel, "Review Form B observations")
  click(panel, "Open private observations")
  extra = panel.body.get_node("SubjectVocabulary_second_stress") as OptionButton
  check(extra.selected == 1, "A helper can add a second stress observation later")
  extra.select(0)
  click(panel, "Save observations")
  check(panel.journal.course.secondary_result(id, form).notes == expected, "Clearing one mark keeps all others")
 check(saved.course.exposures.has_all([item.word, item.term] + item.read), "Presented words survive reopening")
 check(saved.course.observations.is_empty() and saved.course.secondary_goals.is_empty()
  and saved.course.goals == ["F050.read"] and saved.course.next_prompt().lesson == "F050",
  "No score or goal changes and the earlier spelling draft is intact")

func _check_transfer_routes(state: RefCounted) -> void:
 state.restore(null)
 var catalog = state.catalog
 var total := 0
 for id: String in catalog.focused_checks:
  if not TRANSFER_CARDS.has(id):
   if not catalog.transfer_card(id, "A").is_empty() or not catalog.transfer_card(id, "B").is_empty():
    check(false, "Unexpected link on " + id)
   continue
  for form: String in ["A", "B"]:
   for direction: String in ["spell", "read"]:
    var route := id + "." + direction
    check(state.start(form, [id], [direction]) and state.present() and state.mark("I"), "Record " + route + form)
    state.finish(1700000000)
    var visit: Dictionary = state.focused_visits[route].back()
    var turn: Dictionary = state.review_turn(visit, 0)
    check(state.subject_transfer(id, direction, visit) == TRANSFER_CARDS[id], "Linked card for " + route + form)
    var pair: Array = catalog.focused_pair(id, form, turn)
    var fields: Array = state.review_fields(id, direction, turn.get("source_word", ""), not pair.is_empty())
    if id.get_slice(".", 0) in ["F120", "F121"]:
     check(fields.has("other_part") and fields.has("part_meaning") and pair.is_empty(), "Root review " + route)
    elif direction == "spell":
     check(fields == ["spelling","base_spelling","meaning"] and pair.is_empty(), "Dictation leaves stress open " + route)
    else:
     var item: Dictionary = catalog.focused_checks[id].forms[form].read[0]
     var first := 0 if form == "A" else 1
     check(fields == ["pronunciation","first_stress","second_stress","meaning"] and pair.size() == 2
      and pair[0].word + " · " + pair[1].word == item.lines[0]
      and pair[0].beat == item.stress[first] and pair[1].beat == item.stress[1 - first], "Ordered stress " + route + form)
    total += 1
 check(total == 56, "All 14 families, both forms and both directions")
 var visit: Dictionary = state.focused_visits["F120.carry.read"][0].duplicate(true)
 var route: Dictionary = catalog.focused_checks["F120.carry"]
 var original: String = route.transfer_card
 for wrong: Variant in ["F120.port","F120.fieldDict","F121.fieldHydro","F120.missing",false]:
  route.transfer_card = wrong
  check(state.subject_transfer("F120.carry","read",visit).is_empty(), "Reject missing, pilot and sibling cards")
 route.erase("transfer_card")
 check(state.subject_transfer("F120.carry","read",visit).is_empty(), "Do not guess a missing link")
 route.transfer_card = original
 visit.form = "B"
 check(state.subject_transfer("F120.carry","read",visit).is_empty(), "A changed form cannot borrow a turn")
 visit.form = "A"
 check(state.subject_transfer("F120.carry","spell",visit).is_empty(), "Do not borrow a link from another direction")
 visit.items[0].mark = "S"
 check(state.subject_transfer("F120.carry","read",visit).is_empty(), "A skipped sample does not start a passage")
 var saved: Dictionary = state.focused_visits["F122.shift.read"][1].items[0].duplicate(true)
 saved.lines = ["solid · solidity"]
 check(catalog.focused_pair("F122.shift","B",saved).is_empty(), "A stale word order cannot supply a stress key")
 var steady: Dictionary = state.focused_visits["F123.steady.read"][0].items[0]
 var prompt: Dictionary = catalog.focused_checks["F123.steady"].forms.A.read[0]
 var original_beats: Array = prompt.stress
 for invalid: Variant in [[true,1], [1,1.5], [2,1], [0,0], [1], "missing"]:
  prompt.stress = invalid
  check(catalog.focused_pair("F123.steady","A",steady).is_empty(), "Invalid stress data cannot supply a key")
 prompt.stress = original_beats

func _focus_sample(panel: SubjectPanel, id: String, form: String, direction: String) -> void:
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 var state := panel.journal.course
 click(panel, "Word applications" if state.catalog.is_application(id) else "Focused checks")
 click(panel, state.catalog.title(id))
 (panel.body.get_node("CheckDirections") as OptionButton).select(1 if direction == "read" else 2)
 click(panel, "Start course Form " + form)
 if direction == "spell":
  click(panel, "Show helper word")
 elif id == "F122.shift" and form == "B":
  check("solidity · solid" in _visible_labels(panel) and "Read both words aloud." in _visible_labels(panel)
   and find_button(panel, "Try a subject passage") == null, "The learner sees the original unmarked pair")
 click(panel, "Independent")
 check(panel.mode == "course_results" and find_button(panel, "Try a subject passage · Form " + form) != null,
  "An eligible result offers its own form from " + id)

func _exercise_all_links(panel: SubjectPanel) -> void:
 var state := panel.journal.course
 var count := 0
 for id: String in TRANSFER_CARDS:
  for form: String in ["A", "B"]:
   for direction: String in ["read", "spell"]:
    # Start each synthetic visit with a fresh history so every link opens a new card.
    state.restore(null)
    var route := "%s %s %s" % [id, form, direction]
    var card: String = TRANSFER_CARDS[id]
    var item: Dictionary = state.catalog.secondary_cards[card].forms[form]
    _focus_sample(panel, id, form, direction)
    var exposures := state.exposures.duplicate()
    var initial := state.focused_visits.duplicate(true)
    var button := find_button(panel, "Try a subject passage")
    check(button != null and button.accessibility_name.contains(state.catalog.title(id)), "Accessible link " + route)
    click(panel, "Try a subject passage")
    check(state.secondary_draft == {"id":card,"form":form,"step":"dictation"} and state.exposures == exposures,
     "Correct destination without exposure " + route)
    var key: String = item.word + "\n" + item.cue
    check(key not in _visible_labels(panel), "Hidden key " + route)
    click(panel, "Show dictation privately")
    check(key in _visible_labels(panel), "Correct private dictation " + route)
    click(panel, "Show reading words")
    check(_visible_labels(panel) == item.read, "Correct words " + route)
    click(panel, "Show passage")
    check(_visible_labels(panel) == [item.passage], "Unmarked passage " + route)
    click(panel, "Return to helper")
    check(panel.mode == "course_secondary_cover" and item.question not in _visible_labels(panel), "Return cover " + route)
    click(panel, "Open private observations")
    check(item.build in _visible_labels(panel) and item.example not in _visible_labels(panel), "Optional production " + route)
    (panel.body.get_node("SubjectVocabulary_related_word") as OptionButton).select(2)
    click(panel, "Save observations")
    check(panel.mode == "course_results" and state.focused_visits == initial and state.goals.is_empty()
     and state.secondary_result(card,form).get("notes") == {"related_word":"Needed support"}
     and state.secondary_goals.is_empty(), "Independent results " + route)
    check(find_button(panel, "Review subject observations") != null, "Review action " + route)
    await process_frame
    count += 1
    print("UI_LINK ", route, " ", card)
 check(count == 56, "All combinations visited")
 print("SUBJECT_LINKS ", JSON.stringify({"combinations":count,"checks":checks,"failures":failures}))

func _exercise_transfers(panel: SubjectPanel, path: String) -> void:
 panel.journal = Journal.new()
 panel.journal.load_from(path)
 var state := panel.journal.course
 state.restore({"version":1,"goals":["F050.read"]})
 _focus_sample(panel, "F120.carry", "A", "read")
 click(panel, "View focused visits")
 click(panel, "Review turn 1 privately")
 check("Reading the word part" in _visible_labels(panel), "Reading a root is separate from explaining it")
 (panel.body.get_node("Review_other_part") as OptionButton).select(1)
 (panel.body.get_node("Review_part_meaning") as OptionButton).select(2)
 click(panel, "Save review notes")
 _focus_sample(panel, "F122.shift", "A", "spell")
 var old: Dictionary = state.focused_visits["F122.shift.spell"][0].items[0]
 old.review_notes = {"base_word":"Supplied"}
 click(panel, "View focused visits")
 click(panel, "Review turn 1 privately")
 check(not panel.body.has_node("Review_first_stress") and panel.body.has_node("Review_base_word"),
  "An older base observation stays separate from spelling")
 (panel.body.get_node("Review_base_spelling") as OptionButton).select(1)
 click(panel, "Save review notes")
 _focus_sample(panel, "F122.shift", "A", "read")
 _focus_sample(panel, "F122.shift", "B", "read")
 click(panel, "View focused visits")
 click(panel, "Review turn 1 privately")
 check("1 · solidity · main beat 2" not in _visible_labels(panel), "The private comparison starts covered")
 (panel.body.get_node("Review_first_stress") as OptionButton).select(2)
 (panel.body.get_node("Review_second_stress") as OptionButton).select(3)
 click(panel, "Save review notes")
 click(panel, "Show word and comparison")
 check("1 · solidity · main beat 2" in _visible_labels(panel) and "2 · solid · main beat 1" in _visible_labels(panel),
  "The focused comparison follows the derivative-first order")
 await _press_pad(JOY_BUTTON_B)
 check(find_button(panel, "Try a subject passage · Form A") != null, "The earlier visit keeps Form A")
 # Match the journal's JSON representation, including its numeric types.
 var baseline: Dictionary = JSON.parse_string(JSON.stringify(state.focused_visits))
 var exposures := state.exposures.duplicate()
 var link := find_button(panel, "Try a subject passage · Form B")
 check(link != null, "A Form B link belongs to this visit")
 if link == null:
  return
 link.grab_focus()
 await _press_pad(JOY_BUTTON_A)
 check(state.secondary_draft == {"id":"F122.fieldShift","form":"B","step":"dictation"}
  and state.exposures == exposures and "originality" not in " ".join(_visible_labels(panel)),
  "A new linked passage opens at covered dictation without revealing words")
 await _press_pad(JOY_BUTTON_B)
 await process_frame
 var resume := find_button(panel, "Resume subject passage · Form B")
 check(panel.mode == "course_focus_visits" and resume != null and root.gui_get_focus_owner() == resume
  and find_button(panel, "Try a subject passage · Form A") == null, "Pause returns to the same link and guards other forms")
 click(panel, "Resume subject passage")
 click(panel, "Show reading words")
 check(_visible_labels(panel) == ["practicality","practical"], "The new pair belongs to the transfer card")
 click(panel, "Show passage")
 click(panel, "Return to helper")
 click(panel, "Open private observations")
 (panel.body.get_node("SubjectVocabulary_first_stress") as OptionButton).select(1)
 await _press_pad(JOY_BUTTON_B)
 var reopened := Journal.new()
 reopened.load_from(path)
 panel.journal = reopened
 state = reopened.course
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Saved course check results")
 click(panel, state.catalog.title("F122.shift"))
 click(panel, "Resume subject passage · Form B")
 check(panel.mode == "course_secondary_cover", "A linked private draft reopens behind the cover after reload")
 click(panel, "Open private observations")
 click(panel, "Save observations")
 check(panel.mode == "course_results" and state.secondary_goals.is_empty(), "Saving returns to results without assigning practice")
 check(state.focused_visits == baseline, "All original focused responses survive the linked visit unchanged")
 click(panel, "Review subject observations · Form B")
 check(panel.mode == "course_secondary_cover", "A completed form opens for review without repeating dictation")
 click(panel, "Open private observations")
 click(panel, "Save observations")
 _verify_transfers(path)

func _verify_transfers(path: String) -> void:
 var saved := Journal.new()
 saved.load_from(path)
 var state := saved.course
 check(not saved.load_failed and state.secondary_draft.is_empty() and state.secondary_records.size() == 1
  and state.secondary_result("F122.fieldShift","B").get("notes") == {"first_stress":"Independent"},
  "One completed subject record keeps its independent observation")
 check(state.goals == ["F050.read"] and state.secondary_goals.is_empty()
  and state.observations.get("F120.carry.read",{}).get("marks") == ["I"], "Practice and initial marks remain independent")
 var expected := {"F120.carry.read":{"other_part":"Independent","part_meaning":"Check again"},
  "F122.shift.spell":{"base_word":"Supplied","base_spelling":"Recovered"},
  "F122.shift.read":{"first_stress":"Local variant","second_stress":"Check again"}}
 for route: String in expected:
  var visits: Array = state.focused_visits.get(route, [])
  check(not visits.is_empty() and visits.back().items[0].get("review_notes") == expected[route],
   "The focused notes persist separately on " + route)

func _verify_restart(path: String) -> void:
 # A separate process reads both snapshots without presenting any more prompts.
 var paused := Journal.new()
 paused.load_from(path + ".paused")
 var draft := paused.course.secondary_draft
 check(not paused.load_failed and draft.get("id") == FIRST_VISITS[0] and draft.get("form") == "A"
  and draft.get("step") == "observations" and draft.get("notes") == _expected(FIRST_VISITS[0], "A"), "Paused observations survive a restart")
 check(paused.course.secondary_records.is_empty(), "The paused draft was never counted as a result")
 var saved := Journal.new()
 saved.load_from(path)
 var course := saved.course
 check(not saved.load_failed and course.secondary_draft.is_empty() and course.secondary_records.size() == FIRST_VISITS.size() * 2,
  "The completed journal has both forms of every test card and no open subject draft")
 for id: String in FIRST_VISITS:
  for form: String in ["A", "B"]:
   var item: Dictionary = course.catalog.secondary_cards[id].forms[form]
   check(course.secondary_result(id, form).get("notes") == _expected(id, form)
    and course.exposures.has_all([item.word, item.term] + item.read), "Restored notes and exposure for " + id + " " + form)
 check(course.goals == ["F050.read"] and course.next_prompt().get("lesson") == "F050"
  and course.observations.is_empty() and course.secondary_goals.is_empty(), "No new score or practice goal after restart")
 _verify_transfers(path + ".linked")
 print("SUBJECT_RESTART ", JSON.stringify({"checks":checks,"failures":failures}))
 quit(0 if failures.is_empty() else 1)

func run() -> void:
 var path := OS.get_environment("ECHO_VALLEY_TEST_SAVE")
 if path.is_empty() or "--test-session" not in OS.get_cmdline_user_args():
  quit(2)
  return
 if "--verify-subject-reload" in OS.get_cmdline_user_args():
  if not FileAccess.file_exists(path) or not FileAccess.file_exists(path + ".paused") or not FileAccess.file_exists(path + ".linked"):
   quit(2)
   return
  _verify_restart(path)
  return
 for suffix in ["", ".tmp", ".other", ".other.tmp", ".paused", ".linked", ".linked.tmp"]:
  if FileAccess.file_exists(path + suffix):
   quit(2)
   return
 var panel := SubjectPanel.new()
 root.add_child(panel)
 panel.journal = Journal.new()
 panel.journal.load_from(path)
 var state := panel.journal.course
 var cards: Dictionary = state.catalog.secondary_cards
 var authored: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(state.Catalog.ROOT + "checks.json")).focus.secondary
 check(cards.size() == 26 and cards == authored and cards.has_all(FIRST_VISITS), "All 26 cards and both forms are indexed intact")
 check(state.SECONDARY_DOMAINS.values().slice(0, 6) == DOMAINS and state.SECONDARY_MARKS == MARKS,
  "The six shared fields and labels match the fieldbook")
 if not failures.is_empty():
  print("SUBJECT_PREFLIGHT ", JSON.stringify(failures))
  quit(1)
  return
 if "--all-subject-links" in OS.get_cmdline_user_args():
  await _exercise_all_links(panel)
  quit(0 if failures.is_empty() else 1)
  return
 _check_forms(state, authored)
 _check_compatibility()
 _check_transfer_routes(state)
 state.restore({"version":1,"goals":["F050.read"]})
 check(state.secondary_records.is_empty() and state.start("A", ["F050"], ["spell"]), "Older course record without subject fields")
 for id: String in FIRST_VISITS:
  for form: String in ["A", "B"]:
   await _exercise(panel, path, id, form)
   await process_frame
 var first := Journal.new()
 first.load_from(path)
 check(first.course.secondary_records.size() == FIRST_VISITS.size() * 2, "Each card and form remains separate")
 var other := Journal.new()
 other.load_from(path + ".other")
 check(other.course.secondary_records.is_empty() and other.course.exposures.is_empty()
  and other.course.secondary_draft.is_empty() and other.course.goals.is_empty(), "A second profile starts empty")
 await _exercise_transfers(panel, path + ".linked")
 print("SUBJECT_VISITS ", JSON.stringify({"checks":checks,"failures":failures}))
 quit(0 if failures.is_empty() else 1)
