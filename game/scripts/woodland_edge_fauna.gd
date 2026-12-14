extends "res://scripts/woodland_animal_rig.gd"

const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const Forage = preload("res://scripts/woodland_forage.gd")
const Rodent = preload("res://scripts/woodland_rodent.gd")
const DEER_PATROL := Vector2(2.34,1.39)
const DARK := Color("#302b29")
const RABBIT_PATROL := Vector2(.87,.68)
const PALE := Color("#e2d8c4")
const KINGFISHER_REST := 4.25
const KINGFISHER_PERIOD := 9.55

var terrain_at: Callable
var shoreline_at: Callable
var water_at: Callable
var lake_center: Vector2
var frog_positions := PackedVector3Array()
var deer: Array[Dictionary] = []
var rabbits: Array[Dictionary] = []
var kingfishers: Array[Dictionary] = []
var seconds := 0.0
var habitat_sites := {}

func _ready() -> void:
 _doe(Vector2(16.9,-11.8),1.0)
 _doe(Vector2(32.6,-6.6),.86)
 for patch: Vector2 in [Vector2(4.4,3.99),Vector2(-4.35,3.61),Vector2(15.6,-2.13),Vector2(33.4,-9.6)]:
  _cottontail(patch)
 if habitat_sites.has(&"backshore_rabbit"):
  _cottontail(habitat_sites[&"backshore_rabbit"].center)
 _kingfisher(Vector2(.51,-3.37),Vector2(.4,-1.22),false)
 var edge: Vector2 = shoreline_at.call(2.78)
 var bank := (edge-lake_center).normalized()
 _kingfisher(edge+bank*.91,edge-bank*2.42,true)
 _process(0.0)

func _doe(home: Vector2, size: float) -> void:
 var actor := deer_model(deer.size())
 actor.node.scale = Vector3.ONE*size
 actor.merge({"home":home,"clock":.78+deer.size()*4.10,"watch_until":-INF,"alert":0.0,"stride":0.0})
 _plant_route(actor,&"WhiteTailedDeer",DEER_PATROL,5,.695*size)
 deer.append(actor)

