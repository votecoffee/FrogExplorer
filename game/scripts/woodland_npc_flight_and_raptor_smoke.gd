extends SceneTree

const NPC := preload("res://animals/woodland_npc.tscn")
const Calls := preload("res://scripts/woodland_bird_calls.gd")
const SPECIES := ["american-kestrel","bald-eagle","peregrine-falcon","quail",
 "barn-swallow","flying-red-tailed-hawk","hovering-hummingbird"]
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


func _create(stage: Node3D, species: String) -> Node3D:
 var npc: Node3D = NPC.instantiate()
 npc.species = species
 npc.rest_landing = species=="hovering-hummingbird"
 npc.ground_at = func(at: Vector3) -> Dictionary:
  return {"position":Vector3(at.x,0,at.z),"normal":Vector3.UP}
 stage.add_child(npc)
 npc.set_physics_process(false)
 return npc


func _advance(npc: Node3D, steps: int) -> void:
 for tick in steps:
  npc._physics_process(STEP)


func _approach(npc: Node3D) -> void:
 npc.notice(npc.body.global_position+Vector3(.13,0,0))


func _perched_call(npc: Node3D) -> void:
 _advance(npc,3)
 _check(npc.activity==&"watching" and npc.body.position==Vector3.ZERO and npc.bird_voice.playing
  and float(npc.coat.get_shader_parameter(&"call_lift"))>.32,npc.species+" calls on its perch")
 _approach(npc)
 _advance(npc,1)
 _check(npc.activity==&"alert" and not npc.bird_voice.playing and npc.body.position==Vector3.ZERO
  and is_zero_approx(float(npc.coat.get_shader_parameter(&"call_lift"))),npc.species+" falls quiet and looks at the approach")


func _falcon_alarm(npc: Node3D) -> void:
 _advance(npc,8)
 _check(not npc.bird_voice.playing,"the peregrine stays quiet before an approach")
 _approach(npc)
 _advance(npc,3)
 _check(npc.activity==&"alert" and npc.bird_voice.playing
  and float(npc.coat.get_shader_parameter(&"call_lift"))>.3,"the peregrine gives an alarm from its perch")
 var repeated := false
 for tick in 350:
  _approach(npc)
  _advance(npc,1)
  repeated = repeated or npc.bird_voice.call_age<STEP
 _check(not repeated,"the peregrine only alarms once during a continuous encounter")
 _advance(npc,96)
 _approach(npc)
 _advance(npc,3)
 _check(npc.bird_voice.playing and npc.bird_voice.call_age<.1,"the peregrine responds to a later approach")


func _quail(npc: Node3D) -> void:
 npc.rest = 0.0
 npc.has_target = true
 npc.target = Vector2(.65,0)
 _advance(npc,8)
 _check(npc.activity==&"walking" and not npc.bird_voice.playing,"quail waits to whistle until it stops walking")
 npc.rest = .12
 var origin: Vector3 = npc.body.position
 _advance(npc,4)
 _check(npc.activity==&"resting" and npc.bird_voice.playing and npc.body.position==origin and npc.rest>.22
  and float(npc.coat.get_shader_parameter(&"call_lift"))>.4,"quail holds its stance and lifts its bill in time with the whistle")
 _approach(npc)
 _advance(npc,7)
 _check(npc.activity==&"retreating" and not npc.bird_voice.playing and npc.body.position.distance_to(origin)>.04,
  "quail breaks off its whistle and moves away")


func _air_call(npc: Node3D) -> void:
 var mode: StringName = &"flying" if npc.species=="barn-swallow" else &"gliding"
 var lifted := false
 for tick in 6:
  _advance(npc,1)
  lifted = lifted or float(npc.coat.get_shader_parameter(&"call_lift"))>.18
 _check(npc.activity==mode and npc.bird_voice.playing and lifted and npc.body.position.length()>.02,
  npc.species+" calls and moves its bill in cruising flight")
 _approach(npc)
 _advance(npc,10)
 _check(npc.activity==&"darting" and not npc.bird_voice.playing,npc.species+" stops calling when startled out of cruising flight")
 npc.hide()
 _advance(npc,5)
 _check(not npc.bird_voice.playing,npc.species+" stays quiet while hidden")


func _swallow_motion(npc: Node3D) -> void:
 var wing_gap := 0.
 var wrist_min := INF
 var wrist_max := -INF
 var catch := 0.
 for tick in 310:
  _advance(npc,1)
  var aerial: RefCounted = npc.small_bird
  wing_gap = maxf(wing_gap,aerial.left.distance_to(aerial.right))
  wrist_min = minf(wrist_min,aerial.left.z)
  wrist_max = maxf(wrist_max,aerial.left.z)
  catch = maxf(catch,aerial.mouth)
 _check(wing_gap>.15 and wrist_max-wrist_min>.27 and catch>.65,
  "the swallow bends its wrists, banks asymmetrically and snaps its bill during its flying route")


