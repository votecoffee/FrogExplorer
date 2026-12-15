extends RefCounted
## Player timing for the same fitted skins used by woodland_edge_fauna.
## All joint offsets are in model space. Stance targets stay in world space.

const Pose := preload("res://scripts/woodland_grazer.gd")
const Rodent := preload("res://scripts/woodland_rodent.gd")
const DEER_FEED := 1.64
const RABBIT_FEED := 1.18
const FLAG := 1.46
const LISTEN := 1.33
const THUMP := .72
const SNORT := .84
const IMPACTS := [.155,.405]
const TROT_START := .63
const TROT_FULL := .90
const RABBIT_FORE_CONTACT := .84
const RABBIT_HIND_CONTACT := .95

static var hoof_fall: AudioStreamWAV
static var paw_fall: AudioStreamWAV

var rig: Dictionary
var deer: bool
var body: Node3D
var clock := 0.
var phase := 0.
var effort := 0.
var spring := 0.
var fast_gait := 0.
var land_step := AudioStreamPlayer3D.new()
var air_last_frame := false
var fore_float := 0.
var hind_float := 0.
var float_height := 0.
var on_dry_land := false
var meal := Vector3.INF
var bite := AudioStreamPlayer3D.new()
var last_heading := NAN
var stance := PackedVector3Array()
var swinging := [false,false,false,false]


func _init(model: Dictionary) -> void:
 rig = model
 body = rig.node
 deer = rig.has("buck")
 rig.alert = 0.
 bite.name = "CropLeaves"
 bite.stream = Rodent.Voice.synthesize(Rodent.CHEW,418 if deer else 430)
 bite.pitch_scale = .78 if deer else 1.24
 bite.volume_db = -14.
 bite.unit_size = 2.
 bite.max_distance = 10.
 rig.head.add_child(bite)
 land_step.name = "Footfalls"
 if deer and not hoof_fall:hoof_fall = _footfall(true)
 if not deer and not paw_fall:paw_fall = _footfall(false)
 land_step.stream = hoof_fall if deer else paw_fall
 land_step.max_polyphony = 4
 land_step.max_distance = 8.
 land_step.unit_size = 1.4
 body.add_child(land_step)
 release()


func release() -> void:
 stance.resize(4)
 stance.fill(Vector3.INF)
 swinging.fill(false)
 last_heading = NAN
 phase = 0.
 effort = 0.
 spring = 0.
 fast_gait = 0.
 air_last_frame = false
 fore_float = 0.
 hind_float = 0.
 float_height = 0.
 land_step.stop()
 meal = Vector3.INF


# Two short resonant impacts, timed to the descending hind foot. An initial
# high-frequency tick gives way to a lower, damped ground vibration.
static func thumps() -> AudioStreamWAV:
 var sound := AudioStreamWAV.new()
 sound.format = AudioStreamWAV.FORMAT_16_BITS
 sound.mix_rate = 22050
 var noise := RandomNumberGenerator.new()
 noise.seed = 430
 var samples := PackedByteArray()
 samples.resize(2*roundi(sound.mix_rate*.64))
 for strike in IMPACTS.size():
  var start := roundi(IMPACTS[strike]*sound.mix_rate)
  var grain := 0.
  for i in roundi(.2*sound.mix_rate):
   var t := float(i)/sound.mix_rate
   grain = lerpf(grain,noise.randf_range(-1.,1.),.56)
   var tone := sin(TAU*((92.+7.*strike)*t+.92*(1.-exp(-t*80.))))
   var pulse := .63*tone*exp(-t*33.)+.34*grain*exp(-t*77.)
   var gain := smoothstep(0.,.002,t)*(1.-smoothstep(.15,.2,t))*(1.-.17*strike)
   samples.encode_s16(2*(start+i),roundi(32767.*pulse*gain))
 sound.data = samples
 return sound


# A short contact noise softened by leaf litter. The compressed thud is
# stronger on the hoof and the higher air noise is stronger on the paw.
static func _footfall(hard: bool) -> AudioStreamWAV:
 var sound := AudioStreamWAV.new()
 sound.format = AudioStreamWAV.FORMAT_16_BITS
 sound.mix_rate = 24000
 var wave := PackedByteArray()
 wave.resize(roundi(.102*sound.mix_rate)*2)
 var rng := RandomNumberGenerator.new()
 rng.seed = 935 if hard else 502
 var low := 0.
 for i in range(wave.size()/2):
  var t := float(i)/sound.mix_rate
  var noise := rng.randf_range(-1.,1.)
  low = lerpf(low,noise,.29)
  var impact := sin(TAU*(88.*t+.53*(1.-exp(-96.*t))))
  var crush := (.51*impact+.26*low) if hard else (.16*impact+.57*low)
  var litter := (noise-low)*(.13 if hard else .24)*exp(-t*64.)
  var gain := smoothstep(0.,.003,t)*(1.-smoothstep(.065,.102,t))
  wave.encode_s16(i*2,roundi(32767.*gain*(crush*exp(-t*38.)+litter)))
 sound.data = wave
 return sound


