extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const MODEL_PATH := "res://assets/woodland/virginia_opossum.glb"
const BODY_HEIGHT := .151
const SCALE := Vector3(-.235,.266,-.370)
const OFFSET := Vector3(-.032,.16032,.009)
const SKULL := Vector3(0,.164,-.229)
const JAW := Vector3(0,.105,-.263)
# These landmarks are measured on the supplied mesh after it is placed on the ground.
const FRONT := [Vector3(.060,.148,-.146),Vector3(.053,.067,-.117),Vector3(.048,.024,-.157)]
const REAR := [Vector3(.067,.154,.103),Vector3(.058,.073,.064),Vector3(.052,.025,.095)]
const TAIL := [Vector3(.007,.144,.191),Vector3(.001,.145,.227),Vector3(-.023,.138,.291),
 Vector3(-.081,.120,.349),Vector3(-.136,.107,.310),Vector3(-.158,.100,.249),
 Vector3(-.144,.108,.179)]
const TAIL_START := 3
# Relative changes of tangent in the tightly curled source tail, from the
# rump out to the tip. Leave some curvature in the last two caudal joints.
const TAIL_REST_YAW := [.34,.43,1.31,.58,.26,.0]

static var mesh: ArrayMesh


# The downloaded model and the authored loft both use two flexing sections
# of spine. Only trunk weights are redistributed. Limb and skull weights stay
# on their own joints, including the short hairs on the outside of the coat.
const SPINE_AT := Vector3(0,.012,0)

static func _spine(body: Node3D, skeleton: Skeleton3D) -> Array[Node3D]:
 return [_joint(body,skeleton,"Thorax",0,SPINE_AT),_joint(body,skeleton,"Lumbar",0,SPINE_AT)]

static func fit_spine(rig: Dictionary) -> void:
 if rig.has("spine"):return
 var skeleton := Skeleton3D.new()
 rig.body.add_child(skeleton)
 skeleton.add_bone("Trunk")
 rig.spine = _spine(rig.body,skeleton)
 skeleton.reset_bone_poses()
 for coat: MeshInstance3D in rig.coats:
  var arrays := coat.mesh.surface_get_arrays(0)
  var count: int = arrays[Mesh.ARRAY_VERTEX].size()
  var bones := PackedInt32Array()
  var weights := PackedFloat32Array()
  bones.resize(count*4)
  weights.resize(count*4)
  for index in count:weights[index*4] = 1.
  _spine_weights(arrays[Mesh.ARRAY_VERTEX],bones,weights,1)
  arrays[Mesh.ARRAY_BONES] = bones
  arrays[Mesh.ARRAY_WEIGHTS] = weights
  var surface := coat.mesh.surface_get_material(0)
  var skinned := ArrayMesh.new()
  skinned.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  skinned.surface_set_material(0,surface)
  coat.mesh = skinned
  coat.skeleton = coat.get_path_to(skeleton)
  coat.skin = skeleton.create_skin_from_rest_transforms()
  coat.extra_cull_margin = .11

static func _spine_weights(points: PackedVector3Array, bones: PackedInt32Array,
                           weights: PackedFloat32Array, chest: int) -> void:
 for index in points.size():
  var slot := 4*index
  if bones[slot]!=0 or weights[slot]<=0.:continue
  var z := points[index].z
  var bend := smoothstep(.0,.144,absf(z))
  var section := chest+int(z>0)
  if bend>=1. or weights[slot+3]>0.:
   bones[slot] = section
   continue
  bones[slot+3] = section
  weights[slot+3] = weights[slot]*bend
  weights[slot] *= 1.-bend

