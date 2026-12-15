extends RefCounted
## Model, guided example and a covered try. No round, grade or review writes.
const Bank = preload("res://scripts/activities/echo_valley_bee_bank.gd")
const DictationInput = preload("res://scripts/activities/echo_valley_dictation_input.gd")
const SOURCE := "res://data/echo_course/spelling_lessons.json"

var panel: Control
var by_level := {}
var by_word := {}
var card := {}

# Match printed P numbers in library order. Keep the rest of the Bee usable
# if a partial install is missing lessons or has them in a different order.
func load_cards(host: Control) -> bool:
 panel = host
 if not by_level.is_empty():
  return true
 var file := FileAccess.open(SOURCE, FileAccess.READ)
 if file == null:
  return false
 return _index(panel.journal.bee_bank, JSON.parse_string(file.get_as_text()))

func _index(bank: Bank, records: Variant) -> bool:
 if not records is Array or records.is_empty():
  return false
 var levels := {}
 var index := {}
 var marker := RegEx.create_from_string("^(?:[a-z']|\\[[a-z']+\\])+$")
 var number := 0
 for level: Dictionary in bank.levels.values():
  levels[level.id] = []
  for skill: Dictionary in level.skills:
   for group: Dictionary in skill.get("patterns", []):
    if number >= records.size() or not records[number] is Dictionary:
     return false
    var row: Dictionary = records[number]
    if row.get("skill") != skill.id or row.get("pattern") != group.title:
     return false
    if not skill.get("lessons") is Array or row.get("lesson") not in skill.lessons:
     return false
    if not row.get("examples") is Array or row.examples.size() != 3:
     return false
    for field: String in ["teach", "clue"]:
     if not row.get(field) is String or row[field].strip_edges().is_empty():
      return false
    var words := []
    for marked: Variant in row.examples:
     if not marked is String or not marked.contains("[") or marker.search(marked) == null:
      return false
     var word: String = marked.replace("[", "").replace("]", "")
     if word in words or word not in group.words or not bank.prompts.has(word):
      return false
     words.append(word)
    number += 1
    var item := {"key":"P%03d" % number, "level":level.id, "row":row, "words":words, "write":group.write}
    levels[level.id].append(item)
    for word: String in group.words:
     index[word] = item
 if number != records.size():
  return false
 by_level = levels
 by_word = index
 return true

func _pending() -> Dictionary:
 var bee = panel.spelling_bee
 var pending: Dictionary = bee.pending_practice_words(panel._now())
 for item: Array in bee.items.slice(bee.answers.size()):
  pending[item[0]] = true
 return pending

func _blocked(item: Dictionary, pending: Dictionary) -> bool:
 return item.words.any(func(word: String) -> bool: return pending.has(word))

func _name(item: Dictionary, pending: Dictionary) -> String:
 return item.key + " · " + Bank.cover_spellings(item.row.pattern, pending)

func browse() -> void:
 var level: String = panel.spelling_bee.viewed_level
 var pending := _pending()
 panel._begin_screen("bee_patterns", "Pattern lessons  /  " + panel.journal.bee_bank.levels[level].title)
 panel.back_button.text = "Choose a skill"
 panel._label(panel.body, "Read two examples, then spell a different word. This practice leaves your scores and review list unchanged.")
 var first: Button
 var held := 0
 for item: Dictionary in by_level[level]:
  if _blocked(item, pending):
   held += 1
   continue
  var button: Button = panel._button(panel.body, _name(item, pending), _open.bind(item))
  if first == null or item == card:
   first = button
 if held:
  panel._label(panel.body, "Some lessons are hidden to keep practice words covered. Finish your paused round or review words first.")
 if first != null:
  first.grab_focus()
 else:
  panel.back_button.grab_focus()

# A miss suggests a group to explore. It cannot tell us which letters caused it.
func suggest(host: Control, position: int) -> void:
 var bee = host.spelling_bee
 var attempts: Array = bee.answers.filter(func(answer: Dictionary) -> bool:
  return answer.attempted and (not answer.correct or answer.helped))
 if attempts.is_empty() or not load_cards(host):
  return
 var blocked := _pending()
 var pending := blocked.duplicate()
 blocked.merge(panel.journal.bee_bank.followups)
 var tokens := RegEx.create_from_string("[a-z]+(?:'[a-z]*)?")
 for item: Array in bee.items:
  Bank._exclude_printed(blocked, item[1].replace("{word}", " "), tokens)
 for label: Label in panel.body.find_children("*", "Label", true, false):
  Bank._exclude_printed(blocked, label.text, tokens)
 for answer: Dictionary in attempts:
  if not by_word.has(answer.word):
   continue
  var item: Dictionary = by_word[answer.word]
  if _blocked(item, blocked):
   continue
  var button: Button = panel._button(panel.body, "Study pattern · " + _name(item, pending), _open.bind(item))
  panel.body.move_child(button, position)
  return

func _open(item: Dictionary) -> void:
 card = item
 panel.spelling_bee.viewed_level = item.level
 _example(0, true)

