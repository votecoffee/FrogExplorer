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
 "common-kingfisher": {
  "syllables":[[0.,.049,1540,2370,2050],[.075,.055,1545,2470,1810],[.151,.053,1710,2630,1900],
   [.225,.052,1605,2400,1890],[.305,.066,1550,2370,1750],[.393,.075,1460,2250,1680]],
  "harmonics":Vector4(.265,.32,.18,.065),"roughness":.60,"bright_noise":true,"flutter":37.,
  "volume":-20.,"reach":18.,"ambient":false,"start_cooldown":0.,
 },
 "american-kestrel": {
  "syllables":[[0.0,.13,1750,2650,2180],[.20,.12,1840,2510,1990],[.385,.11,1700,2510,1890]],
  "harmonics":Vector4(.72,.19,.055,.015),"roughness":.19,"volume":-22.0,
  "reach":19.0,"interval":Vector2(18.0,47.0),"alarm":false,
  "neck":Vector3(.44,.68,.30),"muzzle":Vector2(.05,.32),"head_angle":.18,
 },
 "bald-eagle": {
  "syllables":[[0.0,.16,1530,2280,1730],[.25,.11,1590,2190,1570],[.40,.093,1460,2020,1460],
   [.53,.081,1330,1900,1370],[.65,.078,1310,1740,1200]],
  "harmonics":Vector4(.81,.12,.046,.012),"roughness":.086,"volume":-23.0,
  "reach":24.0,"interval":Vector2(22.0,53.0),"alarm":false,
  "neck":Vector3(.40,.63,.40),"muzzle":Vector2(.16,.39),"head_angle":.22,
 },
 "peregrine-falcon": {
  "syllables":[[0.0,.12,540,1480,810],[.18,.102,710,1580,770],[.348,.10,650,1490,704],[.51,.087,661,1390,620]],
  "harmonics":Vector4(.39,.29,.16,.08),"roughness":.49,"flutter":20.0,"volume":-20.0,
  "reach":23.0,"ambient":false,"start_cooldown":0.0,
  "neck":Vector3(.43,.65,.43),"muzzle":Vector2(.15,.40),"head_angle":.20,
 },
 "barn-swallow": {
  "syllables":[[0.0,.052,2490,3550,2460],[.102,.07,2350,3090,2650],[.225,.039,2230,3610,1870]],
  "harmonics":Vector4(.78,.135,.035,.01),"roughness":.21,"volume":-24.0,
  "reach":14.0,"interval":Vector2(7.0,19.0),"alarm":false,
  "neck":Vector3(.002,.14,.22),"muzzle":Vector2(.23,.40),"head_angle":.13,
 },
 "flying-red-tailed-hawk": {
  "syllables":[[0.0,2.18,2500,3110,1210]],
  "harmonics":Vector4(.55,.24,.12,.045),"roughness":.48,"flutter":49.0,"volume":-18.0,
  "reach":31.0,"interval":Vector2(22.0,56.0),"alarm":false,
  "neck":Vector3(.030,.130,.14),"muzzle":Vector2(.17,.31),"head_angle":.17,
 },
 "quail": {
  "syllables":[[0.0,.112,1580,1850,1650],[.164,.273,1680,2430,2060]],
  "harmonics":Vector4(.79,.14,.043,.016),"roughness":.052,"volume":-22.0,
  "reach":17.0,"interval":Vector2(14.0,32.0),"alarm":false,"hold":true,
  "neck":Vector3(.46,.68,.37),"muzzle":Vector2(.14,.51),"head_angle":.17,
 },
 "hovering-hummingbird": {"wing_hz":53.0,"volume":-28.0,"reach":4.5,"unit_size":.66},
}
const SAMPLE_RATE := 24000

static var streams: Dictionary[String,AudioStreamWAV] = {}

var next_call := 0.0
var cooldown := 2.0
var call_age := INF
var heard_disturbance := false
var profile: Dictionary
var head_angle := -.28
var flight_loop := false
var flight_gain := 0.0
var flight_volume := 0.0
var rng := RandomNumberGenerator.new()


func configure(source: String, seed_value: int) -> void:
 profile = CALLS[source]
 flight_loop = profile.has("wing_hz")
 if not streams.has(source):
  streams[source] = synthesize_hum(float(profile.wing_hz)) if flight_loop else synthesize(profile,hash(source))
 stream = streams[source]
 rng.seed = seed_value
 # Keep the original waterfowl timing when no species interval is supplied.
 var interval: Vector2 = profile.get("interval",Vector2(12.0,29.0))
 next_call = rng.randf_range(interval.x,interval.y)
 cooldown = float(profile.get("start_cooldown",2.0))
 flight_volume = float(profile.volume)
 volume_db = -73.0 if flight_loop else flight_volume
 head_angle = float(profile.get("head_angle",-.28))
 max_distance = float(profile.get("reach",20.0))
 unit_size = float(profile.get("unit_size",2.1))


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


func advance_hum(delta: float, flying: bool, effort: float) -> void:
 pitch_scale = move_toward(pitch_scale,1.0+.13*effort,delta*.6)
 if flying and not playing:
  play()
 flight_gain = move_toward(flight_gain,1.0 if flying else 0.0,delta*10.0)
 volume_db = maxf(-73.0,flight_volume+linear_to_db(maxf(.0005,flight_gain)))
 if not flying and flight_gain<=0.0:
  if playing:
   stop()
  pitch_scale = 1.0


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
 var undertone: Vector2 = profile.get("undertone",Vector2.ZERO)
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
   if undertone.y>0.0:
    var low_phase := TAU*(undertone.x*seconds+.09*sin(TAU*5.0*seconds))
    voice += undertone.y*(sin(low_phase)+.35*sin(2.0*low_phase))
   var tremor := .72+.28*cos(TAU*flutter*seconds) if flutter>0.0 else 1.0
   var sample := (voice+texture)*envelope*tremor*(.62 if syllable_index==0 else .53)
   pcm.encode_s16((start+index)*2,roundi(sample*32767.0))
 wave.data = pcm
 return wave


static func synthesize_hum(wing_hz: float) -> AudioStreamWAV:
 var wave := AudioStreamWAV.new()
 wave.format = AudioStreamWAV.FORMAT_16_BITS
 wave.mix_rate = SAMPLE_RATE
 wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
 wave.loop_end = SAMPLE_RATE
 var pcm := PackedByteArray()
 pcm.resize(SAMPLE_RATE*2)
 for index in SAMPLE_RATE:
  var t := float(index)/SAMPLE_RATE
  var phase := TAU*(wing_hz*t+.041*sin(TAU*4.0*t))
  var buzz := .14*sin(phase)+.29*sin(2.0*phase)+.13*sin(3.0*phase)+.067*sin(4.0*phase)+.055*sin(5.0*phase)
  var amplitude := .86+.14*cos(TAU*3.0*t)
  pcm.encode_s16(index*2,roundi(buzz*amplitude*32767.0))
 wave.data = pcm
 return wave
