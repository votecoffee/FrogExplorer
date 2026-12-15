extends RefCounted
## Ground contacts measured in the original crow and jay meshes.
const CROW := "black-crow"
const JAY := "blue-jay"
const Feet := preload("res://scripts/woodland_canid_gait.gd")
const Audio := preload("res://scripts/playable_grazer.gd")
const Feeding := preload("res://scripts/woodland_feeding.gd")
const FITS := {
 CROW: {
  "kind":1,"sole":Vector3(.177,-.813,.133),"ankle":Vector2(-.728,.064),
  "knee":Vector2(-.489,-.061),"hip":Vector2(-.477,.025),
  "neck":Vector4(.432,.347,.145,.592),"bill":Vector4(.606,.643,.669,.949),
  "tip":Vector3(0.,.613,.947),"crest":Vector4(.66,.43,.72,.85),
  "tail":Vector2(-.351,-.398),"stride":Vector2(.91,1.22),"tone":.94,
 },
 JAY: {
  "kind":2,"sole":Vector3(.158,-.673,.331),"ankle":Vector2(-.579,.261),
  "knee":Vector2(-.461,.165),"hip":Vector2(-.422,.144),
  "neck":Vector4(.424,.392,.204,.554),"bill":Vector4(.557,.606,.669,.905),
  "tip":Vector3(0.,.535,.902),"crest":Vector4(.734,.256,.71,.923),
  "tail":Vector2(-.353,-.378),"stride":Vector2(.90,1.21),"tone":1.19,
 },
}

static var leaf: AudioStreamWAV
var source: String
var visual: MeshInstance3D
var coat: ShaderMaterial
var fit: Dictionary
var bind_pose: Transform3D
var voice: AudioStreamPlayer3D
var nut: Node3D
var clock := 0.
var phase := 0.
var effort := 0.
var air := 0.
var heave := 0.
var contact := -1
var was_hopping := false
var landed := false
var left := Vector3.ZERO
var right := Vector3.ZERO
var head := Vector4.ZERO
var bill := Vector3.ZERO
var crest := 0.
var gape := 0.


func bind(model: MeshInstance3D, id: String) -> void:
 source = id
 visual = model
 coat = model.material_override as ShaderMaterial
 fit = FITS[id]
 bind_pose = model.transform
 coat.set_shader_parameter(&"corvid_kind",fit.kind)
 coat.set_shader_parameter(&"corvid_sole",fit.sole)
 coat.set_shader_parameter(&"corvid_ankle",fit.ankle)
 coat.set_shader_parameter(&"corvid_knee",fit.knee)
 coat.set_shader_parameter(&"corvid_hip",fit.hip)
 coat.set_shader_parameter(&"corvid_neck",fit.neck)
 coat.set_shader_parameter(&"corvid_bill",fit.bill)
 coat.set_shader_parameter(&"corvid_crest",fit.crest)
 coat.set_shader_parameter(&"corvid_tail",fit.tail)
 if leaf==null:leaf = Audio._footfall(false)
 voice = AudioStreamPlayer3D.new()
 voice.name = "CorvidFootfall"
 voice.stream = leaf
 voice.max_distance = 5.8
 voice.unit_size = .64
 voice.volume_db = -29. if source==CROW else -32.
 voice.pitch_scale = fit.tone
 visual.add_child(voice)
 if source==JAY:
  nut = Node3D.new()
  nut.name = "AcornAtPeck"
  Feeding._acorn(nut)
  nut.scale = Vector3.ONE*.85
  visual.add_child(nut)
  var peak := _bill_at(Vector4(.295,0.,.122,.995))
  var sole: Vector3 = fit.sole
  nut.position = Vector3(peak.x,sole.y+.055,peak.z)
  nut.hide()
 sample(0.,0.,false,false,0.,0.,0.,0.)


func footing() -> Vector3:
 var sole: Vector3 = fit.sole
 return bind_pose*Vector3(0.,sole.y,sole.z)


