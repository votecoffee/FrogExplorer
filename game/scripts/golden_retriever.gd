extends "res://scripts/woodland_animal_rig.gd"

const COAT = preload("res://assets/woodland/golden_retriever.glb")
const COAT_SURFACE = preload("res://shaders/golden_retriever_coat.gdshader")
const FaceSeams := preload("res://scripts/retriever_face_seams.gd")
const FootAudio := preload("res://scripts/playable_grazer.gd")
const CALL_DURATION := .45
const BISCUIT_DURATION := .90
const BISCUIT_CENTER := Vector3(0,.022,0)
# Front lip of the scanned muzzle in the skull's bind frame.
const BISCUIT_MOUTH := Vector3(-.012,.009,-.247)
const SNIFF_DURATION := 1.88
const SNIFF_RECOVERY := .29
const SNIFF_NOSE := Vector3(-.013,.032,-.254)
const SNIFF_BEATS := [.43,.62,.81,1.17,1.36]
const SNIFF_SOUND := preload("res://assets/audio/retriever_sniff.tres")
const PLAY_DURATION := .90
const BOW_RECOVERY := .24
const SIT_DURATION := 1.75
const DOWN_DURATION := 4.55
const DOWN_RECOVERY := 1.02
const DOWN_HOLD := DOWN_DURATION-2.35
const CHIN_LIFT := .38
# Low point of the scanned jaw in the forward-facing skull frame.
const REST_CHIN := Vector3(.007,-.052,-.174)
const CHIN_CLEARANCE := .011
const SCRATCH_DURATION := 2.78
const SCRATCH_RECOVERY := .68
const SCRATCH_FIRST := .40
const SCRATCH_INTERVAL := .17
const SCRATCH_COUNT := 5
const SCRATCH_SOUND := preload("res://assets/audio/retriever_scratch.tres")
const DRINK_DURATION := 2.78
const DRINK_RECOVERY := .43
const DRINK_REACH := .500
const LAP_RATE := 4.35
const SHAKE_DURATION := .72
const SHAKE_THROWS := [.105,.221,.335,.450]
const SHAKE_SOUND := preload("res://assets/audio/retriever_shake.tres")
const PANT_SOUND := preload("res://assets/audio/retriever_pant.tres")
const YAWN_SOUND := preload("res://assets/audio/retriever_yawn.tres")
const YAWN_DELAY := 11.8
const YAWN_DURATION := 1.60
const YAWN_BREATH_AT := .22
const YAWN_CHEST_RISE := .014
const PADDLE_WASH := preload("res://assets/audio/retriever_paddle.tres")
const TREAD_EFFORT := .24
const TREAD_RATE := 1.03
const PADDLE_WASH_PHASE := .22
const BACKWARD_WALK_SPEED := .46
const PAW_HEIGHT := .032
const TOUCHDOWN_POSE := .84
const TAIL_AT := Vector3(0,.536,.350)
const TAIL_LENGTH := .435
const TORSO_AT := Vector3(0,.53,.12)
const LOIN_AT := Vector3(.006,.477,.097)
const PELVIS_AT := Vector3(.013,.463,.286)
const NECK_AT := Vector3(-.012,.514,-.190)
const HEAD_AT := Vector3(-.025,.617,-.268)
const HEAD_FORWARD := Vector3(-.6197,0,-.7848)
# The downloaded dog is looking sideways. Express head motion in a level
# forward frame so a nod doesn't roll the eyes or swing the muzzle sideways.
const SKULL_REST_YAW := .825
# Upper end of each shoulder blade at the withers, above and behind the shoulder joint.
const BLADE_AT := [Vector3(-.068,.579,-.145),Vector3(.080,.581,-.105)]

# Landmarks in the downloaded mesh's normalized bind pose. The four paws have
# slightly different placements in the source stance.
const LANDMARKS := [
 [Vector3(-.093,.446,-.277),Vector3(-.086,.241,-.188),Vector3(-.099,.071,-.185),Vector3(-.105,.032,-.273)],
 [Vector3(.112,.448,-.242),Vector3(.129,.241,-.141),Vector3(.127,.072,-.141),Vector3(.102,.032,-.209)],
 [Vector3(-.098,.465,.304),Vector3(-.089,.272,.248),Vector3(-.113,.126,.333),Vector3(-.116,.032,.288)],
 [Vector3(.118,.480,.349),Vector3(.102,.276,.304),Vector3(.106,.125,.390),Vector3(.119,.032,.362)],
]

enum {
 TORSO, LOIN, PELVIS, NECK, SKULL, JAW, LEFT_EAR, RIGHT_EAR,
 TAIL_BASE, TAIL_LOWER, TAIL_MIDDLE, TAIL_UPPER, TAIL_TIP, LEFT_SCAPULA, RIGHT_SCAPULA, NECK_RUFF
}
const TAIL_LINKS := TAIL_TIP-TAIL_BASE+1

static var skinned_coat: ArrayMesh
static var paw_sample: AudioStreamWAV

var head: Node3D
var neck: Node3D
var ruff_control: Node3D
var jaw: Node3D
var tail: Node3D
var tail_links: Array[Node3D] = []
var tail_tip: Node3D
var body: Node3D
var loin: Node3D
var pelvis: Node3D
var limb_skeleton: Skeleton3D
var coat: MeshInstance3D
var ears: Array[Node3D] = []
var legs: Array[Dictionary] = []
var controls: Array[Node3D] = []
var clock := 0.0
var gait := 0.0
var paddling := 0.0
var fore_float := 0.0
var hind_float := 0.0
var paddle_phase := 0.0
var swim_turn := 0.0
var paddle_voice: AudioStreamPlayer3D
var last_water_phase := 0.0
var trot_blend := 0.0
var backing := 0.0
var departure := 0.0
var last_yaw := NAN
var idle_seconds := 0.0
var sit_blend := 0.0
var bow_phase := 0.0
var down_blend := 0.0
var chin_blend := 0.0
var scratch_blend := 0.0
var scratch_time := 0.0
var scratch_pad := Vector3.INF
var scratch_voice: AudioStreamPlayer3D
var rising := false
var rise_from := 1.0
var first_step := 0.0
var wet := false
var shake_remaining := 0.0
var shake_brace := 0.0
var shake_voice: AudioStreamPlayer3D
var shake_spray: Array[CPUParticles3D] = []
var exertion := 0.0
var pant_phase := 1.0
var pant_voice: AudioStreamPlayer3D
var yawn_voice: AudioStreamPlayer3D
var yawn_elapsed := -1.
var yawn_open := 0.
var yawn_breath := 0.
var tail_lift := 0.0
var biscuit_target := Vector3.INF
var biscuit_taken := false
var sniff_blend := 0.
var sniff_time := 0.
var sniff_voice: AudioStreamPlayer3D
var drink_target := Vector3.INF
var drink_blend := 0.0
var lap_clock := 0.0
var lap_contact := Vector3.INF
var lap_tip := Vector3.INF
var tongue: Array[MeshInstance3D] = []
var bound_sample := 0.
var bound_leading_side := -1.

func build_model() -> void:
 name = "GoldenRetriever"
 limb_skeleton = Skeleton3D.new()
 limb_skeleton.name = "RetrieverSkeleton"
 add_child(limb_skeleton)
 body = _bind_control(self,"Torso",TORSO_AT,-1)
 loin = _bind_control(body,"Lumbar",LOIN_AT-TORSO_AT,TORSO)
 pelvis = _bind_control(loin,"Pelvis",PELVIS_AT-LOIN_AT,LOIN)
 neck = _bind_control(body,"Neck",NECK_AT-TORSO_AT,TORSO)
 head = _bind_control(neck,"Skull",HEAD_AT-NECK_AT,NECK)
 var skull_rest := Basis(Vector3.UP,SKULL_REST_YAW)
 limb_skeleton.set_bone_rest(SKULL,Transform3D(skull_rest,head.position))
 var to_skull := skull_rest.transposed()
 jaw = _bind_control(head,"Mandible",to_skull*(Vector3(-.060,.622,-.314)-HEAD_AT),SKULL)
 ears.append(_bind_control(head,"LeftPinna",to_skull*(Vector3(-.108,.692,-.350)-HEAD_AT),SKULL))
 ears.append(_bind_control(head,"RightPinna",to_skull*(Vector3(.019,.699,-.258)-HEAD_AT),SKULL))
 tail = _bind_control(pelvis,"TailBase",TAIL_AT-PELVIS_AT,PELVIS)
 tail_links.append(tail)
 for label in ["TailLower","TailMiddle","TailUpper","TailTip"]:
  var offset := Vector3.BACK*TAIL_LENGTH/TAIL_LINKS
  tail_links.append(_bind_control(tail_links[-1],label,offset,TAIL_BASE+tail_links.size()-1))
 tail_tip = tail_links[-1]
 _bind_control(body,"LeftScapula",BLADE_AT[0]-TORSO_AT,TORSO)
 _bind_control(body,"RightScapula",BLADE_AT[1]-TORSO_AT,TORSO)
 ruff_control = _bind_control(body,"Ruff",NECK_AT-TORSO_AT,TORSO)
 _build_legs()
 limb_skeleton.reset_bone_poses()
 _build_coat()
 _build_shake_effects()
 pant_voice = AudioStreamPlayer3D.new()
 pant_voice.name = "PantingBreath"
 pant_voice.stream = PANT_SOUND
 pant_voice.max_distance = 6.
 pant_voice.unit_size = 1.05
 pant_voice.position = Vector3(0.,-.022,-.141)
 head.add_child(pant_voice)
 yawn_voice = AudioStreamPlayer3D.new()
 yawn_voice.name = "RestingYawn"
 yawn_voice.stream = YAWN_SOUND
 yawn_voice.position = Vector3(0.,-.027,-.17)
 yawn_voice.max_distance = 4.8
 yawn_voice.unit_size = 1.1
 yawn_voice.volume_db = -9.
 head.add_child(yawn_voice)
 sniff_voice = AudioStreamPlayer3D.new()
 sniff_voice.name = "GroundSniff"
 sniff_voice.stream = SNIFF_SOUND
 sniff_voice.position = SNIFF_NOSE
 sniff_voice.max_distance = 4.
 sniff_voice.unit_size = .85
 head.add_child(sniff_voice)
 paddle_voice = AudioStreamPlayer3D.new()
 paddle_voice.name = "PaddleWash"
 paddle_voice.stream = PADDLE_WASH
 paddle_voice.top_level = true
 paddle_voice.max_distance = 4.5
 paddle_voice.unit_size = .90
 add_child(paddle_voice)
 scratch_voice = AudioStreamPlayer3D.new()
 scratch_voice.name = "CoatScratch"
 scratch_voice.stream = SCRATCH_SOUND
 scratch_voice.top_level = true
 scratch_voice.max_distance = 4.
 scratch_voice.unit_size = .85
 scratch_voice.volume_db = -12.
 add_child(scratch_voice)
 _build_drinking_tongue()
 _pose_head(0.,0.,0.)
 _pose_tail(0.0,0.0,0.0)
 _sync_control_bones()

func _build_drinking_tongue() -> void:
 var mesh := SphereMesh.new()
 mesh.radius = .5
 mesh.height = 1.
 mesh.radial_segments = 12
 mesh.rings = 8
 var material := StandardMaterial3D.new()
 material.albedo_color = Color("#a85e62")
 material.roughness = .44
 for index in 2:
  var segment := MeshInstance3D.new()
  segment.name = "TongueBase" if index==0 else "TongueTip"
  segment.mesh = mesh
  segment.material_override = material
  segment.hide()
  head.add_child(segment)
  tongue.append(segment)

