extends Node
## Runs a short offline analysis through a private pipe. No recording file is created.

signal completed(result: Dictionary)
signal partial_result(result: Dictionary)

const WORKER := "res://scripts/activities/echo_valley_phonetic.py"
const TIMEOUT_MS := 120000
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

func setup_status() -> String:
 var python := OS.get_environment("FROG_SPEECH_PYTHON")
 if python.is_empty():
  return "Configure a local speech model to use Analyze. Recording and playback are available."
 if not FileAccess.file_exists(python):
  return "The configured speech Python was not found. Check the launcher’s speech settings."
 if not FileAccess.file_exists(ProjectSettings.globalize_path(WORKER)):
  return "The analyzer script was not found. Use the source or installed workspace launcher."
 return "No speech model weights were found at the configured locations."

static func practice_cue(expected: PackedStringArray, results: Array, focus := PackedInt32Array(), include_position := true) -> String:
 var reference := _plain_phones(expected)
 if reference.is_empty():
  return ""
 var heard := PackedStringArray()
 for item: Dictionary in results:
  if item.has("error"):
   continue
  var phones: Variant = item.get("phones", str(item.get("heard", "")).split(" ", false))
  if not (phones is Array or phones is PackedStringArray):
   continue
  var take := _plain_phones(PackedStringArray(phones))
  if take.is_empty():
   continue
  if not heard.is_empty() and "".join(heard) != "".join(take):
   return "The models heard different sounds. Compare the example with your take before trying again."
  heard = take
 if heard.is_empty():
  return ""
 if "".join(reference) == "".join(heard):
  return "The model heard the sounds in this example. Listen back or try the next word."
 if include_position and reference.size() == heard.size() and heard.size() > 1:
  var differences: Array[int] = []
  for index in reference.size():
   if reference[index] != heard[index]:
    differences.append(index)
  if differences.size() == 1 and "?" not in heard[differences[0]]:
   var index := differences[0]
   if not focus.is_empty() and index not in focus:
    return "Listen to the whole word, then practice the sound for this lesson."
   var position := "first" if index == 0 else ("last" if index == reference.size() - 1 else "middle")
   return "Listen for the %s sound /%s/ in the example, then say the whole word again." % [position, reference[index]]
 return "Listen to the whole word, then compare it with your take and try again."

static func _plain_phones(phones: PackedStringArray) -> PackedStringArray:
 var result := PackedStringArray()
 for phone in phones:
  var clean := phone.replace("ˈ", "").replace("ˌ", "").replace("ː", "").replace("͡", "").replace("͜", "")
  clean = clean.replace("ʧ", "tʃ").replace("ʤ", "dʒ").replace("g", "ɡ")
  if not clean.is_empty():
   result.append(clean)
 return result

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
    _publish_partial.call_deferred(run, response.partial)
   elif response.get("heard") is String or response.get("error") is String or response.get("results") is Array or response.get("takes") is Array:
    _publish_final.call_deferred(run, response)
    return
   else:
    break
 _publish_final.call_deferred(run, {"error":"No reply from the local analyzer. Check the speech setup and try again."})

func _publish_partial(run: int, result: Dictionary) -> void:
 if thread != null and run == run_number:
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
