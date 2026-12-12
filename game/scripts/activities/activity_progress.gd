extends RefCounted
## Drafts, completion markers and race records have independent files so a
## save for one activity cannot overwrite another activity's progress.

const DIRECTORY := "user://activity-progress-v1"
const Programs = preload("res://scripts/activities/garden_program.gd")
const BirdFlight = preload("res://scripts/bird_flight.gd")
const COURSES: Array[String] = ["car_circuit", "balloon_rings"]
const WILLOW_COST := 12
const WILLOW_MARKER := "nursery-willow-unlocked"
const RESERVOIR_COST := 24
const RESERVOIR_MARKER := "nursery-reservoir-unlocked"
const REACH_TOOL_COST := 32
const REACH_TOOL_MARKER := "nursery-reach-tool-unlocked"
const LOTUS_MARSH_COST := 40
const LOTUS_MARSH_MARKER := "nursery-lotus-marsh-unlocked"
const HARVEST_HOOK_COST := 56
const HARVEST_HOOK_MARKER := "nursery-harvest-hook-unlocked"
const STONE_RING_COST := 72
const STONE_RING_MARKER := "nursery-stone-ring-unlocked"
const SPEED_CONTROL_COST := 96
const SPEED_CONTROL_MARKER := "nursery-speed-control-unlocked"
const ALDER_CROSSING_COST := 128
const ALDER_CROSSING_MARKER := "nursery-alder-crossing-unlocked"
const NURSERY_UPGRADE_COSTS := {
 WILLOW_MARKER:WILLOW_COST, RESERVOIR_MARKER:RESERVOIR_COST, REACH_TOOL_MARKER:REACH_TOOL_COST,
 LOTUS_MARSH_MARKER:LOTUS_MARSH_COST, HARVEST_HOOK_MARKER:HARVEST_HOOK_COST,
 STONE_RING_MARKER:STONE_RING_COST, SPEED_CONTROL_MARKER:SPEED_CONTROL_COST,
 ALDER_CROSSING_MARKER:ALDER_CROSSING_COST,
}
const NURSERY_UNLOCKS := {
 Programs.WILLOW_NURSERY.id:WILLOW_MARKER,
 Programs.LOTUS_MARSH.id:LOTUS_MARSH_MARKER,
 Programs.STONE_RING_NURSERY.id:STONE_RING_MARKER,
 Programs.ALDER_CROSSING.id:ALDER_CROSSING_MARKER,
}
const DRAFT_COPY_SEPARATOR := "-copy-"
const MAX_DRAFT_NAME := 48
const NURSERY_BEST_PREFIX := "nursery-best-"
const NURSERY_TALLY_PREFIX := "nursery-yield-"
const NURSERY_TALLY_SUFFIX := ".txt"
const CAMPAIGN_FILE := "pond-campaign-v1.json"

var best: Dictionary = {}
var split_records: Dictionary = {}
var drafts: Dictionary = {}
var python_drafts: Dictionary = {}
var draft_names: Dictionary = {}
var draft_selections: Dictionary = {}
var draft_breakpoint_records: Dictionary = {}
var solved: Dictionary = {}
var garden_best: Dictionary = {}
var garden_best_programs: Dictionary = {}
var garden_best_python: Dictionary = {}
var nursery_upgrades: Dictionary = {}
var nursery_targets: Dictionary = {}
var nursery_bests: Dictionary = {}
var nursery_harvested := 0
var session_harvests := 0
var nursery_tally := ""
var campaign_save: Dictionary = {}
var campaign_load_error := false
var folder := ""
var pending: Dictionary = {}

static func cloudring_bird_id(bird: StringName) -> String:
 return "balloon_rings_bird_" + str(bird)

static func _course_ids() -> Array[String]:
 var ids := COURSES.duplicate()
 for bird in BirdFlight.TUNING:
  ids.append(cloudring_bird_id(bird))
 return ids