func deer_model(index: int = 0) -> Dictionary:
 var doe := _new_animal("WhiteTailedDeer",index)
 var coat := Color("#8c674b") if index%2==0 else Color("#7f6552")
 var fur := Meshes.material(Meshes.FUR,false,.86)
 var neck := _pivot(doe,Vector3(0,.868,-.365))
 var body_coat := Meshes.material(Meshes.FUR,false,1.10)
 body_coat.set_shader_parameter("deer_throat",true)
 var body := Meshes.loft(doe,[
  Vector4(-.752,1.275,.025,.038),Vector4(-.723,1.266,.051,.062),Vector4(-.682,1.237,.064,.065),
  Vector4(-.620,1.188,.070,.091),Vector4(-.545,1.118,.084,.152),
  Vector4(-.482,1.006,.100,.227),Vector4(-.430,.935,.116,.231),Vector4(-.374,.882,.139,.214),
  Vector4(-.292,.844,.157,.194),Vector4(-.139,.823,.164,.189),Vector4(.033,.829,.161,.168),
  Vector4(.214,.857,.158,.163),Vector4(.357,.865,.172,.170),Vector4(.459,.858,.142,.139),
  Vector4(.531,.861,.088,.098),Vector4(.583,.872,.022,.038)
 ],coat,Color("#c6b393"),body_coat,32)
 var skeleton := _skin_deer_body(doe,body,neck.position)
 var head := _pivot(neck,Vector3(0,.409,-.336))
 Meshes.loft(head,[
  Vector4(-.248,-.037,.018,.017),Vector4(-.230,-.035,.037,.027),Vector4(-.191,-.030,.042,.033),
  Vector4(-.148,-.016,.042,.037),Vector4(-.094,.004,.053,.053),Vector4(-.045,.023,.066,.064),
  Vector4(.006,.030,.066,.062),Vector4(.048,.022,.055,.052),Vector4(.079,.015,.022,.026)
 ],Color("#816049"),PALE,fur,30)
 _piece(head,Color("#252221"),Vector3(0,-.031,-.244),Vector3(.066,.037,.038))
 var jaw := _piece(head,Color("#b1977c"),Vector3(0,-.057,-.189),Vector3(.073,.026,.115))
 var face_detail := Forms.start()
 var ears: Array[Node3D] = []
 var legs: Array[Dictionary] = []
 for side: float in [-1.0,1.0]:
  var eye := Vector3(side*.060,.034,-.061)
  _piece(head,Color("#c9b299"),eye,Vector3(.025,.033,.048))
  _piece(head,Color("#352725"),eye+Vector3(side*.011,.001,-.003),Vector3(.015,.019,.028))
  _piece(head,Color("#e4cab0"),eye+Vector3(side*.019,.005,-.012),Vector3.ONE*.0045)
  _piece(head,Color("#161313"),Vector3(side*.024,-.027,-.257),Vector3(.012,.009,.010))
  Forms.tube(face_detail,[Vector3(side*.013,-.046,-.250),Vector3(side*.036,-.051,-.214),
   Vector3(side*.041,-.048,-.175),Vector3(side*.046,-.032,-.127)],
   [.0019,.0015,.0013,.0005],Color("#4d3a31"),6)
  var ear := _pivot(head,Vector3(side*.049,.069,.027))
  ear.rotation=Vector3(.06,side*-.27,-side*.82)
  _ear_cup(ear,.040,.173,.019,coat,Color("#b69782"))
  ears.append(ear)
  for rear: bool in [false,true]:
   var hip := Vector3(side*(.123 if rear else .109),.784 if rear else .781,.379 if rear else -.354)
   var neutral := Vector3(hip.x,.032,hip.z+(.028 if rear else -.017))
   var hoof := _cloven_hoof(doe,neutral)
   var thigh := _piece(doe,coat,hip,Vector3.ONE)
   var shank := _piece(doe,Color("#957659"),hip,Vector3.ONE)
   var pastern := _piece(doe,Color("#837060"),hip,Vector3.ONE)
   var joint := _piece(doe,Color("#846951"),hip,Vector3(.043,.071,.066))
   var leg := {"hip":hip,"rest":neutral,"rear":rear,"side":side,"thigh":thigh,"shank":shank,"joint":joint,
    "pastern":pastern,"hoof":hoof}
   pose_deer_leg(leg,neutral,0.0)
   legs.append(leg)
 _colored_detail(head,face_detail)
 var tail := _pivot(doe,Vector3(0,.915,.510))
 Meshes.loft(tail,[
  Vector4(-.024,.013,.023,.016),Vector4(.011,-.008,.039,.023),Vector4(.039,-.038,.048,.023),
  Vector4(.064,-.078,.044,.020),Vector4(.087,-.128,.032,.016),Vector4(.103,-.171,.016,.011),
  Vector4(.110,-.192,.002,.003)
 ],coat.darkened(.15),Color("#e4dbc5"),fur,20)
 return {"node":doe,"jaw":jaw,"chin":jaw.position.y,"neck":neck,"skeleton":skeleton,"head":head,"ears":ears,"tail":tail,"legs":legs}

func _skin_deer_body(doe: Node3D, body: MeshInstance3D, neck_base: Vector3) -> Skeleton3D:
 var skeleton := Skeleton3D.new()
 doe.add_child(skeleton)
 skeleton.add_bone("Torso")
 skeleton.add_bone("Neck")
 skeleton.set_bone_parent(1,0)
 skeleton.set_bone_rest(1,Transform3D(Basis.IDENTITY,neck_base))
 skeleton.reset_bone_poses()
 var arrays := body.mesh.surface_get_arrays(0)
 var bones := PackedInt32Array()
 var weights := PackedFloat32Array()
 for point: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
  var neck_weight := 1.0-smoothstep(-.545,-.280,point.z)
  bones.append_array([0,1,0,0])
  weights.append_array([1.0-neck_weight,neck_weight,0.0,0.0])
 arrays[Mesh.ARRAY_BONES] = bones
 arrays[Mesh.ARRAY_WEIGHTS] = weights
 var mesh := ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 body.mesh = mesh
 body.skeleton = body.get_path_to(skeleton)
 body.skin = skeleton.create_skin_from_rest_transforms()
 return skeleton

func _cloven_hoof(doe: Node3D, position: Vector3) -> Node3D:
 var hoof := _pivot(doe,position)
 var horn := Meshes.material(Meshes.SHELL,false,1.3)
 for side: float in [-1.0,1.0]:
  var toe := _pivot(hoof,Vector3(side*.0145,0,0))
  Meshes.loft(toe,[
   Vector4(-.052,-.018,.004,.011),Vector4(-.045,-.013,.011,.022),Vector4(-.026,-.006,.013,.033),
   Vector4(.002,-.001,.013,.039),Vector4(.027,-.011,.011,.027),Vector4(.038,-.023,.003,.010)
  ],Color("#443b35"),Color("#332b27"),horn,14,.44)
 return hoof

