extends RefCounted
## Belted kingfisher markings and landmarks fitted to the local kingfisher mesh.
const SOURCE := "common-kingfisher"
const FISH_TIME := 1.46
const SCAN_TIME := .96
const ENTRY := 1.10
const CONTACTS := Vector2(.25,.47)
const Models := preload("res://scripts/woodland_downloaded_model.gd")
const Forms := preload("res://scripts/woodland_forms.gd")
const Calls := preload("res://scripts/woodland_bird_calls.gd")
const Songs := preload("res://scripts/woodland_hopping_bird_calls.gd")
const PLIP := preload("res://assets/audio/pond_plip.tres")
const BODY := Vector3(0.,.47,.20)
const BILL := Vector3(0.,.593,.934)
const CLAW_Y := -.736
const GRIP_ANCHOR := Vector3(.5,.169,.49)
const RATTLE := Calls.CALLS[SOURCE]
const TAP := {
 "syllables":[[0.,.052,327,633,182]],"harmonics":Vector4(.22,.09,.027,.0),"roughness":.77,
}
static var rattle_stream: AudioStreamWAV
static var perch_tap: AudioStreamWAV

var actor: Node3D
var model: MeshInstance3D
var coat: ShaderMaterial
var head: Node3D
var crest: Node3D
var feet: Array
var folded: Array
var wings: Array[Node3D] = []
var wrists: Array[Node3D] = []
var morsel: MeshInstance3D
var rattle: AudioStreamPlayer3D
var knock: AudioStreamPlayer3D
var splash: AudioStreamPlayer3D
var mouth := Vector3.ZERO
var bow := 0.
var pose := Vector4.ZERO
var phase := 0.
var elapsed := 0.
var foot_step := 0.
var shuffle := 0.
var spread := 0.
var feeding := false
var contact := false
var prior_meal := -1.
var dive_caught := false
var call_age := INF
var contact_age := INF
var next_call := 0.


static func voice() -> AudioStreamWAV:
 if rattle_stream==null:rattle_stream = Calls.synthesize(RATTLE,714)
 return rattle_stream


func bind(rig: Dictionary, female: bool) -> void:
 actor = rig.node
 head = rig.head
 crest = rig.crest
 feet = rig.feet
 folded = rig.wings
 model = Models.add(actor,SOURCE,.390,Models.SOURCE_FORWARD,GRIP_ANCHOR,Models.BODY)
 if model:
  for child: Node3D in actor.get_children():
   if child!=model:child.hide()
  _fit_coat(female)
 for side in [-1.,1.]:
  _wing(side)
 _make_fish()
 if perch_tap==null:perch_tap = Calls.synthesize(TAP,314)
 knock = _voice_node(&"BillTap",perch_tap,-30.,3.6)
 rattle = _voice_node(&"KingfisherRattle",voice(),-20.,18.)
 splash = _voice_node(&"DiveSplash",PLIP,-25.,8.0)
 sample(0.,0.,Vector4.ZERO,0.,-1.,false,0.)


func bind_perch(mesh: MeshInstance3D) -> void:
 model = mesh
 actor = mesh.get_parent_node_3d()
 _fit_coat(false)


func _fit_coat(female: bool) -> void:
 coat = model.material_override as ShaderMaterial
 coat.set_shader_parameter(&"kingfisher",2 if female else 1)
 var tuft := Forms.start()
 for plume in 8:
  var band := float(plume)/7.
  var x := .104*sin(band*TAU)
  var start := Vector3(x,.30+.043*sin(band*PI),-.29+band*.31)
  var tip := start+Vector3(x*.40,.165+.070*cos(plume*2.77),-.19-.13*band)
  Forms.leaflet(tuft,start,tip,Vector3.RIGHT,.057,.024,Color("#394b5b").lightened(.042*sin(plume*1.6)))
 crest = _mesh(model,tuft,"FittedCrest",BODY)
 crest.rotation = Vector3.ZERO
 (crest as MeshInstance3D).material_override.albedo_color = Color(.61,.66,.71)


