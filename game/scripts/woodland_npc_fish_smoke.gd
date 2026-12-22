extends SceneTree

const NPC := preload("res://animals/woodland_npc.tscn")
const Fish := preload("res://scripts/woodland_fish_activity.gd")
const STEP := 1.0/60.0
var checks := 0
var failures := PackedStringArray()


func _initialize() -> void:
 _run.call_deferred()


func _check(passed: bool, reason: String) -> void:
 checks += 1
 if not passed:
  failures.append(reason)
  print("FAIL ",reason)


func _create(stage: Node3D, source: String, depth: float) -> Node3D:
 var npc: Node3D = NPC.instantiate()
 npc.species = source
 npc.roam_radius = 2.0
 npc.ground_at = func(point: Vector3) -> Dictionary:
  return {"position":Vector3(point.x,-depth,point.z),"normal":Vector3.UP}
 npc.water_at = func(_x: float,_z: float) -> float:
  return 0.0
 stage.add_child(npc)
 npc.set_physics_process(false)
 return npc


func _advance(npc: Node3D, ticks: int) -> void:
 for tick in ticks:
  npc._physics_process(STEP)


func _check_swim(npc: Node3D) -> void:
 var swimmer: Fish.Swim = npc.fish.swimmer
 var initial := swimmer.centerline.duplicate()
 # Pick a point on the flat test lake bed to inspect the gait on a
 # steady leg of the route, independent of the NPC's initial pause.
 npc.rest = 0.
 npc.target = Vector2(.9,.4)
 npc.has_target = true
 _advance(npc,19)
 var chain: PackedVector4Array = swimmer.centerline
 var length_ok := chain.size()==Fish.Swim.SECTIONS
 for i in range(1,chain.size()):
  var current := Vector2(chain[i].x,chain[i].y)
  var previous := Vector2(chain[i-1].x,chain[i-1].y)
  length_ok = length_ok and absf(current.distance_to(previous)-Fish.Swim.SEPARATION)<.00003
 _check(length_ok and chain[0].is_equal_approx(initial[0]),
  npc.species+" flexes at its original body length while its snout stays on course")
 _check(initial[-1]!=chain[-1] and swimmer.effort>.08 and npc.coat.get_shader_parameter("fish_swim"),
  npc.species+" drives the original mesh from NPC travel")


