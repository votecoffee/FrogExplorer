extends SceneTree
## Isolated course-panel checks. No 3D world, microphone or real profile is required.
const Journal = preload("res://scripts/activities/echo_valley_progress.gd")
const CoursePanel = preload("res://scripts/activities/echo_valley_panel.gd")
const Steps = preload("res://scripts/activities/echo_valley_first_steps.gd")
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
 _click("Letters and first words")
 check(_labels() == ["Hand the screen to the helper."], "Private at entry")
 _click("Open with helper")

func _catalog() -> void:
 var state := panel.journal.course
 var catalog := state.catalog
 var bank: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(catalog.ROOT + "checks.json"))
 var course: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(catalog.ROOT + "course.json"))
 var data: Dictionary = bank.focus.first_steps
 var steps := state.first_steps
 check(steps.letters.keys() == data.letters.keys() and steps.letters.size() == 26 and steps.words == data.words
  and steps.words.size() == 8, "All original cards in order")
 var bad := state.Catalog.new()
 data.letters.LC.foils = "ct"
 data.letters.LX.anchors[0] = "axe"
 data.words.F002.forms.A.spell[0].cue = "a missing cue"
 data.words.F003.forms.B.read = ["wig","lead"]
 data.words.F010.forms.A.read = ["yam"]
 check(bad.load_pair(course,bank) and bad.first_words.size() == 5 and bad.first_letters.size() == 24
  and bad.play_cards.size() == 32 and bad.has_check("F001") and bad.first_letters.LQ.order == 24,
  "Reject only malformed cards without shifting later choices")
 bank.focus.erase("first_steps")
 check(bad.load_pair(course,bank) and bad.first_words.is_empty() and bad.first_letters.is_empty()
  and bad.has_check("F050"), "An earlier bank still loads")
 check(steps.letter_task("LM","A","segment","lower").is_empty() and steps.letter_task("LX","A","segment","upper").is_empty()
  and steps.letter_task("LQ","B","sound","upper").board == "QU" and steps.letter_task("LQ","B","name","upper").board == "Q",
  "Only one oral x action, and sound qu differs from name q")
 check(steps.missing("F001",["man","sip"],["m","a","n","s","i","p"]) == ["t"]
  and steps.missing("F002",["ham","rag"],["h","a","m"]) == ["r","g"]
  and steps.missing("F008",["quit","quip"],["qu"]).is_empty()
  and steps.missing("F010",["yes","yak"],["y"]).is_empty(), "Requirements follow the actual feature")
 var mock := Steps.new(steps.letters,steps.words)
 check(mock.start_words("F001","A","read",true,{}).is_empty(), "No bypass through missing mappings")
 mock.histories.read = Steps.SEVEN.duplicate()
 check(mock.start_words("F001","A","read",true,{"sip":true}).is_empty(), "Either prior word blocks confirmation")
 var visit := mock.start_words("F001","A","read",true,{})
 mock.edit(visit,"e".repeat(180),"Paper")
 mock.copy_text(visit)
 check(visit.rows[0].note.length() == 160, "Bound response length")
 mock.edit(visit,"","Open")
 mock.copy_text(visit)
 check(visit.rows == [{},{}], "Clearing a response requires an explicit save")
 visit.rows[0] = {"opened":true,"mark":"ok","replay":false}
 check(mock.start_words("F001","B","read",true,{}).is_empty(), "A same-day attempt protects B")
 visit.day = "2001-01-01"
 check(not mock.start_words("F001","B","read",true,{}).is_empty(), "Later day B with confirmation")
 var saved := mock.snapshot().duplicate(true)
 saved.histories.spell = ["q","qu",false,"qu","z"]
 saved.visits[0].rows[0] = {"opened":true,"mark":"ok","mode":false,"note":[]}
 saved.visits[1].turn = 0.5
 mock.restore(saved,{})
 check(mock.visits.size() == 1 and mock.histories.spell == ["qu","z"] and mock.visits[0].rows[0].replay
  and not mock.visits[0].rows[0].has("note"), "Sanitize malformed observations without inventing freshness")
 saved.visits[0].pair.reverse()
 mock.restore(saved,{})
 check(mock.visits.is_empty(), "Reject stale prompt order")
 saved.visits[0].pair.reverse()
 var revision: String = saved.visits[0].revision
 saved.visits[0].revision = "0".repeat(64)
 mock.restore(saved,{})
 check(mock.visits.is_empty() and mock.unavailable.size() == 1 and mock.snapshot().visits[0] == saved.visits[0],
  "An unavailable revision is retained without recommending practice")
 saved.visits[0].revision = revision
 mock.restore(saved,{})
 check(mock.visits.size() == 1 and mock.unavailable.is_empty(), "The matching revision reopens the original record")
 for left: String in Steps.MARKS:
  for right: String in Steps.MARKS:
   visit.rows = [{"opened":true,"mark":left},{"opened":true,"mark":right}]
   var expected := "Leave open"
   if left == right and left in ["ok","target"]:
    expected = "Observed twice" if left == "ok" else "Try focused practice"
   check(mock.outcome(visit,{}) == expected, left + " + " + right)