func load_from(path: String) -> void:
 folder = ProjectSettings.globalize_path(path)
 best.clear()
 split_records.clear()
 session_harvests = 0
 nursery_tally = ""
 nursery_harvested = 0
 nursery_upgrades.clear()
 nursery_targets.clear()
 nursery_bests.clear()
 drafts.clear()
 python_drafts.clear()
 draft_names.clear()
 draft_selections.clear()
 draft_breakpoint_records.clear()
 campaign_save.clear()
 campaign_load_error = false
 if not DirAccess.dir_exists_absolute(folder):
  return
 var names := DirAccess.get_files_at(folder)
 _load_nursery(names)
 if CAMPAIGN_FILE in names:
  var saved_field := JSON.new()
  var field := Programs.new()
  field.load_puzzle(Programs.GARDENS.find(Programs.POND_CAMPAIGN))
  if saved_field.parse(FileAccess.get_file_as_string(folder.path_join(CAMPAIGN_FILE))) == OK and saved_field.data is Dictionary and field.restore_campaign(saved_field.data):
   campaign_save = field.campaign_snapshot()
  else:
   campaign_load_error = true
 for course in _course_ids():
  var prefix := "best-" + course + "-"
  for name in names:
   if not name.begins_with(prefix) or not name.ends_with(".ms"):
    continue
   var record := name.trim_prefix(prefix).trim_suffix(".ms").split("-", true, 1)
   if not record[0].is_valid_int() or int(record[0]) <= 0:
    continue
   var milliseconds := int(record[0])
   best[course] = minf(float(best.get(course, INF)), milliseconds / 1000.0)
   if record.size() == 2 and record[1].length() == 64:
    var data := JSON.new()
    if data.parse(FileAccess.get_file_as_string(folder.path_join(name))) == OK and data.data is Array:
     _remember_splits(course, record[1], data.data, milliseconds)
 for puzzle in Programs.GARDENS:
  var id: String = puzzle.id
  var draft := folder.path_join("draft-" + id + ".txt")
  if FileAccess.file_exists(draft):
   drafts[id] = FileAccess.get_file_as_string(draft)
  var python_draft := folder.path_join("draft-" + id + ".py")
  if FileAccess.file_exists(python_draft):
   python_drafts[id] = FileAccess.get_file_as_string(python_draft)
  var copy_prefix := "draft-" + id + DRAFT_COPY_SEPARATOR
  for name in names:
   if not name.begins_with(copy_prefix) or name.get_extension() not in ["py", "txt"]:
    continue
   var saved := python_drafts if name.ends_with(".py") else drafts
   var file_key := name.trim_prefix("draft-")
   saved[file_key.get_basename()] = FileAccess.get_file_as_string(folder.path_join(name))
   var title_file := "draft-name-" + file_key + ".txt"
   if title_file in names:
    draft_names[file_key] = _clean_draft_name(FileAccess.get_file_as_string(folder.path_join(title_file)))
  for python: bool in [true, false]:
   var context := _draft_file_key(id, python)
   var selection_file := "draft-selected-" + context + ".txt"
   if selection_file in names:
    var key := FileAccess.get_file_as_string(folder.path_join(selection_file)).strip_edges()
    if _has_draft_copy(id, key, python):
     draft_selections[context] = key
  if puzzle.get("practice", false):
   var target_file := "target-" + id + ".txt"
   if target_file in names:
    var stored := FileAccess.get_file_as_string(folder.path_join(target_file)).strip_edges()
    if stored.is_valid_int():
     var value := int(stored)
     if value >= 1 and value <= Programs.MAX_HARVEST_TARGET:
      nursery_targets[id] = value
   continue
  var marker := "solved-" + id
  if marker in names:
   solved[id] = true
  var prefix := marker + "-"
  var best_actions := Programs.MAX_STEPS + 1
  var best_file := ""
  for name in names:
   if not name.begins_with(prefix):
    continue
   var count := name.trim_prefix(prefix)
   if count.is_valid_int() and int(count) in range(1, best_actions):
    best_actions = int(count)
    best_file = name
  if not best_file.is_empty():
   solved[id] = true
   garden_best[id] = best_actions
   var program := FileAccess.get_file_as_string(folder.path_join(best_file))
   garden_best_python.erase(id)
   if program.begins_with("{"):
    var record: Variant = JSON.parse_string(program)
    if record is Dictionary and record.get("format") == "python" and record.get("source") is String:
     program = record.source
     garden_best_python[id] = true
   if program.is_empty():
    garden_best_programs.erase(id)
   else:
    garden_best_programs[id] = program

func comparison(course: String, layout: String, checkpoints: int) -> Array:
 return split_records.get(_split_key(course, layout, checkpoints), [])

func remember_campaign(board: Programs) -> void:
 campaign_save = board.campaign_snapshot()
 if not folder.is_empty() and not campaign_load_error:
  pending[CAMPAIGN_FILE] = JSON.stringify(campaign_save) + "\n"

