extends SceneTree
## Isolated course-panel checks. No 3D world, microphone or real profile is required.
const Journal = preload("res://scripts/activities/echo_valley_progress.gd")
const CoursePanel = preload("res://scripts/activities/echo_valley_panel.gd")
const FeatureBank = preload("res://scripts/activities/echo_valley_vowel_features.gd")
const Alternatives = preload("res://scripts/activities/echo_valley_alternatives.gd")
const Bank = preload("res://scripts/activities/echo_valley_vowels.gd")
const PRIVATE := "Pointed left [b] <first>"
const SESSION := "Unstored example only"
var alternating := false
var tag := "VOWEL"
var test_slug := "vowel"
var panel: CoursePanel
var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
 run.call_deferred()

func check(value: bool, message: String) -> void:
 checks += 1
 if not value:
  failures.append(message)
  print("FAIL ", message)

func _button(prefix: String) -> Button:
 for button: Button in panel.body.find_children("*","Button",true,false):
  if button.is_visible_in_tree() and button.text.begins_with(prefix):
   return button
 return null

func _click(prefix: String) -> void:
 var button := _button(prefix)
 check(button != null and not button.disabled, "Can choose " + prefix + " from " + panel.mode)
 if button != null and not button.disabled:
  button.pressed.emit()

func _labels() -> Array:
 return panel.body.find_children("*","Label",true,false).filter(
  func(label: Label) -> bool: return label.is_visible_in_tree()).map(func(label: Label) -> String: return label.text)

func _pad(index: JoyButton) -> void:
 for pressed: bool in [true,false]:
  var event := InputEventJoypadButton.new()
  event.button_index = index
  event.pressed = pressed
  Input.parse_input_event(event)
 Input.flush_buffered_events()
 await physics_frame
 await process_frame

func _read(path: String) -> Journal:
 var journal := Journal.new()
 journal.load_from(path)
 check(not journal.load_failed and journal.course.available(), "The isolated profile opens")
 return journal

func _press(name: String) -> void:
 var button := panel.body.find_child(name,true,false) as Button
 check(button != null and not button.disabled, "Available " + name)
 if button != null and not button.disabled:
  button.pressed.emit()

func _open() -> void:
 panel.open_station("lesson")
 _click("Word Study Course")
 _click("Alternating vowels and r checks" if alternating else "Long vowels and final e checks")
 check(_labels() == ["Hand the screen to the helper."], "Private at entry")
 _click("Open with helper")


func _catalog() -> void:
 var state := panel.journal.course
 var catalog := state.catalog
 var bank := state.vowels
 var checks_json: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(catalog.ROOT + "checks.json"))
 var course: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(catalog.ROOT + "course.json"))
 var source: Dictionary = checks_json.focus.vowels
 check(bank.cards == source.cards and bank.lessons == source.lessons and bank.cards.size() == 49 and bank.lessons.size() == 19,
  "Keep all 19 lessons and 49 cards unchanged")
 var bad := state.Catalog.new()
 source.cards["F043.long"].forms.B[0].part = ["b","a","ke"]
 source.cards["F044.short"].erase("after")
 source.cards["F045.meaning"].after = "F044.long"
 source.cards["F046.local"].fields.read.reverse()
 source.cards["F050.choice"].modes.read = "pair"
 source.cards["F054.compare"].forms.A[0].line = "Show an unrelated line."
 source.cards["F058.sign"].forms.A[0].erase("meaning")
 source.cards["F062.row"].forms.A[0].meaning = "Wrong sense"
 source.cards["F061.choice"].forms.A[0].cue += " great"
 source.lessons.F068.line = "breakfast"
 check(bad.load_pair(course,checks_json) and bad.vowel_cards.size() == 37 and bad.has_check("F050")
  and not bad.review_cards.has("F068") and bad.consonant_cards.size() == 76,
  "Reject unsafe or malformed cards locally while preserving earlier lessons")
 checks_json.focus.erase("vowels")
 check(bad.load_pair(course,checks_json) and bad.vowel_cards.is_empty() and bad.play_cards.size() == 32, "Missing optional bank")
 var mock := Bank.new(bank.lessons,bank.cards)
 check(mock.start_words("F045.meaning","A","spell",true,{}).is_empty()
  and mock.start_words("F044.short","A","read",true,{}).is_empty()
  and mock.start_words("F062.row","A","read",true,{}).is_empty()
  and mock.start_words("F050.choice","A","read",false,{}).is_empty(), "Guard prerequisites and directions below the UI")
 var prior := mock.start_words("F044.long","A","read",true,{})
 prior.rows = [{"opened":true,"mark":"ok","parts":["Observed","Observed"],"replay":false},
  {"opened":true,"mark":"ok","parts":["Observed","Observed"],"replay":true}]
 check(mock.reading_source("F044.short").is_empty(),"Replayed reading gives no evidence")
 prior.rows[1].replay = false
 prior.rows[1].parts[0] = "With support"
 check(mock.reading_source("F044.short").is_empty(),"Uncertain field gives no evidence")
 prior.rows[1].parts[0] = "Observed"
 var short_i := mock.start_words("F044.short","A","read",true,{})
 check(short_i.get("source") == "F044.long · reading visit 1","Local evidence")
 prior.rows[0].mark = "help"
 check(mock.outcome(short_i,{}) == "Rehearsal only","Correcting a prerequisite reopens its decision")
 var rehearse := mock.begin_feature("F045.meaning","A","spell",false,{"rode":true},true)
 check(rehearse.get("source") == "F045.switch · helper confirmed earlier record"
  and mock.outcome(rehearse,{}) == "Rehearsal only","A source cannot cancel a previous encounter")
 var snapshot := mock.snapshot().duplicate(true)
 snapshot.visits[1].source = "F045.switch · helper confirmed earlier record"
 snapshot.visits[0].rows[0].detail = "Made up"
 mock.restore(snapshot,{})
 check(not mock.visits[0].rows[0].has("detail") and not mock.visits[1].has("source")
  and mock.outcome(mock.visits[1],{}) == "Rehearsal only","Reject mismatched proof and detail")

