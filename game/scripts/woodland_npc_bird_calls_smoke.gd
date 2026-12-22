extends SceneTree

const NPC := preload("res://animals/woodland_npc.tscn")
const Calls := preload("res://scripts/woodland_bird_calls.gd")
const Crane := preload("res://scripts/woodland_crane_motion.gd")
const Owl := preload("res://scripts/woodland_owl_motion.gd")
const Guide := preload("res://scripts/woodland_field_guide.gd")
const MODELS := ["barn-owl","eastern-screech-owl","sandhill-crane","white-swan"]
const CARDS := ["Barn owl","Barn swallow","Eastern screech owl","Red-tailed hawk","House sparrow",
 "Ruby-throated hummingbird","Peregrine falcon","Quail","Sandhill crane","Mute swan"]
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
 npc.water_at = func(_x: float, _z: float) -> float:
  return 0.0
 var ground := -.17 if source=="sandhill-crane" else -.8
 npc.ground_at = func(point: Vector3) -> Dictionary:
  return {"position":Vector3(point.x,ground,point.z),"normal":Vector3.UP}
 stage.add_child(npc)
 npc.set_physics_process(false)
 return npc


func _advance(npc: Node3D, frames: int) -> void:
 for tick in frames:
  npc._physics_process(STEP)


func _near(npc: Node3D) -> void:
 npc.notice(npc.body.global_position+Vector3(.18,0,0))


func _test_owl(npc: Node3D) -> void:
 var label: String = npc.species
 var original: Vector3 = npc.body.position
 var tufts: float = npc.owl.tufts
 npc.bird_voice.next_call = 0.0
 npc.bird_voice.cooldown = 0.0
 _advance(npc,6)
 _check(npc.bird_voice.playing and npc.activity==&"watching" and npc.body.position==original
  and npc.owl.head.w>.06 and npc.owl.talons==[Vector3.ZERO,Vector3.ZERO]
  and npc.bird_voice.global_position.is_equal_approx(npc.visual.to_global(npc.owl.mouth)),
  label+" calls from its fitted bill and holds its perch")
 _near(npc)
 _advance(npc,4)
 _check(not npc.bird_voice.playing and npc.activity==&"alert" and npc.body.position==original
  and is_zero_approx(float(npc.owl.head.w)),
  label+" falls quiet and holds the perch when approached")
 if label==Owl.SCREECH:
  _advance(npc,15)
  var shape: Vector3 = npc.coat.get_shader_parameter(&"owl_conceal")
  _check(shape.x>.95 and shape.y>.95 and absf(shape.z)>.25 and npc.owl.tufts>tufts+.85
   and npc.body.position==original and npc.owl.talons==[Vector3.ZERO,Vector3.ZERO] and not npc.bird_voice.playing,
   "the screech owl holds a silent, narrow stance with raised feather tufts")
 else:
  _check(absf(npc.owl.head.y)>.20,"the barn owl turns its head toward the approach")
 npc.bird_voice.next_call = 0.0
 npc.bird_voice.cooldown = 0.0
 _advance(npc,96)
 _check(npc.activity==&"watching" and npc.bird_voice.playing and is_zero_approx(npc.owl.conceal),
  label+" resumes calling after the approach ends")
 npc.hide()
 _advance(npc,1)
 _check(not npc.bird_voice.playing,label+" falls quiet when hidden")


func _test_crane(npc: Node3D) -> void:
 npc.rest = 0.0
 npc.has_target = true
 npc.target = Vector2(.42,.12)
 npc.bird_voice.next_call = 0.0
 npc.bird_voice.cooldown = 0.0
 _advance(npc,8)
 _check(npc.activity==&"wading" and not npc.bird_voice.playing,"the crane waits to call until it stops wading")
 npc.rest = .16
 var original: Vector3 = npc.body.position
 _advance(npc,6)
 _check(npc.activity==&"resting" and npc.bird_voice.playing and npc.body.position==original
  and npc.rest>.8 and npc.crane.head.x<-.18 and npc.crane.head.z>.30,
  "the crane holds its stance and raises its bill in time with its call")
 _near(npc)
 _advance(npc,7)
 _check(npc.activity==&"retreating" and not npc.bird_voice.playing
  and npc.body.position.distance_to(original)>.025,"the crane breaks off and retreats through the shallows")


