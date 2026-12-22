extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const BARK_SHADER = preload("res://shaders/woodland_bark.gdshader")
const WET_ORGANIC_SHADER = preload("res://shaders/woodland_wet_organic.gdshader")
const SECTIONS := [0.0,.047,.22,.46,.71,.946,1.0]
const SNAG_SECTIONS := [0.0,.056,.18,.33,.46,.65,.86,1.0]
const CAVITY_ROW := 4
const CAVITY_FIRST := 8
const CAVITY_LAST := 12
const SNAG_SIDES := 20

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

static func add_piece(parent: Node3D, label: String, base: Vector3, end: Vector3,
                      profile: Vector4, seed: int, moss: float, bark: Material,
                      reflection_layer: int) -> MeshInstance3D:
 var piece := MeshInstance3D.new()
 piece.name = label
 piece.transform = Transform3D(Basis(Quaternion(Vector3.UP,(end-base).normalized())),(base+end)*.5)
 piece.mesh = mesh(profile.x,profile.y,profile.z,seed,profile.w)
 piece.material_override = bark
 configure(piece,profile.x,profile.y,profile.z,profile.w,moss)
 piece.layers |= reflection_layer
 parent.add_child(piece)
 return piece

static func root_plate(profile: Vector4, seed: int, upward: Vector3) -> ArrayMesh:
 var surface := Forms.start()
 var rng := RandomNumberGenerator.new()
 rng.seed = seed+8831
 var toe := Vector3.DOWN*profile.x*.475
 var across := Vector3.UP.cross(upward).normalized()
 var up := across.cross(Vector3.UP)
 var soil := Color("#503e30")
 var wood := Color("#73513b")
 for lump in 24:
  var angle := lump*2.399963
  var ray := up*cos(angle)+across*sin(angle)
  var scale := rng.randf_range(.49,1.13)
  var center := toe+ray*rng.randf_range(.084,.35)*scale-Vector3.UP*rng.randf_range(.033,.115)
  Forms.cluster(surface,center,Vector3(.126,.076,.114)*scale,angle,
   soil.lightened(rng.randf_range(-.13,.14)),10,5,.30)
 for index in 9:
  var angle := index*TAU/9+rng.randf_range(-.19,.19)
  var ray := up*cos(angle)+across*sin(angle)
  var tangent := Vector3.UP.cross(ray)
  var start := toe+ray*.114+Vector3.UP*.060
  var reach := rng.randf_range(.30,.56)
  var fork := toe+ray*reach*.55-Vector3.UP*.068
  var knee := toe+ray*reach*.83+tangent*rng.randf_range(-.11,.10)-Vector3.UP*.122
  var tip := knee+ray*reach*.22-Vector3.UP*rng.randf_range(.044,.153)
  var width := rng.randf_range(.023,.053)
  var tint := wood.lightened(rng.randf_range(-.10,.15))
  var twist := fork.lerp(knee,.57)+tangent*.016
  Forms.tube(surface,[start,fork,twist,knee,tip],[width,width*.77,width*.51,width*.34,.004],
   tint,9,.91,.19)
  for sign_x: float in [-1.0,1.0]:
   var side := tangent*sign_x
   var joint := knee+ray*.045+side*rng.randf_range(.046,.084)
   var end := joint+side*rng.randf_range(.054,.13)+ray*.066-Vector3.UP*.051
   Forms.tube(surface,[fork,joint,end],[width*.39,width*.18,.0022],tint.darkened(.13),6,.91,.14)
   var fibre := joint+side*.040-ray*.028-Vector3.UP*.048
   Forms.tube(surface,[joint,joint.lerp(fibre,.57)+ray*.014,fibre],
    [.0041,.0023,.0009],tint.darkened(.25),5)
 return Forms.finish(surface)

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
 var sides := contact_sides*4 if contact_sides>0 else 20
 var rings: Array[PackedVector3Array] = []
 var shift := float(seed)*.71
 var profile := Vector4(length,base,tip,decay)
 for t: float in SECTIONS:
  var rim := PackedVector3Array()
  for side in sides:
   rim.append(_rim_point(profile,shift,t,float(side)*TAU/sides,contact_sides))
  rings.append(rim)
 return _shell(rings,SECTIONS,profile,shift,false)

static func snag_mesh(profile: Vector4, seed: int, cavity: bool) -> ArrayMesh:
 var shift := float(seed)*.71
 var rings: Array[PackedVector3Array] = []
 for t: float in SNAG_SECTIONS:
  var rim := PackedVector3Array()
  for side in SNAG_SIDES:
   var angle := side*TAU/SNAG_SIDES
   rim.append(_rim_point(profile,shift,t,angle,0,true))
  rings.append(rim)
 return _shell(rings,SNAG_SECTIONS,profile,shift,cavity)

