extends SceneTree

const NPC := preload("res://animals/woodland_npc.tscn")
const Guide := preload("res://scripts/woodland_field_guide.gd")
const Sounds := preload("res://scripts/woodland_insect_sounds.gd")
const InsectFlight := preload("res://scripts/woodland_insect_flight.gd")
const BeetleFlight := preload("res://scripts/woodland_beetle_flight.gd")

class LunaFixture extends "res://scripts/woodland_small_fauna.gd":
 func _ready() -> void:
  pass
const SPECIES := {
 "house-cricket":"House cricket","cicada":"Cicada","honey-bee":"Honey bee",
 "common-housefly":"Fly","aedes-dengue-mosquito":"Mosquito",
 "green-grasshopper":"Grasshopper","green-katydid":"Katydid",
 "swallowtail-butterfly":"Eastern tiger swallowtail","luna-moth":"Luna moth",
 "wolf-spider":"Wolf spider","garden-orb-weaver-spider":"Yellow garden spider",
 "jewel-beetle":"Jewel beetle","red-ladybug":"Lady beetle",
 "black-garden-ant":"Ant","green-praying-mantis":"Praying mantis",
 "acorn-weevil":"Acorn weevil","aphid":"Aphid","common-earthworm":"Earthworm","garden-snail":"Garden snail",
}
var checks := 0
var failures := PackedStringArray()


func _initialize() -> void:
 _run.call_deferred()


func _check(passed: bool, description: String) -> void:
 checks += 1
 if not passed:
  failures.append(description)
  print("FAIL ",description)


func _create(stage: Node3D, species: String) -> Node3D:
 var npc: Node3D = NPC.instantiate()
 npc.species = species
 npc.flower_landing = species in ["honey-bee","swallowtail-butterfly"]
 npc.rest_landing = species in ["common-housefly","aedes-dengue-mosquito","luna-moth"]
 npc.ground_at = func(point: Vector3) -> Dictionary:
  return {"position":Vector3(point.x,0,point.z),"normal":Vector3.UP}
 stage.add_child(npc)
 npc.set_physics_process(false)
 return npc


func _advance(npc: Node3D, frames: int) -> void:
 for tick in frames:
  npc._physics_process(.025)


func _rest_call(npc: Node3D) -> void:
 npc.seconds = 3.32
 npc.rest = .9
 npc.insect_voice.wait = 0.0
 var scrape_seen := false
 var spider: bool = npc.species=="wolf-spider"
 var spring: bool = npc.arthropod!=null and npc.arthropod.spring!=Vector3.ZERO
 for tick in 5:
  _advance(npc,1)
  if spring:
   var wings: Vector2 = npc.coat.get_shader_parameter(&"orthoptera_wings")
   var legs: Vector4 = npc.coat.get_shader_parameter(&"orthoptera_spring")
   scrape_seen = scrape_seen or (absf(legs.y)>.12 if npc.species=="green-grasshopper" else wings.x>.25)
  elif spider:
   scrape_seen = scrape_seen or npc.arthropod.lift[0]>.12
 _check(npc.activity==&"resting" and npc.insect_voice.playing and is_equal_approx(npc.insect_voice.level,1.0),
  npc.species+" makes a positional call while resting")
 if spring or spider:
  _check(scrape_seen,npc.species+" moves its legs or forewings in time with the rasp")
 if npc.cicada:
  var driver = npc.cicada
  var audible: Vector2 = Sounds.cicada_pulse(npc.insect_voice.elapsed)
  _check(audible.x>.09 and driver.call.is_equal_approx(audible) and is_zero_approx(driver.opening)
   and npc.arthropod.lift.count(0.)==8,
   "the cicada's abdomen follows the perched call with its wings folded and its claws planted")
  var origin: Vector3 = driver.visual.to_global(driver.TYMBAL)
  _check(npc.insect_voice.global_position.distance_to(origin)<.002,
   "the cicada's sound comes from the abdominal plates")
 npc.notice(npc.body.global_position+Vector3(-.10,0,0))
 _advance(npc,7)
 var scrape_stopped := true
 if spring:
  var wings: Vector2 = npc.coat.get_shader_parameter(&"orthoptera_wings")
  scrape_stopped = wings.is_zero_approx()
 elif spider:
  scrape_stopped = npc.arthropod.lift[0]<.14
 if npc.cicada:scrape_stopped = npc.cicada.call.is_zero_approx()
 _check(npc.activity!=&"resting" and not npc.insect_voice.playing and scrape_stopped,
  npc.species+" falls quiet and ends the audible display when approached")
 if npc.cicada:
  npc.reaction_time = 0.
  npc.seconds = .33
  for tick in 11:_advance(npc,1)
  var probe: MeshInstance3D = npc.cicada.rostrum
  var tip := probe.transform*Vector3(0.,-.5,0.)
  var bark: Vector3 = npc.visual.transform*tip
  _check(npc.activity==&"feeding" and npc.cicada.probe>.97 and probe.visible and absf(bark.z)<.001,
   "the resident briefly lowers its sap probe to the bark without shifting its attachment")
  npc.notice(npc.body.global_position+Vector3(-.09,0,0))
  _advance(npc,9)
  _check(not probe.visible and is_zero_approx(npc.cicada.probe),
   "the resident withdraws the sap probe when approached")


