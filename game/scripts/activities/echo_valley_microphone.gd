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
const SIGNAL_WINDOW_SECONDS := 0.01
const RMS_SIGNAL_FLOOR := 0.0025
const RELATIVE_SIGNAL_FLOOR := 0.055
const ACTIVE_WINDOWS_REQUIRED := 3
const SIGNAL_WINDOW_SPAN := 5
const MIN_BACKGROUND_WINDOWS := 75
const BACKGROUND_EDGE_WINDOWS := 10
const BACKGROUND_EDGE_RANK := 2
const BACKGROUND_MARGIN := 1.7
const CHECK_SECONDS := 5.0
const METER_FLOOR_DB := -60.0
const QUIET_DB := -27.0

enum TakeSignal { NONE, BRIEF, BACKGROUND, SUSTAINED }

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
 var levels := _measure_recording(pcm, stereo, take.mix_rate)
 var peak_db := _db(levels.peak)
 level_changed.emit(peak_db)
 if levels.clipped:
  _reject_take("Recording clipped. Move back from the microphone or lower its input gain.")
  return
 if levels.activity == TakeSignal.NONE:
  _reject_take("No clear input. Check the selected microphone, its mute switch, and system access.")
  return
 if levels.activity == TakeSignal.BRIEF:
  _reject_take("Only a brief sound was detected. Try recording the whole word.")
  return
 if levels.activity == TakeSignal.BACKGROUND:
  _reject_take("The word did not stand out from the background sound. Try a quieter spot or move closer to the microphone.")
  return
 previous_recording = recording
 recording = take
 _report("Recording is quiet. Listen back or move closer and try again." if peak_db < QUIET_DB
  else "Recording ready. Listen back and compare with the example.")
 take_finished.emit(true)

static func _measure_recording(pcm: PackedByteArray, stereo: bool, rate: int) -> Dictionary:
 var stride := 4 if stereo else 2
 var window_frames := maxi(1, roundi(rate * SIGNAL_WINDOW_SECONDS))
 var window_bytes := window_frames * stride
 var clip_sample := ceili(CLIP_LEVEL * PCM_SCALE)
 var peak := 0
 var saturated_frames := 0
 var left_energy := PackedFloat32Array()
 var right_energy := PackedFloat32Array()
 for start in range(0, pcm.size(), window_bytes):
  var end := mini(start + window_bytes, pcm.size())
  var left_sum := 0
  var left_squares := 0
  var right_sum := 0
  var right_squares := 0
  for offset in range(start, end, stride):
   var left := pcm.decode_s16(offset)
   var magnitude := absi(left)
   left_sum += left
   left_squares += left * left
   if stereo:
    var right := pcm.decode_s16(offset + 2)
    right_sum += right
    right_squares += right * right
    magnitude = maxi(magnitude, absi(right))
   peak = maxi(peak, magnitude)
   if magnitude >= clip_sample:
    saturated_frames += 1
  if end - start == window_bytes:
   left_energy.append(_window_rms(left_sum, left_squares, window_frames))
   if stereo:
    right_energy.append(_window_rms(right_sum, right_squares, window_frames))
 return {
  "peak": peak / PCM_SCALE,
  "clipped": saturated_frames >= ceili(rate * CLIP_SECONDS),
  "activity": maxi(_window_signal(left_energy), _window_signal(right_energy)),
 }

static func _window_rms(sum: int, squares: int, frames: int) -> float:
 # A constant input offset should register as silence.
 var mean := float(sum) / frames
 return sqrt(maxf(0.0, float(squares) / frames - mean * mean)) / PCM_SCALE

static func _window_signal(energy: PackedFloat32Array) -> TakeSignal:
 if energy.is_empty():
  return TakeSignal.NONE
 var ranked := energy.duplicate()
 ranked.sort()
 if ranked[-1] < RMS_SIGNAL_FLOOR:
  return TakeSignal.NONE
 # Match the recognizer's per-channel speech gate.
 var reference := ranked[ranked.size() - mini(3, ranked.size())]
 var signal_floor := maxf(RMS_SIGNAL_FLOOR, reference * RELATIVE_SIGNAL_FLOOR)
 var background_floor := 0.0
 if energy.size() >= MIN_BACKGROUND_WINDOWS:
  var start := energy.slice(0, BACKGROUND_EDGE_WINDOWS)
  var end := energy.slice(-BACKGROUND_EDGE_WINDOWS)
  start.sort()
  end.sort()
  background_floor = minf(start[BACKGROUND_EDGE_RANK], end[BACKGROUND_EDGE_RANK]) * BACKGROUND_MARGIN
 var floor := maxf(signal_floor, background_floor)
 var active := 0
 for index in energy.size():
  if energy[index] >= floor:
   active += 1
  if index >= SIGNAL_WINDOW_SPAN and energy[index - SIGNAL_WINDOW_SPAN] >= floor:
   active -= 1
  if active >= ACTIVE_WINDOWS_REQUIRED:
   return TakeSignal.SUSTAINED
 return TakeSignal.BACKGROUND if background_floor > signal_floor else TakeSignal.BRIEF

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
