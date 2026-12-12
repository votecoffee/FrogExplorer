extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const BARK_SHADER = preload("res://shaders/woodland_bark.gdshader")
const SECTIONS := [0.0,.047,.22,.46,.71,.946,1.0]

const HOLLOW_TRUNK := "user://woodland/hollow-tree-trunk.glb"

static func add_hollow_trunk(parent: Node3D, floor_point: Vector3, yaw: float) -> void:
 if not FileAccess.file_exists(HOLLOW_TRUNK):
  return
 var document := GLTFDocument.new()
 var state := GLTFState.new()
 if document.append_from_file(HOLLOW_TRUNK,state)!=OK:
  return
 var trunk := document.generate_scene(state) as Node3D
 if trunk==null:
  return
 trunk.name = "HollowTreeTrunk"
 trunk.position = floor_point+Vector3.UP*.87
 # The mesh's ground-level opening faces local +Z.
 trunk.rotation.y = yaw
 trunk.scale = Vector3.ONE*.97
 parent.add_child(trunk)
 for mesh: MeshInstance3D in trunk.find_children("*","MeshInstance3D",true,false):
  for index in mesh.mesh.get_surface_count():
   var bark := mesh.get_active_material(index) as BaseMaterial3D
   if bark:
    bark.metallic = 0.0
    bark.roughness = .94
    bark.normal_scale = .62
    bark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  mesh.create_trimesh_collision()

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
 var shift := float(seed)*.71
 var profile := Vector4(length,base,tip,decay)
 for t: float in SECTIONS:
  var rim := PackedVector3Array()
  for side in sides:
   rim.append(_rim_point(profile,shift,t,float(side)*TAU/sides,contact_sides))
  rings.append(rim)
 for row in range(1,rings.size()):
  for edge in sides:
   for coord: Vector2i in [Vector2i(row-1,edge),Vector2i(row,edge),Vector2i(row-1,edge+1),
    Vector2i(row-1,edge+1),Vector2i(row,edge),Vector2i(row,edge+1)]:
    var angle := float(coord.y)*TAU/sides
    var tint := Color.WHITE.darkened(.10+.078*sin(angle*4.0+coord.x*.19+shift))
    surface.set_color(tint)
    surface.set_uv(Vector2(float(coord.y)/sides,SECTIONS[coord.x]))
    surface.add_vertex(rings[coord.x][coord.y%sides])
 _broken_face(surface,rings.front(),base,-1.0,shift,decay)
 _broken_face(surface,rings.back(),tip,1.0,shift+4.1,decay)
 return Forms.finish(surface,null,true)

static func _rim_point(profile: Vector4, shift: float, t: float, angle: float, contact_sides: int) -> Vector3:
 var radius := lerpf(profile.y,profile.z,t)
 var radial := radius
 var center := Vector3.ZERO
 var flat := 1.0
 if contact_sides>0:
  var half_facet := PI/contact_sides
  radial *= cos(half_facet)/cos(fposmod(angle,half_facet*2.0)-half_facet)
 else:
  center = Vector3(sin(t*PI)*profile.y*.49,0,.22*profile.y*sin(t*TAU))
  radial *= .98+.12*sin(angle*3.0+shift+t*3.4)+.075*cos(angle*7.0-t*2.6)
  flat -= .28*profile.w
 var end_split := 0.0
 if t==0.0 or t==1.0:
  var tooth := .5+.5*sin(angle*5.0+shift+2.8*t)
  end_split = (1.0-2.0*t)*radius*(.023+pow(tooth,1.65)*.28)
 return center+Vector3(sin(angle)*radial*flat,(t-.5)*profile.x+end_split,cos(angle)*radial)

static func bark_contact(profile: Vector4, seed: int, along: float, angle: float,
 contact_sides: int = 0) -> Transform3D:
 # Interpolate the same two triangles used for each quad of the visible bark.
 var upper := 1
 while upper<SECTIONS.size()-1 and along>SECTIONS[upper]:
  upper += 1
 var sides := contact_sides*4 if contact_sides>0 else 20
 var column := fposmod(angle,TAU)*sides/TAU
 var lower_column := floorf(column)
 var low_angle := lower_column*TAU/sides
 var high_angle := low_angle+TAU/sides
 var u := column-lower_column
 var v := clampf(inverse_lerp(SECTIONS[upper-1],SECTIONS[upper],along),0.0,1.0)
 var shift := float(seed)*.71
 var a := _rim_point(profile,shift,SECTIONS[upper-1],low_angle,contact_sides)
 var b := _rim_point(profile,shift,SECTIONS[upper-1],high_angle,contact_sides)
 var c := _rim_point(profile,shift,SECTIONS[upper],low_angle,contact_sides)
 var at := a+(b-a)*u+(c-a)*v
 var normal := (b-a).cross(c-a).normalized()
 if u+v>1.0:
  var d := _rim_point(profile,shift,SECTIONS[upper],high_angle,contact_sides)
  at = d+(c-d)*(1.0-u)+(b-d)*(1.0-v)
  normal = (c-d).cross(b-d).normalized()
 return Transform3D(Basis(Quaternion(Vector3.UP,normal)),at)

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