func _fitted_wings(npc: Node3D) -> void:
 var driver: InsectFlight = npc.wing_insect
 _check(driver!=null and npc.coat.get_shader_parameter("insect_profile")>0,
  npc.species+" uses wing hinges fitted to the original mesh")
 if npc.species=="common-housefly":
  _check(npc.visual.basis.z.normalized().dot(Vector3.FORWARD)>.98,
   "the housefly's eyes face the direction of travel")


func _fitted_jump(npc: Node3D) -> void:
 npc.notice(npc.body.global_position+Vector3(-.085,0,0))
 var initial: Vector3 = npc.body.position
 var forward: float = npc.arthropod.fit.get("forward",1.)
 _check((npc.visual.basis.z.normalized()*forward).dot(Vector3.FORWARD)>.99,
  npc.species+" faces forward on its original mesh")
 if npc.species=="house-cricket":
  var vertices: PackedVector3Array = npc.visual.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
  var connected := {}
  var highest := -INF
  for vertex in vertices:
   highest = maxf(highest,vertex.y)
   if vertex.y>.319 and vertex.y<.334 and absf(vertex.x)>.08 and absf(vertex.z+.319)<.014:
    connected[signf(vertex.x)] = true
  _check(connected.size()==2 and highest<.84,"the source cricket has two joined antennae and no floating duplicate tips")
 var loaded := false
 var push := false
 var reached := false
 var landed := false
 var within_patrol := true
 for frame in 55:
  _advance(npc,1)
  var pose: Vector4 = npc.coat.get_shader_parameter(&"orthoptera_spring")
  var position: Vector3 = npc.body.position
  loaded = loaded or (npc.activity==&"loading_jump" and pose.w>.012 and position.is_equal_approx(initial))
  push = push or (npc.activity==&"retreating" and position.y>.0 and pose.y>.40)
  reached = reached or (position.y>.0 and pose.z>.57)
  landed = landed or (npc.spring_landing>.80 and absf(position.y)<.002 and pose.w>.04)
  within_patrol = within_patrol and Vector2(position.x,position.z).length()<=float(npc.radius)+.002
  if landed:break
 _check(loaded and push and reached and landed and within_patrol,npc.species+" loads, pushes, reaches and lands inside its original patrol")


func _flier(npc: Node3D) -> void:
 npc.seconds = PI/(float(npc.profile.speed)*.48)
 var landed_state: StringName = &"visiting_flower" if npc.species=="honey-bee" else &"perched"
 var flew := false
 var perched := false
 var reach := true
 for tick in 480:
  npc._physics_process(.025)
  var at: Vector3 = npc.body.position
  reach = reach and Vector2(at.x,at.z).length()<=float(npc.radius)+.003
  flew = flew or (npc.activity==&"hovering" and npc.insect_voice.playing and npc.insect_voice.level>.9)
  if npc.activity==landed_state and not npc.insect_voice.playing and npc.wing_drive<.03 and npc.body.basis.y.dot(Vector3.UP)>.995:
   perched = absf(at.y-float(npc.landing_height))<.001
   break
 _check(flew and perched and reach,npc.species+" buzzes in flight, then settles and goes silent at contact")
 var parked: Vector4 = npc.coat.get_shader_parameter("insect_right")
 _check(absf(parked.z-float(npc.wing_insect.fit.park))<.033,
  npc.species+" brings its wings back to the source-fitted resting angle")
 npc.notice(npc.body.global_position+Vector3(-.11,0,0))
 _advance(npc,13)
 _check(npc.activity==&"darting" and npc.insect_voice.playing and npc.insect_voice.pitch_scale>1.03
  and npc.body.position.y>float(npc.landing_height)+.012,npc.species+" leaves its perch with a stronger buzz")


