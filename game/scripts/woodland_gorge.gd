extends RefCounted
## A compressed Genesee River reach with riffles, gravel shelves and wooded rims.
const Forms = preload("res://scripts/woodland_forms.gd")
const REGION := &"genesee_gorge"
const AREA := Rect2(24.0,-119.0,53.0,77.0)
const HEAD := -114.0
const MOUTH := -43.0
const OVERLOOK := Vector2(41.6,-68.0)
const PATH := [Vector2(29.0,-37.0),Vector2(37.0,-47.0),Vector2(36.5,-55.0),Vector2(37.8,-62.5),OVERLOOK]
const PATH_GRADES := [.12,5.2,5.8,6.5,7.1]
const RIFFLES := [-103.0,-88.0,-70.0,-56.0]

static func center(z: float) -> float:
 var t := clampf((z-HEAD)/(MOUTH-HEAD),0.0,1.0)
 return lerpf(50.0,62.5,t)+4.5*sin(t*TAU*1.21)-2.0*sin(t*TAU*2.03)

static func width(z: float) -> float:
 return 3.05+.52*sin((z-HEAD)*.27)+1.55*smoothstep(-51.0,MOUTH,z)

static func grade(z: float) -> float:
 var rise := .038*maxf(0.0,-50.0-z)
 for sill: float in RIFFLES:
  rise += .17*(1.0-smoothstep(sill-.74,sill+.84,z))
 return rise

static func bank_point(z: float, across: float) -> Vector2:
 return Vector2(center(z)+across*width(z),z)

static func contains(point: Vector2) -> bool:
 return AREA.has_point(point) and point.y>=HEAD and point.y< -46.0 and absf(point.x-center(point.y))<13.8

static func water_possible(point: Vector2) -> bool:
 return AREA.has_point(point) and point.y>HEAD+.4 and point.y<MOUTH and absf(point.x-center(point.y))<width(point.y)*1.21

static func riffle(z: float) -> float:
 var strength := 0.0
 for sill: float in RIFFLES:
  strength = maxf(strength,1.0-smoothstep(.28,1.25,absf(z-sill)))
 return strength

static func path_pose(point: Vector2) -> Vector2:
 var best := Vector2(INF,0.0)
 if not Rect2(25,-73,23,41).has_point(point):
  return best
 for index in range(1,PATH.size()):
  var a: Vector2 = PATH[index-1]
  var b: Vector2 = PATH[index]
  var nearest := Geometry2D.get_closest_point_to_segment(point,a,b)
  var distance := point.distance_to(nearest)
  if distance<best.x:
   best = Vector2(distance,lerpf(PATH_GRADES[index-1],PATH_GRADES[index],a.distance_to(nearest)/a.distance_to(b)))
 return best

static func trail_cover(point: Vector2) -> float:
 return 1.0-smoothstep(.62,1.44,path_pose(point).x)

static func terrain_height(point: Vector2, base: float) -> float:
 var walk := path_pose(point)
 var trail := 1.0-smoothstep(.66,2.45,walk.x)
 if not AREA.has_point(point):
  return lerpf(base,walk.y,trail)
 var z := point.y
 var distance := absf(point.x-center(z))
 var across := distance/width(z)
 var edge := smoothstep(HEAD-4.0,HEAD+2.8,z)*(1.0-smoothstep(-49.0,MOUTH,z))
 var floor := grade(z)-.96+.51*riffle(z)+.11*sin(z*.82+point.x*.83)
 var shelf := grade(z)+.27+.11*sin(z*.63+point.x*.93)
 var profile := lerpf(floor,shelf,smoothstep(.65,1.16,across))
 var wall := smoothstep(1.45,2.75,across)
 var steps := .72*smoothstep(1.56,1.76,across)+.89*smoothstep(2.03,2.21,across)
 var relief := 4.8+1.13*sin(z*.184)+.80*cos(z*.38)
 profile += wall*relief+steps+.22*wall*sin(point.x*2.7+z*.85)
 var height := lerpf(base,profile,edge*(1.0-smoothstep(10.7,16.3,distance)))
 return lerpf(height,walk.y,trail)

static func sediment(point: Vector2, elevation: float) -> Vector2:
 if not contains(point):
  return Vector2.ZERO
 var across := absf(point.x-center(point.y))/width(point.y)
 if across<1.46:
  return Vector2(1.0-smoothstep(1.15,1.46,across),.44+.34*riffle(point.y)+.19*sin(point.y*.86+point.x))
 var wall := smoothstep(1.58,1.91,across)*(1.0-smoothstep(2.74,3.31,across))
 var exposed := wall*smoothstep(.7,2.0,elevation-grade(point.y))
 return Vector2(-exposed,-exposed*.56)

static func water_mesh(terrain_at: Callable) -> ArrayMesh:
 const ROWS := 168
 const COLS := 12
 var surface := Forms.start()
 var points := PackedVector3Array()
 var colors := PackedColorArray()
 var uv := PackedVector2Array()
 var travel := PackedVector2Array()
 var elapsed := 0.0
 for row in ROWS+1:
  var t := row/float(ROWS)
  var z := lerpf(HEAD,MOUTH,t)
  var level := grade(z)
  var rapid := riffle(z)
  var speed := .45+.69*rapid
  elapsed += (MOUTH-HEAD)/ROWS/speed
  var fade := smoothstep(HEAD+.2,HEAD+2.0,z)*(1.0-smoothstep(-46.1,MOUTH,z))
  for column in COLS+1:
   var offset := lerpf(-1.19,1.19,column/float(COLS))
   var point := bank_point(z,offset)
   var bed: Transform3D = terrain_at.call(point)
   points.append(Vector3(point.x,level+.012,z))
   colors.append(Color(clampf((level-bed.origin.y)*1.4,0.0,1.0),fade,rapid))
   uv.append(Vector2(point.x-center(z),z-HEAD))
   travel.append(Vector2(elapsed,speed))
 for row in ROWS:
  for column in COLS:
   var a := row*(COLS+1)+column
   var b := a+COLS+1
   for index: int in [a,a+1,b,a+1,b+1,b]:
    surface.set_color(colors[index])
    surface.set_uv(uv[index])
    surface.set_uv2(travel[index])
    surface.add_vertex(points[index])
 return Forms.finish(surface,null,true)
