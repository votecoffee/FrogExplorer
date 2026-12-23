extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPECIES := [&"WhiteOak",&"EasternWhitePine",&"EasternHemlock",&"NorthernWhiteCedar",&"SugarMaple",
 &"PaperBirch",&"AmericanSycamore",&"ShagbarkHickory",&"AmericanBeech",&"AmericanBasswood"]
const STEM := Color("#80704b")

static func append(surface: SurfaceTool, species: StringName, anchor: Vector3,
                   heading: Vector3, rng: RandomNumberGenerator) -> void:
 var forward := Vector3(heading.x,0,heading.z).normalized()
 var across := forward.cross(Vector3.UP).rotated(Vector3.UP,rng.randf_range(-.60,.60))
 var size := rng.randf_range(.89,1.11)
 match species:
  &"WhiteOak": _acorns(surface,anchor,forward,across,size)
  &"EasternWhitePine":
   var base := _stalk(surface,anchor,forward*.020+Vector3.DOWN*.015,.0026)
   _cone(surface,base,(Vector3.DOWN+forward*.19).normalized(),across,.136*size,.016*size,
    10,7,Color("#8c6842"))
  &"EasternHemlock":
   var base := _stalk(surface,anchor,forward*.004+Vector3.DOWN*.006,.0009)
   _cone(surface,base,(Vector3.DOWN+forward*.26).normalized(),across,.018*size,.0057*size,
    5,5,Color("#795639"))
  &"NorthernWhiteCedar":
   _white_cedar_cone(surface,anchor,forward,across,size)
  &"RedSpruce":
   var base := _stalk(surface,anchor,forward*.009+Vector3.DOWN*.009,.0012)
   _cone(surface,base,(Vector3.DOWN+forward*.16).normalized(),across,.042*size,.0108*size,
    8,7,Color("#805a38"))
  &"BlackSpruce":
   var tone := Color("#725473") if rng.randf()<.25 else Color("#654d3f")
   var base := _stalk(surface,anchor,forward*.004+Vector3.DOWN*.004,.00077)
   _cone(surface,base,(Vector3.DOWN+forward*.30).normalized(),across,.026*size,.0090*size,
    7,7,tone)
  &"SugarMaple": _samaras(surface,anchor,forward,across,size)
  &"PaperBirch":
   var base := _stalk(surface,anchor,forward*.009+Vector3.DOWN*.012,.0012)
   _birch_catkin(surface,base,(Vector3.DOWN+forward*.18).normalized(),across,size)
  &"AmericanSycamore":
   var base := _stalk(surface,anchor,forward*.017+Vector3.DOWN*.102*size,.0011)
   _bristled_head(surface,base+Vector3.DOWN*.013*size,.014*size,Color("#959053"),112,.14)
  &"ShagbarkHickory":
   var base := _stalk(surface,anchor,forward*.012+Vector3.DOWN*.010,.0026)
   _hickory_husk(surface,base+Vector3.DOWN*.021*size,across,.020*size)
  &"AmericanBeech":
   var base := _stalk(surface,anchor,forward*.012+Vector3.DOWN*.015,.0018)
   _bristled_head(surface,base+Vector3.DOWN*.009*size,.0095*size,Color("#8c7749"),49,.46)
  &"AmericanBasswood":
   _basswood(surface,anchor,forward,across,size,rng)

