extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const Deadwood = preload("res://scripts/woodland_deadwood.gd")
const FernMoss = preload("res://scripts/woodland_fern_moss.gd")
const Spruce = preload("res://scripts/woodland_black_spruce.gd")
const START := Vector2(16.55,-43.13)
const END := Vector2(18.05,-42.86)
const SEED := 50719
const NURSERY := [Vector3(.172,.10,.87),Vector3(.341,-.15,.94),Vector3(.502,.14,1.10),
 Vector3(.661,-.19,.83),Vector3(.799,.16,.91)]

static func add_to(habitat: Node3D, terrain_at: Callable, batch_at: Callable, bark: Material, layer: int) -> void:
 var foot: Transform3D = terrain_at.call(START)
 var crown: Transform3D = terrain_at.call(END)
 var base := foot.origin+Vector3.UP*.102
 var end := crown.origin+Vector3.UP*.036
 var profile := Vector4(base.distance_to(end),.139,.079,.89)
 var log_skin := Spruce.bark_material(bark)
 if log_skin is ShaderMaterial:
  log_skin.set_shader_parameter("tube_uv",false)
  log_skin.set_shader_parameter("bark_photo_strength",.62)
 var log := Deadwood.add_piece(habitat,"BogMarginDeadfall",base,end,profile,SEED,.43,log_skin,layer)
 log.create_convex_collision()
 if log_skin is ShaderMaterial:
  log.set_instance_shader_parameter("graded_waterline",Vector4(habitat.global_position.y,
   habitat.global_position.z+START.y,0.0,profile.x))
 var up := log.basis.inverse()*Vector3.UP
 var top := atan2(up.x,up.z)
 _peeling_bark(log,profile,top,layer)
 _bark_litter(habitat,terrain_at,layer)
 _fern_moss(habitat,log,profile,top,terrain_at,batch_at,layer)
 _seedlings(habitat,log,profile,top,terrain_at,batch_at,layer)

static func _peeling_bark(log: MeshInstance3D, profile: Vector4, top: float, layer: int) -> void:
 var surface := Forms.start()
 var rng := RandomNumberGenerator.new()
 rng.seed = SEED+53239
 for flake in 18:
  var along := .066+.047*flake+rng.randf_range(-.023,.024)
  var side := -1.0 if flake%2==0 else 1.0
  var bearing := top+side*rng.randf_range(.41,1.32)
  var span := rng.randf_range(.046,.108)/profile.x
  var width := rng.randf_range(.086,.183)
  var height := rng.randf_range(.0046,.0124)
  var color := Color("#625045").lerp(Color("#836959"),rng.randf_range(.05,.81))
  var previous := PackedVector3Array()
  for row in 6:
   var t := float(row)/5.0
   var edge := width*sin(PI*lerpf(.07,.94,t))*(.87+.13*sin(3.87*row+flake))
   var axis := bearing+side*.071*sin(t*PI)+side*t*.076
   var section := PackedVector3Array()
   for across: float in [-1.0,0.0,1.0]:
    var joint := Deadwood.bark_contact(profile,SEED,along+span*(t-.50),axis+across*edge)
    var curl := height*pow(t,1.65)*(1.0+.44*across*side)
    section.append(joint.origin+joint.basis.y*(.0009+curl+.0018*(1.0-absf(across))*sin(t*PI)))
   if row>0:
    for band in 2:
     var tint := color.lightened(.073*sin(t*3.0+band+flake)-.048*band)
     Forms.triangle(surface,previous[band],section[band+1],section[band],tint)
     Forms.triangle(surface,previous[band],previous[band+1],section[band+1],tint)
   previous = section
 var flakes := MeshInstance3D.new()
 flakes.name = "PeelingBark"
 flakes.mesh = Forms.finish(surface)
 flakes.material_override = _organic_skin()
 flakes.layers |= layer
 flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 log.add_child(flakes)

static func _bark_litter(habitat: Node3D, terrain_at: Callable, layer: int) -> void:
 var surface := Forms.start()
 var rng := RandomNumberGenerator.new()
 rng.seed = SEED+6152
 var side := START.direction_to(END).orthogonal()
 var pieces := 0
 for index in 29:
  var along := rng.randf_range(.06,.98)
  var offset := rng.randf_range(.125,.276)*(1.0 if index%4==0 else -1.0)
  var spot := START.lerp(END,along)+side*offset
  var ground: Transform3D = terrain_at.call(spot)
  if ground.origin.y<.010 or ground.basis.y.y<.80:
   continue
  var span := rng.randf_range(.012,.036)
  var angle := rng.randf_range(0,TAU)
  var color := Color("#584133").lerp(Color("#9c7d5f"),rng.randf_range(.17,.63))
  var corners := PackedVector3Array()
  for corner in 5:
   var arc := float(corner)*TAU/5
   var shift := Vector2(cos(arc)*span,sin(arc)*span*.54).rotated(angle)
   var seat: Transform3D = terrain_at.call(spot+shift)
   corners.append(seat.origin+Vector3.UP*rng.randf_range(.0015,.0042))
  var bent := ground.origin+Vector3.UP*rng.randf_range(.0044,.0081)
  for corner in corners.size():
   Forms.triangle(surface,bent,corners[corner],corners[(corner+1)%corners.size()],color)
  pieces += 1
 if pieces==0:
  return
 var litter := MeshInstance3D.new()
 litter.name = "NurseLogBarkLitter"
 litter.mesh = Forms.finish(surface)
 litter.material_override = _organic_skin()
 litter.layers |= layer
 litter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 litter.visibility_range_end = 10.0
 habitat.add_child(litter)

