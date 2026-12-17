extends RefCounted
## Remove two disconnected shards and recover the second walking pair.
## The Downloads mesh has one grounded pair and folded raptorial forelegs.

const GAIT := Vector4(.202,.125,.73,.019)
const FORE := [Vector3(.103,.417,.325),Vector3(.211,.189,.448),Vector3(.269,.475,.644),.151]
const LEGS := [
 FORE,
 [Vector3(.112,-.264,.176),Vector3(.354,-.295,.322),Vector3(.607,-.941,.367),.102],
 [Vector3(.109,-.335,.165),Vector3(.395,-.312,-.159),Vector3(.735,-.944,-.306),.110],
]


static func recover_walking_pair(arrays: Array) -> void:
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
 var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
 var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
 var original_indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
 var indices := PackedInt32Array()
 var original := vertices.duplicate()
 var copied := {}
 for triangle in range(0,original_indices.size(),3):
  var a := original_indices[triangle]
  var b := original_indices[triangle+1]
  var c := original_indices[triangle+2]
  if floating_shard(original[a]) or floating_shard(original[b]) or floating_shard(original[c]):
   continue
  indices.append_array(PackedInt32Array([a,b,c]))
  if not (_walking_patch(original[a]) and _walking_patch(original[b]) and _walking_patch(original[c])):
   continue
  for vertex in [a,b,c]:
   if not copied.has(vertex):
    copied[vertex] = vertices.size()
    var point := original[vertex]
    var splay := smoothstep(.103,.53,absf(point.x))
    # Closer to the body and in front of the hind pair. Both reach the same sole.
    vertices.append(Vector3(point.x*.824,point.y+.075*(1.-splay),point.z+.184*splay))
    normals.append(_normal(normals[vertex],point,.184,.824))
    uvs.append(uvs[vertex])
    if not tangents.is_empty():
     _append_tangent(tangents,vertex,point,.184,.824)
   indices.append(copied[vertex])
 for i in original.size():
  var point := original[i]
  if not _walking_patch(point):continue
  var splay := smoothstep(.103,.53,absf(point.x))
  vertices[i].z -= .492*splay
  normals[i] = _normal(normals[i],point,-.492,1.)
  if not tangents.is_empty():
   var tangent := _tangent(tangents,i,point,-.492,1.)
   tangents[i*4] = tangent.x
   tangents[i*4+1] = tangent.y
   tangents[i*4+2] = tangent.z
 arrays[Mesh.ARRAY_VERTEX] = vertices
 arrays[Mesh.ARRAY_NORMAL] = normals
 arrays[Mesh.ARRAY_TANGENT] = tangents
 arrays[Mesh.ARRAY_TEX_UV] = uvs
 arrays[Mesh.ARRAY_INDEX] = indices


static func floating_shard(point: Vector3) -> bool:
 # Both clusters are separate from the forelegs, head and antennae.
 return absf(point.x)>.180 and point.y>.333 and point.z<.409


static func _walking_patch(point: Vector3) -> bool:
 return absf(point.x)>.103 and point.y<-.228 and point.z>.075 and point.z<.270


static func _shear(point: Vector3, swing: float) -> float:
 var span := .53-.103
 var x := clampf((absf(point.x)-.103)/span,0.,1.)
 return swing*signf(point.x)*6.*x*(1.-x)/span


static func _normal(direction: Vector3, point: Vector3, swing: float, width: float) -> Vector3:
 return Vector3((direction.x-_shear(point,swing)*direction.z)/width,direction.y,direction.z).normalized()


static func _tangent(data: PackedFloat32Array, i: int, point: Vector3, swing: float, width: float) -> Vector3:
 var offset := i*4
 return Vector3(data[offset]*width,data[offset+1],data[offset+2]+_shear(point,swing)*data[offset]).normalized()


static func _append_tangent(data: PackedFloat32Array, i: int, point: Vector3, swing: float, width: float) -> void:
 var tangent := _tangent(data,i,point,swing,width)
 data.append_array(PackedFloat32Array([tangent.x,tangent.y,tangent.z,data[i*4+3]]))
