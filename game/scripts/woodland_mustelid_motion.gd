extends RefCounted
## Paws and tail roots measured in the original GLBs, whose muzzles face +Z.
const Contact := preload("res://scripts/woodland_canid_gait.gd")
const FootAudio := preload("res://scripts/playable_grazer.gd")
const WALK := Vector4(.25,.75,0.,.50)
const LOPE := Vector4(.0,.075,.52,.58)
const PADDLE := Vector4(0.,.50,.67,.17)
const SWIM_PIVOT := Vector2(0.,.18)
const FITS := {
 "pine-marten":{
  "kind":1,"front":Vector4(.133,.442,-.312,.21),"hind":Vector4(.150,-.165,-.315,.20),
  "tail":Vector2(-.285,.21),"stride":Vector2(.55,.99),"speed":Vector2(1.42,2.51),
  "clearance":.119,"arch":.088,"waterline":.226,"foot_volume":-38.,"foot_pitch":1.20,
 },
 "american-mink":{
  "kind":2,"front":Vector4(.147,.464,-.244,.23),"hind":Vector4(.157,-.191,-.249,.19),
  "tail":Vector2(-.327,.145),"stride":Vector2(.50,.91),"speed":Vector2(1.52,3.02),
  "clearance":.086,"arch":.061,"waterline":.183,"foot_volume":-42.,"foot_pitch":1.33,
  "paddles":Vector4(0.,.50,.50,0.),
 },
 "river-otter":{
  "kind":3,"front":Vector4(.253,.519,-.422,.25),"hind":Vector4(.260,-.074,-.427,.25),
  "tail":Vector2(-.454,.135),"stride":Vector2(.52,.96),"speed":Vector2(1.7,2.92),
  "clearance":.104,"arch":.067,"waterline":.167,"foot_volume":-36.,"foot_pitch":.96,
 },
}

static var paw_sound: AudioStreamWAV
var visual: MeshInstance3D
var coat: ShaderMaterial
var voice: AudioStreamPlayer3D
var fit: Dictionary
var floor_y: float
var mesh_scale: float
var phase := 0.
var effort := 0.
var lope := 0.
var swimming := 0.
var undulation := 0.
var swim_turn := 0.
var last_heading := NAN
var trunk := Vector4.ZERO
var tail := Vector4.ZERO
var trim := Vector2.ZERO
var reach := Vector4.ZERO
var lift := Vector4.ZERO
var landed := -1


func bind(model: MeshInstance3D, source: String) -> void:
 visual = model
 coat = visual.material_override
 fit = FITS[source]
 floor_y = model.mesh.get_aabb().position.y
 mesh_scale = model.basis.x.length()
 coat.set_shader_parameter(&"mustelid_kind",fit.kind)
 coat.set_shader_parameter(&"mustelid_front",fit.front)
 coat.set_shader_parameter(&"mustelid_hind",fit.hind)
 coat.set_shader_parameter(&"mustelid_tail_root",fit.tail.x)
 if paw_sound==null:paw_sound = FootAudio._footfall(false)
 voice = AudioStreamPlayer3D.new()
 voice.name = "PawContact"
 voice.stream = paw_sound
 voice.unit_size = .45
 voice.max_distance = 4.8
 voice.volume_db = fit.foot_volume
 visual.add_child(voice)


