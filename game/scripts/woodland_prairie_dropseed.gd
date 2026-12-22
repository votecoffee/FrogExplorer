extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const PANICLE_UV := -2.25
const SPIKELET_UV := -2.26
const FRUIT_UV := -2.27

static func grow(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var scale := rng.randf_range(.87,1.10)
 var bronze := Color("#9d8456")
 var grass := Color("#597444")
 # Short new blades and old, arching blades emerge from the same basal crown.
 for blade in 112+variant*10:
  var outward := _ray(phase+blade*2.399963+rng.randf_range(-.24,.24))
  var root := outward*(rng.randf_range(.004,.083)*scale)-Vector3.UP*.015
  var spread := rng.randf_range(.105,.313)*scale
  var rise := rng.randf_range(.145,.263)*scale
  var end_height := lerpf(.102,.019,(spread/scale-.105)/.208)+rng.randf_range(-.017,.034)
  var tint := grass.lightened(rng.randf_range(-.18,.12))
  var ripeness := rng.randf()
  if variant==2 or ripeness<.07+.05*variant:
   tint = tint.lerp(bronze,.52+.41*ripeness)
  _blade(surface,root,outward,Vector3(spread,rise,end_height*scale),rng.randf_range(.00120,.00194)*scale,tint)
 # Older leaves persist as a low, flattened fringe under the growing crown.
 for blade in 22:
  var outward := _ray(phase+blade*2.399963)
  var root := outward*rng.randf_range(.039,.083)-Vector3.UP*.013
  var shape := Vector3(rng.randf_range(.16,.29),rng.randf_range(.047,.11),rng.randf_range(.018,.047))*scale
  _blade(surface,root,outward,shape,.0012,bronze.darkened(rng.randf_range(.08,.29)))
 for stem in 5+variant:
  var outward := _ray(phase+stem*2.399963+rng.randf_range(-.26,.26))
  var foot := outward*(rng.randf_range(.035,.067)*scale)-Vector3.UP*.016
  var stem_height := rng.randf_range(.39,.58)*scale
  var elbow := foot+Vector3.UP*(stem_height*.60)+outward*.023
  var shoulder := foot+Vector3.UP*stem_height+outward*(rng.randf_range(.061,.123)*scale)
  var tone := grass.lerp(bronze,.61 if variant==2 else .14+.09*variant)
  Forms.tube(surface,[foot,elbow,shoulder],[.00165,.00117,.00074],tone,6,.96,.023)
  Forms.tube(surface,[elbow-Vector3.UP*.016,elbow+Vector3.UP*.009],
   [.00144,.00142],tone.lightened(.08),6)
  _blade(surface,elbow,outward,Vector3(.113,.064,.037)*scale,.00129,tone)
  _panicle(surface,shoulder,outward,rng,phase+stem*1.31,scale,tone,variant==2)

static func _ray(angle: float) -> Vector3:
 return Vector3(cos(angle),0,sin(angle))

static func _blade(surface: SurfaceTool, root: Vector3, outward: Vector3,
 shape: Vector3, width: float, tint: Color) -> void:
 var span := outward.cross(Vector3.UP)
 var last := PackedVector3Array()
 var rows := 11
 for row in rows+1:
  var t := float(row)/rows
  var reach := shape.x*(.10*t+.90*t*t)
  var lift := shape.y*sin(PI*t)+shape.z*t
  var rib := root+outward*reach+Vector3.UP*lift+span*(shape.x*.07*t*t)
  var half := width*(.67+.85*t)*pow(1.0-t,.77)
  var lip := Vector3.UP*half*(.53+.29*sin(t*PI))+outward*half*.40
  var edge := span.rotated(outward,.43*t)*half
  var band := PackedVector3Array([rib-edge+lip,rib,rib+edge+lip*.77])
  if row>0:
   var prior := float(row-1)/rows
   var old_rib := Vector2(.5,prior)
   var mid := Vector2(.5,t)
   Forms.leaf_triangle(surface,last[0],last[1],band[0],Vector2(0,prior),old_rib,Vector2(0,t),tint)
   Forms.leaf_triangle(surface,last[1],band[1],band[0],old_rib,mid,Vector2(0,t),tint)
   Forms.leaf_triangle(surface,last[1],last[2],band[1],old_rib,Vector2(1,prior),mid,tint.darkened(.09))
   Forms.leaf_triangle(surface,last[2],band[2],band[1],Vector2(1,prior),Vector2(1,t),mid,tint.darkened(.09))
  last = band

static func _panicle(surface: SurfaceTool, base: Vector3, outward: Vector3, rng: RandomNumberGenerator,
 phase: float, scale: float, tone: Color, ripe: bool) -> void:
 var crown := base+(Vector3.UP*rng.randf_range(.152,.236)+outward*.034)*scale
 surface.set_uv2(Vector2(.5,PANICLE_UV))
 Forms.tube(surface,[base,base.lerp(crown,.56),crown],[.00071,.00051,.00020],tone,5)
 # Longer primary branches below and close-set short branches near the apex.
 for rank in 7:
  var up := rank/7.0
  var joint := base.lerp(crown,up)
  var count := 2 if rank<5 else 1
  for branch in count:
   var turn := phase+rank*2.399963+branch*PI+.22*sin(rank*3.1+phase)
   var ray := _ray(turn)
   var reach := lerpf(.064,.011,up)*rng.randf_range(.79,1.15)*scale
   var lift := lerpf(.055,.024,up)*rng.randf_range(.82,1.13)*scale
   var tip := joint+ray*reach+Vector3.UP*lift
   var knee := joint.lerp(tip,.53)-Vector3.UP*(.0038*scale)
   surface.set_uv2(Vector2(.5,PANICLE_UV))
   Forms.tube(surface,[joint,knee,tip],[.00043,.00030,.00015],tone.lightened(.11),4)
   for spur in (4 if rank<3 else 3):
    var t := .24+.22*spur
    var fork := knee.lerp(tip,(t-.53)/.47) if t>.53 else joint.lerp(knee,t/.53)
    var side := ray.rotated(Vector3.UP,(1.0 if spur%2 else -1.0)*.66)
    var seat := fork+(side*lerpf(.020,.008,up)+Vector3.UP*.010)*scale
    surface.set_uv2(Vector2(.5,PANICLE_UV))
    Forms.tube(surface,[fork,seat],[.00024,.00013],tone.lightened(.17),4)
    _spikelet(surface,seat,side,rng.randf_range(.77,1.16)*scale,turn+spur,ripe)
   _spikelet(surface,tip,ray,rng.randf_range(.77,1.16)*scale,turn,ripe)
 surface.set_uv2(Vector2(-1,-1))

static func _spikelet(surface: SurfaceTool, foot: Vector3, ray: Vector3, size: float,
 phase: float, ripe: bool) -> void:
 var hull := Color("#a7ad75").lerp(Color("#927881"),.28+.22*sin(phase*2.1))
 if ripe:
  hull = Color("#b7a074").lightened(.08*sin(phase*2.7))
 var tangent := (Vector3.UP*.83+ray*.55).normalized()
 var across := ray.cross(Vector3.UP)
 var tip := foot+tangent*(.0047*size)
 surface.set_uv2(Vector2(.5,SPIKELET_UV))
 Forms.cluster(surface,foot.lerp(tip,.46),Vector3(.00079,.00159,.00083)*size,phase,hull,5,3)
 # The narrow, pointed glumes are unequal and flare around the ripe floret.
 var back := foot+tangent*(.0053*size)-across*(.00065*size)
 var front := foot+tangent*(.0031*size)+across*(.00051*size)
 Forms.triangle(surface,foot,foot.lerp(tip,.47)-across*.00107*size,back,hull.darkened(.13))
 Forms.triangle(surface,foot,foot.lerp(tip,.41)+across*.00104*size,front,hull.lightened(.12))
 if ripe and sin(phase*4.1)>.53:
  surface.set_uv2(Vector2(.5,FRUIT_UV))
  Forms.cluster(surface,foot+tangent*.0026*size+ray*.00067*size,Vector3(.00076,.00080,.00070)*size,
   phase,Color("#9c7751"),6,3,.34)
