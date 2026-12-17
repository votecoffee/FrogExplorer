extends RefCounted
## Stores practice totals, recent rounds and a lesson checkpoint. Voice recordings are in memory.

const SAVE_PATH := "user://echo-valley-v1.json"
const WordCheck = preload("res://scripts/activities/echo_valley_word_check.gd")
const CourseState = preload("res://scripts/activities/echo_valley_course_state.gd")
const Bee = preload("res://scripts/activities/echo_valley_spelling_bee.gd")
const REVIEW_DAYS := [1, 3, 7, 14, 30]
const PLACEMENT_AGREEMENT := 2
const RECENT_ROUND_LIMIT := 50
const GOAL_ACTIVITIES := ["crossing", "forge", "segment", "dictation"]
const GOAL_ROUND_LIMIT := 5
const STUDY_ACTIVITIES := ["syllables", "dictation", "decode"]
const CRYSTALS := [
 {"id":"listening", "title":"Listening", "color":"#6de3ff",
  "goal":"Match all three words in a Lily Pad Crossing round on the pond or in the panel."},
 {"id":"spelling", "title":"Spelling", "color":"#ffc677",
  "goal":"Solve every word in a Word Forge or Word Dictation round."},
 {"id":"reading", "title":"Reading", "color":"#d5a3ff",
  "goal":"Answer two Story Trail questions correctly."}
]
const SHOP := {
 "amber": {"name":"Amber beacons", "cost":50, "color":"#ffd17e"},
 "mint": {"name":"Jade beacons", "cost":100, "color":"#8affc0"}
}

var path := ""
var fireflies := 0
var skills: Dictionary = {}
var owned: Array = []
var beacon := ""
var placement := -1
var placement_results: Dictionary = {}
var sound_count_results: Array[Dictionary] = []
var spelling_check_results: Array[Dictionary] = []
var slower_voice := false
var spelling_bee_best: Dictionary = {}
var spelling_bee_level := ""
var spelling_bee_round: Dictionary = {}
# Insertion order preserves the last pattern across changes to numbered sets.
var spelling_bee_practice := {}
var bee_bank := Bee.Bank.new(REVIEW_DAYS)
var lookout_celebrated := false
var previous_placement_results: Dictionary = {}
var previous_sound_count_results: Array[Dictionary] = []
var previous_spelling_check_results: Array[Dictionary] = []
var checkpoint: Dictionary = {}
var recent_rounds: Array[Dictionary] = []
var practice_goal: Dictionary = {}
var study_focus: Array[Dictionary] = []
var word_check := WordCheck.new()
var course := CourseState.new()
var load_failed := false

