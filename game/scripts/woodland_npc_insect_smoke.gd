extends SceneTree

const NPC := preload("res://animals/woodland_npc.tscn")
const Guide := preload("res://scripts/woodland_field_guide.gd")
const Sounds := preload("res://scripts/woodland_insect_sounds.gd")
const SPECIES := {
 "house-cricket":"House cricket","cicada":"Cicada","honey-bee":"Honey bee",
 "common-housefly":"Fly","aedes-dengue-mosquito":"Mosquito",
 "green-grasshopper":"Grasshopper","green-katydid":"Katydid",
}
const ADDITIONAL_CARDS := ["Acorn weevil","Aphid","Garden snail","Jewel beetle","Lady beetle",
 "Praying mantis","Wolf spider","Yellow garden spider"]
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
 npc.flower_landing = species=="honey-bee"
 npc.rest_landing = species in ["common-housefly","aedes-dengue-mosquito"]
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
 for tick in 5:
  _advance(npc,1)
  if npc.insect_voice.scrape!=Vector2.ZERO:
   scrape_seen = scrape_seen or float(npc.coat.get_shader_parameter(&"stridulation"))>.12
 _check(npc.activity==&"resting" and npc.insect_voice.playing and is_equal_approx(npc.insect_voice.level,1.0),
  npc.species+" makes a positional call while resting")
 if npc.insect_voice.scrape!=Vector2.ZERO:
  _check(scrape_seen,npc.species+" moves its legs or forewings in time with the rasp")
 npc.notice(npc.body.global_position+Vector3(-.10,0,0))
 _advance(npc,7)
 var scrape_stopped: bool = npc.insect_voice.scrape==Vector2.ZERO or is_zero_approx(float(npc.coat.get_shader_parameter(&"stridulation")))
 _check(npc.activity!=&"resting" and not npc.insect_voice.playing and scrape_stopped,
  npc.species+" falls quiet and ends the audible display when approached")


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
 npc.notice(npc.body.global_position+Vector3(-.11,0,0))
 _advance(npc,13)
 _check(npc.activity==&"darting" and npc.insect_voice.playing and npc.insect_voice.pitch_scale>1.03
  and npc.body.position.y>float(npc.landing_height)+.012,npc.species+" leaves its perch with a stronger buzz")


func _check_card(guide: Dictionary, label: String) -> void:
 var entry: Dictionary = guide.get(label,{})
 var photos := 0
 for block: Dictionary in entry.get("content",[]):
  if block.type=="photo" and Guide.photo_texture(block.file,false)!=null:
   photos += 1
 _check(photos>0,label+" has a loadable offline identification photo")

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
  var wave: AudioStreamWAV = npc.insect_voice.stream
  var pcm := wave.data
  signatures[hash(pcm)] = true
  var peak := 0
  for i in range(0,pcm.size(),2):
   peak = maxi(peak,absi(pcm.decode_s16(i)))
  _check(peak>8000 and peak<26500 and wave.mix_rate==Sounds.RATE,label+" has a distinct unclipped synthesized cue")
  if npc.insect_voice.flight_loop:
   var seam := pcm.decode_s16(0)-pcm.decode_s16(pcm.size()-2)
   var next := pcm.decode_s16(2)-pcm.decode_s16(0)
   _check(wave.loop_mode==AudioStreamWAV.LOOP_FORWARD and wave.loop_end==Sounds.RATE and absi(seam-next)<140,
    label+" has a phase-matched continuous buzz")
   _flier(npc)
  else:
   _check(wave.loop_mode==AudioStreamWAV.LOOP_DISABLED and pcm.decode_s16(0)==0 and pcm.decode_s16(pcm.size()-2)==0,
    label+" call ends at silence")
   _rest_call(npc)
 for label: String in ADDITIONAL_CARDS:
  _check_card(guide,label)
 if require_models:
  _check(signatures.size()==SPECIES.size(),"all seven insect cues have distinct waveforms")
 print("WOODLAND_NPC_INSECT_SMOKE ",JSON.stringify({"checks":checks,"failures":failures}))
 quit(0 if failures.is_empty() else 1)
