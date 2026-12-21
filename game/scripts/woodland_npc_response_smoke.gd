extends SceneTree

const NPC := preload("res://animals/woodland_npc.tscn")
const Motion := preload("res://scripts/woodland_woodpecker_motion.gd")
const CHECK_MODELS := ["diamondback-rattlesnake","garden-snail","honey-bee","red-headed-woodpecker","pileated-woodpecker","river-otter","fox-squirrel"]
const InsectFlight := preload("res://scripts/woodland_insect_flight.gd")
const Guide := preload("res://scripts/woodland_field_guide.gd")
const SmallFauna := preload("res://scripts/woodland_small_fauna.gd")
const Pond := preload("res://scripts/pond_wildlife.gd")
const Visitors := preload("res://scripts/woodland_visitors.gd")
const Jewelwings := preload("res://scripts/woodland_ebony_jewelwings.gd")

class SmallFaunaFixture extends SmallFauna:
 func _ready() -> void:
  set_process(false)
class StriderFixture extends Visitors:
 func _ready() -> void:
  set_process(false)

const WATERFOWL := ["mallard-duck","canada-goose","wood-duck"]
var game: Node3D
var checks := 0
var failures := PackedStringArray()
var observers := PackedVector3Array()


func _initialize() -> void:
 _run.call_deferred()


func _check(condition: bool, label: String) -> void:
 checks += 1
 if not condition:
  failures.append(label)
  print("FAIL ",label)


func _fixture(parent: Node3D, species: String, origin: Vector3) -> Node3D:
 var npc: Node3D = NPC.instantiate()
 npc.species = species
 npc.position = origin
 parent.add_child(npc)
 npc.set_physics_process(false)
 return npc


func _advance(actor: Node3D, count: int) -> void:
 for tick in count:
  actor._physics_process(.025)


func _woodpecker(bird: Node3D) -> void:
 var driver: Motion = bird.woodpecker
 bird.seconds = 0.
 _advance(bird,3)
 var tap: AudioStreamWAV = driver.score[Motion.TAPS].stream
 var first: float = driver.score[Motion.TAPS].strikes[0]
 var first_sample := roundi(tap.mix_rate*first)
 var peak := 0
 var bytes := tap.data
 for index in range(0,bytes.size(),2):peak = maxi(peak,absi(bytes.decode_s16(index)))
 _check(driver.voice.playing and driver.voice.stream==tap and tap.mix_rate==24000 and peak>3000 and peak<30000
  and bytes.decode_s16(2*(first_sample-3))==0 and absi(bytes.decode_s16(2*(first_sample+12)))>30,
  bird.species+" starts its fitted foraging phrase with an unclipped bill tap")
 bird.seconds = 2.
 _advance(bird,12)
 _check(driver.brace>.98 and driver.tail_angle<-.52 and driver.grip.is_zero_approx(),
  bird.species+" rests with claws and tail braced")
 bird.seconds = float(driver.fit.display_at)-.025
 _advance(bird,2)
 var beats: PackedFloat32Array = driver.score[Motion.DRUM].strikes
 var drum: AudioStreamWAV = driver.score[Motion.DRUM].stream
 var rhythm := (beats[1]-beats[0]<beats[20]-beats[19] and drum.get_length()>2.55) if bird.species==Motion.PILEATED else beats[21]-beats[20]>.32
 _check(bird.activity==&"drumming" and driver.voice.stream==drum and driver.voice.playing and rhythm,
  bird.species+" plays its distinct rolling or burst drum")
 var at: Vector3 = bird.body.global_position
 observers = PackedVector3Array([at+Vector3(.18,0,0),at+Vector3(-.38,0,0)])
 _advance(bird,12)
 _check(bird.activity==&"alert" and not driver.voice.playing and bird.alert_turn>.40,
  "the nearest observer interrupts the drum and turns the bird's head toward the approach")
 _check(bird.body.global_position.is_equal_approx(at),"a startled woodpecker keeps its bark contact")
 observers.clear()
 _advance(bird,113)
 _check(bird.reaction_time<=0.0 and absf(bird.alert_turn)<.008 and bird.activity in
  [&"watching",&"pecking",&"drumming"],"the perched bird resumes its routine after the observer leaves")


