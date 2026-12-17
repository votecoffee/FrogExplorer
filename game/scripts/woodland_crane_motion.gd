extends RefCounted
## Contact, leg and neck landmarks on the original Sandhill crane. +Z is forward.
const SOURCE := "sandhill-crane"
const FEED_TIME := 1.36
const HIP := Vector2(-.140,-.057)
const HOCK := Vector2(-.414,-.081)
const ANKLE := Vector2(-.861,-.051)
const TOE := Vector3(.114,-.942,.099)
const ROOT := Vector2(.327,.251)
const MID := Vector2(.569,.340)
const SKULL := Vector2(.793,.305)
const BILL := Vector3(0.,.746,.611)
const SHOULDER := Vector3(0.,.241,-.023)
const STEP_LENGTH := .679
const REACHES := [.385,.683]
const Gait := preload("res://scripts/woodland_canid_gait.gd")
const Audio := preload("res://scripts/playable_grazer.gd")
const WATER_STEP := preload("res://assets/audio/pond_plip.tres")
static var leaf: AudioStreamWAV

var visual: MeshInstance3D
var coat: ShaderMaterial
var step_voice: AudioStreamPlayer3D
var probe_voice: AudioStreamPlayer3D
var size: float
var clock := 0.
var cycle := 0.
var effort := 0.
var airborne := 0.
var hip_shift := 0.
var mouth := Vector3.ZERO
var spine := Vector4.ZERO
var head := Vector4.ZERO
var plant := -1
var probe_tap := false
var previous_meal := -1.
var legs := [Vector4.ZERO,Vector4.ZERO]
var toes := Vector2.ZERO


func bind(model: MeshInstance3D) -> void:
 visual = model
 coat = model.material_override as ShaderMaterial
 size = model.basis.x.length()
 coat.set_shader_parameter(&"crane_fit",true)
 if leaf==null:leaf = Audio._footfall(false)
 step_voice = AudioStreamPlayer3D.new()
 step_voice.name = "CraneStep"
 step_voice.volume_db = -30.
 step_voice.max_distance = 7.4
 step_voice.unit_size = .65
 visual.add_child(step_voice)
 probe_voice = AudioStreamPlayer3D.new()
 probe_voice.name = "CraneProbe"
 probe_voice.unit_size = .45
 probe_voice.max_distance = 4.2
 probe_voice.pitch_scale = 1.28
 probe_voice.volume_db = -34.
 visual.add_child(probe_voice)
 sample(0.,0.,false,-1.,0.,0.)


