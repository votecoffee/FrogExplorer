extends RefCounted
## Story and sound invitations use separate helper, learner and return screens.
const Guide = preload("res://scripts/activities/echo_valley_visit_guide.gd")
const Play = preload("res://scripts/activities/echo_valley_play.gd")
const BOARDS := {"page":"Show the page", "pictures":"Show the pictures", "counters":"Open blank counters"}

var panel: Control
var play: Play:
 get: return panel.journal.course.play
var counters := 0
var tiles := ""
var selected := 0

func _begin(screen: String, title: String, back_label := "Story and sound play") -> void:
 panel._begin_screen("course_play_" + screen, title)
 panel.back_button.text = back_label

func _label(text: String, size := 19) -> Label:
 return panel._label(panel.body, text, size)

func _button(title: String, action: Callable) -> Button:
 return panel._button(panel.body, title, action)

func _save() -> bool:
 if panel.journal.save() == OK:
  return true
 panel.footer.text = "Could not save this visit. Your changes are still on this screen."
 return false

func back() -> void:
 match panel.mode:
  "course_play_menu": panel.course_view.show_home()
  "course_play_choices": panel.course_view._show_plan()
  "course_play_board": _cover()
  "course_play_helper": _pause()
  "course_play_model": _helper()
  "course_play_record": _history()
  _: show_menu()

func show_menu() -> void:
 _begin("menu", "Story and sound play", "Word Study Course")
 _label("Choose one invitation. Use a familiar language, a gesture or a communication aid. Stop at any time. There is no score.")
 var first: Button
 if not play.draft.is_empty():
  first = _button("Resume play · Form " + play.draft.form, _cover)
 if not play.visits.is_empty():
  var history := _button("Play notes · private", _history_cover)
  if first == null:
   first = history
 if play.draft.is_empty():
  var parent := ""
  for key: String in play.cards:
   var lesson := key.get_slice(".", 0)
   if lesson != parent:
    parent = lesson
    _label(lesson + " · " + panel.journal.course.catalog.play_titles[lesson], 21)
   var button := _button(play.cards[key].title, _setup.bind(key))
   button.name = "Play_" + key.replace(".", "_")
   if first == null:
    first = button
 else:
  _label("Resume or finish the paused visit before choosing another invitation.")
 if first != null:
  first.grab_focus()

func _setup(key: String) -> void:
 var card: Dictionary = play.cards[key]
 _begin("setup", card.title)
 _label("Helper, keep the prompts private. Pick one form today. Try the other on a different day.", 20)
 _label(card.prepare)
 _label("Older reader · " + card.older)
 _label("Use familiar objects if a picture is unclear or missing. Agree on names before starting.")
 _button("Start Form A", _start.bind(key, "A")).grab_focus()
 _button("Start Form B", _start.bind(key, "B"))
 _choice_button(key, _setup.bind(key))

func _start(key: String, form: String) -> void:
 if not play.start(key, form):
  return
 if _save():
  _helper()
 else:
  play.draft = {}

