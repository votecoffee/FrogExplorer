extends RefCounted

const JOIN_DISTANCE := .0012
const JOIN_DISTANCE_SQUARED := JOIN_DISTANCE*JOIN_DISTANCE

static func join_edges(arrays: Array) -> int:
 var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
 var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
 var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
 var rims := {}
 for offset in range(0,indices.size(),3):
  for side in 3:
   var a := indices[offset+side]
   var b := indices[offset+(side+1)%3]
   if not _coat_region(points[a]) or not _coat_region(points[b]):continue
   # Interior edges come in opposing pairs. UV islands can leave two
   # separate copies of the exposed edge after decimation.
   if not rims.erase(Vector2i(b,a)):rims[Vector2i(a,b)] = true

 var bins := {}
 var directions: Dictionary[Vector2i, Vector3] = {}
 for edge: Vector2i in rims:
  var cell := _edge_cell(edge,points)
  if not bins.has(cell):bins[cell] = []
  bins[cell].append(edge)
  directions[edge] = (points[edge.y]-points[edge.x]).normalized()
 var empty_bin: Array[Vector2i] = []
 var mates: Dictionary[Vector2i, Vector2i] = {}
 for edge: Vector2i in rims:
  var cell := _edge_cell(edge,points)
  var best := 2.*JOIN_DISTANCE_SQUARED
  for x in range(-1,2):
   for y in range(-1,2):
    for z in range(-1,2):
     for other: Vector2i in bins.get(cell+Vector3i(x,y,z),empty_bin):
      if edge==other or directions[edge].dot(directions[other])>-.75:continue
      if normals[edge.x].dot(normals[other.y])<.63 or normals[edge.y].dot(normals[other.x])<.63:continue
      var first := points[edge.x].distance_squared_to(points[other.y])
      var second := points[edge.y].distance_squared_to(points[other.x])
      if maxf(first,second)>JOIN_DISTANCE_SQUARED or first+second>=best:continue
      best = first+second
      mates[edge] = other

 var parents := {}
 var joined := 0
 for edge: Vector2i in mates:
  var other := mates[edge]
  # Mutual matches keep the thin edges of the lips and eyelids separate.
  if mates.get(other)!=edge or edge.x>other.x or (edge.x==other.x and edge.y>=other.y):continue
  _join_vertices(parents,edge.x,other.y)
  _join_vertices(parents,edge.y,other.x)
  joined += 1

 var groups := {}
 for index: int in parents:
  var family := _root(parents,index)
  if not groups.has(family):groups[family] = []
  groups[family].append(index)
 for group: Array in groups.values():
  var position := Vector3.ZERO
  var normal := Vector3.ZERO
  for index: int in group:
   position += points[index]
   normal += normals[index]
  position /= float(group.size())
  normal = normal.normalized()
  for index: int in group:
   points[index] = position
   normals[index] = normal
   # The normal map still uses the original UV island's tangent and handedness.
   var offset := index*4
   var tangent := Vector3(tangents[offset],tangents[offset+1],tangents[offset+2])
   var projected := tangent.slide(normal).normalized()
   for axis in 3:tangents[offset+axis] = projected[axis]
 arrays[Mesh.ARRAY_VERTEX] = points
 arrays[Mesh.ARRAY_NORMAL] = normals
 arrays[Mesh.ARRAY_TANGENT] = tangents
 return joined

static func _coat_region(point: Vector3) -> bool:
 # Keep the lower limbs and the source tail out of the repair.
 return point.y>.39 and point.z<.275

static func _edge_cell(edge: Vector2i, points: PackedVector3Array) -> Vector3i:
 return Vector3i(((points[edge.x]+points[edge.y])*(.5/JOIN_DISTANCE)).floor())

static func _root(parents: Dictionary, index: int) -> int:
 while int(parents.get(index,index))!=index:index = parents[index]
 return index

static func _join_vertices(parents: Dictionary, a: int, b: int) -> void:
 if a==b:return
 var first := _root(parents,a)
 var second := _root(parents,b)
 if first==second:return
 parents[second] = first
 parents[first] = first
