extends RefCounted
## The Downloads mouse was modeled upright. Keep that pose and fit a second
## pose for travel, with the original coat, paws and tail on both poses.
const SOURCE := "field-mouse"
const SOURCE_SPAN := 1.902
const SOURCE_CENTER := Vector3(.247,0.,0.)
const SOLE := -.944
const CENTER := Vector3(0.,SOLE,.132)
const HIP := Vector3(0.,-.550,-.320)
const WALK := Basis(Vector3.RIGHT,.68)
const SIT_OFFSET := Vector3(0.,-.074,-.798)
const OLD_FRONT := Vector3(.113,-.296,.650)
const OLD_HIND := Vector3(.323,-.830,.399)
const FORE := Vector3(.215,-.895,.658)
const HIND := Vector3(.294,-.905,-.401)
const NECK := Vector3(0.,.089,.544)
const NOSE := Vector3(-.015,.200,.936)
const CHEEK := Vector3(.091,.178,.827)
const PAIR := [
 Vector3(.242,-.775,-.345),Vector3(.236,-.779,-.530),Vector3(.179,-.787,-.700),
 Vector3(.032,-.805,-.840),Vector3(-.151,-.810,-.878),Vector3(-.348,-.816,-.852),
 Vector3(-.518,-.821,-.753),Vector3(-.632,-.827,-.598),Vector3(-.681,-.833,-.420),
 Vector3(-.684,-.837,-.250),Vector3(-.645,-.841,-.065),Vector3(-.549,-.845,.131),
 Vector3(-.435,-.849,.248),Vector3(-.337,-.851,.299),
]


static func fitted_mesh(mesh: Mesh) -> Mesh:
 var data := mesh.surface_get_arrays(0)
 var original: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
 var tangents: PackedFloat32Array = data[Mesh.ARRAY_TANGENT]
 var body_pose := PackedFloat32Array()
 var up_pose := PackedFloat32Array()
 var bones := PackedFloat32Array()
 for i in original.size():
  var source := original[i]-SOURCE_CENTER
  var normal := normals[i]
  var side := signf(source.x)
  var width := absf(source.x)
  var trunk := body(source)
  # Lift the belly between the planted paws with a smooth clearance curve.
  var belly := trunk.y+.788
  trunk.y = -.788+.5*(belly+sqrt(belly*belly+.0032))
  var front := smoothstep(.026,.063,width)*(1.-smoothstep(.266,.361,width))*\
   smoothstep(.434,.593,source.z)*(1.-smoothstep(-.144,-.066,source.y))
  var rear := smoothstep(.159,.291,width)*(1.-smoothstep(-.789,-.582,source.y))*\
   smoothstep(-.393,-.17,source.z)
  var front_shift := FORE-body(OLD_FRONT)
  front_shift.x *= side
  var front_point := body(source)+front_shift
  var foot := source-OLD_HIND*Vector3(side,1.,1.)
  var rear_point := HIND*Vector3(side,1.,1.)+Vector3(foot.x*.87,foot.y+.16*foot.z,foot.z*.77)
  var moved := trunk.lerp(front_point,front).lerp(rear_point,rear)
  var tail := _tail_at(source+SOURCE_CENTER)
  var u := tail.x
  var tail_mask := tail.y
  var rotation := Quaternion.IDENTITY
  if tail_mask>0.:
   var j := mini(PAIR.size()-2,floori(u))
   var t := u-j
   var start: Vector3 = PAIR[j]
   var end: Vector3 = PAIR[j+1]
   var along := u/(PAIR.size()-1)
   var straight := _tail_path(along)
   var axis := (_tail_path(along+.011)-_tail_path(along-.011)).normalized()
   rotation = Quaternion((end-start).normalized(),axis)
   var local := source+SOURCE_CENTER-start.lerp(end,t)
   moved = moved.lerp(straight+rotation*local*.82,tail_mask)
  var limb := maxf(front,rear)*(1.-tail_mask)
  var leg := 0 if front>=rear else 2
  leg += int(side>0.)
  var sole := (1.-smoothstep(-.876,-.748,moved.y))*limb
  var head := smoothstep(.363,.721,source.z+.42*source.y)*smoothstep(-.102,.215,source.y)
  var sit := source+SIT_OFFSET
  var walk_normal := (WALK*normal).lerp(normal,.82*rear).lerp(rotation*normal,tail_mask).normalized()
  original[i] = moved
  normals[i] = walk_normal
  if not tangents.is_empty():
   var k := i*4
   var tangent := Vector3(tangents[k],tangents[k+1],tangents[k+2])
   var direction := (WALK*tangent).lerp(tangent,.82*rear).lerp(rotation*tangent,tail_mask).normalized()
   tangents[k] = direction.x
   tangents[k+1] = direction.y
   tangents[k+2] = direction.z
  body_pose.append_array(PackedFloat32Array([sit.x,sit.y,sit.z,u/(PAIR.size()-1)]))
  up_pose.append_array(PackedFloat32Array([normal.x,normal.y,normal.z,tail_mask]))
  bones.append_array(PackedFloat32Array([float(leg),limb,sole,head]))
 data[Mesh.ARRAY_VERTEX] = original
 data[Mesh.ARRAY_NORMAL] = normals
 data[Mesh.ARRAY_TANGENT] = tangents
 data[Mesh.ARRAY_CUSTOM0] = body_pose
 data[Mesh.ARRAY_CUSTOM1] = up_pose
 data[Mesh.ARRAY_CUSTOM2] = bones
 var result := ArrayMesh.new()
 var channels := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
 channels |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
 channels |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},channels)
 result.surface_set_material(0,mesh.surface_get_material(0))
 return result


static func body(point: Vector3) -> Vector3:
 var level := WALK*(point-HIP)+HIP
 level.x *= .89
 return level


static func _tail_path(t: float) -> Vector3:
 var root := body(PAIR[0]-SOURCE_CENTER)
 return root+Vector3(-.29*t+.16*sin(PI*t),-.126*smoothstep(0.,.78,t)+.043*t,-1.392*t)


static func _tail_at(point: Vector3) -> Vector2:
 if point.y>-.676 or point.z>.337:return Vector2.ZERO
 var distance := INF
 var at := 0.
 for j in PAIR.size()-1:
  var root: Vector3 = PAIR[j]
  var line: Vector3 = PAIR[j+1]-root
  var t := clampf((point-root).dot(line)/line.length_squared(),0.,1.)
  var error := point.distance_squared_to(root+t*line)
  if error<distance:
   distance = error
   at = j+t
 var along := at/(PAIR.size()-1)
 var radius := lerpf(.139,.047,along)
 var blend := (1.-smoothstep(radius*.88,radius*1.12,sqrt(distance)))*smoothstep(.0,.12,along)
 return Vector2(at,blend)
