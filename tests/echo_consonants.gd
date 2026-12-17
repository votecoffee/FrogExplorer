extends SceneTree
## Isolated course-panel checks. No 3D world, microphone or real profile is required.
const Journal = preload("res://scripts/activities/echo_valley_progress.gd")
const CoursePanel = preload("res://scripts/activities/echo_valley_panel.gd")
const Bank = preload("res://scripts/activities/echo_valley_consonants.gd")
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
 _click("Consonants and spelling choices")
 check(_labels() == ["Hand the screen to the helper."], "Private at entry")
 _click("Open with helper")


func _catalog() -> void:
 var state := panel.journal.course
 var catalog := state.catalog
 var bank := state.consonants
 var checks_json: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(catalog.ROOT + "checks.json"))
 var course: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(catalog.ROOT + "course.json"))
 var source: Dictionary = checks_json.focus.consonants
 check(bank.cards == source.cards and bank.lessons == source.lessons and bank.cards.size() == 76 and bank.lessons.size() == 20,
  "Keep all 20 lessons and 76 cards unchanged")
 var bad := state.Catalog.new()
 source.cards["F011.voice"].forms.B[0].line = "An unrelated sentence."
 source.cards["F021.onk"].forms.A[0].part = ["bo","nk",""]
 source.cards["F025.thr"].loci.append("Third in group")
 source.cards["F028.open"].forms.B[0].isolate = ["plant","plank"]
 source.cards["F029.c"].modes.read = "pair"
 source.cards["F040.wind"].modes.spell = "pair"
 source.cards["F040.ind"].forms.A.append(null)
 check(bad.load_pair(course,checks_json) and bad.consonant_cards.size() == 69 and bad.first_words.size() == 8
  and bad.has_check("F050"), "Reject incorrect focus, position count, pair, context, comparison and direction locally")
 checks_json.focus.erase("consonants")
 check(bad.load_pair(course,checks_json) and bad.consonant_cards.is_empty() and bad.play_cards.size() == 32, "Missing optional bank")
 var mock := Bank.new(bank.lessons,bank.cards)
 check(mock.start_words("F040.wind","B","spell",false,{}).is_empty()
  and mock.start_words("F040.wind","A","read",true,{}).is_empty()
  and mock.start_words("F025.thr","A","spell",true,{"throw":true}).is_empty(), "Reject invalid starts")
 var visit := mock.start_words("F021.onk","A","read",true,{})
 visit.rows = [{"opened":true,"mark":"target","parts":["Observed","Observed","Changed"],"replay":false},
  {"opened":true,"mark":"target","parts":["Observed","Changed","Observed"],"replay":false}]
 check(mock.outcome(visit,{}) == "Leave open", "Different parts changed")
 visit.rows[1].parts = visit.rows[0].parts.duplicate()
 check(mock.outcome(visit,{}) == "Try focused practice · Last k", "One repeated change")
 for other: String in ["Open","Unclear","With support","Changed"]:
  visit.rows[0].parts[0] = other
  visit.rows[1].parts[0] = other
  check(mock.outcome(visit,{}) == "Leave open", "No recommendation with a second " + other)
 visit.rows[0].parts = ["Observed","Observed","Changed"]
 visit.rows[1].parts = ["Observed","Observed","Changed"]
 visit.rows[1].mark = "help"
 check(mock.outcome(visit,{}) == "Leave open", "Support excludes independent evidence")
 var snapshot := mock.snapshot().duplicate(true)
 snapshot.visits[0].rows[1].parts = ["Observed","Observed",false]
 snapshot.visits[0].rows[1].mark = "target"
 snapshot.visits[0].shown = ["unrelated print"]
 mock.restore(snapshot,{})
 check(mock.outcome(mock.visits[0],{}) == "Leave open" and mock.visits[0].shown.is_empty(), "Malformed saved evidence stays open")
 snapshot.visits[0].kind = "word"
 mock.restore(snapshot,{})
 check(mock.visits.is_empty(), "Mismatched mode cannot change interpretation")
 snapshot.visits[0].revision = "a".repeat(64)
 mock.restore(snapshot,{})
 check(mock.visits.is_empty() and mock.unavailable.size() == 1, "Hold unsupported card revisions")
 var vowel := mock.start_words("F040.old","A","read",true,{})
 vowel.rows = [{"mark":"target","parts":["Observed","Changed"]},{"mark":"target","parts":["Observed","Changed"]}]
 check(mock.outcome(vowel,{}) == "Check the ending separately", "Vowel decisions exclude repeated ending difficulties")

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
 _click("Show the transfer line")
 _private(guide.line)
 _return()
 for i in 2:
  if not items[i].has("isolate"):
   continue
  for side in 2:
   _click("Try this %s alone · %d" % ["opening" if side == 0 else "ending",i + 1])
   _private(items[i].isolate[side])
   _return()
 _click("Return to visit")

