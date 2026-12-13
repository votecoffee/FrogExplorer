extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const ALLEGHENY := &"AlleghenyVine"
const STEM := Color("#657845")
const LEAFLETS := [
 Vector2(0,0),Vector2(.47,.12),Vector2(.79,.27),Vector2(1.0,.43),Vector2(.85,.55),
 Vector2(.54,.56),Vector2(.69,.70),Vector2(.54,.87),Vector2(.20,.97),Vector2(.05,1.0),
 Vector2(-.30,.92),Vector2(-.44,.77),Vector2(-.41,.65),Vector2(-.74,.63),
 Vector2(-.94,.50),Vector2(-.84,.32),Vector2(-.51,.15)
]

static func climbing_form(approach: PackedVector3Array, support_at: Callable, fork_at: Callable,
 leaves: Material, seed: int) -> ArrayMesh:
 var rng := RandomNumberGenerator.new()
 rng.seed = seed
 var surface := Forms.start()
 var joint := _climbing_shoot(surface,rng,approach,support_at,15)
 _climbing_shoot(surface,rng,PackedVector3Array([joint]),fork_at,9)
 var mesh := Forms.finish(surface)
 mesh.surface_set_material(0,leaves)
 return mesh

static func _climbing_shoot(surface: SurfaceTool, rng: RandomNumberGenerator, approach: PackedVector3Array,
 support_at: Callable, samples: int) -> Vector3:
 var path := approach.duplicate()
 var contacts: Array[Transform3D] = []
 var turn := rng.randf_range(0.0,TAU)
 for step in samples:
  var t := float(step)/(samples-1)
  var contact: Transform3D = support_at.call(lerpf(.061,.96,t),turn+2.9*t+.22*sin(t*TAU))
  contacts.append(contact)
  path.append(contact.origin+contact.basis.y*(.007+.008*pow(sin(t*TAU),2.0)))
 var tip: Vector3 = path[-1]+contacts[-1].basis.y*.067+Vector3.UP*.094
 path.append(tip)
 var radii := PackedFloat32Array()
 var thick := .0031 if samples>10 else .00162
 for step in path.size():
  radii.append(lerpf(thick,.00072,float(step)/(path.size()-1)))
 Forms.tube(surface,path,radii,STEM,5)
 for step in range(1,approach.size(),2):
  _compound_leaf(surface,rng,path[step],Vector3.FORWARD.rotated(Vector3.UP,turn+step*2.1),.088)
 for step in range(1,samples-1):
  var at := path[approach.size()+step]
  var heading := contacts[step].basis.y
  heading = (heading*Vector3(1,0,1)).normalized().rotated(Vector3.UP,-.79 if step%2==0 else .67)
  var reach := rng.randf_range(.084,.127)*lerpf(1.0,.72,smoothstep(.58,1.0,float(step)/(samples-1)))
  _compound_leaf(surface,rng,at,heading,reach)
  if step in [3,7,10,13]:
   _flower_cluster(surface,rng,at,heading)
  if step in [1,5,11]:
   var t := float(step)/(samples-1)
   _clasp(surface,support_at,at,lerpf(.061,.96,t),turn+2.9*t+.22*sin(t*TAU))
 _compound_leaf(surface,rng,tip,Vector3.RIGHT.rotated(Vector3.UP,turn),.067)
 return path[approach.size()+floori(samples*.5)]

static func rosette(leaves: Material, seed: int) -> ArrayMesh:
 var rng := RandomNumberGenerator.new()
 rng.seed = seed
 var surface := Forms.start()
 for stalk in 8:
  var heading := Vector3.RIGHT.rotated(Vector3.UP,stalk*2.39996+rng.randf_range(-.18,.18))
  var reach := rng.randf_range(.086,.131)
  var tip := heading*reach*.62+Vector3.UP*rng.randf_range(.066,.132)
  Forms.tube(surface,[Vector3.DOWN*.008,tip*.46+Vector3.UP*.028,tip],[.0023,.0015,.00091],STEM,5)
  _compound_leaf(surface,rng,tip,heading,reach)
 var mesh := Forms.finish(surface)
 mesh.surface_set_material(0,leaves)
 return mesh

static func _compound_leaf(surface: SurfaceTool, rng: RandomNumberGenerator,
 at: Vector3, heading: Vector3, reach: float) -> void:
 var leaf_base := at+heading*reach*.31+Vector3.UP*reach*rng.randf_range(-.14,.38)
 Forms.tube(surface,[at,at.lerp(leaf_base,.55)+Vector3.UP*.007,leaf_base],[.00145,.00098,.00063],STEM,4)
 var green := Color("#426943").lerp(Color("#7d9b53"),rng.randf_range(.24,.79))
 for pinna in 3:
  var side := float(pinna-1)
  var direction := heading.rotated(Vector3.UP,side*rng.randf_range(.82,1.19))
  var span := reach*(.70 if pinna==1 else .54)
  var split := leaf_base+direction*span*.53+Vector3.UP*span*rng.randf_range(-.33,.33)
  Forms.tube(surface,[leaf_base,split],[.00071,.00043],STEM,4)
  for leaflet in 3:
   var fan := float(leaflet-1)
   var bearing := direction.rotated(Vector3.UP,fan*rng.randf_range(.71,1.08))
   var length := span*rng.randf_range(.35,.49)*lerpf(1.0,.77,absf(fan))
   var base := split-direction*absf(fan)*span*.12
   var tip := base+bearing*length+Vector3.UP*length*rng.randf_range(-.53,.42)
   var across := bearing.cross(Vector3.UP).rotated(bearing,rng.randf_range(-.54,.54))*length*.399
   _lobed_leaflet(surface,base,tip,across,green.lightened(rng.randf_range(-.077,.077)))

