extends RefCounted

const DictationInput = preload("res://scripts/activities/echo_valley_dictation_input.gd")
const Bank = preload("res://scripts/activities/echo_valley_bee_bank.gd")
const Sentences = preload("res://scripts/activities/echo_valley_bee_sentences.gd")
const Lessons = preload("res://scripts/activities/echo_valley_bee_lessons.gd")
const Checks = preload("res://scripts/activities/echo_valley_bee_checks.gd")
const Families = preload("res://scripts/activities/echo_valley_word_families.gd")
const ROUND_SIZE := Bank.ROUND_SIZE
const REVIEW := "my-review"
const FOLLOWUP := "due-words"
const RELATED := "related-words"
const PATTERN := "pattern-round"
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
var pattern_level := ""
var active_contrast := {}
var original_drill_word := ""
var sentences := Sentences.new()
var lessons := Lessons.new()
var checks := Checks.new()
var adaptive_round := false
var paused_adaptive := {}

func _bank() -> Bank:
 return panel.journal.bee_bank

func _in_review() -> bool:
 return set_id == REVIEW or set_id == FOLLOWUP

func _side_practice(id: String) -> bool:
 return id in [REVIEW, FOLLOWUP, RELATED, PATTERN]

func _side_practice_pending(now: int) -> Dictionary:
 if not _side_practice(set_id):
  return {}
 return pending_practice_words(now)

func pending_practice_words(now: int) -> Dictionary:
 var pending := _bank().pending_review_words(now)
 var paused: Dictionary = panel.journal.spelling_bee_round
 if not paused.is_empty():
  for word: String in paused.words.slice(paused.marks.size()):
   pending[word] = true
 return pending

func _title(id: String) -> String:
 if id == REVIEW:
  return "My review words"
 if id == FOLLOWUP:
  return "Spaced review"
 if id == RELATED:
  return "Related words"
 if id == PATTERN:
  return "Four-word practice" if active_contrast.is_empty() else "Mixed patterns"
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
  active_contrast = {}
  original_drill_word = ""
  sentences = Sentences.new()
  lessons = Lessons.new()
  checks = Checks.new()
  adaptive_round = false
  paused_adaptive.clear()
  _restore_adaptive_round()
 panel._begin_screen("spelling_bee", "", true)
 panel._label(panel.body, "Finish a round to adjust the next level, or choose a skill to practice.", 21)
 panel._label(panel.body, "Up to %d words. Type or use the controller alphabet. Review spellings at the end." % ROUND_SIZE)
 var first: Button
 if not adaptive_round and not panel.journal.spelling_bee_round.is_empty():
  first = add_adaptive_return()
 else:
  var level := _adaptive_level()
  var play := "Start round" if level.is_empty() else "Start round · " + _title(level)
  first = panel._button(panel.body, play, _start_auto)
 if not items.is_empty() and answers.size() < items.size():
  first = panel._button(panel.body, "Resume round · " + _title(set_id), _show_word)
 panel._button(panel.body, "Choose a level or skill", show_levels)
 if not _bank().levels.is_empty():
  var last := checks.practice.last_pattern(panel)
  if not last.is_empty():
   panel._button(panel.body, "Last practice · " + last, checks.practice.open.bind(panel, last))
  panel._button(panel.body, "Find a starting point · helper", checks.find_start.bind(panel))
  panel._button(panel.body, "My pattern plan · helper", checks.show_plan.bind(panel))
 if not _bank().review.is_empty() and not (set_id == REVIEW and answers.size() < items.size()):
  _review_button()
 if not (set_id == FOLLOWUP and answers.size() < items.size()):
  _followup_choice()
 first.grab_focus()

