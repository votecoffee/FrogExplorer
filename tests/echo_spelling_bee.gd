extends "res://scripts/activities/echo_valley_smoke.gd"
## Headless practice check. Requires an imported copy and an unused test save.
const BeePanel = preload("res://scripts/activities/echo_valley_panel.gd")

class ListeningPanel extends "res://scripts/activities/echo_valley_panel.gd":
 var spoken := []

 func _speak_reference(text: String, fallback_word: String, _exact := false) -> bool:
  spoken = [text, fallback_word]
  return true

class ReviewPanel extends ListeningPanel:
 var recorded: Array[String] = []

 func _record_course_print(text: String) -> void:
  recorded.append(text)
  super._record_course_print(text)

func verify_review_vocabulary(bank: RefCounted) -> void:
 var masked := Journal.Bee.Bank.cover_spellings("We, WE! Weave. The pilot’s ____ is on the pilots’ map.",
  {"we":true, "pilot's":true, "pilots":true})
 check(masked == "…, …! Weave. The … ____ is on the pilots’ map.",
  "Cover repeated whole words and curly contractions without swallowing a longer word or plural possessive")
 check(Journal.Bee.Bank.cover_spellings("The pilots’ maps aren't here.", {"pilots'":true, "aren't":true}) == "The … maps … here.",
  "Cover final apostrophes and internal apostrophes as complete spellings")
 var primary := {}
 for group: Dictionary in Journal.Bee.SETS.values():
  for row: Array in group.items:
   primary[row[0]] = row[1]
 for word: String in bank.prompts:
  primary[word] = bank.prompts[word][1]
 var tokens := RegEx.create_from_string("[a-z]+(?:'[a-z]*)?")
 var count := 0
 for word: String in bank.review_sentences:
  for sentence: String in [primary[word], bank.review_sentences[word]]:
   var clue := sentence.replace("{word}", "____")
   var covered := Journal.Bee.Bank.cover_spellings(clue, primary)
   if covered.count("____") != 1 or tokens.search_all(covered.to_lower().replace("’", "'")).any(
     func(token: RegExMatch) -> bool: return primary.has(token.get_string())):
    check(false, "Exposed review spelling in the context for " + word)
    return
   count += 1
 check(count == 2 * primary.size(), "Both contexts for every possible review spelling can hide all other answers")

func verify_review_print(path: String) -> void:
 var panel := ReviewPanel.new()
 root.add_child(panel)
 var journal := Journal.new()
 journal.load_from(path)
 panel.journal = journal
 var bank := journal.bee_bank
 bank.restore_review(["research","we"], Journal.Bee.SETS, {"sky":{"step":0,"due":200}})
 check(bank.pending_review_words(199) == {"research":true,"we":true} and bank.pending_review_words(200).has("sky"),
  "Protect both queues at the due time without exposing or consuming later appointments")
 panel.open_station("spelling_bee")
 var bee = panel.spelling_bee
 click(panel, "Review my words")
 check(adaptive_feedback(panel, "… did our ____.") and not adaptive_feedback(panel, "We did our") and
  bee.items == [bank.prompts.research, bank.prompts.we], "Keep the assigned sentence and cover the second retry on screen")
 click(panel, "Use in a sentence")
 check(panel.spoken == ["We did our research.", "research"] and panel.recorded.back() == "… did our ____.",
  "Replay keeps the full context while exposure tracking gets only the printed clue")
 panel.dictation_input.entry.text = "res"
 bee.pause_round()
 click(panel, "Resume round")
 click(panel, "Reveal shuffled letters")
 check(panel.dictation_input.entry.text == "res" and adaptive_feedback(panel, "… did our ____.") and
  bank.review == ["research","we"], "Pause, resume and a letter hint retain the covered context and retry order")
 bee._answer("research")
 bee._answer("we")
 check(bank.review == ["research"] and bank.followups.we.step == 0 and bank.followups.sky.due == 200,
  "A hint keeps the exact retry and an independent answer moves to its first follow-up")
 click(panel, "Review my words")
 check(adaptive_feedback(panel, "We did our ____.") and not adaptive_feedback(panel, "… did our ____."),
  "The original sentence returns once the conflicting word is no longer pending")
 bee._answer("research")

 var queue := ["research","device","fan","mat","dig","bug","duck","sat","we","devise"]
 bank.restore_review(queue, Journal.Bee.SETS)
 bee._start(bee.REVIEW)
 check(adaptive_feedback(panel, "… did our ____.") and bee.items.size() == 8, "The ninth retry is covered in the first clue")
 for item: Array in bee.items:
  bee._answer("zz" if item[0] in ["research","device"] else item[0])
 check(bank.review == ["we","devise","research","device"] and not adaptive_feedback(panel, "devise · ") and
  adaptive_feedback(panel, "device · A compass is a useful device."), "Hold an untried comparison partner while correcting this batch")
 var replay := find_button(panel, "Hear research")
 check(replay != null and not adaptive_feedback(panel, "We did our research."), "A concealed result caption also omits the ninth answer")
 if replay != null:
  replay.get_parent().get_child(1).pressed.emit()
  check(panel.spoken == ["We did our research.", ""] and panel.recorded.back() == "… did our research." and
   adaptive_feedback(panel, "… did our research."), "A result replay reveals only the attempted spelling")

 var due := {"mat":{"step":0,"due":1}, "wipe":{"step":0,"due":3}}
 for word: String in ["sat","fan","lap","dig","bug","duck","catfish"]:
  due[word] = {"step":1,"due":2}
 bank.restore_review([], Journal.Bee.SETS, due)
 bee._start(bee.FOLLOWUP)
 check(bee.items[0] == ["mat",bank.review_sentences.mat] and adaptive_feedback(panel, "… your feet on the ____.") and
  bank.due_words(3).back() == "wipe", "Sentence B protects a ninth due word without changing the sort or interval")
 for item: Array in bee.items:
  bee._answer("" if item[0] == "mat" else item[0])
 check(adaptive_feedback(panel, "… your feet on the mat.") and not adaptive_feedback(panel, "Wipe your feet") and
  bank.review == ["mat"] and bank.due_words(3) == ["wipe"] and bank.followups.wipe == due.wipe and bank.followups.sat.step == 2,
  "Cover a still-due word in a correction, preserving the skip and all due dates")
 var restored := Journal.new()
 restored.load_from(path)
 check(restored.bee_bank.review == bank.review and restored.bee_bank.followups == bank.followups and
  restored.bee_bank.recent.is_empty() and restored.spelling_bee_best.is_empty() and restored.spelling_check_results.is_empty() and
  restored.course.observations.is_empty() and restored.fireflies == 0, "Review protection saves only normal progress and grants no placement or rewards")

 bank.restore_review(["sunset"], Journal.Bee.SETS, {"sky":{"step":0,"due":1}})
 bee._start(bee.REVIEW)
 check(adaptive_feedback(panel, "The … glowed at ____.") and bee.items[0][1] == "The sky glowed at {word}.",
  "A quick-only retry protects the other queue and keeps the original quick prompt")
 bank.restore_review(["we"], Journal.Bee.SETS, {"research":{"step":0,"due":1}})
 bee._start(bee.FOLLOWUP)
 check(adaptive_feedback(panel, "… did ____ on turtles."), "Cover an immediate retry during a scheduled follow-up")
 bee.items = [bank.prompts.scope, bank.prompts.show]
 bee.set_id = bank.by_word.scope.id
 bee._show_word()
 check(panel.section_title.text == "Spelling  /  Practice" and find_button(panel, "Show ") == null,
  "The prompt heading and letter hint control do not give away a skill example")
 panel.queue_free()

func verify_rounds(bank: RefCounted) -> void:
 var draws := 0
 for id: String in bank.skills:
  var skill: Dictionary = bank.skills[id]
  bank.restore(null)
  var seen := {}
  var order := []
  if skill.items.size() < 24:
   check(false, "Expected three full skill rounds in " + id)
   return
  while order.size() < skill.items.size() + 8:
   var batch: Array = bank.draw(id)
   if batch.size() != 8:
    check(false, "Wrong round size for " + id)
    return
   for row: Array in batch:
    var word: String = row[0]
    if bank.by_word[word].id != id or (seen.size() < skill.items.size() and word in seen):
     check(false, "Unexpected word or premature repeat in " + id)
     return
    if order.size() >= skill.items.size() and word != order[order.size() - skill.items.size()]:
     check(false, "Repeat the oldest word in " + id)
     return
    seen[word] = true
    order.append(word)
    bank.remember(word)
    if order.size() <= 24:
     draws += 1
 check(draws == 128 * 24, "Three distinct rounds in every skill, then recycle only after exhausting its pool")
 for id: String in bank.levels:
  bank.restore(null)
  var coverage := {}
  for item: Array in bank.draw(id):
   var skill: Dictionary = bank.by_word[item[0]]
   coverage[skill.id] = true
   bank.remember(item[0])
   if item in bank.draw(skill.id) or not skill in bank.levels[id].skills:
    check(false, "Mixed and focused rounds share a rotation in " + id)
    return
  if coverage.size() != 8:
   check(false, "Missing a skill in " + id)
   return
 check(bank.draw("missing").is_empty(), "All mixed rounds are balanced and missing IDs are harmless")
 bank.restore(["obsolete", "mat", "mat", 4, "sat"])
 check(bank.recent == ["mat", "sat"], "Discard obsolete and duplicate history entries")
 bank.restore(null)

func verify_patterns(bank: RefCounted) -> void:
 var groups := 0
 var total := 0
 for skill: Dictionary in bank.skills.values():
  for group: Dictionary in skill.patterns:
   var pool: Array = group.words.filter(func(w: String) -> bool: return bank.prompts.has(w))
   bank.restore(null)
   var order := []
   while order.size() < pool.size() + 4:
    var batch: Array = bank.draw_pattern(group)
    if batch.size() != 4 or pool.size() < 12:
     check(false, "Expected three full rounds for " + group.title)
     return
    for row: Array in batch:
     var word: String = row[0]
     var fresh := order.size() < pool.size()
     if word not in pool or row != bank.prompts[word] or (fresh and word in order) or (not fresh and word != order[-pool.size()]):
      check(false, "Unexpected pattern draw for " + word)
      return
     order.append(word)
     bank.remember(word)
   groups += 1
   total += pool.size()
 check(groups == 222 and total == bank.prompts.size(), "Every pattern supports three fresh fours and recycles the oldest library targets")
 bank.restore(null)

