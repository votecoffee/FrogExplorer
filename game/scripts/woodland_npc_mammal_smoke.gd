extends SceneTree

const CanidGait := preload("res://scripts/woodland_canid_gait.gd")
const MustelidMotion := preload("res://scripts/woodland_mustelid_motion.gd")
const FelineMotion := preload("res://scripts/woodland_feline_motion.gd")
const SkunkGrubbing := preload("res://scripts/woodland_skunk_grubbing.gd")
const NPC := preload("res://animals/woodland_npc.tscn")
const CaribouRig := preload("res://animals/caribou_rig.tscn")
const Calls := preload("res://scripts/woodland_mammal_calls.gd")
const Guide := preload("res://scripts/woodland_field_guide.gd")
const CARDS := ["American black bear","American mink","American red squirrel","Bobcat","Canada lynx","Caribou","Coyote","Eastern fox squirrel",
 "Elk","Field mouse","Groundhog","Moose",
 "North American beaver","North American porcupine","North American river otter","Pine marten","Raccoon","Red fox","Striped skunk"]
const STEP := .025
var checks := 0
var failures := PackedStringArray()


func _initialize() -> void:
 _run.call_deferred()


func _check(passed: bool, reason: String) -> void:
 checks += 1
 if not passed:
  failures.append(reason)
  print("FAIL ",reason)


func _create(stage: Node3D, source: String) -> Node3D:
 var npc: Node3D = NPC.instantiate()
 npc.species = source
 var wet := source=="river-otter"
 if wet:
  npc.water_at = func(_x: float, _z: float) -> float: return 0.0
 npc.ground_at = func(point: Vector3) -> Dictionary:
  return {"position":Vector3(point.x,-1.7 if wet else 0.0,point.z),"normal":Vector3.UP}
 stage.add_child(npc)
 npc.set_physics_process(false)
 return npc


func _advance(npc: Node3D, steps: int) -> void:
 for tick in steps:
  npc._physics_process(STEP)


func _near(npc: Node3D) -> void:
 npc.notice(npc.body.global_position+Vector3(.12,0,0))


func _quiet(npc: Node3D) -> bool:
 return not npc.mammal_voice.playing and is_inf(npc.mammal_voice.call_age)


func _check_alarm(npc: Node3D) -> void:
 var label: String = npc.species
 npc.rest = 1.0
 npc.notice(Vector3(20,0,0))
 _advance(npc,4)
 _check(npc.activity==&"resting" and _quiet(npc),label+" stays quiet with a distant observer")
 _check_quiet_retreat(npc)
 var initial: Vector3 = npc.body.position
 _near(npc)
 var lift := 0.0
 for tick in 3:
  _advance(npc,1)
  lift = maxf(lift,float(npc.coat.get_shader_parameter(&"call_lift")))
 _check(npc.mammal_voice.playing and lift>.6,label+" gives its warning with a muzzle accent")
 if npc.species=="groundhog":
  _check(npc.activity==&"alert" and npc.body.position.distance_to(initial)<.002,
   "the groundhog pauses briefly to whistle")
  _check(npc.forager.sit>.18,"the groundhog raises its chest toward the lookout pose while whistling")
 else:
  _check(npc.activity==&"retreating" and npc.body.position.distance_to(initial)>.012,
   label+" warns while moving away")
 _advance(npc,18)
 _check(npc.body.position.distance_to(initial)>.04,label+" retains its retreat behavior")

 _advance(npc,12)
 var repeated := false
 for tick in 475:
  _near(npc)
  _advance(npc,1)
  repeated = repeated or not _quiet(npc)
 _check(not repeated,label+" stays quiet during one continuous encounter after its initial warning")
 _advance(npc,95)
 _near(npc)
 _advance(npc,2)
 _check(npc.mammal_voice.playing,label+" responds to a new approach after the first encounter")
 npc.hide()
 _advance(npc,1)
 _check(_quiet(npc) and is_zero_approx(float(npc.coat.get_shader_parameter(&"call_lift"))),
  label+" goes quiet and relaxes its muzzle when hidden")


func _check_quiet_retreat(npc: Node3D) -> void:
 if not npc.mammal_voice.profile.has("warning_range"):
  return
 var distance := lerpf(npc.mammal_voice.profile.warning_range,npc.notice_range,.55)
 npc.notice(npc.body.global_position+Vector3(distance,0,0))
 _advance(npc,4)
 _check(npc.activity==&"retreating" and _quiet(npc),npc.species+" retreats quietly at its outer notice range")


func _check_coyote_call(npc: Node3D) -> void:
 npc.rest = 0.0
 npc.has_target = true
 npc.target = Vector2(1.5,0)
 npc.mammal_voice.next_call = 0.0
 _advance(npc,5)
 _check(npc.activity==&"walking" and _quiet(npc),"the coyote waits to give its contact call")
 npc.rest = .18
 var planted: Vector3 = npc.body.position
 _advance(npc,17)
 _check(npc.activity==&"resting" and npc.body.position.distance_to(planted)<.002
  and npc.mammal_voice.playing and float(npc.coat.get_shader_parameter(&"call_lift"))>.30,
  "the coyote plants its feet and raises its muzzle for the yips and short howl")
 _near(npc)
 _advance(npc,12)
 var gait: Vector4 = npc.coat.get_shader_parameter(&"coyote_pose")
 _check(npc.activity==&"retreating" and npc.body.position.distance_to(planted)>.12 and _quiet(npc) and gait.x>.93,
  "the coyote interrupts the contact call and trots away")


func _start_listening(npc: Node3D) -> void:
 npc.rest = 1.55
 npc.pounce_wait = 0.0
 _advance(npc,4)


