extends RefCounted

const ROOT := "res://data/echo_course/"
const PILOT_LESSONS := ["F050", "F089"]
const FORMS := ["A", "B"]
const DIRECTIONS := ["spell", "read"]

var chapters: Array[Dictionary] = []
var lessons: Dictionary = {}
var checks: Dictionary = {}
var focused_checks: Dictionary = {}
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
 focused_checks.clear()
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
 _index_focused_checks(bank.get("focus"))
 error = ""
 return true

func has_check(id: String) -> bool:
 return checks.has(id) or focused_checks.has(id)

func is_join(id: String) -> bool:
 return focused_checks.get(id, {}).get("kind") == "join"

func title(id: String) -> String:
 var entry: Dictionary = focused_checks[id] if focused_checks.has(id) else lessons[id]
 return entry.title

func prompt(lesson: String, form: String, direction: String, index: int) -> Dictionary:
 if focused_checks.has(lesson):
  var focus: Dictionary = focused_checks[lesson].forms[form][direction][index]
  var key := "focus.1.%s.%s.%s.%d" % [lesson, form, direction, index]
  return {"id":key,"lesson":lesson,"direction":direction,"index":index,"word":focus.word,
   "context":focus.cue,"parts":focus.get("parts", [])}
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

func _index_focused_checks(section: Variant) -> void:
 if not section is Dictionary or section.get("version") != 1 or not section.get("routes") is Dictionary:
  return
 for key: Variant in section.routes:
  var entry: Variant = section.routes[key]
  if not key is String or key.count(".") != 1 or not lessons.has(key.get_slice(".", 0)) or key.ends_with("."):
   continue
  if not entry is Dictionary or entry.get("kind") not in ["pattern", "join"]:
   continue
  if not _has_text(entry, ["title","teach","transfer","criterion"]) or not entry.get("forms") is Dictionary:
   continue
  var bank := _focused_words(entry.forms, entry.kind == "join")
  if not bank.is_empty():
   focused_checks[key] = entry
   probe_words.merge(bank)

func _focused_words(forms: Dictionary, joining: bool) -> Dictionary:
 var words := {}
 for form: String in FORMS:
  var directions: Variant = forms.get(form)
  if not directions is Dictionary:
   return {}
  for direction: String in DIRECTIONS:
   var prompts: Variant = directions.get(direction)
   if not prompts is Array or prompts.size() != 2:
    return {}
   for item: Variant in prompts:
    if not item is Dictionary or not _has_text(item, ["word","cue"]):
     return {}
    var word: String = item.word.to_lower()
    if tokens(word) != [word] or words.has(word):
     return {}
    if joining:
     var parts: Variant = item.get("parts")
     if not _words_pair(parts) or "".join(parts) != item.word:
      return {}
    words[word] = true
 return words

func _has_text(row: Dictionary, keys: Array) -> bool:
 return keys.all(func(key: String) -> bool: return row.get(key) is String and not row[key].strip_edges().is_empty())

func _words_pair(value: Variant) -> bool:
 return value is Array and value.size() == 2 and value.all(func(word: Variant) -> bool:
  return word is String and not word.strip_edges().is_empty())
