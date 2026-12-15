extends RefCounted
## Two clues for each extra word. Set numbers stay stable when words are held.
const Bank = preload("res://scripts/activities/echo_valley_bee_bank.gd")
const InputField = preload("res://scripts/activities/echo_valley_dictation_input.gd")

var panel: Control
var entry := {}
var sets := []
var number := 0
var position := 0
var remaining_only := false

static func batches(card: Dictionary, bank: Bank) -> Array:
 var group: Dictionary = bank.patterns[card.lesson.words[0]]
 var words := []
 for word: String in group.words:
  if not bank.prompts.has(word) or word in card.lesson.words:
   continue
  if (card.a + card.b).any(func(item: Dictionary) -> bool: return item.word == word):
   continue
  words.append(word)
 var result := []
 var offset := 0
 while offset < words.size():
  var size := 2 if words.size() - offset == 4 else 3
  result.append(words.slice(offset, offset + size))
  offset += size
 return result

func _held() -> Dictionary:
 var held: Dictionary = panel.spelling_bee.lessons._pending()
 # Leave scheduled words for their own context and date, even before they are due.
 for word: String in panel.journal.bee_bank.followups:
  held[word] = true
 return held

func _ready_to_practice(host: Control) -> bool:
 var bee = host.spelling_bee
 return bee.lessons.load_cards(host) and bee.checks.book.load_keys(bee.lessons, host.journal.bee_bank)

func last_pattern(host: Control) -> String:
 var shown: Dictionary = host.journal.spelling_bee_practice
 if shown.is_empty() or not _ready_to_practice(host):
  return ""
 # A bank revision may move a word to a lesson or a check.
 var bee = host.spelling_bee
 var words := shown.keys()
 for i in range(words.size() - 1, -1, -1):
  var word: String = words[i]
  var lesson: Dictionary = bee.lessons.by_word.get(word, {})
  if not lesson.is_empty() and word not in lesson.words and not bee.checks.book.targets.has(word):
   return lesson.key
 return ""

func open(host: Control, key := "") -> void:
 if not _ready_to_practice(host):
  host.footer.text = "More practice is unavailable. You can still play spelling rounds."
  return
 panel = host
 if key.is_empty():
  entry = {}
  browse()
 else:
  _choose(host.spelling_bee.checks.book.cards[key])

func browse() -> void:
 var bee = panel.spelling_bee
 var level: String = bee.viewed_level
 var held := _held()
 panel._begin_screen("bee_patterns", "More practice  /  " + panel.journal.bee_bank.levels[level].title)
 panel.back_button.text = "Choose a skill"
 panel._label(panel.body, "Choose a pattern. The sets use different words from the lesson and both helper checks.")
 var last := last_pattern(panel)
 var first: Button
 for lesson: Dictionary in bee.lessons.by_level[level]:
  var card: Dictionary = bee.checks.book.cards[lesson.key]
  var caption: String = bee.lessons._name(lesson, held)
  if lesson.key == last:
   caption += " · Last practice"
  var button: Button = panel._button(panel.body, caption, _choose.bind(card))
  if first == null or card == entry or (entry.is_empty() and lesson.key == last):
   first = button
 first.grab_focus()

func _choose(card: Dictionary) -> void:
 entry = card
 panel.spelling_bee.viewed_level = entry.lesson.level
 sets = batches(entry, panel.journal.bee_bank)
 show_sets()

static func remaining(batches_left: Array, held: Dictionary, shown: Dictionary) -> Dictionary:
 var result := {"index":-1, "count":0, "total":0}
 for i in batches_left.size():
  for word: String in batches_left[i]:
   if held.has(word) or shown.has(word):
    continue
   if result.index == -1:
    result.index = i
   if result.index == i:
    result.count += 1
   result.total += 1
 return result

