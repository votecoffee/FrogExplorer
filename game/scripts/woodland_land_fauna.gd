extends "res://scripts/woodland_animal_rig.gd"

var terrain_at: Callable
var bark_at: Callable
var perch_trees: Array[Dictionary] = []
var opossums: Array[Dictionary] = []
var chipmunks: Array[Dictionary] = []
var snakes: Array[Dictionary] = []
var woodpeckers: Array[Dictionary] = []
var seconds := 0.0

func _ready() -> void:
 _opossum(Vector2(-2.0,4.25))
 _opossum(Vector2(31.0,-14.5))
 _chipmunk(Vector2(-2.37,-3.59))
 _chipmunk(Vector2(10.17,-1.22))
 _chipmunk(Vector2(34.3,-7.2))
 _snake(Vector2(0,-4.28))
 _snake(Vector2(32,-20.2))
 for tree in perch_trees:
  _woodpecker(tree)
 _process(0.0)

func _opossum(home: Vector2) -> void:
 var possum := _new_animal("Opossum",opossums.size())
 var fur := Color("#666568")
 var pale := Color("#d5d0c5")
 var dark := Color("#383034")
 var body := _pivot(possum,Vector3(0,.151,0))
 _piece(body,fur,Vector3(0,.050,.038),Vector3(.231,.221,.413))
 _piece(body,Color("#858185"),Vector3(0,.112,.023),Vector3(.202,.122,.368))
 _piece(body,Color("#adaba6"),Vector3(0,-.022,-.072),Vector3(.186,.137,.268))
 var head := _pivot(body,Vector3(0,.079,-.171))
 _piece(head,pale,Vector3(0,.027,-.022),Vector3(.153,.139,.196))
 _piece(head,pale,Vector3(0,-.010,-.102),Vector3(.092,.074,.134))
 _piece(head,Color("#ae7b81"),Vector3(0,-.008,-.162),Vector3(.048,.033,.027))
 for side: float in [-1.0,1.0]:
  var ear := _piece(head,dark,Vector3(side*.063,.091,.027),Vector3(.052,.074,.020))
  ear.rotation.z = side*-.20
  _piece(head,Color("#967783"),Vector3(side*.064,.094,.017),Vector3(.031,.050,.010))
  _piece(head,dark,Vector3(side*.065,.037,-.071),Vector3.ONE*.026)
 var tail := _pivot(body,Vector3(0,.028,.214))
 _taper(tail,[Vector3.ZERO,Vector3(.003,-.029,.113),Vector3(.044,-.043,.226),Vector3(.109,-.054,.330)],
  [.033,.022,.014,.003],Color("#a88c8b"),7)
 var legs := _small_feet(body,fur,dark,.100,.103,.121,.127)
 opossums.append({"node":possum,"body":body,"head":head,"tail":tail,"legs":legs,"home":home,"phase":opossums.size()*3.6})

func _chipmunk(home: Vector2) -> void:
 var chipmunk := _new_animal("Chipmunk",chipmunks.size())
 var russet := Color("#ab7147")
 var underfur := Color("#e1cbab")
 var stripe := Color("#4f382e")
 var body := _pivot(chipmunk,Vector3(0,.085,0))
 _piece(body,russet,Vector3(0,.029,.019),Vector3(.101,.130,.224))
 _piece(body,underfur,Vector3(0,-.016,-.030),Vector3(.093,.074,.178))
 for side: float in [-1.0,0.0,1.0]:
  var x := side*.026
  _taper(body,[Vector3(x,.071,-.064),Vector3(x,.089,.019),Vector3(x,.071,.102)],
   [.006,.010,.005],stripe,5)
  if side!=0.0:
   _taper(body,[Vector3(x*.50,.079,-.064),Vector3(x*.54,.096,.024),Vector3(x*.48,.077,.099)],
    [.003,.006,.003],underfur,5)
 var head := _pivot(body,Vector3(0,.061,-.101))
 _piece(head,russet,Vector3(0,.021,-.025),Vector3(.090,.083,.101))
 _piece(head,underfur,Vector3(0,-.004,-.062),Vector3(.057,.043,.050))
 _piece(head,stripe,Vector3(0,.002,-.082),Vector3.ONE*.021)
 for side: float in [-1.0,1.0]:
  _piece(head,russet,Vector3(side*.029,.059,.008),Vector3(.030,.040,.017))
  _piece(head,stripe,Vector3(side*.038,.026,-.047),Vector3.ONE*.018)
 var tail := _pivot(body,Vector3(0,.069,.108))
 _taper(tail,[Vector3.ZERO,Vector3(.009,.053,.060),Vector3(.027,.104,.117),Vector3(.038,.120,.176)],
  [.017,.041,.029,.004],Color("#81583e"),8)
 var legs := _small_feet(body,russet,stripe,.047,.053,.055,.060)
 chipmunks.append({"node":chipmunk,"body":body,"head":head,"tail":tail,"legs":legs,"home":home,"phase":chipmunks.size()*2.4})

