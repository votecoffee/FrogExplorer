extends "res://scripts/woodland_animal_rig.gd"

const Models := preload("res://scripts/woodland_downloaded_model.gd")
const Sprites = preload("res://scripts/woodland_small_sprites.gd")
const Wings = preload("res://scripts/woodland_insect_sprites.gd")
const InsectFlight := preload("res://scripts/woodland_insect_flight.gd")
const InsectSounds := preload("res://scripts/woodland_insect_sounds.gd")
const Plants = preload("res://scripts/woodland_plants.gd")
const Landforms = preload("res://scripts/woodland_landforms.gd")
const Fen = preload("res://scripts/woodland_fen.gd")
const Checkerspot = preload("res://scripts/woodland_fen_checkerspot.gd")
const CRICKET_HOMES := [Vector2(2.75,4.16),Vector2(-2.12,3.72),Vector2(-1.32,-3.76),
 Vector2(20.2,-7.2),Vector2(32.7,-10.9),Vector2(111.4,19.1),Vector2(116.6,22.5)]
const PILLBUG_HOMES := [Vector2(-.59,3.60),Vector2(-3.13,2.91),Vector2(4.60,1.06),
 Vector2(21.25,-8.07),Vector2(25.89,-12.04),Vector2(35.9,-5.8)]
const WORM_HOMES := [Vector2(1.63,3.27),Vector2(-2.14,-2.84),Vector2(32.10,-16.0),Vector2(54.4,3.1)]
const NECTAR_STOP := 1.75
const NECTAR_LEG := 4.15
const BEE_FEED := .91
const BEE_LEG := 2.48
const BEE_PERCH_RISE := .0035

var terrain_at: Callable
var shoreline_at: Callable
var lake_center: Vector2
var meadow_flowers: Dictionary = {}
var fen: Fen
var habitat_flowers: Dictionary = {}
var crickets: Array[Dictionary] = []
var shore_beetles: Array[Dictionary] = []
var water_bugs: Array[Dictionary] = []
var ants: Array[Dictionary] = []
var pillbugs: Array[Dictionary] = []
var worms: Array[Dictionary] = []
var moths: Array[Dictionary] = []
var butterflies: Array[Dictionary] = []
var checkerspots: Array[Dictionary] = []
var checkerspot_larvae: Array[Dictionary] = []
var bumblebees: Array[Dictionary] = []
var seconds := 0.0
var habitat_sites := {}

