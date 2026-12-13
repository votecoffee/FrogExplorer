extends "res://scripts/woodland_animal_rig.gd"
## Wood frogs breed in the vernal pool and green frogs breed at Woodland Lake.

const Meshes = preload("res://scripts/woodland_animal_meshes.gd")
enum Stage { EGGS, TADPOLE, HIND_LEGS, FOUR_LEGS, FROGLET, ADULT }
const HATCH_AT := 75.0
const HIND_AT := 245.0
const FRONT_AT := 370.0
const FROGLET_AT := 500.0
const ADULT_AT := 600.0
const CLUTCH_PERIOD := 810.0
const BACK := Color("#56723a")
const BELLY := Color("#c0bf87")
const GREEN_FROG_BODY: Array[Vector4] = [
 Vector4(-.083,.011,.010,.012), Vector4(-.072,.013,.030,.022),
 Vector4(-.047,.019,.043,.030), Vector4(-.012,.015,.043,.032),
 Vector4(.027,.008,.037,.026), Vector4(.054,.005,.024,.017),
 Vector4(.069,.003,.010,.010), Vector4(.076,.003,.001,.001)
]
const WOOD_FROG_BODY: Array[Vector4] = [
 Vector4(-.083,.011,.008,.008), Vector4(-.073,.014,.026,.017),
 Vector4(-.057,.016,.035,.022), Vector4(-.037,.015,.041,.025),
 Vector4(-.015,.011,.043,.024), Vector4(.018,.008,.040,.025),
 Vector4(.053,.005,.024,.017), Vector4(.071,.003,.009,.009),
 Vector4(.076,.003,.001,.001)
]
const WOOD_FROG_SCALE := .48
const CHORUS_PERIOD := 18.0
const CHORUS_START := 1.1
const CHORUS := preload("res://assets/audio/wood-frog-chorus.ogg")

var terrain_at: Callable
var clutches: Array[Dictionary] = []
var callers: Array[Dictionary] = []
var chorus: AudioStreamPlayer3D
var last_chorus := -1

func add_clutch(pool: Vector2, bank: Vector2, water: float, age_offset: float, wood_frog := false) -> void:
 var index := clutches.size()
 var eggs := _new_animal("WoodFrogSpawn" if wood_frog else "GreenFrogSpawn",index)
 eggs.position = Vector3(pool.x,water-(.012 if wood_frog else 0.0),pool.y)
 if wood_frog:
  _wood_frog_raft(eggs,index)
 else:
  _egg_mass(eggs,index)
 var actor := frog_model(index,wood_frog)
 actor.merge({"eggs":eggs,"pool":pool,"bank":bank,"water":water,"offset":age_offset,
  "radius":minf(pool.distance_to(bank)*.24,.32),"stage":Stage.EGGS,"wood_frog":wood_frog})
 clutches.append(actor)

