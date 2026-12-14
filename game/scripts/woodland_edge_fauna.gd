extends "res://scripts/woodland_animal_rig.gd"

const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const Forage = preload("res://scripts/woodland_forage.gd")
const Grazer = preload("res://scripts/woodland_grazer.gd")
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
 _deer(Vector2(16.9,-11.8),1.0)
 _deer(Vector2(32.6,-6.6),1.0)
 for patch: Vector2 in [Vector2(4.4,3.99),Vector2(-4.35,3.61),Vector2(15.6,-2.13),Vector2(33.4,-9.6)]:
  _cottontail(patch)
 if habitat_sites.has(&"backshore_rabbit"):
  _cottontail(habitat_sites[&"backshore_rabbit"].center)
 _kingfisher(Vector2(.51,-3.37),Vector2(.4,-1.22),false)
 var edge: Vector2 = shoreline_at.call(2.78)
 var bank := (edge-lake_center).normalized()
 _kingfisher(edge+bank*.91,edge-bank*2.42,true)
 _process(0.0)

func _deer(home: Vector2, size: float) -> void:
 var actor := deer_model(deer.size())
 actor.node.scale = Vector3.ONE*size
 actor.merge({"home":home,"clock":.78+deer.size()*4.10,"watch_until":-INF,"alert":0.0})
 _plant_route(actor,&"WhiteTailedDeer",DEER_PATROL,5,actor.reach*size)
 deer.append(actor)

func deer_model(index: int = 0) -> Dictionary:
 return Grazer.deer(_new_animal("WhiteTailedDeer",index),index%2==1)


func _cottontail(home: Vector2) -> void:
 if wildlife_habitats!=null:
  home = wildlife_habitats.land_patrol_home(home,RABBIT_PATROL,"EasternCottontail")
 var actor := rabbit_model(rabbits.size())
 actor.merge({"home":home,"clock":.37+rabbits.size()*.87,"watch_until":-INF,"alert":0.0})
 _plant_route(actor,&"EasternCottontail",RABBIT_PATROL,12,actor.reach)
 rabbits.append(actor)

func rabbit_model(index: int = 0) -> Dictionary:
 return Grazer.rabbit(_new_animal("EasternCottontail",index))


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


func _graze(actor: Dictionary, stop: int, effort: float, cycle: float, delta: float) -> Vector3:
 var patches: Array = actor.greens
 var patch: MeshInstance3D = patches[stop%patches.size()]
 # Regrow behind the animal. Watching a visitor pauses both the bites
 # and the route clock, so the same mouthful can't be taken twice.
 var previous: MeshInstance3D = patches[posmod(stop-1,patches.size())]
 previous.scale.y = move_toward(previous.scale.y,1.,delta*.18)
 var bite := floori(cycle)
 var close := sin(PI*fposmod(cycle,1.))*effort
 actor.jaw.rotation.x = -.105*close
 if delta>0. and effort>.99 and actor.last_bite!=bite and close>.52:
  actor.last_bite = bite
  if patch.scale.y>.59:
   actor.bites += 1
   patch.scale.y = maxf(.56,patch.scale.y-.11)
   if actor.node.is_visible_in_tree() and DisplayServer.get_name()!="headless":actor.nibble.play()
 # Follow the shortening leaves on sloping ground.
 var tip := .183 if actor.has("buck") else .065
 return actor.node.to_local(patch.to_global(Vector3.UP*tip))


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
  var ground_feed := smoothstep(5.05,5.96,phase)*(1.0-smoothstep(7.87,8.54,phase))*(1.0-float(actor.alert))
  var target := _graze(actor,stop,ground_feed,time*2.2,delta)
  if frog.is_finite() and watch:
   var toward := to_local(frog)-node.position
   var look := _yaw(Vector2(toward.x,toward.z))
   actor.neck.rotation.y = clampf(angle_difference(node.rotation.y,look),-.72,.72)*actor.alert
  else:
   actor.neck.rotation.y = .08*sin(time*.97)*(1.0-actor.alert)
  Grazer.browse(actor,ground_feed,time,target)
  for leg in actor.legs:
   _deer_step(actor,leg,stop,step)


func _deer_step(actor: Dictionary, leg: Dictionary, stop: int, progress: float) -> void:
 # Five strides per arc, with each hind foot followed by the forefoot
 # on the same side. Feet keep a fixed world position through stance.
 var offset := (.5 if leg.side<0. else 0.)+(.0 if leg.rear else .25)
 var start := floorf(progress*5.-offset)+offset
 var end := minf(5.,start+1.)
 start = maxf(0.,start)
 var phase := (progress*5.-start)/(end-start) if end>start else 0.
 var swing := smoothstep(.28,.72,phase)
 var lift := sin(PI*swing)*(end-start)
 var stop_angle: float = TAU/actor.greens.size()
 var angle: float = (stop-1.+lerpf(start,end,swing)/5.)*stop_angle
 var forward := (Vector2(-sin(angle),cos(angle))*DEER_PATROL).normalized()
 var right := Vector2(-forward.y,forward.x)
 var rest: Vector3 = leg.rest
 var shoe: Vector2 = actor.home+Vector2.from_angle(angle)*DEER_PATROL+right*rest.x-forward*rest.z
 var bed: Transform3D = terrain_at.call(shoe)
 var contact: Vector3 = actor.node.to_local(to_global(bed.origin+Vector3.UP*(.032+.098*lift)))
 Grazer.place_hoof(leg,contact,lift)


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
  if not watch or (before>.35 and before<.75):
   actor.clock += delta
  var time: float = actor.clock
  var phase := fposmod(time,PERIOD)
  var flight := clampf((phase-.35)/.40,0.0,1.0)
  var hop := smoothstep(0.0,1.0,flight)
  # Push from the hind paws, arc over the ground, then plant the forepaws first.
  var spring := 4.*flight*(1.-flight)
  var gather := smoothstep(.14,.33,phase)*(1.-smoothstep(.33,.39,phase))
  var thrust := smoothstep(0.,.40,flight)*(1.-smoothstep(.4,.77,flight))
  var tuck := smoothstep(.48,.76,flight)*(1.-smoothstep(.78,1.,flight))
  var reach := smoothstep(.28,.65,flight)*(1.-smoothstep(.69,.83,phase))
  var land := smoothstep(.64,.76,phase)*(1.-smoothstep(.76,1.05,phase))
  var stop := floori(time/PERIOD)+1
  var progress: float = (stop-1+hop)*TAU/actor.greens.size()
  var point: Vector2 = actor.home+Vector2.from_angle(progress)*RABBIT_PATROL
  var bed: Transform3D = terrain_at.call(point)
  node.position = bed.origin+Vector3.UP*(.001+.161*spring-.001*gather)
  _face(node,Vector2(-sin(progress),cos(progress))*RABBIT_PATROL)
  node.rotation.x = _incline(actor,stop,hop)+.13*thrust-.11*reach-.03*land-.022*gather
  var graze := smoothstep(1.08,1.39,phase)*(1.-smoothstep(2.03,2.39,phase))*(1.-float(actor.alert))
  var target := _graze(actor,stop,graze,time*4.8,delta)
  Grazer.nibble(actor,time,graze,target,spring)
  Grazer.hop(actor,gather,thrust,tuck,reach,land)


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