func _honey_bee_pollen(npc: Node3D) -> void:
 var pollen: InsectFlight.HoneyPollen = npc.wing_insect.pollen
 npc.seconds = PI/(float(npc.profile.speed)*.48)
 var flower := false
 var buzz := true
 var stamps: Array[int] = []
 for tick in 580:
  _advance(npc,1)
  if npc.activity==&"visiting_flower":
   flower = flower or (pollen.loose.length()>0.15 and pollen.load.is_zero_approx())
  if pollen.stamped>=0:
   stamps.append(pollen.stamped)
   buzz = buzz and npc.activity==&"hovering" and npc.insect_voice.playing
  if stamps.size()==4:break
 _check(flower and stamps==[0,1,0,1] and buzz and pollen.load.x>.20 and pollen.load.y>.20,
  "the honey bee collects at its existing flower and packs both loads to the flight buzz")
 var loaded := pollen.load
 npc.notice(npc.body.global_position+Vector3(.11,0.,0.))
 _advance(npc,5)
 _check(pollen.age<0. and pollen.press.is_zero_approx() and pollen.load==loaded
  and pollen.pellets[0].visible and pollen.pellets[1].visible,
  "an escaping honey bee interrupts packing and keeps the pellets on its hind legs")


func _wing_contacts(npc: Node3D) -> void:
 npc.seconds = PI/(float(npc.profile.speed)*.48)
 var landed: StringName = &"visiting_flower" if npc.flower_landing else &"perched"
 var count := 0
 var synchronized := true
 var perched := false
 for tick in 480:
  var before: float = npc.stroke_phase
  _advance(npc,1)
  if is_zero_approx(npc.insect_voice.elapsed):
   count += 1
   synchronized = synchronized and npc.stroke_phase>=PI and before<PI
  if npc.activity==landed and npc.wing_drive<.04:
   perched = absf(npc.body.position.y-float(npc.landing_height))<.001 and not npc.insect_voice.playing
   break
 _check(count>30 and synchronized,npc.species+" sounds steady downstrokes in flight")
 _check(perched,npc.species+" settles and falls silent on its configured perch")
 var resting_pose: Vector4 = npc.coat.get_shader_parameter("insect_right")
 var fold: float = absf(resting_pose.x-npc.wing_insect.fit.rest)
 _check(fold<.064,npc.species+" settles with the appropriate folded or spread wing pose")
 npc.notice(npc.body.global_position+Vector3(-.11,0,0))
 var audible := false
 for tick in 16:
  _advance(npc,1)
  audible = audible or (npc.activity==&"darting" and is_zero_approx(npc.insect_voice.elapsed))
 _check(audible and npc.body.position.y>float(npc.landing_height)+.01,
  npc.species+" resumes wing sounds on escape flight")


func _web_contacts(npc: Node3D) -> void:
 npc.seconds = 3.10
 npc.insect_voice.wait = 0.0
 var spider = npc.orb_spider
 var toe: Vector3 = npc.body.transform*npc.visual.transform*spider.foot(4)
 var upper: Vector3 = npc.visual.transform*Vector3(0.,.2,-.6)
 var lower: Vector3 = npc.visual.transform*Vector3(0.,-.1,.27)
 _check(upper.y>lower.y and absf(toe.z-spider.Silk.PLANE)<.001,
  "garden spider hangs head-down, with the fitted soles in the orb plane")
 var sampled := false
 var contact := false
 var forefoot := false
 var moving := false
 for tick in 10:
  _advance(npc,1)
  var shift := float(npc.web_silk.get_shader_parameter(&"hub_shift"))
  sampled = sampled or (absf(shift)>.002 and absf(shift-npc.body.position.z)<.001)
  moving = moving or npc.arthropod.lift.count(0.)<8
  if is_zero_approx(npc.insect_voice.elapsed):
   var tip: Vector3 = npc.visual.to_global(spider.foot(4)+spider.displacement)
   contact = spider.leg==4 and spider.lock>.99 and tip.distance_to(spider.contact_at)<.0002
   forefoot = npc.insect_voice.global_position.distance_to(tip)<.0002
 _check(sampled and moving and npc.activity==&"checking_web","the garden spider steps along the web and plucks at the hub")
 _check(contact and forefoot,"the quiet cue comes from the front tarsus as it grips the strand")
 npc.notice(npc.body.global_position+Vector3(.11,0,0))
 _advance(npc,1)
 _check(is_zero_approx(npc.insect_voice.elapsed) and npc.insect_voice.playing and spider.shake==1.0
  and spider.leg==0 and spider.lock>.99,
  "disturbing the spider makes its other front leg trigger one stronger flex")
 _advance(npc,26)
 _check(npc.activity==&"alert" and not npc.insect_voice.playing and spider.leg==-1
  and is_zero_approx(float(npc.web_silk.get_shader_parameter(&"hub_shift")))
  and is_zero_approx(float(npc.web_silk.get_shader_parameter(&"strand_pull"))),
  "the spider releases the strand and silk returns to its plane without repeating the cue")


