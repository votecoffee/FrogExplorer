extends AudioStreamPlayer
## Speaks model text through the system voice and owns its playback lifetime.

signal reference_ended(success: bool)

const Curriculum = preload("res://scripts/activities/echo_valley_lessons.gd")
const STANDARD_RATE := 0.88
const SLOW_RATE := 0.68

var slower := false

static var _owner: WeakRef
static var _next_utterance := 0
var _utterance := 0
var _fallback_word := ""
var _fallback_playing := false

func _ready() -> void:
 finished.connect(_finish_fallback)
 set_process(false)

func speak(text: String, fallback_word: String, exact_pronunciation := false) -> bool:
 stop_reference()
 stream = null
 if exact_pronunciation or text.is_empty() or not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
  return _play_fallback(fallback_word)
 var voice := _english_voice()
 if voice.is_empty():
  return _play_fallback(fallback_word)
 if AudioServer.is_bus_mute(0):
  return false
 var previous: Variant = _owner.get_ref() if _owner != null else null
 if previous != null:
  previous.stop_reference()
 _owner = weakref(self)
 _next_utterance += 1
 _utterance = _next_utterance
 _fallback_word = fallback_word
 DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED, _finish_speech)
 DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_CANCELED, _recover_speech)
 set_process(true)
 var volume := clampi(roundi(100.0 * db_to_linear(volume_db + AudioServer.get_bus_volume_db(0))), 0, 100)
 var rate := SLOW_RATE if slower else STANDARD_RATE
 DisplayServer.tts_speak(text, voice, volume, 1.0, rate, _utterance, true)
 return true

func _english_voice() -> String:
 for voice: Dictionary in DisplayServer.tts_get_voices():
  var language: String = voice.language.to_lower().replace("-", "_")
  if language == "en_us":
   return voice.id
 var voices := DisplayServer.tts_get_voices_for_language("en")
 return "" if voices.is_empty() else voices[0]

func stop_reference() -> void:
 _fallback_playing = false
 stop()
 if _utterance != 0:
  _release_speech()
  DisplayServer.tts_stop()

func _play_fallback(word: String) -> bool:
 var path := Curriculum.audio_path(word)
 if word.begins_with("voice_baseline_sentences/"):
  path = Curriculum.AUDIO_DIR.path_join(word + ".tres")
 if word.is_empty() or not ResourceLoader.exists(path, "AudioStream"):
  return false
 stream = load(path) as AudioStream
 if stream == null:
  return false
 _fallback_playing = true
 play()
 return true

func _finish_fallback() -> void:
 if _fallback_playing:
  _fallback_playing = false
  reference_ended.emit(not AudioServer.is_bus_mute(0))

func _finish_speech(id: int) -> void:
 if id == _utterance and id != 0:
  _release_speech()
  reference_ended.emit(true)
  finished.emit()

func _recover_speech(id: int) -> void:
 if id == _utterance and id != 0:
  var word := _fallback_word
  _release_speech()
  if not _play_fallback(word):
   reference_ended.emit(false)
   finished.emit()

func _release_speech() -> void:
 _utterance = 0
 _fallback_word = ""
 _owner = null
 set_process(false)
 DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED, Callable())
 DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_CANCELED, Callable())

func _process(_delta: float) -> void:
 if AudioServer.is_bus_mute(0):
  stop_reference()
  reference_ended.emit(false)
  finished.emit()

func _exit_tree() -> void:
 stop_reference()
