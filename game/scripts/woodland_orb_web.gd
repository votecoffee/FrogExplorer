extends RefCounted

const Silk := preload("res://shaders/woodland_orb_silk.gdshader")
const SPOKES := 21
const PLANE := -.013
const RIM_EXTENTS := Vector2(.25,.27)


static func add(spider: Node3D, anchors := PackedVector3Array()) -> ShaderMaterial:
 const RINGS := 10
 var silk := ImmediateMesh.new()
 var thread := ShaderMaterial.new()
 thread.shader = Silk
 silk.surface_begin(Mesh.PRIMITIVE_LINES,thread)
 var rim := PackedVector3Array()
 for index in SPOKES:
  var direction := Vector2.from_angle(index*TAU/SPOKES)
  var xy := direction*RIM_EXTENTS
  var edge := Vector3(xy.x,xy.y,PLANE)
  rim.append(edge)
  for section in 16:
   var hub := Vector3(0.,0.,PLANE)
   var a := hub.lerp(edge,section/16.)
   var b := hub.lerp(edge,(section+1)/16.)
   _strand(silk,a,b,.39,true,true)
 for ring in range(1,RINGS+1):
  for index in SPOKES:
   var next := (index+1)%SPOKES
   var from := rim[index].lerp(Vector3(0,0,PLANE),1.0-(ring-.40)/RINGS)
   var toward := rim[next].lerp(Vector3(0,0,PLANE),1.0-(ring-.35)/RINGS)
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


static func closest_spoke(tip: Vector2) -> Vector2:
 var best := Vector2.ZERO
 var smallest := INF
 for i in SPOKES:
  var edge := Vector2.from_angle(i*TAU/SPOKES)*RIM_EXTENTS
  var point := edge*clampf(tip.dot(edge)/edge.length_squared(),.004,1.)
  var error := tip.distance_squared_to(point)
  if error<smallest:
   best = point
   smallest = error
 return best


static func spoke_weight(point: Vector2) -> float:
 return 1.-clampf((point/RIM_EXTENTS).length(),0.,1.)


static func _strand(mesh: ImmediateMesh, from: Vector3, toward: Vector3, opacity: float,
  flexible := true, radial := false) -> void:
 mesh.surface_set_color(Color(.86,.92,.92,opacity))
 for point: Vector3 in [from,toward]:
  var xy := Vector2(point.x,point.y)
  var weight := spoke_weight(xy) if radial else 1.-smoothstep(0.,1.,(xy/RIM_EXTENTS).length())
  mesh.surface_set_uv(Vector2(weight if flexible else 0.,float(flexible)))
  mesh.surface_add_vertex(point)