func _build_shake_effects() -> void:
 shake_voice = AudioStreamPlayer3D.new()
 shake_voice.name = "WetCoatShake"
 shake_voice.stream = SHAKE_SOUND
 shake_voice.volume_db = -13.
 shake_voice.unit_size = 1.25
 shake_voice.max_distance = 8.
 body.add_child(shake_voice)
 var drops := SphereMesh.new()
 drops.radius = .0032
 drops.height = .0064
 drops.radial_segments = 6
 drops.rings = 3
 var material := StandardMaterial3D.new()
 material.albedo_color = Color(.71,.88,1.,.67)
 material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 drops.material = material
 for index in SHAKE_THROWS.size():
  var spray := CPUParticles3D.new()
  spray.name = "CoatSpray"
  spray.emitting = false
  spray.one_shot = true
  spray.amount = 25-index*4
  spray.lifetime = .31
  spray.lifetime_randomness = .40
  spray.explosiveness = .83
  spray.mesh = drops
  spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  spray.direction = Vector3(1. if index%2==0 else -1.,.28,.04)
  spray.spread = 28.
  spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
  spray.emission_box_extents = Vector3(.028,.063,.09)
  spray.scale_amount_min = .52
  spray.scale_amount_max = 1.20
  add_child(spray)
  shake_spray.append(spray)

func _bind_control(parent: Node3D, label: String, at: Vector3, parent_index: int) -> Node3D:
 var control := _pivot(parent,at)
 control.name = label
 var index := limb_skeleton.get_bone_count()
 limb_skeleton.add_bone(label)
 limb_skeleton.set_bone_parent(index,parent_index)
 limb_skeleton.set_bone_rest(index,control.transform)
 controls.append(control)
 return control

func _build_legs() -> void:
 if not paw_sample:paw_sample = FootAudio._footfall(false)
 for index in LANDMARKS.size():
  var rest := PackedVector3Array(LANDMARKS[index])
  var rear := index>=2
  var side := -1.0 if index%2==0 else 1.0
  var foot := _pivot(self,rest[3])
  var prefix := "Left" if side<0.0 else "Right"
  foot.name = prefix+("HindFootControl" if rear else "ForeFootControl")
  var footfall := AudioStreamPlayer3D.new()
  footfall.name = "Footfall"
  footfall.stream = paw_sample
  footfall.max_distance = 8.
  footfall.unit_size = 1.4
  footfall.top_level = true
  foot.add_child(footfall)
  var girdle := PELVIS if rear else LEFT_SCAPULA+index
  var upper := rest[1]-rest[0]
  var lower := rest[2]-rest[1]
  var leg := {
   "rear":rear,"side":side,"girdle":girdle,"socket":rest[0]-(PELVIS_AT if rear else BLADE_AT[index]),
   "rest":rest[3],"paw":foot,"contact":Vector3.INF,"normal":Vector3.UP,"stance":true,"last_pad":Vector3.INF,
   "push_off":Vector3.INF,"landing":Vector3.INF,"footfall":footfall,
   "bone":limb_skeleton.get_bone_count(),"ankle_offset":rest[2]-rest[3],
   "bend_normal":upper.cross(lower).normalized(),"lengths":Vector2(upper.length(),lower.length()),
   "bend_axes":[(upper.normalized()+lower.normalized()).normalized(),
    (lower.normalized()+(rest[3]-rest[2]).normalized()).normalized()],
  }
  var labels := ["Femur","Tibia","Hock","HindPaw"] if rear else ["Humerus","Forearm","Carpus","ForePaw"]
  for joint in labels.size():
   limb_skeleton.add_bone(prefix+labels[joint])
   limb_skeleton.set_bone_parent(leg.bone+joint,girdle if joint==0 else leg.bone+joint-1)
  legs.append(leg)
  _set_leg_chain(leg,rest,Basis.IDENTITY,true)

func _build_coat() -> void:
 if skinned_coat==null:
  var source := COAT.instantiate()
  var original := source as MeshInstance3D
  if original==null:
   original = source.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
  var arrays := original.mesh.surface_get_arrays(0)
  FaceSeams.join_edges(arrays)
  var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
  var bones := PackedInt32Array()
  var weights := PackedFloat32Array()
  # Store pigment regions in bind space so they follow the skin through
  # the fold of a leg and the sweep of the plume.
  var regions := PackedVector2Array()
  for index in vertices.size():
   var vertex := vertices[index]
   regions.append(_coat_region(vertex))
   if not _bind_plume(index,arrays,bones,weights):
    _bind_vertex(vertex,bones,weights)
  arrays[Mesh.ARRAY_TEX_UV2] = regions
  arrays[Mesh.ARRAY_BONES] = bones
  arrays[Mesh.ARRAY_WEIGHTS] = weights
  _feather_coat(arrays)
  arrays[Mesh.ARRAY_CUSTOM0] = _restore_ruff(arrays)
  skinned_coat = ArrayMesh.new()
  var flags := (Mesh.ARRAY_CUSTOM_RGB_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
  skinned_coat.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
  skinned_coat.add_blend_shape(&"BiscuitReach")
  skinned_coat.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[_biscuit_reach_shape(arrays)],{},flags)
  var source_material := original.mesh.surface_get_material(0) as StandardMaterial3D
  var material := ShaderMaterial.new()
  material.shader = COAT_SURFACE
  material.set_shader_parameter("coat_map",source_material.albedo_texture)
  material.set_shader_parameter("coat_normal",source_material.normal_texture)
  material.set_shader_parameter("coat_roughness",source_material.roughness)
  skinned_coat.surface_set_material(0,material)
  source.free()
 coat = MeshInstance3D.new()
 coat.name = "SkinnedRetriever"
 coat.mesh = skinned_coat
 coat.extra_cull_margin = .25
 add_child(coat)
 coat.skeleton = coat.get_path_to(limb_skeleton)
 coat.skin = limb_skeleton.create_skin_from_rest_transforms()

# The side of the bent neck can pass through the ruff when the muzzle reaches
# the ground. Open the neck and tuck the ruff where those surfaces meet.
static func _biscuit_reach_shape(arrays: Array) -> Array:
 var shape := []
 shape.resize(Mesh.ARRAY_MAX)
 var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX].duplicate()
 for index in points.size():
  var point := points[index]
  var across := point.x+.006
  var side := 1.-smoothstep(.019,.058,absf(absf(across)-.115))
  var neck := side*(1.-smoothstep(.030,.071,absf(point.y-.576)))*(
   1.-smoothstep(.030,.075,absf(point.z+.246)))
  var ruff := side*(1.-smoothstep(.021,.061,absf(point.y-.468)))*(
   1.-smoothstep(.032,.083,absf(point.z+.349)))
  points[index] = point+Vector3(signf(across)*(.035*neck-.020*ruff),.008*neck,-.015*neck)
 shape[Mesh.ARRAY_VERTEX] = points
 shape[Mesh.ARRAY_NORMAL] = arrays[Mesh.ARRAY_NORMAL]
 shape[Mesh.ARRAY_TANGENT] = arrays[Mesh.ARRAY_TANGENT]
 return shape

# The scan includes the collar in both the neck surface and the texture.
# Fit a narrow oblique band in bind space so the rest of the coat is untouched.
static func _collar_band(point: Vector3) -> float:
 var station := point.y-(.588+.536*point.x+1.403*(point.z+.35))
 return (1.-smoothstep(.046,.094,absf(station)))*smoothstep(-.434,-.405,point.z)*(
  1.-smoothstep(-.245,-.221,point.z))*smoothstep(-.180,-.154,point.x)*(
  1.-smoothstep(.681,.709,point.y))*smoothstep(.446,.473,point.y)

static func _restore_ruff(arrays: Array) -> PackedFloat32Array:
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
 var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
 var patch := PackedFloat32Array()
 # Fit the old collar in bind space and keep its texture mask on the original scan.
 var axis := Vector3(-.536,1.,-1.403).normalized()
 var across := Vector3.RIGHT.slide(axis).normalized()
 var down := axis.cross(across)
 var center := Vector3(-.028,.6067,-.326)
 var coat_radius := [.118,.110,.106,.091,.092,.104,.114,.116,.114,.123,.130,.136]
 for index in vertices.size():
  var point := vertices[index]
  var collar := _collar_band(point)
  # A clean part of the source ruff supplies fur detail where the metal was.
  var uv := Vector2(.592+.34*point.x+.29*(point.z+.33),.466+.43*(point.y-.57)+.29*(point.z+.33))
  patch.append_array([collar,uv.x,uv.y])
  # Ease the crease below the collar into the front of the chest. The
  # parabolic cross-section rolls into the shoulders and fades before the legs.
  var width := point.x+.031
  var chest := .79*(1.-smoothstep(.019,.084,absf(point.y-.411)))*(
   smoothstep(.285,.338,-point.z)*(1.-smoothstep(.079,.152,absf(width))))
  if collar<=0. and chest<=0.:continue
  var normal := normals[index]
  if chest>0.:
   var depth := -.392-.69*(point.y-.411)+1.91*width*width
   point.z += clampf(depth-point.z,-.049,.045)*chest
   var chest_normal := Vector3(3.82*width,-.69,-1.).normalized()
   normal = normal.lerp(chest_normal,.72*chest).normalized()
  if collar>0.:
   var radial := (point-center).slide(axis)
   var around := atan2(radial.dot(down),radial.dot(across))
   var station := fposmod((around+PI)*coat_radius.size()/TAU,coat_radius.size())
   var sample := floori(station)
   var radius := lerpf(coat_radius[sample],coat_radius[(sample+1)%coat_radius.size()],station-sample)
   var direction := radial.normalized()
   var offset := clampf(radius-radial.length(),-.021,.021)
   point += direction*offset*.84*collar
   normal = normal.lerp(direction,.68*collar).normalized()
  vertices[index] = point
  normals[index] = normal
  var t := index*4
  var tangent := Vector3(tangents[t],tangents[t+1],tangents[t+2]).slide(normal).normalized()
  for component in 3:tangents[t+component] = tangent[component]
 arrays[Mesh.ARRAY_VERTEX] = vertices
 arrays[Mesh.ARRAY_NORMAL] = normals
 arrays[Mesh.ARRAY_TANGENT] = tangents
 return patch

# Grow tapered locks from the imported coat. Each root shares the source
# vertex's texture sample and bind weights, including on the moving legs.
static func _feather_coat(arrays: Array) -> void:
 var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
 var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
 var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
 var regions: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
 var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
 var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
 var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
 var rng := RandomNumberGenerator.new()
 rng.seed = 54119
 for i in points.size():
  var p := points[i]
  var n := normals[i]
  var flow := Vector3(0,-1.,.68)
  var length := 0.
  var plume := p.z>.46 and p.y>.418
  if plume:
   # The long hairs hang below the tail and shorten toward the point.
   var fringe := 1.-smoothstep(.49,.56,p.y)
   flow.z = 2.35
   length = (.021+.027*fringe)*(1.-.30*smoothstep(.63,.79,p.z))
  elif p.y>.106 and p.y<.55:
   var outer := smoothstep(.032,.10,absf(p.x))
   if p.z<-.079:
    var chest := smoothstep(.27,.40,-p.z)
    var leg := outer*smoothstep(-.51,.39,n.z)
    flow.z = lerpf(.86,.13,chest)
    length = (.021+.018*leg-.007*chest)*smoothstep(.106,.23,p.y)
    length *= (1.-smoothstep(.445,.55,p.y))*maxf(outer,chest)
   elif p.z<.38:
    var skirt := (1.-smoothstep(.29,.428,p.y))*smoothstep(.17,.26,p.y)
    length = .020*skirt*maxf(outer,-n.y)
  if length<.009 or rng.randf()>(.66 if plume else .39):continue
  length *= rng.randf_range(.54,1.08)
  flow.x = rng.randf_range(-.23,.23)
  flow.z += rng.randf_range(-.26,.26)
  var sweep := (flow-.79*n*flow.dot(n)).normalized()
  var across := sweep.cross(n).normalized()*length*rng.randf_range(.032,.066)
  var root := p-n*.0015
  var crest := root+(sweep*.43+n*.11)*length
  var tip := root+(sweep+n*rng.randf_range(.13,.29))*length
  if plume:
   # Trim the bottom of the brush to a soft taper toward the tip.
   tip.y = maxf(tip.y,.404+.092*smoothstep(.53,.815,tip.z))
  var start := points.size()
  points.append_array([root+across*.64,root-across*.64,crest+across,crest-across,tip])
  var tangent := tangents.slice(i*4,i*4+4)
  var joints := bones.slice(i*8,i*8+8)
  var influence := weights.slice(i*8,i*8+8)
  for j in 5:
   normals.append(n)
   tangents.append_array(tangent)
   bones.append_array(joints)
   weights.append_array(influence)
   uv.append(uv[i])
   regions.append(regions[i])
  for k in [0,1,2,1,3,2,2,3,4]:indices.append(start+k)
 arrays[Mesh.ARRAY_VERTEX] = points
 arrays[Mesh.ARRAY_NORMAL] = normals
 arrays[Mesh.ARRAY_TANGENT] = tangents
 arrays[Mesh.ARRAY_TEX_UV] = uv
 arrays[Mesh.ARRAY_TEX_UV2] = regions
 arrays[Mesh.ARRAY_BONES] = bones
 arrays[Mesh.ARRAY_WEIGHTS] = weights
 arrays[Mesh.ARRAY_INDEX] = indices

