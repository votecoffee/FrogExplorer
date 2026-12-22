extends "res://scripts/woodland_animal_rig.gd"

const Models := preload("res://scripts/woodland_downloaded_model.gd")
const InsectSounds = preload("res://scripts/woodland_insect_sounds.gd")
const WaterfowlFeeding := preload("res://scripts/woodland_waterfowl_feeding.gd")
const MallardPreening := preload("res://scripts/woodland_mallard_preening.gd")
const GooseWarning := preload("res://scripts/woodland_goose_warning.gd")
const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const Landforms = preload("res://scripts/woodland_landforms.gd")
const Plants = preload("res://scripts/woodland_plants.gd")
const INK := Color("#232628")
const CREAM := Color("#bbb3a2")
const SCHOOL_NOTICE := 1.75
const SCHOOL_WAVE_REACH := 5.35
const FISH_ESCAPE_INTERVAL := 2.45
const BAY_SCHOOL := 2
const WEED_PATROL := Vector2(1.54,.98)
const FORAGE_BOUT := 4.8
const WATERFOWL_NOTICE := 2.85
const ALARM_THRESHOLD := .23
const CRAYFISH_ID := &"Crawdad"
const CRAYFISH_CLAWS := "crayfish-claws"
const CRAYFISH_RUSH := "crayfish-tail-stroke"
const CRAYFISH_GUARD_TIME := .73
const CRAYFISH_FEED_TIME := .88
const CRAYFISH_SCAN_TIME := 1.08
const CRAYFISH_STROKE_AT := .14
const CRAYFISH_FLIP_RADIUS := .54
const CRAYFISH_FLIP_RANGE := 1.51
const CRAYFISH_FLIP_TIME := .96
const CRAYFISH_FLIP_BED := -.24
const LOON_HOME := Vector2(150,-33.5)
const LOON_RADII := Vector2(10.0,4.2)
const LOON_SURFACE_TIME := 13.0
const LOON_CYCLE := 37.0
const RESPONSE := {
 "bird": {"notice":WATERFOWL_NOTICE,"retreat":2.55,"bed_limit":-.14},
 "fish": {"notice":SCHOOL_NOTICE,"retreat":2.80,"bed_limit":-.54},
 "crawdad": {"notice":1.16,"retreat":1.10,"bed_limit":-.09},
}

var ground_at: Callable
var shoreline_at: Callable
var bay_feeding_sites := PackedVector2Array()
var use_woodland_waterfowl_models := false
var elapsed := 0.0
var animals: Array[Dictionary] = []
var loon: Dictionary = {}
var fin_material := StandardMaterial3D.new()
var wake_mesh: ArrayMesh
var wake_material := StandardMaterial3D.new()
var forage_ring := TorusMesh.new()
var frog_positions := PackedVector3Array()
var school_ready_at := PackedFloat64Array([0.0,0.0,0.0])
var bay_perch_cover := Vector2.INF


func _ready() -> void:
 fin_material.vertex_color_use_as_albedo = true
 fin_material.cull_mode = BaseMaterial3D.CULL_DISABLED
 fin_material.roughness = .62
 wake_mesh = _wake_ribbons()
 wake_material.vertex_color_use_as_albedo = true
 wake_material.cull_mode = BaseMaterial3D.CULL_DISABLED
 wake_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 wake_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 forage_ring.inner_radius = .073
 forage_ring.outer_radius = .085
 forage_ring.rings = 24
 forage_ring.ring_segments = 5
 for index in 4:
  var duck := _bird(false,index)
  if use_woodland_waterfowl_models and index%3!=2:
   _mount_woodland_waterfowl(duck,false)
  if use_woodland_waterfowl_models:
   _bind_mallard_preening(duck,3.4+float(index)*2.1)
 for index in 3:
  var goose := _bird(true,index)
  if use_woodland_waterfowl_models:
   _mount_woodland_waterfowl(goose,true)
   _bind_goose_warning(goose)
 for index in 9:
  _fish(index)
 for index in 5:
  _crawdad(index)
 if not bay_feeding_sites.is_empty():
  _bay_waterfowl()
  for index in range(9,12):_fish(index,true)
 for animal in animals:
  animal.offset = Vector2.ZERO
  animal.extra_beat = 0.0
 _process(0.0)


func _bird(goose: bool, index: int) -> Dictionary:
 var actor := bird_model(goose,index)
 var bird: Node3D = actor.node
 var neck: Node3D = actor.neck
 var wake := _bird_wake(bird)
 actor.merge({"center":Vector2(6,2) if goose else Vector2(-13,3.3),
  "radii":Vector2(10,7) if goose else Vector2(6.5,7.5),
  "rate":.085 if goose else .11,"phase":(-.7-index*.12 if goose else .42-index*.18),
  "wake":wake,"bill":neck.get_node("Head/BillTip"),
  "kind":"bird","goose":goose,"feed_index":index,"next_feed":(10.0 if goose else 7.5)+index*6.0,
  "foraging":{},"feeding":0.0,"wake_factor":1.0,"wet_bill":false,"ring":_feeding_ripple(bird),"ring_at":-INF,
  "nearby_frog":Vector2.ZERO,"retreat":Vector2.ZERO,"alarm_from":0.0,"alarm_until":-INF,
  "signal":Vector2.ZERO,"signal_origin":Vector2.ZERO,"heard":Vector2.ZERO,"heard_until":-INF,
  "spacing":Vector2.ZERO,"watch":0.0})
 animals.append(actor)
 return actor


func _mount_woodland_waterfowl(actor: Dictionary, goose: bool) -> void:
 var hull: Node3D = actor.hull
 var fallback := hull.get_children()
 var source := GooseWarning.SOURCE if goose else MallardPreening.SOURCE
 var anchor := Vector3(.5,.27 if goose else .28,.47)
 var visual := Models.add(hull,source,.95 if goose else .86,Models.SOURCE_FORWARD,anchor,Models.WATERFOWL)
 if visual==null:
  return
 for child: Node3D in fallback:
  child.hide()
 actor.model = visual
 actor.feed_fit = WaterfowlFeeding.PROFILES[source]
 WaterfowlFeeding.configure_mesh(visual,actor.feed_fit)
 var stroke := Models.WaterfowlStroke.new()
 stroke.bind(visual,source)
 actor.stroke = stroke


static func _bind_mallard_preening(actor: Dictionary, first_pause := INF) -> void:
 var preening := MallardPreening.new()
 preening.bind(actor.get("model"),actor.neck.get_node("Head/BillTip"),first_pause)
 actor.preening = preening


static func _bind_goose_warning(actor: Dictionary) -> void:
 var warning := GooseWarning.new()
 warning.bind(actor.get("model"),actor.neck.get_node("Head/BillTip"))
 actor.warning = warning


func _bay_waterfowl() -> void:
 var origin := Vector2(position.x,position.z)
 var bay := Landforms.BAY_CENTER-origin
 for index in bay_feeding_sites.size():
  var bird := _bird(false,4+index)
  bird.merge({"center":bay+Vector2(-9,3.5),"radii":Vector2(7.5,5.0),
   "rate":.075,"phase":1.10-index*.22,"next_feed":5.8+index*3.6,
   "feed_index":index,"feeding_site":bay_feeding_sites[index]-origin},true)
  if use_woodland_waterfowl_models:
   _bind_mallard_preening(bird,4.9+float(index)*2.6)
 _add_loon()


func use_bay_coontail(plant_beds: Array[Dictionary]) -> void:
 var sites := PackedVector2Array()
 var midpoint := Vector2.ZERO
 for bed in plant_beds:
  if bed.region!=&"ontario_barrier_bay" or bed.species!=Plants.COONTAIL:continue
  for pose: Transform3D in bed.plants:
   var point := Vector2(pose.origin.x,pose.origin.z)
   sites.append(point)
   midpoint += point
 if sites.is_empty():return
 midpoint /= sites.size()
 var nearest := INF
 for point in sites:
  var distance := point.distance_squared_to(midpoint)
  if distance<nearest and _coontail_patrol_fits(point):
   bay_perch_cover = point
   nearest = distance
 if not bay_perch_cover.is_finite():return
 var order := 0
 for fish in animals:
  if fish.get("school",-1)!=BAY_SCHOOL:continue
  fish.center = bay_perch_cover-Vector2(position.x,position.z)
  fish.radii = WEED_PATROL*(1.0-order*.12)
  fish.phase = .84+order*.48
  fish.depth = .49+order*.065
  fish.coontail_patrol = true
  order += 1
 _process(0.0)


