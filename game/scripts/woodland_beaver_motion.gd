extends RefCounted
## Positions measured on the original, cleaned model. +Z faces the incisors.
const SOURCE := "north-american-beaver"
const HIP := Vector2(-.44,-.30)
const NECK := Vector2(.48,.46)
const TAIL_ROOT := Vector2(-.52,-.425)
const TAIL_TIP := Vector3(0.,-.616,-1.231)
const BITE_POINT := Vector3(0.,.446,.889)
const GRIP := Vector3(0.,.065,.627)
const HIND_TIP := Vector3(.428,-.613,.337)
const SPLASH := preload("res://assets/audio/pond_splash.tres")
const Gait := preload("res://scripts/woodland_canid_gait.gd")
const Feeding := preload("res://scripts/woodland_feeding.gd")
const Forms := preload("res://scripts/woodland_forms.gd")
const GroundSound := preload("res://scripts/playable_grazer.gd")
const SLAP_TIME := .382

static var leaf: AudioStreamWAV
static var tooth_pair: ArrayMesh
var model: MeshInstance3D
var coat: ShaderMaterial
var branch: Node3D
var incisors: MeshInstance3D
var splash: AudioStreamPlayer3D
var steps: AudioStreamPlayer3D
var mesh_scale: float
var floor_y: float
var clock := 0.
var water := 0.
var pace := 0.
var phase := 0.
var chew := 0.
var bite := -1
var contact := -1
var last_slap_age := -1.
var splashed := false
var body := Vector4.ZERO
var tail := Vector2.ZERO
var grip := Vector3.ZERO
var fore := PackedVector3Array([Vector3.ZERO,Vector3.ZERO])
var hind := PackedVector3Array([Vector3.ZERO,Vector3.ZERO])


func bind(visual: MeshInstance3D) -> void:
 model = visual
 coat = model.material_override as ShaderMaterial
 mesh_scale = model.basis.x.length()
 floor_y = model.mesh.get_aabb().position.y
 coat.set_shader_parameter(&"beaver_fit",true)
 if tooth_pair==null:tooth_pair = _incisor_mesh()
 incisors = MeshInstance3D.new()
 incisors.name = "UpperIncisors"
 incisors.mesh = tooth_pair
 model.add_child(incisors)
 branch = Node3D.new()
 branch.name = "HeldBranch"
 model.add_child(branch)
 var bark := Color("#6c4e36")
 Feeding._twig(branch,Vector3(.023,-.26,-.016),Vector3.UP*.455,.034,bark)
 Feeding._twig(branch,Vector3.UP*.087,Vector3(-.137,.217,-.045),.015,bark)
 Feeding._twig(branch,Vector3.UP*.171,Vector3(.148,.247,.035),.012,bark)
 Feeding._twig(branch,Vector3.UP*.429,Vector3.UP*.46,.027,Color("#bda071"))
 branch.hide()
 splash = AudioStreamPlayer3D.new()
 splash.name = "TailSlap"
 splash.stream = SPLASH
 splash.pitch_scale = .89
 splash.volume_db = -14.
 splash.max_distance = 17.
 splash.unit_size = 1.1
 model.add_child(splash)
 if leaf==null:leaf = GroundSound._footfall(false)
 steps = AudioStreamPlayer3D.new()
 steps.name = "BeaverFootfall"
 steps.stream = leaf
 steps.pitch_scale = .97
 steps.volume_db = -32.
 steps.unit_size = .45
 steps.max_distance = 5.2
 model.add_child(steps)
 sample(0.,0.,false,Vector3.ZERO,0.)


