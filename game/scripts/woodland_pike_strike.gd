extends RefCounted

const SOURCE := "northern-pike"
const TIME := .84
const CONTACT := .422
const RUSH := .367
# Opposing bends keep the head on the target and reverse across the body.
const BODY_YAW := [0.,-.38,-.80,.15,1.07,.83,-.12,-.65,-.32]

static var tail_sound: AudioStreamWAV
var motion := Vector4.ZERO
var lead := 1.
var active := false
var sounded := false
var voice: AudioStreamPlayer3D


static func stroke(age: float) -> Vector4:
 var wait := smoothstep(.015,.17,age)*(1.-smoothstep(.273,.353,age))
 var gather := smoothstep(.068,.246,age)*(1.-smoothstep(.291,.353,age))
 var reverse := smoothstep(.301,.394,age)*(1.-smoothstep(.424,.56,age))
 var thrust := smoothstep(.301,.394,age)*(1.-smoothstep(.474,.625,age))
 var jaw := smoothstep(.327,CONTACT,age)*(1.-smoothstep(.493,.62,age))
 return Vector4(wait,gather-.73*reverse,thrust,jaw)


func bind_voice(model: MeshInstance3D) -> void:
 voice = AudioStreamPlayer3D.new()
 voice.name = "PikeTailRush"
 voice.stream = _tail_rush()
 voice.volume_db = -29.
 voice.unit_size = .76
 voice.max_distance = 6.3
 if AudioServer.get_bus_index(&"Pond Ambience")>=0:voice.bus = &"Pond Ambience"
 model.add_child(voice)


func sample(age: float, hold := 0.) -> void:
 var striking := age>=0. and age<TIME
 if striking and not active:
  lead = -lead
  sounded = false
 active = striking
 motion = stroke(age)
 motion.x = maxf(motion.x,.71*hold)
 motion.y = (motion.y+.87*hold)*lead


func rush(age: float, wet: bool, tail: Vector3) -> void:
 if not wet or age>=TIME:
  if voice.playing:voice.stop()
  return
 if not sounded and age>=RUSH and age<.49 and voice.is_visible_in_tree():
  sounded = true
  voice.position = tail
  voice.play()


static func _tail_rush() -> AudioStreamWAV:
 if tail_sound:return tail_sound
 const RATE := 24000
 var count := roundi(RATE*.208)
 var data := PackedByteArray()
 data.resize(count*2)
 var rng := RandomNumberGenerator.new()
 rng.seed = hash(SOURCE)
 var swell := 0.
 var current := 0.
 for i in count:
  var t := float(i)/RATE
  var grain := rng.randf_range(-1.,1.)
  swell = lerpf(swell,grain,.027)
  current = lerpf(current,grain,.117)
  var envelope := smoothstep(0.,.017,t)*(1.-smoothstep(.049,.202,t))
  var beat := sin(TAU*(108.*t-210.*t*t))*.12*exp(-t*12.)
  var y := envelope*(.92*swell+.38*current+beat)
  data.encode_s16(i*2,roundi(32767.*clampf(y,-1.,1.)))
 tail_sound = AudioStreamWAV.new()
 tail_sound.format = AudioStreamWAV.FORMAT_16_BITS
 tail_sound.mix_rate = RATE
 tail_sound.data = data
 return tail_sound
