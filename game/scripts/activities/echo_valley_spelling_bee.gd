extends RefCounted

const DictationInput = preload("res://scripts/activities/echo_valley_dictation_input.gd")
const Bank = preload("res://scripts/activities/echo_valley_bee_bank.gd")
const Families = preload("res://scripts/activities/echo_valley_word_families.gd")
const ROUND_SIZE := Bank.ROUND_SIZE
const REVIEW := "my-review"
# These three quick sets also work with the bundled recordings.
const SETS := {
 "warmup": {
  "title":"Warm-up",
  "items":[
   ["bit","I saved a little {word} of cake."], ["bug","A tiny {word} crawled on the plant."],
   ["net","The ball hit the {word}."], ["shin","The pad protects my {word}."],
   ["shop","The corner {word} sells milk."], ["shut","Please {word} the gate."],
   ["sled","We rode a {word} downhill."], ["sunset","The sky glowed at {word}."],
   ["pigpen","The farmer cleaned the {word}."], ["dishpan","We filled a {word} with soapy water."],
   ["laptop","I typed on my {word}."], ["catfish","We spotted a {word} beneath the dock."],
  ],
 },
 "vowels": {
  "title":"Vowel patterns",
  "items":[
   ["cape","The magician wore a blue {word}."], ["bite","Take a {word} of the apple."],
   ["coat","My winter {word} keeps me warm."], ["kite","The wind lifted the {word}."],
   ["train","We rode the {word} to town."], ["stain","Soap removed the {word}."],
   ["drain","The water ran down the {word}."], ["keep","We {word} our supplies dry."],
   ["teen","My brother is a {word} now."], ["show","We watched a puppet {word}."],
   ["mow","We {word} the lawn."], ["low","The plane flew {word} over the field."],
  ],
 },
 "longer": {
  "title":"Longer words",
  "items":[
   ["backpack","My lunch is in my {word}."], ["unbending","She is {word} the paper clip."],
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
var letter_hint := ""
var viewed_level := ""

func _bank() -> Bank:
 return panel.journal.bee_bank

func _title(id: String) -> String:
 if id == REVIEW:
  return "My review words"
 return SETS[id].title if SETS.has(id) else _bank().title(id)

func _choice(id: String, text: String, action: Callable) -> Button:
 var best: int = panel.journal.spelling_bee_best.get(id, -1)
 if best >= 0:
  text += " · Best %d / %d" % [best, ROUND_SIZE]
 return panel._button(panel.body, text, action)

func show_menu() -> void:
 if player_journal != panel.journal:
  player_journal = panel.journal
  items.clear()
  answers.clear()
  viewed_level = ""
 panel._begin_screen("spelling_bee", "", true)
 panel._label(panel.body, "Start a quick round or choose a skill, from first words to advanced spelling.", 21)
 panel._label(panel.body, "%d words. Type or use the controller alphabet. Review spellings at the end." % ROUND_SIZE)
 var first: Button = panel._button(panel.body, "Start round", _start_auto)
 if not items.is_empty() and answers.size() < items.size():
  first = panel._button(panel.body, "Resume round · " + _title(set_id), _show_word)
 panel._button(panel.body, "Choose a level or skill", show_levels)
 if not _bank().review.is_empty() and not (set_id == REVIEW and answers.size() < items.size()):
  _review_button()
 first.grab_focus()

func _review_button() -> Button:
 var total := _bank().review.size()
 var label := "Review my words · %d of %d" % [mini(total, ROUND_SIZE), total]
 return panel._button(panel.body, label, _start.bind(REVIEW))

func _start_auto() -> void:
 _start("longer" if int(panel.journal.spelling_bee_best.get("vowels", 0)) >= ROUND_SIZE else "vowels")

func show_levels() -> void:
 panel._begin_screen("bee_levels", "Spelling Bee  /  Choose a level")
 panel.back_button.text = "Spelling Bee"
 var first: Button
 panel._label(panel.body, "Quick rounds · recorded words")
 for id: String in SETS:
  var choice := _choice(id, _title(id), _start.bind(id))
  if first == null:
   first = choice
 if _bank().load_bank():
  panel._label(panel.body, "Skill library · Choose a level, then mix eight skills or practice just one. Use the sentence and letter hint if speech is unavailable.")
  for level: Dictionary in _bank().levels.values():
   var button: Button = panel._button(panel.body, level.title + " · " + level.band, _show_skills.bind(level.id))
   if viewed_level == level.id:
    first = button
 else:
  panel._label(panel.body, "The skill library could not be opened. Quick rounds are still available.")
 first.grab_focus()

func _show_skills(id: String) -> void:
 viewed_level = id
 var level: Dictionary = _bank().levels[id]
 panel._begin_screen("bee_skills", "Spelling Bee  /  " + level.title)
 panel.back_button.text = "Choose a level"
 panel._label(panel.body, level.band + " · Choose any skill. Each mixed round includes one word from each skill.")
 var selected := _choice(id, "Mix all eight skills", _start.bind(id))
 for skill: Dictionary in level.skills:
  var button := _choice(skill.id, skill.title, _start.bind(skill.id))
  if set_id == skill.id:
   selected = button
 selected.grab_focus()

func _start(id: String) -> void:
 if id == REVIEW:
  items = _bank().review_round(SETS)
  if items.is_empty():
   show_menu()
   return
 elif SETS.has(id):
  var pool: Array = SETS[id].items.duplicate()
  pool.shuffle()
  items = pool.slice(0, ROUND_SIZE)
 else:
  items = _bank().draw(id)
  if items.size() != ROUND_SIZE:
   show_levels()
   return
 set_id = id
 answers.clear()
 draft = ""
 letter_hint = ""
 sentence_shown = not SETS.has(id)
 _show_word()

func pause_round() -> void:
 draft = panel.dictation_input.entry.text
 show_menu()

func _show_word() -> void:
 var skill_round := not SETS.has(set_id)
 panel._begin_screen("bee_prompt", "Spelling Bee  /  " + _title(set_id))
 panel.back_button.text = "Pause round"
 panel._label(panel.body, "Word %d of %d" % [answers.size() + 1, items.size()], 28, panel.GOLD)
 if set_id == REVIEW:
  panel._label(panel.body, "Spell it without a letter hint to take it off your list. Finish the round to save changes.")
 var row: HBoxContainer = panel._row(panel.body)
 var item: Array = items[answers.size()]
 panel.listen = panel._button(row, "Hear word  ·  F6 / Y", _hear_word.bind(item[0]))
 var sentence: Label = panel._label(panel.body, str(item[1]).replace("{word}", "____"), 22)
 sentence.visible = sentence_shown
 panel._button(row, "Use in a sentence", _hear_sentence.bind(item, sentence))
 if skill_round:
  if letter_hint.is_empty():
   panel._button(panel.body, "Show shuffled letters · practice only", _show_hint)
  else:
   panel._label(panel.body, letter_hint, 23, panel.MINT)
  if set_id == REVIEW:
   panel._record_course_print(sentence.text)
  elif _bank().recent.is_empty() or _bank().recent.back() != item[0]:
   _bank().remember(item[0])
   panel.journal.course.record_exposure(sentence.text)
   panel._save_progress()
 panel.dictation_input = DictationInput.new()
 panel.dictation_input.submit_label = "Submit spelling"
 panel.dictation_input.allow_apostrophe = skill_round
 panel.dictation_input.submitted.connect(_answer)
 panel.body.add_child(panel.dictation_input)
 panel.dictation_input.entry.text = draft
 panel.dictation_input._refresh()
 panel._button(panel.body, "Skip word", _answer.bind(""))
 panel._play(item[0])

func _show_hint() -> void:
 if panel.mode != "bee_prompt" or not letter_hint.is_empty():
  return
 var word: String = items[answers.size()][0]
 letter_hint = "   ".join(Families.shuffled_letters(word))
 draft = panel.dictation_input.entry.text
 _show_word()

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
 answers.append({"word":expected,"entered":text,"correct":text == expected,"helped":not letter_hint.is_empty()})
 draft = ""
 letter_hint = ""
 sentence_shown = not SETS.has(set_id)
 if answers.size() == items.size():
  _finish()
 else:
  _show_word()

func _finish() -> void:
 var score := answers.filter(func(answer: Dictionary) -> bool: return answer.correct).size()
 var supported := answers.any(func(answer: Dictionary) -> bool: return answer.helped)
 # A quick round can be the first activity in this session.
 _bank().load_bank()
 _bank().finish_round(answers)
 if not supported and set_id != REVIEW:
  panel.journal.spelling_bee_best[set_id] = maxi(score, panel.journal.spelling_bee_best.get(set_id, 0))
 panel._begin_screen("bee_results", "Spelling Bee  /  Results")
 panel.back_button.text = "Spelling Bee"
 panel._label(panel.body, "%s · %d of %d correct" % [_title(set_id), score, items.size()], 28, panel.GOLD)
 if set_id == REVIEW:
  var remaining := _bank().review.size()
  var note := "Your review list is clear." if remaining == 0 else "Still on your review list · %d" % remaining
  panel._label(panel.body, note + " Review rounds leave personal bests unchanged.")
 elif supported:
  panel._label(panel.body, "You used a letter hint. This practice round leaves your personal best unchanged.")
 if set_id != REVIEW and not _bank().review.is_empty():
  panel._label(panel.body, "Missed, skipped and letter-assisted words go on your review list.")
 var reviewed_words := PackedStringArray()
 var missed := {}
 var compared := {}
 for answer: Dictionary in answers:
  reviewed_words.append(answer.word)
  if answer.correct:
   var mark := "Correct with letter hint" if answer.helped else "Correct"
   panel._label(panel.body, "%s · %s" % [answer.word, mark], 20, panel.MINT)
  elif answer.entered.is_empty():
   panel._label(panel.body, "%s · Skipped" % answer.word, 20)
  else:
   panel._label(panel.body, "%s · You entered %s" % [answer.word, answer.entered], 20)
  if answer.correct and not answer.helped:
   continue
  if _bank().partners.has(answer.word) and not compared.has(answer.word):
   var partner: String = _bank().partners[answer.word]
   compared[partner] = true
   var contrast := PackedStringArray()
   for word: String in [answer.word, partner]:
    var sentence: String = _bank().prompts[word][1].replace("{word}", word)
    contrast.append(word + " · " + sentence)
    reviewed_words.append(sentence)
   panel._label(panel.body, "\n".join(contrast), 18, panel.GOLD)
  if _bank().by_word.has(answer.word):
   var skill: Dictionary = _bank().by_word[answer.word]
   if not missed.has(skill.id):
    missed[skill.id] = skill
    panel._label(panel.body, skill.title + " · " + skill.tip, 17)
 panel._record_course_print(" ".join(reviewed_words))
 panel._save_progress()
 var row: HBoxContainer = panel._row(panel.body)
 if set_id != REVIEW:
  panel._button(row, "New round", _start_auto if SETS.has(set_id) else _start.bind(set_id)).grab_focus()
 elif _bank().review.is_empty():
  panel._button(row, "Return to Spelling Bee", show_menu).grab_focus()
 panel._button(row, "Choose a level", show_levels)
 if not _bank().review.is_empty():
  var retry := _review_button()
  if set_id == REVIEW:
   retry.grab_focus()
 for skill: Dictionary in missed.values():
  if skill.id != set_id:
   panel._button(panel.body, "Practice · " + skill.title, _start.bind(skill.id))