func show_sets() -> void:
 var held := _held()
 panel._begin_screen("bee_practice_sets", "More practice  /  " + entry.lesson.key)
 panel.back_button.text = "Choose a pattern"
 panel._label(panel.body, Bank.cover_spellings(entry.lesson.row.pattern, held), 24, panel.GOLD)
 panel._label(panel.body, "Find one word for both blanks. Showing an answer marks it as seen here. Pass leaves it for later.", 20)
 var first: Button
 var left := remaining(sets, held, panel.journal.spelling_bee_practice)
 if left.total:
  var label := "Continue · Set %d · %d %s" % [left.index + 1, left.count, "word" if left.count == 1 else "words"]
  first = panel._button(panel.body, label, _start.bind(left.index, true))
  panel._label(panel.body, "%d left in this pattern. Choose a numbered set to include repeats." % left.total, 18)
 else:
  panel._label(panel.body, "No unseen words available. Repeat a set or try a sentence of your own.", 18)
 if panel.journal.path.is_empty():
  panel._label(panel.body, "Guest · Practice history lasts for this session.", 18)
 var skipped := 0
 for i in sets.size():
  var count := 0
  for word: String in sets[i]:
   if held.has(word):
    skipped += 1
   else:
    count += 1
  if count:
   var name := "Set %d · %d %s" % [i + 1, count, "word" if count == 1 else "words"]
   var button: Button = panel._button(panel.body, name, _start.bind(i))
   if first == null:
    first = button
 if skipped:
  panel._label(panel.body, "Paused and review words stay covered. Their set numbers stay the same.", 18)
 var back: Button = panel._button(panel.body, "Choose another pattern", browse)
 if first == null:
  first = back
 first.grab_focus()

func _start(index: int, only_remaining := false) -> void:
 number = index
 remaining_only = only_remaining
 position = 0
 _next()

func _available_from(index: int, held: Dictionary) -> int:
 while index < sets[number].size():
  var word: String = sets[number][index]
  if not held.has(word) and not (remaining_only and panel.journal.spelling_bee_practice.has(word)):
   break
  index += 1
 return index

func _next() -> void:
 position = _available_from(position, _held())
 if position >= sets[number].size():
  show_sets()
  return
 _prompt(false)

func _heading(mode: String) -> void:
 panel._begin_screen(mode, "More practice  /  %s  /  Set %d" % [entry.lesson.key, number + 1])
 panel.back_button.text = "Choose a set"

func _prompt(studied: bool) -> void:
 var word: String = sets[number][position]
 var held := _held()
 if held.has(word):
  _next()
  return
 _heading("bee_practice_write")
 # The default footer includes short targets such as "or" and "to".
 panel.footer.text = "Arrows / D-pad · Move    Enter / A · Select    Esc / B · Back"
 panel._label(panel.body, "Spell again" if studied else "Which word fits both blanks?", 23, panel.MINT)
 var bank = panel.journal.bee_bank
 var printed := PackedStringArray()
 for frame: String in [bank.prompts[word][1], bank.review_sentences[word]]:
  var line := Bank.cover_spellings(frame.replace("{word}", "____"), held)
  panel._label(panel.body, line, 23)
  printed.append(line)
 panel._record_course_print(" ".join(printed))
 var length := word.replace("'", "").length()
 var hint := "Starts with %s · %d letters" % [word.left(1), length]
 panel._label(panel.body, hint + (" and an apostrophe" if word.contains("'") else ""), 19, panel.GOLD)
 var field := InputField.new()
 field.allow_apostrophe = true
 field.submitted.connect(_answer.bind(studied))
 panel.dictation_input = field
 panel.body.add_child(field)
 panel._button(panel.body, "Study the word", _answer.bind("", true))
 panel._button(panel.body, "Pass", _advance)

func _advance() -> void:
 position += 1
 _next()

func _answer(text: String, studied: bool) -> void:
 if panel.mode != "bee_practice_write":
  return
 var word: String = sets[number][position]
 var held := _held()
 if held.has(word):
  show_sets()
  return
 _heading("bee_practice_result")
 var matched := text == word
 var result := "Read the word, then cover it and try again."
 if not text.is_empty():
  result = "After study" if studied else "First try"
  result += " · Spelling matches" if matched else " · Compare the spelling"
 panel._label(panel.body, result, 22, panel.MINT)
 panel._label(panel.body, word, 32, panel.GOLD)
 if not matched and not text.is_empty():
  panel._label(panel.body, "You wrote " + Bank.cover_spellings(text, held), 20)
 var sentence := Bank.cover_spellings(panel.journal.bee_bank.review_sentences[word].replace("{word}", word), held)
 panel._label(panel.body, sentence, 22)
 # Keep the target alone. Neither the typed response nor correctness is saved.
 var shown: Dictionary = panel.journal.spelling_bee_practice
 var changed: bool = shown.is_empty() or shown.keys().back() != word
 if changed:
  shown.erase(word)
  shown[word] = true
 if panel.journal.course.record_exposure(word + " " + sentence) or changed:
  panel._save_progress()
 var retry: Button = panel._button(panel.body, "Cover and retry", _prompt.bind(true))
 var has_next: bool = _available_from(position + 1, held) < sets[number].size()
 var more: Button = panel._button(panel.body, "Next word" if has_next else "Finish set", _advance)
 if matched:
  more.grab_focus()
 else:
  retry.grab_focus()
