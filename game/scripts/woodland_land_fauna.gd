extends "res://scripts/woodland_animal_rig.gd"

const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const Plants = preload("res://scripts/woodland_plants.gd")
const SNAKE_RINGS := 32
const CHIPMUNK_NOTICE := 1.62
const BOLT := .64
const SHELTER := 1.40
const REJOIN := 2.44
var terrain_at: Callable
var dry_at: Callable
var bark_at: Callable
var perch_trees: Array[Dictionary] = []
var opossums: Array[Dictionary] = []
var chipmunks: Array[Dictionary] = []
var snakes: Array[Dictionary] = []
var woodpeckers: Array[Dictionary] = []
var seconds := 0.0
var frog_positions := PackedVector3Array()

func _ready() -> void:
 _opossum(Vector2(-2.0,4.25))
 _opossum(Vector2(31.0,-14.5))
 _chipmunk(Vector2(-2.37,-3.59),PackedVector2Array([Vector2(-3.10,-4.48),Vector2(-1.25,-4.43)]))
 _chipmunk(Vector2(10.17,-1.22),PackedVector2Array([Vector2(9.68,-2.62),Vector2(11.0,-2.44)]))
 _chipmunk(Vector2(34.3,-7.2),PackedVector2Array([Vector2(33.0,-8.02),Vector2(34.92,-5.84)]))
 _chipmunk_cover()
 _snake(Vector2(0,-4.28))
 _snake(Vector2(32,-20.2))
 for tree in perch_trees:
  _woodpecker(tree)
 _process(0.0)

func _opossum(home: Vector2) -> void:
 var actor := opossum_model(opossums.size())
 actor.merge({"home":home,"phase":opossums.size()*3.6,"alert":0.0,"rest_time":0.0,"look_yaw":0.0})
 opossums.append(actor)

func opossum_model(index: int = 0) -> Dictionary:
 var possum := _new_animal("Opossum",index)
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
 return {"node":possum,"body":body,"head":head,"tail":tail,"legs":legs}

func _chipmunk(home: Vector2, shelters: PackedVector2Array) -> void:
 var actor := chipmunk_model(chipmunks.size())
 actor.merge({"home":home,"phase":chipmunks.size()*2.4,"shelters":shelters,
  "cover_clock":-1.0,"cover_from":home,"cover_to":home})
 chipmunks.append(actor)

func chipmunk_model(index: int = 0) -> Dictionary:
 var chipmunk := _new_animal("Chipmunk",index)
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
 return {"node":chipmunk,"body":body,"head":head,"tail":tail,"legs":legs}

func _chipmunk_cover() -> void:
 var plants := MultiMesh.new()
 plants.transform_format = MultiMesh.TRANSFORM_3D
 plants.mesh = Plants.mesh_for(Plants.BLUEBERRY,Plants.material())
 plants.instance_count = chipmunks.size()*2
 for i in chipmunks.size():
  var shelter: PackedVector2Array = chipmunks[i].shelters
  for j in shelter.size():
   var pose: Transform3D = terrain_at.call(shelter[j])
   pose.basis = (pose.basis*Basis(Vector3.UP,(i*2+j)*1.81)).scaled_local(Vector3.ONE*1.12)
   plants.set_instance_transform(i*2+j,pose)
 var brush := MultiMeshInstance3D.new()
 brush.name = "ChipmunkBrush"
 brush.multimesh = plants
 brush.extra_cull_margin = .18
 brush.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(brush)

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
 var actor := snake_model(snakes.size())
 actor.merge({"home":home,"phase":snakes.size()*2.9,"retreat":Vector2.ZERO,"extra_time":0.0})
 snakes.append(actor)

func snake_model(index: int = 0) -> Dictionary:
 var snake := _new_animal("BlackRatSnake",index)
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
 return {"node":snake,"head":head,"tongue":tongue,"spine":skeleton}

func _woodpecker(tree: Dictionary) -> void:
 var actor := woodpecker_model(woodpeckers.size())
 actor.merge({"tree":tree,"angle":2.39 if woodpeckers.is_empty() else .58,"phase":woodpeckers.size()*2.2})
 woodpeckers.append(actor)

