extends "res://scripts/woodland_animal_rig.gd"

const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const SNAKE_RINGS := 32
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
 Meshes.loft(body,[
  Vector4(-.219,.073,.014,.017), Vector4(-.202,.071,.054,.057),
  Vector4(-.163,.064,.087,.082), Vector4(-.108,.053,.105,.104),
  Vector4(-.027,.042,.112,.114), Vector4(.058,.041,.121,.118),
  Vector4(.135,.033,.109,.095), Vector4(.190,.024,.080,.070),
  Vector4(.229,.022,.040,.039), Vector4(.248,.023,.002,.003)
 ],fur,Color("#a39d95"),Meshes.material(Meshes.FUR))
 var head := _pivot(body,Vector3(0,.080,-.170))
 Meshes.loft(head,[
  Vector4(-.183,-.013,.008,.006), Vector4(-.168,-.013,.019,.014),
  Vector4(-.138,-.009,.029,.024), Vector4(-.102,.004,.040,.033),
  Vector4(-.062,.019,.054,.044), Vector4(-.026,.025,.068,.058),
  Vector4(.012,.029,.071,.062), Vector4(.056,.024,.060,.053),
  Vector4(.086,.017,.038,.036), Vector4(.106,.015,.002,.002)
 ],Color("#bcb7af"),pale,Meshes.material(Meshes.FUR,false,1.26))
 _piece(head,Color("#9e6973"),Vector3(0,-.009,-.179),Vector3(.039,.026,.026))
 for side: float in [-1.0,1.0]:
  var ear := _piece(head,dark,Vector3(side*.069,.084,.029),Vector3(.060,.077,.025))
  ear.rotation.z = side*-.25
  _piece(head,Color("#827076"),Vector3(side*.070,.089,.016),Vector3(.040,.052,.010)).rotation.z = side*-.24
  _piece(head,Color("#847979"),Vector3(side*.051,.039,-.068),Vector3(.027,.026,.039))
  _piece(head,Color("#201e23"),Vector3(side*.061,.043,-.072),Vector3(.018,.020,.023))
  _piece(head,Color("#ebe0cc"),Vector3(side*.066,.048,-.078),Vector3.ONE*.004)
  for whisker: int in 3:
   _link(head,Color("#a79c92"),Vector3(side*.022,-.025,-.145),
    Vector3(side*(.061+.010*whisker),-.016-.017*whisker,-.163+.020*whisker),.0016)
 var tail := _pivot(body,Vector3(0,.028,.214))
 var tail_shape := Meshes.loft(tail,[
  Vector4(.0,.006,.020,.018), Vector4(.046,.002,.018,.017),
  Vector4(.108,-.015,.014,.014), Vector4(.176,-.028,.011,.011),
  Vector4(.230,-.034,.009,.008), Vector4(.292,-.041,.006,.006),
  Vector4(.333,-.047,.002,.002)
 ],Color("#856e72"),Color("#ad9390"),Meshes.material(Meshes.SKIN),14)
 tail_shape.rotation.y = .19
 var legs := _small_feet(body,fur,dark,.100,.103,.121,.127)
 opossums.append({"node":possum,"body":body,"head":head,"tail":tail,"legs":legs,"home":home,"phase":opossums.size()*3.6})