func verify_contrasts(bank: RefCounted) -> void:
 var count := 0
 for level: Dictionary in bank.levels.values():
  for entry: Dictionary in level.contrasts:
   bank.restore(null)
   var seen := {}
   for n in 6:
    var rows: Array = bank.draw_contrast(entry)
    if rows.size() != 4 or bank.recent.size() != seen.size():
     check(false, "Wrong count or advancing on preview in " + entry.title)
     return
    for anchor: String in entry.anchors:
     var pool: Array = bank.patterns[anchor].words
     if rows.filter(func(r: Array) -> bool: return r[0] in pool).size() != 2:
      check(false, "Unbalanced draw in " + entry.title)
      return
    for row: Array in rows:
     if seen.has(row[0]) or bank.prompts.get(row[0]) != row:
      check(false, "Repeated or missing target in " + entry.title)
      return
     bank.remember(row[0])
     seen[row[0]] = true
    count += 1
 bank.restore(null)
 check(count == 900, "Six balanced rounds of different library words for every comparison")

func verify_review_queue() -> void:
 var bank := Journal.Bee.Bank.new(Journal.REVIEW_DAYS)
 bank.restore_review(["invalid", 7, "mat", "mat", "sunset", "sat"], Journal.Bee.SETS)
 check(bank.review == ["mat", "sunset", "sat"], "Review keeps valid quick and library targets once")
 var updates: Array[Dictionary] = [
  {"word":"mat","correct":false,"helped":false},
  {"word":"sunset","correct":true,"helped":false},
  {"word":"sat","correct":true,"helped":true}
 ]
 bank.finish_round(updates, 100)
 check(bank.review == ["mat", "sat"], "Only an unaided spelling removes a word")
 bank.restore_review(["sunset","sat","mat","pan","fan","din","bag","ear","hills","duck","adopt","adapt"], Journal.Bee.SETS)
 var batch := bank.review_round(Journal.Bee.SETS, bank.review)
 check(batch.size() == 8 and batch[0][0] == "sunset" and batch[0][1].contains("{word}"), "Review is capped at eight and resolves quick-only clues")
 var behind: Array = bank.review.slice(8)
 updates.clear()
 for item: Array in batch:
  updates.append({"word":item[0],"correct":false,"helped":false})
 bank.finish_round(updates, 100)
 check(behind.size() >= 2 and bank.review.slice(0, behind.size()) == behind, "Misses cannot block words later in the list")
 check(bank.partners.size() == 900 and bank.partners.get("device") == "devise" and bank.partners.get("devise") == "device" and bank.partners.get("cents") == "scents", "Symmetric spelling comparisons")

func verify_related(bank: RefCounted) -> void:
 var answers: Array[Dictionary] = [{"word":"bridge","correct":true,"helped":false}]
 var primary := {}
 for group: Dictionary in Journal.Bee.SETS.values():
  for row: Array in group.items:
   primary[row[0]] = row[1]
 for word: String in bank.prompts:
  primary[word] = bank.prompts[word][1]
 for word: String in bank.review_sentences:
  answers[0].word = word
  for sentence: String in [primary[word], bank.review_sentences[word]]:
   var one: Array = bank.related_round(answers, sentence.replace("{word}", word))
   if one.size() != 1 or one[0][2] != word or not bank.prompts.has(one[0][0]) or one[0][0] == word or one[0][0] == bank.partners.get(word, "") or bank.patterns[word] != bank.patterns[one[0][0]]:
    check(false, "Different example for " + word)
    return
 check(bank.patterns.size() == 3813 and bank.recent.is_empty(), "Both contexts for every source, including quick words, allow another example without consuming it")
 answers = [{"word":"bridge","correct":true,"helped":false},{"word":"badge","correct":true,"helped":false},
  {"word":"device","correct":true,"helped":true},{"word":"cooks","correct":false,"helped":false},
  {"word":"teen","correct":true,"helped":false}]
 var mix: Array = bank.related_round(answers, "")
 check(mix.size() == 2 and mix[0][0].ends_with("dge") and not mix[0][0] in ["bridge","badge","drawbridge"] and mix[1][0].contains("ee"), "One per successful pattern and none for misses, hints or embedded answers")
 answers = [{"word":"cooks","correct":true,"helped":false}]
 for word: String in bank.patterns.cooks.words:
  if word not in ["cooks", "hooks", "books", "looks"]:
   bank.review.append(word)
 bank.restore(["books"])
 var fresh: Array = bank.related_round(answers, "")
 check(fresh.size() == 1 and fresh[0][0] == "looks", "Prefer unplayed examples and exclude the original comparison partner")
 bank.review.append("looks")
 check(bank.related_round(answers, "Books were heavy.").is_empty(), "No padding when the examples are queued or visible")
 bank.followups.books = {"step":0,"due":1}
 check(bank.related_round(answers, "").is_empty(), "Due targets cannot be borrowed for related practice")
 bank.restore_review(null, Journal.Bee.SETS)
 bank.restore(null)

func verify_followups() -> void:
 var bank := Journal.Bee.Bank.new(Journal.REVIEW_DAYS)
 var now := 100000
 var updates: Array[Dictionary] = [{"word":"sunset","correct":true,"helped":false}]
 bank.finish_round(updates, now)
 check(bank.followups.is_empty(), "First successes never create follow-ups")
 bank.restore_review(["sunset"], Journal.Bee.SETS)
 var original: Array = bank.review_round(Journal.Bee.SETS, bank.review)[0]
 bank.finish_round(updates, now)
 for i in Journal.REVIEW_DAYS.size():
  var due: int = now + Journal.REVIEW_DAYS[i] * 86400
  bank.finish_round(updates, due - 1)
  check(bank.review.is_empty() and bank.followups.sunset == {"step":i,"due":due} and bank.due_words(due - 1).is_empty(), "Early success leaves interval %d unchanged" % i)
  var pool := bank.review_round(Journal.Bee.SETS, bank.due_words(due))
  check(pool.size() == 1 and pool[0][0] == "sunset", "Recorded-only target becomes due at interval %d" % i)
  var expected: String = bank.review_sentences.sunset if i % 2 == 0 else original[1]
  check(pool[0][1] == expected and bank.review_sentences.sunset != original[1], "Alternate the recorded-only clue at interval %d" % i)
  updates[0].at = due - 1
  bank.finish_round(updates, due)
  check(bank.followups.sunset.due == due, "An early answer stays early across a pause")
  updates[0].erase("at")
  now = due + 20
  bank.finish_round(updates, now)
 check(bank.followups.is_empty(), "Last unassisted delayed success ends the schedule")
 var pending := {"mat":{"step":0.0,"due":200.0}, "sat":{"step":1,"due":100}, "fan":{"step":2,"due":200},
  "sunset":{"step":1,"due":1}, "gone-word":{"step":0,"due":1}, "pan":{"step":0,"due":"1"},
  "rap":{"step":0,"due":-1}, "tad":{"step":5,"due":1}, "pip":{"step":0.5,"due":2}, "rib":4}
 bank.restore_review(["sunset"], Journal.Bee.SETS, pending)
 var mixed := bank.review_round(Journal.Bee.SETS, bank.due_words(200))
 check(mixed == [bank.prompts.sat, ["fan",bank.review_sentences.fan], ["mat",bank.review_sentences.mat]], "Mixed intervals choose a sentence independently for each word")
 bank.review_sentences.erase("fan")
 check(bank.review_round(Journal.Bee.SETS, bank.due_words(200))[1] == bank.prompts.fan, "Missing alternate falls back to the original")
 check(bank.followups.size() == 3 and bank.due_words(200) == ["sat","fan","mat"], "Ignore invalid or queued entries and sort by due time, then spelling")
 updates = [{"word":"mat","correct":true,"helped":true}, {"word":"sat","correct":false,"helped":false}]
 bank.finish_round(updates, 150)
 check(bank.review == ["sunset","mat","sat"] and bank.followups.keys() == ["fan"], "Early hint and overdue miss restart immediate review")
 updates[0].helped = false
 updates[1].correct = true
 bank.finish_round(updates, 160)
 check(bank.followups.sat.step == 0 and bank.followups.mat.due == 86560, "Relearning starts again at one day")
 bank.restore_review(null, Journal.Bee.SETS)
 check(bank.followups.is_empty() and bank.review.is_empty(), "Legacy saves and player reset clear follow-ups")

func verify_adaptive_pattern_choice() -> void:
 var bank := Journal.Bee.Bank.new(Journal.REVIEW_DAYS)
 bank.load_bank()
 var seen: Array = bank.patterns.bridge.words.duplicate()
 for word in ["bridge", "badge", "sledge"]:
  seen.erase(word)
 bank.restore(seen)
 bank.restore_review(["bridge"], Journal.Bee.SETS, {"sledge":{"step":0,"due":1}})
 var mixed := []
 var target_slot := -1
 var original := ""
 for skill: Dictionary in bank.levels.clusters.skills:
  if skill.id == "ge-dge":
   target_slot = mixed.size()
   for item: Array in skill.items:
    if not bank.patterns.bridge.words.has(item[0]):
     original = item[0]
     break
   mixed.append([original, "Hear the {word}."])
  else:
   mixed.append([skill.items[0][0], "Hear the {word}."])
 var planned := bank.focus_adaptive_round(mixed)
 check(planned[target_slot][0] == "badge" and planned.size() == 8 and mixed[target_slot][0] == original,
  "An adaptive round can swap the skill's prompt for a new example while retaining eight slots")
 check(bank.review == ["bridge"] and bank.followups.has("sledge") and bank.recent == seen,
  "Planning retains exact retries, scheduled words, and exposure history")
 var other := (target_slot+1)%8
 mixed[other][1] = "A badge was on the {word}."
 check(bank.focus_adaptive_round(mixed) == mixed, "An example is ineligible if another sentence prints its spelling")

