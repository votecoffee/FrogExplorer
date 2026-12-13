extends "res://scripts/woodland_animal_rig.gd"

const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const Landforms = preload("res://scripts/woodland_landforms.gd")
const SAND := Color("#83786b")
const WHITE := Color("#d7d5ca")
const FLIGHT := Color("#504a42")
const DARK := Color("#282522")
const ORANGE := Color("#c78843")
const STAND_HEIGHT := .073
const NECK_HEIGHT := .005
# Each route point gives an x-coordinate and a distance inland from the lake.
const SHELF := [Vector2(128.3,.93),Vector2(130.6,.70),Vector2(133.4,1.32),
 Vector2(135.2,.79),Vector2(137.0,.87)]
const BURSTS := 11
const BURST_TIME := 2.20
const FORAGE_TIME := BURSTS*BURST_TIME
const FLIGHT_TIME := 31.0

var terrain_at: Callable
var foraging_route := Curve2D.new()
var offshore := Curve3D.new()
var bird: Node3D
var body: Node3D
var neck: Node3D
var head: Node3D
var feet: Array[Node3D] = []
var folded: Array[Node3D] = []
var spread: Array[Node3D] = []
var elapsed := 0.0

func _ready() -> void:
 _build_route()
 _build_plover()
 _process(0.0)

func _build_route() -> void:
 foraging_route.bake_interval = .07
 var visits: Array[Vector2] = []
 for stop: Vector2 in SHELF:
  visits.append(Vector2(stop.x,Landforms.open_shore_z(stop.x)+stop.y))
 for index in visits.size():
  var here := visits[index]
  var before := visits[maxi(0,index-1)]
  var after := visits[mini(visits.size()-1,index+1)]
  var tangent := before.direction_to(after)*.49
  foraging_route.add_point(here,-tangent,tangent)
 var start := visits.front() as Vector2
 var finish := visits.back() as Vector2
 var flight_points: Array[Vector3] = [
  Vector3(finish.x,_height(finish)+STAND_HEIGHT,finish.y),
  Vector3(145,1.9,-29),Vector3(153,3.8,-51),Vector3(137,5.0,-76),
  Vector3(112,3.9,-62),Vector3(116,1.9,-36),
  Vector3(start.x,_height(start)+STAND_HEIGHT,start.y)]
 offshore.bake_interval = .20
 for index in flight_points.size():
  var here := flight_points[index]
  var before := flight_points[maxi(0,index-1)]
  var after := flight_points[mini(flight_points.size()-1,index+1)]
  var reach := minf(here.distance_to(before),here.distance_to(after))*.28
  var tangent := before.direction_to(after)*reach
  if index==0:
   tangent = Vector3(1,.13,-.26)*1.7
  elif index==flight_points.size()-1:
   tangent = Vector3(.98,-.09,-.08)*1.8
  offshore.add_point(here,-tangent,tangent)

func _build_plover() -> void:
 bird = _new_animal("PipingPlover",0)
 field_animals.back().habitat_id = &"ontario_quiet_shore"
 field_animals.back().center = .022
 body = _pivot(bird,Vector3.ZERO)
 neck = _pivot(body,Vector3(0,NECK_HEIGHT,-.034))
 head = _pivot(neck,Vector3(0,.030,-.014))
 var feathers := Meshes.material(Meshes.FEATHERS,false,.94)
 var collar := Meshes.material(Meshes.FEATHERS,false,.86)
 collar.set_shader_parameter("plover_mark",1)
 var cap := Meshes.material(Meshes.FEATHERS,false,.82)
 cap.set_shader_parameter("plover_mark",2)
 for plumage: ShaderMaterial in [feathers,collar,cap]:
  plumage.set_shader_parameter("feather_grain_strength",.28)
 var torso := Meshes.loft(body,[
  Vector4(-.061,.006,.004,.009),Vector4(-.050,.006,.018,.022),
  Vector4(-.036,.006,.028,.028),Vector4(-.016,.001,.031,.029),Vector4(.013,.002,.027,.024),
  Vector4(.044,.006,.016,.013),Vector4(.057,.010,.007,.006)
 ],SAND,WHITE,feathers,28)
 torso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 Meshes.loft(neck,[
  Vector4(-.031,.018,.005,.012),Vector4(-.025,.018,.014,.019),
  Vector4(-.014,.017,.020,.025),Vector4(.002,.015,.022,.025),
  Vector4(.017,.012,.019,.019),Vector4(.030,.010,.009,.008)
 ],SAND.lightened(.11),WHITE,collar,28)
 Meshes.loft(head,[
  Vector4(-.031,-.004,.004,.006),Vector4(-.027,.002,.012,.012),
  Vector4(-.018,.007,.017,.017),Vector4(-.008,.010,.020,.020),
  Vector4(.005,.008,.021,.020),Vector4(.016,.007,.018,.017),
  Vector4(.024,.004,.014,.013),Vector4(.030,.001,.005,.005)
 ],SAND.lightened(.15),WHITE,cap,28)
 var bill := Forms.start()
 Forms.tube(bill,[Vector3(0,-.004,-.026),Vector3(0,-.007,-.041)],
  [.0048,.0035],ORANGE,9,.74,0.0)
 Forms.tube(bill,[Vector3(0,-.007,-.041),Vector3(0,-.008,-.047),Vector3(0,-.010,-.050)],
  [.0035,.0021,.0005],DARK,9,.74,0.0)
 _colored_detail(head,bill,.51)
 var tail := Forms.start()
 for index in range(-3,4):
  var root := Vector3(index*.003,.014,.034)
  var tip := Vector3(index*.004,.008,.079-.002*absf(index))
  var band := root.lerp(tip,.58)
  Forms.leaflet(tail,root,band,Vector3.RIGHT,.0051,.001,WHITE)
  Forms.leaflet(tail,band,tip,Vector3.RIGHT,.0048,.001,FLIGHT if abs(index)<3 else WHITE)
 _colored_detail(body,tail,.87,true)
 for side: float in [-1.0,1.0]:
  var eye := Vector3(side*.017,.009,-.012)
  _piece(head,Color("#a68b54"),eye,Vector3(.0074,.0122,.0122))
  _piece(head,Color("#1b1916"),eye+Vector3(side*.0022,0,0),Vector3(.0057,.0101,.0101))
  _piece(head,WHITE,eye+Vector3(side*.0044,.002,-.002),Vector3.ONE*.0021)
  feet.append(_leg(side))
  folded.append(_folded_wing(side,feathers))
  spread.append(_flight_wing(side))