static func build_if_available(animal: Node3D) -> Dictionary:
 if mesh==null:
  mesh = _build_mesh()
 if mesh==null:
  return {}
 var body := Node3D.new()
 body.name = "ImportedBody"
 body.position.y = BODY_HEIGHT
 animal.add_child(body)
 var skeleton := Skeleton3D.new()
 skeleton.name = "OpossumSkeleton"
 body.add_child(skeleton)
 skeleton.add_bone("Trunk")
 var body_origin := Vector3.UP*BODY_HEIGHT
 var head := _joint(body,skeleton,"Skull",0,SKULL-body_origin)
 var jaw := _joint(head,skeleton,"Mandible",1,JAW-SKULL)
 var tail := _joint(body,skeleton,"TailBase",0,TAIL[0]-body_origin)
 var tail_links: Array[Node3D] = []
 var parent: Node3D = tail
 for index in range(1,TAIL.size()):
  parent = _joint(parent,skeleton,"Caudal%d" % index,TAIL_START+index-1,TAIL[index]-TAIL[index-1])
  tail_links.append(parent)
 var legs: Array[Node3D] = []
 var paws: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  for hind: bool in [false,true]:
   var points := REAR if hind else FRONT
   var prefix := "Left" if side<0.0 else "Right"
   var mirror := Vector3(side,1,1)
   var start := skeleton.get_bone_count()
   var socket := _joint(body,skeleton,prefix+("Hip" if hind else "Shoulder"),0,points[0]*mirror-body_origin)
   socket.set_meta("rest_position",socket.position)
   var elbow := _joint(socket,skeleton,prefix+("Stifle" if hind else "Elbow"),start,(points[1]-points[0])*mirror)
   var palm := _joint(elbow,skeleton,prefix+("Ankle" if hind else "Wrist"),start+1,(points[2]-points[1])*mirror)
   legs.append(socket)
   paws.append(palm)
 var spine := _spine(body,skeleton)
 skeleton.reset_bone_poses()
 var visual := MeshInstance3D.new()
 visual.name = "SkinnedOpossum"
 visual.mesh = mesh
 visual.skin = skeleton.create_skin_from_rest_transforms()
 visual.extra_cull_margin = .14
 visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 body.add_child(visual)
 visual.skeleton = visual.get_path_to(skeleton)
 pose_tail(tail_links,0.0)
 return {"node":animal,"body":body,"head":head,"jaw":jaw,"tail":tail,"tail_links":tail_links,
  "legs":legs,"paws":paws,"spine":spine,"skeleton":skeleton,"mesh":visual,"step_distance":.046}


static func pose_tail(links: Array, bend: float) -> void:
 for index in links.size():
  var link: Node3D = links[index]
  link.rotation.y = TAIL_REST_YAW[index]+bend*(.10+.052*index)

static func _joint(parent: Node3D, skeleton: Skeleton3D, label: String, ancestor: int,
                   offset: Vector3) -> Node3D:
 var index := skeleton.get_bone_count()
 skeleton.add_bone(label)
 skeleton.set_bone_parent(index,ancestor)
 var joint := Meshes.LimbJoint.new()
 joint.name = label
 joint.position = offset
 parent.add_child(joint)
 skeleton.set_bone_rest(index,joint.transform)
 joint.bind_joint(skeleton,index)
 return joint


