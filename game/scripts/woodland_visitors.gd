extends "res://scripts/woodland_animal_rig.gd"

const Models := preload("res://scripts/woodland_downloaded_model.gd")
const Sprites = preload("res://scripts/woodland_insect_sprites.gd")
const Strider := preload("res://scripts/woodland_water_strider.gd")
const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
const Creek = preload("res://scripts/woodland_creek.gd")
const SWALLOWTAIL_HOMES := [Vector2(3.45,1.27),Vector2(-2.48,3.12),Vector2(.88,-2.95),Vector2(38.4,-14.8)]
const SALAMANDER_HOMES := [Vector2(-3.41,3.75),Vector2(3.13,-2.25),Vector2(28.4,-14.9)]
const STRIDER_HOMES := [Vector2(-1.59,.63),Vector2(-.98,1.19),Vector2(.39,1.12),
 Vector2(1.59,-.97),Vector2(.45,-1.33),Vector2(-1.06,-1.05)]
const HERON_PASS := 10.8
const HERON_WADE_START := .25
const HERON_WADE_END := 4.65
const HERON_STEPS := 6
const HERON_THIGH := .266
const HERON_SHIN := .337
const HERON_BILL_TIP := Vector3(0,-.026,-.303)
const HERON_FLUSH_RADIUS := .74
const HERON_LANDING_RADIUS := 1.68
const HERON_LIFTOFF := 1.60
const HERON_LAP := 5.75
const HERON_APPROACH := 1.78
const HERON_FLIGHT_HEIGHT := 2.65
const HERON_INLAND_STRETCH := 4.10
const HERON_BANK_STRETCH := 3.20
const HERON_OFFSHORE_ENTRY := 5.55
const STRIDER_HOP := Strider.HOP_TIME
const STRIDER_REST := .59
const STRIDER_REJOIN := 1.20
const SALAMANDER_DASH := .51
const SALAMANDER_REJOIN := 1.30
const MUSKRAT_RECOVERY := 2.75
const MUSKRAT_DIVE_TRAVEL := 1.25

var terrain_at: Callable
var shoreline_at: Callable
var dry_at: Callable
var water_at: Callable
var strider_ripple_at: Callable
var lake_center: Vector2
var frog_positions := PackedVector3Array()
var herons: Array[Dictionary] = []
var muskrats: Array[Dictionary] = []
var swallowtails: Array[Dictionary] = []
var salamanders: Array[Dictionary] = []
var striders: Array[Dictionary] = []
var seconds := 0.0
var habitat_sites := {}

func _ready() -> void:
 for angle in [2.79,.70]:
  _heron(angle)
 for angle in [2.50,1.22]:
  _muskrat(angle)
 if habitat_sites.has(&"bay_muskrat"):
  _muskrat(0.0)
  muskrats.back().bay_home = habitat_sites[&"bay_muskrat"].center
 for home in SALAMANDER_HOMES:
  _salamander(home)
 var wing := Sprites.swallowtail_wing()
 for home in SWALLOWTAIL_HOMES:
  _swallowtail(home,wing)
 for key in [&"ridge_tiger_lower",&"ridge_tiger_upper"]:
  if habitat_sites.has(key):
   _swallowtail(habitat_sites[key].center,Sprites.swallowtail_wing(true),true)
 for home in STRIDER_HOMES:
  _strider(home,.18)
 for angle: float in [2.82,-2.66]:
  _strider(_lake_point(angle,.87),.38)
 # Shallow pockets along the sides of the runs between the ledges.
 for reach in [Vector2(23.8,.48),Vector2(31.35,-.48)]:
  var home := Vector2(reach.x,Creek.center(reach.x)+Creek.width(reach.x)*reach.y)
  _strider(home,.17)
 for key in [&"bay_strider_west",&"bay_strider_south",&"creek_strider_pool",
  &"maple_swamp_strider",&"bog_strider",&"gorge_strider",&"mountain_cove_strider_inlet",
  &"mountain_cove_strider_shelf"]:
  if habitat_sites.has(key):
   var site: Dictionary = habitat_sites[key]
   _strider(site.center,float(site.radius)*.81)
 _process(0.0)

func _heron(angle: float) -> void:
 var actor := heron_model(herons.size())
 var bird: Node3D = actor.node
 var route := PackedVector2Array()
 for index in range(HERON_STEPS+1):
  route.append(_wading_point(angle+lerpf(-.034,.034,index/float(HERON_STEPS))))
 var ring := TorusMesh.new()
 ring.inner_radius = .048
 ring.outer_radius = .062
 ring.rings = 24
 ring.ring_segments = 5
 var ripple := MeshInstance3D.new()
 ripple.name = "%sStrikeRipple" % bird.name
 ripple.mesh = ring
 ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var water := StandardMaterial3D.new()
 water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 water.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 ripple.material_override = water
 ripple.hide()
 add_child(ripple)
 actor.merge({"route":route,"flight":{},"flight_cooldown":0.0,
  "phase":herons.size()*4.3,"paused_for":0.0,"watch_until":-INF,"alert":0.0,"look_yaw":0.0,
  "skipped_pass":-1,"ripple":ripple,"ripple_at":-INF})
 herons.append(actor)

