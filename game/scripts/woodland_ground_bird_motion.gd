extends RefCounted
## Joint and ground contact positions measured in the original bird meshes.
const CROW := "black-crow"
const JAY := "blue-jay"
const CardinalDisplay := preload("res://scripts/woodland_cardinal_display.gd")
const CARDINAL := CardinalDisplay.SOURCE
const BluebirdPreen := preload("res://scripts/woodland_bluebird_preen.gd")
const BLUEBIRD := BluebirdPreen.SOURCE
const SPARROW := "house-sparrow"
const QUAIL := "quail"
const ROBIN := "robin"
const ROBIN_FEED_TIME := 1.15
const ROBIN_PROBE := .344
const WORM_SEGMENTS := 10
const QUAIL_SCRATCH := [.103,.303]
const SEED_CRACKS := [.431,.561]
const Feet := preload("res://scripts/woodland_canid_gait.gd")
const Audio := preload("res://scripts/playable_grazer.gd")
const Feeding := preload("res://scripts/woodland_feeding.gd")
const JayCache := preload("res://scripts/woodland_jay_cache.gd")
const QuailDust := preload("res://scripts/woodland_quail_dust.gd")
const FITS := {
 CROW: {
  "kind":1,"sole":Vector3(.177,-.813,.133),"ankle":Vector2(-.728,.064),
  "knee":Vector2(-.489,-.061),"hip":Vector2(-.477,.025),
  "neck":Vector4(.432,.347,.145,.592),"bill":Vector4(.606,.643,.669,.949),
  "tip":Vector3(0.,.613,.947),"crest":Vector4(.66,.43,.72,.85),
  "tail":Vector2(-.351,-.398),"stride":Vector2(.91,1.22),"tone":.94,
 },
 JAY: {
  "kind":2,"sole":Vector3(.158,-.673,.331),"ankle":Vector2(-.579,.261),
  "knee":Vector2(-.461,.165),"hip":Vector2(-.422,.144),
  "neck":Vector4(.424,.392,.204,.554),"bill":Vector4(.557,.606,.669,.905),
  "tip":Vector3(0.,.535,.902),"crest":Vector4(.734,.256,.71,.923),
  "tail":Vector2(-.353,-.378),"stride":Vector2(.90,1.21),"tone":1.19,"toe_curl":-.285,
 },
 CARDINAL: {
  "kind":3,"sole":Vector3(.148,-.628,.320),"ankle":Vector2(-.509,.245),
  "knee":Vector2(-.420,.139),"hip":Vector2(-.414,.149),
  "neck":Vector4(.349,.465,.117,.454),"bill":Vector4(.465,.490,.682,.849),
  "tip":Vector3(0.,.468,.846),"crest":CardinalDisplay.CREST,
  "tail":Vector2(-.394,-.345),"stride":Vector2(.77,1.07),"tone":1.35,
  "hop_height":.168,"cadence":5.05,"nod":.34,"lean":1.005,"tail_rest":.60,
 },
 BLUEBIRD: {
  "kind":4,"sole":Vector3(.161,-.887,.076),"ankle":Vector2(-.644,-.039),
  "knee":Vector2(-.471,-.121),"hip":Vector2(-.445,-.110),
  "neck":Vector4(.496,.477,.217,.641),"bill":Vector4(.650,.665,.724,.956),
  "tip":Vector3(0.,.655,.952),"crest":Vector4(.70,.325,.84,.91),
  "tail":Vector2(-.435,-.431),"stride":Vector2(.69,1.05),"tone":1.48,
  "hop_height":.119,"cadence":5.65,"nod":.40,"lean":.984,"tail_rest":.14,
 },
 SPARROW: {
  "kind":5,"sole":Vector3(.215,-.715,.322),"ankle":Vector2(-.604,.248),
  "knee":Vector2(-.512,.143),"hip":Vector2(-.492,.21),
  "neck":Vector4(.535,.615,.251,.649),"bill":Vector4(.664,.682,.774,.952),
  "tip":Vector3(0.,.671,.949),"crest":Vector4(.68,.54,.76,.83),
  "tail":Vector2(-.407,-.505),"stride":Vector2(.63,.86),"tone":1.57,
  "hop_height":.104,"cadence":6.0,"nod":.37,"lean":1.092,"tail_rest":.076,"toe_curl":-.50,"torso_lean":.80,
 },
 ROBIN: {
  "kind":7,"sole":Vector3(.186,-.874,.45),"ankle":Vector2(-.738,.271),
  "knee":Vector2(-.526,.075),"hip":Vector2(-.435,.035),
  "neck":Vector4(.500,.530,.224,.682),"bill":Vector4(.752,.786,.782,.946),
  "tip":Vector3(0.,.760,.946),"crest":Vector4(.77,.57,.72,.86),
  "tail":Vector2(-.421,-.528),"stride":Vector2(.88,1.24),"tone":1.29,
  "nod":.43,"lean":1.065,"head_drop":.060,"torso_lean":.87,"leg_width":1.18,
  "shoulder":Vector3(.26,.262,.208),
 },
 QUAIL: {
  "kind":6,"sole":Vector3(.244,-.912,.075),"ankle":Vector2(-.834,-.063),
  "knee":Vector2(-.651,-.204),"hip":Vector2(-.644,-.069),
  "neck":Vector4(.525,.476,.216,.649),"bill":Vector4(.660,.686,.703,.941),
  "tip":Vector3(0.,.666,.937),"crest":Vector4(.72,.35,.88,.92),
  "tail":Vector2(.264,-.585),"stride":Vector2(.78,1.08),"tone":1.25,
  "nod":.59,"lean":.904,"leg_width":2.04,"torso_lean":.66,"head_drop":.074,
 },
}