func _followup_choice() -> void:
 var pending := _bank().followups
 if pending.is_empty():
  return
 var now: int = panel._now()
 var total := _bank().due_words(now).size()
 if total > 0:
  var label := "Review due words · %d of %d" % [mini(total, ROUND_SIZE), total]
  panel._button(panel.body, label, _start.bind(FOLLOWUP))
  return
 var soonest: int = pending.values()[0].due
 for entry: Dictionary in pending.values():
  soonest = mini(soonest, entry.due)
 var hours := ceili((soonest - now) / 3600.0)
 var wait := "within an hour" if hours == 1 else "in about %d hours" % hours
 if hours >= 24:
  var days := ceili(hours / 24.0)
  wait = "in about a day" if days == 1 else "in about %d days" % days
 panel._label(panel.body, "Next spelling review %s · %d scheduled" % [wait, pending.size()])

func _review_button() -> Button:
 var total := _bank().review.size()
 var label := "Review my words · %d of %d" % [mini(total, ROUND_SIZE), total]
 return panel._button(panel.body, label, _start.bind(REVIEW))

func _adaptive_level() -> String:
 return _bank().adaptive_level(panel.journal.spelling_bee_level)

func _start_auto() -> void:
 var level := _adaptive_level()
 if level.is_empty():
  _start("vowels")
 else:
  _start(level, [], true)

func add_adaptive_return() -> Button:
 var saved: Dictionary = panel.journal.spelling_bee_round
 if not saved.is_empty():
  return panel._button(panel.body, "Resume adaptive · " + _title(saved.level), _continue_adaptive)
 var level := _adaptive_level()
 if level.is_empty():
  return null
 var label := "Start adaptive · " if panel.journal.spelling_bee_level.is_empty() else "Continue adaptive · "
 return panel._button(panel.body, label + _title(level), _continue_adaptive)

func _continue_adaptive() -> void:
 var saved: Dictionary = panel.journal.spelling_bee_round
 if saved.is_empty():
  _start_auto()
  return
 if player_journal != panel.journal:
  paused_adaptive.clear()
 if player_journal != panel.journal or not adaptive_round or set_id != saved.level \
   or items.size() != ROUND_SIZE or answers.size() != saved.marks.size():
  player_journal = panel.journal
  items.clear()
  answers.clear()
  _restore_adaptive_round()
 _show_word()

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
 if lessons.load_cards(panel):
  panel._button(panel.body, "Pattern lessons · study and spell", lessons.browse)
  panel._button(panel.body, "More practice · short sets", checks.practice.open.bind(panel))
  panel._button(panel.body, "Pattern checks · helper", checks.browse.bind(panel))
 var patterns: Button = panel._button(panel.body, "Choose a pattern · four words", _show_patterns)
 if set_id == PATTERN:
  selected = patterns
 if not level.get("contrasts", []).is_empty():
  var mixed: Button = panel._button(panel.body, "Mix two patterns · four words", _show_contrasts)
  panel._button(panel.body, "Sentence practice · two blanks", _show_contrasts.bind(true))
  if set_id == PATTERN and not active_contrast.is_empty():
   selected = mixed
 if id in Bank.ADAPTIVE_LEVELS:
  panel._button(panel.body, "Start adaptive here", _start.bind(id, [], true))
 for skill: Dictionary in level.skills:
  var button := _choice(skill.id, skill.title, _start.bind(skill.id))
  if set_id == skill.id:
   selected = button
 selected.grab_focus()

func _show_patterns() -> void:
 var level: Dictionary = _bank().levels[viewed_level]
 panel._begin_screen("bee_patterns", "Spelling Bee  /  " + level.title)
 panel.back_button.text = "Choose a skill"
 panel._label(panel.body, "Choose one pattern for four words. This practice keeps your level and best scores unchanged.")
 var selected: Button
 for skill: Dictionary in level.skills:
  panel._label(panel.body, skill.title, 20, panel.GOLD)
  for group: Dictionary in skill.get("patterns", []):
   var button: Button = panel._button(panel.body, group.title, _start_pattern.bind(group))
   if selected == null or (set_id == PATTERN and not items.is_empty() and items[0][0] in group.words):
    selected = button
 if selected != null:
  selected.grab_focus()

