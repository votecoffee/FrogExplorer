extends RefCounted

# All coordinates are local to Woodland. The compressed layouts are based on
# Adirondack bedrock ridges and the barrier beach and inlet of Sodus Bay.
const MOUNTAIN_CENTER := Vector2(72,113)
const RIDGE_SCALE := Vector2(1.54,1.42)
const MOUNTAIN_RADII := Vector2(64,62)*RIDGE_SCALE
const MOUNTAIN_BOUNDS := Rect2(MOUNTAIN_CENTER-MOUNTAIN_RADII,MOUNTAIN_RADII*2.0)
const OVERLOOK := Vector2(65.84,108.74)
const RIDGE_MIXED := &"adirondack_ridge"
const RIDGE_CONIFERS := &"adirondack_spruce_fir"
const RIDGE_LEDGE := &"adirondack_ledge"
const RIDGE_LAKE := &"adirondack_mountain_lake"
const RIDGE_MEADOW := &"adirondack_meadow"
const OAK_OPENING := &"oak_opening"
const SPRUCE_FIR_HEIGHT := 13.5
const LEDGE_HEIGHT := 28.5
const BILBERRY_SLOPE := Vector2(93.8,125.1)
const BILBERRY_LEDGE := Vector2(67.688,114.42)
const MOUNTAIN_LAKE := Vector2(42,153)
const MOUNTAIN_LAKE_RADII := Vector2(24,17)
const MOUNTAIN_LAKE_LEVEL := 15.8
const MOUNTAIN_LAKE_LOOKOUT := Vector2(64,143)
const MOUNTAIN_COVE_LANDING := Vector2(62.78,149.15)
const MOUNTAIN_COVE_BOUNDS := Rect2(52,142.5,13.5,13)
const MOUNTAIN_LAKE_WAVE := .55
const FIRE_TOWER := OVERLOOK+Vector2(-4.8,1.9)
const FIRE_TOWER_TRAIL := OVERLOOK+Vector2(-2.6,1.5)
const LARGE_ANIMAL_MEADOW := Vector2(120,77)
const LARGE_ANIMAL_RADII := Vector2(26,19)
const MEADOW_LOOKOUT := Vector2(122.0,65.4)
const MEADOW_SWALE := Vector2(115.0,65.0)
const MEADOW_SWALE_RADII := Vector2(9.3,3.9)
const MEADOW_FLOWERS := Vector2(117.45,65.75)
const OAK_OPENING_CENTER := Vector2(-56,77)
const OAK_OPENING_RADII := Vector2(24,17)
const BAY_CENTER := Vector2(154,7)
const BAY_RADII := Vector2(30,20)
const BAY_BOUNDS := Rect2(117,-27,78,59)
const COAST_BOUNDS := Rect2(82,-235,153,470)
const WATER_BOUNDS := Rect2(28,-234,206,468)
const INLET_LAKE := Vector2(176,-29)
const INLET_BAY := Vector2(173,-1)
const BARRIER_BEACH := Vector2(146,-16)
const PLOVER_BEACH_WEST := 126.5
const PLOVER_BEACH_EAST := 138.4
const BACKSHORE_CENTER := Vector2(112.4,17.0)
const BACKSHORE_RADII := Vector2(18.8,13.8)
const BACKSHORE_BOUNDS := Rect2(BACKSHORE_CENTER-BACKSHORE_RADII,BACKSHORE_RADII*2.0)
const MOUNTAIN_APPROACH := [
 Vector2(4.1,8.78),Vector2(8,18),Vector2(20,29),Vector2(38,45),
 Vector2(68,49),Vector2(98,51),Vector2(132,59),Vector2(150,91),Vector2(156,133),
 Vector2(150.54,164.12)]
const LOWER_MOUNTAIN_TRAIL := [MOUNTAIN_APPROACH[6],MOUNTAIN_APPROACH[7],
 MOUNTAIN_APPROACH[8],MOUNTAIN_APPROACH[9]]