static var leaf: AudioStreamWAV
static var seed_click: AudioStreamWAV
var source: String
var visual: MeshInstance3D
var coat: ShaderMaterial
var fit: Dictionary
var bind_pose: Transform3D
var voice: AudioStreamPlayer3D
var seed_voice: AudioStreamPlayer3D
var last_meal_age := -1.
var food: Node3D
var food_ground := Vector3.ZERO
var worm: Array[MeshInstance3D] = []
var clock := 0.
var phase := 0.
var effort := 0.
var air := 0.
var heave := 0.
var contact := -1
var scratching := false
var was_hopping := false
var landed := false
var left := Vector3.ZERO
var right := Vector3.ZERO
var head := Vector4.ZERO
var bill := Vector3.ZERO
var crest := 0.
var gape := 0.
var jay_cache: JayCache
var quail_dust: QuailDust
var cardinal_display: CardinalDisplay
var bluebird_preen: BluebirdPreen


func bind(model: MeshInstance3D, id: String) -> void:
 source = id
 visual = model
 coat = model.material_override as ShaderMaterial
 fit = FITS[id]
 bind_pose = model.transform
 coat.set_shader_parameter(&"ground_bird_kind",fit.kind)
 coat.set_shader_parameter(&"ground_bird_sole",fit.sole)
 coat.set_shader_parameter(&"ground_bird_ankle",fit.ankle)
 coat.set_shader_parameter(&"ground_bird_knee",fit.knee)
 coat.set_shader_parameter(&"ground_bird_hip",fit.hip)
 coat.set_shader_parameter(&"ground_bird_neck",fit.neck)
 coat.set_shader_parameter(&"ground_bird_bill",fit.bill)
 coat.set_shader_parameter(&"ground_bird_crest",fit.crest)
 coat.set_shader_parameter(&"ground_bird_tail",fit.tail)
 coat.set_shader_parameter(&"ground_bird_toe_curl",fit.get("toe_curl",0.))
 coat.set_shader_parameter(&"ground_bird_leg_width",fit.get("leg_width",1.))
 coat.set_shader_parameter(&"ground_bird_torso_lean",fit.get("torso_lean",1.))
 if leaf==null:leaf = Audio._footfall(false)
 voice = AudioStreamPlayer3D.new()
 voice.name = "GroundBirdFootfall"
 voice.stream = leaf
 voice.max_distance = 5.8
 voice.unit_size = .64
 voice.volume_db = -29. if source==CROW else (-32. if source==JAY else -35.)
 voice.pitch_scale = fit.tone
 visual.add_child(voice)
 if source in [JAY,CARDINAL]:
  food = Node3D.new()
  visual.add_child(food)
  var sole: Vector3 = fit.sole
  if source==JAY:
   food.name = "JayAcorn"
   Feeding._acorn(food)
   food.scale = Vector3.ONE*.70
   var peak := _bill_at(JayCache.PICK_POSE)
   var place := _bill_at(JayCache.PLACE_POSE)
   var litter := _bill_at(JayCache.LEAF_POSE)
   food_ground = Vector3(peak.x,sole.y+.044,peak.z)
   var depression := Vector3(place.x,sole.y+.043,place.z)
   var leaf_ground := Vector3(litter.x,sole.y+.012,litter.z-.077)
   if seed_click==null:seed_click = _make_seed_click()
   jay_cache = JayCache.new()
   jay_cache.bind(model,food,food_ground,depression,leaf_ground,seed_click,leaf)
  else:
   food.name = "SunflowerSeed"
   if seed_click==null:seed_click = _make_seed_click()
   seed_voice = AudioStreamPlayer3D.new()
   seed_voice.name = "SeedCrack"
   seed_voice.stream = seed_click
   seed_voice.max_distance = 2.7
   seed_voice.unit_size = .4
   seed_voice.volume_db = -25.
   visual.add_child(seed_voice)
   var shape := SphereMesh.new()
   shape.radius = .027
   shape.height = .112
   shape.radial_segments = 8
   shape.rings = 4
   var seed := Feeding._part(food,shape,Color("#34302d"))
   seed.rotation.z = PI*.5
   seed.scale.z = .65
   var peak := _bill_at(Vector4(fit.nod,0.,0.,fit.lean))
   food_ground = Vector3(peak.x,sole.y+.019,peak.z)
  food.hide()
 if source==ROBIN:_mount_robin_worm()
 if source==CARDINAL:
  cardinal_display = CardinalDisplay.new()
  cardinal_display.bind(model)
 if source==BLUEBIRD:
  bluebird_preen = BluebirdPreen.new()
  bluebird_preen.bind(model)
 if source==QUAIL:
  quail_dust = QuailDust.new()
  quail_dust.bind(model,fit.sole,leaf)
 sample(0.,0.,false,false,0.,-1.,0.,0.)


