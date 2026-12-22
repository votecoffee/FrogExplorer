extends RefCounted
## Crown, bill and the folded shoulder feathers follow the Downloads scan.
const SOURCE := "eastern-bluebird"
const ACTION := "Wildlife_Preen"
const TIME := 1.56
const MAX_SPEED := .21
const CONTACTS := [.493,.936]
const NECK := Vector3(0.,.480,.507)
const TIP := Vector3(0.,.655,.952)
const SHOULDER := Vector3(.457,.382,.218)
const WING := Vector3(.478,.289,.146)
const Synthesis := preload("res://scripts/woodland_bird_calls.gd")
const BRUSH := {
 "syllables":[[.0,.041,623,1147,520],[.029,.063,369,833,281]],
 "harmonics":Vector4(.028,.013,0.,0.),"roughness":.87,"bright_noise":true,
}

static var stream: AudioStreamWAV
var visual: MeshInstance3D
var voice: AudioStreamPlayer3D
var amount := 0.
var pose := Vector2.ZERO
var shift := Vector3.ZERO
var side := 1.
var comb := 0.
var age := -1.
var brushed := false
var requested := false
var armed := false
var quiet_wait := 5.2


func bind(model: MeshInstance3D) -> void:
 visual = model
 if stream==null:stream = Synthesis.synthesize(BRUSH,3287)
 voice = AudioStreamPlayer3D.new()
 voice.name = "BluebirdFeatherBrush"
 voice.stream = stream
 voice.unit_size = .19
 voice.max_distance = 1.9
 voice.volume_db = -38.
 if AudioServer.get_bus_index(&"Pond Ambience")>=0:voice.bus = &"Pond Ambience"
 visual.add_child(voice)


func player_age(wants: bool, planted: bool, remaining: float) -> float:
 armed = wants and planted and (armed or not requested)
 requested = wants
 return TIME-remaining if armed else -1.


func resident_age(delta: float, quiet: bool, rest_left: float) -> float:
 quiet_wait -= delta
 if not quiet:return -1.
 if age>=0.:
  var next := age+delta
  return next if next<TIME else -1.
 if quiet_wait<=0. and rest_left>TIME:
  quiet_wait = 10.5+1.3*side
  return 0.
 return -1.


func sample(elapsed: float, delta: float, supported: bool) -> void:
 var active := elapsed>=0. and elapsed<TIME and supported and visual.is_visible_in_tree()
 if active and (age<0. or elapsed<age):side = -side
 amount = smoothstep(.035,.445,elapsed)*(1.-smoothstep(1.155,1.52,elapsed)) if active else 0.
 pose = Vector2.ZERO
 shift = Vector3.ZERO
 comb = 0.
 brushed = false
 if active:
  for contact: float in CONTACTS:
   var stroke := elapsed-contact
   comb = maxf(comb,smoothstep(-.03,.124,stroke)*(1.-smoothstep(.167,.291,stroke)))
   brushed = brushed or (age>=0. and age<contact and elapsed>=contact and elapsed-age<=maxf(.025,delta*1.5))
  var target := SHOULDER.lerp(WING,comb)
  target.x *= side
  var neck := NECK+Vector3(.105*side,-.040,-.060)
  var direction := (target-neck).normalized()
  var beak := TIP-NECK
  var nod := atan2(beak.y,beak.z)-atan2(direction.y,Vector2(direction.x,direction.z).length())
  var yaw := atan2(-direction.x,direction.z)
  pose = Vector2(nod,yaw)*amount
  shift = (target-direction*beak.length()-NECK)*amount
 elif voice.playing:
  voice.stop()
 age = elapsed if active else -1.
 var coat := visual.material_override as ShaderMaterial
 coat.set_shader_parameter(&"bluebird_preen",Vector3(pose.x,pose.y,amount))
 coat.set_shader_parameter(&"bluebird_preen_shift",shift)


func bill_position(bill: Vector3) -> Vector3:
 var head := (bill-NECK).rotated(Vector3.RIGHT,pose.x)
 return NECK+shift+head.rotated(Vector3.DOWN,pose.y)


func contact_at(bill: Vector3) -> void:
 if brushed:
  voice.position = bill
  voice.play()
 elif voice.playing:
  voice.position = bill