func _private(expected: String) -> void:
 var text := "\n".join(_labels() + [panel.section_title.text,panel.footer.text,panel.back_button.text])
 for control: Control in panel.body.find_children("*","Control",true,false):
  text += "\n" + control.accessibility_name + "\n" + control.tooltip_text
  if control is Button:
   text += "\n" + control.text
 var steps := panel.journal.course.first_steps
 var visit: Dictionary = steps.visits.back()
 var task := steps.task(visit)
 check(_labels() == [expected] and panel.body.find_children("*","LineEdit",true,false).is_empty()
  and PRIVATE not in text and SESSION not in text and task.note not in text and task.ask not in text,
  "Only learner material on " + panel.mode + " " + visit.key)
 if visit.get("direction") == "spell":
  check(visit.pair[visit.turn] not in panel.journal.course.catalog.tokens(text), "Spelling key covered")

func _check_letter(key: String, action: String, casing: String, form: String) -> void:
 var steps := panel.journal.course.first_steps
 _click("One letter")
 _press("Letter_" + key)
 if action == "segment":
  _click("Separate final")
 else:
  _press("Task_" + action + "_" + casing)
 var visit: Dictionary = steps.visits.back()
 var task := steps.task(visit)
 check(visit.key == key and visit.form == form and visit.action == action and visit.casing == casing
  and task.ask in _labels() and task.note in _labels(), "Exact task " + key + " " + action)
 var card: Dictionary = steps.letters[key]
 var ch := key[1].to_lower()
 var anchor: String = card.anchors[int(form == "B")]
 var cap := casing == "upper"
 var letter := key[1] if cap else ch
 if action in ["listen","sound","segment"]:
  check(anchor in task.ask or anchor in task.note, "Anchor " + anchor)
 if action in ["form","segment"]:
  check(_button("Show learner card") == null and task.board.is_empty(), "No print for " + action)
  _click("Cover screen")
 else:
  _click("Show learner card")
  _private(task.board)
  if action in ["find","pair","listen"]:
   var lines: PackedStringArray = task.board.split("\n")
   var offered := lines[-1].split("   ")
   var slot := (steps.letters.keys().find(key) + int(form == "B") + int(cap) + int(action != "find")) % 3
   var target := letter + (("U" if cap else "u") if ch == "q" and action == "listen" else "")
   check(offered.size() == 3 and offered[slot] == target and (lines.size() == 2) == (action == "pair")
    and (action != "pair" or lines[0] == (ch if cap else key[1])), "Choice order and case " + key)
   offered.remove_at(slot)
   var foils: String = card.foils
   if action == "listen":
    foils = {"c":"to","k":"th","g":"bd","j":"ti","z":"mt","s":"mt","q":"gupu"}.get(ch,foils)
   check("".join(offered) == (foils.to_upper() if cap else foils), "Original alternatives " + key)
  else:
   check(task.board == (letter + (("U" if cap else "u") if key == "LQ" and action == "sound" else "")), "Single letter or qu")
  _click("Back to helper")
 _private("Hand the screen to the helper.")
 _click("Resume with helper")
 _click("Access or motor" if action == "form" else "Observed independently")
 check("Letter observation" in _labels() and visit.rows.size() == 1, "Single observation")
 _click("Pause or finish")

