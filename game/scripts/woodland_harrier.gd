extends "res://scripts/woodland_animal_rig.gd"

const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const BACK := Color("#7d8790")
const BELLY := Color("#d1d4ce")
const WHITE := Color("#e3e4d9")
const FLIGHT_FEATHER := Color("#30333b")
const ROUTE := [
 Vector2(104.7,9.0),Vector2(117.9,9.3),Vector2(121.5,12.5),
 Vector2(117.4,16.0),Vector2(105.2,16.2),Vector2(101.9,19.1),
 Vector2(105.8,22.5),Vector2(116.9,23.0),Vector2(119.9,25.0),
 Vector2(113.0,26.0),Vector2(103.5,22.5),Vector2(100.7,14.4)]
const SPEED := 4.63

var terrain_at: Callable
var route := Curve2D.new()
var bird: Node3D
var head: Node3D
var tail: Node3D
var wings: Array[Dictionary] = []
var elapsed := 0.0

func _ready() -> void:
 _build_route()
 _build_harrier()
 _process(0.0)

func _build_route() -> void:
 route.bake_interval = .20
 for index in ROUTE.size():
  var previous: Vector2 = ROUTE[posmod(index-1,ROUTE.size())]
  var here: Vector2 = ROUTE[index]
  var next: Vector2 = ROUTE[(index+1)%ROUTE.size()]
  var reach := minf(here.distance_to(previous),here.distance_to(next))*.38
  var handle := previous.direction_to(next)*reach
  route.add_point(here,-handle,handle)
 route.add_point(ROUTE[0],route.get_point_in(0),route.get_point_out(0))

func _build_harrier() -> void:
 bird = _new_animal("NorthernHarrier",0)
 field_animals.back().habitat_id = &"ontario_backshore_meadow"
 var plume := Meshes.material(Meshes.FEATHERS,false,1.30)
 var mantle := Meshes.material(Meshes.FEATHERS,false,1.42)
 mantle.set_shader_parameter("harrier_rump",true)
 Meshes.loft(bird,[
  Vector4(-.172,.013,.010,.016),Vector4(-.132,.009,.035,.044),
  Vector4(-.069,.011,.061,.057),Vector4(.013,.013,.064,.050),
  Vector4(.093,.015,.045,.035),Vector4(.166,.018,.022,.020),
  Vector4(.199,.020,.010,.008)
 ],BACK,BELLY,mantle,26)
 head = _pivot(bird,Vector3(0,.024,-.124))
 Meshes.loft(head,[
  Vector4(-.066,-.008,.010,.016),Vector4(-.046,.002,.036,.037),
  Vector4(-.010,.011,.042,.043),Vector4(.028,.005,.034,.032),
  Vector4(.051,-.012,.017,.016)
 ],BACK,BELLY,plume,20)
 # The pale face is framed by short, firm feathers around both cheek disks.
 for side: float in [-1.0,1.0]:
  var face := _pivot(head,Vector3(side*.022,.003,-.042))
  face.rotation.y = -side*.40
  _piece(face,BACK.darkened(.20),Vector3.ZERO,Vector3(.049,.063,.016))
  _piece(face,BELLY,Vector3(0,.0006,-.004),Vector3(.040,.052,.011))
  var rim := Forms.start()
  for feather in 14:
   var angle := feather*TAU/14.0
   var root := Vector3(cos(angle)*.015,sin(angle)*.020,-.010)
   var tip := Vector3(cos(angle)*.024,sin(angle)*.028,-.003)
   Forms.leaflet(rim,root,tip,Vector3(cos(angle+PI*.5),sin(angle+PI*.5),0),.0044,.0007,
    BACK.lerp(BELLY,.55+.26*sin(feather*2.43)))
  _colored_detail(face,rim,.93,true)
  var eye := Vector3(side*.0225,.013,-.049)
  _piece(head,Color("#3b3e3d"),eye,Vector3(.0134,.014,.012))
  _piece(head,Color("#bfa860"),eye+Vector3(side*.0021,.0002,-.0049),Vector3(.0081,.0094,.0063))
  _piece(head,FLIGHT_FEATHER,eye+Vector3(side*.003,.0002,-.0081),Vector3(.0052,.0057,.0032))
  _piece(head,WHITE,eye+Vector3(side*.0038,.0023,-.0095),Vector3.ONE*.00165)
 _taper(head,[Vector3(0,-.008,-.047),Vector3(0,-.007,-.062),Vector3(0,-.012,-.072)],
  [.0120,.0102,.0073],Color("#a89148"),8)
 _taper(head,[Vector3(0,-.009,-.065),Vector3(0,-.012,-.078),Vector3(0,-.028,-.079)],
  [.0086,.0066,.0010],FLIGHT_FEATHER,8)
 tail = _pivot(bird,Vector3(0,.015,.133))
 _tail_fan()
 for side: float in [-1.0,1.0]:
  wings.append(_wing(side))
  var talon := _pivot(bird,Vector3(side*.032,-.025,.059))
  var ankle := Vector3(side*.003,-.018,.045)
  _taper(talon,[Vector3.ZERO,Vector3(0,-.014,.025),ankle],[.007,.005,.0038],Color("#aa934a"),5)
  for index in 3:
   var toe := ankle+Vector3((index-1)*.008,-.003,.024-absf(index-1)*.005)
   _taper(talon,[ankle,toe,toe+Vector3(0,-.003,.004)],[.0028,.0021,.0008],FLIGHT_FEATHER,4)