func _check_coyote_pounce(stage: Node3D) -> void:
 var npc := _create(stage,"wild-coyote")
 _start_listening(npc)
 var start: Vector3 = npc.body.position
 _advance(npc,10)
 var pose: Vector4 = npc.coat.get_shader_parameter(&"coyote_pose")
 _check(npc.activity==&"listening" and npc.body.position.distance_to(start)<.001 and pose.z>.03,
  "a hunting coyote lowers its muzzle and listens with its feet planted")
 var highest := 0.0
 var tucked := false
 var pitched := false
 for tick in 47:
  _advance(npc,1)
  highest = maxf(highest,npc.body.position.y)
  pose = npc.coat.get_shader_parameter(&"coyote_pose")
  tucked = tucked or pose.y>.85
  pitched = pitched or pose.w<-.22
  if npc.activity==&"sniffing":
   break
 var range_covered: float = npc.body.position.distance_to(start)
 _check(highest>.31 and tucked and pitched and absf(range_covered-.69)<.02,
  "the pounce tucks the legs, pitches toward the landing and travels a bounded distance")
 _advance(npc,6)
 pose = npc.coat.get_shader_parameter(&"coyote_pose")
 _check(npc.activity==&"sniffing" and is_zero_approx(npc.body.position.y) and pose.z>.29 and _quiet(npc),
  "the coyote lands and briefly sniffs the spot")
 var wary := _create(stage,"wild-coyote")
 _start_listening(wary)
 _near(wary)
 _advance(wary,8)
 _check(wary.activity==&"retreating" and wary.leap_duration==0.0 and wary.listen_left==0.0,
  "a close approach interrupts the listening pose before takeoff")
 var bank := _create(stage,"wild-coyote")
 bank.water_at = func(_x: float,z: float) -> float: return .28 if z<-.20 else -INF
 _start_listening(bank)
 _advance(bank,39)
 _check(bank.leap_duration==0.0 and bank.body.global_position.z>-.19 and not bank.activity in [&"sniffing",&"pouncing"],
  "the coyote abandons a pounce that would cross standing water")


func _check_fox_pounce(stage: Node3D) -> void:
 var npc := _create(stage,CanidGait.FoxPounce.SOURCE)
 var fox: CanidGait.FoxPounce = npc.canid.fox
 _start_listening(npc)
 var start: Vector3 = npc.body.position
 _advance(npc,14)
 _check(npc.activity==&"listening" and npc.body.position.distance_to(start)<.002
  and absf(fox.attention.y)>.06 and fox.attention.z>.28,
  "Red fox tilts its head and pricks its ears before leaving its foothold")
 var highest := 0.
 var tucked := false
 var reaching := false
 var landed := false
 for tick in 66:
  _advance(npc,1)
  highest = maxf(highest,npc.body.position.y)
  tucked = tucked or fox.leap.y>.8
  reaching = reaching or (fox.leap.x>.22 and fox.leap.z>.78)
  if npc.activity==&"sniffing":
   landed = fox.landing_voice.playing
   break
 var sound := fox.landing_voice.stream as AudioStreamWAV
 _check(highest>.46 and tucked and reaching and landed and sound.data.count(0)<sound.data.size()
  and npc.body.position.distance_to(start)>.60 and npc.body.position.length()<=npc.radius,
  "Red fox folds its front legs in the rise, dives forepaws first and sounds the landing within its patrol")
 _advance(npc,8)
 _check(npc.activity==&"sniffing" and fox.attention.x>.22 and fox.leap.is_zero_approx(),
  "Red fox lowers its muzzle to the landing spot")
 var wary := _create(stage,CanidGait.FoxPounce.SOURCE)
 _start_listening(wary)
 _near(wary)
 _advance(wary,9)
 _check(wary.activity==&"retreating" and wary.leap_duration==0.0 and not wary.canid.fox.landing_voice.playing,
  "Red fox abandons a listening pause when approached")
 var bank := _create(stage,CanidGait.FoxPounce.SOURCE)
 bank.water_at = func(_x: float,z: float) -> float: return .28 if z<-.20 else -INF
 _start_listening(bank)
 _advance(bank,45)
 _check(bank.leap_duration==0.0 and bank.body.global_position.z>-.19 and not bank.canid.fox.landing_voice.playing,
  "Red fox skips a pounce across standing water")


func _check_porcupine(npc: Node3D) -> void:
 _advance(npc,1)
 _check_quiet_retreat(npc)
 var initial: Vector3 = npc.body.position
 _near(npc)
 var opening_count := 0
 var tallest_quills := 0.
 var opened := false
 var planted := true
 var rattled := false
 var lowered_head := false
 for tick in 45:
  npc._physics_process(.008)
  var opening := float(npc.coat.get_shader_parameter(&"call_lift"))>.42
  tallest_quills = maxf(tallest_quills,npc.forager.quill_power)
  var defense: RefCounted = npc.forager.quills
  rattled = rattled or (defense.contact>=0 and defense.voice.playing and defense.voice.position.z<-.55)
  lowered_head = lowered_head or npc.forager.head.x>.23
  if opening and not opened:
   opening_count += 1
  opened = opening
  planted = planted and npc.body.position.distance_to(initial)<.002
 _check(opening_count==5 and planted and npc.activity==&"alert" and npc.coat.get_shader_parameter(&"lower_call_jaw"),
  "the porcupine plants its feet and opens its lower muzzle before each of five clacks")
 _check(tallest_quills>.90,"the porcupine erects the quills during its warning")
 _check(rattled and lowered_head,"the warning braces the body and sounds a rustle at the tail")
 _advance(npc,10)
 _check(npc.activity==&"retreating" and npc.body.position.distance_to(initial)>.03 and _quiet(npc),
  "the porcupine resumes its retreat after chattering")


