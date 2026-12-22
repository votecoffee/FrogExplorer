extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const BELL_UV := -2.31
const CAPSULE_UV := -2.32
const PORE_UV := -2.33
const BASAL_UV := -2.34

static func grow(surface: SurfaceTool, rng: RandomNumberGenerator, stage: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var green := Color("#567444")
 if stage==2:
  green = green.lerp(Color("#8c7552"),.48)
 var basal_count: int = [7,4,2][stage]
 for index in basal_count:
  var ray := _ray(phase+index*2.399963)
  var foot := ray*.006-Vector3.UP*.004
  var blade := foot+ray*rng.randf_range(.018,.039)+Vector3.UP*rng.randf_range(.010,.023)
  Forms.tube(surface,[foot,blade],[.00094,.00061],green,5)
  _round_leaf(surface,blade,ray,rng.randf_range(.015,.026),green.lightened(.05*sin(index*2.1)))
 for stem in (3 if stage==1 else 2):
  var outward := _ray(phase+stem*2.399963)
  var height := rng.randf_range(.184,.310)*(1.0-.12*stem)
  var foot := outward*(stem*.015)-Vector3.UP*.011
  var lean := outward*rng.randf_range(.028,.068)
  var knees := PackedVector3Array()
  var widths := PackedFloat32Array()
  for row in 9:
   var t := row/8.0
   knees.append(foot+Vector3.UP*(height*t)+lean*(t*t-.17*sin(PI*t)))
   widths.append(lerpf(.00142,.00068,t))
  Forms.tube(surface,knees,widths,green,6,.97,.032)
  for node in range(1+stage,7):
   var ray := _ray(phase+node*2.399963+stem*1.21)
   var reach := rng.randf_range(.027,.059)*(1.0-.081*node)
   var tip := knees[node]+ray*reach+Vector3.UP*(.51*reach)
   Forms.leaflet(surface,knees[node],tip,ray.cross(Vector3.UP),.00165+.00024*sin(node),
    .0011,green.lightened(.08+.09*sin(node*2.2)))
  _peduncle(surface,knees[8],outward,rng,green,stage,phase+stem)
  if stage==1 or stem==0:
   _peduncle(surface,knees[6],outward.rotated(Vector3.UP,1.17),rng,green,stage,phase+stem+.63)

static func _ray(angle: float) -> Vector3:
 return Vector3(cos(angle),0,sin(angle))

static func _round_leaf(surface: SurfaceTool, leaf: Vector3, ray: Vector3, length: float, tint: Color) -> void:
 var side := ray.cross(Vector3.UP)
 var last := PackedVector3Array()
 for row in 10:
  var t := row/9.0
  var center := leaf+ray*(length*t)+Vector3.UP*(length*(.12*sin(PI*t)-.19*t*t))
  var width := length*.56*pow(maxf(0.0,sin(PI*pow(t,.81))),.71)
  var scallop := 1.0 if row%2==0 else .90
  var skirt := Vector3.DOWN*width*.19
  var band := PackedVector3Array([center-side*width*scallop+skirt,center,center+side*width*scallop+skirt])
  if row>0:
   for edge in 2:
    var left := float(edge)*.5
    var right := left+.5
    var low := BASAL_UV if row==1 else float(row-1)/9.0
    var high := BASAL_UV if row==1 else t
    Forms.leaf_triangle(surface,last[edge],band[edge],last[edge+1],
     Vector2(left,low),Vector2(left,high),Vector2(right,low),tint)
    Forms.leaf_triangle(surface,last[edge+1],band[edge],band[edge+1],
     Vector2(right,low),Vector2(left,high),Vector2(right,high),tint)
  last = band

static func _peduncle(surface: SurfaceTool, fork: Vector3, ray: Vector3, rng: RandomNumberGenerator,
 green: Color, stage: int, phase: float) -> void:
 var reach := rng.randf_range(.023,.051)
 var rise := rng.randf_range(.023,.053)
 var seat := fork+ray*reach+Vector3.UP*(rise*.83)
 var down := (ray*rng.randf_range(.23,.57)-Vector3.UP).normalized()
 var control_a := fork+ray*reach*.15+Vector3.UP*rise*1.31
 var control_b := seat-down*rise*.56
 var curve := PackedVector3Array()
 var radii := PackedFloat32Array()
 for row in 11:
  var t := row/10.0
  var middle := control_a.lerp(control_b,t)
  var a := fork.lerp(control_a,t).lerp(middle,t)
  var b := middle.lerp(control_b.lerp(seat,t),t)
  curve.append(a.lerp(b,t))
  radii.append(lerpf(.00086,.00042,t))
 Forms.tube(surface,curve,radii,green,7,1.0,.02)
 var size := rng.randf_range(.83,1.20)
 if stage==2:
  _capsule(surface,seat,down,ray.cross(Vector3.UP),size,phase)
 else:
  _bell(surface,seat,down,ray.cross(Vector3.UP),size,phase,stage)

static func _sepals(surface: SurfaceTool, seat: Vector3, axis: Vector3, side: Vector3,
 size: float, phase: float, dry: bool) -> void:
 var green := Color("#637c48") if not dry else Color("#88714d")
 for sepal in 5:
  var ray := side.rotated(axis,phase+sepal*TAU/5.0)
  var at := seat+ray*.00133*size
  var elbow := at+(axis*.0033+ray*.0014)*size
  var tip := at+(axis*.0074+ray*.0032)*size
  var width := axis.cross(ray)*.00055*size
  Forms.triangle(surface,at-width,at+width,elbow,green)
  Forms.triangle(surface,at+width,tip,elbow,green.lightened(.04))
  Forms.triangle(surface,elbow,tip,at-width,green)

static func _bell(surface: SurfaceTool, seat: Vector3, axis: Vector3, side: Vector3,
 size: float, phase: float, stage: int) -> void:
 const SIDES := 40
 const ROWS := 11
 var tint := Color("#5663b0").lerp(Color("#8574bd"),.30+.19*sin(phase*2.2)+.12*stage)
 # The bell is a continuous corolla with a separate inner wall and five shallow lobes.
 surface.set_uv2(Vector2(.5,BELL_UV))
 for layer in 2:
  var prior := PackedVector3Array()
  for row in ROWS+1:
   var t := float(row)/ROWS
   var band := PackedVector3Array()
   for index in SIDES:
    var turn := index*TAU/SIDES
    var ray := side.rotated(axis,turn+phase)
    var lobe := .5+.5*cos(5.0*turn)
    var flare := smoothstep(.72,1.0,t)
    var radius := .00165+.0083*pow(t,.83)+flare*(.00030+.00165*lobe)
    var length := .0205*t+flare*(.0034*lobe-.0017+.00027*sin(5.0*turn+phase))
    band.append(seat+(ray*(radius-layer*.00018)+axis*length)*size)
   if row>0:
    for index in SIDES:
     var next := (index+1)%SIDES
     var vein := .048*cos(index*TAU/6.0)+.041*sin(index*1.91+phase)
     var color := tint.lightened(.08*t+vein) if layer==0 else tint.lightened(.16-.14*t+vein)
     if layer==0:
      Forms.triangle(surface,prior[index],band[index],prior[next],color)
      Forms.triangle(surface,prior[next],band[index],band[next],color)
     else:
      Forms.triangle(surface,prior[index],prior[next],band[index],color)
      Forms.triangle(surface,prior[next],band[next],band[index],color)
   prior = band
 var throat := seat+axis*.0017*size
 var stigma := seat+axis*.0167*size
 var style := Color("#d3c9b3")
 Forms.tube(surface,[throat,throat.lerp(stigma,.53),stigma],[.00039,.00036,.00027],style,6)
 for lobe in 3:
  var ray := side.rotated(axis,phase+lobe*TAU/3.0)
  var tip := stigma+(axis*.0011+ray*.00155)*size
  Forms.tube(surface,[stigma,stigma.lerp(tip,.51)+axis*.00055*size,tip],[.00026,.00023,.00012],style,5)
 surface.set_uv2(Vector2(-1,-1))
 _sepals(surface,seat+axis*.00063*size,axis,side,size,phase,false)

static func _capsule(surface: SurfaceTool, seat: Vector3, axis: Vector3, side: Vector3,
 size: float, phase: float) -> void:
 const SIDES := 24
 var prior := PackedVector3Array()
 var ripe := cos(phase*2.4)>-.48
 var skin := Color("#977652") if ripe else Color("#81974a")
 surface.set_uv2(Vector2(.5,CAPSULE_UV))
 for row in 7:
  var t := row/6.0
  var base_radius := .00124+.00267*pow(sin(PI*t*.91),.69)
  var band := PackedVector3Array()
  for index in SIDES:
   var turn := index*TAU/SIDES
   var ray := side.rotated(axis,phase+turn)
   var radius := base_radius*(1.0+.132*cos(turn*3.0))
   band.append(seat+(axis*(t*.0079)+ray*radius)*size)
  if row>0:
   for index in SIDES:
    # Three small pores open toward the stalk end of the nodding capsule.
    var next := (index+1)%SIDES
    var tint := skin.lightened(.12*cos(index*TAU/8.0)+.057*sin(index*2.1))
    if ripe and row==3 and index%8==2:
     _pore_rim(surface,PackedVector3Array([prior[index],band[index],band[next],prior[next]]),tint)
     continue
    Forms.triangle(surface,prior[index],band[index],prior[next],tint)
    Forms.triangle(surface,prior[next],band[index],band[next],tint)
  prior = band
 if ripe:
  surface.set_uv2(Vector2(.5,PORE_UV))
  Forms.cluster(surface,seat+axis*.0036*size,Vector3(.0021,.0023,.0021)*size,
   phase,Color("#513b2a"),7,4,.29)
 surface.set_uv2(Vector2(-1,-1))
 _sepals(surface,seat+axis*.0068*size,axis,side,size,phase,ripe)

static func _pore_rim(surface: SurfaceTool, corners: PackedVector3Array, tint: Color) -> void:
 var center := (corners[0]+corners[1]+corners[2]+corners[3])*.25
 var outer := PackedVector3Array()
 var inner := PackedVector3Array()
 for edge in 4:
  var corner := corners[edge]
  var middle := corner.lerp(corners[(edge+1)%4],.5)
  outer.append(corner)
  outer.append(middle)
  inner.append(center.lerp(corner,.51))
  inner.append(center.lerp(middle,.70))
 for edge in 8:
  var next := (edge+1)%8
  Forms.triangle(surface,outer[edge],outer[next],inner[edge],tint)
  Forms.triangle(surface,inner[edge],outer[next],inner[next],tint)
