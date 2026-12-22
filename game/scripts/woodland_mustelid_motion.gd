extends RefCounted
## Paws and tail roots measured in the original GLBs, whose muzzles face +Z.
const Contact := preload("res://scripts/woodland_canid_gait.gd")
const FootAudio := preload("res://scripts/playable_grazer.gd")
const MinkBankProbe := preload("res://scripts/woodland_mink_bank_probe.gd")
const MartenHunt := preload("res://scripts/woodland_marten_hunt.gd")
const WALK := Vector4(.25,.75,0.,.50)
const LOPE := Vector4(.0,.075,.52,.58)
const PADDLE := Vector4(0.,.50,.67,.17)
const SWIM_PIVOT := Vector2(0.,.18)
const OTTER := "river-otter"
const ROLL_TIME := 1.18
const ROLL_PIVOT := -.064
const ROLL_SPLASH := preload("res://assets/audio/pond_splash.tres")
# Flat pads from the original model, in the same order as the stride.
const OTTER_PADS := [Vector3(-.340,-.524,.548),Vector3(.237,-.528,.502),
 Vector3(-.357,-.504,-.075),Vector3(.298,-.510,-.083)]
const FITS := {
 MartenHunt.SOURCE:{
  "kind":1,"front":Vector4(.133,.442,-.312,.21),"hind":Vector4(.150,-.165,-.315,.20),
  "tail":Vector2(-.285,.21),"stride":Vector2(.55,.99),"speed":Vector2(1.42,2.51),
  "clearance":.119,"arch":.088,"waterline":.226,"foot_volume":-38.,"foot_pitch":1.20,
 },
 MinkBankProbe.SOURCE:{
  "kind":2,"front":Vector4(.147,.464,-.244,.23),"hind":Vector4(.157,-.191,-.249,.19),
  "tail":Vector2(-.327,.145),"stride":Vector2(.50,.91),"speed":Vector2(1.52,3.02),
  "clearance":.086,"arch":.061,"waterline":.183,"foot_volume":-42.,"foot_pitch":1.33,
  "paddles":Vector4(0.,.50,.50,0.),
 },
 OTTER:{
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
var roll_voice: AudioStreamPlayer3D
var roll_pose := Vector4.ZERO
var roll_age := INF
var roll_wet := false
var roll_recovering := false
var roll_requested := false
var roll_contact := -1
var roll_tuck := 0.
var bank_probe: MinkBankProbe
var hunt: MartenHunt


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
 if source==MartenHunt.SOURCE:
  hunt = MartenHunt.new()
  hunt.bind(model,paw_sound)
 if source==MinkBankProbe.SOURCE:
  bank_probe = MinkBankProbe.new()
  var fore: Vector4 = fit.front
  bank_probe.bind(model,Vector3(-fore.x,floor_y,fore.y+.052),paw_sound)
 if source==OTTER:
  roll_voice = AudioStreamPlayer3D.new()
  roll_voice.name = "OtterRollContact"
  roll_voice.unit_size = .48
  roll_voice.max_distance = 5.8
  visual.add_child(roll_voice)


func begin_roll(wet: bool) -> void:
 if is_finite(roll_age):
  return
 roll_age = 0.
 roll_wet = wet
 roll_recovering = false


# The shoulders initiate the roll. The pelvis and the tapered tail follow.
func advance_roll(delta: float, allowed: bool, water_level: float) -> void:
 roll_contact = -1
 if not is_finite(roll_age):
  return
 if not allowed and not roll_recovering:
  roll_recovering = true
  roll_voice.stop()
 var previous := roll_age
 var direction := -1. if roll_recovering and previous<ROLL_TIME*.46 else 1.
 roll_age += delta*direction*(3.8 if roll_recovering else 1.)
 var phase := clampf(roll_age/ROLL_TIME,0.,1.)
 if phase>=1. or phase<=0.:
  roll_pose = Vector4.ZERO
  roll_tuck = 0.
  roll_age = INF
 else:
  var shoulder := smoothstep(.015,.88,phase)
  var hip := smoothstep(.084,.95,phase)
  var tip := smoothstep(.135,1.,phase)
  roll_tuck = smoothstep(.02,.28,phase)*(1.-smoothstep(.69,.97,phase))
  if roll_wet:
   roll_pose = Vector4(shoulder*TAU,hip*TAU,tip*TAU,.065*roll_tuck)
  else:
   roll_pose = Vector4(1.13*sin(PI*shoulder),.82*sin(PI*hip),.45*sin(PI*tip),0.)
 if roll_recovering:
  return
 var contacts := [.25,.88] if roll_wet else [.32]
 for index in contacts.size():
  if previous<contacts[index] and roll_age>=contacts[index] and roll_age-contacts[index]<.10:
   roll_contact = index
   if visual.is_visible_in_tree() and (not roll_wet or is_finite(water_level)):
    _roll_foley(index,water_level)


func _roll_foley(contact: int, water_level: float) -> void:
 var point := _pose_to_world(Vector3(-.19,-.15,.43) if contact==0 else Vector3(.12,-.08,-.56))
 if roll_wet:
  point.y = water_level
 roll_voice.global_position = point
 roll_voice.stream = ROLL_SPLASH if roll_wet else paw_sound
 roll_voice.volume_db = (-31. if contact==0 else -36.) if roll_wet else -41.
 roll_voice.pitch_scale = 1.37 if contact==0 else 1.62
 roll_voice.play()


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
  if roll_tuck>0.:
   var draw := Vector3(-.095,.144,-.43) if front else Vector3(.11,.107,-.36)
   sample = sample.lerp(draw,roll_tuck)
  if bank_probe and foot==0:
   sample += Vector3(bank_probe.foreleg.x,bank_probe.foreleg.y,-.22*bank_probe.brace)
  if hunt and front:sample += hunt.paths[foot]
  reach[foot] = sample.x
  lift[foot] = sample.y
  curl[foot] = sample.z
  var next := fposmod(timings[foot]-previous,1.)
  if planted and advance>.001 and next>0. and next<=advance and effort>.32 and swimming<.18 and roll_tuck<.1:
   landed = foot
 var wave := TAU*water.x
 var run := sin(TAU*phase)
 var arch := float(fit.arch)*lope*effort
 var shoulders := .038*lope*run*effort+.036*undulation*sin(wave)
 if bank_probe:
  shoulders -= .078*bank_probe.brace
  coat.set_shader_parameter(&"mink_probe_head",bank_probe.head)
 var pelvis := -.038*lope*run*effort+.088*undulation*sin(wave-1.13)
 var flex := arch*(.5+.5*cos(TAU*phase))+.055*undulation*sin(wave-.65)
 if fit.kind==1:flex += .10*gesture.y*(1.-swimming)
 trunk = Vector4(shoulders,pelvis,flex,.052*swimming-.210*undulation-.04*gesture.x)
 tail = Vector4(wave,.206*undulation,float(fit.tail.y)*(.34*effort*run-.54*swim_turn),.17*gesture.y)
 if hunt:
  trunk += Vector4(hunt.trunk.x,hunt.trunk.y,hunt.trunk.z,0.)
  if hunt.tail_curl>0.:
   tail.x = 0.
   tail.y += hunt.tail_curl
  coat.set_shader_parameter(&"marten_hunt_head",hunt.head)
  coat.set_shader_parameter(&"marten_hunt_ears",hunt.ears)
 if fit.kind==3:
  trim.x = swimming*(.29+.15*undulation)
  trim.y = trim.x*.76*(1.-.50*undulation)
  if not roll_wet and is_finite(roll_age):
   # Keep the downhill pads bearing weight during the rub. Swimming rolls
   # can lift the whole body because they have no fixed ground contact.
   var contact_y := INF
   for index in OTTER_PADS.size():
    var pad: Vector3 = OTTER_PADS[index]
    var foot: Vector4 = fit.front if index<2 else fit.hind
    var ankle := Vector2(foot.z,foot.y)
    var point := (Vector2(pad.y,pad.z)-ankle).rotated(curl[index]*.74)+ankle+Vector2(lift[index],reach[index])
    var angle := _roll_angle(pad.z)
    contact_y = minf(contact_y,ROLL_PIVOT+pad.x*sin(angle)+(point.x-ROLL_PIVOT)*cos(angle))
   roll_pose.w = lerpf(0.,floor_y-contact_y,smoothstep(.0,.18,maxf(roll_tuck,roll_pose.x)))
  coat.set_shader_parameter(&"otter_roll",roll_pose)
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
 var xy := Vector2(point.x,yz.x+trim.y)
 if not roll_pose.is_zero_approx():
  xy = (xy-Vector2(0.,ROLL_PIVOT)).rotated(_roll_angle(point.z))+Vector2(0.,ROLL_PIVOT+roll_pose.w)
 return visual.to_global(Vector3(xy.x,xy.y,yz.y))


func _roll_angle(z: float) -> float:
 var angle := lerpf(roll_pose.y,roll_pose.x,smoothstep(-.43,.46,z))
 return lerpf(angle,roll_pose.z,smoothstep(-float(fit.tail.x),.98,-z))


func footfall() -> void:
 if hunt:hunt.sound_contact()
 if landed>=0 and visual.is_visible_in_tree():
  voice.global_position = paw_at(landed)
  voice.pitch_scale = float(fit.foot_pitch)*lerpf(.92,1.10,lope)
  voice.play()
