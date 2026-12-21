extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const MODEL_PATH := "res://assets/woodland/virginia_opossum.glb"
const BODY_HEIGHT := .151
const SKULL := Vector3(0,.164,-.229)
const JAW := Vector3(0,.105,-.263)
# These landmarks are measured on the supplied mesh after it is placed on the ground.
const FRONT := [Vector3(.060,.148,-.146),Vector3(.053,.067,-.117),Vector3(.048,.024,-.157)]
const REAR := [Vector3(.067,.154,.103),Vector3(.058,.073,.064),Vector3(.052,.025,.095)]
# Centres of cross-sections through the supplied tail, sampled at roughly
# 26 mm intervals. The source doubles back on itself at the rump.
const TAIL := [Vector3(.007,.144,.191),Vector3(.002,.145,.216),Vector3(-.0027,.1433,.2416),
 Vector3(-.0089,.1400,.2666),Vector3(-.0186,.1366,.2905),Vector3(-.0321,.1327,.3123),
 Vector3(-.0494,.1281,.3311),Vector3(-.0710,.1220,.3440),Vector3(-.0958,.1161,.3471),
 Vector3(-.1192,.1104,.3381),Vector3(-.1375,.1060,.3203),Vector3(-.1497,.1023,.2978),
 Vector3(-.1567,.1003,.2729),Vector3(-.1585,.0997,.2469),Vector3(-.1567,.1009,.2210),
 Vector3(-.1507,.1027,.1958),Vector3(-.146,.104,.181)]
const TAIL_START := 3
const PINNA_ROOTS := [Vector3(-.055,.206,-.232),Vector3(.055,.205,-.233)]
static var trailing_frames := _trailing_frames()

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
 var ears: Array[Node3D] = []
 for index in PINNA_ROOTS.size():
  var label := "LeftPinna" if index==0 else "RightPinna"
  ears.append(_joint(head,skeleton,label,1,PINNA_ROOTS[index]-SKULL))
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
  "legs":legs,"paws":paws,"ears":ears,"spine":spine,"skeleton":skeleton,"mesh":visual,"step_distance":.046}


# Unwind the original mesh in both pitch and yaw. Each frame sends a
# bind-pose segment into a shallow hanging curve relative to the pelvis.
static func _trailing_frames() -> Array[Basis]:
 var frames: Array[Basis] = []
 for index in range(1,TAIL.size()-1):
  var along := float(index)/(TAIL.size()-2)
  var axis: Vector3 = TAIL[index+1]-TAIL[index]
  var drop := .40*smoothstep(0.,.29,along)*(1.-smoothstep(.76,1.,along))
  var yaw := -.20+.33*along+.23*along*along
  var direction := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,drop)*Vector3.BACK
  frames.append(Basis.looking_at(direction,Vector3.UP)*Basis.looking_at(axis.normalized(),Vector3.UP).inverse())
 return frames

static func sculling_yaw(along: float, angle: float) -> float:
 # The pelvis leads the sweep. The narrower tip follows through the water.
 return (.14+.60*along)*sin(angle-.48-1.66*along)


static func pose_tail(links: Array, bend: float, swim_weight := 0., swim_angle := 0.) -> void:
 var parent := Basis.IDENTITY
 for index in trailing_frames.size():
  var along := float(index+1)/trailing_frames.size()
  var yaw := bend*along*(.34+.68*along)
  if swim_weight>0.:
   yaw = lerpf(yaw,sculling_yaw(along,swim_angle)-.22*along,swim_weight)
  var frame := Basis(Vector3.UP,yaw)*trailing_frames[index]
  var link: Node3D = links[index]
  link.basis = parent.transposed()*frame
  parent = frame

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
  bounds.size.distance_to(Vector3(.261707,.321918,.702107))>.0001):
  instance.free()
  return null
 var arrays := source.mesh.surface_get_arrays(0)
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
 var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
 for index in vertices.size():
  var position := vertices[index]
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
  var normal := normals[index]
  normal.x /= width
  normal.y /= height
  normal.z = (normal.z-cross_slope*normal.x)/depth
  normals[index] = normal.normalized()
  if not tangents.is_empty():
   var address := index*4
   var tangent := Vector3(tangents[address],tangents[address+1],tangents[address+2])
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
  tint = tint.lerp(Color("#aaa399"),smoothstep(.217,.288,-point.z))
  if _is_tail_region(point+Vector3.UP*BODY_HEIGHT):
   var from_rump := point.z+.55*absf(point.x)
   tint = tint.lerp(Color("#705d51"),smoothstep(.185,.232,from_rump))
   tint = tint.lerp(Color("#ad9d8e"),smoothstep(.227,.31,from_rump))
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
 var thorax := TAIL_START+TAIL.size()+12
 for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
  _assign(vertex+Vector3.UP*BODY_HEIGHT,thorax+2,bones,weights)
 _spine_weights(arrays[Mesh.ARRAY_VERTEX],bones,weights,thorax)
 arrays[Mesh.ARRAY_BONES] = bones
 arrays[Mesh.ARRAY_WEIGHTS] = weights
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 result.surface_set_material(result.get_surface_count()-1,material)


