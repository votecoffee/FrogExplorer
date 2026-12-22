extends RefCounted

const Landforms = preload("res://scripts/woodland_landforms.gd")
const Gorge = preload("res://scripts/woodland_gorge.gd")
const Fen = preload("res://scripts/woodland_fen.gd")
const Wetlands = preload("res://scripts/woodland_wetlands.gd")
const TILE_SIZE := 36.0
const POND := Vector2(.54,3.98)
const POND_GATE := Vector2(7,0)
const CREEK_FORK := Vector2(22,-9.5)
const LAKE_TRAIL := [POND_GATE,Vector2(17,-5),CREEK_FORK,Vector2(29,-13.5),Vector2(33.7,-18.2)]
const BOG_GATE := Vector2(18.1,-37.6)
const BOG_VIEWING_SPOT := Vector2(19.15,-39.15)
const BACKSHORE := Vector2(112.55,14.25)
const CONNECTORS_START := Vector2(3.44,-33.75)
const CEDAR_APPROACH := Vector2(4.33,-30.5)
const WETLAND_LOOP := [CONNECTORS_START,Vector2(4.65,-37.9),Vector2(1,-43.1),
 Vector2(-6.5,-46.0),Vector2(1,-52),Vector2(9.5,-54),
 Vector2(15.4,-49.0),Vector2(21.4,-44.0),Vector2(22.6,-39.7),Vector2(23.15,-36.9)]
const GRADED_WETLAND_PATH := [CEDAR_APPROACH]+WETLAND_LOOP
const WETLAND_GRADES := [-1.27,.71,.48,.40,.60,.97,1.18,.67,.55,.44,.27]
const WETLAND_TREAD_BOUNDS := Rect2(-17.0,-61.0,44.0,32.0)

# Connector endpoints coincide with the main trail, existing trailheads or overlooks.
const CONNECTORS := {
 &"pond_east":[POND,Vector2(2.9,4.2),Vector2(4.7,3.9),Vector2(6.0,2.75),POND_GATE],
 &"pond_west":[POND,Vector2(-1.45,4.33),Vector2(-2.7,3.95),Vector2(-4.75,3.1),Vector2(-6.0,1.55),Vector2(-6.5,-.9),Vector2(-7,-4)],
 &"pond_meadow":[POND,Vector2(1.54,5.13),Vector2(1.63,6.25),Vector2(2.67,7.09),Vector2(4.1,8.78)],
 &"fen_link":[POND_GATE,Vector2(6.5,-2.4),Vector2(5.63,-4.3),Vector2(4.4,-6.1),Fen.TRAIL[0]],
 &"fen_cedar":[Fen.TRAIL[-1],Vector2(4.55,-23.5),Vector2(4.57,-27.0),CEDAR_APPROACH,CONNECTORS_START],
 &"fen_marsh":[Fen.TRAIL[2],Vector2(13.4,-17.3),Vector2(17.3,-18.55),Vector2(21.9,-20.5),Vector2(25,-21.7),Wetlands.REED_LOOKOUT],
 &"marsh_gorge":[Wetlands.REED_LOOKOUT,Vector2(29.60,-22.2),Vector2(32.35,-24),Vector2(32.9,-28),Vector2(31.8,-32),Gorge.PATH[0]],
 &"gorge_bog":[Gorge.PATH[0],Vector2(25.6,-37.7),Vector2(23.15,-36.9),Vector2(20.35,-36.78),BOG_GATE],
 &"bog_overlook":[BOG_GATE,Vector2(18.87,-38.54),Vector2(19.24,-39.36)],
 &"bog_swamp":[BOG_GATE,Vector2(16.1,-37.1),Vector2(14.04,-37.2)],
 &"coast_meadow":[Landforms.BEACH_PATH[10],Vector2(107.9,8.45),Vector2(110.85,11.5),BACKSHORE],
 &"meadow_bay":[BACKSHORE,Vector2(116.55,12.2),Vector2(119.7,10.1),Vector2(123.0,8.7)],
 &"dune_view":[Landforms.BEACH_PATH[12],Vector2(125.9,-9.75),Vector2(127.4,-11.05),Vector2(130.2,-12.3)],
 &"creek_view":[CREEK_FORK,Vector2(22.65,-7.0),Vector2(23.45,-5.58),Vector2(24.0,-5.10)],
 &"wetland_loop":WETLAND_LOOP,
 &"fire_tower":[Landforms.OVERLOOK,Landforms.FIRE_TOWER_TRAIL],
 &"mountain_cove":[Landforms.MOUNTAIN_LAKE_LOOKOUT,Vector2(63.25,146.1),Landforms.MOUNTAIN_COVE_LANDING],
 &"mountain_meadow":[Landforms.MOUNTAIN_APPROACH[6],Vector2(127.2,62.1),Landforms.MEADOW_LOOKOUT],
 &"north_shore":[Landforms.BEACH_PATH[8],Vector2(101,32),Vector2(129,39),Vector2(145,48),
  Vector2(155,65),Vector2(158,88),Vector2(159,111),Landforms.MOUNTAIN_APPROACH[8]],
}

