extends RefCounted

const SOURCE := "common-sturgeon"
const FEED_TIME := 1.26
const MOUTH := Vector3(0.,-.159,.612)
const CONTACT := .74
const POND_BUS := &"Pond Ambience"

static var sound: AudioStreamWAV
var model: MeshInstance3D
var coat: ShaderMaterial
var voice: AudioStreamPlayer3D
var pose := Vector3.ZERO
var age := INF
var contacted := false


func bind(mesh: MeshInstance3D) -> void:
 model = mesh
 coat = mesh.material_override
 coat.set_shader_parameter(&"sturgeon_fit",true)
 voice = AudioStreamPlayer3D.new()
 voice.name = "SturgeonSuction"
 voice.top_level = true
 voice.stream = _suction_sound()
 voice.volume_db = -31.
 voice.unit_size = .66
 voice.max_distance = 5.
 if AudioServer.get_bus_index(POND_BUS)>=0:voice.bus = POND_BUS
 model.add_child(voice)


func sample(elapsed: float) -> void:
 age = elapsed
 if age<CONTACT or age>=FEED_TIME:
  if contacted and voice.playing:voice.stop()
  contacted = false
 var lower := smoothstep(.04,.33,age)*(1.-smoothstep(.88,1.19,age))
 var draw := smoothstep(.62,CONTACT,age)*(1.-smoothstep(.79,.965,age))
 var feel := lower*(1.-smoothstep(.53,.68,age))
 pose = Vector3(lower,draw,feel*sin((age-.26)*16.) if feel>0. else 0.)
 coat.set_shader_parameter(&"sturgeon_sift",pose)


func mouth_at() -> Vector3:
 return model.to_global(MOUTH+Vector3(0.,-.078*pose.y,.039*pose.y))


func follow_bed(wet: bool, bed_at: Callable, posed_root: Node3D) -> void:
 if not wet or not model.is_visible_in_tree():
  voice.stop()
  return
 if pose.x<=.015:return
 var tip := mouth_at()
 var bed: Dictionary = bed_at.call(tip)
 if bed.is_empty():return
 var scale := model.global_basis.x.length()
 var height: float = bed.position.y
 # Scull upward as the mouth extends so the lips stop at the bed.
 var rise := clampf(height+.012*scale-tip.y,0.,.20*scale)
 posed_root.global_position.y += rise
 tip.y += rise
 var clearance := (tip.y-height)/scale
 if contacted or age<CONTACT or age>.86 or clearance<0. or clearance>.155:return
 contacted = true
 voice.global_position = tip
 voice.play()


static func _suction_sound() -> AudioStreamWAV:
 if sound:return sound
 const RATE := 24000
 var count := roundi(RATE*.24)
 var pcm := PackedByteArray()
 pcm.resize(count*2)
 var rng := RandomNumberGenerator.new()
 rng.seed = hash(SOURCE)
 var rumble := 0.
 var grit := 0.
 for i in count:
  var t := float(i)/RATE
  var noise := rng.randf_range(-1.,1.)
  rumble = lerpf(rumble,noise,.045)
  grit = lerpf(grit,noise,.19)
  var pull := smoothstep(0.,.023,t)*(1.-smoothstep(.034,.170,t))
  var settle := smoothstep(.091,.116,t)*(1.-smoothstep(.130,.226,t))
  var bubbles := sin(TAU*(89.*t+168.*t*t))*cos(TAU*16.*t)
  var level := pull*(1.14*rumble+.10*bubbles)+settle*.39*grit
  pcm.encode_s16(i*2,roundi(32767.*clampf(level,-1.,1.)))
 sound = AudioStreamWAV.new()
 sound.format = AudioStreamWAV.FORMAT_16_BITS
 sound.mix_rate = RATE
 sound.data = pcm
 return sound
