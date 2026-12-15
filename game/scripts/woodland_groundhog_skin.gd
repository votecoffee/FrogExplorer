extends RefCounted
## Repose the original upright groundhog without replacing its geometry or UVs.
## Keep the source rest position and normal on each vertex for the lookout pose.
const FORE_SHIFT := .67
const HIP := Vector2(-.705,.290)
const NECK := Vector2(.60,.659)
const TAIL_ROOT := Vector2(-.639,-.233)


static func fitted_mesh(mesh: Mesh) -> Mesh:
 var data := mesh.surface_get_arrays(0)
 var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
 var tangents: PackedFloat32Array = data[Mesh.ARRAY_TANGENT] if data[Mesh.ARRAY_TANGENT]!=null else PackedFloat32Array()
 var upright := PackedFloat32Array()
 var upright_normals := PackedFloat32Array()
 var has_tangents := tangents.size()==4*vertices.size()
 upright.resize(vertices.size()*3)
 upright_normals.resize(vertices.size()*3)
 for i in vertices.size():
  var original := vertices[i]
  var normal := normals[i]
  var t := i*4
  var tangent := Vector3(tangents[t],tangents[t+1],tangents[t+2]) if has_tangents else normal.cross(Vector3.UP).normalized()
  if tangent.length_squared()<.25:tangent = normal.cross(Vector3.RIGHT).normalized()
  var bitangent := normal.cross(tangent)
  var fitted_tangent := (_walk(original+.001*tangent)-_walk(original-.001*tangent)).normalized()
  var fitted_bitangent := (_walk(original+.001*bitangent)-_walk(original-.001*bitangent)).normalized()
  var fitted_normal := fitted_tangent.cross(fitted_bitangent).normalized()
  vertices[i] = _walk(original)
  if not fitted_normal.is_zero_approx():
   normals[i] = fitted_normal
   if has_tangents:
    tangents[t] = fitted_tangent.x
    tangents[t+1] = fitted_tangent.y
    tangents[t+2] = fitted_tangent.z
  var offset := i*3
  upright[offset] = original.x
  upright[offset+1] = original.y
  upright[offset+2] = original.z-FORE_SHIFT
  upright_normals[offset] = normal.x
  upright_normals[offset+1] = normal.y
  upright_normals[offset+2] = normal.z
 data[Mesh.ARRAY_VERTEX] = vertices
 data[Mesh.ARRAY_NORMAL] = normals
 data[Mesh.ARRAY_TANGENT] = tangents if has_tangents else null
 data[Mesh.ARRAY_CUSTOM0] = upright
 data[Mesh.ARRAY_CUSTOM1] = upright_normals
 var result := ArrayMesh.new()
 var format := (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
 format |= Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},format)
 result.surface_set_material(0,mesh.surface_get_material(0))
 return result


static func _walk(point: Vector3) -> Vector3:
 var y := point.y
 var z := point.z
 var x := absf(point.x)
 var roll := 1.16*smoothstep(-.82,-.44,y)*smoothstep(-.64,-.16,z)
 var body := (Vector2(y,z)-HIP).rotated(roll)+HIP
 var neck := (NECK-HIP).rotated(1.16)+HIP
 body = (body-neck).rotated(-.78*smoothstep(.23,.68,y))+neck
 var tail := 1.-smoothstep(-.50,-.175,z)
 var droop := -.47*tail*smoothstep(-.76,-.40,y)
 body = (body-TAIL_ROOT).rotated(droop)+TAIL_ROOT
 var hand := smoothstep(.197,.254,x)*smoothstep(.625,.679,z)
 hand *= (1.-smoothstep(.235,.33,y))*smoothstep(-.17,-.06,y)
 body.x -= hand*.126
 var heel := (1.-smoothstep(-.851,-.733,y))*smoothstep(.090,.185,x)*smoothstep(.289,.455,z)
 var soles := maxf(heel,hand*(1.-smoothstep(.10,.27,y)))
 var belly := -.743+.067*smoothstep(.076,.43,x)
 body.x += maxf(0.,belly-body.x)*(1.-soles)*smoothstep(-.801,-.18,body.y)
 var ribcage := smoothstep(-.79,-.35,y)*(1.-smoothstep(.31,.66,y))*smoothstep(-.19,.14,z)
 body.x += .121*ribcage*(1.-soles)
 body.x += .058*smoothstep(.16,.53,y)*smoothstep(.43,.79,z)
 body.x = lerpf(body.x,-.59+(body.x+.59)*.64,tail)
 # The hanging fingertips are the leading edge of the sole after the arm
 # unfolds. Flatten only their ends and bring them level with the heel.
 var toe := hand*(1.-smoothstep(-.022,.096,y))
 body.x = lerpf(body.x,-.876,toe*.76)
 body.y += .120*toe
 body.x = maxf(body.x,-.884)
 body.y += .62*(1.-smoothstep(-.933,-.206,z))-.137*smoothstep(-.17,.64,y)
 return Vector3(point.x,body.x,body.y-FORE_SHIFT)
