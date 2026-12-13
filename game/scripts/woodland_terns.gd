extends "res://scripts/woodland_animal_rig.gd"

const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const Landforms = preload("res://scripts/woodland_landforms.gd")
const SEARCH_TIME := 10.2
const HOVER_TIME := 1.38
const PLUNGE_TIME := .69
const DIP_TIME := .21
const CLIMB_TIME := 3.2
const CYCLE := SEARCH_TIME+HOVER_TIME+PLUNGE_TIME+DIP_TIME+CLIMB_TIME
const START := Vector2(6.8,-4.9)
const FAR_TURN := Vector2(1.55,-11.4)
const LOOKOUT := Vector2(0,-5.42)
const STRIKE := Vector2(.72,-5.53)
const LIFT_OFF := Vector2(.87,-5.58)
const HEADING := Vector2(1.0,-.15)
const LOW_PASS := 2.63
const HIGH_PASS := 3.62
const MAX_DIP := .218
const CAP := Color("#282b30")
const BACK := Color("#8999a4")
const WHITE := Color("#e0e0d5")
const OUTER := Color("#4b535e")
const RED := Color("#c74836")

var terrain_at: Callable
var water_at: Callable
var ripple_at: Callable
var terns: Array[Dictionary] = []
var elapsed := 0.0

func _ready() -> void:
 _add_tern(0,133.6,1.8)
 _add_tern(1,149.4,9.25)
 _process(0.0)

func _add_tern(index: int, coast_x: float, phase: float) -> void:
 var bird := _new_animal("CommonTern",index)
 field_animals.back().habitat_id = &"lake_ontario_shore"
 bird.scale = Vector3.ONE*(.95+index*.054)
 var plumage := Meshes.material(Meshes.FEATHERS,false,1.44)
 var body := _pivot(bird,Vector3.ZERO)
 Meshes.loft(body,[
  Vector4(-.131,.011,.004,.010),Vector4(-.106,.012,.028,.030),
  Vector4(-.064,.009,.042,.041),Vector4(.006,.005,.047,.036),
  Vector4(.070,.007,.032,.022),Vector4(.115,.010,.013,.010)
 ],BACK,WHITE,plumage,22)
 var neck := _pivot(body,Vector3(0,.010,-.086))
 Meshes.loft(neck,[
  Vector4(-.061,.025,.012,.015),Vector4(-.038,.021,.021,.027),
  Vector4(-.006,.015,.029,.031),Vector4(.029,.008,.029,.028)
 ],WHITE,WHITE,plumage,18)
 var head := _pivot(neck,Vector3(0,.024,-.036))
 Meshes.loft(head,[
  Vector4(-.047,-.003,.010,.014),Vector4(-.029,.012,.019,.022),
  Vector4(-.001,.014,.025,.025),Vector4(.027,.011,.023,.018),
  Vector4(.046,.004,.015,.013),Vector4(.055,-.002,.005,.007)
 ],CAP,WHITE,plumage,22)
 var bill := Forms.start()
 Forms.tube(bill,[Vector3(0,-.004,-.036),Vector3(0,-.007,-.061),Vector3(0,-.009,-.088)],
  [.0095,.0069,.0042],RED,8,.65,0.0)
 var tip := Vector3(0,-.010,-.107)
 Forms.tube(bill,[Vector3(0,-.009,-.088),tip],[.0042,.0003],CAP,8,.65,0.0)
 _colored_detail(head,bill,.55)
 var bill_tip := _pivot(head,tip)
 var tail := _pivot(body,Vector3(0,.006,.061))
 var retrices := Forms.start()
 for feather in range(-4,5):
  var outside := absf(feather)/4.0
  var base := Vector3(feather*.0037,.001,0)
  var end := Vector3(feather*.010,-.004,lerpf(.073,.158,pow(outside,1.6)))
  Forms.leaflet(retrices,base,end,Vector3.RIGHT,lerpf(.011,.0055,outside),.0027,WHITE.darkened(.057*outside))
 _colored_detail(tail,retrices,.86,true)
 var wings: Array[Dictionary] = []
 var feet: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  var eye := Vector3(side*.018,.014,-.024)
  _piece(head,Color("#191818"),eye,Vector3(.0073,.0082,.0085))
  _piece(head,WHITE,eye+Vector3(side*.0037,.0016,-.0009),Vector3.ONE*.00165)
  wings.append(_wing(body,side))
  feet.append(_foot(body,side))
 terns.append({"node":bird,"head":head,"neck":neck,"tip":bill_tip,"wings":wings,"tail":tail,
  "feet":feet,"coast_x":coast_x,"phase":phase,"wingbeat":4.18+index*.18,"marked":false})

