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
}
const SAMPLE_RATE := 24000

static var streams: Dictionary[String,AudioStreamWAV] = {}

var next_call := 0.0
var cooldown := 2.0
var call_age := INF
var heard_disturbance := false
var rng := RandomNumberGenerator.new()


func configure(source: String, seed_value: int) -> void:
 if not streams.has(source):
  streams[source] = synthesize(CALLS[source],hash(source))
 stream = streams[source]
 rng.seed = seed_value
 next_call = rng.randf_range(12.0,29.0)
 volume_db = float(CALLS[source].volume)
 max_distance = 20.0
 unit_size = 2.1


# Return the raised head pose for the active syllable.
func advance(delta: float, disturbed: bool, audible: bool) -> float:
 var newly_disturbed := disturbed and not heard_disturbance
 heard_disturbance = disturbed
 call_age += delta
 next_call -= delta
 cooldown = maxf(0.0,cooldown-delta)
 if not audible:
  if playing:
   stop()
  call_age = INF
  return 0.0
 if cooldown<=0.0 and (newly_disturbed or (not disturbed and next_call<=0.0)):
  pitch_scale = rng.randf_range(.95,1.05)
  play()
  call_age = 0.0
  cooldown = 7.5
  next_call = rng.randf_range(15.0,31.0)
 var duration := stream.get_length()/pitch_scale
 if call_age>=duration+.19:
  return 0.0
 return smoothstep(-.025,.065,call_age)*(1.0-smoothstep(duration*.66,duration+.19,call_age))


static func synthesize(profile: Dictionary, seed_value: int) -> AudioStreamWAV:
 var wave := AudioStreamWAV.new()
 wave.format = AudioStreamWAV.FORMAT_16_BITS
 wave.mix_rate = SAMPLE_RATE
 var syllables: Array = profile.syllables
 var final_note: Array = syllables.back()
 var pcm := PackedByteArray()
 pcm.resize(roundi((float(final_note[0])+float(final_note[1])+.026)*SAMPLE_RATE)*2)
 var tone: Vector4 = profile.harmonics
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
   breath = lerpf(breath,noise.randf_range(-1.0,1.0),.32)
   var voice := tone.x*sin(phase)+tone.y*sin(phase*2.0)+tone.z*sin(phase*3.0)+tone.w*sin(phase*4.0)
   var envelope := smoothstep(0.0,.17,position)*(1.0-smoothstep(.67,1.0,position))
   var texture := float(profile.roughness)*(breath+.33*sin(TAU*57.0*seconds)*voice)
   var sample := (voice+texture)*envelope*(.62 if syllable_index==0 else .53)
   pcm.encode_s16((start+index)*2,roundi(sample*32767.0))
 wave.data = pcm
 return wave