func sample(delta: float, distance: float, flight: bool, meal: float, display: float,
  cue: float, depth := 0., wary := 0.) -> void:
 clock += delta
 var speed := distance/(size*maxf(.001,delta))
 var wet := smoothstep(.006,.218,depth)
 var gripping := 1.-smoothstep(.09,.51,speed)
 airborne = move_toward(airborne,float(flight),delta*5.8)
 effort = move_toward(effort,smoothstep(.02,.48,speed)*(1.-airborne),delta*6.8)
 var advance := minf(.61,distance/(STEP_LENGTH*size))*(1.-airborne)
 var prior := cycle
 cycle = fposmod(cycle+advance,1.)
 var stride_height := lerpf(.143,.235,wet)
 var feeding := meal>=0. and meal<1.19
 var reach := maxf(_reach(meal,REACHES[0]),_reach(meal,REACHES[1])) if feeding else 0.
 var station := gripping*(1.-airborne)
 var probe := reach*station*(1.-.64*cue)
 # The bill stops at the water surface on the way down through the shallows.
 probe *= 1.-minf(.27,.624*depth/size)
 var bow := display*station*.55
 var dip := maxf(probe,bow)
 hip_shift = -.266*dip+.020*cos(2.*TAU*cycle)*effort-.020*airborne
 spine = Vector4(.70*dip+.125*airborne,1.40*dip+.76*airborne,.61*dip+.30*airborne,hip_shift)
 head = Vector4(-1.27*dip-1.29*airborne-.25*cue+.032*sin(clock*2.2)*(1.-dip),
  (.245*wary+.086*sin(clock*2.31)*(1.-dip))*(1.-airborne), .45*cue+.05*probe,
  .038*cos(TAU*cycle)*effort*(1.-dip))
 coat.set_shader_parameter(&"crane_spine",spine)
 coat.set_shader_parameter(&"crane_head",head)
 plant = -1
 for side in 2:
  var offset := float(side)*.50
  var at := fposmod(cycle-offset,1.)
  var path := Gait.paw(at,.66,STEP_LENGTH,stride_height)*effort
  var till := fposmod(offset-prior,1.)
  if airborne<.08 and effort>.49 and advance>.00001 and till>.00001 and till<=advance:
   plant = side
  var ankle := ANKLE+Vector2(path.y,path.x)
  var joint := (HOCK-HIP).rotated(1.51)+HIP+Vector2(hip_shift,0.)
  var extended := (ANKLE-HIP).rotated(1.51)+HIP+Vector2(hip_shift,0.)
  var hock := _hock_at(ankle)
  hock = hock.lerp(joint,airborne)
  ankle = ankle.lerp(extended,airborne)
  legs[side] = Vector4(hock.x,hock.y,ankle.x,ankle.y)
  toes[side] = lerpf(path.z*.72,2.76,airborne)
 coat.set_shader_parameter(&"crane_leg_l",legs[0])
 coat.set_shader_parameter(&"crane_leg_r",legs[1])
 coat.set_shader_parameter(&"crane_toes",toes)
 mouth = bill_point()
 if plant>=0 and visual.is_visible_in_tree():
  var splashes := depth>.009
  step_voice.stream = WATER_STEP if splashes else leaf
  step_voice.pitch_scale = (1.04 if plant==0 else .965)*(1.10 if splashes else 1.)
  step_voice.position = toe_point(plant)
  step_voice.play()
 probe_tap = false
 if station>.78 and feeding and previous_meal>=0.:
  for mark: float in REACHES:
   if previous_meal<mark and meal>=mark and meal-mark<.10:probe_tap = true
 if probe_tap and visual.is_visible_in_tree():
  probe_voice.stream = WATER_STEP if depth>.009 else leaf
  probe_voice.position = mouth
  probe_voice.play()
 previous_meal = meal


func toe_point(side: int) -> Vector3:
 var leg: Vector4 = legs[side]
 var claws := (Vector2(TOE.y,TOE.z)-ANKLE).rotated(toes[side])+Vector2(leg.z,leg.w)
 return Vector3(TOE.x*(-1. if side==0 else 1.),claws.x,claws.y)


func bill_point() -> Vector3:
 var skull := (Vector2(BILL.y,BILL.z)-SKULL).rotated(head.x)+SKULL
 var yaw := Vector2(BILL.x,skull.y-SKULL.y).rotated(head.y)
 skull.y = yaw.y+SKULL.y
 var throat := (skull-MID).rotated(spine.z)+MID
 var neck := (throat-ROOT).rotated(spine.y)+ROOT
 var tip := (neck-HIP).rotated(spine.x)+HIP+Vector2(spine.w,head.w)
 return Vector3(yaw.x,tip.x,tip.y)


func _hock_at(ankle: Vector2) -> Vector2:
 var hip := HIP+Vector2(hip_shift,0.)
 var limb := ankle-hip
 var axis := limb.normalized()
 var thigh := HOCK.distance_to(HIP)
 var shin := ANKLE.distance_to(HOCK)
 var path := limb.length()
 var straight := clampf(path,absf(shin-thigh)+.002,thigh+shin)
 var along := (thigh*thigh-shin*shin+straight*straight)/(2.*straight)
 var bend := sqrt(maxf(0.,thigh*thigh-along*along))
 return hip+axis*along+Vector2(-axis.y,axis.x)*bend


static func _reach(age: float, peak: float) -> float:
 return smoothstep(peak-.275,peak,age)*(1.-smoothstep(peak+.038,peak+.222,age))