func heron_model(index: int = 0) -> Dictionary:
 var bird := _new_animal("GreatBlueHeron",index)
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
 var legs: Array[Dictionary] = []
 var wings: Array[Dictionary] = []
 for side: float in [-1.0,1.0]:
  _piece(chest,Color("#526b80"),Vector3(side*.075,.105,.042),Vector3(.14,.19,.42)).rotation.z = side*.10
  wings.append(_heron_wing(chest,side))
  var hip := Vector3(side*.072,.55,.025)
  var joint := hip-Vector3.UP*HERON_THIGH
  var sole := _pivot(bird,Vector3(side*.072,.014,.025))
  var upper := _link(bird,dark,hip,joint,.035)
  var lower := _link(bird,Color("#585647"),joint,sole.position,.026)
  var toes: Array[MeshInstance3D] = []
  for toe in [-1,0,1]:
   toes.append(_link(sole,dark,Vector3.ZERO,Vector3(toe*.035,-.009,-.077),.011))
  _link(sole,dark,Vector3.ZERO,Vector3(0,-.007,.043),.012)
  legs.append({"hip":hip,"upper":upper,"lower":lower,"sole":sole,"toes":toes})
 var neck := _pivot(chest,Vector3(0,.13,-.146))
 var neck_mesh := _heron_neck(neck)
 var head := _pivot(neck,Vector3(0,.390,-.205))
 _piece(head,Color("#d1cec2"),Vector3.ZERO,Vector3(.104,.108,.196))
 _piece(head,dark,Vector3(0,.033,.007),Vector3(.101,.046,.149))
 _link(head,dark,Vector3(0,.047,.058),Vector3(0,.018,.152),.021)
 _taper(head,[Vector3(0,-.016,-.061),Vector3(0,-.017,-.156),Vector3(0,-.026,-.303)],
  [.035,.020,.0014],bill,6)
 var jaw := _pivot(head,Vector3(0,-.030,-.070))
 _taper(jaw,[Vector3.ZERO,Vector3(0,-.007,-.078),Vector3(0,.003,-.230)],
  [.022,.015,.0012],Color("#9b7c46"),6)
 for side: float in [-1.0,1.0]:
  _piece(head,Color("#d7b46b"),Vector3(side*.046,.013,-.050),Vector3.ONE*.022)
  _piece(head,dark,Vector3(side*.054,.014,-.052),Vector3.ONE*.011)
 return {"node":bird,"chest":chest,"neck":neck,"neck_mesh":neck_mesh,"head":head,"jaw":jaw,
  "legs":legs,"wings":wings}

func _heron_neck(neck: Node3D) -> MeshInstance3D:
 # A smooth S profile in the sagittal plane, with a vertical first segment to fix the tube frame.
 var profile := PackedVector3Array([Vector3(0,-.025,.016),Vector3(0,.032,-.015),
  Vector3(0,.091,-.085),Vector3(0,.136,-.113),Vector3(0,.188,-.100),
  Vector3(0,.231,-.076),Vector3(0,.283,-.072),Vector3(0,.337,-.107),Vector3(0,.391,-.207)])
 var widths := PackedFloat32Array([.078,.073,.064,.052,.044,.038,.037,.039,.045])
 var path := PackedVector3Array()
 var radii := PackedFloat32Array()
 for row in profile.size()-1:
  for sample in 4:
   var blend := sample*.25
   path.append(profile[row].cubic_interpolate(profile[row+1],profile[maxi(row-1,0)],
    profile[mini(row+2,profile.size()-1)],blend))
   radii.append(lerpf(widths[row],widths[row+1],blend))
 path.append(profile[-1])
 radii.append(widths[-1])
 var surface := Forms.start()
 Forms.tube(surface,path,radii,Color("#b8b5aa"),18,.91,0.0)
 var skin := Meshes.material(Meshes.FEATHERS,false,.78)
 var mesh := MeshInstance3D.new()
 mesh.mesh = Forms.finish(surface)
 mesh.material_override = skin
 mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 neck.add_child(mesh)
 return mesh