func load_from(save_path: String) -> void:
 path = save_path
 word_check.restore(null)
 course.restore(null)
 slower_voice = false
 spelling_bee_best.clear()
 spelling_bee_level = ""
 spelling_bee_round.clear()
 spelling_bee_practice.clear()
 bee_bank.restore(null)
 bee_bank.restore_review(null, Bee.SETS)
 lookout_celebrated = false
 if not FileAccess.file_exists(path):
  return
 var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
 if not data is Dictionary or data.get("version") != 1:
  load_failed = true
  return
 word_check.restore(data.get("word_check"))
 course.restore(data.get("course_v1"))
 var saved_speed: Variant = data.get("slower_voice")
 if saved_speed is bool:
  slower_voice = saved_speed
 lookout_celebrated = data.get("lookout_celebrated", false) == true
 fireflies = maxi(0, int(data.get("fireflies", 0)))
 placement = int(data.get("placement", -1))
 placement_results = _read_placement(data.get("placement_results"))
 previous_placement_results = _read_placement(data.get("previous_placement_results"))
 sound_count_results = _read_sound_counts(data.get("sound_count_results"))
 previous_sound_count_results = _read_sound_counts(data.get("previous_sound_count_results"))
 spelling_check_results = _read_spellings(data.get("spelling_check_results"))
 previous_spelling_check_results = _read_spellings(data.get("previous_spelling_check_results"))
 bee_bank.restore(data.get("spelling_bee_recent"))
 var shown: Variant = data.get("spelling_bee_practice")
 if shown is Array and not shown.is_empty() and bee_bank.load_bank():
  for word: Variant in shown:
   if word is String and bee_bank.by_word.has(word):
    spelling_bee_practice[word] = true
 bee_bank.restore_review(data.get("spelling_bee_review"), Bee.SETS, data.get("spelling_bee_followups"))
 var saved_level: Variant = data.get("spelling_bee_level")
 if saved_level is String and saved_level in Bee.Bank.ADAPTIVE_LEVELS:
  spelling_bee_level = saved_level
 spelling_bee_round = bee_bank.restore_adaptive_round(data.get("spelling_bee_round"))
 var saved_bee: Variant = data.get("spelling_bee_best")
 if saved_bee is Dictionary:
  for id: String in saved_bee:
   if not Bee.SETS.has(id) and not (bee_bank.load_bank() and (bee_bank.levels.has(id) or bee_bank.skills.has(id))):
    continue
   var score: Variant = saved_bee.get(id, -1)
   if (score is int or score is float) and score >= 0 and score <= Bee.ROUND_SIZE and score == int(score):
    spelling_bee_best[id] = int(score)
 beacon = str(data.get("beacon", ""))
 if data.get("skills") is Dictionary:
  skills = data.skills
 if data.get("owned") is Array:
  owned = data.owned
 if data.get("checkpoint") is Dictionary:
  checkpoint = data.checkpoint
 recent_rounds.clear()
 if data.get("recent_rounds") is Array:
  for entry in data.recent_rounds.slice(0, RECENT_ROUND_LIMIT):
   if entry is Dictionary and entry.has_all(["topic", "activity", "finished_at", "total"]):
    recent_rounds.append(entry)
 practice_goal.clear()
 var goal: Variant = data.get("practice_goal")
 if goal is Dictionary:
  set_practice_goal(str(goal.get("topic", "")), str(goal.get("activity", "")), int(goal.get("target", 0)))
  if not practice_goal.is_empty():
   practice_goal.completed = clampi(int(goal.get("completed", 0)), 0, practice_goal.target)
 study_focus.clear()
 if data.get("study_focus") is Array:
  for entry in data.study_focus:
   if entry is Dictionary and entry.get("activity") is String and entry.get("topic") is String:
    add_study_focus(entry.activity, entry.topic)

func set_practice_goal(topic: String, activity: String, target: int) -> void:
 if not topic.is_empty() and activity in GOAL_ACTIVITIES and target >= 1 and target <= GOAL_ROUND_LIMIT:
  practice_goal = {"topic":topic, "activity":activity, "target":target, "completed":0}

func add_study_focus(activity: String, topic: String) -> bool:
 var entry := {"activity":activity, "topic":topic}
 if activity not in STUDY_ACTIVITIES or topic.is_empty() or entry in study_focus:
  return false
 study_focus.append(entry)
 return true

func record(id: String) -> Dictionary:
 var value: Variant = skills.get(id, {})
 return value if value is Dictionary else {}

func save() -> Error:
 if path.is_empty():
  return OK
 if load_failed:
  return ERR_FILE_CORRUPT
 var temp := path + ".tmp"
 var file := FileAccess.open(temp, FileAccess.WRITE)
 if file == null:
  return FileAccess.get_open_error()
 file.store_string(JSON.stringify({
  "version":1, "fireflies":fireflies, "skills":skills, "owned":owned,
  "beacon":beacon, "placement":placement, "placement_results":placement_results,
  "sound_count_results":sound_count_results,
  "spelling_check_results":spelling_check_results,
  "slower_voice":slower_voice,
  "spelling_bee_best":spelling_bee_best,
  "spelling_bee_level":spelling_bee_level,
  "spelling_bee_round":spelling_bee_round,
  "spelling_bee_practice":spelling_bee_practice.keys(),
  "spelling_bee_recent":bee_bank.recent,
  "spelling_bee_review":bee_bank.review,
  "spelling_bee_followups":bee_bank.followups,
  "lookout_celebrated":lookout_celebrated,
  "previous_placement_results":previous_placement_results,
  "previous_sound_count_results":previous_sound_count_results,
  "previous_spelling_check_results":previous_spelling_check_results,
  "checkpoint":checkpoint, "recent_rounds":recent_rounds, "practice_goal":practice_goal,
  "study_focus":study_focus, "word_check":word_check.snapshot(), "course_v1":course.snapshot()
 }))
 file.flush()
 var result := file.get_error()
 file.close()
 if result != OK:
  return result
 return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(path))

