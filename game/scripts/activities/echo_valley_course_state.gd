extends RefCounted

const Catalog = preload("res://scripts/activities/echo_valley_course_catalog.gd")
const WordFamilies = preload("res://scripts/activities/echo_valley_word_families.gd")
const MARKS = preload("res://scripts/activities/echo_valley_word_check.gd").MARKS
const JOIN_MARKS := {"H":"Both parts work alone, join needs help", "C":"One part needs checking"}
const OWNERSHIP_MARKS := {"H":"Written number or ownership needs help", "M":"Meaning unclear"}
const MAX_TARGETS := 2
const NEXT_PRACTICE_LIMIT := 2
const BREAK_THRESHOLD := 2
const SOURCE_REVIEW_OPTIONS := ["Recovered", "Check again", "Supplied", "Unclear"]
const PAIR_STRESS_OPTIONS := ["Natural", "Local variant", "Check again", "Supported", "Unclear"]
const REVIEW_FIELDS := {
 "spelling":{"label":"Target spelling", "options":["As expected", "Plausible alternative", "Needs practice", "Supported", "Unclear"]},
 "pronunciation":{"label":"Vowel or ending", "options":["As expected", "Local variant", "Needs practice", "Supported", "Unclear"]},
 "base_word":{"label":"Base word", "options":SOURCE_REVIEW_OPTIONS},
 "base_spelling":{"label":"Base spelling", "options":SOURCE_REVIEW_OPTIONS},
 "other_part":{"label":"Other word part", "options":["Independent", "Check again", "Supplied", "Unclear"]},
 "part_meaning":{"label":"Part meaning", "options":["Explained", "Check again", "Supplied", "Unclear"]},
 "first_stress":{"label":"First word stress", "options":PAIR_STRESS_OPTIONS},
 "second_stress":{"label":"Second word stress", "options":PAIR_STRESS_OPTIONS},
 "related_word":{"label":"Related word", "options":SOURCE_REVIEW_OPTIONS},
 "spelling_change":{"label":"Spelling change", "options":["As expected", "Accepted variant", "Needs practice", "Supported", "Unclear"]},
 "affix_meaning":{"label":"Affix meaning", "options":["Explained", "Check again", "Supplied", "Unclear"]},
 "stress":{"label":"Stress", "options":["Natural", "Check again", "Supported", "Unclear"]},
 "meaning":{"label":"Word meaning", "options":["Understood", "Check meaning", "Supplied", "Unclear"]},
}
const SECONDARY_STEPS := ["dictation", "words", "passage", "observations"]
const SECONDARY_DOMAINS := {
 "spelling":"Spelling", "word_reading":"Whole-word reading", "parts":"Meaningful parts",
 "stress":"Stress", "passage_reading":"Passage reading", "meaning":"Meaning",
}
const SECONDARY_MARKS := ["Open", "Independent", "Needed support", "Uncertain", "Rehearsal", "Skipped"]
const EA_MARKS := {"I":"Independent", "H":"Word needed help", "O":"Different difficulty",
 "R":"Already seen or supplied", "S":"Skip"}

var catalog := Catalog.new()
var play := Catalog.Play.new(catalog.play_cards)
var first_steps := Catalog.FirstSteps.new(catalog.first_letters, catalog.first_words)
var syllables := Catalog.Syllables.new(catalog)
var endings := Catalog.Endings.new(catalog)
var derivation := Catalog.Derivation.new(catalog)
var alternatives := Catalog.Alternatives.new(catalog.alternative_lessons, catalog.alternative_cards)
var vowels := Catalog.Vowels.new(catalog.vowel_lessons, catalog.vowel_cards)
var consonants := Catalog.Consonants.new(catalog.consonant_lessons, catalog.consonant_cards)
var word_families := WordFamilies.new()
var draft: Dictionary = {}
var observations: Dictionary = {}
var focused_visits: Dictionary = {}
var exposures: Dictionary = {}
var recall_exposure_days: Dictionary = {}
var goals: Array[String] = []
var practice_order: Array[String] = []
var secondary_draft: Dictionary = {}
var secondary_records: Dictionary = {}
var secondary_goals: Array[String] = []
var ea_exposures: Dictionary = {}
var ea_draft: Dictionary = {}
var ea_observations: Dictionary = {}
var unreadable: Variant = null

func available() -> bool:
 return catalog.error.is_empty() and unreadable == null

func start(form: String, lessons: Array, directions: Array = Catalog.DIRECTIONS) -> bool:
 if not available() or not draft.is_empty() or form not in Catalog.FORMS or not _valid_check(lessons, directions):
  return false
 draft = _make_draft(form, lessons, directions)
 return true