static func _basswood(surface: SurfaceTool, anchor: Vector3, forward: Vector3, across: Vector3,
                      size: float, rng: RandomNumberGenerator) -> void:
 var base := _stalk(surface,anchor,(forward*.024+Vector3.DOWN*.040)*size,.00125*size)
 var rib := PackedVector3Array()
 var edges: Array[PackedVector3Array] = [PackedVector3Array(),PackedVector3Array()]
 for station in 7:
  var t := station/6.0
  var point := base+(forward*.103*t+across*.014*t*t+Vector3.DOWN*(.026*t+.017*t*t))*size
  var half_width := (.0006+.0096*pow(sin(PI*t),.64))*size
  rib.append(point)
  edges[0].append(point-across*half_width-Vector3.UP*.18*half_width)
  edges[1].append(point+across*half_width*.88-Vector3.UP*.21*half_width)
 var green := Color("#bab77d").lerp(Color("#a7ae6b"),rng.randf())
 for index in 6:
  var tone := green.lightened(.05*sin(index*.94))
  Forms.triangle(surface,rib[index],edges[0][index],edges[0][index+1],tone)
  Forms.triangle(surface,rib[index],edges[0][index+1],rib[index+1],tone)
  Forms.triangle(surface,rib[index],rib[index+1],edges[1][index+1],tone.lightened(.065))
  Forms.triangle(surface,rib[index],edges[1][index+1],edges[1][index],tone.lightened(.065))
 Forms.tube(surface,rib,[.00095,.00082,.00072,.00061,.00055,.00045,.00027],green.lightened(.08),5,1.0,0)
 # The fruit stalk separates from the middle of the bract into short, uneven branches.
 var fork := _stalk(surface,rib[3],(forward*.010+Vector3.DOWN*.027)*size,.00105*size)
 var phase := rng.randf_range(0,TAU)
 for nutlet in rng.randi_range(4,6):
  var ray := forward.rotated(Vector3.UP,phase+nutlet*2.399963)
  var limb := (ray*rng.randf_range(.008,.023)+Vector3.DOWN*rng.randf_range(.015,.036))*size
  var tip := _stalk(surface,fork,limb,.00077*size)
  var radius := rng.randf_range(.0029,.0040)*size
  var brown := Color("#80775e").lerp(Color("#a09771"),rng.randf_range(.07,.68))
  Forms.cluster(surface,tip+Vector3.DOWN*radius*.84,Vector3(radius,radius*1.09,radius),phase+nutlet,brown,9,6,.25)

static func _stalk(surface: SurfaceTool, anchor: Vector3, offset: Vector3, thickness: float) -> Vector3:
 var tip := anchor+offset
 var bend := anchor.lerp(tip,.48)+Vector3.UP*offset.length()*.19
 Forms.tube(surface,[anchor,bend,tip],[thickness,thickness*.78,thickness*.62],STEM,5,1.0,0)
 return tip

static func _acorns(surface: SurfaceTool, anchor: Vector3, forward: Vector3, across: Vector3,
                    size: float) -> void:
 var joint := _stalk(surface,anchor,(forward*.010+Vector3.DOWN*.018)*size,.0016)
 for side: float in [-1.0,1.0]:
  var cap_top := _stalk(surface,joint,(side*across*.010+Vector3.DOWN*(.006+.002*side))*size,.0011)
  var axis := (Vector3.DOWN+across*side*.22).normalized()*size
  Forms.tube(surface,[cap_top+axis*.002,cap_top+axis*.005,cap_top+axis*.011,
   cap_top+axis*.017,cap_top+axis*.021,cap_top+axis*.022],
   [.0049*size,.008*size,.0076*size,.0058*size,.0026*size,.0002*size],
   Color("#a18951").lightened(.10*side),12,1.0,.008)
  Forms.tube(surface,[cap_top,cap_top+axis*.0015,cap_top+axis*.0044,cap_top+axis*.0057],
   [.002*size,.0068*size,.0086*size,.0082*size],Color("#806b4a"),12,1.0,.036)
  var around := across.cross(axis).normalized()
  var radial := axis.cross(around).normalized()
  for row in 2:
   for index in 13:
    var angle := (index+.48*row)*TAU/13
    var normal := radial*cos(angle)+around*sin(angle)
    var edge := axis.normalized().cross(normal)*.0014*size
    var root := cap_top+axis*(.0012+.0021*row)+normal*(.0059+.0019*row)*size
    var shoulder := root+axis*.0012+normal*(.0016-.0006*row)*size
    var rim := cap_top+axis*(.0032+.0021*row)+normal*(.0081+.00055*row)*size
    _folded_scale(surface,root,shoulder,edge,rim,normal*.0006*size,
     Color("#988359").lightened(.12*sin(index*4.7+row*6.4)))