func _coontail_patrol_fits(center: Vector2) -> bool:
 for ring: float in [.76,1.0]:
  for sample in 18:
   var point := center+Vector2.from_angle(sample*TAU/18.0)*WEED_PATROL*ring
   if wildlife_habitats.region_at(point)!=&"ontario_barrier_bay":return false
   var terrain: Transform3D = wildlife_habitats.terrain_at.call(point)
   var level: float = wildlife_habitats.water_at.call(point)
   if not is_finite(level) or level-terrain.origin.y<.65:return false
 return true


func _add_loon() -> void:
 var bird := _new_animal("CommonLoon",0)
 bird.scale = Vector3.ONE*.83
 var body := _pivot(bird,Vector3.ZERO)
 var neck := _pivot(body,Vector3(0,.022,-.258))
 var head := _pivot(neck,Vector3(0,.177,-.097))
 var black := Color("#1c2325")
 var white := Color("#e4e3d8")
 var plumage := Meshes.material(Meshes.FEATHERS,false,1.36)
 var mantle := Meshes.material(Meshes.FEATHERS,false,1.36)
 mantle.set_shader_parameter("loon_back",true)
 var collar := Meshes.material(Meshes.FEATHERS)
 collar.set_shader_parameter("loon_collar",true)
 Meshes.loft(body,[
  Vector4(-.391,.025,.004,.010),Vector4(-.346,.026,.070,.083),
  Vector4(-.237,.036,.124,.110),Vector4(-.106,.030,.153,.122),
  Vector4(.062,.022,.146,.107),Vector4(.212,.017,.116,.077),
  Vector4(.337,.025,.059,.038),Vector4(.429,.025,.008,.011)
 ],black,white,mantle,28)
 Meshes.loft(neck,[
  Vector4(-.162,.170,.028,.034),Vector4(-.129,.156,.048,.057),
  Vector4(-.093,.128,.051,.074),Vector4(-.054,.094,.060,.091),
  Vector4(-.008,.067,.075,.090),Vector4(.056,.029,.077,.057)
 ],black,Color("#263033"),collar,24)
 Meshes.loft(head,[
  Vector4(-.098,.009,.024,.026),Vector4(-.071,.023,.041,.049),
  Vector4(-.028,.029,.056,.062),Vector4(.028,.024,.054,.058),
  Vector4(.072,.012,.037,.041),Vector4(.099,.006,.007,.014)
 ],black,black.darkened(.14),plumage,24)
 var bill := Color("#373e40")
 Meshes.loft(head,[
  Vector4(-.239,-.010,.001,.001),Vector4(-.190,-.004,.010,.008),
  Vector4(-.132,.004,.021,.020),Vector4(-.085,.005,.029,.027)
 ],bill,bill.darkened(.28),Meshes.material(Meshes.SKIN),16)
 var feet: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  var eye := Vector3(side*.048,.046,-.047)
  _piece(head,Color("#79282d"),eye,Vector3(.017,.020,.020))
  _piece(head,INK,eye+Vector3(side*.006,.0005,-.0022),Vector3(.010,.011,.011))
  _piece(head,white,eye+Vector3(side*.011,.0034,-.0044),Vector3.ONE*.0030)
  var foot := _pivot(body,Vector3(side*.066,-.064,.278))
  var ankle := Vector3(side*.027,-.026,.056)
  _link(foot,bill,Vector3.ZERO,ankle,.022)
  var palm := Forms.start()
  var toe := ankle+Vector3(side*.046,-.018,.075)
  var inner := ankle+Vector3(-side*.015,-.013,.080)
  var outer := ankle+Vector3(side*.071,-.011,.042)
  Forms.triangle(palm,ankle,inner,toe,bill)
  Forms.triangle(palm,ankle,toe,outer,bill.lightened(.09))
  _colored_detail(foot,palm,.64,true)
  feet.append(foot)
 loon = {"node":bird,"body":body,"neck":neck,"feet":feet,"wake":_bird_wake(bird)}

func _swim_loon() -> void:
 var time := elapsed+2.2
 var phase := fposmod(time,LOON_CYCLE)
 var underwater_time := LOON_CYCLE-LOON_SURFACE_TIME
 var submerged := floorf(time/LOON_CYCLE)*underwater_time+maxf(0.0,phase-LOON_SURFACE_TIME)
 var angle := .068*time+.045*submerged
 var patrol := LOON_HOME-Vector2(position.x,position.z)
 var point := patrol+Vector2.from_angle(angle)*LOON_RADII
 var heading := Vector2(-sin(angle)*LOON_RADII.x,cos(angle)*LOON_RADII.y)
 var down := smoothstep(LOON_SURFACE_TIME,LOON_SURFACE_TIME+2.8,phase)
 var up := smoothstep(LOON_CYCLE-5.1,LOON_CYCLE,phase)
 var dive := down*(1.0-up)
 var submerged_depth := minf(2.25,-_bed(point)-.47)
 var y := lerpf(-.028+.007*sin(time*2.2),-submerged_depth,dive)
 var bird: Node3D = loon.node
 bird.position = Vector3(point.x,y,point.y)
 bird.rotation.y = _yaw(heading)
 loon.body.rotation.x = -.23*sin(down*PI)+.25*sin(up*PI)+.018*sin(time*1.87)
 var survey := smoothstep(9.7,11.2,phase)*(1.0-down)
 loon.neck.rotation.x = -.43*dive-.23*survey+.028*sin(time*2.5)*(1.0-dive)
 loon.neck.rotation.y = .125*sin(time*1.35)*(1.0-dive)
 for index in 2:
  var foot: Node3D = loon.feet[index]
  foot.rotation.x = lerpf(.45,.91,dive)*sin(time*7.1+index*.78*PI)-.27*dive
  foot.rotation.y = (.22+.13*dive)*(index*2-1)
 var wake: MeshInstance3D = loon.wake
 wake.visible = dive<.045
 wake.position.y = (.012-y)/bird.scale.y
 wake.scale = Vector3(.89,1.0,.91+.05*sin(time*2.2))

func bird_model(goose: bool, index: int = 0) -> Dictionary:
 var bird := _new_animal("Goose" if goose else "Duck",index)
 var hull := _pivot(bird,Vector3.ZERO)
 hull.name = "Body"
 var hen := not goose and index%3==2
 var drake := not goose and not hen
 var back := Color("#584c3d") if goose else (Color("#6b513c") if hen else Color("#827d70"))
 var belly := Color("#aaa18b") if goose else (Color("#958168") if hen else Color("#b2b0a7"))
 var mantle := Meshes.material(Meshes.FEATHERS)
 mantle.set_shader_parameter("feather_bars",not drake)
 mantle.set_shader_parameter("feather_bar_strength",.55 if goose else 1.0)
 if drake:
  mantle.set_shader_parameter("breast_tint",Color("#673b2e"))
 Meshes.loft(hull,[
  Vector4(-.370,.111,.005,.006),Vector4(-.330,.132,.075,.081),
  Vector4(-.267,.119,.123,.112),Vector4(-.139,.093,.168,.128),
  Vector4(.014,.084,.183,.119),Vector4(.154,.101,.153,.103),
  Vector4(.256,.130,.109,.074),Vector4(.338,.160,.067,.040),
  Vector4(.415,.168,.006,.006)
 ],back,belly,mantle,28)
 var plumage := Meshes.material(Meshes.FEATHERS,false,1.24)
 plumage.set_shader_parameter("feather_bars",true)
 plumage.set_shader_parameter("feather_bar_strength",.58 if not hen else 1.0)
 var wings: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  var wing := _pivot(hull,Vector3(side*.116,.142,.015))
  wing.rotation.y = side*-.18
  wings.append(wing)
  Meshes.loft(wing,[
   Vector4(-.175,.007,.011,.013),Vector4(-.128,.012,.059,.039),
   Vector4(-.024,.008,.091,.042),Vector4(.079,-.004,.079,.028),
   Vector4(.172,-.007,.045,.019),Vector4(.247,-.005,.008,.004)
  ],back.darkened(.09),belly.darkened(.19),plumage,18)
  if not goose:
   _piece(wing,Color("#233049"),Vector3(side*.064,-.016,.087),Vector3(.043,.035,.175)).rotation.y = side*-.33
   _link(wing,Color("#565388"),Vector3(side*.082,-.016,.041),Vector3(side*.065,-.019,.145),.025)
   _link(wing,CREAM,Vector3(side*.078,-.024,.041),Vector3(side*.061,-.026,.153),.008)
 var tail := _pivot(hull,Vector3(0,.163,.265))
 Meshes.loft(tail,[
  Vector4(-.039,0,.066,.028),Vector4(.036,.019,.069,.022),
  Vector4(.131,.034,.041,.010),Vector4(.177,.025,.005,.002)
 ],INK if not hen else Color("#665449"),belly,plumage,16)
 var neck := _waterfowl_head(hull,goose,hen)
 var feet: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  var foot := _pivot(hull,Vector3(side*.083,-.018,.039))
  var toe := Color("#855b2c") if not goose else Color("#49423c")
  _link(foot,toe,Vector3.ZERO,Vector3(side*.019,-.089,.057),.021)
  _blade(foot,Vector3.UP,Vector3(side*.025,-.093,.058),PackedVector3Array([
   Vector3(side*.017,-.092,.041),Vector3(side*.073,-.094,.097),
   Vector3(side*.046,-.093,.141),Vector3(side*.021,-.094,.131),
   Vector3(-side*.011,-.093,.111)
  ]),toe.lightened(.09),toe.darkened(.26))
  feet.append(foot)
 bird.scale *= 1.38 if goose else (1.0-.035*index)
 return {"node":bird,"hull":hull,"neck":neck,"head":neck.get_node("Head"),"feet":feet,"tail":tail,"wings":wings}