func _ready() -> void:
 var cricket := Sprites.sheet(Sprites.CRICKET)
 for home in CRICKET_HOMES:
  crickets.append(_critter("Cricket",crickets.size(),home,cricket,.139))
 var beetle := Sprites.sheet(Sprites.TIGER_BEETLE)
 for x: float in [143.0,149.0,155.0]:
  var home := Vector2(x,Landforms.open_shore_z(x)+1.45)
  shore_beetles.append(_critter("BeachTigerBeetle",shore_beetles.size(),home,beetle,.115))
 var swimmer := Sprites.sheet(Sprites.WATER_BUG)
 var shallows := [Vector2(-1.34,-.53),Vector2(1.47,.69),_lake_spot(2.72,.867),_lake_spot(-2.36,.886)]
 for home in shallows:
  water_bugs.append(_critter("WaterBug",water_bugs.size(),home,swimmer,.147))
 var ant := Sprites.sheet(Sprites.ANT)
 var trails := [Vector2(-1.06,3.92),Vector2(22.81,-9.84)]
 for key in [&"dune_ant_west",&"dune_ant_east"]:
  if habitat_sites.has(key):trails.append(habitat_sites[key].center)
 for trail in trails:
  for index in 7:
   var actor := _critter("Ant",ants.size(),trail,ant,.061)
   actor.phase = index*TAU/7.0
   ants.append(actor)
 var pillbug := Sprites.sheet(Sprites.PILLBUG)
 for home in PILLBUG_HOMES:
  pillbugs.append(_critter("RolyPoly",pillbugs.size(),home,pillbug,.100))
 var worm := Sprites.sheet(Sprites.WORM)
 for home in WORM_HOMES:
  worms.append(_critter("Earthworm",worms.size(),home,worm,.176))
 var luna := Wings.woodland_wing(true)
 for home: Vector2 in [Vector2(-4.14,3.77),Vector2(25.63,-10.98),Vector2(39.8,-12.6)]:
  _add_flier(moths,"LunaMoth",home,luna,Color("#a3a460"),.91)
 _add_flier(moths,"LunaMoth",Vector2(123.0,Landforms.open_shore_z(123.0)+9.8),luna,Color("#a3a460"),.86)
 var monarch := Wings.woodland_wing(false)
 for home: Vector2 in [Vector2(.63,3.78),Vector2(-1.60,-3.49),Vector2(32.85,-13.49),Vector2(45.70,-1.89)]:
  _add_flier(butterflies,"MonarchButterfly",home,monarch,Color("#302523"),.86)
  var pink := _nearby_flower(home,Plants.COMMON_MILKWEED)
  var orange := _nearby_flower(home,Plants.BUTTERFLY_WEED)
  if pink.is_finite() and orange.is_finite():
   butterflies.back().nectar_stops = PackedVector3Array([pink,orange])
 var backshore_home := Vector2(113.7,18.0)
 _add_flier(butterflies,"MonarchButterfly",backshore_home,monarch,Color("#302523"),.87)
 var backshore: Dictionary = habitat_flowers.get(&"ontario_backshore_meadow",{})
 var milkweed := _nearest_bloom(backshore,Plants.COMMON_MILKWEED,backshore_home,2.9)
 var aster := _nearest_bloom(backshore,Plants.ASTER,Vector2(117.0,20.4),2.9)
 if milkweed.is_finite() and aster.is_finite():
  butterflies.back().nectar_stops = PackedVector3Array([milkweed,aster])
 for patch: Vector2 in [Vector2(-1.72,5.97),Vector2(.84,6.18)]:
  _add_bumblebee(_bee_flower_stops(meadow_flowers,Plants.VIRGINIA_MOUNTAIN_MINT,patch,.52))
 var pond: Dictionary = habitat_flowers.get(&"pond_meadow",{})
 _add_bumblebee(_bee_flower_stops(pond,Plants.ASTER,Vector2(-3.05,6.55),.64))
 _add_bumblebee(_bee_flower_stops(backshore,Plants.ASTER,Vector2(118.1,20.6),.64))
 _fen_checkerspots()
 var bilberry_sites := {Landforms.RIDGE_CONIFERS:Landforms.BILBERRY_SLOPE,Landforms.RIDGE_LEDGE:Landforms.BILBERRY_LEDGE}
 for region: StringName in bilberry_sites:
  var bilberries: Dictionary = habitat_flowers.get(region,{})
  _add_bumblebee(_bee_flower_stops(bilberries,Plants.BOG_BILBERRY,bilberry_sites[region],1.65),true)
 _process(0.0)

func _fen_checkerspots() -> void:
 if fen==null:
  return
 for leaf in fen.turtlehead_leaves:
  if leaf[0].distance_to(leaf[2])<.042:
   continue
  var larva := Node3D.new()
  larva.name = "CheckerspotLarva_%02d"%checkerspot_larvae.size()
  larva.position = leaf[0]
  add_child(larva)
  _field_tag(larva,"BaltimoreCheckerspotLarva",.004)
  field_animals.back().habitat_id = Fen.MARL
  checkerspot_larvae.append({"node":larva,"leaf":leaf,"segments":Checkerspot.larva_segments(larva),
   "phase":checkerspot_larvae.size()*1.97})
  if checkerspot_larvae.size()>=3:
   break
 if fen.mint_nectar.is_empty():
  return
 var first := fen.mint_nectar[0]
 var second := first
 for candidate in fen.mint_nectar:
  var distance := Vector2(candidate.x-first.x,candidate.z-first.z).length()
  if distance>Vector2(second.x-first.x,second.z-first.z).length() and distance<=2.0:
   second = candidate
 if first.distance_to(second)<.28:
  return
 var home := Vector2(first.x,first.z)
 _add_flier(checkerspots,"BaltimoreCheckerspot",home,Checkerspot.wing(),Checkerspot.INK,.41)
 var adult := checkerspots[0]
 adult.nectar_stops = PackedVector3Array([first,second])
 adult.nectar_clearance = .006
 Checkerspot.add_adult_legs(adult.node)
 field_animals.back().habitat_id = Fen.MARL
 field_animals.back().center = .016

