extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const BARK_SHADER = preload("res://shaders/woodland_bark.gdshader")

static func configure(piece: GeometryInstance3D, length: float, base: float, tip: float,
 decay: float, moss: float) -> void:
 var bark := piece.material_override as ShaderMaterial
 if bark==null or bark.shader!=BARK_SHADER:
  return
 piece.set_instance_shader_parameter("wood_size",Vector3(length,base,tip))
 piece.set_instance_shader_parameter("moss_profile",Vector2(0,moss))
 piece.set_instance_shader_parameter("cut_ends",true)
 piece.set_instance_shader_parameter("wood_decay",decay)

static func mesh(length: float, base: float, tip: float, seed: int, decay: float,
 contact_sides: int = 0) -> ArrayMesh:
 var surface := Forms.start()
 var sides := contact_sides*4 if contact_sides>0 else 20
 var rings: Array[PackedVector3Array] = []
 var sections := [0.0,.047,.22,.46,.71,.946,1.0]
 var shift := float(seed)*.71
 for row in sections.size():
  var t: float = sections[row]
  var radius := lerpf(base,tip,t)
  var line := (t-.5)*length
  var center := Vector3.ZERO
  if contact_sides==0:
   center = Vector3(sin(t*PI)*base*.49,0,.22*base*sin(t*TAU))
  var rim := PackedVector3Array()
  for side in sides:
   var angle := side*TAU/sides
   var split := .5+.5*sin(angle*5.0+shift+2.8*t)
   var radial := radius
   if contact_sides>0:
    var half_facet := PI/contact_sides
    radial *= cos(half_facet)/cos(fposmod(angle,half_facet*2.0)-half_facet)
   else:
    radial *= .98+.12*sin(angle*3.0+shift+t*3.4)+.075*cos(angle*7.0-t*2.6)
   var broken_tip := 0.0
   if row==0 or row==sections.size()-1:
    broken_tip = (1.0 if row==0 else -1.0)*radius*(.023+pow(split,1.65)*.28)
   var flat := 1.0 if contact_sides>0 else 1.0-.28*decay
   rim.append(center+Vector3(sin(angle)*radial*flat,line+broken_tip,cos(angle)*radial))
  rings.append(rim)
 for row in range(1,rings.size()):
  for edge in sides:
   for coord: Vector2i in [Vector2i(row-1,edge),Vector2i(row,edge),Vector2i(row-1,edge+1),
    Vector2i(row-1,edge+1),Vector2i(row,edge),Vector2i(row,edge+1)]:
    var angle := float(coord.y)*TAU/sides
    var tint := Color.WHITE.darkened(.10+.078*sin(angle*4.0+coord.x*.19+shift))
    surface.set_color(tint)
    surface.set_uv(Vector2(float(coord.y)/sides,sections[coord.x]))
    surface.add_vertex(rings[coord.x][coord.y%sides])
 _broken_face(surface,rings.front(),base,-1.0,shift,decay)
 _broken_face(surface,rings.back(),tip,1.0,shift+4.1,decay)
 return Forms.finish(surface,null,true)

static func _broken_face(surface: SurfaceTool, rim: PackedVector3Array, radius: float,
 sign_value: float, seed: float, decay: float) -> void:
 var center := Vector3(0,.0,0)
 for edge in rim:
  center.y += edge.y/rim.size()
 var recess := radius*(.12+.44*decay)
 var inner := PackedVector3Array()
 for side in rim.size():
  var shoulder := rim[side]
  var angle := side*TAU/rim.size()
  var waist := .48+.11*sin(angle*3.0+seed)
  var sink := recess*(.6+.36*sin(angle*4.0-seed))
  inner.append(Vector3(shoulder.x*waist,center.y-sign_value*sink,shoulder.z*waist))
 center += Vector3(radius*.074*cos(seed),-sign_value*recess,radius*.066*sin(seed))
 surface.set_smooth_group(1)
 for side in rim.size():
  var next := (side+1)%rim.size()
  var outer := Color.WHITE.darkened(.11+.10*sin(side*2.8+seed))
  var shadow := Color.WHITE.darkened(.22+.33*decay)
  _cap_triangle(surface,rim[side],inner[side],rim[next],radius,outer,sign_value)
  _cap_triangle(surface,rim[next],inner[side],inner[next],radius,outer,sign_value)
  _cap_triangle(surface,inner[side],center,inner[next],radius,shadow,sign_value)

static func _cap_triangle(surface: SurfaceTool, first: Vector3, second: Vector3, third: Vector3,
 radius: float, tone: Color, sign_value: float) -> void:
 surface.set_color(tone)
 for point in ([first,second,third] if sign_value>0.0 else [first,third,second]):
  var uv := Vector2(point.x,point.z)/radius*.5+Vector2.ONE*.5
  surface.set_uv(uv)
  surface.set_uv2(uv)
  surface.add_vertex(point)
