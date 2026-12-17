extends RefCounted
## The helper keeps the screen and the learner writes on paper. The key is
## visible for one word at a time and never contributes learner exposure.
const Record = preload("res://scripts/activities/echo_valley_bee_check_record.gd")
const Starts = preload("res://scripts/activities/echo_valley_bee_starts.gd")
const Practice = preload("res://scripts/activities/echo_valley_bee_practice.gd")
const Lessons = preload("res://scripts/activities/echo_valley_bee_lessons.gd")
const Bank = preload("res://scripts/activities/echo_valley_bee_bank.gd")
const PAGE := 8
const ADVICE := {
 "miss":"Teach the marked letters. Work through a different word together.",
 "part":"Keep the focus letters. Compare the rest of the spelling with the model.",
 "help":"Offer less help on the next try. Wait before giving a letter.",
 "whole":"Apply the pattern in a new sentence. Try the other check on a later day.",
 "":"No independent result yet. Leave unclear responses unmarked."
}
const HEADINGS := {"miss":"Teach the focus", "part":"Check other letters", "help":"Try with less help",
 "whole":"Apply in writing", "":"Skipped only"}
const CHOICES := {
 "whole":"Whole word\nAll correct",
 "part":"Focus only\nOther letters missed",
 "miss":"Revisit focus\nMarked letters missed"
}

var panel: Control
var book := Record.new()
var starts := Starts.new()
var practice := Practice.new()
var from_start := false
var card := {}
var from_plan := false
var page := 0
var owner: RefCounted
var player_path := ""

func _lessons() -> Lessons:
 return panel.spelling_bee.lessons

func _start(host: Control) -> bool:
 panel = host
 if not _lessons().load_cards(host) or not book.load_keys(_lessons(), panel.journal.bee_bank):
  panel.footer.text = "Pattern checks are unavailable. You can still play spelling rounds."
  return false
 if owner != panel.journal or player_path != panel.journal.path or book.error != OK:
  owner = panel.journal
  player_path = owner.path
  card = {}
  starts = Starts.new()
  book.restore(player_path)
 if book.error != OK:
  panel.footer.text = "Could not load check notes. The saved file is untouched."
  return false
 return true

func _heading(mode: String, title: String, back_title: String) -> void:
 panel._begin_screen(mode, "Pattern checks  /  " + title)
 panel.back_button.text = back_title
 if book.path.is_empty():
  panel.footer.text = "Guest session · Marks last only for this session."

func _caption(entry: Dictionary) -> String:
 return _lessons()._name(entry.lesson, _lessons()._pending())

func after_lesson(host: Control, key: String) -> void:
 if _start(host):
  from_start = false
  from_plan = false
  show_card(book.cards[key])

func find_start(host: Control) -> void:
 if _start(host):
  from_start = false
  from_plan = false
  starts.open(host)

func start_card(entry: Dictionary) -> void:
 from_start = true
 show_card(entry)

func browse(host: Control) -> void:
 if not _start(host):
  return
 from_start = false
 from_plan = false
 var level: String = panel.spelling_bee.viewed_level
 _heading("bee_patterns", panel.journal.bee_bank.levels[level].title, "Choose a skill")
 panel._label(panel.body, "For a helper · Keep the screen facing you. Give the learner paper. Choose one to three words. Use the other check on a later day.")
 panel._label(panel.body, "Record practice only. These marks leave placement, scores and review dates unchanged.", 18)
 var first: Button
 for lesson: Dictionary in _lessons().by_level[level]:
  var entry: Dictionary = book.cards[lesson.key]
  var counts := book.report(entry.a + entry.b)
  var suffix := "" if counts.untried == 6 else " · %d marked" % (6 - counts.untried)
  var button: Button = panel._button(panel.body, _caption(entry) + suffix, show_card.bind(entry))
  if first == null or entry == card:
   first = button
 if first != null:
  first.grab_focus()