func _ear_cup(ear: Node3D, width: float, height: float, depth: float, rim: Color, lining: Color) -> void:
 const PROFILE = [Vector2(0,.30),Vector2(.16,.66),Vector2(.38,.98),Vector2(.61,1.0),Vector2(.83,.72),
  Vector2(.94,.46),Vector2(.985,.24),Vector2(1.0,.045)]
 const SPAN = [-1.0,-.62,0.0,.62,1.0]
 var mesh := Forms.start()
 for row in PROFILE.size()-1:
  for column in SPAN.size()-1:
   for cell: Vector2i in [Vector2i(row,column),Vector2i(row,column+1),Vector2i(row+1,column),
    Vector2i(row,column+1),Vector2i(row+1,column+1),Vector2i(row+1,column)]:
    var section: Vector2 = PROFILE[cell.x]
    var across: float = SPAN[cell.y]
    var inner := 1.0-absf(across)
    var hollow := sin(section.x*PI)*inner*inner
    var color := rim.lerp(lining,pow(maxf(hollow,0.0),.64)*.89)
    color=color.darkened(.21*smoothstep(.77,1.0,section.x))
    mesh.set_color(color)
    mesh.add_vertex(Vector3(width*across*section.y,height*section.x,depth*(section.x*.55+hollow-.44)))
 _colored_detail(ear,mesh,.81,true)

func _cottontail(home: Vector2) -> void:
 if wildlife_habitats!=null:
  home = wildlife_habitats.land_patrol_home(home,RABBIT_PATROL,"EasternCottontail")
 var actor := rabbit_model(rabbits.size())
 actor.merge({"home":home,"clock":.37+rabbits.size()*.87,"watch_until":-INF,"alert":0.0})
 _plant_route(actor,&"EasternCottontail",RABBIT_PATROL,12,.189)
 rabbits.append(actor)

func rabbit_model(index: int = 0) -> Dictionary:
 var rabbit := _new_animal("EasternCottontail",index)
 var coat := Color("#796455") if index%2==0 else Color("#886d57")
 var fur := Meshes.material(Meshes.FUR,false,1.16)
 fur.set_shader_parameter("cottontail_coat",true)
 Meshes.loft(rabbit,[
  Vector4(-.165,.133,.013,.023),Vector4(-.142,.138,.048,.047),Vector4(-.101,.137,.067,.056),
  Vector4(-.036,.139,.079,.067),Vector4(.026,.150,.095,.091),
  Vector4(.086,.147,.103,.098),Vector4(.133,.134,.088,.083),
  Vector4(.173,.115,.058,.059),Vector4(.198,.103,.020,.030)
 ],coat,Color("#e3dac8"),fur,32)
 var head := _pivot(rabbit,Vector3(0,.171,-.116))
 Meshes.loft(head,[
  Vector4(-.101,-.016,.010,.011),Vector4(-.093,-.017,.024,.017),Vector4(-.074,-.010,.035,.025),
  Vector4(-.048,.008,.046,.034),Vector4(-.015,.021,.050,.048),
  Vector4(.016,.024,.052,.049),Vector4(.046,.018,.040,.038),Vector4(.072,.012,.018,.019)
 ],Color("#87705c"),PALE,Meshes.material(Meshes.FUR,false,1.2),32)
 _piece(head,Color("#5a4540"),Vector3(0,-.015,-.098),Vector3(.023,.016,.016))
 var jaw := _piece(head,Color("#ccbaa5"),Vector3(0,-.031,-.079),Vector3(.036,.014,.033))
 var whiskers := Forms.start()
 var tail := _pivot(rabbit,Vector3(0,.112,.178))
 tail.rotation.x=-.41
 Meshes.furred_tail(tail,[
  Vector4(-.014,0,.015,.014),Vector4(.003,.003,.023,.018),Vector4(.023,.010,.033,.031),
  Vector4(.041,.020,.028,.029),Vector4(.058,.030,.012,.015),Vector4(.065,.034,.002,.002)
 ],Color("#8c7969"),Color("#eee3ce"),Color("#fff1dc"),.009,210)
 var ears: Array[Node3D] = []
 var hind: Array[Node3D] = []
 var front: Array[Node3D] = []
 var hind_paws: Array[Node3D] = []
 var forepaws: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  var eye := Vector3(side*.046,.028,-.034)
  _piece(head,Color("#b09a80"),eye,Vector3(.014,.020,.020))
  _piece(head,Color("#302221"),eye+Vector3(side*.006,.001,-.002),Vector3(.008,.016,.016))
  _piece(head,Color("#ead2af"),eye+Vector3(side*.010,.004,-.006),Vector3.ONE*.0026)
  for strand in 4:
   var fan := float(strand)-1.5
   var root := Vector3(side*.026,-.014+.002*fan,-.080+.005*fan)
   var end := Vector3(side*(.068-.006*absf(fan)),-.012+.013*fan,-.105+.010*fan)
   Forms.tube(whiskers,[root,root.lerp(end,.53),end],[.00092,.00053,.00013],Color("#b8a999"),6)
  var ear := _pivot(head,Vector3(side*.030,.056,.023))
  ear.rotation=Vector3(.16,side*-.12,-side*.25)
  _ear_cup(ear,.024,.141,.013,coat,Color("#b2867c"))
  ears.append(ear)
  var thigh := _pivot(rabbit,Vector3(side*.062,.126,.093))
  _piece(thigh,coat,Vector3(side*.010,.013,-.007),Vector3(.090,.118,.145)).rotation.x=-.26
  var hock := Vector3(side*.019,-.087,.030)
  _link(thigh,coat,Vector3(side*.015,-.022,-.009),hock+Vector3.DOWN*.009,.049)
  var hind_paw := _pivot(thigh,hock)
  _piece(hind_paw,coat,Vector3.ZERO,Vector3(.036,.047,.036))
  _cottontail_paw(hind_paw,true)
  hind.append(thigh)
  hind_paws.append(hind_paw)
  var fore := _pivot(rabbit,Vector3(side*.042,.121,-.107))
  var elbow := Vector3(side*.008,-.049,.012)
  var wrist := Vector3(side*.011,-.092,-.019)
  _link(fore,coat,Vector3(0,.016,.011),elbow,.038)
  _link(fore,coat.lightened(.08),elbow,wrist+Vector3.DOWN*.007,.024)
  var forepaw := _pivot(fore,wrist)
  _piece(forepaw,coat.lightened(.08),Vector3.ZERO,Vector3(.023,.030,.025))
  _cottontail_paw(forepaw,false)
  front.append(fore)
  forepaws.append(forepaw)
 _colored_detail(head,whiskers)
 return {"node":rabbit,"jaw":jaw,"chin":jaw.position.y,"head":head,"ears":ears,"tail":tail,"front":front,"hind":hind,
  "forepaws":forepaws,"hind_paws":hind_paws}

