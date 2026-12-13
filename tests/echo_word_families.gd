extends "res://scripts/activities/echo_valley_smoke.gd"
## Run with --headless --script <absolute path> -- --no-ros --test-session
## Set ECHO_VALLEY_TEST_SAVE to an unused path in an isolated test profile.
const FamilyPanel = preload("res://scripts/activities/echo_valley_panel.gd")
const Families = preload("res://scripts/activities/echo_valley_word_families.gd")

func _cycles(bank: Families) -> void:
 var groups := 0
 var turns := 0
 for id: String in bank.decks:
  var deck: Dictionary = bank.decks[id]
  for index in range(-1, deck.groups.size()):
   var pool := bank.pool_for(id, index)
   bank.restore(null)
   var seen := {}
   var first := ""
   for i in pool.size():
    var word := bank.draw_word(id, index)
    if i == 0:
     first = word
    if not word in pool or seen.has(word):
     check(false, "Premature repeat or wrong group in " + id)
     return
    seen[word] = true
    turns += 1
    var tiles := Families.shuffled_letters(word)
    var sorted := word.split("")
    sorted.sort()
    if "".join(tiles) == word:
     check(false, "Pre-solved order in " + word)
     return
    tiles.sort()
    if "".join(tiles) != "".join(sorted):
     check(false, "Missing letter in " + word)
     return
   if bank.draw_word(id, index) != first:
    check(false, "Expected the oldest word in " + id)
    return
   if index >= 0:
    groups += 1
 check(groups == 1661 and turns == 37086, "Every deck and group cycles through its entire pool")
 bank.restore(["bogus", 7, "mat", "sat", "mat"])
 check(bank.recent == ["mat", "sat"] and bank.draw_word("invalid", -1) == "", "Ignore stale words and unknown groups")
 check(bank.draw_word("short-a", 999) == "" and bank.recent.size() == 2, "Bad group leaves history alone")
 bank.restore(null)
 var recent_word := bank.draw_word("short-a", 0)
 var distinct := {}
 for i in bank.pool_for("short-a", -1).size() - 1:
  distinct[bank.draw_word("short-a", -1)] = true
 check(not distinct.has(recent_word) and distinct.size() == bank.pool_for("short-a", -1).size() - 1, "A mixed deck respects words seen in one group")

func run() -> void:
 var fixture := OS.get_environment("ECHO_VALLEY_TEST_SAVE")
 if fixture.is_empty() or FileAccess.file_exists(fixture) or "--test-session" not in OS.get_cmdline_user_args():
  quit(2)
  return
 var bank := Families.new()
 check(bank.load_bank() and bank.decks.size() == 143, "The practice bank is available")
 _cycles(bank)
 var panel := FamilyPanel.new()
 root.add_child(panel)
 var journal := Journal.new()
 journal.load_from(fixture)
 panel.journal = journal
 var state = journal.course
 var baseline: Dictionary = state.snapshot().duplicate(true)
 var families = panel.course_view.family_view
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Word families")
 for chapter: Dictionary in state.catalog.chapters:
  click(panel, chapter.name)
  check(panel.body.get_child_count() > 0, "Available choices for " + chapter.name)
  panel.course_view.back()
 click(panel, "Game patterns")
 check(panel.body.get_child_count() == 16, "All sixteen game patterns have word decks")
 click(panel, "Short a")
 check(state.word_families.recent.is_empty(), "Browsing consumes no words")
 click(panel, "-at")
 var first: String = families.word
 check(first.ends_with("at") and state.word_families.recent == [first], "The first shown word counts once")
 await pad(JOY_BUTTON_A)
 check(panel.mode == "course_family_build" and not first in panel.body.find_children("*","Label",true,false).map(func(n: Label) -> String: return n.text), "Cover the target with the controller")
 await pad(JOY_BUTTON_A)
 check(families.chosen.size() == 1, "Controller uses one letter")
 click(panel, "Undo a letter")
 check(families.chosen.is_empty(), "Undo returns the tile")
 for button: Button in families.tiles:
  button.pressed.emit()
 check("Try changing" in families.hint.text, "Incorrect order invites a retry")
 click(panel, "Look again")
 check(families.word == first and state.word_families.recent.size() == 1, "Look again keeps the word")
 click(panel, "Cover and build")
 for letter in first:
  for tile: Button in families.tiles:
   if not tile.disabled and tile.text == letter:
    tile.pressed.emit()
    break
 check(families.draft.text == first and "matches" in families.hint.text, "Rebuild the target")
 click(panel, "Next word")
 check(families.word != first, "Next word advances")
 for i in 3:
  click(panel, "Next word")
 click(panel, "Finish round")
 check(state.word_families.recent.size() == 5, "The end screen draws no extra word")
 click(panel, "Another round")
 check(state.word_families.recent.size() == 6, "Another round continues the queue")
 await key(KEY_ESCAPE)
 check(panel.mode == "course_family_groups", "Escape returns to the selected pattern")
 panel.course_view.back()
 panel.course_view.back()
 click(panel, "Shared play")
 check(panel.body.get_child_count() == 4, "All four helper activities are available")
 click(panel, "Shared play · first sounds")
 click(panel, "Start with m")
 check(panel.body.get_child(0).text == bank.decks["first-sounds"].prompt, "Show the helper's sound prompt")
 var spoken: String = families.word
 await pad(JOY_BUTTON_A)
 check(panel.mode == "course_family_read" and families.word != spoken, "Shared play advances without requiring tiles")
 click(panel, "Cover and build")
 check(panel.mode == "course_family_build", "Building remains optional in shared play")
 for i in 4:
  panel.course_view.back()
 click(panel, "Family review")
 check(panel.body.get_child_count() == 6, "Five short vowels and long vowels are available for review")
 click(panel, "Short a · family review")
 click(panel, "Build from -at")
 check(families.word in bank.pool_for("review-a", 0) and families.total == 5, "Review a longer family in five-word rounds")
 var saved := Journal.new()
 saved.load_from(fixture)
 check(saved.course.word_families.recent == state.word_families.recent, "The rotation survives a disk reload")
 var other := Journal.new()
 check(other.course.word_families.recent.is_empty(), "Another player starts fresh")
 var after: Dictionary = state.snapshot()
 after.erase("family_recent")
 baseline.erase("family_recent")
 check(after == baseline and journal.fireflies == other.fireflies, "No test, mastery or reward changes")
 saved.course.restore(baseline)
 check(saved.course.word_families.recent.is_empty() and saved.course.available(), "Earlier saves have no practice queue")
 print("WORD_FAMILIES ", JSON.stringify({"checks":checks,"failures":failures}))
 quit(0 if failures.is_empty() else 1)
