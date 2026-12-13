extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
# Three tips at the far end of each leaflet. The rest of the edge is smooth.
const CINQUEFOIL_EDGE := [
 Vector2(0,0),Vector2(-.56,.23),Vector2(-.92,.53),Vector2(-.98,.76),
 Vector2(-.72,.93),Vector2(-.39,.844),Vector2(0,1),Vector2(.39,.844),
 Vector2(.72,.93),Vector2(.98,.76),Vector2(.92,.53),Vector2(.56,.23)
]
const BILBERRY_EDGE := [
 Vector2(0,0),Vector2(-.51,.12),Vector2(-.86,.31),Vector2(-1,.53),
 Vector2(-.86,.74),Vector2(-.50,.91),Vector2(0,1),Vector2(.50,.91),
 Vector2(.86,.74),Vector2(1,.53),Vector2(.86,.31),Vector2(.51,.12)
]

static func bilberry(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> PackedVector3Array:
 var nectar := PackedVector3Array()
 var wood := Color("#716451")
 var phase := rng.randf_range(0.0,TAU)
 for shoot in 6:
  var out := _radial(phase+shoot*2.399963+rng.randf_range(-.21,.21))
  var length := rng.randf_range(.091,.164)
  var foot := out*.019+Vector3.DOWN*.009
  var bend := out*length*.67+Vector3.UP*rng.randf_range(.027,.058)
  var tip := out*length+Vector3.UP*rng.randf_range(.09,.17)
  Forms.tube(surface,[foot,foot.lerp(bend,.52),bend],[.0026,.0023,.0017],wood,8,1.0,.07)
  Forms.tube(surface,[bend,bend.lerp(tip,.46),tip],[.0017,.00135,.00062],wood.lerp(Color("#81695c"),.62),8,1.0,.04)
  for row in 8:
   var progress := .10+row*.121
   var joint := bend.lerp(tip,progress)
   var heading := out.rotated(Vector3.UP,row*2.399963+.23*variant)
   var reach := rng.randf_range(.013,.027)*(1.0-.21*progress)
   var base := joint+heading*.0018
   var end := base+heading*reach+Vector3.UP*rng.randf_range(-.0025,.006)
   var green := Color("#496c5a").lerp(Color("#618671"),rng.randf_range(.05,.80))
   Forms.tube(surface,[joint,base],[.00079,.00048],wood.lightened(.13),4)
   _summit_leaf(surface,BILBERRY_EDGE,base,end,heading,green,reach*.31,.00148)
   if row in [2,5]:
    var fork := base+heading*.012+Vector3.UP*.0065
    Forms.tube(surface,[joint,base,fork],[.00110,.00083,.00044],wood.lightened(.10),5)
    for side: float in [-1.0,1.0]:
     var spray := heading.rotated(Vector3.UP,side*.65)
     var leaf := fork+spray*.014+Vector3.UP*.0018
     _summit_leaf(surface,BILBERRY_EDGE,fork,leaf,spray,green,.0047,.00095)
  if (shoot+variant)%3==0:
   continue
  for head in 3:
   var joint := bend.lerp(tip,.57+.18*head)
   var out_bloom := out.rotated(Vector3.UP,head*2.37+variant*.48)
   var tip_bloom := joint+out_bloom*rng.randf_range(.009,.017)-Vector3.UP*rng.randf_range(.004,.012)
   var curve := joint.lerp(tip_bloom,.57)+Vector3.UP*.0027
   Forms.tube(surface,[joint,curve,tip_bloom],[.00072,.00057,.00039],Color("#827e53"),5)
   if variant==2:
    _bilberry_fruit(surface,tip_bloom,rng.randf_range(.0034,.0056),(head+shoot)%5==0)
   else:
    var anchor := _bilberry_flower(surface,tip_bloom,out_bloom,phase+shoot+head,variant==1)
    nectar.append(anchor)
 return nectar

static func _bilberry_flower(surface: SurfaceTool, calyx: Vector3, direction: Vector3,
                            phase: float, blush: bool) -> Vector3:
 var axis := (Vector3.DOWN+direction*.28).normalized()
 var side := direction.cross(Vector3.UP)
 var size := .91+.14*sin(phase*2.71)
 var ivory := Color("#ceb5b9") if blush else Color("#d7d2be")
 Forms.cluster(surface,calyx+axis*.00056,Vector3(.00235,.00148,.00230)*size,phase,
  Color("#829066"),7,3)
 var rim := PackedVector3Array()
 var last := PackedVector3Array()
 const FACETS := 30
 for ring in 6:
  var u: float = [.0010,.0021,.0041,.0064,.00730,.00772][ring]*size
  var radius: float = [.00139,.00224,.00270,.00240,.00166,.00165][ring]*size
  var current := PackedVector3Array()
  for facet in FACETS:
   var angle := facet*TAU/FACETS
   var radial := side.rotated(axis,angle)
   var lobe := (.5+.5*cos(angle*5.0)) if ring==5 else 0.0
   current.append(calyx+axis*(u+.00056*size*lobe)+radial*(radius+.00029*size*lobe))
  if ring>0:
   for facet in FACETS:
    var next := (facet+1)%FACETS
    var tone := ivory.lightened(.022*sin(facet*.34)-.034*float(ring==1)+.055*float(ring==5))
    Forms.triangle(surface,last[facet],current[facet],last[next],tone)
    Forms.triangle(surface,last[next],current[facet],current[next],tone)
  last = current
  rim = current
 var throat := calyx+axis*.0049*size
 for facet in FACETS:
  Forms.triangle(surface,rim[facet],throat,rim[(facet+1)%FACETS],ivory.darkened(.41))
 return rim[0]

static func _bilberry_fruit(surface: SurfaceTool, stalk: Vector3, size: float, green: bool) -> void:
 var body := stalk-Vector3.UP*size*.78
 var tint := Color("#737d55") if green else Color("#617994")
 Forms.cluster(surface,body,Vector3(1.0,.94,1.02)*size,1.14,tint,22,11,.16)
 var crown := body-Vector3.UP*size*.84
 Forms.cluster(surface,crown,Vector3(.32,.13,.32)*size,1.61,tint.darkened(.47),7,3)
 for sepal in 5:
  var heading := _radial(sepal*TAU/5.0)
  var rim := crown+heading*size*.30
  var tooth := crown+heading*size*.43+Vector3.DOWN*size*.13
  var width := heading.cross(Vector3.UP)*size*.088
  Forms.triangle(surface,rim-width,rim+width,tooth,tint.darkened(.29))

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
    _summit_leaf(surface,CINQUEFOIL_EDGE,stalk,end,heading,tone,length*.28,.0024)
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

static func _summit_leaf(surface: SurfaceTool, outline: Array, base: Vector3, tip: Vector3,
                        heading: Vector3, tone: Color, width: float, rise: float) -> void:
 var along := tip-base
 var side := heading.cross(Vector3.UP)*width
 var keel := base+along*.55+Vector3.UP*rise
 for segment in outline.size():
  var a: Vector2 = outline[segment]
  var b: Vector2 = outline[(segment+1)%outline.size()]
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