func _preview(key: String) -> void:
 _click(key.get_slice(".",0) + " ·")
 _press("Feature_" + key.replace(".","_"))

func _private(expected: String) -> void:
 var labels := _labels()
 var controls := panel.body.find_children("*","Control",true,false)
 check(labels == [expected] and panel.body.find_children("*","Button",true,false).size() == 1
  and panel.body.find_children("*","LineEdit",true,false).is_empty() and controls.all(func(control: Control) -> bool:
   return control.accessibility_name.is_empty() and control.tooltip_text.is_empty()),
  "Only the requested learner text and a return control")
 check(panel.section_title.text in ["Your turn","Read together","Pause here"]
  and _button("Back to helper" if panel.section_title.text != "Pause here" else "Resume with helper") != null
  and PRIVATE not in panel.footer.text and SESSION not in panel.footer.text, "Neutral prompt title and actions")

func _parts(values: Array) -> void:
 for i in values.size():
  var picker: OptionButton = panel.body.get_node("Part%d" % i)
  picker.select(Bank.PART_OPTIONS.find(values[i]))

func _return() -> void:
 _click("Back to helper")
 _private("Hand the screen to the helper.")
 _click("Resume with helper")

func _try_practice(guide: Dictionary, items: Array) -> void:
 _click("Model, repair and transfer")
 check(guide.model in _labels() and guide.repair in _labels() and guide.transfer in _labels() and guide.together in _labels(),
  "Complete teaching guidance after both turns")
 for item: Dictionary in items:
  if item.has("explain"):
   check(item.explain in _labels(), "Private reason after both words")
  if item.has("base"):
   check("Base · " + item.base in _labels(), "Private base after both words")
 _click("Show the transfer line")
 _private(guide.line)
 _return()
 _click("Return to visit")

