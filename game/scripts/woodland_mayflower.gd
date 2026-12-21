extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const FLOWER_UV := -1.675
const STEM := Color("#799556")
const BLADE := Color("#577938")
const CREAM := Color("#efedda")
# The lobes sit behind the clasping leaf base, followed by the smooth oval margin.
const MARGIN := [
 Vector2(0.0,0.0),Vector2(.56,-.117),Vector2(.88,.014),Vector2(1.0,.238),
 Vector2(.94,.448),Vector2(.73,.677),Vector2(.43,.848),Vector2(.19,.955),Vector2(0,1.016)
]

static func grow(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var direction := Vector3(cos(phase),0,sin(phase))
 var basal := Vector3.DOWN*.016
 if variant==1:
  var crown := direction*.012+Vector3.UP*rng.randf_range(.057,.080)
  Forms.tube(surface,[basal,crown],[.00162,.00102],STEM,6)
  _blade(surface,crown,direction,Vector2(rng.randf_range(.057,.082),.028),rng)
  return
 var low := direction*.009+Vector3.UP*rng.randf_range(.076,.094)
 var high := low-direction*.011+Vector3.UP*rng.randf_range(.030,.042)
 var spike := high+direction*.009+Vector3.UP*.020
 var stems := PackedVector3Array([basal,low,high])
 var radii := PackedFloat32Array([.0023,.00185,.00131])
 if variant==2:
  spike += Vector3.UP*.020
  var upper := high.lerp(spike,.56)
  stems.append(upper)
  radii.append(.00113)
  _blade(surface,upper,direction.rotated(Vector3.UP,.93),Vector2(.048,.019),rng)
 stems.append(spike)
 radii.append(.00092)
 Forms.tube(surface,stems,radii,STEM,7)
 _blade(surface,low,direction,Vector2(rng.randf_range(.077,.093),.035),rng)
 var other := direction.rotated(Vector3.UP,PI+rng.randf_range(-.42,.37))
 _blade(surface,high,other,Vector2(rng.randf_range(.055,.071),.026),rng)
 _raceme(surface,spike,direction,rng)

static func _blade(surface: SurfaceTool, joint: Vector3, heading: Vector3, size: Vector2,
 rng: RandomNumberGenerator) -> void:
 var root := joint+heading*.0038
 Forms.tube(surface,[joint,root],[.00135,.00094],STEM,5)
 var axis := (heading+Vector3.UP*rng.randf_range(.15,.39)).normalized()
 var across := Vector3.UP.cross(axis).normalized().rotated(axis,rng.randf_range(-.24,.24))
 var up := axis.cross(across)
 var tone := BLADE.lightened(rng.randf_range(-.065,.115))
 var steps := (MARGIN.size()-1)*3
 for side: float in [-1.0,1.0]:
  var last := PackedVector3Array([root,root,root])
  for row in range(1,steps+1):
   var rank := float(row)/steps
   var index := mini(floori(row/3.0),MARGIN.size()-2)
   var margin: Vector2 = MARGIN[index].lerp(MARGIN[index+1],(row-index*3.0)/3.0)
   var keel := root+axis*size.x*rank+up*size.x*(.11*sin(PI*rank)-.165*rank*rank)
   var rim := root+axis*size.x*margin.y+across*size.y*side*margin.x-up*size.x*.117*rank*rank
   var mid := keel.lerp(rim,.51)+up*size.y*.064*margin.x*cos(rank*TAU*3.0)
   if row==steps:
    rim = keel
    mid = keel
   var next := PackedVector3Array([keel,mid,rim])
   for span in 2:
    var u := .5+side*span*.25
    var v := float(row-1)/steps
    var a := Vector2(u,v)
    var b := Vector2(u+side*.25,v)
    var c := Vector2(u,rank)
    var d := Vector2(u+side*.25,rank)
    var tint := tone.darkened(.061 if span==1 else 0.0)
    if side>0.0:
     if row>1:
      Forms.leaf_triangle(surface,last[span],last[span+1],next[span],a,b,c,tint)
     if row<steps:
      Forms.leaf_triangle(surface,next[span],last[span+1],next[span+1],c,b,d,tint)
    else:
     if row>1:
      Forms.leaf_triangle(surface,last[span],next[span],last[span+1],a,c,b,tint)
     if row<steps:
      Forms.leaf_triangle(surface,next[span],next[span+1],last[span+1],c,d,b,tint)
   last = next

static func _raceme(surface: SurfaceTool, base: Vector3, heading: Vector3, rng: RandomNumberGenerator) -> void:
 var length := rng.randf_range(.035,.051)
 var stem_tip := base+heading*.008+Vector3.UP*length
 var stem_middle := base.lerp(stem_tip,.57)+heading*.0026
 Forms.tube(surface,[base,stem_middle,stem_tip],[.0010,.00076,.00040],STEM,6)
 for tier in 7:
  var t := (tier+.64)/7.0
  var node := base.lerp(stem_middle,t/.57) if t<.57 else stem_middle.lerp(stem_tip,(t-.57)/.43)
  for side: float in [-1,1]:
   var direction := heading.rotated(Vector3.UP,tier*2.399963+(PI if side<0 else 0.0))
   var reach := (.009-.0042*t)*rng.randf_range(.82,1.21)
   var foot := node+direction*reach+Vector3.UP*rng.randf_range(.002,.0045)
   Forms.tube(surface,[node,node.lerp(foot,.46)+Vector3.UP*.0017,foot],
    [.00052,.00036,.00027],STEM.lightened(.14),5)
   if tier>=5 and (tier==6 or side<0):
    Forms.cluster(surface,foot+Vector3.UP*.0014,Vector3(.00155,.00205,.00152),.4,CREAM.darkened(.042),5,3,.19)
   else:
    var normal := (direction*.54+Vector3.UP).normalized()
    _flower(surface,foot,normal,rng.randf_range(.83,1.13),tier*.48)

static func _flower(surface: SurfaceTool, foot: Vector3, axis: Vector3, size: float, phase: float) -> void:
 var across := axis.cross(Vector3.FORWARD).normalized()
 var second := across.cross(axis)
 var uv := Vector2(.5,FLOWER_UV)
 for quadrant in 4:
  var angle := quadrant*PI*.5+phase
  var ray := across*cos(angle)+second*sin(angle)
  var lateral := axis.cross(ray)*size*.00083
  var reach := size*(.00200 if quadrant%2==0 else .00181)
  var bend := foot+ray*reach*.56+axis*.00085
  var end := foot+ray*reach*.98+axis*.00042
  var outer := foot+ray*reach*1.25-axis*.00012
  var white := CREAM.lightened(.14 if quadrant%2==0 else .065)
  Forms.leaf_triangle(surface,foot,bend-lateral,bend+lateral,uv,uv,uv,white)
  Forms.leaf_triangle(surface,bend-lateral,end,bend+lateral,uv,uv,uv,white)
  Forms.leaf_triangle(surface,bend-lateral,outer,end,uv,uv,uv,white.lightened(.08))
  Forms.leaf_triangle(surface,bend+lateral,end,outer,uv,uv,uv,white)
  var stamen := foot+ray*size*.00091+axis*size*.00183
  Forms.tube(surface,[foot+ray*.00032,stamen],[.00022,.00012],CREAM,4)
  Forms.cluster(surface,stamen,Vector3(.00027,.00034,.00027)*size,angle,Color("#e3d395"),4,2,.18)
 var style := foot+axis*size*.00126
 Forms.cluster(surface,style,Vector3(.00037,.00062,.00037)*size,phase,Color("#d8daa7"),5,3,.13)
