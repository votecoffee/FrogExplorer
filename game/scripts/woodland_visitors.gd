extends "res://scripts/woodland_animal_rig.gd"

const Sprites = preload("res://scripts/woodland_insect_sprites.gd")
const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const SWALLOWTAIL_HOMES := [Vector2(3.45,1.27),Vector2(-2.48,3.12),Vector2(.88,-2.95),Vector2(38.4,-14.8)]
const SALAMANDER_HOMES := [Vector2(-3.41,3.75),Vector2(3.13,-2.25),Vector2(28.4,-14.9)]
const STRIDER_HOMES := [Vector2(-1.59,.63),Vector2(-.98,1.19),Vector2(.39,1.12),
 Vector2(1.59,-.97),Vector2(.45,-1.33),Vector2(-1.06,-1.05)]
const STRIDER_HOP := .24
const STRIDER_REST := .59
const STRIDER_REJOIN := 1.20
const SALAMANDER_DASH := .51
const SALAMANDER_REJOIN := 1.30
const MUSKRAT_RECOVERY := 2.75
const MUSKRAT_DIVE_TRAVEL := 1.25

var terrain_at: Callable
var shoreline_at: Callable
var dry_at: Callable
var lake_center: Vector2
var frog_positions := PackedVector3Array()
var herons: Array[Dictionary] = []
var muskrats: Array[Dictionary] = []
var swallowtails: Array[Dictionary] = []
var salamanders: Array[Dictionary] = []
var striders: Array[Dictionary] = []
var seconds := 0.0

func _ready() -> void:
 for angle in [2.79,.70]:
  _heron(angle)
 for angle in [2.50,1.22]:
  _muskrat(angle)
 for home in SALAMANDER_HOMES:
  _salamander(home)
 var wing := Sprites.swallowtail_wing()
 for home in SWALLOWTAIL_HOMES:
  _swallowtail(home,wing)
 var strider_texture := Sprites.strider_sheet()
 for home in STRIDER_HOMES:
  _strider(home,.18,strider_texture)
 for angle: float in [2.82,2.90,-2.66,-2.75]:
  _strider(_lake_point(angle,.87),.38,strider_texture)
 _process(0.0)

func _heron(angle: float) -> void:
 var bird := _new_animal("GreatBlueHeron",herons.size())
 var slate := Color("#667d91")
 var bill := Color("#b99a59")
 var dark := Color("#333839")
 var chest := _pivot(bird,Vector3(0,.58,0))
 Meshes.loft(chest,[
  Vector4(-.263,.082,.018,.025),Vector4(-.202,.076,.081,.102),
  Vector4(-.106,.083,.112,.136),Vector4(-.019,.094,.130,.143),
  Vector4(.103,.108,.106,.097),Vector4(.189,.124,.071,.061),
  Vector4(.252,.132,.042,.033),Vector4(.315,.135,.015,.008)
 ],slate,Color("#b2ada1"),Meshes.material(Meshes.FEATHERS))
 var legs: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  _piece(chest,Color("#526b80"),Vector3(side*.075,.105,.042),Vector3(.14,.19,.42)).rotation.z = side*.10
  var leg := _pivot(bird,Vector3(side*.072,.56,.055))
  var knee := Vector3(0,-.25,.077)
  var sole := Vector3(0,-.545,-.028)
  _link(leg,dark,Vector3.ZERO,knee,.034)
  _link(leg,Color("#585647"),knee,sole,.025)
  for toe in [-1,0,1]:
   _link(leg,dark,sole,sole+Vector3(toe*.039,-.012,-.087),.013)
  legs.append(leg)
 var neck := _pivot(chest,Vector3(0,.13,-.146))
 _taper(neck,[Vector3.ZERO,Vector3(0,.072,-.091),Vector3(0,.121,-.122),Vector3(0,.172,-.108),
  Vector3(0,.223,-.070),Vector3(0,.282,-.061),Vector3(0,.349,-.109),Vector3(0,.391,-.20)],
  [.086,.078,.068,.058,.052,.048,.047,.051],Color("#afb1ad"),10)
 var head := _pivot(neck,Vector3(0,.390,-.205))
 _piece(head,Color("#d1cec2"),Vector3.ZERO,Vector3(.104,.108,.196))
 _piece(head,dark,Vector3(0,.033,.007),Vector3(.101,.046,.149))
 _link(head,dark,Vector3(0,.047,.058),Vector3(0,.018,.152),.021)
 _taper(head,[Vector3(0,-.016,-.061),Vector3(0,-.017,-.156),Vector3(0,-.026,-.303)],
  [.045,.027,.0014],bill,6)
 for side: float in [-1.0,1.0]:
  _piece(head,Color("#d7b46b"),Vector3(side*.046,.013,-.050),Vector3.ONE*.022)
  _piece(head,dark,Vector3(side*.054,.014,-.052),Vector3.ONE*.011)
 herons.append({"node":bird,"chest":chest,"neck":neck,"legs":legs,
  "start":_wading_point(angle-.068),"end":_wading_point(angle+.068),"phase":herons.size()*4.3})