func woodpecker_model(index: int = 0) -> Dictionary:
 var bird := _new_animal("Woodpecker",index)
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
 var wings: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  var wing := Meshes.loft(bird,[
   Vector4(-.038,-.005,.005,.005),Vector4(-.025,-.002,.020,.012),
   Vector4(.000,.001,.022,.014),Vector4(.028,.002,.015,.010),Vector4(.052,.001,.003,.002)
  ],Color("#293038"),black,plume,16)
  wing.position = Vector3(side*.025,.101,.063)
  wing.rotation = Vector3(1.48,0,side*.31)
  wings.append(wing)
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
 return {"node":bird,"head":head,"wings":wings}

func _process(delta: float) -> void:
 seconds += delta
 _walk_opossums(delta)
 _dash_chipmunks(delta)
 _slither_snakes(delta)
 _peck_trunks()

func _walk_opossums(delta: float) -> void:
 for actor in opossums:
  var node: Node3D = actor.node
  var frog := nearest_frog(node.global_position,frog_positions,1.54)
  var noticed := frog.is_finite()
  actor.alert = move_toward(actor.alert,1.0 if noticed else 0.0,delta*(6.5 if noticed else 1.6))
  actor.rest_time += actor.alert*delta
  var time: float = seconds+actor.phase-actor.rest_time
  var angle := time*.37
  var radii := Vector2(.68,.37)
  var point: Vector2 = actor.home+Vector2.from_angle(angle)*radii
  var heading := Vector2(-sin(angle),cos(angle))*radii
  var look := 0.0
  if noticed:
   var delta_to_frog := frog-node.global_position
   if Vector2(delta_to_frog.x,delta_to_frog.z).length_squared()>.004:
    look = clampf(angle_difference(_yaw(heading),_yaw(Vector2(delta_to_frog.x,delta_to_frog.z))),-1.18,1.18)
  actor.look_yaw = move_toward(actor.look_yaw,look,delta*3.8)
  var stance: float = actor.look_yaw*.27*actor.alert
  _ground_actor(node,point,heading.rotated(-stance))
  actor.head.rotation.y = actor.look_yaw*actor.alert-stance
  var gait := sin(time*8.0)
  actor.body.position.y = .151+absf(gait)*.012*(1.0-actor.alert)+.003*sin(seconds*3.5)*actor.alert
  actor.head.rotation.x = lerpf(-.08+.097*sin(time*4.0),.15,actor.alert)
  actor.tail.rotation.y = .31*sin(time*4.0-.8)*(1.0-actor.alert)
  _step_feet(actor.legs,time*8.0,.34*(1.0-actor.alert))

func _dash_chipmunks(delta: float) -> void:
 const CYCLE := 5.6
 for actor in chipmunks:
  var time: float = seconds+actor.phase
  var step := fposmod(time,CYCLE)
  var stride := smoothstep(.12,.40,step)*(1.0-smoothstep(1.98,2.28,step))
  var angle := (floorf(time/CYCLE)+smoothstep(.12,2.28,step))*.93
  var radii := Vector2(.44,.33)
  var baseline: Vector2 = actor.home+Vector2.from_angle(angle)*radii
  var heading := Vector2(-sin(angle),cos(angle))*radii
  var node: Node3D = actor.node
  var before := Vector2(node.position.x,node.position.z)
  var point := _chipmunk_retreat(actor,baseline,delta)
  var sit := smoothstep(2.28,2.76,step)*(1.0-smoothstep(5.04,5.59,step))
  var crouch := 0.0
  var gait := time*11.6
  if actor.cover_clock>=0.0:
   var cover_clock: float = actor.cover_clock
   var displacement := point-before
   if displacement.length_squared()>.000001:
    heading = displacement
   else:
    heading = -Vector2(node.basis.z.x,node.basis.z.z)
   crouch = smoothstep(BOLT-.12,BOLT+.12,cover_clock)*(1.0-smoothstep(SHELTER,SHELTER+.23,cover_clock))
   stride = (1.0-crouch)*(1.0-smoothstep(REJOIN-.22,REJOIN,cover_clock))
   sit = 0.0
   gait = cover_clock*23.0
  _ground_actor(node,point,heading)
  var bound := absf(sin(gait))*stride
  actor.body.position.y = .085+.033*bound+.016*sit-.021*crouch
  actor.body.rotation.x = -.43*sit+.14*stride*sin(gait)+.15*crouch
  actor.head.rotation.x = .29*sit-.13*crouch
  actor.tail.rotation.y = .23*sin(time*7.5)*(1.0-crouch)
  _step_feet(actor.legs,gait,.62*stride)

