extends RefCounted
## +Z points toward the muzzle on both downloaded skins.
const Contact := preload("res://scripts/woodland_canid_gait.gd")
const FootAudio := preload("res://scripts/playable_grazer.gd")
const Calls := preload("res://scripts/woodland_mammal_calls.gd")
const GALLOP := Vector4(.46,.55,.0,.12)
const LYNX := "canada-lynx"
const LISTEN_TIME := 1.28
const LISTEN_START := .12
const HEAD_PIVOT := Vector3(0.,.365,.606)
const CHIN_PIVOT := Vector3(0.,.244,.745)
const LIPS := Vector3(0.,.234,.908)
const FITS := {
 "bobcat": {
  "kind":1,"front":Vector4(.140,.399,-.502,.225),"hind":Vector4(.143,-.460,-.512,.237),
  "ear":Vector3(.502,.712,.679),"tail":-.472,"stride":Vector3(1.27,1.01,1.68),
  "speed":Vector2(1.62,2.42),"drop":.189,"clearance":.122,"charge":.091,"phase":.0,"pitch":1.06,"waterline":.36,
  "launch":Vector2(1.44,2.46),
 },
 LYNX: {
  "kind":2,"front":Vector4(.156,.472,-.497,.245),"hind":Vector4(.170,-.387,-.495,.249),
  "ear":Vector3(.555,.732,.737),"tail":-.513,"stride":Vector3(1.36,1.05,1.73),
  "speed":Vector2(1.44,2.36),"drop":.226,"clearance":.155,"charge":.111,"phase":2.7,"pitch":.96,"waterline":.34,
  "launch":Vector2(1.25,2.78),
 },
}

static var sample: AudioStreamWAV
var visual: MeshInstance3D
var coat: ShaderMaterial
var voice: AudioStreamPlayer3D
var fit: Dictionary
var floor_y: float
var mesh_scale: float
var phase := 0.
var effort := 0.
var gallop := 0.
var crouch := 0.
var clock := 0.
var register_lag := 0.
var last_airborne := false
var landed := -1
var impact := 0.
var reach := Vector4.ZERO
var lift := Vector4.ZERO
var curl := Vector4.ZERO
var trunk := Vector4.ZERO
var lynx := false
var ear_swivel := Vector4.ZERO
var listening := Vector2.ZERO
var calling := 0.
var quiet_age := 0.
var resident_listen := false
var resident_side := 1.
var last_listen := INF
var listen_interrupted := false


func bind(model: MeshInstance3D, source: String) -> void:
 visual = model
 coat = model.material_override as ShaderMaterial
 fit = FITS[source]
 lynx = source==LYNX
 floor_y = model.mesh.get_aabb().position.y
 mesh_scale = model.basis.x.length()
 coat.set_shader_parameter(&"feline_kind",fit.kind)
 coat.set_shader_parameter(&"feline_front",fit.front)
 coat.set_shader_parameter(&"feline_hind",fit.hind)
 coat.set_shader_parameter(&"feline_ear",fit.ear)
 coat.set_shader_parameter(&"feline_tail_root",fit.tail)
 if sample==null:sample = FootAudio._footfall(false)
 voice = AudioStreamPlayer3D.new()
 voice.name = "FelinePawContact"
 voice.stream = sample
 voice.unit_size = .68
 voice.max_distance = 6.3
 visual.add_child(voice)


func stalk_goal(time: float, alerted: bool) -> float:
 if alerted:return 0.
 var cycle := fposmod(time+float(fit.phase),10.6)
 return smoothstep(2.8,3.63,cycle)*(1.-smoothstep(5.18,6.08,cycle))


