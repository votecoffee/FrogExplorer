extends RefCounted

const Catalog = preload("res://scripts/activities/echo_valley_course_catalog.gd")
const MARKS = preload("res://scripts/activities/echo_valley_word_check.gd").MARKS
const MAX_TARGETS := 2

var catalog := Catalog.new()
var draft: Dictionary = {}
var observations: Dictionary = {}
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
  func(direction: String) -> bool: return direction in directions),"marks":{},"shown":{}}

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

func mark(code: String) -> bool:
 var item := next_prompt()
 if item.is_empty() or not MARKS.has(code) or (code != "S" and not shown(item)):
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

func add_goal(lesson: String, direction: String) -> bool:
 var key := _route(lesson, direction)
 if not available() or not catalog.lessons.has(lesson) or direction not in Catalog.DIRECTIONS or key in goals:
  return false
 goals.append(key)
 return true

func snapshot() -> Variant:
 if unreadable != null:
  return unreadable
 return {"version":1,"draft":draft,"observations":observations,"exposures":exposures.keys(),"goals":goals}

func restore(value: Variant) -> void:
 draft = {}
 observations.clear()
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
 if value.get("goals") is Array:
  for key: Variant in value.goals:
   if key is String and key.count(".") == 1:
    add_goal(key.get_slice(".", 0), key.get_slice(".", 1))
 if value.get("observations") is Dictionary:
  for key: Variant in value.observations:
   if not key is String or key.count(".") != 1:
    continue
   var lesson: String = key.get_slice(".", 0)
   var direction: String = key.get_slice(".", 1)
   var row: Variant = value.observations[key]
   if not catalog.checks.has(lesson) or not Catalog.supports_direction(lesson, direction):
    continue
   if not row is Dictionary or row.get("form") not in Catalog.FORMS:
    continue
   var marks := _marks(row.get("marks"))
   var at: Variant = row.get("at")
   if not marks.is_empty() and marks != ["H"] and marks[0] != "S" and (at is int or at is float):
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
 for lesson: String in draft.lessons:
  for direction: String in draft.directions:
   if not Catalog.supports_direction(lesson, direction):
    continue
   var key := _route(lesson, direction)
   var marks := _marks(value.marks.get(key))
   for i in 2:
    var item := catalog.prompt(lesson, draft.form, direction, i)
    var seen: Variant = value.shown.get(item.id)
    if seen is bool:
     draft.shown[item.id] = seen
     exposures[item.word.to_lower()] = true
    elif i < marks.size() and marks[i] != "S":
     marks = marks.slice(0, i)
   if not marks.is_empty():
    draft.marks[key] = marks

func _route(lesson: String, direction: String) -> String:
 return lesson + "." + direction

func _valid_check(lessons: Variant, directions: Variant) -> bool:
 if not lessons is Array or lessons.is_empty() or lessons.size() > MAX_TARGETS or not (
  lessons.all(func(id: Variant) -> bool: return id is String and catalog.checks.has(id) and lessons.count(id) == 1)):
  return false
 if not directions is Array or directions.is_empty() or not (
  directions.all(func(direction: Variant) -> bool: return direction in Catalog.DIRECTIONS and directions.count(direction) == 1)):
  return false
 return lessons.any(func(id: String) -> bool:
  return directions.any(func(direction: String) -> bool: return Catalog.supports_direction(id, direction)))

func _marks(value: Variant) -> Array:
 if not value is Array or value.is_empty() or value.size() > 2 or (value.size() == 2 and value[0] != "H"):
  return []
 if not value.all(func(code: Variant) -> bool: return MARKS.has(code)):
  return []
 return value.duplicate()
