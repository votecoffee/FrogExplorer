extends RefCounted

const Catalog = preload("res://scripts/activities/echo_valley_course_catalog.gd")
const MARKS = preload("res://scripts/activities/echo_valley_word_check.gd").MARKS
const JOIN_MARKS := {"H":"Both parts work alone, join needs help", "C":"One part needs checking"}
const OWNERSHIP_MARKS := {"H":"Written number or ownership needs help", "M":"Meaning unclear"}
const MAX_TARGETS := 2

var catalog := Catalog.new()
var draft: Dictionary = {}
var observations: Dictionary = {}
var focused_visits: Dictionary = {}
var exposures: Dictionary = {}
var goals: Array[String] = []
var unreadable: Variant = null

func available() -> bool:
 return catalog.error.is_empty() and unreadable == null

func start(form: String, lessons: Array, directions: Array = Catalog.DIRECTIONS) -> bool:
 if not available() or not draft.is_empty() or form not in Catalog.FORMS or not _valid_check(lessons, directions):
  return false
 draft = _make_draft(form, lessons, directions)
 return true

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
 if mixed_group().is_empty():
  return []
 var direction: String = draft.directions[0]
 return draft.lessons.filter(func(id: String) -> bool:
  return not _needs_prompt(id, draft.marks.get(_route(id, direction), [])))

func _make_draft(form: String, lessons: Array, directions: Array) -> Dictionary:
 return {"form":form,"lessons":lessons.duplicate(),"directions":Catalog.CHECK_DIRECTIONS.filter(
  func(direction: String) -> bool: return direction in directions),"marks":{},"shown":{},"checked_parts":{},
  "written_choices":{},"ownership_review":{}}

func record_exposure(text: String) -> bool:
 if text.is_empty() or not available():
  return false
 var changed := false
 var item := next_prompt()
 for word: String in catalog.tokens(text):
  if catalog.probe_words.has(word) and not exposures.has(word):
   exposures[word] = true
   changed = true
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
 draft.shown[item.id] = exposures.has(_target_word(item))
 _remember_prompt(item)
 return true

func _target_word(item: Dictionary) -> String:
 return Catalog.normalize_word(item.answer if item.direction == "meaning" else item.word)

func _remember_prompt(item: Dictionary) -> void:
 exposures[_target_word(item)] = true
 var text := ""
 if item.direction == "meaning":
  for option: String in item.options:
   exposures[Catalog.normalize_word(option)] = true
  text = item.word
 elif item.direction == "read":
  text = " ".join(item.get("lines", []))
 for word: String in catalog.tokens(text):
  if catalog.probe_words.has(word):
   exposures[word] = true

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
 if catalog.is_join(lesson):
  return MARKS.merged(JOIN_MARKS, true)
 if catalog.is_ownership(lesson):
  return MARKS.merged(OWNERSHIP_MARKS, true)
 if catalog.is_application(lesson):
  return MARKS.merged({"H":"Word needs practice"}, true)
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
 marks.append(code)
 draft.marks[item.route] = marks
 return true

func finish(at: int, completed_only := false) -> bool:
 if draft.is_empty():
  return false
 var finished_lessons: Array = draft.lessons
 if completed_only:
  finished_lessons = completed_mixed_checks()
  if finished_lessons.is_empty():
   return false
 elif not next_prompt().is_empty():
  return false
 var changed := false
 for lesson: String in finished_lessons:
  for direction: String in draft.directions:
   if direction not in catalog.directions_for(lesson):
    continue
   var route := _route(lesson, direction)
   var marks: Array = draft.marks[route]
   if catalog.focused_checks.has(lesson):
    _record_focused_visit(lesson, direction, marks, at)
    if catalog.is_application(lesson) or "C" in marks or "M" in marks:
     continue
    if marks[0] == "H" and marks != ["H","H"] and observations.get(route, {}).get("marks") == ["H","H"]:
     continue
   if marks[0] == "S" or ((marks[0] == "O" or marks == ["H","S"]) and observations.has(route)):
    continue
   var repeated := false
   for i in marks.size():
    if rehearsal(catalog.prompt(lesson, draft.form, direction, i)):
     repeated = true
   if repeated:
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
  items.append(turn)
 var route := _route(lesson, direction)
 var visits: Array = focused_visits.get(route, [])
 var visit := {"version":1,"focus":lesson,"direction":direction,"form":draft.form,"at":at,"items":items}
 if not mixed_group().is_empty():
  visit.mixed_group = mixed_group()
 visits.append(visit)
 focused_visits[route] = visits

func add_goal(lesson: String, direction: String) -> bool:
 var key := _route(lesson, direction)
 var allowed := catalog.directions_for(lesson) if catalog.focused_checks.has(lesson) else Catalog.DIRECTIONS
 if not available() or not catalog.has_check(lesson) or direction not in allowed or key in goals:
  return false
 goals.append(key)
 return true

func snapshot() -> Variant:
 if unreadable != null:
  return unreadable
 return {"version":1,"draft":draft,"observations":observations,"focused_visits":focused_visits,
  "exposures":exposures.keys(),"goals":goals}

func restore(value: Variant) -> void:
 draft = {}
 observations.clear()
 focused_visits = {}
 exposures.clear()
 goals.clear()
 unreadable = null
 if value == null:
  return
 if not value is Dictionary or value.get("version") != 1 or not catalog.error.is_empty():
  unreadable = value
  return
 if value.get("exposures") is Array:
  for word: Variant in value.exposures:
   if word is String and catalog.probe_words.has(word):
    exposures[word] = true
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
   if parts.size() != 2 or not catalog.has_check(parts[0]) or catalog.is_application(parts[0]) or parts[1] not in catalog.directions_for(parts[0]):
    continue
   var row: Variant = value.observations[key]
   if not row is Dictionary or row.get("form") not in Catalog.FORMS:
    continue
   var marks := _marks(row.get("marks"), parts[0])
   var at: Variant = row.get("at")
   if not marks.is_empty() and marks != ["H"] and marks[0] != "S" and "C" not in marks and "M" not in marks and (at is int or at is float):
    observations[key] = {"form":row.form,"marks":marks,"at":int(at)}
 _restore_draft(value.get("draft"))

func _restore_draft(value: Variant) -> void:
 if not value is Dictionary or value.get("form") not in Catalog.FORMS:
  return
 var directions: Variant = value.get("directions", Catalog.DIRECTIONS)
 var group: Variant = value.get("mixed_group", "")
 if not group is String:
  return
 if group.is_empty():
  if not _valid_check(value.get("lessons"), directions):
   return
 elif not (catalog.mixed_visits.has(group) and catalog.valid_mixed_order(value.get("lessons"))
   and directions is Array and directions.size() == 1 and directions[0] in Catalog.DIRECTIONS):
  return
 if not value.get("marks") is Dictionary or not value.get("shown") is Dictionary:
  return
 draft = _make_draft(value.form, value.lessons, directions)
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
  lessons.all(func(id: Variant) -> bool: return id is String and catalog.has_check(id) and lessons.count(id) == 1)):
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
