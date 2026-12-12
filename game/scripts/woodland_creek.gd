extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const REACH := Rect2(19.5,-16.0,17.1,20.0)
const SOURCE := 19.5
const MOUTH := 36.5
const WATER_START := 19.65
const WATER_END := 35.80
const SPRING_FACE := 20.18
const SPRING_POOL := 20.67
const SPRING_OUTLETS := [Vector2(-.41,.060),Vector2(-.11,.094),Vector2(.32,.072)]
const RIFFLES := [Vector2(22.05,.68),Vector2(25.37,.66),Vector2(29.75,.58),Vector2(32.46,.71)]
const GRAVEL_BARS := [Vector3(22.88,1.0,.95),Vector3(26.58,-1.0,1.07),
 Vector3(30.48,1.0,.78),Vector3(33.42,-1.0,.92)]

static func center(x: float) -> float:
 var reach := x-SOURCE
 return -2.2-.52*reach+.70*sin(.44*reach)+.32*sin(.89*reach)

static func width(x: float) -> float:
 return .95+.32*smoothstep(SOURCE,MOUTH,x)+.21*sin(x*.72)+.08*sin(x*1.51)

static func grade(x: float) -> float:
 # A sloping run between two short ledges, leveling out at the lake.
 return 1.06*(1.0-smoothstep(SOURCE,34.6,x))+.48*(1.0-smoothstep(24.6,25.8,x)) \
  +.32*(1.0-smoothstep(29.1,30.25,x))

static func bank_distance(point: Vector2) -> float:
 if not REACH.has_point(point):
  return INF
 return absf(point.y-center(point.x))/width(point.x)

static func contains_surface(point: Vector2) -> bool:
 return point.x>=WATER_START and point.x<WATER_END and bank_distance(point)<1.18

static func bank_height_point(x: float, side: float, height: float, terrain_at: Callable,
 band := Vector2(.57,1.15)) -> Vector2:
 var low := band.x
 var high := band.y
 var channel := center(x)
 var reach := width(x)*side
 for step in 8:
  var middle := (low+high)*.5
  var contact: Transform3D = terrain_at.call(Vector2(x,channel+reach*middle))
  if contact.origin.y<height:
   low = middle
  else:
   high = middle
 return Vector2(x,channel+reach*(low+high)*.5)

static func riffle_strength(x: float) -> float:
 var strength := 0.0
 for riffle: Vector2 in RIFFLES:
  strength = maxf(strength,1.0-smoothstep(.13,1.0,absf(x-riffle.x)/riffle.y))
 return strength

static func bar_strength(x: float, offset: float) -> float:
 var strength := 0.0
 for bar: Vector3 in GRAVEL_BARS:
  var along := (x-bar.x)/bar.z
  var across := (offset-bar.y*.91)/.42
  strength = maxf(strength,1.0-smoothstep(.16,1.0,Vector2(along,across).length()))
 return strength

