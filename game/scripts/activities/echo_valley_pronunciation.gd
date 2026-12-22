extends Node
## Runs a short offline analysis through a private pipe. No recording file is created.

signal completed(result: Dictionary)
signal partial_result(result: Dictionary)
signal progress_changed(phase: String, backend: String)

const WORKER := "res://scripts/activities/echo_valley_phonetic.py"
const TIMEOUT_MS := 120000
const MODEL_LOAD_TIMEOUT_MS := 180000
const IDLE_TIMEOUT_MS := 60000
const CONSONANT_PHONES := [
 "p", "b", "t", "d", "k", "ɡ", "f", "v", "θ", "ð", "s", "z", "ʃ", "ʒ", "h",
 "tʃ", "dʒ", "m", "n", "ŋ", "l", "ɹ", "r", "w", "j",
]
const MODELS := {
 "pasketti":{"env":"FROG_SPEECH_MODEL", "weights":"model.safetensors", "label":"Pasketti Phonetic"},
 "openpronounce":{"env":"FROG_SPEECH_OPENPRONOUNCE_MODEL", "weights":"onnx/model_int8.onnx", "label":"OpenPronounce"},
}

enum TakeComparison { UNAVAILABLE, BOTH_EXAMPLE, EARLIER_EXAMPLE, LATEST_EXAMPLE, SAME_SOUNDS, DIFFERENT_SOUNDS }

var thread: Thread
var worker: Dictionary = {}
var worker_args := PackedStringArray()
var worker_python := ""
var expires := 0
var current_phase := ""
var current_backend := ""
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
  var take := _heard_phones(item)
  if take.is_empty():
   continue
  if not heard.is_empty() and "".join(heard) != "".join(take):
   return "The models heard different sounds. Compare the example with your take before trying again."
  heard = take
 if heard.is_empty():
  return ""
 if "".join(reference) == "".join(heard):
  return "The model heard the sounds in this example. Listen back or try the next word."
 if include_position:
  var index := _single_difference(reference, heard)
  if index >= 0 and "?" not in heard[index]:
   if not focus.is_empty() and index not in focus:
    return "Listen to the whole word, then practice the sound for this lesson."
   var position := "first" if index == 0 else ("last" if index == reference.size() - 1 else "middle")
   return "Listen for the %s sound /%s/ in the example, then say the whole word again." % [position, reference[index]]
 return "Listen to the whole word, then compare it with your take and try again."

static func compare_takes(expected: PackedStringArray, earlier: Dictionary, latest: Dictionary) -> TakeComparison:
 var reference := "".join(_plain_phones(expected))
 var first := "".join(_heard_phones(earlier))
 var second := "".join(_heard_phones(latest))
 if reference.is_empty() or first.is_empty() or second.is_empty() or "?" in first or "?" in second:
  return TakeComparison.UNAVAILABLE
 if second == reference:
  return TakeComparison.BOTH_EXAMPLE if first == reference else TakeComparison.LATEST_EXAMPLE
 if first == reference:
  return TakeComparison.EARLIER_EXAMPLE
 return TakeComparison.SAME_SOUNDS if first == second else TakeComparison.DIFFERENT_SOUNDS

static func syllable_to_review(syllables: Array, results: Array) -> int:
 var heard := PackedStringArray()
 for item: Dictionary in results:
  var take := _heard_phones(item)
  # A local cue needs usable phones with the same boundaries in every result.
  if take.is_empty() or "?" in "".join(take) or (not heard.is_empty() and heard != take):
   return -1
  heard = take
 var reference := PackedStringArray()
 var part_ends := PackedInt32Array()
 for syllable: Dictionary in syllables:
  reference.append_array(_plain_phones(PackedStringArray(syllable.phones)))
  part_ends.append(reference.size())
 if "".join(reference) == "".join(heard):
  return -1
 if absi(reference.size() - heard.size()) == 1:
  return _syllable_for_consonant_gap(reference, heard, part_ends)
 var difference := _single_difference(reference, heard)
 if difference < 0:
  return -1
 # Weak-vowel alternatives can reflect ordinary pronunciation variation.
 var weak_vowels := ["ə", "ɪ", "ɨ", "ʊ", "ɚ"]
 if reference[difference] in weak_vowels and heard[difference] in weak_vowels:
  return -1
 return _syllable_at(difference, part_ends)

