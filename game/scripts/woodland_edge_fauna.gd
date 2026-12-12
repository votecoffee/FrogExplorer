extends "res://scripts/woodland_animal_rig.gd"

const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const DARK := Color("#302b29")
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

func _ready() -> void:
 _doe(Vector2(16.9,-11.8),1.0)
 _doe(Vector2(32.6,-6.6),.86)
 for patch: Vector2 in [Vector2(4.4,3.99),Vector2(-4.35,3.61),Vector2(15.6,-2.13),Vector2(33.4,-9.6)]:
  _cottontail(patch)
 _kingfisher(Vector2(.51,-3.37),Vector2(.4,-1.22),false)
 var edge: Vector2 = shoreline_at.call(2.78)
 var bank := (edge-lake_center).normalized()
 _kingfisher(edge+bank*.91,edge-bank*2.42,true)
 _process(0.0)

func _doe(home: Vector2, size: float) -> void:
 var actor := deer_model(deer.size())
 actor.node.scale = Vector3.ONE*size
 actor.merge({"home":home,"clock":.78+deer.size()*4.10,"watch_until":-INF,"alert":0.0,"stride":0.0})
 deer.append(actor)

func deer_model(index: int = 0) -> Dictionary:
 var doe := _new_animal("WhiteTailedDeer",index)
 var coat := Color("#926d4e")
 var fur := Meshes.material(Meshes.FUR,false,.86)
 Meshes.loft(doe,[
  Vector4(-.49,.84,.025,.059),Vector4(-.435,.858,.104,.134),
  Vector4(-.336,.86,.157,.193),Vector4(-.14,.838,.166,.172),
  Vector4(.12,.825,.173,.170),Vector4(.33,.855,.176,.191),
  Vector4(.46,.856,.132,.144),Vector4(.55,.860,.034,.046)
 ],coat,Color("#c8b699"),fur,22)
 var neck := _pivot(doe,Vector3(0,.873,-.392))
 _taper(neck,[Vector3(0,-.10,.07),Vector3(0,.086,-.035),Vector3(0,.226,-.167),
  Vector3(0,.397,-.337),Vector3(0,.459,-.414)],[.128,.117,.097,.074,.062],coat,12)
 var head := _pivot(neck,Vector3(0,.446,-.40))
 Meshes.loft(head,[
  Vector4(-.270,-.043,.017,.022),Vector4(-.244,-.039,.042,.035),
  Vector4(-.173,-.014,.050,.043),Vector4(-.083,.018,.071,.066),
  Vector4(.002,.041,.071,.068),Vector4(.065,.029,.048,.046)
 ],Color("#8c6749"),PALE,fur,16)
 _piece(head,DARK,Vector3(0,-.031,-.266),Vector3(.070,.037,.035))
 _piece(head,PALE,Vector3(0,-.052,-.181),Vector3(.091,.040,.145))
 var ears: Array[Node3D] = []
 var legs: Array[Dictionary] = []
 for side: float in [-1.0,1.0]:
  _piece(head,PALE,Vector3(side*.064,.053,-.076),Vector3(.026,.041,.057))
  _piece(head,DARK,Vector3(side*.074,.056,-.079),Vector3(.021,.025,.035))
  var ear := _pivot(head,Vector3(side*.059,.083,.022))
  _piece(ear,coat,Vector3(side*.046,.071,.015),Vector3(.081,.184,.060)).rotation.z = -side*.62
  _piece(ear,Color("#c6ab91"),Vector3(side*.049,.072,-.013),Vector3(.057,.145,.026)).rotation.z = -side*.62
  ears.append(ear)
  for rear: bool in [false,true]:
   var hip := Vector3(side*.129,.744 if rear else .776,.354 if rear else -.329)
   var joint := Vector3(hip.x,.419,hip.z+(.076 if rear else -.012))
   var hoof := _piece(doe,Color("#36332c"),Vector3(hip.x,.031,hip.z),Vector3(.062,.064,.091))
   var thigh := _link(doe,coat,hip,joint,.094 if rear else .070)
   var shank := _link(doe,Color("#9a7b61"),joint,hoof.position,.044)
   legs.append({"hip":hip,"rear":rear,"side":side,"thigh":thigh,"shank":shank,"hoof":hoof})
 var tail := _pivot(doe,Vector3(0,.933,.490))
 _piece(tail,coat,Vector3(0,-.075,.048),Vector3(.145,.234,.087)).rotation.x = -.51
 _piece(tail,PALE,Vector3(0,-.078,.079),Vector3(.095,.183,.047)).rotation.x = -.51
 return {"node":doe,"neck":neck,"head":head,"ears":ears,"tail":tail,"legs":legs}

func _cottontail(home: Vector2) -> void:
 var actor := rabbit_model(rabbits.size())
 actor.merge({"home":home,"clock":.37+rabbits.size()*.87,"watch_until":-INF,"alert":0.0})
 rabbits.append(actor)