func _tail_fan() -> void:
 var surface := Forms.start()
 for index in range(-5,6):
  var base := Vector3(index*.004,.001,0)
  var tip := Vector3(index*.011,-.008,.202-.0084*absf(index))
  # Dark bars run across the tail beneath the white upper tail coverts.
  for band in 7:
   var start := base.lerp(tip,band/7.0)
   var finish := base.lerp(tip,(band+1.0)/7.0)
   var width := Vector3.RIGHT*(.0098-.0008*maxf(0,band-3))
   var tone := BACK.darkened(.08) if band%2==0 else FLIGHT_FEATHER
   Forms.triangle(surface,start-width,finish-width,start+width,tone)
   Forms.triangle(surface,start+width,finish-width,finish+width,tone.darkened(.08))
  var cover := Vector3(index*.006,.012,.055+.004*sin(index*2.4))
  Forms.leaflet(surface,base+Vector3.UP*.012,cover,Vector3.RIGHT,.0093,.0028,WHITE)
 _colored_detail(tail,surface,.84,true)

func _wing(side: float) -> Dictionary:
 var shoulder := _pivot(bird,Vector3(side*.051,.033,-.059))
 var inside := Forms.start()
 var root := Vector3(0,0,-.022)
 var elbow := Vector3(side*.126,.020,-.036)
 var wrist_point := Vector3(side*.259,.022,.005)
 var inner_edge := Vector3(side*.039,-.006,.165)
 var rear_edge := Vector3(side*.242,.005,.132)
 Forms.triangle(inside,root,elbow,inner_edge,BACK)
 Forms.triangle(inside,inner_edge,elbow,rear_edge,BACK.lightened(.07))
 Forms.triangle(inside,elbow,wrist_point,rear_edge,BACK)
 for feather in 11:
  var t := feather/10.0
  var quill := Vector3(side*lerpf(.023,.230,t),lerpf(.006,.012,t),.053+.015*t)
  var end := quill+Vector3(side*(.021+.030*t),-.006,.116-.013*t)
  Forms.leaflet(inside,quill,end,Vector3.RIGHT,.0148,.0043,
   BACK.lerp(FLIGHT_FEATHER,.18+.24*float(feather%2)))
 _colored_detail(shoulder,inside,.86,true)
 var wrist := _pivot(shoulder,wrist_point)
 var outside := Forms.start()
 var joint_front := Vector3(-side*.051,.004,-.031)
 var joint_back := Vector3(-side*.041,-.008,.122)
 var bend := Vector3(side*.118,-.002,.012)
 var edge := Vector3(side*.225,-.013,.067)
 var covert_edge := Vector3(side*.043,-.003,.110)
 # Overlap the inner wing to keep the wrist covered as the tip flexes.
 Forms.triangle(outside,joint_front,bend,covert_edge,BACK)
 Forms.triangle(outside,joint_front,covert_edge,joint_back,BACK)
 Forms.triangle(outside,bend,edge,Vector3(side*.139,-.013,.111),BACK)
 Forms.triangle(outside,covert_edge,bend,Vector3(side*.139,-.013,.111),BACK.darkened(.085))
 for feather in 9:
  var t := feather/8.0
  var quill := Vector3(side*(.020+.126*t),-.009*t,.049+.010*t)
  var end := Vector3(side*(.065+.192*t),-.017-.013*t,.158-.069*t+.018*sin(t*PI))
  var join := quill.lerp(end,.39)+Vector3.UP*.0025
  Forms.leaflet(outside,quill,join,Vector3(side*.32,0,.95),.018,.0045,BACK)
  Forms.leaflet(outside,join,end,Vector3(side*.32,0,.95),lerpf(.018,.010,t),.0037,
   FLIGHT_FEATHER.lightened(.09*(1.0-t)))
 _colored_detail(wrist,outside,.84,true)
 return {"shoulder":shoulder,"wrist":wrist}

func _process(delta: float) -> void:
 elapsed += delta
 var length := route.get_baked_length()
 var distance := fposmod(8.7+elapsed*SPEED,length)
 var point := route.sample_baked(distance,true)
 var ahead := route.sample_baked(fposmod(distance+.90,length),true)
 var behind := route.sample_baked(fposmod(distance+length-.90,length),true)
 var heading := behind.direction_to(ahead)
 var turn := behind.direction_to(point).angle_to(point.direction_to(ahead))
 var quartering := sin(elapsed*1.42)
 var scan := smoothstep(.60,.94,sin(distance/length*TAU+.39))
 var clearance := 1.64+.22*quartering+.16*sin(elapsed*2.65)-.43*scan+.18*smoothstep(.08,.24,absf(turn))
 var height := maxf(_height(point),lerpf(_height(point),_height(ahead),.48))
 bird.position = Vector3(point.x,height+clearance,point.y)
 bird.rotation = Vector3(-.077-.12*scan+.025*sin(elapsed*1.31),_yaw(heading),
  clampf(-turn*1.16,-.59,.59)+.102*quartering)
 head.rotation.x = -.18-.25*scan
 head.rotation.y = .23*sin(elapsed*1.90)+.095*sin(elapsed*3.11)
 tail.rotation.x = .10*sin(elapsed*1.54)-.13*scan
 tail.rotation.y = clampf(turn*.35,-.16,.16)
 var stroke := smoothstep(.55,.84,sin(elapsed*1.05-.6))
 var beat := elapsed*TAU*2.72
 for index in 2:
  var side := float(index*2-1)
  var wing: Dictionary = wings[index]
  wing.shoulder.rotation.y = -side*(.11+.074*stroke*cos(beat))
  wing.shoulder.rotation.z = side*(.33+stroke*.62*sin(beat))
  wing.wrist.rotation.y = -side*(.17+.12*stroke*cos(beat-.38))
  wing.wrist.rotation.z = side*(.095-.32*stroke*sin(beat-.44))
 _respect_habitats()

func _height(point: Vector2) -> float:
 var terrain: Transform3D = terrain_at.call(point)
 return terrain.origin.y
