extends RefCounted
## Contact and facial landmarks measured in the original owl meshes.
const BARN := "barn-owl"
const SCREECH := "eastern-screech-owl"
const CONCEAL_ACTION := "Wildlife_Conceal"
const CONCEAL_TIME := 2.10
const CONCEAL_SPEED := .16
const FEED_TIME := 1.45
const Gait := preload("res://scripts/woodland_canid_gait.gd")
const Audio := preload("res://scripts/playable_grazer.gd")
const Feeding := preload("res://scripts/woodland_feeding.gd")
const FITS := {
 BARN: {
  "sole":Vector3(.154,-.472,.381),"ankle":Vector2(-.338,.303),"hip":Vector2(-.280,.090),
  "face":Vector4(.538,.354,.314,.526),"bill":Vector3(0.,.482,.766),"beak_root":.665,
  "tail":Vector2(-.253,-.344),"tail_lift":.76,"neck_drop":.110,
  "bow":Vector3(.55,.55,.20),"yaw":1.52,"stride":.69,"pitch":1.05,
 },
 SCREECH: {
  "sole":Vector3(.218,-.818,.169),"ankle":Vector2(-.684,.155),"hip":Vector2(-.609,.045),
  "face":Vector4(.504,.258,.256,.509),"bill":Vector3(0.,.426,.630),"beak_root":.538,
  "tail":Vector2(-.636,-.367),"tail_lift":.46,"neck_drop":.188,
  "bow":Vector3(.67,.66,.277),"yaw":1.26,"stride":.61,"pitch":1.21,
 },
}

static var leaf: AudioStreamWAV
static var bite_clip: AudioStreamWAV
var model: MeshInstance3D
var coat: ShaderMaterial
var bind_pose: Transform3D
var fit: Dictionary
var species: String
var voice: AudioStreamPlayer3D
var bite_voice: AudioStreamPlayer3D
var meal_node: MeshInstance3D
var clock := 0.
var phase := 0.
var effort := 0.
var banked := 0.
var ground := 1.
var head := Vector4.ZERO
var torso := Vector4.ZERO
var talons := [Vector3.ZERO,Vector3.ZERO]
var mouth := Vector3.ZERO
var meal_at := Vector3.ZERO
var tufts := 0.
var contact := -1
var biting := false
var feeding := 0.
var prior_meal := -1.
var was_flying := false
var conceal := 0.
var conceal_side := 1.
var conceal_requested := false
var conceal_armed := false


func bind(mesh: MeshInstance3D, source: String, resident := false) -> void:
 model = mesh
 coat = mesh.material_override as ShaderMaterial
 bind_pose = model.transform
 species = source
 fit = FITS[source]
 coat.set_shader_parameter(&"owl_kind",2 if source==SCREECH else 1)
 coat.set_shader_parameter(&"owl_sole",fit.sole)
 coat.set_shader_parameter(&"owl_ankle",fit.ankle)
 coat.set_shader_parameter(&"owl_hip",fit.hip)
 coat.set_shader_parameter(&"owl_face",fit.face)
 coat.set_shader_parameter(&"owl_bill",Vector3(fit.bill.y,fit.beak_root,fit.bill.z))
 coat.set_shader_parameter(&"owl_tail",fit.tail)
 if not resident:
  if leaf==null:leaf = Audio._footfall(false)
  voice = AudioStreamPlayer3D.new()
  voice.name = "OwlTalonContact"
  voice.stream = leaf
  voice.unit_size = .43
  voice.max_distance = 4.8
  voice.volume_db = -35.
  voice.pitch_scale = fit.pitch
  model.add_child(voice)
  if bite_clip==null:bite_clip = Audio.Rodent.Voice.synthesize(Audio.Rodent.CHEW,309)
  bite_voice = AudioStreamPlayer3D.new()
  bite_voice.name = "OwlBillContact"
  bite_voice.stream = bite_clip
  bite_voice.volume_db = -33.
  bite_voice.max_distance = 3.4
  bite_voice.unit_size = .43
  bite_voice.pitch_scale = .94 if source==BARN else 1.30
  model.add_child(bite_voice)
  var morsel := SphereMesh.new()
  morsel.radius = .067
  morsel.height = .155
  morsel.radial_segments = 9
  morsel.rings = 4
  meal_node = Feeding._part(model,morsel,Color("#7b4e43"))
  meal_node.name = "OwlMorsel"
  meal_node.hide()
 sample(0.,0.,false,0.,-1.,-1.,0.,0.,resident)


func footing() -> Vector3:
 var toe: Vector3 = fit.sole
 return bind_pose*Vector3(0.,toe.y,toe.z)


func player_conceal(wants: bool, settled: bool, remaining: float) -> float:
 conceal_armed = wants and settled and (conceal_armed or not conceal_requested)
 conceal_requested = wants
 return smoothstep(0.,.44,remaining) if conceal_armed else 0.


