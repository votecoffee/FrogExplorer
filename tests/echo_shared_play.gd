extends SceneTree
## Isolated course-panel checks. No 3D world, microphone or real profile is required.
const Journal = preload("res://scripts/activities/echo_valley_progress.gd")
const CoursePanel = preload("res://scripts/activities/echo_valley_panel.gd")
const Play = preload("res://scripts/activities/echo_valley_play.gd")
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

func _open() -> void:
 panel.open_station("lesson")
 _click("Word Study Course")
 _click("Story and sound play")

func _start(key: String, form: String) -> void:
 var state := panel.journal.course
 _click(state.play.cards[key].title)
 _click("Start Form " + form)
 check(state.play.draft.get("key") == key and state.play.draft.get("form") == form
  and state.play.draft.get("turn") == 0, "Start " + key + " " + form)

func _catalog() -> void:
 var catalog := panel.journal.course.catalog
 var bank: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(catalog.ROOT + "checks.json"))
 var course: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(catalog.ROOT + "course.json"))
 check(catalog.play_titles.size() == 12 and catalog.play_cards.size() == 32 and catalog.play_cards == bank.focus.play_cards,
  "Index all 32 unmodified cards from 12 oral and print lessons")
 var bad: Dictionary = bank.focus.play_cards
 bad["O02.start"].forms.B[1].lines = ["only one line"]
 bad["O05.choose"].forms.B[0].match = true
 bad["O07.match"].forms.A[1].pictures.reverse()
 bad["O10.cluster"].forms.A[0].tiles = ["c","a","t"]
 bad["O12.start"].forms.A[0].start = "dots"
 var isolated := panel.journal.course.Catalog.new()
 check(isolated.load_pair(course, bank) and isolated.play_cards.size() == 27
  and isolated.play_cards.has("O02.return") and isolated.has_check("F050"),
  "Malformed boards affect only their own invitation")
 bank.focus.erase("play_cards")
 check(isolated.load_pair(course, bank) and isolated.play_cards.is_empty() and isolated.secondary_cards.size() == 26,
  "An older course without play data still opens")
 var mock := Play.new(catalog.play_cards)
 check(mock.start("O01.order","A") and not mock.start("O02.return","B"), "A second start cannot overwrite a draft")
 mock.edit_text("first", "a".repeat(190))
 check(not JSON.stringify(mock.snapshot()).contains("aaaa"), "No free text is stored by default")
 mock.copy_private_text()
 check(mock.row().first.length() == 160, "Private text is bounded")
 mock.edit_text("first","")
 mock.copy_private_text()
 check(not mock.row().has("first"), "An explicit save can clear a private response")
 var broken := mock.snapshot().duplicate(true)
 broken.draft.rows[0] = {"first":true,"help":"wrong","mode":"Gesture or action","shown":["page","letters"]}
 mock.restore(broken)
 check(mock.row() == {"mode":"Gesture or action"}, "Malformed and unavailable fields stay out of restored rows")
 broken.draft.turn = 0.5
 mock.restore(broken)
 check(mock.draft.is_empty(), "A fractional turn cannot replace a real invitation")

func _private(item: Dictionary, card: Dictionary) -> void:
 var text := "\n".join(_labels() + [panel.section_title.text, panel.footer.text, panel.back_button.text])
 for control: Control in panel.body.find_children("*","Control",true,false):
  text += "\n" + control.accessibility_name + "\n" + control.tooltip_text
  if control is Button:
   text += "\n" + control.text
 # O08.last has single-letter keys. Test for a separate letter, including
 # after punctuation, without treating the n in "counter" as a revealed key.
 var revealed: bool = item.note in panel.journal.course.catalog.tokens(text) if item.note.length() == 1 else item.note in text
 check(not panel.body.has_node("Play_first") and panel.body.find_children("*","LineEdit",true,false).is_empty()
  and item.ask not in text and not revealed and card.watch not in text and card.model not in text
  and SESSION not in text and PRIVATE not in text, "Protected prompt and notes on " + panel.journal.course.play.draft.key + " " + panel.mode)