func hops_on_ground() -> bool:
 return source not in [CROW,QUAIL,ROBIN]


func footing() -> Vector3:
 var sole: Vector3 = fit.sole
 return bind_pose*Vector3(0.,sole.y,sole.z)


func sample(delta: float, distance: float, flight: bool, real_hop: bool, hop_phase: float,
  meal_age: float, display: float, cue: float, wary := 0., simulated := false, dust_age := -1.,
  cardinal_age := -1., disturbed := false, preen_age := -1.) -> void:
 clock += delta
 var jay := source==JAY
 var cardinal := source==CARDINAL
 if cardinal:
  cardinal_display.sample(delta,cardinal_age,disturbed,flight,cue)
  cue = maxf(cue,cardinal_display.note)
 var bluebird := source==BLUEBIRD
 var sparrow := source==SPARROW
 var quail := source==QUAIL
 if quail:quail_dust.sample(delta,dust_age)
 var hops := hops_on_ground()
 var unit := bind_pose.basis.x.length()
 var speed := distance/maxf(.001,delta*unit)
 if bluebird:
  bluebird_preen.sample(preen_age,delta,not flight and not real_hop and not disturbed and speed<BluebirdPreen.MAX_SPEED)
 var step_size: Vector2 = fit.stride
 var length := lerpf(step_size.x,step_size.y,smoothstep(1.35,3.8,speed))
 var advance := minf(.67,distance/(length*unit)) if not flight and not real_hop else 0.
 if hops:advance = minf(advance,float(fit.get("cadence",4.55))*delta)
 var previous := phase
 phase = fposmod(phase+advance,1.)
 effort = move_toward(effort,smoothstep(.018,.56,speed) if not flight and not real_hop else 0.,delta*9.3)
 var moving := effort
 air = move_toward(air,float(flight),delta*8.)
 landed = was_hopping and not real_hop and not flight
 was_hopping = real_hop
 contact = -1
 scratching = false
 var bound := smoothstep(.22,.47,phase)*(1.-smoothstep(.59,1.,phase)) if simulated and hops else 0.
 var takeoff := smoothstep(.03,.33,hop_phase)*(1.-smoothstep(.56,.95,hop_phase)) if real_hop else 0.
 var spring := maxf(bound*moving,takeoff)
 heave = float(fit.get("hop_height",.231))*bound*moving
 var step_phase := fposmod(phase*2.,1.)
 var still := 1.-smoothstep(.26,.64,speed)
 var duration := ROBIN_FEED_TIME if source==ROBIN else (JayCache.TIME if jay else .885)
 var feeding := meal_age>=0. and meal_age<duration
 var caching := jay and feeding and still>.72 and air<.10 and not real_hop
 var cache_pose := JayCache.motion(meal_age) if caching else Vector3.ZERO
 var peck := _meal_peck(meal_age)*still*(1.-air) if feeding else 0.
 if jay:peck = cache_pose.x
 var crack := 0.
 if cardinal and feeding:
  crack = maxf(_pulse(meal_age,SEED_CRACKS[0],.023,.043),_pulse(meal_age,SEED_CRACKS[1],.023,.043))*still*(1.-air)
 for side in 2:
  var landing_phase := .5*float(side)
  var next := fposmod(landing_phase-previous,1.)
  var path := Feet.paw(fposmod(phase-landing_phase,1.),.63,length,.139)*moving
  if hops:
   path = Vector3(-.142*spring+.046*maxf(0.,1.-hop_phase)*takeoff,.141*spring,.51*spring)
  elif real_hop:
   path = Vector3(-.177*takeoff,.139*takeoff,.42*takeoff)
  elif advance>.00001 and next>.00001 and next<=advance and moving>.54:
   contact = side
  if quail and feeding and still>.64 and air<.1:
   var touch: float = QUAIL_SCRATCH[side]
   var stroke := meal_age-touch
   var reach := smoothstep(-.098,-.031,stroke)
   var rake := smoothstep(0.,.067,stroke)
   var reset := smoothstep(.070,.101,stroke)
   path += Vector3((.236*reach-.57*rake)*(1.-reset),
    .075*_pulse(stroke,-.041,.05,.039)+.061*_pulse(stroke,.081,.015,.031),.16*rake*(1.-reset))
   if last_meal_age>=0. and last_meal_age<touch and stroke>=0. and stroke<.055:
    contact = side
    scratching = true
  if quail:path += quail_dust.feet[side]
  var tuck := Vector3(-.193,.277,.67) if hops else Vector3(-.278,.289,.52)
  path = path.lerp(tuck,air)
  if side==0:left = path
  else:right = path
 if landed or (hops and simulated and moving>.52 and phase<previous):contact = 1
 var gaze := .085*sin(clock*2.3)*(1.-absf(wary))+.38*wary
 if jay:gaze += .35*display*sin(clock*5.9)
 if sparrow:gaze += .32*display*sin(clock*8.3)
 var bob := .038*spring if hops else Feet.paw(step_phase,.64,.23,.0).x*moving
 if source==ROBIN:
  gaze += (.43*display+.12*still)*sin(clock*5.3)
  bob *= 1.15
 var lean := float(fit.get("lean",.995 if jay else .967))*peck-.065*cue
 var glance := _pulse(meal_age,.091,.078,.066)*still*(1.-air) if bluebird and feeding else 0.
 if quail and feeding:glance = .82*_pulse(meal_age,.30,.27,.18)*still*(1.-air)
 var swallow := _pulse(meal_age,.678,.035,.094)*still*(1.-air) if cardinal and feeding else 0.
 if source==ROBIN and feeding:
  glance = .92*_pulse(meal_age,.12,.108,.11)*still*(1.-air)
  swallow = .90*_pulse(meal_age,.833,.11,.19)*still*(1.-air)
 var resting_head := .022*sin(clock*3.1)*(1.-peck) if cardinal or bluebird or sparrow or quail else .022*sin(clock*3.1)
 var nod := float(fit.get("nod",.295))*peck-.182*cue-.44*air+resting_head+.14*glance-.105*swallow
 if caching:nod = .295*peck
 var turn := gaze*(1.-peck)-.15*glance
 if cardinal:
  turn += cardinal_display.glance
  nod += cardinal_display.nod
 if caching:
  var focus := smoothstep(0.,.08,meal_age)*(1.-smoothstep(1.63,JayCache.TIME,meal_age))
  turn = lerpf(turn,cache_pose.y,focus)
 head = Vector4(nod,bob-.03*cue,turn,lean)
 var alert := maxf(display,maxf(.91*absf(wary),.84*cue))
 if caching:alert = maxf(alert,.38*(1.-peck)*smoothstep(.40,.54,meal_age)*(1.-smoothstep(.69,.83,meal_age)))
 crest = lerpf(-.42,.28,alert) if jay else (cardinal_display.height if cardinal else 0.)
 gape = cue*(.255 if jay else .29)+peck*.085-.19*float(jay)*(1.-cue)
 if caching:gape = -.19+cache_pose.z
 if cardinal:gape += .18*crack+.13*peck
 if quail:gape += .11*cue+.055*peck
 if bluebird:gape += .12*peck
 if bluebird and bluebird_preen.amount>0.:
  head *= 1.-bluebird_preen.amount
  gape = lerpf(gape,.088*bluebird_preen.comb,bluebird_preen.amount)
 var tail := (.40 if jay else .026)*(1.-air)-.082*spring
 if cardinal or bluebird or sparrow:
  tail += float(fit.tail_rest)*(1.-.52*air)+.12*peck+.105*glance
 if sparrow:tail += .22*maxf(display,absf(wary))*pow(maxf(0.,sin(clock*20.)),2.)
 if source==ROBIN:
  tail += .085*moving*sin(TAU*step_phase)+.126*glance+.30*peck
  var head_tilt := (.23*display*sin(clock*5.3)+.31*glance)*(1.-air)
  coat.set_shader_parameter(&"robin_head_tilt",head_tilt)
  gape += .085*swallow
 if quail:
  coat.set_shader_parameter(&"quail_dust",quail_dust.pose)
  coat.set_shader_parameter(&"ground_bird_ruffle",.118*maxf(quail_dust.pose.z,quail_dust.pose.w))
 coat.set_shader_parameter(&"ground_bird_head",head)
 coat.set_shader_parameter(&"ground_bird_left",left)
 coat.set_shader_parameter(&"ground_bird_right",right)
 var drop := peck*float(fit.get("head_drop",0.))
 coat.set_shader_parameter(&"ground_bird_action",Vector4(gape,crest,tail,drop))
 bill = _bill_at(head,drop)
 if cardinal:cardinal_display.sound_from(bill)
 if bluebird and bluebird_preen.amount>0.:
  bill = bluebird_preen.bill_position(bill)
  bluebird_preen.contact_at(bill)
 if source==ROBIN:
  _pose_robin_worm(meal_age,feeding and still>.74 and air<.08)
 elif jay_cache:
  jay_cache.sample(meal_age,caching,bill,head)
 elif food:
  food.visible = feeding and still>.64 and air<.1 and (not cardinal or meal_age<.69)
  food.position = food_ground
  if cardinal and meal_age>=.237:
   food.position = bill+Vector3(0.,-.017,.024)
   food.rotation.x = -.28*crack
   if food.visible and last_meal_age>=0. and visual.is_visible_in_tree():
    for mark: float in SEED_CRACKS:
     if last_meal_age<mark and meal_age>=mark:
      seed_voice.position = food.position
      seed_voice.play()
 last_meal_age = meal_age
 if contact>=0 and visual.is_visible_in_tree():
  var sole: Vector3 = fit.sole
  var path := left if contact==0 else right
  if quail:
   voice.pitch_scale = float(fit.tone)*(.61 if scratching else 1.)
   voice.volume_db = -29. if scratching else -35.
  voice.position = Vector3(sole.x*(-1. if contact==0 else 1.),sole.y+path.y,sole.z+path.x)
  voice.play()