static func _coat_region(point: Vector3) -> Vector2:
 var ruff := smoothstep(.12,.29,-point.z)*(1.-smoothstep(.41,.57,point.y))
 var skirts := 1.-smoothstep(.22,.46,point.y)
 var plume := smoothstep(.35,.48,point.z)*smoothstep(.46,.64,point.y)
 var local := Basis(Vector3.UP,-SKULL_REST_YAW)*(point-HEAD_AT)
 var ear := smoothstep(.06,.117,absf(local.x))*(1.-smoothstep(.055,.148,-local.z))
 ear *= smoothstep(.535,.615,point.y)*(1.-smoothstep(.67,.775,point.y))*smoothstep(.14,.28,-point.z)
 return Vector2(maxf(ruff,maxf(skirts,plume)),ear)

func _bind_plume(index: int, arrays: Array, bones: PackedInt32Array, weights: PackedFloat32Array) -> bool:
 # The source tail curls up and forward in a near semicircle. Unwrap it
 # once in bind space, retaining the original UVs and individual locks.
 var point: Vector3 = arrays[Mesh.ARRAY_VERTEX][index]
 var mass := smoothstep(.359,.455,point.z+maxf(point.y-.59,0.)*.71)*smoothstep(.453,.567,point.y)
 mass = maxf(mass,smoothstep(.624,.694,point.y)*smoothstep(.285,.324,point.z))
 if mass<=0.:return false
 var radial := Vector2(point.z-.329,point.y-.642)
 var angle := radial.angle()
 var along := clampf((angle+1.30)/2.87,0.,1.)
 var center := lerpf(-.072,-.012,smoothstep(.55,.96,along))
 var width := .63-.17*smoothstep(.68,1.,along)
 var upper := lerpf(.090,.116,smoothstep(.05,.53,along))
 var ribbon := Vector3((point.x-center)*width,upper-radial.length(),along*TAIL_LENGTH)
 var straight := TAIL_AT+ribbon
 arrays[Mesh.ARRAY_VERTEX][index] = point.lerp(straight,mass)
 # Keep the tangent-space normal map aligned with the opened curl.
 var frame := Basis(Vector3.RIGHT,(PI*.5+angle)*mass)
 arrays[Mesh.ARRAY_NORMAL][index] = frame*arrays[Mesh.ARRAY_NORMAL][index]
 var j := index*4
 var tangent := frame*Vector3(arrays[Mesh.ARRAY_TANGENT][j],arrays[Mesh.ARRAY_TANGENT][j+1],arrays[Mesh.ARRAY_TANGENT][j+2])
 for axis in 3:arrays[Mesh.ARRAY_TANGENT][j+axis] = tangent[axis]
 var station := along*TAIL_LINKS
 var joint := mini(floori(station),TAIL_LINKS-2)
 var blend := smoothstep(0.,1.,station-joint)
 bones.append_array([PELVIS,TAIL_BASE+joint,TAIL_BASE+joint+1,0,0,0,0,0])
 weights.append_array([1.-mass,mass*(1.-blend),mass*blend,0.,0.,0.,0.,0.])
 return true

func _bind_vertex(point: Vector3, bones: PackedInt32Array, weights: PackedFloat32Array) -> void:
 var height := point.y
 var depth := point.z
 var torso_station := smoothstep(0.0,.154,depth)+smoothstep(.163,.330,depth)
 var torso_joint := mini(floori(torso_station),1)
 var torso_blend := torso_station-torso_joint
 # Only the front of the head should turn with the muzzle. The source
 # pose brings the right shoulder up behind the ear in the same depth band.
 var from_head := point-HEAD_AT
 var muzzle := from_head.dot(HEAD_FORWARD)
 var skull := smoothstep(.0,.078,height-.553+.31*maxf(muzzle,0.0))*smoothstep(.14,.275,-depth)
 skull *= smoothstep(-.128,.012,muzzle+.36*maxf(height-.636,0.))
 var limb := (2 if depth>.037 else 0)+(1 if point.x>0.0 else 0)
 var fore := limb<2
 var side_reach := smoothstep(.016,.105,absf(point.x))
 if fore:
  # The inside of each forearm lies close to the midline. Keep its
  # feathering on the elbow when the chest turns up between the legs.
  side_reach = lerpf(smoothstep(.012,.054,absf(point.x)),side_reach,smoothstep(.22,.36,height))
 var end_reach := smoothstep(.043,.147,absf(depth-.037))
 var limb_mass := ((1.0-smoothstep(.25,.494 if fore else .529,height))*
  maxf(side_reach,1.0-smoothstep(.170,.270,height))*end_reach)
 var rest: Array = LANDMARKS[limb]
 var elbow_station: float = (point-rest[1]).dot(legs[limb].bend_axes[0])
 var wrist_station: float = (point-rest[2]).dot(legs[limb].bend_axes[1])
 var station := smoothstep(-.055,.055,elbow_station)+smoothstep(-.032,.034,wrist_station)
 station += 1.0-smoothstep(.018,.057,height)
 var joint := mini(floori(station),2)
 var blend := station-joint
 var first: int = legs[limb].bone+joint
 var upper := 1.0-limb_mass
 if not fore or depth>0.:
  bones.append_array([torso_joint,torso_joint+1,first,first+1,0,0,0,0])
  weights.append_array([upper*(1.0-torso_blend),upper*torso_blend,limb_mass*(1.0-blend),limb_mass*blend,0.,0.,0.,0.])
  return

 # The throat and the shoulder overlap in the scan. Keep their influences
 # continuous across that junction as the neck extends away from the chest.
 var shoulder_z := lerpf(rest[0].z,BLADE_AT[limb].z,smoothstep(.43,.59,height))
 var blade := .79*smoothstep(.34,.46,height)*(1.0-smoothstep(.548,.625,height))*(
  smoothstep(.045,.126,absf(point.x))*(1.0-smoothstep(.046,.138,absf(depth-shoulder_z))))
 var face := upper*skull
 var shoulder := (upper-face)*blade
 var ruff := upper-face-shoulder
 var cervical := smoothstep(.405,.615,height)*smoothstep(.125,.285,-depth)
 var lateral := from_head.dot(Vector3(-HEAD_FORWARD.z,0,HEAD_FORWARD.x))
 var jaw_mass := smoothstep(.064,.161,muzzle)*(1.0-smoothstep(.619,.655,height))*smoothstep(.559,.605,height)
 var ear_mass := (smoothstep(.063,.115,absf(lateral))*(1.0-smoothstep(.018,.107,muzzle))*
  smoothstep(.557,.615,height)*(1.0-smoothstep(.678,.750,height)))
 var accent := JAW if jaw_mass>=ear_mass else LEFT_EAR if lateral<0.0 else RIGHT_EAR
 var detail := face*maxf(jaw_mass,ear_mass)
 var nape := (1.-smoothstep(-.075,.017,muzzle))*smoothstep(.475,.562,height)
 bones.append_array([TORSO,LEFT_SCAPULA+limb,NECK,SKULL,accent,first,first+1,NECK_RUFF])
 weights.append_array([ruff*(1.-cervical),shoulder,ruff*cervical*(1.-nape),face-detail,detail,
  limb_mass*(1.-blend),limb_mass*blend,ruff*cervical*nape])


func update_water_support(delta: float, swimming: bool) -> void:
 # The chest leaves the bottom before the hips. On the way out the
 # forelegs take weight while the rear legs finish their strokes.
 fore_float = move_toward(fore_float,float(swimming),delta*(5.3 if swimming else 4.6))
 hind_float = move_toward(hind_float,fore_float,delta*(3.65 if swimming else 3.0))


func float_weight() -> float:
 return smoothstep(0.,1.,.57*fore_float+.43*hind_float)


