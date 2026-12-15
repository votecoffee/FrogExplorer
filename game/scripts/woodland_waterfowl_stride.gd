extends RefCounted
## Mesh coordinates come from the reviewed Woodland waterfowl models.
## The two strokes are half a cycle apart, with the toes closed on recovery.
const POWER_PHASE := .22
const FITS := {
 "mallard-duck": {
  "ankle":Vector3(.231,-.831,-.105), "toe":Vector2(-.889,.211),
  "mask":Vector4(-.744,-.566,.037,.45), "stroke":Vector3(.22,.112,.43),
  "walk":Vector3(.175,.103,.66), "rate":Vector2(1.22,2.04), "tuck":.36,
 },
 "wood-duck": {
  "ankle":Vector3(.244,-.830,.103), "toe":Vector2(-.902,.404),
  "mask":Vector4(-.744,-.556,.049,.43), "stroke":Vector3(.183,.123,.39),
  "walk":Vector3(.152,.112,.63), "rate":Vector2(1.36,2.22), "tuck":.35,
 },
 "canada-goose": {
  "ankle":Vector3(.217,-.838,.018), "toe":Vector2(-.907,.356),
  "mask":Vector4(-.754,-.548,.037,.47), "stroke":Vector3(.258,.099,.47),
  "walk":Vector3(.183,.087,.69), "rate":Vector2(1.00,1.78), "tuck":.38,
 },
 "white-swan": {
  "ankle":Vector3(.392,-.772,-.472), "toe":Vector2(-.814,-.344),
  "mask":Vector4(-.798,-.717,.305,.213), "stroke":Vector3(.141,.050,.49),
  "walk":Vector3(.068,.043,.72), "rate":Vector2(.71,1.26), "tuck":.095, "bank":.15,
 },
}

var visual: MeshInstance3D
var coat: ShaderMaterial
var fit: Dictionary
var surface_phase := 0.
var walk_phase := 0.
var stride_meters := 0.
var paddling := 0.
var stepping := 0.
var floating := 0.
var bank_extension := 0.
var previous_heading := NAN
var turn := 0.
var feet: Array[Vector4] = [Vector4.ZERO,Vector4.ZERO]


func bind(model: MeshInstance3D, source: String) -> void:
 visual = model
 coat = model.material_override as ShaderMaterial
 fit = FITS[source]
 var walk: Vector3 = fit.walk
 stride_meters = model.basis.x.length()*2.*walk.x/walk.z
 coat.set_shader_parameter(&"webbed_feet",true)
 coat.set_shader_parameter(&"web_ankle",fit.ankle)
 coat.set_shader_parameter(&"web_mask",fit.mask)
 coat.set_shader_parameter(&"web_shine",.09 if source=="white-swan" else .19)
 coat.set_shader_parameter(&"web_dark",source=="white-swan")


func surface_step(delta: float, effort: float, startled: bool, feed: float) -> int:
 var before := floori((surface_phase-POWER_PHASE)*2.)
 var rate: Vector2 = fit.rate
 var pace := lerpf(rate.x,rate.y,.88 if startled else .48*effort)
 var increment := delta*pace*maxf(effort,.42*feed)
 surface_phase = fposmod(surface_phase+increment,1.)
 var stroke := floori((surface_phase-POWER_PHASE)*2.)
 return posmod(stroke,2) if posmod(stroke-before,2)!=0 and increment>0. else -1


func sample(delta: float, phase: float, effort: float, distance: float, wet: bool,
  wing_tuck: float, feed: float, heading: float) -> void:
 var steer := 0.
 if is_finite(previous_heading) and delta>.0001:
  steer = clampf(angle_difference(previous_heading,heading)/delta*.28,-1.,1.)
 previous_heading = heading
 turn = move_toward(turn,steer,delta*5.)
 floating = move_toward(floating,float(wet),delta*6.)
 var stance := float(fit.get("bank",0.))*(1.-wing_tuck) if not wet else 0.
 bank_extension = move_toward(bank_extension,stance,delta*.92)
 paddling = move_toward(paddling,maxf(effort,.43*feed) if wet else 0.,delta*5.8)
 stepping = move_toward(stepping,smoothstep(0.,stride_meters*2.0,distance/maxf(delta,.001)),delta*8.)
 walk_phase = fposmod(walk_phase+minf(distance/stride_meters,delta*4.6),1.)
 var swim: Vector3 = fit.stroke
 var walk: Vector3 = fit.walk
 for index in 2:
  var side := 1.-2.*index
  var water_cycle := fposmod(phase-.5*index,1.)
  var back := smoothstep(0.,swim.z,water_cycle)
  var recover := clampf((water_cycle-swim.z)/(1.-swim.z),0.,1.)
  var draw := sin(PI*recover)
  var sweep := 1.-2.*back+2.*smoothstep(0.,1.,recover)
  var drive := paddling*(1.-.32*side*turn)
  var stroke := Vector4(swim.x*sweep-.08,swim.y*draw+.066,.24*(1.-back)-.50*draw,.82*draw)*drive
  stroke.x -= .085*feed
  var land_cycle := fposmod(walk_phase-.5*index,1.)
  var swing := clampf((land_cycle-walk.z)/(1.-walk.z),0.,1.)
  var lift := sin(PI*swing)
  var advance := 1.-2.*minf(land_cycle/walk.z,1.)+2.*smoothstep(0.,1.,swing)
  var step := Vector4(walk.x*advance,walk.y*lift,.12*lift,.13*lift)*stepping
  var tucked := Vector4(-.20,float(fit.tuck),-.43,.69)
  feet[index] = step.lerp(stroke,floating).lerp(tucked,wing_tuck)
  feet[index].y -= bank_extension
 coat.set_shader_parameter(&"web_foot_near",feet[0])
 coat.set_shader_parameter(&"web_foot_far",feet[1])


func bank_lift() -> float:
 return bank_extension*visual.basis.x.length()


func tips() -> PackedVector3Array:
 var ankle: Vector3 = fit.ankle
 var toe: Vector2 = fit.toe
 var points := PackedVector3Array()
 for index in 2:
  var pose := feet[index]
  var yz := (toe-Vector2(ankle.y,ankle.z)).rotated(pose.z)+Vector2(ankle.y+pose.y,ankle.z+pose.x)
  points.append(visual.to_global(Vector3((1.-2.*index)*ankle.x,yz.x,yz.y)))
 return points
