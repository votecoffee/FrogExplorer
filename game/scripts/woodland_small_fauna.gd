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
const CheckerspotFlight := preload("res://scripts/woodland_checkerspot_flight.gd")
const Bumblebee := preload("res://scripts/woodland_bumblebee.gd")
const Pillbug := preload("res://scripts/woodland_pillbug.gd")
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
const LUNA_NOTICE := .48
const LUNA_ESCAPE_TIME := .48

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
var frog_observers := PackedVector3Array()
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
 if habitat_sites.has(&"meadow_cricket"):
  crickets.append(_critter("Cricket",crickets.size(),habitat_sites[&"meadow_cricket"].center,cricket,.139))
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
 for home in PILLBUG_HOMES:
  _add_pillbug(home)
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
 var meadow_home := Vector2(2.20,8.68)
 var meadow_milkweed := _nearest_bloom(pond,Plants.COMMON_MILKWEED,meadow_home,1.69)
 var meadow_aster := _nearest_bloom(pond,Plants.ASTER,Vector2(2.35,10.24),1.60)
 if meadow_milkweed.is_finite() and meadow_aster.is_finite():
  _add_flier(butterflies,"MonarchButterfly",meadow_home,monarch,Color("#302523"),.88)
  butterflies.back().nectar_stops = PackedVector3Array([meadow_milkweed,meadow_aster])
 var meadow_stops := _bee_flower_stops(pond,Plants.ASTER,Vector2(-3.05,6.55),.64)
 var bergamot := _nearest_bloom(pond,Plants.WILD_BERGAMOT,Vector2(-1.91,7.66),.92)
 if bergamot.is_finite():
  meadow_stops.resize(mini(2,meadow_stops.size()))
  meadow_stops.append(bergamot)
 _add_bumblebee(meadow_stops)
 _add_bumblebee(_bee_flower_stops(backshore,Plants.ASTER,Vector2(118.1,20.6),.64))
 var oak_flowers: Dictionary = habitat_flowers.get(Landforms.OAK_OPENING,{})
 var oak_home := Landforms.OAK_OPENING_CENTER+Vector2(2.8,0)
 var oak_milkweed := _nearest_bloom(oak_flowers,Plants.COMMON_MILKWEED,oak_home,7.5)
 var oak_butterfly_weed := _nearest_bloom(oak_flowers,Plants.BUTTERFLY_WEED,oak_home,11.0)
 if oak_milkweed.is_finite() and oak_butterfly_weed.is_finite():
  _add_flier(butterflies,"MonarchButterfly",oak_home,monarch,Color("#302523"),.88)
  var stops := PackedVector3Array([oak_milkweed,oak_butterfly_weed])
  var smooth_aster := _nearest_bloom(oak_flowers,Plants.SMOOTH_ASTER,oak_home,4.0)
  if smooth_aster.is_finite():
   stops.append(smooth_aster)
  butterflies.back().nectar_stops = stops
 _fen_checkerspots()
 var bilberry_sites := {Landforms.RIDGE_CONIFERS:Landforms.BILBERRY_SLOPE,Landforms.RIDGE_LEDGE:Landforms.BILBERRY_LEDGE}
 for region: StringName in bilberry_sites:
  var bilberries: Dictionary = habitat_flowers.get(region,{})
  _add_bumblebee(_bee_flower_stops(bilberries,Plants.BOG_BILBERRY,bilberry_sites[region],1.65),true)
 var upland: Dictionary = habitat_flowers.get(Landforms.RIDGE_MEADOW,{})
 var patch := Landforms.MEADOW_FLOWERS
 var white := _nearest_bloom(upland,Plants.WHITE_ASTER,patch,1.48)
 var purple := _nearest_bloom(upland,Plants.ASTER,patch+Vector2(1.05,.37),1.48)
 if white.is_finite() and purple.is_finite():
  _add_bumblebee(PackedVector3Array([white,purple]))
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
  var visual := Models.add(insect,InsectFlight.MOTH,.155,Models.DORSAL_FRONT,
   Vector3(.5,.5,.48),Models.WINGS)
  actor.model = visual
  if visual:
   for child: Node3D in fallback:child.hide()
   var wing := InsectFlight.new()
   wing.bind(visual,InsectFlight.MOTH)
   var voice := InsectSounds.new()
   voice.name = "LunaWingContact"
   voice.configure(InsectFlight.MOTH,hash(insect.name))
   visual.add_child(voice)
   actor.luna = wing
   actor.voice = voice
   actor.wing_base_y = visual.position.y
   actor.foot_offset = InsectFlight.luna_footing(visual).y
   actor.wing_cycle = 0.
   actor.alert = 0.
   actor.alert_until = 0.
   actor.away = Vector2.ZERO
 if label=="MonarchButterfly":_mount_monarch(actor,group.size())
 elif label=="BaltimoreCheckerspot":_mount_checkerspot(actor)
 actor.home = home
 actor.phase = group.size()*2.37
 group.append(actor)

