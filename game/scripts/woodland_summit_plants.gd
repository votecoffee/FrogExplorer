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

const SANDWORT_LEAF := [
 Vector2(0,0),Vector2(-.57,.13),Vector2(-.94,.37),Vector2(-1,.60),
 Vector2(-.78,.80),Vector2(-.39,.95),Vector2(0,1),Vector2(.39,.95),
 Vector2(.78,.80),Vector2(1,.60),Vector2(.94,.37),Vector2(.57,.13)
]
const SANDWORT_PETAL := Color("#f0eee5")
const SANDWORT_GREEN_FRUIT := Color("#8b9e58")
const SANDWORT_DRY_FRUIT := Color("#ae8e60")
const SANDWORT_SEED := Color("#624331")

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
   _cinquefoil_calyx(surface,cup,face,opening,.0040,Color("#68834f"))
   if variant==2 and bloom==1:
    Forms.cluster(surface,cup+face*.0022,Vector3(.0030,.0028,.0030),phase+runner,Color("#87694a"),7,4)
   else:
    _cinquefoil_flower(surface,cup,face,opening,rng.randf_range(.0070,.0094))

static func sandwort(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0,TAU)
 var sprigs := 49+variant*4
 var stem := Color("#7a8254").lerp(Color("#876745"),variant*.24)
 for sprig in sprigs:
  var out := _radial(phase+sprig*2.399963+rng.randf_range(-.26,.26))
  var spread := sqrt((sprig+.4)/sprigs)
  var foot := out*.043*spread+Vector3.DOWN*.004
  var height := rng.randf_range(.017,.030)*(1.08-.40*spread)
  var crown := foot+out*rng.randf_range(.006,.018)+Vector3.UP*height
  Forms.tube(surface,[foot,foot.lerp(crown,.57),crown],[.00065,.00043,.00025],stem,4)
  for pair in 6:
   var along := .19+.75*pow(pair/5.0,1.24)
   var joint := foot.lerp(crown,along)
   var axis := out.rotated(Vector3.UP,pair*PI*.5+phase*.39)
   for side: float in [-1.0,1.0]:
    var blade := axis*side
    var reach := rng.randf_range(.0055,.012)*(1.0-.21*along)
    var tip := joint+blade*reach+Vector3.UP*rng.randf_range(.0021,.0078)
    var green := Color("#254829").lerp(Color("#6b8843"),rng.randf_range(.08,.70))
    if pair==0 and sprig%3==1:
     green = Color("#877e58")
    _summit_leaf(surface,SANDWORT_LEAF,joint,tip,blade,green,rng.randf_range(.00050,.00094),.00058)
  if sprig%8==2:
   _sandwort_cyme(surface,rng,crown,out,variant,sprig)

static func _sandwort_cyme(surface: SurfaceTool, rng: RandomNumberGenerator, shoot: Vector3,
 outward: Vector3, stage: int, sprig: int) -> void:
 var stem := Color("#808858").lerp(Color("#906f4b"),stage*.23)
 var side := outward.cross(Vector3.UP)
 var rise := rng.randf_range(.029,.053)
 var fork := shoot+outward*rng.randf_range(.006,.016)+Vector3.UP*rise
 var knee := shoot.lerp(fork,.46)-outward*.002
 Forms.tube(surface,[shoot,knee,fork],[.00072,.00051,.00040],stem,5)
 var main_face := (Vector3.UP+outward*.15).normalized()
 var head := fork+main_face*rng.randf_range(.012,.020)
 var main_stage := 0 if stage==0 or (stage==1 and sprig%3==1) else stage
 Forms.tube(surface,[fork,head],[.00040,.00023],stem,5)
 _sandwort_head(surface,rng,head,main_face,outward,main_stage)
 if sprig%3==0 and stage==0:
  return
 # The terminal bloom sits between two rising branches that form a small cyme.
 for flank: float in [-1.0,1.0]:
  var ray := (side*flank+outward*rng.randf_range(-.51,.45)).normalized()
  var elbow := fork+ray*rng.randf_range(.006,.011)+Vector3.UP*.005
  var tip := elbow+ray*rng.randf_range(.006,.012)+Vector3.UP*rng.randf_range(.009,.016)
  var face := (Vector3.UP+ray*rng.randf_range(.26,.63)).normalized()
  Forms.tube(surface,[fork,elbow,tip],[.00035,.00030,.00022],stem,5)
  var flower_stage := stage if flank<0.0 or stage==2 else 0
  _sandwort_head(surface,rng,tip,face,ray,flower_stage)
  if sprig%3==1 and flank>0.0:
   var bud := elbow+outward*.006-ray*.003+Vector3.UP*.007
   Forms.tube(surface,[elbow,bud],[.00031,.00020],stem,5)
   if stage==2:
    _sandwort_head(surface,rng,bud,face,outward,stage)
   else:
    _sandwort_calyx(surface,bud,face,outward,true,false)
    Forms.cluster(surface,bud+face*.002,Vector3(.0013,.00165,.0013),sprig,SANDWORT_PETAL.darkened(.13),7,4,.12)