func _leaf_contacts(npc: Node3D) -> void:
 npc.rest = 0.0
 npc.has_target = true
 npc.target = Vector2(.13,0)
 var count := 0
 var synchronized := true
 for tick in 160:
  var before: int = npc.arthropod.contact if npc.arthropod else npc.last_leaf_step
  _advance(npc,1)
  if is_zero_approx(npc.insect_voice.elapsed):
   count += 1
   var contact: int = npc.arthropod.contact if npc.arthropod else npc.last_leaf_step
   synchronized = synchronized and npc.activity==&"walking" and contact!=before
 _check(count>=4 and synchronized,npc.species+" makes small contacts in time with its grounded crawl")
 npc.rest = .8
 _advance(npc,3)
 _check(npc.activity==&"resting" and not npc.insect_voice.playing,npc.species+" footsteps stop while resting")
 if npc.species in ["black-garden-ant","green-praying-mantis"]:
  var search := false
  for tick in 14:
   _advance(npc,1)
   if npc.mantis:
    search = search or absf(npc.mantis.pose.z)>.09
   else:
    var feelers: Vector4 = npc.coat.get_shader_parameter(&"arthropod_action")
    search = search or (absf(feelers.x)>.12 and absf(feelers.x-feelers.y)>.08)
  _check(search,npc.species+" continues its antenna or head sweep while planted")
 if npc.mantis:
  npc.rest = 2.5
  npc.mantis.resting_age = 0.
  var anchor: Vector3 = npc.body.global_position
  var caught := 0
  var extended := false
  var planted := true
  for tick in 82:
   _advance(npc,1)
   extended = extended or npc.mantis.pose.y>1.28
   if npc.mantis.caught:
    caught += 1
    planted = planted and npc.activity==&"ambushing" and npc.mantis.grasp.playing
    planted = planted and npc.body.global_position.distance_to(anchor)<.001 and npc.arthropod.lift.count(0.)==8
  _check(caught==1 and extended and planted,"mantis waits, strikes once on planted feet, and sounds at the grasp")
  npc.notice(anchor+Vector3(.03,0,0))
  _advance(npc,3)
  _check(npc.mantis.pose.y<.05 and not npc.mantis.grasp.playing,"mantis folds its forelegs and abandons the catch when approached")
  _mantis_grooming(npc)


func _mantis_grooming(npc: Node3D) -> void:
 var mantis = npc.mantis
 npc.reaction_time = 0.
 npc.rest = .51
 mantis.clock = 8.
 var anchor: Vector3 = npc.body.global_position
 var arms: Array[float] = []
 var steady := true
 for tick in 79:
  _advance(npc,1)
  if npc.activity==&"grooming":
   steady = steady and npc.arthropod.lift.count(0.)==8 and npc.body.global_position.distance_to(anchor)<.001
  if mantis.brushed:
   arms.append(mantis.groom.x)
   steady = steady and mantis.brush.playing and npc.activity==&"grooming"
   var mouth: Vector3 = mantis.mouth_position(float(mantis.coat.get_shader_parameter(&"mantis_mouth")))
   steady = steady and npc.visual.to_local(mantis.brush.global_position).distance_to(mouth)<.020
 _check(arms==[-1.,1.] and steady,"the resting mantis cleans its forelegs with separate positional brushes while staying on the perch")
 _advance(npc,8)
 _check(npc.activity==&"walking" and mantis.groom.is_zero_approx() and not mantis.brush.playing,
  "the mantis resumes walking after grooming")
 npc.rest = .51
 mantis.clock = 16.
 for tick in 31:
  _advance(npc,1)
  if mantis.brushed:break
 _check(npc.activity==&"grooming" and mantis.brush.playing,"the mantis is grooming when the observer approaches")
 npc.notice(npc.body.global_position+Vector3(.03,0,0))
 _advance(npc,1)
 _check(npc.activity!=&"grooming" and mantis.groom.is_zero_approx() and not mantis.brush.playing,
  "an approaching observer interrupts grooming and its sound")