func _critter(label: String, index: int, home: Vector2, texture: Texture2D, width: float) -> Dictionary:
 var actor := _new_animal(label,index)
 var sprite := _flat_sprite(actor,texture,width/Sprites.SIZE,Sprites.FRAMES)
 var model: MeshInstance3D
 if label=="Ant":
  model = Models.add(actor,"black-garden-ant",width,Models.SOURCE_FORWARD,
   Vector3(.5,0,.5),Models.CRAWL)
 elif label=="Earthworm":
  model = Models.add(actor,"common-earthworm",width,Models.SOURCE_FORWARD,
   Vector3(.5,0,.5),Models.WORM)
 sprite.visible = model==null
 return {"node":actor,"sprite":sprite,"model":model,"home":home,"phase":index*1.14}

func _add_flier(group: Array[Dictionary], label: String, home: Vector2,
                texture: Texture2D, tone: Color, size: float) -> void:
 var actor := _winged_rig(label,group.size(),texture,tone,size)
 if label=="LunaMoth":
  var insect: Node3D = actor.node
  var fallback := insect.get_children()
  actor.model = Models.add(insect,"luna-moth",.155,Models.DORSAL_FRONT,
   Vector3(.5,.5,.48),Models.WINGS)
  if actor.model != null:
   for child: Node3D in fallback:
    child.hide()
 if label=="MonarchButterfly":_mount_monarch(actor,group.size())
 actor.home = home
 actor.phase = group.size()*2.37
 group.append(actor)

func _mount_monarch(actor: Dictionary, index: int) -> void:
 var resident: Node3D = actor.node
 var fallback := resident.get_children()
 var source := InsectFlight.MONARCH
 var visual := Models.add(resident,source,InsectFlight.MonarchMotion.SPAN,Models.DORSAL_FRONT,
  Vector3.ONE*.5,Models.WINGS)
 if not visual:return
 for child: Node3D in fallback:child.hide()
 var wing := InsectFlight.new()
 wing.bind(visual,source)
 var voice := InsectSounds.new()
 voice.name = "MonarchWingContact"
 voice.configure(source,hash([source,index]))
 visual.add_child(voice)
 actor.model = visual
 actor.monarch = wing
 actor.voice = voice
 actor.wing_base_y = visual.position.y
 actor.foot_offset = wing.monarch.footing().y
 actor.wing_cycle = 0.


func _process(delta: float) -> void:
 seconds += delta
 _hop_crickets()
 _scurry_beetles()
 _swim_water_bugs()
 _march_ants()
 _roll_pillbugs()
 _inch_worms()
 _fly(moths,true,delta)
 _fly(butterflies,false,delta)
 _fly(checkerspots,false,delta)
 for actor in checkerspot_larvae:
  Checkerspot.crawl(actor,seconds)
 _forage_bumblebees()
 _respect_habitats()

func _hop_crickets() -> void:
 for actor in crickets:
  const CYCLE := 3.2
  var time: float = seconds+actor.phase
  var beat := fposmod(time,CYCLE)
  var jump := smoothstep(1.08,1.55,beat)
  var angle: float = (floorf(time/CYCLE)+jump)*1.48+actor.phase
  var point: Vector2 = actor.home+Vector2.from_angle(angle)*.27
  var lift := sin(jump*PI)*.18
  _surface_actor(actor.node,point,Vector2(-sin(angle),cos(angle)),.011+lift)
  actor.sprite.frame = 2 if lift>.055 else floori(time*7.0)%2

func _scurry_beetles() -> void:
 for actor in shore_beetles:
  var age: float = seconds+actor.phase
  var sprint := smoothstep(.24,.62,fposmod(age,1.95))
  var angle := (floorf(age/1.95)+sprint)*1.15
  var course := Vector2.from_angle(angle)
  var point: Vector2 = actor.home+course*Vector2(.78,.40)
  _surface_actor(actor.node,point,course.orthogonal(),.009)
  actor.sprite.frame = int(age*26.0)%4 if sprint>0.0 and sprint<1.0 else 0

