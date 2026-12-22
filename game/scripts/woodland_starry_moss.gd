extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPECIES := &"YellowStarryFeatherMoss"
const VARIANTS := 3
const SHOOTS := 36
const GOLDEN_ANGLE := 2.399963
const LEAF_SPIRAL := 2.23
const GOLD := Color("#a0a94d")
const GREEN := Color("#7f903e")
const BRONZE := Color("#675734")

static func mat(variant: int, skin: Material) -> ArrayMesh:
 var surface := Forms.start()
 var rng := RandomNumberGenerator.new()
 rng.seed = 18712+variant*941
 var phase := rng.randf_range(0.0,TAU)
 for index in SHOOTS:
  var angle := index*GOLDEN_ANGLE+phase+rng.randf_range(-.17,.17)
  var reach := sqrt((float(index)+.42)/SHOOTS)
  var heading := Vector3(cos(angle),0.0,sin(angle))
  var edge := 1.0+.19*sin(angle*3.0+phase)+.11*cos(angle*5.0-.6)
  var foot := heading*(.062*reach*edge)
  var height := rng.randf_range(.016,.032)*lerpf(1.0,.61,reach)
  var tone := GREEN.lerp(GOLD,rng.randf_range(.08,.92))
  var lean := heading*rng.randf_range(.003,.014)
  var spin := rng.randf_range(0.0,TAU)
  _shoot(surface,foot,lean,height,spin,tone)
  if index%5==variant:
   var branch := heading.rotated(Vector3.UP,1.2)
   var start := foot+lean*.24+Vector3.UP*(height*.26-.004)
   _shoot(surface,start,branch*height*.60,height*.55,spin+1.61,tone.darkened(.09))
 surface.set_material(skin)
 return Forms.finish(surface)

static func _shoot(surface: SurfaceTool, foot: Vector3, lean: Vector3,
 height: float, spin: float, tone: Color) -> void:
 var base := foot-Vector3.UP*.004
 var middle := base+Vector3.UP*height*.52+lean*.28
 var crown := base+Vector3.UP*height+lean
 Forms.tube(surface,[base,middle,crown],[.00040,.00027,.00017],BRONZE.lerp(tone,.44),3)
 # Leaves start almost upright against the stem, then bend outward so the
 # upper leaves radiate around the growing tip when viewed from above.
 for index in 12:
  var step := float(index)/11.0
  var angle := spin+index*LEAF_SPIRAL
  var direction := Vector3(cos(angle),0.0,sin(angle))
  var at := base+Vector3.UP*(height*lerpf(.18,.99,step))+lean*pow(step,1.9)
  var length := (.0025+.0016*sin(PI*step*.82))*(.93+.07*sin(angle))
  var color := BRONZE.lerp(tone,smoothstep(.0,.78,step))
  _leaf(surface,at,direction,length,color)

static func _leaf(surface: SurfaceTool, foot: Vector3, direction: Vector3,
 length: float, tone: Color) -> void:
 var across := direction.cross(Vector3.UP)
 var shoulder := foot+length*(direction*.27+Vector3.UP*.43)
 var spine := foot+length*(direction*.51+Vector3.UP*.60)
 var tip := foot+length*(direction*.96+Vector3.UP*.47)
 var left := shoulder+across*(length*.17)
 var right := shoulder-across*(length*.17)
 Forms.triangle(surface,foot,left,spine,tone.darkened(.11))
 Forms.triangle(surface,foot,spine,right,tone)
 Forms.triangle(surface,left,tip,spine,tone.lightened(.06))
 Forms.triangle(surface,spine,tip,right,tone.lightened(.11))
