extends SceneTree

const NPC := preload("res://animals/woodland_npc.tscn")
const Calls := preload("res://scripts/woodland_hopping_bird_calls.gd")
const Guide := preload("res://scripts/woodland_field_guide.gd")
const Edge := preload("res://scripts/woodland_edge_fauna.gd")
const CARDS := ["Northern cardinal","Eastern bluebird","Blue jay","Crow","House sparrow","Quail","Pileated woodpecker",
 "Red-headed woodpecker","American kestrel","Peregrine falcon","Bald eagle","American robin","Belted kingfisher"]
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
 npc.ground_at = func(point: Vector3) -> Dictionary:
  return {"position":Vector3(point.x,0,point.z),"normal":Vector3.UP}
 stage.add_child(npc)
 npc.set_physics_process(false)
 return npc


func _wait_for_alarm(npc: Node3D) -> bool:
 var voice: Calls = npc.hopping_bird_voice
 for tick in 40:
  npc._physics_process(.025)
  if voice.mode==Calls.Mode.ALARM:
   return npc.leap_duration<=0.0 and voice.playing and voice.stream==voice.alarm_stream
 return false


func _check_behavior(npc: Node3D) -> void:
 var label: String = npc.species
 var voice: Calls = npc.hopping_bird_voice
 npc.rest = .15
 voice.next_contact = 0.0
 npc._physics_process(.025)
 npc._physics_process(.025)
 _check(voice.mode==Calls.Mode.CONTACT and voice.playing and npc.activity==&"resting"
  and npc.rest>.15 and float(npc.coat.get_shader_parameter(&"call_lift"))>.5,
  label+" holds its stance and raises its head with the contact note")

 var behind: Vector3 = npc.body.global_position+Vector3(.13,0,0)
 npc.notice(behind)
 npc._physics_process(.025)
 _check(npc.leap_duration>0.0 and voice.mode==Calls.Mode.QUIET and not voice.playing and voice.alarm_pending
  and is_zero_approx(float(npc.coat.get_shader_parameter(&"call_lift"))),
  label+" interrupts contact and waits until landing to call in alarm")
 _check(_wait_for_alarm(npc),label+" plays the distinct alarm on landing")
 var no_repeats := true
 var finished := false
 for tick in 490:
  npc.notice(npc.body.global_position+Vector3(.13,0,0))
  npc._physics_process(.025)
  finished = finished or voice.mode==Calls.Mode.QUIET
  if finished and voice.mode!=Calls.Mode.QUIET:
   no_repeats = false
 _check(finished and no_repeats,label+" does not repeat alarm continuously on the same approach")

 # Clear the observation for a recovery period, then verify the next alarm.
 for tick in 102:
  npc._physics_process(.025)
 npc.notice(npc.body.global_position+Vector3(.13,0,0))
 _check(_wait_for_alarm(npc),label+" responds to a new approach after cooldown")
 npc.hide()
 npc._physics_process(.025)
 _check(voice.mode==Calls.Mode.QUIET and not voice.playing,label+" goes silent when hidden")


func _check_bluebird_preen(npc: Node3D) -> void:
 var preen = npc.ground_bird.bluebird_preen
 npc.rest = 1.88
 npc.forage_until = npc.seconds
 npc.hopping_bird_voice.next_contact = 100.
 preen.quiet_wait = 0.
 npc._physics_process(.025)
 var anchor: Vector3 = npc.body.global_position
 var steady := true
 var brushes := 0
 for tick in 66:
  npc._physics_process(.025)
  if preen.brushed:
   brushes += 1
   steady = steady and preen.voice.playing and npc.activity==&"preening"
   steady = steady and npc.body.global_position.distance_to(anchor)<.001
   steady = steady and preen.voice.global_position.distance_to(npc.visual.to_global(npc.ground_bird.bill))<.001
 _check(steady and brushes==2 and npc.activity==&"resting" and is_zero_approx(preen.amount),
  "a quiet resident bluebird preens in its existing pause and returns to rest")
 preen.quiet_wait = 0.
 npc.rest = 1.92
 for tick in 25:
  npc._physics_process(.025)
  if preen.brushed:break
 _check(npc.activity==&"preening" and preen.voice.playing,"resident bluebird brushes its other shoulder during a later pause")
 npc.notice(npc.body.global_position+Vector3(.13,0.,0.))
 npc._physics_process(.025)
 _check(npc.activity!=&"preening" and is_zero_approx(preen.amount) and not preen.voice.playing,
  "the bluebird releases its shoulder and stops brushing when approached")