func finish_placement(lessons: Array, results: Dictionary) -> void:
 previous_placement_results = placement_results
 placement_results = results.duplicate(true)
 var all_matched := true
 for index in lessons.size():
  var result: Dictionary = placement_results.get(lessons[index].id, {})
  if int(result.get("missed", 0)) >= PLACEMENT_AGREEMENT:
   placement = index
   return
  all_matched = all_matched and int(result.get("matched", 0)) >= PLACEMENT_AGREEMENT
 placement = lessons.size() if all_matched else -1

func finish_sound_count_check(results: Array[Dictionary]) -> void:
 previous_sound_count_results = sound_count_results
 sound_count_results = results.duplicate(true)

func finish_spelling_check(results: Array[Dictionary]) -> void:
 previous_spelling_check_results = spelling_check_results
 spelling_check_results = results.duplicate(true)

func _read_placement(value: Variant) -> Dictionary:
 var results := {}
 if value is Dictionary:
  for pattern in value:
   var row: Variant = value[pattern]
   if row is Dictionary:
    results[pattern] = {"matched":int(row.get("matched", 0)), "missed":int(row.get("missed", 0)),
     "skipped":int(row.get("skipped", 0))}
 return results

func _read_sound_counts(value: Variant) -> Array[Dictionary]:
 var results: Array[Dictionary] = []
 if value is Array:
  for entry in value:
   if entry is Dictionary and entry.has_all(["word", "lesson", "marked", "expected"]):
    results.append({"word":str(entry.word), "lesson":str(entry.lesson),
     "marked":int(entry.marked), "expected":int(entry.expected)})
 return results

func _read_spellings(value: Variant) -> Array[Dictionary]:
 var results: Array[Dictionary] = []
 if value is Array:
  for entry in value:
   if entry is Dictionary and entry.has_all(["word", "lesson", "attempt"]):
    results.append({"word":str(entry.word), "lesson":str(entry.lesson), "attempt":str(entry.attempt)})
 return results

static func lesson_index(lessons: Array, id: String) -> int:
 return lessons.find_custom(func(lesson: Dictionary) -> bool: return lesson.id == id)

func sound_check_summary(lessons: Array) -> Dictionary:
 var summary := _check_summary()
 for entry: Dictionary in sound_count_results:
  var expected := int(entry.expected)
  var outcome := sound_count_outcome(entry)
  _count_check_outcome(summary, expected, outcome)
  if outcome == "missed" and (summary.sample.is_empty() or expected < int(summary.sample.expected)):
   var index := lesson_index(lessons, entry.lesson)
   if index >= 0:
    summary.suggestion = index
    summary.sample = entry
 return summary

func spelling_check_summary(lessons: Array) -> Dictionary:
 var summary := _check_summary()
 for entry: Dictionary in spelling_check_results:
  var index := lesson_index(lessons, entry.lesson)
  var family: String = lessons[index].unit if index >= 0 else "Other"
  var outcome := spelling_outcome(entry)
  _count_check_outcome(summary, family, outcome)
  if outcome == "missed" and index >= 0 and (summary.suggestion < 0 or index < summary.suggestion):
   summary.suggestion = index
   summary.sample = entry
 return summary

static func sound_count_outcome(entry: Dictionary) -> String:
 var marked := int(entry.marked)
 if marked < 0:
  return "skipped"
 return "correct" if marked == int(entry.expected) else "missed"

static func spelling_outcome(entry: Dictionary) -> String:
 if entry.attempt.is_empty():
  return "skipped"
 return "correct" if entry.attempt == entry.word else "missed"

func _check_summary() -> Dictionary:
 return {"groups":{}, "totals":{"correct":0, "missed":0, "skipped":0}, "suggestion":-1, "sample":{}}

func _count_check_outcome(summary: Dictionary, category: Variant, outcome: String) -> void:
 var group: Dictionary = summary.groups.get(category, {"correct":0, "missed":0, "skipped":0})
 group[outcome] += 1
 summary.totals[outcome] += 1
 summary.groups[category] = group

