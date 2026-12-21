extends RefCounted
## Shafts are rooted in the downloaded model's back, flanks and tail.
const SOURCE := "north-american-porcupine"
const TIME := 1.48
const RUSTLES := [.515,.881]
const TAIL_ZONE := -.524
const Surface := preload("res://shaders/woodland_porcupine_quills.gdshader")
static var coat_mesh: ArrayMesh
static var rattling: AudioStreamWAV

var visual: MeshInstance3D
var layer: MeshInstance3D
var material: ShaderMaterial
var voice: AudioStreamPlayer3D
var tail_fit: Vector4
var age := -1.
var from_warning := false
var guard := 0.
var sweep := 0.
var contact := -1
var player_requested := false
var player_armed := false


func bind(model: MeshInstance3D, fit: Vector4) -> void:
 visual = model
 tail_fit = fit
 if coat_mesh==null:coat_mesh = _root_quills(model.mesh)
 layer = MeshInstance3D.new()
 layer.name = "AnchoredQuills"
 layer.mesh = coat_mesh
 layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 layer.extra_cull_margin = .23
 material = ShaderMaterial.new()
 material.shader = Surface
 material.set_shader_parameter(&"tail_fit",tail_fit)
 layer.material_override = material
 visual.add_child(layer)
 if rattling==null:rattling = _quill_rustle()
 voice = AudioStreamPlayer3D.new()
 voice.name = "PorcupineQuillRustle"
 voice.stream = rattling
 voice.unit_size = .38
 voice.max_distance = 4.2
 visual.add_child(voice)


func player_age(requested: bool, planted: bool, remaining: float) -> float:
 player_armed = requested and planted and (player_armed or not player_requested)
 player_requested = requested
 return TIME-remaining if player_armed else -1.


func sample(delta: float, display_age: float, warning_age: float, planted: bool) -> void:
 contact = -1
 var alarm := warning_age>=0.
 var time := warning_age*2.65 if alarm else display_age
 if not planted or time<0. or time>=TIME:
  if age>=0. and age<TIME-.15:voice.stop()
  age = -1.
  guard = move_toward(guard,0.,delta*8.5)
  sweep = move_toward(sweep,0.,delta*9.2)
  return
 var prior := maxf(0.,age) if from_warning==alarm else 0.
 age = time
 from_warning = alarm
 guard = smoothstep(.02,.32,time)*(1.-smoothstep(1.07,TIME,time))
 var load := _pulse(time,.369,.21,.16)
 var first := _pulse(time,.579,.19,.19)
 var second := _pulse(time,.936,.24,.23)
 sweep = .18*load-.57*first+.51*second
 for index in RUSTLES.size():
  var mark: float = RUSTLES[index]
  if prior<mark and time>=mark and time-mark<.12:contact = index


func pose(level: float, lift: Vector2, tail: Vector2) -> void:
 material.set_shader_parameter(&"raised",level)
 material.set_shader_parameter(&"body_lift",lift)
 material.set_shader_parameter(&"tail_pose",tail)
 if contact<0 or not visual.is_visible_in_tree():return
 var pivot := Vector2(tail_fit.x,tail_fit.y)
 var tip := Vector2(-.052,-.859)+Vector2(lift.y,0.)
 var bend := (tip-pivot).rotated(tail.x)+pivot
 var yaw := Vector2(0.,bend.y-pivot.y).rotated(tail.y)
 voice.position = Vector3(yaw.x,bend.x,yaw.y+pivot.y)
 voice.volume_db = -35. if contact==0 else -39.
 voice.pitch_scale = 1.04 if contact==0 else .88
 voice.play()


static func _root_quills(source: Mesh) -> ArrayMesh:
 var surface := source.surface_get_arrays(0)
 var points: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = surface[Mesh.ARRAY_NORMAL]
 var roots: Dictionary[Vector2i,int] = {}
 for i in points.size():
  var point := points[i]
  var tail := point.z<TAIL_ZONE
  var base := -.208 if tail else lerpf(.02,-.107,smoothstep(.24,.43,absf(point.x)))
  if point.y<base or point.z>.48 or normals[i].y<.22:continue
  var spacing := 23. if tail else 19.
  var cell := Vector2i(floori(point.x*spacing),floori(point.z*spacing))
  if not roots.has(cell) or points[roots[cell]].y<point.y:roots[cell] = i
 var cone := CylinderMesh.new()
 cone.height = 1.
 cone.top_radius = .002
 cone.bottom_radius = .024
 cone.radial_segments = 4
 cone.rings = 0
 cone.cap_bottom = false
 cone.cap_top = false
 var shaft := cone.surface_get_arrays(0)
 var corners: PackedVector3Array = shaft[Mesh.ARRAY_VERTEX]
 var cone_normals: PackedVector3Array = shaft[Mesh.ARRAY_NORMAL]
 var triangles: PackedInt32Array = shaft[Mesh.ARRAY_INDEX]
 var mesh := SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 mesh.set_custom_format(0,SurfaceTool.CUSTOM_RGBA_FLOAT)
 mesh.set_custom_format(1,SurfaceTool.CUSTOM_RGBA_FLOAT)
 var random := RandomNumberGenerator.new()
 random.seed = 531
 for i in roots.values():
  var point := points[i]
  var tail := point.z<TAIL_ZONE
  var dome := Vector3(point.x*2.3,1.,(point.z-.065)*.64).normalized()
  var up := dome.lerp(normals[i],.37).normalized()
  var back := (Vector3.FORWARD+Vector3.RIGHT*random.randf_range(-.27,.27)).slide(up).normalized()
  var axis := up.cross(back).normalized()
  var basis := Basis(axis,up,axis.cross(up))
  var length := random.randf_range(.119,.202)*lerpf(1.16,.79,smoothstep(-.26,.45,point.z))
  if tail:length *= .73
  var socket := point-up*.023
  for j in triangles:
   var vertex := corners[j]+Vector3.UP*.5
   mesh.set_normal(basis*cone_normals[j])
   mesh.set_custom(0,Color(point.x,point.y,point.z,vertex.y))
   mesh.set_custom(1,Color(axis.x,axis.y,axis.z,float(tail)))
   mesh.add_vertex(socket+basis*vertex*length)
 return mesh.commit()


static func _pulse(time: float, peak: float, rise: float, fall: float) -> float:
 return smoothstep(peak-rise,peak,time)*(1.-smoothstep(peak+.025,peak+fall,time))


static func _quill_rustle() -> AudioStreamWAV:
 const RATE := 24000
 const DURATION := .164
 var count := roundi(RATE*DURATION)
 var pcm := PackedByteArray()
 pcm.resize(count*2)
 var random := RandomNumberGenerator.new()
 random.seed = 7509
 var prior := 0.
 for i in count:
  var time := float(i)/RATE
  var grain := random.randf_range(-1.,1.)
  var edge := grain-prior
  prior = lerpf(prior,grain,.32)
  var clicks := (.38+.62*pow(.5+.5*sin(TAU*(83.*time-87.*time*time)),4.))
  var envelope := smoothstep(0.,.013,time)*exp(-time*11.)*(1.-smoothstep(.117,DURATION,time))
  pcm.encode_s16(2*i,roundi(envelope*clicks*(.61*edge+.23*sin(TAU*2630.*time))*16500.))
 var wav := AudioStreamWAV.new()
 wav.format = AudioStreamWAV.FORMAT_16_BITS
 wav.mix_rate = RATE
 wav.data = pcm
 return wav