static func _lobed_leaflet(surface: SurfaceTool, base: Vector3, tip: Vector3, across: Vector3, tint: Color) -> void:
 var ridge := base.lerp(tip,.46)+Vector3.UP*base.distance_to(tip)*.078
 for edge in LEAFLETS.size():
  var a: Vector2 = LEAFLETS[edge]
  var b: Vector2 = LEAFLETS[(edge+1)%LEAFLETS.size()]
  Forms.leaf_triangle(surface,base.lerp(tip,a.y)+across*a.x,base.lerp(tip,b.y)+across*b.x,ridge,
   Vector2(.5+.46*a.x,a.y),Vector2(.5+.46*b.x,b.y),Vector2(.5,.46),tint)

static func _clasp(surface: SurfaceTool, support_at: Callable, node: Vector3, progress: float, angle: float) -> void:
 # Distal leaf stalks curl around the twig and grip the bark.
 var trace := PackedVector3Array([node])
 var width := PackedFloat32Array([.00127])
 for step in 10:
  var t := step/9.0
  var bark: Transform3D = support_at.call(clampf(progress+.073*t,.08,.95),angle+4.9*t)
  trace.append(bark.origin+bark.basis.y*(.006+.004*t))
  width.append(lerpf(.00119,.00037,t))
 Forms.tube(surface,trace,width,STEM.lightened(.12),4)

static func _flower_cluster(surface: SurfaceTool, rng: RandomNumberGenerator, at: Vector3, direction: Vector3) -> void:
 var stem := Color("#786650")
 var hub := at+direction*rng.randf_range(.064,.098)+Vector3.UP*rng.randf_range(.035,.074)
 Forms.tube(surface,[at,at.lerp(hub,.57)+Vector3.UP*.014,hub],[.00135,.00102,.00062],stem,5)
 var phase := rng.randf_range(0.0,TAU)
 for flower in rng.randi_range(5,9):
  var ray := direction.rotated(Vector3.UP,phase+flower*2.39996)
  var stalk := hub+ray*rng.randf_range(.014,.035)+Vector3.UP*rng.randf_range(.001,.020)
  var hang := stalk+ray*rng.randf_range(.005,.023)-Vector3.UP*rng.randf_range(.012,.034)
  Forms.tube(surface,[hub,stalk,hang],[.00064,.00057,.00036],stem,4)
  var length := rng.randf_range(.011,.017)
  var tint := Color("#f4e8dd").lerp(Color("#d9a1b8"),rng.randf_range(.07,.83))
  _pendant_flower(surface,hang,ray,length,tint)

static func _pendant_flower(surface: SurfaceTool, base: Vector3, ray: Vector3, length: float, tint: Color) -> void:
 var down := (Vector3.DOWN+ray*.27).normalized()
 var side := ray.cross(Vector3.UP)
 var breadth := down.cross(side)
 var rings: Array[PackedVector3Array] = []
 for shape: Vector3 in [Vector3(0,.07,.083),Vector3(.21,.225,.187),
   Vector3(.57,.164,.129),Vector3(.86,.093,.072)]:
  var band := PackedVector3Array()
  for step in 10:
   var angle := step*TAU/10
   band.append(base+(down*shape.x+side*shape.y*cos(angle)+breadth*shape.z*sin(angle))*length)
  rings.append(band)
 for row in range(1,rings.size()):
  for spoke in 10:
   var next := (spoke+1)%10
   var shade := tint.lightened(.050*cos(spoke*TAU/10))
   Forms.triangle(surface,rings[row-1][spoke],rings[row][spoke],rings[row-1][next],shade)
   Forms.triangle(surface,rings[row-1][next],rings[row][spoke],rings[row][next],shade)
 var mouth := base+down*length*.86
 var hood := base+down*length*.975
 Forms.triangle(surface,rings[-1][0],hood,rings[-1][5],tint.darkened(.23))
 for sign_value: float in [-1.0,1.0]:
  var lip := hood+side*sign_value*length*.158-down*length*.024
  var heel := mouth+side*sign_value*length*.038+breadth*length*.074
  Forms.triangle(surface,heel,lip,hood-breadth*length*.05,tint.lightened(.11))