func _cottontail_paw(paw: Node3D, hind: bool) -> void:
 var coat := Color("#96816c")
 var size := 1.0 if hind else .63
 _piece(paw,coat,Vector3(0,-.015,-.032)*size,Vector3(.043,.033,.110)*size)
 var mesh := Forms.start()
 for digit in (4 if hind else 5):
  var fan := float(digit)-(1.5 if hind else 2.0)
  var start := Vector3(.0075*fan,-.018,-.067)*size
  var tip := start+Vector3(.002*fan,-.002,-.025+.005*absf(fan))*size
  Forms.tube(mesh,[start,start.lerp(tip,.52),tip],[.0044*size,.0038*size,.0021*size],coat.lightened(.09),6)
  Forms.tube(mesh,[tip,tip+Vector3(0,-.001,-.005)*size],[.0015*size,.0005*size],Color("#796959"),5)
 _colored_detail(paw,mesh,.78)

func _kingfisher(bank: Vector2, pool: Vector2, female: bool) -> void:
 var actor := kingfisher_model(kingfishers.size(),female)
 var inland := (pool-bank).normalized()
 var terrain: Transform3D = terrain_at.call(bank)
 var root_point := terrain.origin
 var along := Vector3(inland.x,0,inland.y)
 var perch := root_point+along*1.13+Vector3.UP*.95
 _taper(self,[root_point-Vector3.UP*.10,root_point+along*.28+Vector3.UP*.38,perch-Vector3.UP*.039,
  perch+along*.38-Vector3.UP*.025],[.093,.067,.035,.015],Color("#69634e"),8)
 var where := to_global(Vector3(pool.x,0,pool.y))
 var water: float = water_at.call(where.x,where.z)
 var strike := Vector3(pool.x,water-global_position.y-.095,pool.y)
 var ring_mesh := TorusMesh.new()
 ring_mesh.inner_radius = .060
 ring_mesh.outer_radius = .072
 ring_mesh.rings = 20
 ring_mesh.ring_segments = 5
 var ring := MeshInstance3D.new()
 ring.mesh = ring_mesh
 var tone := StandardMaterial3D.new()
 tone.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 tone.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 ring.material_override = tone
 ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 ring.position = strike+Vector3.UP*.105
 ring.hide()
 add_child(ring)
 actor.merge({"ring":ring,"perch":perch,"strike":strike,"inland":along,"clock":1.02+kingfishers.size()*1.7})
 kingfishers.append(actor)