func start_recall(id: String, form: String, direction: String, later_confirmed := false) -> bool:
 if not available() or not draft.is_empty() or not catalog.is_recall(id) or form not in Catalog.FORMS or direction not in Catalog.DIRECTIONS:
  return false
 var earlier := ""
 if form == "B":
  earlier = earlier_recall_day(id, direction)
  if earlier.is_empty() or not later_confirmed:
   return false
 draft = _make_draft(form, [id], [direction])
 if form == "B":
  draft.earlier_sample_day = earlier
 return true

func earlier_recall_day(id: String, direction: String) -> String:
 if not catalog.is_recall(id) or direction not in Catalog.DIRECTIONS:
  return ""
 var today := Time.get_date_string_from_system()
 var expected := catalog.prompt(id, "A", direction, 0)
 var latest := ""
 for visit: Variant in focused_visits.get(_route(id, direction), []):
  if not visit is Dictionary or visit.get("version") != 1 or visit.get("form") != "A":
   continue
  var day: Variant = visit.get("day")
  var items: Variant = visit.get("items")
  if not day is String or day.length() != 10 or day >= today or day <= latest or not items is Array or items.size() != 1:
   continue
  var item: Variant = items[0]
  if item is Dictionary and item.get("id") == expected.id and item.get("word") == expected.word and (
   item.get("presented") == true and item.get("rehearsal") == false and item.get("mark") in ["I", "H"]):
   latest = day
 return latest

func start_mixed(group: String, form: String, direction: String) -> bool:
 if not available() or not draft.is_empty() or form not in Catalog.FORMS or direction not in Catalog.DIRECTIONS:
  return false
 if not catalog.mixed_visits.has(group):
  return false
 draft = _make_draft(form, catalog.mixed_visits[group][form], [direction])
 draft.mixed_group = group
 return true

func mixed_group() -> String:
 return draft.get("mixed_group", "")

func completed_mixed_checks() -> Array:
 return [] if mixed_group().is_empty() else completed_checks().keys()

func completed_checks() -> Dictionary:
 var completed := {}
 if draft.is_empty():
  return completed
 for lesson: String in draft.lessons:
  var directions: Array[String] = []
  for direction: String in draft.directions:
   if direction in catalog.directions_for(lesson) and not _needs_prompt(lesson, draft.marks.get(_route(lesson, direction), [])):
    directions.append(direction)
  if not directions.is_empty():
   completed[lesson] = directions
 return completed

func _make_draft(form: String, lessons: Array, directions: Array) -> Dictionary:
 return {"form":form,"lessons":lessons.duplicate(),"directions":Catalog.CHECK_DIRECTIONS.filter(
  func(direction: String) -> bool: return direction in directions),"marks":{},"shown":{},"checked_parts":{},
  "written_choices":{},"ownership_review":{},"difficulty_streak":0}

# Capture every field that record_exposure can change. A sentence may expose
# more than one reserved word or overlap a different paused activity.
func print_checkpoint() -> Dictionary:
 return {"words":exposures.duplicate(),"days":recall_exposure_days.duplicate(),
  "families":ea_exposures.duplicate(),"rehearsal":ea_draft.get("rehearsal"),"shown":draft.get("shown",{}).duplicate()}

func restore_print_checkpoint(value: Dictionary) -> void:
 exposures = value.words
 recall_exposure_days = value.days
 ea_exposures = value.families
 if ea_draft.has("rehearsal"):
  ea_draft.rehearsal = value.rehearsal
 if draft.has("shown"):
  draft.shown = value.shown

func record_exposure(text: String) -> bool:
 if text.is_empty() or not available():
  return false
 var changed := false
 var item := next_prompt()
 var today := Time.get_date_string_from_system()
 for word: String in catalog.tokens(text):
  changed = _remember_word(word, today) or changed
  if not item.is_empty() and shown(item) and not rehearsal(item) and _target_word(item) == word:
   draft.shown[item.id] = true
   changed = true
 return changed

func next_prompt() -> Dictionary:
 if draft.is_empty():
  return {}
 for direction: String in draft.directions:
  for lesson: String in draft.lessons:
   if direction not in catalog.directions_for(lesson):
    continue
   var key := _route(lesson, direction)
   var marks: Array = draft.marks.get(key, [])
   if _needs_prompt(lesson, marks):
    var item := catalog.prompt(lesson, draft.form, direction, marks.size())
    item.route = key
    return item
 return {}

func _needs_prompt(lesson: String, marks: Array) -> bool:
 return marks.is_empty() or (marks == ["H"] and marks.size() < catalog.prompt_count(lesson))

