extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPECIES := &"PurplePitcherPlant"
const SIDES := 24
const WIDTHS := [.018,.043,.083,.116,.141,.157,.143,.119,.094,.087,.099]
const CUP_WATER_UV := -1.34
const STYLE_UV := -1.44
const CAPSULE_UV := -1.48
const HOOD_UV := 2.0

static func rosette(material: Material, variant: int) -> ArrayMesh:
 var surface := Forms.start()
 var rng := RandomNumberGenerator.new()
 rng.seed = 27469+variant*419
 var phase := rng.randf_range(0.0,TAU)
 for leaf in 5+variant:
  var direction := Vector3.RIGHT.rotated(Vector3.UP,phase+leaf*2.39996+rng.randf_range(-.20,.18))
  var old := leaf%3==0
  var span := rng.randf_range(.132,.224)*(1.08 if old else 1.0)
  var lift := rng.randf_range(.53,.92)*(.79 if old else 1.0)
  var green := Color("#577c24").lerp(Color("#91a137"),rng.randf_range(.06,.72))
  var wine := Color("#512a3a").lerp(Color("#7e3b4d"),rng.randf_range(.16,.78))
  var blush := (variant*.32+rng.randf_range(.025,.28))*(.70 if not old else 1.0)
  var lip := green.lerp(wine,clampf(blush+.19,0.0,1.0))
  var water_level := .61+.21*(.5+.5*cos(leaf*2.36+phase)) if leaf%3!=1 else 0.0
  _pitcher(surface,direction,span,lift,green.lerp(wine,blush),lip,water_level)
 if variant>0:
  _scape(surface,Vector3.RIGHT.rotated(Vector3.UP,phase+1.23),rng.randf_range(.366,.449),variant==2)
 var mesh := Forms.finish(surface)
 mesh.surface_set_material(0,material)
 return mesh

static func _center(direction: Vector3, length: float, lift: float, t: float) -> Vector3:
 return direction*length*(.039+.91*(1.0-pow(1.0-t,1.65)))+Vector3.UP*length*(.025+lift*t*t)

static func _pitcher(surface: SurfaceTool, direction: Vector3, length: float, lift: float,
 base_tint: Color, lip_tint: Color, water_level: float) -> void:
 var side := direction.cross(Vector3.UP)
 var outer: Array[PackedVector3Array] = []
 var inner: Array[PackedVector3Array] = []
 var front := direction
 var axis := Vector3.UP
 for row in WIDTHS.size():
  var t := row/10.0
  var center := _center(direction,length,lift,t)
  axis = (_center(direction,length,lift,minf(t+.045,1.0))
   -_center(direction,length,lift,maxf(0.0,t-.045))).normalized()
  front = side.cross(axis)
  var ring := PackedVector3Array()
  var wall := PackedVector3Array()
  for index in SIDES:
   var angle := index*TAU/SIDES
   var edge := (front*cos(angle)*.87+side*sin(angle))*length*float(WIDTHS[row])
   var swell := 1.0+.048*sin(angle*3.0+t*6.0)+.034*cos(angle*5.0-t*3.1)
   ring.append(center+edge*swell)
   var hollow := lerpf(.74,.89,smoothstep(.50,1.0,t))
   wall.append(center+edge*(swell*hollow)-axis*length*.012)
  outer.append(ring)
  inner.append(wall)
 for row in range(1,outer.size()):
  var u := row/10.0
  var tint := base_tint.lerp(lip_tint,smoothstep(.29,1.0,u))
  _shell_band(surface,outer[row-1],outer[row],(row-1)/10.0,u,tint)
  if row>4:
   _shell_band(surface,inner[row],inner[row-1],u,(row-1)/10.0,
    lip_tint.darkened(lerpf(.72,.22,smoothstep(.45,1.0,u))))
 var mouth := _center(direction,length,lift,1.0)
 for index in SIDES:
  var next := (index+1)%SIDES
  var rim := outer[-1][index].lerp(inner[-1][index],.42)+axis*length*.0065
  var near_rim := outer[-1][next].lerp(inner[-1][next],.42)+axis*length*.0065
  var glint := lip_tint.lerp(Color("#c6b65f"),.31+.10*cos(index*TAU/SIDES))
  Forms.triangle(surface,outer[-1][index],outer[-1][next],rim,glint)
  Forms.triangle(surface,rim,outer[-1][next],near_rim,glint)
  Forms.triangle(surface,rim,near_rim,inner[-1][index],glint)
  Forms.triangle(surface,inner[-1][index],near_rim,inner[-1][next],glint)
  Forms.triangle(surface,inner[4][index],inner[4][next],_center(direction,length,lift,.40),Color("#352c24"))
 if water_level>0.0:
  _cup_water(surface,inner,water_level)
 _hood(surface,outer[-1],mouth,front,side,axis,length,lip_tint)
 _wing(surface,outer,direction,length,base_tint.lerp(lip_tint,.34))