func _inventory() -> void:
 panel.journal.path = ""
 var state := panel.journal.course
 var bank := state.consonants
 var totals := {"read":0,"spell":0,"items":0,"unique":0,"context":0,"word":0,"pair":0}
 var unique := {}
 _open()
 for direction: String in ["read","spell"]:
  if direction == "spell":
   _click("Switch to spelling")
   _click("F040 ·")
   check(panel.body.find_child("Feature_F040_wind",true,false) == null, "Reading-only context choice hidden")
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
    check(before == state.exposures and card.watch in _labels(), "Private preview without exposure " + key)
    if direction == "spell":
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
     var focus: String = " / ".join(item.edges) if item.has("edges") else item.part[1]
     check(visit.turn == turn and visit.pair[turn] == item.word and "Helper focus · " + focus in private_text
      and (not item.has("meaning") or item.meaning in private_text), "Private prompt " + key)
     check(panel.body.find_children("Part*","OptionButton",true,false).size() == card.loci.size(), "Correct observation count " + key)
     var observed := []
     for i in card.loci.size():
      var picker: OptionButton = panel.body.get_node("Part%d" % i)
      check(picker.accessibility_name == card.loci[i] and picker.selected == 0, "Private field order " + key)
      observed.append("Observed")
     _parts(observed)
     if direction == "read":
      _click("Show learner card")
      _private(stimulus)
      check(state.exposures.has_all(state.catalog.tokens(stimulus)), "All visible words recorded " + key)
      _return()
     else:
      check(item.cue in private_text and _button("Show learner card") == null and visit.rows[turn].replay, "Private dictation " + key)
      _click("Cover screen")
      _private("Hand the screen to the helper.")
      _click("Resume with helper")
     _click("Observed independently")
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
 totals.unique = unique.size()
 check(totals.read == 152 and totals.spell == 150 and totals.items == 604 and totals.unique == 301 and totals.context == 2,
  "Both forms, all routes and all unique spellings")
 check(bank.visits.size() == 302 and state.observations.is_empty() and state.goals.is_empty() and state.focused_visits.is_empty()
  and panel.journal.placement == -1 and bank.choices.is_empty(), "All observations remain separate")
 var snapshot: Dictionary = JSON.parse_string(JSON.stringify(state.snapshot()))
 state.restore(snapshot)
 check(JSON.parse_string(JSON.stringify(state.snapshot())) == snapshot, "Round trip all 302 visits")
 print("CONSONANT_INVENTORY ",JSON.stringify({"checks":checks,"coverage":totals,"failures":failures}))