func present() -> bool:
 var item := next_prompt()
 if item.is_empty() or draft.shown.has(item.id):
  return false
 var today := Time.get_date_string_from_system()
 var word := _target_word(item)
 if catalog.is_recall(item.lesson):
  draft.shown[item.id] = recall_exposure_days.get(word) == today
 else:
  draft.shown[item.id] = exposures.has(word)
 _remember_prompt(item, today)
 return true

func _target_word(item: Dictionary) -> String:
 return Catalog.normalize_word(item.answer if item.direction == "meaning" else item.word)

func _remember_word(word: String, day: String) -> bool:
 var changed := _remember_ea_exposure(word)
 if not catalog.probe_words.has(word):
  return changed
 changed = not exposures.has(word) or changed
 exposures[word] = true
 if catalog.recall_words.has(word) and not day.is_empty() and recall_exposure_days.get(word) != day:
  recall_exposure_days[word] = day
  changed = true
 return changed

func _remember_prompt(item: Dictionary, day := "") -> void:
 _remember_word(_target_word(item), day)
 var text := ""
 if item.direction == "meaning":
  for option: String in item.options:
   _remember_word(Catalog.normalize_word(option), day)
  text = item.word
 elif item.direction == "read":
  text = " ".join(item.get("lines", []))
 for word: String in catalog.tokens(text):
  _remember_word(word, day)

func _remember_ea_exposure(word: String) -> bool:
 var changed := false
 for root: String in Catalog.EA_FAMILY_ROOTS:
  if root not in word:
   continue
  if not ea_exposures.has(root):
   ea_exposures[root] = word
   changed = true
  if ea_draft.get("root") == root and ea_draft.get("shown") == true and not ea_draft.rehearsal:
   ea_draft.rehearsal = true
   changed = true
 return changed

func can_reserve_ea(root: String) -> bool:
 return available() and ea_draft.is_empty() and catalog.ea_families.has(root) and not ea_exposures.has(root) and not ea_observations.has(root)

func start_ea(root: String, direction: String, confirmed: bool) -> bool:
 if not confirmed or not can_reserve_ea(root) or direction not in Catalog.DIRECTIONS:
  return false
 ea_draft = {"root":root,"direction":direction,"shown":false,"rehearsal":false}
 return true

func present_ea() -> bool:
 if ea_draft.is_empty() or ea_draft.shown or ea_exposures.has(ea_draft.root):
  return false
 _remember_word(ea_draft.root, Time.get_date_string_from_system())
 ea_draft.shown = true
 return true

func finish_ea(mark: String) -> bool:
 if ea_draft.is_empty() or not EA_MARKS.has(mark) or (not ea_draft.shown and mark != "S"):
  return false
 if ea_draft.shown:
  ea_observations[ea_draft.root] = {"form":"Base","direction":ea_draft.direction,"mark":mark,
   "day":Time.get_date_string_from_system(),"rehearsal":ea_draft.rehearsal or mark == "R"}
 ea_draft = {}
 return true

func _restore_ea(value: Variant) -> void:
 if not value is Dictionary:
  return
 var seen: Variant = value.get("exposures")
 var records: Variant = value.get("observations")
 for root: String in Catalog.EA_FAMILY_ROOTS:
  var word: Variant = seen.get(root) if seen is Dictionary else null
  if word is String and root in word and catalog.tokens(word) == [word]:
   ea_exposures[root] = word
  var row: Variant = records.get(root) if records is Dictionary else null
  if not row is Dictionary or row.get("form") != "Base" or row.get("direction") not in Catalog.DIRECTIONS:
   continue
  var day: Variant = row.get("day")
  if EA_MARKS.has(row.get("mark")) and day is String and day.length() == 10 and row.get("rehearsal") is bool:
   ea_observations[root] = {"form":"Base","direction":row.direction,"mark":row.mark,"day":day,"rehearsal":row.rehearsal}
   _remember_word(root, "")
 var active: Variant = value.get("draft")
 if not active is Dictionary or not catalog.ea_families.has(active.get("root")) or active.get("direction") not in Catalog.DIRECTIONS:
  return
 if active.get("shown") is bool and active.get("rehearsal") is bool and not ea_observations.has(active.root):
  if active.shown:
   _remember_word(active.root, "")
  ea_draft = {"root":active.root,"direction":active.direction,"shown":active.shown,"rehearsal":active.rehearsal}

func shown(item: Dictionary) -> bool:
 return not draft.is_empty() and draft.shown.has(item.id)

func rehearsal(item: Dictionary) -> bool:
 return not draft.is_empty() and draft.shown.get(item.id, false)