func _heron_wing(chest: Node3D, side: float) -> Dictionary:
 var shoulder := _pivot(chest,Vector3(side*.081,.102,-.064))
 var wrist := _pivot(shoulder,Vector3(side*.414,0.0,.014))
 # Span, leading edge, feathered trailing edge, and camber in each cross-section.
 _heron_feathers(shoulder,side,[
  Vector4(0,-.059,.145,.022),Vector4(.081,-.087,.250,.048),
  Vector4(.183,-.092,.269,.044),Vector4(.275,-.087,.245,.032),
  Vector4(.347,-.072,.208,.019),Vector4(.449,-.042,.163,.010)
 ],Color("#74889b"))
 _heron_feathers(wrist,side,[
  Vector4(-.035,-.066,.161,.016),Vector4(.044,-.057,.182,.022),
  Vector4(.137,-.047,.187,.020),Vector4(.221,-.014,.192,.017),
  Vector4(.297,.027,.207,.013),Vector4(.363,.062,.205,.010),
  Vector4(.415,.095,.194,.006),Vector4(.444,.122,.174,.004),
  Vector4(.455,.146,.151,.002)
 ],Color("#586c83"))
 shoulder.hide()
 return {"shoulder":shoulder,"wrist":wrist,"side":side}

func _heron_feathers(hinge: Node3D, side: float, profile: Array[Vector4], coverts: Color) -> void:
 const CHORD := 7
 var surface := Forms.start()
 var ink := Color("#344350")
 for face: float in [-1.0,1.0]:
  for row in profile.size()-1:
   for column in CHORD:
    var a := Vector2i(row,column)
    var b := Vector2i(row,column+1)
    var c := Vector2i(row+1,column)
    var d := Vector2i(row+1,column+1)
    var corners := [a,c,b,b,c,d] if face*side>0.0 else [a,b,c,b,d,c]
    for corner: Vector2i in corners:
     var band := profile[corner.x]
     var chord := corner.y/float(CHORD)
     var tint := coverts.lerp(ink,smoothstep(.40,.95,chord))
     if face<0.0:
      tint = tint.darkened(.20)
     surface.set_color(tint)
     surface.set_uv(Vector2(chord,band.x))
     var fray := .010*sin(corner.x*2.15)*smoothstep(.63,1.0,chord)*smoothstep(.006,.10,band.z-band.y)
     var camber := band.w*(sin(PI*chord)*(.65+.35*face)+.16*(1.0-chord))
     surface.add_vertex(Vector3(side*band.x,camber,lerpf(band.y,band.z,chord)+fray))
 var mesh := MeshInstance3D.new()
 mesh.mesh = Forms.finish(surface)
 mesh.material_override = Meshes.material(Meshes.FEATHERS)
 mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 hinge.add_child(mesh)

func _muskrat(angle: float) -> void:
 var actor := muskrat_model(muskrats.size())
 actor.merge({"angle":angle,"phase":muskrats.size()*2.93,"dive_at":-INF})
 muskrats.append(actor)

func muskrat_model(index: int = 0, walking: bool = false) -> Dictionary:
 var rat := _new_animal("Muskrat",index)
 var coat := Color("#5c463c")
 var head := _pivot(rat,Vector3(0,.060,-.151))
 Meshes.loft(rat,[
  Vector4(-.199,.008,.045,.034),Vector4(-.154,-.004,.085,.074),
  Vector4(-.092,-.017,.107,.076),Vector4(.016,-.026,.122,.090),
  Vector4(.120,-.034,.101,.078),Vector4(.201,-.039,.057,.042),Vector4(.238,-.046,.013,.011)
 ],coat,Color("#8a7967"),Meshes.material(Meshes.FUR))
 Meshes.loft(head,[
  Vector4(-.139,-.013,.024,.019),Vector4(-.130,-.015,.043,.030),
  Vector4(-.112,-.016,.054,.037),Vector4(-.084,-.010,.068,.048),
  Vector4(-.044,.001,.080,.058),Vector4(.006,.013,.086,.061),
  Vector4(.049,.011,.080,.062),Vector4(.086,.000,.057,.051),Vector4(.108,-.003,.021,.019)
 ],Color("#655044"),Color("#897664"),Meshes.material(Meshes.FUR,false,1.30),28)
 var nose := _piece(head,Color("#392d2a"),Vector3(0,-.014,-.138),Vector3(.047,.033,.027))
 for side: float in [-1.0,1.0]:
  _piece(head,coat,Vector3(side*.072,.052,.034),Vector3(.037,.040,.033))
  _piece(head,Color("#957865"),Vector3(side*.073,.058,.020),Vector3(.023,.024,.010))
  _piece(head,Color("#231d1c"),Vector3(side*.079,.024,-.049),Vector3.ONE*.025)
  for line in 4:
   var spread := float(line)-1.5
   _link(head,Color("#ad9580"),Vector3(side*.048,-.016+.003*spread,-.120+.003*spread),
    Vector3(side*(.109+.011*absf(spread)),-.017+.014*spread,-.146+.015*spread),.0016)
 var tail := _pivot(rat,Vector3(0,-.046,.227))
 Meshes.loft(tail,[
  Vector4(-.026,.001,.012,.016),Vector4(.012,.009,.012,.020),
  Vector4(.065,.014,.010,.023),Vector4(.128,.016,.008,.022),
  Vector4(.192,.010,.007,.017),Vector4(.264,.000,.005,.011),
  Vector4(.339,-.009,.003,.006),Vector4(.398,-.016,.001,.0014)
 ],Color("#463735"),Color("#63554a"),Meshes.material(Meshes.SCALES,false,.82),12)
 var feet: Array[Node3D] = []
 if walking:
  for side: float in [-1.0,1.0]:
   for z: float in [-.123,.117]:
    var hip := _pivot(rat,Vector3(side*.073,-.032,z))
    var hind := z>0.0
    var hock := Vector3(side*.038,-.069,.032 if hind else .018)
    var palm := Vector3(side*(.044 if hind else .039),-.085,-.013)
    _link(hip,coat,Vector3.ZERO,hock,.041 if hind else .029)
    _link(hip,Color("#57473b"),hock,palm,.031 if hind else .024)
    _piece(hip,Color("#624e42"),palm,Vector3(.053,.022,.085) if hind else Vector3(.035,.020,.052))
    for digit in 5:
     var offset := float(digit-2)
     var base := palm+Vector3(offset*(.009 if hind else .006),.002,-(.022 if hind else .015))
     var tip := base+Vector3(offset*.002,-.003,-((.031 if hind else .017)-absf(offset)*.004))
     _link(hip,Color("#745d50"),base,tip,.008 if hind else .006)
    feet.append(hip)
 return {"node":rat,"head":head,"nose":nose,"tail":tail,"feet":feet}

