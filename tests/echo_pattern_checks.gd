extends "res://scripts/activities/echo_valley_smoke.gd"
## Helper checks use an isolated, unused journal path and a separate local file.
const CheckPanel = preload("res://scripts/activities/echo_valley_panel.gd")
const Record = preload("res://scripts/activities/echo_valley_bee_check_record.gd")
const Starts = preload("res://scripts/activities/echo_valley_bee_starts.gd")

func _word(panel: Control) -> String:
 var labels: Array = panel.body.find_children("*", "RichTextLabel", true, false)
 return "" if labels.is_empty() else labels[0].get_parsed_text()

func _label_contains(panel: Control, text: String) -> bool:
 return panel.body.find_children("*", "Label", true, false).any(func(n: Label) -> bool: return n.text.contains(text))

func _keys(panel: CheckPanel, book: Record) -> void:
 var lessons = panel.spelling_bee.lessons
 var bank = panel.journal.bee_bank
 var rows: Array = JSON.parse_string(FileAccess.get_file_as_string(Record.SOURCE))
 var wrong := Record.new()
 rows[0].b[0] = rows[0].a[0]
 check(not wrong._index(lessons, bank, rows) and wrong.cards.is_empty() and wrong.targets.is_empty(),
  "Reject duplicate targets without publishing a partial library")
 var seen := {}
 var counts := 0
 var helper = panel.spelling_bee.checks
 for key: String in book.cards:
  var card: Dictionary = book.cards[key]
  if card.lesson.key != key or card.lesson != lessons.by_word[card.a[0].word]:
   check(false, "Check mapped to wrong lesson " + key)
   return
  helper.card = card
  for form: String in ["a", "b"]:
   counts += 1
   for i in 3:
    var item: Dictionary = card[form][i]
    var word: String = item.word
    var template: String = bank.prompts[word][1] if form == "a" else bank.review_sentences[word]
    helper._reveal(item, form.to_upper() + str(i + 1))
    if _word(panel) != word or seen.has(word) or word in card.lesson.words or not _label_contains(panel, template.replace("{word}", word)):
     check(false, "Incorrect key, context or duplicate in " + key)
     return
    seen[word] = true
  if counts % 12 == 0:
   await process_frame
 check(book.cards.size() == 222 and counts == 444 and seen.size() == 1332 and book.targets == seen,
  "All 444 forms use 1,332 distinct spellings and their assigned sentence")
 check(book.marks.is_empty() and panel.journal.course.exposures.is_empty(), "Viewing helper keys records no learner evidence")
 helper.card = {}

func _records(panel: CheckPanel, path: String) -> void:
 var book := Record.new()
 book.load_keys(panel.spelling_bee.lessons, panel.journal.bee_bank)
 check(book._valid_day("2024-02-29") and not book._valid_day("2025-02-29") and not book._valid_day("2024-2-29")
  and not book._valid_day("9999-12-31"), "Check dates are actual local calendar days, never future dates")
 check(book.record("invented", "whole") != OK and book.record("mat", "wrong") != OK and book.marks.is_empty(),
  "Reject unknown words and unknown helper choices")
 for mark: String in ["skip", "whole", "help", "part", "miss"]:
  book.record("mat", mark)
  check(book.plan().size() == 1 and book.plan()[0].reason == ("" if mark == "skip" else mark),
   "Updating a single result immediately rebuilds the plan · " + mark)
 book.record("fan", "part")
 book.record("lap", "whole")
 book.record("sat", "help")
 book.record("jam", "skip")
 var summary := book.report(book.cards.P002.a + book.cards.P002.b)
 check(summary.independent == 3 and summary.focus == 2 and summary.whole == 1 and summary.help == 1
  and summary.skip == 1 and summary.untried == 1, "Count only independent attempts, split focus and whole word")
 var codes := ["skip", "miss", "part", "whole", "help", "miss"]
 for i in codes.size():
  var card: Dictionary = book.cards.values()[i]
  if i != 1:
   book.record(card.a[0].word, codes[i])
 var order := book.plan().map(func(row: Dictionary) -> String: return row.key)
 check(order == ["P002","P006","P003","P005","P004","P001"], "Prioritize unresolved focus, other letters and help, with skip-only entries last")
 check(book.path.is_empty() and book.export_copy().is_empty(), "Guest work stays in memory")
 book.restore(path)
 var stale := Record.new()
 stale.load_keys(panel.spelling_bee.lessons, panel.journal.bee_bank)
 stale.restore(path)
 check(book.record("mat", "whole") == OK and stale.record("mat", "part") != OK and stale.marks.is_empty(),
  "A stale helper cannot replace notes created in another session")
 stale.restore(path)
 book.record("fan", "help")
 var before := FileAccess.get_file_as_string(book.path)
 check(stale.record("mat", "remove") != OK and FileAccess.get_file_as_string(book.path) == before,
  "Refuse a stale change to an existing file")
 var bad := '{"version":1,"checks":{"mat":{"mark":"help","date":"2024-02-30"}}}'
 var bad_path := path + "-invalid"
 Record._write(bad_path + ".pattern-checks.json", bad)
 stale.restore(bad_path)
 check(stale.error == ERR_FILE_CORRUPT and stale.record("mat", "miss") != OK and stale.marks.is_empty() and
  FileAccess.get_file_as_string(stale.path) == bad, "Unreadable records stay untouched")
 stale.restore(path.path_join("missing.json"))
 check(stale.record("mat", "whole") != OK and stale.marks.is_empty(), "A failed disk write leaves the plan unchanged")
 var index := 0
 for word: String in book.targets:
  book.marks[word] = {"mark":Record.LABELS.keys()[index % 5], "date":"2024-02-29"}
  index += 1
 var copy := book.export_copy()
 var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(copy))
 check(saved.format == Record.FORMAT and saved.rows == [] and saved.checks == book.marks and saved.checks.size() == 1332,
  "A full v2 transfer contains only helper marks, dates and empty visit rows")