func _small_feet(body: Node3D, fur: Color, toes: Color, x: float, front: float, back: float, reach: float) -> Array[Node3D]:
 var legs: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  for z: float in [-front,back]:
   var hip := _pivot(body,Vector3(side*x,0,z))
   var foot := Vector3(side*reach*.14,-reach,reach*.18)
   _link(hip,fur,Vector3.ZERO,foot,reach*.31)
   _piece(hip,toes,foot,Vector3(reach*.45,reach*.24,reach*.52))
   legs.append(hip)
 return legs

func _snake(home: Vector2) -> void:
 var snake := _new_animal("BlackRatSnake",snakes.size())
 var scales := Color("#32383c")
 var segments: Array[MeshInstance3D] = []
 for index in 18:
  var fraction := index/17.0
  var width := (.056+.016*sin(fraction*PI))*lerpf(1.0,.07,smoothstep(.57,1.0,fraction))
  var tint := scales.lightened(.020*sin(index*7.1))
  segments.append(_piece(snake,tint,Vector3.ZERO,Vector3(width,width*.78,maxf(.064,width*2.89))))
 var head := _pivot(snake,Vector3.ZERO)
 _piece(head,scales,Vector3(0,.012,-.016),Vector3(.059,.045,.106))
 _piece(head,Color("#a9a69c"),Vector3(0,-.001,-.038),Vector3(.049,.023,.072))
 for side: float in [-1.0,1.0]:
  _piece(head,Color("#131c22"),Vector3(side*.024,.018,-.041),Vector3.ONE*.015)
 var tongue := _pivot(head,Vector3(0,.001,-.070))
 var tongue_color := Color("#a84954")
 _link(tongue,tongue_color,Vector3.ZERO,Vector3(0,0,-.025),.003)
 for side: float in [-1.0,1.0]:
  _link(tongue,tongue_color,Vector3(0,0,-.021),Vector3(side*.005,0,-.037),.002)
 snakes.append({"node":snake,"head":head,"tongue":tongue,"segments":segments,"home":home,"phase":snakes.size()*2.9})

func _woodpecker(tree: Dictionary) -> void:
 var bird := _new_animal("Woodpecker",woodpeckers.size())
 var black := Color("#272c32")
 var white := Color("#e0dbce")
 _piece(bird,black,Vector3(0,.091,.044),Vector3(.083,.137,.091)).rotation.x = .17
 _piece(bird,white,Vector3(0,.095,.014),Vector3(.075,.110,.060)).rotation.x = .12
 _link(bird,black,Vector3(0,.044,.066),Vector3(0,-.041,.044),.036)
 for side: float in [-1.0,1.0]:
  _piece(bird,black,Vector3(side*.024,.094,.056),Vector3(.051,.100,.070))
  for dot_index in 3:
   _piece(bird,white,Vector3(side*(.045-.004*dot_index),.118-dot_index*.024,.076),Vector3(.014,.016,.017))
  _link(bird,Color("#5d5853"),Vector3(side*.026,.057,.034),Vector3(side*.030,.038,-.028),.012)
 var head := _pivot(bird,Vector3(0,.155,.039))
 _piece(head,black,Vector3(0,.022,-.021),Vector3(.063,.064,.075))
 _piece(head,Color("#a72c2a"),Vector3(0,.047,.005),Vector3(.043,.017,.025))
 for side: float in [-1.0,1.0]:
  _piece(head,white,Vector3(side*.025,.012,-.020),Vector3(.019,.028,.050))
  _piece(head,black,Vector3(side*.028,.029,-.042),Vector3.ONE*.013)
 _taper(head,[Vector3(0,.012,-.047),Vector3(0,.011,-.070),Vector3(0,.010,-.096)],
  [.013,.009,.0008],Color("#555c62"),6)
 var angle := 2.39 if woodpeckers.is_empty() else .58
 woodpeckers.append({"node":bird,"head":head,"tree":tree,"angle":angle,"phase":woodpeckers.size()*2.2})

func _process(delta: float) -> void:
 seconds += delta
 _walk_opossums()
 _dash_chipmunks()
 _slither_snakes()
 _peck_trunks()