func _inventory() -> void:
 panel.journal.path = ""
 var state := panel.journal.course
 var bank: FeatureBank = state.alternatives if alternating else state.vowels
 var relatives := 0
 var totals := {"read":0,"spell":0,"items":0,"unique":0,"label":0,"compare":0,"context":0,"word":0,"pair":0}
 var unique := {}
 check(state.start_ea("steak","spell",true),"Reserve a separate family")
 var reservation := state.ea_draft.duplicate(true)
 _open()
 for direction: String in ["read","spell"]:
  if direction == "spell":
   _click("Switch to spelling")
   _click("F076 ·" if alternating else "F058 ·")
   check(panel.body.find_child("Feature_F076_read" if alternating else "Feature_F058_sign",true,false) == null, "Reading-only context choice hidden")
   _click("All lessons")
  for form: String in ["B","A"]:
   _click("Use Form " + form)
   for key: String in bank.cards:
    var card: Dictionary = bank.cards[key]
    if not card.modes.has(direction):
     continue
    var pair: Array = card.forms[form]
    var kind: String = card.modes[direction]
    var before := state.exposures.duplicate()
    _preview(key)
    if card.has("after"):
     check(_button("Both unused") == null and "Private preview" not in "\n".join(_labels()),"Prior reading required " + key)
     _click("I verified both readings")
    check(before == state.exposures and card.watch in _labels(), "Private preview without exposure " + key)
    if direction == "spell" and card.modes.has("read"):
     check(_button("Both unused") == null and _button("Later day") == null, "Read pair stays familiar for spelling " + key)
    _click("Read in context" if kind == "context" else "Practice or prior exposure")
    if not failures.is_empty():
     return
    var visit: Dictionary = bank.visits.back()
    check(visit.key == key and visit.kind == kind and visit.direction == direction and visit.form == form, "Correct route " + key)
    totals[direction] += 1
    totals[kind] += 1
    for turn in 2:
     if turn > 0:
      _click("Continue turn 2")
     var item: Dictionary = pair[turn]
     var stimulus: String = item.get("line",item.word)
     var private_text := "\n".join(_labels())
     if item.has("explain"):
      check(item.explain not in private_text,"Withhold the reason until both words")
     var detail := bank.detail_options(visit)
     var picker_detail: OptionButton = panel.body.get_node_or_null("Detail")
     check((picker_detail == null) == detail.is_empty() and (kind != "label" or _button("Unfamiliar spoken") == null),
      "Separate optional details, no unfamiliar mark for pretend signs")
     if picker_detail != null:
      check(picker_detail.accessibility_name == detail[0],"Named reading detail")
      picker_detail.select(1 + turn)
     var focus: String = item.part[1]
     check(visit.turn == turn and visit.pair[turn] == item.word and "Helper focus · " + focus in private_text
      and (not item.has("meaning") or item.meaning in private_text), "Private prompt " + key)
     check(panel.body.find_children("Part*","OptionButton",true,false).size() == card.fields[direction].size(), "Correct observation count " + key)
     var observed := []
     for i in card.fields[direction].size():
      var picker: OptionButton = panel.body.get_node("Part%d" % i)
      check(picker.accessibility_name == card.fields[direction][i] and picker.selected == 0, "Private field order " + key)
      observed.append("Observed")
     _parts(observed)
     if direction == "read":
      _click("Show learner card")
      _private(stimulus)
      check(state.exposures.has_all(state.catalog.tokens(stimulus)), "All visible words recorded " + key)
      _return()
     else:
      check(item.cue in private_text and _button("Show learner card") == null and (not card.modes.has("read") or visit.rows[turn].replay), "Private dictation " + key)
      _click("Cover screen")
      _private("Hand the screen to the helper.")
      _click("Resume with helper")
     _click("Observed independently")
     if not detail.is_empty():
      check(visit.rows[turn].detail == detail[1 + turn],"Record detail independently")
     check(visit.rows[turn].get("parts",[]) == observed and visit.rows[turn].mark == "ok","Preserve parts across cover " + key)
     check(("Meaning in context" if kind == "context" else "Rehearsal only") in _labels(), "No placement " + key)
     if turn == 0:
      check(_button("Model, repair") == null and _button("Continue turn 2") != null, "No early repair " + key)
     if direction == "spell" and item.has("related"):
      var replay := state.exposures.has(item.related.word)
      _click("Dictate a related word")
      check(item.related.cue in "\n".join(_labels()) and _button("Show learner card") == null
       and visit.relative.replay == replay and state.exposures.has(item.related.word), "Private optional cue " + key)
      (panel.body.get_node("Related_base") as OptionButton).select(1)
      (panel.body.get_node("Related_ending") as OptionButton).select(2)
      _click("Save and return to visit")
      check(visit.relative.base == "Base retained" and visit.relative.ending == "Changed" and visit.turn == 0
       and visit.rows[1].is_empty() and _button("Continue turn 2") != null, "Optional word stays outside main turns")
      relatives += 1
     else:
      check(_button("Dictate a related word") == null, "Related dictation appears only after first family spelling")
     unique[item.word] = true
     totals.items += 1
    _try_practice(bank.lessons[key.get_slice(".",0)],pair)
    check(visit.shown == bank.practice_texts(visit), "Every display retained for " + key)
    _click("Pause or finish")
    if not failures.is_empty():
     return
    await process_frame
 check(state.ea_exposures.is_empty() and state.ea_draft == reservation,"All checks, dictations and practice preserve the reservation")
 totals.unique = unique.size()
 if alternating:
  check(totals.read == 60 and totals.spell == 56 and totals.items == 232 and totals.unique == 131 and totals.context == 6
   and totals.pair == 12 and relatives == 6,"All alternating vowel forms, modes and optional spellings")
 else:
  check(totals.read == 88 and totals.spell == 78 and totals.items == 332 and totals.unique == 192 and totals.context == 2,
   "Both forms, all routes and all unique spellings")
 check(bank.visits.size() == (116 if alternating else 166) and state.observations.is_empty() and state.goals.is_empty() and state.focused_visits.is_empty()
  and panel.journal.placement == -1 and bank.choices.is_empty(), "All observations remain separate")
 var snapshot: Dictionary = JSON.parse_string(JSON.stringify(state.snapshot()))
 state.restore(snapshot)
 check(JSON.parse_string(JSON.stringify(state.snapshot())) == snapshot, "Round trip all visits")
 print(tag + "_INVENTORY ",JSON.stringify({"related":relatives,"checks":checks,"coverage":totals,"failures":failures}))