func _helper() -> void:
 var visit := play.draft
 var card: Dictionary = play.cards[visit.key]
 var item := play.item()
 var title := "First invitation" if visit.turn == 0 else "Optional second invitation"
 _begin("helper", "%s · Form %s · %s" % [visit.key, visit.form, title], "Save and pause")
 _label(card.title, 22)
 _label(card.prepare)
 _label(item.ask, 24)
 _label("Helper note · " + item.note)
 if visit.key.begins_with("O04."):
  _label("Beat guide · " + " / ".join(item.units) + ". Use a natural pronunciation.")
 elif visit.key.get_slice(".", 0) in ["O06","O07","O08","O09","O10","O11","O12"]:
  _label("Give sounds aloud. Avoid adding an extra vowel or giving letter names. Keep letters covered until after listening.")
 var board := Play.board_for(visit.key)
 var focus: Control
 if not board.is_empty():
  if board == "page" and _familiar(" ".join(item.lines)):
   _label("Some of this print has appeared before. Check what the learner remembers seeing.", 17)
  focus = _button(BOARDS[board], _open_board.bind(board))
 _label(card.watch, 21)
 _label("Leave unobserved areas open. Keep names and personal details out of notes. Mode, support and opened materials save on pause or finish.", 17)
 var shown := _materials(play.row())
 if not shown.is_empty():
  _label("Opened · " + shown + ". Check what the learner actually saw.", 17)
 var first := _entry("first", "What happened before help?")
 if focus == null:
  focus = first
 _picker("mode", "Response mode")
 _picker("help", "Support or skip")
 _entry("later", "What changed with help or different materials?")
 _label("Typed responses stay in this session unless you save them on this device. To remove saved text, clear the field and save again before finishing.", 17)
 _button("Save private text for both invitations", _save_text)
 _button("Optional second invitation" if visit.turn == 0 else "First invitation", _switch_turn)
 _button("Finish here", _finish)
 _label("After listening", 21)
 if Play.has_letters(visit.key):
  var swap: bool = visit.key.begins_with("O12.")
  _button("Try the letter swap" if swap else "Show letters together", _open_board.bind("letters"))
 _button("Model and try together", _model)
 _choice_button(visit.key, _refresh_helper)
 focus.grab_focus()

func _familiar(text: String) -> bool:
 var state = panel.journal.course
 return state.catalog.tokens(text).any(func(word: String) -> bool: return state.exposures.has(word))

func _entry(field: String, title: String) -> LineEdit:
 _label(title)
 var entry := LineEdit.new()
 entry.name = "Play_" + field
 entry.accessibility_name = title
 entry.max_length = Play.TEXT_LIMIT
 entry.custom_minimum_size.y = 44
 entry.text = play.note(play.draft, play.draft.turn, field)
 panel.body.add_child(entry)
 return entry

func _picker(field: String, title: String) -> void:
 _label(title)
 var picker := OptionButton.new()
 picker.name = "Play_" + field
 picker.accessibility_name = title
 picker.custom_minimum_size.y = 44
 for option: String in Play.OPTIONS[field]:
  picker.add_item(option)
 picker.select(Play.OPTIONS[field].find(play.row().get(field, "Open")))
 panel.body.add_child(picker)

func _collect() -> void:
 if panel.mode != "course_play_helper":
  return
 for field: String in Play.TEXT_FIELDS:
  var entry: LineEdit = panel.body.get_node("Play_" + field)
  play.edit_text(field, entry.text)
 for field: String in Play.OPTIONS:
  var picker: OptionButton = panel.body.get_node("Play_" + field)
  play.set_option(field, picker.get_item_text(picker.selected))

func _refresh_helper() -> void:
 _collect()
 _helper()

func _save_text() -> void:
 _collect()
 var previous: Array = play.draft.rows.duplicate(true)
 play.copy_private_text()
 if _save():
  panel.footer.text = "Private responses saved on this device."
 else:
  play.draft.rows = previous

func _switch_turn() -> void:
 _collect()
 play.draft.turn = 1 - play.draft.turn
 if _save():
  _helper()
 else:
  play.draft.turn = 1 - play.draft.turn

func _pause() -> void:
 _collect()
 if _save():
  show_menu()

func _finish() -> void:
 _collect()
 play.visits.append(play.draft)
 play.draft = {}
 if _save():
  show_menu()
  panel.footer.text = "Play finished. No score was recorded."
 else:
  play.draft = play.visits.pop_back()

func _idea(visit: Dictionary) -> void:
 var idea := Guide.play_idea(play,visit)
 if not idea.is_empty():
  _label("Optional play · no score",22)
  _label(idea)

func _model() -> void:
 _collect()
 var card: Dictionary = play.cards[play.draft.key]
 _begin("model", "Practice with a helper", "Return to notes")
 for part: Array in [["Show one",card.model],["Try together",card.together],["If support helps",card.repair],
  ["Try another setting",card.transfer],["Older reader",card.older]]:
  _label(part[0], 22)
  _label(part[1])
 _idea(play.draft)
 _button("Return to notes", _helper).grab_focus()