# Switchbacks climb toward the fire tower from the lower eastern shoulder.
const RIDGE_PATH := [
 Vector2(150.54,164.12),Vector2(138.22,154.18),Vector2(125.9,139.98),Vector2(115.12,113),Vector2(105.88,97.38),
 Vector2(96.64,94.54),Vector2(98.18,121.52),Vector2(88.94,134.3),Vector2(79.7,132.88),Vector2(76.62,118.68),OVERLOOK]
const RIDGE_GRADE := [.18,1.7,5.0,10.5,14.0,16.0,20.5,23.0,24.5,28.0,32.9]
const MOUNTAIN_LAKE_PATH := [RIDGE_PATH[7],Vector2(83,137),Vector2(70,139),MOUNTAIN_LAKE_LOOKOUT,
 Vector2(65,160),Vector2(74,177),Vector2(96,180),Vector2(123,175),RIDGE_PATH[0]]
const MOUNTAIN_LAKE_GRADES := [23.0,21.1,18.2,16.8,16.9,17.5,15.0,8.6,.18]
const OAK_OPENING_PATH := [Vector2(4.1,8.78),Vector2(1,17),Vector2(-12,31),Vector2(-28,45),
 Vector2(-39,62),Vector2(-47,70),OAK_OPENING_CENTER]
const BEACH_PATH := [
 Vector2(15,-4),Vector2(17,-.5),Vector2(18,3),Vector2(22,6),Vector2(30,5),Vector2(41,2),Vector2(48,11),Vector2(58,14),
 Vector2(75,13),Vector2(94,8),Vector2(106,5),Vector2(116,0),Vector2(124,-8),Vector2(136,-13),BARRIER_BEACH]
const MOUNTAIN_PATH_BOUNDS := Rect2(0,6,163,181)
const BEACH_PATH_BOUNDS := Rect2(12,-20,138,38)

static func mountain_contains(point: Vector2) -> bool:
 return mountain_weight(point)>.055

static func ridge_habitat(height: float) -> StringName:
 if height>=LEDGE_HEIGHT:
  return RIDGE_LEDGE
 return RIDGE_CONIFERS if height>=SPRUCE_FIR_HEIGHT else RIDGE_MIXED

static func ridge_contains(point: Vector2, terrain_at: Callable, habitat: StringName) -> bool:
 if not mountain_contains(point) or mountain_lake_contains(point) or mountain_meadow_contains(point):
  return false
 var support: Transform3D = terrain_at.call(point)
 return ridge_habitat(support.origin.y)==habitat

static func mountain_weight(point: Vector2) -> float:
 if not MOUNTAIN_BOUNDS.has_point(point):
  return 0.0
 return 1.0-smoothstep(.62,1.0,((point-MOUNTAIN_CENTER)/MOUNTAIN_RADII).length())