func _exercise(path: String) -> void:
 var state := panel.journal.course
 var bank := state.consonants
 state.restore({"version":1,"goals":["F050.read"],"first_steps":{"histories":{"read":["m","s"]},"choices":["LQ"]}})
 check(bank.visits.is_empty() and state.start("A",["F050"],["spell"]), "Old profile accepts a separate course draft")
 var draft := state.draft.duplicate(true)
 var rewards := panel.journal.fireflies
 _open()
 _preview("F021.onk")
 _click("Both unused")
 var visit: Dictionary = bank.visits.back()
 check(state.exposures.is_empty(), "A private script leaves both words unused")
 _button("Show learner card").grab_focus()
 await _pad(JOY_BUTTON_A)
 _private("bonk")
 await _pad(JOY_BUTTON_B)
 _private("Hand the screen to the helper.")
 _click("Resume with helper")
 (panel.body.get_node("FirstResponse") as LineEdit).text = PRIVATE
 (panel.body.get_node("FirstMode") as OptionButton).select(1)
 _parts(["Observed","Observed","Observed"])
 panel.body.get_node("Part2").grab_focus()
 await _pad(JOY_BUTTON_DPAD_RIGHT)
 _click("Save private text")
 _click("Target difficulty")
 check(visit.rows[0].parts == ["Observed","Observed","Changed"] and "Partial visit" in _labels()
  and visit.rows[1].is_empty() and not state.exposures.has("honk"), "Keep only the first attempt and its changed k")
 _click("Pause or finish")
 var absolute := ProjectSettings.globalize_path(path)
 check(DirAccess.copy_absolute(absolute,absolute + ".paused") == OK, "Retain the interruption for restart")
 _click("Resume visit 1 ·")
 _click("Continue turn 2")
 _click("Show learner card")
 _private("honk")
 _return()
 _parts(["Observed","Changed","Observed"])
 (panel.body.get_node("FirstResponse") as LineEdit).text = SESSION
 _click("Target difficulty")
 check("Leave open" in _labels() and "First response · " + SESSION in _labels(), "Different changes remain open")
 _click("Correct turn 2")
 _parts(["Observed","Observed","Changed"])
 _click("Target difficulty")
 check("Try focused practice · Last k" in _labels() and bank.visits.size() == 1, "Correct one position without a new trial")
 _click("Choose this practice")
 _click("Model, repair and transfer")
 var transfer: LineEdit = panel.body.get_node("TransferResponse")
 transfer.grab_focus()
 for pressed: bool in [true,false]:
  var event := InputEventKey.new()
  event.keycode = KEY_L
  event.physical_keycode = KEY_L
  event.unicode = 108
  event.pressed = pressed
  Input.parse_input_event(event)
 Input.flush_buffered_events()
 await process_frame
 check(transfer.text == "l", "L types without replay")
 transfer.text = "Blended after modeling"
 panel.journal.load_failed = true
 _click("Save private practice text")
 check(not visit.has("transfer"),"Failed opt-in write rolls back")
 _click("Show the transfer line")
 check(panel.mode == "course_consonant_practice" and visit.shown.is_empty(),"Do not record or show a failed display")
 panel.journal.load_failed = false
 _click("Save private practice text")
 transfer.text = SESSION
 _click("Show the transfer line")
 _private("A pink pig can honk.")
 _return()
 _click("Return to visit")
 check("Try focused practice · Last k" in _labels() and "Practice response and support · " + SESSION in _labels()
  and SESSION not in FileAccess.get_file_as_string(path), "A later edit stays private and transfer cannot improve the initial mark")
 _click("Pause or finish")
 _click("Switch to spelling")
 _preview("F021.onk")
 check(_button("Both unused") == null and "Earlier encounter · bonk / honk" in _labels(), "Reading blocks fresh spelling")
 _click("Review Form B")
 check(_button("Later day") == null, "B cannot become fresh after using A today")
 _click("Review Form A")
 _click("Practice or prior exposure")
 check(state.exposures.has("bonk") and _button("Show learner card") == null,"No print in spelling")
 _click("Cover screen")
 _private("Hand the screen to the helper.")
 _click("Resume with helper")
 _click("Skipped")
 _click("Pause or finish")
 _click("Switch to reading")
 _preview("F028.open")
 _click("Both unused")
 for turn in 2:
  if turn == 1:
   _click("Continue turn 2")
  _click("Show learner card")
  _private("plant" if turn == 0 else "plump")
  _return()
  _parts(["Changed","Observed"] if turn == 0 else ["Observed","Changed"])
  _click("Target difficulty")
 check("Individual words only" in _labels(), "Two-edge checks stay word-specific")
 _click("Model, repair and transfer")
 _click("Try this opening alone · 2")
 _private("plum")
 _return()
 _click("Try this ending alone · 1")
 _private("hunt")
 _return()
 _click("Return to visit")
 check(state.exposures.has_all(["plum","hunt"]), "Single-edge practice enters the shared exposure history")
 _click("Pause or finish")
 _preview("F040.wind")
 check(_button("Both unused") == null, "Sentence comparison is contextual only")
 _click("Read in context")
 for turn in 2:
  if turn == 1:
   _click("Continue turn 2")
  _click("Show learner card")
  _private("The wind shook the tent." if turn == 0 else "Please wind the clock.")
  var card: Label = panel.body.get_node("FirstCard")
  card.add_theme_font_size_override("font_size",54)
  await process_frame
  await process_frame
  check(card.size.x <= panel.body.get_parent().size.x and card.get_line_count() >= 1 and card.text_direction == Control.TEXT_DIRECTION_LTR,
   "Unmarked sentence at 150 percent")
  _return()
  _parts(["Observed","Observed"])
  _click("Observed independently")
 check("Meaning in context" in _labels() and "Turn 1 · The wind shook the tent." in _labels()
  and "Turn 2 · Please wind the clock. · Prior exposure" in _labels(), "Same word keeps both sentence records")
 _click("Pause or finish")
 panel.course_view.show_home()
 _click("My Course Plan")
 check(_button("Chosen letter and word practice") != null, "Original choices remain")
 _click("Chosen consonant practice")
 _click("Open chosen practice")
 _click("Remove practice choice")
 check(bank.choices.is_empty() and state.first_steps.choices == ["LQ"], "Clear exactly one feature selection")
 _open()
 _click("Visit notes and corrections")
 _click(visit.day + " · F021.onk · A · Reading")
 _click("Choose this practice")
 check(state.goals == ["F050.read"] and state.draft == draft and panel.journal.fireflies == rewards
  and state.observations.is_empty(), "Voluntary choices cannot place or score the learner")
 var other := _read(path + ".other")
 panel.journal = other
 state = other.course
 bank = state.consonants
 check(bank.visits.is_empty() and bank.choices.is_empty() and state.exposures.is_empty(), "No data crosses players")
 _open()
 _click("Switch to spelling")
 _preview("F021.onk")
 _click("Both unused")
 check(state.exposures.has("bonk") and not state.exposures.has("honk"), "Dictation starts one word at a time")
 _parts(["Observed","Observed","Changed"])
 _click("Target difficulty")
 _click("Pause or finish")
 _click("F021 ·")
 _click("Mix four vowels")
 _click("Show practice words")
 _private("pink · sunk · bank · honk")
 _return()
 panel._back()
 _click("All lessons")
 _click("Resume visit 1 ·")
 check("Rehearsal only" in _labels(), "Intervening mixed practice disqualifies the pair")
 _click("Continue turn 2")
 _parts(["Observed","Observed","Changed"])
 _click("Target difficulty")
 check("Rehearsal only" in _labels() and bank.visits[0].rows[1].replay, "Intervening exposure stays attached to turn two")
 _click("Pause or finish")
 _click("F020 ·")
 _click("Mix four vowels")
 _click("Show practice words")
 _private("song · sang · sung · sing")
 _return()
 panel._back()
 _click("All lessons")
 _click("Switch to reading")
 _preview("F011.voice")
 _click("Both unused")
 var before := state.exposures.duplicate()
 panel.journal.load_failed = true
 _click("Show learner card")
 check(panel.mode == "course_consonant_helper" and state.exposures == before, "Failed sentence saves leave every word unused")
 panel.journal.load_failed = false
 _click("Show learner card")
 _private("Is it hot?")
 _return()
 _click("Observed independently")
 check(state.exposures.has_all(["is","it","hot"]) and not state.exposures.has("his"), "Count only the first displayed sentence")
 _verify(path)
 print("CONSONANT_VISITS ",JSON.stringify({"checks":checks,"failures":failures}))