func adaptive_feedback(panel: Control, text: String) -> bool:
 return panel.body.find_children("*", "Label", true, false).any(func(label: Label) -> bool:
  return label.text.contains(text))

func verify_adaptive(panel: Control, path: String) -> void:
 var attempts: Array[Dictionary] = []
 for i in 8:
  attempts.append({"entered":"zz" if i < 5 else "", "correct":false, "helped":false})
 check(Journal.Bee.Bank.adaptive_result("long", attempts).level == "long", "Five attempts do not move the level down")
 attempts[5].entered = "zz"
 check(Journal.Bee.Bank.adaptive_result("long", attempts).level == "clusters", "Six attempts with few correct spellings lower the level")
 var journal := Journal.new()
 journal.load_from(path)
 panel.journal = journal
 panel.open_station("spelling_bee")
 var bee = panel.spelling_bee
 check(journal.spelling_bee_level.is_empty(), "An older or new journal has no saved adaptive level")
 for level in Journal.Bee.Bank.ADAPTIVE_LEVELS:
  check(journal.bee_bank.levels.has(level), "Adaptive level exists in the word bank: " + level)
 click(panel, "Start round · Long vowels and final e")
 check(bee.adaptive_round and bee.set_id == "long" and bee.items.size() == 8, "Start round uses the adaptive mixed library")
 bee._answer(bee.items[0][0])
 bee.pause_round()
 check(journal.spelling_bee_level.is_empty(), "An incomplete adaptive round leaves the saved level alone")
 click(panel, "Resume round")
 check(bee.adaptive_round and bee.answers.size() == 1, "Resuming retains both the current level and the adaptive mode")
 for i in range(1, 8):
  bee._answer(bee.items[i][0] if i < 7 else "zz")
 check(journal.spelling_bee_level == "teams-vowels", "Seven unaided answers raise the next round by one level")
 var next := find_button(panel, "Next round · Vowel teams and glides")
 var corrections: Array = panel.body.find_children("*", "Label", true, false).filter(func(label: Label) -> bool:
  return label.text.ends_with("You entered zz"))
 check(adaptive_feedback(panel, "7 correct without hints · 8 attempted. Try the next level.") and
  next != null and not corrections.is_empty() and next.get_index() < corrections[0].get_index(),
  "The promotion explanation and next round appear above the spelling corrections")
 click(panel, "Next round · Vowel teams and glides")
 check(bee.set_id == "teams-vowels", "The next adaptive round draws from the higher level")
 for i in 8:
  if i >= 4 and i < 6:
   click(panel, "Reveal shuffled letters")
  bee._answer(bee.items[i][0] if i < 6 else "zz")
 check(journal.spelling_bee_level == "long" and not journal.spelling_bee_best.has("teams-vowels"),
  "Four unaided responses and four supported or missed words lower the next level")
 check(adaptive_feedback(panel, "4 correct without hints · 8 attempted. The next round uses simpler spelling patterns."),
  "The easier-round explanation separates independent spelling from hint-assisted correctness")
 click(panel, "Next round · Long vowels and final e")
 for i in 8:
  bee._answer(bee.items[i][0] if i < 5 else "zz")
 check(journal.spelling_bee_level == "long", "A middle score repeats the current difficulty")
 check(adaptive_feedback(panel, "Keep practicing at this level."), "The results explain an ordinary repeat of the level")
 click(panel, "Next round · Long vowels and final e")
 for i in 8:
  bee._answer("")
 check(journal.spelling_bee_level == "long", "A round with too few attempts does not lower the level")
 check(adaptive_feedback(panel, "0 attempted. Try at least 6 words"), "Skipped rounds explain how many attempts are needed")
 click(panel, "Choose a level")
 click(panel, "First words")
 click(panel, "Start adaptive here")
 for i in 8:
  bee._answer("zz")
 check(journal.spelling_bee_level == "first", "The easiest adaptive level cannot go lower")
 click(panel, "Choose a level")
 click(panel, "Advanced spelling and editing")
 click(panel, "Start adaptive here")
 for item: Array in bee.items:
  bee._answer(item[0])
 check(journal.spelling_bee_level == "challenge", "The highest adaptive level cannot go higher")
 check(adaptive_feedback(panel, "Keep practicing at the highest level."), "The top level confirms there is no further promotion")
 var reopened := Journal.new()
 reopened.load_from(path)
 panel.journal = reopened
 panel.open_station("spelling_bee")
 check(reopened.spelling_bee_level == "challenge" and find_button(panel, "Start round · Advanced spelling and editing") != null,
  "Difficulty is restored with the player's journal")
 click(panel, "Choose a level or skill")
 click(panel, "First words")
 click(panel, "Mix all eight skills")
 for i in 8:
  bee._answer("zz")
 check(reopened.spelling_bee_level == "challenge" and find_button(panel, "New round") != null,
  "An intentionally fixed level leaves adaptive difficulty alone")
 click(panel, "Review my words")
 for item: Array in bee.items:
  bee._answer(item[0])
 check(reopened.spelling_bee_level == "challenge", "Review success leaves adaptive difficulty alone")
 reopened.spelling_bee_level = "clusters"
 reopened.bee_bank.restore_review(["bridge"], Journal.Bee.SETS)
 panel.open_station("spelling_bee")
 click(panel, "Start round · Blends and spelling choices")
 var practiced := false
 var groups := {}
 for item: Array in bee.items:
  var word: String = item[0]
  groups[reopened.bee_bank.by_word[word].id] = true
  practiced = practiced or (word != "bridge" and word in reopened.bee_bank.patterns.bridge.words)
 check(practiced and groups.size() == 8 and reopened.bee_bank.review == ["bridge"],
  "An adaptive round revisits a missed pattern through a new word while retaining all eight skills")
 panel.journal = Journal.new()
 panel.open_station("spelling_bee")
 check(find_button(panel, "Start round · Long vowels and final e") != null and find_button(panel, "Resume round") == null,
  "Changing players restores the new player's own level and clears the previous round")

func verify_pattern_menu(panel: Control, path: String) -> void:
 var journal := Journal.new()
 journal.load_from(path)
 journal.spelling_bee_level = "challenge"
 panel.journal = journal
 panel.open_station("spelling_bee")
 var bee = panel.spelling_bee
 click(panel, "Choose a level or skill")
 click(panel, "Tricky and silent letters")
 click(panel, "Choose a pattern")
 check(panel.mode == "bee_patterns" and journal.bee_bank.recent.is_empty(), "Pattern menu consumes no words")
 await key(KEY_ESCAPE)
 check(panel.mode == "bee_skills" and bee.viewed_level == "tricky", "Pattern back returns to the same level")
 click(panel, "Choose a pattern")
 click(panel, "Silent t")
 var batch: Array = bee.items.duplicate()
 var focus: Dictionary = journal.bee_bank.patterns["castles"]
 check(batch.size() == 4 and not bee.adaptive_round and batch.all(func(r: Array) -> bool: return r[0] in focus.words), "Practice only silent t")
 bee._answer(batch[0][0])
 await key(KEY_ESCAPE)
 click(panel, "Choose a level or skill")
 click(panel, "First words")
 await key(KEY_ESCAPE)
 await key(KEY_ESCAPE)
 click(panel, "Resume round")
 check(bee.items == batch and bee.answers.size() == 1 and journal.bee_bank.recent.size() == 2, "Resume keeps partial progress and counts only displayed targets")
 for i in range(1, 4):
  bee._answer(batch[i][0])
 check(journal.spelling_bee_level == "challenge" and journal.spelling_bee_best.is_empty() and panel.body.find_children("*","Label",true,false).any(func(n: Label) -> bool: return n.text == focus.write), "Unaided practice offers writing without adjusting difficulty or bests")
 click(panel, "Next four words")
 check(bee.items.size() == 4 and bee.items.all(func(r: Array) -> bool: return r[0] in focus.words and r not in batch), "A second four has the remaining silent t examples")
 click(panel, "Reveal shuffled letters")
 bee._answer(bee.items[0][0])
 bee._answer("")
 bee._answer("zz")
 bee._answer(bee.items[3][0])
 var saved := Journal.new()
 saved.load_from(path)
 check(saved.bee_bank.review == [bee.items[0][0], bee.items[1][0], bee.items[2][0]] and saved.bee_bank.recent.size() == 8, "Hints, skips and misses reappear on review after reload")
 check(saved.spelling_bee_level == "challenge" and saved.spelling_bee_best.is_empty() and saved.course.observations.is_empty() and saved.spelling_check_results.is_empty() and saved.fireflies == 0, "No score, rewards or placement from short practice")
 click(panel, "Change pattern")
 check(panel.mode == "bee_patterns" and find_button(panel, "Silent l") != null, "Changing pattern keeps the original level even after browsing")
 await key(KEY_ESCAPE)
 click(panel, "Mix two patterns")
 click(panel, "Silent l or silent t")
 var entry: Dictionary = bee.active_contrast
 var mixed: Array = bee.items.duplicate()
 var joined: Array = journal.bee_bank.patterns["sidewalk"].words
 check(mixed.size() == 4 and not bee.adaptive_round and not adaptive_feedback(panel, entry.model) and not adaptive_feedback(panel, entry.explain), "Hide the model and explanation during the mixed round")
 var assisted := ""
 for i in 4:
  var target: String = mixed[i][0]
  if target in joined and assisted.is_empty():
   assisted = target
   click(panel, "Reveal shuffled letters")
  bee._answer(target)
  if i == 0:
   await key(KEY_ESCAPE)
   click(panel, "Resume round")
   check(bee.items == mixed and bee.active_contrast == entry, "Resume a mixed comparison in the same session")
 var pending := journal.bee_bank.pending_review_words(panel._now())
 for row: Array in mixed:
  pending.erase(row[0])
 var model := Journal.Bee.Bank.cover_spellings(entry.model, pending)
 var explain := Journal.Bee.Bank.cover_spellings(entry.explain, pending)
 check(adaptive_feedback(panel, model) and adaptive_feedback(panel, explain) and
  adaptive_feedback(panel, "1 of 2 without hints") and adaptive_feedback(panel, "2 of 2 without hints"),
  "Report each pattern and reveal only the model words that are clear of pending review")
 check(find_button(panel, "Retry original word") == null, "A manually selected comparison has no original spelling to retry")
 saved.load_from(path)
 check(assisted in saved.bee_bank.review and saved.spelling_bee_level == "challenge" and saved.spelling_bee_best.is_empty() and saved.course.observations.is_empty(), "Mixed practice records retries without changing adaptive level, best or placement")
 click(panel, "Next four words")
 check(bee.items.all(func(r: Array) -> bool: return r not in mixed), "New targets on both sides of a comparison")
 for row: Array in bee.items:
  bee._answer(row[0])
 click(panel, "Practice only · Silent l")
 check(bee.active_contrast.is_empty() and bee.items.all(func(r: Array) -> bool: return r[0] in joined), "Focus on one side from mixed results")
 for row: Array in bee.items:
  bee._answer(row[0])
 click(panel, "Mix · Silent l or silent t")
 check(bee.active_contrast == entry, "Return to a comparison from focused results")
 for row: Array in bee.items:
  bee._answer(row[0])
 click(panel, "Sentence practice")
 click(panel, "Read and cover")
 check(adaptive_feedback(panel, "We listened to music on our walk."), "Sentence practice opens the matching comparison from results")
 click(panel, "Cover and spell")
 check(not adaptive_feedback(panel, "listened") and not adaptive_feedback(panel, "walk") and adaptive_feedback(panel, "(2) ____"), "Cover both words before writing")
 submit_sentence_word(panel, "LISTENED")
 check(not adaptive_feedback(panel, "listened") and not adaptive_feedback(panel, "Correct"), "No first-word feedback before both attempts")
 submit_sentence_word(panel, "walk")
 check(adaptive_feedback(panel, "Read and cover · 2 of 2 correct"), "Memory practice is labelled separately")
 click(panel, "Try sentence B")
 click(panel, "Helper dictation")
 check(not adaptive_feedback(panel, "castles") and not adaptive_feedback(panel, "chalkboard"), "A helper can start without showing the key")
 click(panel, "Skip word")
 submit_sentence_word(panel, "misspeltword")
 check(adaptive_feedback(panel, "Helper dictation · 0 of 2 correct") and adaptive_feedback(panel, "castles · Skipped") and adaptive_feedback(panel, "chalkboard · You wrote misspeltword"), "Sentence results distinguish skips and attempted words")
 click(panel, "Change comparison")
 check(panel.mode == "bee_patterns" and find_button(panel, "Ph or gh") != null, "Comparison menu returns to the original level")
 check(not FileAccess.get_file_as_string(path).contains("misspeltword"), "Typed sentence mistakes stay out of the save")

