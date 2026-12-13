extends RefCounted

const Bank = preload("res://scripts/activities/echo_valley_word_families.gd")
const SHORTCUTS := {"game": "Game patterns", "shared": "Shared play", "review": "Family review"}
var panel: Control
var chapter := ""
var deck_id := ""
var family := -1
var word := ""
var number := 0
var total := 0
var letters: Array[String] = []
var chosen: Array[int] = []
var tiles: Array[Button] = []
var draft: Label
var hint: Label
var advance: Button
var undo: Button

func _bank() -> Bank:
 return panel.journal.course.word_families

func _begin(mode: String, title: String, parent: String) -> void:
 panel._begin_screen("course_family_" + mode, title)
 panel.back_button.text = parent

func _button(title: String, action: Callable) -> Button:
 return panel._button(panel.body, title, action)

func show_menu() -> void:
 word = ""
 _begin("menu", "Word families", "Word Study Course")
 if not _bank().load_bank():
  panel._label(panel.body, "Word families could not be opened. Other course activities are still available.")
  panel.back_button.grab_focus()
  return
 panel._label(panel.body, "Read and rebuild words, listen with a helper in Shared play, or try longer words in Family review. Five words per round. Practice only.")
 for id: String in SHORTCUTS:
  var shortcut := _button(SHORTCUTS[id], _show_chapter.bind(id))
  if chapter == id or (chapter.is_empty() and id == "game"):
   shortcut.grab_focus()
 for entry: Dictionary in panel.journal.course.catalog.chapters:
  var button := _button(entry.name, _show_chapter.bind(entry.id))
  if entry.id == chapter:
   button.grab_focus()

func _show_chapter(id: String) -> void:
 chapter = id
 var catalog = panel.journal.course.catalog
 var title: String = SHORTCUTS.get(id, "")
 for entry: Dictionary in catalog.chapters:
  if entry.id == chapter:
   title = entry.name
 _begin("decks", title, "Word families")
 var selected: Button
 for deck: Dictionary in _bank().decks.values():
  var include := false
  if chapter == "game":
   for lesson: Dictionary in panel.curriculum.lessons:
    if deck.id == lesson.id:
     include = true
     break
  elif chapter == "shared":
   include = deck.has("prompt")
  elif chapter == "review":
   include = deck.id.begins_with("review-")
  else:
   for code: String in deck.lessons:
    if catalog.lessons.get(code, {}).get("chapter") == chapter:
     include = true
     break
  if include:
   var button := _button("%s · %d words" % [deck.title, deck.pool.size()], _show_groups.bind(deck.id))
   if selected == null or deck_id == deck.id:
    selected = button
 if selected != null:
  selected.grab_focus()
 else:
  panel.back_button.grab_focus()

func _show_groups(id: String) -> void:
 if deck_id != id:
  family = -1
 deck_id = id
 word = ""
 var deck: Dictionary = _bank().decks[id]
 _begin("groups", deck.title, "Patterns")
 panel._label(panel.body, deck.get("prompt", "Pick one group or mix the whole set. Words you have seen most recently come back last."))
 var selected := _button("Mix all %d words" % deck.pool.size(), _start.bind(-1))
 if deck.groups.size() > 1:
  for i in deck.groups.size():
   var group: Dictionary = deck.groups[i]
   var button := _button("%s · %d words" % [group.label, group.words.size()], _start.bind(i))
   if i == family:
    selected = button
 selected.grab_focus()

func _start(index: int) -> void:
 family = index
 total = mini(_bank().pool_for(deck_id, family).size(), Bank.ROUND_SIZE)
 number = 0
 _next()

func _next() -> void:
 if number >= total:
  _begin("done", "Round complete", "Groups")
  panel._label(panel.body, "You practiced %d words. Try another round or choose a different group." % number)
  _button("Another round", _start.bind(family)).grab_focus()
  _button("Choose a group", _show_groups.bind(deck_id))
  _button("Word families", show_menu)
  return
 word = _bank().draw_word(deck_id, family)
 if word.is_empty():
  show_menu()
  return
 number += 1
 letters = Bank.shuffled_letters(word)
 _show_word()
 # Save only after a word is displayed. Browsing and looking again never draw a word.
 panel.journal.course.record_exposure(word)
 panel._save_progress()

func _header(mode: String) -> void:
 var deck: Dictionary = _bank().decks[deck_id]
 var label: String = deck.title if family == -1 else deck.groups[family].label
 _begin(mode, "%s · %d of %d" % [label, number, total], "Groups")

func _show_word() -> void:
 _header("read")
 var deck: Dictionary = _bank().decks[deck_id]
 panel._label(panel.body, deck.get("prompt", "Read the word. Look for a familiar part."))
 var display: Label = panel._label(panel.body, word, 43, Color("#b2efd0"))
 display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 var next_label := "Finish round" if number == total else "Next word"
 if deck.has("prompt"):
  _button(next_label, _next).grab_focus()
  _button("Cover and build", _build)
 else:
  _button("Cover and build", _build).grab_focus()
  _button(next_label, _next)

func _build() -> void:
 _header("build")
 panel.back_button.text = "Word"
 chosen.clear()
 tiles.clear()
 hint = panel._label(panel.body, "Put the letters in order. Use each tile once.")
 draft = panel._label(panel.body, "· ".repeat(word.length()), 31, Color("#b2efd0"))
 draft.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 var grid := GridContainer.new()
 grid.columns = mini(6, letters.size())
 grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
 panel.body.add_child(grid)
 for i in letters.size():
  var tile: Button = panel._button(grid, letters[i], _pick.bind(i))
  tile.custom_minimum_size = Vector2(52, 46)
  tile.add_theme_font_size_override("font_size", 25)
  tiles.append(tile)
 undo = _button("Undo a letter", _undo)
 _button("Look again", _show_word)
 advance = _button("Finish round" if number == total else "Next word", _next)
 tiles[0].grab_focus()

func _pick(i: int) -> void:
 if i in chosen:
  return
 chosen.append(i)
 tiles[i].disabled = true
 var value := ""
 for pos: int in chosen:
  value += letters[pos]
 draft.text = value
 if value == word:
  hint.text = "That matches! Read the word once more."
  advance.grab_focus()
 elif chosen.size() == letters.size():
  hint.text = "Try changing the order. You can look at the word again."
  undo.grab_focus()
 else:
  for offset in letters.size():
   var next := (i + offset + 1) % letters.size()
   if not tiles[next].disabled:
    tiles[next].grab_focus()
    break

func _undo() -> void:
 if chosen.is_empty():
  return
 var i: int = chosen.pop_back()
 tiles[i].disabled = false
 tiles[i].grab_focus()
 hint.text = "Try a different letter, or look again."
 draft.text = draft.text.left(-1) if not chosen.is_empty() else "· ".repeat(word.length())

func back() -> void:
 match panel.mode:
  "course_family_decks": show_menu()
  "course_family_groups": _show_chapter(chapter)
  "course_family_build": _show_word()
  "course_family_read", "course_family_done": _show_groups(deck_id)
  _: panel.course_view.show_home()