func _waterfowl_head(bird: Node3D, goose: bool, hen: bool) -> Node3D:
 var tone := INK if goose else (Color("#78654e") if hen else Color("#25483d"))
 var neck := _pivot(bird,Vector3(0,.134,-.241))
 var neck_shape := Meshes.material(Meshes.FEATHERS)
 neck_shape.set_shader_parameter("mallard_collar",not goose and not hen)
 var head_shape := Meshes.material(Meshes.FEATHERS,false,1.31)
 head_shape.set_shader_parameter("goose_chinstrap",goose)
 var tilt := 1.26 if goose else 1.10
 var goose_neck: Array[Vector4] = [
  Vector4(-.464,.010,.047,.042),Vector4(-.412,.033,.051,.045),
  Vector4(-.314,.044,.047,.042),Vector4(-.208,.034,.050,.045),
  Vector4(-.102,.002,.063,.060),Vector4(.012,-.014,.079,.080),
  Vector4(.075,-.012,.081,.072)
 ]
 var duck_neck: Array[Vector4] = [
  Vector4(-.186,.007,.046,.040),Vector4(-.142,.020,.049,.048),
  Vector4(-.098,.022,.051,.055),Vector4(-.055,.010,.060,.059),
  Vector4(.010,-.009,.078,.065),Vector4(.048,-.012,.083,.061)
 ]
 Meshes.loft(neck,goose_neck if goose else duck_neck,tone,tone.lightened(.05),neck_shape).rotation.x = tilt
 var skull := _pivot(neck,Vector3(0,.430,-.145) if goose else Vector3(0,.167,-.082))
 skull.name = "Head"
 Meshes.loft(skull,[
  Vector4(-.140,-.011,.020,.016),Vector4(-.109,.007,.045,.035),
  Vector4(-.061,.022,.062,.052),Vector4(-.008,.019,.065,.054),
  Vector4(.042,.010,.050,.044),Vector4(.076,.001,.023,.023),
  Vector4(.089,.000,.002,.002)
 ],tone,tone.darkened(.09),head_shape,24)
 var bill := Color("#3e3f3f") if goose else (Color("#a26f36") if hen else Color("#c1983f"))
 var bill_surface := Meshes.material(Meshes.SKIN,false,1.4)
 var goose_bill: Array[Vector4] = [
  Vector4(-.251,-.038,.004,.003),Vector4(-.241,-.034,.019,.011),
  Vector4(-.214,-.026,.030,.015),Vector4(-.169,-.013,.041,.023),
  Vector4(-.128,-.005,.041,.024),Vector4(-.104,-.005,.021,.016)
 ]
 var duck_bill: Array[Vector4] = [
  Vector4(-.273,-.033,.005,.002),Vector4(-.254,-.031,.033,.009),
  Vector4(-.221,-.024,.041,.013),Vector4(-.178,-.022,.039,.016),
  Vector4(-.124,-.009,.037,.023),Vector4(-.104,-.002,.020,.017)
 ]
 Meshes.loft(skull,goose_bill if goose else duck_bill,bill,bill.darkened(.24),bill_surface,20)
 _pivot(skull,Vector3(0,-.038,-.251) if goose else Vector3(0,-.033,-.273)).name = "BillTip"
 for side: float in [-1.0,1.0]:
  _piece(skull,Color("#68533d"),Vector3(side*.055,.034,-.084),Vector3(.014,.016,.018))
  _piece(skull,INK,Vector3(side*.060,.035,-.084),Vector3(.010,.012,.013))
  _piece(skull,INK,Vector3(side*.029,-.004,-.167),Vector3(.008,.006,.020))
  var edge := bill.darkened(.44)
  _link(skull,edge,Vector3(side*.033,-.029,-.132),Vector3(side*.035,-.036,-.211),.003)
 if hen:
  _piece(skull,Color("#514631"),Vector3(0,-.006,-.166),Vector3(.052,.018,.109))
 return neck


func _fish(index: int, bay := false) -> void:
 var fish := _new_animal("Fish",index)
 var perch := index>=5
 _field_tag(fish,"Perch" if perch else "Shiner",0.0)
 var coat := Meshes.material(Meshes.SCALES,false,.71)
 coat.set_shader_parameter("perch_bars",perch)
 coat.set_shader_parameter("shiner_line",not perch)
 var olive := Color("#777b39") if perch else Color("#687356")
 var silver := Color("#c7bd7a") if perch else Color("#c2c3a9")
 var perch_rings: Array[Vector4] = [
  Vector4(-.263,-.008,.006,.007),Vector4(-.238,-.009,.036,.023),
  Vector4(-.187,.002,.053,.053),Vector4(-.103,.008,.060,.077),
  Vector4(-.009,.004,.058,.073),Vector4(.093,.000,.044,.055),
  Vector4(.182,.001,.026,.035),Vector4(.258,.001,.012,.019)
 ]
 var shiner_rings: Array[Vector4] = [
  Vector4(-.248,-.013,.004,.004),Vector4(-.227,-.007,.023,.019),
  Vector4(-.177,.002,.041,.044),Vector4(-.092,.001,.048,.062),
  Vector4(.008,-.004,.043,.058),Vector4(.111,-.005,.031,.043),
  Vector4(.177,-.004,.020,.029),Vector4(.228,-.004,.009,.016)
 ]
 Meshes.loft(fish,perch_rings if perch else shiner_rings,olive,silver,coat,24)
 var fin_color := Color("#867e48") if perch else Color("#aca078")
 var dorsal := PackedVector3Array([
  Vector3(0,.061,-.115),Vector3(0,.155,-.080),Vector3(0,.144,-.061),Vector3(0,.150,-.045),
  Vector3(0,.129,-.038),Vector3(0,.131,-.018),Vector3(0,.111,-.009),Vector3(0,.113,.012),
  Vector3(0,.088,.026),Vector3(0,.058,.034)
 ]) if perch else PackedVector3Array([
  Vector3(0,.048,-.012),Vector3(0,.111,.016),Vector3(0,.100,.038),
  Vector3(0,.080,.075),Vector3(0,.048,.108)
 ])
 var fins: Array[Dictionary] = []
 var upper := _blade(fish,Vector3.RIGHT,Vector3(0,.063,.014),dorsal,fin_color,olive)
 fins.append({"mesh":upper,"anchor":.018 if perch else .050})
 if perch:
  var rear_dorsal := _blade(fish,Vector3.RIGHT,Vector3(0,.049,.086),PackedVector3Array([
   Vector3(0,.050,.056),Vector3(0,.100,.086),Vector3(0,.094,.111),Vector3(0,.069,.146),
   Vector3(0,.036,.178)
  ]),fin_color.lightened(.12),olive)
  fins.append({"mesh":rear_dorsal,"anchor":.104})
 var anal := _blade(fish,Vector3.RIGHT,Vector3(0,-.051,.090),PackedVector3Array([
  Vector3(0,-.048,.042),Vector3(0,-.090,.065),Vector3(0,-.080,.108),Vector3(0,-.057,.144),
  Vector3(0,-.031,.180)
 ]),fin_color,olive)
 fins.append({"mesh":anal,"anchor":.096})
 var paddle: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  var eye_x := side*(.047 if perch else .036)
  _piece(fish,Color("#9f8450"),Vector3(eye_x,.018,-.186),Vector3(.024,.024,.023))
  _piece(fish,INK,Vector3(eye_x+side*.008,.019,-.188),Vector3(.014,.014,.015))
  var seam := Color("#626343") if perch else Color("#797e69")
  _taper(fish,[Vector3(side*.046,.039,-.148),Vector3(side*.056,.013,-.139),
   Vector3(side*.055,-.021,-.134),Vector3(side*.044,-.047,-.145)],[.0012,.0019,.0019,.001],seam,5)
  var pectoral := _pivot(fish,Vector3(side*.043,-.019,-.095))
  _blade(pectoral,Vector3.UP,Vector3(side*.009,-.002,.011),PackedVector3Array([
   Vector3(0,0,0),Vector3(side*.052,-.013,.024),Vector3(side*.072,-.019,.056),
   Vector3(side*.056,-.027,.086),Vector3(side*.017,-.023,.055)
  ]),Color("#ab7647") if perch else fin_color,fin_color.darkened(.25))
  paddle.append(pectoral)
 var tail_socket := .245 if perch else .218
 var tail := _pivot(fish,Vector3(0,0,tail_socket))
 _blade(tail,Vector3.RIGHT,Vector3(0,0,.044),PackedVector3Array([
  Vector3(0,.017,-.009),Vector3(0,.064,.053),Vector3(0,.091,.132),Vector3(0,.054,.128),
  Vector3(0,.004,.087),Vector3(0,-.047,.124),Vector3(0,-.083,.129),
  Vector3(0,-.064,.058),Vector3(0,-.015,-.009)
 ]),fin_color,olive.darkened(.13))
 fish.scale *= (.93 if perch else .73)+.08*(index%5)
 var school := BAY_SCHOOL if bay else (0 if not perch else 1)
 var center := Vector2(-12,4) if school==0 else Vector2(9,-4)
 if bay:center = Landforms.BAY_CENTER-Vector2(position.x,position.z)+Vector2(-7.5,2.0)
 center += Vector2((index%3)*.78,(index%4)*.64)
 animals.append({"node":fish,"center":center,"radii":Vector2(3.8,2.35) if bay else Vector2(6.4,4.2),
  "rate":.23 if school==0 else -.18,"phase":school*1.8+(index%5)*.15,
  "depth":.73+(index%3)*.15 if bay else .65+index*.13,"tail":tail,"tail_socket":tail_socket,"paddle":paddle,"fins":fins,"coat":coat,
  "kind":"fish","school":school,"escape_at":-INF,"escape_heading":Vector2.ZERO,
  "escape_power":0.0,"escape_lane":Vector2.ZERO,"escape_turn":1.0,"escape_dive":.36+(index%3)*.13})


