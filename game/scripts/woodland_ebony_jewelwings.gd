extends "res://scripts/woodland_animal_rig.gd"

const Creek = preload("res://scripts/woodland_creek.gd")
const HABITAT := &"woodland_creek"
const PERIOD := 10.8
const REST := 7.1
const THORAX_LIFT := .0055
const WING_SECTION := [Vector3(0.0,0.0,0.0),Vector3(.17,.09,.30),
 Vector3(.37,.23,.55),Vector3(.59,.30,.69),Vector3(.77,.25,.72),
 Vector3(.89,.17,.55),Vector3(.97,.055,.31),Vector3(1.0,.0,.12)]

var perches: Array[Transform3D] = []
var adults: Array[Dictionary] = []
var elapsed := 0.0

func _ready() -> void:
 for index in perches.size():
  _build_adult(index,perches[index],index==0)
 _process(0.0)

func _process(delta: float) -> void:
 elapsed += delta
 for adult in adults:
  _pose_adult(adult,fposmod(elapsed+float(adult.phase),PERIOD))
 _respect_habitats()

func _build_adult(index: int, perch: Transform3D, male: bool) -> void:
 var insect := _new_animal("EbonyJewelwing",index)
 insect.set_meta("sex",&"male" if male else &"female")
 field_animals.back().center = .007
 field_animals.back().habitat_id = HABITAT
 var body := _pivot(insect,Vector3.UP*THORAX_LIFT)
 var shine := Color("#177952") if male else Color("#686044")
 var recess := Color("#12372f") if male else Color("#383125")
 var shell := Forms.start()
 Forms.cluster(shell,Vector3(0,0,.0004),Vector3(.00245,.0026,.0043),0.0,shine,10,7,.15)
 Forms.cluster(shell,Vector3(0,-.0001,-.0049),Vector3(.0025,.00146,.00184),.45,shine.darkened(.22),9,5,.12)
 for side: float in [-1.0,1.0]:
  Forms.cluster(shell,Vector3(side*.00218,.00028,-.0055),Vector3(.00129,.00120,.00142),0.0,
   Color("#28332d") if male else Color("#463a27"),9,6,.08)
  Forms.tube(shell,[Vector3(side*.0009,.001,-.0063),Vector3(side*.0015,.00145,-.00755),
   Vector3(side*.00185,.0017,-.00835)],[.00014,.00009,.00004],recess,5)
 for segment in 10:
  var t := float(segment)/9.0
  var z := .0037+.00375*segment
  var radius := lerpf(.00123,.00068,sin(t*PI*.89))
  var bend := .0005*sin(t*PI)-.00135*t*t
  var base := Vector3(0,bend,z)
  Forms.tube(shell,[base,base+Vector3(0,0,.0011),base+Vector3(0,0,.0038)],
   [radius*.87,radius,radius*.89],shine.darkened(.055*float(segment%3)),9,.83,.02)
  Forms.tube(shell,[base,base+Vector3(0,0,.00026)],[radius*.90,radius*.90],shine.lerp(recess,.68),9,.85,.02)
 _colored_detail(body,shell,.32)
 var shell_instance := body.get_child(0) as MeshInstance3D
 var lacquer := shell_instance.material_override as StandardMaterial3D
 lacquer.metallic = .32 if male else .16
 var legs := _pivot(body,Vector3(0,-.0006,0))
 _legs(legs,recess)
 var wings: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  for rear in [false,true]:
   var root := _pivot(body,Vector3(side*(.0013 if rear else .00155),.0012,.0013 if rear else -.00135))
   _wing(root,side,rear,male)
   wings.append(root)
 adults.append({"node":insect,"legs":legs,"wings":wings,"perch":perch,"phase":float(index)*4.4})

func _legs(parent: Node3D, tone: Color) -> void:
 var surface := Forms.start()
 for side: float in [-1.0,1.0]:
  for leg in 3:
   var z := -.0023+leg*.00185
   var socket := Vector3(side*.001,-.00055,z)
   var knee := Vector3(side*(.0035+leg*.00045),-.00155,z+(leg-1)*.00175)
   var foot := Vector3(side*(.0024+leg*.00038),-THORAX_LIFT+.00070,z+(leg-1)*.00245)
   Forms.tube(surface,[socket,knee,foot],[.00025,.00017,.00011],tone,5)
   Forms.tube(surface,[foot,foot+Vector3(-side*.00024,.00003,-.0007),
    foot+Vector3(-side*.00039,-.00011,-.00091)],[.00012,.00008,.000055],tone,5)
 _colored_detail(parent,surface,.62)