func pose(delta: float, movement: Vector3, swimming: bool, jumping: bool,
          action: String, remaining: float, swim_pose: Vector3, floor_probe := Callable(),
          jump_sample := 0.0, dry_ground := true, wading := 0.0) -> void:
 lap_contact = Vector3.INF
 lap_tip = Vector3.INF
 for segment in tongue:segment.hide()
 clock = fmod(clock+delta,TAU*10.0)
 var active := swim_pose.y if swimming else smoothstep(.44,.88,Vector2(movement.x,movement.z).length())
 exertion = move_toward(exertion,active,delta*(.44 if active>exertion else .115))
 var facing := global_basis.orthonormalized()
 var yaw := atan2(facing.z.x,facing.z.z)
 var turn_rate := clampf(angle_difference(last_yaw,yaw)/delta,-4.0,4.0) if delta>0.0 and is_finite(last_yaw) else 0.0
 last_yaw = yaw
 var afloat := float_weight()
 var head_float := smoothstep(0.,1.,fore_float)
 swim_turn = move_toward(swim_turn,clampf(turn_rate/2.75,-1.,1.) if swimming else 0.,delta*4.)
 var drive := maxf(swim_pose.y,.44*absf(swim_turn)) if swimming else 0.
 paddling = move_toward(paddling,drive,delta*(5.0 if swimming else 2.8))
 var paddle_advance := 0.0
 if swimming:
  paddle_advance = swim_pose.x-last_water_phase
  if paddle_advance<0.:paddle_advance=swim_pose.x
  paddle_phase = fposmod(paddle_phase+paddle_advance,1.)
  last_water_phase = swim_pose.x
 elif afloat>0.:
  paddle_phase = fposmod(paddle_phase+delta*2.3*paddling,1.)
 if swimming or jumping or jump_sample>0.0:
  bow_phase = 0.
  down_blend = 0.
  chin_blend = 0.
  drink_blend = 0.
  lap_clock = 0.
  scratch_blend = 0.
  scratch_time = 0.
  sniff_blend = 0.
  sniff_time = 0.
  sniff_voice.stop()
  _stop_yawn()
  yawn_open = 0.
  yawn_breath = 0.
 if swimming:
  wet = true
 if not swimming and (jump_sample>0.0 or (jumping and afloat<=0.)):
  idle_seconds = 0.0
  sit_blend = 0.0
  rising = false
  first_step = 0.0
  _stop_shake()
  _stop_pant()
  shake_brace = 0.0
  backing = 0.
  var fall_pose := lerpf(.56,.82,smoothstep(0.0,2.5,-movement.y))
  coat.set_blend_shape_value(0,0.)
  _pose_bound(jump_sample if jump_sample>0.0 else fall_pose,jumping,dry_ground,floor_probe)
  return
 bound_sample = 0.
 var horizontal := Vector3(movement.x,0.0,movement.z)
 # The distance covered by the feet includes the rise along the bank.
 var travel := horizontal
 travel.y = -horizontal.dot(facing.y)/maxf(.65,facing.y.y)
 var local_velocity := facing.transposed()*travel/maxf(scale.x,.001)
 local_velocity.y = 0.0
 var step_speed := maxf(local_velocity.length(),absf(turn_rate)*.26)
 var stride := smoothstep(.035,.95,step_speed)
 # A bark from a sit uses the chest and jaw. A step, bow or sniff still
 # releases the pose. The pilot clears idle_seconds on a movement request.
 var seated_call := action=="Wildlife_Call" and idle_seconds>5.5
 var settled := dry_ground and hind_float<=.01 and not swimming and step_speed<.065 and (remaining<=0.0 or seated_call)
 var prior_idle := idle_seconds
 idle_seconds = idle_seconds+delta if settled else 0.0
 if not settled and shake_remaining>0.:
  _stop_shake()
 if settled and wet and shake_remaining<=0. and idle_seconds>.20:
  if not floor_probe.is_valid() or legs.all(func(leg):return leg.stance and leg.contact.is_finite()):
   shake_remaining = SHAKE_DURATION
   shake_voice.play()
 var prior_shake := SHAKE_DURATION-shake_remaining
 shake_remaining = maxf(0.0,shake_remaining-delta)
 var shake_age := SHAKE_DURATION-shake_remaining
 # An interrupted first twist leaves enough water for another shake at rest.
 if prior_shake<SHAKE_DURATION and shake_age>=SHAKE_THROWS[2]:wet = false
 var brace_for_shake := smoothstep(.035,.20,idle_seconds) if settled and wet else 0.
 if shake_remaining>0.:brace_for_shake = 1.-smoothstep(.47,SHAKE_DURATION,shake_age)
 shake_brace = move_toward(shake_brace,brace_for_shake,delta*9.)
 var requested_sit := action=="Wildlife_Sit" and remaining>.28 and dry_ground and not swimming and step_speed<.065
 var scratching := action=="Wildlife_Scratch" and remaining>SCRATCH_RECOVERY and dry_ground and not swimming and step_speed<.065
 var prior_scratch := scratch_time
 if scratching and sit_blend>.93:
  if scratch_blend<=0.:scratch_pad = legs[2].paw.global_position
  scratch_time += delta
 scratch_blend = move_toward(scratch_blend,float(scratching and sit_blend>.93),delta/(.37 if scratching else .30))
 if scratch_blend<=0.:scratch_time=0.
 var sitting := idle_seconds>5.5 or requested_sit or scratching or scratch_blend>0.
 if not sitting and not rising and sit_blend>0. and not swimming:
  # Changing direction mid-sit can catch a hind foot in the air. Start
  # the return from the actual pads, including the unfinished step.
  rise_from = sit_blend
  for leg in legs:
   leg.seated_pad = leg.paw.global_position
   leg.lifted = not leg.stance
  rising = true
 var rise_rate := 2.10*clampf(rise_from/.74,.12,1.)
 sit_blend = move_toward(sit_blend,float(sitting),delta*(1.27 if sitting else rise_rate))
 if sit_blend<=0. or swimming:rising=false
 first_step = 1. if rising else move_toward(first_step,0.,delta*10.)
 if swimming:first_step = 0.
 var lowering := action=="Wildlife_Down" and remaining>DOWN_RECOVERY and dry_ground and not swimming and (
  step_speed<.065 and sit_blend<=0. and bow_phase<=0.)
 var prior_down := down_blend
 var lowers_chin := lowering and down_blend>=1. and remaining<DOWN_DURATION-1.28 and exertion<.22
 if lowering or chin_blend<=0. or not dry_ground:
  down_blend = move_toward(down_blend,float(lowering),delta/(.86 if lowering else DOWN_RECOVERY-CHIN_LIFT))
 chin_blend = move_toward(chin_blend,float(lowers_chin),delta/(.74 if lowers_chin else CHIN_LIFT))
 var chin_rest := smoothstep(0.,1.,chin_blend)
 if prior_down<=0. and down_blend>0.:
  for leg in legs:
   leg.down_pad = leg.paw.global_position
 var chest_down := smoothstep(.20,.95,down_blend)
 var hips_down := smoothstep(.35,1.,down_blend)
 var drinking := action=="Wildlife_Drink" and remaining>DRINK_RECOVERY and drink_target.is_finite() and (
  not swimming and afloat<.015 and step_speed<.075 and sit_blend<=0. and down_blend<=0.)
 drink_blend = move_toward(drink_blend,float(drinking),delta/(.48 if drinking else DRINK_RECOVERY))
 var reach_water := smoothstep(0.,1.,drink_blend)
 var sniffing := action=="Wildlife_Sniff" and remaining>SNIFF_RECOVERY and dry_ground and (
  not swimming and afloat<.015 and step_speed<.075 and sit_blend<=0. and down_blend<=0.)
 sniff_blend = move_toward(sniff_blend,float(sniffing),delta/(.39 if sniffing else SNIFF_RECOVERY))
 var sniff := smoothstep(0.,1.,sniff_blend)
 var sit := smoothstep(.04,.98,sit_blend)
 var brace := sin(sit*PI)
 # Lead with the muzzle and shoulders, then extend the hips.
 var lean := rise_from*sin(PI*smoothstep(.22,1.,sit_blend/rise_from)) if rising else 0.
 var reverse_share := smoothstep(.35,.90,local_velocity.z/maxf(step_speed,.001))
 var reverse_pose := reverse_share*smoothstep(.048,.36,local_velocity.z) if dry_ground and not swimming else 0.
 backing = move_toward(backing,reverse_pose,delta*5.2)
 var previous_trot := trot_blend
 var trotting := smoothstep(.43,.86,horizontal.length())*(1.-reverse_share)
 trot_blend = move_toward(trot_blend,trotting,delta*3.0)
 # A short first step unloads the paws under the standing dog. Open
 # the stride as the hind feet start following the forefeet's tracks.
 var forward := smoothstep(.20,.90,-local_velocity.z/maxf(step_speed,.001))
 var extension := trot_blend*forward
 departure = 0. if step_speed<.025 else minf(1.,departure+step_speed*delta/.29)
 var cycle_length := lerpf(lerpf(.42,.57,trot_blend)+.27*extension,.32,backing)
 cycle_length *= lerpf(.51,1.,smoothstep(0.,1.,departure))*(1.-.24*wading*(1.-afloat))
 if rising:
  # The second hind paw lands as the rise ends. Join the walk in its
  # support phase, independent of which paw finished the previous walk.
  gait = .5*TAU
 elif afloat<1.:
  # Share the phase shift between both pairs instead of making
  # the forelegs wait out the whole transition under load.
  var advance := step_speed*delta/cycle_length+.10*maxf(0.,trot_blend-previous_trot)
  # During braking the growing support phase must not run backward
  # over a hind paw that's already in the air.
  if step_speed>=.025:advance += .12*maxf(0.,previous_trot-trot_blend)
  gait = fposmod(gait+TAU*advance*(1.-afloat),TAU)
 var bark := 0.0
 var search := 0.0
 var bite := 0.
 var aiming_biscuit := action=="Wildlife_Biscuit" and remaining>0. and biscuit_target.is_finite() and not swimming
 if action!="Wildlife_Biscuit" or remaining<=0.:
  biscuit_target = Vector3.INF
  biscuit_taken = false
 # Let the hind legs finish standing before dropping the forequarters.
 # The pads reach the ground before the chest and leave after it lifts.
 var playing := action=="Wildlife_Play" and step_speed<.065 and not swimming and not rising
 var depth := clampf(remaining/BOW_RECOVERY,0.,1.) if playing else 0.
 bow_phase = move_toward(bow_phase,depth,delta/(.28 if depth>bow_phase else BOW_RECOVERY))
 var bow := smoothstep(.10,1.,bow_phase)
 if remaining>0.0:
  match action:
   "Wildlife_Call":
    var elapsed := CALL_DURATION-remaining
    # The bark peaks near the start of the clip and tapers for 240 ms.
    bark = smoothstep(0.0,.022,elapsed)*(1.0-smoothstep(.055,.24,elapsed))
   "Wildlife_Biscuit":
    search = 1.-clampf(remaining/BISCUIT_DURATION,0.,1.)
    bite = smoothstep(.0,.43,search)*(1.-smoothstep(.55,1.,search))
 # The chest rises during the intake and the jaw eases open on the release.
 var breath_allowed := not swimming and head_float<.03 and shake_remaining<=0. and bow<.08 and chin_rest<.78 and (
  remaining<=0. or action in ["Wildlife_Sit","Wildlife_Down"])
 var yawn_ready := settled and remaining<=0. and sit_blend>=.98 and shake_remaining<=0. and exertion<.14
 _update_yawn(delta,yawn_ready,prior_idle)
 var yawn := yawn_open if remaining<=0. else 0.
 var pant := _update_pant(delta,breath_allowed and yawn_elapsed<0. and yawn<.01)
 var intake := smoothstep(0.,.41,pant_phase)*(1.-smoothstep(.43,.97,pant_phase))
 var breath := (intake-.33)*pant
 var listen := fposmod(idle_seconds,11.0)
 var attend := smoothstep(1.6,2.1,listen)*(1.0-smoothstep(3.1,3.9,listen))
 attend -= .8*smoothstep(6.8,7.5,listen)*(1.0-smoothstep(8.8,9.6,listen))
 var swim_angle := paddle_phase*TAU
 body.position = TORSO_AT+Vector3.UP*(.004*sin(clock*5.0)*(1.0-stride))
 body.position += Vector3(0,-.070,-.048)*sniff
 # Keep the limbs flexed enough to absorb the roll without pulling the pads up.
 body.position.y -= .040*shake_brace
 # Pitch around the hips, keeping the pelvis over the two supporting pads.
 body.position += Vector3(0,-.087,-.061)*bow
 # Each diagonal yields under the load, then pushes up into the handoff.
 body.position.y -= extension*(.026-.004*cos(2.*gait))*(1.-afloat)
 body.rotation.x = -.54*bow+.013*cos(gait*2.0)*stride-.15*sniff
 # Load the hindquarters during the shorter backward steps.
 body.position += Vector3(0,-.019,.030)*backing
 body.rotation.x += .049*backing
 # Shift weight onto the forepaws before lowering the muzzle to the path.
 body.position += (Vector3(0,-.054,-.055) if aiming_biscuit else Vector3(0,-.055,-.03))*bite
 body.rotation.x -= (.215 if aiming_biscuit else .37)*bite
 body.rotation.z = .036*sin(gait)*stride*(1.0-trot_blend)+.018*turn_rate*stride
 # Fold the trunk over the stifles and take the weight on the haunches.
 # The withers stay high while the head leads the return to standing.
 body.position += Vector3(0,-.178*sit+.007*breath+YAWN_CHEST_RISE*yawn_breath,-.055*sit-.026*brace)
 body.position += Vector3(0,-.019,-.047)*lean
 body.rotation.x += .646*sit-.084*lean
 var scratch_weight := smoothstep(0.,1.,scratch_blend)
 # Sit over the right haunch, folding the neck back toward the raised paw.
 body.position += Vector3(.035,-.048,.055)*scratch_weight
 body.rotation.x -= .29*scratch_weight
 body.rotation.z -= .15*scratch_weight
 var call := bark*sit
 body.position.z -= .015*call
 body.rotation.x += .022*call
 body.position.y += .008*cos(swim_angle*2.0)*paddling*afloat
 body.rotation.x = lerpf(body.rotation.x,.10+.026*sin(swim_angle*2.0)*paddling,afloat)
 body.rotation.x += .064*wading*(1.-afloat)+.15*maxf(0.,hind_float-fore_float)
 body.rotation.z = lerpf(body.rotation.z,.02*sin(swim_angle)*paddling+.082*swim_turn,afloat)
 body.position += Vector3(0,-.045,-.031)*reach_water
 body.rotation.x -= .17*reach_water
 # The forelegs reach before the chest settles, then the hocks fold under the hips.
 body.position += Vector3(0,-.257*chest_down-.006*hips_down,-.046*chest_down)
 body.rotation.x -= .37*(chest_down-hips_down)+.174*hips_down
 var ground_hips := stride*(1.-afloat)
 var swim_hips := paddling*.5*afloat
 loin.rotation = Vector3(
  -.026*(cos(2.*gait)*ground_hips+cos(2.*swim_angle)*swim_hips),
  .054*(sin(gait-.38)*ground_hips+sin(swim_angle-.38)*swim_hips),-body.rotation.z*.52)
 pelvis.rotation = Vector3(
  .035*(sin(2.*gait-.52)*ground_hips+sin(2.*swim_angle-.52)*swim_hips),
  .033*(sin(gait-.72)*ground_hips+sin(swim_angle-.72)*swim_hips),-body.rotation.z*.50)
 loin.rotation.x += .301*sit+.065*brace+.10*bow
 # Turn each hip forward behind the reaching hind paw.
 pelvis.rotation.y -= .16*ground_hips*cos(gait)
 loin.rotation.x += .047*ground_hips
 pelvis.rotation.x += .196*sit+.31*bow+.20*scratch_weight
 pelvis.rotation.y -= .18*scratch_weight
 loin.rotation.x -= .065*hips_down
 loin.position = LOIN_AT-TORSO_AT+Vector3.DOWN*.041*hips_down
 pelvis.rotation.x += .15*hips_down
 neck.position = NECK_AT-TORSO_AT+Vector3(0,.029,-.012)*sit
 neck.position += Vector3(0,-.015,-.035)*bow
 _pose_head(bark,bow,stride)
 if bite>0.:
  neck.rotation.x -= .97*bite
  head.rotation.x = lerpf(head.rotation.x,.18,bite)
  head.rotation.y *= 1.-bite
  jaw.rotation.x -= .21*bite*(1.-smoothstep(.38,.51,search))
 head.rotation.z = -.62*body.rotation.z
 if head_float<1.:
  neck.rotation.x += .049*sit-.11*trot_blend*stride-.16*lean
  neck.position.z += .012*backing
  head.rotation.x -= .045*backing
  # Counter the rising chest before turning to listen. Keep the nose level
  # through the fold and let it follow the weight transfer on the way up.
  head.rotation.x -= .035*trot_blend*stride+.668*sit+.051*brace-.074*lean
  head.rotation.y += .24*attend
  neck.position.z -= .018*call
  head.rotation.z += .083*attend
  # Stabilize the gaze on slopes while leaving the nose free to follow a scent.
  var balance := (1.-sniff)*(1.-bow)
  var incline := asin(clampf(-facing.z.y,-1.,1.))*balance
  neck.rotation.x -= .39*incline
  head.rotation.x -= .40*incline
  head.rotation.z -= .68*asin(clampf(facing.x.y,-1.,1.))*balance
  neck.rotation.y += .10*attend
  jaw.rotation.x -= (.156+.035*sin(TAU*(pant_phase-.36)))*pant
  ears[0].rotation.z += .13*maxf(attend,0.0)
  ears[1].rotation.z += .13*minf(attend,0.0)
 neck.rotation.x = lerpf(neck.rotation.x,.12+.075*paddling,head_float)
 head.rotation.x = lerpf(head.rotation.x,-.15,head_float)
 jaw.rotation.x = lerpf(jaw.rotation.x,.064,head_float)
 # Look past the outstretched feet as the shoulders descend.
 neck.rotation.x += .24*chest_down
 head.rotation.x -= .15*chest_down
 neck.position += Vector3(-.034,-.044,.079)*scratch_weight
 neck.rotation.x -= .23*scratch_weight
 neck.rotation.y += .19*scratch_weight
 head.rotation.z += .26*scratch_weight
 head.rotation.y -= .24*scratch_weight
 ears[0].rotation.z -= .13*scratch_weight
 if yawn>0.:_pose_yawn(yawn)
 _pose_ground_sniff(delta,sniff,sniffing,floor_probe)
 if aiming_biscuit:_pose_biscuit(search)
 var reach_shape := bite if aiming_biscuit else 0.
 if reach_shape!=coat.get_blend_shape_value(0):
  coat.set_blend_shape_value(0,reach_shape)
 if reach_water>0. and drink_target.is_finite():
  _pose_lap(delta,reach_water,drinking)
 else:
  lap_clock = 0.
 tail_lift = move_toward(tail_lift,maxf(stride,maxf(bow,bark)),delta*3.5)
 var wag := (.033+.14*tail_lift+.24*bow+.14*bark)*(1.0-.77*sit)*(1.-.56*backing)
 _pose_tail(wag*(1.-.92*hips_down)*(1.-.86*afloat),-.09*bark+.055*sniff+.14*paddling-.46*bow+.085*backing,
  -.083*turn_rate*stride*(1.-afloat)-.14*swim_turn*afloat,maxf(sit,.89*hips_down))
 if shake_remaining>0.0:
  _pose_shake(prior_shake,shake_age)
 for leg in legs:
  if scratch_blend>0. and leg.rear and leg.side<0.:
   _place_scratch_paw(leg,scratch_weight,prior_scratch)
   continue
  if down_blend>0. or prior_down>0.:
   _place_down_paw(leg,chest_down,hips_down,floor_probe)
   continue
  var weight := smoothstep(0.,1.,hind_float if leg.rear else fore_float)
  if weight>=1. or rising or sit_blend>0. or bow_phase>0.:
   leg.push_off = Vector3.INF
   leg.landing = Vector3.INF
  if weight>=1.:
   _apply_paw_pose(leg,leg.rest,0.,false,0.,floor_probe,0.,0.,weight,wading,delta)
  else:
   var was_standing: bool = leg.stance
   _place_ground_paw(leg,local_velocity,turn_rate,step_speed,cycle_length,stride,sit,floor_probe,delta,weight,wading)
   if dry_ground and weight<=.01 and wading<=.01 and step_speed>.11:
    _sound_paw(leg,was_standing,stride*(1.-.29*backing))
 var head_supported := chin_rest>0. and dry_ground and floor_probe.is_valid() and _pose_chin_rest(chin_rest,floor_probe)
 _sync_control_bones(chin_rest if head_supported else .86*sniff)
 if swimming and fore_float>.52:_sound_paddle(paddle_advance,drive)