func kingfisher_model(index: int = 0, female: bool = true) -> Dictionary:
 var bird := _new_animal("BeltedKingfisher",index)
 var slate := Color("#4b6679")
 var blue := Color("#547487")
 var feathers := Meshes.material(Meshes.FEATHERS)
 Meshes.loft(bird,[
  Vector4(-.151,.103,.015,.026),Vector4(-.119,.108,.051,.063),
  Vector4(-.048,.102,.063,.076),Vector4(.042,.098,.060,.061),
  Vector4(.122,.097,.039,.033),Vector4(.173,.094,.013,.015)
 ],blue,PALE,feathers,20)
 _piece(bird,PALE,Vector3(0,.145,-.088),Vector3(.113,.117,.106))
 _piece(bird,slate,Vector3(0,.099,-.113),Vector3(.118,.036,.065))
 if female:
  _piece(bird,Color("#a85337"),Vector3(0,.057,-.103),Vector3(.109,.035,.058))
 var head := _pivot(bird,Vector3(0,.185,-.105))
 _piece(head,slate,Vector3(0,.018,0),Vector3(.143,.148,.178))
 var crest := _pivot(head,Vector3(0,.074,.008))
 for plume in 6:
  var z := -.056+plume*.021
  var peak: float = [.036,.061,.047,.085,.057,.037][plume]
  var lean := sin(plume*2.1)*.009
  _taper(crest,[Vector3(0,-.018,z),Vector3(lean*.5,peak*.59,z+.020),Vector3(lean,peak,z+.060)],
   [.018,.009,.001],blue.darkened(.042*plume),6)
 _taper(head,[Vector3(0,-.008,-.053),Vector3(0,-.010,-.128),Vector3(0,-.022,-.251)],
  [.037,.027,.0013],DARK,9)
 var tail := _piece(bird,slate,Vector3(0,.098,.161),Vector3(.058,.032,.197))
 tail.rotation.x = .12
 var wings: Array[Node3D] = []
 var feet: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  _piece(head,PALE,Vector3(side*.052,.004,-.076),Vector3(.020,.015,.027))
  _piece(head,DARK,Vector3(side*.070,.018,-.050),Vector3(.016,.019,.019))
  var wing := _pivot(bird,Vector3(side*.044,.135,-.002))
  _piece(wing,slate,Vector3(side*.080,.000,.039),Vector3(.198,.032,.123))
  _piece(wing,blue,Vector3(side*.164,-.001,.076),Vector3(.104,.020,.094))
  wings.append(wing)
  var foot := _pivot(bird,Vector3(side*.036,.036,-.04))
  _link(foot,DARK,Vector3.ZERO,Vector3(0,-.025,-.011),.016)
  _link(foot,Color("#857567"),Vector3(0,-.026,-.011),Vector3(side*.013,-.031,-.041),.012)
  feet.append(foot)
 return {"node":bird,"head":head,"crest":crest,"wings":wings,"feet":feet}

func _process(delta: float) -> void:
 seconds += delta
 _walk_deer(delta)
 _hop_rabbits(delta)
 _fly_kingfishers(delta)
 _respect_habitats()