func _starts(panel: CheckPanel) -> void:
 panel.journal = Journal.new()
 panel.open_station("spelling_bee")
 var helper = panel.spelling_bee.checks
 click(panel, "Find a starting point")
 var guide: Starts = helper.starts
 var book: Record = helper.book
 if guide.catalog.is_empty():
  check(false, "Starting guide loads")
  return
 var invalid := guide.catalog.duplicate(true)
 invalid.levels[0].patterns.reverse()
 check(not guide._valid(invalid), "Reject a mismatched pattern order")
 click(panel, "Preschool")
 for item: Dictionary in guide.catalog.play:
  check(_label_contains(panel, item.title) and find_button(panel, "Reveal") == null, "Unscored play · " + item.title)
  click(panel, "Next activity")
 await pad(JOY_BUTTON_B)
 click(panel, "Browse all levels")
 var skills := {}
 for item: Dictionary in guide.catalog.levels:
  click(panel, panel.journal.bee_bank.levels[item.id].title)
  for code: String in item.patterns:
   if find_button(panel, code) != null:
    skills[book.cards[code].lesson.row.skill] = true
  panel._back()
  await process_frame
 check(skills.size() == 128 and book.marks.is_empty() and book.path.is_empty(),
  "All skill choices are reachable without creating evidence or a guest file")
 await process_frame
 var last := find_button(panel, "Academic word pairs")
 var scroll := panel.body.get_parent() as ScrollContainer
 check(last != null and last.has_focus() and scroll.get_global_rect().encloses(last.get_global_rect()),
  "Return focus to the last skill level inside the visible scroll area")
 panel._back()
 click(panel, "K–1")
 click(panel, "P002")
 check(find_button(panel, "Reveal B1") == null and _label_contains(panel, "Try one word"),
  "Keep the other form covered")
 click(panel, "Reveal A1")
 click(panel, "Revisit focus")
 check(_label_contains(panel, "Check one more word"), "One miss invites another example")
 click(panel, "Reveal A2")
 click(panel, "Revisit focus")
 await key(KEY_ESCAPE)
 check(find_button(panel, "P002 · Short a · Compare the misses") != null, "Return to the same route with new advice")
 click(panel, "Switch to check B")
 click(panel, "P002 · Short a · Try one word")
 check(find_button(panel, "Reveal A1") == null and find_button(panel, "Reveal B1") != null,
  "Check B remains independent of A")
 click(panel, "Reveal B1")
 click(panel, "Focus only")
 check(_label_contains(panel, "Check other letters") and book.plan()[0].reason == "miss",
  "The guide uses one form while the plan still includes both")
 panel._back()
 panel._back()
 panel._back()
 check(panel.mode == "spelling_bee" and panel.journal.course.exposures.is_empty() and panel.journal.spelling_bee_best.is_empty(),
  "Exit to the same Bee with scores and course exposures unchanged")
 var outcomes := {}
 var options := ["", "skip", "help", "miss", "part", "whole"]
 var items: Array = book.cards.P002.a
 for i in 216:
  book.marks.clear()
  var state := i
  for item: Dictionary in items:
   var mark: String = options[state % 6]
   if mark != "":
    book.marks[item.word] = {"mark":mark}
   state = int(state / 6)
  var code := Starts.action(book.report(items))
  outcomes[code] = outcomes.get(code, 0) + 1
 check(outcomes == {"open":1, "skip":7, "help":37, "whole":19, "part":61, "mixed":66, "again":15, "repeat":10},
  "All 216 three-word combinations follow the shared advice rules")