func _blade(parent: Node3D, normal: Vector3, root: Vector3, rays: PackedVector3Array,
            outer: Color, inner: Color) -> MeshInstance3D:
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for index in range(rays.size()-1):
  var edge := rays[index].lerp(rays[index+1],.50)
  for triangle: Array in [[root,rays[index],edge],[root,edge,rays[index+1]]]:
   for point: Vector3 in triangle:
    surface.set_normal(normal)
    surface.set_color(inner if point==root else (outer.darkened(.12) if point==edge else outer))
    surface.add_vertex(point)
 var membrane := MeshInstance3D.new()
 membrane.mesh = surface.commit()
 membrane.material_override = fin_material
 membrane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(membrane)
 return membrane


func crayfish_model(index: int = 0) -> Dictionary:
 var crawdad := _new_animal(CRAYFISH_ID,index)
 var olive := Color("#70644a")
 var clay := Color("#8c6244")
 var underside := Color("#94816a")
 var hinge := Color("#393d32")
 var teal := Color("#486e64")
 var orange := Color("#bc8153")
 var shell := Meshes.material(Meshes.SHELL)
 Meshes.loft(crawdad,[
  Vector4(-.170,.122,.004,.004),Vector4(-.150,.116,.022,.016),
  Vector4(-.119,.102,.043,.040),Vector4(-.078,.104,.067,.054),
  Vector4(-.020,.103,.077,.052),Vector4(.048,.099,.075,.044),
  Vector4(.080,.086,.059,.035)
 ],olive,underside,shell,24)
 Meshes.loft(crawdad,[
  Vector4(-.212,.119,.0015,.0017),Vector4(-.197,.121,.006,.005),
  Vector4(-.180,.123,.014,.009),Vector4(-.157,.130,.018,.013),
  Vector4(-.130,.134,.021,.015)
 ],olive.darkened(.13),olive,shell,12)
 var abdomen: Array[Node3D] = []
 var tail_base := crawdad
 for segment in 6:
  var band := _pivot(tail_base,Vector3(0,.082,.059) if segment==0 else Vector3(0,-.005,.025))
  band.name = "Abdomen%d" % (segment+1)
  abdomen.append(band)
  tail_base = band
  var width := .065-segment*.006
  var height := .034-segment*.003
  Meshes.loft(band,[
   Vector4(-.003,0,width*.93,height*.80),Vector4(.010,0,width,height),
   Vector4(.027,0,width*.90,height*.86)
  ],clay.darkened(.025*segment),underside,shell,16)
  _piece(band,hinge,Vector3.ZERO,Vector3(width*1.58,height*1.58,.021))
  for side: float in [-1.0,1.0]:
   _piece(band,hinge,Vector3(side*width*.57,height*.85,.016),Vector3(width*.35,.006,.017))
 var fan := _pivot(tail_base,Vector3(0,-.011,.015))
 fan.name = "TailFan"
 var lobes: Array[Node3D] = []
 for lobe in 5:
  var tail := _pivot(fan,Vector3((lobe-2)*.014,0.0,0.0))
  tail.rotation.y = (lobe-2)*.18
  Meshes.loft(tail,[
   Vector4(-.010,.002,.006,.006),Vector4(.016,.000,.014,.006),
   Vector4(.044,-.002,.013,.004),Vector4(.061,-.002,.006,.002)
  ],olive,underside,shell,10)
  lobes.append(tail)
 var legs: Array[Node3D] = []
 var claws: Array[Node3D] = []
 var jaws: Array[Node3D] = []
 var feelers: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  _link(crawdad,hinge,Vector3(side*.024,.130,-.131),Vector3(side*.038,.142,-.148),.010)
  _piece(crawdad,INK,Vector3(side*.039,.143,-.151),Vector3.ONE*.017)
  var antenna := _pivot(crawdad,Vector3(side*.018,.108,-.143))
  antenna.name = "AntennaLeft" if side<0. else "AntennaRight"
  _taper(antenna,[Vector3.ZERO,Vector3(side*.049,.014,-.048),Vector3(side*.094,.040,-.106),
   Vector3(side*.150,.042,-.168),Vector3(side*.166,.047,-.219)],[.006,.004,.003,.002,.0006],hinge,6)
  feelers.append(antenna)
  _taper(crawdad,[Vector3(side*.013,.102,-.149),Vector3(side*.035,.113,-.180),Vector3(side*.046,.118,-.206)],
   [.004,.002,.0006],clay,5)
  var arm := _pivot(crawdad,Vector3(side*.052,.085,-.085))
  var elbow := Vector3(side*.074,-.011,.014)
  var wrist := Vector3(side*.108,.004,-.088)
  _link(arm,clay,Vector3.ZERO,elbow,.041)
  _link(arm,olive,elbow,wrist,.036)
  var palm := _pivot(arm,wrist)
  palm.rotation.y = side*-.13
  Meshes.loft(palm,[
   Vector4(-.078,.002,.018,.012),Vector4(-.067,.005,.029,.022),
   Vector4(-.037,.006,.035,.022),Vector4(-.010,.005,.024,.017),
   Vector4(.011,.000,.013,.013)
  ],teal,teal.lightened(.14),shell,18)
  _taper(palm,[Vector3(side*.019,.003,-.061),Vector3(side*.039,.004,-.099),
   Vector3(side*.029,.002,-.142),Vector3(side*.016,.001,-.150)],[.016,.014,.008,.002],teal,10)
  var jaw := _pivot(palm,Vector3(-side*.019,.001,-.062))
  _taper(jaw,[Vector3.ZERO,Vector3(-side*.012,.004,-.033),Vector3(side*.002,.001,-.072)],
   [.014,.011,.002],teal.lightened(.08),10)
  _link(palm,orange,Vector3(side*.025,.003,-.141),Vector3(side*.016,.001,-.153),.006)
  _link(jaw,orange,Vector3(-side*.002,.002,-.065),Vector3(side*.002,.001,-.073),.005)
  for bump in 3:
   _piece(palm,Color("#a59c70"),Vector3(side*(.024-.003*bump),.012,-.075-.012*bump),Vector3.ONE*.005)
  claws.append(arm)
  jaws.append(jaw)
  for leg in 4:
   var z := -.034+.035*leg
   var hip := _pivot(crawdad,Vector3(side*.050,.077,z))
   var knee := Vector3(side*(.053+.004*leg),-.009,-.017+.010*leg)
   var heel := Vector3(side*(.080+.006*leg),-.053,.006+.007*leg)
   _link(hip,clay,Vector3.ZERO,knee,.022)
   _link(hip,hinge,knee,heel,.016)
   _link(hip,olive,heel,heel+Vector3(side*.014,-.018,-.013),.008)
   legs.append(hip)
 var rush := InsectSounds.new()
 rush.name = "TailStroke"
 rush.configure(CRAYFISH_RUSH,hash(crawdad.name))
 rush.volume_db = rush.full_volume
 fan.add_child(rush)
 return {"node":crawdad,"legs":legs,"claws":claws,"jaws":jaws,"feelers":feelers,
  "abdomen":abdomen,"fan":fan,"lobes":lobes,"rush":rush,"stride":0.0}