func submit_sentence_word(panel: Control, word: String) -> void:
 panel.dictation_input.entry.text = word
 panel.dictation_input._refresh()
 panel.dictation_input._submit()

class CardPanel extends "res://scripts/activities/echo_valley_panel.gd":
 var printed := PackedStringArray()

 func _record_course_print(text: String) -> void:
  printed.append(text)

func displayed_word(panel: Control) -> String:
 var words: Array = panel.body.find_children("*", "RichTextLabel", true, false)
 return "" if words.is_empty() else words[0].get_parsed_text()

func verify_all_lessons() -> void:
 var panel := CardPanel.new()
 root.add_child(panel)
 panel.journal = Journal.new()
 panel.open_station("spelling_bee")
 var bank = panel.journal.bee_bank
 var lessons = panel.spelling_bee.lessons
 if not lessons.load_cards(panel):
  check(false, "Lesson library loads")
  panel.queue_free()
  return
 var malformed: Array = JSON.parse_string(FileAccess.get_file_as_string(lessons.SOURCE))
 var empty = Journal.Bee.Lessons.new()
 malformed[1].examples[0] = "b[a]d["
 check(not empty._index(bank, malformed) and empty.by_word.is_empty() and empty.by_level.is_empty(),
  "Reject a broken focus span without offering a partial set of lessons")
 var unique := {}
 var number := 0
 var bad := []
 for level: String in bank.levels:
  for card: Dictionary in lessons.by_level[level]:
   number += 1
   var target: String = card.words[2]
   var valid: bool = card.key == "P%03d" % number and card.level == level
   for word: String in card.words:
    valid = valid and not unique.has(word) and lessons.by_word[word] == card
    unique[word] = true
   panel.printed.clear()
   lessons._open(card)
   valid = valid and displayed_word(panel) == card.words[0] and adaptive_feedback(panel, card.row.teach)
   lessons._example(1, false)
   valid = valid and displayed_word(panel) == card.words[1]
   lessons._write(false)
   valid = valid and displayed_word(panel).is_empty() and adaptive_feedback(panel, card.row.clue)
   var printed := " ".join(panel.printed)
   var secret := {}
   secret[target] = true
   valid = valid and Journal.Bee.Bank.cover_spellings(printed, secret) == printed
   submit_sentence_word(panel, target)
   if not valid or displayed_word(panel) != target or not adaptive_feedback(panel, card.write):
    bad.append(card.key)
   if number % 10 == 0:
    await process_frame
 check(number == 222 and unique.size() == 666 and lessons.by_word.size() == 3813 and lessons.by_level.size() == 16,
  "Every spelling maps to the matching P card across all levels with three distinct practice words")
 check(bad.is_empty(), "All 222 lessons show two examples, conceal the third until feedback and end with writing · " + str(bad))
 panel.queue_free()

func verify_lesson_practice(panel: Control, path: String) -> void:
 var journal := Journal.new()
 journal.load_from(path)
 journal.spelling_bee_level = "challenge"
 journal.spelling_bee_best = {"short-a":6}
 panel.journal = journal
 panel.open_station("spelling_bee")
 var bee = panel.spelling_bee
 var bank = journal.bee_bank
 var due := {"taps":{"step":1,"due":1}, "flags":{"step":0,"due":1}}
 bank.restore_review(["we"], Journal.Bee.SETS, due)
 click(panel, "Start round · Advanced spelling")
 bee._answer(bee.items[0][0])
 panel.dictation_input.entry.text = "draft"
 bee.pause_round()
 var checkpoint := journal.spelling_bee_round.duplicate(true)
 var history: Array = bank.recent.duplicate()
 click(panel, "Choose a level or skill")
 click(panel, "First words")
 click(panel, "Pattern lessons")
 check(find_button(panel, "P001") == null and find_button(panel, "P007") == null and find_button(panel, "P002") != null,
  "Hold lessons containing an immediate retry or due word and offer unaffected patterns")
 click(panel, "P002")
 check(displayed_word(panel) == "bad" and panel.section_title.text.contains("P002 · F002"), "First example matches the printed key")
 await pad(JOY_BUTTON_A)
 check(displayed_word(panel) == "sad" and find_button(panel, "Mark letters") != null, "The second example starts without marks")
 click(panel, "Mark letters")
 click(panel, "Cover and spell")
 check(panel.mode == "bee_lesson_write" and displayed_word(panel).is_empty() and adaptive_feedback(panel, "Knock with a few quick ….") and
  adaptive_feedback(panel, "3 letters") and not adaptive_feedback(panel, "rap"), "Show the meaning and length while covering both answers")
 await pad(JOY_BUTTON_X)
 check(panel.dictation_input.keyboard.visible, "The controller alphabet opens in a lesson")
 submit_sentence_word(panel, "tap")
 check(adaptive_feedback(panel, "You wrote tap") and displayed_word(panel) == "rap", "Compare the submitted spelling with the marked target")
 click(panel, "Cover and retry")
 submit_sentence_word(panel, "RAP")
 check(adaptive_feedback(panel, "After study · Spelling matches") and adaptive_feedback(panel, bank.patterns.rap.write),
  "A retry after seeing the word is explicitly supported practice")
 await pad(JOY_BUTTON_B)
 check(panel.mode == "bee_patterns" and panel.get_viewport().gui_get_focus_owner() == find_button(panel, "P002"),
  "Back returns to the same card on the list")
 panel._back()
 panel._back()
 click(panel, "Long vowels and final e")
 click(panel, "Pattern lessons")
 click(panel, "P036")
 check(displayed_word(panel) == "take", "Separated vowel marks keep the whole word intact")
 click(panel, "Try together")
 click(panel, "Cover and spell")
 await key(KEY_L, "l")
 check(panel.dictation_input.entry.text == "l", "A typed L reaches the lesson field")
 click(panel, "Study the answer")
 check(displayed_word(panel) == "pale", "Explicit study shows the answer")
 click(panel, "Cover and spell")
 check(displayed_word(panel).is_empty() and panel.dictation_input.entry.text.is_empty(), "Cover removes the answer and clears the field")
 await key(KEY_ESCAPE)
 check(panel.dictation_input == null and panel.mode == "bee_patterns", "Escape discards an unfinished try")
 bee._show_skills("usage")
 click(panel, "Pattern lessons")
 click(panel, "P122")
 click(panel, "Try together")
 click(panel, "Cover and spell")
 check(adaptive_feedback(panel, "7 letters and an apostrophe"), "Apostrophes are separate from letter counts")
 submit_sentence_word(panel, "COUSINS’")
 check(adaptive_feedback(panel, "First try · Spelling matches") and displayed_word(panel) == "cousins'", "A curly final apostrophe matches")
 click(panel, "Return to Spelling Bee")
 var reopened := Journal.new()
 reopened.load_from(path)
 check(reopened.spelling_bee_round == checkpoint and reopened.bee_bank.recent == history and reopened.bee_bank.review == ["we"] and
  reopened.bee_bank.followups == due and reopened.spelling_bee_best == {"short-a":6} and reopened.spelling_bee_level == "challenge",
  "Lessons preserve the paused round, both review lists, history, bests and adaptive level on disk")
 check(reopened.course.observations.is_empty() and reopened.spelling_check_results.is_empty() and reopened.fireflies == 0,
  "Lesson attempts never grade placement or award fireflies")
 click(panel, "Resume round")
 check(panel.dictation_input.entry.text == "draft" and bee.items[bee.answers.size()][0] == checkpoint.words[1],
  "Return to the same spelling and in-session draft")
 bee.pause_round()
 var held: Dictionary = bee.lessons.by_word.bad
 journal.spelling_bee_round = {"words":["bad","sad"],"marks":[{}]}
 check(bee.lessons._blocked(held, bee.lessons._pending()), "Protect an untried adaptive word while browsing lessons")
 journal.spelling_bee_round = checkpoint
 bee._show_skills("first")
 click(panel, "Pattern lessons")
 click(panel, "P002")
 bank.followups.rap = {"step":1,"due":1}
 click(panel, "Try together")
 check(panel.mode == "bee_patterns" and find_button(panel, "P002") == null, "A newly due word closes the lesson before revealing it")
 bank.restore_review(["mat"], Journal.Bee.SETS)
 bee._start(bee.REVIEW)
 bee._answer("")
 check(find_button(panel, "Study pattern") == null, "A skip alone does not suggest a lesson")
 bee._start(bee.REVIEW)
 bee._answer("bad")
 check(find_button(panel, "Study pattern") == null, "Avoid a lesson example just printed in the learner's answer")
 bee._start(bee.REVIEW)
 bee._answer("met")
 click(panel, "Study pattern · P002")
 check(displayed_word(panel) == "bad" and bank.review == ["mat"] and journal.spelling_bee_round == checkpoint,
  "An attempted miss offers its pattern without consuming the original retry")
 bank.restore_review(["sunset"], Journal.Bee.SETS)
 bee._start(bee.REVIEW)
 bee._answer("sunet")
 click(panel, "Study pattern · P099")
 check(displayed_word(panel) == "cupcake" and bee.viewed_level == "parts",
  "A quick-only word can lead to a compound lesson in the skill library")
 panel.journal = Journal.new()
 panel.open_station("spelling_bee")
 check(bee.lessons.card.is_empty() and bee.items.is_empty(), "Switching learners clears the last lesson and draft context")