static func _syllable_for_consonant_gap(reference: PackedStringArray, heard: PackedStringArray, part_ends: PackedInt32Array) -> int:
 var added := heard.size() > reference.size()
 var longer := heard if added else reference
 var shorter := reference if added else heard
 # The matching prefix and suffix bound every possible position of the extra token.
 var last_possible := 0
 while last_possible < shorter.size() and shorter[last_possible] == longer[last_possible]:
  last_possible += 1
 var first_possible := shorter.size()
 while first_possible > 0 and shorter[first_possible - 1] == longer[first_possible]:
  first_possible -= 1
 # Audio near a word edge may have been clipped. Leave uncertain vowels alone.
 if first_possible > last_possible or first_possible == 0 or last_possible == longer.size() - 1:
  return -1
 if longer[first_possible] not in CONSONANT_PHONES:
  return -1
 # Insertions need both neighbours in the same part. Repeated phones must
 # place every valid gap in the same part to earn any specific suggestion.
 var first_neighbour := first_possible - 1 if added else first_possible
 var part := _syllable_at(first_neighbour, part_ends)
 return part if part == _syllable_at(last_possible, part_ends) else -1

static func _syllable_at(phone_index: int, part_ends: PackedInt32Array) -> int:
 for part in part_ends.size():
  if phone_index < part_ends[part]:
   return part
 return -1

static func _single_difference(reference: PackedStringArray, heard: PackedStringArray) -> int:
 if reference.size() != heard.size() or heard.size() < 2:
  return -1
 var difference := -1
 for index in reference.size():
  if reference[index] == heard[index]:
   continue
  if difference >= 0:
   return -1
  difference = index
 return difference

static func can_check_estimate(expected: PackedStringArray, item: Dictionary) -> bool:
 var heard := "".join(_heard_phones(item))
 if heard.is_empty():
  return false
 var reference := "".join(_plain_phones(expected))
 return "?" in heard or (not reference.is_empty() and heard != reference)

static func has_usable_result(item: Dictionary) -> bool:
 var phones := _heard_phones(item)
 return not phones.is_empty() and "?" not in "".join(phones)

static func _heard_phones(item: Dictionary) -> PackedStringArray:
 if item.has("error"):
  return PackedStringArray()
 var phones: Variant = item.get("phones", str(item.get("heard", "")).split(" ", false))
 if phones is Array or phones is PackedStringArray:
  return _plain_phones(PackedStringArray(phones))
 return PackedStringArray()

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

func start(recording: AudioStreamWAV, backend := "pasketti", latest: AudioStreamWAV = null, voice_profile := "") -> bool:
 var available_engines := engines()
 if busy() or backend not in available_engines:
  return false
 var format := _recording_format(recording)
 if format.is_empty():
  return false
 var request := {"backend": backend, "recording": format}
 var latest_pcm := PackedByteArray()
 if latest != null:
  var latest_format := _recording_format(latest)
  if backend == "compare" or latest_format.is_empty():
   return false
  request.latest = latest_format
  latest_pcm = latest.data
 # The worker loads each recognizer only when a request first uses it.
 var session_backend := "compare" if "compare" in available_engines else backend
 var params := PackedStringArray(["-I", "-B", "-u", ProjectSettings.globalize_path(WORKER),
  _model_path("pasketti" if session_backend == "compare" else session_backend),
  "--session", "--backend", session_backend, "--stream-progress"])
 if session_backend == "compare":
  params.append_array(PackedStringArray(["--second-model", _model_path("openpronounce"), "--stream-partial"]))
 if not voice_profile.is_empty() and "openpronounce" in available_engines:
  params.append_array(PackedStringArray(["--voice-profile", voice_profile]))
 if not _ensure_worker(params):
  return false
 var header := (JSON.stringify(request) + "\n").to_utf8_buffer()
 thread = Thread.new()
 run_number += 1
 if thread.start(_exchange.bind(worker, header, recording.data, latest_pcm, run_number)) != OK:
  thread = null
  _terminate()
  set_process(false)
  return false
 current_phase = ""
 current_backend = ""
 expires = Time.get_ticks_msec() + TIMEOUT_MS
 set_process(true)
 return true