func _wing(root: Node3D, side: float, rear: bool, male: bool) -> void:
 var membrane := Forms.start()
 var veins := Forms.start()
 var length := .0302 if rear else .0326
 var width := .0102 if rear else .0093
 var pigment := Color("#20252a") if male else Color(.26,.19,.10,.68)
 var rib_color := Color("#30313a") if male else Color("#534432")
 var veins_at := [0.0,.21,.43,.66,.84,1.0]
 var previous := PackedVector3Array()
 for row in WING_SECTION.size():
  var section: Vector3 = WING_SECTION[row]
  var edge := PackedVector3Array()
  for lane: float in veins_at:
   var span := lerpf(-section.y,section.z,lane)
   edge.append(Vector3(side*width*span,.0006*sin(PI*section.x)*sin(PI*lane),section.x*length))
  if row>0:
   for lane in range(edge.size()-1):
    var shade := pigment.lightened(.045*sin(float(row)*1.15+lane*.63))
    Forms.triangle(membrane,previous[lane],edge[lane],previous[lane+1],shade)
    Forms.triangle(membrane,previous[lane+1],edge[lane],edge[lane+1],shade)
   for lane in edge.size():
    Forms.tube(veins,[previous[lane],edge[lane]],[.000072,.000060],rib_color,4)
   if row>=2 and row<edge.size():
    for lane in range(edge.size()-1):
     var last := previous[lane].lerp(edge[lane],.46)
     for fraction: float in [.69,.90]:
      var end := previous[lane+1].lerp(edge[lane+1],fraction)
      Forms.tube(veins,[last,end],[.000041,.000040],rib_color,4)
      last = previous[lane].lerp(edge[lane],fraction)
  if not male and row==5:
   var corner := PackedVector3Array([previous[-1].lerp(edge[-1],.62),edge[-1],
    edge[-1].lerp(edge[-2],.82),previous[-1].lerp(previous[-2],.77).lerp(edge[-1].lerp(edge[-2],.82),.62)])
   var white := Color("#efe9d9")
   for offset: Vector3 in [Vector3.UP*.00012,Vector3.DOWN*.00012]:
    Forms.triangle(veins,corner[0]+offset,corner[1]+offset,corner[2]+offset,white)
    Forms.triangle(veins,corner[0]+offset,corner[2]+offset,corner[3]+offset,white)
  previous = edge
 _colored_detail(root,membrane,.54,true)
 if not male:
  var film := root.get_child(0) as MeshInstance3D
  var transparent := film.material_override as StandardMaterial3D
  transparent.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 _colored_detail(root,veins,.60,true)

func _foray(home: Vector3, progress: float) -> Vector3:
 # The loop follows the shape and downhill grade of this reach.
 var angle := progress*TAU
 var sweep := .5-.5*cos(angle)
 var x := home.x+.64*sin(angle)+.78*sweep
 var shore := (home.z-Creek.center(home.x))/Creek.width(home.x)
 var across := shore*(1.0-.91*sweep)
 var z := Creek.center(x)+Creek.width(x)*across
 var y := home.y+Creek.grade(x)-Creek.grade(home.x)
 y += .46*pow(sin(progress*PI),.85)+.07*sweep*sin(angle*5.0)
 return Vector3(x,y,z)

func _pose_adult(adult: Dictionary, clock: float) -> void:
 var insect: Node3D = adult.node
 var perch: Transform3D = adult.perch
 var air := 0.0
 var flutter := .043*sin(clock*3.7)
 insect.transform = perch
 if clock>=REST:
  var travel := (clock-REST)/(PERIOD-REST)
  var progress := smoothstep(0.0,1.0,travel)
  var point := _foray(perch.origin,progress)
  var path := _foray(perch.origin,progress+.001)-_foray(perch.origin,progress-.001)
  var yaw := _yaw(Vector2(path.x,path.z))
  air = smoothstep(0.0,.18,travel)*(1.0-smoothstep(.83,1.0,travel))
  var bank := .28*sin(progress*TAU)*air
  var flight := Basis.from_euler(Vector3(.12*sin(progress*TAU*2.0),yaw,bank))
  insect.transform = Transform3D(perch.basis.slerp(flight,air),point)
  flutter = .77*sin(clock*TAU*17.2)
 var legs: Node3D = adult.legs
 legs.rotation.x = -.64*air
 var wings: Array[Node3D] = adult.wings
 for index in wings.size():
  var side := -1.0 if index<2 else 1.0
  var rear := index%2==1
  var fold := 1.36 if rear else 1.44
  var beat := flutter+(.17*sin(clock*TAU*17.2+.61) if rear else 0.0)
  wings[index].rotation = Vector3(-.035 if rear else .015,
   side*lerpf(.019,.85 if rear else 1.09,air),side*lerpf(fold+flutter,.14+beat,air))
