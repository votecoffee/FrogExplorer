extends SceneTree

const NPC := preload("res://animals/woodland_npc.tscn")
const Feeding := preload("res://scripts/woodland_waterfowl_feeding.gd")
const Lake := preload("res://scripts/lake_wildlife.gd")
const STEP := 1.0/60.0
const SURFACE := .82
var checks := 0
var failures := PackedStringArray()


func _initialize() -> void:
 _run.call_deferred()


func _check(passed: bool, reason: String) -> void:
 checks += 1
 if not passed:
  failures.append(reason)
  print("FAIL ",reason)


func _create(stage: Node3D, source: String, depth: float, still := false) -> Node3D:
 var bird: Node3D = NPC.instantiate()
 bird.species = source
 bird.position.y = SURFACE
 if still:
  bird.roam_radius = 0.0
 bird.ground_at = func(point: Vector3) -> Dictionary:
  return {"position":Vector3(point.x,SURFACE-depth,point.z),"normal":Vector3.UP}
 bird.water_at = func(_x: float,_z: float) -> float:
  return SURFACE
 stage.add_child(bird)
 bird.set_physics_process(false)
 return bird


func _advance(bird: Node3D, frames: int) -> void:
 for tick in frames:
  bird._physics_process(STEP)


func _forage(bird: Node3D) -> void:
 var label: String = bird.species
 var action: Feeding = bird.waterfowl
 var deep_dip := label in [Feeding.MallardPreening.SOURCE,"white-swan"]
 bird.rest = 0.0
 bird.has_target = true
 bird.target = Vector2(0,-2.0)
 _advance(bird,10)
 var contacts := 0
 var depth := 0.0
 var stable := true
 var dipped_steps := 0
 var dipped_travel := 0.0
 var peak_speed := INF
 var normal_speed: float = bird.profile.speed
 action.next_bout = 0.0
 for tick in 224:
  var before: Vector3 = bird.body.global_position
  _advance(bird,1)
  var bill := Feeding.bill_at(bird.visual,action.profile,action.drive)
  depth = maxf(depth,SURFACE-bill.y)
  if action.drive>.95:
   peak_speed = minf(peak_speed,bird.body.global_position.distance_to(before)/STEP)
  if action.drive>.20:
   dipped_steps += 1
   dipped_travel += (bird.body.global_position-before).slide(Vector3.UP).length()
  if action.ripple.visible and action.ripple.age<STEP*1.05:
   contacts += 1
   var marked := Vector2(action.ripple.global_position.x,action.ripple.global_position.z)
   stable = stable and is_equal_approx(action.voice.global_position.y,SURFACE) and marked.distance_to(Vector2(bill.x,bill.z))<.002
  stable = stable and is_equal_approx(bird.body.global_position.y,SURFACE)
 _check(contacts==int(action.profile.get("repeats",1)) and stable,label+" makes a separate ripple and sound at each real bill entry")
 var low := .009 if label=="wood-duck" else .040
 var high := .045 if label=="wood-duck" else .34
 _check(depth>low and depth<high and peak_speed<normal_speed*.27,label+" slows and grazes at its species-specific depth")
 _check(bird.activity==&"swimming" and is_zero_approx(action.drive) and not action.ripple.visible,
  label+" recovers its swimming pose and the contact ring fades")
 if deep_dip:
  _check(dipped_steps>12 and dipped_travel<.001 and bird.visual.global_basis.y.normalized().dot(Vector3.UP)>.995,
   label+" pauses for the feeding dip and resumes swimming upright")
 action.next_bout = 0.0
 for tick in 90:
  _advance(bird,1)
  if action.submerged:
   break
 _check(action.submerged,label+" can resume foraging after a previous bout")
 bird.bird_voice.next_call = -.05
 bird.bird_voice.cooldown = 0.0
 _advance(bird,1)
 _check(not bird.bird_voice.playing and bird.bird_voice.call_age==INF,
  label+" does not call while its bill is underwater")
 if deep_dip:
  for tick in 60:
   if action.drive>.95:break
   _advance(bird,1)
  _check(action.drive>.95,label+" is fully tipped when the observer approaches")
 bird.notice(bird.body.global_position+Vector3(.12,0,0))
 var recovering_travel := 0.0
 var upright_travel := 0.0
 for tick in 18:
  var before: Vector3 = bird.body.global_position
  _advance(bird,1)
  var current: Vector3 = bird.body.global_position
  var travel := (current-before).slide(Vector3.UP).length()
  if action.drive>.20:
   recovering_travel += travel
  elif is_zero_approx(action.drive):
   upright_travel += travel
 if deep_dip:
  _check(recovering_travel<.001 and upright_travel>.01,label+" waits to lift its body before swimming away")
 _check(bird.activity in [&"retreating",&"alert"] and not action.active() and is_zero_approx(action.drive)
  and not action.submerged and bird.bird_voice.playing,label+" raises its bill before calling on a disturbance")