static func _build_mesh() -> ArrayMesh:
 if not ResourceLoader.exists(MODEL_PATH,"PackedScene"):
  return null
 var asset := load(MODEL_PATH) as PackedScene
 if asset==null:
  return null
 var instance := asset.instantiate()
 var source := instance as MeshInstance3D
 if source==null:
  var meshes := instance.find_children("*","MeshInstance3D",true,false)
  if not meshes.is_empty():
   source = meshes[0] as MeshInstance3D
 if source==null or source.mesh==null or source.mesh.get_surface_count()!=1:
  instance.free()
  return null
 var source_material := source.mesh.surface_get_material(0) as StandardMaterial3D
 var bounds := source.mesh.get_aabb()
 if (source_material==null or source_material.albedo_texture==null or
  not bounds.size.is_equal_approx(Vector3(1.1136451,1.2102172,1.897587))):
  instance.free()
  return null
 var arrays := source.mesh.surface_get_arrays(0)
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
 var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
 for index in vertices.size():
  var position := vertices[index]*SCALE+OFFSET
  # Lower the high arched back and taper the nose. Lift only the underside
  # of the fused chin so the independently hinged jaw seats below the palate.
  var t := clampf((-position.z-.263)/.069,0.0,1.0)
  var muzzle := t*t*(3.0-2.0*t)
  var slope := -6.0*t*(1.0-t)/.069
  var width := 1.0-.24*muzzle
  var depth := 1.0-.052*slope
  var cross_slope := -.24*position.x*slope
  var at := Vector3(position.x*width,position.y,position.z-.052*muzzle)
  var chin := smoothstep(.242,.293,-at.z)*(1.0-smoothstep(.35,.39,-at.z))
  var back := smoothstep(-.225,-.083,at.z)
  var height := 1.0-.30*chin*(1.0-smoothstep(.106,.145,at.y))-.29*back*smoothstep(.14,.20,at.y)
  at.y = .14+(at.y-.14)*height
  var pinna := smoothstep(.190,.225,at.y)*smoothstep(.030,.055,absf(at.x))
  pinna *= smoothstep(.204,.240,-at.z)*(1.0-smoothstep(.270,.29,-at.z))
  at.y += .016*pinna
  # End the fused tips at the metacarpals. Both rigs share the mobile toes.
  if at.y<.052:
   var wrist := -.174 if at.z<0. else .074
   var distal := minf(0.,at.z-wrist)
   at.z -= .84*distal*(1.-smoothstep(.024,.052,at.y))
  vertices[index] = at-Vector3.UP*BODY_HEIGHT
  var normal := normals[index]/SCALE
  normal.x /= width
  normal.y /= height
  normal.z = (normal.z-cross_slope*normal.x)/depth
  normals[index] = normal.normalized()
  if not tangents.is_empty():
   var address := index*4
   var tangent := Vector3(tangents[address],tangents[address+1],tangents[address+2])*SCALE
   tangent = Vector3(width*tangent.x+cross_slope*tangent.z,height*tangent.y,depth*tangent.z).normalized()
   tangents[address] = tangent.x
   tangents[address+1] = tangent.y
   tangents[address+2] = tangent.z
 arrays[Mesh.ARRAY_VERTEX] = vertices
 arrays[Mesh.ARRAY_NORMAL] = normals
 if not tangents.is_empty():
  arrays[Mesh.ARRAY_TANGENT] = tangents
 var material := source_material.duplicate() as StandardMaterial3D
 material.metallic = 0.0
 material.roughness = .88
 material.normal_scale = .38
 material.albedo_color = Color("#fff1e2")
 material.vertex_color_use_as_albedo = true
 var colors := PackedColorArray()
 for point in vertices:
  var coat := smoothstep(-.255,-.19,point.z)*(1.0-smoothstep(.17,.23,point.z))
  var soot := (1.0-smoothstep(-.074,.013,point.y))*coat
  var tint := Color.WHITE.lerp(Color("#797475"),soot)
  # Keep the pale face and naked tail legible in the clearing's direct sun.
  tint = tint.lerp(Color("#c7c4bc"),smoothstep(.217,.288,-point.z))
  if _is_tail_region(point+Vector3.UP*BODY_HEIGHT):
   tint = tint.lerp(Color("#bd988e"),smoothstep(.196,.249,point.z+.33*absf(point.x)))
  colors.append(tint)
 arrays[Mesh.ARRAY_COLOR] = colors
 var result := ArrayMesh.new()
 _add_surface(result,arrays,material)
 _add_guard_hairs(result,arrays,material)
 instance.free()
 return result


static func _add_surface(result: ArrayMesh, arrays: Array, material: Material) -> void:
 var bones := PackedInt32Array()
 var weights := PackedFloat32Array()
 for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
  _assign(vertex+Vector3.UP*BODY_HEIGHT,bones,weights)
 _spine_weights(arrays[Mesh.ARRAY_VERTEX],bones,weights,TAIL_START+TAIL.size()+12)
 arrays[Mesh.ARRAY_BONES] = bones
 arrays[Mesh.ARRAY_WEIGHTS] = weights
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 result.surface_set_material(result.get_surface_count()-1,material)