func _check_mouse_foraging(npc: Node3D) -> void:
 npc.rest = 2.9
 npc.forage_until = npc.seconds+2.9
 var original: Vector3 = npc.body.global_position
 var held := false
 var sounded := false
 for i in 55:
  _advance(npc,1)
  var driver = npc.mouse
  held = held or (driver.seed.visible and driver.grip>.75 and driver.upright>.75)
  sounded = sounded or driver.seed_voice.playing
 _check(held and sounded and npc.body.global_position.distance_to(original)<.001,
  "the resident mouse keeps its place while it lifts and cracks a seed")
 npc.notice(original+Vector3(.12,0.,0.))
 _advance(npc,9)
 _check(not npc.mouse.seed.visible and npc.mouse.upright<.08 and npc.activity==&"retreating",
  "the field mouse drops the seed and lowers onto all four paws to retreat")
 var heard_paw := false
 for i in 21:
  _advance(npc,1)
  if npc.mouse.touchdown>=0 and npc.mouse.foot_voice.playing:
   var landed: Vector3 = npc.visual.to_global(npc.mouse.paw_at(npc.mouse.touchdown))
   heard_paw = heard_paw or npc.mouse.foot_voice.global_position.distance_to(landed)<.001
 _check(heard_paw,"a mouse's retreat footfalls follow the paw that touched down")


func _check_mouse_threshold(npc: Node3D) -> void:
 var point: Vector3 = npc.body.global_position
 npc.notice(point+Vector3(.204,0,0))
 npc.rest = 1.0
 _advance(npc,1)
 _check(_quiet(npc),"the field mouse waits until the observer crosses its short warning range")
 npc.notice(point+Vector3(.177,0,0))
 _advance(npc,1)
 _check(npc.mammal_voice.playing,"the field mouse chirps when a small second approach crosses the warning range")


func _check_wolf(npc: Node3D) -> void:
 npc.rest = 0.0
 npc.has_target = true
 npc.target = Vector2(2,0)
 npc.mammal_voice.next_call = 0.0
 _advance(npc,4)
 _check(npc.activity==&"walking" and _quiet(npc),"the wolf waits for a rest before howling")
 npc.rest = .14
 var initial: Vector3 = npc.body.position
 _advance(npc,16)
 _check(npc.activity==&"resting" and npc.body.position.distance_to(initial)<.002 and npc.rest>1.5
  and npc.mammal_voice.playing and float(npc.coat.get_shader_parameter(&"call_lift"))>.7,
  "the wolf holds a planted howling pose through the sustained call")
 _near(npc)
 _advance(npc,4)
 _check(npc.activity==&"retreating" and _quiet(npc) and npc.body.position.distance_to(initial)>.025,
  "an approaching player cuts off the howl and the wolf leaves")
 _advance(npc,100)
 npc.rest = 1.0
 _advance(npc,12)
 _check(_quiet(npc),"the wolf waits for its spacing interval before calling again")


func _check_deer(npc: Node3D) -> void:
 var label: String = npc.species
 npc.rest = 0.0
 npc.has_target = true
 npc.target = Vector2(.85,0)
 npc.mammal_voice.next_call = 0.0
 _advance(npc,4)
 _check(npc.activity==&"walking" and _quiet(npc),label+" waits for a rest before calling")
 npc.rest = .14
 var initial: Vector3 = npc.body.position
 _advance(npc,7)
 var bull: bool = npc.cervid.bull_elk
 var bar := float(npc.coat.get_shader_parameter(&"call_lift"))
 if bull:bar = npc.cervid.bugle.y*20.
 _check(npc.activity==(&"bugling" if bull else &"resting") and npc.body.position.distance_to(initial)<.002 and npc.rest>.4
  and npc.mammal_voice.playing and bar>.35,
  label+" holds a planted calling pose with a raised muzzle")
 _near(npc)
 _advance(npc,4)
 _check(npc.activity==&"retreating" and _quiet(npc) and npc.body.position.distance_to(initial)>.025,
  label+" breaks off the call and retreats on approach")


func _check_elk_bugle(stage: Node3D) -> void:
 var actor := _create(stage,Calls.ElkBugle.SOURCE)
 var gait = actor.cervid
 var emitter: Calls = actor.mammal_voice
 emitter.next_call = 0.
 actor.rest = 2.7
 _advance(actor,4)
 var at: Vector3 = actor.body.position
 var strongest := 0.
 var fixed := true
 var positioned := true
 for tick in 34:
  _advance(actor,1)
  strongest = maxf(strongest,gait.bugle.w)
  fixed = fixed and gait.lift.is_zero_approx() and actor.body.position.distance_to(at)<.004
  if emitter.playing:
   var muzzle: Vector3 = actor.visual.to_global(gait.bugle_muzzle(actor.alert_turn))
   positioned = positioned and emitter.global_position.distance_to(muzzle)<.002
 _check(fixed and positioned and strongest>.74 and emitter.stream==Calls.ElkBugle.sound() and actor.activity==&"bugling",
  "a resident bull elk holds its stance and sounds the bugle from its stretched muzzle")
 _near(actor)
 _advance(actor,9)
 _check(not emitter.playing and gait.bugle.is_zero_approx() and actor.activity==&"retreating",
  "a disturbed bull elk drops the bugle posture and retreats")
 actor.free()


func _check_cervid_stride(stage: Node3D, source: String) -> void:
 var actor := _create(stage,source)
 actor.rest = 0.
 actor.has_target = true
 actor.target = Vector2(3.5,0.)
 if is_instance_valid(actor.mammal_voice):actor.mammal_voice.next_call = 99.
 var gait: RefCounted = actor.cervid
 var contacts := {}
 for tick in 90:
  _advance(actor,1)
  if gait.contact<0:continue
  contacts[gait.contact] = true
  _check(absf(gait.hoof_at(gait.contact).y)<.008 and gait.voice.playing,
   source+" sounds a hoof contact on the ground")
 _check(contacts.size()==4 and gait.trot<.05,source+" walks through four independent hoof contacts")
 # A natural pause can start a browse. Use an explicit random seed and let
 # the production route decide when to begin it.
 actor.random.seed = 2
 for tick in 10:
  actor._pause(false)
  if actor.forage_until>actor.seconds:break
 var at: Vector3 = actor.body.position
 _advance(actor,25)
 _check(gait.feeding>.98 and gait.lift.is_zero_approx() and actor.body.position.is_equal_approx(at),
  source+" browses or grazes during a natural pause with planted hooves")
 _near(actor)
 _advance(actor,12)
 _check(gait.feeding<.01 and actor.activity==&"retreating" and actor.body.position.distance_to(at)>.05,
  source+" stops feeding and leaves when approached")


