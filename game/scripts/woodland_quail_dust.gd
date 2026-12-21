extends RefCounted
## Dust bath timing shared by the playable bird and residents.
const TIME := 1.86
const CONTACTS := [.236,.480,.847,1.165,1.550]

var visual: MeshInstance3D
var voice: AudioStreamPlayer3D
var puffs: Array[CPUParticles3D] = []
var sole: Vector3
var pose := Vector4.ZERO
var feet: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]
var age := -1.
var contact := -1
var player_requested := false
var player_armed := false


func bind(model: MeshInstance3D, pad: Vector3, litter: AudioStreamWAV) -> void:
 visual = model
 sole = pad
 voice = AudioStreamPlayer3D.new()
 voice.name = "QuailDustContact"
 voice.stream = litter
 voice.unit_size = .29
 voice.max_distance = 2.6
 visual.add_child(voice)
 var falloff := Gradient.new()
 falloff.colors = PackedColorArray([Color(1.,1.,1.,.75),Color(1.,1.,1.,0.)])
 var texture := GradientTexture2D.new()
 texture.gradient = falloff
 texture.fill = GradientTexture2D.FILL_RADIAL
 texture.fill_from = Vector2(.5,.5)
 texture.fill_to = Vector2(1.,.5)
 var material := StandardMaterial3D.new()
 material.albedo_texture = texture
 material.albedo_color = Color(.54,.43,.32,.47)
 material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
 var dust := QuadMesh.new()
 dust.material = material
 dust.size = Vector2(.19,.19)
 for side: float in [-1.,1.]:
  var puff := CPUParticles3D.new()
  puff.emitting = false
  puff.one_shot = true
  puff.amount = 12
  puff.lifetime = .44
  puff.explosiveness = .83
  puff.direction = Vector3(side,.67,-.38).normalized()
  puff.spread = 26.
  puff.initial_velocity_min = .55
  puff.initial_velocity_max = 1.45
  puff.gravity = Vector3(0.,-1.1,0.)
  puff.local_coords = true
  puff.scale_amount_min = .56
  puff.scale_amount_max = 1.27
  puff.color_ramp = falloff
  puff.mesh = dust
  visual.add_child(puff)
  puffs.append(puff)


func player_age(requested: bool, ready: bool, left: float) -> float:
 player_armed = requested and ready and (player_armed or not player_requested)
 player_requested = requested
 return TIME-left if player_armed else -1.


func sample(delta: float, time: float) -> void:
 contact = -1
 feet[0] = Vector3.ZERO
 feet[1] = Vector3.ZERO
 if time<0. or time>=TIME:
  if age>=0. and age<TIME-.07:
   voice.stop()
   for puff in puffs:puff.emitting = false
  age = -1.
  pose = pose.lerp(Vector4.ZERO,minf(1.,delta*13.))
  if pose.length_squared()<.00001:pose = Vector4.ZERO
  return
 var crouch := smoothstep(.18,.64,time)*(1.-smoothstep(1.31,1.73,time))
 var left_fan := _pulse(time,CONTACTS[2],.22,.25)
 var right_fan := _pulse(time,CONTACTS[3],.25,.25)
 var shake := _pulse(time,CONTACTS[4],.19,.27)*(.65+.35*sin(time*62.))
 pose = Vector4(crouch,.34*(right_fan-left_fan)+.105*shake*sin(time*52.),
  left_fan+.67*shake,right_fan+.67*shake)
 for side in 2:
  var stroke: float = time-CONTACTS[side]
  var reach := smoothstep(-.16,-.04,stroke)
  var rake := smoothstep(0.,.075,stroke)
  var lift := .115*_pulse(stroke,-.05,.10,.055)+.087*_pulse(stroke,.11,.06,.072)
  feet[side] = Vector3((.26*reach-.52*rake)*(1.-smoothstep(.08,.19,stroke)),lift,-.18*rake*(1.-smoothstep(.08,.19,stroke)))
 var previous := maxf(0.,age)
 age = time
 for mark in CONTACTS.size():
  if previous<CONTACTS[mark] and time>=CONTACTS[mark] and time-CONTACTS[mark]<.09:
   contact = mark
   if visual.is_visible_in_tree():_disturb_dust(mark)


func _disturb_dust(mark: int) -> void:
 var side := mark%2
 var kick := mark<2
 var point := Vector3((sole.x if kick else .46)*(-1. if side==0 else 1.),
  sole.y+(.05 if kick else .18),sole.z-(.12 if kick else .36))
 puffs[side].position = point
 puffs[side].restart()
 puffs[side].emitting = true
 if mark==4:
  puffs[1].position = Vector3(-point.x,point.y,point.z)
  puffs[1].restart()
  puffs[1].emitting = true
 voice.position = point
 voice.volume_db = -31. if kick else -36.
 voice.pitch_scale = (.77+.09*side) if kick else (1.19+.16*side)
 voice.play()


static func _pulse(time: float, center: float, attack: float, release: float) -> float:
 return smoothstep(center-attack,center,time)*(1.-smoothstep(center,center+release,time))