func record_run(course: String, seconds: float, layout: String, splits: PackedFloat64Array) -> Error:
 if course not in _course_ids() or not is_finite(seconds) or seconds <= 0 or splits.is_empty():
  return ERR_INVALID_PARAMETER
 var milliseconds := maxi(1, roundi(seconds * 1000))
 var times_ms: Array[int] = []
 for split in splits:
  times_ms.append(roundi(split * 1000))
 times_ms[-1] = milliseconds
 if not _remember_splits(course, layout, times_ms, milliseconds):
  return OK
 best[course] = minf(float(best.get(course, INF)), milliseconds / 1000.0)
 # Layout-specific runs can coexist with older time-only records and with
 # finishes saved by another instance of the game.
 return _save("best-%s-%d-%s.ms" % [course, milliseconds, layout], JSON.stringify(times_ms))

func _remember_splits(course: String, layout: String, times_ms: Array, milliseconds: int) -> bool:
 if times_ms.is_empty():
  return false
 var previous := 0
 var validated: Array[int] = []
 for value in times_ms:
  if not (value is int or value is float) or value < previous or value > milliseconds or value != int(value):
   return false
  previous = int(value)
  validated.append(previous)
 if previous != milliseconds:
  return false
 var key := _split_key(course, layout, validated.size())
 if split_records.has(key) and split_records[key][-1] <= milliseconds:
  return false
 split_records[key] = validated
 return true

func _split_key(course: String, layout: String, checkpoints: int) -> String:
 return "%s/%s/%d" % [course, layout, checkpoints]

func earned_lilies() -> int:
 var total := 0
 for puzzle in Programs.PUZZLES:
  if solved.has(puzzle.id):
   total += Programs.puzzle_lilies(puzzle)
 return total

func lesson_available(puzzle: Dictionary, lilies: int) -> bool:
 var id: String = puzzle.id
 var upgrade: String = NURSERY_UNLOCKS.get(id, "")
 if not upgrade.is_empty():
  return has_nursery_upgrade(upgrade)
 return lilies >= int(puzzle.get("unlock_lilies", 0)) or solved.has(id) or drafts.has(id) or python_drafts.has(id)

func nursery_balance() -> int:
 var spent := 0
 for upgrade: String in nursery_upgrades:
  spent += NURSERY_UPGRADE_COSTS[upgrade]
 return maxi(0, nursery_harvested - spent)

func has_nursery_upgrade(upgrade: String) -> bool:
 return nursery_upgrades.has(upgrade)

func next_nursery_upgrade() -> String:
 for upgrade: String in NURSERY_UPGRADE_COSTS:
  if not has_nursery_upgrade(upgrade):
   return upgrade
 return ""

func record_nursery_harvest(yield_lilies := 1) -> Error:
 nursery_harvested += yield_lilies
 if folder.is_empty():
  return OK
 session_harvests += yield_lilies
 if nursery_tally.is_empty():
  # Each game session writes its own cumulative harvests.
  var key := "%d-%d-%d" % [roundi(Time.get_unix_time_from_system() * 1000), OS.get_process_id(), Time.get_ticks_usec()]
  nursery_tally = NURSERY_TALLY_PREFIX + key + NURSERY_TALLY_SUFFIX
 return _save(nursery_tally, str(session_harvests))

func refresh_nursery() -> Error:
 if folder.is_empty():
  return OK
 var error := flush()
 if error == OK:
  var names := DirAccess.get_files_at(folder) if DirAccess.dir_exists_absolute(folder) else PackedStringArray()
  _load_nursery(names)
 return error

func buy_nursery_upgrade(upgrade: String) -> Error:
 var error := refresh_nursery()
 if error != OK or has_nursery_upgrade(upgrade):
  return error
 if upgrade.is_empty() or upgrade != next_nursery_upgrade() or nursery_balance() < int(NURSERY_UPGRADE_COSTS[upgrade]):
  return ERR_UNAVAILABLE
 if not folder.is_empty():
  # The same marker charges the balance once, even across game instances.
  var marker := folder.path_join(upgrade)
  error = _write(marker, "unlocked")
  if error != OK and not FileAccess.file_exists(marker):
   return error
 nursery_upgrades[upgrade] = true
 return OK

func _load_nursery(names: PackedStringArray) -> void:
 _load_nursery_bests(names)
 nursery_upgrades.clear()
 for upgrade: String in NURSERY_UPGRADE_COSTS:
  if upgrade in names:
   nursery_upgrades[upgrade] = true
 nursery_harvested = 0
 for name in names:
  if not name.begins_with(NURSERY_TALLY_PREFIX) or not name.ends_with(NURSERY_TALLY_SUFFIX):
   continue
  var tally := FileAccess.get_file_as_string(folder.path_join(name)).strip_edges()
  if tally.is_valid_int() and int(tally) > 0:
   nursery_harvested += int(tally)

