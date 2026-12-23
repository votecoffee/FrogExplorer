extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPECIES := &"CommonBladderwort"
enum Form { SUBMERGED, FLOWERING, FRUITING }
const STEM := Color("#778551")
const LEAF := Color("#75884d")
const TRAP := Color("#524754")
const GOLD := Color("#e5bd37")
const FRUIT := Color("#918459")

static func sprig(form: Form, skin: Material) -> ArrayMesh:
 var rng := RandomNumberGenerator.new()
 rng.seed = 75167+int(form)*183
 var surface := Forms.start()
 var hub := Vector3(0,-.049,0)
 for arm in 3:
  var angle := float(arm)*2.399963+rng.randf_range(-.27,.27)
  var heading := Vector3(cos(angle),0,sin(angle))
  var across := heading.cross(Vector3.UP)
  var reach := rng.randf_range(.159,.261)
  var points := PackedVector3Array()
  var radii := PackedFloat32Array()
  for joint in 10:
   var t := float(joint)/9.0
   points.append(hub+heading*reach*t+across*(.026*sin(t*3.64+arm)*t)
    +Vector3.DOWN*(.038*t+.006*sin(t*5.3+arm)*t))
   radii.append(lerpf(.00123,.00045,t))
  Forms.tube(surface,points,radii,STEM,5)
  for joint in range(1,points.size()):
   var tint := LEAF.lightened(rng.randf_range(-.13,.11))
   var direction := heading.rotated(Vector3.UP,(1.24 if joint%2==0 else -1.19)+rng.randf_range(-.21,.21))
   _leaf(surface,points[joint],direction,rng.randf_range(.026,.043)*(1.0-.32*float(joint)/9.0),
    tint,rng)
 if form!=Form.SUBMERGED:
  var reach := .181 if form==Form.FLOWERING else .157
  _raceme(surface,hub,reach,form==Form.FRUITING,rng)
 surface.set_material(skin)
 return Forms.finish(surface)

static func _leaf(surface: SurfaceTool, base: Vector3, heading: Vector3, length: float,
 tint: Color, rng: RandomNumberGenerator) -> void:
 var side := heading.cross(Vector3.UP)
 for lobe: float in [-1.0,1.0]:
  var leader := base+heading*(length*.28)+side*(lobe*length*.20)+Vector3.UP*(length*.055)
  Forms.tube(surface,[base,leader],[.00059,.00043],tint,4)
  for pair in 2:
   var divider := leader+(heading*.24+side*lobe*(.11+.19*pair)+Vector3.UP*(.04-.19*pair))*length
   Forms.tube(surface,[leader,divider],[.00042,.00028],tint,4)
   for tine in 2:
    var reach := divider+(heading*(.33-.062*tine)+side*lobe*(.055+.125*tine)
     +Vector3.UP*(.071+.10*tine-.13*pair))*length
    Forms.tube(surface,[divider,divider.lerp(reach,.56)+Vector3.UP*.0015,reach],
     [.00027,.00019,.00010],tint.lightened(.09),4)
   if rng.randf()<.68:
    var neck := divider+side*lobe*.0031+Vector3.DOWN*.0011
    var radius := rng.randf_range(.00081,.00152)
    Forms.tube(surface,[divider,neck],[.00021,.00016],tint,4)
    var color := TRAP.lerp(Color("#87856b"),rng.randf_range(.13,.72))
    Forms.cluster(surface,neck,Vector3(radius,radius*.80,radius*.92),1.7,color,6,4,.12)
    var door := neck+side*lobe*radius*.76
    Forms.cluster(surface,door,Vector3(radius*.36,radius*.41,radius*.30),.4,color.darkened(.29),5,3,.16)

static func _raceme(surface: SurfaceTool, hub: Vector3, height: float, fruiting: bool,
 rng: RandomNumberGenerator) -> void:
 var cap := Vector3(.036,height,-.024)
 var lower := Vector3(.007,.026,-.004)
 Forms.tube(surface,[hub,lower,lower.lerp(cap,.46),cap],[.00129,.00109,.00084,.00025],STEM,6)
 for index in 6:
  var t := .18+.158*index
  var joint := lower.lerp(cap,t)
  var angle := index*1.72+rng.randf_range(-.23,.23)
  var facing := Vector3(cos(angle),0,sin(angle))
  var foot := joint+facing*(.012-.006*t)+Vector3.UP*.009
  Forms.tube(surface,[joint,joint.lerp(foot,.54)-Vector3.UP*.0013,foot],
   [.00064,.00047,.00028],STEM,5)
  if fruiting and index<3:
   Forms.cluster(surface,foot+Vector3.UP*.0023,Vector3(.0025,.0031,.0026),angle,FRUIT,7,4,.12)
  elif index<3 or (fruiting and index==3):
   _corolla(surface,foot,facing,1.0-.095*index)
  else:
   var bud := foot+Vector3.UP*.003+facing*.0018
   Forms.cluster(surface,bud,Vector3(.0018,.0035,.0018)*(1.0-.38*t),angle,
    STEM.lerp(GOLD,.31),7,4,.15)

static func _corolla(surface: SurfaceTool, base: Vector3, forward: Vector3, size: float) -> void:
 var across := forward.cross(Vector3.UP)
 var throat := base+forward*.003*size
 var spur := throat+(Vector3.DOWN*.009+forward*.006)*size
 Forms.tube(surface,[throat,throat.lerp(spur,.52)-forward*.0015,spur,spur+forward*.0035*size],
  [.0024*size,.00173*size,.00121*size,.00037],Color("#c59e32"),7)
 _lip(surface,throat,throat+(forward*.016-Vector3.UP*.0032)*size,across,Vector3.UP,.0088*size,GOLD)
 _lip(surface,throat,throat+(Vector3.UP*.009-forward*.0013)*size,across,forward,.0064*size,GOLD.lightened(.08))
 var palate := throat+(forward*.0048+Vector3.UP*.0021)*size
 Forms.cluster(surface,palate,Vector3(.0040,.0027,.0042)*size,.80,Color("#edc142"),8,4,.23)
 for vein in range(-2,3):
  var root := palate+across*(vein*.00112*size)+Vector3.UP*.00254*size
  var mark := root+(forward*.0036+Vector3.DOWN*.0012)*size
  Forms.tube(surface,[root,root.lerp(mark,.52),mark],[.00018,.00013,.00004],Color("#b76b28"),4)

static func _lip(surface: SurfaceTool, base: Vector3, tip: Vector3, across: Vector3,
 normal: Vector3, half_width: float, tone: Color) -> void:
 const SECTIONS := 10
 const PROFILE := [.22,.41,.61,.77,.88,.96,1.0,.97,.89,.77,.54]
 var prior := PackedVector3Array()
 for row in SECTIONS+1:
  var t := float(row)/SECTIONS
  var reach := half_width*float(PROFILE[row])
  var current := PackedVector3Array()
  for flank in range(-4,5):
   var side := float(flank)/4.0
   var rim := (absf(side)*absf(side)*.0012-.00136*sin(t*PI))*sin((.24+.76*t)*PI*.73)
   var scallop := (tip-base)*(.065*t*t*cos(side*PI*3.0)-.045*t*t*side*side)
   current.append(base.lerp(tip,t)+across*side*reach+normal*rim+scallop)
  if row>0:
   for edge in 8:
    var pigment := tone.lightened(.046*cos(edge*1.56+row*.41)-.075*(1.0-t))
    Forms.triangle(surface,prior[edge],current[edge],current[edge+1],pigment)
    Forms.triangle(surface,prior[edge],current[edge+1],prior[edge+1],pigment)
  prior = current
