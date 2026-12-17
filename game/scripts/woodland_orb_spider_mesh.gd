extends RefCounted
## Retarget banded leg triangles from the Downloads model around its original
## abdomen and cephalothorax. This source has three branches on each side.
const SOURCE := "garden-orb-weaver-spider"
const KIND := 11
const SOLE := -.351
const MID := .412
const DONOR_BANDS := [.115,.236,.442,.568,.752,.945]
const DONOR_XZ := [
 Vector2(.316,.241),Vector2(.398,.354),Vector2(.485,.490),
 Vector2(.499,.526),Vector2(.521,.568),Vector2(.518,.584),
]
# The centerlines run hip, knee and tarsus. Two neighbors along each
# diagonal stay close enough to form the species' characteristic X.
const LEGS := [
 [Vector3(.107,-.048,.108),Vector3(.361,.065,.465),Vector3(.592,SOLE,.898),.090],
 [Vector3(.155,-.060,.004),Vector3(.458,.049,.391),Vector3(.742,SOLE,.766),.091],
 [Vector3(.151,-.062,-.107),Vector3(.453,.059,-.383),Vector3(.766,SOLE,-.687),.090],
 [Vector3(.100,-.050,-.172),Vector3(.353,.076,-.479),Vector3(.589,SOLE,-.857),.086],
]

var positions := PackedVector3Array()
var normals := PackedVector3Array()
var uv := PackedVector2Array()
var tangents := PackedFloat32Array()
var skin := PackedFloat32Array()
var triangles := PackedInt32Array()


static func fit(mesh: Mesh) -> Mesh:
 var result := new()
 var arrays := mesh.surface_get_arrays(0)
 result._build(arrays)
 var output := []
 output.resize(Mesh.ARRAY_MAX)
 output[Mesh.ARRAY_VERTEX] = result.positions
 output[Mesh.ARRAY_NORMAL] = result.normals
 output[Mesh.ARRAY_TEX_UV] = result.uv
 output[Mesh.ARRAY_TANGENT] = result.tangents
 output[Mesh.ARRAY_CUSTOM0] = result.skin
 output[Mesh.ARRAY_INDEX] = result.triangles
 var rigged := ArrayMesh.new()
 var format := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
 rigged.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,output,[],{},format)
 rigged.surface_set_material(0,mesh.surface_get_material(0))
 return rigged


func _build(arrays: Array) -> void:
 var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var normal: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
 var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
 var tangent: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
 var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
 var body_map := {}
 var body_points := {}
 var boundary := {}
 var donors: Array[PackedInt32Array] = [PackedInt32Array(),PackedInt32Array()]
 for first in range(0,indices.size(),3):
  var a := indices[first]
  var b := indices[first+1]
  var c := indices[first+2]
  var point := v[a]
  var side := signf(point.x)
  var stripe := signf(point.z)
  if _donor(v[a],side,stripe) and _donor(v[b],side,stripe) and _donor(v[c],side,stripe):
   var branch := 0 if side<0. else 1
   # Use both original front lobes on each side. Their banding differs subtly.
   donors[branch].append_array(PackedInt32Array([a,b,c]))
  if _body_only(v[a]) and _body_only(v[b]) and _body_only(v[c]):
   for i in [a,b,c]:
    if not body_map.has(i):
     var original := _upright(v[i])
     var corrected_normal := _upright(normal[i])/Vector3(1.,.83*.83,1.)
     var vertex := _put(original,corrected_normal,uvs[i],_upright(_tangent(tangent,i)),tangent[i*4+3],0,0.,0.)
     # UV seams can duplicate vertices in the imported surface.
     var point_key := Vector3i((original*100000.).round())
     if not body_points.has(point_key):body_points[point_key] = vertex
     body_map[i] = Vector2i(vertex,body_points[point_key])
    triangles.append(body_map[i].x)
   _edge(boundary,body_map[a],body_map[b])
   _edge(boundary,body_map[b],body_map[c])
   _edge(boundary,body_map[c],body_map[a])
 _cap_body_cuts(boundary)
 for side in 2:
  for leg in 4:
   var leg_map := {}
   for offset in range(0,donors[side].size(),3):
    var a := donors[side][offset]
    # Alternate the two source branches for slightly different banding.
    if (v[a].z>0.)!=(leg%2==0):continue
    for j in 3:
     var i := donors[side][offset+j]
     if not leg_map.has(i):
      leg_map[i] = _append_leg(v[i],normal[i],uvs[i],_tangent(tangent,i),tangent[i*4+3],leg,side)
     triangles.append(leg_map[i])


static func _edge(boundary: Dictionary, a: Vector2i, b: Vector2i) -> void:
 var key := Vector2i(a.y,b.y)
 var reversed := Vector2i(b.y,a.y)
 if boundary.has(reversed):boundary.erase(reversed)
 else:boundary[key] = Vector2i(a.x,b.x)