func _choice_button(key: String, refresh: Callable) -> void:
 var caption := "Remove play choice" if key in play.choices else "Choose this play activity"
 _button(caption, _toggle_choice.bind(key, refresh))

func _toggle_choice(key: String, refresh: Callable) -> void:
 var previous := play.choices.duplicate()
 if key in play.choices:
  play.choices.erase(key)
 else:
  play.choices.append(key)
 if _save():
  refresh.call()
 else:
  play.choices = previous

func show_choices() -> void:
 _begin("choices", "Chosen play activities", "My Course Plan")
 if not play.draft.is_empty():
  _button("Resume play · Form " + play.draft.form, _cover)
 for key: String in play.choices:
  var button := _button(play.cards[key].title, _setup.bind(key))
  button.disabled = not play.draft.is_empty()
  _button("Remove play choice", _toggle_choice.bind(key, show_choices))
 if play.choices.is_empty():
  _label("Choose an activity in Story and sound play.")
 panel.back_button.grab_focus()

func _materials(row: Dictionary) -> String:
 var names := PackedStringArray()
 for material: String in row.get("shown", []):
  names.append(Play.MATERIALS[material])
 return ", ".join(names)

func _history_cover() -> void:
 _begin("privacy", "Pause here")
 _label("Hand the screen to the helper.", 22)
 _button("Open private play notes", _history).grab_focus()

func _history() -> void:
 _begin("history", "Private play notes")
 var first: Button
 for i in range(play.visits.size() - 1, -1, -1):
  var visit: Dictionary = play.visits[i]
  var button := _button("%s · %s · Form %s · Visit %d" % [visit.day, play.cards[visit.key].title, visit.form, visit.id],
   _record.bind(visit))
  if first == null:
   first = button
 if first != null:
  first.grab_focus()

func _record(visit: Dictionary) -> void:
 _begin("record", "Private play notes · Form " + visit.form, "Play notes")
 _label(visit.day + " · " + play.cards[visit.key].title, 21)
 for i in 2:
  var row: Dictionary = visit.rows[i]
  _label("First invitation" if i == 0 else "Optional second invitation", 21)
  _label(play.cards[visit.key].forms[visit.form][i].ask)
  var first := play.note(visit, i, "first")
  var later := play.note(visit, i, "later")
  _label("First response · " + (first if not first.is_empty() else "Open"))
  _label("Response mode · " + row.get("mode","Open"))
  _label("Support · " + row.get("help","Open"))
  _label("Later response · " + (later if not later.is_empty() else "Open"))
  var shown := _materials(row)
  if not shown.is_empty():
   _label("Opened · " + shown)
 _idea(visit)
 _button("Return to play notes", _history).grab_focus()

func _cover(done := false) -> void:
 _begin("cover", "Pause here")
 _label("Hand the screen to the helper.", 22)
 _button("Finish with helper" if done else "Resume with helper", _finish if done else _helper).grab_focus()

