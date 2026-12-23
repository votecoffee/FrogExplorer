extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPECIES := &"ThreeleafGoldthread"
const FOLIAGE := 0
const FLOWER := 1
const FRUIT := 2
const FORMS := 3
const GREEN := Color("#38603c")
const IVORY := Color("#f7f3df")
const GOLD := Color("#b98f36")
# The widest part is near the rounded tip. Alternating widths form shallow teeth.
const LEAF_WIDTHS := [.02,.24,.44,.59,.56,.77,.73,.91,.85,1.0,.90,.95,.75,.77,.51,.43,.028]

static func colony(stage: int, skin: Material) -> ArrayMesh:
 var surface := Forms.start()
 var rng := RandomNumberGenerator.new()
 rng.seed = 605131+stage*91
 for index in 5:
  var bearing := index*2.399963+rng.randf_range(-.25,.25)
  var direction := Vector3(cos(bearing),0,sin(bearing))
  var foot := direction*(.012+.011*index)
  var height := rng.randf_range(.028,.057)
  var joint := foot+direction*rng.randf_range(.006,.018)+Vector3.UP*height
  Forms.tube(surface,[foot-Vector3.UP*.003,foot.lerp(joint,.49)-direction*.003,joint],
   [.00082,.00066,.00052],GREEN.darkened(.16),5)
  var leaf_size := rng.randf_range(.014,.022)
  for lobe in range(-1,2):
   var angle := lobe*1.43+rng.randf_range(-.11,.11)
   var forward := direction.rotated(Vector3.UP,angle)
   var size := leaf_size*(.79 if lobe!=0 else 1.0)
   var tint := GREEN.lerp(Color("#5c804d"),rng.randf_range(.12,.87))
   _leaflet(surface,joint,forward,size,tint,lobe)
  if index in [1,3] and stage!=FOLIAGE:
   var peduncle := foot-direction*.007
   var bloom := peduncle+Vector3.UP*rng.randf_range(.075,.107)+direction*.013
   Forms.tube(surface,[peduncle-Vector3.UP*.003,peduncle.lerp(bloom,.68)-direction*.006,bloom],
    [.00072,.00057,.00037],GREEN.darkened(.13),5)
   if stage==FLOWER:
    _flower(surface,bloom,bearing,index==3)
   else:
    _fruit(surface,bloom,bearing)
 surface.set_material(skin)
 return Forms.finish(surface)

static func _leaflet(surface: SurfaceTool, base: Vector3, heading: Vector3, length: float,
 tone: Color, lobe: int) -> void:
 var across := heading.cross(Vector3.UP)
 var prior := PackedVector3Array()
 var segments := (LEAF_WIDTHS.size()-1)*2
 for row in segments+1:
  var t := float(row)/segments
  var mark := float(row)*.5
  var start := floori(mark)
  var finish := mini(start+1,LEAF_WIDTHS.size()-1)
  var rim := lerpf(LEAF_WIDTHS[start],LEAF_WIDTHS[finish],smoothstep(0.0,1.0,mark-start))
  var half_width := rim*length*.435
  var mid := base+heading*length*t+Vector3.UP*(.0020*sin(t*2.83)-.0028*t*t)
  var bend := across*(lobe*.0018*t*t)
  var west := mid+bend-across*half_width+Vector3.DOWN*(.0011*sin(t*PI))
  var east := mid+bend+across*half_width*(.91+.086*sin(t*5.6))+Vector3.DOWN*.0012
  if row>0:
   Forms.triangle(surface,prior[0],west,mid+bend,tone.darkened(.07))
   Forms.triangle(surface,prior[0],mid+bend,prior[1],tone.darkened(.07))
   Forms.triangle(surface,prior[1],mid+bend,east,tone.lightened(.04))
   Forms.triangle(surface,prior[1],east,prior[2],tone.lightened(.04))
   if row%6==4 and t<.88:
    _vein(surface,prior[1],mid+bend,west,east,across,tone)
  prior = PackedVector3Array([west,mid+bend,east])
 var vein := tone.lightened(.12)
 Forms.tube(surface,[base+Vector3.UP*.00015,base+heading*length*.51+Vector3.UP*.00148,prior[1]],
  [.00027,.00018,.00008],vein,4)

