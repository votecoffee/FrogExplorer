extends RefCounted
## Distance-driven paw plants with a separate upright look and seed hold.
const Fit := preload("res://scripts/woodland_field_mouse_mesh.gd")
const Contact := preload("res://scripts/woodland_canid_gait.gd")
const FootAudio := preload("res://scripts/playable_grazer.gd")
const GroundBird := preload("res://scripts/woodland_ground_bird_motion.gd")
const Forms := preload("res://scripts/woodland_forms.gd")
const Calls := preload("res://scripts/woodland_mammal_calls.gd")
const Songs := preload("res://scripts/woodland_hopping_bird_calls.gd")

const SOURCE := Fit.SOURCE
const FEED_TIME := 1.66
const STEP := Vector4(0.,.50,.74,.24)
const BOUND := Vector4(.0,.10,.51,.64)
const BITES := Vector2(.93,1.18)
const ARM_ROOT := Vector2(-.234,-.360)

static var steps: AudioStreamWAV
static var crunch: AudioStreamWAV

var visual: MeshInstance3D
var coat: ShaderMaterial
var scale: float
var foot_voice: AudioStreamPlayer3D
var paw_voices: Array[AudioStreamPlayer3D] = []
var next_voice := 0
var contact_mask := 0
var seed_voice: AudioStreamPlayer3D
var seed: MeshInstance3D
var whiskers: MeshInstance3D
var clock := 0.
var cycle := 0.
var pace := 0.
var quick := 0.
var reach := Vector4.ZERO
var lift := Vector4.ZERO
var stance := STEP
var upright := 0.
var grip := 0.
var chew := 0.
var tilt := Vector2.ZERO
var tail := Vector2.ZERO
var neck := Vector3.ZERO
var touchdown := -1
var meal_clock := 0.
var last_bite_clock := -1.
var bites := 0


func bind(model: MeshInstance3D) -> void:
 visual = model
 coat = model.material_override as ShaderMaterial
 scale = model.basis.x.length()
 coat.set_shader_parameter(&"mouse_fit",true)
 coat.set_shader_parameter(&"mouse_arm_root",ARM_ROOT)
 if steps==null:steps = FootAudio._footfall(false)
 if crunch==null:crunch = GroundBird._make_seed_click()
 for i in 2:
  paw_voices.append(_voice("MousePaw"+str(i+1),steps,-42.,1.05,.21))
 foot_voice = paw_voices[0]
 seed_voice = _voice("SeedHusk",crunch,-35.,1.40,.21)
 var kernel := SphereMesh.new()
 kernel.radius = .050
 kernel.height = .157
 kernel.radial_segments = 8
 kernel.rings = 4
 seed = MeshInstance3D.new()
 seed.name = "HeldSeed"
 seed.mesh = kernel
 var inner := StandardMaterial3D.new()
 inner.albedo_color = Color("#b28a53")
 inner.roughness = .94
 seed.material_override = inner
 seed.hide()
 visual.add_child(seed)
 _add_whiskers()


func resident(delta: float, distance: float, planted: bool, rest: bool, feeding: bool,
  alert: float, cue_age: float) -> void:
 meal_clock = meal_clock+delta if feeding else 0.
 var meal := meal_clock-.22
 var sniff := .47 if rest and not feeding else 0.
 sample(delta,distance,planted,meal if feeding and meal>=0. else -1.,sniff,alert,cue_age,Vector2.ZERO)


func sample(delta: float, distance: float, planted: bool, meal: float, look: float,
  alert: float, cue_age: float, jump: Vector2, water := Vector2(0.,-1.)) -> void:
 clock += delta
 var speed := distance/maxf(.001,delta*scale)
 var still := (1.-smoothstep(.018,.58,speed))*float(planted)
 var eating := meal>=0. and meal<FEED_TIME and still>.62
 var raise_food := smoothstep(.38,.81,meal)*(1.-smoothstep(1.28,FEED_TIME,meal)) if eating else 0.
 var sit := smoothstep(.04,.31,meal)*(1.-smoothstep(1.37,FEED_TIME,meal)) if eating else .86*look
 upright = move_toward(upright,sit*still,delta*(6.7 if sit>.2 else 10.4))
 grip = raise_food*upright
 chew = maxf(_bite(meal,BITES.x),_bite(meal,BITES.y))*grip if eating else 0.
 var near_ground := float(planted)*(1.-upright)
 pace = move_toward(pace,smoothstep(.02,.85,speed)*near_ground,delta*13.5)
 quick = move_toward(quick,smoothstep(2.25,6.4,speed)*near_ground,delta*7.)
 var previous := cycle
 var old_stance := stance
 stance = STEP.lerp(BOUND,quick)
 var length := lerpf(.49,.91,quick)
 var advance := minf(.35,distance/(length*scale))*near_ground
 cycle = fposmod(cycle+advance,1.)
 touchdown = -1
 contact_mask = 0
 for i in 4:
  var local := fposmod(cycle-stance[i],1.)
  var arc := Contact.paw(local,lerpf(.71,.46,quick),length,lerpf(.113,.225,quick))*pace
  var crossing := fposmod(old_stance[i]-previous,1.)
  if planted and pace>.52 and advance>.0001 and crossing<=advance+old_stance[i]-stance[i]:
   touchdown = i
   contact_mask |= 1<<i
  if jump.y>0.:
   var airborne := sin(PI*smoothstep(.19,.94,jump.x))
   arc.x = (.235 if i<2 else -.215)*airborne
   arc.y = (.185 if i<2 else .225)*airborne
  if water.y>=0.:
   var phase := TAU*(water.x-.50*(i%2)-(.28 if i>=2 else 0.))
   arc.x = sin(phase)*.251*water.y
   arc.y = (.083+.127*maxf(0.,cos(phase)))*water.y
  reach[i] = arc.x
  lift[i] = arc.y
 var voice := Songs.note_accent(Calls.PROFILES[SOURCE].syllables,cue_age) if is_finite(cue_age) else 0.
 var scan := sin(clock*10.)*(.062+.21*look)*still
 tilt = Vector2(.29*grip-.094*look-.068*voice-.101*pace+.043*sin(TAU*cycle)*pace,
  (.19*alert+scan)*(1.-grip))
 var tail_wave := sin(TAU*cycle-1.2)
 tail = Vector2(.108*quick+.172*jump.y+.033*tail_wave*pace,
  (.149*tail_wave+.126*alert)*pace+.046*sin(clock*4.4))
 neck = Fit.body(Fit.NECK).lerp(Fit.NECK+Fit.SIT_OFFSET,upright)
 coat.set_shader_parameter(&"mouse_look",Vector4(tilt.x,tilt.y,maxf(chew,.81*voice),sin(clock*19.)))
 coat.set_shader_parameter(&"mouse_paws",Vector4(upright,grip,.034*pace*sin(TAU*cycle)+.054*quick,pace))
 coat.set_shader_parameter(&"mouse_neck",neck)
 coat.set_shader_parameter(&"mouse_reach",reach)
 coat.set_shader_parameter(&"mouse_lift",lift)
 coat.set_shader_parameter(&"mouse_tail",tail)
 _place_whiskers()
 _pose_seed(meal,eating)
 if contact_mask!=0 and visual.is_visible_in_tree():
  for i in 4:
   if (contact_mask&(1<<i))==0:continue
   foot_voice = paw_voices[next_voice]
   next_voice = 1-next_voice
   foot_voice.global_position = visual.to_global(paw_at(i))
   foot_voice.pitch_scale = lerpf(1.32,1.62,quick)
   foot_voice.volume_db = lerpf(-44.,-37.,quick)
   foot_voice.play()