func _step(at: Vector3, force: float, tone: float) -> void:
 if not on_dry_land:return
 land_step.global_position = body.to_global(at)
 land_step.volume_db = lerpf(-28.,-15.,force)-(0. if deer else 6.)
 land_step.pitch_scale = tone
 land_step.play()


func _crossed(previous: float, current: float, contact: float) -> bool:
 if current<previous:return contact>previous or contact<=current
 return contact>previous and contact<=current


func paddle_tips() -> PackedVector3Array:
 var tips := PackedVector3Array()
 for i in 2:
  var foot: Node3D = rig.legs[i*2].hoof if deer else rig.forelegs[i].toe
  tips.append(foot.global_position)
 return tips


func animate(delta: float, motion: Vector3, swimming: bool, airborne: bool, jump: float,
  stroke: Vector3, action: String, left: float, floor_hit: Callable, water_y: float, dry: bool) -> void:
 clock += delta
 on_dry_land = dry
 var frame := body.global_basis.orthonormalized()
 var heading := atan2(frame.z.x,frame.z.z)
 var turn := 0. if not is_finite(last_heading) else angle_difference(last_heading,heading)
 last_heading = heading
 var speed := Vector2(motion.x,motion.z).length()
 var travel := maxf(speed*delta,absf(turn)*(.17 if deer else .084))
 var planted := not swimming and not airborne and jump<=0.
 var ahead := maxf(0.,motion.dot(-frame.z.slide(Vector3.UP).normalized()))
 var target_gait := smoothstep(TROT_START if deer else .27,TROT_FULL if deer else .75,ahead) if planted else 0.
 fast_gait = move_toward(fast_gait,target_gait,delta*3.3)
 if air_last_frame and not airborne and not swimming and jump>0.:
  _step(Vector3(0,0,-.25 if deer else -.10),.86,.93)
 air_last_frame = airborne and not swimming
 var drive := smoothstep(.0,.37,travel/maxf(.001,delta)) if planted else 0.
 if swimming:drive = clampf(stroke.y,0.,1.)
 effort = move_toward(effort,drive,delta*(6. if drive>effort else 4.8))
 var feed := 0.
 if action=="Wildlife_Feed" and planted:
  var duration := DEER_FEED if deer else RABBIT_FEED
  feed = smoothstep(0.,.36*duration,duration-left)*smoothstep(.0,.35*duration,left)
 else:
  meal = Vector3.INF
 var call := left if action=="Wildlife_Call" else 0.
 var gesture := left if action in ["Wildlife_Flag","Wildlife_Listen"] else 0.
 var reach := Vector3(0,.183 if deer else .065,-rig.reach)
 body.position = Vector3.UP*(water_y if swimming else 0.)
 body.rotation.x = 0.
 if meal.is_finite() and feed>0.:
  reach = body.to_local(meal)
 var cycle := clock*(2.35 if deer else 4.9)
 rig.jaw.rotation.x = -.11*feed*absf(sin(cycle*PI))
 var gather := smoothstep(.0,.17,jump)*(1.-smoothstep(.17,.27,jump))
 var land := smoothstep(.70,.84,jump)*(1.-smoothstep(.84,1.,jump))
 if deer:
  _doe(delta,travel,motion,turn,swimming,stroke,water_y,airborne,jump,gather,land,feed,reach,call,gesture,floor_hit)
 else:
  _cottontail(travel,motion,swimming,stroke,airborne,jump,gather,land,feed,reach,call,gesture)