static func _cup_water(surface: SurfaceTool, walls: Array[PackedVector3Array], fill: float) -> void:
 var bottom := -INF
 var lip := INF
 for side in SIDES:
  bottom = maxf(bottom,walls[4][side].y)
  lip = minf(lip,walls[-1][side].y)
 if lip-bottom<.005:
  return
 var level := lerpf(bottom,lip,fill)
 # Intersect the hollow wall at one elevation rather than following the tilted rim.
 var edge := PackedVector3Array()
 var center := Vector3.ZERO
 for side in SIDES:
  var low := walls[4][side]
  for row in range(5,walls.size()):
   var high := walls[row][side]
   if high.y>=level:
    var contact := low.lerp(high,inverse_lerp(low.y,high.y,level))
    contact.y = level
    edge.append(contact)
    center += contact/SIDES
    break
   low = high
 center.y = level
 for side in SIDES:
  var next := (side+1)%SIDES
  var a := center.lerp(edge[side],1.002)
  var b := center.lerp(edge[next],1.002)
  var tint := Color("#393226")
  Forms.leaf_triangle(surface,center,b,a,Vector2(0,CUP_WATER_UV),Vector2(1,CUP_WATER_UV),
   Vector2(1,CUP_WATER_UV),tint)

static func _shell_band(surface: SurfaceTool, low: PackedVector3Array, high: PackedVector3Array,
 v0: float, v1: float, tint: Color) -> void:
 for index in SIDES:
  var next := (index+1)%SIDES
  var a := float(index)/SIDES
  var b := float(index+1)/SIDES
  Forms.leaf_triangle(surface,low[index],high[index],low[next],Vector2(a,v0),Vector2(a,v1),Vector2(b,v0),tint)
  Forms.leaf_triangle(surface,low[next],high[index],high[next],Vector2(b,v0),Vector2(a,v1),Vector2(b,v1),tint)

static func _hood(surface: SurfaceTool, rim: PackedVector3Array, mouth: Vector3, front: Vector3, side: Vector3,
 axis: Vector3, length: float, tint: Color) -> void:
 const CROSS := 14
 const ROWS := 10
 var layers: Array[PackedVector3Array] = []
 var width := length*.181
 var rise := length*.229
 for row in ROWS+1:
  var layer := PackedVector3Array()
  var t := float(row)/ROWS
  for column in CROSS+1:
   var s := float(column)/CROSS*2.0-1.0
   var start := rim[5+column]
   var winged := .81+.34*sin(PI*t)
   var flare := -width*s*winged*(1.0-.17*t*t)
   var shoulder := 1.02-.31*pow(absf(s),3.4)-.115*exp(-pow(s/.23,2.0))
   var wave := .011*length*sin(s*19.1+1.24*t)*pow(t,3.4)
   var drape := rise*t*shoulder+wave
   var recurve := length*(-.099-.087*t+.053*sin(t*PI)+.10*s*s)
   var edge := mouth+side*flare+axis*drape+front*recurve
   layer.append(start.lerp(edge,smoothstep(0.0,.77,t)))
  layers.append(layer)
 for row in ROWS:
  var a := row/float(ROWS)
  var b := (row+1)/float(ROWS)
  for i in CROSS:
   var u0 := i/float(CROSS)
   var u1 := (i+1)/float(CROSS)
   var vein := tint.lightened(.080*sin(a*PI)+.050*(1.0-absf(u0-.5)*2.0))
   Forms.leaf_triangle(surface,layers[row][i],layers[row+1][i],layers[row][i+1],
    Vector2(u0,HOOD_UV+a),Vector2(u0,HOOD_UV+b),Vector2(u1,HOOD_UV+a),vein)
   Forms.leaf_triangle(surface,layers[row][i+1],layers[row+1][i],layers[row+1][i+1],
    Vector2(u1,HOOD_UV+a),Vector2(u0,HOOD_UV+b),Vector2(u1,HOOD_UV+b),vein)

