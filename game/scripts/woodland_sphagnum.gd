extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const CAPITULUM_UV := -1.59
const SPREADING_UV := -1.60
const PENDENT_UV := -1.61
const SHOOTS := 86
const TONES := [Color("#677e3c"),Color("#897743"),Color("#8f5242")]
const PHYLLOTAXIS := 2.399963

static func cushion(variant: int, material: Material) -> ArrayMesh:
 var rng := RandomNumberGenerator.new()
 rng.seed = 608421+variant*913
 var surface := Forms.start()
 for shoot in SHOOTS:
  var angle := shoot*PHYLLOTAXIS+rng.randf_range(-.13,.13)
  var t := sqrt((shoot+.35)/SHOOTS)
  var edge := .94+.088*cos(3.0*angle+.46)+.055*sin(5.0*angle+variant)
  var root := Vector3(cos(angle)*.117,0,sin(angle)*.101)*t*edge
  root += Vector3(rng.randf_range(-.003,.003),0,rng.randf_range(-.003,.003))
  var size := rng.randf_range(.92,1.28)
  var height := rng.randf_range(.008,.016)+.009*(1.0-t*t)+.002*sin(angle*.7)
  var twist := rng.randf_range(0,TAU)
  var head := root+Vector3.UP*height+_ray(twist)*rng.randf_range(.0007,.004)
  var tint: Color = TONES[variant].lightened(rng.randf_range(-.15,.088))
  _shoot(surface,root,head,twist,size,tint,t>.90,rng)
 surface.set_material(material)
 return Forms.finish(surface)

static func _shoot(surface: SurfaceTool, root: Vector3, head: Vector3, twist: float,
                    size: float, tint: Color, edge: bool, rng: RandomNumberGenerator) -> void:
 var dark := tint.darkened(.29)
 var node := root.lerp(head,.67)
 if edge:
  Forms.tube(surface,[root-Vector3.UP*.005,node,head],[.00066,.00058,.00045],dark,4)
  for index in 2:
   var out := _ray(twist+index*2.64)
   var tip := node+(out*.0062-Vector3.UP*.0030)*size
   _small_branch(surface,node,tip,Vector3.UP,.00136*size,dark.lightened(.06),SPREADING_UV)
   var down := node+(out*.0018-Vector3.UP*.0075)*size
   _small_branch(surface,node,down,out,.00107*size,dark,PENDENT_UV)
 # The longer outer branches cup around the cluster of short inner branches.
 for index in 5:
  var out := _ray(twist+index*TAU/5+rng.randf_range(-.14,.14))
  var length := rng.randf_range(.0063,.0093)*size
  var tip := head+out*length+Vector3.UP*rng.randf_range(-.0038,-.0011)*size
  _branch(surface,head-Vector3.UP*.0021*size,tip,Vector3.UP,
   rng.randf_range(.00190,.00255)*size,tint.lightened(rng.randf_range(-.09,.055)),CAPITULUM_UV)
 for index in 2:
  var out := _ray(twist+.62+index*2.32)
  var tip := head+(out*rng.randf_range(.0027,.0047)+Vector3.UP*rng.randf_range(.0004,.0023))*size
  _small_branch(surface,head-Vector3.UP*.0007*size,tip,Vector3.UP,
   .00172*size,tint.lightened(rng.randf_range(.03,.11)),CAPITULUM_UV)

static func _small_branch(surface: SurfaceTool, base: Vector3, tip: Vector3, crown: Vector3,
                           width: float, tone: Color, tag: float) -> void:
 var side := base.direction_to(tip).cross(crown).normalized()*width
 var mid := base.lerp(tip,.51)
 var ridge := mid+crown*width*.54
 var uv := Vector2(.5,tag)
 Forms.leaf_triangle(surface,base,mid-side,ridge,uv,uv,uv,tone.darkened(.10))
 Forms.leaf_triangle(surface,mid-side,tip,ridge,uv,uv,uv,tone.darkened(.045))
 Forms.leaf_triangle(surface,base,ridge,mid+side,uv,uv,uv,tone)
 Forms.leaf_triangle(surface,ridge,tip,mid+side,uv,uv,uv,tone.lightened(.05))

static func _branch(surface: SurfaceTool, base: Vector3, tip: Vector3, crown: Vector3,
                     width: float, tone: Color, tag: float) -> void:
 var axis := base.direction_to(tip)
 var side := axis.cross(crown).normalized()*width
 var mid := base.lerp(tip,.54)
 var nose := base.lerp(tip,.87)
 var crest := mid+crown*width*.87
 var uv := Vector2(.5,tag)
 for turn: float in [-1.0,1.0]:
  var shoulder := mid+side*turn
  var flank := nose+side*turn*.58+crown*width*.10
  var shade := tone.darkened(.14) if turn<0.0 else tone
  Forms.leaf_triangle(surface,base,shoulder,crest,uv,uv,uv,shade.darkened(.09))
  Forms.leaf_triangle(surface,shoulder,flank,crest,uv,uv,uv,shade)
  Forms.leaf_triangle(surface,crest,flank,tip,uv,uv,uv,shade.lightened(.07))

static func _ray(angle: float) -> Vector3:
 return Vector3(cos(angle),0,sin(angle))