func _doe(delta: float, travel: float, motion: Vector3, turn: float, swimming: bool, stroke: Vector3,
  water_y: float, airborne: bool, jump: float, gather: float, land: float, feed: float, reach: Vector3,
  call: float, gesture: float, floor_hit: Callable) -> void:
 var flag := smoothstep(.0,.20,FLAG-gesture)*smoothstep(.0,.46,gesture)
 var warn := smoothstep(0.,.13,SNORT-call)*smoothstep(.0,.31,call)
 var flight := smoothstep(.15,.31,jump)*(1.-smoothstep(.71,.92,jump))
 rig.alert = maxf(maxf(flag,warn),flight)
 Pose.browse(rig,feed,clock,reach)
 rig.neck.rotation.y = (.084*sin(clock*1.3)+.53*flag*sin((FLAG-gesture)*3.6))*(1.-feed)
 rig.head.rotation.x += .065*sin((SNORT-call)*18.)*warn-.19*flight
 rig.tail.rotation.y = .29*flag*sin((FLAG-gesture)*14.)
 var stamp := smoothstep(.04,.26,SNORT-call)*(1.-smoothstep(.26,.36,SNORT-call))*smoothstep(0.,.15,call)
 # The forequarters meet the water first and take weight first on the
 # bank. The hindquarters follow even when the player reverses mid-step.
 fore_float = move_toward(fore_float,float(swimming),delta*4.6)
 hind_float = move_toward(hind_float,fore_float,delta*2.7)
 if swimming:float_height = water_y
 if not swimming and (jump>0. or (airborne and fore_float+hind_float<=0.)):
  fore_float = 0.
  hind_float = 0.
  stance.fill(Vector3.INF)
  body.position.y = -(.069*gather+.078*land)*body.scale.y
  body.rotation.x = .115*gather+.13*flight-.20*smoothstep(.47,.76,jump)*(1.-smoothstep(.77,.90,jump))
  for leg in rig.legs:
   var fold := smoothstep(.16,.39,jump)*(1.-smoothstep(.49,.76,jump))
   var push := smoothstep(.17,.34,jump)*(1.-smoothstep(.43,.69,jump))
   var sweep := smoothstep(.44,.63,jump)*(1.-smoothstep(.68,.85,jump))
   var toe := Vector3(0,.19*push+.37*sweep,.27*push-.24*sweep) if leg.rear else Vector3(0,.39*fold+.13*sweep,.22*fold-.29*sweep)
   if airborne and jump<=0.:toe.y = .09
   toe.y += .069*gather+.078*land
   Pose.place_hoof(leg,leg.rest+toe,clampf(toe.y*2.6,0.,1.))
  return
 # Advance by distance to keep stance stable on the ground. At a trot,
 # advance each forefoot to the phase of its opposite hind hoof.
 var fore := smoothstep(0.,1.,fore_float)
 var hind := smoothstep(0.,1.,hind_float)
 var support := (fore+hind)*.5
 var walk_length := lerpf(.23,.45,smoothstep(.0,.7,Vector2(motion.x,motion.z).length()))
 var stride_length := lerpf(walk_length,.47,fast_gait)
 var swing_fraction := lerpf(.4,.49,fast_gait)
 phase = fposmod(phase+travel/stride_length*(1.-support),1.)
 var step_height := lerpf(.010,.033,fast_gait)*sin(phase*TAU*2.)*effort*body.scale.y
 var swim_bob := .005*body.scale.y*effort*sin(stroke.x*TAU*2.)
 body.position.y = lerpf(step_height,float_height+swim_bob,support)
 var trot_pitch := -.037*fast_gait+.045*sin(phase*TAU)*fast_gait
 var water_pitch := .056+.014*sin(stroke.x*TAU)*effort
 if not swimming:water_pitch += .25*(hind-fore)
 body.rotation.x = lerpf(trot_pitch,water_pitch,support)
 # A swimming whitetail keeps its muzzle low and extends the neck along
 # the surface. The skull counter-rotates as the neck lowers.
 var trot_nod := .056*fast_gait+.054*sin(phase*TAU*2.)*fast_gait
 rig.neck.rotation.x = lerpf(rig.neck.rotation.x+trot_nod,-.795,fore)
 rig.neck.rotation.y *= 1.-.80*fore
 rig.head.rotation.x = lerpf(rig.head.rotation.x,.80+.035*warn,fore)
 rig.joints.Collar.rotation.x = lerpf(rig.joints.Collar.rotation.x,-.19,fore)
 rig.tail.rotation.x = lerpf(rig.tail.rotation.x,1.72,support)
 var heading := body.global_basis.orthonormalized()
 var ahead := (heading.inverse()*motion.slide(Vector3.UP)).limit_length(1.)
 var stride := ahead.normalized()*(stride_length*.30/body.scale.x)*smoothstep(.0,.26,ahead.length())
 var size := body.global_basis.x.length()/body.scale.x
 for i in 4:
  var leg: Dictionary = rig.legs[i]
  var paddle_amount := hind if leg.rear else fore
  var angle := TAU*stroke.x+(PI if i==1 or i==2 else 0.)
  var kick := Vector3(0,.17+.14*sin(angle)*effort,
   (.14 if leg.rear else .06)+(.24 if leg.rear else .20)*cos(angle)*effort)
  var paddle_contact: Vector3 = leg.rest+kick
  var paddle_lift := .68+.28*sin(angle)*effort
  if paddle_amount>=.999:
   stance[i] = Vector3.INF
   swinging[i] = false
   _shore_hoof(leg,paddle_contact,paddle_lift,floor_hit,size)
   continue
  var offset := (.5 if leg.side<0. else 0.)+(.0 if leg.rear else .25+.25*fast_gait)
  var t := fposmod(phase-offset,1.)
  var home := body.to_global(leg.rest)
  if not stance[i].is_finite() or home.distance_to(stance[i])>.46*size:
   stance[i] = home
   swinging[i] = false
   leg.early = false
   leg.erase("start")
  # Starting from a square stance or changing direction can exhaust a
  # leg's reach before its scheduled swing. Lift early instead of sliding.
  if t>=swing_fraction and not swinging[i] and home.distance_to(stance[i])>(.129+.055*fast_gait)*size:
   leg.early = true
   leg.start = t
  if t<swing_fraction:leg.early = false
  var lift := 0.
  var shoe := stance[i]
  var landed := false
  if (t<swing_fraction or leg.early) and travel>.00001:
   var fraction := smoothstep(leg.start,1.+swing_fraction,t) if leg.early else smoothstep(.0,swing_fraction,t)
   if t<swing_fraction and leg.has("start"):
    fraction = smoothstep(leg.start,1.+swing_fraction,t+1.)
   var lead := stride+Vector3.UP.cross(leg.rest)*clampf(turn*7.,-.18,.18)
   shoe = stance[i].lerp(body.to_global(leg.rest+lead),fraction)
   lift = sin(PI*fraction)*effort
   swinging[i] = true
  elif swinging[i]:
   # Finish at the actual last swing target on a stop or a reversal.
   shoe = leg.last
   leg.erase("start")
   leg.early = false
   swinging[i] = false
   stance[i] = shoe
   landed = travel>.0015
  var contact := body.to_local(shoe)
  contact.y = leg.rest.y-body.position.y/body.scale.y
  if floor_hit.is_valid():
   var bed: Dictionary = floor_hit.call(shoe,size)
   if not bed.is_empty() and absf(bed.position.y-shoe.y)<.1*size:
    shoe.y = bed.position.y+leg.rest.y*body.global_basis.y.length()
    contact = body.to_local(shoe)
  leg.last = body.to_global(contact)
  if i==0:lift = maxf(lift,stamp*(1.-effort))
  contact.y += (.127+.091*fast_gait)*lift
  if paddle_amount>0.:
   _shore_hoof(leg,contact.lerp(paddle_contact,paddle_amount),lerpf(lift,paddle_lift,paddle_amount),floor_hit,size)
  else:
   Pose.place_hoof(leg,contact,lift)
  if landed and paddle_amount<.05:_step(contact,effort,1.03 if leg.rear else .94)


