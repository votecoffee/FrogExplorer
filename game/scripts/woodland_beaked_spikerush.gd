extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPECIES := &"BeakedSpikerush"
const SAMPLE_COUNT := 27
enum Form { STRAW, BROWN, DAUGHTER }
const STEM := Color("#637845")
const TIP := Color("#9b965e")

static func tuft(form: Form, skin: Material) -> ArrayMesh:
 var rng := RandomNumberGenerator.new()
 rng.seed = 58119+int(form)*179
 var surface := Forms.start()
 var shoots := 5 if form==Form.DAUGHTER else 9
 for index in shoots:
  var angle := index*2.399963+rng.randf_range(-.27,.27)
  var direction := Vector3(cos(angle),0,sin(angle))
  var foot := direction*rng.randf_range(.009,.056)
  var height := rng.randf_range(.21,.36) if form==Form.DAUGHTER else rng.randf_range(.37,.63)
  var spread := rng.randf_range(.024,.15)
  var tip := foot+Vector3.UP*height+direction*spread
  var start := foot+Vector3.DOWN*.005
  var a := foot+Vector3.UP*(height*.41)
  var b := tip-Vector3.UP*(height*.31)-direction*spread*.19
  var path := PackedVector3Array()
  var radii := PackedFloat32Array()
  for step in 11:
   var progress := float(step)/10.0
   path.append(start.bezier_interpolate(a,b,tip,progress))
   radii.append(lerpf(.00124,.00047,progress))
  var tint := STEM.lerp(Color("#879a56"),rng.randf_range(.05,.84))
  Forms.tube(surface,path,radii,tint,6,.58,.08)
  var sheath := path[1]
  Forms.tube(surface,[start,start.lerp(sheath,.68),sheath+Vector3.UP*.004],
   [.00198,.00133,.00068],Color("#775c44").lerp(tint,.16+.22*sin(angle)),6,.72,.11)
  if form!=Form.DAUGHTER and index%3!=0:
   var axis := (tip-path[-2]).normalized()
   var length := rng.randf_range(.0074,.0141)
   var head := Color("#87714c") if form==Form.BROWN else Color("#a99c68")
   _spikelet(surface,tip,axis,length,head,angle)
 surface.set_material(skin)
 return Forms.finish(surface)

static func layering_path(start: Vector3, end: Vector3, height: float, lean: Vector3) -> PackedVector3Array:
 var ahead := Vector3(end.x-start.x,0,end.z-start.z).normalized()
 var start_tip := start+Vector3.UP*(height*.91)+ahead*.067+lean
 var end_tip := end+Vector3.UP*height-ahead*.082+lean*.37
 var path := PackedVector3Array()
 for step in SAMPLE_COUNT:
  var progress := float(step)/(SAMPLE_COUNT-1)
  path.append(start.bezier_interpolate(start_tip,end_tip,end,progress))
 return path

static func layering_culm(surface: SurfaceTool, path: PackedVector3Array) -> void:
 var radii := PackedFloat32Array()
 for step in path.size():
  radii.append(lerpf(.00139,.00073,float(step)/(path.size()-1)))
 Forms.tube(surface,path,radii,STEM.lightened(.10),6,.59,.09)
 # A short bulb and a small fan of new shoots emerge where the culm touches mud.
 var end := path[-1]
 var span := end-path[0]
 var ahead := Vector3(span.x,0,span.z).normalized()
 Forms.cluster(surface,end+Vector3.UP*.003,Vector3(.0036,.005,.0031),.43,TIP,7,4,.26)
 for branch in 4:
  var direction := ahead.rotated(Vector3.UP,float(branch)*2.399963)
  var elbow := end+Vector3.UP*(.015+.004*branch)+direction*.006
  var top := elbow+Vector3.UP*(.014+.004*branch)+direction*(.004+.003*branch)
  Forms.tube(surface,[end,elbow,top],[.00078,.00058,.00017],STEM.lightened(.14),5,.76)

static func _spikelet(surface: SurfaceTool, base: Vector3, axis: Vector3, length: float,
 head: Color, phase: float) -> void:
 var tip := base+axis*length
 Forms.tube(surface,[base,base.lerp(tip,.29),base.lerp(tip,.57),base.lerp(tip,.82),tip],
  [.00058,.00143,.00153,.00083,.00012],head.darkened(.19),7)
 var across := axis.cross(Vector3.FORWARD).normalized()
 for scale in 22:
  var t := float(scale)/22
  var rad := sin(PI*(.12+.85*t))
  var outward := across.rotated(axis,phase+scale*2.399963)
  var wing := outward.cross(axis)
  var seat := base.lerp(tip,t*.83)+outward*(.00109*rad)
  var shoulder := seat+axis*(length*.104)+outward*(.00061*rad)
  var end := seat+axis*(length*(.12+.11*(1.0-t)))+outward*(.00032*rad)
  var left := shoulder+wing*(.00062*rad)-outward*.00013
  var right := shoulder-wing*(.00058*rad)-outward*.00013
  var pale := head.lerp(Color("#d1bf86"),.36+.21*sin(float(scale)*4.2))
  Forms.triangle(surface,seat,shoulder,left,head)
  Forms.triangle(surface,seat,right,shoulder,head.darkened(.13))
  Forms.triangle(surface,left,shoulder,end,pale)
  Forms.triangle(surface,shoulder,right,end,pale.darkened(.07))