func _leg(side: float) -> Node3D:
 var leg := _pivot(bird,Vector3(side*.016,0,.005))
 var surface := Forms.start()
 var hock := Vector3(side*.001,-.026,.004)
 var ankle := Vector3(side*.003,-.067,0)
 Forms.tube(surface,[Vector3.ZERO,hock,ankle],[.0034,.0027,.0020],ORANGE,7)
 for digit in range(-1,2):
  var tip := ankle+Vector3(digit*.007,-.004,-.016+.003*absf(digit))
  Forms.tube(surface,[ankle,ankle.lerp(tip,.54),tip],[.0019,.0012,.00074],ORANGE.darkened(.11),5)
  Forms.tube(surface,[tip,tip+Vector3(digit*.001,-.001,-.003)],[.00076,.00028],DARK,5)
 _colored_detail(leg,surface,.82)
 return leg

func _folded_wing(side: float, feathers: Material) -> Node3D:
 var wing := _pivot(body,Vector3(side*.019,.015,.002))
 wing.rotation.y = -side*.11
 Meshes.loft(wing,[
  Vector4(-.032,.005,.004,.005),Vector4(-.019,.005,.014,.013),
  Vector4(.006,.001,.015,.013),Vector4(.033,-.003,.010,.007),
  Vector4(.061,-.005,.003,.001)
 ],SAND.darkened(.050),SAND.darkened(.10),feathers,16)
 var quills := Forms.start()
 for index in 6:
  var t := index/5.0
  var root := Vector3(side*(.010-.002*t),.008-.016*t,-.008+.033*t)
  var tip := Vector3(side*(.009-.005*t),.002-.009*t,.039+.024*t)
  Forms.leaflet(quills,root,tip,Vector3.UP,.0056,.0013,SAND.darkened(.10+.28*t))
 _colored_detail(wing,quills,.84,true)
 return wing

func _flight_wing(side: float) -> Node3D:
 var wing := _pivot(body,Vector3(side*.022,.017,-.024))
 var surface := Forms.start()
 var leading := [Vector3.ZERO,Vector3(side*.071,.006,-.014),Vector3(side*.126,.005,.013),Vector3(side*.163,0,.047)]
 var trailing := [Vector3(0,0,.055),Vector3(side*.072,.002,.068),Vector3(side*.128,0,.065),Vector3(side*.163,0,.047)]
 for panel in leading.size()-1:
  var front: Vector3 = leading[panel]
  var next_front: Vector3 = leading[panel+1]
  var rear: Vector3 = trailing[panel]
  var next_rear: Vector3 = trailing[panel+1]
  _wing_panel(surface,front,next_front,front.lerp(rear,.46),next_front.lerp(next_rear,.46),SAND)
  _wing_panel(surface,front.lerp(rear,.46),next_front.lerp(next_rear,.46),
   front.lerp(rear,.65),next_front.lerp(next_rear,.65),WHITE)
  _wing_panel(surface,front.lerp(rear,.65),next_front.lerp(next_rear,.65),rear,next_rear,FLIGHT)
 for index in 11:
  var t := index/10.0
  var root := Vector3(side*.127*t,.002,.040+.008*sin(t*PI))
  var tip := Vector3(side*(.014+.153*t),-.002,.069+.013*sin(t*PI)-.021*t*t)
  Forms.leaflet(surface,root,tip,Vector3.RIGHT,.0071,.0015,FLIGHT.darkened(.09*t))
 _colored_detail(wing,surface,.85,true)
 return wing