static func _vein(surface: SurfaceTool, start: Vector3, center: Vector3, west: Vector3, east: Vector3,
 across: Vector3, tone: Color) -> void:
 var high := Vector3.UP*.00009
 var pale := tone.lightened(.13)
 var branch := start.lerp(center,.57)+high
 Forms.triangle(surface,branch-across*.00012,branch+across*.00012,west.lerp(center,.13)+high,pale)
 Forms.triangle(surface,branch-across*.00012,east.lerp(center,.13)+high,branch+across*.00012,pale)

static func _flower(surface: SurfaceTool, base: Vector3, phase: float, narrow: bool) -> void:
 var count := 5 if narrow else 7
 for sepal in count:
  var angle := phase+TAU*sepal/count
  var dir := Vector3(cos(angle),0,sin(angle))
  var length := .007+.0008*cos(sepal*2.43+phase)
  var foot := base+dir*.00103
  _sepal(surface,foot,dir,length,.0011+.0012*sin(angle))
  var petal := dir.rotated(Vector3.UP,PI/count)
  var spoon := base+petal*.00355+Vector3.UP*.0022
  Forms.tube(surface,[base+petal*.0012,spoon],[.00024,.00040],GOLD,5)
  Forms.cluster(surface,spoon,Vector3(.00072,.00046,.00072),angle,GOLD.lightened(.15),6,3,.12)
 for stamen in 34:
  var angle := stamen*2.399963+phase
  var dir := Vector3(cos(angle),0,sin(angle))
  var span := .0010+.0014*sqrt(float(stamen)/34.0)
  var tip := base+dir*span+Vector3.UP*(.00155+.00165*cos(angle*2.3)*cos(angle*2.3))
  Forms.tube(surface,[base+dir*.0006,tip],[.00012,.00015],IVORY,3)
  Forms.cluster(surface,tip,Vector3(.00032,.00023,.00032),angle,IVORY,4,2,.18)
 Forms.cluster(surface,base+Vector3.UP*.0012,Vector3(.0013,.0017,.0013),phase,Color("#8c9a51"),6,3,.24)
 for style in 5:
  var angle := style*TAU/5.0+phase
  var dir := Vector3(cos(angle),0,sin(angle))
  var foot := base+dir*.00048
  var turn := foot+dir*.00082+Vector3.UP*(.0032+.00054*sin(angle))
  var tip := turn+dir*.00059+Vector3.DOWN*.00040
  Forms.tube(surface,[foot,turn,tip],[.00046,.00028,.00019],Color("#adb95d"),5)

static func _sepal(surface: SurfaceTool, foot: Vector3, direction: Vector3, length: float, tilt: float) -> void:
 var width := [.14,.39,.73,.97,1.0,.93,.70,.40,.19]
 var across := direction.cross(Vector3.UP)
 var prior := PackedVector3Array()
 for row in width.size():
  var t := float(row)/(width.size()-1)
  var center := foot+direction*(length*t)+Vector3.UP*(t*tilt-.0009*sin(t*PI))
  var half := across*float(width[row])*.00169
  var edge := Vector3.UP*(.00031*sin(PI*t))
  var west := center-half+edge
  var east := center+half+edge
  if row>0:
   Forms.triangle(surface,prior[0],prior[1],center,IVORY.darkened(.036))
   Forms.triangle(surface,prior[0],center,west,IVORY)
   Forms.triangle(surface,prior[1],prior[2],east,IVORY.darkened(.020))
   Forms.triangle(surface,prior[1],east,center,IVORY)
  prior = PackedVector3Array([west,center,east])

static func _fruit(surface: SurfaceTool, base: Vector3, phase: float) -> void:
 for pod in 6:
  var angle := phase+TAU*pod/6.0
  var dir := Vector3(cos(angle),0,sin(angle))
  var foot := base+dir*.0012
  var start := foot+dir*.0043+Vector3.UP*.0026
  var reach := .0070+.0013*cos(pod*3.84)
  var end := start+dir*reach+Vector3.UP*.0013
  var hook := end+dir*.00065-Vector3.UP*.00114
  var tone := Color("#87954f").lerp(Color("#a39a57"),.41+.38*sin(pod*2.68))
  Forms.tube(surface,[foot,start],[.00035,.00046],GREEN,5)
  Forms.tube(surface,[start,start.lerp(end,.45),end,hook],
   [.00092,.00158,.00049,.00011],tone,6,.70,.13)