func _open_board(material: String) -> void:
 _collect()
 play.opened(material)
 counters = 0
 tiles = ""
 selected = 0
 var item := play.item()
 _begin("board", "Shared play", "Back to helper")
 var focus: Button
 var printed := ""
 match material:
  "page":
   _picture(panel.body, item.picture)
   var page := _label("\n".join(item.lines), 36)
   page.name = "PlayPage"
   page.text_direction = Control.TEXT_DIRECTION_LTR
   page.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
   page.autowrap_mode = TextServer.AUTOWRAP_OFF
   page.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
   printed = page.text
  "pictures":
   var pair: HBoxContainer = panel._row(panel.body)
   pair.layout_direction = Control.LAYOUT_DIRECTION_LTR
   for picture: Dictionary in item.pictures:
    _picture(pair, picture)
  "counters":
   var surface := _label("", 38)
   surface.name = "PlayCounters"
   surface.custom_minimum_size.y = 62
   surface.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
   _move_counter(0)
   focus = _button("Add a counter", _move_counter.bind(1))
   _button("Take one away", _move_counter.bind(-1))
   _button("Clear", _move_counter.bind(0))
  "letters":
   if play.draft.key.begins_with("O12."):
    tiles = item.start
    printed = tiles
    focus = _swap_board()
   else:
    if play.draft.key.begins_with("O11."):
     var start := _label(item.start, 34)
     start.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
     start.text_direction = Control.TEXT_DIRECTION_LTR
     printed = item.start + " "
    printed += "".join(item.tiles)
    var letters: HBoxContainer = panel._row(panel.body)
    letters.layout_direction = Control.LAYOUT_DIRECTION_LTR
    for letter: String in item.tiles:
     var tile: Label = panel._label(letters, letter, 44, panel.GOLD)
     tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
     tile.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 var back_to_helper := _button("Back to helper", _cover)
 _button("All done", _cover.bind(true))
 if focus == null:
  focus = back_to_helper
 focus.grab_focus()
 # Only actual learner print is an exposure. Do not count names, spoken prompts or helper examples.
 if not printed.is_empty():
  panel.journal.course.record_exposure(printed)
 _save()

func _picture(parent: Control, data: Dictionary) -> void:
 var symbol: Label = panel._label(parent, data.symbol, 78)
 symbol.accessibility_name = data.name
 symbol.autowrap_mode = TextServer.AUTOWRAP_OFF
 symbol.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 symbol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 var font := SystemFont.new()
 font.font_names = PackedStringArray(["Segoe UI Emoji","Apple Color Emoji","Noto Color Emoji","Noto Emoji"])
 symbol.add_theme_font_override("font", font)

func _move_counter(delta: int) -> void:
 counters = 0 if delta == 0 else clampi(counters + delta, 0, 10)
 var surface: Label = panel.body.get_node("PlayCounters")
 surface.text = "● ".repeat(counters).strip_edges()
 surface.accessibility_name = "1 counter" if counters == 1 else "%d counters" % counters

func _swap_board() -> Button:
 _label("Choose a tile. Then choose a letter.", 21)
 var row: HBoxContainer = panel._row(panel.body)
 row.name = "PlayTiles"
 row.layout_direction = Control.LAYOUT_DIRECTION_LTR
 for i in tiles.length():
  var button: Button = panel._button(row, tiles[i], _select_tile.bind(i))
  button.toggle_mode = true
  button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  button.add_theme_font_size_override("font_size", 32)
 _select_tile(0)
 var grid := GridContainer.new()
 grid.name = "PlayAlphabet"
 grid.columns = 7
 grid.layout_direction = Control.LAYOUT_DIRECTION_LTR
 panel.body.add_child(grid)
 for letter: String in "abcdefghijklmnopqrstuvwxyz":
  var key: Button = panel._button(grid, letter, _replace_tile.bind(letter))
  key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 _button("Start again", _reset_tiles)
 return row.get_child(0)

func _select_tile(index: int) -> void:
 selected = index
 var row: HBoxContainer = panel.body.get_node("PlayTiles")
 for i in tiles.length():
  var tile: Button = row.get_child(i)
  tile.text = tiles[i]
  tile.set_pressed_no_signal(i == selected)
  tile.accessibility_name = "Tile %d · %s%s" % [i + 1, tiles[i], " · selected" if i == selected else ""]
  tile.add_theme_color_override("font_color", panel.GOLD if i == selected else Color.WHITE)
  tile.add_theme_color_override("font_focus_color", panel.GOLD if i == selected else Color.WHITE)

func _replace_tile(letter: String) -> void:
 tiles[selected] = letter
 _select_tile(selected)
 panel._record_course_print(tiles)

func _reset_tiles() -> void:
 tiles = play.item().start
 _select_tile(0)
 panel.body.get_node("PlayTiles").get_child(0).grab_focus()