func _exercise(path: String) -> void:
 var state := panel.journal.course
 var bank := state.vowels
 state.restore({"version":1,"goals":["F050.read"],"consonants":{"choices":["F021.onk"]}})
 check(bank.visits.is_empty() and state.start("A",["F050"],["spell"]) and state.start_ea("great","read",true),
  "Old profile, separate course draft and reserved family")
 var draft := state.draft.duplicate(true)
 var rewards := panel.journal.fireflies
 _open()
 _click("Switch to spelling")
 _preview("F045.meaning")
 check(_button("Both unused") == null and "rode" not in "\n".join(_labels()),"Hold dictation until reading")
 _click("Check the reading first")
 _click("Both unused")
 var reading: Dictionary = bank.visits.back()
 check(state.exposures.is_empty(), "A private reading script leaves both words unused")
 _button("Show learner card").grab_focus()
 await _pad(JOY_BUTTON_A)
 _private("not")
 await _pad(JOY_BUTTON_B)
 _private("Hand the screen to the helper.")
 _click("Resume with helper")
 (panel.body.get_node("FirstResponse") as LineEdit).text = PRIVATE
 (panel.body.get_node("FirstMode") as OptionButton).select(2)
 _parts(["Observed","Observed"])
 var detail: OptionButton = panel.body.get_node("Detail")
 detail.select(1)
 detail.grab_focus()
 await _pad(JOY_BUTTON_DPAD_RIGHT)
 _click("Save private text")
 _click("Observed independently")
 check(reading.rows[0].detail == "Pointed to the clue" and "Partial visit" in _labels()
  and reading.rows[1].is_empty() and not state.exposures.has("note"),"Save only the first reading and its reason")
 _click("Pause or finish")
 var absolute := ProjectSettings.globalize_path(path)
 check(DirAccess.copy_absolute(absolute,absolute + ".paused") == OK,"Retain the interruption for restart")
 _click("Resume visit 1 ·")
 _click("Continue turn 2")
 _click("Show learner card")
 _private("note")
 _return()
 _parts(["Observed","Observed"])
 (panel.body.get_node("Detail") as OptionButton).select(4)
 _click("With support")
 check("Compare separately" in _labels(),"Keep a reading comparison open")
 _click("Try spelling by meaning")
 check(_button("Both unused") == null and _button("Guided practice only") != null,"One supported reading blocks automatic evidence")
 _click("I verified both readings")
 check("Reading evidence · F045.switch · helper confirmed earlier record" in _labels(),"Describe the prior source")
 _click("Both unused")
 check("rode on a bike" in "\n".join(_labels()) and _button("Show learner card") == null
  and not panel.body.has_node("Detail") and not state.exposures.has("sole"),"Dictation stays private one cue at a time")
 _click("Cover screen")
 _private("Hand the screen to the helper.")
 _click("Resume with helper")
 _parts(["Observed","Changed"])
 _click("Target difficulty")
 _click("Continue turn 2")
 _parts(["Observed","Changed"])
 _click("Target difficulty")
 check("Individual words only" in _labels(),"Homophones remain word-specific")
 _click("Choose this practice")
 _click("Model, repair and transfer")
 var entry: LineEdit = panel.body.get_node("TransferResponse")
 entry.text = "Compared with support"
 _click("Save private practice text")
 entry.text = SESSION
 _click("Show the transfer line")
 _private("I hope the dog can hop.")
 _return()
 _click("Return to visit")
 check("Individual words only" in _labels() and SESSION not in FileAccess.get_file_as_string(path),"New transfer edits remain private")
 _click("Pause or finish")
 _click("Switch to reading")
 _preview("F044.short")
 _click("Check the reading first")
 _click("Both unused")
 for i in 2:
  if i == 1:
   _click("Continue turn 2")
  _parts(["Observed","Observed"])
  _click("Observed independently")
 _click("Compare the exceptions")
 check("Reading evidence · F044.long · reading visit 3" in _labels(),"Link the exact reading visit")
 _click("Both unused")
 _click("Show learner card")
 _private("Give the pup a toy.")
 _return()
 _parts(["Observed","Observed"])
 _click("Observed independently")
 _click("Pause or finish")
 _preview("F046.local")
 _click("Both unused")
 for i in 2:
  if i == 1:
   _click("Continue turn 2")
  _parts(["Observed","Observed"])
  (panel.body.get_node("Detail") as OptionButton).select(1 + i)
  _click("Observed independently")
 check("Individual words only" in _labels() and "Local pronunciation · Glide heard" in _labels()
  and "Local pronunciation · No separate glide" in _labels(),"Two local pronunciations are separate observations")
 _click("Pause or finish")
 _preview("F062.row")
 _click("Read in context")
 for turn in 2:
  if turn == 1:
   _click("Continue turn 2")
  _click("Show learner card")
  _private("Sit in the front row." if turn == 0 else "They had a noisy row about the score.")
  var card: Label = panel.body.get_node("FirstCard")
  card.add_theme_font_size_override("font_size",54)
  await process_frame
  await process_frame
  check(card.size.x <= panel.body.get_parent().size.x and card.get_line_count() >= 1 and card.text_direction == Control.TEXT_DIRECTION_LTR,
   "Unmarked sentence at 150 percent")
  _return()
  _parts(["Observed","Observed"])
  _click("Observed independently")
 check("Meaning in context" in _labels() and bank.visits.back().rows[1].replay,"Keep both senses of row separate")
 _click("Pause or finish")
 _click("F054 ·")
 _click("Review ea reservation")
 check(panel.mode.begins_with("course_ea_") and not state.ea_draft.shown and state.ea_exposures.is_empty(),
  "Review F077 without showing the reserved family")
 panel.course_view.show_home()
 _click("My Course Plan")
 check(_button("Chosen consonant practice") != null, "Original choice remains")
 _click("Chosen vowel practice")
 _click("Open chosen practice")
 check(state.goals == ["F050.read"] and state.draft == draft and panel.journal.fireflies == rewards
  and state.observations.is_empty(),"No placement, score or changes to an unrelated draft")
 panel.journal = _read(path + ".other")
 state = panel.journal.course
 bank = state.vowels
 _open()
 _click("Switch to spelling")
 _preview("F045.meaning")
 check(_button("Both unused") == null, "The other player needs their own reading evidence")
 _click("Guided practice only")
 _click("Skipped")
 check("Rehearsal only" in _labels(), "Explicit practice never earns independent status")
 _click("Pause or finish")
 _preview("F053.choice")
 _click("Both unused")
 _parts(["Changed","Observed"])
 _click("Target difficulty")
 state.record_exposure("meat")
 _click("Continue turn 2")
 _parts(["Changed","Observed"])
 _click("Target difficulty")
 check("Rehearsal only" in _labels() and bank.visits.back().rows[1].replay, "Intervening exposure of the second word")
 _click("Pause or finish")
 _preview("F043.long")
 _click("Both unused")
 _parts(["Observed","Changed","Observed"])
 _click("Target difficulty")
 _click("Continue turn 2")
 _parts(["Changed","Observed","Observed"])
 _click("Target difficulty")
 check("Leave open" in _labels(), "Different changes remain open")
 _click("Correct turn 2")
 _parts(["Observed","Changed","Observed"])
 _click("Target difficulty")
 check("Try focused practice · Final e" in _labels() and bank.visits.size() == 3,"Same final e change twice with other parts observed")
 _click("Pause or finish")
 _click("Switch to reading")
 _preview("F043.long")
 check(_button("Both unused") == null,"Spelling exposure protects the reading pair")
 _click("Review Form B")
 check(_button("Later day") == null,"No same-day B after A")
 panel.course_view.show_home()
 check(state.start("A",["F057"],["read"]),"Original course reading remains available")
 panel.course_view._show_prompt(true)
 check("Cereal has no written i" in "\n".join(_labels()),"Original check flags listening only")
 for i in 2:
  state.present()
  state.mark("H")
 panel.course_view._finish_visit()
 check("Observation only" in "\n".join(_labels()) and _button("Choose practice for My Course Plan") == null,
  "No written i suggestion from cereal")
 # Check follow-up navigation with no active original course draft.
 panel.journal.path = ""
 _open()
 _preview("F049.suffix")
 _click("Practice or prior exposure")
 _click("Observed independently")
 _click("Continue turn 2")
 _click("With support")
 check(_button("Keep e before able · g") != null and _button("Drop e before ing") != null,"All three F105 comparisons offered")
 _click("Keep e before able · c")
 check(panel.mode == "course_form" and panel.course_view.focused_form_id == "F105.softC" and state.draft.is_empty(),
  "Offer the related check without starting it")
 _verify(path)
 print("VOWEL_VISITS ",JSON.stringify({"checks":checks,"failures":failures}))