func _flight(bee: Node3D) -> void:
 var at: Vector3 = bee.body.global_position
 var source := at+Vector3(-.12,0,0)
 observers = PackedVector3Array([source])
 var initial_distance := at.distance_to(source)
 _advance(bee,13)
 var offset := Vector2(bee.body.position.x,bee.body.position.z)
 _check(bee.activity==&"darting" and bee.body.global_position.distance_to(source)>initial_distance+.035
  and offset.length()<=float(bee.radius)+.002,"the bee darts away within its allotted flight space")
 observers.clear()
 _advance(bee,134)
 _check(bee.activity==&"hovering" and bee.flight_alert<.02,"the bee settles back into its hovering visits")


func _feeding(squirrel: Node3D) -> void:
 squirrel.seconds = 2.2
 _advance(squirrel,1)
 var acorn: Node3D = squirrel.feeding.food
 var feeding_y := acorn.position.y
 squirrel.notice(squirrel.body.global_position+Vector3(.20,0,0))
 _advance(squirrel,1)
 _check(acorn.position.y>feeding_y-.035 and squirrel.feeding_focus<1.0,
  "an interrupted squirrel starts lowering the acorn without snapping to the idle pose")
 _advance(squirrel,14)
 _check(squirrel.activity==&"alert" and squirrel.feeding_focus==0.0 and acorn.position.y<feeding_y-.08,
  "the squirrel lowers the acorn and keeps watch until the disturbance passes")


func _dive(otter: Node3D) -> void:
 otter.seconds = 0.0
 _advance(otter,1)
 var start: Vector3 = otter.body.global_position
 var source := start+Vector3(-.45,0,0)
 observers = PackedVector3Array([source])
 _advance(otter,24)
 var at: Vector3 = otter.body.global_position
 _check(otter.reaction_time>0.0 and at.y<start.y-.48 and at.y>=-1.78 and at.x>start.x+.20,
  "the otter dives and retreats while staying above the bed")
 observers.clear()
 otter.seconds = 8.8
 _advance(otter,116)
 _check(otter.reaction_time<=0.0 and otter.dive<.15 and otter.body.global_position.y>-.36,
  "the otter resurfaces after the disturbance")


func _diamondback(stage: Node3D) -> void:
 var snake := _fixture(stage,"diamondback-rattlesnake",Vector3(12.,0.,0.))
 snake.ground_at = func(point: Vector3) -> Dictionary:
  return {"position":Vector3(point.x,0.,point.z),"normal":Vector3.UP}
 snake.rest = 0.
 snake.has_target = true
 snake.target = Vector2(.96,0.)
 _advance(snake,29)
 var start: Vector3 = snake.body.global_position
 _check(snake.activity==&"walking" and snake.diamondback.extent>.8 and snake.diamondback.traveler.visible,
  "the diamondback walks its supplied route using its extended silhouette")
 snake.notice(start+Vector3(0.,0.,.12))
 _advance(snake,18)
 var driver: RefCounted = snake.diamondback
 _check(snake.activity==&"alert" and snake.body.global_position.is_equal_approx(start) and
  driver.extent<.03 and driver.state.w>.90 and driver.tail_voice.playing and
  driver.tail_at.is_equal_approx(driver.tail_voice.global_position),
  "the diamondback halts and rattles from the tail without leaving its coil")
 var elapsed: float = driver.rattle_age
 snake.notice(start+Vector3(0.,0.,.12))
 _advance(snake,8)
 _check(driver.rattle_age>elapsed+.18,"the warning cue fires once during a continuous approach")
 _advance(snake,104)
 _check(not driver.tail_voice.playing and snake.body.global_position.distance_to(start)>.10,
  "the diamondback quiets and resumes its route")