func _probe_or_graze(npc: Node3D, parameter: StringName) -> void:
 npc.rest = 1.3
 _advance(npc,1)
 var initial: Vector3 = npc.body.global_position
 var contact := false
 for tick in 30:
  _advance(npc,1)
  if is_zero_approx(npc.insect_voice.elapsed):
   contact = npc.activity==&"resting" and absf(float(npc.coat.get_shader_parameter(parameter)))>.80
 _check(contact and npc.body.global_position.distance_to(initial)<.001,
  npc.species+" makes a quiet contact while lowering its front and holding position")
 if npc.species=="acorn-weevil":
  var driver: RefCounted = npc.plant_feeder
  _check(driver.acorn.visible and driver.gait.lift.count(0.)==8 and
   driver.voice.global_position.is_equal_approx(driver.visual.to_global(driver.contact_at)),
   "the weevil braces against the acorn and localizes the rasp at the rostrum")
 npc.notice(npc.body.global_position+Vector3(.09,0,0))
 _advance(npc,10)
 _check(not npc.insect_voice.playing and is_zero_approx(float(npc.coat.get_shader_parameter(parameter))),
  npc.species+" stops its contact sound and pose when approached")
 if npc.species=="garden-snail":
  _check(npc.soil.feelers==Vector2.ONE and npc.soil.state.w>.95 and
   float(npc.coat.get_shader_parameter(&"snail_retract"))>.95 and npc.body.global_position.distance_to(initial)<.002,
   "the snail stays put and retracts its feelers with its shell planted")
  _advance(npc,120)
  _check(is_zero_approx(float(npc.coat.get_shader_parameter(&"snail_retract")))
   and npc.body.global_position.distance_to(initial)>.003,"the snail extends and resumes crawling after the disturbance")


func _aphid_contact(npc: Node3D) -> void:
 var initial: Vector3 = npc.body.global_position
 npc.seconds = .05
 _advance(npc,16)
 _check(npc.plant_feeder.stylet.visible and npc.plant_feeder.stylet_depth>.75,
  "the attached aphid extends its stylet on a quiet host")
 npc.notice(initial+Vector3(.166,0,0))
 _advance(npc,4)
 _check(npc.activity==&"alert" and not npc.insect_voice.playing,"the aphid stays attached and silent at the outer notice range")
 npc.notice(initial+Vector3(.065,0,0))
 _advance(npc,3)
 _check(npc.insect_voice.playing and npc.plant_feeder.gait.lift.count(0.)==7
  and not npc.plant_feeder.stylet.visible and absf(float(npc.coat.get_shader_parameter(&"aphid_kick")))>.6
  and npc.body.global_position.distance_to(initial)<.001,"the close approach produces one hind-leg flick and leaf contact")
 _advance(npc,16)
 npc.notice(initial+Vector3(.065,0,0))
 _advance(npc,4)
 _check(not npc.insect_voice.playing and is_zero_approx(float(npc.coat.get_shader_parameter(&"aphid_kick"))),
  "the aphid does not repeat its kick during the same encounter")


func _worm_contacts(npc: Node3D) -> void:
 npc.seconds = 0.0
 npc.rest = 0.0
 npc.has_target = true
 npc.target = Vector2(.13,0)
 var pulses := 0
 var anchors := {}
 var slowest := INF
 var fastest := 0.0
 for tick in 125:
  var before: Vector3 = npc.body.global_position
  _advance(npc,1)
  var motion: float = npc.body.global_position.distance_to(before)
  slowest = minf(slowest,motion)
  fastest = maxf(fastest,motion)
  if is_zero_approx(npc.insect_voice.elapsed):
   pulses += 1
   anchors[npc.soil.contact] = true
   _check(npc.insect_voice.global_position.is_equal_approx(npc.visual.to_global(npc.soil.tone_point)),
    "the worm's soil cue follows the current anchor")
 _check(pulses>=3 and anchors.size()==2 and fastest>slowest*4.0 and slowest>0.0,
  "the worm alternates slow anchor phases and forward motion with damp contact cues")
 npc.rest = .8
 _advance(npc,6)
 _check(npc.activity==&"resting" and not npc.insect_voice.playing,
  "the worm stops sounding when its crawl pauses")