static func _sandwort_head(surface: SurfaceTool, rng: RandomNumberGenerator, base: Vector3,
 face: Vector3, heading: Vector3, stage: int) -> void:
 _sandwort_calyx(surface,base,face,heading,stage!=0,stage==2)
 if stage==0:
  _sandwort_flower(surface,base,face,heading,rng.randf_range(.0061,.0090))
 else:
  _sandwort_capsule(surface,base,face,heading,stage==2)

static func _sandwort_calyx(surface: SurfaceTool, base: Vector3, face: Vector3, heading: Vector3,
 closed: bool, ripe: bool) -> void:
 var across := heading.cross(face).normalized()
 var green := Color("#718957") if not ripe else Color("#8b7954")
 var edge_tint := green.lightened(.19)
 for part in 5:
  var out := across.rotated(face,TAU*(part+.5)/5.0)
  var side := face.cross(out)*.00092
  var root := base+out*.00057
  var shoulder := root+out*.00078+face*.00165
  var tip := root+out*(.0011 if closed else .00270)+face*(.00332 if closed else .00178)
  var rim := shoulder.lerp(tip,.63)
  Forms.triangle(surface,root,shoulder+side,shoulder,green)
  Forms.triangle(surface,root,shoulder,shoulder-side,green)
  Forms.triangle(surface,shoulder,shoulder+side,rim+side*.55,edge_tint)
  Forms.triangle(surface,shoulder,rim+side*.55,tip,green)
  Forms.triangle(surface,shoulder,tip,rim-side*.55,green)
  Forms.triangle(surface,shoulder,rim-side*.55,shoulder-side,edge_tint)

static func _sandwort_flower(surface: SurfaceTool, base: Vector3, face: Vector3, heading: Vector3,
 length: float) -> void:
 var across := heading.cross(face).normalized()
 var center := base+face*.00080
 for part in 5:
  var out := across.rotated(face,TAU*part/5.0)
  var side := face.cross(out)*length
  var heel := center+out*length*.12
  var middle := center+out*length*.66+face*length*.20
  var rim := center+out*length+face*length*(.42+.088*sin(part*2.17))
  # Each petal has a narrow claw and a gently rounded spoon at its outer end.
  var outline := [heel-side*.045,heel.lerp(middle,.57)-side*.13,middle-side*.21,
   middle.lerp(rim,.67)-side*.193,rim-side*.115,rim-face*length*.015,
   rim+side*.112,middle.lerp(rim,.67)+side*.185,middle+side*.22,
   heel.lerp(middle,.57)+side*.13,heel+side*.045]
  for edge in outline.size():
   Forms.triangle(surface,middle-face*.00043,outline[edge],outline[(edge+1)%outline.size()],SANDWORT_PETAL)
 Forms.cluster(surface,center+face*.00038,Vector3(.00104,.00061,.00104),1.2,Color("#899846"),8,4,.15)
 for part in 10:
  var out := across.rotated(face,TAU*part/10.0+.14)
  var foot := center+out*.00068
  var top := center+out*(.00185+.00028*cos(part*PI))+face*(.00153+.00034*sin(part*1.92))
  Forms.tube(surface,[foot,top],[.00010,.000078],Color("#e4dec2"),4)
  Forms.cluster(surface,top,Vector3(.00031,.00019,.00027),part,Color("#caad58"),6,3,.19)
 for part in 3:
  var out := across.rotated(face,TAU*part/3.0)
  var top := center+face*.00254+out*.00059
  Forms.tube(surface,[center+face*.00047,center+face*.00161+out*.00020,top],
   [.00012,.000085,.000066],Color("#d6d2a2"),4)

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