func _start_pattern(group: Dictionary, original_word := "") -> void:
 var rows := _bank().draw_pattern(group, Bank.PATTERN_SIZE, _drill_exclusions(original_word))
 _start_pattern_round(viewed_level, rows, {}, original_word)

func _drill_exclusions(original_word: String) -> Dictionary:
 if original_word.is_empty():
  return {}
 var blocked := _side_practice_pending(panel._now())
 blocked.merge(_bank().followups)
 blocked[original_word] = true
 return blocked

func _show_contrasts(for_sentences := false) -> void:
 var level: Dictionary = _bank().levels[viewed_level]
 var title := "Sentence practice" if for_sentences else "Mix two patterns"
 panel._begin_screen("bee_patterns", "Spelling Bee  /  " + title)
 panel.back_button.text = "Choose a skill"
 if for_sentences:
  panel._label(panel.body, "Choose a comparison. Try sentence A now and sentence B on another visit.")
 else:
  panel._label(panel.body, "Spell four words in mixed order. Compare the patterns after the last word. Your level and best scores stay the same.")
 var selected: Button
 for entry: Dictionary in level.contrasts:
  var action := sentences.open.bind(panel, entry) if for_sentences else _start_contrast.bind(entry)
  var button: Button = panel._button(panel.body, entry.title, action)
  if selected == null or entry == (sentences.entry if for_sentences else active_contrast):
   selected = button
 selected.grab_focus()

func _start_contrast(entry: Dictionary, original_word := "") -> void:
 var rows := _bank().draw_contrast(entry, _drill_exclusions(original_word))
 _start_pattern_round(viewed_level, rows, entry, original_word)

func _start_pattern_round(level: String, rows: Array, contrast: Dictionary, original_word: String) -> void:
 if rows.size() != Bank.PATTERN_SIZE:
  panel.footer.text = "There aren't enough available examples for four more words."
  return
 pattern_level = level
 active_contrast = contrast
 original_drill_word = original_word
 _start(PATTERN, rows)

func _retry_original(word: String) -> void:
 if word not in _bank().review:
  return
 var rows := _bank().review_round(SETS, [word])
 if not rows.is_empty():
  _start(REVIEW, rows)

func _pattern_feedback(printed: PackedStringArray, pending: Dictionary) -> void:
 if active_contrast.is_empty():
  var focus: Dictionary = _bank().patterns[items[0][0]]
  var title := Bank.cover_spellings(focus.title, pending)
  var writing := Bank.cover_spellings(focus.write, pending)
  panel._label(panel.body, title, 21, panel.MINT)
  panel._label(panel.body, writing, 18)
  printed.append_array([title, writing])
  return
 for anchor: String in active_contrast.anchors:
  var group: Dictionary = _bank().patterns[anchor]
  var words := PackedStringArray()
  var independent := 0
  for answer: Dictionary in answers:
   if answer.word in group.words:
    words.append(answer.word)
    if answer.correct and not answer.helped:
     independent += 1
  var title := Bank.cover_spellings(group.title, pending)
  var line := "%s · %s · %d of %d without hints" % [title, ", ".join(words), independent, words.size()]
  panel._label(panel.body, line, 19, panel.MINT)
  printed.append(line)
 var model := Bank.cover_spellings(active_contrast.model, pending)
 var explanation := Bank.cover_spellings(active_contrast.explain, pending)
 panel._label(panel.body, model, 20, panel.GOLD)
 panel._label(panel.body, explanation, 18)
 printed.append_array([model, explanation])