func _crawdad(index: int) -> void:
 var crayfish := crayfish_model(index)
 var homes := [Vector2(-19,7),Vector2(-14,12.9),Vector2(-22,-2.0),Vector2(7,18),Vector2(19,9)]
 crayfish.merge({"center":homes[index],"radii":Vector2(1.3,1.1),"rate":.18,"phase":index*1.74,
  "kind":"crawdad","guard":0.0,"flip":{},"next_flip":0.0})
 animals.append(crayfish)


func _wake_ribbons() -> ArrayMesh:
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for side: float in [-1.0,1.0]:
  for row in 8:
   for point: Vector2i in [Vector2i(row,0),Vector2i(row+1,0),Vector2i(row,1),
    Vector2i(row,1),Vector2i(row+1,0),Vector2i(row+1,1)]:
    var t := point.x/8.0
    surface.set_color(Color(.55,.72,.68,.27*sin(t*PI)))
    surface.add_vertex(Vector3(side*(.120+.32*t+.033*point.y),0,-.15+.96*t))
 return surface.commit()

func _bird_wake(bird: Node3D) -> MeshInstance3D:
 var wake := MeshInstance3D.new()
 wake.name = "Wake"
 wake.mesh = wake_mesh
 wake.material_override = wake_material
 wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 bird.add_child(wake)
 return wake

func _feeding_ripple(bird: Node3D) -> MeshInstance3D:
 var ring := MeshInstance3D.new()
 ring.name = "FeedingRipple"
 ring.mesh = forage_ring
 var tone := StandardMaterial3D.new()
 tone.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 tone.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 ring.material_override = tone
 ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 ring.top_level = true
 ring.hide()
 bird.add_child(ring)
 return ring

func _feeding_shoal(start: Vector2, depth: float, lean: float) -> Vector2:
 var bank: Vector2 = shoreline_at.call(start.angle()+lean)
 var across := bank-Vector2(position.x,position.z)
 var deep := .79
 var shallow := 1.08
 for sample in 11:
  var middle := (deep+shallow)*.5
  if _bed(across*middle)<-depth:
   deep = middle
  else:
   shallow = middle
 return across*deep

func _start_foraging(animal: Dictionary, start: Vector2, heading: Vector2) -> void:
 var depth := .72 if animal.goose else .60
 var bias: float = (animal.feed_index-1.0)*.065
 var patch: Vector2
 var deep_water: Vector2
 if animal.has("feeding_site"):
  patch = animal.feeding_site
  var bay_center := Landforms.BAY_CENTER-Vector2(position.x,position.z)
  deep_water = patch.direction_to(bay_center)
 else:
  patch = _feeding_shoal(start,depth,bias)
  deep_water = -patch.normalized()
 var side := Vector2(-deep_water.y,deep_water.x)
 if heading.dot(side)<0.0:
  side = -side
 var distance := start.distance_to(patch)
 var face := side.lerp(deep_water,.24).normalized()
 # Keep the last control point inside the shoal while turning along the bank.
 var entrance := patch-side*.94+deep_water*.28
 animal.foraging = {"started":elapsed,"from":start,"out":start+heading.normalized()*minf(distance*.17,2.3),
  "entrance":entrance,"patch":patch,"face":face,"previous":start,
  "travel":clampf(distance/1.58,2.0,15.0),"leave_at":INF}

func _forage_home(animal: Dictionary, nominal: Vector2, heading: Vector2, retreat: Vector2, delta: float) -> Vector2:
 var perturbed := retreat.length_squared()>.01
 var plan: Dictionary = animal.foraging
 animal.feed_target = 0.0
 animal.feed_heading = Vector2.ZERO
 if plan.is_empty():
  if delta<=0.0 or elapsed<animal.next_feed or perturbed or animal.offset.length_squared()>.12:
   return nominal
  var node: Node3D = animal.node
  _start_foraging(animal,Vector2(node.position.x,node.position.z)-animal.offset,heading)
  plan = animal.foraging
 var age: float = elapsed-plan.started
 var feeding_age: float = age-plan.travel
 if delta>0.0 and not is_finite(plan.leave_at) and (perturbed or feeding_age>=FORAGE_BOUT):
  plan.leave_at = elapsed
  plan.leave_from = plan.previous
  plan.return_time = clampf(plan.leave_from.distance_to(nominal)/1.66,1.65,14.0)
 var point: Vector2
 if is_finite(plan.leave_at):
  var leave: float = (elapsed-plan.leave_at)/plan.return_time
  point = plan.leave_from.lerp(nominal,smoothstep(0.0,1.0,leave))
  if leave>=1.0:
   animal.foraging = {}
   animal.next_feed = elapsed+19.0+float(animal.feed_index)*4.0
 elif feeding_age<0.0:
  var from: Vector2 = plan.from
  var t := smoothstep(0.0,1.0,age/float(plan.travel))
  point = from.bezier_interpolate(plan.out,plan.entrance,plan.patch,t)
  animal.feed_heading = from.bezier_derivative(plan.out,plan.entrance,plan.patch,t)
 else:
  point = plan.patch
  animal.feed_heading = plan.face
  var beat := fposmod(feeding_age,FORAGE_BOUT/2.0)
  animal.feed_target = smoothstep(.16,.71,beat)*(1.0-smoothstep(1.37,1.92,beat))
 if delta>0.0 and (is_finite(plan.leave_at) or animal.feed_heading.is_zero_approx()):
  animal.feed_heading = point-plan.previous
 plan.previous = point
 return point

