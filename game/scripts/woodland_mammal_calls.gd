extends AudioStreamPlayer3D

const Synthesis := preload("res://scripts/woodland_bird_calls.gd")
const ElkBugle := preload("res://scripts/woodland_elk_bugle.gd")

# Note start, duration, and opening, peak and closing pitch. Calls and
# movement sounds are original syntheses. Neck offsets fit each source mesh.
const PROFILES := {
 "groundhog": {
  "syllables":[[0.0,.18,1950,2810,2470],[.237,.115,2190,2640,1870]],
  "harmonics":Vector4(.85,.11,.024,.0),"roughness":.12,"volume":-23.0,"reach":15.0,
  "neck":Vector3(.24,.50,.43),"muzzle":Vector2(.2,.60),"pitch":.23,"pause":.23,
 },
 "raccoon": {
  "syllables":[[0.0,.29,178,252,146],[.322,.18,189,209,133]],
  "harmonics":Vector4(.28,.37,.23,.12),"roughness":.57,"volume":-23.5,"reach":11.0,
  "neck":Vector3(-.02,.13,.45),"muzzle":Vector2(.42,.69),"pitch":.14,"pause":0.0,
 },
 "red-fox": {
  "syllables":[[0.0,.155,397,713,299],[.234,.133,355,625,261]],
  "harmonics":Vector4(.39,.33,.21,.08),"roughness":.40,"volume":-20.0,"reach":20.0,
  "neck":Vector3(.19,.34,.51),"muzzle":Vector2(.31,.61),"pitch":.17,"pause":0.0,
 },
 "wolf": {
  "syllables":[[0.0,2.48,299,517,353]],
  "harmonics":Vector4(.70,.24,.083,.032),"roughness":.09,"volume":-19.0,"reach":29.0,
  "neck":Vector3(.20,.34,.53),"muzzle":Vector2(.34,.62),"pitch":.49,"pause":2.8,
  "ambient":true,"initial":Vector2(24.0,58.0),"interval":Vector2(38.0,77.0),"unit_size":2.25,
 },
 "wild-coyote": {
  "syllables":[[0.0,.10,381,712,309],[.158,.083,476,904,502],[.308,1.02,447,837,562]],
  "harmonics":Vector4(.57,.24,.089,.044),"roughness":.23,"flutter":10.3,"volume":-21.0,"reach":27.5,
  "ambient":true,"initial":Vector2(24.0,48.0),"interval":Vector2(34.0,67.0),"pause":1.40,"unit_size":1.9,
  "neck":Vector3(.23,.40,.53),"muzzle":Vector2(.42,.73),"pitch":.44,
 },
 "black-bear": {
  "syllables":[[0.0,.195,118,169,92],[.306,.164,126,153,84]],
  "harmonics":Vector4(.21,.19,.13,.08),"roughness":.68,"volume":-22.0,"reach":15.0,
  "neck":Vector3(.11,.30,.53),"muzzle":Vector2(.35,.60),"pitch":.16,
 },
 ElkBugle.SOURCE: {
  "syllables":ElkBugle.SYLLABLES,
  "volume":-17.0,"reach":34.0,"pause":ElkBugle.TIME*1.05,"ambient":true,"interval":Vector2(31.0,70.0),"unit_size":2.25,
  "neck":Vector3(.21,.39,.36),"muzzle":Vector2(.19,.36),"pitch":.24,
 },
 "cow-elk": {
  "syllables":[[0.0,.41,550,1240,687],[.54,.182,618,1090,550]],
  "harmonics":Vector4(.68,.21,.071,.026),"roughness":.13,"volume":-24.0,"reach":18.0,"pause":.8,
  "ambient":true,"interval":Vector2(19.0,45.0),
  "neck":Vector3(.45,.62,.37),"muzzle":Vector2(.27,.48),"pitch":.16,
 },
 "bull-moose": {
  "syllables":[[0.0,.23,115,254,111],[.34,.19,125,204,101],[.65,.16,117,191,92]],
  "harmonics":Vector4(.28,.40,.19,.11),"roughness":.5,"volume":-22.0,"reach":21.5,"pause":.9,
  "ambient":true,"interval":Vector2(27.0,60.0),"unit_size":2.25,
  "neck":Vector3(.23,.37,.40),"muzzle":Vector2(.16,.36),"pitch":.15,
 },
 "cow-moose": {
  "syllables":[[0.0,.92,223,388,234]],
  "harmonics":Vector4(.41,.37,.18,.063),"roughness":.25,"flutter":18.0,"volume":-21.0,
  "reach":22.0,"pause":1.0,"ambient":true,"interval":Vector2(25.0,58.0),"unit_size":2.25,
  "neck":Vector3(.42,.62,.40),"muzzle":Vector2(.21,.48),"pitch":.18,
 },
 "striped-skunk": {
  "syllables":[[.12,.082,110,158,55],[.328,.078,100,140,51]],
  "harmonics":Vector4(.24,.16,.064,.02),"roughness":.75,"bright_noise":true,"volume":-28.0,"reach":7.0,
  "pause":.43,"stamp":true,"unit_size":.85,
 },
 "river-otter": {
  "syllables":[[0.0,.096,1250,2270,1640],[.128,.132,1330,2380,1340]],
  "harmonics":Vector4(.79,.11,.054,.014),"roughness":.11,"volume":-24.0,"reach":10.0,
  "event":&"surface","interval":Vector2(1.8,2.8),"snout":Vector3(0,.36,.86),
  "neck":Vector3(.13,.31,.51),"muzzle":Vector2(.42,.66),"pitch":.15,
 },
 "north-american-beaver": {
  "syllables":[[0.0,.099,170,316,94],[.106,.046,135,202,84]],
  "harmonics":Vector4(.21,.14,.10,.03),"roughness":.73,"bright_noise":true,"volume":-33.0,"reach":4.4,
  "event":&"bite","interval":Vector2(.20,.28),"unit_size":.74,
 },
 "red-squirrel": {
  "syllables":[[.0,.090,2380,2950,2300],[.116,.081,2200,2600,2040],[.218,.074,1970,2270,1760],
   [.305,.068,1740,2050,1610],[.386,.064,1560,1910,1430],[.465,.059,1370,1690,1230],
   [.535,.057,1240,1480,1110],[.609,.061,1170,1320,950],[.695,.095,1070,1210,780]],
  "harmonics":Vector4(.51,.20,.105,.038),"roughness":.27,"flutter":34.0,
  "volume":-27.,"reach":8.5,"unit_size":.96,"interval":Vector2(5.5,8.5),
  "neck":Vector3(-.15,-.055,.51),"muzzle":Vector2(.20,.53),"pitch":.087,
 },
 "fox-squirrel": {
  "syllables":[[0.0,.046,465,730,199],[.060,.035,368,505,208]],
  "harmonics":Vector4(.35,.15,.082,.02),"roughness":.59,"bright_noise":true,"volume":-34.0,"reach":3.5,
  "event":&"bite","interval":Vector2(.18,.26),"unit_size":.62,
 },
 "american-mink": {
  "syllables":[[0.0,.09,2160,3810,1670],[.127,.074,1920,3190,1440]],
  "harmonics":Vector4(.58,.14,.052,.018),"roughness":.39,"bright_noise":true,
  "volume":-29.0,"reach":7.0,"unit_size":.74,"warning_range":.59,
  "neck":Vector3(.07,.20,.55),"muzzle":Vector2(.46,.74),"pitch":.13,
 },
 "bobcat": {
  "syllables":[[0.0,.384,95,167,72]],
  "harmonics":Vector4(.18,.12,.069,.045),"roughness":.86,"bright_noise":true,
  "volume":-25.0,"reach":9.8,"unit_size":1.10,"warning_range":.88,
  "neck":Vector3(.19,.36,.57),"muzzle":Vector2(.43,.74),"pitch":.17,
 },
 "canada-lynx": {
  "syllables":[[0.0,.46,91,146,75],[.51,.15,102,124,65]],
  "harmonics":Vector4(.32,.36,.24,.14),"roughness":.29,"flutter":26.0,
  "volume":-26.0,"reach":10.5,"unit_size":1.16,"warning_range":.96,
  "neck":Vector3(.18,.37,.59),"muzzle":Vector2(.48,.74),"pitch":.14,
 },
 "field-mouse": {
  "syllables":[[0.0,.033,4750,6690,3930],[.059,.037,4620,6220,4110],[.112,.026,3970,5340,3370]],
  "harmonics":Vector4(.68,0,0,0),"roughness":.32,"bright_noise":true,
  "volume":-36.0,"reach":2.2,"unit_size":.26,"warning_range":.19,
  "neck":Vector3(.02,.28,.48),"muzzle":Vector2(.53,.79),"pitch":.10,
 },
 "north-american-porcupine": {
  "syllables":[[.052,.038,1230,1650,296],[.122,.033,1280,1750,260],[.197,.038,1120,1450,280],
   [.276,.035,1195,1550,270],[.349,.033,1050,1400,240]],
  "harmonics":Vector4(.32,.12,.083,.027),"roughness":.44,"bright_noise":true,
  "volume":-31.0,"reach":5.8,"unit_size":.83,"warning_range":.78,"pause":.41,"jaw_lead":.052,
  "neck":Vector3(.018,.126,.61),"muzzle":Vector2(.63,.82),"pitch":-.25,
 },
 "pine-marten": {
  "syllables":[[0.0,.107,297,481,219],[.157,.066,362,468,201],[.256,.079,280,391,173]],
  "harmonics":Vector4(.40,.25,.13,.059),"roughness":.63,
  "volume":-30.0,"reach":7.5,"unit_size":.82,"warning_range":.67,
  "neck":Vector3(.11,.28,.55),"muzzle":Vector2(.48,.73),"pitch":.14,
 },
}

