extends RefCounted
## Optional local archive for accepted Echo Valley takes.

const DIRECTORY := "Recordings"
const PROGRAM_ROOT_ENV := "FROGEXPLORER_PROGRAM_ROOT"
const TAKE_DIRECTORY_META := &"echo_valley_recording_directory"

static func directory() -> String:
 var root := OS.get_environment(PROGRAM_ROOT_ENV)
 if root.is_empty():
  if OS.has_feature("editor"):
   root = ProjectSettings.globalize_path("res://").trim_suffix("/")
   if root.get_file() == "game":
    root = root.get_base_dir()
  else:
   root = OS.get_executable_path().get_base_dir()
 return root.simplify_path().path_join(DIRECTORY) if root.is_absolute_path() else ""

static func slot_directory(slot: int) -> String:
 var root := directory()
 return "" if root.is_empty() else root.path_join("slot-%d" % slot)

static func save_take(take: AudioStreamWAV, slot: int, context: Dictionary) -> Error:
 var slot_path := slot_directory(slot)
 if slot_path.is_empty() or not DirAccess.dir_exists_absolute(slot_path.get_base_dir().get_base_dir()):
  return ERR_CANT_CREATE
 var result := DirAccess.make_dir_recursive_absolute(slot_path)
 if result != OK:
  return result
 var captured_at := Time.get_datetime_string_from_system(true) + "Z"
 var take_id := "%s-%d-%d" % [captured_at.replace(":", ""), OS.get_process_id(), Time.get_ticks_usec()]
 var final_path := slot_path.path_join(take_id)
 var staging := final_path + ".part"
 result = DirAccess.make_dir_absolute(staging)
 if result != OK:
  return result
 var audio_path := staging.path_join("audio.wav")
 var context_path := staging.path_join("context.json")
 result = take.save_to_wav(audio_path)
 if result == OK:
  var details := context.merged({
   "version":1, "player_slot":slot, "take_id":take_id, "captured_at_utc":captured_at,
   "audio":"audio.wav", "sample_rate_hz":take.mix_rate, "channels":2 if take.stereo else 1,
   "duration_seconds":take.get_length(),
  }, true)
  result = _write_json(context_path, details)
 if result == OK:
  result = DirAccess.rename_absolute(staging, final_path)
 if result != OK:
  for path in [audio_path, context_path, staging]:
   DirAccess.remove_absolute(path)
  return result
 take.set_meta(TAKE_DIRECTORY_META, final_path)
 return OK

static func save_analysis(take: AudioStreamWAV, result: Dictionary, request: String, role := "") -> Error:
 if take == null or not take.has_meta(TAKE_DIRECTORY_META):
  return OK
 var folder: String = take.get_meta(TAKE_DIRECTORY_META)
 var path := folder.path_join("analysis-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()])
 return write_json(path, {
  "version":1, "analyzed_at_utc":Time.get_datetime_string_from_system(true) + "Z",
  "request":request, "take_role":role, "result":result,
 })

static func write_json(path: String, data: Variant) -> Error:
 var staged := "%s.%d.%d.part" % [path, OS.get_process_id(), Time.get_ticks_usec()]
 var error := _write_json(staged, data)
 if error == OK:
  error = DirAccess.rename_absolute(staged, path)
 if error != OK:
  DirAccess.remove_absolute(staged)
 return error

static func _write_json(path: String, data: Variant) -> Error:
 var file := FileAccess.open(path, FileAccess.WRITE)
 if file == null:
  return FileAccess.get_open_error()
 file.store_string(JSON.stringify(data, " ") + "\n")
 file.flush()
 var result := file.get_error()
 file.close()
 return result