static func _cone(surface: SurfaceTool, base: Vector3, axis: Vector3, across: Vector3, length: float,
                  radius: float, rings: int, scales: int, wood: Color) -> void:
 var turn := axis.cross(across).normalized()
 var edge := turn.cross(axis)
 var tip := base+axis*length+edge*radius*.32
 Forms.tube(surface,[base,base.lerp(tip,.18),base.lerp(tip,.42),base.lerp(tip,.74),tip],
  [radius*.19,radius*.60,radius*.70,radius*.48,radius*.025],wood.darkened(.25),9)
 for row in rings:
  var t := float(row)/(rings-1)
  var taper := pow(sin(PI*lerpf(.15,.94,t)),.72)
  var level := base.lerp(tip,lerpf(.048,.92,t))
  for slot in scales:
   var angle := (slot+.47*row)*TAU/scales
   var normal := edge*cos(angle)+turn*sin(angle)
   var wing := axis.cross(normal)*radius*taper*PI/scales*.82
   var root := level+normal*radius*taper*.58
   var shoulder := level+normal*radius*taper*.94+axis*length/rings*.62
   var rim := shoulder+normal*radius*.09+axis*length/rings*.45
   rounded_scale(surface,root,shoulder,wing,rim,normal*radius*.079,
    wood.lightened(.11*sin(row*2.41+slot*3.12)))

static func _white_cedar_cone(surface: SurfaceTool, anchor: Vector3, forward: Vector3, across: Vector3,
                              size: float) -> void:
 var axis := (Vector3.UP+forward*.46).normalized()
 var radial := (across-axis*across.dot(axis)).normalized()
 var base := _stalk(surface,anchor,axis*.0027*size,.00060*size)
 var radius := .0030*size
 var length := .0108*size
 var tone := Color("#896544")
 Forms.tube(surface,[base,base+axis*length*.29,base+axis*length*.70,base+axis*length*.86],
  [radius*.31,radius*.48,radius*.41,.00049*size],tone.darkened(.27),7)
 for pair in 4:
  var t := pair/3.0
  var normal := radial.rotated(axis,pair*PI*.5)
  for sign_: float in [-1.0,1.0]:
   var face := normal*sign_
   var root := base+axis*(length*(.08+.47*t))+face*radius*.34
   var shoulder := root+axis*length*.23+face*radius*(.68-.22*t)
   var rim := shoulder+axis*length*(.28-.07*t)+face*radius*(.38-.22*t)
   var wing := axis.cross(face).normalized()*radius*lerpf(.79,.51,t)
   var color := tone.lightened(.075*sin(pair*3.90+sign_))
   var curl := shoulder.lerp(rim,.63)
   var spine := shoulder.lerp(rim,.27)
   var outline := PackedVector3Array([root,shoulder-wing*.79,curl-wing*.68,rim,
    curl+wing*.68,shoulder+wing*.79])
   for edge in outline.size():
    var next := (edge+1)%outline.size()
    Forms.triangle(surface,outline[edge],outline[next],spine+face*radius*.21,color)
    Forms.triangle(surface,outline[next],outline[edge],spine-face*radius*.02,color.darkened(.28))

static func rounded_scale(surface: SurfaceTool, base: Vector3, shoulder: Vector3, half_width: Vector3,
                           rim: Vector3, ridge: Vector3, tone: Color) -> void:
 var curve := shoulder.lerp(rim,.63)
 var center := shoulder.lerp(rim,.38)+ridge
 var outline := PackedVector3Array([base,shoulder-half_width*.84,curve-half_width,
  rim-half_width*.51,rim+half_width*.51,curve+half_width,shoulder+half_width*.84])
 for index in outline.size():
  var color := tone.lightened(.075*cos(index*.88))
  Forms.triangle(surface,outline[index],outline[(index+1)%outline.size()],center,color)

static func _folded_scale(surface: SurfaceTool, base: Vector3, shoulder: Vector3, half_width: Vector3,
                          tip: Vector3, ridge: Vector3, color: Color) -> void:
 var left := shoulder-half_width
 var right := shoulder+half_width
 var middle := shoulder+ridge
 Forms.triangle(surface,base,left,middle,color.darkened(.09))
 Forms.triangle(surface,base,middle,right,color)
 Forms.triangle(surface,left,tip,middle,color)
 Forms.triangle(surface,middle,tip,right,color.lightened(.13))

static func _birch_catkin(surface: SurfaceTool, base: Vector3, axis: Vector3, across: Vector3,
                          size: float) -> void:
 var right := axis.cross(across).normalized()
 var side := right.cross(axis)
 var length := .032*size
 var tone := Color("#978651")
 Forms.tube(surface,[base,base+axis*length*.18,base+axis*length*.82,base+axis*length],
  [.0016*size,.0040*size,.0041*size,.0012*size],tone.darkened(.26),9)
 for row in 10:
  var t := float(row)/9.0
  var level := base+axis*length*lerpf(.06,.94,t)
  var radius := .0045*size*pow(sin(PI*lerpf(.15,.88,t)),.34)
  for slot in 8:
   var angle := (slot+.48*row)*TAU/8
   var normal := side*cos(angle)+right*sin(angle)
   var rib := axis.cross(normal)*radius*.36
   var root := level+normal*radius*.72
   var shoulder := level+normal*radius+axis*.0011*size
   var tip := shoulder+axis*.0018*size+normal*.0005*size
   _folded_scale(surface,root,shoulder,rib,tip,normal*.0006*size,
    tone.lightened(.14*sin(row*3.7+slot*2.4)))