func _verify(path: String) -> void:
 var paused := _read(path + ".paused")
 var bank := paused.course.vowels
 check(bank.visits.size() == 1 and bank.visits[0].rows[0].note == PRIVATE and bank.visits[0].rows[1].is_empty()
  and not paused.course.exposures.has("note") and bank.reading_source("F045.meaning").is_empty(),"Unasked word stays covered on restart")
 var saved := _read(path)
 var state := saved.course
 bank = state.vowels
 check(bank.visits.size() == 6 and bank.choices == ["F045.meaning"] and state.consonants.choices == ["F021.onk"]
  and state.goals == ["F050.read"] and state.next_prompt().lesson == "F050" and saved.placement == -1,"Old and new records coexist")
 if bank.visits.size() != 6:
  return
 check(bank.visits[0].rows[0].mode == "Point or gaze" and bank.visits[0].rows[0].detail == "Pointed to the clue"
  and bank.visits[0].rows[1].detail == "Explained with help" and bank.visits[0].rows[1].mark == "help","Detail and support survive")
 var words: Dictionary = bank.visits[1]
 check(words.source == "F045.switch · helper confirmed earlier record" and words.transfer == "Compared with support"
  and words.shown == ["I hope the dog can hop."] and SESSION not in FileAccess.get_file_as_string(path)
  and bank.outcome(words,state.exposures) == "Individual words only","Explicit external record and independent transfer text")
 check(bank.visits[3].source == "F044.long · reading visit 3" and bank.visits[3].rows[1].is_empty()
  and not state.exposures.has("live") and state.exposures.has_all(["give","pup","toy"]),"Local source and displayed sentence survive")
 check(bank.visits[5].pair == ["row","row"] and bank.visits[5].turn == 1 and state.ea_draft.root == "great"
  and not state.ea_draft.shown and state.ea_exposures.is_empty(),"Context and reservation survive restart")
 var other := _read(path + ".other")
 state = other.course
 bank = state.vowels
 check(bank.visits.size() == 3 and bank.choices.is_empty() and PRIVATE not in FileAccess.get_file_as_string(path + ".other")
  and bank.outcome(bank.visits[1],state.exposures) == "Rehearsal only"
  and bank.outcome(bank.visits[2],state.exposures) == "Try focused practice · Final e","Private histories remain independent")