static func mountain_height(point: Vector2, base: float) -> float:
 var weight := mountain_weight(point)
 if weight<=0.0:
  return base
 var offset := ((point-MOUNTAIN_CENTER)/RIDGE_SCALE).rotated(-.56)
 var backbone := _ridge(offset,Vector2(-6,0),Vector2(49,32),22.2)
 var north_peak := _ridge(offset,Vector2(-22,-8),Vector2(27,23),9.8)
 var south_peak := _ridge(offset,Vector2(18,4),Vector2(24,25),7.4)
 var shoulder := _ridge(offset,Vector2(-1,6),Vector2(54,42),7.7)
 var gully := _ridge(offset,Vector2(5,-24),Vector2(6.8,19),3.1)
 var ledges := sin(offset.y*.86+offset.x*.31+.8*sin(offset.x*.43))*.44
 ledges += sin(offset.x*1.13-offset.y*.25)*.26
 var relief := maxf(north_peak,south_peak)+backbone+shoulder-gully+ledges
 var height := maxf(base+weight*relief,base)
 if Rect2(56,87,105,86).has_point(point):
  var route := _graded_path(point,RIDGE_PATH,RIDGE_GRADE)
  height = lerpf(height,route.y,1.0-smoothstep(1.88,8.7,route.x))
 if Rect2(59,130,99,57).has_point(point):
  var loop := _graded_path(point,MOUNTAIN_LAKE_PATH,MOUNTAIN_LAKE_GRADES)
  var branch := smoothstep(.0,4.2,_path_distance(point,RIDGE_PATH))
  height = lerpf(height,loop.y,branch*(1.0-smoothstep(1.12,5.8,loop.x)))
 var lake := mountain_lake_radius(point)
 if lake<1.72:
  var basin := MOUNTAIN_LAKE_LEVEL+lerpf(-4.35,1.65,smoothstep(.18,1.18,lake))
  basin += .13*sin(point.x*.47+point.y*.35)
  var margin := lerpf(MOUNTAIN_LAKE_LEVEL+.9,height,smoothstep(1.24,1.72,lake))
  height = lerpf(basin,maxf(height,margin),smoothstep(1.08,1.72,lake))
 if MOUNTAIN_COVE_BOUNDS.has_point(point):
  var across := point.y-149.0
  var bank := 61.9-.116*across*across+.13*sin(across*1.2)
  var shelf := MOUNTAIN_LAKE_LEVEL+clampf((point.x-bank)*.225,-1.65,1.04)
  var rim := smoothstep(52.0,56.0,point.x)*(1.0-smoothstep(63.1,65.5,point.x))
  height = lerpf(height,shelf,rim*(1.0-smoothstep(2.8,6.5,absf(across))))
 var clearing := opening_weight(point,LARGE_ANIMAL_MEADOW,LARGE_ANIMAL_RADII)
 height = lerpf(height,4.1+.7*sin(point.y*.09)+.44*cos(point.x*.12),clearing*.94)
 if clearing>0.0:
  var swale := ((point-MEADOW_SWALE).rotated(-.12)/MEADOW_SWALE_RADII).length()
  height -= clearing*.41*(1.0-smoothstep(.24,1.0,swale))
 if Rect2(129,56,34,116).has_point(point):
  var trail := _graded_path(point,LOWER_MOUNTAIN_TRAIL,[1.85,.60,.60,.18])
  var blend := smoothstep(0.0,5.0,point.distance_to(LOWER_MOUNTAIN_TRAIL[0]))
  height = lerpf(height,trail.y,blend*(1.0-smoothstep(1.4,5.5,trail.x)))
 return lerpf(height,32.93,1.0-smoothstep(3.3,8.0,point.distance_to(FIRE_TOWER)))

static func ridge_site(original: Vector2) -> Vector2:
 return MOUNTAIN_CENTER+(original+Vector2(170,165))*RIDGE_SCALE

static func mountain_lake_radius(point: Vector2) -> float:
 var offset := (point-MOUNTAIN_LAKE).rotated(-.21)/MOUNTAIN_LAKE_RADII
 return offset.length()/(1.0+.065*sin(offset.angle()*3.0)+.037*cos(offset.angle()*5.0))

static func mountain_lake_contains(point: Vector2) -> bool:
 return mountain_lake_radius(point)<1.26

static func opening_weight(point: Vector2, center: Vector2, radii: Vector2) -> float:
 var offset := (point-center)/radii
 return 1.0-smoothstep(.54,1.0,offset.length()+.055*sin(offset.angle()*5.0))

static func mountain_meadow_contains(point: Vector2) -> bool:
 return opening_weight(point,LARGE_ANIMAL_MEADOW,LARGE_ANIMAL_RADII)>.14

static func oak_opening_contains(point: Vector2) -> bool:
 return opening_weight(point,OAK_OPENING_CENTER,OAK_OPENING_RADII)>.14

static func _ridge(point: Vector2, center: Vector2, spread: Vector2, rise: float) -> float:
 return rise*(1.0-smoothstep(0.0,1.0,((point-center)/spread).length_squared()))