# Each arm points from the junction to the next waypoint on the named route.
# The stake sits beside the tread so the intersection stays open.
const WAYPOSTS := {
 &"vernal_pond":[POND,Vector2(.04,4.72),[
  ["Woodland Lake",CONNECTORS.pond_east[1]],["Adirondacks & Oak Opening",CONNECTORS.pond_meadow[1]]]],
 &"meadow_fork":[Landforms.MOUNTAIN_APPROACH[0],Landforms.MOUNTAIN_APPROACH[0]+Vector2(1.05,.87),[
  ["Adirondack Ridge",Landforms.MOUNTAIN_APPROACH[1]],["Oak Opening",Landforms.OAK_OPENING_PATH[1]],
  ["Vernal Pond",CONNECTORS.pond_meadow[-2]]]],
 &"pond_gate":[POND_GATE,Vector2(7.23,-1.23),[
  ["Vernal Pond",CONNECTORS.pond_east[-2]],["Marl Fen",CONNECTORS.fen_link[1]],["Woodland Lake",Vector2(17,-5)]]],
 &"coast_fork":[Landforms.BEACH_PATH[0],Vector2(15.0,-2.85),[
  ["Woodland Lake",Vector2(17,-5)],["Barrier Bay",Landforms.BEACH_PATH[1]],["Vernal Pond",POND_GATE]]],
 &"creek_fork":[CREEK_FORK,Vector2(22.1,-8.62),[
  ["Woodland Creek",CONNECTORS.creek_view[1]],["Woodland Lake",Vector2(29,-13.5)],["Vernal Pond",Vector2(17,-5)]]],
 &"marsh_fork":[Wetlands.TRAIL[0],Vector2(27.10,-13.15),[
  ["Marsh & Maple Swamp",Wetlands.TRAIL[1]],["Woodland Lake",Vector2(33.7,-18.2)],["Vernal Pond",CREEK_FORK]]],
 &"fen_fork":[Fen.TRAIL[2],Vector2(8.08,-15.38),[
  ["Marl Fen & Cedar Swamp",Fen.TRAIL[3]],["Woodland Marsh",CONNECTORS.fen_marsh[1]],["Vernal Pond",Fen.TRAIL[1]]]],
 &"marl_fen":[Fen.TRAIL[-1],Vector2(4.95,-21.05),[
  ["Northern White Cedar Swamp",CONNECTORS.fen_cedar[1]],["Vernal Pond",Fen.TRAIL[-2]]]],
 &"cedar_loop":[CONNECTORS_START,Vector2(2.71,-33.75),[
  ["Wetland Loop & Bog",WETLAND_LOOP[1]],["Marl Fen",CONNECTORS.fen_cedar[-2]]]],
 &"wetland_east":[WETLAND_LOOP[-1],Vector2(23.78,-37.52),[
  ["Wetland Loop & Fen",WETLAND_LOOP[-2]],["Gorge",CONNECTORS.gorge_bog[1]],["Bog",CONNECTORS.gorge_bog[-2]]]],
 &"reed_lookout":[Wetlands.REED_LOOKOUT,Vector2(27.64,-22.1),[
  ["Marl Fen",CONNECTORS.fen_marsh[-2]],["Gorge, Bog & Swamp",CONNECTORS.marsh_gorge[1]],
  ["Woodland Lake Trail",Wetlands.TRAIL[-2]]]],
 &"gorge_fork":[Gorge.PATH[0],Vector2(29.9,-37.43),[
  ["Genesee River Gorge",Gorge.PATH[1]],["Sphagnum Bog & Maple Swamp",CONNECTORS.gorge_bog[1]],
  ["Woodland Marsh",CONNECTORS.marsh_gorge[-2]]]],
 &"bog_gate":[BOG_GATE,Vector2(18.14,-37.24),[
  ["Bog Overlook",CONNECTORS.bog_overlook[1]],["Maple Swamp",CONNECTORS.bog_swamp[1]],
  ["Gorge & Marsh",CONNECTORS.gorge_bog[-2]]]],
 &"ridge_approach":[Landforms.MOUNTAIN_APPROACH[3],Landforms.MOUNTAIN_APPROACH[3]+Vector2(-.9,1),[
  ["Adirondack Ridge",Landforms.MOUNTAIN_APPROACH[4]],["Vernal Pond",Landforms.MOUNTAIN_APPROACH[2]]]],
 &"mountain_meadow":[Landforms.MOUNTAIN_APPROACH[6],Landforms.MOUNTAIN_APPROACH[6]+Vector2(.08,-1.21),[
  ["Meadow Overlook",CONNECTORS.mountain_meadow[1]],["Ridge Trailhead",Landforms.MOUNTAIN_APPROACH[7]],
  ["Vernal Pond",Landforms.MOUNTAIN_APPROACH[5]]]],
 &"ridge_switchbacks":[Landforms.RIDGE_PATH[0],Landforms.RIDGE_PATH[0]+Vector2(1.1,0),[
  ["Spruce–Fir Forest & Fire Tower",Landforms.RIDGE_PATH[1]],["Mountain Lake",Landforms.MOUNTAIN_LAKE_PATH[-2]],
  ["Vernal Pond",Landforms.MOUNTAIN_APPROACH[-2]]]],
 &"mountain_lake":[Landforms.RIDGE_PATH[7],Landforms.RIDGE_PATH[7]+Vector2(-.4,-1.1),[
  ["Mountain Lake",Landforms.MOUNTAIN_LAKE_PATH[1]],["Fire Tower",Landforms.RIDGE_PATH[8]]]],
 &"mountain_cove":[Landforms.MOUNTAIN_LAKE_LOOKOUT,Landforms.MOUNTAIN_LAKE_LOOKOUT+Vector2(.73,-.57),[
  ["Shallow Cove",CONNECTORS.mountain_cove[1]],["Fire Tower",Landforms.MOUNTAIN_LAKE_PATH[2]],
  ["Ridge Trailhead",Landforms.MOUNTAIN_LAKE_PATH[4]]]],
 &"backshore_fork":[Landforms.BEACH_PATH[10],Vector2(105.95,6.02),[
  ["Backshore Meadow",CONNECTORS.coast_meadow[1]],["Barrier Beach",Landforms.BEACH_PATH[11]],
  ["Woodland Lake",Landforms.BEACH_PATH[9]]]],
 &"north_shore_fork":[Landforms.BEACH_PATH[8],Landforms.BEACH_PATH[8]+Vector2(-.6,.9),[
  ["Lake Ontario & Adirondacks",CONNECTORS.north_shore[1]],["Barrier Bay",Landforms.BEACH_PATH[9]],
  ["Woodland Lake",Landforms.BEACH_PATH[7]]]],
 &"backshore_meadow":[BACKSHORE,Vector2(112.78,13.38),[
  ["Barrier Bay Lookout",CONNECTORS.meadow_bay[1]],["Shore Trail",CONNECTORS.coast_meadow[-2]]]],
 &"dune_fork":[Landforms.BEACH_PATH[12],Vector2(123.18,-8.48),[
  ["Dune Woodland & Quiet Shore",CONNECTORS.dune_view[1]],["Barrier Beach",Landforms.BEACH_PATH[13]],
  ["Backshore Meadow",Landforms.BEACH_PATH[11]]]],
}

