extends RefCounted
## Moves the source model's forepaws and reports contact at the posed fingertips.
const WaterRing := preload("res://scripts/woodland_surface_ring.gd")
const PLIP := preload("res://assets/audio/pond_plip.tres")
const SOURCE := "raccoon"
const SEARCH_TIME := 1.40
const PAW_TIME := .66

var visual: MeshInstance3D
var dry_voice: AudioStreamPlayer3D
var water_voice: AudioStreamPlayer3D
var rings: Array[WaterRing] = []
var paths: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]
var lateral := Vector2.ZERO
var fingers := Vector2.ZERO
var last_gap := Vector2(INF,INF)
var strength := 0.
var clock := 0.
var dry_paw := -1
var wet_touches := 0
var floor_y := 0.
var foot: Vector4


func bind(model: MeshInstance3D, fore: Vector4, sole: float, ground_voice: AudioStreamPlayer3D) -> void:
 visual = model
 foot = fore
 floor_y = sole
 dry_voice = ground_voice
 for i in 2:
  var ring := WaterRing.new()
  ring.name = "LeftForepawRipple" if i==0 else "RightForepawRipple"
  ring.reach = .13
  model.add_child(ring)
  rings.append(ring)
 water_voice = AudioStreamPlayer3D.new()
 water_voice.name = "RaccoonPawPlip"
 water_voice.top_level = true
 water_voice.stream = PLIP
 water_voice.pitch_scale = 1.13
 water_voice.volume_db = -34.
 water_voice.max_distance = 4.25
 water_voice.unit_size = .62
 if AudioServer.get_bus_index(&"Pond Ambience")>=0:water_voice.bus = &"Pond Ambience"
 model.add_child(water_voice)


func sample(delta: float, amount: float) -> void:
 if strength<.025 and amount>.025:clock = 0.
 strength = move_toward(strength,amount,delta*(6.8 if amount>strength else 12.0))
 var previous := clock
 if strength>.025:clock = fposmod(clock+delta,2.*PAW_TIME)
 dry_paw = -1
 for i in 2:
  var phase := fposmod(clock/PAW_TIME+float(i),2.)
  var before := fposmod(previous/PAW_TIME+float(i),2.)
  var reach := smoothstep(.0,.39,phase)*(1.-smoothstep(.71,1.,phase))
  var lift := smoothstep(.0,.21,phase)*(1.-smoothstep(.28,.57,phase))
  var press := smoothstep(.33,.63,phase)*(1.-smoothstep(.70,.93,phase))
  var clear := sin(PI*smoothstep(.68,1.,phase))
  paths[i] = Vector3(.281*reach,.222*lift-.026*press+.088*clear,-.47*reach+.48*press)
  lateral[i] = .071*reach
  fingers[i] = press+.24*lift
  if strength>.36 and before<.59 and phase>=.59 and phase<1.:
   dry_paw = i


func fingertip(index: int) -> Vector3:
 var side := -1. if index==0 else 1.
 var path := paths[index]*strength
 var pad := Vector2(.010,.060).rotated(path.z)
 return visual.to_global(Vector3(side*(foot.x+lateral[index]*strength),floor_y+path.y+pad.x,foot.y+path.x+pad.y))


func contacts(delta: float, water_at: Callable) -> void:
 var audible := visual.is_visible_in_tree()
 for i in 2:rings[i].advance(delta,audible)
 if not audible or strength<.22:
  last_gap = Vector2(INF,INF)
  if not audible:water_voice.stop()
  return
 for i in 2:
  var point := fingertip(i)
  var level := float(water_at.call(point.x,point.z)) if water_at.is_valid() else -INF
  var gap := point.y-level
  var phase := fposmod(clock/PAW_TIME+float(i),2.)
  var sweeping := phase>.30 and phase<.76
  if is_finite(level) and sweeping and paths[i].x>.12 and last_gap[i]>.002 and gap<=.002:
   var contact := Vector3(point.x,level,point.z)
   rings[i].strike(contact)
   water_voice.global_position = contact
   water_voice.play()
   wet_touches += 1
  elif dry_paw==i and (not is_finite(level) or gap>.034):
   dry_voice.global_position = point
   dry_voice.pitch_scale = .91
   dry_voice.volume_db = -34.5
   dry_voice.play()
  last_gap[i] = gap
