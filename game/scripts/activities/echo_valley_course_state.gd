extends RefCounted

const Catalog = preload("res://scripts/activities/echo_valley_course_catalog.gd")
const MARKS = preload("res://scripts/activities/echo_valley_word_check.gd").MARKS
const JOIN_MARKS := {"H":"Both parts work alone, join needs help", "C":"One part needs checking"}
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

func _make_draft(form: String, lessons: Array, directions: Array) -> Dictionary:
 return {"form":form,"lessons":lessons.duplicate(),"directions":Catalog.DIRECTIONS.filter(
  func(direction: String) -> bool: return direction in directions),"marks":{},"shown":{},"checked_parts":{}}

func record_exposure(text: String) -> bool:
 if text.is_empty() or not available():
  return false
 var changed := false
 var item := next_prompt()
 for word: String in catalog.tokens(text):
  if catalog.probe_words.has(word) and not exposures.has(word):
   exposures[word] = true
   changed = true
  if not item.is_empty() and shown(item) and not rehearsal(item) and item.word.to_lower() == word:
   draft.shown[item.id] = true
   changed = true
 return changed

func next_prompt() -> Dictionary:
 if draft.is_empty():
  return {}
 for direction: String in draft.directions:
  for lesson: String in draft.lessons:
   if not Catalog.supports_direction(lesson, direction):
    continue
   var key := _route(lesson, direction)
   var marks: Array = draft.marks.get(key, [])
   if marks.is_empty() or marks == ["H"]:
    var item := catalog.prompt(lesson, draft.form, direction, marks.size())
    item.route = key
    return item
 return {}

func present() -> bool:
 var item := next_prompt()
 if item.is_empty() or draft.shown.has(item.id):
  return false
 var word: String = item.word.to_lower()
 draft.shown[item.id] = exposures.has(word)
 exposures[word] = true
 return true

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

func mark_options(lesson: String) -> Dictionary:
 if not catalog.is_join(lesson):
  return MARKS
 return MARKS.merged(JOIN_MARKS, true)

func _requires_parts(lesson: String, code: String) -> bool:
 return catalog.is_join(lesson) and JOIN_MARKS.has(code)

func mark(code: String) -> bool:
 var item := next_prompt()
 if item.is_empty() or not mark_options(item.lesson).has(code) or (code != "S" and not shown(item)):
  return false
 if _requires_parts(item.lesson, code) and not draft.checked_parts.has(item.id):
  return false
 var marks: Array = draft.marks.get(item.route, [])
 marks.append(code)
 draft.marks[item.route] = marks
 return true

func finish(at: int) -> bool:
 if draft.is_empty() or not next_prompt().is_empty():
  return false
 var changed := false
 for lesson: String in draft.lessons:
  for direction: String in draft.directions:
   if not Catalog.supports_direction(lesson, direction):
    continue
   var route := _route(lesson, direction)
   var marks: Array = draft.marks[route]
   if catalog.focused_checks.has(lesson):
    _record_focused_visit(lesson, direction, marks, at)
    if "C" in marks:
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
  items.append(turn)
 var route := _route(lesson, direction)
 var visits: Array = focused_visits.get(route, [])
 visits.append({"version":1,"focus":lesson,"direction":direction,"form":draft.form,"at":at,"items":items})
 focused_visits[route] = visits

func add_goal(lesson: String, direction: String) -> bool:
 var key := _route(lesson, direction)
 if not available() or not catalog.has_check(lesson) or direction not in Catalog.DIRECTIONS or key in goals:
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
   if parts.size() != 2 or not catalog.has_check(parts[0]) or not Catalog.supports_direction(parts[0], parts[1]):
    continue
   var row: Variant = value.observations[key]
   if not row is Dictionary or row.get("form") not in Catalog.FORMS:
    continue
   var marks := _marks(row.get("marks"), parts[0])
   var at: Variant = row.get("at")
   if not marks.is_empty() and marks != ["H"] and marks[0] != "S" and "C" not in marks and (at is int or at is float):
    observations[key] = {"form":row.form,"marks":marks,"at":int(at)}
 _restore_draft(value.get("draft"))

func _restore_draft(value: Variant) -> void:
 if not value is Dictionary or value.get("form") not in Catalog.FORMS:
  return
 var directions: Variant = value.get("directions", Catalog.DIRECTIONS)
 if not _valid_check(value.get("lessons"), directions):
  return
 if not value.get("marks") is Dictionary or not value.get("shown") is Dictionary:
  return
 draft = _make_draft(value.form, value.lessons, directions)
 var checked: Variant = value.get("checked_parts")
 for lesson: String in draft.lessons:
  for direction: String in draft.directions:
   if not Catalog.supports_direction(lesson, direction):
    continue
   var key := _route(lesson, direction)
   var marks := _marks(value.marks.get(key), lesson)
   for i in 2:
    var item := catalog.prompt(lesson, draft.form, direction, i)
    var seen: Variant = value.shown.get(item.id)
    if seen is bool:
     draft.shown[item.id] = seen
     exposures[item.word.to_lower()] = true
     if catalog.is_join(lesson) and checked is Dictionary and checked.get(item.id) == true:
      draft.checked_parts[item.id] = true
    if i < marks.size() and marks[i] != "S":
     if not shown(item) or (_requires_parts(lesson, marks[i]) and not draft.checked_parts.has(item.id)):
      marks = marks.slice(0, i)
   if not marks.is_empty():
    draft.marks[key] = marks

func _route(lesson: String, direction: String) -> String:
 return lesson + "." + direction

func _valid_check(lessons: Variant, directions: Variant) -> bool:
 if not lessons is Array or lessons.is_empty() or lessons.size() > MAX_TARGETS or not (
  lessons.all(func(id: Variant) -> bool: return id is String and catalog.has_check(id) and lessons.count(id) == 1)):
  return false
 if not directions is Array or directions.is_empty() or not (
  directions.all(func(direction: Variant) -> bool: return direction in Catalog.DIRECTIONS and directions.count(direction) == 1)):
  return false
 return lessons.any(func(id: String) -> bool:
  return directions.any(func(direction: String) -> bool: return Catalog.supports_direction(id, direction)))

func _marks(value: Variant, lesson: String) -> Array:
 if not value is Array or value.is_empty() or value.size() > 2 or (value.size() == 2 and value[0] != "H"):
  return []
 var options := mark_options(lesson)
 if not value.all(func(code: Variant) -> bool: return options.has(code)):
  return []
 return value.duplicate()
