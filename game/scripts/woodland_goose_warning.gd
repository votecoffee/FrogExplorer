extends RefCounted
## Neck root, skull pivot, and the sound landmark measured on the Canada goose GLB.
const SOURCE := "canada-goose"
const ACTION := "Wildlife_GooseWarn"
const TIME := 1.31
const HISS_AT := .398
const NECK := Vector2(.154,.439)
const SKULL := Vector2(.749,.659)
const BILL := Vector2(.717,.934)
const CLOSE_RANGE := 1.12
const BirdCalls := preload("res://scripts/woodland_bird_calls.gd")
const HISS := {
 "syllables":[[.0,.266,222,662,181],[.271,.225,193,544,173]],
 "harmonics":Vector4(.035,.012,0.,0.),"roughness":.97,"bright_noise":true,"flutter":34.,
}

static var hiss: AudioStreamWAV
var visual: MeshInstance3D
var coat: ShaderMaterial
var bill: Node3D
var voice: AudioStreamPlayer3D
var age := INF
var cooldown := 0.
var warned := false
var prior := INF
var requested := false
var armed := false
var pose := Vector4.ZERO


func bind(model: MeshInstance3D, fallback_bill: Node3D = null) -> void:
 visual = model
 bill = fallback_bill
 if visual:coat = visual.material_override as ShaderMaterial
 if hiss==null:hiss = BirdCalls.synthesize(HISS,6513)
 voice = AudioStreamPlayer3D.new()
 voice.name = "GooseWarningHiss"
 voice.stream = hiss
 voice.unit_size = .83
 voice.max_distance = 6.2
 voice.volume_db = -24.
 if AudioServer.get_bus_index(&"Pond Ambience")>=0:voice.bus = &"Pond Ambience"
 var owner: Node3D = visual if visual else bill
 owner.add_child(voice)


func player_age(wants_warning: bool, ready: bool, remaining: float) -> float:
 armed = wants_warning and ready and (armed or not requested)
 requested = wants_warning
 return TIME-remaining if armed else INF


func observe(delta: float, allowed: bool, local_threat: Vector3) -> bool:
 cooldown = maxf(0.,cooldown-delta)
 age += delta
 if not allowed or age>=TIME:age = INF
 var close := allowed and local_threat.length_squared()<=CLOSE_RANGE*CLOSE_RANGE
 if not close:
  warned = false
  return false
 if warned or cooldown>0. or active() or local_threat.z>-.12:
  return false
 if absf(local_threat.x)>-local_threat.z*1.50:return false
 warned = true
 cooldown = 5.4
 age = 0.
 return true


func active() -> bool:
 return is_finite(age)


func sample(delta: float, elapsed: float, aim := 0., neck: Node3D = null, head: Node3D = null) -> void:
 var showing := is_finite(elapsed) and elapsed>=0. and elapsed<TIME and voice.is_visible_in_tree()
 if showing:
  # A bent-neck warning leads into the lower head-forward posture.
  var lean := smoothstep(.025,.240,elapsed)*(1.-smoothstep(.909,TIME,elapsed))
  var extension := smoothstep(.237,.449,elapsed)*(1.-smoothstep(.864,1.18,elapsed))
  var pump := .055*_window(elapsed,.364,.445,.468,.535)+.068*_window(elapsed,.615,.702,.736,.821)
  var angle := .57*lean+.343*extension+pump
  var gape := .33*_window(elapsed,.327,.410,.535,.614)+.26*_window(elapsed,.632,.694,.828,.943)
  pose = Vector4(angle,-angle*.93,gape,clampf(aim,-.94,.94)*lean)
 else:
  if not is_finite(prior) and pose.is_zero_approx():return
  pose = Vector4.ZERO
  voice.stop()
 if coat:
  coat.set_shader_parameter(&"goose_warning",pose)
 elif neck and head:
  neck.rotation.x -= pose.x
  neck.rotation.y += pose.w
  head.rotation.x -= pose.y
 if showing and prior<HISS_AT and elapsed>=HISS_AT and elapsed-prior<=maxf(.028,delta*1.6):
  if visual:voice.position = bill_local()
  voice.play()
 elif showing and voice.playing and visual:
  voice.position = bill_local()
 prior = elapsed if showing else INF


func bill_local() -> Vector3:
 var skull := (SKULL-NECK).rotated(pose.x)+NECK
 var tip := (BILL-SKULL).rotated(pose.x+pose.y)+skull
 var direction := Vector2(0.,tip.y-NECK.y).rotated(pose.w)
 return Vector3(direction.x,tip.x,direction.y+NECK.y)


static func _window(age_now: float, start: float, up: float, down: float, end: float) -> float:
 return smoothstep(start,up,age_now)*(1.-smoothstep(down,end,age_now))
