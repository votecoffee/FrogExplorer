extends Node3D

const Swim := preload("res://scripts/woodland_fish_swim.gd")
const Synthesis := preload("res://scripts/woodland_bird_calls.gd")
const PLIP := preload("res://assets/audio/pond_plip.tres")
const SPLASH := preload("res://assets/audio/pond_splash.tres")
const WaterRing := preload("res://scripts/woodland_surface_ring.gd")
const POND_BUS := &"Pond Ambience"
const PROFILES := {
 "channel-catfish": {
  "interval":Vector2(9.0,15.0),"volume":-31.0,"reach":4.0,"unit_size":.65,
  "syllables":[[.052,.017,315,441,160],[.077,.017,344,417,152],[.102,.016,267,390,141],
   [.126,.018,301,413,135],[.15,.017,274,373,141],[.175,.014,291,350,122]],
  "harmonics":Vector4(.31,.14,.08,.04),"roughness":.61,
 },
 Swim.BASS: {
  "interval":Vector2(17.0,29.0),"minimum_depth":.43,"rise":.84,"hold":.12,"settle":1.80,"crest":.004,
  "nose":Swim.BASS_MOUTH,"pitch":.26,"surge":1.90,"effect":&"strike","stream":SPLASH,
  "rate":1.26,"volume":-27.0,"unit_size":1.2,"reach":8.0,"ring":.34,
 },
 Swim.PikeStrike.SOURCE: {
  "interval":Vector2(19.0,32.0),"minimum_depth":.55,"rise":1.18,"hold":.10,"settle":2.08,"crest":-.095,
  "nose":Vector3(0,.025,.91),"pitch":.11,"surge":2.75,"effect":&"swirl","stream":PLIP,
  "rate":.84,"volume":-29.0,"unit_size":1.06,"reach":7.0,"ring":.40,
 },
 "rainbow-trout": {
  "interval":Vector2(13.0,23.0),"minimum_depth":.35,"rise":1.55,"hold":.16,"settle":2.71,"crest":-.014,
  "nose":Vector3(0,.040,.92),"pitch":.17,"surge":1.09,"effect":&"sip","stream":PLIP,
  "rate":1.33,"volume":-32.0,"unit_size":.91,"reach":6.0,"ring":.23,
 },
 Swim.Sturgeon.SOURCE: {
  "interval":Vector2(34.0,58.0),"minimum_depth":1.01,"rise":1.58,"hold":.08,"settle":2.92,"crest":.48,
  "nose":Vector3(0,.025,.92),"pitch":.74,"surge":1.70,"effect":&"breach","stream":SPLASH,
  "rate":.76,"volume":-24.0,"unit_size":1.5,"reach":10.0,"ring":.52,
 },
}

static var rasp: AudioStreamWAV
static var suction_sound: AudioStreamWAV
var profile: Dictionary
var surface_action := false
var depth := 0.0
var next_bout := 0.0
var bout_age := INF
var lift := 0.0
var pitch := 0.0
var warned := false
var scrape_side := 1.0
var contacted := false
var cleared_surface := false
var sift_age := INF
var sift_due := INF
var voice: AudioStreamPlayer3D
var ripple: WaterRing
var swimmer := Swim.new()
var visual: MeshInstance3D
var coat: ShaderMaterial
var neutral: Transform3D
var rng := RandomNumberGenerator.new()


func configure(source: String, seed_value: int, model: MeshInstance3D) -> void:
 profile = PROFILES[source]
 visual = model
 coat = model.material_override as ShaderMaterial
 neutral = model.transform
 swimmer.bind(model,source)
 if swimmer.sift:sift_due = 3.4+float(posmod(seed_value,120))/48.
 rng.seed = seed_value
 surface_action = profile.has("effect")
 if surface_action:
  next_bout = rng.randf_range(float(profile.interval.x)*.58,profile.interval.y)


