extends RefCounted
## Align the diagonal Downloads mesh to its body axis and fit the bark soles.
const SOURCE := "cicada"
const KIND := 12
const DIAGONAL := .707106781
const UPRIGHT := Basis(Vector3(-1,0,0),Vector3(0,DIAGONAL,DIAGONAL),Vector3(0,DIAGONAL,-DIAGONAL))
const SOLE := -.357
const HINGE := Vector3(.247,.214,.326)
const LEGS := [
 [Vector3(.245,.081,.820),Vector3(.388,.044,.935),Vector3(.481,SOLE,.987),.104],
 [Vector3(.351,-.072,.547),Vector3(.418,-.064,.473),Vector3(.602,SOLE,.365),.096],
 [Vector3(.312,.040,.376),Vector3(.412,-.031,.168),Vector3(.632,SOLE,-.095),.104],
]

static var wings: Array[ArrayMesh] = []


static func upright(arrays: Array) -> void:
 var raw: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
 var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
 var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
 var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
 var vertices := PackedVector3Array()
 vertices.resize(raw.size())
 for i in raw.size():
  var point := UPRIGHT*raw[i]
  var leverage := smoothstep(.347,.460,absf(point.x))*smoothstep(.850,1.103,point.z)
  vertices[i] = point-Vector3(0.,.220,.153)*leverage
  normals[i] = UPRIGHT*normals[i]
  var tangent := UPRIGHT*_tangent(tangents,i)
  tangents[i*4] = tangent.x
  tangents[i*4+1] = tangent.y
  tangents[i*4+2] = tangent.z
 # The model has a short middle pair. Extend it using the full textured
 # rear legs so the new tarsi reach the same surface as the original ones.
 var mapped := {}
 var end := indices.size()
 for first in range(0,end,3):
  var a := indices[first]
  var b := indices[first+1]
  var c := indices[first+2]
  if not (_rear(vertices[a]) and _rear(vertices[b]) and _rear(vertices[c])):continue
  for i in [a,b,c]:
   if not mapped.has(i):
    var point := vertices[i]
    var distal := smoothstep(-.01,.34,-point.y)
    var side := signf(point.x)
    point.x = point.x*.90+.030*side
    point.y -= .040*(1.-distal)
    point.z += .258+.200*distal
    mapped[i] = vertices.size()
    vertices.append(point)
    normals.append(normals[i])
    uvs.append(uvs[i])
    var tangent := _tangent(tangents,i)
    tangents.append_array(PackedFloat32Array([tangent.x,tangent.y,tangent.z,tangents[i*4+3]]))
   indices.append(mapped[i])
 arrays[Mesh.ARRAY_VERTEX] = vertices
 arrays[Mesh.ARRAY_NORMAL] = normals
 arrays[Mesh.ARRAY_TEX_UV] = uvs
 arrays[Mesh.ARRAY_TANGENT] = tangents
 arrays[Mesh.ARRAY_INDEX] = indices


static func _rear(point: Vector3) -> bool:
 return absf(point.x)>.384 and point.y<.061 and point.z>-.115 and point.z<.313


static func _tangent(data: PackedFloat32Array, index: int) -> Vector3:
 var offset := index*4
 return Vector3(data[offset],data[offset+1],data[offset+2])


static func wing(mesh: Mesh, index: int) -> ArrayMesh:
 if wings.is_empty():
  wings = [_wing(mesh,-1.),_wing(mesh,1.)]
 return wings[index]


static func _wing(mesh: Mesh, side: float) -> ArrayMesh:
 var arrays := mesh.surface_get_arrays(0)
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
 var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
 var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
 var wing_surface := SurfaceTool.new()
 wing_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var flare := Basis(Vector3.UP,-1.40*side)
 var root := Vector3(side*HINGE.x,HINGE.y,HINGE.z)
 for first in range(0,indices.size(),3):
  var a := indices[first]
  var b := indices[first+1]
  var c := indices[first+2]
  var center := (vertices[a]+vertices[b]+vertices[c])/3.
  var facing := (normals[a]+normals[b]+normals[c]).normalized()
  if not _forewing(center,facing,side):continue
  # Unroll the tented membrane about the actual wing base. Copy the source
  # UVs so the dark margins and veins continue into the opened panel.
  for i in [a,b,c]:
   var point := vertices[i]-root
   point.y = point.y*.21+.032*sin(PI*clampf(-point.z/1.60,0.,1.))
   wing_surface.set_uv(uv[i])
   wing_surface.add_vertex(flare*point)
 wing_surface.generate_normals()
 wing_surface.index()
 return wing_surface.commit()


static func _forewing(point: Vector3, normal: Vector3, side: float) -> bool:
 var width := point.x*side
 var start := 1.-smoothstep(.12,.39,point.z)
 var membrane := point.y+width*.73>.224-.19*smoothstep(.68,1.21,-point.z)
 return width>.058 and width<.462 and start>.40 and normal.y>-.39 and membrane
