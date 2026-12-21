extends RefCounted

const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const SURFACE = preload("res://shaders/painted_turtle.gdshader")
const MODEL_PATH := "res://assets/woodland/painted_turtle.glb"
const NECK_AT := Vector3(0,.041,-.115)
const HEAD_AT := Vector3(0,.079,-.193)
const TAIL_AT := Vector3(0,.023,.129)
const LIMB_SIZE := 3
const FIRST_LIMB := 4
const JAW := FIRST_LIMB+4*LIMB_SIZE
const NAPE := JAW+1
const THROAT := JAW+2
const FIRST_HIND_WEB := THROAT+1
# Shoulder/hip, elbow/knee and wrist/ankle in the normalized mesh.
const FRONT := [Vector3(.074,.035,-.107),Vector3(.111,.023,-.124),Vector3(.124,.008,-.163)]
const HIND := [Vector3(.073,.030,.100),Vector3(.108,.021,.107),Vector3(.115,.012,.132)]
const HIND_WEB_AT := Vector3(.116,.009,.129)
const HIND_WEB_AXIS := Vector2(-.65,.76)

static var skin_mesh: ArrayMesh

static func build_if_available(turtle: Node3D) -> bool:
 if skin_mesh==null:
  skin_mesh = _skin_model()
 if skin_mesh==null:
  return false
 var rig := Skeleton3D.new()
 rig.name = "PaintedTurtleSkeleton"
 turtle.add_child(rig)
 rig.add_bone("Shell")
 var neck := _joint(turtle,rig,"CervicalBase",0,NECK_AT)
 var head := _joint(neck,rig,"Skull",1,HEAD_AT-NECK_AT)
 var tail := _joint(turtle,rig,"TailBase",0,TAIL_AT)
 var legs: Array[Node3D] = []
 var paddles: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  for hind in [false,true]:
   var segment: Array = HIND if hind else FRONT
   var mirror := Vector3(side,1,1)
   var prefix := "Left" if side<0.0 else "Right"
   var first := rig.get_bone_count()
   var upper := _joint(turtle,rig,prefix+("Hip" if hind else "Shoulder"),0,segment[0]*mirror)
   var hinge := _joint(upper,rig,prefix+("Knee" if hind else "Elbow"),first,(segment[1]-segment[0])*mirror)
   var paddle := _joint(hinge,rig,prefix+("Ankle" if hind else "Wrist"),first+1,(segment[2]-segment[1])*mirror)
   upper.set_meta("rest_position",upper.position)
   legs.append(upper)
   paddles.append(paddle)
 var jaw := _joint(head,rig,"Mandible",2,Vector3(0,.066,-.191)-HEAD_AT)
 turtle.set_meta("nape",_joint(turtle,rig,"Nape",0,Vector3.ZERO))
 turtle.set_meta("throat",_joint(neck,rig,"Throat",1,Vector3.ZERO))
 for index in [1,3]:
  var left: bool = index==1
  var palm := paddles[index]
  var prefix := "Left" if left else "Right"
  var ankle: int = FIRST_LIMB+index*LIMB_SIZE+2
  var root: Vector3 = (HIND_WEB_AT-HIND[2])*Vector3(-1. if left else 1.,1.,1.)
  var toes: Array[Node3D] = [
   _joint(palm,rig,prefix+"InnerToes",ankle,root),
   _joint(palm,rig,prefix+"OuterToes",ankle,root),
  ]
  palm.set_meta("web_joints",toes)
 rig.reset_bone_poses()
 var visual := MeshInstance3D.new()
 visual.name = "SkinnedPaintedTurtle"
 visual.mesh = skin_mesh
 visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 visual.extra_cull_margin = .09
 turtle.add_child(visual)
 visual.skin = rig.create_skin_from_rest_transforms()
 visual.skeleton = visual.get_path_to(rig)
 turtle.set_meta("head",neck)
 turtle.set_meta("skull",head)
 turtle.set_meta("jaw",jaw)
 turtle.set_meta("tail",tail)
 turtle.set_meta("legs",legs)
 turtle.set_meta("paddles",paddles)
 turtle.set_meta("neck_rest",NECK_AT)
 return true