func _alternative_catalog() -> void:
 var state := panel.journal.course
 var catalog := state.catalog
 var bank := state.alternatives
 var checks_json: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(catalog.ROOT + "checks.json"))
 var course: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(catalog.ROOT + "course.json"))
 var source: Dictionary = checks_json.focus.alternatives
 check(bank.cards == source.cards and bank.lessons == source.lessons and bank.cards.size() == 35 and bank.lessons.size() == 9,
  "All 35 alternating vowel cards and nine lessons match the shipped bank")
 check(catalog.oi_labels.B == [{"word":"loint","anchor":"point"}] and catalog.oi_labels.A.size() == 2,
  "Suppress the old dictionary word in optional labels")
 var bad := state.Catalog.new()
 source.cards["F069.inside"].forms.A[0].part = ["bo","i","l"]
 source.cards["F070.retained"].forms.B[0].base = "annoyed"
 source.cards["F070.place"].forms.A[1].explain = "Before the last consonant."
 source.cards["F072.bow"].forms.A[0].meaning = source.cards["F072.bow"].forms.A[1].meaning
 source.cards["F076.read"].modes.spell = "pair"
 source.cards["F078.simple"].fields.spell.erase("Written r")
 source.cards["F081.perfect"].forms.B[0].line = "perfect"
 source.cards["F084.ear"].forms.B[0].related.word = "swears"
 source.cards["F084.air"].forms.B[0].related.cue = "unrelated"
 source.cards["F084.are"].forms.A[1].related = {"word":"shares","cue":"she shares"}
 source.cards["F076.short"].watch += " steak"
 check(bad.load_pair(course,checks_json) and bad.alternative_cards.size() == 24 and bad.vowel_cards.size() == 49,
  "Reject malformed directions, spans, fields, guarded words, family prompts and context clues locally")
 checks_json.focus.erase("alternatives")
 check(bad.load_pair(course,checks_json) and bad.alternative_cards.is_empty() and bad.vowel_cards.size() == 49,
  "An absent extension keeps the original bank")
 var mock := Alternatives.new(bank.lessons,bank.cards)
 check(mock.start_words("F076.read","A","spell",false,{}).is_empty()
  and mock.start_words("F081.perfect","A","read",true,{}).is_empty()
  and mock.start_words("F082.irUr","A","read",false,{}).is_empty(),"Reject invalid directions and independent context visits")
 for family: Array in Alternatives.FAMILIES:
  for word: String in family:
   check(catalog.probe_words.has(word) and mock.word_family(word) == family, "Index both family members " + word)
 check(mock.start_words("F070.final","A","read",true,{"boys":true}).is_empty()
  and mock.start_words("F070.retained","B","spell",true,{"boy":true}).is_empty()
  and mock.start_words("F084.ear","B","read",true,{"wears":true}).is_empty(), "Base and inflection affect both directions")
 var fresh := mock.start_words("F070.retained","A","spell",true,{})
 check(mock.outcome(fresh,{"enjoy":true}) == "Rehearsal only","Check a related base before opening turn two")
 for mark: String in ["skip","access","unclear","ok","other","target","help","unfamiliar"]:
  var sample := mock.start_words("F084.air","A","spell",false,{})
  sample.rows[0] = {"opened":true,"mark":mark,"replay":false}
  check(mock.can_offer_relative(sample) == (mark not in ["skip","access","unclear"]), "Eligibility after " + mark)
  sample.rows[1] = {"opened":true,"replay":false}
  check(not mock.can_offer_relative(sample), "Never open a new relative after turn two")
 var snapshot := mock.snapshot().duplicate(true)
 snapshot.visits[1].relative = {"word":"wrong","base":"Base retained","ending":"Changed","replay":false}
 snapshot.visits[4].relative = {"word":"pairs","base":"invalid","ending":22}
 var exposures := {}
 mock.restore(snapshot,exposures)
 check(not mock.visits[1].has("relative") and not exposures.has("wrong") and exposures.has("pairs")
  and mock.visits[4].relative == {"word":"pairs","base":"Open","ending":"Open","replay":true},
  "Do not invent evidence from a malformed optional observation")