# Place plants at actual stops on each animal's route. Close each ellipse
# after a whole number of stops so the next lap finds the same patch.
func _plant_route(actor: Dictionary, kind: StringName, radius: Vector2, count: int, reach: float) -> void:
 var patches: Array[MeshInstance3D] = []
 var slopes := PackedFloat32Array()
 for i in count:
  var angle := TAU*i/count
  var heading := (Vector2(-sin(angle),cos(angle))*radius).normalized()
  var stop: Vector2 = actor.home+Vector2.from_angle(angle)*radius
  var base: Transform3D = terrain_at.call(stop)
  # Measure the incline across the animal's stance. On steep ground the
  # same reach covers less horizontal distance. Aim halfway down the meal.
  var height := .14 if kind==&"WhiteTailedDeer" else .05
  var bed: Transform3D = terrain_at.call(stop+heading*reach)
  var pitch := 0.
  for step in 2:
   pitch = clampf(atan2(bed.origin.y-base.origin.y,reach),-.55,.55)
   bed = terrain_at.call(stop+heading*(reach*cos(pitch)-height*sin(pitch)))
  slopes.append(pitch)
  var plant := Forage.make_food(kind)
  add_child(plant)
  plant.position = bed.origin
  plant.rotation.y = i*2.4
  patches.append(plant)
 actor.greens = patches
 actor.slopes = slopes
 actor.bites = 0
 actor.last_bite = -1
 var voice := AudioStreamPlayer3D.new()
 voice.name = "CropLeaves"
 voice.stream = Rodent.Voice.synthesize(Rodent.CHEW,418+count)
 voice.bus = &"Pond Ambience"
 voice.unit_size = .75
 voice.max_distance = 5.
 voice.volume_db = -28.
 voice.pitch_scale = 1.24 if kind==&"EasternCottontail" else .78
 actor.head.add_child(voice)
 actor.nibble = voice


func _incline(actor: Dictionary, stop: int, progress: float) -> float:
 var slopes: PackedFloat32Array = actor.slopes
 return lerpf(slopes[(stop-1)%slopes.size()],slopes[stop%slopes.size()],progress)


func _graze(actor: Dictionary, stop: int, effort: float, cycle: float, delta: float) -> float:
 var patches: Array = actor.greens
 var patch: MeshInstance3D = patches[stop%patches.size()]
 # Regrow behind the animal. Watching a visitor pauses both the bites
 # and the route clock, so the same mouthful can't be taken twice.
 var previous: MeshInstance3D = patches[posmod(stop-1,patches.size())]
 previous.scale.y = move_toward(previous.scale.y,1.,delta*.18)
 var bite := floori(cycle)
 var close := sin(PI*fposmod(cycle,1.))*effort
 actor.jaw.position.y = actor.chin-.008*close
 if delta>0. and effort>.99 and actor.last_bite!=bite and close>.52:
  actor.last_bite = bite
  if patch.scale.y>.59:
   actor.bites += 1
   patch.scale.y = maxf(.56,patch.scale.y-.11)
   if actor.node.is_visible_in_tree() and DisplayServer.get_name()!="headless":actor.nibble.play()
 # Follow the shortening leaves on sloping ground.
 return actor.node.to_local(patch.global_position).y

func _walk_deer(delta: float) -> void:
 const PERIOD := 10.6
 for actor in deer:
  var node: Node3D = actor.node
  var frog := nearest_frog(node.global_position,frog_positions,2.32)
  if delta>0.0 and frog.is_finite():
   actor.watch_until = seconds+1.28
  var watch: bool = seconds<actor.watch_until
  actor.alert = move_toward(actor.alert,1.0 if watch else 0.0,delta*3.0)
  actor.clock += delta*(1.0-actor.alert)
  var time: float = actor.clock
  var phase := fposmod(time,PERIOD)
  var stop := floori(time/PERIOD)+1
  var step := smoothstep(.56,4.77,phase)
  var progress: float = (stop-1+step)*TAU/actor.greens.size()
  var point: Vector2 = actor.home+Vector2.from_angle(progress)*DEER_PATROL
  var course := Vector2(-sin(progress),cos(progress))*DEER_PATROL
  var ground: Transform3D = terrain_at.call(point)
  node.position = ground.origin
  _face(node,course)
  node.rotation.x = _incline(actor,stop,step)
  var walk := smoothstep(.56,1.2,phase)*(1.0-smoothstep(4.03,4.77,phase))*(1.0-float(actor.alert))
  actor.stride += delta*7.4*walk
  var ground_feed := smoothstep(5.05,5.96,phase)*(1.0-smoothstep(7.87,8.54,phase))*(1.0-float(actor.alert))
  var ground_y := _graze(actor,stop,ground_feed,time*2.2,delta)
  var patch: MeshInstance3D = actor.greens[stop%actor.greens.size()]
  var height := ground_y+.183*patch.scale.y/node.scale.y
  var nibble := .024*sin(time*13.82)*ground_feed
  actor.neck.position.y = .868+clampf(height-.255,-.20,.04)*ground_feed
  actor.neck.rotation.x = -1.68*ground_feed+.119*actor.alert+nibble
  actor.head.rotation.x = .18*ground_feed
  actor.tail.rotation.x = -.56*actor.alert+.060*sin(time*4.1)
  if frog.is_finite() and watch:
   var toward := to_local(frog)-node.position
   var look := _yaw(Vector2(toward.x,toward.z))
   actor.neck.rotation.y = clampf(angle_difference(node.rotation.y,look),-.72,.72)*actor.alert
  else:
   actor.neck.rotation.y = .08*sin(time*.97)*(1.0-actor.alert)
  actor.skeleton.set_bone_pose_position(1,actor.neck.position)
  actor.skeleton.set_bone_pose_rotation(1,actor.neck.quaternion)
  for index in 2:
   actor.ears[index].rotation.x = .13*sin(seconds*2.3+index*1.4)*(1.0-actor.alert)-.19*actor.alert
  for leg in actor.legs:
   var rest: Vector3 = leg.rest
   var stride: float = actor.stride+(PI if leg.rear==(leg.side<0.0) else 0.0)+(.22 if leg.rear else 0.0)
   var lift := maxf(0.0,cos(stride))*walk
   var foot := node.to_global(Vector3(rest.x,0,rest.z-.145*sin(stride)*walk))
   var shoe := to_local(foot)
   var bed: Transform3D = terrain_at.call(Vector2(shoe.x,shoe.z))
   var contact := node.to_local(to_global(bed.origin+Vector3.UP*(.032+.105*lift)))
   pose_deer_leg(leg,contact,lift)