func _check_caribou(stage: Node3D, models_required: bool) -> void:
 var actor := _create(stage,"caribou")
 if not is_instance_valid(actor.visual):
  _check(not models_required,"caribou movement requires the optional original model")
  return
 _check(actor.cervid.caribou and actor.cervid.voice.stream.get_length()>.1,
  "the caribou uses the fitted stride and a positional click")
 _check_cervid_stride(stage,"caribou")
 var rig := CaribouRig.instantiate()
 stage.add_child(rig)
 rig.set_process(false)
 _check(rig.gait.caribou and rig.gait.voice.stream==actor.cervid.voice.stream,
  "the standalone visual rig shares the caribou gait and click")
 rig.position.x = 2.
 rig._process(STEP)
 _check(rig.gait.contact<0,"a standalone rig placement produces no false hoof contact")


func _check_skunk(npc: Node3D) -> void:
 _advance(npc,1)
 var initial: Vector3 = npc.body.position
 _near(npc)
 var first_lift := false
 var second_lift := false
 var planted := true
 var facing := false
 var loud_stamp := false
 var lifted_tail := false
 for tick in 14:
  _advance(npc,1)
  var lift := float(npc.coat.get_shader_parameter(&"forepaw_stamp"))
  var aimed: Vector3 = (npc.threat-npc.body.global_position).normalized()
  facing = facing or -npc.body.global_basis.z.dot(aimed)>.96
  lifted_tail = lifted_tail or npc.forager.tail.x>.02
  loud_stamp = loud_stamp or (npc.forager.stamp and npc.forager.voice.playing)
  if tick<6:
   first_lift = first_lift or lift>.45
  else:
   second_lift = second_lift or lift>.45
  planted = planted and npc.body.position.distance_to(initial)<.002
 _check(first_lift and second_lift and planted and npc.mammal_voice.playing and npc.activity==&"alert",
  "the skunk twice lifts its front paws for a warning stamp while planted")
 _check(facing and lifted_tail and loud_stamp,"the skunk faces the disturbance, lifts its plume and sounds a paw impact")
 _advance(npc,10)
 _check(npc.activity==&"retreating" and npc.body.position.distance_to(initial)>.03
  and _quiet(npc) and is_zero_approx(float(npc.coat.get_shader_parameter(&"forepaw_stamp"))),
  "the skunk retreats after stamping")


func _check_cropping(stage: Node3D, source: String) -> void:
 var actor := _create(stage,source)
 _advance(actor,1)
 actor.random.seed = 2
 for tick in 10:
  actor._pause(false)
  if actor.forage_until>actor.seconds:break
 var at: Vector3 = actor.body.position
 var bites := 0
 for tick in 46:
  _advance(actor,1)
  if actor.forager.chewing:bites+=1
 _check(bites>=2 and actor.forager.chew_sound.playing and actor.body.position.is_equal_approx(at)
  and actor.forager.lift.is_zero_approx(),source+" crops or browses over planted paws during a pause")
 _near(actor)
 _advance(actor,8)
 _check(actor.forager.forage<.03,source+" stops cropping after detecting a disturbance")


func _check_bear(stage: Node3D) -> void:
 var actor := _create(stage,"black-bear")
 var gait: RefCounted = actor.forager
 actor._pause(false)
 actor.rest = 3.
 actor.forage_until = actor.seconds+3.
 var at: Vector3 = actor.body.position
 var bites := 0
 for tick in 55:
  _advance(actor,1)
  if gait.chewing:bites+=1
 _check(bites>=2 and actor.body.position.is_equal_approx(at) and gait.lift.is_zero_approx()
  and gait.bear_muzzle().y<float(gait.floor_y)+.165,"black bear lowers its muzzle and chews during a ground-feeding pause")
 _near(actor)
 var huff := false
 for tick in 13:
  _advance(actor,1)
  huff = huff or (actor.mammal_voice.playing and gait.bear_pose.z>.50)
 _check(huff and gait.forage<.03 and not gait.stamp
  and actor.mammal_voice.global_position.distance_to(actor.visual.to_global(gait.bear_muzzle()))<.001,
  "black bear interrupts feeding and huffs from its moving muzzle as it retreats")


func _check_bear_stand(stage: Node3D) -> void:
 var actor := _create(stage,"black-bear")
 _advance(actor,4)
 actor.rest = 3.4
 actor.forage_until = actor.seconds+3.4
 actor.forager.bear_stand.next_stand = 0.
 var stay: Vector3 = actor.body.position
 var stand = actor.forager.bear_stand
 var stood := false
 var sniffed := false
 for tick in 53:
  _advance(actor,1)
  stood = stood or (actor.activity==&"sniffing" and stand.posture.x>1.25 and actor.forager.forage<.02)
  if stand.contact>=0 and stand.contact<2:
   var nose: Vector3 = actor.forager.bear_muzzle()
   sniffed = sniffed or (stand.voice.playing and stand.voice.position.distance_to(nose)<.002)
 _check(stood and sniffed and stay.is_equal_approx(actor.body.position),
  "black bear rises and sounds its nose during an existing resident pause")
 _near(actor)
 _advance(actor,12)
 _check(stand.age<0. and stand.posture.is_zero_approx() and not stand.voice.playing and actor.activity!=&"sniffing",
  "black bear comes down from the stance when disturbed")


