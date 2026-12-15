extends RefCounted
## Source-space landmarks measured on the four original GLBs. +Z faces the muzzle.
const Contact := preload("res://scripts/woodland_canid_gait.gd")
const FootAudio := preload("res://scripts/playable_grazer.gd")
# Leg vectors store half the stance width, hoof Z, hock/carpus Y and joint Z.
# Neck vectors store the YZ pivot and the Y range across the tapered neck.
const FITS := {
 "elk-bull": {
  "fore":Vector4(.080,.161,-.544,.114),"hind":Vector4(.090,-.559,-.528,-.612),
  "neck":Vector4(-.065,.301,-.083,.293),"muzzle":Vector2(.745,.197),
  "stride":Vector2(.91,1.32),"clearance":.123,"graze":1.12,"reach":.240,"tone":1.07,"waterline":.61,
 },
 "cow-elk": {
  "fore":Vector4(.145,.259,-.491,.177),"hind":Vector4(.142,-.670,-.433,-.738),
  "neck":Vector4(.234,.353,.232,.662),"muzzle":Vector2(.947,.673),
  "stride":Vector2(1.04,1.46),"clearance":.150,"graze":1.33,"reach":.225,"tone":1.15,"waterline":.69,
 },
 "bull-moose": {
  "fore":Vector4(.106,.232,-.568,.166),"hind":Vector4(.112,-.595,-.516,-.684),
  "neck":Vector4(.152,.255,.168,.504),"muzzle":Vector2(.807,.345),
  "stride":Vector2(.95,1.34),"clearance":.184,"graze":.265,"reach":.0,"tone":.83,"waterline":.64,
 },
 "cow-moose": {
  "fore":Vector4(.148,.131,-.443,.076),"hind":Vector4(.166,-.735,-.356,-.801),
  "neck":Vector4(.319,.273,.343,.712),"muzzle":Vector2(.949,.551),
  "stride":Vector2(1.10,1.48),"clearance":.202,"graze":.291,"reach":.0,"tone":.92,"waterline":.71,
 },
}
const WALK := Vector4(0.,.50,.75,.25)
const TROT := Vector4(0.,.50,.50,0.)

static var hoof_sample: AudioStreamWAV
var visual: MeshInstance3D
var coat: ShaderMaterial
var voice: AudioStreamPlayer3D
var fit: Dictionary
var floor_y: float
var mesh_scale: float
var phase := 0.
var clock := 0.
var trot := 0.
var effort := 0.
var feeding := 0.
var contact := -1
var was_airborne := false
var landed := false
var duty := .70
var offsets := WALK
var reach := Vector4.ZERO
var lift := Vector4.ZERO
var curl := Vector4.ZERO
var head := Vector4.ZERO


func bind(model: MeshInstance3D, source: String) -> void:
 visual = model
 coat = model.material_override as ShaderMaterial
 fit = FITS[source]
 floor_y = model.mesh.get_aabb().position.y
 mesh_scale = model.basis.x.length()
 coat.set_shader_parameter(&"cervid_fit",true)
 coat.set_shader_parameter(&"cervid_fore",fit.fore)
 coat.set_shader_parameter(&"cervid_hind",fit.hind)
 coat.set_shader_parameter(&"cervid_neck",fit.neck)
 coat.set_shader_parameter(&"cervid_muzzle",fit.muzzle)
 if hoof_sample==null:hoof_sample = FootAudio._footfall(true)
 voice = AudioStreamPlayer3D.new()
 voice.name = "HoofContact"
 voice.stream = hoof_sample
 voice.max_distance = 9.
 voice.unit_size = .82
 visual.add_child(voice)


