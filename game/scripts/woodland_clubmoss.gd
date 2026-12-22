extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPECIES := &"BogClubmoss"
const RUNNER_LEAF_UV := -1.35
const STALK_LEAF_UV := -1.36
const CONE_SCALE_UV := -1.37
const SPORANGIUM_UV := -1.38
const RUNNER_FOOTPRINT := [Vector3(-.053,.003,.006),Vector3(.062,.005,.009),Vector3(.033,.004,-.035)]
const BASAL_GREEN := Color("#819d43")
const PHYLLOTAXIS := 2.399963

static func plant_mesh(variant: int, material: Material) -> ArrayMesh:
 var leaf := Forms.start()
 var rng := RandomNumberGenerator.new()
 rng.seed = 561031+variant*1879
 var fork := Vector3(.002,.005,-.003)
 var stem := PackedVector3Array([Vector3(-.052,.002,.006),Vector3(-.032,.003,-.002),
  Vector3(-.014,.004,-.007),fork,Vector3(.020,.004,.006),Vector3(.041,.004,.013),
  Vector3(.061,.005,.009)])
 _runner(leaf,stem,BASAL_GREEN,rng)
 if variant!=1:
  var tip := RUNNER_FOOTPRINT[2]+Vector3(rng.randf_range(-.008,.008),0,0)
  var branch := PackedVector3Array([fork,Vector3(.006,.004,-.013),Vector3(.017,.004,-.027),tip])
  _runner(leaf,branch,BASAL_GREEN.lightened(.045),rng)
 if variant>0:
  _fertile_shoot(leaf,fork,variant==2,rng)
 leaf.set_material(material)
 return Forms.finish(leaf)

static func _runner(surface: SurfaceTool, path: PackedVector3Array, tone: Color,
                    rng: RandomNumberGenerator) -> void:
 var radii := PackedFloat32Array()
 for i in path.size():
  radii.append(lerpf(.00074,.00031,float(i)/(path.size()-1)))
 Forms.tube(surface,path,radii,tone.darkened(.27),6,1.0,.042)
 for index in range(1,path.size()-1):
  var neck := path[index]
  var root := neck+Vector3(rng.randf_range(-.006,.006),-.009,rng.randf_range(-.005,.005))
  Forms.tube(surface,[neck,neck.lerp(root,.56)+Vector3(.001,0,0),root],
   [.00035,.00023,.00007],Color("#78633b"),5,1.0,.071)
 var row := 0
 for segment in range(1,path.size()):
  var a := path[segment-1]
  var b := path[segment]
  var heading := a.direction_to(b)
  var side := heading.cross(Vector3.UP).normalized()
  var count := maxi(1,roundi(a.distance_to(b)/.00155))
  for index in count:
   var t := (index+.20)/count
   var phase := row*PHYLLOTAXIS+.21*sin(row*1.73)
   var radial := side.rotated(heading,phase)
   var foot := a.lerp(b,t)+radial*.00044
   var axis := (heading*.53+radial*.78+Vector3.UP*.66).normalized()
   var progress := (float(segment-1)+t)/(path.size()-1)
   var tint := Color("#867440").lerp(tone,smoothstep(0.0,.76,progress))
   var length := rng.randf_range(.0043,.0060)*lerpf(.71,1.0,progress)
   _microphyll(surface,foot,axis,length,.00049,tint.lightened(rng.randf_range(-.12,.13)),
    RUNNER_LEAF_UV)
   row += 1
 surface.set_uv2(Vector2(-1,-1))