func _pose_waterfowl(animal: Dictionary, node: Node3D, y: float, beat: float, alert: float, delta: float, speed: float) -> void:
 var goal: float = animal.feed_target
 var feed: float = move_toward(animal.feeding,goal,delta*(5.6 if goal<animal.feeding else 3.7))
 animal.feeding = feed
 var goose: bool = animal.goose
 var plan: Dictionary = animal.foraging
 var stationary: bool = not plan.is_empty() and not is_finite(plan.leave_at) and elapsed>=plan.started+plan.travel
 var body_tilt := (.36 if goose else 1.13)*feed
 var nod := .047*sin(beat*3.65)+.034*sin(beat*.91)
 var reach := (.94 if goose else .105)*feed
 var watch: float = animal.watch*(1.0-feed)
 animal.hull.rotation.x = -body_tilt+.022*sin(beat*2.5)*(1.0-feed)
 animal.neck.position.y = .134+(.046 if goose else .031)*watch
 animal.neck.rotation.x = nod*(1.0-feed)-reach+.19*watch
 animal.neck.rotation.y = .105*sin(beat*1.19)*(1.0-feed)+.034*sin(beat*12.6)*feed
 animal.tail.rotation.x = .13*feed
 animal.wake.position.y = (.012-y)/node.scale.y
 var wake := move_toward(animal.wake_factor,.52 if stationary else 1.0,delta*2.4)
 animal.wake_factor = wake
 animal.wake.scale.x = wake+.24*alert
 animal.wake.scale.z = wake+.085*sin(beat*3.7)+.72*alert
 for side in 2:
  var foot: Node3D = animal.feet[side]
  foot.position.z = .039-.083*feed
  foot.rotation.x = (.46+.19*feed+.16*alert)*sin(beat*(6.5+1.2*feed)+side*PI)-.28*feed
 if animal.get("model")!=null:
  Models.pose(animal.model,-.050*sin(beat*3.65)*(1.0-feed),.065*sin(beat*1.19)*(1.0-feed))
  var stroke: Models.WaterfowlStroke = animal.stroke
  var effort := smoothstep(.01,.65,speed)
  stroke.surface_step(delta,effort,alert>.2,feed)
  var forward := -node.global_basis.z
  stroke.sample(delta,stroke.surface_phase,effort,0.,true,0.,feed,atan2(forward.x,forward.z))
  WaterfowlFeeding.apply_reach(animal.model,animal.feed_fit,feed)
 var preening: MallardPreening = animal.get("preening")
 if preening and delta>0.:
  var calm := alert<.08 and watch<.18 and feed<.015 and plan.is_empty()
  preening.advance_idle(delta,calm,speed<.85 and animal.next_feed-elapsed>MallardPreening.DURATION)
  animal.head.rotation = Vector3.ZERO
  preening.sample(delta,preening.idle_age,animal.neck,animal.head)
 var warning: GooseWarning = animal.get("warning")
 if warning and delta>0.:
  var source: Vector2 = animal.signal_origin
  var threat := node.to_local(to_global(Vector3(source.x,node.position.y,source.y)))
  var witnessed: bool = animal.nearby_frog.length_squared()>.49
  warning.observe(delta,feed<.045 and node.is_visible_in_tree(),threat if witnessed else Vector3.INF)
  var aim := atan2(threat.x,-threat.z)
  animal.head.rotation = Vector3.ZERO
  warning.sample(delta,warning.age,aim,animal.neck,animal.head)

func _update_feed_ripple(animal: Dictionary, delta: float) -> void:
 var ring: MeshInstance3D = animal.ring
 var tip := to_local(animal.bill.global_position)
 if animal.get("model")!=null and animal.feeding>.10:
  tip = to_local(WaterfowlFeeding.bill_at(animal.model,animal.feed_fit,animal.feeding))
 var underwater := tip.y<0.0
 var point := Vector2(tip.x,tip.z)
 if delta>0.0 and underwater and not animal.wet_bill and animal.feeding>.10 and _bed(point)<-.045:
  ring.global_position = to_global(Vector3(tip.x,.009,tip.z))
  animal.ring_at = elapsed
 animal.wet_bill = underwater
 var life := clampf((elapsed-animal.ring_at)/.79,0.0,1.0)
 ring.visible = life<1.0
 if ring.visible:
  ring.scale = Vector3(lerpf(.60,3.3,life),.25,lerpf(.60,3.3,life))
  ring.material_override.albedo_color = Color(.58,.73,.70,.37*(1.0-life))


func track_frogs(positions: PackedVector3Array) -> void:
 frog_positions.clear()
 var bay_center := Landforms.BAY_CENTER-Vector2(position.x,position.z)
 for frog in positions:
  var point := to_local(frog)
  var horizontal := Vector2(point.x,point.z)
  var within_bay := not bay_feeding_sites.is_empty() and horizontal.distance_squared_to(bay_center)<35.0*35.0
  if (horizontal.length_squared()<38.0*38.0 or within_bay) and point.y>-8.0 and point.y<4.0:
   frog_positions.append(point)


func _avoid_frog(point: Vector3, radius: float) -> Vector2:
 var frog := nearest_frog(point,frog_positions,radius)
 if not frog.is_finite():
  return Vector2.ZERO
 var gap := point-frog
 var away := Vector2(gap.x,gap.z)
 var direction := Vector2.RIGHT if away.is_zero_approx() else away.normalized()
 return direction*(1.0-smoothstep(radius*.14,radius,gap.length()))


func _signal_fish_schools(delta: float) -> void:
 if delta<=0.0 or frog_positions.is_empty():
  return
 var leaders: Array[Dictionary] = []
 leaders.resize(school_ready_at.size())
 leaders.fill({})
 var sightings: Array[Dictionary] = []
 for animal in animals:
  if animal.kind!="fish" or _fish_recovering(animal):
   continue
  var at: Vector3 = animal.node.position
  var threat := nearest_frog(at,frog_positions,SCHOOL_NOTICE)
  if not threat.is_finite():
   continue
  var power := 1.0-smoothstep(SCHOOL_NOTICE*.14,SCHOOL_NOTICE,at.distance_to(threat))
  if power<.29:
   continue
  var school: int = animal.school
  var sighting := {"fish":animal,"at":at,"threat":threat,"power":power}
  sightings.append(sighting)
  if leaders[school].is_empty() or power>leaders[school].power:
   leaders[school] = sighting
 for sighting in sightings:
  var school: int = sighting.fish.school
  var leader: Dictionary = leaders[school]
  _start_fish_escape(sighting.fish,sighting.threat,leader.at,sighting.power,0.0)
 for school in leaders.size():
  var leader := leaders[school]
  if leader.is_empty() or elapsed<school_ready_at[school]:
   continue
  school_ready_at[school] = elapsed+FISH_ESCAPE_INTERVAL
  for animal in animals:
   if animal.kind!="fish" or animal.school!=school or _fish_recovering(animal):
    continue
   var position: Vector3 = animal.node.position
   var distance: float = position.distance_to(leader.at)
   if distance<=SCHOOL_WAVE_REACH:
    var power := float(leader.power)*lerpf(.90,.61,distance/SCHOOL_WAVE_REACH)
    var delay := .060+distance*.087
    _start_fish_escape(animal,leader.threat,leader.at,power,delay)

func _fish_recovering(fish: Dictionary) -> bool:
 var age: float = elapsed-fish.escape_at
 return age>=0.0 and age<FISH_ESCAPE_INTERVAL

func _start_fish_escape(fish: Dictionary, threat: Vector3, first: Vector3, power: float, delay: float) -> void:
 var node: Node3D = fish.node
 var offset := node.position-threat
 var away := Vector2(offset.x,offset.z).normalized()
 if away.is_zero_approx():
  var nose := -node.basis.z
  away = Vector2(nose.x,nose.z).normalized()
 var side := Vector2(-away.y,away.x)
 var step := node.position-first
 var lane := clampf(Vector2(step.x,step.z).dot(side)*.54,-.78,.78)
 fish.escape_at = elapsed+delay
 fish.escape_heading = away
 fish.escape_power = power
 fish.escape_lane = side*lane
 fish.escape_turn = 1.0 if angle_difference(node.rotation.y,_yaw(away))>=0.0 else -1.0

func _fish_escape_motion(fish: Dictionary) -> Vector3:
 var age: float = elapsed-fish.escape_at
 if age<0.0 or age>=FISH_ESCAPE_INTERVAL:
  return Vector3.ZERO
 var dart := smoothstep(.07,.38,age)*(1.0-smoothstep(.74,1.90,age))
 var fan := smoothstep(.16,.61,age)*(1.0-smoothstep(.93,2.05,age))
 var path: Vector2 = fish.escape_heading*2.86*dart+fish.escape_lane*fan
 return Vector3(path.x,-fish.escape_dive*fan,path.y)*float(fish.escape_power)

func _fish_arc(socket: float, bend: float) -> Transform3D:
 if absf(bend)<=.001:
  return Transform3D(Basis.IDENTITY,Vector3(0,0,socket))
 var radius := .30/bend
 var turn := (socket+.06)/radius
 return Transform3D(Basis(Vector3.UP,turn),Vector3(radius*(1.0-cos(turn)),0,-.06+radius*sin(turn)))