func _hummingbird(npc: Node3D) -> void:
 npc.seconds = PI/(float(npc.profile.speed)*.48)
 var flew := false
 var perched := false
 for tick in 540:
  _advance(npc,1)
  flew = flew or (npc.activity==&"hovering" and npc.bird_voice.playing and npc.bird_voice.flight_gain>.94)
  if npc.activity==&"perched" and not npc.bird_voice.playing and npc.small_bird.drive<.02:
   var posture: Vector4 = npc.coat.get_shader_parameter(&"small_bird_action")
   var foot: Vector3 = npc.body.transform*npc.small_bird.footing()
   perched = absf(foot.y)<.001 and posture.x>.96
   break
 _check(flew and perched,"the hummingbird hums in flight, then folds its wings and falls silent at the perch")
 _approach(npc)
 _advance(npc,14)
 _check(npc.activity==&"darting" and npc.bird_voice.playing and npc.bird_voice.pitch_scale>1.035
  and npc.body.position.y>float(npc.landing_height)+.018,"the hummingbird takes off with a faster wing hum")
 npc.hide()
 _advance(npc,6)
 _check(not npc.bird_voice.playing,"a hidden hummingbird fades its wing hum")


func _cue(species: String, signatures: Dictionary) -> void:
 var settings: Dictionary = Calls.CALLS[species]
 var hum := settings.has("wing_hz")
 var cue := Calls.synthesize_hum(float(settings.wing_hz)) if hum else Calls.synthesize(settings,hash(species))
 var pcm := cue.data
 var peak := 0
 for i in range(0,pcm.size(),2):
  peak = maxi(peak,absi(pcm.decode_s16(i)))
 _check(cue.mix_rate==Calls.SAMPLE_RATE and peak>4500 and peak<29500,species+" has an unclipped cue")
 if hum:
  var seam := pcm.decode_s16(0)-pcm.decode_s16(pcm.size()-2)
  var next := pcm.decode_s16(2)-pcm.decode_s16(0)
  _check(cue.loop_end==Calls.SAMPLE_RATE and absi(seam-next)<140,"the wing hum loops without a waveform discontinuity")
 else:
  _check(pcm.decode_s16(0)==0 and pcm.decode_s16(pcm.size()-2)==0,species+" has quiet cue endpoints")
 signatures[hash(pcm)] = true


func _run() -> void:
 if "--test-session" not in OS.get_cmdline_user_args():
  push_error("Run with --test-session")
  quit(2)
  return
 var require_models := "--require-models" in OS.get_cmdline_user_args()
 var stage := Node3D.new()
 root.add_child(stage)
 var signatures := {}
 for species: String in SPECIES:
  _cue(species,signatures)
  var npc := _create(stage,species)
  if not is_instance_valid(npc.visual):
   _check(not require_models and not is_instance_valid(npc.bird_voice),species+" has no emitter without its model")
   continue
  _check(is_instance_valid(npc.bird_voice),species+" has a positional emitter")
  if not is_instance_valid(npc.bird_voice):
   continue
  # The dedicated falcon perch rig is exercised in woodland_npc_bird_smoke.gd.
  if npc.raptor_pose and not npc.falcon:
   var start = npc.coat.get_shader_parameter("raptor_head")
   npc._physics_process(.13)
   var scan: Vector2 = npc.coat.get_shader_parameter("raptor_head")
   _check(start!=scan,species+" moves its head apart from the body")
   if species=="flying-red-tailed-hawk":
    var spread: Vector4 = npc.coat.get_shader_parameter("raptor_wing")
    _check(npc.coat.get_shader_parameter("raptor_native_wings") and spread.w==0.,
     "red-tailed hawk glides on its original spread wing mesh")
  npc.bird_voice.next_call = 0.0
  npc.bird_voice.cooldown = 0.0
  match species:
   "quail":
    _quail(npc)
   "peregrine-falcon":
    _falcon_alarm(npc)
   "barn-swallow","flying-red-tailed-hawk":
    if species=="barn-swallow":_swallow_motion(_create(stage,species))
    _air_call(npc)
   "hovering-hummingbird":
    _hummingbird(npc)
   _:
    _perched_call(npc)
 _check(signatures.size()==SPECIES.size(),"the seven birds have distinct cues")
 print("WOODLAND_NPC_FLIGHT_AND_RAPTOR_SMOKE ",JSON.stringify({"checks":checks,"failures":failures}))
 quit(0 if failures.is_empty() else 1)