func sample(delta: float, distance: float, flight: bool, real_hop: bool, hop_phase: float,
  feed: float, display: float, cue: float, wary := 0., simulated := false, show_food := false) -> void:
 clock += delta
 var jay := source==JAY
 var unit := bind_pose.basis.x.length()
 var speed := distance/maxf(.001,delta*unit)
 var step_size: Vector2 = fit.stride
 var length := lerpf(step_size.x,step_size.y,smoothstep(1.35,3.8,speed))
 var advance := minf(.67,distance/(length*unit)) if not flight and not real_hop else 0.
 if jay:advance = minf(advance,4.55*delta)
 var previous := phase
 phase = fposmod(phase+advance,1.)
 effort = move_toward(effort,smoothstep(.018,.56,speed) if not flight and not real_hop else 0.,delta*9.3)
 var moving := effort
 air = move_toward(air,float(flight),delta*8.)
 landed = was_hopping and not real_hop and not flight
 was_hopping = real_hop
 contact = -1
 var bound := smoothstep(.22,.47,phase)*(1.-smoothstep(.59,1.,phase)) if simulated and jay else 0.
 var takeoff := smoothstep(.03,.33,hop_phase)*(1.-smoothstep(.56,.95,hop_phase)) if real_hop else 0.
 var spring := maxf(bound*moving,takeoff)
 heave = .231*bound*moving
 var step_phase := fposmod(phase*2.,1.)
 var still := 1.-smoothstep(.26,.64,speed)
 var peck := feed*still*(1.-air)
 for side in 2:
  var landing_phase := .5*float(side)
  var next := fposmod(landing_phase-previous,1.)
  var path := Feet.paw(fposmod(phase-landing_phase,1.),.63,length,.139)*moving
  if jay:
   path = Vector3(-.142*spring+.046*maxf(0.,1.-hop_phase)*takeoff,.141*spring,.51*spring)
  elif real_hop:
   path = Vector3(-.177*takeoff,.139*takeoff,.42*takeoff)
  elif advance>.00001 and next>.00001 and next<=advance and moving>.54:
   contact = side
  var tuck := Vector3(-.193,.277,.67) if jay else Vector3(-.278,.289,.52)
  path = path.lerp(tuck,air)
  if side==0:left = path
  else:right = path
 if landed or (jay and simulated and moving>.52 and phase<previous):contact = 1
 var gaze := .085*sin(clock*2.3)*(1.-absf(wary))+.38*wary
 if jay:gaze += .35*display*sin(clock*5.9)
 var bob := Feet.paw(step_phase,.64,.23,.0).x*moving if not jay else .038*spring
 var lean := (.995 if jay else .967)*peck-.065*cue
 head = Vector4(.295*peck-.182*cue-.44*air+.022*sin(clock*3.1),bob-.03*cue,gaze*(1.-peck)+.122*peck*float(jay),lean)
 crest = lerpf(-.42,.28,maxf(display,maxf(.91*absf(wary),.84*cue))) if jay else 0.
 gape = cue*(.255 if jay else .29)+peck*.085-.19*float(jay)*(1.-cue)
 var tail := (.40 if jay else .026)*(1.-air)-.082*spring
 coat.set_shader_parameter(&"corvid_head",head)
 coat.set_shader_parameter(&"corvid_left",left)
 coat.set_shader_parameter(&"corvid_right",right)
 coat.set_shader_parameter(&"corvid_action",Vector3(gape,crest,tail))
 bill = _bill_at(head)
 if nut:nut.visible = show_food and still>.64 and air<.1
 if contact>=0 and visual.is_visible_in_tree():
  var sole: Vector3 = fit.sole
  var path := left if contact==0 else right
  voice.position = Vector3(sole.x*(-1. if contact==0 else 1.),sole.y+path.y,sole.z+path.x)
  voice.play()


func _bill_at(pose: Vector4) -> Vector3:
 var neck: Vector4 = fit.neck
 var pivot := Vector2(neck.x,neck.y)
 var hip: Vector2 = fit.hip
 var tip: Vector3 = fit.tip
 var beak := (Vector2(tip.y,tip.z)-pivot).rotated(pose.x)+pivot+Vector2(0.,pose.y)
 var turn := Vector2(0.,beak.y-neck.y).rotated(pose.z)
 beak = (Vector2(beak.x,turn.y+neck.y)-hip).rotated(pose.w)+hip
 return Vector3(turn.x,beak.x,beak.y)