func _chipmunk(home: Vector2) -> void:
 var chipmunk := _new_animal("Chipmunk",chipmunks.size())
 var russet := Color("#866344")
 var underfur := Color("#bfa78b")
 var stripe := Color("#483731")
 var body := _pivot(chipmunk,Vector3(0,.085,0))
 Meshes.loft(body,[
  Vector4(-.124,.040,.004,.005), Vector4(-.101,.039,.026,.032),
  Vector4(-.064,.020,.042,.052), Vector4(-.026,.023,.047,.056),
  Vector4(.029,.026,.054,.063), Vector4(.075,.028,.052,.057),
  Vector4(.103,.030,.043,.042), Vector4(.136,.039,.016,.020),
  Vector4(.153,.046,.003,.004)
 ],russet,underfur,Meshes.material(Meshes.FUR,true),30)
 var head := _pivot(body,Vector3(0,.060,-.090))
 var cheek := Meshes.material(Meshes.FUR,false,1.33)
 cheek.set_shader_parameter("chipmunk_face",true)
 Meshes.loft(head,[
  Vector4(-.103,.003,.002,.003), Vector4(-.091,.004,.013,.011),
  Vector4(-.070,.012,.027,.019), Vector4(-.045,.023,.039,.032),
  Vector4(-.010,.029,.046,.042), Vector4(.028,.025,.035,.033),
  Vector4(.046,.014,.005,.007)
 ],Color("#795942"),underfur,cheek)
 _piece(head,stripe,Vector3(0,.007,-.097),Vector3(.015,.010,.014))
 for side: float in [-1.0,1.0]:
  _piece(head,russet,Vector3(side*.032,.059,.007),Vector3(.028,.036,.017)).rotation.z = side*-.28
  _piece(head,Color("#7d5e50"),Vector3(side*.035,.061,-.001),Vector3(.018,.025,.008)).rotation.z = side*-.28
  var eye := _piece(head,Color("#231c18"),Vector3(side*.039,.039,-.035),Vector3(.010,.011,.014))
  eye.rotation.y = side*-.32
  _piece(head,Color("#bcb2a1"),Vector3(side*.043,.041,-.038),Vector3.ONE*.0022)
 var tail := _pivot(body,Vector3(0,.069,.108))
 Meshes.loft(tail,[
  Vector4(.0,-.008,.007,.009), Vector4(.038,.014,.014,.017),
  Vector4(.076,.034,.019,.022), Vector4(.112,.043,.018,.020),
  Vector4(.153,.047,.013,.015), Vector4(.190,.048,.005,.008), Vector4(.212,.045,.001,.002)
 ],Color("#77533d"),Color("#bd926a"),Meshes.material(Meshes.FUR,false,1.35),16)
 var legs := _small_feet(body,russet,stripe,.047,.053,.055,.060)
 chipmunks.append({"node":chipmunk,"body":body,"head":head,"tail":tail,"legs":legs,"home":home,"phase":chipmunks.size()*2.4})

func _small_feet(body: Node3D, fur: Color, toes: Color, x: float, front: float, back: float, reach: float) -> Array[Node3D]:
 var legs: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  for z: float in [-front,back]:
   var hip := _pivot(body,Vector3(side*x,0,z))
   var knee := Vector3(side*reach*.12,-reach*.55,reach*.22 if z>0 else reach*-.13)
   var foot := Vector3(side*reach*.14,-reach,reach*.18)
   _link(hip,fur,Vector3.ZERO,knee,reach*.35)
   _link(hip,toes,knee,foot,reach*.23)
   _piece(hip,toes,foot+Vector3(0,0,-reach*.10),Vector3(reach*.31,reach*.23,reach*.45))
   for digit in [-1,0,1]:
    var base := foot+Vector3(digit*reach*.085,0,-reach*.14)
    _link(hip,toes,base,base+Vector3(digit*reach*.044,-reach*.024,-reach*.15),reach*.052)
   legs.append(hip)
 return legs

func _snake(home: Vector2) -> void:
 var snake := _new_animal("BlackRatSnake",snakes.size())
 var scales := Color("#303537")
 var belly := Color("#8b8880")
 var skeleton := Meshes.snake_body(snake,SNAKE_RINGS,scales,belly)
 var head := _pivot(snake,Vector3.ZERO)
 Meshes.loft(head,[
  Vector4(-.082,-.003,.003,.004), Vector4(-.075,-.002,.011,.008), Vector4(-.059,.004,.019,.012),
  Vector4(-.038,.007,.027,.017), Vector4(-.017,.009,.030,.019), Vector4(.012,.003,.026,.018),
  Vector4(.037,.0,.020,.013)
 ],scales,belly,Meshes.material(Meshes.SCALES,false,.57))
 for side: float in [-1.0,1.0]:
  _piece(head,Color("#6e5c44"),Vector3(side*.022,.017,-.042),Vector3(.012,.014,.016))
  _piece(head,Color("#15171a"),Vector3(side*.026,.018,-.044),Vector3(.008,.010,.010))
  _piece(head,Color("#14191c"),Vector3(side*.013,.006,-.070),Vector3.ONE*.004)
 var tongue := _pivot(head,Vector3(0,.001,-.070))
 var tongue_color := Color("#a84954")
 _link(tongue,tongue_color,Vector3.ZERO,Vector3(0,0,-.025),.003)
 for side: float in [-1.0,1.0]:
  _link(tongue,tongue_color,Vector3(0,0,-.021),Vector3(side*.005,0,-.037),.002)
 snakes.append({"node":snake,"head":head,"tongue":tongue,"spine":skeleton,"home":home,"phase":snakes.size()*2.9})