func _ensure_worker(params: PackedStringArray) -> bool:
 var python := OS.get_environment("FROG_SPEECH_PYTHON")
 if not worker.is_empty() and worker_python == python and worker_args == params and OS.is_process_running(worker.pid):
  return true
 _terminate()
 set_process(false)
 worker = OS.execute_with_pipe(python, params, true)
 if worker.is_empty():
  return false
 worker_python = python
 worker_args = params
 return true

func _recording_format(recording: AudioStreamWAV) -> Array[int]:
 if recording == null or recording.format != AudioStreamWAV.FORMAT_16_BITS or recording.get_length() > 8.5:
  return []
 var size := recording.data.size()
 var channels := 2 if recording.stereo else 1
 if size == 0 or size % (channels * 2) or recording.mix_rate < 8000 or recording.mix_rate > 192000:
  return []
 return [recording.mix_rate, channels, size]

func _exchange(process: Dictionary, header: PackedByteArray, pcm: PackedByteArray, latest_pcm: PackedByteArray, run: int) -> void:
 var pipe: FileAccess = process.stdio
 var paired := not latest_pcm.is_empty()
 if pipe.store_buffer(header) and pipe.store_buffer(pcm) and (not paired or pipe.store_buffer(latest_pcm)):
  var parsed := JSON.new()
  while parsed.parse(pipe.get_line()) == OK:
   var response: Variant = parsed.data
   if not response is Dictionary:
    break
   if response.get("progress") is Dictionary:
    _publish_progress.call_deferred(run, response.progress)
   elif response.get("partial") is Dictionary:
    _publish_partial.call_deferred(run, response.partial)
   elif response.get("heard") is String or response.get("error") is String or response.get("results") is Array or response.get("takes") is Array:
    _publish_final.call_deferred(run, response, not response.get("restart", false))
    return
   else:
    break
 _publish_final.call_deferred(run, {"error":"No reply from the local analyzer. Check the speech setup and try again."}, false)

func _publish_progress(run: int, progress: Dictionary) -> void:
 if thread == null or run != run_number:
  return
 var phase := str(progress.get("phase", ""))
 var backend := str(progress.get("backend", ""))
 if phase not in ["preparing", "loading", "decoding"] or backend not in MODELS:
  return
 if phase == current_phase and backend == current_backend:
  return
 current_phase = phase
 current_backend = backend
 var budget := MODEL_LOAD_TIMEOUT_MS if phase == "loading" else TIMEOUT_MS
 expires = Time.get_ticks_msec() + budget
 progress_changed.emit(phase, backend)

func _publish_partial(run: int, result: Dictionary) -> void:
 if thread != null and run == run_number:
  current_phase = ""
  expires = Time.get_ticks_msec() + TIMEOUT_MS
  partial_result.emit(result)

func _publish_final(run: int, result: Dictionary, reusable: bool) -> void:
 if thread == null or run != run_number:
  return
 thread.wait_to_finish()
 thread = null
 if reusable:
  expires = Time.get_ticks_msec() + IDLE_TIMEOUT_MS
 else:
  cancel()
 completed.emit(result)

func _process(_delta: float) -> void:
 if Time.get_ticks_msec() < expires:
  return
 var result: Dictionary = {}
 if busy():
  result = {"error":_timeout_status(), "backend":current_backend,
   "model_error":current_phase in ["loading", "decoding"]}
 cancel()
 if not result.is_empty():
  completed.emit(result)

func _timeout_status() -> String:
 match current_phase:
  "preparing":
   return "Preparing the recording timed out. You can try again with this take."
  "loading":
   return "Loading %s timed out. You can try again with this take." % backend_label(current_backend)
  "decoding":
   return "Analysis with %s timed out. You can try again with this take." % backend_label(current_backend)
  _:
   return "The local analyzer stopped responding. You can try again with this take."

func _terminate() -> void:
 var pid := int(worker.get("pid", -1))
 if pid >= 0 and OS.is_process_running(pid):
  OS.kill(pid)
 worker = {}
 worker_args = PackedStringArray()
 worker_python = ""

func cancel(keep_idle := false) -> void:
 if thread == null and keep_idle:
  return
 _terminate()
 if thread != null:
  thread.wait_to_finish()
  thread = null
 set_process(false)

func _exit_tree() -> void:
 cancel()
