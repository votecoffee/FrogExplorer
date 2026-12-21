extends RefCounted

enum Medium { LAND, AIR, SURFACE, SUBMERGED, BED, WATER, SHORE }

const ZONES := "res://data/woodland_habitats.json"
const DEFAULT_ZONE := &"hardwood_forest"
# Player-facing labels and the ambience mixed underneath the existing
# positional animal sounds. Keep the NPC region IDs stable.
const PRESENTATION := {
 &"hardwood_forest":["Hardwood Forest",&"forest"],
 &"pond_marsh":["Vernal Pond",&"wetland"],
 &"woodland_marsh":["Woodland Marsh",&"wetland"],
 &"maple_swamp":["Maple Swamp",&"wetland"],
 &"sphagnum_bog":["Sphagnum Bog",&"wetland"],
 &"marl_fen":["Marl Fen",&"wetland"],
 &"northern_white_cedar_swamp":["Northern White Cedar Swamp",&"wetland"],
 &"pond_meadow":["Pond Meadow",&"meadow"],
 &"woodland_creek":["Woodland Creek",&"creek"],
 &"genesee_gorge":["Genesee River Gorge",&"creek"],
 &"woodland_lakeshore":["Woodland Lake",&"wetland"],
 &"adirondack_ridge":["Adirondack Mixed Woods",&"forest"],
 &"adirondack_spruce_fir":["Adirondack Spruce–Fir Forest",&"ridge"],
 &"adirondack_ledge":["Adirondack Ledges",&"ridge"],
 &"adirondack_mountain_lake":["Adirondack Mountain Lake",&"wetland"],
 &"adirondack_meadow":["Adirondack Meadow",&"meadow"],
 &"oak_opening":["Oak Opening",&"meadow"],
 &"ontario_quiet_shore":["Quiet Shore",&"shore"],
 &"ontario_dune_woodland":["Dune Woodland",&"forest"],
 &"ontario_barrier_beach":["Barrier Beach",&"shore"],
 &"ontario_backshore_meadow":["Backshore Meadow",&"meadow"],
 &"ontario_barrier_bay":["Barrier Bay",&"wetland"],
 &"lake_ontario_shore":["Lake Ontario Shore",&"shore"],
}
const SWEEP_STEP := .12
const LAND_EDGES := [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN,
 Vector2(.707,.707),Vector2(.707,-.707),Vector2(-.707,.707),Vector2(-.707,-.707)]
# The first number is a foot/body margin for land animals, a vertical margin
# for fliers, or a minimum depth for animals that live in the water.
const MOVEMENT := {
 "EasternCottontail": [Medium.LAND,.20], "WhiteTailedDeer": [Medium.LAND,.45],
 "Opossum": [Medium.LAND,.26], "Chipmunk": [Medium.LAND,.12],
 "BankSquirrel": [Medium.LAND,.15], "BlackRatSnake": [Medium.LAND,.07],
 "FourToedSalamander": [Medium.LAND,.015], "FourToedSalamanderClutch": [Medium.SHORE,0.0],
 "FourToedSalamanderBrooder": [Medium.SHORE,0.0],
 "SpottedSalamander": [Medium.LAND,.08], "Cricket": [Medium.LAND,.05],
 "BeachTigerBeetle": [Medium.LAND,.044],
 "Ant": [Medium.LAND,.024], "RolyPoly": [Medium.LAND,.04], "Earthworm": [Medium.LAND,.06],
 "NorthernWaterthrush": [Medium.SHORE,0.0], "RedWingedBlackbird": [Medium.AIR,.050],
 "Chickadee": [Medium.AIR,.06], "BorealChickadee": [Medium.AIR,.06], "Dragonfly": [Medium.AIR,.10],
 "EbonyJewelwing": [Medium.AIR,.018], "TigerSwallowtail": [Medium.AIR,.055], "LunaMoth": [Medium.AIR,.055],
 "CanadianTigerSwallowtail": [Medium.AIR,.055],
 "MonarchButterfly": [Medium.AIR,.055], "BaltimoreCheckerspot": [Medium.AIR,.016], "Fly": [Medium.AIR,.009],
 "CommonEasternBumbleBee": [Medium.AIR,.010],
 "TricoloredBumbleBee": [Medium.AIR,.010],
 "RingBilledGull": [Medium.AIR,.06],
 "NorthernHarrier": [Medium.AIR,.40],
 "Woodpecker": [Medium.AIR,.06],
 "Duck": [Medium.SURFACE,.075], "Goose": [Medium.SURFACE,.075],
 "WaterStrider": [Medium.SURFACE,.012],
 "Perch": [Medium.SUBMERGED,.27], "Shiner": [Medium.SUBMERGED,.27],
 "Crawdad": [Medium.BED,.10], "WaterBug": [Medium.SUBMERGED,.045],
 "Muskrat": [Medium.WATER,.11],
 "CommonLoon": [Medium.WATER,.90],
 # These characters already move across the waterline in specific phases.
 "GreatBlueHeron": [Medium.SHORE,0.0], "BeltedKingfisher": [Medium.SHORE,0.0],
 "DoubleCrestedCormorant": [Medium.SHORE,0.0],
 "CommonTern": [Medium.SHORE,0.0],
 "PipingPlover": [Medium.SHORE,0.0],
 "PaintedTurtle": [Medium.SHORE,0.0], "GreenFrog": [Medium.SHORE,0.0],
 "GreenFrogSpawn": [Medium.SURFACE,.012], "WoodFrogSpawn": [Medium.SURFACE,.012],
 "WoodFrog": [Medium.SHORE,0.0]
}