func _swim_water_bugs() -> void:
 var radii := Vector2(.28,.16)
 for actor in water_bugs:
  var time: float = seconds+actor.phase
  var angle := time*.68+.048*sin(time*10.0)
  var point: Vector2 = actor.home+Vector2.from_angle(angle)*radii
  var bed: Transform3D = terrain_at.call(point)
  var height := maxf(bed.origin.y+.018,-.10+.039*sin(time*2.5))
  actor.node.position = Vector3(point.x,height,point.y)
  _face(actor.node,Vector2(-sin(angle),cos(angle))*radii)
  actor.sprite.frame = floori(time*11.0)%Sprites.FRAMES

func _march_ants() -> void:
 var reaches := Vector2(.51,.155)
 for actor in ants:
  var angle: float = seconds*.88+actor.phase
  var point: Vector2 = actor.home+Vector2.from_angle(angle)*reaches
  _surface_actor(actor.node,point,Vector2(-sin(angle),cos(angle))*reaches,.002 if actor.model else .009)
  actor.sprite.frame = floori((seconds+actor.phase)*17.0)%Sprites.FRAMES
  if actor.model != null:
   Models.pose(actor.model,(seconds+actor.phase)*56.0)

func _roll_pillbugs() -> void:
 for actor in pillbugs:
  const CYCLE := 7.8
  var time: float = seconds+actor.phase
  var beat := fposmod(time,CYCLE)
  var turning := smoothstep(.12,4.70,beat)
  var angle: float = (floorf(time/CYCLE)+turning)*.92+actor.phase
  var point: Vector2 = actor.home+Vector2.from_angle(angle)*.20
  _surface_actor(actor.node,point,Vector2(-sin(angle),cos(angle)),.011)
  actor.sprite.frame = 3 if beat>5.08 and beat<7.05 else floori(time*8.0)%3

func _inch_worms() -> void:
 for actor in worms:
  var time: float = seconds+actor.phase
  var wave := time*.33+.047*sin(time*7.2)
  var point: Vector2 = actor.home+Vector2.from_angle(wave)*Vector2(.16,.10)
  _surface_actor(actor.node,point,Vector2(-sin(wave),cos(wave)),.009)
  actor.sprite.frame = floori(time*4.6)%Sprites.FRAMES
  if actor.model != null:
   Models.pose(actor.model,-time*10.0)

func _fly(group: Array[Dictionary], luna: bool, delta: float) -> void:
 var period := 10.6 if luna else 8.4
 for actor in group:
  var time: float = seconds+actor.phase
  if actor.has("nectar_stops"):
   _visit_flowers(actor,time,delta)
   continue
  var beat := fposmod(time,period)
  var return_time := period-2.7
  var flight := smoothstep(.42,1.55,beat)*(1.0-smoothstep(return_time,return_time+1.1,beat))
  var extent := .34 if luna else .74
  var drift := Vector2(sin(time*1.58)+.30*sin(time*3.9),cos(time*1.08)+.17*cos(time*4.3))*extent
  var point: Vector2 = actor.home+drift*flight
  var height := .039+flight*((.44 if luna else .66)+.18*sin(time*4.0))
  _surface_actor(actor.node,point,Vector2(cos(time*1.58),-sin(time*1.08)),height)
  var flutter := .65+.35*cos(time*3.0)
  var flap := lerpf(.44 if luna else .82,sin(time*(49.0 if luna else 37.0))*flutter,flight)
  _flap(actor.wings,flap)
  if actor.has("monarch"):
   _pose_monarch(actor,delta,time,flight,0.,.039)
  elif actor.get("model") != null:
   Models.pose(actor.model,flap)

func _nearby_flower(home: Vector2, species: StringName, reach: float = 2.9) -> Vector3:
 return _nearest_bloom(meadow_flowers,species,home,reach)

static func _nearest_bloom(flowers: Dictionary, species: StringName, home: Vector2, reach: float) -> Vector3:
 var nearest := Vector3.INF
 var best_distance := reach*reach
 for flower: Vector3 in flowers.get(species,PackedVector3Array()):
  var distance := home.distance_squared_to(Vector2(flower.x,flower.z))
  if distance<best_distance:
   nearest = flower
   best_distance = distance
 return nearest

