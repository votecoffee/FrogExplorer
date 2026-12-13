extends RefCounted
## Two words in sentence order. Keep this activity outside scored rounds and review queues.
const DictationInput = preload("res://scripts/activities/echo_valley_dictation_input.gd")

var panel: Control
var entry: Dictionary
var form: int
var parts: PackedStringArray

func open(host: Control, comparison: Dictionary) -> void:
 panel = host
 entry = comparison
 _choose(0)

func _screen(typing := false) -> void:
 var letter := "A" if form == 0 else "B"
 var heading := "Spelling Bee  /  Card %03d · Sentence %s" % [entry.card_number, letter]
 panel._begin_screen("bee_sentence_write" if typing else "bee_sentence", heading)
 panel.back_button.text = "Choose a comparison"

func _choose(index: int) -> void:
 form = index
 parts = str(entry.sentences[form]).replace("]", "[").split("[")
 _screen()
 panel._label(panel.body, entry.title, 25, panel.GOLD)
 panel._label(panel.body, "Read and cover the sentence, or ask a helper to read it from the matching card. Spell the two missing words in order.")
 panel._label(panel.body, "Sentence practice leaves your scores, level and review list unchanged.")
 panel._button(panel.body, "Read and cover", _study).grab_focus()
 panel._button(panel.body, "Helper dictation", _write.bind(false, []))
 _other_button()

func _other_button() -> void:
 var other := "B" if form == 0 else "A"
 panel._button(panel.body, "Try sentence " + other, _choose.bind(1 - form))

func _study() -> void:
 _screen()
 panel._label(panel.body, "Read the whole sentence. Notice the two spellings before you cover them.")
 panel._label(panel.body, "".join(parts), 25, panel.GOLD)
 panel._label(panel.body, "1   %s      2   %s" % [parts[1], parts[3]], 21, panel.MINT)
 panel._record_course_print("".join(parts))
 panel._button(panel.body, "Cover and spell", _write.bind(true, [])).grab_focus()

func _write(studied: bool, submitted: Array) -> void:
 _screen(true)
 var number := submitted.size() + 1
 panel._label(panel.body, "Spell word %d of 2" % number, 24, panel.GOLD)
 var frame := parts[0] + "(1) ____" + parts[2] + "(2) ____" + parts[4]
 panel._label(panel.body, frame, 22)
 panel._record_course_print(frame)
 if not studied:
  panel._label(panel.body, "Listen to your helper. Ask them to repeat the whole sentence if needed.")
 var field := DictationInput.new()
 field.submit_label = "Next word" if number == 1 else "Check both"
 field.allow_apostrophe = true
 field.submitted.connect(_answer.bind(studied, submitted))
 panel.dictation_input = field
 panel.body.add_child(field)
 panel._button(panel.body, "Skip word", _answer.bind("", studied, submitted))
 panel._button(panel.body, "Study and restart", _study)

func _answer(text: String, studied: bool, submitted: Array) -> void:
 if panel.mode != "bee_sentence_write":
  return
 if submitted.is_empty():
  _write(studied, [text])
  return
 _screen()
 var attempts := [submitted[0], text]
 var score := 0
 var lines := PackedStringArray()
 for i in 2:
  var word := parts[2 * i + 1].to_lower()
  var mark := "Skipped" if attempts[i].is_empty() else "You wrote " + str(attempts[i])
  if attempts[i] == word:
   score += 1
   mark = "Correct"
  var pattern: Dictionary = panel.journal.bee_bank.patterns[word]
  lines.append("%s · %s · %s" % [word, mark, pattern.title])
 var route := "Read and cover" if studied else "Helper dictation"
 panel._label(panel.body, "%s · %d of 2 correct" % [route, score], 24, panel.GOLD)
 panel.spelling_bee.add_adaptive_return()
 panel._button(panel.body, "Try again", _study).grab_focus()
 panel._label(panel.body, "".join(parts), 22, panel.MINT)
 for line in lines:
  panel._label(panel.body, line, 19)
 panel._label(panel.body, "Cover the example. Say or write a different sentence with both words.")
 panel._record_course_print("".join(parts))
 _other_button()
 panel._button(panel.body, "Change comparison", panel.spelling_bee._show_contrasts.bind(true))