var world: Node3D
var water_at: Callable
var bed_at: Callable
var terrain_at: Callable
var regions: Array[Dictionary] = []

func read_regions(path: String = ZONES) -> void:
 if not FileAccess.file_exists(path):
  return
 var source: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
 if not source is Dictionary or source.get("version")!=1 or not source.get("regions") is Array:
  return
 for region in source.regions:
  if not region is Dictionary or not region.get("polygon") is Array:
   continue
  var polygon := PackedVector2Array()
  for vertex in region.polygon:
   if vertex is Array and vertex.size()==2 and _number(vertex[0]) and _number(vertex[1]):
    polygon.append(Vector2(float(vertex[0]),float(vertex[1])))
  if polygon.size()==region.polygon.size() and polygon.size()>=3:
   register_polygon(StringName(str(region.get("id",""))),str(region.get("type","")),polygon)

static func _number(value: Variant) -> bool:
 return (value is float or value is int) and is_finite(float(value))

func register_polygon(id: StringName, habitat_type: String, polygon: PackedVector2Array) -> void:
 if id.is_empty() or id==DEFAULT_ZONE or habitat_type.is_empty() or Geometry2D.triangulate_polygon(polygon).is_empty():
  return
 register_region(id,habitat_type,func(point: Vector2) -> bool:
  return Geometry2D.is_point_in_polygon(point,polygon))

# Map generators can supply the same containment test they use to place plants.
# Named regions are checked in registration order before the forest fallback.
func register_region(id: StringName, habitat_type: String, contains: Callable) -> void:
 if id.is_empty() or id==DEFAULT_ZONE or habitat_type.is_empty() or not contains.is_valid():
  return
 for region in regions:
  if region.id==id:
   return
 regions.append({"id":id,"type":habitat_type,"contains":contains})

func region_at(point: Vector2) -> StringName:
 var index := _region_index(point)
 return DEFAULT_ZONE if index<0 else regions[index].id

func _region_index(point: Vector2) -> int:
 for index in regions.size():
  if regions[index].contains.call(point):
   return index
 return -1

func _assigned_region(point: Vector2, id: StringName) -> int:
 if id==DEFAULT_ZONE:
  return -1
 if not id.is_empty():
  for index in regions.size():
   if regions[index].id==id:
    return index
 return _region_index(point)

func _inside_region(point: Vector2, zone: int) -> bool:
 if zone<0:
  return _region_index(point)<0
 return regions[zone].contains.call(point)