func _chipmunk_retreat(actor: Dictionary, baseline: Vector2, delta: float) -> Vector2:
 var node: Node3D = actor.node
 var frog := nearest_frog(node.global_position,frog_positions,CHIPMUNK_NOTICE)
 var clock: float = actor.cover_clock
 if delta>0.0 and frog.is_finite() and (clock<0.0 or clock>SHELTER):
  var start := Vector2(node.position.x,node.position.z)
  actor.cover_from = start
  actor.cover_to = _choose_shelter(start,Vector2(frog.x,frog.z),actor.shelters)
  clock = 0.0
 if clock<0.0:
  return baseline
 clock += delta
 if frog.is_finite() and clock>SHELTER:
  clock = SHELTER
 if clock>=REJOIN:
  actor.cover_clock = -1.0
  return baseline
 actor.cover_clock = clock
 var shelter: Vector2 = actor.cover_to
 if clock<BOLT:
  return actor.cover_from.lerp(shelter,smoothstep(0.0,BOLT,clock))
 return shelter.lerp(baseline,smoothstep(SHELTER,REJOIN,clock))

func _choose_shelter(start: Vector2, frog: Vector2, shelters: PackedVector2Array) -> Vector2:
 var chosen := start
 var distance := start.distance_squared_to(frog)
 for shelter: Vector2 in shelters:
  var across := shelter.distance_squared_to(frog)
  if across<=distance:
   continue
  var dry := true
  for step in range(1,7):
   if not dry_at.call(start.lerp(shelter,step/6.0)):
    dry = false
    break
  if dry:
   distance = across
   chosen = shelter
 return chosen

func _slither_snakes(delta: float) -> void:
 for actor in snakes:
  var head: Node3D = actor.head
  var frog := nearest_frog(head.global_position,frog_positions,1.27)
  var away := Vector2.ZERO
  if frog.is_finite():
   var gap := head.global_position-frog
   var direction := Vector2(gap.x,gap.z)
   away = (Vector2.RIGHT if direction.is_zero_approx() else direction.normalized())*.86
  var retreat: Vector2 = actor.retreat
  retreat = retreat.lerp(away,1.0-exp(-delta*(2.9 if frog.is_finite() else .74)))
  actor.retreat = retreat
  actor.extra_time += delta*retreat.length()*.87
  var time: float = seconds+actor.phase+actor.extra_time
  var snake: Node3D = actor.node
  var home: Vector2 = actor.home
  var track := PackedVector2Array()
  var angle := time*.28
  snake.position = Vector3(home.x,0,home.y)
  var spine: Skeleton3D = actor.spine
  for index in spine.get_bone_count():
   var along := float(index)/(SNAKE_RINGS-1)
   var path := angle-along*1.207
   var wave := Vector2.from_angle(path*2.0)*(.056*sin(along*14.45-time*4.5))
   track.append(home+Vector2.from_angle(path)*Vector2(1.51,.69)+wave)
  var safe := _snake_clearance(track,retreat)
  var positions := PackedVector3Array()
  for index in track.size():
   var along := float(index)/(SNAKE_RINGS-1)
   var point := track[index]+retreat*safe*(1.0-.38*along)
   var support: Transform3D = terrain_at.call(point)
   positions.append(support.origin+support.basis.y*lerpf(.028,.006,along)-snake.position)
  for index in positions.size():
   var ahead := positions[maxi(0,index-1)]-positions[mini(index+1,positions.size()-1)]
   spine.set_bone_pose_position(index,positions[index])
   if not ahead.is_zero_approx():
    spine.set_bone_pose_rotation(index,Basis.looking_at(ahead,Vector3.UP).get_rotation_quaternion())
  head.position = positions[0]
  var forward := positions[0]-positions[1]
  if not forward.is_zero_approx():
   head.basis = Basis.looking_at(forward,Vector3.UP)
  actor.tongue.visible = retreat.length_squared()<.09 and fposmod(time,2.23)>.2 and fposmod(time,2.23)<.39

func _snake_clearance(track: PackedVector2Array, retreat: Vector2) -> float:
 if retreat.is_zero_approx():
  return 1.0
 # Limit the whole body's steering together so its outline stays continuous near water.
 var safe := 1.0
 for index in track.size():
  var step := retreat*(1.0-.38*float(index)/(track.size()-1))
  if dry_at.call(track[index]+step*safe):
   continue
  var wet := safe
  var dry := 0.0
  for probe in 6:
   var middle := (dry+wet)*.5
   if dry_at.call(track[index]+step*middle):
    dry = middle
   else:
    wet = middle
  safe = dry
 return safe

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