static var streams: Dictionary[String,AudioStreamWAV] = {}
var profile: Dictionary
var ambient := false
var event: StringName = &""
var warning_attempted := false
var next_call := 0.0
var call_age := INF
var duration := 0.0
var rng := RandomNumberGenerator.new()


func configure(source: String, seed_value: int) -> void:
 profile = PROFILES[source]
 stream = call_audio(source)
 ambient = profile.get("ambient",false)
 event = profile.get("event",&"")
 rng.seed = seed_value
 var initial: Vector2 = profile.get("initial",profile.get("interval",Vector2.ZERO))
 next_call = rng.randf_range(initial.x,initial.y) if ambient else 0.0
 max_distance = profile.reach
 volume_db = profile.volume
 unit_size = profile.get("unit_size",1.6)


static func call_audio(source: String) -> AudioStreamWAV:
 if not streams.has(source):
  streams[source] = ElkBugle.sound() if source==ElkBugle.SOURCE else Synthesis.synthesize(PROFILES[source],hash(source))
 return streams[source]


# Alarm calls are limited to one per encounter and have their own spacing.
# Ambient callers pause to vocalize. Feeding and surface cues are driven by the motion.
func advance(delta: float, disturbed: bool, resting: bool, audible: bool, close_enough := true) -> float:
 next_call -= delta
 call_age += delta
 if not audible or (disturbed and (ambient or event!=&"")):
  _silence()
  return 0.0
 # A wary animal can retreat quietly, then warn if the observer follows it.
 var fresh_warning := disturbed and close_enough and not warning_attempted
 warning_attempted = disturbed and (warning_attempted or close_enough)
 if event==&"" and next_call<=0.0 and (resting if ambient else fresh_warning):
  _call()
 if call_age>=duration:
  if not is_inf(call_age):
   _silence()
  return 0.0
 var elapsed := call_age*pitch_scale
 var jaw_lead := float(profile.get("jaw_lead",0.0))
 if jaw_lead>0.0:
  return contact_lift(profile.syllables,elapsed,jaw_lead)
 return note_lift(profile.syllables,elapsed)


