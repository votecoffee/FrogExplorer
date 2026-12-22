extends RefCounted
## Writes a pair of CSV files together as a local practice snapshot.

const TOTALS_FILE := "practice-totals.csv"
const ROUNDS_FILE := "recent-rounds.csv"
const ROUND_ACTIVITIES := ["lesson", "review", "crossing", "forge", "segment", "dictation", "decode", "story", "sort",
 "word_workshop", "word_choices"]

static func write(root: String, curriculum: RefCounted, journal: RefCounted, now: int) -> Dictionary:
 if FileAccess.file_exists(root):
  return {"error":ERR_ALREADY_EXISTS}
 var result := DirAccess.make_dir_recursive_absolute(root)
 if result != OK:
  return {"error":result}
 var stamp := _timestamp(now).replace(":", "-")
 var name := "echo-valley-%s-%d-%d" % [stamp, OS.get_process_id(), Time.get_ticks_usec()]
 var folder := root.path_join(name)
 var staging := root.path_join("." + name + ".pending")
 if DirAccess.dir_exists_absolute(folder) or FileAccess.file_exists(folder):
  return {"error":ERR_ALREADY_EXISTS}
 result = DirAccess.make_dir_absolute(staging)
 if result != OK:
  return {"error":result}
 var groups: Dictionary = curriculum.topic_groups()
 var names := {}
 var totals: Array[PackedStringArray] = [PackedStringArray([
  "topic_type", "topic_id", "topic_title", "lesson_complete", "scored_prompts", "correct", "first_try",
  "sound_box_prompts", "sound_box_first_try", "dictation_prompts", "dictation_first_try",
  "references_opened", "review_due_at_utc"
 ])]
 for kind: String in groups:
  for topic: Dictionary in groups[kind]:
   names[topic.id] = topic.title
   totals.append(_total_row(kind, topic, journal.record(topic.id)))
 result = _write_csv(staging.path_join(TOTALS_FILE), totals)
 if result == OK:
  result = _write_csv(staging.path_join(ROUNDS_FILE), _round_rows(journal.recent_rounds, names))
 if result == OK:
  result = DirAccess.rename_absolute(staging, folder)
 if result != OK:
  for file in [TOTALS_FILE, ROUNDS_FILE]:
   var path := staging.path_join(file)
   if FileAccess.file_exists(path):
    DirAccess.remove_absolute(path)
  DirAccess.remove_absolute(staging)
  return {"error":result}
 return {"error":OK, "path":folder}

static func _total_row(kind: String, topic: Dictionary, skill: Dictionary) -> PackedStringArray:
 var pattern := kind == "pattern"
 var dictation := pattern or kind == "longer_spelling"
 var scored := kind != "syllable_set"
 return PackedStringArray([
  kind, topic.id, topic.title,
  str(bool(skill.get("completed", false))) if pattern else "",
  _count(skill, "total") if scored else "",
  _count(skill, "correct") if scored else "",
  _count(skill, "independent") if scored else "",
  _count(skill, "segment_total") if pattern else "",
  _count(skill, "segment_independent") if pattern else "",
  _count(skill, "dictation_total") if dictation else "",
  _count(skill, "dictation_independent") if dictation else "",
  _count(skill, "decode_compared") if kind in ["pattern", "syllable_set"] else "",
  _timestamp(int(skill.get("due", 0))) if pattern else ""
 ])

static func _round_rows(history: Array[Dictionary], names: Dictionary) -> Array[PackedStringArray]:
 var rows: Array[PackedStringArray] = [PackedStringArray([
  "finished_at_utc", "activity", "topic_id", "topic_title", "route", "prompts", "correct",
  "first_try", "references_opened"
 ])]
 for entry: Dictionary in history:
  var activity: String = entry.get("activity", "")
  var id: String = entry.get("topic", "")
  if activity not in ROUND_ACTIVITIES or not names.has(id):
   continue
  var decoding := activity == "decode"
  rows.append(PackedStringArray([
   _timestamp(int(entry.get("finished_at", 0))), activity, id, names[id],
   "outpost" if entry.get("in_world", false) else "panel",
   _count(entry, "total"), "" if decoding else _count(entry, "correct"),
   "" if decoding else _count(entry, "first_try"), _count(entry, "references") if decoding else ""
  ]))
 return rows

static func _count(record: Dictionary, key: String) -> String:
 return str(int(record.get(key, 0)))

static func _timestamp(seconds: int) -> String:
 return Time.get_datetime_string_from_unix_time(seconds) + "Z" if seconds > 0 else ""

static func _write_csv(path: String, rows: Array[PackedStringArray]) -> Error:
 var file := FileAccess.open(path, FileAccess.WRITE)
 if file == null:
  return FileAccess.get_open_error()
 if not file.store_buffer(PackedByteArray([0xef, 0xbb, 0xbf])):
  return ERR_FILE_CANT_WRITE
 for row in rows:
  if not file.store_csv_line(row):
   return ERR_FILE_CANT_WRITE
 file.flush()
 var result := file.get_error()
 file.close()
 return result