static var _connector_tiles := {}
static var _scenery_tiles := {}

static func routes() -> Array:
 return CONNECTORS.values()+[LAKE_TRAIL,Wetlands.TRAIL,Fen.TRAIL,Gorge.PATH,
  Landforms.MOUNTAIN_APPROACH,Landforms.RIDGE_PATH,Landforms.MOUNTAIN_LAKE_PATH,
  Landforms.OAK_OPENING_PATH,Landforms.BEACH_PATH]

static func wetland_tread(point: Vector2, height: float) -> float:
 if not WETLAND_TREAD_BOUNDS.has_point(point):
  return height
 var closest := INF
 var grade := height
 for index in range(1,GRADED_WETLAND_PATH.size()):
  var a: Vector2 = GRADED_WETLAND_PATH[index-1]
  var b: Vector2 = GRADED_WETLAND_PATH[index]
  var foot := Geometry2D.get_closest_point_to_segment(point,a,b)
  var distance := foot.distance_to(point)
  if distance<closest:
   closest = distance
   grade = lerpf(WETLAND_GRADES[index-1],WETLAND_GRADES[index],a.distance_to(foot)/a.distance_to(b))
 var shoulder := lerpf(1.4,2.5,1.0-smoothstep(-40.0,-37.0,point.y))
 var tread := 1.0-smoothstep(.77,shoulder,closest)
 # Carry the trail cut across the west slope without grading up low wet ground.
 var west := 1.0-smoothstep(-7.9,-2.3,point.x)
 var cut := smoothstep(.90,4.5,height-grade)
 var footslope := 1.0-smoothstep(.77,lerpf(shoulder,9.4,west),closest)
 var entry := 1.0-smoothstep(CEDAR_APPROACH.y,WETLAND_TREAD_BOUNDS.end.y,point.y)
 return lerpf(height,grade,entry*lerpf(tread,footslope,cut))

