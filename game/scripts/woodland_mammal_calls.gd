extends AudioStreamPlayer3D

const Synthesis := preload("res://scripts/woodland_waterfowl_calls.gd")

# Note start, duration, and opening, peak and closing pitch. The four calls
# are original syntheses. The offsets fit the neck and muzzle of each mesh.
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
 },
}

static var streams: Dictionary[String,AudioStreamWAV] = {}
var profile: Dictionary
var howl := false
var was_alert := false
var next_call := 0.0
var call_age := INF
var duration := 0.0
var rng := RandomNumberGenerator.new()


func configure(source: String, seed_value: int) -> void:
 profile = PROFILES[source]
 if not streams.has(source):
  streams[source] = Synthesis.synthesize(profile,hash(source))
 stream = streams[source]
 howl = source=="wolf"
 rng.seed = seed_value
 next_call = rng.randf_range(24.0,58.0) if howl else 0.0
 max_distance = profile.reach
 volume_db = profile.volume
 unit_size = 2.25 if howl else 1.6


# Alarm calls are limited to one per encounter and have their own spacing.
# The wolf howls only when resting, and breaks off when it notices a threat.
func advance(delta: float, disturbed: bool, resting: bool, audible: bool) -> float:
 next_call -= delta
 call_age += delta
 if not audible:
  _silence()
  return 0.0
 var fresh_alert := disturbed and not was_alert
 was_alert = disturbed
 if howl and disturbed:
  _silence()
  return 0.0
 if next_call<=0.0 and (resting if howl else fresh_alert):
  _call()
 if call_age>=duration:
  if not is_inf(call_age):
   _silence()
  return 0.0
 var elapsed := call_age*pitch_scale
 for note: Array in profile.syllables:
  var phase := (elapsed-float(note[0]))/float(note[1])
  if phase>=0.0 and phase<1.0:
   return smoothstep(-.04,.15,phase)*(1.0-smoothstep(.72,1.0,phase))
 return 0.0


func pause_time_left() -> float:
 return maxf(0.0,minf(duration,float(profile.pause))-call_age)


func _call() -> void:
 pitch_scale = rng.randf_range(.96,1.045)
 duration = stream.get_length()/pitch_scale
 call_age = 0.0
 next_call = rng.randf_range(38.0,77.0) if howl else rng.randf_range(7.0,11.0)
 play()


func _silence() -> void:
 if playing:
  stop()
 call_age = INF
