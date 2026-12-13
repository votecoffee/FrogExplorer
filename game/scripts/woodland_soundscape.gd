extends Node

const LOOP_SECONDS := 6.0
const SAMPLE_RATE := 12000
const FADE_TIME := 1.4

var current := &""
var beds: Dictionary[StringName,AudioStreamWAV] = {}
var fade: Tween
var voices: Array[AudioStreamPlayer] = []
var lead := 0

func _ready() -> void:
 for index in 2:
  var voice := AudioStreamPlayer.new()
  voice.bus = WoodlandWorld.POND_AMBIENCE_BUS
  voice.volume_db = -80.0
  add_child(voice)
  voices.append(voice)

func update_bed(profile: StringName) -> void:
 if current==profile:return
 current = profile
 if DisplayServer.get_name()=="headless":return
 if fade:fade.kill()
 var old := voices[lead]
 lead = 1-lead
 var voice := voices[lead]
 if not profile.is_empty():
  if not beds.has(profile):beds[profile] = make_bed(profile)
  voice.stream = beds[profile]
  voice.volume_db = -52.0
  voice.play()
 fade = create_tween().set_parallel(true)
 fade.tween_property(old,"volume_db",-55.0,FADE_TIME)
 if profile.is_empty():
  fade.tween_property(voice,"volume_db",-55.0,FADE_TIME)
  fade.chain().tween_callback(voice.stop)
 else:
  fade.tween_property(voice,"volume_db",-24.0,FADE_TIME)
 fade.chain().tween_callback(old.stop)

# Synthesized, mono loops. The filters, envelopes and oscillators all
# repeat at the wrap so the small clips don't click or use streaming I/O.
static func make_bed(profile: StringName) -> AudioStreamWAV:
 var count := int(LOOP_SECONDS*SAMPLE_RATE)
 var pcm := PackedByteArray()
 pcm.resize(count*2)
 var rng := RandomNumberGenerator.new()
 rng.seed = 301291
 var low := 0.0
 var mid := 0.0
 var slow := 0.0
 for frame in range(-600,count):
  var index := posmod(frame,count)
  if frame==0:rng.seed = 817206
  # Replay the final noise samples when priming the filters.
  if frame==count-600:rng.seed = 301291
  var raw := rng.randf_range(-1.0,1.0)
  low = lerpf(low,raw,.027)
  mid = lerpf(mid,raw,.18)
  slow = lerpf(slow,raw,.008)
  if frame<0:continue
  var cycle := float(index)/count*TAU
  var gust := .60+.20*sin(cycle)+.15*sin(cycle*3.0+.52)
  var lap := pow(.5+.5*cos(cycle*2.0+.72*sin(cycle)),2.6)
  var chirp := pow(.5+.5*sin(7.0*cycle+.42*sin(cycle*3.0)),12.0)
  var sample := 0.0
  match profile:
   &"creek":
    var burble := sin(cycle*1873.0+2.9*sin(cycle*19.0))*pow(.5+.5*cos(cycle*13.0),6.0)
    sample = mid*.37+(raw-mid)*.047+burble*.038+slow*.22
   &"shore":
    sample = (low*1.05+mid*.44+(raw-mid)*.13)*(.31+.80*lap)
   &"wetland":
    var drop := sin(cycle*730.0+2.0*sin(cycle*7.0))*pow(.5+.5*cos(cycle*4.0),14.0)
    sample = mid*.18+slow*.65+drop*.031
   &"meadow":
    var trills := sin(cycle*22740.0)*(.43+.27*sin(cycle*136.0))*chirp
    sample = (mid*.14+slow*.20)*gust+trills*.14
   &"ridge":
    sample = (low*.70+slow*1.52+mid*.22)*gust
   _:
    sample = (mid*.28+(raw-mid)*.045+slow*.38)*gust
  # Blend over a few milliseconds at the wrap for a smooth transition.
  var edge := smoothstep(0.0,110.0,minf(index,count-1-index))
  pcm.encode_s16(frame*2,roundi(clampf(sample*edge,-1.0,1.0)*32767.0))
 var wave := AudioStreamWAV.new()
 wave.format = AudioStreamWAV.FORMAT_16_BITS
 wave.mix_rate = SAMPLE_RATE
 wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
 wave.loop_end = count
 wave.data = pcm
 return wave