func _salamander(home: Vector2) -> void:
 var actor := salamander_model(salamanders.size())
 actor.merge({"home":home,"phase":salamanders.size()*2.4,
  "escape_at":-INF,"rest_until":-INF,"escape_from":home,"escape_to":home,"escape_beat":0.0})
 salamanders.append(actor)

func salamander_model(index: int = 0) -> Dictionary:
 var amphibian := _new_animal("SpottedSalamander",index)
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
 return {"node":amphibian,"tail":tail,"feet":feet}

func _swallowtail(home: Vector2, texture: Texture2D, canadian := false) -> void:
 var label := "CanadianTigerSwallowtail" if canadian else "TigerSwallowtail"
 var insect := _winged_rig(label,swallowtails.size(),texture,Color("#312832"),.63 if canadian else 1.0)
 var model_root: Node3D = insect.node
 var fallback := model_root.get_children()
 insect.model = null if canadian else Models.add(model_root,"swallowtail-butterfly",.135,
  Models.DORSAL_FRONT,Vector3(.5,.5,.47),Models.WINGS)
 if insect.model != null:
  for child: Node3D in fallback:
   child.hide()
 insect.home = home
 insect.phase = swallowtails.size()*2.23
 swallowtails.append(insect)

func _strider(home: Vector2, reach: float) -> void:
 var insect := Strider.new()
 insect.name = "WaterStrider_%02d"%(striders.size()+1)
 insect.build()
 add_child(insect)
 _field_tag(insect,Strider.ID,.015)
 striders.append({"node":insect,"home":home,"reach":reach,"phase":striders.size()*1.37,
  "escape_at":-INF,"escape_from":home,"escape_to":home})

func _process(delta: float) -> void:
 seconds += delta
 _walk_herons(delta)
 _swim_muskrats(delta)
 _crawl_salamanders(delta)
 _fly_swallowtails()
 _skate_striders(delta)
 _respect_habitats()