func frog_model(index: int = 0, wood_frog := false) -> Dictionary:
 var frog := _new_animal("WoodFrog" if wood_frog else "GreenFrog",index)
 var back := Color("#947359").lerp(Color("#80583e"),.62*float(index%2)) if wood_frog else BACK
 var belly := Color("#d3bb96") if wood_frog else BELLY
 var coat := Meshes.material(Meshes.AMPHIBIAN)
 var body := _pivot(frog,Vector3.ZERO)
 Meshes.loft(body,WOOD_FROG_BODY if wood_frog else GREEN_FROG_BODY,back,belly,coat,22 if wood_frog else 18)
 var tail := _pivot(body,Vector3(0,.005,.102))
 var fin := Meshes.material(Meshes.AMPHIBIAN)
 Meshes.loft(tail,[
  Vector4(-.060,0,.014,.014), Vector4(-.029,-.001,.012,.025),
  Vector4(.016,-.001,.008,.033), Vector4(.060,-.005,.005,.026),
  Vector4(.102,-.009,.003,.013), Vector4(.146,-.009,.0005,.001)
 ],Color("#65564b") if wood_frog else Color("#657650"),
  Color("#94816a") if wood_frog else Color("#8f9468"),fin,14)
 var back_legs: Array[Dictionary] = []
 var front_legs: Array[Dictionary] = []
 var face := _pivot(body,Vector3.ZERO)
 var throat := _pivot(face,Vector3(0,-.002,-.059))
 _piece(throat,belly,Vector3.ZERO,Vector3(.054,.017,.040) if wood_frog else Vector3(.069,.020,.046))
 for side: float in [-1.0,1.0]:
  if wood_frog:
   var eye := _pivot(face,Vector3(side*.028,.032,-.050))
   _piece(eye,back.darkened(.21),Vector3.ZERO,Vector3(.025,.025,.031))
   _piece(eye,Color("#9c733a"),Vector3(side*.009,.004,-.005),Vector3(.013,.014,.017))
   _piece(eye,Color("#211a15"),Vector3(side*.013,.004,-.007),Vector3(.007,.0048,.012))
   _piece(face,Color("#594037"),Vector3(side*.040,.023,-.022),Vector3(.005,.014,.014))
  else:
   var eye := _pivot(face,Vector3(side*.031,.043,-.042))
   _piece(eye,back.lightened(.08),Vector3.ZERO,Vector3(.034,.033,.039))
   _piece(eye,Color("#a67930"),Vector3(side*.010,.006,-.007),Vector3(.019,.020,.023))
   _piece(eye,Color("#211e13"),Vector3(side*.015,.006,-.009),Vector3(.010,.011,.014))
   _piece(face,Color("#677747"),Vector3(side*.040,.023,-.011),Vector3(.005,.018,.018))
   _piece(face,back.lightened(.17),Vector3(side*.029,.034,.022),Vector3(.006,.007,.076)).rotation.y = side*.13
  back_legs.append(_build_leg(body,side,true,back,wood_frog))
  front_legs.append(_build_leg(body,side,false,back,wood_frog))
 return {"frog":frog,"body":body,"face":face,"tail":tail,"fin":fin,"coat":coat,"throat":throat,
  "back_legs":back_legs,"front_legs":front_legs}

func add_caller(pool: Vector2, water: float, ambience_bus: StringName) -> void:
 var actor := frog_model(clutches.size()+callers.size(),true)
 actor.coat.set_shader_parameter("wood_frog_maturity",1.0)
 actor.tail.hide()
 actor.body.scale = Vector3(1.15,.94,1.0)
 actor.merge({"pool":pool,"water":water})
 callers.append(actor)
 if chorus==null:
  chorus = AudioStreamPlayer3D.new()
  chorus.name = "WoodFrogChorus"
  chorus.stream = CHORUS
  chorus.bus = ambience_bus
  chorus.unit_size = 1.7
  chorus.max_distance = 10.0
  chorus.volume_db = -10.0
  add_child(chorus)
 var midpoint := Vector2.ZERO
 for caller: Dictionary in callers:
  midpoint += caller.pool
 midpoint /= float(callers.size())
 chorus.position = Vector3(midpoint.x,water+.06,midpoint.y)

func _egg_mass(parent: Node3D, seed: int) -> void:
 var shells := Forms.start()
 var embryos := Forms.start()
 var rng := RandomNumberGenerator.new()
 rng.seed = 64091+seed*73
 for index in 25:
  var angle := index*2.39996
  var reach := sqrt(float(index)/25.0)*.119
  var center := Vector3(reach*cos(angle),rng.randf_range(-.005,.010),reach*sin(angle)*.67)
  var radius := rng.randf_range(.010,.017)
  Forms.cluster(shells,center,Vector3(radius,radius*.78,radius),angle,Color.WHITE,7,4)
  Forms.cluster(embryos,center+Vector3.UP*.003,Vector3.ONE*radius*.47,angle,Color("#211e15"),7,4)
 _egg_layers(parent,shells,embryos,Color(.65,.80,.62,.42))

func _wood_frog_raft(parent: Node3D, seed: int) -> void:
 var jelly := Forms.start()
 var embryos := Forms.start()
 var rng := RandomNumberGenerator.new()
 rng.seed = 169857+seed*311
 # Adjacent clutches form low, irregular lobes near the surface.
 for lobe: Vector2 in [Vector2(-.053,-.020),Vector2(.007,.029),Vector2(.047,-.018)]:
  for index in 69:
   var angle := index*2.399963+rng.randf_range(-.09,.09)
   var radial := sqrt((index+.5)/69.0)
   var reach := radial*rng.randf_range(.039,.054)
   var p := lobe+Vector2.from_angle(angle)*reach
   var center := Vector3(p.x,.015*(1.0-radial*radial)+rng.randf_range(-.005,.004),p.y)
   var radius := rng.randf_range(.0042,.0068)
   Forms.cluster(jelly,center,Vector3(1.0,.84,1.0)*radius,angle,Color.WHITE,8,4,.24)
   var pigment := Color("#211b17").lerp(Color("#4e3e28"),rng.randf_range(0.0,.56))
   Forms.cluster(embryos,center+Vector3.UP*.0012,Vector3.ONE*radius*.48,angle,pigment,6,3,.25)
 _egg_layers(parent,jelly,embryos,Color(.80,.78,.65,.33))