func _sound_paddle(advance: float, effort: float) -> void:
 if advance<=0. or advance>.40 or effort<.38:return
 var phase := 2.*(paddle_phase-PADDLE_WASH_PHASE)
 var stroke := floori(phase)
 if stroke==floori(phase-2.*advance):return
 var paw: Node3D = legs[posmod(stroke,2)].paw
 paddle_voice.global_position = paw.to_global(Vector3(0,.045,-.038))
 paddle_voice.pitch_scale = lerpf(.91,1.08,effort)
 paddle_voice.volume_db = lerpf(-31.,-16.,effort)
 paddle_voice.play()

func _place_scratch_paw(leg: Dictionary, lift: float, prior: float) -> void:
 var pad := to_local(scratch_pad)
 var ruff := to_local(ears[0].to_global(Vector3(-.025,-.086,.042)))+Vector3(-.010,0,.032)
 var beat := (scratch_time-SCRATCH_FIRST)/SCRATCH_INTERVAL
 var tapping := beat>=-.5 and beat<SCRATCH_COUNT-.5
 var brush := clampf(.5+.5*cos(beat*TAU),0.,1.) if tapping else 0.
 var foot_tilt := Basis(Vector3.UP,-.72)*Basis(Vector3.RIGHT,1.13)
 var paw_frame := Basis.IDENTITY.slerp(foot_tilt,lift)
 var tips := Vector3(0,-.014,-.048)
 var raised := ruff-foot_tilt*tips+Vector3(-.044*(1.-brush),-.028*(1.-brush),.006)
 var target := pad.lerp(raised,lift)
 target += Vector3(-.062,.032,.014)*sin(PI*lift)
 var ankle_frame := Basis.IDENTITY.slerp(Basis(Vector3.UP,-.44)*Basis(Vector3.RIGHT,-.80),lift)
 var anchors := _leg_anchors(leg,target,ankle_frame,Vector3(-.92,.30,-.10)*lift)
 _set_leg_chain(leg,anchors,paw_frame,false)
 leg.paw.transform = Transform3D(paw_frame,anchors[3])
 leg.stance = false
 leg.contact = Vector3.INF
 var toe: Vector3 = leg.paw.to_global(tips)
 var touch := to_global(ruff)
 for index in SCRATCH_COUNT:
  var contact_time := SCRATCH_FIRST+index*SCRATCH_INTERVAL
  if prior<contact_time and scratch_time>=contact_time and toe.distance_to(touch)<.050*global_basis.x.length():
   scratch_voice.global_position = toe
   scratch_voice.pitch_scale = 1.10-.035*index
   scratch_voice.play()

func _place_down_paw(leg: Dictionary, chest_down: float, hips_down: float, floor_probe: Callable) -> void:
 var rear: bool = leg.rear
 var side: float = leg.side
 var begin := (.29 if rear else .015)+(.11 if side>0. else 0.)
 var reach := smoothstep(begin,begin+(.47 if rear else .40),down_blend)
 var tucked := Vector3(side*(.116 if rear else .124),PAW_HEIGHT,
  (.206 if rear else -.519)+.012*side)
 if reach>=1. and leg.stance and leg.contact.is_finite():
  tucked = to_local(leg.contact)
 var start := to_local(leg.down_pad)
 var target := start.lerp(tucked,reach)
 var swing := sin(PI*reach)
 target.y += (.029 if rear else .042)*swing*swing
 var flex := 4.2*hips_down if rear else .96*chest_down
 var planted := reach<=0. or reach>=1.
 var was_standing: bool = leg.stance
 leg.push_off = Vector3.INF
 leg.landing = Vector3.INF
 _apply_paw_pose(leg,target,.12*swing,planted,1.,floor_probe,flex)
 if planted:_sound_paw(leg,was_standing,0.)

func _sound_paw(leg: Dictionary, was_standing: bool, strength: float) -> void:
 if was_standing or not leg.contact.is_finite():return
 var footfall: AudioStreamPlayer3D = leg.footfall
 footfall.global_position = leg.contact
 footfall.volume_db = lerpf(-28.,-15.,strength)
 footfall.pitch_scale = (1.04 if leg.rear else .92)+(.045 if leg.side>0. else 0.)
 footfall.play()

func _pose_chin_rest(weight: float, floor_probe: Callable) -> bool:
 # Land the jaw between the forepaws, with the nose following the ground
 # angle. Bend from low in the ruff and keep the skull's length fixed.
 var front: Vector3 = (legs[0].paw.position+legs[1].paw.position)*.5
 var size := global_basis.y.length()
 var hit: Dictionary = floor_probe.call(to_global(front+Vector3.FORWARD*.044),size)
 if hit.is_empty():return false
 var normal: Vector3 = hit.normal
 var forward := (-global_basis.z).slide(normal).normalized()
 var ground_pose := Basis.looking_at(forward,normal)*Basis(Vector3.RIGHT,-.14)
 var skull_pose := body.global_basis.orthonormalized().transposed()*ground_pose
 var contact := body.to_local(hit.position+normal*CHIN_CLEARANCE*size)
 var skull := contact-skull_pose*REST_CHIN
 var throat := NECK_AT-TORSO_AT+Vector3(0,-.045,-.038)
 var neck_pose := Quaternion.IDENTITY.slerp(Quaternion(head.position.normalized(),(skull-throat).normalized()),.76)
 neck.position = neck.position.lerp(skull-neck_pose*head.position,weight)
 neck.quaternion = neck.quaternion.slerp(neck_pose,weight)
 head.quaternion = head.quaternion.slerp(neck_pose.inverse()*skull_pose.get_rotation_quaternion(),weight)
 jaw.rotation.x = lerpf(jaw.rotation.x,0.,weight)
 return true

func biscuit_mouth_position() -> Vector3:
 return head.to_global(BISCUIT_MOUTH)