func _walk_herons(delta: float) -> void:
 for actor in herons:
  var bird: Node3D = actor.node
  if not actor.flight.is_empty():
   _fly_heron(actor,delta)
   continue
  var route: PackedVector2Array = actor.route
  var time := maxf(0.0,seconds+actor.phase-actor.paused_for)
  var previous_time := maxf(0.0,time-delta)
  var grounded := _heron_on_both_feet(previous_time)
  var pass_number := floori(time/HERON_PASS)
  var frog := nearest_frog(bird.to_global(Vector3.UP*.48),frog_positions,2.35)
  if delta>0.0 and frog.is_finite():
   actor.watch_until = seconds+1.15
  var watch: bool = seconds<actor.watch_until
  if delta>0.0:
   if watch:
    var last_beat := fposmod(previous_time,HERON_PASS)
    if last_beat>=5.18 and last_beat<6.74:
     actor.skipped_pass = pass_number
    if grounded:
     actor.paused_for += delta
     time = previous_time
   actor.alert = move_toward(actor.alert,1.0 if watch else 0.0,delta*(4.7 if watch else 1.6))
   if seconds>=actor.flight_cooldown and grounded:
    var too_close := nearest_frog(bird.to_global(Vector3.UP*.24),frog_positions,HERON_FLUSH_RADIUS)
    if too_close.is_finite():
     _launch_heron(actor,previous_time,too_close)
     _fly_heron(actor,delta)
     continue
  pass_number = floori(time/HERON_PASS)
  var beats := fposmod(time,HERON_PASS)
  var backwards := pass_number%2==1
  var mark := _heron_mark(time)
  var point := _heron_path(route,mark,backwards)
  var facing := _heron_heading(route,point,mark,backwards)
  var alert: float = actor.alert
  var poised := smoothstep(5.18,5.83,beats)*(1.0-smoothstep(5.97,6.14,beats))
  var strike := smoothstep(5.96,6.12,beats)*(1.0-smoothstep(6.19,6.74,beats))
  # A pause before the strike skips it. A pause mid-strike lifts the head smoothly.
  if actor.skipped_pass==pass_number and not watch:
   poised = 0.0
   strike = 0.0
  poised *= 1.0-alert
  strike *= 1.0-alert
  var head: Node3D = actor.head
  var old_tip := head.to_global(HERON_BILL_TIP)
  var ground: Transform3D = terrain_at.call(point)
  bird.position = ground.origin
  _face(bird,facing)
  if delta>0.0 and (frog.is_finite() or not watch):
   var yaw := 0.0
   if frog.is_finite():
    var threat := to_local(frog)
    var bearing := _yaw(Vector2(threat.x,threat.z)-point)
    yaw = clampf(angle_difference(bird.rotation.y,bearing),-1.55,1.55)
   actor.look_yaw = move_toward(actor.look_yaw,yaw,delta*4.1)
  var step_index := mini(floori(mark),HERON_STEPS-1)
  var swing := clampf(mark-step_index,0.0,1.0)
  var blend := smoothstep(.13,.95,swing)
  var lift := sin(blend*PI)
  actor.chest.position.y = .58-.038*poised-.11*strike+.027*alert+.012*lift
  actor.chest.rotation.x = -.075*poised-.38*strike+.045*alert
  actor.neck.rotation.x = -.19*poised-1.52*strike+.32*alert
  actor.neck.rotation.y = actor.look_yaw*.71*alert
  head.rotation.y = actor.look_yaw*.29*alert
  actor.jaw.rotation.x = -.18*smoothstep(5.99,6.07,beats)*(1.0-smoothstep(6.14,6.26,beats))*strike
  for index in 2:
   var swinging := step_index%2==index
   var start_index := step_index-2 if swinging else step_index-1
   var side := -1.0 if index==0 else 1.0
   var contact := _heron_footfall(route,start_index,backwards,side)
   var foot_lift := lift if swinging else 0.0
   if swinging:
    var next := _heron_footfall(route,step_index,backwards,side)
    contact = contact.interpolate_with(next,blend)
   var foot := contact.origin+Vector3.UP*(.157*foot_lift)
   _pose_heron_leg(bird,actor.legs[index],foot,contact.basis.z,foot_lift)
  _heron_ripple(actor,old_tip,head.to_global(HERON_BILL_TIP),strike,delta)

func _heron_on_both_feet(time: float) -> bool:
 var mark := _heron_mark(maxf(0.0,time))
 var swing := fposmod(mark,1.0)
 return mark>=HERON_STEPS or swing<=.13 or swing>=.95

func _launch_heron(actor: Dictionary, wade_time: float, frog: Vector3) -> void:
 var bird: Node3D = actor.node
 var point := Vector2(bird.position.x,bird.position.z)
 var inward := (lake_center-point).normalized()
 var lateral := Vector2(inward.y,-inward.x)
 var threat := to_local(frog)-bird.position
 if lateral.dot(Vector2(threat.x,threat.z))>0.0:
  lateral = -lateral
 var feet := PackedVector3Array()
 for leg in actor.legs:
  feet.append(bird.transform*leg.sole.position)
 actor.flight = {
  "started_at":seconds,"wade_time":wade_time,"perch":bird.position,"yaw":bird.rotation.y,
  "inland":inward,"alongshore":lateral,"feet":feet,
  "neck_rotation":actor.neck.rotation,"head_yaw":actor.head.rotation.y,
  "chest_height":actor.chest.position.y,"chest_pitch":actor.chest.rotation.x,"jaw":actor.jaw.rotation.x,
  "leg_start":bird.position,"leg_yaw":bird.rotation.y,"leg_at":seconds,
  "leg_wings":0.0,"leg_tuck":0.0,"leg_feet":0.0,"leg_bank":0.0,
  "wings":0.0,"tuck":0.0,"feet_trailing":0.0,
  "landing_at":INF,"next_approach":seconds+HERON_LIFTOFF+HERON_LAP*.75
 }
 actor.skipped_pass = floori(wade_time/HERON_PASS)

