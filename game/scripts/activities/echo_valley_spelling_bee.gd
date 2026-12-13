extends RefCounted

const DictationInput = preload("res://scripts/activities/echo_valley_dictation_input.gd")
const ROUND_SIZE := 8
const SETS := {
 "warmup": {
  "title":"Warm-up",
  "items":[
   ["cat","The {word} slept on the step."], ["bed","I made my {word} before breakfast."],
   ["pin","She used a {word} to hold the paper."], ["log","A beetle crawled under the {word}."],
   ["sun","The {word} warmed the garden."], ["frog","A {word} jumped into the pond."],
   ["clap","We {word} when the show ends."], ["spin","The wheels {word} on the path."],
   ["stamp","Put a {word} on the envelope."], ["crisp","It was a {word} autumn morning."],
   ["plant","We grew a bean {word}."], ["blend","We will {word} the colors together."],
  ],
 },
 "vowels": {
  "title":"Vowel patterns",
  "items":[
   ["cape","The magician wore a blue {word}."], ["bite","Take a {word} of the apple."],
   ["hope","I {word} the sky clears soon."], ["kite","The wind lifted the {word}."],
   ["rain","The {word} filled the puddles."], ["paint","We will {word} the bench red."],
   ["drain","The water ran down the {word}."], ["leaf","A {word} floated on the pond."],
   ["beak","The bird carried a seed in its {word}."], ["seed","We buried the {word} in the soil."],
   ["boat","We took the {word} across the lake."], ["snow","Fresh {word} covered the trail."],
  ],
 },
 "longer": {
  "title":"Longer words",
  "items":[
   ["backpack","My lunch is in my {word}."], ["catfish","We spotted a {word} beneath the dock."],
   ["handshake","They greeted each other with a {word}."], ["landslide","A {word} blocked the road."],
   ["pancake","I flipped the {word} in the pan."], ["tadpole","The {word} had a long tail."],
   ["unlocking","She is {word} the gate with a key."], ["unpacking","We are {word} our bags after the trip."],
   ["rechecking","He is {word} the numbers before he sends the report."], ["refilling","I am {word} my water bottle."],
   ["repacking","She is {word} the box after removing the broken lamp."], ["retelling","They are {word} the story in their own words."],
  ],
 },
}

var panel: Control
var player_journal: RefCounted
var set_id := ""
var items: Array = []
var answers: Array[Dictionary] = []
var draft := ""
var sentence_shown := false

func show_menu() -> void:
 if player_journal != panel.journal:
  player_journal = panel.journal
  items.clear()
  answers.clear()
 panel._begin_screen("spelling_bee", "", true)
 panel._label(panel.body, "Hear the word, then type its spelling or use the controller alphabet.", 21)
 panel._label(panel.body, "%d words. Replay or skip any word. Review your spellings at the end." % ROUND_SIZE)
 var first: Button = panel._button(panel.body, "Start round", _start_auto)
 if not items.is_empty() and answers.size() < items.size():
  first = panel._button(panel.body, "Resume round · " + str(SETS[set_id].title), _show_word)
 panel._button(panel.body, "Choose a level", show_levels)
 first.grab_focus()

func _start_auto() -> void:
 _start("longer" if int(panel.journal.spelling_bee_best.get("vowels", 0)) >= ROUND_SIZE else "vowels")

func show_levels() -> void:
 panel._begin_screen("bee_levels", "Spelling Bee  /  Choose a level")
 panel.back_button.text = "Spelling Bee"
 var first: Button
 for id: String in SETS:
  var label: String = SETS[id].title
  var best: int = panel.journal.spelling_bee_best.get(id, -1)
  if best >= 0:
   label += " · Best %d / %d" % [best, ROUND_SIZE]
  var choice: Button = panel._button(panel.body, label, _start.bind(id))
  if first == null:
   first = choice
 first.grab_focus()

func _start(id: String) -> void:
 set_id = id
 var pool: Array = SETS[id].items.duplicate()
 pool.shuffle()
 items = pool.slice(0, ROUND_SIZE)
 answers.clear()
 draft = ""
 sentence_shown = false
 _show_word()

func pause_round() -> void:
 draft = panel.dictation_input.entry.text
 show_menu()

func _show_word() -> void:
 panel._begin_screen("bee_prompt", "Spelling Bee  /  " + str(SETS[set_id].title))
 panel.back_button.text = "Pause round"
 panel._label(panel.body, "Word %d of %d" % [answers.size() + 1, items.size()], 28, panel.GOLD)
 var row: HBoxContainer = panel._row(panel.body)
 var item: Array = items[answers.size()]
 panel.listen = panel._button(row, "Hear word  ·  F6 / Y", _hear_word.bind(item[0]))
 var sentence: Label = panel._label(panel.body, str(item[1]).replace("{word}", "____"), 22)
 sentence.visible = sentence_shown
 panel._button(row, "Use in a sentence", _hear_sentence.bind(item, sentence))
 panel.dictation_input = DictationInput.new()
 panel.dictation_input.submit_label = "Submit spelling"
 panel.dictation_input.submitted.connect(_answer)
 panel.body.add_child(panel.dictation_input)
 panel.dictation_input.entry.text = draft
 panel.dictation_input._refresh()
 panel._button(panel.body, "Skip word", _answer.bind(""))
 panel._play(item[0])

func _hear_word(word: String) -> void:
 panel._play(word)
 panel.dictation_input.focus_for_retry()

func _hear_sentence(item: Array, sentence: Label) -> void:
 sentence_shown = true
 sentence.show()
 # Keep the word out of the visible and accessible sentence until review.
 panel._play(item[0], str(item[1]).replace("{word}", item[0]))
 panel._record_course_print(sentence.text)
 panel.dictation_input.focus_for_retry()

func _answer(text: String) -> void:
 if panel.mode != "bee_prompt" or answers.size() >= items.size():
  return
 var expected: String = items[answers.size()][0]
 answers.append({"word":expected,"entered":text,"correct":text == expected})
 draft = ""
 sentence_shown = false
 if answers.size() == items.size():
  _finish()
 else:
  _show_word()

func _finish() -> void:
 var score := answers.filter(func(answer: Dictionary) -> bool: return answer.correct).size()
 panel.journal.spelling_bee_best[set_id] = maxi(score, panel.journal.spelling_bee_best.get(set_id, 0))
 panel._begin_screen("bee_results", "Spelling Bee  /  Results")
 panel.back_button.text = "Spelling Bee"
 panel._label(panel.body, "%s · %d of %d correct" % [SETS[set_id].title, score, items.size()], 28, panel.GOLD)
 var reviewed_words := PackedStringArray()
 for answer: Dictionary in answers:
  reviewed_words.append(answer.word)
  if answer.correct:
   panel._label(panel.body, "%s · Correct" % answer.word, 20, panel.MINT)
  elif answer.entered.is_empty():
   panel._label(panel.body, "%s · Skipped" % answer.word, 20)
  else:
   panel._label(panel.body, "%s · You entered %s" % [answer.word, answer.entered], 20)
 panel._record_course_print(" ".join(reviewed_words))
 panel._save_progress()
 var row: HBoxContainer = panel._row(panel.body)
 panel._button(row, "New round", _start_auto).grab_focus()
 panel._button(row, "Choose a level", show_levels)
