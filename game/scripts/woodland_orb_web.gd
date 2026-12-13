extends RefCounted

const Silk := preload("res://shaders/woodland_orb_silk.gdshader")


static func add(spider: Node3D, anchors := PackedVector3Array()) -> ShaderMaterial:
 const SPOKES := 21
 const RINGS := 10
 var silk := ImmediateMesh.new()
 var thread := ShaderMaterial.new()
 thread.shader = Silk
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
 var attachment_spokes := [7,3,12]
 for index in mini(anchors.size(),attachment_spokes.size()):
  _strand(silk,rim[attachment_spokes[index]],anchors[index],.48,false)
 for index in range(-9,9):
  var a := Vector3(.013*(-1 if index%2==0 else 1),index*.012,-.012)
  var b := Vector3(-a.x,(index+1)*.012,-.012)
  _strand(silk,a,b,.82)
 silk.surface_end()
 var web := MeshInstance3D.new()
 web.name = "OrbWeb"
 web.mesh = silk
 web.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 web.custom_aabb = silk.get_aabb().grow(.025)
 spider.add_child(web)
 return thread


static func _strand(mesh: ImmediateMesh, from: Vector3, toward: Vector3, opacity: float, flexible := true) -> void:
 mesh.surface_set_color(Color(.86,.92,.92,opacity))
 var extent := Vector2(.25,.27)
 for point: Vector3 in [from,toward]:
  var distance := (Vector2(point.x,point.y)/extent).length()
  var weight := 1.0-smoothstep(0.0,1.0,distance) if flexible else 0.0
  mesh.surface_set_uv(Vector2(weight,0.0))
  mesh.surface_add_vertex(point)