func _wing_panel(surface: SurfaceTool, near_front: Vector3, far_front: Vector3,
                 near_back: Vector3, far_back: Vector3, tone: Color) -> void:
 Forms.triangle(surface,near_front,far_front,near_back,tone)
 if far_front.distance_squared_to(far_back)>.0000001:
  Forms.triangle(surface,far_front,far_back,near_back,tone)

func _process(delta: float) -> void:
 elapsed += delta
 var phase := fposmod(elapsed,FORAGE_TIME+FLIGHT_TIME)
 if phase<FORAGE_TIME:
  _forage(phase)
  _respect_habitats()
 else:
  # The flight passes out of the beach feeding territory and over Lake Ontario.
  _fly((phase-FORAGE_TIME)/FLIGHT_TIME)

func _forage(phase: float) -> void:
 var run := phase/BURST_TIME
 var beat := fposmod(run,1.0)
 var length := foraging_route.get_baked_length()
 var distance := (floorf(run)+smoothstep(.06,.73,beat))*length/BURSTS
 var point := foraging_route.sample_baked(distance,true)
 var forward := foraging_route.sample_baked(clampf(distance+.14,0.0,length),true)
 var behind := foraging_route.sample_baked(maxf(0.0,distance-.14),true)
 var effort := smoothstep(.06,.19,beat)*(1.0-smoothstep(.58,.73,beat))
 var peck := pow(maxf(0.0,sin(PI*smoothstep(.73,.98,beat))),3.0)
 var gait := distance/.142
 var bed := _height(point)
 bird.position = Vector3(point.x,bed+STAND_HEIGHT+.0025*sin(gait*2.0*TAU)*effort,point.y)
 bird.rotation = Vector3(0,_yaw(behind.direction_to(forward)),0)
 body.rotation.x = -.42*peck-.068*effort
 neck.position.y = NECK_HEIGHT-.012*peck
 neck.rotation = Vector3(-.55*peck,.16*sin(phase*5.1)*(1.0-peck)*(1.0-effort),0)
 head.rotation.x = -.14*peck+.050*sin(gait*TAU)*effort
 for index in feet.size():
  var foot := feet[index]
  var cycle := fposmod(gait+index*.5,1.0)
  var swing := smoothstep(.56,1.0,cycle)
  var pace := lerpf(-.033,.033,minf(cycle/.56,1.0))-.066*swing
  var offset := bird.basis*Vector3(foot.position.x,0,.005+pace*effort-.008)
  foot.position.z = .005+pace*effort
  foot.position.y = _height(point+Vector2(offset.x,offset.z))-bird.position.y+.072+sin(PI*swing)*.019*effort
  foot.rotation.x = -.28*sin(swing*PI)*effort
 _wings(0.0,0.0)

func _fly(fraction: float) -> void:
 var length := offshore.get_baked_length()
 var distance := length*(.31*fraction+.69*smoothstep(0.0,1.0,fraction))
 var at := offshore.sample_baked(distance,true)
 var forward := offshore.sample_baked(minf(length,distance+.37),true)
 var behind := offshore.sample_baked(maxf(0.0,distance-.37),true)
 var heading := behind.direction_to(forward)
 var turn := Vector2(at.x-behind.x,at.z-behind.z).angle_to(Vector2(forward.x-at.x,forward.z-at.z))
 var lift := smoothstep(0.0,.10,fraction)*(1.0-smoothstep(.91,1.0,fraction))
 at.y = maxf(at.y,maxf(0.0,_height(Vector2(at.x,at.z)))+STAND_HEIGHT)
 bird.position = at
 bird.rotation = Vector3(asin(clampf(heading.y,-.41,.41)),_yaw(Vector2(heading.x,heading.z)),
  clampf(-turn*3.4,-.5,.5)*lift)
 body.rotation.x = 0.0
 neck.position.y = NECK_HEIGHT
 neck.rotation = Vector3(.10*lift,0,0)
 head.rotation.x = -.08*lift
 for foot in feet:
  foot.position.y = .033*lift
  foot.position.z = .005+.011*lift
  foot.rotation.x = -1.47*lift
 var flap := sin(elapsed*TAU*6.3)*(.53+.26*(1.0-lift))
 var extended := smoothstep(0.0,.050,fraction)*(1.0-smoothstep(.96,1.0,fraction))
 _wings(extended,flap)

func _wings(extension: float, flap: float) -> void:
 for index in feet.size():
  var side := float(index*2-1)
  folded[index].visible = extension<.16
  spread[index].visible = extension>=.16
  spread[index].scale.x = lerpf(.45,1.0,extension)
  spread[index].rotation = Vector3(0,-side*(.14+.84*(1.0-extension)),side*flap*extension)

func _height(point: Vector2) -> float:
 var support: Transform3D = terrain_at.call(point)
 return support.origin.y
