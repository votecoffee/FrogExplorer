extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const FLOWER_UV := -1.69
const FRUIT_UV := -1.68
const WOOD := Color("#776758")
const SEPAL := Color("#8c9a69")
const CREAM := Color("#ebe8cc")

static func grow(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0,TAU)
 for stem in 5:
  var angle := phase+stem*2.399963
  var ray := Vector3(cos(angle),0,sin(angle))
  var foot := ray*rng.randf_range(.031,.092)-Vector3.UP*.027
  var bend := foot+ray*rng.randf_range(.115,.180)+Vector3.UP*rng.randf_range(.30,.46)
  var tip := bend+ray*rng.randf_range(.17,.38)+Vector3.UP*rng.randf_range(.74,1.14)
  var tint := WOOD.lightened(rng.randf_range(-.15,.12))
  Forms.tube(surface,[foot,foot.lerp(bend,.42)-ray*.057,bend,bend.lerp(tip,.61),tip],
   [.023,.020,.012,.0056,.0020],tint,8,.91,.14)
  _shoot(surface,rng,bend,tip,ray,variant,stem)
  for fork in 2:
   var branch := bend.lerp(tip,.18+fork*.30)
   var outward := ray.rotated(Vector3.UP,-1.15 if fork==0 else 1.18)
   var end := branch+outward*rng.randf_range(.19,.38)+Vector3.UP*rng.randf_range(.24,.48)
   Forms.tube(surface,[branch,branch.lerp(end,.49)-Vector3.UP*.034,end],
    [.0088,.0054,.0017],tint.lightened(.11),6,.92,.10)
   _shoot(surface,rng,branch,end,outward,variant,stem+fork+1)

static func _shoot(surface: SurfaceTool, rng: RandomNumberGenerator, start: Vector3,
 end: Vector3, ray: Vector3, variant: int, stem: int) -> void:
 var count := rng.randi_range(5,7)
 var bearing := Vector3.UP.cross(ray)
 for node in count:
  var t := (float(node)+.83)/count
  var joint := start.lerp(end,t)
  var whorl := 3 if (node+stem)%5==0 else 2
  for blade in whorl:
   var heading := bearing.rotated(Vector3.UP,TAU*blade/whorl+node*1.39+rng.randf_range(-.19,.19))
   var base := joint+heading*.017+Vector3.UP*.006
   Forms.tube(surface,[joint,base],[.0026,.0014],WOOD.lightened(.23),5)
   var length := rng.randf_range(.090,.167)*(1.0-.26*t)
   var tip := base+heading*length+Vector3.UP*rng.randf_range(-.055,.065)
   var leaf := Color("#3f6643").lerp(Color("#729154"),rng.randf_range(.10,.65))
   _leaf(surface,base,tip,length*.312,leaf)
 for globe in (2 if stem%3==0 else 1):
  var outward := ray.rotated(Vector3.UP,.72 if globe==0 else -1.01)
  var center := end+outward*rng.randf_range(.028,.061)+Vector3.UP*rng.randf_range(.029,.077)
  Forms.tube(surface,[end,end.lerp(center,.52)-Vector3.UP*.009,center],
   [.0024,.0016,.0011],WOOD.lightened(.19),5)
  _button(surface,center,rng.randf_range(.84,1.19),rng.randf_range(0,TAU),variant,(stem+globe)%3==0)

static func _leaf(surface: SurfaceTool, base: Vector3, tip: Vector3, half: float, tint: Color) -> void:
 var along := base.direction_to(tip)
 var side := along.cross(Vector3.UP).normalized()
 var up := side.cross(along)
 var last := PackedVector3Array()
 for row in 12:
  var t := row/11.0
  var reach := half*pow(maxf(0.0,sin(PI*t)),.84)*(1.20-.40*t)
  var spine := base.lerp(tip,t)+up*(.22*half*sin(PI*t))
  var next := PackedVector3Array()
  for lane in 5:
   var u := lane/2.0-1.0
   next.append(spine+side*(u*reach)-up*(u*u*reach*.27)+along*(u*u*reach*.12))
  if row>0:
   for lane in 4:
    var u := lane*.25
    var v := float(row-1)/11.0
    var tone := tint.lightened(.029*sin(t*8.0)-.026*absf(lane-1.5))
    Forms.leaf_triangle(surface,last[lane],last[lane+1],next[lane],
     Vector2(u,v),Vector2(u+.25,v),Vector2(u,t),tone)
    Forms.leaf_triangle(surface,last[lane+1],next[lane+1],next[lane],
     Vector2(u+.25,v),Vector2(u+.25,t),Vector2(u,t),tone)
  last = next

static func _button(surface: SurfaceTool, center: Vector3, size: float, angle: float,
 variant: int, early: bool) -> void:
 var fruiting := variant==2
 var budding := variant==1 and early
 var core := Color("#71513c") if fruiting else (SEPAL if budding else Color("#d1d2a7"))
 Forms.cluster(surface,center,Vector3.ONE*(.0109*size),angle,core,10,6,.31)
 surface.set_uv2(Vector2(.5,FRUIT_UV if fruiting else (FLOWER_UV if not budding else -1.0)))
 var count := 73
 for index in count:
  var elevation := 1.0-2.0*(index+.5)/count
  var ring := sqrt(1.0-elevation*elevation)
  var turn := angle+index*2.399963
  var ray := Vector3(cos(turn)*ring,elevation,sin(turn)*ring)
  var base := center+ray*.0087*size
  var tint := core.lightened(.16+.095*cos(turn*1.63))
  if fruiting:
   var shoulder := base+ray*(.0034+.00045*sin(turn))*size
   var tip := shoulder+ray*(.0011*size)
   Forms.tube(surface,[base,shoulder,tip],
    [.00225*size,.00256*size,.00177*size],tint,6,.91,.14)
  elif budding:
   Forms.tube(surface,[base,base+ray*.0040*size,base+ray*.0056*size],
    [.00117*size,.00167*size,.00068*size],tint.lightened(.12),5)
  else:
   _floret(surface,base,ray,size,turn)
 surface.set_uv2(Vector2(-1,-1))

static func _floret(surface: SurfaceTool, base: Vector3, ray: Vector3, size: float, turn: float) -> void:
 var rim := base+ray*(.0065+.00056*sin(turn))*size
 var tone := CREAM.lightened(.068*sin(turn*2.7))
 Forms.tube(surface,[base,base.lerp(rim,.74),rim],[.00070*size,.00086*size,.00135*size],tone,4)
 var basis := Vector3.FORWARD.cross(ray).normalized()
 for petal in 4:
  var direction := basis.rotated(ray,petal*TAU/4.0)
  var edge := ray.cross(direction)*.00065*size
  var tip := rim+(direction*.00193+ray*.00053)*size
  Forms.triangle(surface,rim-edge,rim+edge,tip,tone.lightened(.10))
 var stigma := rim+ray*(.0046+.00042*cos(turn))*size
 Forms.tube(surface,[rim,stigma],[.00014*size,.00008*size],CREAM.lightened(.10),3)
 Forms.cluster(surface,stigma,Vector3.ONE*(.00040*size),turn,SEPAL.lightened(.34),4,2)