func _visit_flowers(actor: Dictionary, time: float, delta: float) -> void:
 var stops: PackedVector3Array = actor.nectar_stops
 var leg := floori(time/NECTAR_LEG)%2
 var beat := fposmod(time,NECTAR_LEG)
 var perch := stops[leg]
 var next := stops[1-leg]
 var direction := Vector2(next.x-perch.x,next.z-perch.z).normalized()
 var travel := smoothstep(NECTAR_STOP,NECTAR_LEG,beat)
 var point := perch.lerp(next,travel)
 var arc := sin(travel*PI)
 var bank := direction.orthogonal()*sin(travel*TAU)*.18
 var clearance: float = actor.get("nectar_clearance",.018)
 point += Vector3(bank.x,clearance+arc*.39,bank.y)
 var insect: Node3D = actor.node
 insect.position = point
 # Land facing along the approach and turn toward the next flower before liftoff.
 insect.rotation.y = _yaw(-direction)+PI*smoothstep(.80,NECTAR_STOP,beat)
 var wingbeat := sin(time*TAU*8.9)*.96
 var lift := smoothstep(.0,.25,arc)
 _flap(actor.wings,lerpf(.96,wingbeat,lift))
 if actor.has("monarch"):
  var sip := smoothstep(.09,.33,beat)*(1.-smoothstep(1.25,NECTAR_STOP,beat))
  _pose_monarch(actor,delta,time,lift,sip,clearance,to_global(perch))


func _pose_monarch(actor: Dictionary, delta: float, time: float, lift: float, sip: float,
 clearance: float, blossom := Vector3.INF) -> void:
 var wing: InsectFlight = actor.monarch
 var insect: Node3D = actor.node
 var visual: MeshInstance3D = actor.model
 var voice: InsectSounds = actor.voice
 var previous: float = actor.wing_cycle
 var phase := fposmod(time*TAU*float(wing.fit.cadence),TAU)
 actor.wing_cycle = phase
 var settled := 1.-smoothstep(.02,.39,lift)
 var support: float = -clearance/insect.scale.y-float(actor.foot_offset)
 visual.position.y = float(actor.wing_base_y)+support*settled
 wing.monarch.nectar_target = blossom
 var arrive := smoothstep(.30,.76,lift)*(1.-smoothstep(.78,1.,lift))
 var bask := .62*(1.-smoothstep(.015,.43,sip))*settled
 wing.sample(delta,phase,lift,arrive,.22*sin(time*4.31)*lift,sip,bask)
 if delta>0.:
  var downstroke := phase>=PI and (previous<PI or phase<previous)
  voice.advance_event(delta,lift>.38 and insect.is_visible_in_tree(),downstroke,maxf(.18,lift))

static func _bee_flower_stops(flowers: Dictionary, species: StringName, patch: Vector2, reach: float) -> PackedVector3Array:
 var stops := PackedVector3Array()
 for offset: Vector2 in [Vector2(-.40,-.08),Vector2(.02,.15),Vector2(.43,-.06)]:
  var flower := _nearest_bloom(flowers,species,patch+offset,reach)
  if flower.is_finite() and not stops.has(flower):
   stops.append(flower)
 return stops