func _inventory() -> void:
 panel.journal.path = ""
 var state := panel.journal.course
 var steps := state.first_steps
 _open()
 for form: String in ["A","B"]:
  if form == "B":
   _click("Use Form B")
  for key: String in steps.letters:
   for casing: String in ["lower","upper"]:
    for action: String in Steps.ACTIONS:
     if action != "segment" or (key == "LX" and casing == "lower"):
      _check_letter(key,action,casing,form)
      if not failures.is_empty():
       return
    await process_frame
 check(steps.visits.size() == 626 and state.exposures.is_empty() and steps.histories == {"read":[],"spell":[]},
  "All letter actions leave word exposure and histories alone")
 for route: String in ["read","spell"]:
  _click(Steps.DIRECTIONS[route] + " history")
  _click("Include all")
  _click("Review " + Steps.DIRECTIONS[route].to_lower())
  for form: String in ["B","A"]:
   if panel.course_view.first_steps.form != form:
    _click("Use Form " + form)
   for key: String in steps.words:
    var pair := steps.pair(key,form,route)
    _click(key + " ·")
    check(not state.exposures.has(pair[0]) and not state.exposures.has(pair[1]), "Private preview is safe")
    _click("Practice or prior exposure")
    var visit: Dictionary = steps.visits.back()
    for turn in 2:
     if turn == 1:
      _click("Continue turn 2")
     check(visit.direction == route and visit.turn == turn and visit.pair == pair, "Ordered word pair " + key)
     if route == "read":
      check(not state.exposures.has(pair[turn]), "Private reading script is safe")
      _click("Show learner card")
      _private(pair[turn])
      _click("Back to helper")
     else:
      var item: Dictionary = steps.words[key].forms[form].spell[turn]
      var text := "\n".join(_labels())
      check(item.cue in text and _button("Show learner card") == null and ("first two letters only" in text) == (key == "F008")
       and ("first letter only" in text) == (key == "F010"), "Dictation cue and scope " + key)
      _click("Cover screen")
     _private("Hand the screen to the helper.")
     _click("Resume with helper")
     check(state.exposures.has(pair[turn]) and not visit.rows[turn].replay, "One exposure on opening " + pair[turn])
     _click("Target difficulty")
     check("Rehearsal only" in _labels(), "Practice cannot turn into fresh evidence")
    _click("Pause or finish")
    if not failures.is_empty():
     return
    await process_frame
 check(state.exposures.size() == 64 and steps.visits.size() == 658 and state.observations.is_empty()
  and state.goals.is_empty() and panel.journal.placement == -1, "64 unique prompts, no placement")
 var snapshot: Dictionary = JSON.parse_string(JSON.stringify(state.snapshot()))
 state.restore(snapshot)
 check(JSON.parse_string(JSON.stringify(state.snapshot())) == snapshot, "Round trip all visits")
 print("FIRST_INVENTORY ",JSON.stringify({"checks":checks,"failures":failures,"visits":steps.visits.size(),"words":state.exposures.size()}))