static func _fern_moss(habitat: Node3D, log: MeshInstance3D, profile: Vector4, top: float,
 terrain_at: Callable, batch_at: Callable, layer: int) -> void:
 var rng := RandomNumberGenerator.new()
 rng.seed = SEED+15213
 var patches: Array[Array] = [[],[]]
 for index in 31:
  var along := .10+.026*index+rng.randf_range(-.012,.012)
  var angle := top+.49*sin(index*2.396)+rng.randf_range(-.26,.29)
  var seat := log.transform*Deadwood.bark_contact(profile,SEED,along,angle)
  if not _above_peat(seat.origin,terrain_at):
   continue
  var turn := Basis(Vector3.UP,rng.randf_range(0,TAU))
  var scale := Vector3(1.0,.87,1.0)*rng.randf_range(.53,.82)
  var pose := Transform3D(seat.basis*turn.scaled_local(scale),seat.origin-seat.basis.y*.0014)
  patches[index%patches.size()].append(pose)
 var skin := _organic_skin()
 skin.albedo_color = Color(.81,.80,.69)
 for index in patches.size():
  var label := StringName("DeadfallFernMoss_%02d"%index)
  var mat: MultiMeshInstance3D = batch_at.call(habitat,label,FernMoss.mat(index*2,skin),
   patches[index],FernMoss.SPECIES)
  if mat:
   mat.layers |= layer
   mat.visibility_range_end = 14.0
   mat.visibility_range_end_margin = 1.6

static func _seedlings(habitat: Node3D, log: MeshInstance3D, profile: Vector4, top: float,
 terrain_at: Callable, batch_at: Callable, layer: int) -> void:
 var poses: Array[Array] = [[],[]]
 var roots := Forms.start()
 for index in NURSERY.size():
  var mark: Vector3 = NURSERY[index]
  var angle := top+mark.y
  var seat := Deadwood.bark_contact(profile,SEED,mark.x,angle)
  var point := log.transform*seat.origin
  if not _above_peat(point,terrain_at):
   continue
  var turn := Basis(Vector3.UP,mark.x*TAU).scaled_local(Vector3.ONE*mark.z)
  poses[index%poses.size()].append(Transform3D(turn,point+Vector3.UP*.004))
  for side: float in [-1.0,1.0]:
   var elbow := Deadwood.bark_contact(profile,SEED,mark.x+side*.015,angle+side*.16)
   var end := Deadwood.bark_contact(profile,SEED,mark.x+side*.031,angle+side*.33)
   Forms.tube(roots,[seat.origin+seat.basis.y*.004,elbow.origin+elbow.basis.y*.0026,end.origin],
    [.00143,.00081,.00026],Color("#74513d"),4,1.0,.08)
 if poses[0].is_empty() and poses[1].is_empty():
  return
 var root_mesh := MeshInstance3D.new()
 root_mesh.name = "NurseSpruceRoots"
 root_mesh.mesh = Forms.finish(roots)
 root_mesh.material_override = _organic_skin()
 root_mesh.layers |= layer
 log.add_child(root_mesh)
 for index in poses.size():
  var label := StringName("NurseLogBlackSpruce_%02d"%index)
  var stand: MultiMeshInstance3D = batch_at.call(habitat,label,Spruce.seedling(index==1),poses[index],Spruce.SPECIES)
  if stand:
   stand.layers |= layer
   stand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

static func _above_peat(point: Vector3, terrain_at: Callable) -> bool:
 var bed: Transform3D = terrain_at.call(Vector2(point.x,point.z))
 return point.y>.021 and point.y>bed.origin.y+.017

static func _organic_skin() -> StandardMaterial3D:
 var skin := StandardMaterial3D.new()
 skin.vertex_color_use_as_albedo = true
 skin.vertex_color_is_srgb = true
 skin.cull_mode = BaseMaterial3D.CULL_DISABLED
 skin.roughness = .91
 return skin
