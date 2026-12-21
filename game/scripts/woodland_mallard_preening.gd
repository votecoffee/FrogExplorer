extends RefCounted

const SOURCE := "mallard-duck"
const ACTION := "Wildlife_Preen"
const DURATION := 1.76
const CONTACTS := [.622,1.050]
const HEAD := Vector3(0.,.570,.460)
const BILL := Vector3(0.,.466,.935)
const Voice := preload("res://scripts/woodland_bird_calls.gd")
const BRUSH := {
 "syllables":[[.0,.064,450,1120,322],[.038,.066,338,840,238]],
 "harmonics":Vector4(.035,.02,0.,0.),"roughness":.74,"bright_noise":true,
}

static var brush: AudioStreamWAV
var model: MeshInstance3D
var coat: ShaderMaterial
var bill_tip: Node3D
var voice: AudioStreamPlayer3D
var idle_left := INF
var idle_age := INF
var previous_age := INF
var side := -1.
var angles := Vector2.ZERO
var shift := Vector3.ZERO
var weight := 0.


func bind(visual: MeshInstance3D, fallback_bill: Node3D = null, first_pause := INF) -> void:
 model = visual
 bill_tip = fallback_bill
 idle_left = first_pause
 if model:coat = model.material_override as ShaderMaterial
 if brush==null:brush = Voice.synthesize(BRUSH,3821)
 voice = AudioStreamPlayer3D.new()
 voice.name = "FeatherContact"
 voice.stream = brush
 voice.unit_size = .52
 voice.max_distance = 3.5
 voice.volume_db = -30.
 if AudioServer.get_bus_index(&"Pond Ambience")>=0:voice.bus = &"Pond Ambience"
 var parent: Node3D = model if model else bill_tip
 parent.add_child(voice)


func advance_idle(delta: float, allowed: bool, can_begin: bool) -> void:
 idle_left -= delta
 idle_age += delta
 if not allowed or idle_age>=DURATION:
  idle_age = INF
 if allowed and can_begin and idle_left<=0.:
  idle_age = 0.
  idle_left = 15.6+2.4*side


func sample(delta: float, age: float, neck: Node3D = null, head: Node3D = null) -> void:
 var active := is_finite(age) and age>=0. and age<DURATION and voice.is_visible_in_tree()
 if active and age<previous_age:
  side = -side
 if active:
  # Turn out before lowering the bill. Two short combs draw it across the shoulder.
  var turn := _window(age,.012,.482,1.306,DURATION)
  var reach := _window(age,.15,.526,1.203,1.55)
  var comb := _window(age,.48,.66,.70,.848)+.86*_window(age,.91,1.084,1.138,1.242)
  angles = Vector2(.48*reach+.14*comb,-side*3.32*turn)
  shift = Vector3(side*(.37*reach+.018*comb),-.103*reach+.014*comb,.058*reach-.057*comb)
  weight = maxf(turn,reach)
 else:
  if not is_finite(previous_age) and is_zero_approx(weight):return
  weight = 0.
  angles = Vector2.ZERO
  shift = Vector3.ZERO
  voice.stop()
 if coat:
  coat.set_shader_parameter(&"mallard_preen",Vector3(angles.x,angles.y,weight))
  coat.set_shader_parameter(&"mallard_preen_shift",shift)
 elif neck and head:
  # Keep head and bill articulated when the source mesh is unavailable.
  neck.rotation += Vector3(.58*weight,-side*.68*weight,-side*.68*weight)
  head.rotation += Vector3(-.66*weight,angles.y*.56,0.)
 if active and age-previous_age<=maxf(delta*1.5,.024):
  for contact: float in CONTACTS:
   if age>=contact and previous_age<contact:
    voice.global_position = bill_position()
    voice.pitch_scale = 1.05 if contact==CONTACTS[0] else .92
    voice.play()
 previous_age = age if active else INF


func bill_position() -> Vector3:
 if not model:return bill_tip.global_position
 var tip := BILL-HEAD
 var pitch := Vector2(tip.y,tip.z).rotated(angles.x)
 var yaw := Vector2(tip.x,pitch.y).rotated(angles.y)
 return model.to_global(HEAD+shift+Vector3(yaw.x,pitch.x,yaw.y))


static func _window(age: float, start: float, up: float, down: float, finish: float) -> float:
 return smoothstep(start,up,age)*(1.-smoothstep(down,finish,age))