func _pattern_actions(row: HBoxContainer) -> void:
 # Restore the original level after browsing while paused.
 viewed_level = pattern_level
 if not active_contrast.is_empty():
  panel._button(row, "Next four words", _start_contrast.bind(active_contrast, original_drill_word)).grab_focus()
  panel._button(row, "Change comparison", _show_contrasts)
  panel._button(panel.body, "Sentence practice · two blanks", sentences.open.bind(panel, active_contrast))
  for anchor: String in active_contrast.anchors:
   var group: Dictionary = _bank().patterns[anchor]
   panel._button(panel.body, "Practice only · " + group.title, _start_pattern.bind(group, original_drill_word))
  return
 var focus: Dictionary = _bank().patterns[items[0][0]]
 panel._button(row, "Next four words", _start_pattern.bind(focus, original_drill_word)).grab_focus()
 panel._button(row, "Change pattern", _show_patterns)
 for entry: Dictionary in _bank().levels[pattern_level].get("contrasts", []):
  if entry.anchors[0] in focus.words or entry.anchors[1] in focus.words:
   panel._button(panel.body, "Mix · " + entry.title, _start_contrast.bind(entry, original_drill_word))

func _start(id: String, practice_rows: Array = [], adaptive := false) -> void:
 if id in [RELATED, PATTERN]:
  if practice_rows.is_empty():
   return
  items = practice_rows
 elif id == REVIEW or id == FOLLOWUP:
  var review_items := practice_rows
  if review_items.is_empty():
   var targets := _bank().review if id == REVIEW else _bank().due_words(panel._now())
   review_items = _bank().review_round(SETS, targets)
  if review_items.is_empty():
   show_menu()
   return
  items = review_items
 elif SETS.has(id):
  var pool: Array = SETS[id].items.duplicate()
  pool.shuffle()
  items = pool.slice(0, ROUND_SIZE)
 else:
  items = _bank().draw(id)
  if items.size() != ROUND_SIZE:
   show_levels()
   return
  if adaptive:
   items = _bank().focus_adaptive_round(items)
 if not _side_practice(id):
  paused_adaptive.clear()
 if id != PATTERN:
  original_drill_word = ""
 set_id = id
 adaptive_round = adaptive
 answers.clear()
 draft = ""
 letter_hint = ""
 sentence_shown = not SETS.has(id)
 _show_word()

func pause_round() -> void:
 draft = panel.dictation_input.entry.text
 if adaptive_round:
  # The checkpoint omits typed text. Keep it only in this play session.
  paused_adaptive = {"round":panel.journal.spelling_bee_round, "answers":answers.duplicate(true),
   "draft":draft, "hint":letter_hint}
 show_menu()

func _restore_adaptive_round() -> void:
 var saved: Dictionary = panel.journal.spelling_bee_round
 if saved.is_empty():
  return
 set_id = saved.level
 adaptive_round = true
 draft = ""
 sentence_shown = true
 for word: String in saved.words:
  items.append(_bank().prompts[word])
 if paused_adaptive.get("round") == saved:
  answers.assign(paused_adaptive.answers)
  draft = paused_adaptive.draft
  letter_hint = paused_adaptive.hint
  paused_adaptive.clear()
  return
 for mark: Dictionary in saved.marks:
  var answer := mark.duplicate()
  answer.word = items[answers.size()][0]
  answer.entered = ""
  answers.append(answer)
 var current_word: String = items[answers.size()][0]
 letter_hint = "   ".join(Families.shuffled_letters(current_word)) if saved.hinted else ""

func _checkpoint_adaptive_round() -> bool:
 if _side_practice(set_id):
  return false
 var saved := {}
 if adaptive_round:
  var words := items.map(func(row: Array) -> String: return row[0])
  var marks := answers.map(func(answer: Dictionary) -> Dictionary:
   return {"attempted":answer.attempted, "correct":answer.correct, "helped":answer.helped, "at":answer.at})
  saved = {"level":set_id, "words":words, "marks":marks, "hinted":not letter_hint.is_empty()}
 if panel.journal.spelling_bee_round == saved:
  return false
 panel.journal.spelling_bee_round = saved
 return true