func _waterfowl(world: Node3D) -> void:
 var streams := {}
 for index in WATERFOWL.size():
  var label: String = WATERFOWL[index]
  var bird := _fixture(world,label,Vector3(.1+index*.17,0,0))
  var voice: AudioStreamPlayer3D = bird.bird_voice
  _check(is_instance_valid(voice),label+" loads its call through the normal NPC scene")
  if not is_instance_valid(voice):
   continue
  bird.observers_at = func() -> PackedVector3Array: return PackedVector3Array()
  var wave := voice.stream as AudioStreamWAV
  var bytes := wave.data
  var peak := 0
  for sample in range(0,bytes.size(),2):
   peak = maxi(peak,absi(bytes.decode_s16(sample)))
  streams[hash(bytes)] = true
  _check(wave.mix_rate==24000 and bytes.decode_s16(0)==0 and bytes.decode_s16(bytes.size()-2)==0
   and peak>3800 and peak<24500,label+" uses an unclipped call with quiet endpoints")
  _advance(bird,2)
  voice.cooldown = 0.0
  bird.notice(bird.body.global_position+Vector3(-.16,0,0))
  _advance(bird,3)
  var nod: float = bird.coat.get_shader_parameter(&"amount")
  _check(voice.playing and float(voice.call_age)<.08 and nod<-.17,
   label+" raises its head while the newly triggered call plays")
  var age: float = voice.call_age
  voice.advance(.15,false,true)
  voice.advance(.15,true,true)
  _check(float(voice.call_age)>age+.27,label+" suppresses repeated alerts during its cooldown")
  voice.stop()
  voice.advance(8.0,false,false)
  voice.next_call = -.01
  _check(not voice.playing,label+" stays silent without an audible perch or surface")
  voice.advance(.01,false,true)
  _check(voice.playing and is_zero_approx(float(voice.call_age)),label+" can call occasionally when calm")
  bird.queue_free()
 _check(streams.size()==WATERFOWL.size(),"the three waterfowl use distinct synthesized waveforms")


func _cecropia(stage: Node3D, require_models: bool) -> void:
 var moth: Node3D = NPC.instantiate()
 moth.species = InsectFlight.CECROPIA
 moth.rest_landing = true
 moth.flower_landing = true
 stage.add_child(moth)
 moth.set_physics_process(false)
 if moth.visual==null:
  _check(not require_models and moth.wing_insect==null,"Cecropia remains optional without the Downloads model")
  moth.free()
  return
 var flight: InsectFlight = moth.wing_insect
 moth.seconds = 0.
 moth.body.position = Vector3.UP*float(moth.landing_height)
 moth.wing_drive = 0.
 var origin: Vector3 = moth.body.position
 var warmed := false
 var rustled := false
 for tick in 14:
  moth._physics_process(.021)
  warmed = warmed or (moth.activity==&"perched" and flight.cecropia.warmth>.61)
  rustled = rustled or moth.insect_voice.playing
 _check(warmed and rustled and origin.is_equal_approx(moth.body.position) and flight.cecropia.grip>.99,
  "Cecropia warms its wings and grips its rest perch")
 moth.notice(moth.body.global_position+Vector3(.047,0.,0.))
 var ascended := false
 var phase_before := flight.phase
 for tick in 13:
  moth._physics_process(.024)
  ascended = ascended or moth.body.position.y>origin.y+.035
 _check(ascended and not is_equal_approx(phase_before,flight.phase) and flight.drive>.83
  and flight.cecropia.grip<.20 and moth.activity==&"darting","Cecropia tucks its tarsi and flies away on approach")
 var field_subject: Dictionary = moth.field_subject()
 var card: Dictionary = Guide.read_catalog(Guide.CATALOG).get(field_subject.name,{})
 var photo := false
 for item: Dictionary in card.get("content",[]):
  if item.type=="photo" and Guide.photo_texture(item.file,false)!=null:photo = true
 _check(photo and card.scientific_name=="Hyalophora cecropia","Cecropia has its own offline identification card")
 moth.free()


