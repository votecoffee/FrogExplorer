extends RefCounted
## A compressed Genesee River reach with a plunge waterfall and stepped rapids.
const Forms = preload("res://scripts/woodland_forms.gd")
const REGION := &"genesee_gorge"
const AREA := Rect2(24.0,-119.0,53.0,77.0)
const HEAD := -114.0
const MOUTH := -43.0
const FALLS_LIP := -92.0
const FALLS_HEIGHT := 13.4
const FALLS_TOE := -90.6
const POOL_START := -91.55
const OVERLOOK := Vector2(41.6,-68.0)
const FALLS_OVERLOOK := Vector2(48.0,-80.4)
const PATH := [Vector2(29.0,-37.0),Vector2(37.0,-47.0),Vector2(36.5,-55.0),Vector2(37.8,-62.5),
 OVERLOOK,Vector2(43.2,-73.0),Vector2(45.2,-77.2),FALLS_OVERLOOK]
const PATH_GRADES := [.12,5.2,5.8,6.5,7.1,8.6,10.1,11.45]
# Downstream coordinate, half-length and drop of each submerged rock step.
const RAPIDS := [Vector3(-103.0,.84,.24),Vector3(-81.8,1.30,.52),Vector3(-70.0,1.72,.54),
 Vector3(-64.4,1.14,.37),Vector3(-55.8,1.22,.38)]
# Downstream coordinate, bank sign, length along the cliff and height at the toe.
const TALUS_FANS := [Vector4(-89.5,1.0,4.9,1.35),Vector4(-86.5,-1.0,4.6,1.08),
 Vector4(-77.8,1.0,5.7,1.23),Vector4(-73.5,-1.0,3.4,.78),Vector4(-64.2,1.0,5.2,1.09),
 Vector4(-57.6,-1.0,4.8,.70)]

static func center(z: float) -> float:
 var t := clampf((z-HEAD)/(MOUTH-HEAD),0.0,1.0)
 return lerpf(50.0,62.5,t)+4.5*sin(t*TAU*1.21)-2.0*sin(t*TAU*2.03)

static func width(z: float) -> float:
 var neck := exp(-pow((z-FALLS_LIP+1.35)/1.62,2.0))
 return 3.05+.52*sin((z-HEAD)*.27)+1.55*smoothstep(-51.0,MOUTH,z)+2.43*pool(z)-.57*neck

static func grade(z: float) -> float:
 return lower_grade(z)+(FALLS_HEIGHT if z<=FALLS_LIP else 0.0)

static func lower_grade(z: float) -> float:
 var rise := .033*maxf(0.0,-50.0-z)
 for ledge: Vector3 in RAPIDS:
  rise += ledge.z*(1.0-smoothstep(ledge.x-ledge.y,ledge.x+ledge.y*.71,z))
 return rise

static func pool(z: float) -> float:
 return smoothstep(FALLS_LIP-.15,FALLS_LIP+2.25,z)*(1.0-smoothstep(-85.8,-82.35,z))

static func _headwall_lip(offset: float) -> float:
 # The headwall recedes behind the curtain and curves forward at the sides.
 return FALLS_LIP+minf(3.9,.054*offset*offset)+.12*sin(offset*.86)

static func bank_point(z: float, across: float) -> Vector2:
 return Vector2(center(z)+across*width(z),z)

static func contains(point: Vector2) -> bool:
 return AREA.has_point(point) and point.y>=HEAD and point.y< -46.0 \
  and absf(point.x-center(point.y))<13.8+2.2*pool(point.y)

static func water_possible(point: Vector2) -> bool:
 var z := point.y
 return AREA.has_point(point) and z>HEAD+.4 and z<MOUTH and (z<=FALLS_LIP or z>=POOL_START) \
  and absf(point.x-center(z))<width(z)*1.19

static func riffle(z: float) -> float:
 var strength := 0.0
 for ledge: Vector3 in RAPIDS:
  strength = maxf(strength,1.0-smoothstep(ledge.y*.18,ledge.y*1.35,absf(z-ledge.x)))
 return strength

static func path_pose(point: Vector2) -> Vector2:
 var best := Vector2(INF,0.0)
 if not Rect2(25,-84,27,52).has_point(point):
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
 var offset := point.x-center(z)
 var distance := absf(offset)
 var span := width(z)
 var across := distance/span
 var basin := pool(z)
 var grade_below := lower_grade(z)
 var lip := _headwall_lip(offset)
 var headwall := 1.0-smoothstep(lip-.46,lip+.60,z)
 var edge := smoothstep(HEAD-4.0,HEAD+2.8,z)*(1.0-smoothstep(-49.0,MOUTH,z))
 var shelves := .10*sin(z*.63+point.x*.93)
 var bed := grade_below-.96-1.21*basin+.51*riffle(z)+.11*sin(z*.82+point.x*.83)
 # Gravel settles on the inside of bends. The open thalweg stays continuous.
 var bar_side := sin((z+76.0)*.227)
 var bar := smoothstep(.29,.90,bar_side*offset/span)*(1.0-smoothstep(.88,1.24,across))
 bed += .56*bar*(1.0-.70*basin)
 var bank := grade_below+.28+shelves
 var floor := lerpf(bed,bank,smoothstep(.62,1.15,across))+FALLS_HEIGHT*headwall
 var side := signf(offset)
 var gulley := sin(z*.44+side*1.6)*sin(z*.16+side*2.1)
 var shoulder := span*1.28+.39*sin(z*.32)+.66*gulley+(0.36 if offset<0.0 else -.21)
 var wall_depth := distance-shoulder
 var wall := smoothstep(.4,lerpf(4.15,2.32,basin),wall_depth)
 var bench_shift := .56*sin(z*.39+side*1.2)
 var shelves_in_rock := .76*smoothstep(.31,.72,wall_depth+bench_shift)
 shelves_in_rock += 1.04*smoothstep(1.81,2.29,wall_depth-bench_shift)
 var rim := 5.44+1.10*sin(z*.184)+.78*cos(z*.38)
 var bowl_rim := 8.8*exp(-pow((z+88.4)/12.5,2.0))*(1.0-headwall)
 var fractures := .41*sin(z*1.36+offset*1.93)+.27*cos(z*.94-offset*1.43)
 var apron := _talus_fan(z,side)*smoothstep(.87,1.31,across)*(1.0-smoothstep(1.45,2.11,across))
 var profile := floor+wall*(rim+bowl_rim+fractures)+shelves_in_rock+apron
 var height := lerpf(base,profile,edge*(1.0-smoothstep(11.5+2.35*basin,17.8+2.70*basin,distance)))
 return lerpf(height,walk.y,trail)