func _verify(path: String) -> void:
 var paused := _read(path + ".paused")
 var bank := paused.course.consonants
 check(bank.visits.size() == 1 and bank.visits[0].rows[0].note == PRIVATE and bank.visits[0].rows[1].is_empty()
  and not paused.course.exposures.has("honk"), "Restart protects the unasked second word")
 var saved := _read(path)
 var state := saved.course
 bank = state.consonants
 check(bank.visits.size() == 4 and bank.choices == ["F021.onk"] and state.first_steps.histories.read == ["m","s"]
  and state.goals == ["F050.read"] and state.next_prompt().lesson == "F050" and saved.placement == -1, "Old and new records coexist")
 if bank.visits.size() != 4:
  return
 var visit: Dictionary = bank.visits[0]
 check(visit.rows[0].mode == "Speech" and visit.rows[0].note == PRIVATE and visit.transfer == "Blended after modeling"
  and visit.shown == ["A pink pig can honk."] and SESSION not in FileAccess.get_file_as_string(path)
  and bank.outcome(visit,state.exposures) == "Try focused practice · Last k", "Only explicit notes persist separately from practice")
 check(bank.visits[1].direction == "spell" and bank.visits[1].rows[0].mark == "skip" and bank.visits[1].rows[1].is_empty(),
  "Partial spelling stays separate from the first reading")
 check(bank.visits[2].shown == ["plum","hunt"]
  and bank.visits[2].rows[0].parts == ["Changed","Observed"], "Retain the exact comparisons opened")
 check(bank.visits[3].pair == ["wind","wind"] and bank.visits[3].turn == 1 and bank.outcome(bank.visits[3],state.exposures) == "Meaning in context",
  "Duplicate spelling keeps two turns")
 var other := _read(path + ".other")
 state = other.course
 bank = state.consonants
 check(bank.visits.size() == 2 and bank.choices.is_empty() and PRIVATE not in FileAccess.get_file_as_string(path + ".other")
  and bank.outcome(bank.visits[0],state.exposures) == "Rehearsal only" and state.exposures.has_all(["honk","sing","hot"])
  and not state.exposures.has("his"), "Second player retains only their own history and intervening exposures")