func _more_practice(panel: CheckPanel) -> void:
 panel.journal = Journal.new()
 panel.open_station("spelling_bee")
 var bee = panel.spelling_bee
 var helper = bee.checks
 var practice = helper.practice
 var bank = panel.journal.bee_bank
 click(panel, "Choose a level or skill")
 click(panel, "First words")
 click(panel, "More practice")
 click(panel, "P002")
 var seen := {}
 var sets := 0
 for card: Dictionary in helper.book.cards.values():
  for batch: Array in practice.batches(card, bank):
   if batch.size() not in [2, 3]:
    check(false, "Unexpected size in " + card.lesson.key)
    return
   sets += 1
   for word: String in batch:
    if word in seen or helper.book.targets.has(word) or word in card.lesson.words or bee.lessons.by_word[word] != card.lesson:
     check(false, "Repeated or misplaced practice word " + word)
     return
    seen[word] = true
 check(seen.size() == 1803 and sets == 610, "Every extra practice word is outside both checks and all teaching examples")
 click(panel, "Set 1 · 3 words")
 check(_label_contains(panel, "I see a ____.") and _label_contains(panel, "Put oil in the ____.") and
  not _label_contains(panel, "pan"), "Both contexts hide the word before the first try")
 click(panel, "Study the word")
 check(_label_contains(panel, "pan"), "Study reveals the selected word")
 click(panel, "Cover and retry")
 check(not _label_contains(panel, "pan") and panel.dictation_input.entry.text.is_empty(), "Cover the studied spelling")
 await pad(JOY_BUTTON_X)
 check(panel.dictation_input.keyboard.visible, "More practice accepts the controller alphabet")
 var field = panel.dictation_input
 for letter in ["p", "a", "n"]:
  field._append(letter)
 field._submit()
 check(_label_contains(panel, "After study · Spelling matches"), "A covered retry keeps its study label")
 click(panel, "Next word")
 click(panel, "Pass")
 practice._answer("aunt", false)
 check(_label_contains(panel, "You wrote aunt") and _label_contains(panel, "ant"), "Feedback compares an attempt without grading")
 click(panel, "Finish set")
 check(panel.mode == "bee_practice_sets" and not _label_contains(panel, "aunt"), "End a set with feedback covered")
 check(panel.journal.spelling_bee_practice.keys() == ["pan", "ant"] and _label_contains(panel, "13 left"),
  "Both study and a miss count once. Pass and the typed response stay out of practice history")
 click(panel, "Continue · Set 1 · 1 word")
 check(practice.position == 1, "Continue skips the revealed answers, retaining the passed word")
 click(panel, "Study the word")
 check(_label_contains(panel, "dam") and find_button(panel, "Finish set") != null,
  "The last available word ends a partial set")
 click(panel, "Cover and retry")
 practice._answer("dam", true)
 check(_label_contains(panel, "After study · Spelling matches"), "A new history entry does not block a covered retry")
 click(panel, "Finish set")
 check(find_button(panel, "Continue · Set 2 · 3 words") != null, "Continue moves to the next unused set")
 click(panel, "Set 1 · 3 words")
 check(_label_contains(panel, "Put oil in the ____."), "A numbered set still repeats the original words")
 panel._back()
 bank.followups.pan = {"due":253402300799,"step":2}
 bank.review.append("dam")
 panel.journal.spelling_bee_round = {"words":["ant"], "marks":[]}
 practice.show_sets()
 check(find_button(panel, "Set 1") == null and find_button(panel, "Set 2") != null,
  "Hold immediate, future and paused words without renumbering the next set")
 panel.journal.spelling_bee_round.clear()
 practice.show_sets()
 click(panel, "Set 1 · 1 word")
 bank.review.append("ant")
 click(panel, "Study the word")
 check(panel.mode == "bee_practice_sets" and not _label_contains(panel, "ant"),
  "Recheck availability before a reveal")
 bank.review.clear()
 bank.followups.clear()
 practice.open(panel, "P122")
 click(panel, "Set 1")
 field = panel.dictation_input
 field.entry.text = "Friends’"
 field._refresh()
 field._submit()
 check(_label_contains(panel, "First try · Spelling matches"), "Preserve a plural possessive with a curly apostrophe")
 await key(KEY_ESCAPE)
 await pad(JOY_BUTTON_B)
 check(panel.mode == "bee_patterns" and find_button(panel, "P122") != null, "Back returns to the same practice level")
 check(bank.recent.is_empty() and bank.review.is_empty() and bank.followups.is_empty() and
  helper.book.marks.is_empty() and panel.journal.spelling_bee_best.is_empty(), "Practice creates no review, score or helper mark")