func _pose_biscuit(progress: float) -> void:
 var target := to_local(biscuit_target)
 var forward := -Vector2(target.x,target.z).normalized().y
 var aim := smoothstep(.08,.39,progress)*(1.-smoothstep(.54,.77,progress))*smoothstep(.66,.88,forward)
 var gape := smoothstep(.22,.35,progress)*(1.-smoothstep(.44,.53,progress))
 if aim>0.:
  _aim_muzzle(biscuit_target+Vector3.UP*(.022*global_basis.y.length()*gape),aim)
 var chew := 0.
 if biscuit_taken:
  var envelope := smoothstep(.54,.60,progress)*(1.-smoothstep(.87,.99,progress))
  chew = .145*envelope*pow(sin(TAU*4.7*progress),2.)
 jaw.rotation.x = -.19*gape-chew

func _aim_muzzle(point: Vector3, weight: float, muzzle_point := BISCUIT_MOUTH) -> void:
 # Flex lower in the neck so the skull can nod without pulling the ruff down.
 var joint_shift := Vector3(0,-.056,-.052)
 var chest_joint := neck.position+joint_shift
 var to_skull := head.position-joint_shift
 var reach := body.to_local(point)-chest_joint
 var axis := reach.normalized() if reach.length_squared()>.000001 else Vector3.FORWARD
 var upper := to_skull.length()
 var lower := muzzle_point.length()
 var extend := minf(maxf(reach.length()-upper-lower+.006,0.),.067)
 var span := clampf(reach.length()-extend,absf(upper-lower)+.001,upper+lower-.001)
 var along := (upper*upper-lower*lower+span*span)/(2.*span)
 var bend := Vector3.RIGHT.cross(axis).normalized()
 var skull := axis*along+bend*sqrt(maxf(0.,upper*upper-along*along))
 var neck_pose := Quaternion(to_skull.normalized(),skull.normalized())
 var muzzle_pose := Quaternion(muzzle_point.normalized(),(axis*span-skull).normalized())
 neck.position = neck.position.lerp(chest_joint+axis*extend-neck_pose*joint_shift,weight)
 neck.quaternion = neck.quaternion.slerp(neck_pose,weight)
 head.quaternion = head.quaternion.slerp(neck.quaternion.inverse()*muzzle_pose,weight)

func _pose_ground_sniff(delta: float, weight: float, sniffing: bool, floor_probe: Callable) -> void:
 if not sniffing and sniff_voice.playing:sniff_voice.stop()
 if weight<=0.:
  sniff_time = 0.
  return
 var prior := sniff_time
 if sniffing:sniff_time += delta
 # Pause on either side of the sweep for a short burst of sniffs.
 var sweep := lerpf(-.09,.105,smoothstep(.65,1.15,sniff_time))
 var pulse := 0.
 for index in SNIFF_BEATS.size():
  var beat: float = SNIFF_BEATS[index]
  var age := sniff_time-beat
  pulse += smoothstep(0.,.036,age)*(1.-smoothstep(.043,.109,age))
  if prior<beat and age>=0.:
   sniff_voice.pitch_scale = [.96,1.035,1.07,.97,1.015][index]
   sniff_voice.volume_db = -13.+float(index%3)*1.8
   sniff_voice.play()
 var sample := Vector3(sweep,0.,-.556-.009*pulse)
 var ground := to_global(sample)
 if floor_probe.is_valid():
  var hit: Dictionary = floor_probe.call(ground,global_basis.y.length())
  if not hit.is_empty():ground = hit.position
 _aim_muzzle(ground+Vector3.UP*(.073-.008*pulse)*global_basis.y.length(),weight,SNIFF_NOSE)
 jaw.rotation.x = lerpf(jaw.rotation.x,0.,weight)
 for index in ears.size():
  var side := -1. if index==0 else 1.
  ears[index].rotation.x += .19*weight
  ears[index].rotation.z += (side*.07+sweep*.5)*weight

func _pose_lap(delta: float, reach: float, lapping: bool) -> void:
 var size := global_basis.y.length()
 var before := lap_clock
 if reach>=.99:lap_clock += delta*LAP_RATE
 _aim_muzzle(drink_target+Vector3.UP*.030*size,reach)
 var phase := fposmod(lap_clock,1.)
 var stroke := smoothstep(.06,.40,phase)*(1.-smoothstep(.49,.72,phase))
 var extension := stroke*smoothstep(.86,1.,reach)
 jaw.rotation.x -= .14*extension
 if extension<=.01:return
 var root := BISCUIT_MOUTH+Vector3(0,-.004,.012)
 var goal := head.to_local(drink_target-Vector3.UP*.006*size)
 var tip := root+(goal-root).limit_length(.081)*extension
 # The tongue extends first and curls back at water contact, then retracts.
 var curl := smoothstep(.30,.43,phase)*(1.-smoothstep(.54,.69,phase))
 var joint := root.lerp(tip,.61)+Vector3.FORWARD*.013*extension*curl
 _tongue_segment(tongue[0],root,joint,.024)
 _tongue_segment(tongue[1],joint,tip,.021)
 lap_tip = head.to_global(tip)
 if lapping and floori(lap_clock-.43)>floori(before-.43):
  lap_contact = lap_tip

func _tongue_segment(segment: MeshInstance3D, base: Vector3, tip: Vector3, width: float) -> void:
 var span := tip-base
 segment.position = base.lerp(tip,.5)
 segment.basis = Basis(Quaternion(Vector3.FORWARD,span.normalized()))
 segment.scale = Vector3(width,.006,span.length()+.006)
 segment.show()

func _stop_pant() -> void:
 pant_phase = 1.
 if pant_voice.playing:pant_voice.stop()

func _update_pant(delta: float, allowed: bool) -> float:
 var strength := smoothstep(.11,.82,exertion) if allowed else 0.
 if strength<=.004:
  _stop_pant()
  return 0.
 if delta<=0.:return strength
 var rate := lerpf(2.9,4.4,strength)
 pant_phase += delta*rate
 if pant_phase>=1.:
  pant_phase = fposmod(pant_phase,1.)
  pant_voice.pitch_scale = PANT_SOUND.get_length()*rate
  pant_voice.volume_db = lerpf(-36.,-14.,strength)
  pant_voice.play()
 return strength

func _stop_yawn() -> void:
 yawn_elapsed = -1.
 if yawn_voice.playing:yawn_voice.stop()

func _update_yawn(delta: float, ready: bool, prior_idle: float) -> void:
 var starting := ready and prior_idle<YAWN_DELAY and idle_seconds>=YAWN_DELAY
 if not ready or (yawn_elapsed<0. and not starting):
  _stop_yawn()
  yawn_open = move_toward(yawn_open,0.,delta*7.)
  yawn_breath = move_toward(yawn_breath,0.,delta*6.)
  return
 if starting:yawn_elapsed = 0.
 var prior := yawn_elapsed
 yawn_elapsed += delta
 if prior<YAWN_BREATH_AT and yawn_elapsed>=YAWN_BREATH_AT:
  yawn_voice.play()
 yawn_open = smoothstep(.11,.66,yawn_elapsed)*(1.-smoothstep(.81,1.43,yawn_elapsed))
 yawn_breath = smoothstep(0.,.56,yawn_elapsed)*(1.-smoothstep(.80,1.37,yawn_elapsed))
 if yawn_elapsed>=YAWN_DURATION:_stop_yawn()

func _pose_yawn(gape: float) -> void:
 # Lead with the breath, then lower the jaw beneath an almost level muzzle.
 neck.rotation.x += .047*gape
 head.rotation.x += .061*gape
 head.rotation.y *= 1.-.64*gape
 head.rotation.z += .035*gape
 jaw.rotation.x -= .455*gape
 for ear in ears:ear.rotation.x += .15*gape

func _stop_shake() -> void:
 shake_remaining = 0.
 if shake_voice.playing:shake_voice.stop()

func _pose_shake(prior: float, elapsed: float) -> void:
 # The ears lag behind the skull as the twist passes through the ruff,
 # spine and plume. The leg solver holds all four pads.
 var wave := elapsed*TAU*4.4
 var amount := smoothstep(0.,.092,elapsed)*(1.-smoothstep(.43,SHAKE_DURATION,elapsed))
 head.rotation.z += .34*sin(wave+.30)*amount
 neck.rotation.z += .26*sin(wave)*amount
 body.rotation.z += .14*sin(wave-.54)*amount
 loin.rotation.z += .16*sin(wave-1.09)*amount
 pelvis.rotation.z += .12*sin(wave-1.59)*amount
 for index in tail_links.size():
  tail_links[index].rotation.z += (.21 if index==0 else .08)*sin(wave-2.07-.24*index)*amount
 for index in ears.size():
  ears[index].rotation.z += .36*sin(wave-.62+.18*index)*amount
 for index in SHAKE_THROWS.size():
  var mark: float = SHAKE_THROWS[index]
  if prior<mark and elapsed>=mark:
   var spray := shake_spray[index]
   var side := 1. if index%2==0 else -1.
   var scale_factor := global_basis.x.length()
   spray.position = to_local(neck.global_position)+Vector3(side*.103,.069,-.055) if index<2 else (
    to_local(loin.global_position)+Vector3(side*.142,.068,.016))
   spray.gravity = Vector3.DOWN*8.1*scale_factor
   spray.initial_velocity_min = (.86-.09*index)*scale_factor
   spray.initial_velocity_max = (2.40-.22*index)*scale_factor
   spray.show()
   spray.restart()

func _pose_bound(sample: float, airborne: bool, dry_ground: bool, floor_probe: Callable) -> void:
 # Follow the reach of the forelegs as they leave the gait and keep the
 # same leading foreleg through flight and the first part of recovery.
 if bound_sample==0. or (sample<.20 and bound_sample>=.20):
  bound_leading_side = -1. if legs[0].paw.position.z<=legs[1].paw.position.z else 1.
 bound_sample = sample
 # Pose time follows the pilot's crouch, vertical velocity and collision-driven landing.
 var gather := smoothstep(0.0,.12,sample)*(1.0-smoothstep(.12,.22,sample))
 var push := smoothstep(.12,.21,sample)*(1.0-smoothstep(.22,.37,sample))
 var tuck := smoothstep(.23,.46,sample)*(1.0-smoothstep(.50,.79,sample))
 var reach := smoothstep(.51,TOUCHDOWN_POSE,sample)*(1.0-smoothstep(.87,1.0,sample))
 var compression := smoothstep(TOUCHDOWN_POSE,.89,sample)*(1.0-smoothstep(.89,1.0,sample))
 body.position.y = .53-.099*gather+.021*push-.074*compression
 body.position.z = .12+.041*gather-.027*push-.032*compression
 body.rotation.x = .092*gather+.31*push+.075*tuck-.19*reach-.072*compression
 body.rotation.z = -.055*bound_leading_side*(reach+.5*compression)
 loin.position = LOIN_AT-TORSO_AT
 loin.rotation = Vector3(.14*gather-.13*push+.20*tuck-.047*reach+.11*compression,0,0)
 pelvis.rotation = Vector3(.07*gather-.11*push+.11*tuck-.05*reach+.04*compression,0,0)
 neck.position = NECK_AT-TORSO_AT
 _pose_head(0.,0.,0.)
 head.rotation.x -= .61*body.rotation.x-.048*reach
 head.rotation.z = 0.0
 tail_lift = 1.0
 _pose_tail(.025,-.12*gather-.21*push-.15*tuck+.16*reach+.11*compression,0.0)
 for ear in ears:
  ear.rotate_object_local(Vector3.RIGHT,.22*push+.14*tuck-.17*compression)
 for leg in legs:
  var rear: bool = leg.rear
  var leads: bool = leg.side==bound_leading_side
  var was_standing: bool = leg.stance
  leg.push_off = Vector3.INF
  leg.landing = Vector3.INF
  var target: Vector3 = leg.rest
  var pitch := 0.0
  # As the leading forepaw takes the weight, the other is still reaching.
  # The hind feet come back under the pelvis in sequence.
  var touch := TOUCHDOWN_POSE if leads else .875
  if rear:
   touch = .950 if leads else .922
   var retrieve := 1.-smoothstep(.857,touch,sample)
   target.y += -.020*push+.141*tuck+.093*reach*retrieve
   target.z += .136*push-.053*tuck+.095*reach*retrieve
   pitch = .47*push-.52*tuck+.26*reach*retrieve
  else:
   var reach_forward := reach if leads else smoothstep(.55,touch,sample)*(1.-smoothstep(.90,1.,sample))
   var swing := reach_forward*(1.-smoothstep(TOUCHDOWN_POSE,touch,sample)) if not leads else 0.
   target.y += .077*push+.184*tuck-.018*reach_forward+.062*swing
   target.z += .026*push+.105*tuck-(.141 if leads else .109)*reach_forward
   pitch = -.31*push-.68*tuck+.13*reach_forward-.24*swing
  var supports := not airborne and (sample<.20 or sample>=touch)
  _apply_paw_pose(leg,target,pitch,supports,1.,floor_probe,tuck+.32*push)
  if dry_ground and sample>=touch:
   _sound_paw(leg,was_standing,.39 if rear else 1. if leads else .83)
 _sync_control_bones()