func _muskrat(angle: float) -> void:
 var rat := _new_animal("Muskrat",muskrats.size())
 var coat := Color("#5c463c")
 var head := _pivot(rat,Vector3(0,.060,-.151))
 Meshes.loft(rat,[
  Vector4(-.199,.008,.045,.034),Vector4(-.154,-.004,.085,.074),
  Vector4(-.092,-.017,.107,.076),Vector4(.016,-.026,.122,.090),
  Vector4(.120,-.034,.101,.078),Vector4(.201,-.039,.057,.042),Vector4(.238,-.046,.013,.011)
 ],coat,Color("#8a7967"),Meshes.material(Meshes.FUR))
 Meshes.loft(head,[
  Vector4(-.146,-.017,.011,.009),Vector4(-.125,-.021,.041,.030),
  Vector4(-.087,-.013,.061,.045),Vector4(-.035,.004,.080,.061),
  Vector4(.023,.014,.087,.064),Vector4(.075,.005,.061,.058),Vector4(.106,-.002,.020,.017)
 ],Color("#655044"),Color("#897664"),Meshes.material(Meshes.FUR,false,1.30))
 _piece(head,Color("#392d2a"),Vector3(0,-.017,-.144),Vector3(.048,.035,.037))
 for side: float in [-1.0,1.0]:
  _piece(head,coat,Vector3(side*.071,.056,.025),Vector3(.046,.054,.034))
  _piece(head,Color("#b09275"),Vector3(side*.073,.062,.010),Vector3(.030,.038,.010))
  _piece(head,Color("#231d1c"),Vector3(side*.079,.029,-.040),Vector3.ONE*.029)
  for line in 2:
   _link(head,Color("#ac9a82"),Vector3(side*.053,-.021,-.123),Vector3(side*(.123+.014*line),-.004-.030*line,-.152+.038*line),.003)
 var tail := _pivot(rat,Vector3(0,-.046,.227))
 _taper(tail,[Vector3.ZERO,Vector3(.020,.014,.135),Vector3(.071,.002,.263),Vector3(.126,-.014,.404)],
  [.027,.022,.013,.003],Color("#4b3d38"),7)
 muskrats.append({"node":rat,"head":head,"tail":tail,"angle":angle,
  "phase":muskrats.size()*2.93,"dive_at":-INF})