func _check_quail_dust(npc: Node3D) -> void:
 npc.rest = 3.
 npc.forage_until = npc.seconds+3.
 npc.quail_next_dust = npc.seconds
 npc.bird_voice.next_call = 18.
 var bath: RefCounted = npc.ground_bird.quail_dust
 var touches := {}
 var stayed := true
 var start: Vector3 = npc.body.position
 for tick in 49:
  npc._physics_process(.022)
  stayed = stayed and npc.body.position.is_equal_approx(start)
  if bath.contact>=0:
   touches[bath.contact] = bath.voice.playing and bath.puffs[bath.contact%2].emitting
 _check(npc.activity==&"dust_bathing" and stayed and bath.pose.x>.9 and touches.size()==3 and
  touches[0] and touches[1] and touches[2],"the resident quail dusts in place with alternating scrapes and a flank flutter")
 npc.notice(start+Vector3(.13,0.,0.))
 npc._physics_process(.022)
 _check(npc.quail_dust_age<0. and bath.contact<0 and not bath.voice.playing and not bath.puffs[0].emitting
  and not bath.puffs[1].emitting,"the resident quail abandons the dust bath when approached")


func _check_cardinal_crest(npc: Node3D) -> void:
 var display = npc.ground_bird.cardinal_display
 var voice: Calls = npc.hopping_bird_voice
 voice.next_contact = INF
 npc.rest = 1.8
 for tick in 14:npc._physics_process(.025)
 var relaxed: Vector2 = display.tip_at()
 var near: Vector3 = npc.body.to_global(Vector3(0.,0.,-.20))
 npc.notice(near)
 var alarmed := _wait_for_alarm(npc)
 var peak := 0.
 var closed := false
 for tick in 27:
  npc._physics_process(.025)
  var tip: Vector2 = display.tip_at()
  peak = maxf(peak,tip.x)
  if voice.mode==Calls.Mode.QUIET:closed = closed or (display.height>.94 and npc.ground_bird.gape<.04)
 _check(alarmed and peak>relaxed.x+.13 and closed and display.voice==null,
  "a frontal disturbance raises the resident cardinal crest through the alarm and the pause after it")
 npc.reaction_time = 0.
 npc.rest = 1.0
 for tick in 3:npc._physics_process(.025)
 var returning: float = display.height
 for tick in 21:npc._physics_process(.025)
 _check(returning>.40 and returning<.90 and display.tip_at().distance_to(relaxed)<.01,
  "the resident cardinal settles its crest gradually when the approach clears")


