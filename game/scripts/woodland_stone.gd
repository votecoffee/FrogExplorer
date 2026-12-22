extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const NAMES := [&"Granite",&"Slate",&"Sandstone"]
const TONES := [Color("#827f79"),Color("#616a73"),Color("#a28a6d")]
const SURFACES := ["res://assets/woodland/stone_rounded.png","res://assets/woodland/stone_fractured.png"]
const RADII := [Vector3(.56,.53,.51),Vector3(.63,.35,.55),Vector3(.60,.43,.54)]
const BEVELS := [8.0,15.0,11.0]
const LEDGE_PROFILE := [
 Vector2(-.53,-.61),Vector2(.20,-.60),Vector2(.46,-.41),Vector2(.51,.15),
 Vector2(.43,.43),Vector2(.24,.55),Vector2(-.09,.58),Vector2(-.35,.56),
 Vector2(-.52,.44),Vector2(-.54,-.14)
]
static var _scans := {}

static func material(kind: int, moss: float, ground_level := -100.0, water_level := 0.0,
                     pebbles := false) -> ShaderMaterial:
 var stone := ShaderMaterial.new()
 stone.shader = preload("res://shaders/woodland_stone.gdshader")
 stone.set_shader_parameter("stone_type",kind)
 stone.set_shader_parameter("base_tone",TONES[kind])
 stone.set_shader_parameter("moss_cover",moss)
 stone.set_shader_parameter("ground_level",ground_level)
 stone.set_shader_parameter("water_level",water_level)
 stone.set_shader_parameter("pebbles",pebbles)
 var texture := _scan(SURFACES[0 if kind==0 else 1])
 if texture:
  stone.set_shader_parameter("surface_scan",texture)
 return stone

static func _scan(path: String) -> Texture2D:
 if _scans.has(path):
  return _scans[path]
 if not ResourceLoader.exists(path):
  return null
 var source := load(path) as Texture2D
 if DisplayServer.get_name()!="headless":
  var image := source.get_image()
  if image and not image.is_empty() and not image.has_mipmaps():
   if (not image.is_compressed() or image.decompress()==OK) and image.generate_mipmaps()==OK:
    _scans[path] = ImageTexture.create_from_image(image)
    return _scans[path]
 _scans[path] = source
 return source

static func rock_mesh(kind: int, phase: float, detail := 3, radii := Vector3.ZERO) -> ArrayMesh:
 var random := RandomNumberGenerator.new()
 random.seed = 3013+roundi(phase*1937.0)
 var planes: Array[Vector4] = []
 var faces := [Vector3.UP,Vector3.DOWN,Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK,
  Vector3(1,.59,.86),Vector3(-.83,.67,1),Vector3(1,.63,-.67),Vector3(-1,.82,-.74),
  Vector3(.69,-1,.60),Vector3(-.51,-1,-.74)]
 for face: Vector3 in faces:
  var normal := (face+Vector3(random.randf_range(-.19,.19),random.randf_range(-.17,.17),
   random.randf_range(-.19,.19))).normalized()
  var distance := random.randf_range(.86,1.11)
  planes.append(Vector4(normal.x,normal.y,normal.z,distance))
 var axes: Vector3 = RADII[kind] if radii.is_zero_approx() else radii
 var corners := [Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD]
 var triangles := PackedVector3Array()
 for index in corners.size():
  var current: Vector3 = corners[index]
  var next: Vector3 = corners[(index+1)%corners.size()]
  triangles.append_array([Vector3.UP,current,next,Vector3.DOWN,next,current])
 for level in detail:
  var refined := PackedVector3Array()
  for index in range(0,triangles.size(),3):
   var a := triangles[index]
   var b := triangles[index+1]
   var c := triangles[index+2]
   var ab := (a+b).normalized()
   var bc := (b+c).normalized()
   var ca := (c+a).normalized()
   refined.append_array([a,ab,ca,ab,b,bc,ca,bc,c,ab,bc,ca])
  triangles = refined
 var bevel: float = BEVELS[kind]
 var noise := FastNoiseLite.new()
 noise.seed = random.randi_range(0,100000)
 noise.frequency = 1.0
 noise.fractal_octaves = 2
 var cached := {}
 var surface := Forms.start()
 surface.set_color(Color.WHITE)
 for direction in triangles:
  if not cached.has(direction):
   var pressure := 0.0
   for plane in planes:
    var facing := Vector3(plane.x,plane.y,plane.z).dot(direction)
    pressure += pow(maxf(0.0,facing/plane.w),bevel)
   var point := direction*pow(pressure,-1.0/bevel)
   var chip := noise.get_noise_3dv(point*6.3)
   var weathering := noise.get_noise_3dv(point*2.8)
   var relief := .062*weathering+.043*chip
   if kind>0:
    # Short, uneven bedding ledges break the silhouette on the exposed sides.
    var stratum := point.y*(3.8 if kind==1 else 2.7)+point.x*.45+weathering*.22+phase
    var ledge := smoothstep(.02,.21,fposmod(stratum,1.0))
    relief -= (1.0-ledge)*.092*(1.0-absf(direction.y))
   point *= 1.0+relief
   cached[direction] = point*axes
  surface.add_vertex(cached[direction])
 return Forms.finish(surface)

