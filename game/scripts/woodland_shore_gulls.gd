extends "res://scripts/woodland_animal_rig.gd"

const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const Landforms = preload("res://scripts/woodland_landforms.gd")
const WALK_TIME := 12.8
const FLIGHT_TIME := 9.9
const STAND_HEIGHT := .128
const WHITE := Color("#dbded7")
const MANTLE := Color("#89969e")
const PRIMARY := Color("#292d34")
const BILL := Color("#c4a347")

var terrain_at: Callable
var water_at: Callable
var gulls: Array[Dictionary] = []
var elapsed := 0.0

func _ready() -> void:
 var beaches := [141.5,152.8,163.3]
 for index in beaches.size():
  _add_gull(index,beaches[index])
 _process(0.0)

func _add_gull(index: int, beach_x: float) -> void:
 var bird := _new_animal("RingBilledGull",index)
 field_animals.back().habitat_id = &"lake_ontario_shore"
 bird.scale = Vector3.ONE*(.94+.037*index)
 var body := _pivot(bird,Vector3.ZERO)
 var neck := _pivot(body,Vector3(0,.021,-.118))
 var head := _pivot(neck,Vector3(0,.073,-.064))
 var plumage := Meshes.material(Meshes.FEATHERS,false,1.21)
 Meshes.loft(body,[
  Vector4(-.173,.019,.004,.009),Vector4(-.143,.028,.043,.050),
  Vector4(-.088,.030,.062,.071),Vector4(-.013,.028,.065,.068),
  Vector4(.064,.030,.056,.052),Vector4(.129,.032,.037,.033),
  Vector4(.187,.035,.018,.013),Vector4(.223,.034,.012,.003)
 ],WHITE,WHITE.darkened(.06),plumage,26)
 Meshes.loft(neck,[
  Vector4(-.081,.068,.021,.042),Vector4(-.051,.049,.036,.053),
  Vector4(-.009,.021,.044,.051),Vector4(.038,.009,.044,.048)
 ],WHITE,WHITE.darkened(.09),plumage,20)
 Meshes.loft(head,[
  Vector4(-.056,.005,.014,.020),Vector4(-.037,.015,.026,.032),
  Vector4(-.008,.020,.033,.037),Vector4(.028,.014,.032,.030),
  Vector4(.050,.002,.020,.022),Vector4(.061,-.005,.005,.006)
 ],WHITE,WHITE.darkened(.07),plumage,24)
 var beak := Forms.start()
 # Separate tapered sections keep the subterminal ring visible at every angle.
 Forms.tube(beak,[Vector3(0,-.005,-.040),Vector3(0,-.006,-.070)],
  [.0131,.0103],BILL,8,.70,0.0)
 Forms.tube(beak,[Vector3(0,-.006,-.070),Vector3(0,-.008,-.084)],
  [.0103,.0080],PRIMARY,8,.70,0.0)
 Forms.tube(beak,[Vector3(0,-.008,-.084),Vector3(0,-.010,-.097),Vector3(0,-.011,-.105)],
  [.0080,.0048,.0004],BILL,8,.70,0.0)
 _colored_detail(head,beak,.54)
 var legs: Array[Node3D] = []
 var wings: Array[Dictionary] = []
 for side: float in [-1.0,1.0]:
  var eye := Vector3(side*.028,.022,-.024)
  _piece(head,Color("#a96c53"),eye,Vector3(.0101,.014,.013))
  _piece(head,Color("#dad08d"),eye+Vector3(side*.0036,0,0),Vector3(.008,.011,.010))
  _piece(head,PRIMARY,eye+Vector3(side*.007,.0004,-.0012),Vector3(.0038,.0064,.0058))
  legs.append(_leg(bird,side))
  wings.append(_wing(body,side,plumage))
 var on_sand := _sand_point(beach_x-2.10)
 var takeoff := _sand_point(beach_x+2.10)
 gulls.append({"node":bird,"body":body,"neck":neck,"head":head,"legs":legs,"wings":wings,
  "sand_start":on_sand,"sand_end":takeoff,"offshore":Vector2(beach_x,Landforms.open_shore_z(beach_x)-7.8),
  "phase":[1.2,9.3,18.2][index],"lift":2.4+index*.21})

func _leg(bird: Node3D, side: float) -> Node3D:
 var leg := _pivot(bird,Vector3(side*.030,0,.009))
 var surface := Forms.start()
 var knee := Vector3(side*.003,-.066,.012)
 var ankle := Vector3(side*.005,-.119,.003)
 Forms.tube(surface,[Vector3.ZERO,knee,ankle],[.0073,.0060,.0043],BILL,6)
 var middle := ankle+Vector3(0,-.009,-.042)
 var inner := ankle+Vector3(-side*.017,-.009,-.032)
 var outer := ankle+Vector3(side*.019,-.009,-.030)
 Forms.triangle(surface,ankle,middle,inner,BILL.darkened(.11))
 Forms.triangle(surface,ankle,outer,middle,BILL)
 for toe: Vector3 in [inner,middle,outer]:
  Forms.tube(surface,[ankle,ankle.lerp(toe,.62),toe],[.0022,.0018,.0011],BILL.lightened(.09),4)
 _colored_detail(leg,surface,.71,true)
 return leg