func _all_invitations() -> void:
 # Exercise each learner view in memory. The separate visit test checks real
 # file saves, interrupted visits, failed writes and process restarts.
 panel.journal.path = ""
 var state := panel.journal.course
 var play := state.play
 var totals := {"turns":0,"page":0,"pictures":0,"counters":0,"letters":0,"story":0}
 _open()
 for key: String in play.cards:
  var card: Dictionary = play.cards[key]
  for form: String in ["A","B"]:
   _start(key,form)
   for turn in 2:
    var item: Dictionary = card.forms[form][turn]
    var name := "%s %s %d" % [key, form, turn]
    check(play.draft.turn == turn and item.ask in _labels() and "Helper note · " + item.note in _labels(),
     "Exact private invitation " + name)
    totals.turns += 1
    var board := Play.board_for(key)
    if board.is_empty():
     check(_button("Open blank counters") == null and _button("Show the page") == null, "No story board")
     totals.story += 1
    else:
     var exposures := state.exposures.duplicate()
     _click({"page":"Show the page","pictures":"Show the pictures","counters":"Open blank counters"}[board])
     _private(item,card)
     totals[board] += 1
     var labels := _labels()
     match board:
      "page":
       var page: Label = panel.body.get_node("PlayPage")
       check(labels == [item.picture.symbol, "\n".join(item.lines)] and page.text_direction == Control.TEXT_DIRECTION_LTR
        and page.autowrap_mode == TextServer.AUTOWRAP_OFF and panel.body.get_child(0).accessibility_name == item.picture.name
        and state.exposures.has_all(state.catalog.tokens(page.text)), "Two original lines and a named picture " + name)
      "pictures":
       var pair := panel.body.get_child(0)
       check(labels == [item.pictures[0].symbol,item.pictures[1].symbol] and pair.get_child(0).accessibility_name == item.pictures[0].name
        and pair.get_child(1).accessibility_name == item.pictures[1].name and state.exposures == exposures,
        "Picture order and names without cues " + name)
      "counters":
       check(labels == [""] and state.exposures == exposures, "No target count or print supplied " + name)
     _click("Back to helper")
     _private(item,card)
     _click("Resume with helper")
     check(play.row().get("shown") == [board], "Opening a board logs only its material")
    if Play.has_letters(key):
     var swap := key.begins_with("O12.")
     _click("Try the letter swap" if swap else "Show letters together")
     _private(item,card)
     totals.letters += 1
     if swap:
      var tiles: HBoxContainer = panel.body.get_node("PlayTiles")
      check("".join(tiles.get_children().map(func(button: Button) -> String: return button.text)) == item.start
       and state.exposures.has(item.start), "Begin at the original spelling " + name)
     else:
      var expected: Array = [item.start] + item.tiles if key.begins_with("O11.") else item.tiles
      check(_labels() == expected and state.exposures.has("".join(item.tiles)), "Only the requested letters " + name)
     _click("Back to helper")
     _click("Resume with helper")
    if turn == 0:
     _click("Optional second invitation")
    await process_frame
   _click("Finish here")
   check(play.visits.back().key == key and play.visits.back().form == form, "Retain this exact visit " + key)
 check(totals == {"turns":128,"story":8,"page":16,"pictures":8,"counters":96,"letters":44}, "All materials exercised")
 check(play.visits.size() == 64 and state.focused_visits.is_empty() and state.goals.is_empty() and state.observations.is_empty(),
  "All 64 visits remain observational")
 var snapshot: Dictionary = JSON.parse_string(JSON.stringify(state.snapshot()))
 state.restore(snapshot)
 check(play.visits.size() == 64 and JSON.parse_string(JSON.stringify(play.visits)) == snapshot.play.visits,
  "All 64 visits retain their material history through JSON")
 print("PLAY_CARDS ", JSON.stringify({"checks":checks,"coverage":totals,"failures":failures}))

func _read(path: String) -> Journal:
 var journal := Journal.new()
 journal.load_from(path)
 check(not journal.load_failed and journal.course.available(), "The isolated profile opens")
 return journal