func _egg_layers(parent: Node3D, shells: SurfaceTool, embryos: SurfaceTool, tint: Color) -> void:
 var jelly := StandardMaterial3D.new()
 jelly.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 jelly.albedo_color = tint
 jelly.roughness = .26
 var dark := StandardMaterial3D.new()
 dark.vertex_color_use_as_albedo = true
 for layer: Array in [[shells,jelly],[embryos,dark]]:
  var mesh := MeshInstance3D.new()
  mesh.mesh = Forms.finish(layer[0])
  mesh.material_override = layer[1]
  mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  parent.add_child(mesh)

func _build_leg(parent: Node3D, side: float, rear: bool, tone: Color, wood_frog: bool) -> Dictionary:
 var leg := _pivot(parent,Vector3(side*.024,.000,.038 if rear else -.034))
 var knee := Vector3(side*(.050 if rear else .019),-.017,-.027 if rear else -.011)
 var ankle := knee+Vector3(side*.011,-.015,.055 if rear else -.013)
 var shin := _pivot(leg,knee)
 _link(leg,tone,Vector3.ZERO,knee,.033 if rear else .016)
 _link(shin,tone,Vector3.ZERO,ankle-knee,.018 if rear else .010)
 var digits := (5 if rear else 4) if wood_frog else 3
 for toe in digits:
  var spread := float(toe)/(digits-1)-.5
  var end := ankle+Vector3(side*.014+spread*.018,-.001,-.028 if rear else -.019)
  _link(shin,tone.lightened(.11),ankle-knee,end-knee,.005 if rear else .004)
 return {"hip":leg,"shin":shin,"side":side}

static func stage_at(age: float) -> Stage:
 if age<HATCH_AT: return Stage.EGGS
 if age<HIND_AT: return Stage.TADPOLE
 if age<FRONT_AT: return Stage.HIND_LEGS
 if age<FROGLET_AT: return Stage.FOUR_LEGS
 if age<ADULT_AT: return Stage.FROGLET
 return Stage.ADULT

func pose_at(seconds: float, play_audio := true) -> void:
 for actor in clutches:
  var age := fposmod(seconds+float(actor.offset),CLUTCH_PERIOD)
  actor.stage = stage_at(age)
  var eggs: Node3D = actor.eggs
  var frog: Node3D = actor.frog
  eggs.visible = age<HATCH_AT+5.0
  eggs.scale = Vector3.ONE*lerpf(1.0,.02,smoothstep(HATCH_AT,HATCH_AT+5.0,age))
  frog.visible = age>=HATCH_AT
  if frog.visible:
   _pose_frog(actor,age)
 _pose_callers(seconds,play_audio)
 _respect_habitats()

func _pose_callers(seconds: float, play_audio: bool) -> void:
 if chorus==null:
  return
 var phrase := fposmod(seconds,CHORUS_PERIOD)-CHORUS_START
 var singing := phrase>=0.0 and phrase<CHORUS.get_length()
 var cycle := floori(seconds/CHORUS_PERIOD)
 if singing and play_audio and cycle!=last_chorus and DisplayServer.get_name()!="headless":
  chorus.play(phrase)
  last_chorus = cycle
 for index in callers.size():
  var actor := callers[index]
  var pool: Vector2 = actor.pool
  var wave := seconds*.78+index*2.4
  var point := pool+Vector2(sin(wave)*.078,cos(wave*.76)*.053)
  var frog: Node3D = actor.frog
  frog.position = Vector3(point.x,float(actor.water)-.014+.0015*sin(wave*1.8),point.y)
  frog.scale = Vector3.ONE*(WOOD_FROG_SCALE+index*.041)
  _face(frog,point.direction_to(Vector2.ZERO).rotated(.23*sin(wave)))
  var breath := pow(maxf(0.0,sin(TAU*(phrase*2.35+index*.39))),3.0) if singing else 0.0
  actor.throat.scale = Vector3(1.0+.34*breath,1.0+.91*breath,1.0+.38*breath)
  actor.face.rotation.x = .045+.16*breath
  _pose_legs(actor.back_legs,1.0,wave,0.0,0.0,true)
  _pose_legs(actor.front_legs,1.0,wave,0.0,0.0,false)