static func pose_deer_leg(leg: Dictionary, contact: Vector3, lift: float) -> void:
 var hip: Vector3 = leg.hip
 var rear: bool = leg.rear
 var knee := hip.lerp(contact,.52)+Vector3(0,0,(.110 if rear else -.032)+.057*lift)
 var fetlock := contact+Vector3(0,.085,.019)
 leg.hoof.position = contact
 leg.hoof.rotation.x = -.32*lift
 leg.joint.position = knee
 _leg_section(leg.thigh,hip,knee,.128 if rear else .091)
 _leg_section(leg.shank,knee,fetlock,.046 if rear else .040)
 _leg_section(leg.pastern,fetlock,contact,.032)

static func _leg_section(mesh: MeshInstance3D, first: Vector3, last: Vector3, width: float) -> void:
 var limb := last-first
 mesh.position = (first+last)*.5
 mesh.quaternion = Quaternion(Vector3.UP,limb.normalized())
 mesh.scale = Vector3(width,limb.length()+width*.45,width)

func _hop_rabbits(delta: float) -> void:
 const PERIOD := 2.54
 for actor in rabbits:
  var node: Node3D = actor.node
  var frog := nearest_frog(node.global_position,frog_positions,.96)
  if delta>0.0 and frog.is_finite():
   actor.watch_until = seconds+.90
  var watch: bool = seconds<actor.watch_until
  actor.alert = move_toward(actor.alert,1.0 if watch else 0.0,delta*5.0)
  var before := fposmod(float(actor.clock),PERIOD)
  if not watch or (before>.25 and before<.85):
   actor.clock += delta
  var time: float = actor.clock
  var phase := fposmod(time,PERIOD)
  var flight := clampf((phase-.25)/.60,0.0,1.0)
  var hop := smoothstep(0.0,1.0,flight)
  var spring := maxf(0.0,sin(PI*hop))
  var gather := smoothstep(.11,.245,phase)*(1.0-smoothstep(0.0,.15,flight))
  var thrust := smoothstep(0.0,.12,flight)*(1.0-smoothstep(.18,.46,flight))
  var tuck := smoothstep(.24,.50,flight)*(1.0-smoothstep(.63,.92,flight))
  var reach := smoothstep(.42,.88,flight)*(1.0-smoothstep(.85,1.02,phase))
  var land := smoothstep(.72,.86,phase)*(1.0-smoothstep(.87,1.15,phase))
  var stop := floori(time/PERIOD)+1
  var progress: float = (stop-1+hop)*TAU/actor.greens.size()
  var point: Vector2 = actor.home+Vector2.from_angle(progress)*RABBIT_PATROL
  var bed: Transform3D = terrain_at.call(point)
  node.position = bed.origin+Vector3.UP*(.014+.152*spring-.013*gather)
  _face(node,Vector2(-sin(progress),cos(progress))*RABBIT_PATROL)
  node.rotation.x = _incline(actor,stop,hop)+.20*thrust-.18*reach+.06*land-.065*gather
  var graze := smoothstep(1.08,1.39,phase)*(1.-smoothstep(2.03,2.39,phase))*(1.-float(actor.alert))
  var ground_y := _graze(actor,stop,graze,time*4.8,delta)
  var patch: MeshInstance3D = actor.greens[stop%actor.greens.size()]
  var lower := clampf(ground_y+.065*patch.scale.y-.087,-.078,0.)
  actor.head.position = Vector3(0,.171,-.116)+Vector3(0,lower,-.015)*graze
  actor.head.rotation.x = (-.68+.04*sin(time*30.16))*graze-.12*thrust+.11*reach
  actor.tail.rotation.x = -.41-.17*spring+.033*sin(seconds*3.8)
  for index in 2:
   actor.ears[index].rotation.x = .10-.49*actor.alert+.20*spring+.065*sin(seconds*3.10+index*1.31)
   actor.hind[index].rotation.x = -.65*thrust+.58*tuck+.38*gather
   actor.hind_paws[index].rotation.x = -.79*tuck+.24*thrust-.10*gather
   actor.front[index].rotation.x = .48*reach-.24*gather-.29*thrust
   actor.forepaws[index].rotation.x = -.51*tuck-.22*land+.31*reach