func _heron_go_around(flight: Dictionary, bird: Node3D) -> void:
 flight.leg_start = bird.position
 flight.leg_yaw = bird.rotation.y
 flight.leg_at = seconds
 flight.leg_wings = flight.wings
 flight.leg_tuck = flight.tuck
 flight.leg_feet = flight.feet_trailing
 flight.leg_bank = bird.rotation.z
 flight.landing_at = INF
 flight.next_approach = seconds+HERON_LIFTOFF+HERON_LAP*.75

func _fly_heron(actor: Dictionary, delta: float) -> void:
 var flight: Dictionary = actor.flight
 var bird: Node3D = actor.node
 var perch: Vector3 = flight.perch
 var inland: Vector2 = flight.inland
 var side: Vector2 = flight.alongshore
 var home := Vector2(perch.x,perch.z)
 var entry := home+inland*HERON_OFFSHORE_ENTRY
 var height := perch.y+HERON_FLIGHT_HEIGHT
 var landing := is_finite(flight.landing_at)
 if delta>0.0 and (landing or seconds>=flight.next_approach):
  var blocked := nearest_frog(to_global(perch+Vector3.UP*.28),frog_positions,HERON_LANDING_RADIUS).is_finite()
  if landing and blocked:
   _heron_go_around(flight,bird)
   landing = false
  elif not landing:
   if blocked:
    var loops := 1+floori((seconds-flight.next_approach)/HERON_LAP)
    flight.next_approach += HERON_LAP*loops
   else:
    flight.landing_at = flight.next_approach
    landing = true
 var leg_age: float = seconds-flight.leg_at
 var flight_age: float = seconds-flight.started_at
 var bank := -.24*signf(inland.cross(side))
 var yaw: float
 var point: Vector2
 var y := height
 var wings := 1.0
 var tuck := 1.0
 var feet := 1.0
 var reached_water := false
 if landing:
  var approach := clampf((seconds-flight.landing_at)/HERON_APPROACH,0.0,1.0)
  var t := approach*(2.0-approach)
  var exit_point := entry-inland*HERON_INLAND_STRETCH+side*HERON_BANK_STRETCH
  var turn := exit_point-side*.88
  var brake := home-inland*.23+side*.45
  point = exit_point.bezier_interpolate(turn,brake,home,t)
  var bearing := exit_point.bezier_derivative(turn,brake,home,t)
  yaw = lerp_angle(_yaw(bearing),flight.yaw,smoothstep(.46,.97,approach))
  y = lerpf(height,perch.y,smoothstep(.08,1.0,approach))
  bank *= 1.0-smoothstep(0.0,.43,approach)
  tuck = 1.0-smoothstep(.37,.94,approach)
  feet = 1.0-smoothstep(.28,.98,approach)
  wings = 1.0-smoothstep(.73,1.0,approach)
  reached_water = approach>=1.0
 elif leg_age<HERON_LIFTOFF:
  var t := clampf(leg_age/HERON_LIFTOFF,0.0,1.0)
  var start: Vector3 = flight.leg_start
  var from := Vector2(start.x,start.z)
  var heading := inland.rotated(-angle_difference(_yaw(inland),flight.leg_yaw)*.28)
  var push := from+heading*1.04
  var arrive := entry-inland*2.29
  point = from.bezier_interpolate(push,arrive,entry,t)
  var bearing := from.bezier_derivative(push,arrive,entry,t)
  yaw = lerp_angle(flight.leg_yaw,_yaw(bearing),smoothstep(.04,.69,leg_age))
  y = lerpf(start.y,height,smoothstep(.085,.97,t))
  bank = lerpf(flight.leg_bank,bank,smoothstep(.40,1.0,t))
  wings = lerpf(flight.leg_wings,1.0,smoothstep(.0,.34,leg_age))
  tuck = lerpf(flight.leg_tuck,1.0,smoothstep(.26,1.22,leg_age))
  feet = lerpf(flight.leg_feet,1.0,smoothstep(.02,.28,leg_age))
 else:
  var phase := fposmod((leg_age-HERON_LIFTOFF)/HERON_LAP,1.0)*TAU
  point = entry+inland*(sin(phase)*HERON_INLAND_STRETCH)+side*((1.0-cos(phase))*HERON_BANK_STRETCH)
  yaw = _yaw(inland*(cos(phase)*HERON_INLAND_STRETCH)+side*(sin(phase)*HERON_BANK_STRETCH))
 bird.position = Vector3(point.x,y,point.y)
 bird.rotation = Vector3(0.0,yaw,bank)
 _pose_heron_flight(actor,wings,tuck,feet,flight_age)
 actor.paused_for = seconds+actor.phase-flight.wade_time
 var head: Node3D = actor.head
 var bill := head.to_global(HERON_BILL_TIP)
 _heron_ripple(actor,bill,bill,0.0,delta)
 if reached_water:
  actor.flight = {}
  actor.alert = 0.0
  actor.look_yaw = 0.0
  actor.flight_cooldown = seconds+.95

