extends Node
## The muted input bus exists only while a level check or recording is running.

signal level_changed(db: float)
signal take_finished(accepted: bool)

const BUS := "EchoValleyMicrophone"
const DEFAULT_DEVICE := "Default"
const RECORD_SECONDS := 8.0
const MIN_RECORD_SECONDS := 0.2
const MIN_SIGNAL_SECONDS := 0.025
const SIGNAL_LEVEL := 0.008
const CLIP_LEVEL := 0.995
const CLIP_SECONDS := 0.003
const PCM_SCALE := 32768.0
const CHECK_SECONDS := 5.0
const METER_FLOOR_DB := -60.0
const QUIET_DB := -27.0

var report: Callable
var preferred_device := DEFAULT_DEVICE
var monitor: AudioEffectCapture
var recorder: AudioEffectRecord
var capture: AudioStreamPlayer
var playback: AudioStreamPlayer
var recording: AudioStreamWAV
var previous_recording: AudioStreamWAV
var deadline: Timer
var operation := ""
var previous_device := ""
var meter_peak := 0.0
var take_peak := 0.0
var signal_frames := 0
var clipped_frames := 0

func _ready() -> void:
 capture = AudioStreamPlayer.new()
 add_child(capture)
 playback = AudioStreamPlayer.new()
 add_child(playback)
 deadline = Timer.new()
 deadline.one_shot = true
 deadline.timeout.connect(_finish)
 add_child(deadline)
 set_process(false)

func devices() -> PackedStringArray:
 var result := PackedStringArray([DEFAULT_DEVICE])
 for device in AudioServer.get_input_device_list():
  if not device.is_empty() and device not in result:
   result.append(device)
 return result

func toggle(take_recording: bool) -> void:
 if not operation.is_empty():
  _finish()
  return
 if DisplayServer.get_name() == "headless" or OS.get_name() not in ["Windows", "Linux"]:
  _report("Microphone capture is unavailable in this session.")
  return
 if preferred_device not in devices():
  _report("That microphone is unavailable. Refresh the input list and choose a device.")
  return
 previous_device = AudioServer.input_device
 if previous_device != preferred_device:
  AudioServer.input_device = preferred_device
 _begin(AudioStreamMicrophone.new(), take_recording)

func _begin(source: AudioStream, take_recording: bool) -> void:
 # Effects see the input before the bus fader and mute are applied.
 AudioServer.add_bus()
 var bus := AudioServer.bus_count - 1
 AudioServer.set_bus_name(bus, BUS)
 AudioServer.set_bus_volume_db(bus, -80)
 AudioServer.set_bus_mute(bus, true)
 capture.bus = AudioServer.get_bus_name(bus)
 monitor = AudioEffectCapture.new()
 monitor.buffer_length = 0.6
 AudioServer.add_bus_effect(bus, monitor)
 stop_playback()
 if take_recording:
  recorder = AudioEffectRecord.new()
  recorder.format = AudioStreamWAV.FORMAT_16_BITS
  AudioServer.add_bus_effect(bus, recorder)
  recorder.set_recording_active(true)
 meter_peak = 0.0
 take_peak = 0.0
 signal_frames = 0
 clipped_frames = 0
 operation = "recording" if take_recording else "checking"
 capture.stream = source
 capture.play()
 deadline.start(RECORD_SECONDS if take_recording else CHECK_SECONDS)
 set_process(true)
 _report("Recording. Read the word aloud." if take_recording else "Speak normally to check the input level.")

func _process(delta: float) -> void:
 var peak := _read_level()
 meter_peak = maxf(peak, meter_peak * exp(-delta * 8.0))
 level_changed.emit(_db(meter_peak))

func _read_level() -> float:
 var peak := 0.0
 var count := monitor.get_frames_available()
 if count == 0:
  return peak
 for sample: Vector2 in monitor.get_buffer(count):
  var magnitude := maxf(absf(sample.x), absf(sample.y))
  peak = maxf(peak, magnitude)
  if magnitude > SIGNAL_LEVEL:
   signal_frames += 1
  if magnitude >= CLIP_LEVEL:
   clipped_frames += 1
 take_peak = maxf(take_peak, peak)
 return peak

func _db(peak: float) -> float:
 return maxf(METER_FLOOR_DB, linear_to_db(maxf(0.001, peak)))