static func _graded_path(point: Vector2, path: Array, grades: Array) -> Vector2:
 var closest := INF
 var sum := 0.0
 var weighted_grade := 0.0
 for index in range(1,path.size()):
  var start: Vector2 = path[index-1]
  var finish: Vector2 = path[index]
  var nearest := Geometry2D.get_closest_point_to_segment(point,start,finish)
  var distance := nearest.distance_to(point)
  closest = minf(closest,distance)
  if distance>=8.7:
   continue
  # Blend across neighboring switchbacks so their shoulders meet without a wall.
  var weight := pow(1.0-smoothstep(1.88,8.7,distance),4.0)/(1.0+distance*distance)
  var fraction := start.distance_to(nearest)/start.distance_to(finish)
  weighted_grade += weight*lerpf(grades[index-1],grades[index],fraction)
  sum += weight
 return Vector2(closest,weighted_grade/sum if sum>0.0 else 0.0)

static func trail_cover(point: Vector2) -> float:
 var distance := INF
 if MOUNTAIN_PATH_BOUNDS.has_point(point):
  distance = minf(_path_distance(point,MOUNTAIN_APPROACH),
   minf(_path_distance(point,RIDGE_PATH),_path_distance(point,MOUNTAIN_LAKE_PATH)))
 if Rect2(-63,5,71,77).has_point(point):
  distance = minf(distance,_path_distance(point,OAK_OPENING_PATH))
 if BEACH_PATH_BOUNDS.has_point(point):
  distance = minf(distance,_path_distance(point,BEACH_PATH))
 return 1.0-smoothstep(.58,1.78,distance)

static func ridge_trail_distance(point: Vector2) -> float:
 return _path_distance(point,RIDGE_PATH)

static func _path_distance(point: Vector2, path: Array) -> float:
 var closest := INF
 for index in range(1,path.size()):
  var foot := Geometry2D.get_closest_point_to_segment(point,path[index-1],path[index])
  closest = minf(closest,point.distance_squared_to(foot))
 return sqrt(closest)

static func open_shore_z(x: float) -> float:
 return -20.0+2.7*sin((x-131.0)*.074)+1.1*sin(x*.141)

static func open_shore_distance(point: Vector2) -> float:
 var western_shore := 101.5+15.0*smoothstep(0.0,175.0,-point.y)
 western_shore -= 17.5*exp(-pow((point.y+24.0)/14.0,2.0))
 var coast := point.y+60.0
 var coves := 6.2*sin(coast*.061)+3.7*sin(coast*.115+.6)
 western_shore += coves*smoothstep(60.0,90.0,-point.y)
 var barrier_side := maxf(point.y-open_shore_z(point.x),western_shore-point.x)
 # A headland beyond the bay gives way to a continuous open shore beyond it.
 var east_shore := 195.0-24.0*smoothstep(23.0,87.0,point.y)
 east_shore += 3.1*sin(point.y*.042)+1.4*sin(point.y*.097)
 var outer_shore := maxf(east_shore-point.x,26.0-point.y)
 # Merge the outer lake around the far end of the barrier without a dry seam.
 outer_shore = minf(outer_shore,maxf(207.5-point.x,open_shore_z(point.x)-point.y))
 return minf(barrier_side,outer_shore)

static func bay_distance(point: Vector2) -> float:
 var relative := (point-BAY_CENTER)/BAY_RADII
 var angle := relative.angle()
 var bank := 1.0+.094*sin(angle*3.0+.74)+.049*cos(angle*5.0)
 return (relative.length()-bank)*BAY_RADII.y

static func inlet_distance(point: Vector2) -> float:
 return point.distance_to(Geometry2D.get_closest_point_to_segment(point,INLET_LAKE,INLET_BAY))-3.85

static func coast_distance(point: Vector2) -> float:
 return minf(open_shore_distance(point),minf(bay_distance(point),inlet_distance(point)))

static func bay_contains(point: Vector2) -> bool:
 return BAY_BOUNDS.has_point(point) and (bay_distance(point)<4.3 or inlet_distance(point)<4.0) \
  and open_shore_distance(point)>-3.25