static func _joint(parent: Node3D, rig: Skeleton3D, label: String, ancestor: int, position: Vector3) -> Node3D:
 var index := rig.get_bone_count()
 rig.add_bone(label)
 rig.set_bone_parent(index,ancestor)
 var joint := Meshes.LimbJoint.new()
 joint.name = label
 joint.position = position
 parent.add_child(joint)
 rig.set_bone_rest(index,joint.transform)
 joint.bind_joint(rig,index)
 return joint

static func fold_neck(turtle: Node3D, amount: float) -> void:
 if not turtle.has_meta("nape"):return
 var nape: Node3D = turtle.get_meta("nape")
 var throat: Node3D = turtle.get_meta("throat")
 nape.position = Vector3(0,-.026,.005)*amount
 throat.position = Vector3.UP*.019*amount

static func pose_hind_web(palm: Node3D, angle: float, weight := 1.) -> void:
 var toes: Array = palm.get_meta("web_joints",[])
 var mirror := signf(palm.position.x)
 for index in toes.size():
  var toe: Node3D = toes[index]
  toe.rotation.y = lerpf(toe.rotation.y,mirror*float(2*index-1)*angle,weight)

static func _skin_model() -> ArrayMesh:
 if not ResourceLoader.exists(MODEL_PATH,"PackedScene"):
  return null
 var asset := load(MODEL_PATH) as PackedScene
 if asset==null:
  return null
 var instance := asset.instantiate()
 var surface := instance as MeshInstance3D
 if surface==null:
  var children := instance.find_children("*","MeshInstance3D",true,false)
  if not children.is_empty():
   surface = children[0] as MeshInstance3D
 # These pivots are fitted to the normalized source dimensions.
 if (surface==null or surface.mesh==null or surface.mesh.get_surface_count()!=1 or
  surface.mesh.get_aabb().size.distance_to(Vector3(.28754,.09739,.39644))>.002):
  instance.free()
  return null
 var arrays := surface.mesh.surface_get_arrays(0)
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var bones := PackedInt32Array()
 var weights := PackedFloat32Array()
 var coordinates := PackedVector2Array()
 var regions := PackedColorArray()
 for point in vertices:
  _assign_vertex(point,bones,weights)
  var joint := bones[bones.size()-3]
  var amount := 1.0-weights[weights.size()-4]
  if bones[-1]==NAPE:amount-=weights[-1]
  coordinates.append(Vector2(point.x,point.z))
  regions.append(Color(point.y*10.0,amount if joint>=FIRST_LIMB else 0.0,amount if joint==1 else 0.0))
 arrays[Mesh.ARRAY_TEX_UV2] = coordinates
 arrays[Mesh.ARRAY_COLOR] = regions
 arrays[Mesh.ARRAY_BONES] = bones
 arrays[Mesh.ARRAY_WEIGHTS] = weights
 var result := ArrayMesh.new()
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var original := surface.mesh.surface_get_material(0) as StandardMaterial3D
 if original and original.albedo_texture and original.normal_texture:
  var surface_skin := ShaderMaterial.new()
  surface_skin.shader = SURFACE
  surface_skin.set_shader_parameter("pigment",original.albedo_texture)
  surface_skin.set_shader_parameter("scales",original.normal_texture)
  result.surface_set_material(0,surface_skin)
 else:
  result.surface_set_material(0,original)
 instance.free()
 return result