func _practice_history(panel: CheckPanel, path: String) -> void:
 panel.journal = Journal.new()
 panel.journal.load_from(path)
 panel.open_station("spelling_bee")
 var practice = panel.spelling_bee.checks.practice
 check(find_button(panel, "Last practice") == null, "No shortcut for an unused slot")
 practice.open(panel, "P009")
 click(panel, "Continue · Set 1")
 click(panel, "Pass")
 practice._answer("mistypedsample", false)
 var snapshot := FileAccess.get_file_as_string(path)
 check(not snapshot.contains("mistypedsample") and JSON.parse_string(snapshot).spelling_bee_practice == ["shrub"],
  "Save only the shown practice target at feedback, before next or back")
 panel.journal = Journal.new()
 panel.journal.load_from(path)
 panel.open_station("spelling_bee")
 practice = panel.spelling_bee.checks.practice
 click(panel, "Last practice · P009")
 var journal = panel.journal
 check(journal.spelling_bee_practice.keys() == ["shrub"] and find_button(panel, "Continue · Set 1 · 2 words") != null,
  "Player reload keeps a partial set by word")
 journal.bee_bank.review.append("shallow")
 practice.show_sets()
 click(panel, "Continue · Set 1 · 1 word")
 click(panel, "Study the word")
 check(_label_contains(panel, "shuffle"), "Skip a held spelling and a prior answer in the same set")
 click(panel, "Finish set")
 check(find_button(panel, "Continue · Set 2") != null, "Held words cannot stall the next set")
 journal.bee_bank.review.clear()
 practice.show_sets()
 click(panel, "Continue · Set 1 · 1 word")
 click(panel, "Study the word")
 check(_label_contains(panel, "shallow"), "A released word returns under its original number")
 practice.browse()
 check(not _label_contains(panel, "shallow") and panel.get_viewport().gui_get_focus_owner().text.contains("Last practice"),
  "Find the previous pattern without revealing its answer")
 practice.open(panel, "P126")
 click(panel, "Continue · Set 1")
 for i in 3:
  click(panel, "Study the word")
  click(panel, "Finish set" if i == 2 else "Next word")
 check(find_button(panel, "Continue") == null and find_button(panel, "Set 1") != null,
  "Exhausted patterns still allow repeats")
 var closed := FileAccess.get_file_as_string(path)
 journal.load_from(path + "-other")
 panel.open_station("spelling_bee")
 check(journal.spelling_bee_practice.is_empty() and find_button(panel, "Last practice") == null,
  "An unused slot starts without another learner's history")
 journal.load_from(path)
 check(journal.spelling_bee_practice.has("there've") and FileAccess.get_file_as_string(path) == closed,
  "Reloading apostrophes leaves the save intact")
 panel.open_station("spelling_bee")
 click(panel, "Last practice · P126")
 check(find_button(panel, "Continue") == null, "A finished pattern opens for repeats after reload")
 var raw: Dictionary = JSON.parse_string(closed)
 for history: Variant in [null, "shrub", ["shrub", 12, "shrub", "made-up"]]:
  raw.spelling_bee_practice = history
  var file := FileAccess.open(path + "-invalid", FileAccess.WRITE)
  file.store_string(JSON.stringify(raw))
  file.close()
  journal.load_from(path + "-invalid")
  check(journal.spelling_bee_practice.keys() == (["shrub"] if history is Array else []),
   "Ignore invalid practice history without failing a player load")