func _check_card(guide: Dictionary, label: String) -> void:
 var entry: Dictionary = guide.get(label,{})
 var photos := 0
 for block: Dictionary in entry.get("content",[]):
  if block.type=="photo" and Guide.photo_texture(block.file,false)!=null:
   photos += 1
 _check(photos>0,label+" has a loadable offline identification photo")

func _beetle_escape(npc: Node3D, title: String) -> void:
 var driver: BeetleFlight = npc.beetle
 _advance(npc,6)
 var start: Vector3 = npc.body.global_position
 npc.notice(start+Vector3.LEFT*.045)
 if npc.species==BeetleFlight.JEWEL_BEETLE:
  _advance(npc,12)
  _check(npc.activity==&"defending" and driver.defense>.97 and npc.body.global_position.distance_to(start)<.002
   and is_zero_approx(driver.cover_open) and not driver.voice.playing,
   "Jewel beetle stays put and retracts its feet and antennae when a threat approaches closely")
  _advance(npc,9)
 _advance(npc,3)
 _check(npc.activity==&"loading_jump" and npc.body.global_position.distance_to(start)<.002
  and driver.cover_open>.32 and driver.spread<.02 and not driver.voice.playing,
  title+" lifts its wing covers before leaving the leaf")
 var high := 0.
 var furthest := 0.
 var unfurled := false
 for tick in 42:
  _advance(npc,1)
  high = maxf(high,npc.body.global_position.y-start.y)
  furthest = maxf(furthest,Vector2(npc.body.position.x,npc.body.position.z).length())
  unfurled = unfurled or (npc.activity==&"darting" and driver.extension>.94 and driver.voice.level>.8)
 _check(furthest<=npc.radius+.002 and high>.045 and unfurled,
  title+" flies away with a wing buzz inside its existing roaming radius")
 _check(npc.leap_duration==0. and absf(npc.body.global_position.y-start.y)<.002
  and driver.cover_open<.04 and not driver.shoulders[0].visible and not driver.voice.playing,
  title+" returns to a foothold and closes its wing cases")

func _resident_luna(stage: Node3D) -> void:
 var fauna := LunaFixture.new()
 fauna.terrain_at = func(point: Vector2) -> Transform3D:
  return Transform3D(Basis.IDENTITY,Vector3(point.x,.20,point.y))
 stage.add_child(fauna)
 fauna.set_process(false)
 var home := Vector2(3.5,2.1)
 fauna._add_flier(fauna.moths,"LunaMoth",home,fauna.Wings.woodland_wing(true),Color("#a3a460"),.91)
 var resident: Dictionary = fauna.moths[0]
 var moth: Node3D = resident.node
 var wing: InsectFlight = resident.luna
 var visual: MeshInstance3D = resident.model
 fauna._process(0.)
 var start := moth.global_position
 var warm_rustle := false
 for tick in 14:
  fauna._process(.025)
  warm_rustle = warm_rustle or (wing.warm_tick and resident.voice.playing)
 var foot := moth.to_global(InsectFlight.luna_footing(visual))
 _check(visual.get_meta("source_model")==InsectFlight.MOTH and warm_rustle
  and absf(foot.y-.20)<.003 and moth.global_position.is_equal_approx(start),
  "Resident Luna moth warm-up keeps its stock tarsi seated and rustles on a wingbeat")
 fauna.seconds = 9.44
 fauna._process(0.)
 start = moth.global_position
 fauna.frog_observers = PackedVector3Array([start+Vector3.LEFT*.18])
 var rustle := false
 var wingtail := 0.
 for tick in 17:
  fauna._process(.025)
  var motion: Vector3 = wing.coat.get_shader_parameter("luna_tail_motion")
  wingtail = maxf(wingtail,motion.y)
  rustle = rustle or resident.voice.playing
 var at := moth.global_position
 _check(at.x>start.x+.27 and at.y>start.y+.24 and wingtail>.80 and rustle
  and Vector2(at.x,at.z).distance_to(home)<=.553,
  "Resident Luna moth flies away with live tail flex and wing sound inside its existing orbit")
 fauna.frog_observers.clear()
 fauna.seconds = 19.42
 for tick in 33:fauna._process(.025)
 foot = moth.to_global(InsectFlight.luna_footing(visual))
 var parked: Vector3 = wing.coat.get_shader_parameter("luna_tail_motion")
 _check(absf(foot.y-.20)<.003 and Vector2(foot.x,foot.z).distance_to(home)<.012
  and is_zero_approx(parked.y) and not resident.voice.playing,
  "Resident Luna moth lands at its original rest spot with the tails quiet and feet planted")