static func note_lift(notes: Array, elapsed: float) -> float:
 for note: Array in notes:
  var phase := (elapsed-float(note[0]))/float(note[1])
  if phase>=0.0 and phase<1.0:
   return smoothstep(-.04,.15,phase)*(1.0-smoothstep(.72,1.0,phase))
 return 0.0


func pause_time_left() -> float:
 return maxf(0.0,minf(duration,float(profile.get("pause",0.0)))-call_age)


func play_event() -> void:
 if event!=&"" and next_call<=0.0:
  _call()


func stamp_lift() -> float:
 return contact_lift(profile.syllables,call_age*pitch_scale,.105) if playing else 0.0


static func contact_lift(notes: Array, elapsed: float, lead: float) -> float:
 for note: Array in notes:
  var anticipation := (elapsed-float(note[0])+lead)/lead
  if anticipation>=0.0 and anticipation<1.0:
   return sin(PI*anticipation)
 return 0.0


func _call() -> void:
 pitch_scale = rng.randf_range(.96,1.045)
 duration = stream.get_length()/pitch_scale
 call_age = 0.0
 var interval: Vector2 = profile.get("interval",Vector2(7.0,11.0))
 next_call = rng.randf_range(interval.x,interval.y)
 play()


func _silence() -> void:
 if playing:
  stop()
 call_age = INF