func sample_pose(delta: float, distance: float, planted: bool, jump: Vector2,
  requested_crouch: float, scent: float, wary: float, swim := Vector2(0.,-1.)) -> void:
 clock += delta
 var airborne := jump.y>0.
 var winding := jump.x>0. and jump.x<.20 and not airborne
 var landing := jump.x>=.80 and not airborne
 var load := smoothstep(.0,.20,jump.x) if winding else 0.
 var absorb := 1.-smoothstep(.84,1.,jump.x) if landing else 0.
 var reach_for_ground := smoothstep(.52,.81,jump.x) if airborne else 0.
 var push := (1.-smoothstep(.23,.42,jump.x)) if airborne and jump.x>=.20 else 0.
 var tuck := smoothstep(.26,.51,jump.x)*(1.-smoothstep(.59,.82,jump.x)) if airborne else 0.
 crouch = move_toward(crouch,requested_crouch,delta*(5.8 if requested_crouch>crouch else 7.2))
 var speed := distance/(maxf(delta,.001)*mesh_scale)
 var fast: Vector2 = fit.speed
 var want_run := smoothstep(fast.x,fast.y,speed)*(1.-crouch) if planted else 0.
 gallop = move_toward(gallop,want_run,delta*4.1)
 effort = move_toward(effort,smoothstep(.015,.58,speed) if planted else 0.,delta*8.5)
 var stride: Vector3 = fit.stride
 var length := lerpf(lerpf(stride.x,stride.y,crouch),stride.z,gallop)
 var front: Vector4 = fit.front
 var hind: Vector4 = fit.hind
 register_lag = (front.y-hind.y)/length
 # Constant-speed stance moves the paw rearward at the body's forward speed.
 # Delay the hind contact by the time needed to cover the gap between the pads.
 var contacts := Vector4(0.,.5,register_lag,fposmod(register_lag+.5,1.)).lerp(GALLOP,gallop)
 var previous := phase
 var advance := minf(.85,distance/(length*mesh_scale)) if planted else 0.
 phase = fposmod(phase+advance,1.)
 var duty := lerpf(lerpf(.67,.73,crouch),.43,gallop)
 var shoulder_load := Vector2.ZERO
 landed = -1
 impact = 0.
 for foot in 4:
  var fore := foot<2
  var stamp := fposmod(phase-contacts[foot],1.)
  var path := Contact.paw(stamp,duty,length,float(fit.clearance)*lerpf(1.,.56,crouch))
  var gait := path*effort
  var next := fposmod(contacts[foot]-previous,1.)
  if advance>.0001 and next>.00001 and next<=advance and effort>.31:
   landed = foot
  if fore:
   var support := sin(PI*clampf(stamp/duty,0.,1.))
   shoulder_load[foot] = .056*support*effort
  if not planted:
   var front_bound := Vector3(.229*push+.280*reach_for_ground-.11*tuck,.20*tuck+.057*push,.47*tuck)
   var rear_bound := Vector3(-.306*push+.191*tuck-.11*reach_for_ground,.221*tuck+.096*reach_for_ground,-.49*tuck)
   gait = front_bound if fore else rear_bound
   if landing:
    gait = Vector3(.13*absorb,0.,0.) if fore else Vector3(-.125*absorb,.074*sin(PI*absorb),-.17*absorb)
  if swim.y>=0.:
   var stroke := TAU*(swim.x-.50*float(foot%2)-(.23 if not fore else 0.))
   gait = Vector3(.166*cos(stroke),.085+.080*maxf(0.,sin(stroke)),.31*sin(stroke))*swim.y
  reach[foot] = gait.x
  lift[foot] = gait.y
  curl[foot] = gait.z
 if last_airborne and landing:
  landed = 0
  impact = 1.
 last_airborne = airborne
 var low := crouch*float(fit.drop)
 var crest := gallop*effort*sin(TAU*phase)
 trunk = Vector4(-low-.093*load-.137*absorb,-.71*low-.194*load-.058*absorb,
  .068*crest+.101*tuck-.065*push,-.06*scent-.086*low)
 var ears := Vector2(.071*sin(clock*2.47+float(fit.phase)),.055*sin(clock*3.11))*maxf(.22,crouch)
 ears += Vector2(.30,.25)*wary+Vector2.ONE*.18*load
 coat.set_shader_parameter(&"feline_reach",reach)
 coat.set_shader_parameter(&"feline_lift",lift)
 coat.set_shader_parameter(&"feline_curl",curl)
 coat.set_shader_parameter(&"feline_trunk",trunk)
 coat.set_shader_parameter(&"feline_shoulders",shoulder_load)
 coat.set_shader_parameter(&"feline_ears",ears)
 coat.set_shader_parameter(&"feline_tail",.11*sin(clock*2.42)*(.16+crouch)+.129*crest)