func _swan_bill_landmark(bird: Node3D) -> void:
 var mesh: Mesh = bird.visual.mesh
 var arrays := mesh.surface_get_arrays(0)
 var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var coordinates: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
 var landmark: Vector3 = bird.waterfowl.profile.bill
 var texture: Texture2D = bird.coat.get_shader_parameter(&"color_map")
 var pixels := texture.get_image()
 if pixels.is_compressed():
  pixels.decompress()
 var extent := Vector2(pixels.get_width()-1,pixels.get_height()-1)
 var bill_pixel := false
 for index in points.size():
  if points[index].distance_squared_to(landmark)>.046*.046:
   continue
  var uv := coordinates[index].clamp(Vector2.ZERO,Vector2.ONE)*extent
  var shade := pixels.get_pixel(roundi(uv.x),roundi(uv.y))
  bill_pixel = bill_pixel or (shade.r>.46 and shade.r>shade.g*1.34 and shade.g>shade.b*1.14)
 _check(bill_pixel,"the swan's contact landmark sits on its painted orange bill")


func _paddling(bird: Node3D) -> void:
 var behavior: Feeding = bird.waterfowl
 var label: String = bird.species
 bird.rest = 0.0
 bird.has_target = true
 bird.target = Vector2(0.,-1.9)
 behavior.next_bout = INF
 var folded := [false,false]
 var spread := [false,false]
 for tick in 94:
  _advance(bird,1)
  for side in 2:
   var foot := behavior.stroke.feet[side]
   var other := behavior.stroke.feet[1-side]
   folded[side] = folded[side] or (foot.w>.32 and foot.y>other.y+.018)
   spread[side] = spread[side] or (foot.w<.01 and other.w>.30 and foot.x<other.x)
 _check(folded.all(func(value):return value) and spread.all(func(value):return value) and not behavior.paddle_ring.visible,
  label+" alternates a spread push with a higher folded recovery, quietly at cruise")
 bird.notice(bird.body.global_position+Vector3(-.1,0.,.15))
 var contacts := 0
 var positioned := true
 for tick in 58:
  _advance(bird,1)
  if behavior.paddle_ring.visible and behavior.paddle_ring.age<STEP*1.05:
   contacts += 1
   var point := behavior.paddle_voice.global_position
   var tips := behavior.stroke.tips()
   var at := Vector2(point.x,point.z)
   positioned = positioned and is_equal_approx(point.y,SURFACE) and behavior.paddle_voice.playing and (
    at.distance_to(Vector2(tips[0].x,tips[0].z))<.002 or at.distance_to(Vector2(tips[1].x,tips[1].z))<.002)
 _check(contacts>=2 and positioned,label+" makes alternating escape splashes at the modeled feet")
 bird.reaction_time = 0.
 bird.rest = 2.0
 _advance(bird,59)
 _check(not behavior.paddle_ring.visible and is_zero_approx(behavior.stroke.paddling),
  label+" rests its feet and the last paddle wake fades")


func _preening(bird: Node3D) -> void:
 var feeding: Feeding = bird.waterfowl
 var preening := feeding.preening
 feeding.next_bout = 10.0
 _advance(bird,4)
 preening.idle_left = 0.
 _advance(bird,1)
 _check(feeding.grooming() and bird.activity==&"preening","a calm mallard pauses to preen")
 var contact_count := 0
 var positioned := true
 var quiet := true
 var side := preening.side
 for tick in 91:
  var previous := preening.idle_age
  _advance(bird,1)
  quiet = quiet and not feeding.ripple.visible and not feeding.active() and not feeding.submerged
  for contact: float in Feeding.MallardPreening.CONTACTS:
   if preening.idle_age>=contact and previous<contact:
    contact_count += 1
    var bill := preening.bill_position()
    var local: Vector3 = bird.visual.to_local(bill)
    positioned = (positioned and preening.voice.playing and preening.voice.global_position.distance_to(bill)<.002
     and local.x*side>.265 and local.y>.08 and local.y<.165 and local.z<.29)
 _check(contact_count==2 and positioned and quiet,"the mallard brushes its shoulder twice with sound at the bill above water")
 var stream := preening.voice.stream as AudioStreamWAV
 _check(stream.data.count(0)<stream.data.size() and not stream.stereo,"the positional feather cue contains a mono brush signal")
 bird.notice(bird.body.global_position+Vector3(.12,0.,.02))
 _advance(bird,1)
 _check(not feeding.grooming() and is_zero_approx(preening.weight) and not preening.voice.playing
  and bird.activity!=&"preening","a disturbance interrupts the preen before escape")
 bird.reaction_time = 0.
 bird.bird_voice.stop()
 preening.idle_left = 0.
 feeding.next_bout = .25
 _advance(bird,2)
 _check(not feeding.grooming(),"an imminent feeding bout takes precedence over preening")