func _pose_heron_flight(actor: Dictionary, spread: float, tuck: float, feet: float, age: float) -> void:
 var flight: Dictionary = actor.flight
 var bird: Node3D = actor.node
 var chest: Node3D = actor.chest
 var neck: Node3D = actor.neck
 var head: Node3D = actor.head
 var beat := age*TAU*1.78
 var relax := smoothstep(.0,.42,age)
 var tuck_pitch := .94*tuck
 var neck_shape := Vector3(1.0,1.0-.64*tuck,1.0-.30*tuck)
 chest.position.y = lerpf(flight.chest_height,.58,relax)-.028*sin(PI*smoothstep(.0,.30,age))
 chest.rotation.x = lerpf(flight.chest_pitch,0.0,relax)+(.05+.041*cos(beat))*spread
 neck.position = Vector3(0,.13-.032*tuck,-.146+.047*tuck)
 neck.rotation = Vector3(lerpf(flight.neck_rotation.x,0.0,relax)+tuck_pitch,flight.neck_rotation.y*(1.0-relax),0.0)
 actor.neck_mesh.scale = neck_shape
 head.position = Vector3(0,.390,-.205)*neck_shape
 head.rotation = Vector3(-.96*tuck_pitch,flight.head_yaw*(1.0-relax),0.0)
 actor.jaw.rotation.x = flight.jaw*(1.0-relax)
 for wing in actor.wings:
  var sign: float = wing.side
  var shoulder: Node3D = wing.shoulder
  shoulder.visible = spread>.01
  shoulder.rotation = Vector3(.04,-sign*(1.04*(1.0-spread)+.12*cos(beat)*spread),
   sign*lerpf(-.39,.04+.69*sin(beat),spread))
  shoulder.scale = Vector3(lerpf(.38,1.0,spread),lerpf(.67,1.0,spread),lerpf(.58,1.0,spread))
  wing.wrist.rotation.y = -sign*.95*(1.0-spread)
  wing.wrist.rotation.z = sign*(.16+.28*sin(beat-.55))*spread
 for index in 2:
  var side := -1.0 if index==0 else 1.0
  var trail := bird.transform*Vector3(side*.066,.36+.027*cos(beat),.554)
  var contact: Vector3 = flight.feet[index]
  var heel := Basis(Vector3.UP,lerp_angle(flight.yaw,bird.rotation.y,feet)).z
  _pose_heron_leg(bird,actor.legs[index],contact.lerp(trail,feet),heel,feet)
 flight.wings = spread
 flight.tuck = tuck
 flight.feet_trailing = feet

func _heron_mark(time: float) -> float:
 var beats := fposmod(time,HERON_PASS)
 return HERON_STEPS*smoothstep(HERON_WADE_START,HERON_WADE_END,beats)

func _heron_path(route: PackedVector2Array, mark: float, backwards: bool) -> Vector2:
 var cursor := HERON_STEPS-mark if backwards else mark
 var index := mini(floori(cursor),HERON_STEPS-1)
 return route[index].lerp(route[index+1],cursor-index)

func _heron_heading(route: PackedVector2Array, point: Vector2, mark: float, backwards: bool) -> Vector2:
 var before := _heron_path(route,maxf(mark-.5,0.0),backwards)
 var after := _heron_path(route,minf(mark+.5,HERON_STEPS),backwards)
 var weight := .88*smoothstep(0.0,1.45,mark)*(1.0-smoothstep(HERON_STEPS-1.45,HERON_STEPS,mark))
 return (lake_center-point).normalized().lerp((after-before).normalized(),weight).normalized()

func _heron_footfall(route: PackedVector2Array, step: int, backwards: bool, side: float) -> Transform3D:
 var mark: float = 0.0 if step<0 else (HERON_STEPS if step>=HERON_STEPS-2 else step+1.43)
 var center := _heron_path(route,mark,backwards)
 var heading := _heron_heading(route,center,mark,backwards)
 var foot := center+Vector2(-heading.y,heading.x)*side*.079
 var ground: Transform3D = terrain_at.call(foot)
 return Transform3D(Basis(Vector3.UP,_yaw(heading)),ground.origin+Vector3.UP*.016)