func _check_surface(npc: Node3D) -> void:
 var label: String = npc.species
 var action: Fish = npc.fish
 _advance(npc,10)
 var cruise: float = npc.body.global_position.y
 _check(cruise<-.3 and action.surface_action and is_inf(action.bout_age) and not action.ripple.visible,
  label+" starts at its cruising depth")
 action.next_bout = 0.0
 var highest := -INF
 var contacts := 0
 var was_contact := false
 var contact_height := INF
 var attack_pose := false
 var leading_lunge := false
 var expanding_throat := false
 var gape_at_contact := 0.
 var later_gills := false
 var pike_gather := false
 var pike_counter := false
 var pike_wake := false
 for tick in 240:
  _advance(npc,1)
  highest = maxf(highest,npc.body.global_position.y)
  attack_pose = attack_pose or (npc.activity==action.profile.effect and action.pitch>.07)
  var gape: float = npc.coat.get_shader_parameter("fish_gape")
  if npc.species==Fish.Swim.BASS:
   var suction: Vector2 = npc.coat.get_shader_parameter("bass_suction")
   leading_lunge = leading_lunge or (gape<.05 and action.pace()>1.40)
   expanding_throat = expanding_throat or (gape>.65 and suction.x>suction.y+.22)
   later_gills = later_gills or (suction.y>.90 and action.contacted)
  if action.swimmer.pike:
   var stroke: Vector4 = action.swimmer.pike.motion
   var body: PackedVector4Array = action.swimmer.centerline
   pike_gather = pike_gather or (stroke.z<.05 and gape<.05 and body[3].x*body[6].x<-.013 and action.pace()<.41)
   pike_counter = pike_counter or (stroke.y*action.swimmer.pike.lead<-.53 and stroke.z>.90 and gape>.55)
  if action.contacted and not was_contact:
   if action.swimmer.pike:
    var tail: Vector3 = npc.visual.to_global(action.swimmer.tail_base())
    pike_wake = Vector2(tail.x,tail.z).distance_to(Vector2(action.voice.position.x,action.voice.position.z))<.003
   contacts += 1
   contact_height = npc.body.global_position.y
   gape_at_contact = gape
   _check(action.ripple.visible and is_zero_approx(action.voice.global_position.y),label+" plays its cue at the surface ring")
  was_contact = action.contacted
 _check(contacts==1 and attack_pose,label+" produces exactly one sound and a species-specific rising pose")
 if label==Fish.Swim.BASS:
  _check(leading_lunge and expanding_throat and later_gills and gape_at_contact>.55,
   "Bass leads with a tail push, opens its jaws at water contact, then expands the gill covers")
  var final_suction: Vector2 = npc.coat.get_shader_parameter("bass_suction")
  _check(final_suction.is_zero_approx() and is_zero_approx(float(npc.coat.get_shader_parameter("fish_gape"))),
   "Bass closes after swallowing and resumes normal gill motion")
 _check(highest>action.profile.crest-.025 and (highest>0.35 if label=="common-sturgeon" else highest<.035),
  label+" reaches the appropriate waterline height")
 if action.swimmer.pike:
  _check(pike_gather and pike_counter and pike_wake and gape_at_contact>.56,
   "Pike gathers an S-bend, reverses it to strike, and places the resident swirl behind the body")
  var fins: Vector2 = npc.coat.get_shader_parameter("pike_fins")
  _check(fins.is_zero_approx() and is_zero_approx(float(npc.coat.get_shader_parameter("fish_gape"))),
   "Pike lets the fins settle and closes its jaws as it returns to cruising")
 if label=="common-sturgeon":
  _check(contact_height<=0.0 and action.cleared_surface,"sturgeon splashes on its return to the water")
 _check(is_equal_approx(npc.body.global_position.y,cruise) and not action.ripple.visible,
  label+" returns to cruising depth and its ring fades")
 action.next_bout = 0.0
 _advance(npc,12)
 npc.notice(npc.body.global_position+Vector3.RIGHT*.15)
 _advance(npc,50)
 _check(not action.contacted and is_inf(action.bout_age) and action.lift==0.0 and not action.ripple.visible,
  label+" abandons a rise when disturbed")


func _check_sturgeon_floor(npc: Node3D, depth: float) -> void:
 var action: Fish = npc.fish
 var sift := action.swimmer.sift
 _advance(npc,2)
 var cruising := sift.mouth_at().y
 action.sift_due = 0.
 var brushed := false
 var lowest := cruising
 var plays := 0
 var previous := false
 for tick in 100:
  _advance(npc,1)
  lowest = minf(lowest,sift.mouth_at().y)
  brushed = brushed or (sift.pose.x>.93 and absf(sift.pose.z)>.47 and sift.pose.y<.03 and action.pace()<.55)
  if sift.contacted and not previous:
   plays += 1
   _check(sift.voice.playing and absf(sift.voice.global_position.y+depth)<.079 and not action.ripple.visible,
    "Sturgeon draws at the bottom with a positional cue and no surface ring")
  previous = sift.contacted
 _check(brushed and lowest<cruising-.071 and sift.pose.is_zero_approx(),
  "Sturgeon lowers its mouth after probing with the original barbels and levels out")
 var stream := sift.voice.stream as AudioStreamWAV
 _check(plays==1 and stream.data.count(0)<stream.data.size(),"Sturgeon sounds a single non-silent draw per feeding bout")
 action.sift_due = 0.
 _advance(npc,17)
 npc.notice(npc.body.global_position+Vector3.RIGHT*.14)
 _advance(npc,8)
 _check(is_inf(action.sift_age) and sift.pose.is_zero_approx() and not sift.contacted,
  "Sturgeon stops searching the bed when disturbed")