func verify_sentence_practice(panel: Control, path: String) -> void:
 var journal := Journal.new()
 journal.load_from(path)
 journal.spelling_bee_level = "challenge"
 panel.journal = journal
 panel.open_station("spelling_bee")
 var bank = journal.bee_bank
 var distinct := {}
 for level: Dictionary in bank.levels.values():
  for entry: Dictionary in level.contrasts:
   for sentence: String in entry.sentences:
    var parts := sentence.replace("]", "[").split("[")
    var labels := []
    for i in [1, 3]:
     var word := parts[i].to_lower()
     if not bank.prompts.has(word) or distinct.has(word) or word in entry.anchors:
      check(false, "Sentence target mismatch in " + entry.title)
      return
     distinct[word] = true
     labels.append(bank.patterns[word])
    if labels[0] == labels[1] or bank.patterns[entry.anchors[0]] not in labels or bank.patterns[entry.anchors[1]] not in labels:
     check(false, "Sentence groups mismatch in " + entry.title)
     return
 check(distinct.size() == 600, "All 300 sentences have two distinct targets from the intended groups")
 bank.restore_review(["pilot's"], Journal.Bee.SETS, {"pilots'":{"step":0,"due":1}})
 click(panel, "Start round · Advanced spelling and editing")
 var bee = panel.spelling_bee
 bee._answer(bee.items[0][0])
 var pending_word: String = bee.items[1][0]
 panel.dictation_input.entry.text = "draft"
 panel.spelling_bee.pause_round()
 var checkpoint := journal.spelling_bee_round.duplicate(true)
 check(not checkpoint.is_empty(), "An adaptive checkpoint exists before visiting sentence practice")
 var history: Array = bank.recent.duplicate()
 click(panel, "Choose a level or skill")
 click(panel, "Easily confused words")
 click(panel, "Sentence practice")
 click(panel, "One owner or several")
 check(panel.section_title.text.contains("Card 087 · Sentence A"), "A helper can find the numbered paper key")
 click(panel, "Helper dictation")
 await pad(JOY_BUTTON_X)
 check(panel.dictation_input.keyboard.visible and panel.dictation_input.allow_apostrophe, "Controller can enter possessives in sentence practice")
 submit_sentence_word(panel, "PILOT’S")
 submit_sentence_word(panel, "pilots’")
 check(adaptive_feedback(panel, "Helper dictation · 2 of 2 correct"), "Curly apostrophes, plural owners and sentence order")
 click(panel, "Try sentence B")
 click(panel, "Helper dictation")
 check(panel.section_title.text.contains("Card 087 · Sentence B"), "The matching card and sentence stay visible during dictation")
 submit_sentence_word(panel, "typedword")
 click(panel, "Study and restart")
 click(panel, "Cover and spell")
 check(panel.dictation_input.entry.text.is_empty() and adaptive_feedback(panel, "Spell word 1 of 2"), "Seeing the key clears partial work and starts again")
 await key(KEY_ESCAPE)
 check(panel.mode == "bee_patterns" and panel.dictation_input == null, "Back from a sentence clears the input")
 var saved := Journal.new()
 saved.load_from(path)
 check(saved.bee_bank.review == ["pilot's"] and saved.bee_bank.followups.has("pilots'") and saved.bee_bank.followups["pilots'"].due == 1 and saved.bee_bank.recent == history, "Sentence practice keeps saved retries, schedules and rotation intact")
 check(saved.spelling_bee_round == checkpoint and saved.spelling_bee_level == "challenge" and saved.spelling_bee_best.is_empty() and saved.course.observations.is_empty() and saved.fireflies == 0, "No change to adaptive checkpoint, difficulty, bests, placement or rewards")
 click(panel, "One owner or several")
 click(panel, "Helper dictation")
 submit_sentence_word(panel, "pilot's")
 submit_sentence_word(panel, "pilots'")
 click(panel, "Resume adaptive · Advanced spelling and editing")
 check(panel.mode == "bee_prompt" and bee.adaptive_round and bee.answers.size() == 1 and
  bee.items[1][0] == pending_word and panel.dictation_input.entry.text == "draft" and journal.spelling_bee_round == checkpoint,
  "Sentence results resume the paused word and its in-session draft")

func verify_adaptive_resume(panel: Control, path: String) -> void:
 var journal := Journal.new()
 journal.load_from(path)
 panel.journal = journal
 panel.open_station("spelling_bee")
 var bee = panel.spelling_bee
 click(panel, "Start round · Long vowels and final e")
 var words: Array = bee.items.map(func(item: Array) -> String: return item[0])
 bee._answer(words[0])
 bee._answer("incorrecttypedtextxyz")
 click(panel, "Reveal shuffled letters")
 panel.dictation_input.entry.text = "unfinishedtextxyz"
 bee.pause_round()
 var disk := FileAccess.get_file_as_string(path)
 check(not disk.contains("incorrecttypedtextxyz") and not disk.contains("unfinishedtextxyz"),
  "The adaptive checkpoint stores outcomes and omits typed spellings and drafts")
 check(journal.bee_bank.review.is_empty(),
  "Submitting early words keeps the review list open until the round finishes")
 var reopened := Journal.new()
 reopened.load_from(path)
 var checkpoint: Dictionary = reopened.spelling_bee_round.duplicate(true)
 check(checkpoint.get("words") == words and checkpoint.get("marks", []).size() == 2 and checkpoint.get("hinted") == true,
  "Reloading keeps the exact eight prompts, the two submitted marks, and the current hint")
 if checkpoint.is_empty():
  return
 var invalid := checkpoint.duplicate(true)
 invalid.words[1] = invalid.words[0]
 check(reopened.bee_bank.restore_adaptive_round(invalid).is_empty(), "Duplicate skill slots cannot resume from a damaged journal")
 invalid = checkpoint.duplicate(true)
 invalid.marks[0].at = "not a time"
 check(reopened.bee_bank.restore_adaptive_round(invalid).is_empty(), "Invalid marks cannot resume from a damaged journal")
 panel.journal = Journal.new()
 panel.open_station("spelling_bee")
 check(find_button(panel, "Resume round") == null, "A fresh player does not see another player's adaptive round")
 panel.journal = reopened
 panel.open_station("spelling_bee")
 click(panel, "Resume round · Long vowels and final e")
 check(bee.answers.size() == 2 and bee.items[2][0] == words[2] and not bee.letter_hint.is_empty() and
  panel.dictation_input.entry.text.is_empty() and reopened.bee_bank.recent.size() == 3,
  "Resuming restores word three, preserves the hint, and retains the recorded exposure count")
 for i in range(2, 8):
  bee._answer(words[i])
 check(reopened.spelling_bee_level == "long" and reopened.spelling_bee_best.is_empty() and
  adaptive_feedback(panel, "6 correct without hints · 8 attempted") and
  adaptive_feedback(panel, words[1] + " · Needs practice"),
  "A resumed round counts the hinted answer and the earlier miss correctly")
 var finished := Journal.new()
 finished.load_from(path)
 check(finished.spelling_bee_round.is_empty() and finished.bee_bank.review == [words[1], words[2]],
  "Finishing commits both retries and removes the saved round")
 click(panel, "Next round · Long vowels and final e")
 check(not reopened.spelling_bee_round.is_empty(), "The next adaptive round gets its own checkpoint")
 bee.pause_round()
 click(panel, "Choose a level or skill")
 click(panel, "Vowel patterns")
 finished.load_from(path)
 check(finished.spelling_bee_round.is_empty(), "Starting a fixed round replaces the saved adaptive round")