func check_parts() -> bool:
 var item := next_prompt()
 if item.is_empty() or not catalog.is_join(item.lesson) or not shown(item):
  return false
 draft.checked_parts[item.id] = true
 return true

func written_choice(item: Dictionary) -> String:
 return draft.written_choices.get(item.id, "")

func choose_written_option(option: String) -> bool:
 var item := next_prompt()
 if item.is_empty() or item.direction != "meaning" or not shown(item) or ownership_key_opened(item):
  return false
 if option not in item.options:
  return false
 draft.written_choices[item.id] = option
 return true

func ownership_key_opened(item: Dictionary) -> bool:
 return draft.ownership_review.has(item.id)

func meaning_confirmed(item: Dictionary) -> bool:
 return draft.ownership_review.get(item.id, false)

func open_ownership_key(item: Dictionary) -> bool:
 if not _can_review_ownership(item):
  return false
 if not ownership_key_opened(item):
  draft.ownership_review[item.id] = false
 return true

func confirm_ownership_meaning() -> bool:
 var item := next_prompt()
 if item.is_empty() or not _can_review_ownership(item) or not ownership_key_opened(item):
  return false
 draft.ownership_review[item.id] = true
 return true

func _can_review_ownership(item: Dictionary) -> bool:
 return catalog.is_ownership(item.lesson) and shown(item) and (
  item.direction != "meaning" or not written_choice(item).is_empty())

func mark_options(lesson: String) -> Dictionary:
 if catalog.observation_lessons.has(lesson):
  return MARKS.merged({"H":"Word needed help"}, true)
 if catalog.is_join(lesson):
  return MARKS.merged(JOIN_MARKS, true)
 if catalog.is_ownership(lesson):
  return MARKS.merged(OWNERSHIP_MARKS, true)
 if catalog.is_application(lesson):
  return MARKS.merged({"H":"Word needs practice"}, true)
 if catalog.is_recall(lesson):
  return MARKS.merged({"H":"Word needs practice", "R":"Already seen or cued today"}, true)
 return MARKS

func can_mark(item: Dictionary, code: String) -> bool:
 if not mark_options(item.lesson).has(code) or (code != "S" and not shown(item)):
  return false
 if catalog.is_join(item.lesson) and JOIN_MARKS.has(code):
  return draft.checked_parts.has(item.id)
 if catalog.is_ownership(item.lesson) and code in ["H","I"]:
  if not meaning_confirmed(item):
   return false
  if item.direction == "meaning":
   var correct := Catalog.normalize_word(written_choice(item)) == _target_word(item)
   return correct == (code == "I")
 return true

func mark(code: String) -> bool:
 var item := next_prompt()
 if item.is_empty() or not can_mark(item, code):
  return false
 var marks: Array = draft.marks.get(item.route, [])
 if code == "R":
  draft.shown[item.id] = true
 marks.append(code)
 draft.marks[item.route] = marks
 if code in ["H", "C"] and not rehearsal(item):
  draft.difficulty_streak = mini(draft.difficulty_streak + 1, BREAK_THRESHOLD)
 else:
  draft.difficulty_streak = 0
 return true

func needs_break() -> bool:
 return draft.get("difficulty_streak", 0) == BREAK_THRESHOLD and not next_prompt().is_empty()

func continue_after_break() -> bool:
 if not needs_break():
  return false
 draft.difficulty_streak = 0
 return true

func completed_rehearsal(checks: Dictionary) -> bool:
 for lesson: String in checks:
  for direction: String in checks[lesson]:
   if _check_has_rehearsal(lesson, direction):
    return true
 return false

func _check_has_rehearsal(lesson: String, direction: String) -> bool:
 var marks: Array = draft.marks[_route(lesson, direction)]
 for index in marks.size():
  if rehearsal(catalog.prompt(lesson, draft.form, direction, index)):
   return true
 return false

func finish(at: int, completed_only := false) -> bool:
 var completed := completed_checks()
 if completed.is_empty() or (not completed_only and not next_prompt().is_empty()):
  return false
 var changed := false
 for lesson: String in completed:
  for direction: String in completed[lesson]:
   var route := _route(lesson, direction)
   var marks: Array = draft.marks[route]
   if catalog.focused_checks.has(lesson):
    _record_focused_visit(lesson, direction, marks, at)
    if catalog.prompt_count(lesson) == 1 or "C" in marks or "M" in marks:
     continue
    if marks[0] == "H" and marks != ["H","H"] and observations.get(route, {}).get("marks") == ["H","H"]:
     continue
   if marks[0] == "S" or ((marks[0] == "O" or marks == ["H","S"]) and observations.has(route)):
    continue
   if _check_has_rehearsal(lesson, direction):
    continue
   observations[route] = {"form":draft.form,"marks":marks,"at":at}
   changed = true
 draft = {}
 return changed

