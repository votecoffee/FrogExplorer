extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SORI_MARK := -1.64

static func grow(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var count := 4+variant
 for index in count:
  var angle := phase+(index+rng.randf_range(-.18,.18))*TAU/count
  var direction := Vector3(cos(angle),0,sin(angle))
  var vigor := rng.randf_range(.83,1.13)*(1.0 if variant!=2 else .86)
  var fertile := variant<2 and index==variant
  _frond(surface,rng,direction,vigor,fertile,index%3==0)

static func _frond(surface: SurfaceTool, rng: RandomNumberGenerator, direction: Vector3,
 vigor: float, fertile: bool, upright: bool) -> void:
 var side := direction.cross(Vector3.UP)
 var reach := vigor*(.31 if upright else .48)
 var lift := vigor*(.49 if upright else .32)
 var bend := rng.randf_range(-.22,.22)
 var axis := PackedVector3Array()
 var radii := PackedFloat32Array()
 for row in 19:
  var t := row/18.0
  axis.append(direction*reach*pow(t,1.38)+side*reach*bend*t*t
   +Vector3.UP*(lift*sin(t*2.01)-.016))
  radii.append(vigor*lerpf(.0042,.00047,pow(t,.66)))
 Forms.tube(surface,axis,radii,Color("#75854a"),6,.88,.075)
 for index in 14:
  var t := .027+.026*index
  var base := _axis_point(axis,t)
  var up := base.direction_to(_axis_point(axis,t+.04))
  var ray := side.rotated(up,index*2.399963)
  var keel := up.cross(ray)*.0020
  var center := base+ray*(vigor*.005)
  var length := vigor*rng.randf_range(.010,.022)*(1.0-t)
  Forms.triangle(surface,base-keel,center+keel,center+up*length+ray*.0026,
   Color("#b58962").darkened(rng.randf_range(.0,.24)))
 var green := Color("#496635").lerp(Color("#6a863f"),rng.randf())
 for row in 13:
  var rank := row/12.0
  var t := lerpf(.275,.963,rank)
  for sign_side: float in [-1.0,1.0]:
   var at := t+sign_side*.007*(1.0-.62*rank)
   var base := _axis_point(axis,at)
   var tangent := base.direction_to(_axis_point(axis,at+.013))
   var ray := (side*sign_side+tangent*lerpf(.18,.73,rank)+Vector3.UP*.07).normalized()
   var size := reach*(.218+.082*sin(rank*PI))*pow(1.0-rank,.60)*(0.94 if row==0 else 1.0)
   size = maxf(.009,size*rng.randf_range(.91,1.08))
   _pinna(surface,base,ray,tangent,size,green.lightened(rng.randf_range(-.11,.105)),fertile,row==0)
 var tip := _axis_point(axis,.972)
 _pinnule(surface,tip,tip.direction_to(axis[-1]),side,tip.distance_to(axis[-1]),green,false)

static func _axis_point(axis: PackedVector3Array, t: float) -> Vector3:
 var index := t*(axis.size()-1)
 var row := mini(floori(index),axis.size()-2)
 return axis[row].lerp(axis[row+1],index-row)

static func _pinna(surface: SurfaceTool, base: Vector3, ray: Vector3, tangent: Vector3,
 length: float, tone: Color, fertile: bool, basal: bool) -> void:
 var elbow := base+ray*length*.47+tangent*length*.064
 var end := base+ray*length+tangent*length*.21+Vector3.UP*length*.033
 var axis := PackedVector3Array([base,elbow,end])
 Forms.tube(surface,axis,PackedFloat32Array([length*.018,length*.011,length*.004]),tone.lightened(.18),5)
 var pairs := clampi(roundi(length*60.0),2,6)
 for index in pairs:
  var t := (index+.39)/pairs
  for side: float in [-1.0,1.0]:
   var origin := _axis_point(axis,t+side*.016)
   var heading := (tangent*side+ray*(.46+.58*t)).normalized()
   var width := length*.49*pow(1.0-t,.56)
   # The first lower pinnule of the basal pinna is shorter than the next one.
   if basal and index==0 and side<0:
    width *= .65
   _pinnule(surface,origin,heading,ray,width,tone,fertile)
 _pinnule(surface,_axis_point(axis,.83),ray,tangent,length*.182,tone,false)

static func _pinnule(surface: SurfaceTool, base: Vector3, axis: Vector3, lateral: Vector3,
 length: float, tone: Color, fertile: bool) -> void:
 var across := (lateral-axis*lateral.dot(axis)).normalized()
 var normal := axis.cross(across).normalized()
 if normal.y<0.0:
  across = -across
  normal = -normal
 var last := PackedVector3Array([base,base,base])
 var rows := 8
 for index in range(1,rows+1):
  var t := float(index)/rows
  var spine := base+axis*length*t+normal*length*.05*sin(t*PI)
  var width := length*.30*pow(maxf(0.0,sin(t*PI)),.68)
  var edge := width*(.68 if index%2==0 else 1.0)
  var lobe := spine+axis*length*(.037 if index%2==1 else 0.0)-normal*width*.27
  var next := PackedVector3Array([lobe-across*edge,spine,lobe+across*edge*.93])
  var uv0 := float(index-1)/rows
  for half in 2:
   var u := half*.5
   if index>1:
    Forms.leaf_triangle(surface,last[half],last[half+1],next[half],Vector2(u,uv0),
     Vector2(u+.5,uv0),Vector2(u,t),tone.darkened(.06*half))
   if index<rows:
    Forms.leaf_triangle(surface,next[half],last[half+1],next[half+1],Vector2(u,t),
     Vector2(u+.5,uv0),Vector2(u+.5,t),tone.darkened(.06*half))
  last = next
  if fertile and length>.016 and index in [2,4,6]:
   for side: float in [-1.0,1.0]:
    var center := spine+across*side*edge*.51-normal*(edge*.15+.00028)
    _sorus(surface,center,axis,across,normal,length*.040,tone)

static func _sorus(surface: SurfaceTool, center: Vector3, axis: Vector3, across: Vector3,
 normal: Vector3, radius: float, green: Color) -> void:
 var tone := Color("#a16b43").lerp(green,.13)
 var uv := Vector2(0,SORI_MARK)
 var tip := center-normal*radius*.43
 for segment in 6:
  var a := segment*TAU/6.0
  var b := (segment+1)*TAU/6.0
  var from := center+radius*(axis*cos(a)+across*sin(a))
  var to := center+radius*(axis*cos(b)+across*sin(b))
  Forms.leaf_triangle(surface,tip,from,to,uv,uv,uv,tone.darkened(.08*sin(a)))