func _monarch_rest_and_feed(stage: Node3D, require_models: bool) -> void:
 var fixture := SmallFaunaFixture.new()
 stage.add_child(fixture)
 fixture._add_flier(fixture.butterflies,"MonarchButterfly",Vector2.ZERO,SmallFauna.Wings.woodland_wing(false),Color("#302523"),.86)
 var actor: Dictionary = fixture.butterflies[0]
 if not actor.has("monarch"):
  _check(not require_models and actor.wings[0].visible,"Monarch keeps the bundled wings when its optional source is absent")
  fixture.free()
  return
 var bloom := Vector3(.15,.30,-.4)
 actor.nectar_stops = PackedVector3Array([bloom,bloom+Vector3(.6,.13,-.4)])
 var driver: InsectFlight = actor.monarch
 for i in 36:fixture._visit_flowers(actor,.016*i,.016)
 var foot: Vector3 = actor.node.to_global(driver.monarch.footing())
 var tip: Vector3 = actor.model.to_global(driver.monarch.tip)
 _check(absf(foot.y-bloom.y)<.003 and tip.distance_to(bloom)<.012 and driver.monarch.reach>.85,
  "Resident monarch plants its tarsi on the authored bloom and reaches the nectar")
 _check(actor.node.position.is_equal_approx(bloom+Vector3.UP*.018),
  "The fitted monarch shares the original route and flower-stop position")
 var sound := false
 for i in 41:
  fixture._visit_flowers(actor,2.22+.016*i,.016)
  sound = sound or actor.voice.playing
 _check(driver.drive>.90 and driver.monarch.reach<.02 and sound
  and actor.node.position.y>bloom.y+.15,"Resident monarch coils its proboscis in flight and sounds a wing contact")
 var card: Dictionary = Guide.read_catalog(Guide.CATALOG).get("Monarch butterfly",{})
 var photo := false
 for item: Dictionary in card.get("content",[]):
  if item.type=="photo" and Guide.photo_texture(item.file,false)!=null:photo = true
 _check(photo and card.scientific_name=="Danaus plexippus","The Monarch keeps its native field guide and offline reference photo")
 fixture.free()


func _darner_perch(stage: Node3D) -> void:
 var pond := Pond.new()
 var insect := pond._dragonfly("TestDarner",false)
 pond.remove_child(insect)
 stage.add_child(insect)
 var grip := Transform3D(Basis.IDENTITY,Vector3(.45,.38,.9))
 var curve := Pond._darner_curve(grip,1.,1.)
 var driver: Pond.DarnerMotion = insect.get_meta("darner")
 pond._pose_darner(insect,grip,curve,.11,0.)
 _check(insect.position.is_equal_approx(curve[0]) and driver.grip>.99 and insect.rotation.x>1.2,
  "Resident darner keeps its upright reed grip")
 var hover_a := Pond.DARNER_REST+Pond.DARNER_FLIGHT*.46
 var hover_b := Pond.DARNER_REST+Pond.DARNER_FLIGHT*.51
 pond._pose_darner(insect,grip,curve,hover_a,.02)
 var start := insect.position
 var before := driver.strokes
 pond._pose_darner(insect,grip,curve,hover_b,.02)
 _check(start.distance_to(insect.position)<.036 and driver.grip<.03 and before.distance_to(driver.strokes)>.22,
  "Resident darner holds its hover while its independent wings keep working")
 _check(driver.prey.visible and driver.bowl>.22,"The resident darner closes its legs around a fly on the wing")
 pond._pose_darner(insect,grip,curve,Pond.DARNER_REST+Pond.DARNER_FLIGHT,0.)
 _check(insect.position.distance_to(curve[0])<.003 and not driver.prey.visible,
  "Resident darner returns to its original reed contact")
 insect.free()
 pond.free()


func _bumblebee_landings(stage: Node3D) -> void:
 var flowers := SmallFaunaFixture.new()
 stage.add_child(flowers)
 var stops := PackedVector3Array([Vector3(.4,.22,.2),Vector3(.8,.26,.5)])
 flowers._add_bumblebee(stops)
 flowers._add_bumblebee(stops,true)
 var species := [SmallFauna.Bumblebee.EASTERN,SmallFauna.Bumblebee.TRICOLORED]
 for i in flowers.bumblebees.size():
  var worker: Dictionary = flowers.bumblebees[i]
  var bee: SmallFauna.Bumblebee = worker.node
  var label := String(species[i])
  flowers.seconds = 1.49-worker.phase
  flowers._forage_bumblebees(.016)
  var tucked: float = bee.feet[0].shin.rotation.x
  _check(bee.lift>.88 and not bee.proboscis.visible and bee.position.y>stops[0].y+.07,
   label+" tucks its legs between blossoms")
  flowers.seconds = SmallFauna.BEE_LEG-.13-worker.phase
  flowers._forage_bumblebees(.016)
  _check(bee.feet[0].shin.rotation.x>tucked+.52 and bee.lift<.56,
   label+" extends its legs while braking for the bloom")
  flowers.seconds = .35-worker.phase
  flowers._forage_bumblebees(.016)
  var tip := bee.proboscis.to_global(Vector3.FORWARD*SmallFauna.Bumblebee.PROBE_LENGTH)
  var blossom := flowers.to_global(stops[0])
  var foreleg: Node3D = bee.feet[0].tip
  _check(bee.proboscis.visible and bee.grip>.96 and tip.distance_to(blossom)<.0065
   and foreleg.global_position.distance_to(blossom)<.004,
   label+" grasps the existing blossom and reaches it with the proboscis")
  _check(absf(bee.rotation.z-float(i)*PI)<.03 and worker.stops==stops,
   label+" keeps the original flower route and landing orientation")
 flowers.free()