# A review can become due while the lesson is open. Recheck before each reveal.
func _screen(pending: Dictionary, typing := false) -> bool:
 if _blocked(card, pending):
  browse()
  return false
 var heading: String = "Pattern lessons  /  " + card.key + " · " + card.row.lesson
 panel._begin_screen("bee_lesson_write" if typing else "bee_lesson", heading)
 panel.back_button.text = "Pattern lessons"
 return true

func _line(text: String, pending: Dictionary, size := 21) -> String:
 var visible := Bank.cover_spellings(text, pending)
 panel._label(panel.body, visible, size)
 return visible

func _word(index: int, marked: bool) -> void:
 show_spelling(panel, card.row.examples[index], marked)

static func show_spelling(host: Control, spelling: String, marked := true) -> void:
 var label := RichTextLabel.new()
 label.fit_content = true
 label.scroll_active = false
 label.add_theme_font_size_override("normal_font_size", 38)
 var parts := spelling.replace("]", "[").split("[")
 for i in parts.size():
  var focus := marked and i % 2 == 1
  if focus:
   label.push_color(host.GOLD)
   label.push_underline()
  label.add_text(parts[i])
  if focus:
   label.pop()
   label.pop()
 host.body.add_child(label)

func _sentence(index: int) -> String:
 var word: String = card.words[index]
 return panel.journal.bee_bank.prompts[word][1].replace("{word}", word)

func _example(index: int, marked: bool, toggled := false) -> void:
 var pending := _pending()
 if not _screen(pending):
  return
 var step := "1 · Watch" if index == 0 else "2 · Try together"
 var title := Bank.cover_spellings(card.row.pattern, pending)
 panel._label(panel.body, step + "   /   " + title, 24, panel.MINT)
 _word(index, marked)
 var sentence := _line(_sentence(index), pending, 23)
 var move := _line(card.row.teach if index == 0 else "Read this word. Find the part that fits the pattern.", pending)
 panel._record_course_print(" ".join([title, card.words[index], sentence, move]))
 var toggle: Button = panel._button(panel.body, "Hide marks" if marked else "Mark letters", _example.bind(index, not marked, true))
 var forward: Button
 if index == 0:
  forward = panel._button(panel.body, "Try together", _example.bind(1, false))
 else:
  forward = panel._button(panel.body, "Cover and spell", _write.bind(false))
  panel._button(panel.body, "First example", _example.bind(0, true))
 if toggled:
  toggle.grab_focus()
 else:
  forward.grab_focus()

func _write(studied: bool) -> void:
 var pending := _pending()
 if not _screen(pending, true):
  return
 var word: String = card.words[2]
 var count := word.replace("'", "").length()
 var length := "%d letters" % count
 if word.contains("'"):
  length += " and an apostrophe"
 panel._label(panel.body, "3 · Spell from memory" if studied else "3 · Try a new word", 24, panel.MINT)
 var frame: String = panel.journal.bee_bank.prompts[word][1].replace("{word}", "____")
 var blank := _line(frame, pending, 24)
 var clue := _line(card.row.clue, pending)
 panel._record_course_print(blank + " " + clue)
 panel._label(panel.body, length, 20, panel.GOLD)
 var field := DictationInput.new()
 field.allow_apostrophe = true
 field.submitted.connect(_answer.bind(studied))
 panel.dictation_input = field
 panel.body.add_child(field)
 panel._button(panel.body, "Study the answer", _study)

func _study() -> void:
 var pending := _pending()
 if not _screen(pending):
  return
 panel._label(panel.body, "Read this word. Cover it before spelling it from memory.", 21)
 _word(2, true)
 panel._record_course_print(card.words[2] + " " + _line(_sentence(2), pending))
 panel._button(panel.body, "Cover and spell", _write.bind(true)).grab_focus()

func _answer(text: String, studied: bool) -> void:
 var pending := _pending()
 if panel.mode != "bee_lesson_write" or not _screen(pending):
  return
 var matched: bool = text == card.words[2]
 var route := "After study" if studied else "First try"
 var result := "Spelling matches" if matched else "Compare with your spelling"
 panel._label(panel.body, route + " · " + result, 23, panel.MINT)
 _word(2, true)
 if not matched:
  panel._label(panel.body, "You wrote " + Bank.cover_spellings(text, pending), 22)
 var sentence := _line(_sentence(2), pending, 23)
 var writing := _line(card.write, pending)
 panel._record_course_print(" ".join([card.words[2], sentence, writing]))
 var again: Button = panel._button(panel.body, "Cover and retry", _write.bind(true))
 var done: Button = panel._button(panel.body, "Choose another lesson", browse)
 panel._button(panel.body, "More practice · " + card.key, panel.spelling_bee.checks.practice.open.bind(panel, card.key))
 panel._button(panel.body, "Helper checks · " + card.key, panel.spelling_bee.checks.after_lesson.bind(panel, card.key))
 panel._button(panel.body, "Return to Spelling Bee", panel.spelling_bee.show_menu)
 if matched:
  done.grab_focus()
 else:
  again.grab_focus()