func _mount_robin_worm() -> void:
 food = Node3D.new()
 food.name = "RobinEarthworm"
 visual.add_child(food)
 var shape := SphereMesh.new()
 shape.radius = .026
 shape.height = .052
 shape.radial_segments = 8
 shape.rings = 4
 for segment in WORM_SEGMENTS:
  var skin := Color("#855849") if segment in [3,4] else Color("#6a4037")
  worm.append(Feeding._part(food,shape,skin))
 food.hide()
 var peak := _bill_at(Vector4(fit.nod,0.,0.,fit.lean),fit.head_drop)
 food_ground = Vector3(peak.x,float(fit.sole.y)+.020,peak.z)
 seed_voice = AudioStreamPlayer3D.new()
 seed_voice.name = "RobinSoilContact"
 seed_voice.stream = leaf
 seed_voice.volume_db = -33.
 seed_voice.pitch_scale = 1.43
 seed_voice.max_distance = 3.1
 seed_voice.unit_size = .4
 visual.add_child(seed_voice)


func _pose_robin_worm(age: float, active: bool) -> void:
 food.visible = active and age>=ROBIN_PROBE-.023 and age<.927
 if not food.visible:return
 var pull := smoothstep(ROBIN_PROBE,ROBIN_PROBE+.116,age)
 var swallow := 1.-.95*smoothstep(.717,.925,age)
 food.position = food_ground.lerp(bill+Vector3(0.,-.011,.018),pull)
 for index in worm.size():
  var t := float(index)/(worm.size()-1)
  var length := t*swallow
  var taper := lerpf(.98,.53,t)*swallow
  worm[index].position = Vector3(.070*sin(length*3.8-clock*13.)*length,
   -.276*length*pull,.380*length-.268*length*pull)
  worm[index].scale = Vector3(taper,taper,taper+(.27*swallow*(1.-pull)))
 if last_meal_age>=0. and last_meal_age<ROBIN_PROBE and age>=ROBIN_PROBE and age-ROBIN_PROBE<.08 and visual.is_visible_in_tree():
  seed_voice.position = food_ground
  seed_voice.play()