func _strider_strokes(stage: Node3D) -> void:
 var visitors := StriderFixture.new()
 stage.add_child(visitors)
 visitors.water_at = func(_point: Vector2) -> float: return 0.
 visitors.dry_at = func(point: Vector2) -> bool: return point.length()>1.2
 var touches: Array[Vector3] = []
 visitors.strider_ripple_at = func(points: PackedVector3Array,_size: float) -> void:
  touches.append_array(points)
 visitors._strider(Vector2.ZERO,.18)
 var insect: Visitors.Strider = visitors.striders[0].node
 visitors.frog_positions = PackedVector3Array([Vector3(0.,0.,1.1)])
 visitors.seconds = .22/3.4
 visitors._skate_striders(.016)
 var planted: Vector3 = insect.feet[1].pad.position
 _check(touches.size()==2 and absf(touches[0].y)<.003 and absf(touches[1].y)<.003,
  "Resident water strider emits paired ripples from its moving middle tarsi")
 _check(absf(planted.z-insect.feet[4].pad.position.z)<.0025 and insect.feet[0].film.visible,
  "Resident middle legs stroke together while the shorter forelegs stay planted")
 visitors.seconds = .52/3.4
 visitors._skate_striders(.016)
 _check(insect.feet[1].pad.position.y>planted.y+.005 and not insect.feet[1].film.visible and
  insect.feet[5].film.visible,"Resident returns its middle legs above the film while the hindlegs coast")
 var start := insect.global_position
 visitors.frog_positions = PackedVector3Array([start+Vector3.RIGHT*.19])
 visitors.seconds += .016
 visitors._skate_striders(.016)
 _check(start.distance_to(insect.global_position)<.003,"Water strider escape starts at its current position")
 visitors.seconds += .12
 visitors._skate_striders(.12)
 _check(insect.global_position.x<start.x-.30 and insect.hop>.94 and not insect.feet[0].film.visible,
  "Water strider folds its long legs in a low skip away from the frog")
 visitors.seconds += .15
 visitors._skate_striders(.15)
 _check(absf(insect.global_position.y-Visitors.Strider.SURFACE_HEIGHT)<.003 and insect.feet[0].film.visible,
  "Water strider lands on the original water surface")
 visitors.free()


func _jewelwing_motion(stage: Node3D) -> void:
 var creek := Jewelwings.new()
 var anchor := Vector3(25.,1.4,Jewelwings.Creek.center(25.)+.12)
 var leaf := Transform3D(Basis.from_euler(Vector3(.15,.38,-.16)),anchor)
 creek.perches.append(leaf)
 creek.perches.append(leaf.translated(Vector3(.03,0.,0.)))
 stage.add_child(creek)
 creek.set_process(false)
 var male: Dictionary = creek.adults[0]
 var female: Dictionary = creek.adults[1]
 for resident in [male,female]:
  creek._pose_adult(resident,0.)
  var insect: Jewelwings.Motion = resident.motion
  var stance := PackedVector3Array()
  for leg in insect.legs:
   stance.append(insect.body.to_local(leg.toe.global_position))
  var firmly_gripped := stance.size()==6
  for toe in stance:
   firmly_gripped = firmly_gripped and absf(toe.y)<.00026
  _check(insect.fold>.98 and firmly_gripped and insect.body.transform.is_equal_approx(resident.perch),
   "Creek jewelwing folds its wings and puts all six tarsi on its assigned leaf")
  creek._pose_adult(resident,8.16,.016)
  var before := insect.strokes
  creek._pose_adult(resident,8.197,.016)
  _check(insect.tuck>.90 and insect.fold<.025 and before.distance_to(insect.strokes)>.24,
   "Creek jewelwing tucks its feet and flutters during the existing foray")
  creek._pose_adult(resident,creek.PERIOD)
  _check(insect.fold>.98 and insect.body.position.distance_to(resident.perch.origin)<.0003,
   "Creek jewelwing returns to the same leaf and restores its grip")
 creek._pose_adult(male,1.55)
 creek._pose_adult(female,1.55)
 _check(male.motion.fold<.07 and female.motion.fold>.98 and male.node.position.is_equal_approx(leaf.origin),
  "Male spreads its wings during the perch display, female holds her wings folded")
 creek.free()