static func _assign(point: Vector3, first_ear: int, bones: PackedInt32Array, weights: PackedFloat32Array) -> void:
 var neck_height := maxf(smoothstep(.048,.109,point.y),smoothstep(.219,.253,-point.z))
 var head := smoothstep(.175,.258,-point.z)*neck_height
 if head>0.0:
  # Follow the thin ear cup and fade to the skull at the rooted edge.
  var pinna := smoothstep(.197,.237,point.y)*smoothstep(.036,.061,absf(point.x))
  pinna *= smoothstep(.187,.217,-point.z)*(1.-smoothstep(.271,.292,-point.z))
  var ear := first_ear+int(point.x>0.)
  bones.append_array([0,1,ear,0])
  weights.append_array([(1.-head)*(1.-pinna),head*(1.-pinna),pinna,0.])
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
   var fade := smoothstep(.189,.231,point.z) if section<2 else 1.0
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
 var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
 # The Mint mesh has many more vertices on the face and feet than on
 # the broad flanks. Scatter hairs by triangle area to fill out the coat
 # without growing a fringe along each UV seam.
 for tri in range(0,indices.size(),3):
  var a := indices[tri]
  var b := indices[tri+1]
  var c := indices[tri+2]
  var center := (positions[a]+positions[b]+positions[c])/3.
  if _is_tail_region(center+Vector3.UP*BODY_HEIGHT):continue
  var coverage := smoothstep(-.113,-.021,center.y)*smoothstep(-.268,-.203,center.z)*(1.-smoothstep(.17,.217,center.z))
  if coverage<=0.:continue
  var area := .5*(positions[b]-positions[a]).cross(positions[c]-positions[a]).length()
  var count := floori(area*coverage*24500.+rng.randf())
  for strand in count:
   var u := sqrt(rng.randf())
   var v := rng.randf()*u
   var p := positions[a]*(1.-u)+positions[b]*(u-v)+positions[c]*v
   var outward := (normals[a]*(1.-u)+normals[b]*(u-v)+normals[c]*v).normalized()
   if outward.y<-.69:continue
   var drape := smoothstep(.25,.88,absf(outward.x))
   var sweep := Vector3(rng.randf_range(-.38,.38),-.94*drape+rng.randf_range(-.31,.31),1.)
   var flow := sweep.slide(outward).normalized()
   var length := rng.randf_range(.010,.030)*(.47+.53*coverage)
   var width := length*rng.randf_range(.043,.087)
   var across := flow.cross(outward)*width
   var root := p-outward*.0013
   var crest := root+flow*length*.39+outward*length*.17
   var tip := root+flow*length+outward*length*rng.randf_range(.12,.38)
   var texel := uv[a]*(1.-u)+uv[b]*(u-v)+uv[c]*v
   var pixel := Vector2i(texel*Vector2(image.get_size())).clamp(Vector2i.ZERO,image.get_size()-Vector2i.ONE)
   var base := image.get_pixelv(pixel)*source_material.albedo_color
   base = base.darkened(rng.randf_range(.08,.34))
   var guard := Color("#b8afa4") if rng.randf()<.67 else Color("#37302b")
   var silver := base.lerp(guard,rng.randf_range(.21,.67))
   var points := PackedVector3Array([root,crest-across,crest,crest+across,tip])
   for index: int in [0,1,2,1,4,2,0,2,3,2,4,3]:
    coat.set_normal(outward)
    coat.set_color(silver if index==2 or index==4 else base)
    coat.add_vertex(points[index])
 coat.index()
 var coat_mesh := coat.commit()
 var material := StandardMaterial3D.new()
 material.vertex_color_use_as_albedo = true
 material.albedo_color = Color("#d6d3ce")
 material.metallic_specular = .13
 material.cull_mode = BaseMaterial3D.CULL_DISABLED
 material.roughness = .94
 _add_surface(result,coat_mesh.surface_get_arrays(0),material)