static func _samaras(surface: SurfaceTool, anchor: Vector3, forward: Vector3, across: Vector3,
                     size: float) -> void:
 var joint := _stalk(surface,anchor,(forward*.013+Vector3.DOWN*.021)*size,.0010)
 for side: float in [-1.0,1.0]:
  var base := joint+side*across*.0032*size
  var wing := (Vector3.DOWN+side*across*.36+forward*.16).normalized()*size
  var width := (across*side+Vector3.UP*.36).normalized()*size
  var seed := base+wing*.0046
  Forms.tube(surface,[joint,base,seed],[.0008,.0007,.0005],STEM,4,1.0,0)
  Forms.cluster(surface,seed,Vector3(.0033,.0052,.0027)*size,side,Color("#9d8852"),7,4)
  var waist := base+wing*.010
  var shoulder := base+wing*.020+width*.0023
  var tip := base+wing*.025+width*.0043
  var rib := shoulder+forward*.0014*size
  var inner := shoulder-width*.0044
  var outer := shoulder+width*.0035
  var gold := Color("#b4a46b").lightened(.10*side)
  Forms.triangle(surface,seed,waist-width*.002,inner,gold.darkened(.11))
  Forms.triangle(surface,seed,inner,rib,gold)
  Forms.triangle(surface,seed,rib,outer,gold.lightened(.13))
  Forms.triangle(surface,inner,tip,rib,gold)
  Forms.triangle(surface,rib,tip,outer,gold.lightened(.12))

static func _hickory_husk(surface: SurfaceTool, center: Vector3, across: Vector3, radius: float) -> void:
 var forward := across.cross(Vector3.UP).normalized()
 for valve in 4:
  var rings: Array[PackedVector3Array] = []
  for row in 8:
   var latitude := lerpf(.04,PI-.04,row/7.0)
   var ring := PackedVector3Array()
   for slot in 6:
    var angle := (valve+slot/5.0)*TAU/4
    # Recess the boundaries where the four valves split.
    var fullness := sin(latitude)*(.89+.11*sin(PI*slot/5.0))
    ring.append(center+(across*cos(angle)+forward*sin(angle))*radius*fullness
     +Vector3.UP*cos(latitude)*radius*.94)
   rings.append(ring)
  for row in range(1,rings.size()):
   for slot in 5:
    var tone := Color("#81834d").lightened(.05*sin(valve*2.4+row*.9)).darkened(.16 if slot in [0,4] else 0.0)
    Forms.triangle(surface,rings[row-1][slot],rings[row][slot],rings[row-1][slot+1],tone)
    Forms.triangle(surface,rings[row-1][slot+1],rings[row][slot],rings[row][slot+1],tone)

static func _bristled_head(surface: SurfaceTool, center: Vector3, radius: float, tone: Color,
                          count: int, reach: float) -> void:
 Forms.cluster(surface,center,Vector3(.88,.91,.88)*radius,.46,tone.darkened(.17),12,8)
 for index in count:
  var y := 1.0-2.0*(index+.5)/count
  var ring := sqrt(1.0-y*y)
  var angle := index*2.39996
  var direction := Vector3(ring*cos(angle),y,ring*sin(angle))
  var side := direction.cross(Vector3.UP).normalized()*radius*.108
  var foot := center+direction*radius*.78
  var shoulder := center+direction*radius
  var tip := shoulder+(direction+Vector3.DOWN*.33)*radius*reach*(1.0+.25*sin(index*3.9))
  var color := tone.lightened(.17*sin(index*2.1))
  Forms.triangle(surface,foot-side,foot+side,tip,color)
  Forms.triangle(surface,foot+side,foot+direction.cross(side),tip,color.darkened(.15))