func _lake_fallback(stage: Node3D) -> void:
 var lake := Lake.new()
 var actor := lake.bird_model(false,2)
 lake.remove_child(actor.node)
 stage.add_child(actor.node)
 actor.wake = Node3D.new()
 actor.node.add_child(actor.wake)
 actor.merge({"goose":false,"feed_target":0.,"feeding":0.,"foraging":{},"watch":0.,"wake_factor":1.,"next_feed":12.})
 Lake._bind_mallard_preening(actor,0.)
 var preening: Feeding.MallardPreening = actor.preening
 var contact := false
 for tick in 73:
  lake._pose_waterfowl(actor,actor.node,0.,tick*STEP,0.,STEP,.24)
  contact = contact or preening.voice.playing
 var head := actor.head as Node3D
 _check(absf(head.rotation.y)>.60 and absf(head.rotation.y)<2.1 and contact,
  "the lake's fallback mallard turns its articulated head and brushes with sound")
 lake._pose_waterfowl(actor,actor.node,0.,1.3,.65,STEP,.92)
 _check(head.rotation.is_zero_approx() and not preening.voice.playing,"the fallback head resets when the lake mallard is alerted")
 lake.free()


func _goose_warning(bird: Node3D) -> void:
 var action: Feeding = bird.waterfowl
 var warning := action.warning
 bird.bird_voice.cooldown = 0.
 _advance(bird,8)
 var pause_at: Vector3 = bird.body.global_position
 var ahead: Vector3 = bird.body.to_global(Vector3(.23,.03,-.74))
 bird.notice(ahead)
 _advance(bird,31)
 var hiss := warning.voice
 var stream := hiss.stream as AudioStreamWAV
 var bill: Vector3 = bird.visual.to_global(warning.bill_local())
 _check(bird.activity==&"hissing" and hiss.playing and not bird.bird_voice.playing
  and stream.data.count(0)<stream.data.size(),"a goose gives an audible hiss on a close frontal approach")
 _check(hiss.global_position.distance_to(bill)<.002 and warning.bill_local().x<-.12
  and bill.y>SURFACE+.21 and warning.pose.z>.16,"the warning follows the lowered bill and aims toward the disturbance")
 _check(bird.body.global_position.distance_to(pause_at)<.004 and not action.active() and not action.ripple.visible,
  "the goose holds its existing position briefly without feeding")
 _advance(bird,111)
 _check(not warning.active() and warning.pose.is_zero_approx() and not hiss.playing
  and bird.body.global_position.distance_to(pause_at)>.09,"the warning ends and the goose resumes its existing route")


func _fallback_goose_warning(stage: Node3D) -> void:
 var lake := Lake.new()
 var actor := lake.bird_model(true)
 lake.remove_child(actor.node)
 stage.add_child(actor.node)
 Lake._bind_goose_warning(actor)
 var warning: Feeding.GooseWarning = actor.warning
 for tick in 30:
  actor.neck.rotation = Vector3.ZERO
  actor.head.rotation = Vector3.ZERO
  warning.sample(STEP,tick*STEP,0.,actor.neck,actor.head)
 _check(actor.neck.rotation.x<-.75 and actor.head.rotation.x>.67 and warning.voice.playing,
  "the fallback goose bends its articulated neck and hisses")
 lake.free()


