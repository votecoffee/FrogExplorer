extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPECIES := &"TwigRush"
enum Form { COMPACT, FLOWERING, RIPE }
const GREEN := Color("#718349")
const OLIVE := Color("#5f6d3b")
const RUST := Color("#965232")
const STRAW := Color("#b98957")

static func tuft(form: Form, skin: Material) -> ArrayMesh:
 var rng := RandomNumberGenerator.new()
 rng.seed = 68021+int(form)*317
 var surface := Forms.start()
 for shoot in 4:
  var bearing := rng.randf_range(-.35,.35)+shoot*2.399963
  var axis := Vector3(cos(bearing),0,sin(bearing))
  var foot := axis*rng.randf_range(.012,.071)
  var mature := shoot<2 or (shoot==2 and form!=Form.COMPACT)
  var tall := rng.randf_range(.49,.65) if mature else rng.randf_range(.27,.45)
  var upper := foot+Vector3.UP*tall+axis*rng.randf_range(.032,.097)
  Forms.tube(surface,[foot+Vector3.DOWN*.004,foot.lerp(upper,.32)-axis*.011,
   foot.lerp(upper,.66)-axis*.010,upper],[.00094,.00084,.00062,.00029],GREEN,5)
  Forms.tube(surface,[foot,foot.lerp(upper,.077)-axis*.003,foot.lerp(upper,.15)-axis*.005],
   [.0022,.00164,.00089],Color("#938264"),6)
  for index in 3:
   var origin := foot.lerp(upper,.035+.11*index)-axis*.002
   var direction := axis.rotated(Vector3.UP,2.32*index+.27*shoot)
   var length := rng.randf_range(.25,.42)*(1.0-.13*index)
   var spread := rng.randf_range(.085,.20)*(1.0-.11*index)
   var tint := OLIVE.lerp(GREEN,rng.randf_range(.18,.91))
   _folded_leaf(surface,origin,direction,length,spread,rng.randf_range(.0023,.0035),tint)
  if mature:
   _panicle(surface,upper,axis,form,rng)
 surface.set_material(skin)
 return Forms.finish(surface)

static func _folded_leaf(surface: SurfaceTool, foot: Vector3, heading: Vector3, length: float,
 reach: float, width: float, tint: Color) -> void:
 var a := foot+Vector3.UP*(length*.46)
 var b := foot+Vector3.UP*(length*1.19)+heading*(reach*.36)
 var tip := foot+Vector3.UP*(length*.78)+heading*reach
 var prior := PackedVector3Array()
 for row in 17:
  var t := float(row)/16
  var spine := foot.bezier_interpolate(a,b,tip,t)
  var tangent := foot.bezier_derivative(a,b,tip,t).normalized()
  var across := heading.cross(Vector3.UP).rotated(tangent,.54*t*t)
  var groove := tangent.cross(across)
  var shell := width*.5*lerpf(.37,1.0,smoothstep(0.0,.19,t))*lerpf(1.0,.025,smoothstep(.51,1.0,t))
  var curl := shell*lerpf(.48,.91,smoothstep(.61,1.0,t))
  var west := spine-across*shell+groove*curl
  var east := spine+across*shell*.91+groove*curl
  if row>0:
   var shade := tint.lerp(Color("#9f925e"),smoothstep(.87,1.0,t)*.36)
   Forms.triangle(surface,prior[0],west,spine,shade.darkened(.08))
   Forms.triangle(surface,prior[0],spine,prior[1],shade.darkened(.08))
   Forms.triangle(surface,prior[1],spine,east,shade.lightened(.07))
   Forms.triangle(surface,prior[1],east,prior[2],shade.lightened(.07))
  prior = PackedVector3Array([west,spine,east])

