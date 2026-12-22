extends RefCounted
## Landmarks on the original marten scan, facing +Z in mesh space.
const SOURCE := "pine-marten"
const TIME := 1.67
const LANDING := .779
const RESET := 1.404
const HEAD_PIVOT := Vector2(.104,.548)
const NOSE := Vector3(0.,.2056,.9537)
const PADS := [Vector3(-.130,-.454,.484),Vector3(.134,-.454,.485)]
const REACH := .366
const BirdCalls := preload("res://scripts/woodland_bird_calls.gd")
const LANDING_SOUND := {
 "syllables":[[.0,.063,260,156,116],[.024,.094,577,1020,338]],
 "harmonics":Vector4(.27,.08,.026,0.),"roughness":.62,"bright_noise":true,
}

static var leaf_landing: AudioStreamWAV
var visual: MeshInstance3D
var voice: AudioStreamPlayer3D
var litter: AudioStreamWAV
var age := -1.
var next_search := 6.5
var contact := -1
var contact_at := Vector3.ZERO
var head := Vector4.ZERO
var ears := Vector2.ZERO
var trunk := Vector3.ZERO
var tail_curl := 0.
var paths: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]
var requested := false
var armed := false
var blocked := false


func bind(model: MeshInstance3D, step_sound: AudioStreamWAV) -> void:
 visual = model
 litter = step_sound
 if leaf_landing==null:leaf_landing = BirdCalls.synthesize(LANDING_SOUND,701)
 voice = AudioStreamPlayer3D.new()
 voice.name = "MartenLitterContact"
 voice.max_distance = 4.
 voice.unit_size = .41
 if AudioServer.get_bus_index(&"Pond Ambience")>=0:voice.bus = &"Pond Ambience"
 visual.add_child(voice)


func player_age(wants_pounce: bool, ready: bool, remaining: float) -> float:
 armed = wants_pounce and ready and (armed or not requested)
 requested = wants_pounce
 return TIME-remaining if armed else -1.


func sample(delta: float, time: float, ground: Callable) -> void:
 contact = -1
 if time<0. or time>=TIME:
  if age>=0.:voice.stop()
  age = -1.
  head = head.lerp(Vector4.ZERO,minf(1.,delta*9./maxf(.0001,head.length())))
  trunk = trunk.move_toward(Vector3.ZERO,delta*6.)
  ears = ears.move_toward(Vector2.ZERO,delta*5.)
  tail_curl = move_toward(tail_curl,0.,delta*3.)
  for foot in 2:paths[foot] = paths[foot].move_toward(Vector3.ZERO,delta*4.8)
  return
 if age<0.:blocked = false
 var listen := smoothstep(.03,.263,time)*(1.-smoothstep(.347,.517,time))
 var focus := smoothstep(.088,.393,time)*(1.-smoothstep(.444,.634,time))
 var target_y := Vector2.ZERO
 if time>=.415 and time<RESET and not blocked:
  for foot in 2:
   var pad: Vector3 = PADS[foot]
   var end := pad+Vector3(0.,0.,REACH)
   var y := _soil_height(end,ground)
   if not is_finite(y) or absf(y-pad.y)>.18:
    blocked = true
    break
   target_y[foot] = y-pad.y
 var drive := float(not blocked)
 var extension := drive*smoothstep(.465,.714,time)*(1.-smoothstep(.899,1.348,time))
 var settle := drive*smoothstep(.696,.789,time)*(1.-smoothstep(.848,1.034,time))
 var nose_pitch := .26*focus+.76*extension+.19*settle
 var scan := -.35*listen*(1.-smoothstep(.269,.481,time))
 head = Vector4(nose_pitch,scan,.158*extension,.093*extension+.085*settle)
 var tip := muzzle_at()
 var soil := _soil_height(tip,ground)
 if is_finite(soil):head.w -= maxf(0.,soil+.055-tip.y)
 ears = Vector2(.34*listen,-.22*focus)+Vector2(-.21,-.19)*settle
 trunk = Vector3(-.101*focus-.153*settle+.069*extension,-.029*focus,.096*focus-.061*extension)
 tail_curl = .119*extension+.043*focus
 for foot in 2:
  var launch := smoothstep(.439,.746,time-.024*float(foot))
  var step_back := smoothstep(.877,1.118,time-.274*float(foot))
  var extend := drive*launch*(1.-step_back)
  var arc := drive*(.157*sin(PI*launch)+.108*sin(PI*step_back))
  paths[foot] = Vector3(REACH*extend,arc+target_y[foot]*extend,0.)
 var prior := age
 age = time
 if blocked or prior<0. or time-prior>maxf(.034,delta*1.5):return
 if prior<LANDING and time>=LANDING:contact = 0
 elif prior<RESET and time>=RESET:contact = 1


func muzzle_at() -> Vector3:
 var profile := (Vector2(NOSE.y,NOSE.z)-HEAD_PIVOT).rotated(head.x)+HEAD_PIVOT
 var turn := Vector2(NOSE.x,profile.y-HEAD_PIVOT.y).rotated(head.y)
 return Vector3(turn.x,profile.x-head.w,turn.y+HEAD_PIVOT.y+head.z)


func paw_at(foot: int) -> Vector3:
 var path := paths[foot]
 return visual.to_global(Vector3(PADS[foot].x,PADS[foot].y+path.y,PADS[foot].z+path.x))


func sound_contact() -> void:
 if contact<0 or not visual.is_visible_in_tree():return
 contact_at = paw_at(0).lerp(paw_at(1),.5) if contact==0 else paw_at(1)
 voice.global_position = contact_at
 voice.stream = leaf_landing if contact==0 else litter
 voice.volume_db = -28.8 if contact==0 else -39.
 voice.pitch_scale = 1.04 if contact==0 else 1.28
 voice.play()


func _soil_height(local: Vector3, ground: Callable) -> float:
 if not ground.is_valid():return PADS[0].y
 var hit: Dictionary = ground.call(visual.to_global(local))
 return visual.to_local(hit.position).y if not hit.is_empty() else NAN