func _wing(body: Node3D, side: float, plumage: Material) -> Dictionary:
 var folded := _pivot(body,Vector3(side*.042,.046,.009))
 folded.rotation.y = side*.073
 Meshes.loft(folded,[
  Vector4(-.111,.010,.005,.006),Vector4(-.072,.008,.034,.026),
  Vector4(.008,-.002,.036,.029),Vector4(.082,-.006,.025,.017),Vector4(.149,-.012,.013,.009)
 ],MANTLE,MANTLE.darkened(.12),plumage,17)
 Meshes.loft(folded,[
  Vector4(.112,-.006,.017,.012),Vector4(.158,-.013,.016,.007),
  Vector4(.207,-.016,.010,.005),Vector4(.226,-.017,.003,.002)
 ],PRIMARY,PRIMARY,plumage,15)
 _piece(folded,WHITE,Vector3(side*.010,-.008,.177),Vector3(.006,.004,.011))
 _piece(folded,WHITE,Vector3(side*.004,-.012,.217),Vector3(.007,.004,.009))
 var shoulder := _pivot(body,Vector3(side*.053,.053,-.049))
 var inner := Forms.start()
 _wing_panel(inner,side,[
  Vector4(0,0,-.031,.177),Vector4(.074,.012,-.039,.189),
  Vector4(.179,.021,-.017,.162),Vector4(.245,.023,.025,.141)
 ],MANTLE)
 _colored_detail(shoulder,inner,.83,true)
 var wrist := _pivot(shoulder,Vector3(side*.237,.023,.023))
 var outer := Forms.start()
 _wing_panel(outer,side,[
  Vector4(0,0,-.012,.123),Vector4(.080,-.005,.005,.108),
  Vector4(.166,-.011,.033,.098),Vector4(.243,-.020,.063,.101)
 ],MANTLE,true)
 # Sweep individual outer primaries toward the pinched wingtip.
 for index in 8:
  var progress := index/7.0
  var base := Vector3(side*(.004+.154*progress),-.004-.010*progress,.064+.009*progress)
  var tip := Vector3(side*(.062+.203*progress),-.007-.019*progress,.145-.050*progress)
  var width := lerpf(.013,.0072,progress)
  Forms.leaflet(outer,base,tip,Vector3(0,0,1),width,.003,
   PRIMARY.lightened(.08*(1.0-progress)) if index>=2 else MANTLE.darkened(.10))
  if index>=5:
   var mirror := base.lerp(tip,.84)+Vector3.UP*.0034
   Forms.leaflet(outer,mirror,tip+Vector3.UP*.0034,Vector3(0,0,1),width*.46,.0008,WHITE)
 Forms.leaflet(outer,Vector3(side*.209,-.010,.073),Vector3(side*.235,-.015,.090),
  Vector3(0,0,1),.0065,.0037,WHITE)
 _colored_detail(wrist,outer,.79,true)
 return {"folded":folded,"shoulder":shoulder,"wrist":wrist}

func _wing_panel(surface: SurfaceTool, side: float, rows: Array[Vector4], tone: Color, outer := false) -> void:
 for index in range(1,rows.size()):
  var previous := rows[index-1]
  var next := rows[index]
  var front := Vector3(side*previous.x,previous.y,previous.z)
  var back := Vector3(side*previous.x,previous.y-.006,previous.w)
  var edge := Vector3(side*next.x,next.y,next.z)
  var tail := Vector3(side*next.x,next.y-.006,next.w)
  var ridge := front.lerp(back,.38)+Vector3.UP*.012
  var ridge_end := edge.lerp(tail,.38)+Vector3.UP*.011
  var leading := PRIMARY if outer and index>=3 else tone
  var trailing := PRIMARY if outer and index>=2 else tone
  Forms.triangle(surface,front,edge,ridge,leading.lightened(.036))
  Forms.triangle(surface,ridge,edge,ridge_end,leading)
  Forms.triangle(surface,ridge,ridge_end,back,trailing.darkened(.045))
  Forms.triangle(surface,back,ridge_end,tail,trailing.darkened(.085))

func _sand_point(x: float) -> Vector2:
 return Vector2(x,Landforms.open_shore_z(x)+.97+.12*sin(x*.37))

func _height(point: Vector2) -> float:
 var support: Transform3D = terrain_at.call(point)
 return support.origin.y

func _process(delta: float) -> void:
 elapsed += delta
 for gull in gulls:
  var phase := fposmod(elapsed+float(gull.phase),WALK_TIME+FLIGHT_TIME)
  if phase<WALK_TIME:
   _walk_shore(gull,phase)
  else:
   _fly_shore(gull,(phase-WALK_TIME)/FLIGHT_TIME)
 _respect_habitats()