func _exercise(path: String) -> void:
 var state := panel.journal.course
 state.restore({"version":1,"goals":["F050.read"]})
 var steps := state.first_steps
 check(steps.visits.is_empty() and steps.histories == {"read":[],"spell":[]} and state.start("A",["F050"],["spell"]),
  "Load pre-extension course with an unrelated spelling draft")
 var draft := state.draft.duplicate(true)
 var rewards := panel.journal.fireflies
 _open()
 _click("Reading history")
 _click("Include first seven")
 _press("Mapping_t")
 check("t" not in steps.histories.read, "Remove uncertain mapping")
 _press("Mapping_t")
 check(steps.histories.read.size() == 7 and steps.histories.spell.is_empty(), "History belongs to one direction")
 _click("Review reading")
 _click("Switch to spelling")
 _click("F001 ·")
 check(_button("Both unused") == null and _button("Practice or prior exposure") != null, "Reading does not authorize spelling")
 panel._back()
 _click("Switch to reading")
 _click("F001 ·")
 check(state.exposures.is_empty(), "No exposure on preview")
 _click("Both unused")
 var visit: Dictionary = steps.visits[0]
 check(state.exposures.is_empty() and visit.fresh and visit.missing.is_empty(), "No reading exposure on private script")
 var entry: LineEdit = panel.body.get_node("FirstResponse")
 entry.grab_focus()
 for down: bool in [true,false]:
  var event := InputEventKey.new()
  event.keycode = KEY_L
  event.physical_keycode = KEY_L
  event.unicode = 108
  event.pressed = down
  Input.parse_input_event(event)
 Input.flush_buffered_events()
 await process_frame
 check(entry.text == "l", "L enters text with no replay")
 entry.text = PRIVATE
 var mode: OptionButton = panel.body.get_node("FirstMode")
 mode.grab_focus()
 await _pad(JOY_BUTTON_DPAD_RIGHT)
 check(mode.selected == 1, "Controller selects Speech")
 panel.journal.load_failed = true
 _click("Show learner card")
 check(not state.exposures.has("man") and not visit.rows[0].has("opened") and panel.mode == "course_first_helper",
  "A failed board save leaves the unused word available")
 _click("Save private text")
 check(not visit.rows[0].has("note") and panel.mode == "course_first_helper", "A failed save leaves text private")
 panel.journal.load_failed = false
 _click("Save private text")
 _button("Show learner card").grab_focus()
 await _pad(JOY_BUTTON_A)
 _private("man")
 var card: Label = panel.body.get_node("FirstCard")
 card.add_theme_font_size_override("font_size",81)
 await process_frame
 await process_frame
 check(card.get_line_count() == 1 and card.get_minimum_size().x <= panel.body.get_parent().size.x, "150 percent reading text fits")
 await _pad(JOY_BUTTON_B)
 _private("Hand the screen to the helper.")
 _click("Resume with helper")
 _click("Observed independently")
 check("Partial visit" in _labels() and "Turn 2 · Not presented" in _labels() and not state.exposures.has("sip"),
  "First word never opens the second")
 _click("Pause or finish")
 var copy := ProjectSettings.globalize_path(path)
 check(DirAccess.copy_absolute(copy,copy + ".paused") == OK, "Persist partial visit for independent restart")
 _click("Reading history")
 _click("Clear this list")
 _click("Review reading")
 _click("Resume visit 1 ·")
 check(visit.history.size() == 7 and "First response · " + PRIVATE in _labels(), "Entry history stays attached")
 _click("Continue turn 2")
 _click("Show learner card")
 _private("sip")
 _click("Back to helper")
 _click("Resume with helper")
 (panel.body.get_node("FirstMode") as OptionButton).select(3)
 (panel.body.get_node("FirstResponse") as LineEdit).text = SESSION
 _click("With support")
 check("Leave open" in _labels() and "First response · " + SESSION in _labels(), "Support stays distinct")
 _click("Correct turn 2")
 check(_button("Show learner card") == null, "A correction cannot replay the card")
 _click("Observed independently")
 check("Observed twice" in _labels() and steps.visits.size() == 1, "Correct in place and recompute")
 _click("Choose this practice")
 _click("Pause or finish")
 _click("F001 ·")
 _click("Review Form B")
 check(_button("Later day") == null, "B stays private on the same day")
 panel._back()
 _click("One letter")
 _press("Letter_LQ")
 _press("Task_listen_upper")
 _click("Show learner card")
 var choices: Label = panel.body.get_node("FirstCard")
 choices.add_theme_font_size_override("font_size",81)
 await process_frame
 await process_frame
 check(choices.get_minimum_size().x <= panel.body.get_parent().size.x and "QU" in choices.text,
  "Uppercase qu choices fit at 150 percent")
 _click("Back to helper")
 _click("Resume with helper")
 _click("Observed independently")
 _click("Pause or finish")
 check(state.draft == draft and panel.journal.fireflies == rewards and state.observations.is_empty() and state.goals == ["F050.read"],
  "Keep score, draft and goals unchanged")
 panel.course_view.show_home()
 _click("My Course Plan")
 _click("Chosen letter and word practice")
 _click("Open chosen practice")
 check(not state.exposures.has("sat"), "Choosing practice leaves examples unused")
 _click("F001 ·")
 check(steps.words.F001.line in _labels() and state.exposures.has("sat"), "Opening instruction records examples")
 var other := _read(path + ".other")
 panel.journal = other
 check(other.course.first_steps.visits.is_empty() and other.course.exposures.is_empty() and other.course.first_steps.choices.is_empty(),
  "Second player starts independently")
 _open()
 _click("Spelling history")
 _click("Include first seven")
 _click("Review spelling")
 _click("Use Form B")
 _click("F001 ·")
 _click("Later day, both unused")
 for word: String in ["sap","nip"]:
  if word == "nip":
   _click("Continue turn 2")
  check(other.course.exposures.has(word) and _button("Show learner card") == null, "Dictation begins privately " + word)
  _click("Cover screen")
  _private("Hand the screen to the helper.")
  _click("Resume with helper")
  _click("Target difficulty")
 check("Try focused practice" in _labels(), "Same feature on both usable words")
 _click("Pause or finish")
 _click("Use Form A")
 _click("Reading history")
 _click("Include first seven")
 _click("Review reading")
 _click("F001 ·")
 _click("Both unused")
 _click("Show learner card")
 _click("Back to helper")
 _click("Resume with helper")
 _click("Target difficulty")
 _click("Pause or finish")
 panel._record_course_print("sip")
 _click("Resume visit 2 ·")
 check("Rehearsal only" in _labels(), "Intervening print affects an untouched second word")
 _click("Continue turn 2")
 _click("Show learner card")
 _click("Back to helper")
 _click("Resume with helper")
 _click("Target difficulty")
 check("Rehearsal only" in _labels() and "Turn 2 · sip · Prior exposure" in _labels(),
  "Two difficulties after exposure cannot recommend focused practice")
 _verify(path)
 print("FIRST_VISITS ",JSON.stringify({"checks":checks,"failures":failures}))