func _test_crane_probe(npc: Node3D) -> void:
 var crane: RefCounted = npc.crane
 npc.rest = 0.
 npc.has_target = true
 npc.target = Vector2(.92,0.)
 var waters := {}
 for tick in 84:
  _advance(npc,1)
  if crane.plant>=0 and crane.step_voice.playing:
   waters[crane.plant] = crane.step_voice.stream==Crane.WATER_STEP
 _check(waters.size()==2 and bool(waters.get(0,false)) and bool(waters.get(1,false)),
  "crane sounds wet steps on both feet")
 npc.has_target = false
 npc.rest = 3.
 npc.forage_until = npc.seconds+3.
 var taps := 0
 var reach := INF
 for tick in 47:
  _advance(npc,1)
  if crane.probe_tap and crane.probe_voice.playing:
   taps += 1
   reach = minf(reach,npc.visual.to_global(crane.mouth).y)
 _check(taps==2 and absf(reach)<.051,"resident crane probes the surface twice in a foraging pause")
 _near(npc)
 _advance(npc,3)
 _check(npc.crane_meal<0. and not crane.probe_tap,"the crane ends its probe on an approach")


func _test_crane_bow(npc: Node3D) -> void:
 var crane: RefCounted = npc.crane
 npc.rest = 3.
 npc.forage_until = npc.seconds+3.
 npc.crane_next_bow = npc.seconds
 npc.bird_voice.next_call = 18.
 _advance(npc,1)
 var at: Vector3 = npc.body.position
 var stayed := true
 var flutter := false
 var heard := false
 while crane.bow_age>=0. and crane.bow_age<.92:
  _advance(npc,1)
  stayed = stayed and at.is_equal_approx(npc.body.position)
  flutter = flutter or crane.bow_pose.z>.85 and crane.bow_pose.w>.85
  heard = heard or crane.wing_voice.playing
 _check(npc.activity==&"bowing" and stayed and flutter and heard and not crane.probe_tap,
  "the resident crane bows and fans its wings in a quiet wading pause")
 _near(npc)
 _advance(npc,5)
 _check(crane.bow_age<0. and not crane.wing_voice.playing and npc.activity!=&"bowing",
  "the crane stops its bow and feather rustle when approached")


func _test_swan(npc: Node3D) -> void:
 npc.bird_voice.next_call = 0.0
 npc.bird_voice.cooldown = 0.0
 _advance(npc,12)
 _check(npc.activity==&"swimming" and not npc.bird_voice.playing,"the swan stays quiet while undisturbed")
 _near(npc)
 _advance(npc,6)
 _check(npc.bird_voice.playing and float(npc.coat.get_shader_parameter(&"amount"))>.16,
  "the swan hisses and dips its head on a fresh approach")
 _advance(npc,29)
 var repeated := false
 for tick in 389:
  _near(npc)
  _advance(npc,1)
  if npc.bird_voice.call_age<STEP:
   repeated = true
 _check(not repeated,"the swan does not repeat its hiss during one continuous encounter")
 _advance(npc,98)
 _near(npc)
 _advance(npc,3)
 _check(npc.bird_voice.playing and npc.bird_voice.call_age<.10,"the swan can hiss on a later approach")


func _cue(source: String, signatures: Dictionary) -> void:
 var clip := Calls.synthesize(Calls.CALLS[source],hash(source))
 var data := clip.data
 var peak := 0
 for i in range(0,data.size(),2):
  peak = maxi(peak,absi(data.decode_s16(i)))
 _check(clip.mix_rate==24000 and peak>4000 and peak<31600 and data.decode_s16(0)==0
  and data.decode_s16(data.size()-2)==0,source+" has an unclipped voice with quiet endpoints")
 signatures[hash(data)] = true


func _run() -> void:
 if "--test-session" not in OS.get_cmdline_user_args():
  push_error("Run with --test-session")
  quit(2)
  return
 var require_models := "--require-models" in OS.get_cmdline_user_args()
 var stage := Node3D.new()
 root.add_child(stage)
 var signatures := {}
 for source: String in MODELS:
  _cue(source,signatures)
  var npc := _create(stage,source)
  if not is_instance_valid(npc.visual):
   _check(not require_models and not is_instance_valid(npc.bird_voice),source+" has no voice without its model")
   continue
  _check(is_instance_valid(npc.bird_voice),source+" has a positional voice")
  if not is_instance_valid(npc.bird_voice):
   continue
  match source:
   "white-swan":
    _test_swan(npc)
   "sandhill-crane":
    _test_crane(npc)
    _test_crane_probe(_create(stage,source))
    _test_crane_bow(_create(stage,source))
   _:
    _test_owl(npc)
 _check(signatures.size()==MODELS.size(),"the four new birds have distinct waveforms")
 var catalog := Guide.read_catalog(Guide.CATALOG)
 for label: String in CARDS:
  var entry: Dictionary = catalog.get(label,{})
  var has_photo := false
  for block: Dictionary in entry.get("content",[]):
   has_photo = has_photo or (block.type=="photo" and Guide.photo_texture(block.file,false)!=null)
  _check(has_photo,label+" has a loadable offline photo")
 print("WOODLAND_NPC_BIRD_CALLS_SMOKE ",JSON.stringify({"checks":checks,"failures":failures}))
 quit(0 if failures.is_empty() else 1)