func _woodpecker(tree: Dictionary) -> void:
 var bird := _new_animal("Woodpecker",woodpeckers.size())
 var black := Color("#272c32")
 var white := Color("#e0dbce")
 var plume := Meshes.material(Meshes.FEATHERS)
 var body := Meshes.loft(bird,[
  Vector4(-.069,.001,.009,.012),Vector4(-.049,.002,.024,.029),
  Vector4(-.023,-.002,.039,.040),Vector4(.007,-.004,.041,.038),
  Vector4(.037,-.005,.030,.027),Vector4(.063,-.005,.016,.012),
  Vector4(.091,-.012,.018,.004),Vector4(.132,-.014,.009,.002)
 ],black,white,plume)
 body.position = Vector3(0,.097,.044)
 body.rotation.x = 1.32
 for side: float in [-1.0,1.0]:
  var wing := Meshes.loft(bird,[
   Vector4(-.038,-.005,.005,.005),Vector4(-.025,-.002,.020,.012),
   Vector4(.000,.001,.022,.014),Vector4(.028,.002,.015,.010),Vector4(.052,.001,.003,.002)
  ],Color("#293038"),black,plume,16)
  wing.position = Vector3(side*.025,.101,.063)
  wing.rotation = Vector3(1.48,0,side*.31)
  for spot: int in 5:
   var y := .133-.015*spot
   _link(bird,white,Vector3(side*(.031-.002*spot),y,.074),
    Vector3(side*(.039-.002*spot),y-.002,.077),.0055)
  _link(bird,Color("#5d5853"),Vector3(side*.022,.051,.021),Vector3(side*.031,.032,-.032),.007)
  for claw: int in [-1,0,1]:
   _link(bird,Color("#68635a"),Vector3(side*.031,.032,-.031),
    Vector3(side*.030+claw*.009,.018+.008*absi(claw),-.049),.003)
 var head := _pivot(bird,Vector3(0,.155,.039))
 Meshes.loft(head,[
  Vector4(-.050,.014,.007,.008),Vector4(-.037,.018,.019,.021),
  Vector4(-.019,.024,.028,.027),Vector4(.006,.024,.026,.026),
  Vector4(.023,.023,.015,.017),Vector4(.035,.021,.001,.002)
 ],black,Color("#c4bdb0"),plume,18)
 _piece(head,Color("#963638"),Vector3(0,.042,.019),Vector3(.034,.014,.019))
 for side: float in [-1.0,1.0]:
  _link(head,white,Vector3(side*.021,.010,-.036),Vector3(side*.026,.019,.014),.011)
  _link(head,white,Vector3(side*.018,.036,-.033),Vector3(side*.021,.043,.004),.007)
  _piece(head,black,Vector3(side*.022,.027,-.035),Vector3.ONE*.010)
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
  var spine: Skeleton3D = actor.spine
  for index in spine.get_bone_count():
   var along := float(index)/(SNAKE_RINGS-1)
   var path := angle-along*1.207
   var wave := Vector2.from_angle(path*2.0)*(.056*sin(along*14.45-time*4.5))
   var point := home+Vector2.from_angle(path)*Vector2(1.51,.69)+wave
   var support: Transform3D = terrain_at.call(point)
   positions.append(support.origin+support.basis.y*lerpf(.028,.006,along)-snake.position)
  for index in positions.size():
   var ahead := positions[maxi(0,index-1)]-positions[mini(index+1,positions.size()-1)]
   spine.set_bone_pose_position(index,positions[index])
   if not ahead.is_zero_approx():
    spine.set_bone_pose_rotation(index,Basis.looking_at(ahead,Vector3.UP).get_rotation_quaternion())
  var head: Node3D = actor.head
  head.position = positions[0]
  var forward := positions[0]-positions[1]
  if not forward.is_zero_approx():
   head.basis = Basis.looking_at(forward,Vector3.UP)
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
