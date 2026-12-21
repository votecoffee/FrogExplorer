extends RefCounted
## Timing and model-space contacts for the original upright groundhog mesh.
const TIME := 2.04
const CUES := [.608,1.155,1.766,1.843]
const UPRIGHT_NOSE := Vector3(0.,.673,.279)
const NECK := Vector2(.590,-.039)

static var sniff: AudioStreamWAV
var visual: MeshInstance3D
var voice: AudioStreamPlayer3D
var leaf: AudioStreamWAV
var sole: Vector3
var age := -1.
var height := 0.
var scan := Vector2.ZERO
var forelegs := Vector2.ZERO
var contact := -1
var requested := false
var armed := false


func bind(model: MeshInstance3D, at: Vector3, litter: AudioStreamWAV) -> void:
 visual = model
 sole = at
 leaf = litter
 if sniff==null:sniff = _sniff()
 voice = AudioStreamPlayer3D.new()
 voice.name = "GroundhogLookoutContact"
 voice.unit_size = .27
 voice.max_distance = 2.4
 visual.add_child(voice)


func player_age(wants_lookout: bool, ready: bool, remaining: float) -> float:
 armed = wants_lookout and ready and (armed or not requested)
 requested = wants_lookout
 return TIME-remaining if armed else -1.


func sample(delta: float, time: float) -> void:
 contact = -1
 if time<0. or time>=TIME:
  if age>=0. and age<TIME-.13:voice.stop()
  age = -1.
  height = 0.
  forelegs = Vector2.ZERO
  scan = scan.move_toward(Vector2.ZERO,delta*6.)
  return
 var rise := smoothstep(.087,.477,time)
 height = rise*(1.-smoothstep(1.408,1.877,time))
 forelegs.x = rise*(1.-smoothstep(1.362,CUES[2],time))
 forelegs.y = rise*(1.-smoothstep(1.447,CUES[3],time))
 var left := smoothstep(.344,.661,time)
 var right := smoothstep(.763,1.142,time)
 var relax := smoothstep(1.318,1.685,time)
 var yaw := -.47*left+.94*right-.47*relax
 var inhale := maxf(_breath(time,CUES[0]),_breath(time,CUES[1]))
 scan = Vector2(yaw,.062*left-.062*relax-.106*inhale)
 var prior := maxf(0.,age)
 age = time
 for index in CUES.size():
  var onset: float = CUES[index]
  if prior<onset and time>=onset and time-onset<.087:
   contact = index
   if visual.is_visible_in_tree():_sound(index)


func nose_at() -> Vector3:
 var profile := (Vector2(UPRIGHT_NOSE.y,UPRIGHT_NOSE.z)-NECK).rotated(scan.y)+NECK
 var yaw := Vector2(0.,profile.y-NECK.y).rotated(scan.x)
 return Vector3(yaw.x,profile.x,yaw.y+NECK.y)


func _sound(index: int) -> void:
 var breath := index<2
 voice.position = nose_at() if breath else Vector3(sole.x*(-1. if index==2 else 1.),sole.y,sole.z)
 voice.stream = sniff if breath else leaf
 voice.pitch_scale = [1.06,.94,1.26,1.39][index]
 voice.volume_db = -37. if breath else -35.
 voice.play()


static func _breath(time: float, onset: float) -> float:
 return smoothstep(onset-.040,onset+.03,time)*(1.-smoothstep(onset+.053,onset+.126,time))


static func _sniff() -> AudioStreamWAV:
 const RATE := 24000
 const LENGTH := .119
 var samples := roundi(LENGTH*RATE)
 var data := PackedByteArray()
 data.resize(samples*2)
 var grain := RandomNumberGenerator.new()
 grain.seed = 314
 var sharp := 0.
 var soft := 0.
 for i in samples:
  var time := float(i)/RATE
  sharp = lerpf(sharp,grain.randf_range(-1.,1.),.42)
  soft = lerpf(soft,sharp,.085)
  var envelope := smoothstep(0.,.019,time)*exp(-time*17.)*(1.-smoothstep(.085,LENGTH,time))
  var tone := .08*sin(TAU*(680.*time-615.*time*time))
  data.encode_s16(i*2,roundi(envelope*(sharp-.73*soft+tone)*15800.))
 var wave := AudioStreamWAV.new()
 wave.format = AudioStreamWAV.FORMAT_16_BITS
 wave.mix_rate = RATE
 wave.data = data
 return wave
