extends RefCounted

const Sounds := preload("res://scripts/woodland_insect_sounds.gd")
const Feeding := preload("res://scripts/woodland_feeding.gd")
const Gait := preload("res://scripts/woodland_arthropod_gait.gd")

const WEEVIL := "acorn-weevil"
const APHID := "aphid"
const WEEVIL_MEAL := 1.25
const APHID_MEAL := 1.14
const SHELL_CONTACTS := Vector2(.36,.68)
const SAP_CONTACT := .33
const WEEVIL_HINGE := Vector2(.113,.438)
const APHID_HINGE := Vector2(.063,.565)
const ROSTRUM := Vector3(0.,-.448,.880)
const LABIUM := Vector3(0.,.050,.805)
const KICK_TIME := .151

var visual: MeshInstance3D
var coat: ShaderMaterial
var gait: Gait
var voice: Sounds
var acorn: Node3D
var stylet: MeshInstance3D
var weevil := false
var resident := false
var startled := false
var kick_side := -1.
var kick_age := INF
var clock := 0.
var meal_clock := 0.
var prior_meal := -1.
var floor_y := 0.
var posture := Vector4.ZERO
var probe := 0.
var kick := 0.
var stylet_depth := 0.
var mouth := Vector3.ZERO
var contact_at := Vector3.ZERO
var contact := false


func bind(model: MeshInstance3D, legs: Gait, emitter: Sounds = null) -> void:
 visual = model
 gait = legs
 coat = legs.coat
 weevil = legs.source==WEEVIL
 floor_y = visual.mesh.get_aabb().position.y
 resident = is_instance_valid(emitter)
 voice = emitter
 if not resident:
  voice = Sounds.new()
  voice.name = "PlantSurfaceContact"
  voice.configure(legs.source,hash(legs.source))
  voice.full_volume = -32. if weevil else -41.
  voice.max_distance = 2.3
  voice.unit_size = .23
  visual.add_child(voice)
 if weevil:
  acorn = Node3D.new()
  acorn.name = "DrillingAcorn"
  visual.add_child(acorn)
  Feeding._acorn(acorn)
  acorn.scale = Vector3.ONE*3.58
  acorn.rotation.y = PI
  acorn.position = _mouth(ROSTRUM,WEEVIL_HINGE,-.348,0.)+Vector3(0.,0.,.331)
  acorn.position.y = floor_y+.226
  acorn.hide()
 else:
  var probe_mesh := CylinderMesh.new()
  probe_mesh.height = 1.
  probe_mesh.bottom_radius = .006
  probe_mesh.top_radius = .018
  probe_mesh.radial_segments = 6
  stylet = Feeding._part(visual,probe_mesh,Color("#655542"))
  stylet.name = "SapStylet"
  stylet.hide()


func sample(delta: float, travel: float, planted: bool, meal_age: float, display: float,
  cue_age: float, resting := false, wary := false, near_side := 0.) -> void:
 clock += delta
 var still := planted and travel<delta*gait.stride_meters*.51
 var audible := planted and visual.is_visible_in_tree()
 var dining := still and not wary and (resting if resident else meal_age>=0.)
 var prior := meal_clock if resident else prior_meal
 meal_clock = fposmod(meal_clock+delta,1.28) if dining else 0.
 var time := meal_clock if resident else meal_age
 prior_meal = meal_age if dining else -1.
 contact = false
 if weevil:
  _weevil(delta,travel,planted,time,prior,display,cue_age,dining,audible,wary)
 else:
  _aphid(delta,travel,planted,time,prior,display,cue_age,dining,audible,wary,near_side)


