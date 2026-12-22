extends RefCounted
## Rearing pivots and contact landmarks fitted to the original black bear.
const TIME := 2.39
const MAX_ANGLE := 1.31
const PELVIS := Vector2(.050,-.573)
const SHIFT := Vector2(.109,-.038)
const NECK := Vector2(.241,.497)
const CUES := [.926,1.340,2.200]
const Voice := preload("res://scripts/woodland_bird_calls.gd")
const BREATH := {
 "syllables":[[0.,.167,219,361,126]],
 "harmonics":Vector4(.054,.026,.012,0.),"roughness":.86,
}

static var breath: AudioStreamWAV
var model: MeshInstance3D
var voice: AudioStreamPlayer3D
var paws: AudioStreamWAV
var fore_sole := Vector3.ZERO
var age := -1.
var next_stand := 10.5
var requested := false
var armed := false
var posture := Vector4.ZERO
var contact := -1


func bind(visual: MeshInstance3D, at: Vector3, litter: AudioStreamWAV) -> void:
 model = visual
 fore_sole = at
 paws = litter
 if breath==null:breath = Voice.synthesize(BREATH,5984)
 voice = AudioStreamPlayer3D.new()
 voice.name = "BearScentContact"
 voice.unit_size = .86
 voice.max_distance = 5.6
 if AudioServer.get_bus_index(&"Pond Ambience")>=0:voice.bus = &"Pond Ambience"
 model.add_child(voice)


func player_age(wants_stand: bool, ready: bool, remaining: float) -> float:
 armed = wants_stand and ready and (armed or not requested)
 requested = wants_stand
 return TIME-remaining if armed else -1.


func sample(delta: float, time: float) -> void:
 contact = -1
 if time<0. or time>=TIME:
  if age>=0.:voice.stop()
  age = -1.
  posture = posture.lerp(Vector4.ZERO,minf(1.,delta*7.8/maxf(.0001,posture.length())))
  return
 var rise := smoothstep(.132,.744,time)*(1.-smoothstep(1.559,CUES[2],time))
 var first := _window(time,.611,CUES[0],1.0,1.169)
 var second := _window(time,1.067,CUES[1],1.433,1.633)
 var inhale := maxf(_window(time,.884,.969,.996,1.081),_window(time,1.294,1.372,1.417,1.523))
 posture = Vector4(MAX_ANGLE*rise,.874*rise,.91*rise-.154*inhale,(-.37*first+.41*second)*rise)
 if age>=0. and time-age<=maxf(.031,delta*1.65):
  for index in CUES.size():
   if age<CUES[index] and time>=CUES[index]:
    contact = index
 age = time


func muzzle_at(snout: Vector3) -> Vector3:
 var center := _torso(NECK)
 var profile := (_torso(Vector2(snout.y,snout.z))-center).rotated(posture.z)+center
 var direction := Vector2(snout.x,profile.y-center.y).rotated(posture.w)
 return Vector3(direction.x,profile.x,direction.y+center.y)


func sound_at(snout: Vector3) -> void:
 if not model.is_visible_in_tree():return
 if contact>=0:
  var sniffing := contact<2
  voice.position = snout if sniffing else fore_sole
  voice.stream = breath if sniffing else paws
  voice.volume_db = -34. if sniffing else -30.5
  voice.pitch_scale = [1.07,.87,.71][contact]
  voice.play()
 elif voice.playing and voice.stream==breath:
  voice.position = snout


func _torso(point: Vector2) -> Vector2:
 return (point-PELVIS).rotated(-posture.x)+PELVIS+SHIFT*(posture.x/MAX_ANGLE)


static func _window(time: float, start: float, up: float, down: float, finish: float) -> float:
 return smoothstep(start,up,time)*(1.-smoothstep(down,finish,time))