func _add_bumblebee(stops: PackedVector3Array, hanging := false) -> void:
 if stops.size()<2:
  return
 var index := bumblebees.size()
 var bee := _new_animal("TricoloredBumbleBee" if hanging else "CommonEasternBumbleBee",index)
 var body := Forms.start()
 var dark := Color("#2d2825")
 var yellow := Color("#e2cc8e") if hanging else Color("#d7b056").lightened(index*.08)
 var thorax := Vector3(.0041,.0037,.0046)
 var abdomen := Vector3(0,-.00045,.0089)
 var belly := Vector3(.0045,.0037,.0069)
 Forms.cluster(body,Vector3.ZERO,thorax,.14,yellow,12,6)
 Forms.cluster(body,Vector3(0,-.0002,-.0059),Vector3(.0031,.0028,.0031),.12,dark,10,5)
 if hanging:
  var bands: Array[Color] = [yellow,Color("#c65a2d"),Color("#d46832"),yellow.lightened(.04),dark]
  _banded_bee_abdomen(body,abdomen,belly,bands)
  _bee_pile(body,abdomen,belly,dark,.22,460,bands,1.40)
  # The black saddle crosses between the wing bases and tapers toward the abdomen.
  Forms.cluster(body,Vector3(0,.00280,.00007),Vector3(.00374,.00114,.00124),.21,dark,11,5)
  Forms.cluster(body,Vector3(0,.00263,.00133),Vector3(.00138,.00102,.00214),.73,dark,9,5)
  _bee_pile(body,Vector3.ZERO,thorax,yellow,0.0,460,[],1.56)
 else:
  Forms.cluster(body,abdomen,belly,.42,dark,12,6)
  Forms.tube(body,[Vector3(0,-.00026,.0029),Vector3(0,-.00026,.0042),Vector3(0,-.00026,.00615)],
   [.0028,.00384,.00427],yellow.darkened(.06),12,.85,.025)
  _bee_pile(body,Vector3.ZERO,thorax,yellow,0.0,90)
  _bee_pile(body,abdomen,belly,dark,.22,78)
  _bee_pile(body,Vector3(0,-.0002,.0045),Vector3(.0039,.00345,.0019),yellow,.49,31)
 for side: float in [-1.0,1.0]:
  var eye := Vector3(side*.00255,.00026,-.00640)
  Forms.cluster(body,eye,Vector3(.00093,.00158,.00155),.28,dark.darkened(.39),7,4)
  var face := Vector3(side*.00085,.00125,-.0083)
  Forms.tube(body,[face,face+Vector3(side*.0007,.00185,-.0010),
   face+Vector3(side*.0024,.00148,-.0031)],[.00039,.00033,.00018],dark,5)
  for pair in 3:
   var socket := Vector3(side*.002,-.0006,-.0024+pair*.0024)
   if hanging and pair==0:
    Forms.tube(body,[socket,Vector3(side*.0032,-.0021,-.0046),Vector3(side*.0020,-.0039,-.0071),
     Vector3(side*.0009,-.00325,-.0081)],[.00047,.00043,.00025,.00010],dark,6)
    continue
   var knee := socket+Vector3(side*.00335,-.0014,.0010+pair*.00065)
   var ankle := knee+Vector3(-side*.00135,-.00280,.0014)
   Forms.tube(body,[socket,knee,ankle,ankle+Vector3(side*.0007,-.0005,.0013)],
    [.00058,.00063,.00035,.00014],dark,5)
   if pair==2:
    var basket := knee.lerp(ankle,.54)
    Forms.cluster(body,basket,Vector3(.00091,.00155,.00143),.54,dark.darkened(.2),7,4)
    if index==0:
     Forms.cluster(body,basket+Vector3(side*.00059,.00003,.0002),Vector3(.00118,.00139,.0016),
      .09,Color("#d49239"),7,4)
 _colored_detail(bee,body,.81,true)
 var wings: Array[Node3D] = []
 for side: float in [-1.0,1.0]:
  wings.append(_bee_wings(bee,side))
 bee.scale = Vector3.ONE*(.60 if hanging else .67-(index%2)*.09)
 bumblebees.append({"node":bee,"stops":stops,"wings":wings,"phase":index*1.39,"hanging":hanging})

func _banded_bee_abdomen(surface: SurfaceTool, center: Vector3, radii: Vector3, bands: Array[Color]) -> void:
 for band in bands.size():
  var span := PackedVector3Array()
  var widths := PackedFloat32Array()
  for ring in 6:
   var station := 2.0*(band+float(ring)/5.0)/bands.size()-1.0
   span.append(center+Vector3.BACK*radii.z*station)
   widths.append(radii.x*sqrt(maxf(.001,1.0-station*station)))
  Forms.tube(surface,span,widths,bands[band],20,radii.y/radii.x,0.0)

func _bee_pile(surface: SurfaceTool, center: Vector3, radii: Vector3, tone: Color,
               phase: float, count: int, bands: Array[Color] = [], length_scale := 1.0) -> void:
 for hair in count:
  var y := 1.0-2.0*(hair+.5)/count
  var azimuth := hair*2.399963+phase
  var rim := sqrt(1.0-y*y)
  var normal := Vector3(cos(azimuth)*rim,y,sin(azimuth)*rim)
  var root := center+normal*radii*.95
  var axis := Vector3(-sin(azimuth),.16,cos(azimuth))*.00018
  var tip := root+normal*((.00047+.00015*sin(hair*3.72))*length_scale)+Vector3(0,0,.00025)
  var color := tone if bands.is_empty() else bands[mini(int((normal.z+1.0)*.5*bands.size()),bands.size()-1)]
  var shade := color.lightened(.14*sin(hair*2.14))
  Forms.triangle(surface,root-axis,root+axis,tip,shade)