func _mount_checkerspot(actor: Dictionary) -> void:
 var butterfly: Node3D = actor.node
 var original := butterfly.get_children()
 var flight := CheckerspotFlight.new()
 if flight.mount(butterfly,hash(butterfly.name)):
  actor.checkerspot = flight
  for part: Node3D in original:part.hide()
 else:
  Checkerspot.add_adult_legs(butterfly)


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
 _roll_pillbugs(delta)
 _inch_worms()
 _fly(moths,true,delta)
 _fly(butterflies,false,delta)
 _fly(checkerspots,false,delta)
 for actor in checkerspot_larvae:
  Checkerspot.crawl(actor,seconds)
 _forage_bumblebees(delta)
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

func _add_pillbug(home: Vector2) -> void:
 var insect := Pillbug.new()
 insect.name = "RolyPoly_%02d"%(pillbugs.size()+1)
 insect.build()
 add_child(insect)
 _field_tag(insect,Pillbug.ID,.013)
 pillbugs.append({"node":insect,"home":home,"phase":pillbugs.size()*1.14,
  "pause":0.,"guard":0.,"alert_until":-INF})


func _roll_pillbugs(delta: float) -> void:
 var audible := DisplayServer.get_name()!="headless"
 for actor in pillbugs:
  const CYCLE := 7.8
  var bug: Pillbug = actor.node
  var near := nearest_frog(bug.global_position,frog_observers,1.1)
  if delta>0. and near.distance_squared_to(bug.global_position)<.34*.34:
   actor.alert_until = seconds+1.25
  var alert: bool = seconds<float(actor.alert_until)
  actor.guard = move_toward(actor.guard,float(alert),delta*(4.75 if alert else 2.85))
  if alert or actor.guard>.06:actor.pause += delta
  var time: float = seconds+actor.phase-actor.pause
  var beat := fposmod(time,CYCLE)
  var turning := smoothstep(.12,4.70,beat)
  var angle: float = (floorf(time/CYCLE)+turning)*.92+actor.phase
  var point: Vector2 = actor.home+Vector2.from_angle(angle)*.20
  _surface_actor(bug,point,Vector2(-sin(angle),cos(angle)),.0006)
  var curl := smoothstep(4.79,5.13,beat)*(1.-smoothstep(6.71,7.20,beat))
  var march := smoothstep(.12,.62,beat)*(1.-smoothstep(4.18,4.70,beat))
  bug.sample(delta,.51*march*(1.-float(actor.guard)),maxf(curl,float(actor.guard)),
   0.,.21*(1.-march),0.,audible and near.is_finite())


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
  var direction := Vector2(cos(time*1.58),-sin(time*1.08))
  if actor.has("luna"):
   var closest := nearest_frog(actor.node.global_position,frog_observers,LUNA_NOTICE)
   if closest.is_finite():
    var observer := to_local(closest)
    var away: Vector2 = actor.home-Vector2(observer.x,observer.z)
    if not away.is_zero_approx():actor.away = away.normalized()
    actor.alert_until = time+LUNA_ESCAPE_TIME
   var escaping: bool = time<float(actor.alert_until)
   actor.alert = move_toward(float(actor.alert),float(escaping),delta*(4.1 if escaping else 1.7))
   var alarm := float(actor.alert)
   drift = drift.lerp(actor.away*.51,alarm).limit_length(.55)
   direction = direction.lerp(actor.away,alarm)
   flight = maxf(flight,alarm)
  var point: Vector2 = actor.home+drift*flight
  var height := .039+flight*((.44 if luna else .66)+.18*sin(time*4.0))
  _surface_actor(actor.node,point,direction,height)
  var flutter := .65+.35*cos(time*3.0)
  var flap := lerpf(.44 if luna else .82,sin(time*(49.0 if luna else 37.0))*flutter,flight)
  _flap(actor.wings,flap)
  if actor.has("luna"):
   _pose_luna(actor,delta,time,flight,beat,return_time)
  elif actor.has("monarch"):
   _pose_monarch(actor,delta,time,flight,0.,.039)
  elif actor.get("model") != null:
   Models.pose(actor.model,flap)

func _pose_luna(actor: Dictionary, delta: float, time: float, lift: float, beat: float, arrival: float) -> void:
 var wing: InsectFlight = actor.luna
 var voice: InsectSounds = actor.voice
 var previous: float = actor.wing_cycle
 var phase := fposmod(time*TAU*float(wing.fit.cadence),TAU)
 actor.wing_cycle = phase
 _seat_wing_model(actor,lift,.039)
 var flare := smoothstep(arrival-.38,arrival+.74,beat)*(1.-smoothstep(arrival+.94,arrival+1.22,beat))
 var warm := smoothstep(.024,.17,beat)*(1.-smoothstep(.31,.43,beat))
 wing.sample(delta,phase,lift,flare*(1.-actor.alert),.26*sin(time*3.81)*lift,.32*(1.-lift),0.,Vector2.ZERO,warm)
 if delta>0.:
  var stroke := phase>=PI and (previous<PI or phase<previous)
  var audible: bool = actor.node.is_visible_in_tree() and (lift>.30 or wing.warmth>.26)
  voice.advance_event(delta,audible,(lift>.30 and stroke) or wing.warm_tick,maxf(.16,maxf(lift,.39*wing.warmth)))