func _wing(side: float) -> void:
 var shoulder := Node3D.new()
 var wrist := Node3D.new()
 wings.append(shoulder)
 wrists.append(wrist)
 shoulder.name = "KingfisherShoulder"
 wrist.name = "KingfisherWrist"
 actor.add_child(shoulder)
 shoulder.add_child(wrist)
 shoulder.position = model.transform*Vector3(-side*.268,.14,-.015) if model else Vector3(side*.048,.141,.002)
 wrist.position.x = side*.100
 var blue := Color("#506578")
 var covert := Forms.start()
 Forms.triangle(covert,Vector3(-side*.015,0.,-.02),Vector3(side*.103,.006,-.024),Vector3(side*.106,-.006,.058),blue)
 Forms.triangle(covert,Vector3(-side*.015,0.,-.02),Vector3(side*.106,-.006,.058),Vector3(side*.007,-.009,.063),blue)
 for i in 6:
  var length := float(i)/5.
  var x := side*.098*length
  Forms.leaflet(covert,Vector3(x,.001,-.014),Vector3(x+side*.025,-.006,.070-.009*length),
   Vector3.RIGHT,.0155,.007,blue.darkened(.12*length))
 var coverts := _mesh(shoulder,covert,"CovertsAndSecondaries",Vector3.ZERO)
 coverts.material_override.albedo_color = Color(.63,.67,.72)
 var primary := Forms.start()
 Forms.triangle(primary,Vector3(-side*.018,0.,-.025),Vector3(side*.104,-.012,.005),Vector3(side*.038,-.008,.060),blue)
 for i in 8:
  var u := i/7.
  Forms.leaflet(primary,Vector3(side*(-.008+.063*u),0.,-.019+.018*u),
   Vector3(side*(.024+.119*u),-.012,.069-.035*u),Vector3(.44,0.,-side*.87),
   .0145-.004*u,.005,blue.darkened(.20+.16*u))
 var feathers := _mesh(wrist,primary,"Primaries",Vector3.ZERO)
 feathers.material_override.albedo_color = Color(.63,.67,.72)


func _make_fish() -> void:
 var tool := Forms.start()
 var silver := Color("#7f948b")
 Forms.tube(tool,PackedVector3Array([Vector3(-.048,0.,0.),Vector3(-.038,.002,0.),Vector3(-.012,0.,0.),
  Vector3(.028,0.,0.),Vector3(.047,0.,0.)]),PackedFloat32Array([.0004,.010,.013,.008,.002]),
  silver,9,.59,0.)
 Forms.leaflet(tool,Vector3(.038,0.,0.),Vector3(.068,.013,0.),Vector3.UP,.010,.001,Color("#7c8d84"))
 Forms.leaflet(tool,Vector3(.038,0.,0.),Vector3(.068,-.014,.001),Vector3.UP,.009,.001,Color("#7c8d84"))
 morsel = _mesh(actor,tool,"KingfisherMinnow",Vector3.ZERO)
 morsel.hide()


func _voice_node(label: StringName, stream: AudioStream, gain: float, reach: float) -> AudioStreamPlayer3D:
 var emitter := AudioStreamPlayer3D.new()
 emitter.name = label
 emitter.stream = stream
 emitter.volume_db = gain
 emitter.max_distance = reach
 emitter.unit_size = .55
 actor.add_child(emitter)
 return emitter


func _mesh(parent: Node3D, tool: SurfaceTool, label: StringName, at: Vector3) -> MeshInstance3D:
 var mesh := MeshInstance3D.new()
 var mat := StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo = true
 mat.vertex_color_is_srgb = true
 mat.cull_mode = BaseMaterial3D.CULL_DISABLED
 mat.roughness = .91
 mat.metallic_specular = .19
 mesh.material_override = mat
 mesh.mesh = Forms.finish(tool)
 mesh.name = label
 parent.add_child(mesh)
 mesh.position = at
 return mesh


func inspect_perch(clock: float, cue: float, wary: float) -> void:
 var scan := sin(clock*1.88)+.37*sin(clock*5.5)
 _head(Vector4(.10+.086*sin(clock*2.71)-.09*cue,.36*scan+.57*wary,
  .21+maxf(.52*cue,absf(wary)),.26*cue))


func _head(face: Vector4) -> void:
 pose = face
 if model:
  coat.set_shader_parameter(&"kingfisher_head",face)
  coat.set_shader_parameter(&"kingfisher_bow",bow)
  crest.rotation = Vector3(face.x-.16*face.z,-face.y,-.09*face.z)
  crest.position.y = BODY.y-bow
  var tip := (Vector2(BILL.y,BILL.z)-Vector2(BODY.y,BODY.z)).rotated(face.x)
  var turn := Vector2(0.,tip.y).rotated(face.y)
  mouth = model.transform*Vector3(turn.x,tip.x+BODY.y-bow,turn.y+BODY.z)
 else:
  head.rotation = Vector3(-face.x,-face.y,0.)
  crest.rotation.x = -.17*face.z
  mouth = head.transform*Vector3(0.,-.022,-.247)