func show_plan(host: Control, start := 0) -> void:
 if not _start(host):
  return
 from_start = false
 from_plan = true
 var entries := book.plan()
 page = clampi(start, 0, maxi(0, ((entries.size() - 1) / PAGE) * PAGE))
 _heading("bee_results", "My pattern plan", "Spelling Bee")
 panel._label(panel.body, "For a helper · Choose a pattern to see the evidence, continue a check or teach the lesson.", 20)
 if entries.is_empty():
  panel._label(panel.body, "Choose a starting activity or open Pattern checks in a level you know.")
  panel._button(panel.body, "Find a starting point", find_start.bind(panel)).grab_focus()
  panel._button(panel.body, "Choose a level or skill", panel.spelling_bee.show_levels)
  return
 var stop := mini(page + PAGE, entries.size())
 panel._label(panel.body, "Patterns %d to %d of %d · Focus misses first. Skips alone suggest no lesson." % [page + 1, stop, entries.size()], 18)
 var first: Button
 for entry: Dictionary in entries.slice(page, stop):
  var item: Dictionary = book.cards[entry.key]
  var text := _caption(item) + " · " + str(HEADINGS[entry.reason])
  var button: Button = panel._button(panel.body, text, show_card.bind(item))
  if first == null or item == card:
   first = button
 var row: HBoxContainer = panel._row(panel.body)
 if page > 0:
  panel._button(row, "Previous patterns", show_plan.bind(panel, page - PAGE))
 if stop < entries.size():
  panel._button(row, "More patterns", show_plan.bind(panel, page + PAGE))
 if not book.path.is_empty():
  panel._button(row, "Export for offline caller", _export_prompt)
 first.grab_focus()

func _export_prompt() -> void:
 _heading("bee_check_export", "Private copy", "My pattern plan")
 panel._label(panel.body, "This copy includes the checked words, helper marks and dates. Store it privately. It contains no game scores or guided visits.")
 panel._label(panel.body, "In Guided visits in the offline caller, open the same learner’s progress first. Choose Add game checks to preserve visits and review dates.")
 panel._button(panel.body, "Cancel", back).grab_focus()
 panel._button(panel.body, "Save a local copy", _export)

func _export() -> void:
 var path := book.export_copy()
 if path.is_empty():
  panel.footer.text = "Could not save a copy. Your check notes are unchanged."
  return
 _heading("bee_check_export", "Copy saved", "My pattern plan")
 panel._label(panel.body, "In the offline caller, choose Guided visits and Add game checks. Changes there stay separate.")
 panel._label(panel.body, path, 17, panel.MINT)
 panel._button(panel.body, "Open export folder", panel._open_export_folder.bind(path.get_base_dir()))
 panel._button(panel.body, "Return to plan", back).grab_focus()

func back() -> void:
 if panel.mode == "bee_check_word":
  show_card(card)
 elif from_start:
  from_start = false
  starts.show_route()
 elif from_plan:
  show_plan(panel, page)
 else:
  browse(panel)

func _summary(form: String, counts: Dictionary) -> String:
 var line := "No independent attempts"
 if counts.independent:
  line = "Focus %d/%d · Whole word %d/%d" % [counts.focus, counts.independent, counts.whole, counts.independent]
 return "Check %s · %s\nHelp %d · Skip %d · Untried %d" % [form.to_upper(), line, counts.help, counts.skip, counts.untried]