static func _wing(surface: SurfaceTool, rings: Array[PackedVector3Array], heading: Vector3,
 length: float, tint: Color) -> void:
 var forward := -heading*.68+Vector3.UP*.74
 var wing := PackedVector3Array()
 for index in rings.size():
  var t := index/10.0
  wing.append(rings[index][0]+forward*length*.104*pow(sin(t*PI),.86))
 for index in 10:
  var a := index/10.0
  var b := (index+1)/10.0
  Forms.leaf_triangle(surface,rings[index][0],wing[index],rings[index+1][0],
   Vector2(.5,a),Vector2(.98,a),Vector2(.5,b),tint)
  Forms.leaf_triangle(surface,rings[index+1][0],wing[index],wing[index+1],
   Vector2(.5,b),Vector2(.98,a),Vector2(.98,b),tint)

static func _scape(surface: SurfaceTool, direction: Vector3, height: float, fruiting: bool) -> void:
 var bend_start := direction*.010+Vector3.UP*(height-.067)
 var stem_end := direction*.076+Vector3.UP*(height-.025)
 var side := direction.cross(Vector3.UP)
 var stalk := Color("#ac8a54") if fruiting else Color("#7e8454")
 var path := PackedVector3Array([Vector3.ZERO,Vector3.UP*height*.38,bend_start])
 var radii := PackedFloat32Array([.0045,.0040,.0038])
 var rise := bend_start+Vector3.UP*.082
 var fall := stem_end+Vector3.UP*.051-direction*.005
 for row in range(1,15):
  var t := float(row)/14.0
  path.append(bend_start.bezier_interpolate(rise,fall,stem_end,t))
  radii.append(lerpf(.0038,.0027,t))
 Forms.tube(surface,path,radii,stalk,9)
 var axis := (Vector3.DOWN+direction*.18).normalized()
 var plane := side.cross(axis)
 for lobe in 5:
  var ray := plane.rotated(axis,lobe*TAU/5.0+.17)
  var across := axis.cross(ray)
  var sepal := Color("#ac8454") if fruiting else Color("#a05365").lightened(.090*sin(lobe*2.8))
  _flower_blade(surface,stem_end,ray,axis,across,sepal,.038 if fruiting else .041,false,fruiting)
  if not fruiting:
   var inner := ray.rotated(axis,PI/5.0)
   var petal := Color("#a32342").lightened(.075*sin(lobe*3.6+.7))
   _flower_blade(surface,stem_end+axis*.004,inner,axis,axis.cross(inner),petal,.043,true,false)
 if fruiting:
  _capsule(surface,stem_end+axis*.004,axis,plane)
 else:
  _umbrella_style(surface,stem_end,axis,plane)

static func _flower_blade(surface: SurfaceTool, foot: Vector3, out: Vector3, axis: Vector3,
                          across: Vector3, tint: Color, span: float, petal: bool, dry: bool) -> void:
 var prior := PackedVector3Array()
 const ROWS := 13
 const COLS := 8
 for row in ROWS+1:
  var t := float(row)/ROWS
  var width := span*(.018+.32*pow(sin(PI*pow(t,1.15)),.72))
  var reach := span*(.17+.71*sin(t*2.11)) if petal else span*(.08+.91*t)
  var fall := span*(.055+.98*t*t) if petal else span*(.33*t+.33*pow(t,3.4))
  var curve := foot+out*reach+axis*fall
  var band := PackedVector3Array()
  for col in COLS+1:
   var u := 2.0*col/COLS-1.0
   var curl := span*(.18*u*u+.095*sin(t*19.0+u*5.0)*pow(absf(u),2.0))*sin(PI*t)
   if dry:
    curl += span*(.19*u*u*sin(t*7.2)+.050*sin(t*36.0+u*5.0))*t
   band.append(curve+across*u*width+axis*curl)
  if row>0:
   for col in COLS:
    var edge := pow(absf(2.0*(col+.5)/COLS-1.0),2.0)
    var shade := tint.darkened(.15*edge+.05*cos(t*22.0+col*.68))
    if not petal and not dry:
     shade = shade.lerp(Color("#b8ae63"),.68*(1.0-smoothstep(.05,.54,t)))
    Forms.triangle(surface,prior[col],band[col],prior[col+1],shade)
    Forms.triangle(surface,prior[col+1],band[col],band[col+1],shade)
  prior = band