func paw_at(index: int) -> Vector3:
 var fit_paw: Vector4 = fit.front if index<2 else fit.hind
 var side := -1. if index%2==0 else 1.
 return visual.to_global(Vector3(side*fit_paw.x,floor_y+lift[index],fit_paw.y+reach[index]))


func footfall() -> void:
 if landed<0 or not visual.is_visible_in_tree():return
 voice.global_position = paw_at(landed)
 voice.pitch_scale = float(fit.pitch)*lerpf(.95,1.07,gallop)
 voice.volume_db = -39.+gallop*3.0+impact*8.5-crouch*6.
 voice.play()


func resident_attention(delta: float, quiet: bool, pause_left: float, cue_age: float) -> bool:
 if quiet and is_zero_approx(quiet_age):
  resident_listen = pause_left>=LISTEN_START+LISTEN_TIME
  if resident_listen:resident_side = -resident_side
 quiet_age = quiet_age+delta if quiet else 0.
 var age := quiet_age-LISTEN_START
 var active := resident_listen and age>=0. and age<LISTEN_TIME
 sample_attention(age if active else INF,resident_side,quiet,cue_age)
 return active


func sample_attention(age: float, side: float, can_listen: bool, cue_age: float) -> void:
 var active := age>=0. and age<LISTEN_TIME
 if not active or age<last_listen:listen_interrupted = false
 if active:listen_interrupted = listen_interrupted or not can_listen
 ear_swivel = Vector4.ZERO
 listening = Vector2.ZERO
 if active and not listen_interrupted:
  # One ear locates the sound before the other ear and eyes turn toward it.
  var leading := smoothstep(.04,.24,age)*(1.-smoothstep(.81,1.18,age))
  var following := smoothstep(.20,.48,age)*(1.-smoothstep(.68,1.05,age))
  var look := smoothstep(.29,.55,age)*(1.-smoothstep(.79,1.18,age))
  var far := .32*following
  var near := .72*leading
  ear_swivel = Vector4(-side*(near if side<0. else far),-side*(near if side>0. else far),
   .25*(leading if side<0. else .35*following),-.25*(leading if side>0. else .35*following))
  listening = Vector2(-.30*side,-.045)*look
 last_listen = age if active else INF
 calling = Calls.note_lift(Calls.PROFILES[LYNX].syllables,cue_age)
 coat.set_shader_parameter(&"lynx_ear_swivel",ear_swivel)
 coat.set_shader_parameter(&"lynx_face",Vector3(listening.x,listening.y-.117*calling,.26*calling))


func lynx_muzzle(look: float) -> Vector3:
 var lips := LIPS+Vector3.UP*(trunk.x+trunk.w)
 lips = CHIN_PIVOT+(lips-CHIN_PIVOT).rotated(Vector3.RIGHT,.13*calling)
 lips = HEAD_PIVOT+(lips-HEAD_PIVOT).rotated(Vector3.RIGHT,listening.y-.117*calling)
 lips = HEAD_PIVOT+(lips-HEAD_PIVOT).rotated(Vector3.DOWN,listening.x)
 var watch := Vector3(0.,0.,.49)
 return watch+(lips-watch).rotated(Vector3.DOWN,look*.45)