func update(resident: Dictionary) -> void:
 var subject: Node3D = resident.node
 if not is_instance_valid(subject) or not subject.is_visible_in_tree():
  return
 if resident.get("blocked",false):
  subject.hide()
  return
 var pose := world.to_local(subject.global_position)
 var desired := Vector2(pose.x,pose.z)
 if not resident.has("zone"):
  var zone := _assigned_region(desired,StringName(resident.get("habitat_id","")))
  resident.zone = zone
  resident.rule = MOVEMENT.get(resident.species,[Medium.SHORE,0.0])
  subject.set_meta("habitat_id",DEFAULT_ZONE if zone<0 else regions[zone].id)
  subject.set_meta("habitat_type","hardwood_forest" if zone<0 else regions[zone].type)
  resident.safe = _find_start(desired,zone,resident.rule)
  if not resident.safe.is_finite():
   resident.blocked = true
   subject.hide()
   return
 var point := _sweep(resident.safe,desired,resident.zone,resident.rule)
 resident.safe = point
 var revised := Vector3(point.x,pose.y,point.y)
 var rule: Array = resident.rule
 var margin: float = rule[1]
 match rule[0]:
  Medium.LAND:
   if not point.is_equal_approx(desired):
    revised.y += _terrain_height(point)-_terrain_height(desired)
  Medium.AIR:
   var floor: float = bed_at.call(point)
   if pose.y<floor+margin+.14:
    floor = _terrain_height(point)
   revised.y = maxf(pose.y,maxf(floor,water_at.call(point))+margin)
  Medium.SURFACE:
   var water: float = water_at.call(point)
   revised.y = clampf(pose.y,water-.024,water+.12)
  Medium.WATER:
   var water: float = water_at.call(point)
   revised.y = clampf(pose.y,float(bed_at.call(point))+.02,water+.08)
  Medium.SUBMERGED,Medium.BED:
   var water: float = water_at.call(point)
   var floor: float = bed_at.call(point)
   if rule[0]==Medium.BED and not point.is_equal_approx(desired):
    revised.y += floor-float(bed_at.call(desired))
   revised.y = clampf(revised.y,floor-.004,water-.015)
 if not revised.is_equal_approx(pose):
  subject.global_position = world.to_global(revised)

func _terrain_height(point: Vector2) -> float:
 var pose: Transform3D = terrain_at.call(point)
 return pose.origin.y

func _allows(point: Vector2, zone: int, rule: Array) -> bool:
 if not _inside_region(point,zone):
  return false
 var margin: float = rule[1]
 match rule[0]:
  Medium.LAND:
   if is_finite(water_at.call(point)):
    return false
   for direction: Vector2 in LAND_EDGES:
    if is_finite(water_at.call(point+direction*margin)):
     return false
  Medium.SURFACE,Medium.SUBMERGED,Medium.BED,Medium.WATER:
   var water: float = water_at.call(point)
   return is_finite(water) and water-float(bed_at.call(point))>=margin
 return true

func land_patrol_home(home: Vector2, radii: Vector2, species: String) -> Vector2:
 var rule: Array = MOVEMENT[species]
 var zone := _region_index(home)
 if _fits_land_patrol(home,radii,zone,rule):
  return home
 # Move the entire orbit inland so the animal can still complete its patrol.
 for ring in range(1,13):
  for direction in 16:
   var candidate := home+Vector2.from_angle(direction*TAU/16.0)*ring*.20
   if _fits_land_patrol(candidate,radii,zone,rule):
    return candidate
 return home

func _fits_land_patrol(center: Vector2, radii: Vector2, zone: int, rule: Array) -> bool:
 if not _allows(center,zone,rule):
  return false
 for sample in 20:
  var point := center+Vector2.from_angle(sample*TAU/20.0)*radii
  if not _allows(point,zone,rule):
   return false
 return true

func _find_start(point: Vector2, zone: int, rule: Array) -> Vector2:
 if _allows(point,zone,rule):
  return point
 # Resolve a spawn beside a boundary without reassigning it to a different area.
 for ring in range(1,13):
  for direction in 16:
   var probe := point+Vector2.from_angle(direction*TAU/16.0)*ring*.16
   if _allows(probe,zone,rule):
    return probe
 return Vector2.INF

func _sweep(from: Vector2, target: Vector2, zone: int, rule: Array) -> Vector2:
 if from.is_equal_approx(target):
  return from
 var steps := maxi(1,ceili(from.distance_to(target)/SWEEP_STEP))
 var allowed := from
 for step in range(1,steps+1):
  var next := from.lerp(target,float(step)/steps)
  if not _allows(next,zone,rule):
   # Stop at the first boundary, even with valid ground on the other side.
   for probe in 5:
    var middle := allowed.lerp(next,.5)
    if _allows(middle,zone,rule):
     allowed = middle
    else:
     next = middle
   return allowed
  allowed = next
 return allowed
