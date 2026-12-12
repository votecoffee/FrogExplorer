extends Node
## Runs a short offline analysis through a private pipe. No recording file is created.

signal completed(result: Dictionary)
signal partial_result(result: Dictionary)

const WORKER := "res://scripts/activities/echo_valley_phonetic.py"
const TIMEOUT_MS := 60000
const MODELS := {
 "pasketti":{"env":"FROG_SPEECH_MODEL", "weights":"model.safetensors", "label":"Pasketti Phonetic"},
 "openpronounce":{"env":"FROG_SPEECH_OPENPRONOUNCE_MODEL", "weights":"onnx/model_int8.onnx", "label":"OpenPronounce"},
}

var thread: Thread
var pid := -1
var expires := 0
var run_number := 0

func _ready() -> void:
 set_process(false)

static func backend_label(backend: String) -> String:
 return "Compare both" if backend == "compare" else str(MODELS.get(backend, {}).get("label", "Recognizer"))

func engines() -> PackedStringArray:
 var options := PackedStringArray()
 var python := OS.get_environment("FROG_SPEECH_PYTHON")
 if not FileAccess.file_exists(python) or not FileAccess.file_exists(ProjectSettings.globalize_path(WORKER)):
  return options
 for backend: String in MODELS:
  var model := _model_path(backend)
  if not model.is_empty() and FileAccess.file_exists(model.path_join(MODELS[backend].weights)):
   options.append(backend)
 if options.size() > 1:
  options.append("compare")
 return options

func available() -> bool:
 return not engines().is_empty()

func _model_path(backend: String) -> String:
 return OS.get_environment(MODELS[backend].env)

func busy() -> bool:
 return thread != null

func start(recording: AudioStreamWAV, backend := "pasketti", latest: AudioStreamWAV = null) -> bool:
 if busy() or backend not in engines():
  return false
 var recording_args := _recording_args(recording)
 if recording_args.is_empty():
  return false
 var params := PackedStringArray(["-I", "-B", "-u", ProjectSettings.globalize_path(WORKER),
  _model_path("pasketti" if backend == "compare" else backend)])
 params.append_array(recording_args)
 params.append_array(PackedStringArray(["--backend", backend]))
 if backend == "compare":
  params.append_array(PackedStringArray(["--second-model", _model_path("openpronounce"), "--stream-partial"]))
 var latest_pcm := PackedByteArray()
 if latest != null:
  var latest_args := _recording_args(latest)
  if backend == "compare" or latest_args.is_empty():
   return false
  params.append("--latest")
  params.append_array(latest_args)
  latest_pcm = latest.data
 var process := OS.execute_with_pipe(OS.get_environment("FROG_SPEECH_PYTHON"), params, true)
 if process.is_empty():
  return false
 pid = process.pid
 # Keep the process pipes alive until the worker has read its reply.
 thread = Thread.new()
 run_number += 1
 if thread.start(_exchange.bind(process, recording.data, latest_pcm, run_number)) != OK:
  thread = null
  _terminate()
  return false
 expires = Time.get_ticks_msec() + TIMEOUT_MS
 set_process(true)
 return true

func _recording_args(recording: AudioStreamWAV) -> PackedStringArray:
 if recording == null or recording.format != AudioStreamWAV.FORMAT_16_BITS or recording.get_length() > 8.5:
  return PackedStringArray()
 var size := recording.data.size()
 if size == 0:
  return PackedStringArray()
 return PackedStringArray([str(recording.mix_rate), "2" if recording.stereo else "1", str(size)])

func _exchange(process: Dictionary, pcm: PackedByteArray, latest_pcm: PackedByteArray, run: int) -> void:
 var pipe: FileAccess = process.stdio
 var paired := not latest_pcm.is_empty()
 if pipe.store_buffer(pcm) and (not paired or pipe.store_buffer(latest_pcm)):
  var parsed := JSON.new()
  while parsed.parse(pipe.get_line()) == OK:
   var response: Variant = parsed.data
   if not response is Dictionary:
    break
   if response.get("partial") is Dictionary:
    _publish_partial.call_deferred(run, response.partial, paired)
   elif response.get("heard") is String or response.get("error") is String or response.get("results") is Array or response.get("takes") is Array:
    _publish_final.call_deferred(run, response)
    return
   else:
    break
 _publish_final.call_deferred(run, {"error":"No reply from the local analyzer. Check the speech setup and try again."})

func _publish_partial(run: int, result: Dictionary, paired: bool) -> void:
 if thread != null and run == run_number:
  if paired:
   expires = Time.get_ticks_msec() + TIMEOUT_MS
  partial_result.emit(result)

func _publish_final(run: int, result: Dictionary) -> void:
 if thread == null or run != run_number:
  return
 thread.wait_to_finish()
 thread = null
 pid = -1
 set_process(false)
 completed.emit(result)

func _process(_delta: float) -> void:
 if Time.get_ticks_msec() >= expires:
  cancel()
  completed.emit({"error":"Analysis timed out. You can try again with this take."})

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