static func _panicle(surface: SurfaceTool, collar: Vector3, heading: Vector3, form: Form,
 rng: RandomNumberGenerator) -> void:
 var length := rng.randf_range(.135,.179)
 var reach := .037 if form==Form.COMPACT else .061
 var cap := collar+Vector3.UP*length+heading*.023
 Forms.tube(surface,[collar,collar.lerp(cap,.46),cap],[.00066,.00047,.00023],GREEN,5)
 _folded_leaf(surface,collar,heading.rotated(Vector3.UP,.81),.105,.035,.00205,GREEN)
 for index in 5:
  var rise := float(index)/5
  var joint := collar.lerp(cap,.08+rise*.70)
  var outward := heading.rotated(Vector3.UP,index*2.13+rng.randf_range(-.22,.22))
  var horizontal := reach*(1.0-.71*rise)*rng.randf_range(.80,1.16)
  var tip := joint+outward*horizontal+Vector3.UP*length*(.42-.21*rise)
  Forms.tube(surface,[joint,joint.lerp(tip,.52)-outward*.007,tip],
   [.00040,.00030,.00018],GREEN.lerp(STRAW,.19),5)
  var side := outward.cross(Vector3.UP)*(-1.0 if index%2==0 else 1.0)
  var fork := joint.lerp(tip,.48)
  var offshoot := fork+side*(.011+.013*(1.0-rise))+outward*.012+Vector3.UP*.018
  Forms.tube(surface,[fork,offshoot],[.00026,.00014],GREEN.lerp(STRAW,.22),4)
  _head(surface,offshoot,form,rng,3)
  _head(surface,tip,form,rng,4+(index%2))
 _head(surface,cap,form,rng,4)

static func _head(surface: SurfaceTool, base: Vector3, form: Form,
 rng: RandomNumberGenerator, count: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 for index in count:
  var angle := phase+index*2.399963
  var outward := Vector3(cos(angle),0,sin(angle))
  var axis := (outward*rng.randf_range(.35,.87)+Vector3.UP*.75).normalized()
  var foot := base+outward*(.0006+.00042*index)+Vector3.UP*.00043*index
  var length := rng.randf_range(.0037,.0056)
  var tint := RUST.lerp(STRAW,rng.randf_range(.23,.73))
  if form==Form.FLOWERING:
   tint = tint.lerp(Color("#a7a66c"),.46)
  _spikelet(surface,foot,axis,length,tint,form,angle)

static func _spikelet(surface: SurfaceTool, base: Vector3, axis: Vector3, length: float,
 tint: Color, form: Form, phase: float) -> void:
 var tip := base+axis*length
 Forms.tube(surface,[base,base.lerp(tip,.29),base.lerp(tip,.61),tip],
  [.00030,.00113,.00093,.00015],tint.darkened(.22),6,.83,.08)
 var across := axis.cross(Vector3.FORWARD).normalized()
 for layer in 5:
  var direction := across.rotated(axis,phase+layer*2.399963)
  var bank := direction.cross(axis)
  var scale := 1.0-float(layer)*.095
  var seat := base.lerp(tip,.10+.117*layer)+direction*.00046
  var ridge := seat+axis*length*.255+direction*.00093*scale
  var edge := ridge+axis*length*.217+direction*.00020
  Forms.leaflet(surface,seat,edge,bank,.00073*scale,.00007,tint.lightened(.09*layer/4.0))
 if form==Form.FLOWERING:
  for filament in 2:
   var spread := across.rotated(axis,phase+float(filament)*2.2)
   var end := tip+axis*.0016+spread*.0015
   Forms.tube(surface,[tip,tip+axis*.0012+spread*.00059,end],
    [.00012,.00009,.00011],Color("#e6dfbb"),4)
   Forms.cluster(surface,end,Vector3(.00021,.00039,.00022),phase,Color("#c4ae66"),5,3,.12)
 elif form==Form.RIPE:
  var nut := tip-axis*.00073+across*.00075
  Forms.cluster(surface,nut,Vector3(.00071,.00112,.00072),phase,Color("#8b5538"),6,4,.22)