func finish(id: String, mode: String, correct: int, independent: int, total: int, now: int, in_world := false) -> int:
 var skill := record(id)
 skill.correct = int(skill.get("correct", 0)) + correct
 skill.independent = int(skill.get("independent", 0)) + independent
 skill.total = int(skill.get("total", 0)) + total
 if mode in ["segment", "dictation"]:
  var total_key := mode + "_total"
  var independent_key := mode + "_independent"
  skill[total_key] = int(skill.get(total_key, 0)) + total
  skill[independent_key] = int(skill.get(independent_key, 0)) + independent
 var reward := 0
 if mode == "lesson" and correct == total and not skill.get("completed", false):
  skill.completed = true
  reward = 50
 if mode == "review" and int(skill.get("due", 0)) > 0 and now >= int(skill.due) and independent == total:
  reward = 30
  skill.interval = mini(int(skill.get("interval", 0)) + 1, REVIEW_DAYS.size() - 1)
  skill.due = 0
 if skill.get("completed", false):
  if int(skill.get("due", 0)) == 0:
   skill.due = now + REVIEW_DAYS[int(skill.get("interval", 0))] * 86400
  elif mode == "review" and now >= int(skill.due):
   skill.interval = 0
   skill.due = now + 86400
 if mode in ["crossing", "forge", "segment", "dictation"] and correct == total and not skill.get(mode, false):
  skill[mode] = true
  reward = 10
 skills[id] = skill
 fireflies += reward
 if total > 0:
  _add_round({"topic":id, "activity":mode, "finished_at":now, "total":total,
   "correct":correct, "first_try":independent, "in_world":in_world})
  if correct == total and practice_goal.get("topic") == id and practice_goal.get("activity") == mode:
   practice_goal.completed = mini(int(practice_goal.completed) + 1, int(practice_goal.target))
 return reward

func record_decoding(id: String, compared: int, total: int, now: int) -> void:
 if compared > 0:
  var skill := record(id)
  skill.decode_compared = int(skill.get("decode_compared", 0)) + compared
  skills[id] = skill
 if total > 0:
  _add_round({"topic":id, "activity":"decode", "finished_at":now, "total":total, "references":compared})

func _add_round(entry: Dictionary) -> void:
 recent_rounds.push_front(entry)
 if recent_rounds.size() > RECENT_ROUND_LIMIT:
  recent_rounds.pop_back()

func lit_crystals(lessons: Array, stories: Array) -> Array[String]:
 var lit: Array[String] = []
 var listening := false
 var spelling := false
 for lesson: Dictionary in lessons:
  var skill := record(lesson.id)
  listening = listening or bool(skill.get("crossing", false))
  spelling = spelling or bool(skill.get("forge", false)) or bool(skill.get("dictation", false))
 if listening:
  lit.append("listening")
 if spelling:
  lit.append("spelling")
 var story_correct := 0
 for story: Dictionary in stories:
  story_correct += int(record(story.id).get("correct", 0))
 if story_correct >= 2:
  lit.append("reading")
 return lit

func review_schedule(lessons: Array) -> Array[Dictionary]:
 var schedule: Array[Dictionary] = []
 for index in lessons.size():
  var due := int(record(lessons[index].id).get("due", 0))
  if due > 0:
   schedule.append({"lesson":index, "due":due})
 schedule.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
  if a.due == b.due:
   return a.lesson < b.lesson
  return a.due < b.due
 )
 return schedule

func next_lesson(lessons: Array, starter_count: int) -> int:
 # A saved placement equal to the starter count means all checked patterns matched.
 if placement != starter_count:
  var start := clampi(placement, 0, maxi(0, starter_count - 1))
  for offset in starter_count:
   var index := (start + offset) % starter_count
   if not record(lessons[index].id).get("completed", false):
    return index
 for index in range(starter_count, lessons.size()):
  if not record(lessons[index].id).get("completed", false):
   return index
 return -1

func suggested(lessons: Array, starter_count: int, now: int) -> int:
 var schedule := review_schedule(lessons)
 if not schedule.is_empty() and schedule[0].due <= now:
  return schedule[0].lesson
 return maxi(0, next_lesson(lessons, starter_count))

func choose_beacon(id: String) -> bool:
 if not SHOP.has(id):
  return false
 if id not in owned:
  if fireflies < int(SHOP[id].cost):
   return false
  fireflies -= int(SHOP[id].cost)
  owned.append(id)
 beacon = id
 return true