static func _shell(rings: Array[PackedVector3Array], sections: Array, profile: Vector4,
 shift: float, cavity: bool) -> ArrayMesh:
 var surface := Forms.start()
 var sides := rings[0].size()
 for row in range(1,rings.size()):
  for edge in sides:
   if cavity and row==CAVITY_ROW and edge>=CAVITY_FIRST and edge<CAVITY_LAST:
    continue
   for coord: Vector2i in [Vector2i(row-1,edge),Vector2i(row,edge),Vector2i(row-1,edge+1),
    Vector2i(row-1,edge+1),Vector2i(row,edge),Vector2i(row,edge+1)]:
    var angle := float(coord.y)*TAU/sides
    var tint := Color.WHITE.darkened(.10+.078*sin(angle*4.0+coord.x*.19+shift))
    surface.set_color(tint)
    surface.set_uv(Vector2(float(coord.y)/sides,sections[coord.x]))
    surface.add_vertex(rings[coord.x][coord.y%sides])
 if cavity:
  _cavity(surface,rings[CAVITY_ROW-1],rings[CAVITY_ROW],sections,profile.y,shift)
 _broken_face(surface,rings.front(),profile.y,-1.0,shift,profile.w)
 _broken_face(surface,rings.back(),profile.z,1.0,shift+4.1,profile.w)
 return Forms.finish(surface,null,true)

static func _cavity(surface: SurfaceTool, lower: PackedVector3Array, upper: PackedVector3Array,
 sections: Array, radius: float, shift: float) -> void:
 # Retessellate one panel around an oval opening and build its walls inward.
 var surround := PackedVector2Array()
 for rise: float in [0.0,.25,.50,.75]:
  surround.append(Vector2(CAVITY_FIRST,rise))
 for column in range(CAVITY_FIRST,CAVITY_LAST+1):
  surround.append(Vector2(column,1))
 for rise: float in [.75,.50,.25]:
  surround.append(Vector2(CAVITY_LAST,rise))
 for column in range(CAVITY_LAST,CAVITY_FIRST,-1):
  surround.append(Vector2(column,0))
 var mouth := PackedVector2Array()
 var lip := PackedVector3Array()
 var inside := PackedVector3Array()
 var half_span := (CAVITY_LAST-CAVITY_FIRST)*.5
 var center := Vector2(CAVITY_FIRST+half_span,.52)
 var middle := _panel_point(lower,upper,center)
 var inward := -Vector3(middle.x,0,middle.z).normalized()
 for sample in surround:
  var offset := (sample-Vector2(center.x,.5))/Vector2(half_span,.50)
  var angle := offset.angle()
  var rough := 1.0+.093*sin(angle*5.0+shift)+.064*cos(angle*3.0-shift)
  var oval := center+offset.normalized()*Vector2(half_span*.71,.30)*rough
  oval.y -= .04*offset.x
  var edge := _panel_point(lower,upper,oval)
  var recess := .52+.08*sin(angle*3.0+shift)
  mouth.append(oval)
  lip.append(edge)
  inside.append(middle.lerp(edge,.75)+inward*radius*recess-Vector3.UP*.033)
 for i in surround.size():
  var j := (i+1)%surround.size()
  surface.set_color(Color(.83,.83,.81))
  for coord in [surround[i],surround[j],mouth[i],surround[j],mouth[j],mouth[i]]:
   surface.set_uv(Vector2(coord.x/lower.size(),
    lerpf(sections[CAVITY_ROW-1],sections[CAVITY_ROW],coord.y)))
   surface.add_vertex(_panel_point(lower,upper,coord))
  var flake := 1.0+.23*sin(float(i)*3.31+shift)
  _cap_triangle(surface,lip[i],lip[j],inside[i],radius,Color(.64,.58,.52)*flake,1.0)
  _cap_triangle(surface,lip[j],inside[j],inside[i],radius,Color(.48,.40,.33)*flake,1.0)
  var back := middle+inward*radius*.79-Vector3.UP*.033
  _cap_triangle(surface,inside[i],inside[j],back,radius,Color(.135,.116,.102),1.0)
  surface.set_uv2(Vector2(-1,-1))