static func _assign_vertex(point: Vector3, bones: PackedInt32Array, weights: PackedFloat32Array) -> void:
 var x := absf(point.x)
 # Keep the carapace and plastron rigid across the neck opening.
 var front := -point.z
 var opening := smoothstep(.020,.034,point.y)*(1.0-smoothstep(.056,.071,point.y))
 var neck := smoothstep(.134,.161,front)*(1.0-smoothstep(.032,.054,x))
 neck *= lerpf(opening,1.0,smoothstep(.159,.177,front))
 var nape := (1.-neck)*smoothstep(.153,.159,front)*clampf((point.y-.065)/.026,0.,1.)
 if neck>0.0 or nape>0.:
  var head := smoothstep(.177,.207,-point.z)
  var jaw := smoothstep(.193,.211,-point.z)*(1.0-smoothstep(.059,.078,point.y))
  # The fourth weight is free behind the jaw. Fold the top seam under
  # the rigid rim and lift the loose throat skin clear of the plastron.
  if front<.193 and point.y>.056:
   bones.append_array([0,1,2,NAPE])
   weights.append_array([1.-neck-nape,neck*(1.-head),neck*head,nape])
  elif front<.193:
   var throat := neck*(1.-head)*(1.-smoothstep(.033,.056,point.y))*(1.-smoothstep(.179,.193,front))
   bones.append_array([0,1,2,THROAT])
   weights.append_array([1.-neck,neck*(1.-head)-throat,neck*head,throat])
  else:
   bones.append_array([0,1,2,JAW])
   weights.append_array([1.0-neck,neck*(1.0-head),neck*head*(1.0-jaw),neck*head*jaw])
  return
 var tail := smoothstep(.143,.171,point.z)*(1.0-smoothstep(.016,.034,point.y))*(1.0-smoothstep(.013,.035,x))
 if tail>.0:
  bones.append_array([0,3,0,0])
  weights.append_array([1.0-tail,tail,0.0,0.0])
  return
 var rear := point.z>0.0
 var profile: Array = HIND if rear else FRONT
 var lateral_rim := .129*sqrt(maxf(.12,1.0-pow(point.z/.163,2.0)))
 var limb := (smoothstep(lateral_rim-.014,lateral_rim+.011,x)*
  (1.0-smoothstep(.023,.042,point.y))*smoothstep(.044,.080,x)*
  smoothstep(.063,.111,absf(point.z)))
 # The inner toes lie medial to the wrist. Bind them along the limb's
 # length so the whole web stays with its palm through the recovery arc.
 var depth := absf(point.z)
 var web := smoothstep(.093,.112,depth) if rear else smoothstep(.129,.155,depth)
 web *= smoothstep(.064,.085,x)*(1.0-smoothstep(.016,.032,point.y))
 limb = maxf(limb,web)
 var upper: Vector3 = profile[1]-profile[0]
 var forearm: Vector3 = profile[2]-profile[1]
 var relative: Vector3 = Vector3(x,point.y,point.z)-profile[1]
 var station := smoothstep(-.012,.013,relative.dot(upper.normalized()))
 station += smoothstep(-.014,.010,(relative-forearm).dot(forearm.normalized()))
 station = maxf(station,web*smoothstep(.103 if rear else .139,.127 if rear else .166,depth)*2.0)
 var joint := mini(floori(station),1)
 var next := station-joint
 var index := (2 if point.x>0.0 else 0)+(1 if rear else 0)
 var bone := FIRST_LIMB+index*LIMB_SIZE+joint
 var tip := 0.
 var toe := 0
 var distal := limb*next
 if rear and joint==1:
  # The toes point inwards and back from the ankle. Keep the middle of the
  # web on the palm and let each edge follow the toes on that side.
  var offset := Vector2(x-HIND_WEB_AT.x,point.z-HIND_WEB_AT.z)
  var along := offset.dot(HIND_WEB_AXIS)
  var across := offset.dot(Vector2(HIND_WEB_AXIS.y,-HIND_WEB_AXIS.x))
  tip = distal*smoothstep(.002,.016,along)*smoothstep(.001,.008,absf(across))*(
   smoothstep(.081,.094,x)*smoothstep(.120,.130,point.z)*(1.-smoothstep(.017,.025,point.y)))
  toe = FIRST_HIND_WEB+(2 if point.x>0.0 else 0)+(1 if across>0. else 0)
 bones.append_array([0,bone,bone+1,toe])
 weights.append_array([1.0-limb,limb-distal,distal-tip,tip])