func _show_word() -> void:
 var skill_round := not SETS.has(set_id)
 var pending := _side_practice_pending(panel._now())
 for prompt: Array in items:
  pending[prompt[0]] = true
 # A heading such as "Scope and phon" could include the answer.
 var heading := "Spelling Bee  /  " + _title(set_id)
 if set_id == REVIEW:
  heading = "Spelling  /  Retry"
 elif set_id == FOLLOWUP:
  heading = "Spelling  /  Follow-up"
 elif Bank.cover_spellings(heading, pending) != heading:
  heading = "Spelling  /  Practice"
 panel._begin_screen("bee_prompt", heading)
 panel.back_button.text = "Round menu"
 panel.footer.text = "Arrows / D-pad · Move     Enter / A · Select     Esc / B · Back"
 panel._label(panel.body, "Word %d / %d" % [answers.size() + 1, items.size()], 28, panel.GOLD)
 if set_id == REVIEW:
  panel._label(panel.body, "Spell independently. A hint keeps the word on the retry list.")
 elif set_id == FOLLOWUP:
  panel._label(panel.body, "Try a fresh sentence. Missed items go back on the retry list.")
 elif set_id == RELATED:
  panel._label(panel.body, "Try a fresh example. Discuss both spellings at the end.")
 var row: HBoxContainer = panel._row(panel.body)
 var item: Array = items[answers.size()]
 panel.listen = panel._button(row, "Hear word  ·  F6 / Y", _hear_word.bind(item[0]))
 var clue := str(item[1]).replace("{word}", "____")
 var printed := Bank.cover_spellings(clue, pending)
 var sentence: Label = panel._label(panel.body, printed, 22)
 sentence.visible = sentence_shown
 if printed != clue:
  panel._label(panel.body, "Spell the missing word. The … hides other answers.", 17)
 panel._button(row, "Use in a sentence", _hear_sentence.bind(item, sentence))
 var needs_save := _checkpoint_adaptive_round()
 if skill_round:
  if letter_hint.is_empty():
   panel._button(panel.body, "Reveal shuffled letters · practice only", _show_hint)
  else:
   panel._label(panel.body, letter_hint, 23, panel.MINT)
  if _in_review():
   needs_save = panel.journal.course.record_exposure(sentence.text) or needs_save
  elif _bank().recent.is_empty() or _bank().recent.back() != item[0]:
   _bank().remember(item[0])
   panel.journal.course.record_exposure(sentence.text)
   needs_save = true
 if needs_save:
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
 answers.append({"word":expected,"entered":text,"attempted":not text.is_empty(),"correct":text == expected,
  "helped":not letter_hint.is_empty(),"at":panel._now()})
 draft = ""
 letter_hint = ""
 sentence_shown = not SETS.has(set_id)
 if answers.size() == items.size():
  _finish()
 else:
  _show_word()

func _hear_result_sentence(text: String, caption: Label) -> void:
 if caption != null and not caption.visible:
  caption.show()
  panel._record_course_print(caption.text)
 panel._speak_reference(text, "")

func _adaptive_result_controls(result: Dictionary) -> Button:
 var detail := "Keep practicing at this level."
 if result.step > 0:
  detail = "Keep practicing at the highest level." if result.level == set_id else "Try the next level."
 elif result.step < 0:
  detail = "Keep practicing at the first level." if result.level == set_id else "The next round uses simpler spelling patterns."
 elif result.attempted < Bank.ADAPTIVE_MIN_ATTEMPTS:
  detail = "Try at least %d words to help choose the next level." % Bank.ADAPTIVE_MIN_ATTEMPTS
 panel._label(panel.body, "%d correct without hints · %d attempted. %s" % [result.unaided, result.attempted, detail])
 return panel._button(panel.body, "Next round · " + _title(result.level), _start_auto)