static func _talus_fan(z: float, side: float) -> float:
 var debris := 0.0
 for fan: Vector4 in TALUS_FANS:
  if side==fan.y:
   debris = maxf(debris,fan.w*(1.0-smoothstep(.13,1.0,absf(z-fan.x)/(fan.z*.5))))
 return debris

static func sediment(point: Vector2, elevation: float) -> Vector2:
 if not contains(point):
  return Vector2.ZERO
 var offset := point.x-center(point.y)
 var lip := _headwall_lip(offset)
 var face := (1.0-smoothstep(.55,1.62,absf(point.y-lip)))*smoothstep(.4,1.8,elevation-lower_grade(point.y))
 var across := absf(offset)/width(point.y)
 var wall := smoothstep(1.09,1.51,across)*(1.0-smoothstep(2.32+pool(point.y)*.19,3.41,across))
 var exposed := maxf(face,wall*smoothstep(.30,2.13,elevation-grade(point.y)))
 var gravel := (1.0-smoothstep(1.06,1.43,across))*(1.0-exposed)
 var deposit := .44+.34*riffle(point.y)+.19*sin(point.y*.86+point.x)
 return Vector2(gravel-exposed,lerpf(deposit*gravel,-.45,exposed))

static func water_mesh(terrain_at: Callable) -> ArrayMesh:
 var surface := Forms.start()
 _water_strip(surface,terrain_at,HEAD,FALLS_LIP,78)
 _water_strip(surface,terrain_at,POOL_START,MOUTH,144)
 return Forms.finish(surface,null,true)

static func _water_strip(surface: SurfaceTool, terrain_at: Callable, start: float, finish: float, rows: int) -> void:
 const COLS := 12
 var points := PackedVector3Array()
 var colors := PackedColorArray()
 var uv := PackedVector2Array()
 var travel := PackedVector2Array()
 var elapsed := 0.0
 for row in rows+1:
  var t := row/float(rows)
  var z := lerpf(start,finish,t)
  var level := grade(z)
  var rapid := riffle(z)
  var speed := (.47+1.23*rapid)*(1.0-.41*pool(z)*(1.0-rapid))
  elapsed += (finish-start)/rows/speed
  if row==0:
   elapsed = 0.0
  var fade := smoothstep(HEAD+.2,HEAD+2.0,z)*(1.0-smoothstep(-46.1,MOUTH,z))
  for column in COLS+1:
   var offset := lerpf(-1.19,1.19,column/float(COLS))
   if finish==FALLS_LIP:
    offset *= lerpf(1.0,.71,smoothstep(FALLS_LIP-2.6,FALLS_LIP,z))
   var point := bank_point(z,offset)
   var bed: Transform3D = terrain_at.call(point)
   points.append(Vector3(point.x,level+.012,z))
   colors.append(Color(clampf((level-bed.origin.y)*1.4,0.0,1.0),fade,rapid))
   uv.append(Vector2(point.x-center(z),z-HEAD))
   travel.append(Vector2(elapsed,speed))
 for row in rows:
  for column in COLS:
   var a := row*(COLS+1)+column
   var b := a+COLS+1
   for index: int in [a,a+1,b,a+1,b+1,b]:
    surface.set_color(colors[index])
    surface.set_uv(uv[index])
    surface.set_uv2(travel[index])
    surface.add_vertex(points[index])

static func falls_mesh() -> ArrayMesh:
 const ROWS := 36
 const COLS := 14
 var water := Forms.start()
 var points := PackedVector3Array()
 var coords := PackedVector2Array()
 var crest := grade(FALLS_LIP)+.018
 var foot := lower_grade(FALLS_TOE)+.055
 for row in ROWS+1:
  var t := row/float(ROWS)
  var z := lerpf(FALLS_LIP-.13,FALLS_TOE,1.0-pow(1.0-t,2.65))
  var y := lerpf(crest,foot,pow(t,1.38))
  var span := width(FALLS_LIP)*(.71-.13*sin(t*PI)+.17*pow(t,3.0))
  for column in COLS+1:
   var across := lerpf(-1.0,1.0,column/float(COLS))
   var ripple := sin(across*24.4+t*5.74)*sin(PI*t)*.092
   points.append(Vector3(center(z)+across*span,y,z+ripple+.05*across*across*t))
   coords.append(Vector2(across,t))
 for row in ROWS:
  for column in COLS:
   var a := row*(COLS+1)+column
   var b := a+COLS+1
   for index: int in [a,b,a+1,a+1,b,b+1]:
    water.set_uv(coords[index])
    water.add_vertex(points[index])
 return Forms.finish(water,null,true)