func _bee_wings(bee: Node3D, side: float) -> Node3D:
 var hinge := _pivot(bee,Vector3(side*.0021,.0022,-.00045))
 var membrane := Forms.start()
 var veins := Forms.start()
 for rear in 2:
  var root := Vector3(0,-rear*.00026,rear*.0013)
  var span := .0101 if rear==0 else .0075
  var sweep := .0040+rear*.0024
  var points := PackedVector3Array([root,
   root+Vector3(side*span*.34,.00036,-.00065),
   root+Vector3(side*span*.73,.00085,sweep*.23),
   root+Vector3(side*span,.00122,sweep*.86),
   root+Vector3(side*span*.74,.00061,sweep*1.23),
   root+Vector3(side*span*.32,.00030,sweep*.84)])
  var center := root+Vector3(side*span*.51,.00074,sweep*.56)
  for point in points.size():
   Forms.triangle(membrane,points[point],points[(point+1)%points.size()],center,Color.WHITE)
  for point in [2,3,4]:
   Forms.tube(veins,[root,center,points[point]],[.000099,.000073,.000039],Color("#817365"),3,.7,0.0)
 var wing := MeshInstance3D.new()
 wing.mesh = Forms.finish(membrane)
 var membrane_material := StandardMaterial3D.new()
 membrane_material.albedo_color = Color(.74,.68,.60,.50)
 membrane_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 membrane_material.cull_mode = BaseMaterial3D.CULL_DISABLED
 membrane_material.roughness = .46
 wing.material_override = membrane_material
 wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 hinge.add_child(wing)
 _colored_detail(hinge,veins,.54,true)
 return hinge

func _forage_bumblebees() -> void:
 for worker in bumblebees:
  var stops: PackedVector3Array = worker.stops
  var time: float = seconds+worker.phase
  var leg := floori(time/BEE_LEG)%stops.size()
  var beat := fposmod(time,BEE_LEG)
  var perch := stops[leg]
  var target := stops[(leg+1)%stops.size()]
  var previous := stops[posmod(leg-1,stops.size())]
  var outgoing := Vector2(target.x-perch.x,target.z-perch.z)
  var incoming := Vector2(perch.x-previous.x,perch.z-previous.z)
  var travel := smoothstep(BEE_FEED+.11,BEE_LEG-.17,beat)
  var flight := smoothstep(BEE_FEED,BEE_FEED+.26,beat)*(1.0-smoothstep(BEE_LEG-.35,BEE_LEG,beat))
  var drift := outgoing.normalized().orthogonal()*sin(time*13.6)*.029*flight
  var bee: Node3D = worker.node
  var hang := 1.0-flight if worker.hanging else 0.0
  var yaw := lerp_angle(_yaw(incoming),_yaw(outgoing),smoothstep(.26,BEE_FEED,beat))
  var rear := Vector3.BACK.rotated(Vector3.UP,yaw)*(.0043*hang)
  bee.position = perch.lerp(target,travel)+rear+Vector3(drift.x,BEE_PERCH_RISE*(1.0-2.0*hang)+.116*flight,drift.y)
  bee.rotation = Vector3(lerpf(.09,.17*sin(PI*travel),flight)+hang*.50,yaw,PI*hang)
  for index in 2:
   var side := float(index*2-1)
   var hinge: Node3D = worker.wings[index]
   hinge.rotation.y = -side*lerpf(1.13,.17,flight)
   hinge.rotation.z = side*(.08+sin(time*TAU*111.0)*.82*flight)

func _lake_spot(angle: float, radius: float) -> Vector2:
 var edge: Vector2 = shoreline_at.call(angle)
 return lake_center.lerp(edge,radius)

func _surface_actor(actor: Node3D, point: Vector2, heading: Vector2, lift: float) -> void:
 var bed: Transform3D = terrain_at.call(point)
 actor.transform = Transform3D(bed.basis*Basis(Vector3.UP,_yaw(heading)),bed.origin+Vector3.UP*lift)
