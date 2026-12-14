extends RefCounted
## Helper judgments for practice only. Keep the answer key and notes out of
## the learner journal, automatic placement, round history and review queues.
const SOURCE := "res://data/echo_course/spelling_checks.json"
const LABELS := {"whole":"Whole word", "part":"Focus only", "miss":"Revisit focus", "help":"Needed help", "skip":"Skipped"}
const FORMAT := "echo-valley-spelling-visits-v2"
const PRIORITY := ["miss", "part", "help", "whole"]

var cards := {}
var targets := {}
var marks := {}
var path := ""
var error := OK
var _previous := ""

func load_keys(lessons: RefCounted, bank: RefCounted) -> bool:
 if not cards.is_empty():
  return true
 var file := FileAccess.open(SOURCE, FileAccess.READ)
 return file != null and _index(lessons, bank, JSON.parse_string(file.get_as_text()))

func _index(lessons: RefCounted, bank: RefCounted, rows: Variant) -> bool:
 if not rows is Array or rows.is_empty():
  return false
 var marker := RegEx.create_from_string("^(?:[a-z']|\\[[a-z']+\\])+$")
 var index := {}
 var words := {}
 for level: Array in lessons.by_level.values():
  for lesson: Dictionary in level:
   if index.size() >= rows.size() or not rows[index.size()] is Dictionary:
    return false
   var row: Dictionary = rows[index.size()]
   if row.get("skill") != lesson.row.skill or row.get("pattern") != lesson.row.pattern:
    return false
   if not row.get("focus") is String or row.focus.strip_edges().is_empty():
    return false
   var card := {"lesson":lesson, "focus":row.focus, "a":[], "b":[]}
   for form: String in ["a", "b"]:
    if not row.get(form) is Array or row[form].size() != 3:
     return false
    for marked: Variant in row[form]:
     if not marked is String or not marked.contains("[") or marker.search(marked) == null:
      return false
     var word: String = marked.replace("[", "").replace("]", "")
     if words.has(word) or word in lesson.words or lessons.by_word.get(word) != lesson or not bank.prompts.has(word):
      return false
     var sentence: Variant = bank.prompts[word][1] if form == "a" else bank.review_sentences.get(word)
     if not sentence is String or sentence.count("{word}") != 1:
      return false
     words[word] = true
     card[form].append({"word":word, "marked":marked, "sentence":sentence.replace("{word}", word)})
   index[lesson.key] = card
 if index.size() != rows.size():
  return false
 cards = index
 targets = words
 return true

func _valid_day(value: Variant) -> bool:
 if not value is String or value.length() != 10 or value > Time.get_date_string_from_system():
  return false
 var parts: PackedStringArray = value.split("-")
 if parts.size() != 3:
  return false
 var year := int(parts[0])
 var month := int(parts[1])
 var day := int(parts[2])
 if year < 1 or month < 1 or month > 12 or day < 1 or value != "%04d-%02d-%02d" % [year, month, day]:
  return false
 var leap := year % 4 == 0 and (year % 100 != 0 or year % 400 == 0)
 return day <= [31, 29 if leap else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][month - 1]

func restore(journal_path: String) -> void:
 path = "" if journal_path.is_empty() else journal_path + ".pattern-checks.json"
 marks = {}
 _previous = ""
 error = OK
 if path.is_empty() or not FileAccess.file_exists(path):
  return
 # Reject an incomplete or newer record as a unit. Never overwrite it.
 error = ERR_FILE_CORRUPT
 var file := FileAccess.open(path, FileAccess.READ)
 if file == null or file.get_length() > 1024 * 1024:
  return
 _previous = file.get_as_text()
 var saved: Variant = JSON.parse_string(_previous)
 if not saved is Dictionary or saved.size() != 2 or saved.get("version") != 1 or not saved.get("checks") is Dictionary:
  return
 for word: String in saved.checks:
  var item: Variant = saved.checks[word]
  if not targets.has(word) or not item is Dictionary or item.size() != 2:
   return
  if not LABELS.has(item.get("mark")) or not _valid_day(item.get("date")):
   return
 marks = saved.checks
 error = OK

static func _write(destination: String, text: String) -> Error:
 var absolute := ProjectSettings.globalize_path(destination)
 var temp := absolute + ".%d-%d.tmp" % [OS.get_process_id(), Time.get_ticks_usec()]
 var file := FileAccess.open(temp, FileAccess.WRITE)
 if file == null:
  return FileAccess.get_open_error()
 file.store_string(text)
 file.flush()
 var result := file.get_error()
 file.close()
 if result == OK:
  result = DirAccess.rename_absolute(temp, absolute)
 if result != OK and FileAccess.file_exists(temp):
  DirAccess.remove_absolute(temp)
 return result

# Record only the requested word. A failed write must not appear in the plan.
func record(word: String, mark: String) -> Error:
 if error != OK:
  return error
 if not targets.has(word) or (not LABELS.has(mark) and not (mark == "remove" and marks.has(word))):
  return ERR_INVALID_PARAMETER
 var updated := marks.duplicate()
 updated.erase(word)
 if mark != "remove":
  updated[word] = {"mark":mark, "date":Time.get_date_string_from_system()}
 if not path.is_empty():
  if FileAccess.file_exists(path) != (not _previous.is_empty()) or \
    (not _previous.is_empty() and FileAccess.get_file_as_string(path) != _previous):
   error = ERR_FILE_ALREADY_IN_USE
   return error
  var text := JSON.stringify({"version":1, "checks":updated}, "", false)
  var result := _write(path, text)
  if result != OK:
   return result
  _previous = text
 marks = updated
 return OK

# The offline caller accepts a v2 copy with no guided visits. Never write
# into an existing visit file or assume two players share a record.
func export_copy() -> String:
 if marks.is_empty() or path.is_empty() or error != OK:
  return ""
 var folder := ProjectSettings.globalize_path(path).get_base_dir().path_join("echo-valley-exports")
 if DirAccess.make_dir_recursive_absolute(folder) != OK:
  return ""
 var name := "pattern-checks-%s-%d-%d.json" % [Time.get_date_string_from_system(), OS.get_process_id(), Time.get_ticks_usec()]
 var destination := folder.path_join(name)
 var text := JSON.stringify({"format":FORMAT, "rows":[], "checks":marks}, "", false)
 if FileAccess.file_exists(destination) or _write(destination, text) != OK:
  return ""
 return destination

func report(items: Array) -> Dictionary:
 var counts := {"whole":0, "part":0, "miss":0, "help":0, "skip":0, "untried":0}
 for item: Dictionary in items:
  var mark: String = marks.get(item.word, {}).get("mark", "untried")
  counts[mark] += 1
 counts.focus = counts.whole + counts.part
 counts.independent = counts.focus + counts.miss
 return counts

func reason(counts: Dictionary) -> String:
 for mark: String in PRIORITY:
  if counts[mark]:
   return mark
 return ""

func plan() -> Array[Dictionary]:
 var results: Array[Dictionary] = []
 for key: String in cards:
  var counts := report(cards[key].a + cards[key].b)
  if counts.untried < 6:
   results.append({"key":key, "counts":counts, "reason":reason(counts)})
 results.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
  # Whole spellings and skip-only records follow unresolved teaching needs.
  for mark: String in ["miss", "part", "help"]:
   if a.counts[mark] != b.counts[mark]:
    return a.counts[mark] > b.counts[mark]
  if a.reason.is_empty() != b.reason.is_empty():
   return b.reason.is_empty()
  return a.key < b.key)
 return results