func _verify(path: String) -> void:
 var paused := _read(path + ".paused")
 var state := paused.course
 var steps := state.first_steps
 check(steps.visits.size() == 1 and steps.visits[0].rows[1].is_empty() and state.exposures.has("man")
  and not state.exposures.has("sip") and steps.outcome(steps.visits[0],state.exposures) == "Partial visit", "Restart leaves sip unused")
 var saved := _read(path)
 state = saved.course
 steps = state.first_steps
 check(steps.visits.size() == 2 and steps.choices == ["F001"] and steps.histories == {"read":[],"spell":[]}
  and state.goals == ["F050.read"] and state.next_prompt().lesson == "F050" and saved.placement == -1, "Existing goal and draft remain")
 if steps.visits.size() != 2:
  return
 var reading: Dictionary = steps.visits[0]
 check(steps.outcome(reading,state.exposures) == "Observed twice" and reading.history.size() == 7 and reading.rows[0].note == PRIVATE
  and reading.rows[0].mode == "Speech" and reading.rows[1].mode == "Communication aid"
  and SESSION not in FileAccess.get_file_as_string(path) and steps.note(reading,1).is_empty(), "Only opted-in notes persist")
 check(steps.visits[1].key == "LQ" and steps.visits[1].action == "listen" and steps.visits[1].casing == "upper"
  and steps.visits[1].form == "B" and state.exposures.has("sat"), "Correct letter action and practice exposure")
 var other := _read(path + ".other")
 state = other.course
 steps = state.first_steps
 check(steps.visits.size() == 2 and steps.choices.is_empty() and steps.histories.spell == Steps.SEVEN
  and PRIVATE not in FileAccess.get_file_as_string(path + ".other"), "No notes or choices cross profiles")
 if steps.visits.size() == 2:
  check(steps.visits[0].direction == "spell" and steps.visits[0].pair == ["sap","nip"]
   and steps.outcome(steps.visits[0],state.exposures) == "Try focused practice"
   and steps.outcome(steps.visits[1],state.exposures) == "Rehearsal only" and steps.visits[1].rows[1].replay,
   "Rehearsal and independent spelling stay distinct after restart")

func run() -> void:
 var path := OS.get_environment("ECHO_VALLEY_TEST_SAVE")
 var args := OS.get_cmdline_user_args()
 if path.is_empty() or "--test-session" not in args:
  quit(2)
  return
 if "--verify-first-reload" in args:
  if not FileAccess.file_exists(path) or not FileAccess.file_exists(path + ".paused"):
   quit(2)
   return
  _verify(path)
  print("FIRST_RESTART ",JSON.stringify({"checks":checks,"failures":failures}))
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
  if "--all-first-steps" in args:
   await _inventory()
  else:
   await _exercise(path)
 quit(0 if failures.is_empty() else 1)
