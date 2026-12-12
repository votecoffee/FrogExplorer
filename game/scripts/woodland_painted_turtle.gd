extends RefCounted

const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const MODEL_PATH := "res://assets/woodland/painted_turtle.glb"
const NECK_AT := Vector3(0,.041,-.115)
const HEAD_AT := Vector3(0,.079,-.193)
const TAIL_AT := Vector3(0,.023,.129)
const LIMB_SIZE := 3
const FIRST_LIMB := 4
const JAW := FIRST_LIMB+4*LIMB_SIZE
# Shoulder/hip, elbow/knee and wrist/ankle in the normalized mesh.
const FRONT := [Vector3(.074,.035,-.107),Vector3(.106,.021,-.135),Vector3(.124,.008,-.163)]
const HIND := [Vector3(.073,.030,.100),Vector3(.103,.019,.121),Vector3(.126,.006,.138)]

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
 for point in vertices:
  _assign_vertex(point,bones,weights)
 arrays[Mesh.ARRAY_BONES] = bones
 arrays[Mesh.ARRAY_WEIGHTS] = weights
 var result := ArrayMesh.new()
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 result.surface_set_material(0,surface.mesh.surface_get_material(0))
 instance.free()
 return result

static func _assign_vertex(point: Vector3, bones: PackedInt32Array, weights: PackedFloat32Array) -> void:
 var x := absf(point.x)
 # Keep the carapace and plastron rigid across the neck opening.
 var front := -point.z
 var opening := smoothstep(.020,.034,point.y)*(1.0-smoothstep(.056,.071,point.y))
 var neck := smoothstep(.134,.161,front)*(1.0-smoothstep(.032,.054,x))
 neck *= lerpf(opening,1.0,smoothstep(.159,.177,front))
 if neck>0.0:
  var head := smoothstep(.177,.207,-point.z)
  var jaw := smoothstep(.193,.211,-point.z)*(1.0-smoothstep(.059,.078,point.y))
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
 var station := smoothstep(profile[1].x-.011,profile[1].x+.011,x)+smoothstep(profile[2].x-.009,profile[2].x+.008,x)
 var joint := mini(floori(station),1)
 var next := station-joint
 var index := (2 if point.x>0.0 else 0)+(1 if rear else 0)
 var bone := FIRST_LIMB+index*LIMB_SIZE+joint
 bones.append_array([0,bone,bone+1,0])
 weights.append_array([1.0-limb,limb*(1.0-next),limb*next,0.0])