func _check_forager_pause(stage: Node3D, source: String) -> void:
 var actor := _create(stage,source)
 _advance(actor,1)
 actor.random.seed = 2
 for tick in 10:
  actor._pause(false)
  if actor.forage_until>actor.seconds:break
 var at: Vector3 = actor.body.position
 var left := false
 var right := false
 var heard := false
 var probe: RefCounted = actor.forager.raccoon
 for tick in 55:
  _advance(actor,1)
  left = left or actor.forager.lift.x>.065
  right = right or actor.forager.lift.y>.065
  heard = heard or actor.forager.voice.playing
 var strength: float = probe.strength if probe else actor.forager.forage
 _check(left and right and strength>.80 and at.is_equal_approx(actor.body.position) and heard,
  source+" forages with alternate paws and near-field litter sounds during a pause")
 _near(actor)
 _advance(actor,9)
 strength = probe.strength if probe else actor.forager.forage
 _check(strength<.03,source+" interrupts foraging at a disturbance")


func _check_skunk_dig(stage: Node3D, source: String) -> void:
 var actor := _create(stage,source)
 _advance(actor,1)
 actor.random.seed = 2
 for tick in 10:
  actor._pause(false)
  if actor.forage_until>actor.seconds:break
 var at: Vector3 = actor.body.position
 var dig: SkunkGrubbing = actor.forager.skunk_dig
 var sounded := true
 var rakes := PackedInt32Array()
 for tick in 63:
  _advance(actor,1)
  if dig.contact>=0:
   rakes.append(dig.contact%2)
   var floor: Dictionary = actor._support(dig.claw_at(dig.contact%2))
   sounded = sounded and dig.voice.playing and not floor.is_empty() and dig.voice.global_position.distance_to(floor.position)<.002
 var stream := dig.voice.stream as AudioStreamWAV
 _check(rakes==PackedInt32Array([0,1,0]) and sounded and stream.data.count(0)<stream.data.size(),
  "striped skunk plays three distinct ground-positioned claw scrapes with audible PCM")
 _check(actor.activity==&"digging_for_grubs" and at.is_equal_approx(actor.body.position),
  "striped skunk digs at an existing foraging pause")
 _near(actor)
 _advance(actor,9)
 _check(dig.age<0. and not dig.voice.playing and actor.forager.forage<.03,
  "striped skunk interrupts grubbing at a disturbance")


func _check_raccoon_shallows(stage: Node3D) -> void:
 var actor := _create(stage,"raccoon")
 actor.water_at = func(_x: float,z: float) -> float: return .040 if z<-.18 else -INF
 _advance(actor,1)
 actor.rest = 3.
 actor.forage_until = actor.seconds+3.
 var probe: RefCounted = actor.forager.raccoon
 var heard := false
 var wet_paws := [false,false]
 for tick in 54:
  _advance(actor,1)
  heard = heard or probe.water_voice.playing
  for paw in 2:
   var ring: MeshInstance3D = probe.rings[paw]
   wet_paws[paw] = wet_paws[paw] or (ring.visible and is_equal_approx(ring.global_position.y,.048))
 var wave := probe.water_voice.stream as AudioStreamWAV
 _check(wet_paws[0] and wet_paws[1] and probe.wet_touches==2 and heard and wave.data.count(0)<wave.data.size()
  and not actor.forager.voice.playing,"Raccoon sounds and ripples once per forepaw in shallows without dry taps")
 _check(absf(actor.body.position.z)<.015 and actor.activity==&"resting",
  "Raccoon reaches into the water with its body still on the bank")
 _near(actor)
 _advance(actor,22)
 _check(probe.strength<.03 and probe.wet_touches==2,"Raccoon stops probing the water when disturbed")


func _check_feeding(npc: Node3D) -> void:
 var label: String = npc.species
 npc.seconds = 0.0
 var bites := 0
 var synchronized := true
 var quiet_between := true
 for tick in 327:
  var before: int = npc.last_bite
  _advance(npc,1)
  if is_equal_approx(npc.mammal_voice.call_age,STEP):
   bites += 1
   synchronized = synchronized and npc.activity==&"feeding" and npc.last_bite!=before and npc.last_bite%2==0
  if npc.activity!=&"feeding":
   quiet_between = quiet_between and _quiet(npc)
 _check(bites>=7 and synchronized and quiet_between,label+" sounds only on alternating feeding bites")
 for tick in 150:
  _advance(npc,1)
  if npc.mammal_voice.playing:
   break
 _check(npc.mammal_voice.playing,label+" resumes its feeding sounds on the next cycle")
 _near(npc)
 _advance(npc,1)
 _check(npc.activity==&"alert" and _quiet(npc),label+" stops its feeding cue when approached")
 if npc.squirrel:
  _check(npc.mammal_voice.global_position.distance_to(npc.feeding.food.global_position)<.0002
   and is_zero_approx(npc.squirrel.walking),label+" localizes its acorn contact at the seated paws")
 if npc.beaver:
  var at: Vector3 = npc.body.position
  _advance(npc,12)
  _check(not npc.beaver.branch.visible and npc.body.position.is_equal_approx(at),"resident beaver releases its branch when disturbed")
  npc.reaction_time = 0.
  npc.seconds = 2.20
  _advance(npc,14)
  var tip: Vector3 = npc.beaver.branch.transform*(Vector3.UP*.46)
  _check(npc.beaver.branch.visible and tip.distance_to(npc.beaver.mouth())<.008,
   "resident beaver regrips a branch at the incisor contact")