static func backshore_cover(point: Vector2) -> float:
 if not BACKSHORE_BOUNDS.has_point(point):
  return 0.0
 var relative := (point-BACKSHORE_CENTER)/BACKSHORE_RADII
 var ragged_edge := .020*sin(point.x*.87+point.y*1.09)+.025*sin(point.x*.28-point.y*.51)
 var meadow := 1.0-smoothstep(.57,1.0,relative.length()+ragged_edge)
 return meadow*smoothstep(.9,3.1,bay_distance(point))

static func backshore_contains(point: Vector2) -> bool:
 return backshore_cover(point)>.12

static func beach_contains(point: Vector2) -> bool:
 return point.x>=113.0 and point.y>open_shore_z(point.x)-6.5 and point.y<0.0 and COAST_BOUNDS.has_point(point) \
  and coast_distance(point)>=-.14 and coast_distance(point)<7.2

static func plover_beach_contains(point: Vector2) -> bool:
 if point.x<PLOVER_BEACH_WEST or point.x>PLOVER_BEACH_EAST:
  return false
 var shore := open_shore_distance(point)
 return shore>=.29 and shore<=4.85 and beach_contains(point) and coast_distance(point)>=.29

static func dune_woodland_contains(point: Vector2) -> bool:
 var west := point.x>=112.0 and point.x<=132.0
 var east := point.x>=185.5 and point.x<=215.5
 if not (west or east) or point.y>=0.0:
  return false
 var offset := open_shore_distance(point)
 return offset>=5.5 and offset<=12.2 and bay_distance(point)>1.5 and inlet_distance(point)>6.0

static func shore_contains(point: Vector2) -> bool:
 return point.x>=99.0 and COAST_BOUNDS.has_point(point) and coast_distance(point)<12.0

static func coast_water_possible(point: Vector2) -> bool:
 return COAST_BOUNDS.has_point(point) and coast_distance(point)<2.1

static func sand_cover(point: Vector2) -> float:
 if point.x<103.0 or not COAST_BOUNDS.has_point(point):
  return 0.0
 var distance := coast_distance(point)
 var clean_strand := 1.0-smoothstep(3.6,10.1,distance)
 var foreshore := smoothstep(-12.0,-2.0,distance)
 var sheltered := smoothstep(-.5,5.5,bay_distance(point)) if point.y>0.0 else 1.0
 return foreshore*clean_strand*lerpf(.21,1.0,sheltered)*smoothstep(103.0,119.0,point.x)

static func coast_height(point: Vector2, base: float) -> float:
 if not COAST_BOUNDS.has_point(point):
  return base
 var open := open_shore_distance(point)
 var bay := bay_distance(point)
 var inlet := inlet_distance(point)
 var distance := minf(open,minf(bay,inlet))
 if distance>=17.0:
  return base
 var wave_grading := .027*sin(point.x*.43+point.y*.27)+.019*cos(point.x*.18-point.y*.67)
 var dune := smoothstep(1.6,3.6,distance)*(1.0-smoothstep(4.3,8.3,distance))
 dune *= (.43+.25*sin(point.x*.19)+.15*cos(point.x*.42))*smoothstep(111.0,135.0,point.x)
 var profile := maxf(.021,distance*(.142+wave_grading)+dune)
 if distance<0.0:
  var lake_bed := _depth(open,6.4,24.0,.102)
  var bay_bed := _depth(bay,2.15,16.0,.070)
  var channel_bed := _depth(inlet,1.32,4.0,.086)
  profile = minf(lake_bed,minf(bay_bed,channel_bed))
 var coastal := lerpf(profile,maxf(base,.10),smoothstep(7.4,17.0,distance))
 # The old lake is retained west of the opening into the larger water body.
 return lerpf(minf(base,coastal),coastal,smoothstep(96.0,109.0,point.x))

static func _depth(distance: float, basin: float, width: float, shelf: float) -> float:
 var submerged := maxf(0.0,-distance)
 return -basin*smoothstep(0.0,width,submerged)-shelf*minf(5.0,submerged)
