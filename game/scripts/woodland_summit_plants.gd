extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
# Three tips at the far end of each leaflet. The rest of the edge is smooth.
const CINQUEFOIL_EDGE := [
 Vector2(0,0),Vector2(-.44,.18),Vector2(-.83,.38),Vector2(-.98,.59),
 Vector2(-1,.74),Vector2(-.89,.88),Vector2(-.71,.975),Vector2(-.35,.904),
 Vector2(0,1),Vector2(.35,.904),Vector2(.71,.975),Vector2(.89,.88),
 Vector2(1,.74),Vector2(.98,.59),Vector2(.83,.38),Vector2(.44,.18)
]
const CINQUEFOIL_PETAL := Color("#f2eee5")
const CINQUEFOIL_STIPULE := Color("#838150")
const CINQUEFOIL_YOUNG_ACHENE := Color("#8a8c47")
const CINQUEFOIL_RIPE_ACHENE := Color("#583e2d")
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
 var wood := Color("#72604a")
 for shoot in 7:
  var direction := _radial(phase+shoot*2.399963+rng.randf_range(-.19,.19))
  var flank := direction.cross(Vector3.UP)
  var foot := direction*rng.randf_range(.006,.017)+Vector3.DOWN*.008
  var reach := rng.randf_range(.061,.103)
  var bend := foot+direction*reach*.50+flank*rng.randf_range(-.014,.014)+Vector3.UP*.009
  var tip := foot+direction*reach+Vector3.UP*rng.randf_range(.019,.032)
  Forms.tube(surface,[foot,bend,tip],[.0021,.00148,.00089],wood,6,1.0,.09)
  for node in 6:
   var along := (node+.63)/6.0
   var joint := foot.lerp(bend,along*2.0) if along<.50 else bend.lerp(tip,along*2.0-1.0)
   var toggle := -1.0 if node%2==0 else 1.0
   var leaf_heading := (direction*.60+flank*toggle).rotated(Vector3.UP,rng.randf_range(-.19,.19)).normalized()
   var autumn := variant==2 and (shoot*3+node*2)%7<3
   var tone := Color("#235032").lerp(Color("#56814a"),rng.randf_range(.09,.73))
   if autumn:
    tone = Color("#843c3b").lerp(Color("#a85734"),rng.randf_range(.07,.62))
   _cinquefoil_leaf(surface,rng,joint,leaf_heading,tone,1.05-.055*node,autumn)
  if shoot%3!=2:
   _cinquefoil_cyme(surface,rng,tip,direction,variant,shoot)

static func _cinquefoil_leaf(surface: SurfaceTool, rng: RandomNumberGenerator, joint: Vector3,
 heading: Vector3, green: Color, size: float, autumn: bool) -> void:
 var side := heading.cross(Vector3.UP)
 var hub := joint+heading*rng.randf_range(.013,.027)*size+Vector3.UP*rng.randf_range(.013,.026)*size
 var stem := Color("#6e8050") if not autumn else Color("#975645")
 Forms.tube(surface,[joint,joint.lerp(hub,.51)+Vector3.UP*.002,hub],[.00086,.00057,.00046],stem,5)
 # Paired, narrow stipules sheath the base of the petiole.
 for sign_value: float in [-1.0,1.0]:
  var out := side*sign_value
  var base := joint+out*.00036
  var lip := base+heading*.0018+out*.0008+Vector3.UP*.0020
  var point := base+heading*.0042+out*.00074+Vector3.UP*.0035
  Forms.triangle(surface,base,lip+out*.00065,point,CINQUEFOIL_STIPULE)
  Forms.triangle(surface,base,point,lip-out*.00053,CINQUEFOIL_STIPULE)
 for leaflet in range(-1,2):
  var spray := heading.rotated(Vector3.UP,leaflet*rng.randf_range(.86,1.07))
  var length := rng.randf_range(.021,.034)*size*(1.0-.16*absf(leaflet))
  var base := hub+spray*.00069
  var end := base+spray*length+Vector3.UP*rng.randf_range(-.003,.007)
  var tone := green
  if autumn and leaflet!=0:
   tone = green.lerp(Color("#476139"),rng.randf_range(.08,.48))
  _summit_leaf(surface,CINQUEFOIL_EDGE,base,end,spray,tone,length*rng.randf_range(.192,.232),length*.073)

