extends "res://scripts/activities/echo_valley_smoke.gd"
## Compare the shared subject observations against the offline first-visit cases.
const SubjectPanel = preload("res://scripts/activities/echo_valley_panel.gd")
const FIRST_VISITS := ["F121.hydro", "F123.fieldSteady"]
const DOMAINS := ["Spelling", "Whole-word reading", "Meaningful parts", "Stress", "Passage reading", "Meaning"]
const MARKS := ["Open", "Independent", "Needed support", "Uncertain", "Rehearsal", "Skipped"]
const ENTRIES := {"spelling":"Independent","word_reading":"Rehearsal","parts":"Uncertain",
 "stress":"Skipped","passage_reading":"Needed support"}

func _visible_labels(panel: Control) -> Array:
 return panel.body.find_children("*", "Label", true, false).filter(
  func(label: Label) -> bool: return label.visible).map(func(label: Label) -> String: return label.text)

func _open_subjects(panel: Control) -> void:
 panel.open_station("lesson")
 click(panel, "Word Study Course")
 click(panel, "Subject vocabulary")

func _reopen(panel: Control, path: String) -> void:
 var reopened := Journal.new()
 reopened.load_from(path)
 panel.journal = reopened
 check(not reopened.load_failed and reopened.course.available(), "Isolated journal reopens")
 _open_subjects(panel)
 click(panel, "Resume subject vocabulary")

func _exercise(panel: SubjectPanel, path: String, id: String, form: String) -> void:
 var card: Dictionary = panel.journal.course.catalog.secondary_cards[id]
 var item: Dictionary = card.forms[form]
 _open_subjects(panel)
 click(panel, card.title)
 click(panel, "Start Form " + form)
 var prompt: String = item.word + "\n" + item.cue
 check(prompt not in _visible_labels(panel), "Private dictation starts covered")
 click(panel, "Show dictation privately")
 check(prompt in _visible_labels(panel), "Helper can see the dictation key")
 click(panel, "Show reading words")
 check(_visible_labels(panel) == item.read, "Words are isolated from the cues")
 click(panel, "Show passage")
 check(_visible_labels(panel) == [item.passage], "The passage has no answer or helper notes")
 _reopen(panel, path)
 check(_visible_labels(panel) == [item.passage], "The same passage resumes without the key")
 click(panel, "Return to helper")
 check(panel.mode == "course_secondary_cover" and item.question not in _visible_labels(panel),
  "The learner hands back the screen before observations")
 click(panel, "Open private observations")
 var answer: String = item.answer + "\n" + item.note
 check(item.question in _visible_labels(panel) and answer not in _visible_labels(panel), "Answer remains covered")
 for domain: String in ENTRIES:
  var picker := panel.body.get_node_or_null("SubjectVocabulary_" + domain) as OptionButton
  if picker == null:
   check(false, "Missing subject field " + domain)
   return
  picker.select(MARKS.find(ENTRIES[domain]))
 panel.course_view.secondary.back()
 if id == FIRST_VISITS[0] and form == "A":
  var source := ProjectSettings.globalize_path(path)
  check(DirAccess.copy_absolute(source, source + ".paused") == OK, "Keep a paused copy for the restart test")
 _reopen(panel, path)
 check(panel.mode == "course_secondary_cover" and panel.journal.course.secondary_result(id, form).is_empty(),
  "An interrupted record stays a private draft")
 click(panel, "Open private observations")
 check((panel.body.get_node("SubjectVocabulary_passage_reading") as OptionButton).selected == 2,
  "Support survives the pause")
 click(panel, "Save observations")
 var saved := Journal.new()
 saved.load_from(path)
 check(saved.course.secondary_result(id, form).get("notes") == ENTRIES, "Five distinct observations and an open meaning")
 check(saved.course.exposures.has_all([item.word, item.term] + item.read), "Presented words survive reopening")
 check(saved.course.observations.is_empty() and saved.course.secondary_goals.is_empty()
  and saved.course.goals == ["F050.read"] and saved.course.next_prompt().lesson == "F050",
  "No score or goal changes and the earlier spelling draft is intact")

func _verify_restart(path: String) -> void:
 # A separate process reads both snapshots without presenting any more prompts.
 var paused := Journal.new()
 paused.load_from(path + ".paused")
 var draft := paused.course.secondary_draft
 check(not paused.load_failed and draft.get("id") == FIRST_VISITS[0] and draft.get("form") == "A"
  and draft.get("step") == "observations" and draft.get("notes") == ENTRIES, "Paused observations survive a restart")
 check(paused.course.secondary_records.is_empty(), "The paused draft was never counted as a result")
 var saved := Journal.new()
 saved.load_from(path)
 var course := saved.course
 check(not saved.load_failed and course.secondary_draft.is_empty() and course.secondary_records.size() == 4,
  "The completed journal has four visits and no open subject draft")
 for id: String in FIRST_VISITS:
  for form: String in ["A", "B"]:
   var item: Dictionary = course.catalog.secondary_cards[id].forms[form]
   check(course.secondary_result(id, form).get("notes") == ENTRIES
    and course.exposures.has_all([item.word, item.term] + item.read), "Restored notes and exposure for " + id + " " + form)
 check(course.goals == ["F050.read"] and course.next_prompt().get("lesson") == "F050"
  and course.observations.is_empty() and course.secondary_goals.is_empty(), "No new score or practice goal after restart")
 print("SUBJECT_RESTART ", JSON.stringify({"checks":checks,"failures":failures}))
 quit(0 if failures.is_empty() else 1)

func run() -> void:
 var path := OS.get_environment("ECHO_VALLEY_TEST_SAVE")
 if path.is_empty() or "--test-session" not in OS.get_cmdline_user_args():
  quit(2)
  return
 if "--verify-subject-reload" in OS.get_cmdline_user_args():
  if not FileAccess.file_exists(path) or not FileAccess.file_exists(path + ".paused"):
   quit(2)
   return
  _verify_restart(path)
  return
 for suffix in ["", ".tmp", ".other", ".other.tmp", ".paused"]:
  if FileAccess.file_exists(path + suffix):
   quit(2)
   return
 var panel := SubjectPanel.new()
 root.add_child(panel)
 panel.journal = Journal.new()
 panel.journal.load_from(path)
 var state := panel.journal.course
 var cards: Dictionary = state.catalog.secondary_cards
 var authored: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(state.Catalog.ROOT + "checks.json")).focus.secondary
 check(cards.size() == 26 and cards == authored and cards.has_all(FIRST_VISITS), "All 26 cards and both forms are indexed intact")
 check(state.SECONDARY_DOMAINS.values().slice(0, 6) == DOMAINS and state.SECONDARY_MARKS == MARKS,
  "The six shared fields and labels match the fieldbook")
 if not failures.is_empty():
  quit(1)
  return
 state.restore({"version":1,"goals":["F050.read"]})
 check(state.secondary_records.is_empty() and state.start("A", ["F050"], ["spell"]), "Older course record without subject fields")
 for id: String in FIRST_VISITS:
  for form: String in ["A", "B"]:
   _exercise(panel, path, id, form)
   await process_frame
 var first := Journal.new()
 first.load_from(path)
 check(first.course.secondary_records.size() == 4, "Both cards and both forms remain separate")
 var other := Journal.new()
 other.load_from(path + ".other")
 check(other.course.secondary_records.is_empty() and other.course.exposures.is_empty()
  and other.course.secondary_draft.is_empty() and other.course.goals.is_empty(), "A second profile starts empty")
 print("SUBJECT_VISITS ", JSON.stringify({"checks":checks,"failures":failures}))
 quit(0 if failures.is_empty() else 1)
