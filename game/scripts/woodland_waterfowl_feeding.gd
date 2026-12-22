extends Node3D

const WaterRing := preload("res://scripts/woodland_surface_ring.gd")
const Stroke := preload("res://scripts/woodland_waterfowl_stride.gd")
const MallardPreening := preload("res://scripts/woodland_mallard_preening.gd")
const GooseWarning := preload("res://scripts/woodland_goose_warning.gd")
const PLIP := preload("res://assets/audio/pond_plip.tres")

# The bill and both blend ranges are in the unscaled source mesh coordinate system.
# Rise, release, and finish give each species its own contact duration.
const PROFILES := {
 "mallard-duck": {
  "activity":&"upending","depth":.49,"interval":Vector2(9.0,17.0),"beat":Vector3(.46,1.12,1.68),
  "pitch":1.14,"bend":.19,"joint":Vector2(.08,.34),"mask":Vector4(.03,.42,.17,.64),
  "bill":Vector3(0,.466,.935),"ring":.29,"rate":1.19,"volume":-30.0,
 },
 "wood-duck": {
  "activity":&"skimming","depth":.21,"interval":Vector2(7.0,14.0),"beat":Vector3(.24,.37,.63),"repeats":2,
  "pitch":.215,"bend":1.28,"joint":Vector2(.12,.42),"mask":Vector4(.17,.42,.04,.26),
  "bill":Vector3(0,.572,.938),"ring":.16,"rate":1.35,"volume":-35.0,
 },
 "canada-goose": {
  "activity":&"reaching","depth":.34,"interval":Vector2(11.0,19.0),"beat":Vector3(.64,1.28,1.99),
  "pitch":.42,"bend":1.25,"joint":Vector2(.14,.49),"mask":Vector4(.13,.42,.18,.43),
  "bill":Vector3(0,.711,.937),"ring":.32,"rate":1.02,"volume":-31.0,
 },
 "white-swan": {
  "activity":&"grazing","depth":.36,"interval":Vector2(13.0,24.0),"beat":Vector3(.79,2.14,2.99),
  "pitch":.84,"bend":1.05,"joint":Vector2(.12,.22),"mask":Vector4(.10,.39,-.15,.12),
  "bill":Vector3(0,.456,.704),"ring":.38,"rate":.85,"volume":-30.0,
 },
}

var profile: Dictionary
var visual: MeshInstance3D
var neutral: Transform3D
var ripple: WaterRing
var voice: AudioStreamPlayer3D
var stroke: Stroke
var preening: MallardPreening
var warning: GooseWarning
var paddle_ring: WaterRing
var paddle_voice: AudioStreamPlayer3D
var next_bout := 0.0
var age := INF
var drive := 0.0
var depth := 0.0
var submerged := false
var last_gap := INF
var rng := RandomNumberGenerator.new()


func configure(source: String, seed_value: int, model: MeshInstance3D) -> void:
 profile = PROFILES[source]
 visual = model
 neutral = model.transform
 configure_mesh(model,profile)
 stroke = Stroke.new()
 stroke.bind(model,source)
 rng.seed = seed_value
 next_bout = rng.randf_range(profile.interval.x*.68,profile.interval.y)
 if source==MallardPreening.SOURCE:
  preening = MallardPreening.new()
  preening.bind(model,null,3.5+float(posmod(seed_value,307))*.011)
 if source==GooseWarning.SOURCE:
  warning = GooseWarning.new()
  warning.bind(model)


func _ready() -> void:
 ripple = WaterRing.new()
 ripple.name = "FeedingRing"
 ripple.reach = profile.ring
 add_child(ripple)
 voice = AudioStreamPlayer3D.new()
 voice.name = "BillContact"
 voice.top_level = true
 voice.stream = PLIP
 voice.pitch_scale = profile.rate
 voice.volume_db = profile.volume
 voice.unit_size = .90
 voice.max_distance = 6.5
 if AudioServer.get_bus_index(&"Pond Ambience")>=0:
  voice.bus = &"Pond Ambience"
 add_child(voice)
 paddle_ring = WaterRing.new()
 paddle_ring.name = "PaddleWake"
 paddle_ring.reach = profile.ring*.76
 add_child(paddle_ring)
 paddle_voice = AudioStreamPlayer3D.new()
 paddle_voice.name = "PaddleContact"
 paddle_voice.top_level = true
 paddle_voice.stream = PLIP
 paddle_voice.pitch_scale = profile.rate*.80
 paddle_voice.volume_db = profile.volume-9.0
 paddle_voice.unit_size = .64
 paddle_voice.max_distance = 4.5
 paddle_voice.bus = voice.bus
 add_child(paddle_voice)