static func willow_catkin(surface: SurfaceTool, joint: Vector3, heading: Vector3, rng: RandomNumberGenerator) -> void:
 var base := _stalk(surface,joint,heading*.009-Vector3.UP*.012,.00115)
 var axis := (heading*.57-Vector3.UP).normalized()
 var across := axis.cross(heading).normalized()
 var face := axis.cross(across)
 var length := rng.randf_range(.047,.063)
 var tip := base+axis*length
 Forms.tube(surface,[base,base.lerp(tip,.58),tip],[.00142,.00118,.00048],Color("#82914b"),6,1.0,0.0)
 for pod in 17:
  var t := lerpf(.07,.97,pod/16.0)
  var angle := pod*2.399963
  var radial := across*cos(angle)+face*sin(angle)
  var stalk := base.lerp(tip,t)
  var foot := stalk+radial*.0024
  var outward := (radial*.83+axis*.52).normalized()
  var size := rng.randf_range(.0062,.0099)*(1.0-.17*t)
  var green := Color("#a6ae56").darkened(.17*rng.randf())
  Forms.tube(surface,[stalk,foot],[.00068,.00062],green,5,1.0,0.0)
  if pod in [5,8,9,12]:
   _willow_open_pod(surface,foot,outward,size,green,rng)
  else:
   Forms.tube(surface,[foot,foot+outward*size*.21,foot+outward*size*.44,foot+outward*size*.78,
    foot+outward*size],[.00073,size*.195,size*.185,size*.085,.00018],green,8,1.0,.015)

static func _willow_open_pod(surface: SurfaceTool, foot: Vector3, axis: Vector3, size: float,
                             green: Color, rng: RandomNumberGenerator) -> void:
 var wing := axis.cross(Vector3.RIGHT).normalized()
 if absf(axis.x)>.92:
  wing = axis.cross(Vector3.UP).normalized()
 var base := foot+axis*size*.23
 for side: float in [-1.0,1.0]:
  var tip := foot+(axis*.72+wing*side*.63)*size
  Forms.leaflet(surface,foot,tip,wing.cross(axis),size*.15,size*.074,green)
 var center := base+axis*size*.34
 Forms.cluster(surface,center,Vector3(size*.29,size*.34,size*.28),.49,Color("#ede8d6"),7,4,.23)
 Forms.cluster(surface,center+axis*size*.31,Vector3(size*.22,size*.25,size*.22),.81,Color("#f1ecdb"),7,4,.18)
 for hair in 16:
  var ray := wing.rotated(axis,hair*2.399963)
  var root := center+ray*size*rng.randf_range(.09,.20)
  var end := root+(ray*.58+axis*rng.randf_range(.21,.76))*size
  var edge := axis.cross(ray)*size*.021
  Forms.triangle(surface,root-edge,root+edge,end,Color("#fff7e9").darkened(.075*rng.randf()))

static func balsam_fir_cone(surface: SurfaceTool, joint: Vector3, heading: Vector3,
                            rng: RandomNumberGenerator) -> void:
 var base := _stalk(surface,joint,Vector3.UP*.0048,.0025)
 var axis := (Vector3.UP+heading*.10).normalized()
 var lateral := axis.cross(heading).normalized()
 var outward := lateral.cross(axis)
 var length := rng.randf_range(.059,.085)
 var radius := length*rng.randf_range(.173,.205)
 var tone := Color("#69604f").lerp(Color("#766171"),rng.randf_range(.34,.83))
 Forms.tube(surface,[base,base+axis*length*.15,base+axis*length*.72,base+axis*length*.93,base+axis*length],
  [radius*.38,radius*.88,radius*.86,radius*.51,.001],tone.darkened(.23),10,1.0,.03)
 for row in 11:
  var t := row/10.0
  var ring := base+axis*length*lerpf(.035,.904,t)
  var taper := lerpf(.64,1.0,smoothstep(0.0,.21,t))*(1.0-.48*smoothstep(.72,1.0,t))
  for slot in 8:
   var angle := (slot+.51*row)*TAU/8
   var normal := lateral*cos(angle)+outward*sin(angle)
   var width := axis.cross(normal)*radius*.39*taper
   var root := ring+normal*radius*taper*.73
   var shoulder := root+axis*length*.066+normal*radius*.17*taper
   var rim := root+axis*length*.10+normal*radius*.14*taper
   rounded_scale(surface,root,shoulder,width,rim,normal*radius*.045,
    tone.lightened(.10*sin(row*1.45+slot*2.47)))