func _lake_mallard_pause(stage: Node3D) -> void:
 var lake := Lake.new()
 lake.ground_at = func(_x: float,_z: float) -> float:return -.9
 lake.shoreline_at = func(angle: float) -> Vector2:return Vector2.from_angle(angle)*13.
 stage.add_child(lake)
 lake.set_process(false)
 var bird := lake.animals[0]
 var node: Node3D = bird.node
 bird.next_feed = lake.elapsed
 lake._process(STEP)
 _check(not bird.foraging.is_empty(),"a lake mallard starts a feeding trip")
 if bird.foraging.is_empty():
  lake.free()
  return
 lake.elapsed = bird.foraging.started+bird.foraging.travel+.60
 for tick in 22:lake._process(STEP)
 var at := node.global_position
 lake.track_frogs(PackedVector3Array([at+node.global_basis.x*.32]))
 var paused := 0
 var travel_during_dip := 0.0
 var turned_during_dip := 0.0
 var largest_step := 0.0
 for tick in 30:
  var before := node.global_position
  var yaw := node.rotation.y
  var was_dipped: bool = bird.feeding>.20
  lake._process(STEP)
  var step := (node.global_position-before).slide(Vector3.UP).length()
  largest_step = maxf(largest_step,step)
  if was_dipped:
   paused += 1
   travel_during_dip += step
   turned_during_dip += absf(angle_difference(yaw,node.rotation.y))
 _check(paused>3 and travel_during_dip<.002 and turned_during_dip<.015,
  "an interrupted lake mallard lifts its bill before swimming or turning away")
 _check(bird.feeding<.04 and largest_step<.05 and (node.global_position-at).slide(Vector3.UP).length()>.16,
  "the lake mallard swims away continuously once it is upright (%.3f m largest step)"%largest_step)
 lake.free()


func _lake_goose_warning(stage: Node3D) -> void:
 var lake := Lake.new()
 lake.ground_at = func(_x: float,_z: float) -> float:return -1.1
 lake.use_woodland_waterfowl_models = true
 stage.add_child(lake)
 lake.set_process(false)
 var actor := lake.animals[4]
 var node: Node3D = actor.node
 var warning: Feeding.GooseWarning = actor.warning
 var initial := node.position
 var observer := initial-node.basis.z*.64+node.basis.x*.14
 lake.track_frogs(PackedVector3Array([observer]))
 for tick in 30:lake._process(STEP)
 var toward := (observer-node.position).slide(Vector3.UP).normalized()
 _check(warning.voice.playing and toward.dot(-node.basis.z)>.93 and initial.distance_to(node.position)>.32,
  "the modeled lake goose keeps its bill toward the observer as it backs away")
 lake.track_frogs(PackedVector3Array())
 for tick in 64:lake._process(STEP)
 _check(not warning.active() and warning.pose.is_zero_approx() and not warning.voice.playing,
  "the lake goose clears its hiss and head-forward pose")
 lake.free()


func _run() -> void:
 if "--test-session" not in OS.get_cmdline_user_args():
  push_error("Run with --test-session")
  quit(2)
  return
 var required := "--require-models" in OS.get_cmdline_user_args()
 var stage := Node3D.new()
 root.add_child(stage)
 _lake_fallback(stage)
 _lake_mallard_pause(stage)
 _fallback_goose_warning(stage)
 _lake_goose_warning(stage)
 for source: String in Feeding.PROFILES:
  var bird := _create(stage,source,.92)
  if not is_instance_valid(bird.visual):
   _check(not required and bird.waterfowl==null,source+" does not create feeding effects without its model")
   continue
  _forage(bird)
  _paddling(_create(stage,source,.92))
  if source==Feeding.MallardPreening.SOURCE:
   _preening(_create(stage,source,.92,true))
  if source==Feeding.GooseWarning.SOURCE:
   _goose_warning(_create(stage,source,.92))
  if source=="white-swan":
   _swan_bill_landmark(bird)
  var shallow := _create(stage,source,.197,true)
  _advance(shallow,4)
  shallow.waterfowl.next_bout = 0.0
  _advance(shallow,104)
  _check(shallow.supported and not shallow.waterfowl.active() and not shallow.waterfowl.ripple.visible,
   source+" stays afloat without lowering its bill into a shallow bed")
 var bank := _create(stage,"mallard-duck",.92,true)
 if is_instance_valid(bank.visual):
  bank.water_at = func(_x: float,z: float) -> float: return SURFACE if z>=-.16 else -INF
  _advance(bank,4)
  bank.waterfowl.next_bout = 0.0
  _advance(bank,110)
  _check(bank.supported and not bank.waterfowl.active() and not bank.waterfowl.ripple.visible,
   "a mallard skips a reach that would put its bill over dry land")
 print("WOODLAND_WATERFOWL_FEEDING_SMOKE ",JSON.stringify({"checks":checks,"failures":failures}))
 quit(0 if failures.is_empty() else 1)
