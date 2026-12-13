extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
# Three tips at the far end of each leaflet. The rest of the edge is smooth.
const CINQUEFOIL_EDGE := [
 Vector2(0,0),Vector2(-.56,.23),Vector2(-.92,.53),Vector2(-.98,.76),
 Vector2(-.72,.93),Vector2(-.39,.844),Vector2(0,1),Vector2(.39,.844),
 Vector2(.72,.93),Vector2(.98,.76),Vector2(.92,.53),Vector2(.56,.23)
]

static func cinquefoil(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0,TAU)
 var runner_tone := Color("#77664a")
 var leaf_tone := Color("#365338") if variant!=2 else Color("#63433a")
 for runner in 5:
  var direction := _radial(phase+runner*2.399963)
  var root := direction*.011+Vector3.DOWN*.005
  var knee := direction*rng.randf_range(.033,.053)+Vector3.UP*.012
  var tip := knee+direction*rng.randf_range(.030,.060)+Vector3.UP*rng.randf_range(.007,.023)
  Forms.tube(surface,[root,knee,tip],[.0022,.00175,.0011],runner_tone,5,1.0,.04)
  for station in 4:
   var joint := knee.lerp(tip,.16+.26*station)
   var face := direction.rotated(Vector3.UP,(station-1.5)*1.62)
   var stalk := joint+face*rng.randf_range(.009,.021)+Vector3.UP*rng.randf_range(.010,.025)
   Forms.tube(surface,[joint,stalk],[.0010,.00060],runner_tone.lightened(.19),4)
   var tone := leaf_tone.lightened(rng.randf_range(-.075,.15))
   if variant==2 and (runner+station)%3==0:
    tone = Color("#723328").lightened(.10*cos(station))
   for part in range(-1,2):
    var heading := face.rotated(Vector3.UP,part*.83)
    var length := rng.randf_range(.018,.032)*(1.0-.19*absf(part))
    var end := stalk+heading*length+Vector3.UP*rng.randf_range(.000,.007)
    _cinquefoil_leaflet(surface,stalk,end,heading,tone,length*.28)
  if runner==3:
   continue
  var fork := tip+Vector3.UP*rng.randf_range(.031,.063)
  Forms.tube(surface,[tip,tip.lerp(fork,.56)+direction*.007,fork],[.0014,.00095,.00070],
   runner_tone.lightened(.12),5)
  for bloom in (2 if variant==2 else 3):
   var opening := _radial(phase+runner*1.56+bloom*2.09)
   var face := (Vector3.UP+opening*.27).normalized()
   var cup := fork+opening*(.003+.008*bloom)+Vector3.UP*(.012-.003*bloom)
   Forms.tube(surface,[fork,fork.lerp(cup,.59)+Vector3.UP*.002,cup],[.00077,.00052,.00037],
    runner_tone.lightened(.18),4)
   _calyx(surface,cup,face,opening,.0040,Color("#68834f"),true)
   if variant==2 and bloom==1:
    Forms.cluster(surface,cup+face*.0022,Vector3(.0030,.0028,.0030),phase+runner,Color("#87694a"),7,4)
   else:
    _flower(surface,cup,face,opening,rng.randf_range(.0070,.0094),true)

static func sandwort(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0,TAU)
 var stems := Color("#757650").lerp(Color("#885d4d"),variant*.21)
 var foliage := Color("#345638")
 for sprig in 22:
  var direction := _radial(phase+sprig*2.399963)
  var spread := sqrt((sprig+.4)/22.0)
  var foot := direction*.044*spread+Vector3.DOWN*.004
  var crown := foot+direction*.017*spread+Vector3.UP*rng.randf_range(.023,.038)*(1.14-.41*spread)
  Forms.tube(surface,[foot,foot.lerp(crown,.54),crown],[.00125,.00088,.00046],stems,4,1.0,.03)
  for pair in 6:
   var joint := foot.lerp(crown,.22+.155*pair)
   var heading := direction.rotated(Vector3.UP,pair*PI*.5+.41)
   for side: float in [-1.0,1.0]:
    var blade := heading*side
    var reach := rng.randf_range(.008,.019)*(1.0-.29*pair/6.0)
    var tip := joint+blade*reach+Vector3.UP*(.0048+.004*spread)
    Forms.leaflet(surface,joint,tip,blade.cross(Vector3.UP),.00145,.0011,
     foliage.lightened(rng.randf_range(-.14,.15)))
  if sprig%4!=0:
   continue
  var fork := crown+direction*.007+Vector3.UP*rng.randf_range(.030,.052)
  Forms.tube(surface,[crown,crown.lerp(fork,.42),fork],[.0012,.00072,.00051],stems,5)
  for branch in (2 if variant==0 else 3):
   var ray := _radial(phase+sprig*.72+branch*2.11)
   var face := (Vector3.UP+ray*(.35+.11*branch)).normalized()
   var head := fork+ray*.008*branch+Vector3.UP*(.014-.0028*branch)
   Forms.tube(surface,[fork,fork.lerp(head,.56)+Vector3.UP*.0016,head],[.00058,.00042,.00026],stems,4)
   _calyx(surface,head,face,ray,.0036,Color("#73804f"),false)
   if (variant==2 and branch!=0) or (variant==1 and branch==2):
    _sandwort_capsule(surface,head,face,ray,variant==2)
   else:
    _flower(surface,head,face,ray,rng.randf_range(.0074,.0095),false)

