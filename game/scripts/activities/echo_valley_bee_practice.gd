extends RefCounted
## Two clues for each extra word. Set numbers stay stable when words are held.
const Bank = preload("res://scripts/activities/echo_valley_bee_bank.gd")
const InputField = preload("res://scripts/activities/echo_valley_dictation_input.gd")

var panel: Control
var entry := {}
var sets := []
var number := 0
var position := 0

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

func open(host: Control, key := "") -> void:
 var helper = host.spelling_bee.checks
 if not host.spelling_bee.lessons.load_cards(host) or not helper.book.load_keys(host.spelling_bee.lessons, host.journal.bee_bank):
  host.footer.text = "More practice is unavailable. You can still play spelling rounds."
  return
 panel = host
 if key.is_empty():
  browse()
 else:
  _choose(helper.book.cards[key])

func browse() -> void:
 var bee = panel.spelling_bee
 var level: String = bee.viewed_level
 var held := _held()
 panel._begin_screen("bee_patterns", "More practice  /  " + panel.journal.bee_bank.levels[level].title)
 panel.back_button.text = "Choose a skill"
 panel._label(panel.body, "Choose a pattern. The sets use different words from the lesson and both helper checks.")
 var first: Button
 for lesson: Dictionary in bee.lessons.by_level[level]:
  var card: Dictionary = bee.checks.book.cards[lesson.key]
  var caption: String = bee.lessons._name(lesson, held)
  var button: Button = panel._button(panel.body, caption, _choose.bind(card))
  if first == null or card == entry:
   first = button
 first.grab_focus()

func _choose(card: Dictionary) -> void:
 entry = card
 panel.spelling_bee.viewed_level = entry.lesson.level
 sets = batches(entry, panel.journal.bee_bank)
 show_sets()

func show_sets() -> void:
 var held := _held()
 panel._begin_screen("bee_practice_sets", "More practice  /  " + entry.lesson.key)
 panel.back_button.text = "Choose a pattern"
 panel._label(panel.body, Bank.cover_spellings(entry.lesson.row.pattern, held), 24, panel.GOLD)
 panel._label(panel.body, "Find a word that fits both sentences. Try a different set next time. Practice leaves scores and review dates unchanged.", 20)
 var first: Button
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

func _start(index: int) -> void:
 number = index
 position = 0
 _next()

func _next() -> void:
 var held := _held()
 while position < sets[number].size() and held.has(sets[number][position]):
  position += 1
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
 panel._record_course_print(word + " " + sentence)
 var retry: Button = panel._button(panel.body, "Cover and retry", _prompt.bind(true))
 var more: Button = panel._button(panel.body, "Next word" if position + 1 < sets[number].size() else "Finish set", _advance)
 if matched:
  more.grab_focus()
 else:
  retry.grab_focus()