func _check_ground_bird(npc: Node3D) -> void:
 var bird: RefCounted = npc.ground_bird
 var hops: bool = bird.hops_on_ground()
 npc.rest = 0.
 npc.has_target = true
 npc.target = Vector2(.85,0.)
 var steps := {}
 var hopped := false
 for tick in 64:
  npc._physics_process(.022)
  if bird.contact>=0:steps[bird.contact] = true
  hopped = hopped or npc.leap_duration>0.
 if hops:
  _check(hopped and steps.has(1) and bird.voice.playing,npc.species+" sounds its paired landing after a hop")
 else:
  _check(not hopped and steps.size()==2 and bird.voice.playing,npc.species+" walks with two independent claw contacts")
 while npc.leap_duration>0.:
  npc._physics_process(.022)
 npc.has_target = false
 npc.rest = 3.
 npc.forage_until = npc.seconds+3.
 var at: Vector3 = npc.body.position
 var bite := false
 var pulled := false
 var crack := false
 var strokes := {}
 var jay: RefCounted = bird.jay_cache
 var lifts := false
 var places := false
 var covers := false
 var sounded: Dictionary = {}
 if jay:npc.hopping_bird_voice.next_contact = 60.
 for tick in (85 if jay else 68):
  npc._physics_process(.022)
  bite = bite or bird.head.w>.86
  crack = crack or (is_instance_valid(bird.seed_voice) and bird.seed_voice.playing)
  if npc.species=="robin":
   pulled = pulled or (npc.activity==&"feeding" and bird.food.visible and bird.food.position.y>bird.food_ground.y+.18)
  if bird.scratching and bird.voice.playing:strokes[bird.contact] = true
  if jay:
   lifts = lifts or (jay.carry>.94 and bird.food.visible and bird.food.position.distance_to(bird.bill)<.058)
   places = places or (jay.age>1.08 and jay.age<1.26 and bird.food.visible and bird.food.position.distance_to(jay.cache)<.048)
   covers = covers or (jay.cover>.96 and jay.leaf.visible and not bird.food.visible)
   if jay.tap.playing:sounded[jay.tap.position] = true
   if jay.rustle.playing:sounded[Vector3.INF] = true
 _check(bite and npc.body.position.is_equal_approx(at),npc.species+" pecks during a foraging pause")
 if jay:
  _check(lifts and places and covers and sounded.has(jay.pickup) and sounded.has(jay.cache)
   and sounded.has(Vector3.INF),"Blue jay lifts, deposits and covers an acorn with localized cues")
  npc.ground_bird_meal = 0.
  npc.rest = 3.
  npc.forage_until = npc.seconds+3.
  for tick in 21:npc._physics_process(.022)
 if npc.species=="robin":_check(pulled and crack,"robin pulls a worm on the ground with a quiet soil contact")
 if npc.species=="red-cardinal":_check(crack,"cardinal cracks its seed during a foraging pause")
 if npc.species=="quail":
  _check(strokes.size()==2,"quail scrapes with both feet before foraging")
  npc.bird_voice.next_call = 0.
  var open_bill := false
  for tick in 14:
   npc._physics_process(.019)
   open_bill = open_bill or bird.gape>.3
  _check(npc.bird_voice.playing and open_bill,"quail whistles from its articulated bill")
 npc.notice(at+Vector3(.13,0.,0.))
 npc._physics_process(.025)
 _check(npc.ground_bird_meal<0. and (not is_instance_valid(bird.food) or not bird.food.visible),
  npc.species+" interrupts feeding when approached")
 if jay:_check(not jay.leaf.visible and not jay.rustle.playing and not jay.tap.playing,
  "An alarm clears the blue jay's caching props and contact sounds")


func _check_streams(source: String, signatures: Dictionary) -> void:
 for kind: String in ["contact","alarm"]:
  var wav := Calls._make_stream(source,kind)
  var pcm := wav.data
  var peak := 0
  for index in range(0,pcm.size(),2):
   peak = maxi(peak,absi(pcm.decode_s16(index)))
  _check(wav.mix_rate==24000 and peak>5000 and peak<32000 and pcm.decode_s16(0)==0
   and pcm.decode_s16(pcm.size()-2)==0,source+" "+kind+" has an unclipped cue with quiet endpoints")
  signatures[hash(pcm)] = true


func _check_falcon(npc: Node3D) -> void:
 var falcon: RefCounted = npc.falcon
 var original: Transform3D = npc.body.transform
 falcon.next_meal = npc.seconds
 npc.bird_voice.next_call = 60.
 var meal_contacts := 0
 for tick in 36:
  npc._physics_process(.016)
  if falcon.jaw_hit:meal_contacts += 1
 _check(npc.activity==&"feeding" and falcon.morsel.visible and meal_contacts==1
  and npc.body.transform.is_equal_approx(original),npc.species+" feeds with one foot raised on its perch")
 npc.notice(npc.global_position+Vector3(.06,0.,0.))
 npc._physics_process(.016)
 _check(npc.activity==&"alert" and not falcon.morsel.visible and falcon.foot==Vector2.ZERO,
  npc.species+" interrupts its meal on approach")
 if npc.species=="peregrine-falcon":
  for tick in 3:npc._physics_process(.016)
  _check(npc.bird_voice.playing and falcon.pose.z>.025,npc.species+" moves the bill with its alarm")
 if npc.species=="american-kestrel":
  falcon.sample(1.04,1.,-1.,0.,0.,0.)
  _check(falcon.body.z<-.14,npc.species+" pumps the tail while watching")