func _walk_opossums() -> void:
 for actor in opossums:
  var time: float = seconds+actor.phase
  var angle := time*.37
  var radii := Vector2(.68,.37)
  var point: Vector2 = actor.home+Vector2.from_angle(angle)*radii
  _ground_actor(actor.node,point,Vector2(-sin(angle),cos(angle))*radii)
  var gait := sin(time*8.0)
  actor.body.position.y = .151+absf(gait)*.012
  actor.head.rotation.x = -.08+.097*sin(time*4.0)
  actor.tail.rotation.y = .31*sin(time*4.0-.8)
  _step_feet(actor.legs,time*8.0,.34)

func _dash_chipmunks() -> void:
 const CYCLE := 5.6
 for actor in chipmunks:
  var time: float = seconds+actor.phase
  var step := fposmod(time,CYCLE)
  var stride := smoothstep(.12,.40,step)*(1.0-smoothstep(1.98,2.28,step))
  var angle := (floorf(time/CYCLE)+smoothstep(.12,2.28,step))*.93
  var radii := Vector2(.44,.33)
  var point: Vector2 = actor.home+Vector2.from_angle(angle)*radii
  _ground_actor(actor.node,point,Vector2(-sin(angle),cos(angle))*radii)
  var sit := smoothstep(2.28,2.76,step)*(1.0-smoothstep(5.04,5.59,step))
  var bound := absf(sin(time*11.6))*stride
  actor.body.position.y = .085+.033*bound+.016*sit
  actor.body.rotation.x = -.43*sit+.14*stride*sin(time*11.6)
  actor.head.rotation.x = .29*sit
  actor.tail.rotation.y = .23*sin(time*7.5)
  _step_feet(actor.legs,time*11.6,.62*stride)

func _slither_snakes() -> void:
 for actor in snakes:
  var time: float = seconds+actor.phase
  var snake: Node3D = actor.node
  var home: Vector2 = actor.home
  var positions := PackedVector3Array()
  var angle := time*.28
  snake.position = Vector3(home.x,0,home.y)
  for index: int in actor.segments.size():
   var path := angle-index*.071
   var wave := Vector2.from_angle(path*2.0)*(.056*sin(index*.85-time*4.5))
   var point := home+Vector2.from_angle(path)*Vector2(1.51,.69)+wave
   var support: Transform3D = terrain_at.call(point)
   positions.append(support.origin+support.basis.y*lerpf(.028,.006,float(index)/17.0)-snake.position)
  for index in positions.size():
   var segment: MeshInstance3D = actor.segments[index]
   segment.position = positions[index]
   var ahead := positions[maxi(0,index-1)]-positions[mini(index+1,positions.size()-1)]
   segment.scale.z = maxf(segment.scale.x*2.1,ahead.length()*.66)
   _face(segment,Vector2(ahead.x,ahead.z))
  var head: Node3D = actor.head
  head.position = positions[0]
  var forward := positions[0]-positions[1]
  _face(head,Vector2(forward.x,forward.z))
  actor.tongue.visible = fposmod(time,2.23)>.2 and fposmod(time,2.23)<.39

func _peck_trunks() -> void:
 for actor in woodpeckers:
  var time: float = seconds+actor.phase
  var beat := fposmod(time,8.3)
  var tap := smoothstep(.82,1.08,beat)*(1.0-smoothstep(2.51,2.79,beat))*pow(maxf(0,sin(time*32.0)),3.0)
  var step_height := .23*smoothstep(3.65,4.16,beat)+.235*smoothstep(4.68,5.18,beat)
  var y := 1.26+step_height*(1.0-smoothstep(7.40,8.26,beat))*1.3
  var tree: Dictionary = actor.tree
  var direction := Vector2.from_angle(actor.angle)
  var basis: Basis = tree.basis
  var tree_center: Vector3 = tree.center
  var away := (basis*Vector3(direction.x,0,direction.y)).normalized()
  var probe := tree_center+basis*Vector3(direction.x*float(tree.radius),y,direction.y*float(tree.radius))
  var bird: Node3D = actor.node
  bird.position = bark_at.call(tree,probe,.047)
  _face(bird,Vector2(-away.x,-away.z))
  actor.head.rotation.x = -.08+.67*tap
  actor.head.position.z = .043-.023*tap

func _ground_actor(actor: Node3D, point: Vector2, heading: Vector2) -> void:
 var pose: Transform3D = terrain_at.call(point)
 actor.transform = Transform3D(pose.basis*Basis(Vector3.UP,_yaw(heading)),pose.origin)

func _step_feet(legs: Array[Node3D], beat: float, amount: float) -> void:
 for index in legs.size():
  legs[index].rotation.x = amount*sin(beat+PI*float(index in [1,2]))