func sample(delta: float, distance: float, planted: bool, forage: float, gesture: float,
  swim := Vector2(0.,-1.), jump := Vector2.ZERO) -> void:
 clock += delta
 var speed := distance/(maxf(delta,.001)*mesh_scale)
 var is_wet := swim.y>=0.
 var goal := smoothstep(.92,1.48,speed)
 trot = move_toward(trot,goal if planted else 0.,delta*3.3)
 effort = move_toward(effort,smoothstep(.0,.28,speed) if planted else 0.,delta*8.0)
 feeding = move_toward(feeding,forage,delta*(3.3 if forage>feeding else 6.8))
 var lengths: Vector2 = fit.stride
 var length := lerpf(lengths.x,lengths.y,trot)
 var previous := phase
 var previous_offsets := offsets
 var advance := minf(.75,distance/(length*mesh_scale)) if planted else 0.
 phase = fposmod(phase+advance,1.)
 offsets = WALK.lerp(TROT,trot)
 duty = lerpf(.70,.51,trot)
 var charge := smoothstep(0.,.2,jump.x) if jump.y==0. and jump.x<.2 else 0.
 var air := smoothstep(.24,.40,jump.x)*(1.-smoothstep(.56,.82,jump.x))*jump.y
 var extend := smoothstep(.49,.84,jump.x)*jump.y
 var recovery := (1.-smoothstep(.84,1.,jump.x)) if jump.x>=.84 and not is_wet and jump.y==0. else 0.
 landed = was_airborne and recovery>0.
 was_airborne = jump.y>0. and not is_wet
 contact = 0 if landed else -1
 for foot in 4:
  var path := Contact.paw(fposmod(phase-offsets[foot],1.),duty,length,
   float(fit.clearance)*(1.+.26*trot))*effort
  var to_contact := fposmod(previous_offsets[foot]-previous,1.)
  var crossed := to_contact<=advance+previous_offsets[foot]-offsets[foot]
  if planted and advance>.00001 and crossed and effort>.55:
   contact = foot
  if not planted:
   var fore := foot<2
   path = Vector3(.17*extend-.145*air if fore else -.18*extend+.13*air,
    .275*air if fore else .205*air,.56*air if fore else -.49*air)
   path += Vector3(-.059,.0,.0)*charge if fore else Vector3(.085,.040,-.11)*charge
  if recovery>0.:
   path = Vector3((.141 if foot<2 else -.174)*recovery,0.,0.)
  if is_wet:
   var phase_angle := TAU*(swim.x-.5*float(foot%2)-(.22 if foot>=2 else 0.))
   path = Vector3(.24*cos(phase_angle),.13+.14*maxf(0.,sin(phase_angle)),.47*sin(phase_angle))*swim.y
  reach[foot] = path.x
  lift[foot] = path.y
  curl[foot] = path.z
 var swing := cos(2.*TAU*phase)*effort
 var fore_heave := (.016+.043*trot)*swing-.096*charge-.083*recovery
 var rear_heave := (.019+.033*trot)*cos(2.*TAU*phase-.48)*effort-.065*charge-.040*recovery
 var jaw := feeding*pow(maxf(0.,sin(clock*25.)),2.)
 head = Vector4(float(fit.graze)*feeding-.15*gesture-.15*float(is_wet)+swing*.04,
  gesture*.28,.025*jaw,float(fit.reach)*feeding)
 coat.set_shader_parameter(&"cervid_head",head)
 coat.set_shader_parameter(&"cervid_reach",reach)
 coat.set_shader_parameter(&"cervid_lift",lift)
 coat.set_shader_parameter(&"cervid_curl",curl)
 coat.set_shader_parameter(&"cervid_trunk",Vector2(fore_heave,rear_heave))


func hoof_at(index: int) -> Vector3:
 var joint: Vector4 = fit.fore if index<2 else fit.hind
 var side := -1. if index%2==0 else 1.
 return visual.to_global(Vector3(side*joint.x,floor_y+lift[index],joint.y+reach[index]))


func footfall() -> void:
 if contact<0 or not visual.is_visible_in_tree():return
 voice.global_position = hoof_at(contact)
 voice.pitch_scale = float(fit.tone)*lerpf(.96,1.10,trot)*(1.04 if contact<2 else .95)
 voice.volume_db = lerpf(-29.,-22.,trot)+(1.0 if contact<2 else -1.5)+4.*float(landed)
 voice.play()