func _record_focused_visit(lesson: String, direction: String, marks: Array, at: int) -> void:
 var items: Array[Dictionary] = []
 for index in marks.size():
  var item := catalog.prompt(lesson, draft.form, direction, index)
  var turn := {"id":item.id,"index":index,"word":item.word if shown(item) else "",
   "presented":shown(item),"rehearsal":rehearsal(item),"mark":marks[index]}
  if catalog.is_join(lesson):
   turn.parts_checked = draft.checked_parts.has(item.id)
  if catalog.is_ownership(lesson):
   turn.meaning_confirmed = meaning_confirmed(item)
   if direction == "meaning" and shown(item):
    turn.options = item.options
    turn.choice = written_choice(item)
  var lines: Array = item.get("lines", [])
  if shown(item) and not lines.is_empty():
   turn.lines = lines.duplicate()
  if shown(item) and marks[index] != "S":
   turn.merge(Catalog.review_details(item))
  items.append(turn)
 var route := _route(lesson, direction)
 var visits: Array = focused_visits.get(route, [])
 var visit := {"version":1,"focus":lesson,"direction":direction,"form":draft.form,"at":at,"items":items}
 if catalog.is_recall(lesson):
  visit.day = Time.get_date_string_from_system()
  if draft.has("earlier_sample_day"):
   visit.earlier_sample_day = draft.earlier_sample_day
 if not mixed_group().is_empty():
  visit.mixed_group = mixed_group()
 visits.append(visit)
 focused_visits[route] = visits

func review_turn(visit: Dictionary, index: int) -> Dictionary:
 var items: Variant = visit.get("items")
 if not items is Array or index < 0 or index >= items.size():
  return {}
 var turn: Variant = items[index]
 if not turn is Dictionary or turn.get("presented") != true or turn.get("mark") not in ["I", "H", "O", "R"]:
  return {}
 return turn if not Catalog.review_details(turn).is_empty() else {}

func subject_transfer(id: String, direction: String, visit: Variant) -> String:
 if not visit is Dictionary or visit.get("version") != 1 or visit.get("focus") != id or (
  direction not in Catalog.DIRECTIONS or visit.get("direction") != direction or visit.get("form") not in Catalog.FORMS):
  return ""
 var card := catalog.transfer_card(id, visit.form)
 if card.is_empty():
  return ""
 var turn := review_turn(visit, 0)
 var first := catalog.prompt(id, visit.form, direction, 0)
 if turn.get("id") != first.id or turn.get("word") != first.word:
  return ""
 return card

func source_review_field(lesson: String) -> String:
 if lesson.get_slice(".", 0) == "F118" or lesson in ["F111.bound", "F117.voiced"]:
  return "related_word"
 return "base_word"

func review_fields(lesson: String, direction: String, source_word := "", has_pair := false) -> Array[String]:
 if direction not in Catalog.DIRECTIONS:
  return []
 var fields: Array[String] = []
 fields.append("spelling" if direction == "spell" else "pronunciation")
 var parent := lesson.get_slice(".", 0)
 if parent in ["F120", "F121"]:
  fields.append_array(["other_part", "part_meaning"])
 if not source_word.is_empty():
  if parent in ["F122", "F123"]:
   if direction == "spell":
    fields.append("base_spelling")
   elif has_pair:
    fields.append_array(["first_stress", "second_stress"])
  else:
   fields.append(source_review_field(lesson))
  if direction == "spell" and parent in ["F105", "F106", "F107", "F117"]:
   fields.append("spelling_change")
  if parent in ["F103", "F111", "F114"]:
   fields.append("affix_meaning")
 if (direction == "read" and parent in ["F086", "F087", "F096"]) or parent == "F107":
  fields.append("stress")
 fields.append("meaning")
 return fields

func has_related_exposure(item: Dictionary) -> bool:
 var family: Dictionary = catalog.comparison_families.get(item.get("source_word"), {})
 var target := Catalog.normalize_word(item.word)
 return family.keys().any(func(word: String) -> bool: return word != target and exposures.has(word))

func comparison_history(targets: Array, form: String, direction: String) -> Dictionary:
 var history := {"exact":false,"related":false}
 for id: String in targets:
  if not catalog.focused_checks.has(id) or direction not in catalog.directions_for(id):
   continue
  for index in catalog.prompt_count(id):
   var item := catalog.prompt(id, form, direction, index)
   if not item.has("source_word"):
    continue
   if exposures.has(Catalog.normalize_word(item.word)):
    history.exact = true
   elif has_related_exposure(item):
    history.related = true
 return history