func _exercise(path: String) -> void:
 var state := panel.journal.course
 state.restore({"version":1,"goals":["F050.read"]})
 check(state.play.visits.is_empty() and state.play.draft.is_empty() and state.start("A",["F050"],["spell"]),
  "A pre-play profile can keep a spelling draft")
 var untouched := state.draft.duplicate(true)
 var previous := panel.journal.word_check.snapshot()
 var rewards := panel.journal.fireflies
 _open()
 _start("O01.order","A")
 var first: LineEdit = panel.body.get_node("Play_first")
 first.grab_focus()
 for down: bool in [true,false]:
  var input := InputEventKey.new()
  input.keycode = KEY_L
  input.physical_keycode = KEY_L
  input.unicode = 108
  input.pressed = down
  Input.parse_input_event(input)
 Input.flush_buffered_events()
 await process_frame
 check(first.text == "l", "Typing l in a private response does not start replay")
 first.text = PRIVATE
 var mode: OptionButton = panel.body.get_node("Play_mode")
 mode.select(3)
 _click("Optional second invitation")
 (panel.body.get_node("Play_help") as OptionButton).select(6)
 _click("First invitation")
 check((panel.body.get_node("Play_first") as LineEdit).text == PRIVATE
  and PRIVATE not in FileAccess.get_file_as_string(path), "Changing turns keeps the first response in session only")
 panel.journal.load_failed = true
 _click("Save private text")
 check(not state.play.row().has("first") and panel.mode == "course_play_helper", "A failed text save rolls back without closing")
 panel.journal.load_failed = false
 _click("Save private text")
 (panel.body.get_node("Play_later") as LineEdit).text = SESSION
 _click("Model and try together")
 check(state.play.cards["O01.order"].repair in _labels(), "Private teaching suggestions stay available")
 _click("Return to notes")
 _click("Finish here")
 check(state.play.note(state.play.visits[0],0,"later") == SESSION and PRIVATE in FileAccess.get_file_as_string(path)
  and SESSION not in FileAccess.get_file_as_string(path), "A save never authorizes future text")
 _click("Play notes")
 _click("Open private play notes")
 _click(state.play.visits[0].day)
 check("First response · " + PRIVATE in _labels() and "Later response · " + SESSION in _labels(), "History renders literal text")
 _open()
 _start("O02.return","A")
 _click("Optional second invitation")
 var item := state.play.item()
 _click("Show the page")
 await process_frame
 var page: Label = panel.body.get_node("PlayPage")
 check(page.text == "\n".join(item.lines) and page.get_line_count() == 2 and page.size.x <= panel.body.size.x,
  "Line two starts on the second printed line")
 page.add_theme_font_size_override("font_size", 54)
 await process_frame
 await process_frame
 check(page.get_line_count() == 2 and page.size.x <= panel.body.get_parent().size.x,
  "The two English lines still fit at 150 percent text size")
 await _pad(JOY_BUTTON_B)
 check(panel.mode == "course_play_cover" and _labels() == ["Hand the screen to the helper."],
  "Controller back returns to the neutral cover")
 var source := ProjectSettings.globalize_path(path)
 check(DirAccess.copy_absolute(source, source + ".paused") == OK, "Keep an interrupted page for the restart run")
 panel.journal = _read(path)
 state = panel.journal.course
 _open()
 _click("Resume play")
 check(panel.mode == "course_play_cover" and item.ask not in _labels(), "Resume requires a helper handoff")
 _click("Resume with helper")
 check(state.play.draft.turn == 1 and item.ask in _labels() and state.play.row() == {"shown":["page"]},
  "Continue at the second invitation with no inferred response")
 _click("Finish here")
 _start("O09.two","B")
 (panel.body.get_node("Play_mode") as OptionButton).select(4)
 _click("Choose this play activity")
 _click("Open blank counters")
 check(_labels() == [""], "Counters begin empty")
 await _pad(JOY_BUTTON_A)
 check(_labels() == ["●"], "A adds a counter")
 _click("Take one away")
 for i in 11:
  _click("Add a counter")
 check(_labels()[0].count("●") == 10, "Counters stay bounded without a right answer")
 _click("Clear")
 _click("Back to helper")
 _click("Resume with helper")
 _click("Show letters together")
 _click("All done")
 check(panel.mode == "course_play_cover" and _button("Finish with helper") != null, "All done keeps the private notes covered")
 _click("Finish with helper")
 _start("O12.start","A")
 _click("Try the letter swap")
 var row: HBoxContainer = panel.body.get_node("PlayTiles")
 var alphabet: GridContainer = panel.body.get_node("PlayAlphabet")
 check(row.get_child(0).text == "c", "Start with cat")
 alphabet.get_child(12).grab_focus()
 await _pad(JOY_BUTTON_A)
 check(row.get_child(0).text == "m" and row.get_child(1).text == "a" and row.get_child(2).text == "t"
  and state.exposures.has_all(["cat","mat"]), "Change cat to mat and log seen print")
 _click("Start again")
 check(row.get_child(0).text == "c", "The swap can start over")
 row.get_child(1).grab_focus()
 await _pad(JOY_BUTTON_A)
 alphabet.get_child(14).grab_focus()
 await _pad(JOY_BUTTON_A)
 check(row.get_child(1).button_pressed and row.get_child(1).text == "o" and row.get_child(0).text == "c"
  and row.get_child(2).text == "t", "A different selected tile changes without giving correctness feedback")
 _click("Back to helper")
 _click("Resume with helper")
 _click("Finish here")
 panel.course_view.show_home()
 _click("My Course Plan")
 _click("Chosen play activities")
 check(_button(state.play.cards["O09.two"].title) != null, "The explicit choice is visible separately from reading goals")
 check(state.draft == untouched and panel.journal.word_check.snapshot() == previous and panel.journal.fireflies == rewards,
  "Existing word check, course draft and rewards survive")
 var other := _read(path + ".other")
 check(other.course.play.visits.is_empty() and other.course.play.choices.is_empty() and other.course.exposures.is_empty(),
  "Another profile gets no observations, print or choices")
 _verify(path)
 print("PLAY_VISITS ",JSON.stringify({"checks":checks,"failures":failures}))