func _pillbug_defense(stage: Node3D) -> void:
 var ground := SmallFaunaFixture.new()
 ground.terrain_at = func(point: Vector2) -> Transform3D:
  return Transform3D(Basis.IDENTITY,Vector3(point.x,0.,point.y))
 stage.add_child(ground)
 ground._add_pillbug(Vector2(.25,.60))
 ground.seconds = 1.65
 ground._roll_pillbugs(.02)
 var bug: SmallFauna.Pillbug = ground.pillbugs[0].node
 var first := bug.hips[0].rotation.x
 ground.seconds += .27
 ground._roll_pillbugs(.10)
 _check(bug.knees.size()==14 and absf(bug.hips[0].rotation.x-first)>.025,
  "Resident pill bug advances fourteen legs in staggered steps")
 var place := bug.position
 ground.pillbug_observers = PackedVector3Array([bug.global_position+Vector3.RIGHT*.19])
 for tick in 15:
  ground.seconds += .025
  ground._roll_pillbugs(.025)
 _check(bug.curl>.98 and bug.position.distance_to(place)<.002,
  "A nearby player makes the pill bug retract in place")
 var gap: float = bug.plates.front().position.distance_to(bug.plates.back().position)
 _check(gap<SmallFauna.Pillbug.SPACING*1.1 and absf(bug.hips[0].rotation.z)>1.30 and
  bug.antennae[0].rotation.x< -1.40,"The front and rear plates meet around the retracted appendages")
 ground.pillbug_observers = PackedVector3Array()
 for tick in 84:
  ground.seconds += .025
  ground._roll_pillbugs(.025)
 _check(bug.curl<.02 and bug.position.distance_to(place)>.016,
  "The pill bug uncurls and resumes its original litter route")
 _check(Vector2(bug.position.x-.25,bug.position.z-.60).length()<=.201,
  "The pill bug remains on its original patrol")
 ground.free()


func _checkerspot_feeding(stage: Node3D, require_models: bool) -> void:
 var fixture := SmallFaunaFixture.new()
 stage.add_child(fixture)
 var first := Vector3(.08,.23,0.)
 var second := Vector3(1.12,.28,-.36)
 fixture._add_flier(fixture.checkerspots,"BaltimoreCheckerspot",Vector2.ZERO,
  SmallFauna.Checkerspot.wing(),SmallFauna.Checkerspot.INK,.41)
 var adult: Dictionary = fixture.checkerspots[0]
 adult.nectar_stops = PackedVector3Array([first,second])
 adult.nectar_clearance = .006
 if not adult.has("checkerspot"):
  _check(not require_models and adult.wings[0].is_visible_in_tree(),
   "Checkerspot retains its bundled marked wings when the donor is unavailable")
  fixture.free()
  return
 var wing: SmallFauna.CheckerspotFlight = adult.checkerspot
 fixture._visit_flowers(adult,.52,.016)
 var tip := wing.visual.to_global(wing.monarch.tip)
 _check(wing.monarch.reach>.97 and wing.monarch.grip>.97 and tip.distance_to(fixture.to_global(first))<.005,
  "Checkerspot lowers an extended proboscis to the original mint bloom")
 _check(wing.wing_pose.x>1.25 and wing.coat.get_shader_parameter("checkerspot_fit") and
  wing.visual.get_meta("source_model")==SmallFauna.CheckerspotFlight.DONOR and not adult.wings[0].visible,
  "Checkerspot folds its fitted marked wings with the legacy sprites hidden")
 var spread := 0.
 for tick in 20:
  fixture._visit_flowers(adult,2.68+tick*.016,.016)
  spread = maxf(spread,absf(wing.wing_pose.x-wing.wing_pose.y))
 _check(wing.drive>.97 and wing.monarch.reach<.02 and wing.monarch.grip<.12 and spread>.21,
  "Checkerspot retracts its proboscis and staggers both wing pairs in flight")
 fixture._visit_flowers(adult,fixture.NECTAR_LEG+.48,.016)
 _check(wing.monarch.reach>.97 and tip.distance_to(wing.visual.to_global(wing.monarch.tip))>.4 and
  wing.visual.to_global(wing.monarch.tip).distance_to(fixture.to_global(second))<.005,
  "Checkerspot lands and feeds on the second original flower stop")
 fixture.free()


