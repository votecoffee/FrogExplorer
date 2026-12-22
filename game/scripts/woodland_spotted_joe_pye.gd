extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const STEM_UV := -1.84
const BLOOM_UV := -1.86
const SEED_UV := -1.88
const INVOLUCRE := Color("#75504f")
const COROLLA := Color("#ba729a")

static func grow(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var height := rng.randf_range(1.13,1.50)
 var lean := _ray(phase)*rng.randf_range(.047,.134)
 var stem := Color("#728854").lerp(Color("#8a7459"),variant*.18)
 var points := PackedVector3Array()
 var radii := PackedFloat32Array()
 for row in 13:
  var t := row/12.0
  points.append(_stem_point(t,height,lean))
  radii.append(lerpf(.0078,.0031,t))
 surface.set_uv2(Vector2(.5,STEM_UV))
 Forms.tube(surface,points,radii,stem,10,.96,.026)
 surface.set_uv2(Vector2(-1,-1))
 for node in 6:
  var t := .16+node*.115
  var whorl := _stem_point(t,height,lean)
  var count := 5 if node==2 or node==3 else 4
  for leaf in count:
   var direction := _ray(phase+leaf*TAU/count+node*1.05+rng.randf_range(-.12,.12))
   var length := rng.randf_range(.165,.224)*(1.0-.48*t)
   var green := Color("#496d42").lerp(Color("#77955a"),rng.randf_range(.06,.66))
   if variant==2 and node<2:
    green = green.lerp(Color("#8d8753"),.44)
   _leaf(surface,whorl,direction,length,green)
 _crown(surface,rng,height,lean,phase,variant)

static func _ray(angle: float) -> Vector3:
 return Vector3(cos(angle),0,sin(angle))

static func _stem_point(t: float, height: float, lean: Vector3) -> Vector3:
 return Vector3.UP*(height*t-.013)+lean*t*t

static func _leaf(surface: SurfaceTool, whorl: Vector3, direction: Vector3, length: float, tint: Color) -> void:
 var base := whorl+direction*.015+Vector3.UP*.006
 Forms.tube(surface,[whorl,base],[.0022,.00123],tint.lightened(.13),5)
 var side := direction.cross(Vector3.UP)
 var last := PackedVector3Array()
 var rows := 24
 for row in rows+1:
  var t := float(row)/rows
  var rib := base+direction*(length*t)+Vector3.UP*(length*(.20*sin(PI*t)-.25*t*t))
  var blade := pow(maxf(0.0,sin(PI*t)),.81)*(1.21-.46*t)
  var width := length*.213*blade
  var serrations := .84 if row%2==0 else 1.0
  var edge := rib-Vector3.UP*width*.26+direction*(length*.013 if row%2 else 0.0)
  var band := PackedVector3Array([edge-side*width*serrations,rib,edge+side*width*serrations*.96])
  if row>0:
   var previous := float(row-1)/rows
   var mid := Vector2(.5,t)
   var old_mid := Vector2(.5,previous)
   Forms.leaf_triangle(surface,last[0],last[1],band[0],Vector2(0,previous),old_mid,Vector2(0,t),tint)
   Forms.leaf_triangle(surface,last[1],band[1],band[0],old_mid,mid,Vector2(0,t),tint)
   Forms.leaf_triangle(surface,last[1],last[2],band[1],old_mid,Vector2(1,previous),mid,tint.darkened(.062))
   Forms.leaf_triangle(surface,last[2],band[2],band[1],Vector2(1,previous),Vector2(1,t),mid,tint.darkened(.062))
  last = band

static func _crown(surface: SurfaceTool, rng: RandomNumberGenerator, height: float, lean: Vector3,
 phase: float, variant: int) -> void:
 var stem := Color("#795765")
 var tip := _stem_point(1.0,height,lean)
 var reach := rng.randf_range(.104,.149)
 for branch in 7:
  var ray := _ray(phase+branch*TAU/6.0)
  var foot := _stem_point(.872+.015*(branch%3),height,lean)
  var joint := tip+ray*(0.0 if branch==6 else reach*rng.randf_range(.76,1.05))
  joint.y -= rng.randf_range(.028,.046)
  Forms.tube(surface,[foot,foot.lerp(joint,.58)+Vector3.UP*.020,joint],
   [.0031,.00186,.00123],stem,6,.93,.04)
  # Short secondary branches raise groups of heads to almost the same height.
  for cluster in 3:
   var spoke := _ray(phase+branch*.73+cluster*TAU/3.0)
   var fork := joint+spoke*rng.randf_range(.026,.038)+Vector3.UP*rng.randf_range(.029,.040)
   Forms.tube(surface,[joint,fork],[.00116,.00074],stem,5)
   for head_index in 3:
    var offset := _ray(phase+cluster*.88+head_index*TAU/3.0)*rng.randf_range(.007,.013)
    var head := fork+offset+Vector3.UP*rng.randf_range(.006,.016)
    Forms.tube(surface,[fork,head],[.00075,.00047],stem,5)
    var vigor := rng.randf_range(.81,1.22)
    var turn := phase+head_index*1.72+cluster*.94
    if variant==2:
     _seed_head(surface,head,vigor,turn)
    else:
     _flower_head(surface,head,vigor,turn,variant)

static func _bracts(surface: SurfaceTool, foot: Vector3, size: float, turn: float, dry: bool) -> void:
 var tone := INVOLUCRE.lerp(Color("#967e52"),.58 if dry else .08)
 for rank in 3:
  for index in 5:
   var direction := _ray(turn+index*TAU/5.0+rank*.51)
   var base := foot+direction*(.00074+.00068*rank)*size+Vector3.UP*(.0015*size*rank)
   var tip := base+(Vector3.UP*.0038+direction*.0013)*size
   Forms.leaflet(surface,base,tip,direction.cross(Vector3.UP),.00096*size,.00026*size,
    tone.lightened(rank*.048))

static func _flower_head(surface: SurfaceTool, foot: Vector3, size: float, phase: float, variant: int) -> void:
 _bracts(surface,foot,size,phase,false)
 surface.set_uv2(Vector2(.5,BLOOM_UV))
 for index in 12:
  var ray := _ray(phase+index*2.399963)
  var spread := sqrt((index+.1)/12.0)
  var base := foot+(Vector3.UP*.0050+ray*(.0028*spread))*size
  var lip := base+(Vector3.UP*(.0044-.0012*spread)+ray*.0013)*size
  var tint := COROLLA.lerp(Color("#db9ebc"),.28+.20*sin(index*1.83+phase)+.20*variant)
  Forms.tube(surface,[base,base.lerp(lip,.67),lip],[.00054*size,.00064*size,.00097*size],tint,5)
  for lobe in 5:
   var out := _ray(phase+lobe*TAU/5.0)
   var edge := out.cross(Vector3.UP)*.00053*size
   Forms.triangle(surface,lip-edge,lip+edge,lip+(out*.00144+Vector3.UP*.00038)*size,tint.lightened(.10))
  var style := lip+Vector3.UP*(.0026*size)+ray*.00064*size
  var pale := Color("#e2aecd")
  Forms.tube(surface,[lip,style],[.00018*size,.00012*size],pale,3)
  for fork: float in [-1.0,1.0]:
   var end := style+ray.rotated(Vector3.UP,fork*.69)*.0021*size+Vector3.UP*.00087*size
   Forms.tube(surface,[style,end],[.00013*size,.00007*size],pale,3)
 surface.set_uv2(Vector2(-1,-1))

static func _seed_head(surface: SurfaceTool, foot: Vector3, size: float, phase: float) -> void:
 _bracts(surface,foot,size,phase,true)
 surface.set_uv2(Vector2(.5,SEED_UV))
 for seed in 8:
  var ray := _ray(phase+seed*2.399963)
  var base := foot+(Vector3.UP*.0039+ray*(.0028*sqrt((seed+.15)/8.0)))*size
  var shoulder := base+(Vector3.UP*.0031+ray*.0010)*size
  Forms.tube(surface,[base,shoulder],[.00048*size,.00034*size],Color("#886846"),5)
  for hair in 9:
   var side := _ray(phase+hair*TAU/9.0+seed*.65)
   var tip := shoulder+(Vector3.UP*.0036+side*.0034+ray*.0006)*size
   var edge := side.cross(Vector3.UP)*.00009*size
   Forms.triangle(surface,shoulder-edge,shoulder+edge,tip,Color("#d2c2a3").lightened(.09*sin(hair*1.7)))
 surface.set_uv2(Vector2(-1,-1))
