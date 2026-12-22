extends RefCounted
## Source-space landmarks measured on the original GLBs. +Z faces the muzzle.
const Contact := preload("res://scripts/woodland_canid_gait.gd")
const FootAudio := preload("res://scripts/playable_grazer.gd")
const ElkBugle := preload("res://scripts/woodland_elk_bugle.gd")
# Leg vectors store half the stance width, hoof Z, hock/carpus Y and joint Z.
# Neck vectors store the YZ pivot and the Y range across the tapered neck.
const FITS := {
 ElkBugle.SOURCE: {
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
 "caribou": {
  "fore":Vector4(.136,.156,-.548,.074),"hind":Vector4(.141,-.548,-.547,-.668),
  "neck":Vector4(-.144,.224,-.223,.231),"muzzle":Vector2(.789,-.038),
  "stride":Vector2(.98,1.44),"clearance":.148,"graze":1.19,"reach":.284,"tone":1.0,"waterline":.428,
 },
 "cow-moose": {
  "fore":Vector4(.148,.131,-.443,.076),"hind":Vector4(.166,-.735,-.356,-.801),
  "neck":Vector4(.319,.273,.343,.712),"muzzle":Vector2(.949,.551),
  "stride":Vector2(1.10,1.48),"clearance":.202,"graze":.291,"reach":.0,"tone":.92,"waterline":.71,
 },
}
const CARIBOU := "caribou"
const PAW_TAPS := Vector2(.265,.765)
const WALK := Vector4(0.,.50,.75,.25)
const TROT := Vector4(0.,.50,.50,0.)

static var hoof_sample: AudioStreamWAV
static var caribou_click: AudioStreamWAV
static var caribou_scrape: AudioStreamWAV
var visual: MeshInstance3D
var coat: ShaderMaterial
var voice: AudioStreamPlayer3D
var fit: Dictionary
var caribou := false
var bull_elk := false
var bugle := Vector4.ZERO
var hoof_load := Vector4.ZERO
var scraping := false
var prior_paw := -1.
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


func bind(model: MeshInstance3D, source: String, emitter: AudioStreamPlayer3D = null) -> void:
 visual = model
 coat = model.material_override as ShaderMaterial
 fit = FITS[source]
 caribou = source==CARIBOU
 bull_elk = source==ElkBugle.SOURCE
 coat.set_shader_parameter(&"caribou_fit",caribou)
 coat.set_shader_parameter(&"elk_bugle_fit",bull_elk)
 floor_y = model.mesh.get_aabb().position.y
 mesh_scale = model.basis.x.length()
 coat.set_shader_parameter(&"cervid_fit",true)
 coat.set_shader_parameter(&"cervid_fore",fit.fore)
 coat.set_shader_parameter(&"cervid_hind",fit.hind)
 coat.set_shader_parameter(&"cervid_neck",fit.neck)
 coat.set_shader_parameter(&"cervid_muzzle",fit.muzzle)
 if hoof_sample==null:hoof_sample = FootAudio._footfall(true)
 if caribou and caribou_click==null:
  caribou_click = make_caribou_contact()
  caribou_scrape = make_caribou_contact(true)
 voice = emitter
 if voice==null:
  voice = AudioStreamPlayer3D.new()
  voice.name = "HoofContact"
  voice.max_distance = 12. if caribou else 9.
  voice.unit_size = .82
  if caribou:voice.max_polyphony = 2
  visual.add_child(voice)
 voice.stream = caribou_click if caribou else hoof_sample


func sample(delta: float, distance: float, planted: bool, forage: float, gesture: float,
  swim := Vector2(0.,-1.), jump := Vector2.ZERO, paw_age := -1.) -> void:
 clock += delta
 var speed := distance/(maxf(delta,.001)*mesh_scale)
 var is_wet := swim.y>=0.
 var pawing := caribou and planted and not is_wet and speed<.13 and paw_age>=0. and paw_age<1.
 var scoop := fposmod(paw_age,.50) if pawing else 0.
 scraping = pawing and prior_paw>=0. and paw_age-prior_paw<.12 and (
  (prior_paw<PAW_TAPS.x and paw_age>=PAW_TAPS.x) or (prior_paw<PAW_TAPS.y and paw_age>=PAW_TAPS.y))
 prior_paw = paw_age if pawing else -1.
 var goal := smoothstep(.92,1.48,speed)
 trot = move_toward(trot,goal if planted else 0.,delta*3.3)
 effort = move_toward(effort,smoothstep(.0,.28,speed) if planted else 0.,delta*8.0)
 if caribou:forage *= float(planted and not is_wet)*(1.-smoothstep(.10,.42,speed))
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
  if caribou:
   var cycle := fposmod(phase-offsets[foot],1.)
   var weight := smoothstep(0.,.08,cycle)*(1.-smoothstep(duty-.11,duty,cycle))
   hoof_load[foot] = lerpf(.68,weight,effort) if planted and not is_wet else 0.
   if pawing and foot==0:
    var forward := smoothstep(.014,.221,scoop)
    var drag := smoothstep(.264,.425,scoop)
    path = Vector3((.355*forward-.475*drag)*(1.-smoothstep(.434,.50,scoop)),
     .173*sin(PI*smoothstep(.015,.265,scoop)),.34*sin(PI*forward))
    hoof_load[foot] = smoothstep(.250,.290,scoop)
    if scraping:contact = foot
  reach[foot] = path.x
  lift[foot] = path.y
  curl[foot] = path.z
 var swing := cos(2.*TAU*phase)*effort
 var fore_heave := (.016+.043*trot)*swing-.096*charge-.083*recovery
 var rear_heave := (.019+.033*trot)*cos(2.*TAU*phase-.48)*effort-.065*charge-.040*recovery
 var jaw := feeding*pow(maxf(0.,sin(clock*25.)),2.)
 var search := .21*float(pawing)+.019*sin(clock*1.38)*(1.-effort) if caribou else 0.
 head = Vector4(float(fit.graze)*feeding-.15*gesture-.15*float(is_wet)+swing*.04+search,
  gesture*.28,.025*jaw,float(fit.reach)*feeding)
 coat.set_shader_parameter(&"cervid_head",head)
 coat.set_shader_parameter(&"cervid_reach",reach)
 coat.set_shader_parameter(&"cervid_lift",lift)
 coat.set_shader_parameter(&"cervid_curl",curl)
 if caribou:coat.set_shader_parameter(&"cervid_load",hoof_load)
 coat.set_shader_parameter(&"cervid_trunk",Vector2(fore_heave,rear_heave))


func sample_bugle(delta: float, time: float) -> void:
 if time>=0. and time<ElkBugle.TIME:
  bugle = ElkBugle.posture(time)
 else:
  bugle = bugle.lerp(Vector4.ZERO,minf(1.,delta*7.6/maxf(.0001,bugle.length())))
 coat.set_shader_parameter(&"elk_bugle_pose",bugle)


func bugle_muzzle(look := 0.) -> Vector3:
 var fit_neck: Vector4 = fit.neck
 var pivot := Vector2(fit_neck.x,fit_neck.y)
 var tip := ElkBugle.SNOUT
 var skull := smoothstep(fit_neck.z,fit_neck.w,tip.x)
 var profile := (tip-pivot).rotated(head.x*skull+bugle.x)+pivot
 profile += Vector2(-1.,.43)*head.w*skull*skull+Vector2(.84,.52)*bugle.y
 var turn := Vector2(0.,profile.y-pivot.y).rotated((head.y+.49*look)*skull)
 return Vector3(turn.x,profile.x,turn.y+pivot.y)


func hoof_at(index: int) -> Vector3:
 var joint: Vector4 = fit.fore if index<2 else fit.hind
 var side := -1. if index%2==0 else 1.
 return visual.to_global(Vector3(side*joint.x,floor_y+lift[index],joint.y+reach[index]))


func footfall() -> void:
 if contact<0 or not visual.is_visible_in_tree():return
 voice.global_position = hoof_at(contact)
 if caribou:
  var cue := caribou_scrape if scraping else caribou_click
  if voice.stream!=cue:voice.stream = cue
  voice.pitch_scale = (1.05 if contact%2==0 else .98)*lerpf(.98,1.11,trot)
  voice.volume_db = -24. if scraping else lerpf(-24.,-19.,trot)
  voice.play()
  return
 voice.pitch_scale = float(fit.tone)*lerpf(.96,1.10,trot)*(1.04 if contact<2 else .95)
 voice.volume_db = lerpf(-29.,-22.,trot)+(1.0 if contact<2 else -1.5)+4.*float(landed)
 voice.play()


## The caribou cue separates the hard weight-bearing click from the ground sound.
static func make_caribou_contact(scrape := false) -> AudioStreamWAV:
 var sound := AudioStreamWAV.new()
 sound.format = AudioStreamWAV.FORMAT_16_BITS
 sound.mix_rate = 24000
 var duration := .19 if scrape else .14
 var samples := PackedByteArray()
 var count := roundi(sound.mix_rate*duration)
 samples.resize(count*2)
 var random := RandomNumberGenerator.new()
 random.seed = 6128 if scrape else 3814
 var prior := 0.
 var soil := 0.
 for sample in count:
  var time := float(sample)/sound.mix_rate
  var noise := random.randf_range(-1.,1.)
  soil = lerpf(soil,noise,.28)
  var thud := .38*sin(TAU*(82.-86.*time)*time)*exp(-time*67.)
  var click := (.24*sin(TAU*1742.*time)+.16*sin(TAU*1096.*time)+.14*(noise-prior))*exp(-time*249.)
  var grit := (.52*soil+.095*(noise-prior))*smoothstep(0.,.028,time)*(1.-smoothstep(.075,.174,time))
  var wave := .37*thud+grit if scrape else thud+click+.24*soil*exp(-time*42.)
  var envelope := (1.-exp(-time*1200.))*(1.-smoothstep(duration-.039,duration,time))
  samples.encode_s16(sample*2,roundi(32767.*clampf(envelope*wave,-1.,1.)))
  prior = noise
 sound.data = samples
 return sound