func _pose_lake_fish(fish: Dictionary, node: Node3D, beat: float, alert: float,
 desired_y: float, yaw: float, delta: float) -> float:
 var age: float = elapsed-fish.escape_at
 var coil := smoothstep(.0,.047,age)*(1.0-smoothstep(.060,.115,age))
 var push := smoothstep(.078,.144,age)*(1.0-smoothstep(.164,.244,age))
 var flick := sin(beat*10.8)
 var kick: float = fish.escape_turn*fish.escape_power*(1.26*coil-.83*push)
 var bend := (.16+.14*alert)*flick+kick
 fish.coat.set_shader_parameter("fish_bend",bend)
 for fin in fish.fins:
  var arc := _fish_arc(fin.anchor,bend)
  arc.origin -= arc.basis*Vector3(0,0,fin.anchor)
  fin.mesh.transform = arc
 var tail := _fish_arc(fish.tail_socket,bend)
 var sweep := (.25+.23*alert)*sin(beat*10.8-.69)-.20*kick
 tail.basis = tail.basis*Basis(Vector3.UP,sweep)
 fish.tail.transform = tail
 for side in 2:
  fish.paddle[side].rotation.y = .21*sin(beat*6.2+side*1.7)-.16*coil
 if delta>0.0:
  var pitch := clampf((desired_y-node.position.y)*.46/delta,-.43,.31)
  node.rotation.x = lerpf(node.rotation.x,pitch,1.0-exp(-delta*7.1))
  node.rotation.z = lerpf(node.rotation.z,-bend*.17,1.0-exp(-delta*9.0))
 else:
  node.rotation.x = 0.0
  node.rotation.z = 0.0
 var turn := smoothstep(.015,.18,age)*(1.0-smoothstep(.29,.56,age))
 return lerp_angle(yaw,_yaw(fish.escape_heading),turn*.91)+.035*flick

func _waterfowl_reactions(delta: float) -> void:
 var birds: Array[Dictionary] = []
 # Read every bird's position before any of them move.
 for bird in animals:
  if bird.kind!="bird":
   continue
  birds.append(bird)
  bird.nearby_frog = _avoid_frog(bird.node.position,WATERFOWL_NOTICE)
  if delta>0.0 and bird.nearby_frog.length_squared()>ALARM_THRESHOLD*ALARM_THRESHOLD:
   if elapsed>=bird.alarm_until:
    bird.alarm_from = elapsed
    bird.signal = Vector2.ZERO
   bird.alarm_until = elapsed+.58
   var direction: Vector2 = bird.nearby_frog.normalized()
   var peak := maxf(bird.nearby_frog.length(),bird.signal.length()*exp(-delta*1.42))
   bird.signal = direction*peak
   var source := nearest_frog(bird.node.position,frog_positions,WATERFOWL_NOTICE)
   bird.signal_origin = Vector2(source.x,source.z)
 for index in birds.size():
  var bird := birds[index]
  var at: Vector3 = bird.node.position
  var awareness := 4.2 if bird.goose else 3.65
  var gap := 1.22 if bird.goose else .89
  var cue := Vector2.ZERO
  var room := Vector2.ZERO
  for neighbor_index in birds.size():
   if neighbor_index==index:
    continue
   var peer := birds[neighbor_index]
   var difference: Vector3 = at-peer.node.position
   var apart := Vector2(difference.x,difference.z)
   var distance := apart.length()
   if distance<gap:
    var away := apart/distance if distance>.001 else (Vector2.LEFT if index<neighbor_index else Vector2.RIGHT)
    room += away*(1.0-smoothstep(0.0,gap,distance))
   if peer.goose==bird.goose and distance<awareness and elapsed<peer.alarm_until:
    var delay := .12+distance*.069+float(bird.feed_index)*.018
    if elapsed-peer.alarm_from>=delay:
     var strength := lerpf(.83,.49,smoothstep(0.0,awareness,distance))
     var away := (Vector2(at.x,at.z)-Vector2(peer.signal_origin)).normalized()
     var source_heading: Vector2 = peer.signal.normalized()
     var inherited := away.lerp(source_heading,.36*maxf(0.0,away.dot(source_heading))).normalized()
     inherited *= peer.signal.length()*strength
     if inherited.length_squared()>cue.length_squared():
      cue = inherited
  if delta>0.0:
   if not cue.is_zero_approx():
    var strength := cue.length()
    if elapsed<bird.heard_until:
     strength = maxf(strength,bird.heard.length()-delta*.18)
    bird.heard = cue.normalized()*strength
    bird.heard_until = elapsed+.71
   bird.spacing = bird.spacing.lerp(room.limit_length(1.0)*.54,1.0-exp(-delta*4.4))
  var social: Vector2 = bird.heard if elapsed<bird.heard_until else Vector2.ZERO
  var direct: Vector2 = bird.nearby_frog
  var retreat := direct
  # A bird that sees the frog keeps an escape heading it can verify itself.
  if direct.is_zero_approx():
   retreat = social
  elif social.length_squared()>direct.length_squared() and direct.dot(social)>.0:
   retreat = direct.normalized().lerp(social.normalized(),.34).normalized()*social.length()
  bird.retreat = retreat
  var alert := smoothstep(.05,.57,retreat.length())
  bird.watch = move_toward(bird.watch,alert,delta*(3.2 if alert>bird.watch else 1.2))


func _stay_in_water(home: Vector2, offset: Vector2, bed_limit: float) -> Vector2:
 if offset.is_zero_approx() or _bed(home+offset)<bed_limit:
  return offset
 # Shorten a retreat before it crosses the shallow shelf or reaches dry land.
 var wet := 0.0
 var dry := 1.0
 for step in 6:
  var middle := (wet+dry)*.5
  if _bed(home+offset*middle)<bed_limit:
   wet = middle
  else:
   dry = middle
 return offset*wet

func _crayfish_wet_path(origin: Vector2, path: Vector2) -> Vector2:
 # Stop at the first shallow part of the path even if the endpoint is wet.
 var wet := 0.0
 for step in range(1,13):
  var fraction := step/12.0
  if _bed(origin+path*fraction)>=CRAYFISH_FLIP_BED:
   return path*wet
  wet = fraction
 return path

func _begin_crayfish_flip(animal: Dictionary, node: Node3D, observer: Vector3) -> void:
 var origin := Vector2(node.position.x,node.position.z)
 var away := origin-Vector2(observer.x,observer.z)
 if away.is_zero_approx():
  away = Vector2(node.basis.z.x,node.basis.z.z)
 away = away.normalized()
 var path := Vector2.ZERO
 if _bed(origin)<CRAYFISH_FLIP_BED:
  path = _crayfish_wet_path(origin,away*CRAYFISH_FLIP_RANGE)
  if path.length_squared()<.64:
   for bank: float in [-.89,.89]:
    var alternate := _crayfish_wet_path(origin,away.rotated(bank)*CRAYFISH_FLIP_RANGE)
    if alternate.length_squared()>path.length_squared():
     path = alternate
 if path.length_squared()<.16:
  animal.next_flip = elapsed+.39
  return
 var landing := origin+path
 animal.flip = {"at":elapsed,"from":origin,"path":path,"start_y":node.position.y,
  "end_y":_bed(landing)+.015,"initial_yaw":node.rotation.y,"backward_yaw":_yaw(-path)}
 animal.next_flip = elapsed+2.64

func _step_crayfish(animal: Dictionary, node: Node3D, home: Vector2, heading: Vector2, delta: float) -> void:
 var response: Dictionary = RESPONSE.crawdad
 var retreat := _avoid_frog(node.position,response.notice)
 animal.guard = move_toward(animal.guard,smoothstep(.035,.46,retreat.length()),delta*5.0)
 if delta>0.0 and animal.flip.is_empty() and elapsed>=animal.next_flip:
  var frog := nearest_frog(node.position,frog_positions,CRAYFISH_FLIP_RADIUS)
  if frog.is_finite():
   _begin_crayfish_flip(animal,node,frog)
 if not animal.flip.is_empty():
  _swim_crayfish_backward(animal,node,home)
  return
 var last: Vector2 = animal.offset
 var settle := .57 if retreat.length_squared()<.004 else 3.8
 var offset := _stay_in_water(home,last.lerp(retreat*response.retreat,1.0-exp(-delta*settle)),response.bed_limit)
 var point := home+offset
 animal.offset = offset
 if not retreat.is_zero_approx():
  heading = -retreat
 elif delta>0.0 and not offset.is_zero_approx():
  var movement := point-Vector2(node.position.x,node.position.z)
  if movement.length_squared()>.000001:
   heading = movement
 var yaw := _yaw(heading)
 var travel := point.distance_to(Vector2(node.position.x,node.position.z)) if delta>0. else 0.
 node.position = Vector3(point.x,_bed(point)+.015,point.y)
 node.rotation = Vector3(0,lerp_angle(node.rotation.y,yaw,1.0-exp(-delta*8.2)) if delta>0.0 else yaw,0)
 animal.stride = fposmod(float(animal.stride)+travel*38.,TAU)
 var effort := smoothstep(.012,.20,travel/maxf(delta,.001))
 pose_crayfish(animal,elapsed+float(animal.phase),effort,float(animal.guard),0.,0.)