# Flight components are effort, visible wing span, plunge tuck and landing flare.
func sample(delta: float, clock: float, flight: Vector4, lookout: float, meal: float,
  carrying: bool, cue: float, flat_ground := false, stride := 0.) -> void:
 phase = fposmod(phase+TAU*delta*lerpf(5.5,8.6,flight.x),TAU)
 spread = move_toward(spread,flight.y,delta*10.) if delta>0. else flight.y
 if not model:
  for wing: Node3D in folded:wing.visible = spread<.035
 for index in wings.size():
  var side := -1. if index==0 else 1.
  var wing := wings[index]
  wing.visible = spread>.035
  wing.scale = Vector3.ONE*maxf(.001,spread)
  wing.rotation = Vector3(.18*flight.w,-side*(.23+.79*flight.z),
   side*(.068+.78*flight.x*sin(phase)+.31*flight.w))
  wrists[index].rotation = Vector3(0.,-side*(.15+.25*flight.z),side*.36*flight.x*sin(phase-.67))
 var hit := maxf(_pulse(meal,CONTACTS.x,.15,.095),_pulse(meal,CONTACTS.y,.11,.105))
 var swallow := _pulse(meal,.93,.26,.25)
 var gaze := .13*sin(clock*2.19)+lookout*(.31+.23*sin(clock*9.1))
 var tuck := maxf(flight.z,spread*(1.-flight.w))
 foot_step = fposmod(foot_step+TAU*delta*minf(6.5,8.*stride),TAU)
 var scuttle := stride*(1.-maxf(hit,spread))
 shuffle = .013*scuttle*absf(sin(foot_step))
 bow = .36*hit
 _head(Vector4(.06+.10*lookout+1.35*hit-.54*swallow-.12*cue+.22*flight.z-.29*spread,
  gaze*(1.-maxf(hit,spread)),.18+.72*maxf(lookout,cue),.23*cue+.16*swallow))
 if coat:
  coat.set_shader_parameter(&"kingfisher_flight",Vector3(tuck,flight.w,float(flat_ground)*(1.-spread)))
  coat.set_shader_parameter(&"kingfisher_step",Vector2(.117*scuttle*cos(foot_step),.052*scuttle*sin(foot_step)))
 else:
  for index in feet.size():
   feet[index].rotation.x = .79*tuck-.16*flight.w+signf(.5-index)*.48*scuttle*cos(foot_step)
 feeding = meal>=0. and meal<FISH_TIME
 morsel.visible = carrying or feeding and meal<1.19
 morsel.position = mouth+Vector3(0.,-.007,.004+.042*smoothstep(.91,1.18,meal))
 morsel.rotation = Vector3(.16*sin(clock*21.)*(1.-swallow),1.52*swallow,-.72*hit+swallow*.4)
 morsel.scale = Vector3.ONE*(1.-.89*smoothstep(.99,1.2,meal))
 contact = feeding and (_crossed(meal,CONTACTS.x) or _crossed(meal,CONTACTS.y))
 if contact and actor.is_visible_in_tree():
  knock.position = morsel.position
  knock.play()
 prior_meal = meal


func resident(delta: float, now: float, flight_age: float, strike: Vector3,
  alarm: bool, awake: bool) -> void:
 call_age += delta
 contact_age += delta
 if alarm and delta>0. and now>=next_call and actor.is_visible_in_tree():
  next_call = now+5.
  call_age = 0.
  rattle.position = mouth
  rattle.play()
 if delta>0. and flight_age>=ENTRY and flight_age<ENTRY+.14 and contact_age>2.0:
  contact_age = 0.
  splash.global_position = strike+Vector3.UP*.095
  splash.play()
 var reef := smoothstep(.75,1.0,flight_age)*(1.-smoothstep(1.22,1.49,flight_age))
 var open := smoothstep(.0,.19,flight_age)*(1.-smoothstep(3.47,3.74,flight_age))*(1.-reef)
 var flare := smoothstep(3.16,3.69,flight_age)*(1.-smoothstep(3.74,3.86,flight_age))
 dive_caught = flight_age>=1.34 and flight_age<3.74
 var meal := flight_age-3.74 if flight_age>=3.74 else -1.
 var watch := .27*(1.-float(awake))
 var cue := Songs.note_accent(RATTLE.syllables,call_age)
 sample(delta,now,Vector4(open*(.82-.38*flare),open,reef,flare),
  watch,meal,dive_caught,cue)
 if model and awake:rattle.position = mouth


func _crossed(age: float, mark: float) -> bool:
 return prior_meal>=0. and prior_meal<mark and age>=mark and age-mark<.10


static func _pulse(age: float, center: float, approach: float, retreat: float) -> float:
 return smoothstep(center-approach,center,age)*(1.-smoothstep(center+.012,center+retreat,age))