# Water is (cycle, paddle effort, depth blend). Negative depth means dry.
func pose(delta: float, distance: float, heading: float, planted: bool, water := Vector3(0.,0.,-1.),
  gesture := Vector2.ZERO) -> void:
 var wet := water.z>=0.
 var speed := distance/(mesh_scale*maxf(delta,.001))
 var target := smoothstep(.018,.68,speed) if planted else clampf(water.y,0.,1.) if wet else 0.
 var fast: Vector2 = fit.speed
 lope = move_toward(lope,smoothstep(fast.x,fast.y,speed) if planted else 0.,delta*4.)
 effort = move_toward(effort,target,delta*8.)
 swimming = move_toward(swimming,float(wet),delta*6.5)
 undulation = move_toward(undulation,water.z*effort if wet and fit.kind==3 else 0.,delta*4.6)
 var turn := angle_difference(last_heading,heading)/maxf(delta,.001) if is_finite(last_heading) else 0.
 swim_turn = move_toward(swim_turn,clampf(turn*.25,-1.,1.),delta*6.)
 last_heading = heading
 var strides: Vector2 = fit.stride
 var length := lerpf(strides.x,strides.y,lope)
 var previous := phase
 var advance := distance/(length*mesh_scale) if planted else 0.
 phase = fposmod(phase+advance,1.)
 var timings := WALK.lerp(LOPE,lope)
 var kicks: Vector4 = fit.get("paddles",PADDLE)
 var duty := lerpf(.68,.52,lope)
 var curl := Vector4.ZERO
 landed = -1
 for foot in 4:
  var pad := Contact.paw(fposmod(phase-timings[foot],1.),duty,length,float(fit.clearance))
  var front := foot<2
  var side := -1. if foot%2==0 else 1.
  var kick := TAU*(water.x-kicks[foot])
  var recovery := maxf(0.,sin(kick))
  var paddle := Vector3(.184*cos(kick),.084+.108*recovery,.43*sin(kick))
  if not front:
   paddle.y *= .74
   paddle.x *= .84
  paddle *= 1.-.30*side*swim_turn
  var fold := .78 if front else .57
  paddle = paddle.lerp(Vector3(-.24,.179,-.43),undulation*fold)
  var moving := pad*effort if planted else Vector3.ZERO
  var sample := moving.lerp(paddle*effort,swimming)
  reach[foot] = sample.x
  lift[foot] = sample.y
  curl[foot] = sample.z
  var next := fposmod(timings[foot]-previous,1.)
  if planted and advance>.001 and next>0. and next<=advance and effort>.32 and swimming<.18:
   landed = foot
 var wave := TAU*water.x
 var run := sin(TAU*phase)
 var arch := float(fit.arch)*lope*effort
 var shoulders := .038*lope*run*effort+.036*undulation*sin(wave)
 var pelvis := -.038*lope*run*effort+.088*undulation*sin(wave-1.13)
 var flex := arch*(.5+.5*cos(TAU*phase))+.055*undulation*sin(wave-.65)
 if fit.kind==1:flex += .10*gesture.y*(1.-swimming)
 trunk = Vector4(shoulders,pelvis,flex,.052*swimming-.210*undulation-.04*gesture.x)
 tail = Vector4(wave,.206*undulation,float(fit.tail.y)*(.34*effort*run-.54*swim_turn),.17*gesture.y)
 if fit.kind==3:
  trim.x = swimming*(.29+.15*undulation)
  trim.y = trim.x*.76*(1.-.50*undulation)
 coat.set_shader_parameter(&"mustelid_reach",reach)
 coat.set_shader_parameter(&"mustelid_lift",lift)
 coat.set_shader_parameter(&"mustelid_curl",curl)
 coat.set_shader_parameter(&"mustelid_trunk",trunk)
 coat.set_shader_parameter(&"mustelid_tail",tail)
 coat.set_shader_parameter(&"mustelid_wet",swimming)
 coat.set_shader_parameter(&"mustelid_trim",trim)


func paw_at(index: int) -> Vector3:
 var foot: Vector4 = fit.front if index<2 else fit.hind
 var side := -1. if index%2==0 else 1.
 return _pose_to_world(Vector3(side*foot.x,floor_y+lift[index],foot.y+.052+reach[index]))


func muzzle_at(tip: Vector3) -> Vector3:
 var head_shift := trunk.w*smoothstep(.44,.83,tip.z)
 return _pose_to_world(tip+Vector3(0,head_shift,0))


func _pose_to_world(point: Vector3) -> Vector3:
 var yz := (Vector2(point.y,point.z)-SWIM_PIVOT).rotated(trim.x)+SWIM_PIVOT
 return visual.to_global(Vector3(point.x,yz.x+trim.y,yz.y))


func footfall() -> void:
 if landed>=0 and visual.is_visible_in_tree():
  voice.global_position = paw_at(landed)
  voice.pitch_scale = float(fit.foot_pitch)*lerpf(.92,1.10,lope)
  voice.play()