func _place_ground_paw(leg: Dictionary, velocity: Vector3, turn_rate: float, speed: float,
                       cycle_length: float, stride: float, sit: float, floor_probe: Callable,
                       delta: float, water: float, wading: float) -> void:
 var rest: Vector3 = leg.rest
 var turn := Vector3.UP.cross(rest)*turn_rate
 var direction := (velocity+turn)/maxf(speed,.001)
 direction = direction.limit_length(1.20)
 # Walk lands hind then fore on the same side. At the trot, each diagonal lands together.
 var offset := (0.5 if leg.side>0.0 else 0.0)+(0.0 if leg.rear else lerpf(.24,.50,trot_blend))
 var step := fposmod(gait/TAU-offset,1.0)
 var duty := lerpf(lerpf(.66,.50,trot_blend),.76,backing)
 var standing := speed<.025
 var stance := standing or step<duty
 var travel := lerpf(0.0,cycle_length,smoothstep(.025,.22,speed))
 var half_stance := .5*travel*duty
 var target := rest
 var pitch := 0.0
 var flex := 0.0
 # The downloaded stance staggers the paws. At speed the tracks narrow
 # and each hind foot comes up behind the departing forefoot.
 var track := trot_blend*smoothstep(.20,.90,-direction.z)
 target.x = lerpf(rest.x,.074*float(leg.side),track)
 if leg.rear:target.x += .016*float(leg.side)*backing
 target.z = lerpf(rest.z,.324 if leg.rear else -.238,track)
 var planted := floor_probe.is_valid() and water<.70 and not rising and sit_blend<=0. and bow_phase<=0.
 var previous_pad: Vector3 = leg.paw.position
 var extended := previous_pad.distance_to(rest)>.18
 if planted and not stance and leg.stance and departure<.2 and step>.87:
  # Skip the tail end of a swing when starting with that foot on the ground.
  stance = true
 if stance:
  target += direction*(half_stance-travel*step)
  if planted and (not leg.stance or standing and extended and leg.contact.is_finite()):
   # Finish a braking step near the last paw position. Only a foot
   # that would leave the leg stretched needs to step under the body.
   if standing:
    target = rest if extended else Vector3(previous_pad.x,rest.y,previous_pad.z)
   elif leg.landing.is_finite():
    target = to_local(leg.landing)
   var next := previous_pad.move_toward(target,delta*(1.2+speed))
   stance = next.is_equal_approx(target)
   target = next
   if not stance and extended:target.y = maxf(target.y,rest.y+.012)
  if stance or standing:
   leg.push_off = Vector3.INF
   leg.landing = Vector3.INF
 else:
  var swing := (step-duty)/(1.0-duty)
  var clearance := sin(swing*PI)
  # Start at the planted pad. Limit how far the predicted landing can
  # move each tick when the player changes direction or speed.
  var launch := target-direction*(half_stance+travel*(step-duty))
  target += direction*(half_stance+travel*(1.-step))
  if planted:
   if not leg.push_off.is_finite():
    leg.push_off = leg.contact if leg.contact.is_finite() else leg.paw.global_position
   launch = to_local(leg.push_off)
   var aim := to_global(target)
   if leg.landing.is_finite():
    aim = leg.landing.move_toward(aim,delta*global_basis.x.length()*1.25)
   leg.landing = aim
   target = to_local(aim)
  target = launch.lerp(target,smoothstep(0.,1.,swing))
  var effort := smoothstep(.04,.44,speed)
  # Pick the hind paw up clear of the path before placing it behind the hip.
  var lift := lerpf(lerpf(.042,.077,trot_blend),.067 if leg.rear else .041,backing)*effort
  target.y += lift*clearance*clearance
  pitch = lerpf(.40+.72*track,-.34,backing)*clearance*cos(swing*PI)*effort
  target.y += .029*maxf(0.,pitch)
  flex = clearance*(stride+(.17*backing if leg.rear else 0.))
 var gather := 0.0
 if not leg.rear:
  if bow_phase>0.:
   # The staggered stance gives the right paw a longer trip to the ground.
   var side: float = leg.side
   var spread := smoothstep(.04,.70+.08*side,bow_phase)
   var pad := Vector3(.155*side,PAW_HEIGHT,-.439+.012*side)
   target = target.lerp(pad,spread)
   target.y += .033*pow(sin(PI*spread),2.)
   flex += (.80+.17*side)*spread
   if spread>0. and spread<1.:stance = false
  flex -= .125*sit
 else:
  # Stagger the rear steps but gather both paws before the pelvis lowers.
  var start := .015 if leg.side<0.0 else .19
  if not rising:gather = smoothstep(start,start+.54,sit_blend)
  target.z = lerpf(target.z,-.032+.006*float(leg.side),gather)
  target.y += .039*pow(sin(gather*PI),2.)
  target.x += float(leg.side)*.029*gather
  flex += 4.0*smoothstep(.34,.96,sit_blend)
 var grip := 1.0 if standing or planted else smoothstep(0.0,.065,step)*(1.0-smoothstep(duty-.065,duty,step))
 if leg.rear:
  # Replant the supporting paw as soon as its individual step finishes.
  if gather>0. and gather<1.:stance = false
 else:
  # Square a widely staggered forepaw before loading the hindquarters.
  if standing and idle_seconds>4.8 and not rising:
   var start := 4.82 if leg.side<0. else 5.13
   var settle := smoothstep(start,start+.28,idle_seconds)
   target.z = lerpf(rest.z,-.241,settle)
   if leg.contact.is_finite() and absf(to_local(leg.contact).z+.241)>.021:
    target.y += .031*pow(sin(PI*settle),2.)
    grip *= 1.-settle
    if settle>=1.:leg.contact = Vector3.INF
 var first: bool = (leg.side>0.)!=leg.rear
 if rising:
  # The forepaw leads. Both forelimbs support the chest as the rear
  # paws pass each other. Unload the second forepaw after the first
  # hind foot takes the weight.
  var begin := .09 if first else .67
  var duration := .33
  if leg.rear:
   begin = .335 if first else .50
   duration = .335 if first else .48
  var elapsed := 1.-sit_blend/rise_from
  var progress := clampf((elapsed-begin)/duration,0.,1.)
  if leg.lifted:progress = minf(elapsed/.58,1.)
  if first:
   # The first pair meets the ground before the normal gait starts.
   # Keep this support while the other pair moves into position.
   var lead := .042 if leg.rear else minf(.124,.022+.15*speed)
   var pad := rest+direction*lead*rise_from
   if progress>=1. and leg.stance and leg.contact.is_finite():
    pad = to_local(leg.contact)
   target = pad
   stance = true
   grip = 1.
   pitch = 0.
  if progress<1.:
   var reach := smoothstep(0.,1.,progress)
   target = to_local(leg.seated_pad).lerp(target,reach)
   target.y += (.020 if leg.rear else .043)*pow(sin(progress*PI),2.)*rise_from
   pitch *= reach
   stance = progress<=0.
   grip = float(stance)
   if stance:leg.contact=leg.seated_pad
 elif first and first_step>0.:
  # Lift off from the actual pad, even when the stride length changes
  # during the transfer from a walk to a trot.
  var support := smoothstep(0.,1.,first_step)
  target = target.lerp(to_local(leg.launch_pad),support)
  pitch *= 1.-support
 # A forepaw on the power stroke catches the slope first. Hold the
 # world contact as the chest passes over it and the rear legs recover.
 var catch := hind_float-fore_float
 var front_support: bool = not leg.rear and catch>.065 and floor_probe.is_valid() and (
  leg.contact.is_finite() or _stroke_phase(leg)<.54)
 if front_support:
  target = previous_pad
  stance = true
  grip = 1.
  pitch = 0.
  flex = 0.
  water *= 1.-smoothstep(.065,.26,catch)
 _apply_paw_pose(leg,target,pitch,stance,grip,floor_probe,flex,track,water,wading,delta)
 if rising and first:leg.launch_pad = leg.paw.global_position


func _stroke_phase(leg: Dictionary) -> float:
 # Left fore, left hind, right fore, right hind. The short hind push
 # finishes before the diagonally opposite foreleg takes over.
 return fposmod(paddle_phase+(.5 if leg.side>0. else 0.)+(.71 if leg.rear else 0.),1.)


func _apply_paw_pose(leg: Dictionary, target: Vector3, pitch: float, stance: bool, grip: float,
                     floor_probe: Callable, flex: float, track := 0., water := 0., wading := 0., delta := 0.) -> void:
 var normal := Vector3.UP
 var world_scale := global_basis.x.length()
 if stance and water<.70 and floor_probe.is_valid():
  var predicted := to_global(target)
  var contact: Vector3 = leg.contact
  if not leg.stance or contact.distance_to(predicted)>.26*world_scale:
   if water>0.:predicted.y = maxf(predicted.y,get_parent_node_3d().global_position.y)
   var hit: Dictionary = floor_probe.call(predicted,world_scale)
   leg.contact = hit.position+hit.normal*(PAW_HEIGHT*world_scale) if not hit.is_empty() else Vector3.INF
   leg.normal = hit.normal if not hit.is_empty() else Vector3.UP
  if leg.contact.is_finite():
   target = target.lerp(to_local(leg.contact),grip)
   normal = normal.lerp(global_basis.orthonormalized().transposed()*leg.normal,grip).normalized()
   pitch *= 1.0-grip
 else:
  leg.contact = Vector3.INF
 leg.stance = stance and water<.70
 var paw_roll := 0.
 var wrist_fold := 0.
 if water>0.:
  # Short, fast power strokes alternate with the longer folded recovery.
  var stroke := _stroke_phase(leg)
  var power_end := .20 if leg.rear else .34
  var drive := smoothstep(0.,power_end,stroke)
  var recover := smoothstep(power_end,1.,stroke)
  var sweep := -1.+2.*drive-2.*recover
  var push := sin(PI*drive)
  var lift := smoothstep(0.,.31,recover)*(1.-smoothstep(.55,1.,recover))
  var side: float = leg.side
  var outside := side*swim_turn
  var stroke_effort := paddling*(1.+.30*outside)
  var paddle: Vector3 = leg.rest
  paddle.x += side*(.010+.032*maxf(0.,outside))*push*stroke_effort
  paddle.y = .117+((.057 if leg.rear else .105)*lift-(.044 if leg.rear else .085)*push)*stroke_effort
  paddle.z += (.036 if leg.rear else -.026)+sweep*(.087 if leg.rear else .151)*stroke_effort
  target = target.lerp(paddle,water)
  pitch = lerpf(pitch,.12+(.56*push-.78*lift)*stroke_effort,water)
  normal = normal.lerp(Vector3.UP,water).normalized()
  flex = lerpf(flex,lift*stroke_effort,water)
  paw_roll = side*.47*lift*stroke_effort*water
  wrist_fold = -(.41 if leg.rear else .79)*lift*stroke_effort*water
  track *= 1.-water
  if floor_probe.is_valid():
   var point := to_global(target)
   # Cast from the mount when the proposed paw is already below the bed.
   # Otherwise the same probe can miss a rising bank until the body lifts.
   var probe := Vector3(point.x,maxf(point.y,get_parent_node_3d().global_position.y),point.z)
   var hit: Dictionary = floor_probe.call(probe,world_scale)
   if not hit.is_empty():
    var pad_height: float = hit.position.y+PAW_HEIGHT*world_scale
    var floor_weight := smoothstep(0.,.13,water)
    point.y += maxf(0.,pad_height-point.y)*floor_weight
    target = to_local(point)
 var mount := get_parent_node_3d()
 var avatar := mount.get_parent_node_3d() if mount else null
 var origin := avatar.global_position if avatar else global_position
 var prior: Vector3 = leg.last_pad
 if (water>0. or wading>0.) and delta>0. and prior.is_finite():
  # Limit the new reach before solving the joint chain. A new stride
  # phase or a jump in bed height must not move the pad instantaneously.
  var next := (to_global(target)-origin)/world_scale
  target = to_local(origin+prior.move_toward(next,delta*2.85)*world_scale)
 _pose_leg(leg,target,pitch,normal,flex,track,paw_roll,wrist_fold)
 leg.last_pad = (leg.paw.global_position-origin)/world_scale if delta>0. else Vector3.INF