func rabbit_model(index: int = 0) -> Dictionary:
 var rabbit := _new_animal("EasternCottontail",index)
 var coat := Color("#856852")
 var fur := Meshes.material(Meshes.FUR,false,1.16)
 Meshes.loft(rabbit,[
  Vector4(-.162,.129,.023,.033),Vector4(-.114,.136,.062,.058),
  Vector4(-.050,.148,.086,.074),Vector4(.032,.154,.104,.100),
  Vector4(.117,.137,.091,.084),Vector4(.167,.109,.056,.052),Vector4(.192,.10,.024,.022)
 ],coat,PALE,fur,18)
 var head := _pivot(rabbit,Vector3(0,.169,-.115))
 Meshes.loft(head,[
  Vector4(-.107,-.019,.014,.017),Vector4(-.085,-.011,.040,.029),
  Vector4(-.044,.017,.054,.043),Vector4(.018,.025,.057,.052),Vector4(.069,.010,.03,.027)
 ],Color("#88664e"),PALE,fur,18)
 _piece(head,DARK,Vector3(0,-.018,-.106),Vector3(.030,.021,.026))
 _piece(rabbit,PALE,Vector3(0,.123,.195),Vector3(.078,.074,.078))
 var ears: Array[Node3D] = []
 var hind: Array[Node3D] = []
 var front: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  _piece(head,DARK,Vector3(side*.048,.034,-.041),Vector3(.021,.024,.020))
  var ear := _pivot(head,Vector3(side*.035,.056,.028))
  _piece(ear,coat,Vector3(side*.009,.059,.018),Vector3(.041,.133,.030)).rotation.x = .26
  _piece(ear,Color("#b38c80"),Vector3(side*.009,.066,.004),Vector3(.027,.101,.014)).rotation.x = .26
  ears.append(ear)
  var thigh := _pivot(rabbit,Vector3(side*.079,.128,.106))
  _piece(thigh,coat,Vector3(side*.018,-.023,.008),Vector3(.070,.087,.129))
  _piece(thigh,Color("#c0a587"),Vector3(side*.021,-.099,-.024),Vector3(.043,.035,.128))
  hind.append(thigh)
  var fore := _pivot(rabbit,Vector3(side*.045,.115,-.106))
  _link(fore,coat,Vector3.ZERO,Vector3(side*.009,-.082,-.024),.032)
  _piece(fore,PALE,Vector3(side*.010,-.092,-.041),Vector3(.034,.031,.067))
  front.append(fore)
 return {"node":rabbit,"head":head,"ears":ears,"front":front,"hind":hind}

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
  var progress := (floorf(time/PERIOD)+smoothstep(.56,4.77,phase))*1.29
  var point: Vector2 = actor.home+Vector2(cos(progress)*2.34,sin(progress)*1.39)
  var course := Vector2(-sin(progress)*2.34,cos(progress)*1.39)
  var ground: Transform3D = terrain_at.call(point)
  node.position = ground.origin
  _face(node,course)
  var walk := smoothstep(.56,1.2,phase)*(1.0-smoothstep(4.03,4.77,phase))*(1.0-float(actor.alert))
  actor.stride += delta*7.4*walk
  var ground_feed := smoothstep(5.05,5.96,phase)*(1.0-smoothstep(7.87,8.54,phase))*(1.0-float(actor.alert))
  var nibble := .040*sin(time*12.0)*ground_feed
  actor.neck.rotation.x = -1.45*ground_feed+.119*actor.alert+nibble
  actor.head.rotation.x = -.32*ground_feed
  actor.tail.rotation.x = -.19*actor.alert+.075*sin(time*4.1)
  if frog.is_finite() and watch:
   var toward := to_local(frog)-node.position
   var look := _yaw(Vector2(toward.x,toward.z))
   actor.neck.rotation.y = clampf(angle_difference(node.rotation.y,look),-.72,.72)*actor.alert
  else:
   actor.neck.rotation.y = .08*sin(time*.97)*(1.0-actor.alert)
  for index in 2:
   actor.ears[index].rotation.x = .13*sin(seconds*2.3+index*1.4)*(1.0-actor.alert)-.19*actor.alert
  for leg in actor.legs:
   var hip: Vector3 = leg.hip
   var stride: float = actor.stride+(PI if leg.rear==(leg.side<0.0) else 0.0)+(.22 if leg.rear else 0.0)
   var lift := maxf(0.0,cos(stride))*walk
   var foot := node.to_global(Vector3(hip.x,0,hip.z-.145*sin(stride)*walk))
   var shoe := to_local(foot)
   var bed: Transform3D = terrain_at.call(Vector2(shoe.x,shoe.z))
   var contact := node.to_local(to_global(bed.origin+Vector3.UP*(.032+.105*lift)))
   var knee := hip.lerp(contact,.49)+Vector3(0,0,(.114 if leg.rear else -.035)+.078*lift)
   leg.hoof.position = contact
   _leg_section(leg.thigh,hip,knee,.094 if leg.rear else .070)
   _leg_section(leg.shank,knee,contact,.043)

func _leg_section(mesh: MeshInstance3D, first: Vector3, last: Vector3, width: float) -> void:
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
  var hop := smoothstep(.25,.85,phase)
  var spring := maxf(0.0,sin(PI*hop))
  var progress := (floorf(time/PERIOD)+hop)*.50
  var point: Vector2 = actor.home+Vector2(cos(progress)*.87,sin(progress)*.68)
  var bed: Transform3D = terrain_at.call(point)
  node.position = bed.origin+Vector3.UP*(.014+.152*spring)
  _face(node,Vector2(-sin(progress)*.87,cos(progress)*.68))
  node.rotation.x = -.27*spring*cos(hop*PI)
  actor.head.rotation.x = -.31*(1.0-spring)*(1.0-float(actor.alert))*maxf(0.0,sin(time*2.45))
  for index in 2:
   actor.ears[index].rotation.x = -.35*actor.alert+.30*spring+.075*sin(seconds*3.10+index*1.31)
   actor.hind[index].rotation.x = -.77*spring*cos(hop*PI)
   actor.front[index].rotation.x = .50*spring*sin(hop*PI+.62)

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