func _pose_frog(actor: Dictionary, age: float) -> void:
 var frog: Node3D = actor.frog
 var pool: Vector2 = actor.pool
 var bank: Vector2 = actor.bank
 var heading := pool.direction_to(bank)
 var across := heading.orthogonal()
 var emerge := smoothstep(FROGLET_AT,555.0,age)
 var hatch := smoothstep(HATCH_AT,HATCH_AT+7.0,age)
 var phase := (age-HATCH_AT)*2.25
 var cruise := cos(phase)*across+sin(phase)*heading
 var point := pool+cruise*float(actor.radius)*hatch
 var roaming := maxf(0,age-555.0)
 var hop_cycle := fposmod(roaming,2.8)
 var hop := smoothstep(.39,.82,hop_cycle)
 var leap := sin(hop*PI)
 var hops := floorf(roaming/2.8)+hop
 var wander := across*sin(hops*.45)*.51+heading*(1.0-cos(hops*.45))*.29
 var departure := smoothstep(CLUTCH_PERIOD-12.0,CLUTCH_PERIOD,age)*2.0*heading
 point = point.lerp(bank+wander+departure,emerge)
 var support: Transform3D = terrain_at.call(point)
 var level: float = actor.water
 var adult_form := smoothstep(FRONT_AT,FROGLET_AT+53.0,age)
 var size := lerpf(.28,1.0,smoothstep(HATCH_AT,ADULT_AT,age))
 if actor.wood_frog:
  size *= WOOD_FROG_SCALE
  actor.coat.set_shader_parameter("wood_frog_maturity",adult_form)
 var larval_y := level-lerpf(.014,.106,hatch)+.018*sin(phase*1.26)*hatch
 var swimming_y := clampf(larval_y,support.origin.y+.017,level-.006)
 var land_y := support.origin.y+.038*size+leap*.139
 var height := maxf(support.origin.y+.019,lerpf(swimming_y,maxf(land_y,level-.008),emerge))
 frog.position = Vector3(point.x,height,point.y)
 frog.scale = Vector3.ONE*size
 var swim_heading := -sin(phase)*across+cos(phase)*heading
 _face(frog,swim_heading.lerp(heading,emerge))
 frog.rotation.x = lerpf(-.07*sin(phase),-.27*leap*cos(hop*PI),emerge)
 actor.body.scale = Vector3(lerpf(.85,1.19,adult_form),lerpf(.91,.94,adult_form),lerpf(.78,1.08,adult_form))
 actor.face.scale = Vector3(lerpf(.76,1.0,adult_form),lerpf(.65,1.0,adult_form),1.0)
 var tail_fraction := 1.0-smoothstep(418.0,586.0,age)
 actor.tail.visible = tail_fraction>.001
 actor.tail.scale = Vector3.ONE*maxf(.001,tail_fraction)
 actor.tail.position.z = .045+.057*tail_fraction
 actor.fin.set_shader_parameter("fish_bend",sin(phase*4.3)*.64*(1.0-emerge))
 _pose_legs(actor.back_legs,smoothstep(HIND_AT,HIND_AT+42.0,age),phase,emerge,leap,true)
 _pose_legs(actor.front_legs,smoothstep(FRONT_AT,FRONT_AT+43.0,age),phase,emerge,leap,false)

func _pose_legs(legs: Array[Dictionary], growth: float, phase: float, emerge: float, leap: float, rear: bool) -> void:
 for leg in legs:
  var hip: Node3D = leg.hip
  hip.visible = growth>.001
  if not hip.visible:
   continue
  var side: float = leg.side
  var stroke := sin(phase*2.4+(0.0 if rear else side))
  hip.scale = Vector3.ONE*growth
  hip.rotation.x = lerpf(.26*stroke,-.65*leap if rear else .42*leap,emerge)
  hip.rotation.y = side*(.28*stroke*(1.0-emerge)-.47*leap if rear else .14*stroke*(1.0-emerge))
  leg.shin.rotation.x = .22*stroke*(1.0-emerge)+leap*(.63 if rear else -.30)