func _compare(path: String) -> void:
 var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
 var bank := panel.journal.course.consonants
 var boards := 0
 var outcomes := 0
 for route: Dictionary in source.routes:
  var name := "%s %s %s" % [route.id,route.f,route.dir]
  var visit := bank.start_words(route.id,route.f,route.dir,route.edge != "context",{})
  check(not visit.is_empty() and visit.kind == route.edge and bank.parts(visit) == route.parts, "Same route and fields " + name)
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
 check(boards == 604 and outcomes > 20000, "All forms compared")
 print("CONSONANT_REFERENCE ",JSON.stringify({"checks":checks,"boards":boards,"outcomes":outcomes,"failures":failures}))

func run() -> void:
 var path := OS.get_environment("ECHO_VALLEY_TEST_SAVE")
 var args := OS.get_cmdline_user_args()
 if path.is_empty() or "--test-session" not in args:
  quit(2)
  return
 if "--verify-consonant-reload" in args:
  if not FileAccess.file_exists(path) or not FileAccess.file_exists(path + ".paused"):
   quit(2)
   return
  _verify(path)
  print("CONSONANT_RESTART ",JSON.stringify({"checks":checks,"failures":failures}))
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
  if "--compare-consonants" in args:
   if not FileAccess.file_exists(path + ".reference"):
    quit(2)
    return
   _compare(path + ".reference")
  elif "--all-consonants" in args:
   await _inventory()
  else:
   await _exercise(path)
 quit(0 if failures.is_empty() else 1)