static func _make_seed_click() -> AudioStreamWAV:
 const RATE := 24000
 const SAMPLES := 576
 var random := RandomNumberGenerator.new()
 random.seed = 2101
 var data := PackedByteArray()
 data.resize(SAMPLES*2)
 var prior := 0.
 for index in SAMPLES:
  var time := float(index)/RATE
  var grain := random.randf_range(-1.,1.)
  var envelope := smoothstep(0.,.00075,time)*exp(-time*263.)*(1.-smoothstep(.018,.023,time))
  var tap := .64*(grain-prior)+.36*sin(TAU*2580.*time)
  data.encode_s16(index*2,roundi(tap*envelope*14500.))
  prior = grain
 var stream := AudioStreamWAV.new()
 stream.format = AudioStreamWAV.FORMAT_16_BITS
 stream.mix_rate = RATE
 stream.data = data
 return stream


func _meal_peck(age: float) -> float:
 if source==CARDINAL:return _pulse(age,.237,.155,.142)
 if source==BLUEBIRD:return _pulse(age,.196,.070,.092)
 if source==SPARROW:
  return maxf(_pulse(age,.163,.086,.105),maxf(_pulse(age,.355,.081,.102),_pulse(age,.592,.087,.136)))
 if source==ROBIN:return _pulse(age,ROBIN_PROBE,.192,.258)
 if source==QUAIL:return maxf(_pulse(age,.544,.163,.137),.96*_pulse(age,.758,.096,.119))
 return maxf(_pulse(age,.213,.145,.16),_pulse(age,.614,.145,.16))


static func _pulse(age: float, peak: float, reach: float, reset: float) -> float:
 return smoothstep(peak-reach,peak,age)*(1.-smoothstep(peak+.026,peak+reset,age))


func _bill_at(pose: Vector4,drop := 0.) -> Vector3:
 var neck: Vector4 = fit.neck
 var pivot := Vector2(neck.x,neck.y)
 var hip: Vector2 = fit.hip
 var tip: Vector3 = fit.tip
 var beak := (Vector2(tip.y,tip.z)-pivot).rotated(pose.x)+pivot+Vector2(0.,pose.y)
 var turn := Vector2(0.,beak.y-neck.y).rotated(pose.z)
 beak = (Vector2(beak.x,turn.y+neck.y)-hip).rotated(pose.w)+hip
 return Vector3(turn.x,beak.x-drop,beak.y)