func _workflow(panel: CheckPanel, path: String) -> void:
 panel.journal = Journal.new()
 panel.journal.load_from(path)
 var journal = panel.journal
 journal.spelling_bee_level = "challenge"
 panel.open_station("spelling_bee")
 var bee = panel.spelling_bee
 click(panel, "Start round · Advanced spelling")
 bee._answer(bee.items[0][0])
 panel.dictation_input.entry.text = "draft"
 bee.pause_round()
 var checkpoint: Dictionary = journal.spelling_bee_round.duplicate(true)
 var bank = journal.bee_bank
 var due := {"lap":{"due":1,"step":1}, "fan":{"due":253402300799,"step":2}}
 bank.restore_review(["jam"], Journal.Bee.SETS, due)
 journal.save()
 var before := FileAccess.get_file_as_string(path)
 click(panel, "Find a starting point")
 click(panel, "K–1")
 click(panel, "P002")
 check(find_button(panel, "Reveal A3") == null and find_button(panel, "Reveal B1") == null,
  "A guide also protects review words and the other form")
 for i in 3:
  panel._back()
 click(panel, "Choose a level or skill")
 click(panel, "First words")
 click(panel, "Pattern checks")
 click(panel, "P002")
 var book: Record = bee.checks.book
 check(_word(panel).is_empty() and find_button(panel, "Reveal A3") == null and find_button(panel, "Reveal B2") == null,
  "The overview protects all answers and withholds due and immediate retries")
 await pad(JOY_BUTTON_A)
 check(_word(panel) == "mat" and _label_contains(panel, "Sit on the mat."), "Controller reveals just the selected word")
 await pad(JOY_BUTTON_B)
 check(_word(panel).is_empty() and book.marks.is_empty() and not FileAccess.file_exists(book.path),
  "Back covers the key without marking it or creating a file")
 click(panel, "Reveal A1")
 click(panel, "Focus only")
 check(panel.get_viewport().gui_get_focus_owner() == find_button(panel, "Reveal A2"),
  "After scoring, focus the next available word on the same form without revealing it")
 click(panel, "Reveal A2")
 check(_label_contains(panel, "appeared in practice"), "A future scheduled word carries a familiarity warning")
 click(panel, "Whole word")
 check(panel.get_viewport().gui_get_focus_owner() == panel.back_button, "Finish form A without prompting the helper to use B immediately")
 click(panel, "Reveal B1")
 check(_word(panel) == "sat" and _label_contains(panel, "The kids sat in a circle."), "Form B uses the second context")
 click(panel, "Needed help")
 click(panel, "Reveal B3")
 click(panel, "Skipped")
 check(_label_contains(panel, "Focus 2/2 · Whole word 1/2") and _label_contains(panel, "Help 1 · Skip 1 · Untried 1"),
  "Display separate denominators and saved marks for both forms")
 click(panel, "Reveal A1")
 click(panel, "Remove this result")
 click(panel, "Keep result")
 check(book.marks.mat.mark == "part", "Cancel removal keeps the result")
 click(panel, "Reveal A1")
 click(panel, "Remove this result")
 click(panel, "Confirm removal")
 check(not book.marks.has("mat") and book.marks.size() == 3, "Remove just the selected result")
 click(panel, "Reveal A1")
 click(panel, "Revisit focus")
 click(panel, "My pattern plan")
 check(find_button(panel, "P002 · Short a · Teach the focus") != null, "The helper can trace a focus miss to a specific lesson")
 click(panel, "Export for offline caller")
 click(panel, "Save a local copy")
 check(_label_contains(panel, ".json") and _label_contains(panel, "echo-valley-exports"), "Private export names a new local copy")
 click(panel, "Return to plan")
 click(panel, "P002")
 check(FileAccess.get_file_as_string(path) == before and journal.spelling_bee_round == checkpoint and
  bank.review == ["jam"] and bank.followups == due and journal.spelling_check_results.is_empty(),
  "All marks, removals, plan and export leave the player journal byte identical")
 click(panel, "Teach this pattern")
 check(_word(panel) == "bad", "Go directly from results to the matching covered lesson")
 click(panel, "Try together")
 click(panel, "Cover and spell")
 bee.lessons._answer("rap", false)
 click(panel, "Helper checks · P002")
 check(book.marks.mat.mark == "miss" and _word(panel).is_empty(), "A successful lesson never changes a helper mark")
 click(panel, "More practice · P002")
 click(panel, "Set 1")
 click(panel, "Study the word")
 check(book.marks.mat.mark == "miss" and journal.spelling_bee_round == checkpoint and
  bank.review == ["jam"] and bank.followups == due and journal.spelling_bee_level == "challenge",
  "Extra practice from a helper result preserves both records, review dates and adaptive level")
 bee.checks.after_lesson(panel, "P002")
 await key(KEY_ESCAPE)
 check(panel.mode == "bee_patterns" and find_button(panel, "P002 · Short a · 4 marked") != null,
  "A lesson returns to the correct level and the marked count")
 panel.open_station("spelling_bee")
 click(panel, "Resume round")
 check(panel.dictation_input.entry.text == "draft" and journal.spelling_bee_round == checkpoint,
  "Return to the original paused adaptive spelling and draft")
 bee.pause_round()
 panel.journal = Journal.new()
 panel.open_station("spelling_bee")
 click(panel, "My pattern plan")
 check(bee.checks.book.marks.is_empty() and find_button(panel, "P002") == null, "A new learner starts without another player's marks")
 panel.journal = Journal.new()
 panel.journal.load_from(path)
 panel.open_station("spelling_bee")
 click(panel, "My pattern plan")
 check(bee.checks.book.marks == book.marks and find_button(panel, "P002") != null, "Returning to a profile restores its own check file")
 click(panel, "P002")
 panel.journal.bee_bank.review.append("kids")
 click(panel, "Reveal B1")
 check(_label_contains(panel, "The … sat in a circle.") and not _label_contains(panel, "kids"),
  "The helper sees a covered sentence if another retry appears in its context")
 panel.journal.bee_bank.review.erase("kids")
 click(panel, "Cover without marking")
 panel.journal.bee_bank.followups.mat = {"step":0,"due":1}
 click(panel, "Reveal A1")
 check(_word(panel).is_empty() and find_button(panel, "Reveal A1") == null, "Recheck due words just before revealing the key")
 panel.journal.spelling_bee_round = {"words":["fan"], "marks":[]}
 bee.checks.show_card(bee.checks.card)
 check(find_button(panel, "Reveal A2") == null, "A paused adaptive word cannot be revealed")
 panel.journal.spelling_bee_round = checkpoint
 bee.checks.show_plan(panel)
 for i in 12:
  var entry: Dictionary = bee.checks.book.cards.values()[i]
  bee.checks.book.record(entry.a[0].word, "whole")
 bee.checks.show_plan(panel)
 click(panel, "More patterns")
 check(_label_contains(panel, "Patterns 9 to 12 of 12"), "The plan can page through more than eight patterns")
 click(panel, "Previous patterns")
 check(_label_contains(panel, "Patterns 1 to 8 of 12"), "Return to the start of the plan")

func run() -> void:
 var path := OS.get_environment("ECHO_VALLEY_TEST_SAVE")
 if path.is_empty() or "--test-session" not in OS.get_cmdline_user_args():
  quit(2)
  return
 for suffix in ["", ".pattern-checks.json", "-records.pattern-checks.json", "-records-invalid.pattern-checks.json",
  "-practice", "-practice-other", "-practice-invalid"]:
  if FileAccess.file_exists(path + suffix):
   quit(2)
   return
 var panel := CheckPanel.new()
 root.add_child(panel)
 panel.journal = Journal.new()
 panel.open_station("spelling_bee")
 click(panel, "My pattern plan")
 var book: Record = panel.spelling_bee.checks.book
 if book.cards.is_empty():
  check(false, "Pattern check library loads")
  quit(1)
  return
 await _keys(panel, book)
 _records(panel, path + "-records")
 await _starts(panel)
 await _more_practice(panel)
 _practice_history(panel, path + "-practice")
 await _workflow(panel, path)
 print("PATTERN_CHECKS ", JSON.stringify({"checks":checks,"failures":failures}))
 quit(0 if failures.is_empty() else 1)