func _swim_crayfish_backward(animal: Dictionary, node: Node3D, home: Vector2) -> void:
 var flip: Dictionary = animal.flip
 var age: float = elapsed-flip.at
 if not flip.get("sounded",false) and age>=CRAYFISH_STROKE_AT:
  flip.sounded = true
  animal.rush.play()
 var power := smoothstep(.12,.43,age)
 var glide := smoothstep(.31,CRAYFISH_FLIP_TIME,age)
 var point: Vector2 = flip.from+flip.path*(.78*power+.22*glide)
 var ground := _bed(point)+.015
 var rise := smoothstep(.105,.38,age)*(1.0-smoothstep(.51,CRAYFISH_FLIP_TIME,age))
 var y := lerpf(flip.start_y,flip.end_y,power*.72+glide*.28)+.26*rise
 y = clampf(y,ground,-.19)
 var yaw := lerp_angle(flip.initial_yaw,flip.backward_yaw,smoothstep(.0,.21,age))
 var pose := crayfish_escape_pose(age)
 var brace := 1.0-smoothstep(.07,.25,age)
 node.position = Vector3(point.x,y,point.y)
 node.rotation = Vector3(pose.z,yaw,0.0)
 animal.offset = point-home
 pose_crayfish(animal,elapsed+float(animal.phase),0.,maxf(float(animal.guard)*.57,brace),pose.x,pose.y)
 if age>=CRAYFISH_FLIP_TIME:
  animal.flip = {}

# Curl amount, leg tuck, and body pitch through the tail stroke and subsequent glide.
static func crayfish_escape_pose(age: float) -> Vector3:
 var curl := smoothstep(.105,.248,age)*(1.-smoothstep(.30,.55,age))
 var tuck := smoothstep(.085,.22,age)*(1.-smoothstep(.63,.95,age))
 var pitch := .32*curl-.13*smoothstep(.42,.63,age)*(1.-smoothstep(.68,.93,age))
 return Vector3(curl,tuck,pitch)

static func pose_crayfish(animal: Dictionary, beat: float, walk: float, guard: float, curl: float, feet_up: float) -> void:
 for index: int in range(animal.abdomen.size()):
  var joint: Node3D = animal.abdomen[index]
  joint.rotation.x = (.013*sin(beat*4.8-index*.56))*(1.0-feet_up)+lerpf(.40,.48,index/5.0)*curl
 animal.fan.rotation.x = .22*curl
 for index: int in range(animal.lobes.size()):
  animal.lobes[index].rotation.y = (index-2)*(.18-.081*curl)
 for index: int in range(animal.legs.size()):
  # Alternating groups stagger the recovery of neighboring legs along the bed.
  var stride := float(animal.stride)+(index+int(index>=4))*PI+float(index%4)*.24
  var side := -1.0 if index<4 else 1.0
  animal.legs[index].rotation.y = .24*sin(stride)*walk-side*.37*feet_up
  animal.legs[index].rotation.z = side*(.17*maxf(0.0,cos(stride))*walk+.33*feet_up)
 for side in 2:
  var outward := 1.0 if side==0 else -1.0
  animal.claws[side].rotation.x = .66*guard*(1.0-feet_up)-.21*feet_up
  animal.claws[side].rotation.y = .14*sin(beat*2.7+side*1.6)*(1.0-feet_up)+outward*(.34*guard-.18*feet_up)
  # The movable fingers open outward from their inner hinge, then close toward the fixed tips.
  var pinch := .02+.09*smoothstep(-.3,.8,sin(beat*1.7+side))-.27*guard
  animal.jaws[side].rotation.y = outward*lerpf(pinch,.29,feet_up)
  animal.feelers[side].rotation.y = (.19*sin(beat*3.3+side*1.8)+outward*.15*guard)*(1.-feet_up)-outward*.26*feet_up
  animal.feelers[side].rotation.x = (.08*cos(beat*2.5+side*1.1)+.18*guard)*(1.-feet_up)-.14*feet_up


func _process(delta: float) -> void:
 elapsed += delta
 _signal_fish_schools(delta)
 _waterfowl_reactions(delta)
 for animal in animals:
  var node: Node3D = animal.node
  var radius: Vector2 = animal.radii
  var t: float = elapsed*animal.rate+animal.phase
  var among_coontail: bool = animal.get("coontail_patrol",false)
  if among_coontail:t += .62*sin(t)
  var home: Vector2 = animal.center+Vector2(cos(t),sin(t))*radius
  var heading := Vector2(-sin(t)*radius.x,cos(t)*radius.y)*signf(animal.rate)
  if animal.kind=="crawdad":
   _step_crayfish(animal,node,home,heading,delta)
   continue
  var response: Dictionary = RESPONSE[animal.kind]
  var retreat: Vector2
  var escape := Vector3.ZERO
  match animal.kind:
   "bird":
    retreat = animal.retreat
   "fish":
    escape = _fish_escape_motion(animal)
    retreat = Vector2(escape.x,escape.z)/float(response.retreat)
  if animal.kind=="bird":
   home = _forage_home(animal,home,heading,retreat,delta)
   if not animal.feed_heading.is_zero_approx():
    heading = animal.feed_heading
  var settle_rate := .57 if retreat.length_squared()<.004 else 3.8
  var offset: Vector2 = animal.offset
  offset = _stay_in_water(home,offset.lerp(retreat*response.retreat,1.0-exp(-delta*settle_rate)),response.bed_limit)
  animal.offset = offset
  var alert: float = offset.length()/response.retreat
  var point := home+offset
  var side_step: bool = animal.kind=="bird" and not animal.spacing.is_zero_approx()
  if side_step:
   point = home+_stay_in_water(home,offset+animal.spacing,response.bed_limit)
  if animal.kind=="bird" and not animal.goose and delta>0.0:
   var pace := WaterfowlFeeding.deep_dip_swim_pace(animal.feeding)
   var current := Vector2(node.position.x,node.position.z)
   # A deferred retreat may lead the duck's position while it lifts its bill.
   # Limit the catch-up so the first upright stroke stays continuous.
   point = current.move_toward(point,delta*2.55*pace)
   if pace<1.0:
    var forward := -node.basis.z
    heading = Vector2(forward.x,forward.z)
  if delta>0.0 and (alert>.02 or not retreat.is_zero_approx() or side_step):
   var displacement := point-Vector2(node.position.x,node.position.z)
   if displacement.length_squared()>.000001:
    heading = displacement
  animal.extra_beat += delta*alert*(1.56 if animal.kind=="fish" else .92)
  var beat: float = elapsed+animal.phase*3.3+animal.extra_beat
  var y := .015+.020*sin(beat*2.4)
  var yaw := _yaw(heading)
  match animal.kind:
   "bird":
    var planar_speed := point.distance_to(Vector2(node.position.x,node.position.z))/delta if delta>0.0 else 0.
    _pose_waterfowl(animal,node,y,beat,alert,delta,planar_speed)
    var warning: GooseWarning = animal.get("warning")
    if warning and warning.active():
     var toward: Vector2 = animal.signal_origin-point
     yaw = lerp_angle(yaw,_yaw(toward),smoothstep(.12,.59,warning.pose.x))
   "fish":
    y = clampf(-animal.depth+.20*sin(t*4.0)+escape.y,_bed(point)+.22,-.22)
    if among_coontail:
     var at := point+Vector2(position.x,position.z)
     var floor_pose: Transform3D = wildlife_habitats.terrain_at.call(at)
     var level: float = wildlife_habitats.water_at.call(at)
     # Ease down to inspect small prey along the stems at the slow end of the loop.
     var forage := smoothstep(.60,.99,-cos(t))
     y = clampf(level-animal.depth+.075*sin(t*3.0)-.18*forage+escape.y,floor_pose.origin.y+.19,level-.22)
    yaw = _pose_lake_fish(animal,node,beat,alert,y,yaw,delta)
  node.position = Vector3(point.x,y,point.y)
  node.rotation.y = lerp_angle(node.rotation.y,yaw,1.0-exp(-delta*8.2)) if delta>0.0 else yaw
  if animal.kind=="bird":
   _update_feed_ripple(animal,delta)
 if not loon.is_empty():
  _swim_loon()
 _respect_habitats()


func _bed(point: Vector2) -> float:
 return ground_at.call(point.x+position.x,point.y+position.z)