func _nursery_best_key(id: String, board: Programs) -> String:
 var tools := int(board.reach_tool) + 2 * int(board.harvest_hook)
 var layout := "/".join(board.rows).sha256_text().left(12)
 return "%s-%s-%d-%d-%d" % [id, layout, board.harvest_target, board.water_capacity, tools]

func nursery_record(id: String, board: Programs) -> Dictionary:
 return nursery_bests.get(_nursery_best_key(id, board), {})

func nursery_best(id: String, board: Programs) -> Vector3i:
 return nursery_record(id, board).get("score", Vector3i.ZERO)

func _remember_nursery_best(key: String, result: Vector3i, source := "", python := false) -> bool:
 var previous: Dictionary = nursery_bests.get(key, {})
 var score: Vector3i = previous.get("score", Vector3i.ZERO)
 # Order by actions, then water doses, then fills. A tie can supply missing source.
 if score != Vector3i.ZERO and (score < result or (score == result and (source.is_empty() or not previous.source.is_empty()))):
  return false
 nursery_bests[key] = {"score":result, "source":source, "python":python}
 return true

func _load_nursery_bests(names: PackedStringArray) -> void:
 nursery_bests.clear()
 for name in names:
  var extension := name.get_extension()
  if not name.begins_with(NURSERY_BEST_PREFIX) or extension not in ["txt", "json"]:
   continue
  var record := name.trim_prefix(NURSERY_BEST_PREFIX).get_basename().rsplit("-", true, 3)
  if record.size() != 4 or not record[1].is_valid_int() or not record[2].is_valid_int() or not record[3].is_valid_int():
   continue
  var result := Vector3i(int(record[1]), int(record[2]), int(record[3]))
  if result.x <= 0 or result.y < 0 or result.z < 0 or result.y + result.z > result.x:
   continue
  var source := ""
  var python := false
  if extension == "json":
   var stored := JSON.new()
   if stored.parse(FileAccess.get_file_as_string(folder.path_join(name))) == OK and stored.data is Dictionary:
    var draft: Dictionary = stored.data
    if draft.get("source") is String and draft.get("format") in ["python", "classic"]:
     source = draft.source
     python = draft.format == "python"
  _remember_nursery_best(record[0], result, source, python)

func record_nursery_best(id: String, board: Programs, source: String, python: bool) -> Error:
 if source.is_empty() or not board.practice or board.campaign or board.starting_turn != 0 or board.run_harvest_count() < board.harvest_target or not board.runtime_error.is_empty():
  return ERR_INVALID_PARAMETER
 var key := _nursery_best_key(id, board)
 var result := Vector3i(board.run_action_count(), board.run_water_used, board.run_fills)
 if not _remember_nursery_best(key, result, source, python):
  return OK
 # The score-specific file keeps each program with the result it earned.
 var filename := "%s%s-%d-%d-%d.json" % [NURSERY_BEST_PREFIX, key, result.x, result.y, result.z]
 return _save(filename, JSON.stringify({"format":"python" if python else "classic", "source":source}))

func next_lesson(lilies: int) -> int:
 for index in Programs.PUZZLES.size():
  var item: Dictionary = Programs.PUZZLES[index]
  if not solved.has(item.id) and lesson_available(item, lilies):
   return index
 return -1

func nursery_target(id: String) -> int:
 return int(nursery_targets.get(id, Programs.DEFAULT_HARVEST_TARGET))

func set_nursery_target(id: String, value: int) -> Error:
 if value < 1 or value > Programs.MAX_HARVEST_TARGET:
  return ERR_INVALID_PARAMETER
 if not Programs.GARDENS.any(func(item: Dictionary) -> bool: return item.id == id and item.get("practice", false)):
  return ERR_INVALID_PARAMETER
 nursery_targets[id] = value
 return _save("target-" + id + ".txt", str(value))

func draft_copy_keys(id: String, python: bool) -> PackedStringArray:
 var saved := python_drafts if python else drafts
 var copies := PackedStringArray()
 for key: String in saved:
  if key.begins_with(id + DRAFT_COPY_SEPARATOR):
   copies.append(key)
 copies.sort()
 return copies

func create_draft_copy(id: String, source: String, python: bool) -> Dictionary:
 var unique := "%016d-%010d-%016d" % [roundi(Time.get_unix_time_from_system() * 1000), OS.get_process_id(), Time.get_ticks_usec()]
 var key := id + DRAFT_COPY_SEPARATOR + unique
 return {"key":key, "error":edit_draft(key, source, python)}

func _draft_file_key(key: String, python: bool) -> String:
 return key + (".py" if python else ".txt")