func add_goal(lesson: String, direction: String) -> bool:
 var key := _route(lesson, direction)
 var allowed := catalog.directions_for(lesson) if catalog.focused_checks.has(lesson) else Catalog.DIRECTIONS
 if not available() or key in goals:
  return false
 if direction == "guided":
  if not catalog.review_cards.has(lesson):
   return false
 elif not catalog.has_check(lesson) or direction not in allowed:
  return false
 goals.append(key)
 if lesson not in practice_order:
  practice_order.append(lesson)
 return true

func practice_units() -> Array[Dictionary]:
 var remaining := {}
 for goal: String in goals:
  var lesson := goal.rsplit(".", true, 1)[0]
  if not remaining.has(lesson):
   remaining[lesson] = {"key":lesson,"id":lesson,"subject":false,"tasks":[]}
  remaining[lesson].tasks.append(goal)
 for id: String in secondary_goals:
  var key := "subject:" + id
  remaining[key] = {"key":key,"id":id,"subject":true,"tasks":[id]}
 var ordered: Array[Dictionary] = []
 for key: String in practice_order:
  if remaining.has(key):
   ordered.append(remaining[key])
   remaining.erase(key)
 ordered.append_array(remaining.values())
 return ordered

func move_practice_unit(key: String, next: bool) -> bool:
 var order := _practice_keys()
 var position := order.find(key)
 var destination := 0 if next else order.size() - 1
 if position < 0 or position == destination:
  return false
 order.remove_at(position)
 order.insert(destination, key)
 practice_order = order
 return true

func refresh_practice_order() -> void:
 practice_order = _practice_keys()

func _practice_keys() -> Array[String]:
 var order: Array[String] = []
 for unit: Dictionary in practice_units():
  order.append(unit.key)
 return order

func start_secondary(id: String, form: String, edit := false) -> bool:
 if not available() or not secondary_draft.is_empty() or not catalog.secondary_cards.has(id) or form not in Catalog.FORMS:
  return false
 if edit and not secondary_records.has(_route(id, form)):
  return false
 secondary_draft = {"id":id, "form":form, "step":"observations" if edit else "dictation"}
 return true

func advance_secondary() -> bool:
 var step := SECONDARY_STEPS.find(secondary_draft.get("step"))
 if step < 0 or step == SECONDARY_STEPS.size() - 1:
  return false
 secondary_draft.step = SECONDARY_STEPS[step + 1]
 return true

func secondary_result(id: String, form: String) -> Dictionary:
 return secondary_records.get(_route(id, form), {})

func secondary_domains(id: String, form: String) -> Dictionary:
 var domains := SECONDARY_DOMAINS.duplicate()
 var reference := catalog.secondary_reference(id, form)
 if reference.has("build"):
  domains["related_word"] = "Build a related word"
 if reference.has("reading_parts"):
  domains["other_part"] = "Other word part"
  domains["target_letters"] = "Target letters in reading"
 elif reference.has("reading_beats"):
  domains["first_stress"] = "First word stress"
  domains["second_stress"] = "Second word stress"
  domains["first_reading"] = "First word reading"
  domains["second_reading"] = "Second word reading"
 return domains

func finish_secondary(notes: Dictionary) -> bool:
 if secondary_draft.get("step") != "observations":
  return false
 var key := _route(secondary_draft.id, secondary_draft.form)
 secondary_records[key] = {"day":Time.get_date_string_from_system(),
  "notes":secondary_notes(notes, secondary_draft.id, secondary_draft.form)}
 secondary_draft = {}
 return true

func add_secondary_goal(id: String) -> bool:
 if not available() or not catalog.secondary_cards.has(id) or id in secondary_goals:
  return false
 secondary_goals.append(id)
 practice_order.append("subject:" + id)
 return true

func secondary_notes(notes: Variant, id: String, form: String) -> Dictionary:
 var clean := {}
 if notes is Dictionary:
  for domain: String in secondary_domains(id, form):
   var mark: Variant = notes.get(domain)
   if mark is String and mark in SECONDARY_MARKS and mark != "Open":
    clean[domain] = mark
  if notes.get("response") is String and not notes.response.strip_edges().is_empty():
   clean.response = notes.response.strip_edges().left(120)
 return clean