func verify_adaptive_review_detour(panel: Control, path: String) -> void:
 var journal := Journal.new()
 journal.load_from(path)
 journal.bee_bank.restore_review(["research"], Journal.Bee.SETS)
 journal.bee_bank.followups.wipe = {"step":0,"due":1}
 panel.journal = journal
 panel.open_station("spelling_bee")
 var bee = panel.spelling_bee
 click(panel, "Start round · Long vowels and final e")
 bee._answer("priorwrongxyz")
 click(panel, "Reveal shuffled letters")
 var pending_word: String = bee.items[1][0]
 var hint: String = bee.letter_hint
 panel.dictation_input.entry.text = "unsubmittedxyz"
 bee.pause_round()
 var checkpoint: Dictionary = journal.spelling_bee_round.duplicate(true)
 click(panel, "Review my words")
 check(bee.set_id == bee.REVIEW and journal.spelling_bee_round == checkpoint, "A retry leaves the paused adaptive checkpoint intact")
 bee.pause_round()
 check(find_button(panel, "Resume round · My review words") != null and find_button(panel, "Resume adaptive") != null,
  "The round menu offers both the paused retry and the paused adaptive round")
 click(panel, "Resume round · My review words")
 bee._answer("research")
 var return_to_adaptive := find_button(panel, "Resume adaptive · Long vowels and final e")
 check(return_to_adaptive != null and return_to_adaptive.has_focus(), "Retry results focus the direct return to adaptive practice")
 click(panel, "Resume adaptive · Long vowels and final e")
 check(bee.adaptive_round and bee.items[1][0] == pending_word and bee.answers.size() == 1 and
  bee.answers[0].entered == "priorwrongxyz" and bee.letter_hint == hint and panel.dictation_input.entry.text == "unsubmittedxyz",
  "The same session restores the current word, hint, earlier answer, and draft")
 bee.pause_round()
 click(panel, "Review due words")
 check(bee.set_id == bee.FOLLOWUP and journal.spelling_bee_round == checkpoint, "A due review also leaves the checkpoint intact")
 bee._answer("wipe")
 check(find_button(panel, "Resume adaptive · Long vowels and final e") != null, "Due review results also offer a direct return")
 var saved_text := FileAccess.get_file_as_string(path)
 var reopened := Journal.new()
 reopened.load_from(path)
 check(reopened.spelling_bee_round == checkpoint and reopened.bee_bank.followups.wipe.step == 1 and
  not saved_text.contains("priorwrongxyz") and not saved_text.contains("unsubmittedxyz"),
  "Disk retains adaptive progress and the changed due schedule without retaining typed text")
 panel.journal = Journal.new()
 panel.open_station("spelling_bee")
 check(find_button(panel, "Resume adaptive") == null and find_button(panel, "Resume round") == null,
  "A different player cannot see the detour's paused adaptive round")
 panel.journal = reopened
 panel.open_station("spelling_bee")
 click(panel, "Resume round · Long vowels and final e")
 check(bee.items[1][0] == pending_word and not bee.letter_hint.is_empty() and panel.dictation_input.entry.text.is_empty(),
  "Reopening after review restores the saved prompt and hint")

func verify_suggested_pattern(panel: Control, path: String) -> void:
 var journal := Journal.new()
 journal.load_from(path)
 var bank := journal.bee_bank
 bank.load_bank()
 var earlier: String = bank.levels.first.skills[0].items[0][0]
 var evidence: Array[Dictionary] = [
  {"word":earlier, "entered":earlier, "attempted":true, "correct":true, "helped":true},
  {"word":"bridge", "entered":"brige", "attempted":true, "correct":false, "helped":false},
 ]
 bank.restore_review(["sledge"], Journal.Bee.SETS, {"porridge":{"step":0,"due":1}})
 var blocked := ["bridge", "badge", "sledge", "porridge"]
 var advice := bank.suggested_practice(evidence, "A badge goes on a uniform.")
 check(advice.get("level") == "clusters" and advice.get("title") == bank.patterns.bridge.title and
  advice.get("rows", []).size() == 4 and advice.get("rows", []).all(func(row: Array) -> bool:
   return row[0] in bank.patterns.bridge.words and row[0] not in blocked),
  "A miss takes priority over an assisted success and leaves out printed and queued spellings")
 evidence[0].attempted = false
 evidence[1].attempted = false
 check(bank.suggested_practice(evidence, "").is_empty(), "Skipped words alone do not nominate a practice pattern")
 bank.restore_review([], Journal.Bee.SETS)
 var shown: Array = bank.patterns.air.words.duplicate()
 shown.erase("air")
 bank.restore(shown)
 var named: Array[Dictionary] = [{"word":shown[0], "entered":"zz", "attempted":true, "correct":false, "helped":false}]
 var named_practice := bank.suggested_practice(named, "")
 check(named_practice.get("rows", []).size() == 4 and named_practice.rows.all(func(row: Array) -> bool:
  return row[0] != "air"), "The suggestion's label does not show a target spelling")
 bank.restore(null)
 panel.journal = journal
 panel.open_station("spelling_bee")
 var bee = panel.spelling_bee
 click(panel, "Start round · Long vowels and final e")
 var words: Array = bee.items.map(func(item: Array) -> String: return item[0])
 var group: Dictionary = bank.patterns[words[0]]
 for i in 8:
  bee._answer("zz" if i == 0 else words[i])
 var shortcut := find_button(panel, "Practice pattern · " + group.title)
 var corrections: Array = panel.body.find_children("*", "Label", true, false).filter(func(label: Label) -> bool:
  return label.text.ends_with("You entered zz"))
 check(shortcut != null and not corrections.is_empty() and shortcut.get_index() < corrections[0].get_index() and
  find_button(panel, "Next round · Vowel teams and glides") != null,
  "The results offer short practice and the next adaptive level above individual corrections")
 click(panel, "Practice pattern · " + group.title)
 check(not bee.adaptive_round and bee.pattern_level == "long" and bee.items.size() == 4 and
  bee.items.all(func(row: Array) -> bool: return row[0] in group.words and row[0] not in words),
  "The suggested round uses four different spellings of the original pattern")
 var bests := journal.spelling_bee_best.duplicate()
 for item: Array in bee.items:
  bee._answer(item[0])
 check(journal.spelling_bee_level == "teams-vowels" and journal.spelling_bee_best == bests and
  journal.bee_bank.review == [words[0]] and find_button(panel, "Practice pattern · ") == null,
  "Completing short practice preserves the next level, best score, and exact retry")
 check(find_button(panel, "Next four words") != null, "The practice results offer another short round")
 click(panel, "Continue adaptive · Vowel teams and glides")
 check(panel.mode == "bee_prompt" and bee.adaptive_round and bee.set_id == "teams-vowels" and bee.items.size() == 8,
  "Short practice returns to the promoted adaptive level")

func verify_suggested_comparison(panel: Control, path: String) -> void:
 var journal := Journal.new()
 journal.load_from(path)
 var bank := journal.bee_bank
 bank.load_bank()
 var expected := "teacher's"
 var entered := "teachers'"
 var groups := [bank.patterns[expected], bank.patterns[entered]]
 var evidence: Array[Dictionary] = [{"word":expected, "entered":"TEACHERS’", "attempted":true, "correct":false, "helped":false}]
 var comparison := bank.suggested_practice(evidence, "The pilot’s helmet was nearby.")
 var draw: Array = comparison.get("rows", [])
 check(comparison.get("level") == "usage" and comparison.get("title") == "One owner or several" and
  draw.filter(func(row: Array) -> bool: return row[0] in groups[0].words).size() == 2 and
  draw.filter(func(row: Array) -> bool: return row[0] in groups[1].words).size() == 2 and
  draw.all(func(row: Array) -> bool: return row[0] not in [expected, entered, "pilot's"]),
  "A known mix-up draws two fresh examples per side and avoids the written spellings and visible clue words")
 var fallback := bank.suggested_practice(evidence, " ".join(groups[1].words))
 check(not fallback.is_empty() and not fallback.has("contrast") and fallback.rows.size() == 4,
  "A comparison that cannot supply both sides offers single-pattern practice")
 var seen: Array = bank.by_word[expected].items.map(func(row: Array) -> String: return row[0])
 seen.erase(expected)
 bank.restore(seen)
 panel.journal = journal
 panel.open_station("spelling_bee")
 var bee = panel.spelling_bee
 click(panel, "Choose a level or skill")
 click(panel, "Easily confused words")
 click(panel, "Start adaptive here")
 var submitted := false
 for item: Array in bee.items:
  if item[0] == expected:
   panel.dictation_input.entry.text = "TEACHERS’"
   panel.dictation_input._refresh()
   panel.dictation_input._submit()
   submitted = true
  else:
   bee._answer(item[0])
 check(submitted and find_button(panel, "Practice pattern · ") == null and
  find_button(panel, "Next round · Prefixes and suffixes") != null,
  "An exact comparison is offered as the one suggestion alongside the adaptive next level")
 click(panel, "Practice comparison · One owner or several")
 check(bee.pattern_level == "usage" and bee.active_contrast.title == "One owner or several" and
  not bee.adaptive_round and bee.items.all(func(row: Array) -> bool: return row[0] not in [expected, entered]),
  "The comparison opens in its original level with different examples")
 for item: Array in bee.items:
  bee._answer(item[0])
 check(journal.spelling_bee_level == "building" and journal.bee_bank.review == [expected] and
  adaptive_feedback(panel, bee.active_contrast.explain) and find_button(panel, "Sentence practice · two blanks") != null,
  "Comparison results teach the distinction and offer sentence practice while retaining the saved adaptive level and retry")
 check(find_button(panel, "Continue adaptive · Prefixes and suffixes") != null, "Comparison results offer the saved adaptive level")
 click(panel, "Sentence practice · two blanks")
 click(panel, "Helper dictation")
 submit_sentence_word(panel, bee.sentences.parts[1])
 submit_sentence_word(panel, bee.sentences.parts[3])
 click(panel, "Continue adaptive · Prefixes and suffixes")
 check(bee.adaptive_round and bee.set_id == "building" and bee.items.size() == 8,
  "Sentence results continue at the promoted level after a comparison")

