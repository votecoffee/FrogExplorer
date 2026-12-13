extends RefCounted


static func add(spider: Node3D, anchors := PackedVector3Array()) -> void:
 const SPOKES := 21
 const RINGS := 10
 var silk := ImmediateMesh.new()
 var thread := StandardMaterial3D.new()
 thread.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 thread.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 thread.vertex_color_use_as_albedo = true
 silk.surface_begin(Mesh.PRIMITIVE_LINES,thread)
 var rim := PackedVector3Array()
 for index in SPOKES:
  var direction := Vector2.from_angle(index*TAU/SPOKES)
  var edge := Vector3(direction.x*.25,direction.y*.27,-.013)
  rim.append(edge)
  _strand(silk,Vector3(0,0,-.013),edge,.39)
 for ring in range(1,RINGS+1):
  for index in SPOKES:
   var next := (index+1)%SPOKES
   var from := rim[index].lerp(Vector3(0,0,-.013),1.0-(ring-.40)/RINGS)
   var toward := rim[next].lerp(Vector3(0,0,-.013),1.0-(ring-.35)/RINGS)
   _strand(silk,from,toward,.28)
 for index in anchors.size():
  _strand(silk,rim[[7,3,12][index]],anchors[index],.48)
 for index in range(-9,9):
  var a := Vector3(.013*(-1 if index%2==0 else 1),index*.012,-.012)
  var b := Vector3(-a.x,(index+1)*.012,-.012)
  _strand(silk,a,b,.82)
 silk.surface_end()
 var web := MeshInstance3D.new()
 web.name = "OrbWeb"
 web.mesh = silk
 web.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 spider.add_child(web)


static func _strand(mesh: ImmediateMesh, from: Vector3, toward: Vector3, opacity: float) -> void:
 mesh.surface_set_color(Color(.86,.92,.92,opacity))
 mesh.surface_add_vertex(from)
 mesh.surface_add_vertex(toward)