static func _assign(point: Vector3, bones: PackedInt32Array, weights: PackedFloat32Array) -> void:
 var neck_height := maxf(smoothstep(.048,.109,point.y),smoothstep(.219,.253,-point.z))
 var head := smoothstep(.175,.258,-point.z)*neck_height
 if head>0.0:
  bones.append_array([0,1,0,0])
  weights.append_array([1.0-head,head,0.0,0.0])
  return
 if _is_tail_region(point):
  var nearest := INF
  var section := 0
  var along := 0.0
  for index in TAIL.size()-1:
   var origin: Vector3 = TAIL[index]
   var segment: Vector3 = TAIL[index+1]-origin
   var t := clampf(segment.dot(point-origin)/segment.length_squared(),0.0,1.0)
   var distance := (origin+segment*t).distance_squared_to(point)
   if distance<nearest:
    nearest = distance
    section = index
    along = t
  if nearest<.00125:
   var fade := smoothstep(.189,.231,point.z) if section==0 else 1.0
   # Cross-fade at the joint itself, not halfway along the preceding bone.
   var joint := mini(section+int(along>=.5),TAIL.size()-1)
   var blend := smoothstep(-.48,.48,section+along-joint) if joint>0 else 0.0
   var start := TAIL_START+maxi(0,joint-1)
   bones.append_array([0,start,start+1,0])
   weights.append_array([1.0-fade,fade*(1.0-blend),fade*blend,0.0])
   return
 var rear := point.z>-.033
 var side := 2 if point.x>0.0 else 0
 var upper := TAIL_START+TAIL.size()+(side+int(rear))*3
 var side_gate := smoothstep(.017,.045,absf(point.x))
 var lower := 1.0-smoothstep(.048,.155,point.y)
 var fore_distance := absf(point.z+.138)
 var rear_distance := absf(point.z-.084)
 var in_leg := 1.0-smoothstep(.046,.091,rear_distance if rear else fore_distance)
 # The pads and all the toes move together, including toes that project forward of the leg.
 var foot := 1.0-smoothstep(.032,.053,point.y)
 var leg := lower*lerpf(in_leg*side_gate,1.0,foot)
 var elbow := 1.0-smoothstep(.044,.090,point.y)
 var paw := 1.0-smoothstep(.014,.035,point.y)
 bones.append_array([0,upper,upper+1,upper+2])
 weights.append_array([1.0-leg,leg*(1.0-elbow),leg*elbow*(1.0-paw),leg*elbow*paw])


static func _is_tail_region(point: Vector3) -> bool:
 return (point.z>.191 or point.x<-.109) and point.z>.156 and point.y>.077 and point.y<.182


static func _add_guard_hairs(result: ArrayMesh, arrays: Array, source_material: StandardMaterial3D) -> void:
 var coat := Forms.start()
 var image := source_material.albedo_texture.get_image()
 if image==null or (image.is_compressed() and image.decompress()!=OK):
  return
 var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
 var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
 var rng := RandomNumberGenerator.new()
 rng.seed = 39671
 for i in positions.size():
  var p := positions[i]
  if _is_tail_region(p+Vector3.UP*BODY_HEIGHT):
   continue
  var outward := normals[i]
  var drape := smoothstep(.27,.88,absf(outward.x))
  var coverage := smoothstep(-.088,-.018,p.y)*smoothstep(-.235,-.179,p.z)*(1.0-smoothstep(.167,.203,p.z))
  coverage *= smoothstep(-.81,-.25,outward.y)
  if rng.randf()>=coverage*lerpf(.68,.86,drape):
   continue
  var flow := (Vector3.BACK+Vector3.DOWN*(drape*1.35)+Vector3.RIGHT*rng.randf_range(-.27,.27)).slide(outward).normalized()
  var length := rng.randf_range(.008,.026)*(.5+.5*coverage)
  var width := length*rng.randf_range(.069,.12)
  var across := flow.cross(outward)*width
  var root := p-outward*.0015
  var crest := root+flow*length*.39+outward*length*.19
  var tip := root+flow*length+outward*length*rng.randf_range(.17,.39)
  var pixel := Vector2i(uv[i]*Vector2(image.get_size())).clamp(Vector2i.ZERO,image.get_size()-Vector2i.ONE)
  var base := (image.get_pixelv(pixel)*source_material.albedo_color).darkened(.03)
  var silver := base.lerp(Color("#dacfc0"),rng.randf_range(.20,.59)*maxf(.32,outward.y*.92))
  var points := PackedVector3Array([root,crest-across-outward*width,crest,crest+across-outward*width,tip])
  for index: int in [0,1,2,1,4,2,0,2,3,2,4,3]:
   coat.set_normal(outward)
   coat.set_color(silver if index==2 or index==4 else base.darkened(.08))
   coat.add_vertex(points[index])
 coat.index()
 var coat_mesh := coat.commit()
 var material := StandardMaterial3D.new()
 material.vertex_color_use_as_albedo = true
 material.cull_mode = BaseMaterial3D.CULL_DISABLED
 material.roughness = .94
 _add_surface(result,coat_mesh.surface_get_arrays(0),material)