func _finish() -> void:
 if operation.is_empty():
  return
 if recorder == null:
  _finish_input_check()
  return
 recorder.set_recording_active(false)
 var take := recorder.get_recording()
 _stop_capture()
 _finish_recording(take)

func _finish_input_check() -> void:
 _read_level()
 var rate := AudioServer.get_mix_rate()
 var meter_incomplete := monitor.get_discarded_frames() > 0
 _stop_capture()
 level_changed.emit(_db(take_peak))
 if clipped_frames >= ceili(rate * CLIP_SECONDS):
  _report("Input clipped. Move back from the microphone or lower its input gain.")
 elif meter_incomplete:
  _report("The input meter missed some sound. Try Check mic again.")
 elif signal_frames < ceili(rate * MIN_SIGNAL_SECONDS):
  _report("No clear input. Check the selected microphone, its mute switch, and system access.")
 elif _db(take_peak) < QUIET_DB:
  _report("Input is quiet. Try moving closer to the microphone.")
 else:
  _report("Input level looks good.")

func _finish_recording(take: AudioStreamWAV) -> void:
 if take == null or take.get_length() < MIN_RECORD_SECONDS:
  _reject_take("Recording was too short. Try reading the whole word in one take.")
  return
 # The level meter has its own buffer. Inspect the WAV the learner can play.
 var pcm := take.data
 var stereo := take.stereo
 var stride := 4 if stereo else 2
 if take.format != AudioStreamWAV.FORMAT_16_BITS or pcm.size() % stride != 0:
  _reject_take("Recording audio is incomplete. Try another take.")
  return
 var peak := 0.0
 var voiced_frames := 0
 var saturated_frames := 0
 for offset in range(0, pcm.size(), stride):
  var magnitude := absi(pcm.decode_s16(offset))
  if stereo:
   magnitude = maxi(magnitude, absi(pcm.decode_s16(offset + 2)))
  var level := magnitude / PCM_SCALE
  peak = maxf(peak, level)
  if level > SIGNAL_LEVEL:
   voiced_frames += 1
  if level >= CLIP_LEVEL:
   saturated_frames += 1
 var peak_db := _db(peak)
 level_changed.emit(peak_db)
 if saturated_frames >= ceili(take.mix_rate * CLIP_SECONDS):
  _reject_take("Recording clipped. Move back from the microphone or lower its input gain.")
  return
 if voiced_frames < ceili(take.mix_rate * MIN_SIGNAL_SECONDS):
  _reject_take("No clear input. Check the selected microphone, its mute switch, and system access.")
  return
 previous_recording = recording
 recording = take
 _report("Recording is quiet. Listen back or move closer and try again." if peak_db < QUIET_DB
  else "Recording ready. Listen back and compare with the example.")
 take_finished.emit(true)

func _reject_take(message: String) -> void:
 var retained := " Your last take is still available." if recording != null else ""
 _report(message + retained)
 take_finished.emit(false)

func stop_playback() -> void:
 playback.stop()
 playback.stream = null

func play_recording() -> void:
 if recording != null and operation.is_empty():
  playback.stream = recording
  playback.play()

func _stop_capture() -> void:
 set_process(false)
 deadline.stop()
 if recorder != null and recorder.is_recording_active():
  recorder.set_recording_active(false)
 capture.stop()
 if monitor != null:
  var bus := AudioServer.get_bus_index(capture.bus)
  capture.bus = &"Master"
  capture.stream = null
  if bus > 0:
   AudioServer.remove_bus(bus)
 monitor = null
 recorder = null
 operation = ""
 if not previous_device.is_empty():
  if AudioServer.input_device != previous_device:
   AudioServer.input_device = previous_device
  previous_device = ""

func clear_recording() -> void:
 _stop_capture()
 stop_playback()
 recording = null
 previous_recording = null
 level_changed.emit(METER_FLOOR_DB)
 _report("Ready. Check the microphone or record this word.")

func clear(keep_takes := false) -> void:
 report = Callable()
 if keep_takes:
  _stop_capture()
  stop_playback()
  level_changed.emit(METER_FLOOR_DB)
 else:
  clear_recording()

func _exit_tree() -> void:
 clear()

func _report(message: String) -> void:
 if report.is_valid():
  report.call(message, operation, recording != null)
