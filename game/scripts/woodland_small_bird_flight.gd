extends RefCounted
## Shoulder, wrist, tail and toe landmarks in the original airborne skins.
const SWALLOW := "barn-swallow"
const HUMMINGBIRD := "hovering-hummingbird"
const FITS := {
 SWALLOW:{
  "hinge":Vector3(.118,.091,.074),"wrist":Vector3(.556,.368,.122),
  "axis":Vector3(.82,.60,.24),"span":Vector2(.119,.262),"tail":Vector4(-.135,-.143,-.53,-.166),
  "feet":Vector3(.058,-.273,.112),"bill":Vector4(.248,.314,.405,.520),
  "perch_pitch":-.46,"perch_tail":.30,"cadence":8.7,"kind":1,
 },
 HUMMINGBIRD:{
  "hinge":Vector3(.103,.207,.105),"wrist":Vector3(.539,.294,.028),
  "axis":Vector3(.92,.37,-.13),"span":Vector2(.112,.244),"tail":Vector4(-.160,-.172,-.632,-.201),
  "feet":Vector3(.059,-.312,.108),"bill":Vector4(.542,.353,.482,.659),
  "perch_pitch":-.29,"perch_tail":.21,"cadence":12.5,"kind":2,
 },
}

var visual: MeshInstance3D
var coat: ShaderMaterial
var fit: Dictionary
var neutral: Transform3D
var clock := 0.
var drive := 0.
var effort := 0.
var left := Vector4.ZERO
var right := Vector4.ZERO
var tail := Vector3.ZERO
var pose := Vector2.ZERO
var land := 0.
var mouth := 0.


func bind(model: MeshInstance3D, species: String) -> void:
 visual = model
 coat = model.material_override as ShaderMaterial
 fit = FITS[species]
 neutral = model.transform
 coat.set_shader_parameter(&"small_bird_kind",fit.kind)
 coat.set_shader_parameter(&"small_bird_hinge",fit.hinge)
 coat.set_shader_parameter(&"small_bird_wrist",fit.wrist)
 coat.set_shader_parameter(&"small_bird_axis",fit.axis)
 coat.set_shader_parameter(&"small_bird_span",fit.span)
 coat.set_shader_parameter(&"small_bird_tail",fit.tail)
 coat.set_shader_parameter(&"small_bird_feet",fit.feet)
 coat.set_shader_parameter(&"small_bird_bill",fit.bill)
 sample(0.,0.,0.,0.,0.,0.,0.,0.)


func footing() -> Vector3:
 var feet: Vector3 = fit.feet
 return neutral*Vector3(0.,feet.y,feet.z)


func sample(delta: float, beat: float, lift: float, speed: float, turn: float,
  braking: float, feed: float, display: float) -> void:
 clock += delta
 drive = move_toward(drive,lift,delta*9.7)
 land = braking*drive
 mouth = feed
 var hovering: bool = fit.kind==2
 # Hummingbird primaries reverse their pitch on the upstroke. The lower
 # visual cadence keeps that motion visible while the hum keeps its tone.
 var feather := cos(beat)
 var glide := smoothstep(.84,.99,speed)*(1.-braking)*(1.-display)
 var gap := smoothstep(.61,.88,sin(clock*5.0))*.61*glide if not hovering else 0.
 effort = (lerpf(.68,1.,speed) if hovering else (1.-gap)*lerpf(.65,1.0,speed))*drive
 var opening := maxf(drive,.32*display)
 var pitch := -.36+(sin(beat*2.-.34)*.18+.066*feather)*effort if hovering else -.49+sin(beat)*.63*effort
 var sweep := -.14+sin(beat+.22)*.72*effort if hovering else -.14-(.16+.21*maxf(0.,feather))*effort
 var wrist := -.04-.19*braking if hovering else -.11-.44*maxf(feather,0.)*effort
 var twist := .88*tanh(2.15*feather)*effort if hovering else .26*feather*effort
 var symmetry := .17*turn*opening
 var wing := Vector4(pitch,sweep,wrist,twist)
 left = wing+Vector4(-symmetry,-.15*turn,-.13*turn,.065*turn)
 right = wing+Vector4(symmetry,.15*turn,.13*turn,-.065*turn)
 var fan := maxf(.70*braking,maxf(.68*absf(turn),.33*display))*drive
 var tail_pitch := float(fit.perch_tail)*(1.-drive)+(-.26*braking+.092*sin(beat-.51)*effort)*drive
 tail = Vector3(fan,tail_pitch,-turn*.30*drive)
 var bite := .13*feed*float(not hovering)
 var lay_back := .18*(1.-speed)*drive if hovering else -.10*effort
 pose = Vector2(lay_back-.18*display*drive+.13*land-.11*feed,turn*effort*(.095 if hovering else .19))
 coat.set_shader_parameter(&"small_bird_left",left)
 coat.set_shader_parameter(&"small_bird_right",right)
 coat.set_shader_parameter(&"small_bird_tail_pose",tail)
 coat.set_shader_parameter(&"small_bird_action",Vector4(1.-opening,drive*(1.-.90*braking),feed,bite))
 var pivot := footing()
 var tilt := Basis(Vector3.RIGHT,float(fit.perch_pitch)*(1.-drive))
 visual.transform = Transform3D(tilt,pivot-tilt*pivot)*neutral


func route(time: float) -> Vector3:
 if fit.kind==2:
  var tracked := time+.35*sin(time*2.36)
  return Vector3(sin(tracked),.47+.32*sin(tracked*1.59),.56*sin(tracked*1.13))
 var sweep := time+.14*sin(time*2.82)
 var dip := .57+.36*sin(sweep*1.65)-.072*sin(sweep*4.9)
 return Vector3(sin(sweep),clampf(dip,0.,1.),.74*sin(sweep*1.23))
