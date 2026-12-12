extends "res://scripts/woodland_animal_rig.gd"

const Sprites = preload("res://scripts/woodland_small_sprites.gd")
const Wings = preload("res://scripts/woodland_insect_sprites.gd")
const Plants = preload("res://scripts/woodland_plants.gd")
const CRICKET_HOMES := [Vector2(2.75,4.16),Vector2(-2.12,3.72),Vector2(-1.32,-3.76),
 Vector2(20.2,-7.2),Vector2(32.7,-10.9)]
const PILLBUG_HOMES := [Vector2(-.59,3.60),Vector2(-3.13,2.91),Vector2(4.60,1.06),
 Vector2(21.25,-8.07),Vector2(25.89,-12.04),Vector2(35.9,-5.8)]
const WORM_HOMES := [Vector2(1.63,3.27),Vector2(-2.14,-2.84),Vector2(32.10,-16.0),Vector2(54.4,3.1)]
const NECTAR_STOP := 1.75
const NECTAR_LEG := 4.15

var terrain_at: Callable
var shoreline_at: Callable
var lake_center: Vector2
var meadow_flowers: Dictionary = {}
var crickets: Array[Dictionary] = []
var water_bugs: Array[Dictionary] = []
var ants: Array[Dictionary] = []
var pillbugs: Array[Dictionary] = []
var worms: Array[Dictionary] = []
var moths: Array[Dictionary] = []
var butterflies: Array[Dictionary] = []
var seconds := 0.0

func _ready() -> void:
 var cricket := Sprites.sheet(Sprites.CRICKET)
 for home in CRICKET_HOMES:
  crickets.append(_critter("Cricket",crickets.size(),home,cricket,.139))
 var swimmer := Sprites.sheet(Sprites.WATER_BUG)
 var shallows := [Vector2(-1.34,-.53),Vector2(1.47,.69),_lake_spot(2.72,.867),_lake_spot(-2.36,.886)]
 for home in shallows:
  water_bugs.append(_critter("WaterBug",water_bugs.size(),home,swimmer,.147))
 var ant := Sprites.sheet(Sprites.ANT)
 var trails := [Vector2(-1.06,3.92),Vector2(22.81,-9.84)]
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
 var monarch := Wings.woodland_wing(false)
 for home: Vector2 in [Vector2(.63,3.78),Vector2(-1.60,-3.49),Vector2(32.85,-13.49),Vector2(45.70,-1.89)]:
  _add_flier(butterflies,"MonarchButterfly",home,monarch,Color("#302523"),.86)
  var pink := _nearby_flower(home,Plants.COMMON_MILKWEED)
  var orange := _nearby_flower(home,Plants.BUTTERFLY_WEED)
  if pink.is_finite() and orange.is_finite():
   butterflies.back().nectar_stops = PackedVector3Array([pink,orange])
 _process(0.0)

func _critter(label: String, index: int, home: Vector2, texture: Texture2D, width: float) -> Dictionary:
 var actor := _new_animal(label,index)
 var sprite := _flat_sprite(actor,texture,width/Sprites.SIZE,Sprites.FRAMES)
 return {"node":actor,"sprite":sprite,"home":home,"phase":index*1.14}

func _add_flier(group: Array[Dictionary], label: String, home: Vector2,
                texture: Texture2D, tone: Color, size: float) -> void:
 var actor := _winged_rig(label,group.size(),texture,tone,size)
 actor.home = home
 actor.phase = group.size()*2.37
 group.append(actor)

func _process(delta: float) -> void:
 seconds += delta
 _hop_crickets()
 _swim_water_bugs()
 _march_ants()
 _roll_pillbugs()
 _inch_worms()
 _fly(moths,true)
 _fly(butterflies,false)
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
  _surface_actor(actor.node,point,Vector2(-sin(angle),cos(angle))*reaches,.009)
  actor.sprite.frame = floori((seconds+actor.phase)*17.0)%Sprites.FRAMES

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

func _fly(group: Array[Dictionary], luna: bool) -> void:
 var period := 10.6 if luna else 8.4
 for actor in group:
  var time: float = seconds+actor.phase
  if actor.has("nectar_stops"):
   _visit_flowers(actor,time)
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

func _nearby_flower(home: Vector2, species: StringName) -> Vector3:
 var nearest := Vector3.INF
 var best_distance := 2.9*2.9
 for flower: Vector3 in meadow_flowers.get(species,PackedVector3Array()):
  var distance := home.distance_squared_to(Vector2(flower.x,flower.z))
  if distance<best_distance:
   nearest = flower
   best_distance = distance
 return nearest

func _visit_flowers(actor: Dictionary, time: float) -> void:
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
 point += Vector3(bank.x,.018+arc*.39,bank.y)
 var insect: Node3D = actor.node
 insect.position = point
 # Land facing along the approach and turn toward the next flower before liftoff.
 insect.rotation.y = _yaw(-direction)+PI*smoothstep(.80,NECTAR_STOP,beat)
 var wingbeat := sin(time*TAU*8.9)*.96
 _flap(actor.wings,lerpf(.96,wingbeat,smoothstep(.0,.25,arc)))

func _lake_spot(angle: float, radius: float) -> Vector2:
 var edge: Vector2 = shoreline_at.call(angle)
 return lake_center.lerp(edge,radius)

func _surface_actor(actor: Node3D, point: Vector2, heading: Vector2, lift: float) -> void:
 var bed: Transform3D = terrain_at.call(point)
 actor.transform = Transform3D(bed.basis*Basis(Vector3.UP,_yaw(heading)),bed.origin+Vector3.UP*lift)