func advance(delta: float, wet: bool, disturbed: bool, vocal: bool, reachable: bool) -> void:
 if preening:
  preening.advance_idle(delta,wet and not disturbed and not vocal and not active() and drive<.015,
   next_bout>MallardPreening.DURATION+.32 and depth>.06)
 if not wet:
  age = INF
  drive = 0.0
  depth = 0.0
  submerged = false
  last_gap = INF
  voice.stop()
  return
 next_bout -= delta
 age += delta
 if disturbed or depth<float(profile.depth):
  age = INF
 if not disturbed and not vocal and next_bout<=0.0 and depth>=float(profile.depth):
  if reachable:
   age = 0.0
   next_bout = rng.randf_range(profile.interval.x,profile.interval.y)
  else:
   next_bout = 1.3
 var beat: Vector3 = profile.beat
 if age>=beat.z*float(profile.get("repeats",1)):
  age = INF
  drive = move_toward(drive,0.0,delta*6.0)
  return
 var local := fposmod(age,beat.z)
 drive = smoothstep(0.0,beat.x,local)*(1.0-smoothstep(beat.y,beat.z,local))


func pace(startled := false) -> float:
 if profile.activity in [&"upending",&"grazing"]:return deep_dip_swim_pace(drive)
 if startled:return 1.0
 if grooming():return 1.0-.94*preening.weight
 return lerpf(1.0,.12,drive)


static func deep_dip_swim_pace(dip: float) -> float:
 # Pause the swim before the tail rises, and wait for the bill to come
 # back up before translating again, including when the dip is interrupted.
 return 1.0-smoothstep(.035,.18,dip)


func active() -> bool:
 return is_finite(age)


func grooming() -> bool:
 return preening!=null and is_finite(preening.idle_age)


func full_reach_bill() -> Vector3:
 var root := visual.get_parent_node_3d()
 return root.to_global(_lean(1.0)*_bill_point(profile,1.0))


func _lean(amount: float) -> Transform3D:
 return Transform3D(Basis(Vector3.RIGHT,-float(profile.pitch)*amount),Vector3.ZERO)*neutral


func pose(delta: float, wet: bool, water_at: Callable, effort: float, startled: bool) -> void:
 visual.transform = _lean(drive)
 apply_reach(visual,profile,drive)
 var forward := -visual.get_parent_node_3d().global_basis.z
 var kick := stroke.surface_step(delta,effort if wet else 0.,startled,drive)
 var shallow_tuck := .58*(1.-smoothstep(.08,.30,depth)) if wet else 0.
 stroke.sample(delta,stroke.surface_phase,effort,0.,wet,shallow_tuck,drive,atan2(forward.x,forward.z))
 if wet and startled and kick>=0 and effort>.60 and drive<.12 and water_at.is_valid():
  var foot := stroke.tips()[kick]
  var level := float(water_at.call(foot.x,foot.z))
  if is_finite(level):
   var at := Vector3(foot.x,level,foot.z)
   paddle_ring.strike(at)
   paddle_voice.global_position = at
   paddle_voice.play()
 paddle_ring.advance(delta,wet)
 if not wet:paddle_voice.stop()
 if wet and water_at.is_valid():
  var bill := bill_at(visual,profile,drive)
  var water := float(water_at.call(bill.x,bill.z))
  var gap := bill.y-water
  submerged = gap<=0.0
  if active() and drive>.30 and submerged and last_gap>0.0:
   var at := Vector3(bill.x,water,bill.z)
   ripple.strike(at)
   voice.global_position = at
   voice.play()
  last_gap = gap
 else:
  submerged = false
  last_gap = INF
 ripple.advance(delta,wet)
 if preening:
  preening.sample(delta,preening.idle_age if wet else INF)


static func configure_mesh(model: MeshInstance3D, fit: Dictionary) -> void:
 var coat := model.material_override as ShaderMaterial
 coat.set_shader_parameter(&"forage_joint",fit.joint)
 coat.set_shader_parameter(&"forage_mask",fit.mask)


static func apply_reach(model: MeshInstance3D, fit: Dictionary, amount: float) -> void:
 var coat := model.material_override as ShaderMaterial
 coat.set_shader_parameter(&"forage_bend",float(fit.bend)*amount)


static func bill_at(model: MeshInstance3D, fit: Dictionary, amount: float) -> Vector3:
 var coat := model.material_override as ShaderMaterial
 return model.to_global(_bill_point(fit,amount,coat.get_shader_parameter(&"amount"),coat.get_shader_parameter(&"second")))


static func _bill_point(fit: Dictionary, amount: float, nod := 0.0, turn := 0.0) -> Vector3:
 # Apply the same neck rotations as the shader, including the ordinary swimming pose.
 var tip: Vector3 = fit.bill
 var neck := smoothstep(.06,.51,tip.y)*smoothstep(-.22,.24,tip.z)
 var root := Vector2(.10,.34)
 var tilted := (Vector2(tip.y,tip.z)-root).rotated(nod*neck)+root
 var yaw := Vector2(tip.x,tilted.y).rotated(turn*neck)
 var joint: Vector2 = fit.joint
 var mask: Vector4 = fit.mask
 var bend := amount*float(fit.bend)*smoothstep(mask.x,mask.y,tip.y)*smoothstep(mask.z,mask.w,tip.z)
 var bent := (Vector2(tilted.x,yaw.y)-joint).rotated(bend)+joint
 return Vector3(yaw.x,bent.x,bent.y)
