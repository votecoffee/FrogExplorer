extends SceneTree

const NPC := preload("res://animals/woodland_npc.tscn")
const Calls := preload("res://scripts/woodland_mammal_calls.gd")
const Guide := preload("res://scripts/woodland_field_guide.gd")
const CARDS := ["Caribou","Eastern fox squirrel","Field mouse","Groundhog","North American porcupine",
 "North American river otter","Pine marten","Raccoon","Red fox","Striped skunk"]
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
 npc.ground_at = func(point: Vector3) -> Dictionary:
  return {"position":Vector3(point.x,0,point.z),"normal":Vector3.UP}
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
 var initial: Vector3 = npc.body.position
 _near(npc)
 _advance(npc,3)
 _check(npc.mammal_voice.playing and float(npc.coat.get_shader_parameter(&"call_lift"))>.6,
  label+" gives its warning with a muzzle accent")
 if npc.species=="groundhog":
  _check(npc.activity==&"alert" and npc.body.position.distance_to(initial)<.002,
   "the groundhog pauses briefly to whistle")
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


func _check_wav(source: String, signatures: Dictionary) -> void:
 var wav := Calls.Synthesis.synthesize(Calls.PROFILES[source],hash(source))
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
 for source: String in Calls.PROFILES:
  _check_wav(source,signatures)
  var npc := _create(stage,source)
  if not is_instance_valid(npc.visual):
   _check(not models_required and not is_instance_valid(npc.mammal_voice),source+" has no voice without its model")
   continue
  _check(is_instance_valid(npc.mammal_voice),source+" has a positional voice")
  if is_instance_valid(npc.mammal_voice):
   if source=="wolf":
    _check_wolf(npc)
   else:
    _check_alarm(npc)
 _check(signatures.size()==Calls.PROFILES.size(),"all four mammal voices have distinct waveforms")
 var catalog := Guide.read_catalog(Guide.CATALOG)
 for name: String in CARDS:
  var card: Dictionary = catalog.get(name,{})
  var has_photo := false
  for block: Dictionary in card.get("content",[]):
   has_photo = has_photo or (block.type=="photo" and Guide.photo_texture(block.file,false)!=null)
  _check(has_photo,name+" has a loadable offline photo")
 print("WOODLAND_NPC_MAMMAL_SMOKE ",JSON.stringify({"checks":checks,"failures":failures}))
 quit(0 if failures.is_empty() else 1)
