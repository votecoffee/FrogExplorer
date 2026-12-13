extends "res://scripts/activities/echo_valley_smoke.gd"
## Headless practice check. Requires an imported copy and an unused test save.
const BeePanel = preload("res://scripts/activities/echo_valley_panel.gd")

func verify_rounds(bank: RefCounted) -> void:
 var draws := 0
 for id: String in bank.skills:
  var skill: Dictionary = bank.skills[id]
  bank.restore(null)
  var seen := {}
  var order := []
  for i in 3:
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
    draws += 1
 check(draws == 104 * 24, "Cycle through every focused pool and reuse the oldest words")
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

func run() -> void:
 var path := OS.get_environment("ECHO_VALLEY_TEST_SAVE")
 if path.is_empty() or FileAccess.file_exists(path) or "--test-session" not in OS.get_cmdline_user_args():
  quit(2)
  return
 var journal := Journal.new()
 journal.load_from(path)
 var bank = journal.bee_bank
 check(bank.load_bank() and bank.levels.size() == 13 and bank.skills.size() == 104 and bank.by_word.size() == 1673, "Complete skill library loads")
 verify_rounds(bank)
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
 click(panel, "Start round")
 var first: String = bee.items[0][0]
 await key(KEY_F6)
 check(bee.set_id == "vowels" and panel.audio_reference.stream.resource_path == Curriculum.audio_path(first), "Recorded quick round and replay")
 click(panel, "Use in a sentence")
 for i in 8:
  bee._answer(bee.items[i][0])
 click(panel, "New round")
 check(bee.set_id == "longer" and journal.spelling_bee_best == {"vowels":8}, "Quick round advancement and best")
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
 click(panel, "Show shuffled letters")
 check(bee.letter_hint.replace(" ", "") != bee.items[0][0] and not bee.letter_hint.is_empty(), "Silent practice offers unsolved letters")
 for i in 8:
  bee._answer("" if i == 0 else bee.items[i][0])
 check(not journal.spelling_bee_best.has("challenge"), "Hints leave the best unchanged")
 click(panel, "Practice · " + missed.title)
 check(bee.set_id == missed.id, "Review leads back to the missed skill")
 var saved := Journal.new()
 saved.load_from(path)
 check(saved.spelling_bee_best == journal.spelling_bee_best and saved.bee_bank.recent == bank.recent, "Rotation and scores survive a reload")
 check(saved.spelling_check_results.is_empty() and saved.course.observations.is_empty() and saved.fireflies == 0, "No assessment score or rewards")
 panel.journal = Journal.new()
 panel.open_station("spelling_bee")
 check(find_button(panel, "Resume round") == null and panel.journal.bee_bank.recent.is_empty(), "Player histories are separate")
 print("SPELLING_BEE ", JSON.stringify({"checks":checks,"failures":failures}))
 quit(0 if failures.is_empty() else 1)