func _exercise_alternatives(path: String) -> void:
 var state := panel.journal.course
 var bank := state.alternatives
 state.restore({"version":1,"goals":["F050.read"],"vowels":{"choices":["F043.long"]}})
 check(bank.visits.is_empty() and state.start("A",["F050"],["spell"]) and state.start_ea("great","read",true),
  "Keep an original course draft and an ea family reserved")
 var draft := state.draft.duplicate(true)
 var rewards := panel.journal.fireflies
 _open()
 _click("Switch to spelling")
 _click("Use Form B")
 _preview("F084.ear")
 _click("Later day, both unused")
 var visit: Dictionary = bank.visits.back()
 check(state.exposures.has("wear") and not state.exposures.has("wears") and not state.exposures.has("swear")
  and _button("Dictate a related word") == null,"Open only the first dictation")
 (panel.body.get_node("FirstResponse") as LineEdit).text = PRIVATE
 _parts(["Observed","Observed"])
 _click("Save private text")
 _click("Observed independently")
 check(_button("Continue turn 2") != null and not state.exposures.has("wears"),"Can omit the related spelling")
 panel.journal.load_failed = true
 _click("Dictate a related word")
 check(not visit.has("relative") and not state.exposures.has("wears") and "she wears" not in "\n".join(_labels()),
  "Save before showing a related cue")
 panel.journal.load_failed = false
 _button("Dictate a related word").grab_focus()
 await _pad(JOY_BUTTON_A)
 check(visit.relative.word == "wears" and not visit.relative.replay and state.exposures.has("wears")
  and "she wears a hat" in "\n".join(_labels()) and _button("Show learner card") == null,"First related cue stays private")
 _click("Cover screen")
 _private("Hand the screen to the helper.")
 _click("Resume with helper")
 check(visit.turn == 0 and not visit.relative.replay and not state.exposures.has("swear"),"Cover preserves the optional spelling")
 var base: OptionButton = panel.body.get_node("Related_base")
 base.grab_focus()
 await _pad(JOY_BUTTON_DPAD_RIGHT)
 (panel.body.get_node("Related_ending") as OptionButton).select(2)
 panel.journal.load_failed = true
 _click("Save and return")
 check(visit.relative.base == "Open" and panel.mode == "course_alternative_relative","Failed edits do not change the saved observation")
 panel.journal.load_failed = false
 await _pad(JOY_BUTTON_B)
 check(visit.relative.base == "Base retained" and visit.relative.ending == "Changed" and visit.turn == 0
  and visit.rows[1].is_empty() and _button("Continue turn 2") != null, "Save two distinct observations and leave the cursor alone")
 _click("Pause or finish")
 var absolute := ProjectSettings.globalize_path(path)
 check(DirAccess.copy_absolute(absolute,absolute + ".paused") == OK,"Keep a paused visit for the next process")
 panel.journal = _read(path)
 state = panel.journal.course
 bank = state.alternatives
 _open()
 _click("Resume visit 1 ·")
 _click("Review related spelling")
 check((panel.body.get_node("Related_base") as OptionButton).selected == 1
  and (panel.body.get_node("Related_ending") as OptionButton).selected == 2 and "Earlier encounter" not in "\n".join(_labels()),
  "Reload the saved related record without making its first display a replay")
 _click("Save and return")
 _click("Continue turn 2")
 check("swear to tell the truth" in "\n".join(_labels()) and not bank.visits[0].rows[1].replay,"Restart leads to the second family")
 _parts(["Observed","Observed"])
 _click("Observed independently")
 check("Individual words only" in _labels() and _button("Dictate a related word") == null,"Optional change gives no placement")
 _click("Choose this practice")
 _click("Pause or finish")
 state.record_exposure("stairs")
 _preview("F084.air")
 check(_button("Later day") == null and "Earlier encounter · stairs" in _labels(),"Earlier plural protects the base")
 _click("Practice or prior exposure")
 _click("Observed independently")
 _click("Dictate a related word")
 check("Earlier encounter · Rehearsal only" in _labels(),"Earlier stairs stays rehearsal")
 _click("Save and return")
 _click("Pause or finish")
 _click("Switch to reading")
 _click("Use Form A")
 _preview("F076.read")
 check(_button("Both unused") == null,"D31 has no independent spelling sample")
 _click("Read in context")
 for i in 2:
  if i == 1:
   _click("Resume visit 3 ·")
   _click("Continue turn 2")
  _click("Show learner card")
  _private("Every day I read the map." if i == 0 else "Yesterday I read the map.")
  var card: Label = panel.body.get_node("FirstCard")
  card.add_theme_font_size_override("font_size",54)
  await process_frame
  await process_frame
  check(card.size.x <= panel.body.get_parent().size.x and card.get_line_count() >= 1,"D31 line at 150 percent")
  _return()
  (panel.body.get_node("Detail") as OptionButton).select(i + 1)
  _parts(["Observed","Observed"] if i == 0 else ["Changed","Observed"])
  _click("Observed independently" if i == 0 else "Target difficulty")
  check("Meaning in context" in _labels(),"Tense and vowel stay separate")
  if i == 0:
   _click("Pause or finish")
 _click("Review ea reservation")
 check(panel.mode.begins_with("course_ea_") and state.ea_exposures.is_empty() and not state.ea_draft.shown,
  "F076 returns to an intact reservation")
 panel.course_view.show_home()
 _click("My Course Plan")
 check(_button("Chosen vowel practice") != null,"Earlier vowel choice still exists")
 _click("Chosen alternating vowel practice")
 _click("Open chosen practice")
 check(state.goals == ["F050.read"] and state.draft == draft and panel.journal.fireflies == rewards
  and state.observations.is_empty(),"Optional visits leave old scores and drafts alone")
 panel.journal = _read(path + ".other")
 state = panel.journal.course
 bank = state.alternatives
 _open()
 _click("Switch to spelling")
 _click("Use Form B")
 _preview("F084.ear")
 _click("Later day, both unused")
 _click("Skipped")
 check(_button("Dictate a related word") == null and not state.exposures.has("wears"),"Skip protects the relative for another visit")
 _click("Pause or finish")
 _click("Switch to reading")
 _click("Use Form A")
 _preview("F078.simple")
 _click("Both unused")
 (panel.body.get_node("Detail") as OptionButton).select(2)
 _parts(["Observed","Observed"])
 _click("Observed independently")
 _click("Pause or finish")
 _click("Switch to spelling")
 _preview("F078.simple")
 check(_button("Both unused") == null,"Hearing a local variant does not establish written r")
 _click("Practice or prior exposure")
 check(panel.body.get_node("Part1").accessibility_name == "Written r" and not panel.body.has_node("Detail"),"Written r in dictation")
 _parts(["Observed","Changed","Observed"])
 _click("Target difficulty")
 _click("Pause or finish")
 _click("Switch to reading")
 _preview("F070.retained")
 _click("Both unused")
 _click("Observed independently")
 state.record_exposure("enjoy")
 _click("Continue turn 2")
 _click("Observed independently")
 check("Rehearsal only" in _labels() and bank.visits.back().rows[1].replay,"Intervening base exposure downgrades enjoying")
 _verify_alternatives(path)
 panel.journal.path = ""
 _check_legacy()
 print("ALTERNATIVE_VISITS ",JSON.stringify({"checks":checks,"failures":failures}))

func _check_legacy() -> void:
 var state := panel.journal.course
 panel.course_view.show_home()
 _click("Long vowels & final e")
 check(panel.body.find_children("*","Button",false,false).size() == 19,"Long-vowel menu stays separate")
 panel.course_view.show_home()
 _click("Alternating vowels and r practice")
 check(panel.body.find_children("*","Button",false,false).size() == 9,"All nine new guided lessons")
 var guide: Dictionary = state.catalog.review_cards.F078
 _click(guide.title)
 check(guide.line in _labels() and guide.repair not in _labels(),"Reading line first")
 _click("Show helper notes")
 check(guide.repair in _labels(),"Private repair available")
 _open()
 _click("Use Form B")
 _click("F069 ·")
 _click("Optional made-up labels")
 check(_button("Show label · noil") == null, "Exclude the dictionary word")
 _click("Show label · loint")
 _private("loint")
 _return()
 check(state.exposures.has("loint"),"Optional print recorded")
 for sample: Array in [["F069","A","spell","loin"],["F081","B","read","perfect"]]:
  state.restore({"version":1})
  check(state.start(sample[1],[sample[0]],[sample[2]]),"Open original course sample")
  for i in 2:
   panel.course_view._show_prompt(true)
   if state.next_prompt().word == sample[3]:
    check("Observation only" in "\n".join(_labels()),"Legacy caution for " + sample[3])
   state.mark("H")
  panel.course_view._finish_visit()
  check("Observation only" in "\n".join(_labels()) and _button("Choose practice for My Course Plan") == null,
   "No broad goal for " + sample[3])
 check(panel.course_view._sample_note("F081","read","B",["I"]).is_empty(),"Perch alone remains independent")