func _salamander(home: Vector2) -> void:
 var amphibian := _new_animal("SpottedSalamander",salamanders.size())
 var skin := Color("#303536")
 var gloss := Meshes.material(Meshes.AMPHIBIAN)
 gloss.set_shader_parameter("salamander_spots",true)
 Meshes.loft(amphibian,[
  Vector4(-.146,.031,.005,.004),Vector4(-.132,.034,.022,.016),
  Vector4(-.109,.041,.037,.023),Vector4(-.075,.036,.040,.025),
  Vector4(-.041,.033,.036,.023),Vector4(.003,.031,.042,.028),
  Vector4(.047,.032,.039,.025),Vector4(.090,.033,.026,.018),
  Vector4(.112,.033,.012,.011)
 ],skin,Color("#6e695d"),gloss)
 var tail := _pivot(amphibian,Vector3(0,.035,.090))
 Meshes.loft(tail,[
  Vector4(-.008,.001,.019,.014),Vector4(.032,-.002,.015,.015),
  Vector4(.068,-.010,.012,.012),Vector4(.116,-.014,.008,.008),Vector4(.171,-.020,.001,.001)
 ],skin,Color("#656053"),gloss,12)
 var feet: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  _piece(amphibian,Color("#79643c"),Vector3(side*.039,.053,-.104),Vector3.ONE*.014)
  _piece(amphibian,Color("#161e23"),Vector3(side*.044,.054,-.106),Vector3.ONE*.011)
  for z: float in [-.062,.064]:
   var foot := _pivot(amphibian,Vector3(side*.026,.028,z))
   _link(foot,skin,Vector3.ZERO,Vector3(side*.032,-.018,.021),.022)
   _piece(foot,skin,Vector3(side*.043,-.021,.008),Vector3(.027,.016,.041))
   feet.append(foot)
 salamanders.append({"node":amphibian,"tail":tail,"feet":feet,"home":home,"phase":salamanders.size()*2.4,
  "escape_at":-INF,"rest_until":-INF,"escape_from":home,"escape_to":home,"escape_beat":0.0})

func _swallowtail(home: Vector2, texture: Texture2D) -> void:
 var insect := _winged_rig("TigerSwallowtail",swallowtails.size(),texture,Color("#312832"))
 insect.home = home
 insect.phase = swallowtails.size()*2.23
 swallowtails.append(insect)

func _strider(home: Vector2, reach: float, texture: Texture2D) -> void:
 var insect := _new_animal("WaterStrider",striders.size())
 var sprite := _flat_sprite(insect,texture,.108/texture.get_height(),Sprites.STRIDER_FRAMES)
 striders.append({"node":insect,"sprite":sprite,"home":home,"reach":reach,"phase":striders.size()*1.37,
  "escape_at":-INF,"escape_from":home,"escape_to":home})

func _process(delta: float) -> void:
 seconds += delta
 _walk_herons()
 _swim_muskrats(delta)
 _crawl_salamanders(delta)
 _fly_swallowtails()
 _skate_striders(delta)

func _walk_herons() -> void:
 const PERIOD := 10.8
 for actor in herons:
  var time: float = seconds+actor.phase
  var beats := fposmod(time,PERIOD)
  var retreat := floori(time/PERIOD)%2==1
  var start: Vector2 = actor.end if retreat else actor.start
  var end: Vector2 = actor.start if retreat else actor.end
  var progress := smoothstep(.25,2.7,beats)
  var point := start.lerp(end,progress)
  var step_power := smoothstep(.25,.65,beats)*(1.0-smoothstep(2.43,2.7,beats))
  var hunt := smoothstep(5.75,6.08,beats)*(1.0-smoothstep(6.28,6.77,beats))
  var bird: Node3D = actor.node
  var ground: Transform3D = terrain_at.call(point)
  bird.position = ground.origin
  var turn := smoothstep(.0,.38,beats)*(1.0-smoothstep(2.18,3.05,beats))
  var facing := (lake_center-point).normalized().lerp((end-start).normalized(),turn)
  _face(bird,facing)
  actor.chest.position.y = .58-.11*hunt+.012*step_power*sin(12.0*beats)
  actor.chest.rotation.x = -.38*hunt
  actor.neck.rotation.x = .045*sin(beats*1.8)-1.52*hunt
  actor.legs[0].rotation.x = .38*sin(beats*8.4)*step_power
  actor.legs[1].rotation.x = -.38*sin(beats*8.4)*step_power