func show_card(entry: Dictionary, last_form := "") -> void:
 card = entry
 var back_title := "My pattern plan" if from_plan else "Choose a pattern"
 _heading("bee_check", card.lesson.key, "Starting guide" if from_start else back_title)
 panel._label(panel.body, _caption(card), 23, panel.GOLD)
 panel._label(panel.body, "Helper only · Keep the screen out of view. Reveal one word to dictate or change its latest result.", 18)
 var pending := _lessons()._pending()
 var held := false
 var first: Button
 var next: Button
 var columns: HBoxContainer = panel._row(panel.body)
 for form: String in ([starts.form] if from_start else ["a", "b"]):
  var column := VBoxContainer.new()
  column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  columns.add_child(column)
  panel._label(column, _summary(form, book.report(card[form])), 18, panel.MINT)
  for i in 3:
   var item: Dictionary = card[form][i]
   var slot := "%s%d" % [form.to_upper(), i + 1]
   var saved: Dictionary = book.marks.get(item.word, {})
   var status := "Not tried" if saved.is_empty() else "%s · %s" % [Record.LABELS[saved.mark], saved.date]
   if pending.has(item.word):
    panel._label(column, slot + " · " + status + " · Finish review or paused word first", 17)
    held = true
    continue
   var button: Button = panel._button(column, "Reveal " + slot + " · " + status, _reveal.bind(item, slot))
   if first == null:
    first = button
   if saved.is_empty() and next == null and (last_form.is_empty() or last_form == form):
    next = button
 var counts := book.report(card[starts.form] if from_start else card.a + card.b)
 var reason := book.reason(counts)
 if from_start:
  var advice: Dictionary = starts.catalog.actions[Starts.action(counts)]
  panel._label(panel.body, advice.title + " · " + advice.note, 19)
 if not reason.is_empty():
  if not from_start:
   panel._label(panel.body, ADVICE[reason])
  if not _lessons()._blocked(card.lesson, pending):
   panel._button(panel.body, "Teach this pattern", _lessons()._open.bind(card.lesson))
  else:
   panel._label(panel.body, "Finish review or paused words to unlock this lesson.", 17)
 if held:
  panel._label(panel.body, "Held words stay covered. You may use the other slots.", 17)
 panel._button(panel.body, "More practice · " + card.lesson.key, practice.open.bind(panel, card.lesson.key))
 if not book.marks.is_empty():
  panel._button(panel.body, "My pattern plan", show_plan.bind(panel))
 if next != null:
  next.grab_focus()
 elif not last_form.is_empty() or first == null:
  panel.back_button.grab_focus()
 else:
  first.grab_focus()

func _reveal(item: Dictionary, slot: String) -> void:
 var pending := _lessons()._pending()
 if pending.has(item.word):
  show_card(card)
  return
 _heading("bee_check_word", card.lesson.key + " · " + slot, "Cover key")
 panel._label(panel.body, "Helper only · Say the word, read the sentence and repeat the word. Keep the key hidden.", 17)
 Lessons.show_spelling(panel, item.marked)
 var sentence := Bank.cover_spellings(item.sentence, pending)
 panel._label(panel.body, sentence, 21)
 if sentence != item.sentence:
  panel._label(panel.body, "The … hides another review word. Return later if the meaning is unclear.", 17, panel.GOLD)
 panel._label(panel.body, Bank.cover_spellings(card.focus, pending), 18, panel.MINT)
 var bank = panel.journal.bee_bank
 if item.word in bank.recent or bank.followups.has(item.word):
  panel._label(panel.body, "This word has appeared in practice. Note prior exposure.", 17, panel.GOLD)
 var saved: Dictionary = book.marks.get(item.word, {})
 if not saved.is_empty():
  panel._label(panel.body, "Last · %s · %s. A new mark replaces this result." % [Record.LABELS[saved.mark], saved.date], 17)
 panel._label(panel.body, "Independent spelling", 17, panel.MINT)
 var independent: HBoxContainer = panel._row(panel.body)
 for mark: String in CHOICES:
  var button: Button = panel._button(independent, CHOICES[mark], _mark.bind(item.word, mark))
  button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 var other: HBoxContainer = panel._row(panel.body)
 panel._button(other, "Needed help", _mark.bind(item.word, "help"))
 panel._button(other, "Skipped", _mark.bind(item.word, "skip"))
 panel._button(other, "Cover without marking", back).grab_focus()
 if not saved.is_empty():
  panel._button(other, "Remove this result", _confirm_remove.bind(item.word))

func _confirm_remove(word: String) -> void:
 _heading("bee_check_word", card.lesson.key, "Cancel")
 panel._label(panel.body, "Remove the last mark and date for this word? Other results will stay in place.")
 panel._button(panel.body, "Keep result", back).grab_focus()
 panel._button(panel.body, "Confirm removal", _mark.bind(word, "remove"))

func _mark(word: String, mark: String) -> void:
 if panel.mode != "bee_check_word" or panel.journal != owner or player_path != panel.journal.path:
  return
 var result := book.record(word, mark)
 var form := "a" if card.a.any(func(item: Dictionary) -> bool: return item.word == word) else "b"
 show_card(card, form)
 if result != OK:
  panel.footer.text = "Mark not saved. Previous records kept. " + error_string(result)