static func carve(point: Vector2, land: float) -> float:
 if not REACH.has_point(point):
  return land
 var signed_offset := (point.y-center(point.x))/width(point.x)
 var offset := absf(signed_offset)
 if offset>=4.0:
  return land
 var upstream := smoothstep(SOURCE,21.15,point.x)
 var downstream := 1.0-smoothstep(34.5,MOUTH,point.x)
 var water := grade(point.x)
 var floodplain := water+.43+.11*sin(point.x*1.27+point.y*.63)
 var bench := 1.0-smoothstep(1.55,4.0,offset)
 # A low bench connects the stream banks to the hills beyond the scoured bed.
 land = lerpf(land,minf(land,floodplain),upstream*downstream*bench)
 var channel := 1.0-smoothstep(1.03,2.25,offset)
 var bed := water-.29-.070*sin(point.x*2.35+point.y*1.1)
 bed += .59*smoothstep(.28,1.12,offset)+.24*smoothstep(1.12,1.84,offset)
 # Low cobble sills and exposed bars leave deeper runs between them.
 var riffle := riffle_strength(point.x)
 var channel_center := 1.0-smoothstep(.24,.85,offset)
 bed += channel_center*(.079*riffle-.048*(1.0-riffle))
 var bar := bar_strength(point.x,signed_offset)
 var slope_break := smoothstep(.66,.93,offset)*(1.0-smoothstep(1.19,1.62,offset))
 var scallop := .081*sin(point.x*2.11+signed_offset*4.51)+.039*sin(point.x*5.17-signed_offset*2.9)
 bed += slope_break*scallop*(1.0-.72*bar)
 # Gravel rises from the submerged toe onto a gently inclined shelf at the inside bend.
 bed += .083*bar*(1.0-smoothstep(.80,1.05,offset))
 var shelf := water+.047+.135*smoothstep(.71,1.38,offset)
 bed = lerpf(bed,minf(bed,shelf),bar*.91)
 var shoulder := .42*(1.0-smoothstep(32.4,34.6,point.x))
 var slope := lerpf(land,minf(bed,land+shoulder),upstream*downstream*channel)
 # Cut a pocket where the spring spills out of the hillside and joins the main bed.
 var headwater := smoothstep(SOURCE,SPRING_FACE-.24,point.x)*(1.0-smoothstep(SPRING_POOL+.18,21.38,point.x))
 var basin := water+.42-.62*smoothstep(SPRING_FACE-.26,SPRING_POOL,point.x)
 basin += .57*smoothstep(.34,1.26,offset)+.033*sin(point.y*5.6+point.x*2.12)
 return lerpf(slope,minf(slope,basin),headwater*(1.0-smoothstep(.74,2.10,offset)))

static func sediment(point: Vector2, elevation: float) -> Vector2:
 if not REACH.has_point(point):
  return Vector2.ZERO
 var signed_offset := (point.y-center(point.x))/width(point.x)
 var offset := absf(signed_offset)
 if offset>=1.8:
  return Vector2.ZERO
 var fade := smoothstep(WATER_START,SPRING_POOL,point.x)*(1.0-smoothstep(34.05,35.75,point.x))
 var bar := bar_strength(point.x,signed_offset)
 var bank := 1.0-smoothstep(.065,.29,elevation-grade(point.x))
 var in_channel := 1.0-smoothstep(1.04,1.68,offset)
 var gravel := maxf(riffle_strength(point.x)*.87*(1.0-smoothstep(.78,1.42,offset)),bar)
 var apron := 1.0-smoothstep(.14,1.0,Vector2((point.x-SPRING_POOL)/.62,signed_offset/.94).length())
 gravel = maxf(gravel,.71*apron)
 return Vector2(fade*maxf(bank*in_channel,.86*bar),gravel*fade)