func _pose_seed(meal: float, eating: bool) -> void:
 seed.visible = eating and upright>.56 and meal>.37 and meal<1.42
 var palm := Fit.OLD_FRONT+Fit.SIT_OFFSET
 var center := (Vector2(palm.y,palm.z)-ARM_ROOT).rotated(-.92*grip)+ARM_ROOT
 center += Vector2(.063,.133)*grip
 seed.position = Vector3(0.,center.x+.029+.011*chew,center.y+.036)
 seed.rotation = Vector3(.24+.23*sin(13.*maxf(meal,0.))*grip,.02,.44+.41*grip)
 if seed.visible and grip>.63 and (_crossed(last_bite_clock,meal,BITES.x) or _crossed(last_bite_clock,meal,BITES.y)):
  bites += 1
  seed_voice.position = seed.position
  if visual.is_visible_in_tree():seed_voice.play()
 last_bite_clock = meal if eating else -1.


func paw_at(index: int) -> Vector3:
 var foot := Fit.FORE if index<2 else Fit.HIND
 foot.x *= -1. if index%2==0 else 1.
 foot.y = Fit.SOLE+lift[index]
 foot.z += reach[index]
 return foot


func snout() -> Vector3:
 var nose := Fit.body(Fit.NOSE).lerp(Fit.NOSE+Fit.SIT_OFFSET,upright)
 return neck+_head_basis()*(nose-neck)


func _head_basis() -> Basis:
 return Basis(Vector3.UP,-tilt.y)*Basis(Vector3.RIGHT,tilt.x)


func _place_whiskers() -> void:
 var cheek := Fit.body(Fit.CHEEK).lerp(Fit.CHEEK+Fit.SIT_OFFSET,upright)
 var basis := _head_basis()
 whiskers.transform = Transform3D(basis,neck+basis*(Vector3(0.,cheek.y,cheek.z)-neck))


func _add_whiskers() -> void:
 var surface := Forms.start()
 for side: float in [-1.,1.]:
  for hair in 4:
   var fan := hair-1.5
   var base := Vector3(side*(.037+.005*hair),-.013*fan,.019-.017*hair)
   var middle := base+Vector3(side*(.133-.006*hair),.036*fan,.046)
   var end := middle+Vector3(side*(.096+.011*hair),.025*fan,-.020)
   Forms.tube(surface,PackedVector3Array([base,middle,end]),PackedFloat32Array([.0061,.0040,.00135]),
    Color(.27,.24,.19),5)
 whiskers = MeshInstance3D.new()
 whiskers.name = "MuzzleWhiskers"
 whiskers.mesh = Forms.finish(surface)
 var material := StandardMaterial3D.new()
 material.albedo_color = Color("#5b4b3f")
 material.roughness = .84
 whiskers.material_override = material
 whiskers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 visual.add_child(whiskers)


func _voice(label: String, stream: AudioStreamWAV, volume: float, hearing: float, unit: float) -> AudioStreamPlayer3D:
 var emitter := AudioStreamPlayer3D.new()
 emitter.name = label
 emitter.stream = stream
 emitter.volume_db = volume
 emitter.max_distance = hearing
 emitter.unit_size = unit
 visual.add_child(emitter)
 return emitter


static func _bite(age: float, at: float) -> float:
 return smoothstep(at-.088,at,age)*(1.-smoothstep(at+.009,at+.090,age))


static func _crossed(before: float, age: float, stamp: float) -> bool:
 return before>=0. and before<stamp and age>=stamp