func _cap_body_cuts(boundary: Dictionary) -> void:
 # The source surface is closed. Only the trimmed leg roots leave open
 # loops. Fill them with the original color and normals from each border.
 var next := {}
 for edge: Vector2i in boundary:
  next[edge.x] = edge.y
 var seen := {}
 for first: int in next:
  if seen.has(first):continue
  var ring := PackedInt32Array()
  var point := first
  while next.has(point) and not seen.has(point):
   seen[point] = true
   ring.append(point)
   point = next[point]
  if point!=first or ring.size()<3:continue
  var center := Vector3.ZERO
  var normal := Vector3.ZERO
  for item in ring:
   center += positions[item]
   normal += normals[item]
  normal = normal.normalized()
  center = center/ring.size()+normal*.013
  for i in ring.size():
   var pair: Vector2i = boundary[Vector2i(ring[i],ring[(i+1)%ring.size()])]
   var tex := (uv[pair.x]+uv[pair.y])*.5 if uv[pair.x].distance_to(uv[pair.y])<.08 else uv[pair.x]
   var middle := _put(center,normal,tex,_tangent(tangents,pair.x),tangents[pair.x*4+3],0,0.,0.)
   triangles.append_array(PackedInt32Array([pair.y,pair.x,middle]))


static func _upright(value: Vector3) -> Vector3:
 return Vector3(-value.x,-value.z*.83,-value.y)


static func _body_only(point: Vector3) -> bool:
 var x := absf(point.x)
 if point.y<-.035 and x>.147 and absf(point.z)>.126:return false
 # Keep the orange leg bases under the abdomen. The protruding sections
 # run up the source Y axis along the side of the patterned abdomen.
 var abdomen_edge := .386-.090*smoothstep(.45,.72,point.y)-.075*(1.-smoothstep(.19,.43,point.y))
 return not (point.y>.159 and x>abdomen_edge and point.z>-.315)


static func _donor(point: Vector3, side: float, stripe: float) -> bool:
 return point.x*side>.212 and point.z*stripe>.159 and point.y<-.115


func _append_leg(raw: Vector3, n: Vector3, tex: Vector2, tangent: Vector3, handedness: float, leg: int, half: int) -> int:
 var side := -1. if half==0 else 1.
 var stripe := signf(raw.z)
 var along := clampf(-raw.y,DONOR_BANDS[0],DONOR_BANDS[-1])
 var t := inverse_lerp(DONOR_BANDS[0],DONOR_BANDS[-1],along)
 var original := _donor_axis(along)
 var donor_pos := Vector3(original.x*side,-along,original.y*stripe)
 var prev := _donor_axis(maxf(DONOR_BANDS[0],along-.015))
 var next := _donor_axis(minf(DONOR_BANDS[-1],along+.015))
 var donor_up := Vector3((next.x-prev.x)*side,-.030,(next.y-prev.y)*stripe).normalized()
 var old_frame := _frame(donor_up,donor_up.cross(Vector3.FORWARD))
 var at := _leg_axis(leg,t,side)
 var direction := (_leg_axis(leg,t+.012,side)-_leg_axis(leg,t-.012,side)).normalized()
 var frame := _frame(direction,Vector3.UP.cross(direction))
 var rotation := frame*old_frame.transposed()
 var section_scale := .78+.08*sin(t*PI)
 var vertex := at+rotation*(raw-donor_pos)*section_scale
 var weight := smoothstep(0.,.69,t)
 return _put(vertex,rotation*n,tex,rotation*tangent,handedness,half*4+leg,weight,smoothstep(.33,.67,t))


static func _frame(flow: Vector3, across: Vector3) -> Basis:
 var lateral := across.normalized()
 return Basis(lateral,-flow,-lateral.cross(flow))


static func _leg_axis(leg: int, t: float, side: float) -> Vector3:
 var row: Array = LEGS[leg]
 var hip: Vector3 = row[0]
 var knee: Vector3 = row[1]
 var sole: Vector3 = row[2]
 var before := hip.lerp(knee,t/MID)
 var after := knee.lerp(sole,(t-MID)/(1.-MID))
 var point := before.lerp(after,smoothstep(MID-.035,MID+.038,t))
 point.x *= side
 return point


static func _donor_axis(at: float) -> Vector2:
 for i in range(1,DONOR_BANDS.size()):
  if at<=float(DONOR_BANDS[i]):
   var portion := inverse_lerp(DONOR_BANDS[i-1],DONOR_BANDS[i],at)
   return DONOR_XZ[i-1].lerp(DONOR_XZ[i],portion)
 return DONOR_XZ[-1]


static func _tangent(row: PackedFloat32Array, index: int) -> Vector3:
 return Vector3(row[index*4],row[index*4+1],row[index*4+2])


func _put(vertex: Vector3, normal: Vector3, tex: Vector2, tangent: Vector3,
  handedness: float, bone: int, weight: float, distal: float) -> int:
 var index := positions.size()
 positions.append(vertex)
 normals.append(normal.normalized())
 uv.append(tex)
 var direction := tangent.normalized()
 tangents.append_array(PackedFloat32Array([direction.x,direction.y,direction.z,handedness]))
 skin.append_array(PackedFloat32Array([bone,weight,distal,0.]))
 return index