func _check_resident_kingfisher(stage: Node3D, require_models: bool) -> void:
 var builder := Edge.new()
 var rig := builder.kingfisher_model()
 var node: Node3D = rig.node
 builder.remove_child(node)
 builder.free()
 stage.add_child(node)
 var bird: Edge.Kingfisher = rig.kingfisher
 _check(is_instance_valid(bird.model) or not require_models,"kingfisher mounts the reviewed source mesh")
 var impact := Vector3(.0,-.10,-2.)
 bird.resident(.016,0.,.00,impact,true,true)
 _check(bird.rattle.playing,"an approached kingfisher rattles as it leaves")
 for tick in 22:
  bird.resident(.016,.74+tick*.016,.74+tick*.016,impact,false,true)
 _check(bird.spread<.30 and not bird.morsel.visible,"resident tucks its wings before water entry")
 bird.resident(.016,1.12,1.12,impact,false,true)
 _check(bird.splash.playing and absf(bird.splash.global_position.y-impact.y-.095)<.008,
  "kingfisher splash sounds at the dive point")
 bird.resident(.016,1.49,1.49,impact,false,true)
 _check(bird.morsel.visible and bird.dive_caught,"kingfisher clears the water with fish in bill")
 var taps := 0
 for tick in 131:
  var age := 3.75+tick*.01
  bird.resident(.01,age,age,impact,false,false)
  if bird.contact:taps += 1
 _check(taps==2 and bird.knock.playing and not bird.morsel.visible,"resident taps prey twice and swallows after landing")


func _run() -> void:
 if "--test-session" not in OS.get_cmdline_user_args():
  push_error("Run with --test-session")
  quit(2)
  return
 var require_models := "--require-models" in OS.get_cmdline_user_args()
 var stage := Node3D.new()
 root.add_child(stage)
 var guide := Guide.read_catalog(Guide.CATALOG)
 _check_resident_kingfisher(stage,require_models)
 var signatures := {}
 for source: String in Calls.PROFILES:
  _check_streams(source,signatures)
  var npc := _create(stage,source)
  if not is_instance_valid(npc.visual):
   _check(not require_models and not is_instance_valid(npc.hopping_bird_voice),source+" stays silent with no local model")
   continue
  _check(is_instance_valid(npc.hopping_bird_voice),source+" has a positional voice")
  if is_instance_valid(npc.hopping_bird_voice):
   _check_behavior(npc)
  if npc.ground_bird:
   _check_ground_bird(_create(stage,source))
   if npc.ground_bird.cardinal_display:_check_cardinal_crest(_create(stage,source))
   if npc.ground_bird.bluebird_preen:_check_bluebird_preen(_create(stage,source))
 var quail := _create(stage,"quail")
 if is_instance_valid(quail.visual):
  _check_ground_bird(quail)
  _check_quail_dust(_create(stage,"quail"))
 else:
  _check(not require_models and not is_instance_valid(quail.bird_voice),"quail stays silent with no local model")
 for source in ["american-kestrel","peregrine-falcon"]:
  var npc := _create(stage,source)
  if is_instance_valid(npc.visual):
   _check(npc.falcon!=null,source+" has a fitted perch driver")
   if npc.falcon:_check_falcon(npc)
  else:
   _check(not require_models,source+" is optional in the offline starter pack")
 _check(signatures.size()==Calls.PROFILES.size()*2,"all hopping-bird calls have distinct audio waveforms")
 for name: String in CARDS:
  var card: Dictionary = guide.get(name,{})
  var photos := 0
  for block: Dictionary in card.get("content",[]):
   if block.type=="photo" and Guide.photo_texture(block.file,false)!=null:
    photos += 1
  _check(photos>0,name+" has a loadable offline photo")
 print("WOODLAND_NPC_BIRD_SMOKE ",JSON.stringify({"checks":checks,"failures":failures}))
 quit(0 if failures.is_empty() else 1)