func _pose_heron_leg(bird: Node3D, leg: Dictionary, foot: Vector3, heel: Vector3, lift: float) -> void:
 var bottom := bird.transform.affine_inverse()*foot
 var hip: Vector3 = leg.hip
 var span := bottom-hip
 var axis := span.normalized()
 var distance := clampf(span.length(),.15,HERON_THIGH+HERON_SHIN-.001)
 var along := (HERON_THIGH*HERON_THIGH-HERON_SHIN*HERON_SHIN+distance*distance)/(2.0*distance)
 var bend := sqrt(maxf(0.0,HERON_THIGH*HERON_THIGH-along*along))
 var knee := hip+axis*along+Vector3.BACK.slide(axis).normalized()*bend
 _pose_heron_segment(leg.upper,hip,knee,.035)
 _pose_heron_segment(leg.lower,knee,bottom,.026)
 leg.sole.position = bottom
 leg.sole.rotation = Vector3(-.56*lift,_yaw(Vector2(-heel.x,-heel.z))-bird.rotation.y,0)
 var toe_spread := .035*(1.0-.64*lift)
 _pose_heron_segment(leg.toes[0],Vector3.ZERO,Vector3(-toe_spread,-.009,-.077),.011)
 _pose_heron_segment(leg.toes[2],Vector3.ZERO,Vector3(toe_spread,-.009,-.077),.011)

func _pose_heron_segment(mesh: MeshInstance3D, from: Vector3, to: Vector3, width: float) -> void:
 var axis := to-from
 mesh.position = (from+to)*.5
 mesh.quaternion = Quaternion(Vector3.UP,axis.normalized())
 mesh.scale = Vector3(width,axis.length()+width*.50,width)

func _heron_ripple(actor: Dictionary, previous: Vector3, current: Vector3, strike: float, delta: float) -> void:
 var ripple: MeshInstance3D = actor.ripple
 var tip := to_local(current)
 if delta>0.0 and strike>.55 and previous.y>global_position.y and tip.y<=0.0 \
  and not dry_at.call(Vector2(tip.x,tip.z)):
  ripple.position = Vector3(tip.x,.009,tip.z)
  actor.ripple_at = seconds
 var life := clampf((seconds-actor.ripple_at)/.79,0.0,1.0)
 ripple.visible = life<1.0
 if ripple.visible:
  ripple.scale = Vector3(lerpf(.65,3.0,life),.24,lerpf(.65,3.0,life))
  ripple.material_override.albedo_color = Color(.63,.77,.73,.34*(1.0-life))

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
  if actor.has("bay_home"):
   var center: Vector2 = actor.bay_home
   var loop := time*.48
   point = center+Vector2(cos(loop)*.59,sin(loop)*.39)
   next = center+Vector2(cos(loop+.06)*.59,sin(loop+.06)*.39)
   inward = (center-point).normalized()
  var facing := (next-point).normalized().lerp(inward,.81*submerged)
  point += inward*(.38 if actor.has("bay_home") else MUSKRAT_DIVE_TRAVEL)*submerged
  var surface: float = water_at.call(point)
  var depth := (surface if is_finite(surface) else 0.0)+.002+.012*sin(time*3.7)-.43*submerged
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
  if actor.model != null:
   Models.pose(actor.model,flap)

func _skate_striders(delta: float) -> void:
 for actor in striders:
  var time: float = seconds+actor.phase
  var phase := time*.80+.095*sin(time*8.1)
  var direction := Vector2.from_angle(phase)
  var point: Vector2 = actor.home+direction*float(actor.reach)
  var insect: Strider = actor.node
  var heading := Vector2(-direction.y,direction.x)
  var age: float = seconds-actor.escape_at
  if delta>0.0 and age>=STRIDER_REJOIN:
   var frog := nearest_frog(insect.global_position,frog_positions,.56)
   if frog.is_finite() and _start_escape(actor,frog,heading,.62,true):
    age = 0.0
  var lift := 0.0
  var effort := .58+.21*sin(time*4.9)
  if age<STRIDER_REJOIN:
   var from: Vector2 = actor.escape_from
   var target: Vector2 = actor.escape_to
   var hop := clampf(age/STRIDER_HOP,0.0,1.0)
   var rejoin := smoothstep(STRIDER_REST,STRIDER_REJOIN,age)
   var escape_point := from.lerp(target,1.0-pow(1.0-hop,2.0))
   point = escape_point.lerp(_clip_escape(target,point,true),rejoin) if rejoin>0.0 else escape_point
   heading = (target-from).normalized().lerp(heading,rejoin)
   lift = .19*hop*(1.0-hop)
   effort *= smoothstep(STRIDER_REST,STRIDER_REJOIN,age)
  var surface: float = water_at.call(point)
  var wet := is_finite(surface)
  if not wet:
   surface = water_at.call(actor.home)
  insect.position = Vector3(point.x,(surface if is_finite(surface) else 0.0)+Strider.SURFACE_HEIGHT+lift,point.y)
  _face(insect,heading)
  var nearby := nearest_frog(insect.global_position,frog_positions,2.4).is_finite()
  insect.sample(delta,time*3.4,effort,.19*sin(time*2.4),clampf(lift/.0475,0.,1.),wet,
   0.,0.,0.,nearby and DisplayServer.get_name()!="headless")
  if nearby and strider_ripple_at.is_valid() and not insect.ripple_points.is_empty():
   strider_ripple_at.call(insect.ripple_points,1.0)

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