static func _umbrella_style(surface: SurfaceTool, foot: Vector3, axis: Vector3, plane: Vector3) -> void:
 var throat := foot+axis*.027
 var lime := Color("#abb665")
 Forms.tube(surface,[foot,foot+axis*.012,throat],[.009,.0105,.0031],Color("#7b8748"),9)
 for stamen in 19:
  var ray := plane.rotated(axis,stamen*2.39996)
  var center := foot+axis*(.012+.008*sin(stamen*1.56))+ray*.011
  Forms.tube(surface,[foot+ray*.006+axis*.006,center],[.0007,.0006],Color("#d6c761"),5)
  Forms.cluster(surface,center,Vector3(.0014,.0017,.0014),stamen,Color("#ead274"),6,3,.3)
 surface.set_uv2(Vector2(.5,STYLE_UV))
 var rings: Array[PackedVector3Array] = []
 const STYLE_SIDES := 40
 for row in 5:
  var t := (row+1.0)/5.0
  var ring := PackedVector3Array()
  for side in STYLE_SIDES:
   var angle := side*TAU/STYLE_SIDES+.17
   var peak := pow(.5+.5*cos((angle-.17)*5.0),1.35)
   var ray := plane.rotated(axis,angle)
   var radius := (.026+.0085*peak)*t
   var dish := .010*pow(t,1.8)-.0065*peak*pow(t,2.2)
   ring.append(throat+ray*radius+axis*dish)
  rings.append(ring)
 for side in STYLE_SIDES:
  var next := (side+1)%STYLE_SIDES
  Forms.triangle(surface,throat,rings[0][side],rings[0][next],lime)
  for row in range(1,rings.size()):
   var tone := lime.darkened(.036*row+.028*sin(side*TAU/8.0))
   Forms.triangle(surface,rings[row-1][side],rings[row][side],rings[row-1][next],tone)
   Forms.triangle(surface,rings[row-1][next],rings[row][side],rings[row][next],tone)
 for point in 5:
  var tip := rings[-1][point*8]
  var ray := (tip-throat).slide(axis).normalized()
  Forms.tube(surface,[tip,tip+ray*.0015-axis*.0024,tip+ray*.0003-axis*.004],
   [.0013,.00105,.00065],Color("#718544"),6)
 surface.set_uv2(Vector2(-1,-1))

static func _capsule(surface: SurfaceTool, foot: Vector3, axis: Vector3, plane: Vector3) -> void:
 const CAPSULE_SIDES := 40
 const CAPSULE_ROWS := 9
 var prior := PackedVector3Array()
 for row in CAPSULE_ROWS+1:
  var t := float(row)/CAPSULE_ROWS
  var diameter := .0130*(.065+.935*pow(sin(t*PI),.69))
  var band := PackedVector3Array()
  for side in CAPSULE_SIDES:
   var angle := side*TAU/CAPSULE_SIDES
   var groove := pow(.5+.5*cos(angle*5.0),1.6)
   var radius := diameter*(1.0-.23*groove)
   band.append(foot+axis*.024*t+plane.rotated(axis,angle)*radius)
  if row>0:
   for side in CAPSULE_SIDES:
    var next := (side+1)%CAPSULE_SIDES
    var seam := pow(.5+.5*cos((side+.5)*TAU/8.0),5.0)
    var color := Color("#986a42").lerp(Color("#58402a"),seam*.62+.15*t)
    surface.set_uv2(Vector2(seam,CAPSULE_UV))
    Forms.triangle(surface,prior[side],band[side],prior[next],color)
    Forms.triangle(surface,prior[next],band[side],band[next],color)
  prior = band
 surface.set_uv2(Vector2(-1,-1))
