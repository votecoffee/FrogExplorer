extends AudioStreamPlayer3D

# start, duration, opening pitch, peak pitch and closing pitch for each syllable.
const CALLS := {
 "mallard-duck": {
  "syllables":[[0.00,.145,332.0,379.0,286.0],[.232,.102,316.0,350.0,269.0]],
  "harmonics":Vector4(.34,.37,.15,.07),"roughness":.34,"volume":-22.0,
 },
 "canada-goose": {
  "syllables":[[0.00,.183,289.0,321.0,218.0],[.240,.202,340.0,474.0,354.0]],
  "harmonics":Vector4(.40,.34,.18,.08),"roughness":.13,"volume":-17.0,
 },
 "wood-duck": {
  "syllables":[[0.00,.275,1060.0,2130.0,1460.0]],
  "harmonics":Vector4(.77,.12,.04,.02),"roughness":.08,"volume":-23.0,
 },
 "barn-owl": {
  "syllables":[[0.0,.91,830.0,1320.0,540.0]],
  "harmonics":Vector4(.24,.255,.10,.066),"roughness":.53,"flutter":21.0,"volume":-22.0,
  "reach":22.0,"interval":Vector2(32.0,73.0),"alarm":false,
  "neck":Vector3(.34,.56,.24),"head_angle":.16,
 },
 "eastern-screech-owl": {
  "syllables":[[0.0,.76,1130.0,1570.0,740.0],[.92,.265,990.0,1240.0,670.0]],
  "harmonics":Vector4(.78,.14,.043,.012),"roughness":.066,"flutter":12.5,"volume":-23.0,
  "reach":19.0,"interval":Vector2(27.0,61.0),"alarm":false,
  "neck":Vector3(.31,.55,.23),"head_angle":.15,
 },
 "sandhill-crane": {
  "syllables":[[0.0,.36,450.0,668.0,377.0],[.46,.31,421.0,615.0,355.0],[.88,.267,430.0,592.0,332.0]],
  "harmonics":Vector4(.33,.41,.19,.11),"roughness":.28,"flutter":29.0,"volume":-17.0,
  "reach":31.0,"interval":Vector2(19.0,44.0),"alarm":false,"hold":true,"head_angle":-.34,
 },
 "white-swan": {
  "syllables":[[0.0,.55,0,0,0]],
  "harmonics":Vector4.ZERO,"roughness":.87,"bright_noise":true,"volume":-24.0,
  "reach":7.5,"ambient":false,"head_angle":.23,"start_cooldown":0.0,
 },
}
const SAMPLE_RATE := 24000

static var streams: Dictionary[String,AudioStreamWAV] = {}

var next_call := 0.0
var cooldown := 2.0
var call_age := INF
var heard_disturbance := false
var profile: Dictionary
var head_angle := -.28
var rng := RandomNumberGenerator.new()


func configure(source: String, seed_value: int) -> void:
 profile = CALLS[source]
 if not streams.has(source):
  streams[source] = synthesize(profile,hash(source))
 stream = streams[source]
 rng.seed = seed_value
 # Keep the original waterfowl timing when no species interval is supplied.
 var interval: Vector2 = profile.get("interval",Vector2(12.0,29.0))
 next_call = rng.randf_range(interval.x,interval.y)
 cooldown = float(profile.get("start_cooldown",2.0))
 volume_db = float(profile.volume)
 head_angle = float(profile.get("head_angle",-.28))
 max_distance = float(profile.get("reach",20.0))
 unit_size = 2.1


# Return the head accent for the current note. Ambient-only calls stop when
# a bird is disturbed. A warning call is limited to a fresh approach.
func advance(delta: float, disturbed: bool, audible: bool, resting := true) -> float:
 var newly_disturbed := disturbed and not heard_disturbance
 heard_disturbance = disturbed
 call_age += delta
 next_call -= delta
 cooldown = maxf(0.0,cooldown-delta)
 var allows_alarm: bool = profile.get("alarm",true)
 if not audible or (disturbed and not allows_alarm):
  if playing:
   stop()
  call_age = INF
  return 0.0
 var ambient_due: bool = profile.get("ambient",true) and not disturbed and next_call<=0.0
 if cooldown<=0.0 and (newly_disturbed or (ambient_due and (resting or not profile.get("hold",false)))):
  pitch_scale = rng.randf_range(.95,1.05)
  play()
  call_age = 0.0
  cooldown = 7.5
  var interval: Vector2 = profile.get("interval",Vector2(15.0,31.0))
  next_call = rng.randf_range(interval.x,interval.y)
 if profile.has("head_angle"):
  var elapsed := call_age*pitch_scale
  for note: Array in profile.syllables:
   var phase := (elapsed-float(note[0]))/float(note[1])
   if phase>=0.0 and phase<1.0:
    return smoothstep(-.035,.17,phase)*(1.0-smoothstep(.70,1.0,phase))
  return 0.0
 var duration := stream.get_length()/pitch_scale
 if call_age>=duration+.19:
  return 0.0
 return smoothstep(-.025,.065,call_age)*(1.0-smoothstep(duration*.66,duration+.19,call_age))


func rest_time_left() -> float:
 return maxf(0.0,stream.get_length()/pitch_scale-call_age) if profile.get("hold",false) else 0.0


static func synthesize(profile: Dictionary, seed_value: int) -> AudioStreamWAV:
 var wave := AudioStreamWAV.new()
 wave.format = AudioStreamWAV.FORMAT_16_BITS
 wave.mix_rate = SAMPLE_RATE
 var syllables: Array = profile.syllables
 var final_note: Array = syllables.back()
 var pcm := PackedByteArray()
 pcm.resize(roundi((float(final_note[0])+float(final_note[1])+.026)*SAMPLE_RATE)*2)
 var tone: Vector4 = profile.harmonics
 var flutter: float = profile.get("flutter",0.0)
 var bright_noise: bool = profile.get("bright_noise",false)
 var roughness := float(profile.roughness)
 var noise := RandomNumberGenerator.new()
 noise.seed = seed_value
 for syllable_index in syllables.size():
  var note: Array = syllables[syllable_index]
  var start := roundi(float(note[0])*SAMPLE_RATE)
  var count := roundi(float(note[1])*SAMPLE_RATE)
  var phase := 0.0
  var breath := 0.0
  for index in count:
   var position := float(index)/count
   var seconds := float(index)/SAMPLE_RATE
   var contour := lerpf(float(note[2]),float(note[3]),smoothstep(0.0,.63,position))
   contour = lerpf(contour,float(note[4]),smoothstep(.66,1.0,position))
   phase += TAU*(contour+sin(seconds*TAU*49.0)*contour*.009)/SAMPLE_RATE
   var grain := noise.randf_range(-1.0,1.0)
   breath = lerpf(breath,grain,.32)
   var voice := tone.x*sin(phase)+tone.y*sin(phase*2.0)+tone.z*sin(phase*3.0)+tone.w*sin(phase*4.0)
   var envelope := smoothstep(0.0,.17,position)*(1.0-smoothstep(.67,1.0,position))
   var noise_band := grain-breath if bright_noise else breath
   var texture := roughness*(noise_band+.33*sin(TAU*57.0*seconds)*voice)
   var tremor := .72+.28*cos(TAU*flutter*seconds) if flutter>0.0 else 1.0
   var sample := (voice+texture)*envelope*tremor*(.62 if syllable_index==0 else .53)
   pcm.encode_s16((start+index)*2,roundi(sample*32767.0))
 wave.data = pcm
 return wave