func _run() -> void:
 if "--test-session" not in OS.get_cmdline_user_args():
  push_error("Run with --test-session")
  quit(2)
  return
 var require_models := "--require-models" in OS.get_cmdline_user_args()
 var stage := Node3D.new()
 root.add_child(stage)
 var guide := Guide.read_catalog(Guide.CATALOG)
 var signatures := {}
 for source: String in SPECIES:
  var label: String = SPECIES[source]
  _check_card(guide,label)
  var npc := _create(stage,source)
  if not is_instance_valid(npc.visual):
   _check(not require_models and not is_instance_valid(npc.insect_voice),label+" stays silent with no local model")
   continue
  if InsectFlight.FITS.has(source):_fitted_wings(npc)
  if npc.arthropod:
   var skin: PackedFloat32Array = npc.visual.mesh.surface_get_arrays(0)[Mesh.ARRAY_CUSTOM0]
   var toes := {}
   for vertex in range(0,skin.size(),4):
    if skin[vertex+1]>.75:toes[int(skin[vertex])] = true
   _check(toes.size()==npc.arthropod.fit.legs.size()*2,label+" preserves every fitted leg on the source mesh")
  var wave: AudioStreamWAV = npc.insect_voice.stream
  var pcm := wave.data
  signatures[hash(pcm)] = true
  var peak := 0
  for i in range(0,pcm.size(),2):
   peak = maxi(peak,absi(pcm.decode_s16(i)))
  var quiet_cue: bool = source=="wolf-spider" or npc.insect_voice.event!=&""
  _check(peak>(2800 if quiet_cue else 8000) and peak<26500 and wave.mix_rate==Sounds.RATE,
   label+" has a distinct unclipped synthesized cue")
  if npc.insect_voice.flight_loop:
   var seam := pcm.decode_s16(0)-pcm.decode_s16(pcm.size()-2)
   var next := pcm.decode_s16(2)-pcm.decode_s16(0)
   _check(wave.loop_mode==AudioStreamWAV.LOOP_FORWARD and wave.loop_end==Sounds.RATE and absi(seam-next)<140,
    label+" has a phase-matched continuous buzz")
   _flier(npc)
   if source==InsectFlight.BEE:_honey_bee_pollen(_create(stage,source))
  else:
   _check(wave.loop_mode==AudioStreamWAV.LOOP_DISABLED and pcm.decode_s16(0)==0 and pcm.decode_s16(pcm.size()-2)==0,
    label+" call ends at silence")
   match npc.insect_voice.event:
    &"wing": _wing_contacts(npc)
    &"step": _leaf_contacts(npc)
    &"web": _web_contacts(npc)
    &"anchor": _worm_contacts(npc)
    &"probe": _probe_or_graze(npc,&"weevil_probe")
    &"graze": _probe_or_graze(npc,&"snail_graze")
    &"kick": _aphid_contact(npc)
    _: _rest_call(npc)
  if npc.arthropod and npc.arthropod.spring!=Vector3.ZERO:
   npc.reaction_time = 0.0
   npc.leap_duration = 0.0
   npc.rest = .9
   npc.body.position = Vector3.ZERO
   _fitted_jump(npc)
 for beetle: String in BeetleFlight.FITS:
  if ResourceLoader.exists("res://assets/local_woodland_models/"+beetle+".glb","PackedScene"):
   _beetle_escape(_create(stage,beetle),SPECIES[beetle])
 if ResourceLoader.exists("res://assets/local_woodland_models/luna-moth.glb","PackedScene"):
  _resident_luna(stage)
 if require_models:
  _check(signatures.size()==SPECIES.size(),"all invertebrate cues have distinct waveforms")
 print("WOODLAND_NPC_INSECT_SMOKE ",JSON.stringify({"checks":checks,"failures":failures}))
 quit(0 if failures.is_empty() else 1)