func _seat_wing_model(actor: Dictionary, lift: float, clearance: float) -> void:
 var insect: Node3D = actor.node
 var visual: MeshInstance3D = actor.model
 var settled := 1.-smoothstep(.02,.39,lift)
 var support: float = -clearance/insect.scale.y-float(actor.foot_offset)
 visual.position.y = float(actor.wing_base_y)+support*settled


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
 var leg := floori(time/NECTAR_LEG)%stops.size()
 var beat := fposmod(time,NECTAR_LEG)
 var perch := stops[leg]
 var next := stops[(leg+1)%stops.size()]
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
 var sip := smoothstep(.09,.33,beat)*(1.-smoothstep(1.25,NECTAR_STOP,beat))
 if actor.has("monarch"):
  _pose_monarch(actor,delta,time,lift,sip,clearance,to_global(perch))
 elif actor.has("checkerspot"):
  var wing: CheckerspotFlight = actor.checkerspot
  var cycle := fposmod(time*TAU*CheckerspotFlight.CADENCE,TAU)
  var settled := 1.-smoothstep(.02,.39,lift)
  var land := smoothstep(.67,.98,travel)*smoothstep(.12,.43,lift)
  var support := -clearance/insect.scale.y-wing.rest_foot
  wing.visual.position.y = wing.base_height+support*settled
  wing.monarch.nectar_target = to_global(perch)
  wing.pose_wings(delta,cycle,lift,land,.24*sin(travel*TAU)*lift,sip,0.,Vector2.ZERO,
   false,DisplayServer.get_name()!="headless")


func _pose_monarch(actor: Dictionary, delta: float, time: float, lift: float, sip: float,
 clearance: float, blossom := Vector3.INF) -> void:
 var wing: InsectFlight = actor.monarch
 var insect: Node3D = actor.node
 var voice: InsectSounds = actor.voice
 var previous: float = actor.wing_cycle
 var phase := fposmod(time*TAU*float(wing.fit.cadence),TAU)
 actor.wing_cycle = phase
 var settled := 1.-smoothstep(.02,.39,lift)
 _seat_wing_model(actor,lift,clearance)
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
 if stops.size()<2:return
 var index := bumblebees.size()
 var bee := Bumblebee.new()
 var species := Bumblebee.TRICOLORED if hanging else Bumblebee.EASTERN
 bee.name = "%s_%02d"%[species,index+1]
 bee.build(hanging,index)
 add_child(bee)
 _field_tag(bee,species,.004)
 bee.scale = Vector3.ONE*(.60 if hanging else .67-(index%2)*.09)
 if index%2==0:
  for load in bee.pollen:load.show()
 bumblebees.append({"node":bee,"stops":stops,"phase":index*1.39,"hanging":hanging})


func _forage_bumblebees(delta: float) -> void:
 var audible := DisplayServer.get_name() != "headless"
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
  var bee: Bumblebee = worker.node
  var hang := 1.0-flight if worker.hanging else 0.0
  var yaw := lerp_angle(_yaw(incoming),_yaw(outgoing),smoothstep(.26,BEE_FEED,beat))
  var rear := Vector3.BACK.rotated(Vector3.UP,yaw)*(.0043*hang)
  bee.position = perch.lerp(target,travel)+rear+Vector3(drift.x,BEE_PERCH_RISE*(1.0-2.0*hang)+.116*flight,drift.y)
  bee.rotation = Vector3(lerpf(.09,.17*sin(PI*travel),flight)+hang*.50,yaw,PI*hang)
  var arrive := smoothstep(BEE_LEG-.43,BEE_LEG-.13,beat)*(1.-smoothstep(BEE_LEG-.07,BEE_LEG,beat))
  var nectar := smoothstep(.04,.20,beat)*(1.-smoothstep(BEE_FEED-.24,BEE_FEED-.06,beat))
  bee.nectar_target = to_global(perch)
  bee.sample(delta,Vector4(flight,flight*(1.-arrive),.34*sin(time*7.)*flight,arrive),
   nectar,0.,0.,0.,audible)

func _lake_spot(angle: float, radius: float) -> Vector2:
 var edge: Vector2 = shoreline_at.call(angle)
 return lake_center.lerp(edge,radius)

func _surface_actor(actor: Node3D, point: Vector2, heading: Vector2, lift: float) -> void:
 var bed: Transform3D = terrain_at.call(point)
 actor.transform = Transform3D(bed.basis*Basis(Vector3.UP,_yaw(heading)),bed.origin+Vector3.UP*lift)