func _ready() -> void:
 voice = AudioStreamPlayer3D.new()
 voice.name = "FishSound"
 voice.top_level = true
 if AudioServer.get_bus_index(POND_BUS)>=0:
  voice.bus = POND_BUS
 voice.max_distance = profile.reach
 voice.unit_size = profile.unit_size
 voice.volume_db = profile.volume
 if surface_action:
  voice.stream = profile.stream
  voice.pitch_scale = profile.rate
  ripple = WaterRing.new()
  ripple.name = "SurfaceRing"
  ripple.reach = profile.ring
  add_child(ripple)
 else:
  if rasp==null:
   rasp = Synthesis.synthesize(profile,hash("channel-catfish"))
  voice.stream = rasp
  scrape_side = -1.0 if rng.randf()<.5 else 1.0
 add_child(voice)


func advance(delta: float, wet: bool, disturbed: bool, close_submerged: bool, body_position: Vector3) -> void:
 if not wet:
  voice.stop()
  bout_age = INF
  lift = 0.0
  pitch = 0.0
  depth = 0.0
  warned = false
  sift_age = INF
  return
 next_bout -= delta
 bout_age += delta
 if not surface_action:
  var new_warning := close_submerged and not warned
  warned = disturbed and (warned or close_submerged)
  if new_warning and next_bout<=0.0:
   _start_bout()
   voice.global_position = body_position
   voice.play()
  if bout_age>=.28:
   bout_age = INF
  return
 if disturbed:
  bout_age = INF
 if not disturbed and next_bout<=0.0 and depth>=float(profile.minimum_depth):
  _start_bout()
 if swimmer.sift:
  if disturbed or is_finite(bout_age):
   sift_age = INF
  else:
   sift_due -= delta
   sift_age += delta
   if sift_age>=Swim.Sturgeon.FEED_TIME:sift_age = INF
   if sift_due<=0.:
    sift_due = 9.5
    sift_age = 0.
 if bout_age>=float(profile.settle):
  bout_age = INF
  lift = move_toward(lift,0.0,delta*1.65)
  pitch = move_toward(pitch,0.0,delta*2.0)
  return
 var rise := float(profile.rise)
 var crest := rise+float(profile.hold)
 var ascent := smoothstep(0.0,rise,bout_age)
 var descent := smoothstep(crest,float(profile.settle),bout_age)
 lift = ascent*(1.0-descent)
 var up := smoothstep(0.0,rise*.47,bout_age)*(1.0-smoothstep(crest,crest+.22,bout_age))
 var down := sin(PI*descent)*.72
 pitch = float(profile.pitch)*(up-down)


func swim_y(cruise: float, water: float) -> float:
 return lerpf(cruise,water+float(profile.crest),lift) if surface_action else cruise


func pace() -> float:
 if is_finite(sift_age):
  return 1.-.52*smoothstep(.06,.35,sift_age)*(1.-smoothstep(.89,1.25,sift_age))
 if not surface_action or is_inf(bout_age):
  return 1.0
 var rise := float(profile.rise)
 if profile.effect==&"strike":
  return lerpf(1.0,float(profile.surge),Swim.bass_strike(bout_age-rise+Swim.BASS_CONTACT).w)
 if profile.effect==&"swirl":
  var stroke := Swim.PikeStrike.stroke(bout_age-rise+Swim.PikeStrike.CONTACT)
  return lerpf(1.,float(profile.surge),stroke.z)*(1.-.76*stroke.x)
 var burst := smoothstep(rise*.36,rise*.84,bout_age)*(1.0-smoothstep(rise,float(profile.settle),bout_age))
 return lerpf(1.0,float(profile.surge),burst)