func sample(delta: float, distance: float, flight: bool, approach: float, meal: float,
  look_age: float, call: float, wary: float, resident := false, shelter := 0.) -> void:
 clock += delta
 var barn := species==BARN
 var scale := bind_pose.basis.x.length()
 var speed := distance/(maxf(delta,.001)*scale)
 var previous := phase
 var advance := minf(.70,distance/(float(fit.stride)*scale)) if not flight else 0.
 phase = fposmod(phase+advance,1.)
 effort = move_toward(effort,smoothstep(.025,.55,speed) if not flight else 0.,delta*7.5)
 ground = move_toward(ground,float(not flight),delta*6.4)
 if not barn:
  var still := not flight and speed<CONCEAL_SPEED and ground>.92
  var target := shelter if still and call<.1 else 0.
  if conceal<.02 and target>0. and absf(wary)>.065:
   conceal_side = signf(wary)
  conceal = move_toward(conceal,target,delta*(4.5 if target>conceal else 6.5)) if still else 0.
 var landing := maxf(approach,1.-ground) if not flight else approach
 banked = move_toward(banked,float(flight)*(1.-approach),delta*7.5)
 var settled := was_flying and not flight
 was_flying = flight
 var stationary := 1.-smoothstep(.075,.51,speed)
 var near_food := stationary*ground
 var strike := .481 if barn else .379
 var repeat := .803
 var reach := _pulse(meal,strike,.265,.180)
 if not barn:reach = maxf(reach,_pulse(meal,repeat,.141,.125))
 feeding = reach*near_food
 var swallow := .83*_pulse(meal,.881,.19,.201) if barn else .33*_pulse(meal,.997,.106,.175)
 var looking := look_age>=0. and look_age<1.18
 var left := _pulse(look_age,.280,.261,.248)
 var right := _pulse(look_age,.799,.341,.326)
 var scan := (left-right)*float(fit.yaw) if looking else (.18*sin(clock*1.42)+.065*sin(clock*3.21))
 var pause := 1.-.76*maxf(feeding,call)
 var pose: Vector3 = fit.bow
 var listening := (.22 if barn else .112)*(left+right)
 var nod := pose.y*feeding-.107*call-.207*swallow*near_food+.08*effort*cos(2.*TAU*phase)
 # The flying torso pitches in the wing rig. Counter-rotate the head toward the horizon.
 nod += -.54*banked-.41*landing*(1.-ground)
 head = Vector4(nod,(scan*pause*stationary+.93*wary)*ground,
  listening*sin(clock*14.)*(1.-feeding),call*(.363 if barn else .232)+.15*feeding)
 torso = Vector4(pose.x*feeding,-pose.z*feeding+.018*effort*cos(TAU*phase),
  float(fit.neck_drop)*feeding,.0 if resident else float(fit.tail_lift)*ground)
 tufts = 0.0 if barn else (-.17-.77*absf(wary)+.28*maxf(left,right))*ground
 if not barn:
  head.y = lerpf(head.y,-.12*conceal_side+.11*wary,conceal)
  head.z *= 1.-conceal
  tufts = lerpf(tufts,.90,conceal)
  var squint := smoothstep(.16,.79,conceal)
  coat.set_shader_parameter(&"owl_conceal",Vector3(conceal,squint,.28*conceal_side*conceal))
 contact = 0 if settled else -1
 for side in 2:
  var offset := .5*side
  var paw := Gait.paw(fposmod(phase-offset,1.),.71,float(fit.stride),.102)*effort
  var next := fposmod(offset-previous,1.)
  if advance>.00001 and next>.00001 and next<=advance and effort>.56 and ground>.96:contact = side
  paw = paw.lerp(Vector3(-.268,.293,.68),banked)
  paw += Vector3(.24,-.067,-.36)*landing*(1.-ground)
  talons[side] = paw
 coat.set_shader_parameter(&"owl_head",head)
 coat.set_shader_parameter(&"owl_torso",torso)
 coat.set_shader_parameter(&"owl_tufts",tufts)
 coat.set_shader_parameter(&"owl_left",talons[0])
 coat.set_shader_parameter(&"owl_right",talons[1])
 mouth = _bill_at(head,torso)
 if meal_node:
  var toe: Vector3 = fit.sole
  var peak := _bill_at(Vector4(pose.y,0.,0.,0.),Vector4(pose.x,-pose.z,fit.neck_drop,0.))
  meal_at = Vector3(0.,toe.y+.053,peak.z)
  var pickup := smoothstep(strike-.012,strike+.113,meal) if barn else 0.
  meal_node.position = meal_at.lerp(mouth+Vector3(0.,-.008,.027),pickup)
  meal_node.scale = Vector3(.73,.63,.93)*(1.-.79*smoothstep(.71,1.04,meal))
  meal_node.visible = meal>=.055 and meal<(1.06 if barn else 1.03) and near_food>.70
  biting = meal_node.visible and prior_meal>=0. and (
   (prior_meal<strike and meal>=strike and meal-strike<.09)
   or (not barn and prior_meal<repeat and meal>=repeat and meal-repeat<.09))
  if biting and model.is_visible_in_tree():
   bite_voice.position = mouth
   bite_voice.play()
 prior_meal = meal
 if voice and contact>=0 and model.is_visible_in_tree():
  voice.position = toe_point(contact)
  voice.play()


func toe_point(side: int) -> Vector3:
 var foot: Vector3 = fit.sole
 var ankle: Vector2 = fit.ankle
 var track: Vector3 = talons[side]
 var plane := (Vector2(foot.y,foot.z)-ankle).rotated(track.z)+ankle+Vector2(track.y,track.x)
 return Vector3(foot.x*(-1. if side==0 else 1.),plane.x,plane.y)


func _bill_at(pose: Vector4, stance: Vector4) -> Vector3:
 var face: Vector4 = fit.face
 var hinge := Vector2(face.x,face.y)
 var hip: Vector2 = fit.hip
 var bill: Vector3 = fit.bill
 var muzzle := (Vector2(bill.y,bill.z)-hinge).rotated(pose.x)+hinge
 var turned := Vector2(0.,muzzle.y-hinge.y).rotated(pose.y)
 muzzle = (Vector2(muzzle.x,turned.y+hinge.y)-hip).rotated(stance.x)+hip
 return Vector3(turned.x,muzzle.x+stance.y-stance.z,muzzle.y)


static func _pulse(age: float, peak: float, buildup: float, release: float) -> float:
 return smoothstep(peak-buildup,peak,age)*(1.-smoothstep(peak+.028,peak+release,age))
