extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const COLLAR_UV := -2.21
const BLOOM_UV := -2.22
const FRUIT_UV := -2.23

static func grow(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var height := rng.randf_range(.90,1.17)
 var lean := _ray(phase)*rng.randf_range(.024,.089)
 var stem := Color("#647349").lerp(Color("#82714e"),variant*.19)
 var points := PackedVector3Array()
 var radii := PackedFloat32Array()
 for row in 11:
  var t := row/10.0
  points.append(Vector3.UP*(height*t-.014)+lean*t*t)
  radii.append(lerpf(.0045,.0021,t))
 Forms.tube(surface,points,radii,stem,8,1.0,.047)
 for index in 60:
  var t := rng.randf_range(.21,.94)
  var ray := _ray(phase+index*2.399963)
  var foot := Vector3.UP*(height*t-.014)+lean*t*t+ray*lerpf(.0045,.0021,t)
  var wing := ray.cross(Vector3.UP)*.00013
  var tip := foot+ray*rng.randf_range(.0014,.0028)-Vector3.UP*rng.randf_range(.0002,.0013)
  Forms.triangle(surface,foot-wing,foot+wing,tip,stem.lightened(.26))
 for node in range(2,9):
  var direction := _ray(phase+node*PI*.5+.13*sin(node*1.3))
  var length := rng.randf_range(.145,.184)*(1.22-.075*node)
  var green := Color("#3c5c33").lerp(Color("#60824b"),rng.randf_range(.20,.65))
  if variant==2:
   green = green.lerp(Color("#82764c"),.52)
  _leaf_pair(surface,points[node],direction,length,green)
 _crown(surface,rng,points,phase,variant,stem)

static func _ray(angle: float) -> Vector3:
 return Vector3(cos(angle),0,sin(angle))

static func _leaf_pair(surface: SurfaceTool, node: Vector3, direction: Vector3,
 length: float, tint: Color) -> void:
 var side := direction.cross(Vector3.UP)
 # Both blades share one broad row at the stem instead of separate petioles.
 var collar := PackedVector3Array()
 for column in 5:
  var v := float(column-2)*.5
  collar.append(node+side*(v*length*.136)-Vector3.UP*(absf(v)*length*.036))
 for sign: float in [-1.0,1.0]:
  var last := collar.duplicate()
  if sign<0.0:
   last.reverse()
  for row in range(1,23):
   var t := row/22.0
   var blade_width := length*(.136+.42*t)*pow(1.0-t,1.27)
   var rib := node+direction*(length*t*sign)+Vector3.UP*(length*(.09*sin(PI*t)-.32*t*t))
   var band := PackedVector3Array()
   for column in 5:
    var v := float(column-2)*.5
    var edge := absf(v)
    var scallop := 1.0-.145*edge*float(row%2)
    var curl := blade_width*(-.27*edge-.11*sin(t*TAU+sign)*v)
    var wrinkle := blade_width*.08*sin(row*1.66+column*.51)*sin(PI*edge)
    band.append(rib+side*(blade_width*v*scallop*sign)+Vector3.UP*(curl+wrinkle))
   var old_y := COLLAR_UV if row==1 else float(row-1)/22.0
   var new_y := COLLAR_UV if row==1 else t
   for column in 4:
    var a := column*.25
    var b := (column+1)*.25
    var color := tint.lightened(.046*sin(row*.65+column*1.84))
    Forms.leaf_triangle(surface,last[column],last[column+1],band[column],
     Vector2(a,old_y),Vector2(b,old_y),Vector2(a,new_y),color)
    Forms.leaf_triangle(surface,last[column+1],band[column+1],band[column],
     Vector2(b,old_y),Vector2(b,new_y),Vector2(a,new_y),color)
   last = band

static func _crown(surface: SurfaceTool, rng: RandomNumberGenerator, points: PackedVector3Array,
 phase: float, variant: int, stem: Color) -> void:
 var top := points[10]
 var width := rng.randf_range(.078,.115)
 # Uneven branches reach nearly one plane. Each branch carries several disk heads.
 for branch in 7:
  var direction := _ray(phase+branch*2.399963)
  var radius := sqrt(float(branch)/6.0)*width
  var foot := points[8 if branch%2 else 9]
  var end := top+direction*radius+Vector3.UP*rng.randf_range(-.035,.003)
  Forms.tube(surface,[foot,foot.lerp(end,.55)+Vector3.UP*.009,end],
   [.0021,.0012,.00066],stem,6)
  for head in (6 if branch<3 else 5):
   var outward := _ray(phase+head*2.399963+branch*.48)
   var spread := 0.0 if head==0 else rng.randf_range(.008,.014)
   var lift := rng.randf_range(.011,.018)+(.006 if head==0 else 0.0)
   var seat := end+outward*spread+Vector3.UP*lift
   Forms.tube(surface,[end,seat],[.00069,.00043],stem.lightened(.12),5)
   _head(surface,seat,rng.randf_range(.90,1.25),phase+head*1.07+branch*.65,variant)

static func _head(surface: SurfaceTool, seat: Vector3, size: float, phase: float, variant: int) -> void:
 var dried := variant==2
 var base_tint := Color("#7b8a66") if not dried else Color("#7d6950")
 var cup := seat+Vector3.UP*(.005*size)
 Forms.tube(surface,[seat,seat.lerp(cup,.55),cup],[.0011*size,.0024*size,.0033*size],base_tint,8)
 for bract in 9:
  var ray := _ray(phase+bract*TAU/9.0)
  var base := seat+ray*(.0010*size)
  var tip := cup+ray*(.0028*size)+Vector3.UP*(.0010*size)
  Forms.leaflet(surface,base,tip,ray.cross(Vector3.UP),.00082*size,.00026*size,
   base_tint.lightened(.08+.06*sin(bract*2.1)))
 for floret in 12:
  var ray := _ray(phase+floret*2.399963)
  var ring := sqrt((floret+.38)/12.0)
  var foot := cup+ray*(.0031*ring*size)
  if dried:
   if floret%4!=0:
    _fruit(surface,foot,ray,size,phase+floret*.63)
  else:
   var tint := Color("#ddd9c9").lerp(Color("#f3efe7"),.53+.23*sin(phase+floret*1.9))
   var mouth := foot+(Vector3.UP*(.0035-.0009*ring)+ray*.00064)*size
   surface.set_uv2(Vector2(.5,BLOOM_UV))
   Forms.tube(surface,[foot,mouth],[.00039*size,.00071*size],tint,5)
   for lobe in 5:
    var out := _ray(phase+lobe*TAU/5.0)
    var half := out.cross(Vector3.UP)*.00035*size
    Forms.triangle(surface,mouth-half,mouth+half,mouth+(out*.001+Vector3.UP*.00033)*size,tint)
   var throat := mouth+(Vector3.UP*.0016+ray*.00053)*size
   Forms.tube(surface,[mouth,throat],[.00012*size,.00013*size],tint.lightened(.09),4)
   for fork: float in [-1.0,1.0]:
    var tip := throat+(Vector3.UP*.0011+ray.rotated(Vector3.UP,fork*.88)*.0014)*size
    Forms.tube(surface,[throat,tip],[.00011*size,.000048*size],tint.lightened(.12),3)
  surface.set_uv2(Vector2(-1,-1))

static func _fruit(surface: SurfaceTool, foot: Vector3, ray: Vector3,
 size: float, phase: float) -> void:
 surface.set_uv2(Vector2(.5,FRUIT_UV))
 var tip := foot+(Vector3.UP*.0024+ray*.0008)*size
 Forms.tube(surface,[foot,foot.lerp(tip,.61),tip],[.00038*size,.00042*size,.00024*size],
  Color("#5a4936"),5)
 for bristle in 10:
  var out := _ray(phase+bristle*TAU/10.0)
  var wing := out.cross(Vector3.UP)*.000081*size
  var thread := tip+(Vector3.UP*(.0033+.0008*sin(bristle*3.1))+out*.0024+ray*.0011)*size
  Forms.triangle(surface,tip-wing,tip+wing,thread,Color("#cdc0a0").lightened(.11*sin(bristle*2.17)))