func _run() -> void:
 if "--test-session" not in OS.get_cmdline_user_args():
  push_error("Run with --test-session")
  quit(2)
  return
 game = load("res://main.tscn").instantiate()
 root.add_child(game)
 await process_frame
 var world: WoodlandWorld = game.woodland
 var snail := _fixture(world,"garden-snail",Vector3(5.20,world.ground_height(5.20,3.3)+.18,3.3))
 world.update_wildlife_players(game.party.records)
 var pilot: Node3D = game.pilot
 var initial := world.wildlife_observers()
 _check(initial.has(pilot.global_position),"Woodland Pond publishes the player positions already used by its wildlife")
 var has_assets := true
 for source in CHECK_MODELS:
  has_assets = has_assets and ResourceLoader.exists("res://assets/local_woodland_models/"+source+".glb","PackedScene")
 if "--require-models" in OS.get_cmdline_user_args():
  _check(has_assets,"all response fixtures have their reviewed local models")
 if has_assets:
  _advance(snail,1)
  pilot.global_position = snail.body.global_position+Vector3(-.12,0,0)
  world.update_wildlife_players(game.party.records)
  _advance(snail,11)
  _check(snail.observers_at.is_valid() and snail.reaction_time>0.0,
   "a normally placed NPC senses the live player through its parent world without a callback")
  var stage := Node3D.new()
  root.add_child(stage)
  var bird := _fixture(stage,"red-headed-woodpecker",Vector3(0,1,0))
  var pileated := _fixture(stage,"pileated-woodpecker",Vector3(-3,1,0))
  var bee := _fixture(stage,"honey-bee",Vector3(3,1,0))
  var otter := _fixture(stage,"river-otter",Vector3(6,0,0))
  for subject in [bird,pileated,bee,otter]:
   subject.observers_at = func() -> PackedVector3Array: return observers
   subject.observer_delay = 0.0
  otter.ground_at = func(point: Vector3) -> Dictionary:
   return {"position":Vector3(point.x,-2.0,point.z),"normal":Vector3.UP}
  otter.water_at = func(_x: float,_z: float) -> float: return 0.0
  var squirrel := _fixture(stage,"fox-squirrel",Vector3(9,0,0))
  _woodpecker(bird)
  _woodpecker(pileated)
  _flight(bee)
  _dive(otter)
  _feeding(squirrel)
  _diamondback(stage)
 else:
  _check(snail.visual==null and not snail.is_physics_processing(),"missing downloads keep response logic inactive")
 var has_waterfowl := true
 for species in WATERFOWL:
  has_waterfowl = has_waterfowl and ResourceLoader.exists("res://assets/local_woodland_models/"+species+".glb","PackedScene")
 if "--require-models" in OS.get_cmdline_user_args():
  _check(has_waterfowl,"all call fixtures have their reviewed local models")
 if has_waterfowl:
  _waterfowl(world)
 else:
  var duck := _fixture(world,"mallard-duck",Vector3.ZERO)
  if duck.visual==null:
   _check(duck.bird_voice==null,"a missing mallard model produces no call emitter")
  duck.queue_free()
 var moth_stage := Node3D.new()
 root.add_child(moth_stage)
 _cecropia(moth_stage,"--require-models" in OS.get_cmdline_user_args())
 _monarch_rest_and_feed(moth_stage,"--require-models" in OS.get_cmdline_user_args())
 _darner_perch(moth_stage)
 _bumblebee_landings(moth_stage)
 _strider_strokes(moth_stage)
 _jewelwing_motion(moth_stage)
 _pillbug_defense(moth_stage)
 _checkerspot_feeding(moth_stage,"--require-models" in OS.get_cmdline_user_args())
 print("WOODLAND_NPC_RESPONSE_SMOKE ",JSON.stringify({"checks":checks,"failures":failures}))
 await game.shutdown(0 if failures.is_empty() else 1)
