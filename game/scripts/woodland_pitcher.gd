extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPECIES := &"PurplePitcherPlant"
const SIDES := 20
const WIDTHS := [.018,.040,.071,.100,.126,.135,.134,.119,.098,.086,.093]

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
  var green := Color("#627e32").lerp(Color("#8f9b47"),rng.randf_range(.12,.69))
  var wine := Color("#512a3a").lerp(Color("#7e3b4d"),rng.randf_range(.16,.78))
  var blush := (variant*.32+rng.randf_range(.07,.36))*(.77 if not old else 1.0)
  _pitcher(surface,direction,span,lift,green.lerp(wine,blush),green.lerp(wine,clampf(blush+.23,0.0,1.0)))
 if variant==1:
  _flower(surface,Vector3.RIGHT.rotated(Vector3.UP,phase+1.23),rng.randf_range(.31,.41))
 var mesh := Forms.finish(surface)
 mesh.surface_set_material(0,material)
 return mesh

static func _center(direction: Vector3, length: float, lift: float, t: float) -> Vector3:
 return direction*length*(.039+.91*(1.0-pow(1.0-t,1.65)))+Vector3.UP*length*(.025+lift*t*t)

static func _pitcher(surface: SurfaceTool, direction: Vector3, length: float, lift: float,
 base_tint: Color, lip_tint: Color) -> void:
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
  front = axis.cross(side)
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
  var glint := lip_tint.lightened(.082+.041*cos(index*TAU/SIDES))
  Forms.triangle(surface,outer[-1][index],outer[-1][next],rim,glint)
  Forms.triangle(surface,rim,outer[-1][next],near_rim,glint)
  Forms.triangle(surface,rim,near_rim,inner[-1][index],glint)
  Forms.triangle(surface,inner[-1][index],near_rim,inner[-1][next],glint)
  Forms.triangle(surface,inner[4][index],inner[4][next],_center(direction,length,lift,.40),Color("#352c24"))
 _hood(surface,outer[-1],mouth,front,side,axis,length,lip_tint)
 _wing(surface,outer,direction,length,base_tint.lerp(lip_tint,.34))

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
 const CROSS := 12
 const ROWS := 6
 var layers: Array[PackedVector3Array] = []
 var width := length*.148
 var rise := length*.246
 for row in ROWS+1:
  var layer := PackedVector3Array()
  var t := float(row)/ROWS
  for column in CROSS+1:
   var s := float(column)/CROSS*2.0-1.0
   var start := rim[4+column]
   var flare := -width*s*(.77+.25*sin(PI*t)+.12*t)
   var drape := rise*t*(1.02-.35*pow(absf(s),1.9))+.011*length*sin(s*17.0)*t*t
   var recurve := length*(-.083-.108*t+.047*sin(t*PI)+.057*s*s)
   var edge := mouth+side*flare+axis*drape+front*recurve
   layer.append(start.lerp(edge,smoothstep(0.0,.46,t)))
  layers.append(layer)
 for row in ROWS:
  var a := row/float(ROWS)
  var b := (row+1)/float(ROWS)
  for i in CROSS:
   var u0 := i/float(CROSS)
   var u1 := (i+1)/float(CROSS)
   var vein := tint.lightened(.080*sin(a*PI)+.050*(1.0-absf(u0-.5)*2.0))
   Forms.leaf_triangle(surface,layers[row][i],layers[row+1][i],layers[row][i+1],
    Vector2(u0,a),Vector2(u0,b),Vector2(u1,a),vein)
   Forms.leaf_triangle(surface,layers[row][i+1],layers[row+1][i],layers[row+1][i+1],
    Vector2(u1,a),Vector2(u0,b),Vector2(u1,b),vein)

static func _wing(surface: SurfaceTool, rings: Array[PackedVector3Array], heading: Vector3,
 length: float, tint: Color) -> void:
 var forward := heading*.85+Vector3.UP*.43
 var wing := PackedVector3Array()
 for index in rings.size():
  var t := index/10.0
  wing.append(rings[index][0]+forward*length*.091*pow(sin(t*PI),.83))
 for index in 10:
  var a := index/10.0
  var b := (index+1)/10.0
  Forms.leaf_triangle(surface,rings[index][0],wing[index],rings[index+1][0],
   Vector2(.5,a),Vector2(.98,a),Vector2(.5,b),tint)
  Forms.leaf_triangle(surface,rings[index+1][0],wing[index],wing[index+1],
   Vector2(.5,b),Vector2(.98,a),Vector2(.98,b),tint)

static func _flower(surface: SurfaceTool, direction: Vector3, height: float) -> void:
 var bend := direction*.029+Vector3.UP*height
 var neck := bend+direction*.025-Vector3.UP*.013
 var center := neck-Vector3.UP*.019
 Forms.tube(surface,[Vector3.ZERO,Vector3.UP*height*.40+direction*.008,bend,neck],
  [.0032,.0027,.0021,.0015],Color("#763e49"),7)
 Forms.cluster(surface,center,Vector3(.017,.014,.017),height,Color("#9e6951"),8,5,.21)
 for lobe in 5:
  var ray := direction.rotated(Vector3.UP,lobe*TAU/5)
  var side := ray.cross(Vector3.UP)
  Forms.leaflet(surface,neck,center+ray*.027-Vector3.UP*.011,side,.012,.005,Color("#853b46"))
  var foot := center+ray*.011
  var point := foot+ray*.018-Vector3.UP*.041
  Forms.leaflet(surface,foot,point,side,.011,.007,Color("#9d4c59"))