static func _cinquefoil_calyx(surface: SurfaceTool, base: Vector3, face: Vector3, heading: Vector3, size: float,
                    tone: Color) -> void:
 var side := heading.cross(face).normalized()
 for part in 5:
  var outward := side.rotated(face,part*TAU/5.0+.60)
  var edge := face.cross(outward)
  var foot := base+outward*size*.27
  var shoulder := base+outward*size*.64+face*size*.28
  var tip := base+outward*size+face*size*.37
  Forms.triangle(surface,foot,shoulder-edge*size*.24,tip,tone)
  Forms.triangle(surface,foot,tip,shoulder+edge*size*.24,tone.darkened(.10))
  var bract := outward.rotated(face,.49)
  Forms.triangle(surface,foot,base+bract*size*.86+face*size*.23,shoulder,tone.darkened(.14))

static func _cinquefoil_flower(surface: SurfaceTool, base: Vector3, face: Vector3, heading: Vector3, size: float) -> void:
 var radius := heading.cross(face).normalized()
 var ivory := Color("#e2decf")
 var center := base+face*.0016
 for part in 5:
  var out := radius.rotated(face,part*TAU/5.0)
  var side := face.cross(out)
  var heel := center+out*size*.13
  var bowl := center+out*size*.61+face*size*.17
  var rim := center+out*size+face*size*.26
  var width := size*.29
  var outline := [heel,bowl-side*width,rim.lerp(bowl,.27)-side*width*.71,rim,
   rim.lerp(bowl,.27)+side*width*.71,bowl+side*width]
  for edge in outline.size():
   Forms.triangle(surface,bowl,outline[edge],outline[(edge+1)%outline.size()],
    ivory.lightened(.08*cos(part*2.7+edge)))
 var heart := Color("#849748")
 Forms.cluster(surface,center+face*.0008,Vector3(.0018,.0012,.0018),.7,heart,7,3)
 for part in 19:
  var out := radius.rotated(face,part*2.399963)
  var foot := center+out*(.0007+.0012*(part%3)/3.0)
  var anther := foot+out*.0014+face*(.0012+.00065*sin(part*.98))
  var width := face.cross(out)*.00020
  Forms.triangle(surface,foot-width,foot+width,anther,Color("#e4ddba"))
  var pollen := Color("#b09143")
  Forms.triangle(surface,anther-width,anther+width,anther+face*.00067,pollen.lightened(.19*cos(part*1.91)))

static func _sandwort_capsule(surface: SurfaceTool, base: Vector3, face: Vector3, heading: Vector3,
 ripe: bool) -> void:
 var axis := heading.cross(face).normalized()
 var skin := SANDWORT_DRY_FRUIT if ripe else SANDWORT_GREEN_FRUIT
 var profile := [Vector2(.00050,0),Vector2(.00122,.00135),Vector2(.00148,.00275),
  Vector2(.00125,.00407),Vector2(.00072,.00512),Vector2(.00005,.0055)]
 # Three shell sections meet when green. As they dry, only their tips spread.
 for valve in 3:
  var outward := axis.rotated(face,valve*TAU/3.0)
  var previous := PackedVector3Array()
  for row in profile.size():
   var sample: Vector2 = profile[row]
   var split := smoothstep(.53,1.0,row/5.0) if ripe else 0.0
   var ring := PackedVector3Array()
   for edge in 5:
    var arc := lerpf(-PI/3.0,PI/3.0,edge/4.0)
    var radial := outward.rotated(face,arc*(1.0-.68*split))
    var height := sample.y-split*(.00061+.00055*absf(arc))
    ring.append(base+face*height+radial*sample.x+outward*split*.00198)
   if row>0:
    for edge in 4:
     Forms.triangle(surface,previous[edge],ring[edge],previous[edge+1],skin)
     Forms.triangle(surface,previous[edge+1],ring[edge],ring[edge+1],skin)
   previous = ring
 if ripe:
  # The seeds sit against a low central column inside the dry capsule.
  var column := base+face*.00339
  Forms.tube(surface,[base+face*.0009,column],[.00054,.00033],skin.darkened(.24),7)
  for seed in 6:
   var radial := axis.rotated(face,seed*2.399963)
   var center := column+radial*(.00052+.00017*cos(seed*2.29))-face*(.00009+seed*.00025)
   Forms.cluster(surface,center,Vector3(.00031,.00026,.00027),seed,SANDWORT_SEED,6,4,.18)

static func _radial(phase: float) -> Vector3:
 return Vector3(cos(phase),0,sin(phase))