func _verify(path: String) -> void:
 var paused := _read(path + ".paused")
 var draft := paused.course.play.draft
 check(draft.get("key") == "O02.return" and draft.form == "A" and draft.turn == 1
  and draft.rows == [{},{"shown":["page"]}] and paused.course.exposures.has_all(["frog","hops","swims"]),
  "A paused page retains its form, turn and exposed print")
 var saved := _read(path)
 var state := saved.course
 var play := state.play
 check(play.visits.size() == 4 and play.draft.is_empty(), "Four visits survive independently")
 if play.visits.size() != 4:
  return
 check(play.visits[0].rows == [{"mode":"Gesture or action","first":PRIVATE},{"help":"Skipped"}]
  and play.note(play.visits[0],0,"later").is_empty() and SESSION not in FileAccess.get_file_as_string(path),
  "Only the explicit private response survives restart")
 check(play.visits[2].form == "B" and play.visits[2].rows == [{"mode":"Communication aid","shown":["counters","letters"]},{}],
  "Communication mode and materials stay separate")
 check(play.choices == ["O09.two"] and state.goals == ["F050.read"] and state.next_prompt().lesson == "F050"
  and state.observations.is_empty() and state.focused_visits.is_empty() and saved.placement == -1,
  "A play choice cannot place a learner or change a course goal")
 check(state.exposures.has_all(["cat","mat"]), "Printed tiles remain familiar")

func run() -> void:
 var path := OS.get_environment("ECHO_VALLEY_TEST_SAVE")
 var args := OS.get_cmdline_user_args()
 if path.is_empty() or "--test-session" not in args:
  quit(2)
  return
 if "--verify-play-reload" in args:
  if not FileAccess.file_exists(path) or not FileAccess.file_exists(path + ".paused"):
   quit(2)
   return
  _verify(path)
  print("PLAY_RESTART ",JSON.stringify({"checks":checks,"failures":failures}))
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
  if "--all-play-cards" in args:
   await _all_invitations()
  else:
   await _exercise(path)
 quit(0 if failures.is_empty() else 1)