static func connector_distance(point: Vector2) -> float:
 _index_routes()
 return _distance(point,_connector_tiles.get(_tile(point),[]))

static func cover(point: Vector2) -> float:
 _index_routes()
 var tile := _tile(point)
 var distance := minf(_distance(point,_scenery_tiles.get(tile,[])),_distance(point,_connector_tiles.get(tile,[])))
 return 1.0-smoothstep(.57,1.52,distance)

static func crosses_tile(area: Rect2) -> bool:
 _index_routes()
 var tile := _tile(area.get_center())
 return _connector_tiles.has(tile) or _scenery_tiles.has(tile)

static func _tile(point: Vector2) -> Vector2i:
 return Vector2i((point/TILE_SIZE+Vector2.ONE*.5).floor())

static func _distance(point: Vector2, segments: Array) -> float:
 var nearest := INF
 for segment: Vector4 in segments:
  var a := Vector2(segment.x,segment.y)
  var b := Vector2(segment.z,segment.w)
  nearest = minf(nearest,point.distance_squared_to(Geometry2D.get_closest_point_to_segment(point,a,b)))
 return sqrt(nearest)

static func _index_routes() -> void:
 if not _connector_tiles.is_empty():
  return
 for path: Array in CONNECTORS.values():
  _index_path(path,_connector_tiles)
 for path: Array in [Landforms.MOUNTAIN_APPROACH,Landforms.RIDGE_PATH,Landforms.MOUNTAIN_LAKE_PATH,
  Landforms.OAK_OPENING_PATH,Landforms.BEACH_PATH]:
  _index_path(path,_scenery_tiles)

static func _index_path(path: Array, tiles: Dictionary) -> void:
 for index in range(1,path.size()):
  var a: Vector2 = path[index-1]
  var b: Vector2 = path[index]
  var bounds := Rect2(a,Vector2.ZERO).expand(b).grow(2.0)
  var first := _tile(bounds.position)
  var last := _tile(bounds.end)
  for z in range(first.y,last.y+1):
   for x in range(first.x,last.x+1):
    var list: Array = tiles.get_or_add(Vector2i(x,z),[])
    list.append(Vector4(a.x,a.y,b.x,b.y))