func _wing(body: Node3D, side: float) -> Dictionary:
 var shoulder := _pivot(body,Vector3(side*.037,.025,-.041))
 var inner := Forms.start()
 _wing_surface(inner,side,[
  Vector4(0,0,-.026,.097),Vector4(.058,.012,-.025,.114),
  Vector4(.124,.018,-.010,.112),Vector4(.171,.018,.002,.090)
 ],false)
 _colored_detail(shoulder,inner,.84,true)
 var wrist := _pivot(shoulder,Vector3(side*.169,.018,.004))
 var outer := Forms.start()
 _wing_surface(outer,side,[
  Vector4(0,0,-.006,.087),Vector4(.062,-.008,.014,.086),
  Vector4(.123,-.017,.046,.093),Vector4(.187,-.024,.088,.103)
 ],true)
 for feather in 7:
  var t := feather/6.0
  var root := Vector3(side*.097*t,-.004-.015*t,.048+.013*t)
  var tip := Vector3(side*(.038+.158*t),-.016-.012*t,.103+.004*t)
  Forms.leaflet(outer,root,tip,Vector3(.17*side,0,1),lerpf(.009,.0047,t),.003,
   BACK.lerp(OUTER,smoothstep(.13,.74,t)))
 _colored_detail(wrist,outer,.83,true)
 return {"shoulder":shoulder,"wrist":wrist}

func _wing_surface(surface: SurfaceTool, side: float, profile: Array[Vector4], primary: bool) -> void:
 for index in range(1,profile.size()):
  var a := profile[index-1]
  var b := profile[index]
  var leading := Vector3(a.x*side,a.y,a.z)
  var trailing := Vector3(a.x*side,a.y-.005,a.w)
  var forward := Vector3(b.x*side,b.y,b.z)
  var rear := Vector3(b.x*side,b.y-.004,b.w)
  var ridge := leading.lerp(trailing,.42)+Vector3.UP*.009
  var next := forward.lerp(rear,.42)+Vector3.UP*.008
  var front_tone := BACK.lerp(OUTER,.37) if primary and index==3 else BACK
  var rear_tone := OUTER if primary and index>=2 else BACK.darkened(.10)
  Forms.triangle(surface,leading,forward,ridge,front_tone)
  Forms.triangle(surface,ridge,forward,next,front_tone.lightened(.046))
  Forms.triangle(surface,ridge,next,trailing,rear_tone)
  Forms.triangle(surface,trailing,next,rear,rear_tone.darkened(.038))

func _foot(body: Node3D, side: float) -> Node3D:
 var foot := _pivot(body,Vector3(side*.026,-.025,.024))
 var toes := Forms.start()
 var ankle := Vector3(side*.008,-.029,.009)
 Forms.tube(toes,[Vector3.ZERO,ankle],[.0058,.0031],RED,6)
 var middle := ankle+Vector3(0,-.005,-.021)
 var left := middle+Vector3(-.010,0,.005)
 var right := middle+Vector3(.010,0,.007)
 Forms.triangle(toes,ankle,middle,left,RED)
 Forms.triangle(toes,ankle,right,middle,RED.darkened(.15))
 _colored_detail(foot,toes,.72,true)
 return foot

func _process(delta: float) -> void:
 elapsed += delta
 for tern in terns:
  var phase := fposmod(elapsed+float(tern.phase),CYCLE)
  if phase<SEARCH_TIME:
   _search(tern,phase/SEARCH_TIME)
   tern.marked = false
  elif phase<SEARCH_TIME+HOVER_TIME:
   _hover(tern,(phase-SEARCH_TIME)/HOVER_TIME)
   tern.marked = false
  elif phase<CYCLE-CLIMB_TIME-DIP_TIME:
   _plunge(tern,(phase-SEARCH_TIME-HOVER_TIME)/PLUNGE_TIME)
   _mark_entry(tern,delta)
  elif phase<CYCLE-CLIMB_TIME:
   _dip(tern,(phase-CYCLE+CLIMB_TIME+DIP_TIME)/DIP_TIME)
   _mark_entry(tern,delta)
  else:
   _climb(tern,(phase-CYCLE+CLIMB_TIME)/CLIMB_TIME)
 _respect_habitats()

func _search(tern: Dictionary, t: float) -> void:
 var u := smoothstep(0.0,1.0,t)*2.0
 var origin := START
 var leave := Vector2(11.0,-5.65)
 var arrive := Vector2(8.96,-13.75)
 var end := FAR_TURN
 if u>=1.0:
  origin = FAR_TURN
  leave = Vector2(-5.86,-9.05)
  arrive = LOOKOUT-HEADING*5.9
  end = LOOKOUT
  u -= 1.0
 var offset := origin.bezier_interpolate(leave,arrive,end,u)
 var heading := origin.bezier_derivative(leave,arrive,end,u).normalized()
 var height := lerpf(HIGH_PASS,LOW_PASS,t)+.18*sin(PI*t)
 var bank := .31*sin(PI*t)*cos(TAU*t)
 _set_flight(tern,offset,heading,height,-.14*sin(PI*t),bank)
 _pose_wings(tern,1.0,.59+.11*sin(TAU*t),0.0)