func _swim_muskrats(delta: float) -> void:
 for actor in muskrats:
  var time: float = seconds+actor.phase
  var angle: float = actor.angle+sin(time*.28)*.192
  var radius := .886+.027*cos(time*.49)
  var future: float = actor.angle+sin((time+.10)*.28)*.192
  var point := _lake_point(angle,radius)
  var next := _lake_point(future,.886+.027*cos((time+.10)*.49))
  var rat: Node3D = actor.node
  var age: float = seconds-actor.dive_at
  if delta>0.0 and age>MUSKRAT_RECOVERY and nearest_frog(rat.global_position,frog_positions,1.34).is_finite():
   actor.dive_at = seconds
   age = 0.0
  var start_dive := smoothstep(.13,.60,age)
  var submerged := start_dive*(1.0-smoothstep(1.35,2.44,age))
  var inward := (lake_center-point).normalized()
  var facing := (next-point).normalized().lerp(inward,.81*submerged)
  point += inward*MUSKRAT_DIVE_TRAVEL*submerged
  var depth := .002+.012*sin(time*3.7)-.43*submerged
  if submerged>0.0:
   var bed: Transform3D = terrain_at.call(point)
   depth = maxf(depth,bed.origin.y+.12)
  rat.position = Vector3(point.x,depth,point.y)
  _face(rat,facing)
  var descent := start_dive*(1.0-smoothstep(.50,.89,age))
  rat.rotation.x = -.36*descent+.15*smoothstep(1.37,1.70,age)*(1.0-smoothstep(2.10,2.42,age))
  var lift := smoothstep(.0,.08,age)*(1.0-smoothstep(.10,.22,age))
  var slap := smoothstep(.12,.21,age)*(1.0-smoothstep(.21,.37,age))
  actor.tail.rotation.x = -.46*lift+.22*slap
  actor.tail.rotation.y = (.42+.15*submerged)*sin(time*5.4+.6*submerged)
  actor.head.rotation.x = .094*sin(time*3.2+.30)-.15*descent

func _crawl_salamanders(delta: float) -> void:
 for actor in salamanders:
  var time: float = seconds+actor.phase
  var drift := Vector2(.37,.23)
  var phase := time*.42
  var point: Vector2 = actor.home+Vector2(cos(phase),sin(phase))*drift
  var direction := Vector2(-sin(phase),cos(phase))*drift
  var amphibian: Node3D = actor.node
  var beat := time*6.4
  var stride := 1.0
  var rest_left: float = actor.rest_until-seconds
  if delta>0.0 and rest_left<=-SALAMANDER_REJOIN:
   var frog := nearest_frog(amphibian.global_position,frog_positions,.83)
   if frog.is_finite() and _start_escape(actor,frog,direction,.64,false):
    actor.rest_until = seconds+SALAMANDER_DASH+.63
    actor.escape_beat = beat
    rest_left = actor.rest_until-seconds
  if rest_left>-SALAMANDER_REJOIN:
   var from: Vector2 = actor.escape_from
   var target: Vector2 = actor.escape_to
   var age: float = seconds-actor.escape_at
   var dash := smoothstep(0.0,SALAMANDER_DASH,age)
   var rejoin := smoothstep(0.0,SALAMANDER_REJOIN,-rest_left)
   if rest_left>=0.0 and age>=SALAMANDER_DASH and delta>0.0:
    var from_ground: Transform3D = terrain_at.call(from)
    if nearest_frog(to_global(from_ground.origin),frog_positions,.83).is_finite() \
     or nearest_frog(amphibian.global_position,frog_positions,.76).is_finite():
     actor.rest_until = maxf(actor.rest_until,seconds+.63)
   var toward_route := point-target
   var heading := (target-from).normalized().lerp(toward_route.normalized(),rejoin)
   direction = heading.lerp(direction,rejoin)
   var escape_point := from.lerp(target,dash)
   point = escape_point.lerp(_clip_escape(target,point,false),rejoin) if rejoin>0.0 else escape_point
   beat = lerpf(actor.escape_beat+minf(age,SALAMANDER_DASH)*21.0,beat,rejoin)
   stride = maxf(1.34*(1.0-smoothstep(.32,SALAMANDER_DASH,age)),rejoin)
  var ground: Transform3D = terrain_at.call(point)
  amphibian.transform = Transform3D(ground.basis*Basis(Vector3.UP,_yaw(direction)),ground.origin+ground.basis.y*.009)
  actor.tail.rotation.y = .46*sin(beat)*stride
  for foot in actor.feet.size():
   actor.feet[foot].rotation.y = .41*sin(beat+foot*2.7)*stride