static func _cinquefoil_cyme(surface: SurfaceTool, rng: RandomNumberGenerator, shoot: Vector3,
 heading: Vector3, stage: int, index: int) -> void:
 var rise := rng.randf_range(.027,.065)
 var fork := shoot+heading*rng.randf_range(.003,.015)+Vector3.UP*rise
 var stem := Color("#6e8355").lerp(Color("#85604c"),stage*.44)
 var knee := shoot.lerp(fork,.54)+Vector3.UP*.002
 Forms.tube(surface,[shoot,knee,fork],[.00112,.00076,.00050],stem,5)
 if index%2==0:
  var tiny_leaf := heading.rotated(Vector3.UP,.95)
  _cinquefoil_leaf(surface,rng,knee,tiny_leaf,Color("#4e7247"),.43,false)
 var side := heading.cross(Vector3.UP)
 var center_axis := (Vector3.UP+heading*.28).normalized()
 var center := fork+center_axis*rng.randf_range(.012,.020)
 Forms.tube(surface,[fork,center],[.00049,.00026],stem,5)
 _cinquefoil_head(surface,rng,center,center_axis,heading,stage)
 for flank: float in [-1.0,1.0]:
  var ray := (side*flank+heading*rng.randf_range(.13,.84)).normalized()
  var branch := fork+ray*rng.randf_range(.006,.014)+Vector3.UP*.006
  var face := (Vector3.UP+ray*rng.randf_range(.24,.55)).normalized()
  var head := branch+ray*rng.randf_range(.008,.017)+Vector3.UP*rng.randf_range(.003,.017)
  Forms.tube(surface,[fork,branch,head],[.00047,.00036,.00022],stem,5)
  var next_stage := 0 if stage==1 and flank>0.0 else stage
  _cinquefoil_head(surface,rng,head,face,ray,next_stage)
  if stage==0 and flank>0.0 and index%2==1:
   var bud := branch-heading*.004+Vector3.UP*.005
   Forms.tube(surface,[branch,bud],[.00032,.00021],stem,5)
   _cinquefoil_calyx(surface,bud,face,heading,1)
   Forms.cluster(surface,bud+face*.0020,Vector3(.00127,.0013,.00127),index,Color("#bac190"),8,4,.15)

static func _cinquefoil_head(surface: SurfaceTool, rng: RandomNumberGenerator, base: Vector3,
 face: Vector3, heading: Vector3, stage: int) -> void:
 _cinquefoil_calyx(surface,base,face,heading,stage)
 if stage==0:
  _cinquefoil_flower(surface,base,face,heading,rng.randf_range(.0056,.0079))
 else:
  _cinquefoil_fruit(surface,rng,base,face,heading,stage==2)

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

static func _cinquefoil_calyx(surface: SurfaceTool, base: Vector3, face: Vector3, heading: Vector3,
 stage: int) -> void:
 var side := heading.cross(face).normalized()
 var sepals := Color("#70844f") if stage!=2 else Color("#8c6c58")
 var point_tint := sepals if stage==0 else sepals.lerp(Color("#8c4d4b"),.54)
 var bracts := sepals.darkened(.18)
 for part in 5:
  var out := side.rotated(face,part*TAU/5.0+.59)
  var edge := face.cross(out)
  var foot := base+out*.00073
  var shoulder := foot+out*.00129+face*(.00096 if stage==0 else .00164)
  var tip := foot+out*(.00265 if stage==0 else .00178)+face*(.00119 if stage==0 else .00331)
  var width := edge*(.00087 if stage==0 else .00120)
  Forms.triangle(surface,foot,shoulder-width,shoulder,sepals)
  Forms.triangle(surface,foot,shoulder,shoulder+width,sepals.lightened(.07))
  Forms.triangle(surface,shoulder,shoulder-width,tip,point_tint)
  Forms.triangle(surface,shoulder,tip,shoulder+width,point_tint.lightened(.06))
  if stage!=0:
   for hair in 4:
    var root := shoulder.lerp(tip,.14+.18*hair)+width*cos(hair*1.3)*.50
    Forms.triangle(surface,root-edge*.000029,root+edge*.000029,
     root+out*.00023+face*.00021,Color("#b4a084"))
  var bract := out.rotated(face,PI/5.0)
  var seat := base+bract*.00065
  var bract_edge := face.cross(bract)*.00047
  var middle := seat+bract*.00113+face*.0003
  var point := seat+bract*.00168+face*.00093
  Forms.triangle(surface,seat,middle-bract_edge,point,bracts)
  Forms.triangle(surface,seat,point,middle+bract_edge,bracts)

