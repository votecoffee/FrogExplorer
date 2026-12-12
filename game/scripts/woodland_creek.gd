extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const REACH := Rect2(19.5,-16.0,17.1,20.0)
const SOURCE := 19.5
const MOUTH := 36.5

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

static func carve(point: Vector2, land: float) -> float:
 var offset := bank_distance(point)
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
 var shoulder := .42*(1.0-smoothstep(32.4,34.6,point.x))
 return lerpf(land,minf(bed,land+shoulder),upstream*downstream*channel)

static func sediment(point: Vector2, elevation: float) -> float:
 var offset := bank_distance(point)
 if offset>=1.8:
  return 0.0
 var fade := smoothstep(19.70,21.00,point.x)*(1.0-smoothstep(34.05,35.75,point.x))
 var wet := 1.0-smoothstep(.045,.32,elevation-grade(point.x))
 return fade*wet*(1.0-smoothstep(1.02,1.8,offset))

static func water_mesh(terrain_at: Callable) -> ArrayMesh:
 var surface := Forms.start()
 var rows := 136
 var segments := 10
 var points := PackedVector3Array()
 var colors := PackedColorArray()
 var uvs := PackedVector2Array()
 for row in rows+1:
  var x := lerpf(SOURCE,MOUTH,float(row)/rows)
  var flow := grade(x)
  var drop := clampf((grade(x-.14)-grade(x+.14))/.28,0.0,1.0)
  var fade := smoothstep(19.65,21.0,x)*(1.0-smoothstep(34.55,35.80,x))
  for column in segments+1:
   var offset := lerpf(-1.18,1.18,float(column)/segments)
   var side := offset*width(x)
   var point := Vector2(x,center(x)+side)
   var bed: Transform3D = terrain_at.call(point)
   points.append(Vector3(x,flow+.008,point.y))
   colors.append(Color(clampf((flow-bed.origin.y)*2.2,0.0,1.0),fade,drop))
   uvs.append(Vector2(side,x-SOURCE))
 for row in rows:
  for column in segments:
   var first := row*(segments+1)+column
   var next := first+segments+1
   for index: int in [first,next,first+1,first+1,next,next+1]:
    surface.set_color(colors[index])
    surface.set_uv(uvs[index])
    surface.add_vertex(points[index])
 return Forms.finish(surface,null,true)