func verify_review_practice(panel: Control, path: String) -> void:
 var journal := Journal.new()
 journal.load_from(path)
 var bank := journal.bee_bank
 bank.load_bank()
 var evidence: Array[Dictionary] = [
  {"word":"teen", "entered":"tene", "attempted":true, "correct":false, "helped":false}
 ]
 var quick := bank.suggested_practice(evidence, "")
 check(quick.get("word") == "teen" and quick.get("level") == "long" and quick.get("rows", []).size() == 4 and
  quick.rows.all(func(row: Array) -> bool: return row[0] in bank.patterns.teen.words and row[0] != "teen"),
  "A quick-only miss can lead to four library words from its pattern")
 bank.restore_review(["bridge"], Journal.Bee.SETS)
 bank.followups["teacher's"] = {"step":0,"due":1}
 bank.followups.porridge = {"step":0,"due":panel._now() + 86400}
 var seen: Array = bank.by_word.bridge.items.map(func(row: Array) -> String: return row[0])
 seen.erase("sledge")
 bank.restore(seen)
 journal.spelling_bee_level = "clusters"
 panel.journal = journal
 panel.open_station("spelling_bee")
 var bee = panel.spelling_bee
 click(panel, "Start round · Blends and spelling choices")
 bee.pause_round()
 var checkpoint := journal.spelling_bee_round.duplicate(true)
 check("sledge" in checkpoint.words, "The unfinished adaptive round reserves an example from the same pattern")
 var recent := bank.recent.duplicate()
 click(panel, "Review my words")
 bee._answer("brige")
 var practice := find_button(panel, "Practice pattern · Final dge")
 check(practice != null and practice.get_index() < find_button(panel, "Hear bridge").get_parent().get_index() and
  bank.recent == recent, "An immediate miss offers short practice above the corrections without drawing a word yet")
 click(panel, "Practice pattern · Final dge")
 check(bee.set_id == bee.PATTERN and bee.items.size() == 4 and
  bee.items.all(func(row: Array) -> bool:
   var word: String = row[0]
   return word in bank.patterns.bridge.words and word not in ["bridge", "porridge"] and word not in checkpoint.words),
  "The review drill uses four different examples and holds back the original, scheduled, and paused spellings")
 for item: Array in bee.items:
  bee._answer(item[0])
 check(journal.spelling_bee_round == checkpoint and journal.spelling_bee_best.is_empty() and
  bank.review == ["bridge"] and bank.followups.has("porridge"),
  "Targeted review practice leaves the original retry, follow-up, and paused round ready")
 var retry := find_button(panel, "Retry original word")
 check(retry != null and retry.has_focus(), "Guided drill results put the original retry in focus")
 click(panel, "Next four words")
 check(bee.items.size() == 4 and bee.items.all(func(row: Array) -> bool:
  return row[0] != "bridge" and row[0] != "porridge" and row[0] not in checkpoint.words),
  "Repeating the drill keeps the original, scheduled, and paused words out of its examples")
 for item: Array in bee.items:
  bee._answer(item[0])
 click(panel, "Retry original word")
 check(bee.set_id == bee.REVIEW and bee.items == [bank.prompts.bridge] and not panel.section_title.text.contains("bridge"),
  "The original retry survives another short round and opens one covered prompt")
 bee._answer("")
 check(bank.review == ["bridge"] and journal.spelling_bee_round == checkpoint,
  "Skipping the direct retry leaves the same word waiting and keeps the paused round")
 click(panel, "Resume adaptive · Blends and spelling choices")
 bee.pause_round()
 click(panel, "Review due words")
 bee._answer("teachers'")
 click(panel, "Practice comparison · One owner or several")
 check(bee.set_id == bee.PATTERN and bee.active_contrast.get("title") == "One owner or several" and
  bee.items.size() == 4 and bee.items.filter(func(row: Array) -> bool: return row[0] in bank.patterns["teacher's"].words).size() == 2 and
  bee.items.all(func(row: Array) -> bool: return row[0] not in ["teacher's", "teachers'"]) and
  journal.spelling_bee_round == checkpoint and bank.review == ["bridge", "teacher's"],
  "A missed due spelling offers the comparison with two new words per side and keeps the exact retry")
 for item: Array in bee.items:
  bee._answer(item[0])
 var rotation: Array = bank.recent.duplicate()
 var start: int = panel._now()
 click(panel, "Retry original word")
 check(bee.items == [bank.prompts["teacher's"]] and bank.review == ["bridge", "teacher's"],
  "A comparison retries its own word even when an older word is first in the queue")
 bee._answer("teacher's")
 var reopened := Journal.new()
 reopened.load_from(path)
 var appointment: Dictionary = reopened.bee_bank.followups.get("teacher's", {})
 check(reopened.bee_bank.review == ["bridge"] and appointment.get("step") == 0 and
  appointment.get("due", 0) >= start + 86400 and appointment.get("due", 0) <= panel._now() + 86400 and
  reopened.bee_bank.recent == rotation and reopened.spelling_bee_round == checkpoint and reopened.spelling_bee_best.is_empty(),
  "The one-word retry schedules only that spelling and leaves the adaptive round and rotation intact")

func verify_result_listening(path: String) -> void:
 var panel := ListeningPanel.new()
 root.add_child(panel)
 panel.journal = Journal.new()
 panel.journal.load_from(path)
 panel.open_station("spelling_bee")
 var bee = panel.spelling_bee
 bee._start("building")
 var missed: Array = bee.items[0]
 var skipped: String = bee.items[1][0]
 var helped: String = bee.items[2][0]
 check(find_button(panel, "Hear " + missed[0]) == null, "No labeled correction before the round ends")
 bee._answer("zz")
 bee._answer("")
 bee._show_hint()
 bee._answer(helped)
 var correct: String = bee.items[3][0]
 for i in range(3, bee.items.size()):
  bee._answer(bee.items[i][0])
 var word := find_button(panel, "Hear " + missed[0])
 var buttons := panel.body.find_children("*", "Button", true, false).map(func(button: Button) -> String: return button.text)
 check(word != null and buttons.has("Hear " + skipped) and buttons.has("Hear " + helped) and not buttons.has("Hear " + correct),
  "Only wrong, skipped, and hinted words can be replayed")
 if word != null:
  word.grab_focus()
  await key(KEY_ENTER)
  check(panel.spoken == [missed[0], missed[0]], "Enter replays the corrected spelling")
  var sentence := word.get_parent().get_child(1) as Button
  sentence.grab_focus()
  await pad(JOY_BUTTON_A)
  var context: String = missed[1].replace("{word}", missed[0])
  check(panel.spoken == [context, ""] and panel.body.find_children("*", "Label", true, false).any(
   func(label: Label) -> bool: return label.visible and label.text.contains(context)),
   "Gamepad A reads the full sentence and makes the text available")
 var bank = panel.journal.bee_bank
 bank.followups[correct] = {"step":0,"due":1}
 bee._start(bee.FOLLOWUP)
 var alternate: String = bank.review_sentences[correct]
 check(bee.items == [[correct, alternate]], "Due review shows the alternate prompt")
 for item: Array in bee.items:
  bee._answer("zz")
 var delayed := find_button(panel, "Hear " + correct)
 check(delayed != null, "Due review offers the same listening controls")
 if delayed != null:
  delayed.get_parent().get_child(1).pressed.emit()
  check(alternate != bank.prompts[correct][1] and panel.spoken == [alternate.replace("{word}", correct), ""],
   "Replay uses the alternate sentence from the visit")
 panel.queue_free()