static func _fertile_shoot(surface: SurfaceTool, foot: Vector3, ripe: bool,
                           rng: RandomNumberGenerator) -> void:
 var height := rng.randf_range(.046,.061)
 var lean := Vector3(rng.randf_range(-.007,.008),0,rng.randf_range(-.006,.012))
 var cone_base := foot+Vector3.UP*height*.59+lean*.69
 var mid := foot.lerp(cone_base,.43)-lean*.14
 Forms.tube(surface,[foot,mid,cone_base],[.00087,.00079,.00076],Color("#7b8b48"),7,1.0,.045)
 for index in 35:
  var t := .035+.93*float(index)/35
  var phase := index*PHYLLOTAXIS
  var ray := Vector3(cos(phase),0,sin(phase))
  var at := foot.lerp(mid,t/.43) if t<.43 else mid.lerp(cone_base,inverse_lerp(.43,1.0,t))
  var axis := (ray*.55+Vector3.UP*(.64+.21*t)).normalized()
  var straw := Color("#aba05f") if ripe else Color("#a9ad46")
  var tint := BASAL_GREEN.lerp(straw,rng.randf_range(.16,.61))
  _microphyll(surface,at+ray*.00048,axis,rng.randf_range(.0042,.0056),.00040,tint,STALK_LEAF_UV)
 surface.set_uv2(Vector2(-1,-1))
 _strobilus(surface,cone_base,Vector3.UP*height*.41+lean*.31,ripe,rng)

static func _strobilus(surface: SurfaceTool, base: Vector3, rise: Vector3, ripe: bool,
                        rng: RandomNumberGenerator) -> void:
 var stalk := rise.normalized()
 var side := stalk.cross(Vector3.RIGHT).normalized()
 var stem := Color("#96783e") if ripe else Color("#829540")
 Forms.tube(surface,[base,base+rise*.15,base+rise*.74,base+rise],
  [.00077,.00136,.00110,.00018],stem,8)
 for index in 63:
  var t := (index+.19)/63
  var ray := side.rotated(stalk,index*PHYLLOTAXIS+.10*sin(index*.83))
  var belly := .00058+.00068*sin(PI*t)
  var at := base+rise*t+ray*belly
  var axis := (ray*(.89-.30*t)+stalk*(.37+.32*t)).normalized()
  var length := rng.randf_range(.0035,.0046)*(1.0-.38*t)
  var tint := Color("#b39a4b").lerp(Color("#cbb975"),t) if ripe else Color("#8da43b").lerp(Color("#b9c852"),t)
  if ripe and index%3!=0:
   surface.set_uv2(Vector2(.5,SPORANGIUM_UV))
   Forms.cluster(surface,at+ray*.00081+stalk*.00102,Vector3(.00068,.00054,.00064),float(index),
    Color("#cfb462"),7,4,.08)
  _microphyll(surface,at,axis,length,.00103-.00030*t,tint.lightened(rng.randf_range(-.11,.10)),CONE_SCALE_UV)
 surface.set_uv2(Vector2(-1,-1))

static func _microphyll(surface: SurfaceTool, base: Vector3, axis: Vector3, length: float,
                         width: float, tone: Color, tag: float) -> void:
 var side := axis.cross(Vector3.UP).normalized()*width
 var shoulder := base+axis*length*.32
 var ridge := shoulder+Vector3.UP*width*.31
 var knee := base+axis*length*.66+Vector3.UP*length*.11
 var tip := base+axis*length*.86+Vector3.UP*length*.30
 var foot_uv := Vector2(.5,tag)
 var left_uv := Vector2(0,tag)
 var right_uv := Vector2(1,tag)
 Forms.leaf_triangle(surface,base,shoulder-side,ridge,foot_uv,left_uv,foot_uv,tone.darkened(.09))
 Forms.leaf_triangle(surface,base,ridge,shoulder+side,foot_uv,foot_uv,right_uv,tone)
 Forms.leaf_triangle(surface,shoulder-side,knee-side*.34,ridge,left_uv,left_uv,foot_uv,tone.darkened(.05))
 Forms.leaf_triangle(surface,ridge,knee-side*.34,knee+side*.34,foot_uv,left_uv,right_uv,tone)
 Forms.leaf_triangle(surface,ridge,knee+side*.34,shoulder+side,foot_uv,right_uv,right_uv,tone.lightened(.065))
 Forms.leaf_triangle(surface,knee-side*.34,tip,knee+side*.34,left_uv,foot_uv,right_uv,tone.lightened(.095))
