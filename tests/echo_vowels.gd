extends SceneTree
## Isolated course-panel checks. No 3D world, microphone or real profile is required.
const Journal = preload("res://scripts/activities/echo_valley_progress.gd")
const CoursePanel = preload("res://scripts/activities/echo_valley_panel.gd")
const Bank = preload("res://scripts/activities/echo_valley_vowels.gd")
const PRIVATE := "Pointed left [b] <first>"
const SESSION := "Unstored example only"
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
 _click("Long vowels and final e checks")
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
 var bank := state.vowels
 var totals := {"read":0,"spell":0,"items":0,"unique":0,"label":0,"compare":0,"context":0,"word":0,"pair":0}
 var unique := {}
 check(state.start_ea("steak","spell",true),"Reserve a separate family")
 var reservation := state.ea_draft.duplicate(true)
 _open()
 for direction: String in ["read","spell"]:
  if direction == "spell":
   _click("Switch to spelling")
   _click("F058 ·")
   check(panel.body.find_child("Feature_F058_sign",true,false) == null, "Reading-only context choice hidden")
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
 check(totals.read == 88 and totals.spell == 78 and totals.items == 332 and totals.unique == 192 and totals.context == 2,
  "Both forms, all routes and all unique spellings")
 check(bank.visits.size() == 166 and state.observations.is_empty() and state.goals.is_empty() and state.focused_visits.is_empty()
  and panel.journal.placement == -1 and bank.choices.is_empty(), "All observations remain separate")
 var snapshot: Dictionary = JSON.parse_string(JSON.stringify(state.snapshot()))
 state.restore(snapshot)
 check(JSON.parse_string(JSON.stringify(state.snapshot())) == snapshot, "Round trip all 166 visits")
 print("VOWEL_INVENTORY ",JSON.stringify({"checks":checks,"coverage":totals,"failures":failures}))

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

func _compare(path: String) -> void:
 var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
 var bank := panel.journal.course.vowels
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
 check(boards == 332 and outcomes > 20000, "All forms compared")
 print("VOWEL_REFERENCE ",JSON.stringify({"checks":checks,"boards":boards,"outcomes":outcomes,"failures":failures}))

func run() -> void:
 var path := OS.get_environment("ECHO_VALLEY_TEST_SAVE")
 var args := OS.get_cmdline_user_args()
 if path.is_empty() or "--test-session" not in args:
  quit(2)
  return
 if "--verify-vowel-reload" in args:
  if not FileAccess.file_exists(path) or not FileAccess.file_exists(path + ".paused"):
   quit(2)
   return
  _verify(path)
  print("VOWEL_RESTART ",JSON.stringify({"checks":checks,"failures":failures}))
  quit(0 if failures.is_empty() else 1)
  return
 for suffix in ["",".tmp",".paused",".other",".other.tmp"]:
  if FileAccess.file_exists(path + suffix):
   quit(2)
   return
 panel = CoursePanel.new()
 root.add_child(panel)
 panel.journal = _read(path)
 _catalog()
 if failures.is_empty():
  if "--compare-vowels" in args:
   if not FileAccess.file_exists(path + ".reference"):
    quit(2)
    return
   _compare(path + ".reference")
  elif "--all-vowels" in args:
   await _inventory()
  else:
   await _exercise(path)
 quit(0 if failures.is_empty() else 1)