static func _panel_point(lower: PackedVector3Array, upper: PackedVector3Array, point: Vector2) -> Vector3:
 var next := ceili(point.x)
 var column := floori(point.x)
 var horizontal := point.x-column
 var a := lower[column].lerp(lower[next],horizontal)
 var b := upper[column].lerp(upper[next],horizontal)
 return a.lerp(b,point.y)

static func _rim_point(profile: Vector4, shift: float, t: float, angle: float,
 contact_sides: int, snag := false) -> Vector3:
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
 var at := center+Vector3(sin(angle)*radial*flat,(t-.5)*profile.x+end_split,cos(angle)*radial)
 if snag:
  var spreading := (1.0-smoothstep(0.0,.18,t))*(.16+.27*pow(absf(sin(angle*2.5+shift)),4.0))
  at.x *= 1.0+spreading
  at.z *= 1.0+spreading
  if t==1.0:
   var tooth := pow(.5+.5*sin(angle*3.0+shift),3.0)
   tooth *= .35+.65*pow(.5+.5*cos(angle*9.0-shift),2.0)
   at.y += minf(profile.x*.27,.46)*(tooth-.41)
 return at

static func bark_contact(profile: Vector4, seed: int, along: float, angle: float,
 contact_sides: int = 0, snag := false) -> Transform3D:
 # Interpolate the same two triangles used for each quad of the visible bark.
 var sections := SNAG_SECTIONS if snag else SECTIONS
 var upper := 1
 while upper<sections.size()-1 and along>sections[upper]:
  upper += 1
 var sides := contact_sides*4 if contact_sides>0 else SNAG_SIDES
 var column := fposmod(angle,TAU)*sides/TAU
 var lower_column := floorf(column)
 var low_angle := lower_column*TAU/sides
 var high_angle := low_angle+TAU/sides
 var u := column-lower_column
 var v := clampf(inverse_lerp(sections[upper-1],sections[upper],along),0.0,1.0)
 var shift := float(seed)*.71
 var a := _rim_point(profile,shift,sections[upper-1],low_angle,contact_sides,snag)
 var b := _rim_point(profile,shift,sections[upper-1],high_angle,contact_sides,snag)
 var c := _rim_point(profile,shift,sections[upper],low_angle,contact_sides,snag)
 var at := a+(b-a)*u+(c-a)*v
 var normal := (b-a).cross(c-a).normalized()
 if u+v>1.0:
  var d := _rim_point(profile,shift,sections[upper],high_angle,contact_sides,snag)
  at = d+(c-d)*(1.0-u)+(b-d)*(1.0-v)
  normal = (c-d).cross(b-d).normalized()
 return Transform3D(Basis(Quaternion(Vector3.UP,normal)),at)

static func moss_cushions(profile: Vector4, seed: int, upward_bearing := PI*.5) -> ArrayMesh:
 var surface := Forms.start()
 var rng := RandomNumberGenerator.new()
 rng.seed = seed+5311
 const SIDES := 14
 for patch in 12:
  var t := .13+patch*.066+rng.randf_range(-.028,.025)
  var bearing := upward_bearing+rng.randf_range(-.55,.39)
  var phase := rng.randf_range(0.0,TAU)
  var spread := Vector2(rng.randf_range(.102,.24)/profile.x,rng.randf_range(.16,.34))
  var crest := rng.randf_range(.010,.022)
  var tint := Color("#526438").lerp(Color("#72834a"),rng.randf_range(.16,.78))
  var middle := bark_contact(profile,seed,t,bearing)
  var points := PackedVector3Array([middle.origin+middle.basis.y*(.004+crest)])
  for ring: float in [.54,1.0]:
   for edge in SIDES:
    var angle := edge*TAU/SIDES
    var outline := .91+.15*cos(3.0*angle+phase)+.08*sin(5.0*angle-phase)
    var offset := Vector2.from_angle(angle)*spread*outline*ring
    var root := bark_contact(profile,seed,t+offset.x,bearing+offset.y)
    points.append(root.origin+root.basis.y*(.004+crest*(1.0-ring*ring)))
  for edge in SIDES:
   var next := (edge+1)%SIDES
   var inner := 1+edge
   var inner_next := 1+next
   var outer := inner+SIDES
   var outer_next := inner_next+SIDES
   for index: int in [0,inner,inner_next,inner,outer_next,inner_next,inner,outer,outer_next]:
    var at := points[index]
    var rim := 0.0 if index==0 else (.54 if index<=SIDES else 1.0)
    surface.set_color(tint)
    surface.set_uv(Vector2(at.y,at.z))
    surface.set_uv2(Vector2(rim,phase))
    surface.add_vertex(at)
 return Forms.finish(surface)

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
