extends RefCounted

const ROOT := "res://data/echo_course/"
const PILOT_LESSONS := ["F050", "F089"]
const FORMS := ["A", "B"]
const DIRECTIONS := ["spell", "read"]

var chapters: Array[Dictionary] = []
var lessons: Dictionary = {}
var checks: Dictionary = {}
var probe_words: Dictionary = {}
var error := ""
var _words := RegEx.create_from_string("[a-z]+(?:[-'][a-z]+)*")

func _init() -> void:
 load_pair(_read_json(ROOT + "course.json"), _read_json(ROOT + "checks.json"))

func _read_json(path: String) -> Variant:
 var file := FileAccess.open(path, FileAccess.READ)
 if file == null:
  return null
 var json := JSON.new()
 return json.data if json.parse(file.get_as_text()) == OK else null

func load_pair(course: Variant, bank: Variant) -> bool:
 chapters.clear()
 lessons.clear()
 checks.clear()
 probe_words.clear()
 error = "The Word Study Course data could not be opened."
 if not course is Dictionary or not bank is Dictionary or course.get("version") != 1 or bank.get("version") != 1:
  return false
 if not course.get("chapters") is Array or not course.get("lessons") is Array or not bank.get("words") is Dictionary:
  return false
 var chapter_ids := {}
 for chapter in course.chapters:
  if not chapter is Dictionary or not _has_text(chapter, ["id", "name"]) or chapter_ids.has(chapter.id):
   return false
  chapter_ids[chapter.id] = true
  chapters.append(chapter)
 for lesson in course.lessons:
  if not lesson is Dictionary or not _has_text(lesson, ["id", "chapter", "title", "model", "read", "spell", "sentence"]):
   return false
  if lessons.has(lesson.id) or not chapter_ids.has(lesson.chapter) or not lesson.get("guide") is Array or lesson.guide.size() != 2:
   return false
  if not _words_pair(lesson.guide):
   return false
  lessons[lesson.id] = lesson
 for id: String in lessons:
  if not _index_forms(id, bank.words.get(id)):
   error = "The course prompts for %s could not be opened." % id
   return false
 if chapters.is_empty() or not PILOT_LESSONS.all(func(id: String) -> bool: return checks.has(id)):
  return false
 error = ""
 return true

func prompt(lesson: String, form: String, direction: String, index: int) -> Dictionary:
 var item: Variant = checks[lesson][form][direction][index]
 var id := "course.1.%s.%s.%s.%d" % [lesson, form, direction, index]
 if direction == "spell":
  return {"id":id,"lesson":lesson,"direction":direction,"index":index,"word":item.word,"context":item.context}
 return {"id":id,"lesson":lesson,"direction":direction,"index":index,"word":item,"context":""}

func tokens(value: String) -> Array:
 return _words.search_all(value.to_lower().replace("’", "'")).map(func(result: RegExMatch) -> String:
  return result.get_string())

static func supports_direction(lesson: String, direction: String) -> bool:
 # An oral response to a printed possessive does not demonstrate its punctuation.
 return direction in DIRECTIONS and (lesson != "F109" or direction == "spell")

func _index_forms(id: String, data: Variant) -> bool:
 if not data is Dictionary:
  return false
 for form: String in FORMS:
  var items: Variant = data.get(form)
  if not items is Dictionary or not _words_pair(items.get("read")):
   return false
  if not items.get("spell") is Array or items.spell.size() != 2:
   return false
  for reading: String in items.read:
   probe_words[reading.to_lower()] = true
  for spelling in items.spell:
   if not spelling is Dictionary or not _has_text(spelling, ["word", "context"]):
    return false
   probe_words[spelling.word.to_lower()] = true
 checks[id] = data
 return true

func _has_text(row: Dictionary, keys: Array) -> bool:
 return keys.all(func(key: String) -> bool: return row.get(key) is String and not row[key].strip_edges().is_empty())

func _words_pair(value: Variant) -> bool:
 return value is Array and value.size() == 2 and value.all(func(word: Variant) -> bool:
  return word is String and not word.strip_edges().is_empty())