func _check_catfish(npc: Node3D) -> void:
 var action: Fish = npc.fish
 _advance(npc,10)
 var at: Vector3 = npc.body.global_position
 npc.notice(at+Vector3.RIGHT*.73)
 _advance(npc,3)
 _check(npc.activity==&"retreating" and is_inf(action.bout_age),
  "catfish retreats quietly when it first detects a swimmer")
 npc.notice(npc.body.global_position+Vector3.RIGHT*.24)
 var located := true
 var advances := 0
 var fin := 0.
 for tick in 16:
  _advance(npc,1)
  var sweep: float = npc.coat.get_shader_parameter(&"pectoral_sweep")
  if absf(sweep)>fin+.06:advances += 1
  fin = absf(sweep)
  var root_at: Vector3 = npc.visual.to_global(action.swimmer.catfish_spine_root(action.scrape_side))
  located = located and is_equal_approx(sweep,action.scrape_side*Fish.Swim.Catfish.extension(action.bout_age))
  located = located and action.voice.global_position.distance_to(root_at)<.001 and action.voice.playing
 _check(fin>.9 and advances>=5 and located and action.voice.stream==Fish.Swim.Catfish.sound(),
  "a close submerged observer triggers the shared pulse-driven fin sweep and rasp from the pectoral joint")
 _advance(npc,20)
 _check(is_inf(action.bout_age) and is_zero_approx(float(npc.coat.get_shader_parameter(&"pectoral_sweep"))),
  "catfish folds its pectoral fin after rasping")
 action.next_bout = 0.0
 npc.notice(npc.body.global_position+Vector3.RIGHT*.24)
 _advance(npc,10)
 _check(is_inf(action.bout_age),"a continuing encounter does not restart the rasp")
 _advance(npc,140)
 action.scrape_side *= -1.
 npc.notice(npc.body.global_position+Vector3.RIGHT*.24)
 _advance(npc,5)
 var opposite: float = npc.coat.get_shader_parameter(&"pectoral_sweep")
 _check(not is_inf(action.bout_age) and is_equal_approx(signf(opposite),action.scrape_side)
  and action.voice.global_position.distance_to(npc.visual.to_global(action.swimmer.catfish_spine_root(action.scrape_side)))<.001,
  "a new underwater encounter can rasp from the opposite pectoral joint")
 npc.hide()
 _advance(npc,1)
 _check(not action.voice.playing and is_zero_approx(float(npc.coat.get_shader_parameter(&"pectoral_sweep"))),
  "a hidden catfish clears its rasp pose and audio")


func _run() -> void:
 if "--test-session" not in OS.get_cmdline_user_args():
  push_error("Run with --test-session")
  quit(2)
  return
 var require_models := "--require-models" in OS.get_cmdline_user_args()
 var stage := Node3D.new()
 root.add_child(stage)
 for source: String in Fish.PROFILES:
  var npc := _create(stage,source,3.0)
  if not is_instance_valid(npc.visual):
   _check(not require_models and npc.fish==null,source+" keeps its fish cues inactive without the mesh")
   continue
  _check(is_instance_valid(npc.fish) and npc.fish.voice.stream.get_length()>.1,source+" has a positional audio stream")
  _check_swim(npc)
  if npc.fish.surface_action:
   _check_surface(npc)
  else:
   _check_catfish(npc)
  if source==Fish.Swim.Sturgeon.SOURCE:
   _check_sturgeon_floor(_create(stage,source,1.4),1.4)
   var shallow := _create(stage,source,.68)
   _advance(shallow,1)
   shallow.fish.next_bout = 0.0
   _advance(shallow,200)
   _check(is_inf(shallow.fish.bout_age) and not shallow.fish.ripple.visible,
    "sturgeon does not attempt a breach in shallow water")
   shallow.water_at = func(_x: float,_z: float) -> float: return -INF
   _advance(shallow,5)
   _check(shallow.activity==&"waiting_for_surface" and not shallow.body.visible,
    "loss of water withdraws the fish rather than leaving it suspended")
  if source=="channel-catfish":
   var shallow := _create(stage,source,.42)
   _advance(shallow,5)
   shallow.notice(Vector3(shallow.body.global_position.x,.04,shallow.body.global_position.z))
   _advance(shallow,10)
   _check(is_inf(shallow.fish.bout_age) and shallow.reaction_time>0.0,
    "the catfish remains quiet on an above-water disturbance")
 print("WOODLAND_NPC_FISH_SMOKE ",JSON.stringify({"checks":checks,"failures":failures}))
 quit(0 if failures.is_empty() else 1)