func _has_draft_copy(id: String, key: String, python: bool) -> bool:
 var saved := python_drafts if python else drafts
 return key.begins_with(id + DRAFT_COPY_SEPARATOR) and saved.has(key)

func selected_draft(id: String, python: bool) -> String:
 return draft_selections.get(_draft_file_key(id, python), id)

func select_draft(id: String, key: String, python: bool) -> Error:
 if key != id and not _has_draft_copy(id, key, python):
  return ERR_INVALID_PARAMETER
 var context := _draft_file_key(id, python)
 if selected_draft(id, python) == key:
  return OK
 draft_selections[context] = key
 return _save("draft-selected-" + context + ".txt", key)

func _clean_draft_name(value: String) -> String:
 return value.replace("\r", " ").replace("\n", " ").strip_edges().left(MAX_DRAFT_NAME)

func draft_copy_name(key: String, python: bool) -> String:
 return draft_names.get(_draft_file_key(key, python), "")

func rename_draft_copy(id: String, key: String, python: bool, value: String) -> Error:
 if not _has_draft_copy(id, key, python):
  return ERR_INVALID_PARAMETER
 var name := _clean_draft_name(value)
 var file_key := _draft_file_key(key, python)
 draft_names[file_key] = name
 return _save("draft-name-" + file_key + ".txt", name)

func edit_draft(id: String, text: String, python := false) -> Error:
 var saved := python_drafts if python else drafts
 saved[id] = text
 return _save("draft-" + _draft_file_key(id, python), text)

func _draft_breakpoint_record(name: String) -> String:
 if not draft_breakpoint_records.has(name) and not folder.is_empty():
  var path := folder.path_join(name)
  draft_breakpoint_records[name] = FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
 return draft_breakpoint_records.get(name, "")

func draft_breakpoints(key: String, python: bool, text: String, line_count: int) -> PackedInt32Array:
 var name := "draft-breakpoints-" + _draft_file_key(key, python) + ".txt"
 var fields := _draft_breakpoint_record(name).split("\n", false)
 var lines := PackedInt32Array()
 # Match the exact saved source before applying its line numbers.
 if fields.is_empty() or fields[0] != text.sha256_text():
  return lines
 for field in fields.slice(1):
  if not field.is_valid_int():
   continue
  var line := int(field)
  if line >= 0 and line < line_count and not lines.has(line):
   lines.append(line)
 lines.sort()
 return lines

func save_draft_breakpoints(key: String, python: bool, text: String, lines: PackedInt32Array) -> Error:
 var name := "draft-breakpoints-" + _draft_file_key(key, python) + ".txt"
 var record := ""
 if not lines.is_empty():
  var fields := PackedStringArray([text.sha256_text()])
  for line in lines:
   fields.append(str(line))
  record = "\n".join(fields) + "\n"
 if _draft_breakpoint_record(name) == record:
  return OK
 draft_breakpoint_records[name] = record
 return _save(name, record)

func complete_puzzle(id: String, actions: int, program: String, python := false) -> Error:
 if actions <= 0 or actions > Programs.MAX_STEPS or program.is_empty():
  return ERR_INVALID_PARAMETER
 solved[id] = true
 var previous: int = garden_best.get(id, Programs.MAX_STEPS + 1)
 if actions > previous or (actions == previous and garden_best_programs.has(id)):
  return OK
 garden_best[id] = actions
 garden_best_programs[id] = program
 garden_best_python[id] = python
 # Store the source with its score so a different record cannot supply the code.
 var stored := JSON.stringify({"format":"python", "source":program}) if python else program
 return _save("solved-%s-%d" % [id, actions], stored)

func _save(name: String, text: String) -> Error:
 if folder.is_empty():
  return OK
 pending[name] = text
 return flush()

func flush() -> Error:
 if pending.is_empty():
  return OK
 var failure := DirAccess.make_dir_recursive_absolute(folder)
 if failure != OK:
  return failure
 for name in pending.keys():
  var result := _write(folder.path_join(name), pending[name])
  if result == OK:
   pending.erase(name)
  else:
   failure = result
 return failure

func _write(path: String, text: String) -> Error:
 # Write to a sibling and replace only after the entire file is on disk.
 var temporary := "%s.%d.%d.part" % [path, OS.get_process_id(), Time.get_ticks_usec()]
 var file := FileAccess.open(temporary, FileAccess.WRITE)
 if not file:
  return FileAccess.get_open_error()
 file.store_string(text)
 file.flush()
 var error := file.get_error()
 file.close()
 if error == OK:
  error = DirAccess.rename_absolute(temporary, path)
 if error != OK:
  DirAccess.remove_absolute(temporary)
 return error