func sample(delta: float, distance: float, swimming: bool, stroke: Vector3, meal: float,
  slap_age := -1., call := -1., dive := 0., wary := 0.) -> void:
 clock += delta
 water = move_toward(water,float(swimming),delta*3.8)
 var speed := distance/(mesh_scale*maxf(.001,delta))
 pace = move_toward(pace,smoothstep(.04,.66,speed)*(1.-water),delta*8.)
 var previous := phase
 const STRIDE := .68
 var advance := minf(distance/(mesh_scale*STRIDE),.64)*(1.-water)
 phase = fposmod(phase+advance,1.)
 chew = move_toward(chew,meal*(1.-pace)*(1.-water),delta*7.5)
 var grain := clock*4.95
 var regrip := smoothstep(.62,1.,fposmod(grain*.5,1.))
 var jaw := (.5-.5*cos(grain*TAU))*chew if call<0. else call*chew
 var strength := clampf(stroke.y,0.,1.)*water
 var swim_pitch := .715+.10*clampf(dive,-1.,1.)
 var crouch := lerpf(.39*pace,swim_pitch,water)
 body = Vector4(crouch,-.521*water-.084*wary+.086*chew,
  (.108+.045*clampf(dive,-1.,1.))*water, jaw)
 var settle := lerpf(.78,.435,water)
 var slap := smoothstep(.02,.267,slap_age)*(1.-smoothstep(.298,settle,slap_age))
 var steer := sin(stroke.x*TAU)*strength
 tail = Vector2(lerpf(.17,.265,water)+lerpf(.32,.94,water)*slap+.032*steer,.19*steer)
 grip = GRIP+Vector3(.032*(2.*regrip-1.),.034*jaw,.026*chew)
 contact = -1
 for side in 2:
  var offset := .5*side
  var paw := Gait.paw(fposmod(phase-offset,1.),.70,STRIDE,.083)*pace
  var reach := Gait.paw(fposmod(phase-offset-.25,1.),.68,STRIDE,.098)*pace
  var cycle := TAU*(stroke.x-offset)
  var kick := Vector3((-.088 if side==0 else .088)*maxf(0.,cos(cycle)),
   -.06-.114*sin(cycle),-.155+.214*cos(cycle))*strength
  fore[side] = Vector3(.01*(1.-2.*float(side))*chew,-.238*pace+reach.y+.033*jaw,.74*reach.x+.027*chew)
  fore[side] = fore[side].lerp(Vector3(0.,.047,-.151)*water,water)
  hind[side] = Vector3.ZERO.lerp(Vector3(0.,paw.y,paw.x),1.-water)+kick
  var gap := fposmod(offset-previous,1.)
  if pace>.57 and advance>.00001 and gap>.00001 and gap<=advance and water<.08:
   contact = side
 coat.set_shader_parameter(&"beaver_body",body)
 coat.set_shader_parameter(&"beaver_tail",tail)
 coat.set_shader_parameter(&"beaver_water",water)
 coat.set_shader_parameter(&"beaver_fore_l",fore[0])
 coat.set_shader_parameter(&"beaver_fore_r",fore[1])
 coat.set_shader_parameter(&"beaver_hind_l",hind[0])
 coat.set_shader_parameter(&"beaver_hind_r",hind[1])
 incisors.transform = _head_transform()

 branch.visible = chew>.17
 if branch.visible:
  var reach := mouth()-grip
  var length := reach.length()
  var axis := reach/maxf(.01,length)
  branch.position = grip
  branch.basis = Basis(Quaternion(Vector3.UP,axis)).rotated(axis,1.21*regrip).scaled_local(Vector3(1.,length/.46,1.))
 bite = floori(grain)
 splashed = water>.60 and last_slap_age>=0. and last_slap_age<SLAP_TIME and slap_age>=SLAP_TIME
 if splashed and model.is_visible_in_tree():
  splash.position = _tail_point()
  splash.play()
 last_slap_age = slap_age
 if contact>=0 and model.is_visible_in_tree():
  steps.position = paw_point(contact)
  steps.play()


func mouth() -> Vector3:
 return incisors.transform*BITE_POINT


func _head_transform() -> Transform3D:
 var neck_hinge := Vector3(0.,NECK.x,NECK.y)
 var body_hinge := Vector3(0.,HIP.x,HIP.y)
 var neck_turn := Basis(Vector3.RIGHT,body.y)
 var body_turn := Basis(Vector3.RIGHT,body.x)
 var shift := body_hinge+body_turn*(neck_hinge-neck_turn*neck_hinge-body_hinge)+Vector3.UP*body.z
 return Transform3D(body_turn*neck_turn,shift)


# Extend the two small orange tooth faces visible near the modeled upper lip.
static func _incisor_mesh() -> ArrayMesh:
 var surface := Forms.start()
 for side: float in [-1.,1.]:
  var root := Vector3(.023*side,.524,.870)
  Forms.tube(surface,PackedVector3Array([root,root+Vector3(0.,-.028,.010),
   root+Vector3(0.,-.073,.022),root+Vector3(0.,-.085,.022),root+Vector3(0.,-.087,.021)]),
   PackedFloat32Array([.009,.0155,.0155,.011,0.]),Color("#e39448"),8,1.12,.0)
 var mesh := Forms.finish(surface)
 var enamel := StandardMaterial3D.new()
 enamel.vertex_color_use_as_albedo = true
 enamel.vertex_color_is_srgb = true
 enamel.roughness = .38
 mesh.surface_set_material(0,enamel)
 return mesh


func paw_point(side: int) -> Vector3:
 var tip := Vector3(HIND_TIP.x*(-1. if side==0 else 1.),HIND_TIP.y,HIND_TIP.z)
 return tip.lerp(_rotate(tip,HIP,body.x),water)+hind[side]


func paddle_tips() -> PackedVector3Array:
 return PackedVector3Array([model.to_global(paw_point(0)),model.to_global(paw_point(1))])


func _tail_point() -> Vector3:
 var tip := _rotate(TAIL_TIP,TAIL_ROOT,tail.x)
 var yaw := Vector2(tip.x,tip.z-TAIL_ROOT.y).rotated(tail.y)
 return Vector3(yaw.x,tip.y,yaw.y+TAIL_ROOT.y)


static func _rotate(point: Vector3, pivot: Vector2, angle: float) -> Vector3:
 var plane := (Vector2(point.y,point.z)-pivot).rotated(angle)+pivot
 return Vector3(point.x,plane.x,plane.y)