func _check_red_squirrel(npc: Node3D) -> void:
 var food: Node3D = npc.feeding.food
 var start: Vector3 = npc.body.position
 npc.seconds = 1.80
 _advance(npc,1)
 var high := food.position.y
 var initial := food.rotation.y
 _advance(npc,16)
 _check(npc.activity==&"feeding" and food.name=="HeldSpruceCone" and food.get_child_count()==1
  and absf(angle_difference(initial,food.rotation.y))>1.1 and _quiet(npc),
  "the red squirrel rolls a spruce cone between bites without giving its alarm")
 _near(npc)
 _advance(npc,2)
 _check(npc.mammal_voice.playing and npc.coat.get_shader_parameter(&"call_lift")>.60
  and npc.feeding_focus>0. and npc.feeding_focus<1.,"an approach interrupts feeding with a voiced head lift")
 var tail_flag := 0.
 for tick in 14:
  _advance(npc,1)
  tail_flag = maxf(tail_flag,absf(npc.squirrel.tail.y))
 _check(tail_flag>.16 and is_zero_approx(npc.squirrel.walking) and npc.body.position.is_equal_approx(start),
  "the red squirrel throws a tail flick during the alarm while its feet stay on the perch")
 var interrupted := food.rotation.y
 _advance(npc,29)
 _check(npc.activity==&"alert" and _quiet(npc) and food.position.y<high-.06
  and is_equal_approx(food.rotation.y,interrupted) and absf(npc.alert_turn)>.4,
  "the squirrel holds the cone still while watching the nearby observer")
 _near(npc)
 _advance(npc,3)
 _check(_quiet(npc),"a lingering observer does not trigger a second trill")
 _advance(npc,96)
 _check(npc.feeding_focus==1. and npc.reaction_time==0. and npc.body.position.is_equal_approx(start),
  "the red squirrel settles at its original perch")
 npc.seconds = 1.86
 _advance(npc,18)
 _check(npc.activity==&"feeding" and food.position.y>high-.018 and _quiet(npc),
  "the squirrel raises its cone again after the observer leaves")


func _check_mink_bank_probe(npc: Node3D) -> void:
 npc.rest = 2.6
 npc.mink_next_probe = npc.seconds
 var driver: RefCounted = npc.mustelid.bank_probe
 var start: Vector3 = npc.body.position
 var scouted := false
 var sounded := false
 for tick in 32:
  _advance(npc,1)
  scouted = scouted or (npc.activity==&"searching_bank" and driver.nose_at().y-driver.nose_floor<.090)
  sounded = sounded or (driver.contact==1 and driver.voice.playing)
 _check(scouted and sounded and npc.body.position.is_equal_approx(start),
  "the mink stops to sweep its nose over the existing bank and sounds the sniff")
 _near(npc)
 _advance(npc,3)
 _check(driver.age<0. and not driver.voice.playing and npc.activity!=&"searching_bank",
  "a startled mink interrupts the quiet bank search")


func _check_groundhog_lookout(npc: Node3D) -> void:
 npc.rest = 3.8
 npc.forage_until = npc.seconds+3.8
 npc.groundhog_next_lookout = npc.seconds+.32
 var driver: RefCounted = npc.forager.lookout
 var origin: Vector3 = npc.body.position
 var sniffed := false
 var upright := false
 for tick in 48:
  _advance(npc,1)
  sniffed = sniffed or (driver.contact==0 and driver.voice.playing)
  upright = upright or (npc.activity==&"watching" and npc.forager.sit>.94 and driver.scan.x<-.31)
 _check(sniffed and upright and npc.body.position.is_equal_approx(origin) and not npc.forager.chewing,
  "a feeding groundhog stops in place to stand, scan, and sniff")
 _near(npc)
 _advance(npc,3)
 _check(driver.age<0. and driver.contact<0 and not driver.voice.playing and npc.mammal_voice.playing,
  "a startled groundhog breaks off its quiet lookout and gives its warning whistle")


func _check_otter(npc: Node3D) -> void:
 npc.seconds = 0.0
 npc.rest = 20.0
 _advance(npc,50)
 _check(npc.supported and _quiet(npc),"the otter is quiet before its first dive")
 var quiet_below := true
 var heard_surface := false
 var flexed_underwater := false
 var calls := 0
 for tick in 319:
  _advance(npc,1)
  var snout_y: float = npc.mustelid.muzzle_at(npc.mammal_voice.profile.snout).y
  if npc.dive>.42:
   quiet_below = quiet_below and _quiet(npc)
   flexed_underwater = flexed_underwater or (npc.mustelid.undulation>.15 and absf(npc.mustelid.trunk.y)>.012)
  if is_equal_approx(npc.mammal_voice.call_age,STEP):
   calls += 1
   heard_surface = snout_y>=0.0 and npc.dive<.2
 _check(quiet_below and heard_surface and calls==1,"the otter chirps once after surfacing nose-first from a dive")
 _check(flexed_underwater,"the otter flexes its hindquarters into the dive while the surface cue stays quiet")
 npc.seconds = 4.1
 _advance(npc,48)
 _check(npc.otter_submerged and _quiet(npc),"the otter arms its next calm surface cue underwater")
 _near(npc)
 _advance(npc,5)
 _check(npc.otter_submerged and _quiet(npc),"the otter stays quiet during an escape dive")
 npc.hide()
 _advance(npc,1)
 _check(not npc.otter_submerged and _quiet(npc),"a hidden otter clears its pending surface cue")
 npc.show()
 npc.reaction_time = 0.
 npc.seconds = 8.20
 while npc.seconds<9.46:
  _advance(npc,1)
 var roll: Vector4 = npc.mustelid.roll_pose
 _check(npc.activity==&"rolling" and roll.x>roll.y and roll.y>roll.z and npc.dive<.01,
  "the resident otter rolls at the surface after its dive")
 _check(npc.mustelid.roll_voice.playing and absf(npc.mustelid.roll_voice.global_position.y)<.001,
  "the resident otter's first splash plays on the water plane")
 _near(npc)
 _advance(npc,22)
 _check(npc.dive>.35 and npc.mustelid.roll_pose.is_zero_approx() and not npc.mustelid.roll_voice.playing,
  "a disturbed otter rights itself and dives without a second splash")