func _hover(tern: Dictionary, t: float) -> void:
 var pulse := sin(PI*t)
 var offset := LOOKOUT+Vector2(.09*sin(TAU*t),.065*pulse)
 _set_flight(tern,offset,HEADING,LOW_PASS+.052*sin(TAU*t),-.24*t,.051*pulse)
 _pose_wings(tern,1.0,.84,.26*pulse)

func _plunge(tern: Dictionary, t: float) -> void:
 var offset := LOOKOUT.lerp(STRIKE,t*t)
 var depth := _dip_depth(tern,offset)
 var height := lerpf(LOW_PASS,-depth,pow(t,1.29))
 var tuck := smoothstep(.03,.69,t)
 _set_flight(tern,offset,HEADING,height,lerpf(-.24,-1.41,tuck),0.0)
 _pose_wings(tern,1.0-.82*tuck,.81*(1.0-tuck),0.0)

func _dip(tern: Dictionary, t: float) -> void:
 var offset := STRIKE.lerp(LIFT_OFF,t)
 _set_flight(tern,offset,HEADING,-_dip_depth(tern,offset)*lerpf(1.0,.73,t),lerpf(-1.41,-.89,t),0.0)
 _pose_wings(tern,lerpf(.18,.27,t),0.0,0.0)

func _climb(tern: Dictionary, t: float) -> void:
 var end := START
 var leave := LIFT_OFF+Vector2(1.53,-.04)
 var arrive := end-Vector2(2.4,-.42)
 var offset := LIFT_OFF.bezier_interpolate(leave,arrive,end,t)
 var heading := LIFT_OFF.bezier_derivative(leave,arrive,end,t).normalized()
 var lift := 1.0-pow(1.0-t,2.66)
 var height := lerpf(-_dip_depth(tern,LIFT_OFF)*.73,HIGH_PASS,lift)
 var pitch := lerpf(-.89,0.0,smoothstep(0.0,.16,t))+.29*sin(PI*smoothstep(.03,.64,t))
 _set_flight(tern,offset,heading,height,pitch,.11*sin(PI*t))
 _pose_wings(tern,lerpf(.27,1.0,smoothstep(.015,.21,t)),lerpf(.89,.59,t),0.0)

func _point(tern: Dictionary, offset: Vector2) -> Vector2:
 var x := float(tern.coast_x)+offset.x
 return Vector2(x,Landforms.open_shore_z(x)+offset.y)

func _dip_depth(tern: Dictionary, offset: Vector2) -> float:
 var point := _point(tern,offset)
 var bed: Transform3D = terrain_at.call(point)
 var water: float = water_at.call(point)
 return clampf(water-bed.origin.y-.28,0.0,MAX_DIP)

func _set_flight(tern: Dictionary, offset: Vector2, direction: Vector2, height: float,
                 pitch: float, bank: float) -> void:
 var point := _point(tern,offset)
 var heading := _point(tern,offset+.12*direction)-point
 var bird: Node3D = tern.node
 var water: float = water_at.call(point)
 bird.position = Vector3(point.x,water+height,point.y)
 bird.rotation = Vector3(pitch,_yaw(heading),bank)
 tern.neck.rotation.x = -.15*sin(elapsed*2.8)*smoothstep(.3,1.6,height)
 tern.tail.rotation.x = .13*sin(elapsed*3.4)*smoothstep(.02,1.2,height)
 var tuck := smoothstep(.34,1.3,height)
 for foot: Node3D in tern.feet:
  foot.rotation.x = -lerpf(.32,1.06,tuck)

func _pose_wings(tern: Dictionary, spread: float, amplitude: float, braking: float) -> void:
 var beat := elapsed*TAU*float(tern.wingbeat)+float(tern.phase)
 var flap := sin(beat)*amplitude+.14+braking
 for index in 2:
  var side := float(index*2-1)
  var wing: Dictionary = tern.wings[index]
  wing.shoulder.scale.x = lerpf(.48,1.0,spread)
  wing.shoulder.rotation.z = side*(flap*spread-.24*(1.0-spread))
  wing.shoulder.rotation.y = -side*(.11+.98*(1.0-spread))
  wing.wrist.rotation.z = side*(.14-.38*sin(beat-.44)*amplitude)*spread
  wing.wrist.rotation.y = -side*(.11+.49*(1.0-spread)+.079*cos(beat)*amplitude)

func _mark_entry(tern: Dictionary, delta: float) -> void:
 if tern.marked or delta<=0.0:
  return
 var tip: Vector3 = to_local(tern.tip.global_position)
 var point := Vector2(tip.x,tip.z)
 var water: float = water_at.call(point)
 if tip.y<=water:
  ripple_at.call(point,.87,.69,.055)
  tern.marked = true