func _weevil(delta: float, travel: float, planted: bool, time: float, prior: float, display: float,
  cue_age: float, dining: bool, audible: bool, wary: bool) -> void:
 var align := smoothstep(0.,.217,time)*(1.-smoothstep(.93,WEEVIL_MEAL,time)) if dining else 0.
 var scrape := maxf(_pulse(time,SHELL_CONTACTS.x,.105,.145),_pulse(time,SHELL_CONTACTS.y,.112,.165)) if dining else 0.
 probe = scrape
 var pitch := (-.525+.172*scrape)*align
 var yaw := (.11*sin(clock*8.7))*display*(1.-align)+.034*align*sin(time*25.)
 posture = Vector4(pitch,yaw,scrape,align)
 coat.set_shader_parameter(&"plant_feeder_pose",posture)
 coat.set_shader_parameter(&"weevil_probe",scrape)
 var step_hit := gait.advance(delta,travel,planted,clock,align,display,cue_age)
 contact = dining and (_crossed(prior,time,SHELL_CONTACTS.x) or _crossed(prior,time,SHELL_CONTACTS.y))
 mouth = _mouth(ROSTRUM,WEEVIL_HINGE,pitch,yaw)
 acorn.visible = dining and time>.035 and time<WEEVIL_MEAL-.035
 if contact:contact_at = mouth
 elif step_hit:
  var foot := 4 if gait.contact%2 else 0
  var toe: Vector3 = gait.fit.legs[0][2]
  contact_at = Vector3(toe.x*(1. if foot else -1.),toe.y,toe.z+gait.reach[foot])
 if contact or step_hit:voice.global_position = visual.to_global(contact_at)
 voice.pitch_scale = .87 if dining else 1.25
 voice.advance_event(delta,audible and not wary and not is_finite(cue_age),
  contact or (step_hit and not dining),1.0 if dining else .31)


func _aphid(delta: float, travel: float, planted: bool, time: float, prior: float, display: float,
  cue_age: float, dining: bool, audible: bool, wary: bool, near_side: float) -> void:
 var first := near_side!=0. and not startled and audible
 if first:
  kick_age = 0.
  kick_side = near_side
 elif resident:
  kick_age += delta
 else:
  kick_age = cue_age
 startled = wary and (near_side!=0. or startled)
 var pulse := _pulse(kick_age,.055,.057,.096) if is_finite(kick_age) else 0.
 var extension := (.82+.18*sin(time*17.))*smoothstep(.08,SAP_CONTACT,time)   *(1.-smoothstep(.87,APHID_MEAL,time)) if dining else 0.
 var pitch := .227*extension
 var yaw := .087*sin(clock*5.9)*display*(1.-extension)
 kick = kick_side*maxf(pulse,.51*display*(1.-gait.moving))
 stylet_depth = extension
 posture = Vector4(pitch,yaw,extension,kick)
 coat.set_shader_parameter(&"plant_feeder_pose",posture)
 coat.set_shader_parameter(&"aphid_kick",kick)
 gait.advance(delta,travel,planted,clock,extension,display)
 if not is_zero_approx(kick):
  var leg := 6 if kick>0. else 2
  gait.lift[leg] += .34*absf(kick)
  gait.reach[leg] -= .147*absf(kick)
  coat.set_shader_parameter(&"arthropod_lift",gait.lift)
  coat.set_shader_parameter(&"arthropod_reach",gait.reach)
 mouth = _mouth(LABIUM,APHID_HINGE,pitch,yaw)
 var leaf := Vector3(mouth.x,floor_y+.024,mouth.z+.084)
 var end := mouth.lerp(leaf,extension)
 var axis := end-mouth
 stylet.visible = extension>.055
 if stylet.visible:
  stylet.position = (mouth+end)*.5
  stylet.basis = Basis(Quaternion(Vector3.UP,axis.normalized())).scaled_local(Vector3(1.,axis.length(),1.))
 contact = first or (not resident and dining and _crossed(prior,time,SAP_CONTACT))
 if contact:
  contact_at = Vector3(.435*kick_side,floor_y+.018,-.418) if first else leaf
  voice.global_position = visual.to_global(contact_at)
 voice.pitch_scale = 1. if resident else .88
 voice.advance_event(delta,audible and (wary if resident else dining),contact,1.0 if resident else .46)


static func _mouth(tip: Vector3, hinge: Vector2, pitch: float, yaw: float) -> Vector3:
 var nod := (Vector2(tip.y,tip.z)-hinge).rotated(pitch)+hinge
 var turn := Vector2(tip.x,nod.y-hinge.y).rotated(yaw)
 return Vector3(turn.x,nod.x,turn.y+hinge.y)


static func _pulse(age: float, peak: float, rise: float, fall: float) -> float:
 return smoothstep(peak-rise,peak,age)*(1.-smoothstep(peak+.022,peak+fall,age))


static func _crossed(prior: float, time: float, hit: float) -> bool:
 return prior>=0. and prior<hit and time>=hit and time-prior<.13
