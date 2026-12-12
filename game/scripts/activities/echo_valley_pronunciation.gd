extends Node
## Runs a short offline analysis through a private pipe. No recording file is created.

signal completed(result: Dictionary)

const WORKER := "res://scripts/activities/echo_valley_phonetic.py"
const TIMEOUT_MS := 60000

var thread: Thread
var pid := -1
var expires := 0

func _ready() -> void:
 set_process(false)

func available() -> bool:
 var python := OS.get_environment("FROG_SPEECH_PYTHON")
 var model := OS.get_environment("FROG_SPEECH_MODEL")
 return not python.is_empty() and not model.is_empty() and FileAccess.file_exists(python) \
  and FileAccess.file_exists(model.path_join("model.safetensors")) \
  and FileAccess.file_exists(ProjectSettings.globalize_path(WORKER))

func busy() -> bool:
 return thread != null

func start(recording: AudioStreamWAV) -> bool:
 if busy() or not available() or recording == null or recording.format != AudioStreamWAV.FORMAT_16_BITS:
  return false
 var pcm := recording.data
 if pcm.is_empty() or recording.get_length() > 8.5:
  return false
 var params := PackedStringArray([
  "-I", "-B", "-u", ProjectSettings.globalize_path(WORKER),
  OS.get_environment("FROG_SPEECH_MODEL"), str(recording.mix_rate),
  "2" if recording.stereo else "1", str(pcm.size())
 ])
 var process := OS.execute_with_pipe(OS.get_environment("FROG_SPEECH_PYTHON"), params, true)
 if process.is_empty():
  return false
 pid = process.pid
 # Keep the process pipes alive until the worker has read its reply.
 thread = Thread.new()
 if thread.start(_exchange.bind(process, pcm)) != OK:
  thread = null
  _terminate()
  return false
 expires = Time.get_ticks_msec() + TIMEOUT_MS
 set_process(true)
 return true

func _exchange(process: Dictionary, pcm: PackedByteArray) -> Dictionary:
 var pipe: FileAccess = process.stdio
 if pipe.store_buffer(pcm):
  var parsed := JSON.new()
  if parsed.parse(pipe.get_line()) == OK:
   var response: Variant = parsed.data
   if response is Dictionary and (response.get("heard") is String or response.get("error") is String):
    return response
 return {"error":"No reply from the local analyzer. Check the speech setup and try again."}

func _process(_delta: float) -> void:
 if not thread.is_alive():
  var result: Dictionary = thread.wait_to_finish()
  thread = null
  pid = -1
  set_process(false)
  completed.emit(result)
 elif Time.get_ticks_msec() >= expires:
  cancel()
  completed.emit({"error":"Analysis timed out. Try a shorter recording."})

func _terminate() -> void:
 if pid >= 0 and OS.is_process_running(pid):
  OS.kill(pid)
 pid = -1

func cancel() -> void:
 if thread == null:
  return
 _terminate()
 thread.wait_to_finish()
 thread = null
 set_process(false)

func _exit_tree() -> void:
 cancel()