func _fly_kingfishers(delta: float) -> void:
 for actor in kingfishers:
  var bird: Node3D = actor.node
  actor.clock += delta
  var phase := fposmod(float(actor.clock),KINGFISHER_PERIOD)
  var perch: Vector3 = actor.perch
  if delta>0.0 and phase<KINGFISHER_REST and nearest_frog(to_global(perch),frog_positions,1.0).is_finite():
   actor.clock += KINGFISHER_REST-phase
   phase = KINGFISHER_REST
  var flight := phase-KINGFISHER_REST
  var awake := flight>0.0 and flight<3.74
  var heading: Vector3 = actor.inland
  bird.position = _kingfisher_position(actor,flight)
  if awake:
   heading = (_kingfisher_position(actor,flight+.014)-_kingfisher_position(actor,flight-.014)).normalized()
  _face(bird,Vector2(heading.x,heading.z))
  var tucked := smoothstep(.76,.96,flight)*(1.0-smoothstep(1.24,1.52,flight))
  var wing_out := smoothstep(.0,.26,flight)*(1.0-smoothstep(3.45,3.74,flight))*(1.0-tucked)
  bird.rotation.x = clampf(asin(clampf(heading.y,-1.0,1.0)),-1.25,.96) if awake else 0.0
  actor.head.rotation.y = .32*sin(seconds*1.57)*(1.0-float(awake))
  actor.crest.rotation.x = .21*tucked
  for side in 2:
   var hand := -1.0 if side==0 else 1.0
   actor.wings[side].scale = Vector3(lerpf(.42,1.13,wing_out),1.0,lerpf(1.0,1.57,wing_out))
   actor.wings[side].rotation.y = -hand*.93*(1.0-wing_out)
   actor.wings[side].rotation.z = hand*(-.23+.83*sin(flight*TAU*5.2)*wing_out)
   actor.feet[side].rotation.x = .84*wing_out
  var ripple := clampf((flight-1.10)/.68,0.0,1.0)
  var ring: MeshInstance3D = actor.ring
  ring.visible = flight>=1.10 and ripple<1.0 and is_finite(ring.position.y)
  if ring.visible:
   ring.scale = Vector3(lerpf(.61,3.24,ripple),.23,lerpf(.61,3.24,ripple))
   ring.material_override.albedo_color = Color(.59,.73,.68,.38*(1.0-ripple))

func _kingfisher_position(actor: Dictionary, flight: float) -> Vector3:
 var perch: Vector3 = actor.perch
 if flight<=0.0 or flight>=3.74:
  return perch
 var inland: Vector3 = actor.inland
 var strike: Vector3 = actor.strike
 var apex := perch+inland*.78+Vector3.UP*.61
 var clear := strike+inland*.64+Vector3.UP*.83
 if flight<.68:
  return perch.bezier_interpolate(perch+inland*.14+Vector3.UP*.27,apex-inland*.23,apex,flight/.68)
 if flight<1.12:
  return apex.bezier_interpolate(apex+inland*.35,strike+Vector3.UP*.30-inland*.13,strike,(flight-.68)/.44)
 if flight<1.58:
  return strike.bezier_interpolate(strike+inland*.38-Vector3.UP*.07,clear-Vector3.UP*.28,clear,(flight-1.12)/.46)
 var cross := inland.cross(Vector3.UP)
 return clear.bezier_interpolate(clear+cross*1.10+Vector3.UP*1.43,
  perch+cross*1.49+Vector3.UP*.29,perch,(flight-1.58)/2.16)
