extends AudioStreamPlayer3D

const Synthesis := preload("res://scripts/woodland_bird_calls.gd")
enum Mode { QUIET, CONTACT, ALARM }

# Each note has a start, duration, and opening, peak and closing frequency in Hz.
# Call shapes are drawn from the Cornell Lab accounts, with original waveforms.
# The neck bounds are the start and end of the Y blend and its Z pivot in each source mesh.
const PROFILES := {
 "black-crow": {
  "contact":[[0.0,.21,610,720,484],[.326,.19,568,659,453]],
  "alarm":[[0.0,.24,638,823,550],[.304,.22,625,808,520],[.596,.23,621,776,488]],
  "overtones":Vector4(.17,.42,.29,.13),"rasp":.49,"volume":-19.0,"reach":21.0,
  "neck":Vector3(.32,.60,.34),
 },
 "blue-jay": {
  "contact":[[0.0,.14,1650,1870,1700],[.186,.16,1600,1970,1800]],
  "alarm":[[0.0,.22,1350,2210,1140],[.358,.19,1370,2100,1100]],
  "overtones":Vector4(.52,.30,.13,.05),"rasp":.35,"volume":-21.0,"reach":17.0,
  "neck":Vector3(.30,.54,.36),
 },
 "eastern-bluebird": {
  "contact":[[0.0,.14,1450,1630,1340],[.147,.15,1550,2000,1710],[.306,.23,1780,2050,1610]],
  "alarm":[[0.0,.041,2110,2540,1860],[.092,.042,2210,2580,1930],[.183,.048,2100,2510,1890]],
  "overtones":Vector4(.83,.13,.033,.007),"rasp":.07,"volume":-25.0,"reach":13.0,
  "neck":Vector3(.42,.66,.32),
 },
 "house-sparrow": {
  "contact":[[0.0,.095,2650,3440,2410],[.23,.088,2560,3370,2380]],
  "alarm":[[0.0,.052,2600,3970,2320],[.09,.047,2700,3910,2390],[.178,.05,2430,3750,2210]],
  "overtones":Vector4(.67,.20,.07,.02),"rasp":.21,"volume":-25.0,"reach":12.0,
  "neck":Vector3(.39,.63,.41),
 },
 "robin": {
  "contact":[[0.,.166,2050,2820,1920],[.223,.107,1740,2590,2380],[.393,.184,2040,2910,1860],
   [.638,.113,1830,2480,2130],[.814,.155,2090,2770,1980]],
  "alarm":[[0.,.058,2500,3810,2790],[.117,.055,2440,3690,2650],[.238,.069,2270,3590,2480]],
  "overtones":Vector4(.76,.16,.057,.014),"rasp":.10,"volume":-25.0,"reach":15.0,
  "neck":Vector3(.40,.65,.37),
 },
 "red-cardinal": {
  "contact":[[0.0,.23,3080,3520,1920],[.30,.22,3150,3570,1900],[.585,.23,3240,3550,1990]],
  "alarm":[[0.0,.047,2980,4720,3220],[.141,.045,3150,4660,3140]],
  "overtones":Vector4(.83,.12,.0,.0),"rasp":.09,"volume":-23.0,"reach":15.0,
  "neck":Vector3(.27,.44,.41),
 },
}

static var streams: Dictionary[String,Array] = {}

var mode := Mode.QUIET
var next_contact := 0.0
var alarm_cooldown := 0.0
var alarm_pending := false
var was_alert := false
var call_age := 0.0
var notes: Array
var contact_stream: AudioStreamWAV
var alarm_stream: AudioStreamWAV
var profile: Dictionary
var rng := RandomNumberGenerator.new()


func configure(source: String, seed_value: int) -> void:
 profile = PROFILES[source]
 var pair := _sound_pair(source)
 contact_stream = pair[0]
 alarm_stream = pair[1]
 rng.seed = seed_value
 next_contact = rng.randf_range(9.0,23.0)
 max_distance = profile.reach
 unit_size = 1.6


static func alarm_audio(source: String) -> AudioStreamWAV:
 return _sound_pair(source)[1]


static func _sound_pair(source: String) -> Array:
 if not streams.has(source):
  streams[source] = [_make_stream(source,"contact"),_make_stream(source,"alarm")]
 return streams[source]


static func _make_stream(source: String, kind: String) -> AudioStreamWAV:
 var settings: Dictionary = PROFILES[source]
 var roughness: float = settings.rasp
 if kind=="alarm":
  roughness += .27
 elif source=="blue-jay":
  roughness *= .30
 return Synthesis.synthesize({
  "syllables":settings[kind],"harmonics":settings.overtones,"roughness":roughness,
 },hash([source,kind]))


# Return the throat and head accent for the current note. A bird can raise
# one alarm per approach. During a hop the alarm waits for the next landing.
func advance(delta: float, disturbed: bool, grounded: bool, audible: bool) -> float:
 alarm_cooldown = maxf(0.0,alarm_cooldown-delta)
 next_contact -= delta
 if not audible:
  _silence()
  alarm_pending = false
  was_alert = disturbed
  return 0.0
 if disturbed:
  if not was_alert and alarm_cooldown<=0.0:
   alarm_pending = true
  if mode==Mode.CONTACT:
   _silence()
 else:
  alarm_pending = false
 was_alert = disturbed
 call_age += delta
 if mode!=Mode.QUIET and call_age*pitch_scale>=stream.get_length():
  _silence()
 if mode==Mode.QUIET and grounded:
  if alarm_pending:
   _start(Mode.ALARM)
  elif not disturbed and next_contact<=0.0:
   _start(Mode.CONTACT)
 if mode==Mode.QUIET:
  return 0.0
 return note_accent(notes,call_age*pitch_scale)


static func note_accent(sequence: Array, elapsed: float) -> float:
 for note: Array in sequence:
  var progress := (elapsed-float(note[0]))/float(note[1])
  if progress>=0.0 and progress<1.0:
   return smoothstep(-.06,.17,progress)*(1.0-smoothstep(.67,1.0,progress))
 return 0.0


func contact_time_left() -> float:
 return maxf(0.0,stream.get_length()/pitch_scale-call_age) if mode==Mode.CONTACT else 0.0


func _start(kind: Mode) -> void:
 mode = kind
 var alarming := kind==Mode.ALARM
 notes = profile.alarm if alarming else profile.contact
 stream = alarm_stream if alarming else contact_stream
 alarm_pending = false
 if alarming:
  alarm_cooldown = rng.randf_range(5.8,8.0)
 next_contact = rng.randf_range(15.0,31.0)
 pitch_scale = rng.randf_range(.94,1.055)
 volume_db = float(profile.volume)+(0.0 if alarming else -3.0)
 call_age = 0.0
 play()


func _silence() -> void:
 if mode!=Mode.QUIET or playing:
  stop()
 mode = Mode.QUIET