func _check_mustelid_steps(stage: Node3D, source: String) -> void:
 var npc := _create(stage,source)
 var driver: MustelidMotion = npc.mustelid
 npc.rest = 0.0
 npc.has_target = true
 npc.target = Vector2(1.8,0.)
 var contacts := 0
 var positioned := true
 var supported := true
 for tick in 60:
  _advance(npc,1)
  var paw := driver.landed
  if paw>=0:
   contacts += 1
   positioned = positioned and driver.voice.playing and driver.voice.global_position.distance_to(driver.paw_at(paw))<.003
  supported = supported and minf(minf(driver.lift.x,driver.lift.y),minf(driver.lift.z,driver.lift.w))<.0001
 _check(contacts>=4 and positioned and supported,source+" places path-driven paws and contact sounds on the ground")
 var last_contact := driver.voice.global_position
 npc.rest = 1.5
 _advance(npc,18)
 _check(driver.lift.is_zero_approx() and last_contact.is_equal_approx(driver.voice.global_position),
  source+" rests its paws without another footfall")
 npc.free()


func _check_marten_hunt(stage: Node3D) -> void:
 var npc := _create(stage,MustelidMotion.MartenHunt.SOURCE)
 npc.rest = 3.0
 npc.mustelid.hunt.next_search = 0.
 npc.mammal_voice.next_call = INF
 var hunt: MustelidMotion.MartenHunt = npc.mustelid.hunt
 _advance(npc,6)
 var at: Vector3 = npc.body.position
 var listened: bool = npc.activity==&"listening"
 var struck := false
 for tick in 31:
  _advance(npc,1)
  if hunt.contact==0:
   var stream := hunt.voice.stream as AudioStreamWAV
   struck = (npc.activity==&"pouncing" and hunt.voice.playing and stream.data.count(0)<stream.data.size()
    and hunt.voice.global_position.distance_to(hunt.paw_at(0).lerp(hunt.paw_at(1),.5))<.002)
 _check(listened and struck and npc.body.position.is_equal_approx(at),
  "pine marten listens and pounds leaf litter at a normal resident pause")
 _near(npc)
 _advance(npc,1)
 _check(hunt.age<0. and not hunt.voice.playing and npc.activity!=&"pouncing",
  "pine marten abandons the pounce when disturbed")
 npc.free()


func _check_canid_stride(stage: Node3D, source: String) -> void:
 var npc := _create(stage,source)
 var gait: CanidGait = npc.canid
 _check(gait!=null and npc.coat.get_shader_parameter("canid"),source+" uses the fitted source-model paws")
 if not gait:
  npc.free()
  return
 var fit: Dictionary = CanidGait.FITS[source]
 var moved := false
 var grounded_paws := false
 for tick in 72:
  npc._physics_process(STEP)
  if npc.supported and npc.travel_step>.001:
   moved = moved or gait.phase>.05
   var lift: Vector4 = npc.coat.get_shader_parameter("canid_lift")
   grounded_paws = grounded_paws or (lift.length()>.03 and minf(minf(lift.x,lift.y),minf(lift.z,lift.w))<=.0001)
 _check(moved and grounded_paws,source+" transfers weight as its NPC route advances")
 var speed: Vector2 = fit.speed
 for tick in 42:gait.pose(STEP,gait.mesh_scale*STEP*(speed.y+.2),0.,true,float(tick)*STEP)
 var paired: Vector4 = npc.coat.get_shader_parameter("canid_reach")
 _check(gait.trot>.98 and absf(paired.x-paired.w)<.001 and absf(paired.y-paired.z)<.001,
  source+" pairs diagonal paws when trotting")
 for tick in 48:gait.pose(STEP,0.,0.,true,float(tick)*STEP)
 var stationary: Vector4 = npc.coat.get_shader_parameter("canid_reach")
 _check(stationary.is_zero_approx(),source+" settles the paws when stopped")
 npc.free()


func _check_lynx_attention(stage: Node3D) -> void:
 var npc := _create(stage,FelineMotion.LYNX)
 var lynx: FelineMotion = npc.feline
 npc.rest = 1.7
 var start: Vector3 = npc.body.global_position
 var leads := false
 var follows := false
 var steady := true
 for tick in 30:
  _advance(npc,1)
  if npc.activity==&"listening":
   leads = leads or (lynx.ear_swivel.x>.52 and absf(lynx.ear_swivel.y)<.05 and lynx.listening.is_zero_approx())
   follows = follows or (lynx.ear_swivel.y>.27 and lynx.listening.x>.24)
   steady = steady and lynx.lift.is_zero_approx() and npc.body.global_position.distance_to(start)<.001
   steady = steady and not npc.mammal_voice.playing
 _check(leads and follows and steady,"the resting lynx silently swivels its ears and then follows with its gaze")
 _near(npc)
 _advance(npc,1)
 _check(npc.activity==&"retreating" and lynx.ear_swivel.is_zero_approx() and npc.mammal_voice.playing,
  "approaching the listening lynx interrupts its pause and triggers the existing warning")
 var positions := true
 var lips := PackedFloat32Array()
 for elapsed: float in [.15,.484,.555,.74]:
  npc.mammal_voice.call_age = elapsed/npc.mammal_voice.pitch_scale-STEP
  _advance(npc,1)
  var head: Vector3 = lynx.coat.get_shader_parameter(&"lynx_face")
  lips.append(head.z)
  positions = positions and npc.mammal_voice.global_position.distance_to(npc.visual.to_global(lynx.lynx_muzzle(npc.alert_turn)))<.001
 _check(positions and lips[0]>.24 and lips[1]==0. and lips[2]>.24 and lips[3]==0.,
  "the lynx warning follows the posed muzzle and closes between notes")
 npc.free()


