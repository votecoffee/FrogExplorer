extends Node3D

const Models := preload("res://scripts/woodland_downloaded_model.gd")
const Synthesis := preload("res://scripts/woodland_bird_calls.gd")
const PLIP := preload("res://assets/audio/pond_plip.tres")
const SPLASH := preload("res://assets/audio/pond_splash.tres")
const POND_BUS := &"Pond Ambience"
const PROFILES := {
 "channel-catfish": {
  "interval":Vector2(9.0,15.0),"volume":-31.0,"reach":4.0,"unit_size":.65,
  "syllables":[[.052,.017,315,441,160],[.077,.017,344,417,152],[.102,.016,267,390,141],
   [.126,.018,301,413,135],[.15,.017,274,373,141],[.175,.014,291,350,122]],
  "harmonics":Vector4(.31,.14,.08,.04),"roughness":.61,
 },
 "largemouth-bass": {
  "interval":Vector2(17.0,29.0),"minimum_depth":.43,"rise":.84,"hold":.12,"settle":1.80,"crest":.004,
  "nose":Vector3(0,.045,.92),"pitch":.26,"surge":1.90,"effect":&"strike","stream":SPLASH,
  "rate":1.26,"volume":-27.0,"unit_size":1.2,"reach":8.0,"ring":.34,
 },
 "northern-pike": {
  "interval":Vector2(19.0,32.0),"minimum_depth":.55,"rise":1.18,"hold":.10,"settle":2.08,"crest":-.095,
  "nose":Vector3(0,.025,.91),"pitch":.11,"surge":2.75,"effect":&"swirl","stream":PLIP,
  "rate":.84,"volume":-29.0,"unit_size":1.06,"reach":7.0,"ring":.40,
 },
 "rainbow-trout": {
  "interval":Vector2(13.0,23.0),"minimum_depth":.35,"rise":1.55,"hold":.16,"settle":2.71,"crest":-.014,
  "nose":Vector3(0,.040,.92),"pitch":.17,"surge":1.09,"effect":&"sip","stream":PLIP,
  "rate":1.33,"volume":-32.0,"unit_size":.91,"reach":6.0,"ring":.23,
 },
 "common-sturgeon": {
  "interval":Vector2(34.0,58.0),"minimum_depth":1.01,"rise":1.58,"hold":.08,"settle":2.92,"crest":.48,
  "nose":Vector3(0,.025,.92),"pitch":.74,"surge":1.70,"effect":&"breach","stream":SPLASH,
  "rate":.76,"volume":-24.0,"unit_size":1.5,"reach":10.0,"ring":.52,
 },
}

static var rasp: AudioStreamWAV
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
var ring_age := INF
var voice: AudioStreamPlayer3D
var ripple: MeshInstance3D
var ripple_material: StandardMaterial3D
var visual: MeshInstance3D
var coat: ShaderMaterial
var neutral: Transform3D
var rng := RandomNumberGenerator.new()


func configure(source: String, seed_value: int, model: MeshInstance3D) -> void:
 profile = PROFILES[source]
 visual = model
 coat = model.material_override as ShaderMaterial
 neutral = model.transform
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
  _make_ripple()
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
 if not surface_action or is_inf(bout_age):
  return 1.0
 var rise := float(profile.rise)
 if profile.effect==&"swirl" and bout_age<rise*.36:
  return .26
 var burst := smoothstep(rise*.36,rise*.84,bout_age)*(1.0-smoothstep(rise,float(profile.settle),bout_age))
 return lerpf(1.0,float(profile.surge),burst)


func pose(delta: float, stroke: float, body_position: Vector3, wet: bool, water_at: Callable) -> void:
 Models.pose(visual,stroke)
 if not surface_action:
  var sweep := smoothstep(.015,.171,bout_age)*(1.0-smoothstep(.171,.28,bout_age))
  coat.set_shader_parameter(&"pectoral_sweep",scrape_side*sweep if wet and not is_inf(bout_age) else 0.0)
  return
 visual.transform = Transform3D(Basis(Vector3.RIGHT,pitch),Vector3.ZERO)*neutral
 if wet and water_at.is_valid() and not is_inf(bout_age) and not contacted:
  var point := body_position if profile.effect==&"breach" else visual.to_global(profile.nose)
  var water := float(water_at.call(point.x,point.z))
  if is_finite(water):
   var above := point.y-water
   var contact := above>=(-.11 if profile.effect==&"swirl" else 0.0)
   if profile.effect==&"breach":
    cleared_surface = cleared_surface or above>.04
    contact = cleared_surface and above<=0.0
   if contact:
    _surface_contact(Vector3(point.x,water,point.z))
 _update_ripple(delta,wet)


func _start_bout() -> void:
 bout_age = 0.0
 next_bout = rng.randf_range(profile.interval.x,profile.interval.y)
 contacted = false
 cleared_surface = false


func _make_ripple() -> void:
 var ring := TorusMesh.new()
 ring.inner_radius = .94
 ring.outer_radius = 1.0
 ring.rings = 36
 ring.ring_segments = 6
 ripple_material = StandardMaterial3D.new()
 ripple_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 ripple_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 ripple = MeshInstance3D.new()
 ripple.name = "SurfaceRing"
 ripple.top_level = true
 ripple.mesh = ring
 ripple.material_override = ripple_material
 ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 ripple.hide()
 add_child(ripple)


func _surface_contact(point: Vector3) -> void:
 contacted = true
 voice.global_position = point
 voice.play()
 ripple.global_position = point+Vector3.UP*.008
 ring_age = 0.0


func _update_ripple(delta: float, wet: bool) -> void:
 if not wet:
  ring_age = INF
 var life := ring_age/.87
 ripple.visible = life<1.0
 if ripple.visible:
  var reach := float(profile.ring)*lerpf(.32,1.0,life)
  ripple.scale = Vector3(reach,.08,reach)
  ripple_material.albedo_color = Color(.66,.82,.79,.48*(1.0-life))
 ring_age += delta