func _fly_swallowtails() -> void:
 for actor in swallowtails:
  var time: float = seconds+actor.phase
  var beat := fposmod(time,7.6)
  var flight := smoothstep(.25,1.06,beat)*(1.0-smoothstep(5.35,6.35,beat))
  var drift := Vector2(sin(time*1.87)+.30*sin(time*4.7),cos(time*1.23)+.27*cos(time*3.5))*.57
  var point: Vector2 = actor.home+drift*flight
  var ground: Transform3D = terrain_at.call(point)
  var insect: Node3D = actor.node
  insect.position = ground.origin+Vector3.UP*(.032+flight*(.43+.16*sin(time*4.1)))
  _face(insect,Vector2(cos(time*1.87),-sin(time*1.23)))
  var flap := lerpf(.73,sin(time*60.0)*.94,flight)
  _flap(actor.wings,flap)

func _skate_striders(delta: float) -> void:
 for actor in striders:
  var time: float = seconds+actor.phase
  var phase := time*.80+.095*sin(time*8.1)
  var direction := Vector2.from_angle(phase)
  var point: Vector2 = actor.home+direction*float(actor.reach)
  var insect: Node3D = actor.node
  var heading := Vector2(-direction.y,direction.x)
  var age: float = seconds-actor.escape_at
  if delta>0.0 and age>=STRIDER_REJOIN:
   var frog := nearest_frog(insect.global_position,frog_positions,.56)
   if frog.is_finite() and _start_escape(actor,frog,heading,.62,true):
    age = 0.0
  var lift := 0.0
  var frame := floori(time*13.0)%Sprites.STRIDER_STROKES
  if age<STRIDER_REJOIN:
   var from: Vector2 = actor.escape_from
   var target: Vector2 = actor.escape_to
   var hop := clampf(age/STRIDER_HOP,0.0,1.0)
   var rejoin := smoothstep(STRIDER_REST,STRIDER_REJOIN,age)
   var escape_point := from.lerp(target,1.0-pow(1.0-hop,2.0))
   point = escape_point.lerp(_clip_escape(target,point,true),rejoin) if rejoin>0.0 else escape_point
   heading = (target-from).normalized().lerp(heading,rejoin)
   lift = .19*hop*(1.0-hop)
   if age<STRIDER_REST:
    frame = mini(Sprites.STRIDER_STROKES-1,floori(hop*Sprites.STRIDER_STROKES))
    if lift>0.0:
     frame += Sprites.STRIDER_STROKES
  insect.position = Vector3(point.x,.013+lift,point.y)
  _face(insect,heading)
  actor.sprite.frame = frame

func _start_escape(actor: Dictionary, frog: Vector3, heading: Vector2, reach: float, water: bool) -> bool:
 var at: Vector3 = actor.node.position
 var local_frog := to_local(frog)
 var from := Vector2(at.x,at.z)
 var away := from-Vector2(local_frog.x,local_frog.z)
 away = away.normalized() if away.length_squared()>.0001 else heading.normalized()
 var best := _clip_escape(from,from+away*reach,water)
 if from.distance_squared_to(best)<.35*reach*reach:
  for turn: float in [1.02,-1.02]:
   var alternative := _clip_escape(from,from+away.rotated(turn)*reach,water)
   if from.distance_squared_to(alternative)>from.distance_squared_to(best):
    best = alternative
 if from.distance_squared_to(best)<.0064:
  return false
 actor.escape_at = seconds
 actor.escape_from = from
 actor.escape_to = best
 return true

func _clip_escape(from: Vector2, target: Vector2, water: bool) -> Vector2:
 var last := from
 for step in range(1,7):
  var point := from.lerp(target,step/6.0)
  if dry_at.call(point)==water:
   break
  last = point
 return last

func _lake_point(angle: float, factor: float) -> Vector2:
 var edge: Vector2 = shoreline_at.call(angle)
 return lake_center.lerp(edge,factor)

func _wading_point(angle: float) -> Vector2:
 var edge: Vector2 = shoreline_at.call(angle)
 var inward := (lake_center-edge).normalized()
 var best := edge
 var best_error := INF
 for index in 25:
  var point := edge+inward*(index*.17-.55)
  var sample: Transform3D = terrain_at.call(point)
  var error := absf(sample.origin.y+.104)
  if error<best_error:
   best = point
   best_error = error
 return best