func _check_feline_motion(stage: Node3D, source: String) -> void:
 var npc := _create(stage,source)
 var driver: FelineMotion = npc.feline
 npc.rest = 0.0
 npc.has_target = true
 npc.target = Vector2(0.,-2.8)
 npc.seconds = 2.73-float(driver.fit.phase)
 var crept := false
 var contacts := 0
 for _tick in 108:
  _advance(npc,1)
  crept = crept or (npc.activity==&"stalking" and driver.trunk.x<-.11 and npc.travel_step<.69*float(npc.profile.speed)*STEP)
  if driver.landed>=0 and driver.voice.playing and driver.voice.global_position.distance_to(driver.paw_at(driver.landed))<.001:
   contacts += 1
 _check(crept and contacts>=5,source+" stalks with a lowered chest and footsteps at its moving pads")
 _near(npc)
 _advance(npc,12)
 _check(npc.activity==&"retreating" and driver.crouch<.12,source+" rises from the stalk when approached")
 npc.free()
 var track := _create(stage,source)
 driver = track.feline
 driver.crouch = .80
 var print_at := [Vector3.INF,Vector3.INF]
 var error := INF
 var matched := {}
 var step := driver.mesh_scale*STEP*.95
 for _tick in 110:
  track.body.position.z -= step
  driver.sample_pose(STEP,step,true,Vector2.ZERO,.80,0.,0.)
  if driver.landed>=0:
   var side := driver.landed%2
   var impression := driver.paw_at(driver.landed)
   if driver.landed<2:
    print_at[side] = impression
   elif print_at[side].is_finite():
    error = impression.distance_to(print_at[side])
    if error<.026:matched[side] = true
 _check(matched.size()==2,source+" places each hind pad near the previous forepaw impression")
 track.free()


func _check_stance_curve() -> void:
 var base := CanidGait.paw(.21,.66,.83,.13)
 var next := CanidGait.paw(.25,.66,.83,.13)
 _check(absf(next.x-base.x+.04*.83)<.00001 and next.y==0. and next.z==0.,
  "A planted paw travels backward at the body's speed")
 var rise := CanidGait.paw(.83,.66,.83,.13)
 var reset := CanidGait.paw(1.,.66,.83,.13)
 _check(rise.y>.12 and reset.is_equal_approx(CanidGait.paw(0.,.66,.83,.13)),
  "A recovering paw clears the ground and returns to the same contact point")


func _check_wav(source: String, signatures: Dictionary) -> void:
 var wav := Calls.call_audio(source)
 var pcm := wav.data
 var peak := 0
 for index in range(0,pcm.size(),2):
  peak = maxi(peak,absi(pcm.decode_s16(index)))
 _check(wav.mix_rate==24000 and peak>5500 and peak<30000 and pcm.decode_s16(0)==0
  and pcm.decode_s16(pcm.size()-2)==0,source+" has an unclipped synthesized wave with quiet endpoints")
 signatures[hash(pcm)] = true


func _run() -> void:
 if "--test-session" not in OS.get_cmdline_user_args():
  push_error("Run with --test-session")
  quit(2)
  return
 var models_required := "--require-models" in OS.get_cmdline_user_args()
 var stage := Node3D.new()
 root.add_child(stage)
 var signatures := {}
 _check_stance_curve()
 _check_caribou(stage,models_required)
 for source: String in Calls.PROFILES:
  _check_wav(source,signatures)
  var npc := _create(stage,source)
  if not is_instance_valid(npc.visual):
   _check(not models_required and not is_instance_valid(npc.mammal_voice),source+" has no voice without its model")
   continue
  _check(is_instance_valid(npc.mammal_voice),source+" has a positional voice")
  if CanidGait.FITS.has(source):_check_canid_stride(stage,source)
  if source in ["pine-marten","american-mink"]:_check_mustelid_steps(stage,source)
  if source==MustelidMotion.MartenHunt.SOURCE:_check_marten_hunt(stage)
  if FelineMotion.FITS.has(source):_check_feline_motion(stage,source)
  if source==FelineMotion.LYNX:_check_lynx_attention(stage)
  if is_instance_valid(npc.mammal_voice):
   match source:
    "wolf":
     _check_wolf(npc)
    "wild-coyote":
     _check_coyote_call(npc)
     _check_coyote_pounce(stage)
    CanidGait.FoxPounce.SOURCE:
     _check_alarm(npc)
     _check_fox_pounce(stage)
    "elk-bull","cow-elk","bull-moose","cow-moose":
     _check_deer(npc)
     _check_cervid_stride(stage,source)
     if source==Calls.ElkBugle.SOURCE:_check_elk_bugle(stage)
    "striped-skunk":
     _check_skunk(npc)
    "north-american-porcupine":
     _check_porcupine(npc)
    "red-squirrel":
     _check_red_squirrel(npc)
    "north-american-beaver","fox-squirrel":
     _check_feeding(npc)
    "river-otter":
     _check_otter(npc)
    _:
     _check_alarm(npc)
  if source=="black-bear":
   _check_bear(stage)
   _check_bear_stand(stage)
  if source=="raccoon":_check_forager_pause(stage,source)
  if source==SkunkGrubbing.SOURCE:_check_skunk_dig(stage,source)
  if source=="raccoon":_check_raccoon_shallows(stage)
  if source in ["groundhog","north-american-porcupine"]:_check_cropping(stage,source)
  if source=="groundhog":_check_groundhog_lookout(_create(stage,source))
  if source=="american-mink":_check_mink_bank_probe(_create(stage,source))
  if source=="field-mouse":
   var threshold_mouse := _create(stage,source)
   _advance(threshold_mouse,1)
   _check_mouse_threshold(threshold_mouse)
   var feeding_mouse := _create(stage,source)
   _advance(feeding_mouse,1)
   _check_mouse_foraging(feeding_mouse)
 _check(signatures.size()==Calls.PROFILES.size(),"all mammal cues have distinct waveforms")
 var catalog := Guide.read_catalog(Guide.CATALOG)
 for name: String in CARDS:
  var card: Dictionary = catalog.get(name,{})
  var has_photo := false
  for block: Dictionary in card.get("content",[]):
   has_photo = has_photo or (block.type=="photo" and Guide.photo_texture(block.file,false)!=null)
  _check(has_photo,name+" has a loadable offline photo")
 print("WOODLAND_NPC_MAMMAL_SMOKE ",JSON.stringify({"checks":checks,"failures":failures}))
 quit(0 if failures.is_empty() else 1)