func pose(delta: float, speed: float, heading: float, burst: bool, body_position: Vector3, wet: bool, water_at: Callable) -> void:
 if swimmer.sift:swimmer.sift.sample(sift_age)
 var bottom_pitch := -.26*swimmer.sift.pose.x if swimmer.sift else 0.
 var vertical := clampf((pitch+bottom_pitch)*2.0,-1.,1.)
 var effect: StringName = profile.get("effect",&"")
 var gape := 0.
 var strike := Vector4.ZERO
 if swimmer.pike:
  swimmer.pike.sample(bout_age-float(profile.rise)+Swim.PikeStrike.CONTACT)
  gape = swimmer.pike.motion.w
 if not is_inf(bout_age):
  var rise: float = profile.get("rise",0.)
  if effect==&"strike":
   strike = Swim.bass_strike(bout_age-rise+Swim.BASS_CONTACT)
   gape = strike.x
 var braking := swimmer.sift.pose.x*.45 if swimmer.sift else 0.
 if swimmer.pike:braking = swimmer.pike.motion.x*.58
 var escape := burst and (not swimmer.pike or not swimmer.pike.active)
 swimmer.pose(delta,speed if wet else 0.,heading,escape and wet,vertical,braking,gape,0.,Vector2(strike.y,strike.z))
 if not surface_action:
  var sweep := smoothstep(.015,.171,bout_age)*(1.0-smoothstep(.171,.28,bout_age))
  coat.set_shader_parameter(&"pectoral_sweep",scrape_side*sweep if wet and not is_inf(bout_age) else 0.0)
  return
 var scan := .065*swimmer.sift.pose.z if swimmer.sift else 0.
 visual.transform = Transform3D(Basis.from_euler(Vector3(pitch+bottom_pitch,scan,0.)),Vector3.ZERO)*neutral
 if wet and water_at.is_valid() and not is_inf(bout_age) and not contacted:
  var point := body_position if effect==&"breach" else visual.to_global(profile.nose)
  if swimmer.pike:point = visual.to_global(swimmer.tail_base())
  var water := float(water_at.call(point.x,point.z))
  if is_finite(water):
   var above := point.y-water
   var contact := above>=0.0
   if swimmer.pike:contact = above>=-.18 and swimmer.pike.motion.z>.57 and gape>.57
   if effect==&"strike":contact = contact and gape>.55
   if effect==&"breach":
    cleared_surface = cleared_surface or above>.04
    contact = cleared_surface and above<=0.0
   if contact:
    _surface_contact(Vector3(point.x,water,point.z))
 ripple.advance(delta,wet)


static func bass_suction_cue() -> AudioStreamWAV:
 if suction_sound:return suction_sound
 var rate := 24000
 var samples := roundi(rate*.189)
 var pcm := PackedByteArray()
 pcm.resize(samples*2)
 var random := RandomNumberGenerator.new()
 random.seed = hash(Swim.BASS)
 var low := 0.
 var water := 0.
 for i in samples:
  var t := float(i)/rate
  var grain := random.randf_range(-1.,1.)
  low = lerpf(low,grain,.031)
  water = lerpf(water,grain,.125)
  var draw := smoothstep(0.,.013,t)*(1.-smoothstep(.027,.124,t))
  var close := smoothstep(.074,.088,t)*(1.-smoothstep(.092,.176,t))
  var pulsing := .64*sin(TAU*(123.*t-240.*t*t))+.36*sin(TAU*78.*t)
  var level := draw*(1.09*low+.26*water+.16*pulsing)+close*(.43*water+.072*sin(TAU*187.*t))
  pcm.encode_s16(i*2,roundi(32767.*clampf(level,-1.,1.)))
 suction_sound = AudioStreamWAV.new()
 suction_sound.format = AudioStreamWAV.FORMAT_16_BITS
 suction_sound.mix_rate = rate
 suction_sound.data = pcm
 return suction_sound


func _start_bout() -> void:
 bout_age = 0.0
 next_bout = rng.randf_range(profile.interval.x,profile.interval.y)
 contacted = false
 cleared_surface = false


func _surface_contact(point: Vector3) -> void:
 contacted = true
 voice.global_position = point
 voice.play()
 ripple.strike(point)