static func spring_rills(terrain_at: Callable, ledges: PackedVector3Array) -> ArrayMesh:
 var surface := Forms.start()
 const ROWS := 28
 const COLUMNS := 5
 for outlet in SPRING_OUTLETS.size():
  var channel: Vector2 = SPRING_OUTLETS[outlet]
  var points := PackedVector3Array()
  for row in ROWS+1:
   var t := float(row)/ROWS
   var x := lerpf(SPRING_FACE-.19+.033*outlet,SPRING_POOL+.14,t)
   var meander := (.027+.014*outlet)*sin(t*4.35+outlet*.69)
   for column in COLUMNS:
    var across := (float(column)/(COLUMNS-1)-.5)*2.0
    var z := center(x)+channel.x+meander+across*channel.y*(.69+.67*t)
    var terrain: Transform3D = terrain_at.call(Vector2(x,z))
    var water := grade(x)
    var top := maxf(terrain.origin.y,water)
    var from := Vector3(x,water+1.35,z)
    var to := Vector3(x,water-.18,z)
    for index in range(0,ledges.size(),3):
     var hit: Variant = Geometry3D.segment_intersects_triangle(from,to,ledges[index],ledges[index+1],ledges[index+2])
     if hit!=null:
      top = maxf(top,hit.y)
    points.append(Vector3(x,top+.016,z))
  # A flowing sheet spans narrow cracks and carries forward a little as it falls.
  var contacts := points.duplicate()
  for row in ROWS+1:
   var first := row*COLUMNS
   for column in COLUMNS:
    var index := first+column
    var near := maxf(contacts[first+maxi(0,column-1)].y,contacts[first+mini(COLUMNS-1,column+1)].y)
    var height := maxf(contacts[index].y,near-.062)
    if row>0:
     height = maxf(height,points[index-COLUMNS].y-.106)
    points[index].y = height
  var elapsed := PackedFloat32Array([0.0])
  for row in range(1,ROWS+1):
   var along := points[row*COLUMNS+2].distance_to(points[(row-1)*COLUMNS+2])
   elapsed.append(elapsed[-1]+along/.54)
  for row in ROWS:
   for column in COLUMNS-1:
    var first := row*COLUMNS+column
    var next := first+COLUMNS
    for index: int in [first,next,first+1,first+1,next,next+1]:
     var step := floori(float(index)/COLUMNS)
     var t := float(step)/ROWS
     var across := (float(index%COLUMNS)/(COLUMNS-1)-.5)*2.0
     var taper := (1.0-smoothstep(.53,1.0,absf(across)))
     taper *= smoothstep(0.0,.17,t)*(1.0-smoothstep(.81,1.0,t))
     var drop := smoothstep(.007,.065,absf(points[index].y-points[maxi(0,index-COLUMNS)].y))
     surface.set_color(Color(.46+.23*drop,taper,.18+.54*drop))
     surface.set_uv(Vector2(across*channel.y,points[index].x-SOURCE))
     surface.set_uv2(Vector2(elapsed[step]+outlet*.91,.54))
     surface.add_vertex(points[index])
 return Forms.finish(surface,null,true)

static func water_mesh(terrain_at: Callable) -> ArrayMesh:
 var surface := Forms.start()
 var rows := 136
 var segments := 10
 var points := PackedVector3Array()
 var colors := PackedColorArray()
 var uvs := PackedVector2Array()
 var travel := PackedVector2Array()
 var elapsed := 0.0
 var previous_center := Vector3.ZERO
 var previous_speed := .29
 for row in rows+1:
  var x := lerpf(SOURCE,MOUTH,float(row)/rows)
  var flow := grade(x)
  var drop := clampf((grade(x-.14)-grade(x+.14))/.28,0.0,1.0)
  var riffle := maxf(drop,riffle_strength(x)*.77)
  var speed := .27+.71*riffle
  var midpoint := Vector3(x,flow,center(x))
  if row>0:
   # Integrate the time along the curved channel so a crest slows down as it leaves a riffle.
   elapsed += midpoint.distance_to(previous_center)*.5*(1.0/previous_speed+1.0/speed)
  previous_center = midpoint
  previous_speed = speed
  var fade := smoothstep(WATER_START,SPRING_POOL-.25,x)*(1.0-smoothstep(34.55,WATER_END,x))
  for column in segments+1:
   var offset := lerpf(-1.18,1.18,float(column)/segments)
   var side := offset*width(x)
   var point := Vector2(x,midpoint.z+side)
   var bed: Transform3D = terrain_at.call(point)
   points.append(Vector3(x,flow+.008,point.y))
   colors.append(Color(clampf((flow-bed.origin.y)*2.2,0.0,1.0),fade,riffle))
   uvs.append(Vector2(side,x-SOURCE))
   travel.append(Vector2(elapsed,speed))
 for row in rows:
  for column in segments:
   var first := row*(segments+1)+column
   var next := first+segments+1
   for index: int in [first,next,first+1,first+1,next,next+1]:
    surface.set_color(colors[index])
    surface.set_uv(uvs[index])
    surface.set_uv2(travel[index])
    surface.add_vertex(points[index])
 return Forms.finish(surface,null,true)
