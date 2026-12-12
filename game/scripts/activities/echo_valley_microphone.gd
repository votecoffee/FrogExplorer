extends Node
## Captures only while Record is active. Audio stays on a quiet, separate bus.

const BUS := "EchoValleyMicrophone"
const LIMIT := 8.0

var report: Callable
var recorder: AudioEffectRecord
var capture: AudioStreamPlayer
var playback: AudioStreamPlayer
var recording: AudioStreamWAV
var deadline: Timer

func _ready() -> void:
 capture = AudioStreamPlayer.new()
 add_child(capture)
 playback = AudioStreamPlayer.new()
 add_child(playback)
 deadline = Timer.new()
 deadline.one_shot = true
 deadline.timeout.connect(_finish)
 add_child(deadline)

func _start() -> void:
 if DisplayServer.get_name() == "headless" or not OS.get_name() in ["Windows", "Linux"]:
  _report("Microphone capture is unavailable in this session.")
  return
 if recorder == null:
  AudioServer.add_bus()
  var bus := AudioServer.bus_count - 1
  AudioServer.set_bus_name(bus, BUS)
  AudioServer.set_bus_volume_db(bus, -80)
  recorder = AudioEffectRecord.new()
  recorder.format = AudioStreamWAV.FORMAT_16_BITS
  AudioServer.add_bus_effect(bus, recorder)
  capture.bus = BUS
  capture.stream = AudioStreamMicrophone.new()
 playback.stop()
 recording = null
 recorder.set_recording_active(true)
 capture.play()
 deadline.start(LIMIT)
 _report("Recording. Read the word aloud and choose Stop.")

func toggle() -> void:
 if deadline.is_stopped():
  _start()
 else:
  _finish()

func _finish() -> void:
 deadline.stop()
 if recorder == null or not recorder.is_recording_active():
  return
 recorder.set_recording_active(false)
 capture.stop()
 recording = recorder.get_recording()
 if recording == null or recording.get_length() < 0.2 or not _audible(recording.data):
  recording = null
  _report("No recording. Check the selected microphone and try again.")
 else:
  _report("Recording ready. Play it back and compare with the example.")

func _audible(samples: PackedByteArray) -> bool:
 # 16-bit PCM. Peak sampling is sufficient to detect an empty input.
 for offset in range(0, samples.size() - 1, 16):
  if absi(samples.decode_s16(offset)) > 128:
   return true
 return false

func stop_playback() -> void:
 playback.stop()

func play_recording() -> void:
 if recording != null:
  playback.stream = recording
  playback.play()

func clear_recording() -> void:
 deadline.stop()
 if recorder != null:
  recorder.set_recording_active(false)
 capture.stop()
 playback.stop()
 playback.stream = null
 recording = null
 _report("Ready for another recording.")

func clear() -> void:
 report = Callable()
 clear_recording()
 if is_instance_valid(recorder):
  # Removing the old effect also releases its internal recording buffer.
  var bus := AudioServer.get_bus_index(BUS)
  if bus > 0:
   AudioServer.remove_bus(bus)
  capture.stream = null
  recorder = null

func _exit_tree() -> void:
 clear()

func _report(message: String) -> void:
 if report.is_valid():
  report.call(message, not deadline.is_stopped(), recording != null)