func _restore_secondary(value: Variant) -> void:
 if not value is Dictionary:
  return
 var active: Variant = value.get("draft")
 if active is Dictionary and catalog.secondary_cards.has(active.get("id")) and (
  active.get("form") in Catalog.FORMS and active.get("step") in SECONDARY_STEPS):
  secondary_draft = {"id":active.id,"form":active.form,"step":active.step}
  if active.step == "observations" and active.get("notes") is Dictionary:
   secondary_draft.notes = secondary_notes(active.notes, active.id, active.form)
 if value.get("goals") is Array:
  for id: Variant in value.goals:
   if id is String:
    add_secondary_goal(id)
 if value.get("records") is Dictionary:
  for key: Variant in value.records:
   if not key is String:
    continue
   var parts: PackedStringArray = key.rsplit(".", true, 1)
   var row: Variant = value.records[key]
   if parts.size() == 2 and catalog.secondary_cards.has(parts[0]) and parts[1] in Catalog.FORMS and row is Dictionary:
    var day: Variant = row.get("day")
    if day is String and day.length() == 10:
     secondary_records[key] = {"day":day,"notes":secondary_notes(row.get("notes"), parts[0], parts[1])}

func snapshot() -> Variant:
 if unreadable != null:
  return unreadable
 return {"version":1,"draft":draft,"observations":observations,"focused_visits":focused_visits,
  "play":play.snapshot(),
  "first_steps":first_steps.snapshot(),
  "syllables":syllables.snapshot(),
  "endings":endings.snapshot(),
  "derivation":derivation.snapshot(),
  "consonants":consonants.snapshot(),"vowels":vowels.snapshot(),"alternatives":alternatives.snapshot(),
  "family_recent":word_families.recent.duplicate(),
  "exposures":exposures.keys(),"recall_exposure_days":recall_exposure_days,"goals":goals,"practice_order":practice_order,
  "secondary":{"draft":secondary_draft,"records":secondary_records,"goals":secondary_goals},
  "ea":{"draft":ea_draft,"exposures":ea_exposures,"observations":ea_observations}}

func restore(value: Variant) -> void:
 draft = {}
 play.restore(null)
 first_steps.restore(null, exposures)
 consonants.restore(null, exposures)
 vowels.restore(null, exposures)
 alternatives.restore(null, exposures)
 syllables.restore(null, exposures)
 endings.restore(null, exposures)
 derivation.restore(null, exposures)
 word_families.restore(null)
 observations.clear()
 focused_visits = {}
 exposures.clear()
 recall_exposure_days.clear()
 goals.clear()
 practice_order.clear()
 secondary_draft = {}
 secondary_records = {}
 secondary_goals.clear()
 ea_exposures.clear()
 ea_draft = {}
 ea_observations = {}
 unreadable = null
 if value == null:
  return
 if not value is Dictionary or value.get("version") != 1 or not catalog.error.is_empty():
  unreadable = value
  return
 word_families.restore(value.get("family_recent"))
 if value.get("exposures") is Array:
  for word: Variant in value.exposures:
   if word is String:
    _remember_word(Catalog.normalize_word(word), "")
 if value.get("recall_exposure_days") is Dictionary:
  for word: Variant in value.recall_exposure_days:
   var day: Variant = value.recall_exposure_days[word]
   if exposures.has(word) and catalog.recall_words.has(word) and day is String and day.length() == 10:
    recall_exposure_days[word] = day
 if value.get("focused_visits") is Dictionary:
  for route: Variant in value.focused_visits:
   if route is String and value.focused_visits[route] is Array:
    focused_visits[route] = value.focused_visits[route].duplicate(true)
 if value.get("goals") is Array:
  for key: Variant in value.goals:
   if key is String:
    var parts: PackedStringArray = key.rsplit(".", true, 1)
    if parts.size() == 2:
     add_goal(parts[0], parts[1])
 if value.get("observations") is Dictionary:
  for key: Variant in value.observations:
   if not key is String:
    continue
   var parts: PackedStringArray = key.rsplit(".", true, 1)
   if parts.size() != 2 or not catalog.has_check(parts[0]) or catalog.prompt_count(parts[0]) == 1 or parts[1] not in catalog.directions_for(parts[0]):
    continue
   var row: Variant = value.observations[key]
   if not row is Dictionary or row.get("form") not in Catalog.FORMS:
    continue
   var marks := _marks(row.get("marks"), parts[0])
   var at: Variant = row.get("at")
   if not marks.is_empty() and marks != ["H"] and marks[0] != "S" and "C" not in marks and "M" not in marks and (at is int or at is float):
    observations[key] = {"form":row.form,"marks":marks,"at":int(at)}
 _restore_draft(value.get("draft"))
 play.restore(value.get("play"))
 first_steps.restore(value.get("first_steps"), exposures)
 consonants.restore(value.get("consonants"), exposures)
 vowels.restore(value.get("vowels"), exposures)
 alternatives.restore(value.get("alternatives"), exposures)
 syllables.restore(value.get("syllables"), exposures)
 endings.restore(value.get("endings"), exposures)
 derivation.restore(value.get("derivation"), exposures)
 _restore_secondary(value.get("secondary"))
 _restore_ea(value.get("ea"))
 if value.get("practice_order") is Array:
  practice_order.clear()
  for key: Variant in value.practice_order:
   if key is String:
    practice_order.append(key)
  refresh_practice_order()