func run() -> void:
 var path := OS.get_environment("ECHO_VALLEY_TEST_SAVE")
 if path.is_empty() or FileAccess.file_exists(path) or "--test-session" not in OS.get_cmdline_user_args():
  quit(2)
  return
 var journal := Journal.new()
 journal.load_from(path)
 var bank = journal.bee_bank
 check(bank.load_bank() and bank.levels.size() == 16 and bank.skills.size() == 128 and bank.by_word.size() == 3801, "Complete skill library loads")
 check(bank.review_sentences.size() == 3813, "Every spelling has an alternate context")
 verify_review_vocabulary(bank)
 verify_rounds(bank)
 verify_patterns(bank)
 verify_contrasts(bank)
 verify_related(bank)
 verify_review_queue()
 verify_followups()
 var panel := BeePanel.new()
 root.add_child(panel)
 panel.journal = journal
 panel.open_station("spelling_bee")
 var bee = panel.spelling_bee
 var recorded := true
 for group: Dictionary in Journal.Bee.SETS.values():
  for row: Array in group.items:
   recorded = recorded and ResourceLoader.exists(Curriculum.audio_path(row[0]), "AudioStream")
 check(recorded, "Every quick round target has a bundled recording")
 click(panel, "Choose a level or skill")
 click(panel, "Vowel patterns")
 var first: String = bee.items[0][0]
 await key(KEY_F6)
 check(bee.set_id == "vowels" and panel.audio_reference.stream.resource_path == Curriculum.audio_path(first), "Recorded quick round and replay")
 click(panel, "Use in a sentence")
 for i in 8:
  bee._answer(bee.items[i][0])
 click(panel, "New round")
 check(bee.set_id == "vowels" and journal.spelling_bee_best == {"vowels":8}, "A recorded round repeats its chosen set and retains the best")
 await key(KEY_ESCAPE)
 click(panel, "Choose a level")
 click(panel, "First words")
 check(bank.recent.is_empty(), "Browsing uses no words")
 await key(KEY_ESCAPE)
 check(panel.mode == "bee_levels", "Back returns to levels")
 click(panel, "Easily confused words")
 click(panel, "Contractions with not")
 first = bee.items[0][0]
 var clue: String = bee.items[0][1].replace("{word}", "____")
 check(panel.body.find_children("*","Label",true,false).any(func(n: Label) -> bool:
  return n.visible and n.text == clue and not first in n.text), "Visible masked context")
 await pad(JOY_BUTTON_X)
 var mark: Button = panel.dictation_input.keyboard.get_child(26)
 mark.grab_focus()
 await pad(JOY_BUTTON_A)
 check(mark.text == "'" and panel.dictation_input.entry.text == "'", "Controller can enter apostrophes")
 await key(KEY_ESCAPE)
 click(panel, "Resume round")
 check(bee.items[0][0] == first and bank.recent == [first] and panel.dictation_input.entry.text == "'", "Resume preserves the spelling and consumes no extra word")
 for i in 8:
  panel.dictation_input.entry.text = bee.items[i][0].to_upper().replace("'", "’")
  panel.dictation_input._refresh()
  panel.dictation_input._submit()
 check(journal.spelling_bee_best.get("contractions") == 8, "Curly apostrophes and capitals accepted")
 click(panel, "New round")
 check(bee.set_id == "contractions" and not bee.items[0][0] in bank.recent.slice(0, 8), "New round keeps the chosen skill")
 await key(KEY_ESCAPE)
 click(panel, "Choose a level")
 click(panel, "Advanced spelling and editing")
 click(panel, "Mix all eight skills")
 var missed: Dictionary = bank.by_word[bee.items[0][0]]
 click(panel, "Reveal shuffled letters")
 check(bee.letter_hint.replace(" ", "") != bee.items[0][0] and not bee.letter_hint.is_empty(), "Silent practice offers unsolved letters")
 for i in 8:
  bee._answer("" if i == 0 else bee.items[i][0])
 check(not journal.spelling_bee_best.has("challenge"), "Hints leave the best unchanged")
 check(bank.review.size() == 1 and bank.review[0] == bee.items[0][0], "A skipped word enters review")
 click(panel, "Practice · " + missed.title)
 check(bee.set_id == missed.id, "Review leads back to the missed skill")
 var saved := Journal.new()
 saved.load_from(path)
 check(saved.spelling_bee_best == journal.spelling_bee_best and saved.bee_bank.recent == bank.recent, "Rotation and scores survive a reload")
 check(saved.bee_bank.review == bank.review, "Review survives a reload")
 panel.journal = saved
 panel.open_station("spelling_bee")
 var order: Array = saved.bee_bank.recent.duplicate()
 var scores: Dictionary = saved.spelling_bee_best.duplicate()
 click(panel, "Review my words")
 check(bee.items.size() == 1 and bee.items[0][0] == bank.review[0], "A single word can be reviewed without padding")
 click(panel, "Reveal shuffled letters")
 bee._answer(bee.items[0][0])
 check(saved.bee_bank.review == bank.review, "A hinted correct answer stays queued")
 click(panel, "Review my words")
 await key(KEY_ESCAPE)
 check(find_button(panel, "Resume round") != null and find_button(panel, "Review my words") == null, "Paused review has one way back")
 click(panel, "Resume round")
 bee._answer(bee.items[0][0])
 check(saved.bee_bank.review.is_empty() and saved.bee_bank.recent == order and saved.spelling_bee_best == scores, "Review clears without changing scores or fresh-word order")
 var delayed: String = bee.items[0][0]
 var after_retry := Journal.new()
 after_retry.load_from(path)
 check(after_retry.bee_bank.followups == saved.bee_bank.followups and after_retry.bee_bank.followups.has(delayed), "Saved follow-up survives closing and reopening")
 check(find_button(panel, "Practice · " + missed.title) != null and find_button(panel, "Review due words") == null, "Try related words while the exact spelling waits")
 saved.bee_bank.followups[delayed].due = 1
 click(panel, "Return to Spelling Bee")
 click(panel, "Review due words")
 check(bee.items.size() == 1 and bee.items[0][0] == delayed, "Due practice reopens only the delayed target")
 var second: String = saved.bee_bank.review_sentences[delayed]
 check(bee.items[0][1] == second and second != saved.bee_bank.prompts[delayed][1] and panel.body.find_children("*","Label",true,false).any(func(n: Label) -> bool:
  return n.text == second.replace("{word}", "____")), "New context is displayed with the spelling hidden")
 await key(KEY_ESCAPE)
 check(find_button(panel, "Resume round") != null and find_button(panel, "Review due words") == null, "Paused follow-up keeps one way back")
 click(panel, "Resume round")
 check(bee.items[0][1] == second, "Resuming keeps the same context")
 bee._answer(delayed)
 check(saved.bee_bank.followups[delayed].step == 1 and saved.bee_bank.recent == order and saved.spelling_bee_best == scores, "Delayed review advances without consuming rotation or bests")
 saved.bee_bank.followups[delayed].due = 1
 click(panel, "Return to Spelling Bee")
 click(panel, "Review due words")
 check(bee.items[0] == saved.bee_bank.prompts[delayed], "Next visit uses the unchanged library sentence")
 click(panel, "Skip word")
 check(saved.bee_bank.review == [delayed] and saved.bee_bank.followups.is_empty(), "A skipped follow-up returns to the retry queue")
 click(panel, "Review my words")
 bee._answer(delayed)
 click(panel, "Return to Spelling Bee")
 click(panel, "Choose a level")
 click(panel, "Academic word pairs")
 click(panel, "Close spellings")
 var target: String = bee.items[0][0]
 var partner: String = saved.bee_bank.partners[target]
 bee._answer("zz")
 for i in range(1, 8):
  bee._answer(bee.items[i][0])
 check(saved.bee_bank.review == [target] and panel.body.find_children("*", "Label", true, false).any(func(n: Label) -> bool:
  return n.text.contains(partner + " · ") and n.text.contains(target + " · ")), "A miss shows both sentences and queues the exact target")
 var reopened := Journal.new()
 reopened.load_from(path)
 check(reopened.bee_bank.review == [target] and not FileAccess.get_file_as_string(path).contains('"zz"'), "Save the target without storing the typed error")
 click(panel, "Review my words")
 bee._answer(target)
 saved.bee_bank.followups[target].due = 1
 saved.bee_bank.followups[partner] = {"step":0,"due":1}
 click(panel, "Return to Spelling Bee")
 click(panel, "Review due words")
 bee._answer("zz")
 bee._answer("zz")
 var corrected: String = saved.bee_bank.review_sentences[target].replace("{word}", target)
 var other: String = saved.bee_bank.review_sentences[partner].replace("{word}", partner)
 check(panel.body.find_children("*","Label",true,false).any(func(n: Label) -> bool:
  return n.text.contains(corrected) and n.text.contains(other)), "Two missed partners share one correction with both presented sentences")
 saved.bee_bank.followups.sunset = {"step":0,"due":1}
 panel.open_station("spelling_bee")
 click(panel, "Review due words")
 click(panel, "Skip word")
 var unpaired: String = saved.bee_bank.review_sentences.sunset.replace("{word}", "sunset")
 check(panel.body.find_children("*","Label",true,false).any(func(n: Label) -> bool:
  return n.text == unpaired), "An unpaired follow-up shows the correct spelling in its own context")
 check(saved.spelling_check_results.is_empty() and saved.course.observations.is_empty() and saved.fireflies == 0, "No assessment score or rewards")
 saved.bee_bank.restore_review(["bridge","teacher's","teen"], Journal.Bee.SETS)
 panel.open_station("spelling_bee")
 click(panel, "Review my words")
 for prompt: Array in bee.items:
  bee._answer(prompt[0])
 var before_order: Array = saved.bee_bank.recent.duplicate()
 var scheduled: Dictionary = saved.bee_bank.followups.duplicate(true)
 var before_best: Dictionary = saved.spelling_bee_best.duplicate()
 click(panel, "Try related words")
 var related: String = bee.items[0][0]
 var writing: String = saved.bee_bank.patterns[related].write
 check(bee.items.size() == 3 and related.ends_with("dge") and bee.items[0][2] == "bridge", "A short round covers corrected patterns in order")
 check(not panel.body.find_children("*","Label",true,false).any(func(n: Label) -> bool:
  return n.text.contains(related) or n.text.contains(writing)), "Comparison and writing task stay hidden before the attempt")
 await key(KEY_ESCAPE)
 click(panel, "Resume round")
 check(bee.items[0][0] == related and saved.bee_bank.recent.back() == related, "Pausing preserves the related word")
 bee._answer(related)
 click(panel, "Reveal shuffled letters")
 bee._answer(bee.items[1][0])
 click(panel, "Skip word")
 check(panel.body.find_children("*","Label",true,false).any(func(n: Label) -> bool:
  return n.text == writing), "Show the writing prompt after spelling")
 reopened.load_from(path)
 check(reopened.bee_bank.review == [bee.items[1][0],bee.items[2][0]] and reopened.bee_bank.followups == scheduled, "Only the new assisted and skipped targets enter review")
 check(reopened.bee_bank.recent.size() >= before_order.size() and reopened.bee_bank.recent.back() == bee.items[2][0] and reopened.spelling_bee_best == before_best, "Related practice advances regular history without recording a best")
 check(reopened.course.observations.is_empty() and reopened.spelling_check_results.is_empty() and reopened.fireflies == 0 and find_button(panel, "Try related words") == null, "No score, rewards, observations or recursive challenge")
 panel.journal = Journal.new()
 panel.open_station("spelling_bee")
 check(find_button(panel, "Resume round") == null and panel.journal.bee_bank.recent.is_empty() and find_button(panel, "Review my words") == null and panel.journal.bee_bank.followups.is_empty(), "Player histories are separate")
 var adaptive_path := path + "-adaptive.json"
 if FileAccess.file_exists(adaptive_path):
  quit(2)
  return
 verify_adaptive_pattern_choice()
 verify_adaptive(panel, adaptive_path)
 var resume_path := path + "-resume.json"
 if FileAccess.file_exists(resume_path):
  quit(2)
  return
 verify_adaptive_resume(panel, resume_path)
 var detour_path := path + "-adaptive-detour.json"
 if FileAccess.file_exists(detour_path):
  quit(2)
  return
 verify_adaptive_review_detour(panel, detour_path)
 var suggestion_path := path + "-suggestion.json"
 if FileAccess.file_exists(suggestion_path):
  quit(2)
  return
 verify_suggested_pattern(panel, suggestion_path)
 var comparison_path := path + "-comparison-suggestion.json"
 if FileAccess.file_exists(comparison_path):
  quit(2)
  return
 verify_suggested_comparison(panel, comparison_path)
 var review_practice_path := path + "-review-practice.json"
 if FileAccess.file_exists(review_practice_path):
  quit(2)
  return
 verify_review_practice(panel, review_practice_path)
 var pattern_path := path + "-patterns.json"
 if FileAccess.file_exists(pattern_path):
  quit(2)
  return
 await verify_pattern_menu(panel, pattern_path)
 var sentence_path := path + "-sentences.json"
 if FileAccess.file_exists(sentence_path):
  quit(2)
  return
 await verify_sentence_practice(panel, sentence_path)
 var lesson_path := path + "-lessons.json"
 if FileAccess.file_exists(lesson_path):
  quit(2)
  return
 panel.hide()
 await verify_all_lessons()
 await verify_lesson_practice(panel, lesson_path)
 var review_path := path + "-review-print.json"
 if FileAccess.file_exists(review_path):
  quit(2)
  return
 verify_review_print(review_path)
 await verify_result_listening(path + "-listen.json")
 print("SPELLING_BEE ", JSON.stringify({"checks":checks,"failures":failures}))
 quit(0 if failures.is_empty() else 1)