func release_footholds() -> void:
 coat.set_blend_shape_value(0,0.)
 biscuit_target = Vector3.INF
 biscuit_taken = false
 sniff_blend = 0.
 sniff_time = 0.
 sniff_voice.stop()
 drink_target = Vector3.INF
 drink_blend = 0.
 lap_clock = 0.
 lap_contact = Vector3.INF
 lap_tip = Vector3.INF
 for segment in tongue:segment.hide()
 last_yaw = NAN
 departure = 0.
 backing = 0.
 idle_seconds = 0.0
 sit_blend = 0.0
 bow_phase = 0.0
 down_blend = 0.0
 chin_blend = 0.0
 loin.position = LOIN_AT-TORSO_AT
 scratch_blend = 0.0
 scratch_time = 0.0
 scratch_pad = Vector3.INF
 scratch_voice.stop()
 rising = false
 first_step = 0.
 exertion = 0.0
 _stop_pant()
 _stop_yawn()
 yawn_open = 0.
 yawn_breath = 0.
 tail_lift = 0.0
 paddling = 0.0
 fore_float = 0.0
 hind_float = 0.0
 paddle_phase = 0.0
 swim_turn = 0.0
 if paddle_voice:paddle_voice.stop()
 last_water_phase = 0.0
 wet = false
 _stop_shake()
 shake_brace = 0.
 for spray in shake_spray:
  spray.emitting = false
  spray.hide()
 bound_sample = 0.
 for leg in legs:
  leg.footfall.stop()
  leg.stance = true
  leg.contact = Vector3.INF
  leg.push_off = Vector3.INF
  leg.landing = Vector3.INF
  leg.last_pad = Vector3.INF

func _pose_head(bark: float, bow: float, stride: float) -> void:
 neck.rotation = Vector3(.055*bark-.36*bow,0.,0.)
 head.rotation.x = .15*bark+(.92+.043*sin(8.*clock))*bow+.035*sin(gait)*stride
 head.rotation.y = .051*sin(clock*3.4)*(1.0-stride)
 jaw.rotation.x = -.37*bark-.13*stride-.13*bow
 for index in ears.size():
  var side := -1.0 if index==0 else 1.0
  ears[index].rotation = Vector3(.11*stride*sin(gait+float(index)*.5)-.14*bark,0.,side*.11*stride*cos(gait))

func _pose_tail(wag: float, pitch: float, turn: float, sit := 0.0) -> void:
 # Shape the sweep in the dog's ground frame. The pelvis can turn through
 # more than a radian in a sit without dragging the tip through the floor.
 var hip := body.transform*loin.transform*pelvis.transform
 var beat := clock*8.
 var lift := lerpf(tail_lift,.81,paddling)
 var rest := smoothstep(.15,.64,sit)
 tail.position = TAIL_AT-PELVIS_AT-hip.basis.transposed()*Vector3.UP*.022*rest
 var dock := hip*tail.position
 var squash := 1.-.40*rest
 var clearance := lerpf(.102,.037,smoothstep(.32,.95,sit))
 var fall := asin(clampf((dock.y-clearance)/TAIL_LENGTH,-.5,.95))
 var previous := hip.basis
 for i in tail_links.size():
  var t := float(i)/(tail_links.size()-1)
  var wave := beat-1.05*t
  var yaw := sin(wave)*wag*(1.+.91*t)+turn+.32*sit*(1.+t)
  var down := lerpf(.73+.23*sin(PI*t)-.25*t*t,.085-.39*t*t,lift)
  down += pitch+.022*cos(wave)
  var angle := lerpf(down,fall,rest)
  var frame := Basis.from_euler(Vector3(angle,yaw,0.))
  tail_links[i].basis = previous.transposed()*frame
  previous = frame
 # Flatten the long fringe as it takes weight, leaving the bones at length.
 limb_skeleton.set_bone_pose_scale(TAIL_BASE,Vector3(1.,squash,1.))

func _sync_control_bones(low_head := 0.) -> void:
 # Let the ruff follow less of the bend than the skull during a low reach.
 ruff_control.position = neck.position.lerp(NECK_AT-TORSO_AT+Vector3(0,-.051,-.053),.48*low_head)
 ruff_control.quaternion = neck.quaternion.slerp(Quaternion(Vector3.RIGHT,-.73),.57*low_head)
 for index in controls.size():
  limb_skeleton.set_bone_pose_position(index,controls[index].position)
  limb_skeleton.set_bone_pose_rotation(index,controls[index].quaternion)

func _pose_leg(leg: Dictionary, target: Vector3, pitch: float, normal: Vector3, flex: float,
               track := 0., paw_roll := 0., wrist_fold := 0.) -> void:
 if not leg.rear:
  var index: int = leg.girdle-LEFT_SCAPULA
  var blade := controls[leg.girdle]
  var reach: float = leg.rest.z-target.z
  blade.position = BLADE_AT[index]-TORSO_AT+Vector3(0,.012*flex,-.11*reach)
  blade.rotation.x = clampf(reach*.89,-.19,.22)
  blade.position.y -= .017*smoothstep(.10,.23,-reach)*track
  var sit := smoothstep(.04,.98,sit_blend)
  blade.position += Vector3(0,.024+.023*index,.076)*sit
  # The ribs can lift during a yawn while the shoulder joint holds its load.
  if yawn_breath>0.:
   blade.position -= body.basis.inverse()*Vector3.UP*(YAWN_CHEST_RISE*yawn_breath)
  blade.rotation.x -= .14*sit
  # Glide the scapula forward along the rib cage as the elbows fold.
  var bow := smoothstep(.10,1.,bow_phase)
  blade.position += Vector3(.013*float(leg.side),.014-.016*index,-.018)*bow
  blade.rotation.x += .33*bow
 var back := Vector3.BACK.slide(normal).normalized()
 var support_frame := Basis(normal.cross(back),normal,back)
 var paw_frame := support_frame*Basis(Vector3.RIGHT,-pitch)*Basis(Vector3.FORWARD,paw_roll)
 if not leg.rear and bow_phase>0.:
  paw_frame *= Basis(Vector3.UP,-.15*float(leg.side)*smoothstep(.04,.70,bow_phase))
 # Fold the wrist under the forearm as the paw leaves the ground.
 # The hock straightens behind the hip before the leg comes through.
 var ankle_pitch := -pitch*.46+(.26 if leg.rear else .43)*flex+wrist_fold
 if track>0.:
  var behind := smoothstep(.075,.245,target.z-leg.rest.z)
  ankle_pitch -= track*((.94 if leg.rear else 1.16)*behind+.72*flex)
 var ankle_frame := support_frame*Basis(Vector3.RIGHT,ankle_pitch)
 var anchors := _leg_anchors(leg,target,ankle_frame)
 _set_leg_chain(leg,anchors,paw_frame,false)
 leg.paw.position = anchors[3]
 leg.paw.basis = paw_frame

func _girdle_frame(leg: Dictionary) -> Transform3D:
 return body.transform*loin.transform*pelvis.transform if leg.rear else body.transform*controls[leg.girdle].transform

func _leg_anchors(leg: Dictionary, target: Vector3, ankle_frame: Basis, knee_bias := Vector3.ZERO) -> PackedVector3Array:
 var girdle := _girdle_frame(leg)
 var socket: Vector3 = girdle*leg.socket
 if leg.rear:
  # The standing bind pose staggers the two hips along the spine. Square
  # them over the folded legs as the pelvis tips under the lumbar spine.
  socket += girdle.basis*Vector3(0,.01-leg.socket.y,.041-leg.socket.z)*smoothstep(.16,.91,sit_blend)
 var ankle_offset: Vector3 = ankle_frame*leg.ankle_offset
 var lengths: Vector2 = leg.lengths
 var max_reach := (lengths.x+lengths.y)*.997
 var min_reach := absf(lengths.x-lengths.y)+.003
 var toe_reach := target-socket
 var toe_distance := toe_reach.length()
 var toward_socket := -toe_reach.normalized() if toe_distance>.0001 else girdle.basis.y
 var lower_length := ankle_offset.length()
 if toe_distance>max_reach+lower_length-.001:
  toe_distance = max_reach+lower_length-.001
  target = socket-toward_socket*toe_distance
 # Allow the wrist or hock to articulate toward the shoulder or hip before
 # moving a planted paw. The three limb segment lengths stay fixed.
 var ankle_axis := ankle_offset/lower_length
 var alignment := ankle_axis.dot(toward_socket)
 var distance_sum := toe_distance*toe_distance+lower_length*lower_length
 var denominator := 2.0*maxf(toe_distance,.0001)*lower_length
 var reachable := clampf(alignment,
  clampf((distance_sum-max_reach*max_reach)/denominator,-1.0,1.0),
  clampf((distance_sum-min_reach*min_reach)/denominator,-1.0,1.0))
 if not is_equal_approx(reachable,alignment):
  var tangent := ankle_axis.slide(toward_socket)
  if tangent.length_squared()<.00001:
   tangent = (girdle.basis*Vector3.BACK).slide(toward_socket)
  ankle_axis = toward_socket*reachable+tangent.normalized()*sqrt(maxf(0.0,1.0-reachable*reachable))
 var ankle := target+ankle_axis*lower_length
 var reach := ankle-socket
 var distance := maxf(reach.length(),.001)
 var direction := reach/distance
 var projected := (lengths.x*lengths.x-lengths.y*lengths.y+distance*distance)/(2.0*distance)
 var offset := sqrt(maxf(0.0,lengths.x*lengths.x-projected*projected))
 var pole := direction.cross(girdle.basis*leg.bend_normal).normalized()
 if not knee_bias.is_zero_approx():pole = (pole+knee_bias.slide(direction)).normalized()
 var joint := socket+direction*projected+pole*offset
 return PackedVector3Array([socket,joint,ankle,target])

func _set_leg_chain(leg: Dictionary, anchors: PackedVector3Array, paw_frame: Basis, bind_pose: bool) -> void:
 var parent_frame := _girdle_frame(leg)
 var across := parent_frame.basis.x
 for index in anchors.size():
  var frame := _leg_frame(anchors[index],anchors[index+1],across) if index<3 else Transform3D(paw_frame,anchors[index])
  var local := parent_frame.affine_inverse()*frame
  var bone: int = leg.bone+index
  if bind_pose:
   limb_skeleton.set_bone_rest(bone,local)
  else:
   limb_skeleton.set_bone_pose_position(bone,local.origin)
   limb_skeleton.set_bone_pose_rotation(bone,local.basis.get_rotation_quaternion())
  parent_frame = frame

static func _leg_frame(base: Vector3, tip: Vector3, lateral: Vector3) -> Transform3D:
 var along := (tip-base).normalized()
 var across := lateral.slide(along).normalized()
 return Transform3D(Basis(across,along.cross(across),along),base)

func fore_paw_tips() -> PackedVector3Array:
 var tips := PackedVector3Array()
 for index in 2:
  tips.append(legs[index].paw.to_global(Vector3(0,-.018,-.047)))
 return tips