func _restore_draft(value: Variant) -> void:
 if not value is Dictionary or value.get("form") not in Catalog.FORMS:
  return
 var directions: Variant = value.get("directions", Catalog.DIRECTIONS)
 var group: Variant = value.get("mixed_group", "")
 if not group is String:
  return
 var lessons: Variant = value.get("lessons")
 var recall: bool = lessons is Array and lessons.size() == 1 and lessons[0] is String and catalog.is_recall(lessons[0])
 var earlier: Variant = value.get("earlier_sample_day")
 if group.is_empty():
  if recall:
   if not directions is Array or directions.size() != 1 or directions[0] not in Catalog.DIRECTIONS:
    return
   if value.form == "B" and (not earlier is String or earlier != earlier_recall_day(lessons[0], directions[0]) or earlier.is_empty()):
    return
  elif not _valid_check(lessons, directions):
   return
 elif not (catalog.mixed_visits.has(group) and catalog.valid_mixed_order(value.get("lessons"))
   and directions is Array and directions.size() == 1 and directions[0] in Catalog.DIRECTIONS):
  return
 if not value.get("marks") is Dictionary or not value.get("shown") is Dictionary:
  return
 draft = _make_draft(value.form, value.lessons, directions)
 var streak: Variant = value.get("difficulty_streak", 0)
 if streak is int or streak is float:
  draft.difficulty_streak = clampi(int(streak), 0, BREAK_THRESHOLD)
 if recall and value.form == "B":
  draft.earlier_sample_day = earlier
 if not group.is_empty():
  draft.mixed_group = group
 var checked: Variant = value.get("checked_parts")
 for lesson: String in draft.lessons:
  for direction: String in draft.directions:
   if direction not in catalog.directions_for(lesson):
    continue
   var key := _route(lesson, direction)
   var marks := _marks(value.marks.get(key), lesson)
   for i in catalog.prompt_count(lesson):
    var item := catalog.prompt(lesson, draft.form, direction, i)
    var seen: Variant = value.shown.get(item.id)
    if seen is bool:
     draft.shown[item.id] = seen
     _remember_prompt(item)
     if catalog.is_join(lesson) and checked is Dictionary and checked.get(item.id) == true:
      draft.checked_parts[item.id] = true
     if catalog.is_ownership(lesson):
      _restore_ownership_item(value, item)
    if i < marks.size() and not can_mark(item, marks[i]):
     marks = marks.slice(0, i)
   if not marks.is_empty():
    draft.marks[key] = marks
   if not group.is_empty() and _needs_prompt(lesson, marks):
    return

func _restore_ownership_item(value: Dictionary, item: Dictionary) -> void:
 var choices: Variant = value.get("written_choices")
 if item.direction == "meaning" and choices is Dictionary and choices.get(item.id) in item.options:
  draft.written_choices[item.id] = choices[item.id]
 var review: Variant = value.get("ownership_review")
 if review is Dictionary and review.get(item.id) is bool and _can_review_ownership(item):
  draft.ownership_review[item.id] = review[item.id]

func _route(lesson: String, direction: String) -> String:
 return lesson + "." + direction

func _valid_check(lessons: Variant, directions: Variant) -> bool:
 if not lessons is Array or lessons.is_empty() or lessons.size() > MAX_TARGETS or not (
  lessons.all(func(id: Variant) -> bool: return id is String and catalog.has_check(id) and not catalog.is_recall(id) and lessons.count(id) == 1)):
  return false
 if not directions is Array or directions.is_empty() or not (
  directions.all(func(direction: Variant) -> bool: return direction in Catalog.CHECK_DIRECTIONS and directions.count(direction) == 1)):
  return false
 return lessons.any(func(id: String) -> bool:
  return directions.any(func(direction: String) -> bool: return direction in catalog.directions_for(id)))

func _marks(value: Variant, lesson: String) -> Array:
 if not value is Array or value.is_empty() or value.size() > catalog.prompt_count(lesson) or (value.size() == 2 and value[0] != "H"):
  return []
 var options := mark_options(lesson)
 if not value.all(func(code: Variant) -> bool: return options.has(code)):
  return []
 return value.duplicate()
