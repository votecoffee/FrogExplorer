extends RefCounted
## One shared patch of tapered quills rooted against the downloaded coat.
const Surface := preload("res://shaders/woodland_porcupine_quills.gdshader")
static var quills: MultiMesh


static func add(model: MeshInstance3D) -> MultiMeshInstance3D:
 if quills==null:quills = _root_quills(model.mesh)
 var layer := MultiMeshInstance3D.new()
 layer.name = "DorsalQuills"
 layer.multimesh = quills
 layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var coat := ShaderMaterial.new()
 coat.shader = Surface
 layer.material_override = coat
 model.add_child(layer)
 return layer


static func _root_quills(source: Mesh) -> MultiMesh:
 var surface := source.surface_get_arrays(0)
 var points: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = surface[Mesh.ARRAY_NORMAL]
 var roots: Dictionary[Vector2i,int] = {}
 for i in points.size():
  var point := points[i]
  if point.y<.02 or point.z<-.495 or point.z>.48 or normals[i].y<.27:continue
  var cell := Vector2i(floori(point.x*16.),floori(point.z*18.))
  var previous := roots.get(cell,-1) as int
  if previous<0 or points[previous].y<point.y:roots[cell] = i
 var shaft := CylinderMesh.new()
 shaft.height = 1.
 shaft.top_radius = .002
 shaft.bottom_radius = .033
 shaft.radial_segments = 5
 shaft.rings = 0
 shaft.cap_bottom = false
 shaft.cap_top = false
 var layer := MultiMesh.new()
 layer.transform_format = MultiMesh.TRANSFORM_3D
 layer.mesh = shaft
 layer.instance_count = roots.size()
 var random := RandomNumberGenerator.new()
 random.seed = 531
 var index := 0
 for i in roots.values():
  var point := points[i]
  var dome := Vector3(point.x*2.2,1.,(point.z-.065)*.64).normalized()
  var up := dome.lerp(normals[i],.31).normalized()
  var back := (Vector3.FORWARD+Vector3.RIGHT*random.randf_range(-.25,.25)).slide(up).normalized()
  var right := up.cross(back).normalized()
  var length := random.randf_range(.118,.219)*lerpf(1.12,.81,smoothstep(-.18,.45,point.z))
  var basis := Basis(right,up,right.cross(up)).scaled(Vector3.ONE*length)
  layer.set_instance_transform(index,Transform3D(basis,point-up*.050))
  index+=1
 return layer