func _finish() -> void:
 var score := answers.filter(func(answer: Dictionary) -> bool: return answer.correct).size()
 var supported := answers.any(func(answer: Dictionary) -> bool: return answer.helped)
 # A quick round can be the first activity in this session.
 _bank().load_bank()
 var now: int = panel._now()
 _bank().finish_round(answers, now)
 # Give feedback on this batch, even for misses that just rejoined the queue.
 # Keep untried answers covered in corrections, comparisons and replay captions.
 var pending := _side_practice_pending(now)
 for answer in answers:
  pending.erase(answer.word)
 if not supported and not _in_review() and set_id not in [RELATED, PATTERN]:
  panel.journal.spelling_bee_best[set_id] = maxi(score, panel.journal.spelling_bee_best.get(set_id, 0))
 var adjustment := {}
 if adaptive_round:
  adjustment = Bank.adaptive_result(set_id, answers)
  panel.journal.spelling_bee_level = adjustment.level
  panel.journal.spelling_bee_round.clear()
  paused_adaptive.clear()
 panel._begin_screen("bee_results", "Spelling Bee  /  Results")
 panel.back_button.text = "Spelling Bee"
 panel._label(panel.body, "%s · %d of %d correct" % [_title(set_id), score, items.size()], 28, panel.GOLD)
 var next_round: Button
 var pattern_row: HBoxContainer
 var original_retry: Button
 if adaptive_round:
  next_round = _adaptive_result_controls(adjustment)
 elif _side_practice(set_id):
  next_round = add_adaptive_return()
  if set_id == PATTERN:
   if original_drill_word in _bank().review:
    original_retry = panel._button(panel.body, "Retry original word", _retry_original.bind(original_drill_word))
   pattern_row = panel._row(panel.body)
 var practice_position: int = panel.body.get_child_count()
 if _in_review():
  var remaining := _bank().review.size()
  var note := "No immediate retries." if remaining == 0 else "Still on your review list · %d" % remaining
  panel._label(panel.body, note + " Review rounds leave personal bests unchanged.")
 elif set_id == RELATED:
  var independent := answers.filter(func(a: Dictionary) -> bool: return a.correct and not a.helped).size()
  panel._label(panel.body, "%d of %d without a letter hint. Compare each pair, then try the writing idea on paper. Personal bests stay the same." % [independent, items.size()])
 elif supported:
  panel._label(panel.body, "You used a letter hint. This practice round leaves your personal best unchanged.")
 if not _in_review() and not _bank().review.is_empty():
  panel._label(panel.body, "Missed, skipped and letter-assisted words go on your review list.")
 var reviewed_words := PackedStringArray()
 var practice_notes := PackedStringArray()
 if set_id == PATTERN:
  _pattern_feedback(reviewed_words, pending)
 var practice := {}
 var missed := {}
 var compared := {}
 var presented := {}
 for item: Array in items:
  presented[item[0]] = item
 for answer: Dictionary in answers:
  reviewed_words.append(answer.word)
  if _in_review() and _bank().by_word.has(answer.word):
   var topic: Dictionary = _bank().by_word[answer.word]
   practice[topic.id] = topic
  if answer.correct:
   var mark := "Correct with letter hint" if answer.helped else "Correct"
   panel._label(panel.body, "%s · %s" % [answer.word, mark], 20, panel.MINT)
  elif not answer.attempted:
   panel._label(panel.body, "%s · Skipped" % answer.word, 20)
  elif answer.entered.is_empty():
   panel._label(panel.body, "%s · Needs practice" % answer.word, 20)
  else:
   panel._label(panel.body, "%s · You entered %s" % [answer.word, answer.entered], 20)
  if set_id == RELATED:
   var related: Array = presented[answer.word]
   var group: Dictionary = _bank().patterns[related[2]]
   var example: String = related[1].replace("{word}", answer.word)
   var comparison := "%s → %s · %s" % [related[2], answer.word, group.title]
   panel._label(panel.body, comparison + "\n" + example, 18, panel.GOLD)
   panel._label(panel.body, group.write, 17)
   reviewed_words.append_array([comparison, example, group.write])
  if answer.correct and not answer.helped:
   continue
  if _bank().partners.has(answer.word) and not compared.has(answer.word):
   var partner: String = _bank().partners[answer.word]
   compared[partner] = true
   var contrast := PackedStringArray()
   for word: String in [answer.word, partner]:
    if pending.has(word):
     continue
    var prompt: Array = presented.get(word, _bank().prompts[word])
    var sentence := Bank.cover_spellings(prompt[1].replace("{word}", word), pending)
    contrast.append(word + " · " + sentence)
    reviewed_words.append(sentence)
   panel._label(panel.body, "\n".join(contrast), 18, panel.GOLD)
  elif set_id == FOLLOWUP and not _bank().partners.has(answer.word):
   var correction := Bank.cover_spellings(presented[answer.word][1].replace("{word}", answer.word), pending)
   reviewed_words.append(correction)
   panel._label(panel.body, correction, 18, panel.GOLD)
  var context: String = presented[answer.word][1].replace("{word}", answer.word)
  var printed := Bank.cover_spellings(context, pending)
  var audio_row: HBoxContainer = panel._row(panel.body)
  panel._button(audio_row, "Hear " + answer.word, Callable(panel, "_play").bind(answer.word))
  var caption: Label
  if not reviewed_words.has(printed):
   caption = panel._label(panel.body, printed, 18)
   caption.hide()
  panel._button(audio_row, "Hear in a sentence", _hear_result_sentence.bind(context, caption))
  if _bank().by_word.has(answer.word):
   var skill: Dictionary = _bank().by_word[answer.word]
   if not missed.has(skill.id):
    missed[skill.id] = skill
    practice[skill.id] = skill
    panel._label(panel.body, Bank.cover_spellings(skill.title + " · " + skill.tip, pending), 17)
    practice_notes.append(skill.tip)
 if set_id not in [RELATED, PATTERN]:
  practice_notes.append_array(reviewed_words)
  if _in_review():
   for item: Array in items:
    practice_notes.append(item[1].replace("{word}", " "))
  var suggestion := _bank().suggested_practice(answers, " ".join(practice_notes), pending)
  if not suggestion.is_empty():
   var contrast: Dictionary = suggestion.get("contrast", {})
   var label := "Practice pattern · " if contrast.is_empty() else "Practice comparison · "
   var action := _start_pattern_round.bind(suggestion.level, suggestion.rows, contrast, suggestion.word)
   var shortcut: Button = panel._button(panel.body, label + Bank.cover_spellings(suggestion.title, pending), action)
   panel.body.move_child(shortcut, practice_position)
 lessons.suggest(panel, practice_position)
 panel._record_course_print(" ".join(reviewed_words))
 panel._save_progress()
 var row: HBoxContainer = pattern_row if pattern_row != null else panel._row(panel.body)
 if adaptive_round:
  next_round.grab_focus()
 elif set_id == PATTERN:
  _pattern_actions(row)
  if original_retry != null:
   original_retry.grab_focus()
 elif not _in_review() and set_id != RELATED:
  panel._button(row, "New round", _start.bind(set_id)).grab_focus()
 elif _bank().review.is_empty():
  panel._button(row, "Return to Spelling Bee", show_menu).grab_focus()
 panel._button(row, "Choose a level", show_levels)
 if not _bank().review.is_empty():
  var retry := _review_button()
  if _in_review() or set_id == RELATED:
   retry.grab_focus()
 if (_in_review() or set_id == RELATED) and next_round != null and not panel.journal.spelling_bee_round.is_empty():
  next_round.grab_focus()
 _followup_choice()
 if _in_review():
  var visible := reviewed_words.duplicate()
  for item: Array in items:
   visible.append(item[1].replace("{word}", " "))
  for answer: Dictionary in answers:
   visible.append(answer.entered)
  for skill: Dictionary in missed.values():
   visible.append(skill.title + " " + skill.tip)
  var next := _bank().related_round(answers, " ".join(visible))
  if not next.is_empty():
   panel._button(panel.body, "Try related words · %d" % next.size(), _start.bind(RELATED, next))
 for skill: Dictionary in practice.values():
  if skill.id != set_id:
   panel._button(panel.body, "Practice · " + Bank.cover_spellings(skill.title, pending), _start.bind(skill.id))