func _shore_hoof(leg: Dictionary, contact: Vector3, lift: float, floor_hit: Callable, size: float) -> void:
 if floor_hit.is_valid():
  var point := body.to_global(contact)
  var anchor: Node3D = body.get_parent()
  # Cast from the collision body's height. The foot can already be
  # below the bank when its last stroke swings forward into the shallows.
  var probe := Vector3(point.x,anchor.global_position.y,point.z)
  var bed: Dictionary = floor_hit.call(probe,size)
  if not bed.is_empty():
   var sole: float = bed.position.y+leg.rest.y*body.global_basis.y.length()
   point.y = maxf(point.y,sole)
   contact = body.to_local(point)
 Pose.place_hoof(leg,contact,lift)


func _cottontail(travel: float, motion: Vector3, swimming: bool, stroke: Vector3,
  airborne: bool, jump: float, gather: float, land: float, feed: float, reach: Vector3,
  call: float, gesture: float) -> void:
 var listen := smoothstep(.0,.24,LISTEN-gesture)*smoothstep(.0,.35,gesture)
 var alert := smoothstep(.0,.13,THUMP-call)*smoothstep(.0,.22,call)
 rig.alert = maxf(listen,alert)
 var thrust := 0.
 var tuck := 0.
 var stretch := 0.
 spring = 0.
 if swimming:
  phase = 0.
  body.rotation.x = .14
 elif airborne or jump>0.:
  phase = 0.
  thrust = smoothstep(.16,.38,jump)*(1.-smoothstep(.45,.64,jump))
  tuck = smoothstep(.45,.66,jump)*(1.-smoothstep(.71,.92,jump))
  stretch = smoothstep(.24,.52,jump)*(1.-smoothstep(.74,.92,jump))
  spring = smoothstep(.13,.36,jump)*(1.-smoothstep(.60,.88,jump))
 elif travel>.00001 or effort>.0:
  var prior := phase
  var bound_length := lerpf(.21,.40,fast_gait)
  phase = fposmod(phase+travel/bound_length,1.)
  var flight := smoothstep(.07,.86,phase)
  spring = sin(PI*flight)*effort*(1.-feed)
  if effort>.27 and travel>.0015:
   if _crossed(prior,phase,RABBIT_FORE_CONTACT):_step(Vector3(0,0,-.10),.56,1.21)
   if _crossed(prior,phase,RABBIT_HIND_CONTACT):_step(Vector3(0,0,.08),.73,1.06)
  gather = smoothstep(.0,.11,phase)*(1.-smoothstep(.11,.22,phase))*effort
  thrust = smoothstep(.20,.43,phase)*(1.-smoothstep(.43,.69,phase))*effort
  tuck = smoothstep(.46,.70,phase)*(1.-smoothstep(.72,.94,phase))*effort
  stretch = smoothstep(.25,.57,phase)*(1.-smoothstep(.65,.83,phase))*effort
  land = smoothstep(.72,.86,phase)*(1.-smoothstep(.86,1.,phase))*effort
  # Move the skin over the planted paws during compression. Recover that
  # distance in flight, leaving collision and camera movement continuous.
  var course := body.global_basis.orthonormalized().inverse()*motion.slide(Vector3.UP)
  body.position -= course.normalized()*(bound_length*(flight-phase)*effort)
  body.position.y = lerpf(.060,.153,fast_gait)*spring*body.scale.y
  thrust *= lerpf(.57,1.,fast_gait)
  tuck *= lerpf(.54,1.,fast_gait)
 else:phase = 0.
 if not swimming:body.rotation.x = .13*thrust-.11*stretch-.03*land-.022*gather
 Pose.hop(rig,gather,thrust,tuck,stretch,land)
 # The hind paws land together. One forepaw reaches a little ahead of
 # the other on ordinary hops, matching the stagger in cottontail tracks.
 if not swimming and not airborne and jump<=0.:
  # Collect the hind paws while the front paws take the landing load.
  # Lower them together under the haunches at the end of recovery.
  var hind_clearance := .022*smoothstep(.66,.77,phase)*(1.-smoothstep(.86,.95,phase))*effort
  for leg in rig.hindlegs:leg.upper.position.y += hind_clearance
  var stagger := .096*stretch*(1.-.38*fast_gait)
  rig.forelegs[0].upper.rotation.x += stagger
  rig.forelegs[1].upper.rotation.x -= stagger
 Pose.nibble(rig,clock,feed,reach,spring)
 rig.neck.rotation.y = (.10*sin(1.63*clock)+.68*listen*sin(4.35*(LISTEN-gesture)))*(1.-feed)
 rig.head.rotation.x += .16*listen
 for i in 2:
  rig.ears[i].rotation.y = (.35 if i else -.35)*listen
  if swimming:
   var angle := stroke.x*TAU+i*PI
   var fore: Dictionary = rig.forelegs[i]
   var hind: Dictionary = rig.hindlegs[i]
   fore.upper.rotation.x = .62*cos(angle)*effort
   fore.lower.rotation.x = .25+.47*sin(angle)*effort
   hind.upper.rotation.x = -.28-.28*cos(angle)*effort
   hind.foot.rotation.x = -.52-.65*sin(angle)*effort
  elif call>0.:
   var until: float = IMPACTS[i]-(THUMP-call)
   var lift := smoothstep(.0,.041,until)*(1.-smoothstep(.041,.147,until))
   rig.hindlegs[i].upper.position.y += .033*lift
   rig.hindlegs[i].foot.rotation.x += .21*lift