func _verify_alternatives(path: String) -> void:
 var paused := _read(path + ".paused")
 var bank := paused.course.alternatives
 check(bank.visits.size() == 1 and bank.visits[0].turn == 0 and bank.visits[0].rows[1].is_empty()
  and not paused.course.exposures.has("swear") and paused.course.exposures.has_all(["wear","wears"])
  and bank.visits[0].relative == {"word":"wears","base":"Base retained","ending":"Changed","replay":false},
  "Pause keeps the family observation separate and turn two covered")
 var saved := _read(path)
 var state := saved.course
 bank = state.alternatives
 check(bank.visits.size() == 3 and bank.choices == ["F084.ear"] and state.vowels.choices == ["F043.long"]
  and state.goals == ["F050.read"] and state.next_prompt().lesson == "F050" and saved.placement == -1,"Old and new records coexist")
 if bank.visits.size() != 3:
  return
 check(not bank.visits[0].relative.replay and bank.visits[1].relative.replay and bank.visits[0].rows[0].note == PRIVATE
  and bank.outcome(bank.visits[0],state.exposures) == "Individual words only","Keep actual prior exposure flags and explicit notes")
 var context: Dictionary = bank.visits[2]
 check(context.pair == ["read","read"] and context.turn == 1 and context.rows[0].detail == "Present routine"
  and context.rows[1].detail == "Completed event" and context.rows[1].parts == ["Changed","Observed"]
  and not state.ea_draft.shown and state.ea_draft.root == "great","Two turns survive with a different meaning and an unshown reservation")
 var other := _read(path + ".other")
 bank = other.course.alternatives
 check(bank.visits.size() == 4 and bank.choices.is_empty() and PRIVATE not in FileAccess.get_file_as_string(path + ".other")
  and not bank.visits[0].has("relative") and bank.visits[1].rows[0].detail == "Another familiar vowel"
  and bank.visits[2].rows[0].parts == ["Observed","Changed","Observed"] and bank.visits[3].rows[1].replay,
  "The second player's pronunciation, written r and rehearsal records are independent")

func _compare(path: String) -> void:
 var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
 var state := panel.journal.course
 var bank: FeatureBank = state.alternatives if alternating else state.vowels
 if alternating:
  check(source.families.size() == 20 and source.relativeOptions == Alternatives.BASE_OPTIONS,"Compare related spelling policies")
  for word: String in source.families:
   check(bank.word_family(word) == source.families[word],"Same exposure family for " + word)
 _compare_routes(source,bank,232 if alternating else 332)

func _compare_routes(source: Dictionary, bank: FeatureBank, expected: int) -> void:
 var boards := 0
 var outcomes := 0
 for route: Dictionary in source.routes:
  var name := "%s %s %s" % [route.id,route.f,route.dir]
  var visit := bank.begin_feature(route.id,route.f,route.dir,route.edge != "context",{},true)
  check(not visit.is_empty() and visit.kind == route.edge and bank.parts(visit) == route.parts and bank.detail_options(visit) == route.detail, "Same route and fields " + name)
  if not failures.is_empty():
   return
  for i in 2:
   visit.turn = i
   check(bank.task(visit).board == route.boards[i], "Same learner print " + name)
   boards += 1
  var examples: Array = source.examples[route.parts.size()]
  for i in examples.size():
   visit.rows = examples[i]
   check(bank.outcome(visit,{}) == route.labels[i], "Same judgment %s · example %d" % [name,i])
   if not failures.is_empty():
    return
   outcomes += 1
 check(boards == expected and outcomes > 20000, "All forms compared")
 print(tag + "_REFERENCE ",JSON.stringify({"checks":checks,"boards":boards,"outcomes":outcomes,"failures":failures}))

func run() -> void:
 var path := OS.get_environment("ECHO_VALLEY_TEST_SAVE")
 var args := OS.get_cmdline_user_args()
 alternating = test_slug == "vowel" and "--alternatives" in args
 if alternating:
  tag = "ALTERNATIVE"
 if path.is_empty() or "--test-session" not in args:
  quit(2)
  return
 if ("--verify-%s-reload" % test_slug) in args:
  if not FileAccess.file_exists(path) or not FileAccess.file_exists(path + ".paused"):
   quit(2)
   return
  if alternating:
   _verify_alternatives(path)
  else:
   _verify(path)
  print(tag + "_RESTART ",JSON.stringify({"checks":checks,"failures":failures}))
  quit(0 if failures.is_empty() else 1)
  return
 for suffix in ["",".tmp",".paused",".other",".other.tmp"]:
  if FileAccess.file_exists(path + suffix):
   quit(2)
   return
 panel = CoursePanel.new()
 root.add_child(panel)
 panel.journal = _read(path)
 if alternating:
  _alternative_catalog()
 else:
  _catalog()
 if failures.is_empty():
  if ("--compare-" + test_slug + "s") in args:
   if not FileAccess.file_exists(path + ".reference"):
    quit(2)
    return
   _compare(path + ".reference")
  elif ("--all-" + test_slug + "s") in args:
   await _inventory()
  elif alternating:
   await _exercise_alternatives(path)
  else:
   await _exercise(path)
 quit(0 if failures.is_empty() else 1)