func _walk_shore(gull: Dictionary, phase: float) -> void:
 var fraction := .47*smoothstep(0.0,4.8,phase)+.53*smoothstep(6.8,WALK_TIME,phase)
 var start: Vector2 = gull.sand_start
 var finish: Vector2 = gull.sand_end
 var point := _sand_point(lerpf(start.x,finish.x,fraction))
 var bearing := _sand_point(point.x+.13)-point
 var gait := start.distance_to(finish)*fraction/.193+float(gull.phase)
 var pause := smoothstep(4.38,4.94,phase)*(1.0-smoothstep(6.52,7.03,phase))
 var peck := pause*pow(maxf(0.0,sin((phase-4.90)*TAU*1.12)),2.0)
 var bird: Node3D = gull.node
 var scale := bird.scale.y
 bird.rotation = Vector3(0,_yaw(bearing),0)
 var bed := _height(point)
 bird.position = Vector3(point.x,bed+scale*(STAND_HEIGHT+.004*sin(gait*TAU)*(1.0-pause)),point.y)
 gull.body.rotation.x = -.125*peck
 gull.neck.rotation.x = -1.07*peck+.042*sin(gait*TAU)*(1.0-pause)
 gull.neck.rotation.y = .17*sin(phase*1.12)*(1.0-peck)
 for index in 2:
  var leg: Node3D = gull.legs[index]
  var cycle := fposmod(gait+index*.50,1.0)
  var swing := smoothstep(.52,1.0,cycle)
  var pace := lerpf(-.039,.039,smoothstep(0.0,.52,cycle))-.078*swing
  var lift := sin(PI*swing)*.023
  var offset := Basis(Vector3.UP,bird.rotation.y)*Vector3(leg.position.x,0,pace+.009)*scale
  var foot_bed := _height(point+Vector2(offset.x,offset.z))
  leg.position.y = STAND_HEIGHT+(foot_bed-bird.position.y)/scale+lift*(1.0-pause)
  leg.position.z = .009+pace
  leg.rotation.x = 0.0
 _pose_wings(gull,0.0,0.0)

func _fly_shore(gull: Dictionary, fraction: float) -> void:
 var takeoff: Vector2 = gull.sand_end
 var land: Vector2 = gull.sand_start
 var turn: Vector2 = gull.offshore
 var start := takeoff
 var exit := takeoff+(_sand_point(takeoff.x+.20)-takeoff).normalized()*3.1
 var entry := turn+Vector2(5.3,.43)
 var finish := turn
 var progress := fraction*2.0
 if fraction>=.5:
  start = turn
  exit = turn-Vector2(5.3,.43)
  entry = land+Vector2(-3.8,-.90)
  finish = land
  progress -= 1.0
 var point := start.bezier_interpolate(exit,entry,finish,progress)
 var heading := start.bezier_derivative(exit,entry,finish,progress)
 var bird: Node3D = gull.node
 var span := sin(PI*fraction)
 var gain := pow(maxf(0.0,span),1.22)
 var bank := .25*sin(TAU*fraction)*smoothstep(0.0,.25,span)
 var sweep := float(gull.phase)+elapsed*TAU*3.14
 var glide := smoothstep(.22,.39,fraction)*(1.0-smoothstep(.70,.83,fraction))
 var flare := sin(PI*smoothstep(.83,1.0,fraction))
 var flap := sin(sweep)*lerpf(.79,.18,glide)+.14+.23*flare
 var pitch := .16*sin(PI*minf(fraction/.27,1.0))+.18*flare
 var bottom := _height(point)
 var surface: float = water_at.call(point)
 var altitude := lerpf(_height(takeoff),_height(land),fraction)+STAND_HEIGHT*bird.scale.y+gain*float(gull.lift)
 bird.position = Vector3(point.x,maxf(altitude,maxf(bottom,surface)+STAND_HEIGHT*bird.scale.y),point.y)
 bird.rotation = Vector3(pitch,_yaw(heading),bank)
 gull.body.rotation.x = 0.0
 gull.neck.rotation = Vector3(-.14*gain,.045*sin(sweep*.26),0)
 for leg: Node3D in gull.legs:
  leg.position.y = .051*gain
  leg.position.z = .009+.028*gain
  leg.rotation.x = -.95*gain
 _pose_wings(gull,smoothstep(.0,.16,span),flap)

func _pose_wings(gull: Dictionary, spread: float, flap: float) -> void:
 for index in 2:
  var side := float(index*2-1)
  var wing: Dictionary = gull.wings[index]
  wing.folded.visible = spread<.37
  wing.shoulder.visible = spread>=.37
  wing.shoulder.scale.x = lerpf(.51,1.0,spread)
  wing.shoulder.rotation.z = side*spread*flap
  wing.shoulder.rotation.y = -side*(1.0-spread)*.64
  wing.wrist.rotation.z = side*(.13-.30*flap)
  wing.wrist.rotation.y = -side*(.12+.29*(1.0-spread))