static func _cinquefoil_flower(surface: SurfaceTool, base: Vector3, face: Vector3, heading: Vector3,
 length: float) -> void:
 var radius := heading.cross(face).normalized()
 var center := base+face*.0011
 for part in 5:
  var out := radius.rotated(face,part*TAU/5.0)
  var side := face.cross(out)*length
  var heel := center+out*length*.11
  var bowl := center+out*length*.61+face*length*.09
  var rim := center+out*length+face*length*(.21+.067*cos(part*1.9))
  var outline := [heel-side*.062,bowl.lerp(heel,.47)-side*.23,bowl-side*.29,
   bowl.lerp(rim,.61)-side*.27,rim-side*.155,rim,rim+side*.155,
   bowl.lerp(rim,.61)+side*.27,bowl+side*.29,bowl.lerp(heel,.47)+side*.23,heel+side*.062]
  for edge in outline.size():
   Forms.triangle(surface,bowl,outline[edge],outline[(edge+1)%outline.size()],CINQUEFOIL_PETAL)
 Forms.cluster(surface,center+face*.00079,Vector3(.00152,.00089,.00152),.7,Color("#a9b375"),8,4,.19)
 for part in 20:
  var out := radius.rotated(face,part*TAU/20.0)
  var foot := center+out*.00138
  var tall := part%2==0
  var anther := center+out*(.00226 if tall else .00264)+face*(.00245 if tall else .00162)
  Forms.tube(surface,[foot,foot.lerp(anther,.63)+out*.00021,anther],[.000093,.000084,.000070],
   Color("#ddd3ac"),4)
  Forms.cluster(surface,anther,Vector3(.00027,.00020,.00025),part,
   Color("#9e6045").lerp(Color("#c38b59"),part%3*.31),6,3,.14)
 for point in 9:
  var out := radius.rotated(face,point*2.399963)
  var top := center+out*(.00036+.00027*(point%3))+face*(.00187+.00023*sin(point*1.96))
  Forms.tube(surface,[top-face*.00072,top],[.000092,.000063],Color("#babc75"),4)

static func _cinquefoil_fruit(surface: SurfaceTool, rng: RandomNumberGenerator, base: Vector3,
 face: Vector3, heading: Vector3, ripe: bool) -> void:
 var across := heading.cross(face).normalized()
 var center := base+face*.00155
 var tone := CINQUEFOIL_RIPE_ACHENE if ripe else CINQUEFOIL_YOUNG_ACHENE
 var count := rng.randi_range(18,23)
 Forms.cluster(surface,center,Vector3(.00185,.0011,.00185),1.0,Color("#867656"),8,4,.09)
 # The head is a cluster of separate, hairy, single-seeded fruits.
 for index in count:
  var radial := across.rotated(face,index*2.399963+rng.randf_range(-.13,.13))
  var spread := sqrt((index+.42)/count)
  var at := center+radial*spread*.00205+face*(.00111-.00086*spread*spread)
  var size := rng.randf_range(.00043,.00058)
  Forms.cluster(surface,at,Vector3(size,size*1.22,size*.83),index,tone,7,4,0)
  for hair in 6:
   var ray := radial.rotated(face,TAU*hair/6.0+index)
   var root := at+(ray*.70+face*(.39+hair%2*.29))*size
   var edge := face.cross(ray)*.000026
   var tip := root+ray*.00012+face*rng.randf_range(.00019,.00034)
   Forms.triangle(surface,root-edge,root+edge,tip,Color("#c5b195"))
  if index%3!=1:
   var foot := at+face*size
   var elbow := foot+face*(.00051 if ripe else .00079)+radial*.00018
   var tip := elbow+face*rng.randf_range(.00021,.00054)+radial*.00039
   Forms.tube(surface,[foot,elbow,tip],[.000070,.000055,.000040],
    Color("#ac896a") if ripe else Color("#bc8c85"),4)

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