static func _cinquefoil_leaflet(surface: SurfaceTool, base: Vector3, tip: Vector3, heading: Vector3,
                               tone: Color, width: float) -> void:
 var along := tip-base
 var side := heading.cross(Vector3.UP)*width
 var keel := base+along*.55+Vector3.UP*.0024
 for segment in CINQUEFOIL_EDGE.size():
  var a: Vector2 = CINQUEFOIL_EDGE[segment]
  var b: Vector2 = CINQUEFOIL_EDGE[(segment+1)%CINQUEFOIL_EDGE.size()]
  Forms.leaf_triangle(surface,keel,base+along*a.y+side*a.x,base+along*b.y+side*b.x,
   Vector2(.5,.55),Vector2(.5+.5*a.x,a.y),Vector2(.5+.5*b.x,b.y),tone.lightened(.06*(a.x+b.x)))

static func _calyx(surface: SurfaceTool, base: Vector3, face: Vector3, heading: Vector3, size: float,
                    tone: Color, bractlets: bool) -> void:
 var side := heading.cross(face).normalized()
 for part in 5:
  var outward := side.rotated(face,part*TAU/5.0+.60)
  var edge := face.cross(outward)
  var foot := base+outward*size*.27
  var shoulder := base+outward*size*.64+face*size*.28
  var tip := base+outward*size+face*size*(.37 if bractlets else .76)
  Forms.triangle(surface,foot,shoulder-edge*size*.24,tip,tone)
  Forms.triangle(surface,foot,tip,shoulder+edge*size*.24,tone.darkened(.10))
  if bractlets:
   var bract := outward.rotated(face,.49)
   Forms.triangle(surface,foot,base+bract*size*.86+face*size*.23,shoulder,tone.darkened(.14))

static func _flower(surface: SurfaceTool, base: Vector3, face: Vector3, heading: Vector3, size: float,
                     cinquefoil: bool) -> void:
 var radius := heading.cross(face).normalized()
 var ivory := Color("#e2decf") if cinquefoil else Color("#e4e4db")
 var center := base+face*.0016
 for part in 5:
  var out := radius.rotated(face,part*TAU/5.0)
  var side := face.cross(out)
  var heel := center+out*size*.13
  var bowl := center+out*size*.61+face*size*.17
  var rim := center+out*size+face*size*(.26 if cinquefoil else .47)
  var width := size*(.29 if cinquefoil else .22)
  var outline := [heel,bowl-side*width,rim.lerp(bowl,.27)-side*width*.71,rim,
   rim.lerp(bowl,.27)+side*width*.71,bowl+side*width]
  for edge in outline.size():
   Forms.triangle(surface,bowl,outline[edge],outline[(edge+1)%outline.size()],
    ivory.lightened(.08*cos(part*2.7+edge)))
 var heart := Color("#849748") if cinquefoil else Color("#a0aa56")
 Forms.cluster(surface,center+face*.0008,Vector3(.0018,.0012,.0018),.7,heart,7,3)
 for part in (19 if cinquefoil else 10):
  var out := radius.rotated(face,part*2.399963)
  var foot := center+out*(.0007+.0012*(part%3)/3.0)
  var anther := foot+out*(.0014 if cinquefoil else .0018)+face*(.0012+.00065*sin(part*.98))
  var width := face.cross(out)*.00020
  Forms.triangle(surface,foot-width,foot+width,anther,Color("#e4ddba"))
  var pollen := Color("#b09143") if cinquefoil else Color("#cdb365")
  Forms.triangle(surface,anther-width,anther+width,anther+face*.00067,pollen.lightened(.19*cos(part*1.91)))

static func _sandwort_capsule(surface: SurfaceTool, head: Vector3, face: Vector3, heading: Vector3,
                              ripe: bool) -> void:
 var axis := heading.cross(face).normalized()
 var color := Color("#998c6c") if ripe else Color("#92a15d")
 var lip := head+face*.0049
 Forms.tube(surface,[head,head.lerp(lip,.47),lip],[.00125,.00225,.00125],color,9,.96,.04)
 for valve in 3:
  var outward := axis.rotated(face,valve*TAU/3.0)
  var edge := face.cross(outward)
  var floor := head+face*.0024+outward*.00185
  var tip := lip+face*.0018+outward*(.0024 if ripe else .00037)
  Forms.triangle(surface,floor,floor+edge*.00105,tip,color.lightened(.10))
  Forms.triangle(surface,floor-edge*.00105,floor,tip,color.darkened(.10))
 if ripe:
  Forms.cluster(surface,lip-face*.00034,Vector3(.0012,.0010,.0012),1.4,Color("#594637"),5,3)

static func _radial(phase: float) -> Vector3:
 return Vector3(cos(phase),0,sin(phase))