static func ledge_mesh(size: Vector3, phase: float, sections: int, ground_at := Callable(),
                        fractured := true) -> ArrayMesh:
 var surface := Forms.start()
 if ground_at.is_valid() and fractured:
  var cuts := [0.0,.29+.069*sin(phase),.67+.059*cos(phase*1.67),1.0]
  for slab in 3:
   var gap := (.018+.016*absf(sin(slab*2.1+phase)))/size.x
   var start: float = cuts[slab]+(0.0 if slab==0 else gap)
   var finish: float = cuts[slab+1]-(0.0 if slab==2 else gap)
   _ledge_slab(surface,size,phase+slab*1.57,Vector2(start,finish),ceili(float(sections)/3.0),ground_at)
 else:
  _ledge_slab(surface,size,phase,Vector2(0,1),sections,ground_at)
 return Forms.finish(surface)

static func _ledge_slab(surface: SurfaceTool, size: Vector3, phase: float, span: Vector2,
 sections: int, ground_at: Callable) -> void:
 var rows: Array[PackedVector3Array] = []
 var bedding_step := size.y*.093*sin(phase*3.27)
 var jut := .12*sin(phase*2.17)
 for column in sections+1:
  var along := lerpf(span.x,span.y,float(column)/sections)
  var edge := absf(along*2.0-1.0)
  var taper := 1.0-.32*pow(edge,4.0)
  var front := jut+.045*sin(8.3*along+phase)+.029*sin(27.8*along+phase*1.32)
  var row := PackedVector3Array()
  for profile: Vector2 in LEDGE_PROFILE:
   var offset := (profile.y*taper+front*smoothstep(-.21,.53,profile.y))*size.z
   var wave := .037*sin(along*15.0+profile.y*3.8+phase)+.025*cos(along*37.1+phase)
   var height := (profile.x*(.85+.15*taper)+wave)*size.y+bedding_step
   var along_axis := (along-.50)*size.x+size.y*(.13*profile.y+.10*profile.x)
   if profile.x<=-.35 and ground_at.is_valid():
    var contact: float = ground_at.call(Vector2(along_axis,offset))
    height = minf(height,contact-.13)
   row.append(Vector3(along_axis,height,offset))
  rows.append(row)
 for column in sections:
  var first := rows[column]
  var second := rows[column+1]
  for edge in LEDGE_PROFILE.size():
   var next := (edge+1)%LEDGE_PROFILE.size()
   surface.set_smooth_group(edge+1)
   var color := Color.WHITE.darkened(.06+.040*sin(column*1.49+edge*.43+phase))
   Forms.triangle(surface,first[edge],second[edge],first[next],color)
   Forms.triangle(surface,first[next],second[edge],second[next],color)
 _ledge_cap(surface,rows[0],false)
 _ledge_cap(surface,rows[-1],true)

static func _ledge_cap(surface: SurfaceTool, edge: PackedVector3Array, far_side: bool) -> void:
 var center := Vector3.ZERO
 for point: Vector3 in edge:
  center += point/edge.size()
 surface.set_smooth_group(LEDGE_PROFILE.size()+1+int(far_side))
 for index in edge.size():
  var next := (index+1)%edge.size()
  var first := edge[next] if far_side else edge[index]
  var second := edge[index] if far_side else edge[next]
  Forms.triangle(surface,center,first,second,Color("#d9d9d9"))
