extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const LOBELIA_BLUE := Color("#7970b9")
const LOBELIA_EYE := Color("#f4efd9")
const ORCHID_WHITE := Color("#f1eee1")
const ORCHID_TWIST := Color("#828751")
const PARNASSIA_PETAL_UV := -1.77
const PARNASSIA_CAPSULE_UV := -1.79
const SHOWY_POUCH_UV := -1.46
const SHOWY_SEPAL_UV := -1.47
const SHOWY_CAPSULE_UV := -1.48
const RAMS_HEAD_POUCH_UV := -1.39
const RAMS_HEAD_SEPAL_UV := -1.40
const RAMS_HEAD_PETAL_UV := -1.41
const RAMS_HEAD_CAPSULE_UV := -1.42

static func lobelia(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var height := rng.randf_range(.178,.274)
 var lean := Vector3(cos(phase),0,sin(phase))*rng.randf_range(.009,.027)
 var stem := Color("#657b42")
 Forms.tube(surface,[Vector3.ZERO,Vector3.UP*.083+lean*.23,Vector3.UP*height*.73+lean*.58,
  Vector3.UP*height+lean],[.0015,.00125,.00091,.00038],stem,6)
 for leaf in 7:
  var u := (leaf+1.0)/10.0
  var at := Vector3.UP*height*u+lean*u*u
  var ray := _ray(phase+leaf*2.399963)
  var length := lerpf(.039,.015,u)*rng.randf_range(.85,1.09)
  Forms.leaflet(surface,at,at+ray*length+Vector3.UP*length*.40,ray.cross(Vector3.UP),
   lerpf(.0024,.00115,u),.0013,stem.lightened(rng.randf_range(.02,.17)))
 for flower in (6 if variant==1 else 5):
  var u := .51+.081*flower
  var branch := Vector3.UP*height*u+lean*u*u
  var face := _ray(phase+.62*flower+.26*sin(flower*2.3))
  var pedicel := branch+face*lerpf(.019,.008,u)+Vector3.UP*.011
  Forms.tube(surface,[branch,branch.lerp(pedicel,.62)-Vector3.UP*.001,pedicel],
   [.00058,.00045,.00032],stem,5)
  var side := face.cross(Vector3.UP)
  Forms.leaflet(surface,branch.lerp(pedicel,.67),pedicel+side*.003,face,.00072,.00012,stem)
  var tip := pedicel+face*.0082+Vector3.UP*.003
  if variant==2 and flower<3:
   _pod(surface,pedicel,pedicel+Vector3.UP*.011+face*.003,.0023,stem.darkened(.10),7)
  elif flower>=4:
   Forms.cluster(surface,pedicel.lerp(tip,.43),Vector3(.0021,.0039,.0023),0.0,
    LOBELIA_BLUE.lerp(stem,.43),7,4,.23)
  else:
   _lobelia_flower(surface,pedicel,tip,face,side,LOBELIA_BLUE.lightened(rng.randf_range(-.08,.14)))

static func _lobelia_flower(surface: SurfaceTool, calyx: Vector3, throat: Vector3,
                            face: Vector3, side: Vector3, tone: Color) -> void:
 Forms.tube(surface,[calyx,calyx.lerp(throat,.46),throat],[.00125,.00185,.0025],tone.darkened(.23),7)
 for index in 5:
  var spoke := side*cos(index*TAU/5)+Vector3.UP*sin(index*TAU/5)
  Forms.leaflet(surface,calyx,calyx+face*.0036+spoke*.0016,spoke.cross(face),
   .00047,.00012,Color("#628044"))
 # The two narrow upper lobes diverge over the open throat.
 for sign_x: float in [-1.0,1.0]:
  var ray := side*sign_x
  var crest := throat+face*.0016+ray*.0037+Vector3.UP*.0053
  Forms.leaflet(surface,throat+ray*.00065,crest,ray*.74-Vector3.UP*.36,.00124,.0003,tone)
 # The lower lip has three spreading lobes and a white eye at the base.
 for offset: float in [-1.0,0.0,1.0]:
  var ray := (side*offset*.86-Vector3.UP).normalized()
  var tip := throat+ray*.0074+face*.0025
  var shoulder := throat.lerp(tip,.54)+face*.001
  var width := face.cross(ray).normalized()*.0024
  var eye := throat.lerp(tip,.37)+face*.00075
  var a := shoulder-width
  var b := shoulder+width
  var left_tip := throat.lerp(tip,.91)-width*.63
  var right_tip := throat.lerp(tip,.91)+width*.63
  Forms.triangle(surface,throat,eye-width*.42,eye+width*.42,LOBELIA_EYE)
  Forms.triangle(surface,eye-width*.42,a,eye+width*.42,tone.lightened(.12))
  Forms.triangle(surface,eye+width*.42,a,b,tone.lightened(.12))
  Forms.triangle(surface,a,left_tip,b,tone)
  Forms.triangle(surface,b,left_tip,right_tip,tone)
  Forms.triangle(surface,left_tip,tip,right_tip,tone)
 Forms.tube(surface,[throat+Vector3.UP*.0006,throat+face*.0011+Vector3.UP*.0014],
  [.00048,.00023],Color("#eee4ae"),5)

static func lady_slipper(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var face := _ray(phase)
 var side := face.cross(Vector3.UP)
 var height := rng.randf_range(.146,.246)
 var stem := Color("#688348")
 var top := Vector3.UP*height+face*.009
 Forms.tube(surface,[Vector3.ZERO,Vector3.UP*height*.34,top],[.0024,.0020,.0013],stem,7)
 for leaf in (4 if variant==1 else 3):
  var t := .16+leaf*.145
  var base := top*t
  var ray := _ray(phase+leaf*2.68+.55)
  var length := lerpf(.126,.064,t)*rng.randf_range(.86,1.13)
  var tip := base+Vector3.UP*length*.83+ray*length*.57
  _pleated_leaf(surface,base,tip,ray.cross(Vector3.UP),length*.145,stem.lightened(.11+.048*leaf))
 var bract := top-Vector3.UP*.027
 _pleated_leaf(surface,bract,bract+Vector3.UP*.051-face*.032,side,.0054,stem)
 if variant==2:
  _pod(surface,top-Vector3.UP*.003,top+Vector3.UP*.026+face*.004,.0045,stem.darkened(.08),6)
  return
 var throat := top+face*.008
 Forms.tube(surface,[top-Vector3.UP*.014,top,throat],[.0026,.0024,.0015],stem,7)
 # A striped erect sepal frames the flower. Its paired lateral sepals sit behind the pouch.
 _twisted_part(surface,throat,throat+Vector3.UP*.029-face*.011,side,.0071,-.25)
 _twisted_part(surface,throat,throat-Vector3.UP*.021-face*.011,side,.0054,.22)
 for side_sign: float in [-1.0,1.0]:
  var ray := side*side_sign
  _twisted_part(surface,throat,throat+ray*.029-Vector3.UP*.021+face*.002,
   Vector3.UP,.0038,side_sign*1.9)
 _slipper_pouch(surface,throat+face*.009,face,side)
 Forms.cluster(surface,throat+Vector3.UP*.002+face*.006,Vector3(.0031,.0017,.0026),.1,
  Color("#d7c775"),8,4,.18)

static func _slipper_pouch(surface: SurfaceTool, center: Vector3, face: Vector3, side: Vector3) -> void:
 # The rolled rim joins the outside of the lip to a recessed inner wall.
 const SIDES := 20
 const OUTER_RIM := 7
 const RINGS := [Vector4(.0004,.001,-.023,.0053),Vector4(.0053,.0075,-.022,.0056),
  Vector4(.0088,.0108,-.0195,.0054),Vector4(.0106,.0134,-.0155,.0046),
  Vector4(.0108,.014,-.0107,.0034),Vector4(.0101,.013,-.0065,.0021),
  Vector4(.0089,.0115,-.0037,.001),Vector4(.0076,.0097,-.0026,.0008),
  Vector4(.0063,.008,-.0041,.0011),Vector4(.0049,.007,-.0086,.0025),
  Vector4(.0034,.0048,-.013,.0041),Vector4(.0008,.0014,-.018,.0052)]
 var rings: Array[PackedVector3Array] = []
 for dimensions: Vector4 in RINGS:
  var ring := PackedVector3Array()
  for index in SIDES:
   var angle := index*TAU/SIDES
   ring.append(center+side*cos(angle)*dimensions.x+face*(sin(angle)*dimensions.y+dimensions.w)
    +Vector3.UP*(dimensions.z-.60*dimensions.y*sin(angle)))
  rings.append(ring)
 for row in range(1,rings.size()):
  for index in SIDES:
   var next := (index+1)%SIDES
   var tint := ORCHID_WHITE
   if row==OUTER_RIM+1 and index%4==0:
    tint = Color("#a17b93")
   elif row>OUTER_RIM+1:
    tint = Color("#9c798e") if index%3==0 else Color("#baa391")
   tint = tint.darkened(.026*(.5+.5*cos(index*.7+row)))
   Forms.triangle(surface,rings[row-1][index],rings[row][index],rings[row][next],tint)
   Forms.triangle(surface,rings[row-1][index],rings[row][next],rings[row-1][next],tint)

static func showy_lady_slipper(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var face := _ray(phase)
 var top := Vector3.UP*rng.randf_range(.50,.63)+face*.025
 var stem := Color("#6d8149")
 var base_joint := top*.38-face*.013
 var upper_joint := top*.77
 Forms.tube(surface,[Vector3.DOWN*.01,base_joint,upper_joint,top],[.0056,.0052,.0048,.0036],stem,9)
 for leaf in 5+int(variant==1):
  var t := .23+.118*leaf
  var base := base_joint.lerp(upper_joint,inverse_lerp(.38,.77,t))
  if t<.38:
   base = (Vector3.DOWN*.01).lerp(base_joint,t/.38)
  elif t>.77:
   base = upper_joint.lerp(top,inverse_lerp(.77,1.0,t))
  var ray := _ray(phase+leaf*2.68+rng.randf_range(-.19,.19))
  var length := lerpf(.257,.136,t)*rng.randf_range(.89,1.08)
  var tip := base+Vector3.UP*length*(.33+.17*t)+ray*length*.90
  var green := stem.lerp(Color("#49683b"),rng.randf_range(.27,.79))
  _orchid_blade(surface,base,tip,ray.cross(Vector3.UP),length*.29,green,true)

 for flower in (2 if variant==1 else 1):
  var normal := _ray(phase+flower*1.82)
  var side := normal.cross(Vector3.UP)
  var joint := top-Vector3.UP*.048*flower
  var throat := joint+normal*(.027+.017*flower)+Vector3.UP*.014
  _orchid_blade(surface,joint-Vector3.UP*.014,joint+Vector3.UP*.068-normal*.039,
   side,.020,stem,true)
  var bend := joint.lerp(throat,.43)+Vector3.UP*.011
  Forms.tube(surface,[joint,bend,throat],[.0036,.0038,.0025],stem,8)
  if variant==2:
   _orchid_capsule(surface,throat-normal*.009,(Vector3.UP+normal*.9).normalized(),side)
   continue

  # The dorsal sepal is rounder and wider than the two lateral petals.
  _orchid_blade(surface,throat,throat+Vector3.UP*.039-normal*.007,side,.0175,ORCHID_WHITE,false)
  _orchid_blade(surface,throat-normal*.003,throat-Vector3.UP*.033-normal*.008,side,.015,ORCHID_WHITE,false)
  for sign_x: float in [-1.0,1.0]:
   var petal := throat+side*sign_x*.041-Vector3.UP*.010-normal*.004
   _orchid_blade(surface,throat,petal,Vector3.UP,.0077,ORCHID_WHITE,false)
  _showy_pouch(surface,throat,normal,side,Color("#d867a1") if variant==0 else Color("#c34c83"))
  Forms.cluster(surface,throat+normal*.009-Vector3.UP*.002,Vector3(.0043,.0055,.0025),phase,
   Color("#e3d5a2"),10,5,.10)

static func rams_head_lady_slipper(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var face := _ray(phase)
 var side := face.cross(Vector3.UP)
 var stem := Color("#667d51")
 var top := Vector3.UP*rng.randf_range(.177,.238)+face*.011
 var foot := Vector3.DOWN*.006
 var knee := top*.56-face*.014
 Forms.tube(surface,[foot,knee,top],[.00188,.00148,.00119],stem,8)
 for leaf in (4 if variant==1 else 3):
  var t := .30+.133*leaf
  var base := foot.lerp(knee,t/.56) if t<.56 else knee.lerp(top,inverse_lerp(.56,1.0,t))
  var ray := _ray(phase+leaf*2.71+rng.randf_range(-.18,.18))
  var length := rng.randf_range(.079,.103)*(1.0-.22*leaf/4.0)
  var tip := base+ray*length*.82+Vector3.UP*length*(.42+.045*leaf)
  var tone := Color("#58764b").lerp(Color("#6c895d"),rng.randf_range(.10,.67))
  _orchid_blade(surface,base,tip,ray.cross(Vector3.UP),length*.173,tone,true)

 var throat := top+face*.021-Vector3.UP*.008
 var curve := PackedVector3Array([top,
  top.lerp(throat,.23)+Vector3.UP*.0058,top.lerp(throat,.55)+Vector3.UP*.0069,
  top.lerp(throat,.80)+Vector3.UP*.0040,throat])
 Forms.tube(surface,curve,[.00121,.00117,.00110,.00101,.00086],stem,8)
 _orchid_blade(surface,top-Vector3.UP*.010,top+Vector3.UP*.029-face*.014,
  side,.0057,stem,true)
 if variant==2:
  _orchid_capsule(surface,throat,(Vector3.UP*.71+face).normalized(),side,.021,.00335,RAMS_HEAD_CAPSULE_UV)
  return

 var maroon := Color("#885445") if variant==0 else Color("#746244")
 _orchid_blade(surface,throat+Vector3.UP*.002,throat+face*.018+Vector3.UP*.005,
  side,.0049,maroon,false,RAMS_HEAD_SEPAL_UV,.26)
 for sign_x: float in [-1.0,1.0]:
  var ray := side*sign_x
  var sepal := throat-face*.008+ray*.007-Vector3.UP*.016
  var petal := throat+ray*.014+face*.003-Vector3.UP*.011
  _orchid_blade(surface,throat-face*.001,sepal,ray.cross(sepal-throat).normalized(),
   .00175,maroon.darkened(.07),false,RAMS_HEAD_SEPAL_UV,.35*sign_x)
  _orchid_blade(surface,throat,petal,Vector3.UP,.00096,Color("#776044"),
   false,RAMS_HEAD_PETAL_UV,1.32*sign_x)
 _rams_head_pouch(surface,throat,face,side,Color("#a42f67") if variant==0 else Color("#9a435d"))
 Forms.cluster(surface,throat+face*.003+Vector3.UP*.0009,Vector3(.00130,.0011,.00075),
  phase,Color("#b0a65c"),8,4,.09)

static func _orchid_blade(surface: SurfaceTool, base: Vector3, tip: Vector3, across: Vector3,
                         width: float, tone: Color, green: bool, floral_uv := SHOWY_SEPAL_UV,
                         twist := 0.0) -> void:
 const ROWS := 24
 const COLS := 12
 var direction := (tip-base).normalized()
 var normal := across.cross(direction).normalized()
 var prior := PackedVector3Array()
 for row in ROWS+1:
  var t := float(row)/ROWS
  var bell := pow(maxf(0.0,sin(PI*pow(t,.82 if green else 1.12))),.73)
  var spread := width*(.007+.993*bell)
  var center := base.lerp(tip,t)+normal*width*(.31*bell-.19*t*t)
  var rim := across.rotated(direction,twist*t)
  var band := PackedVector3Array()
  for col in COLS+1:
   var u := 2.0*col/COLS-1.0
   var pleat := (.071*cos(4.0*PI*u)-.16*u*u) if green else (.022*cos(3.0*PI*u)-.11*u*u)
   var margin := .041*pow(absf(u),4)*sin(15.0*t+2.2*u)
   band.append(center+rim*spread*(u+margin)+normal*spread*pleat)
  if row>0:
   var lower := float(row-1)/ROWS if green else floral_uv
   var upper := t if green else floral_uv
   for col in COLS:
    var left := float(col)/COLS
    var right := float(col+1)/COLS
    var pigment := tone.lightened((.056 if green else .016)*cos(col*PI*.67)+.047*t)
    if not green:
     var vein := pow(1.0-absf(2.0*(left+right)*.5-1.0),6.0)
     pigment = pigment.lerp(Color("#cbcfae"),.27*vein*(1.0-t))
    var a := Vector2(left,lower)
    var b := Vector2(left,upper)
    var c := Vector2(right,lower)
    var d := Vector2(right,upper)
    Forms.leaf_triangle(surface,prior[col],band[col],prior[col+1],a,b,c,pigment)
    Forms.leaf_triangle(surface,prior[col+1],band[col],band[col+1],c,b,d,pigment)
  prior = band
 surface.set_uv2(Vector2(-1.0,-1.0))

static func _showy_pouch(surface: SurfaceTool, throat: Vector3, face: Vector3, side: Vector3,
                         rose: Color) -> void:
 # The exterior turns into the rim and then descends into the open lip.
 const SIDES := 64
 const RIM := 8
 const RINGS := [Vector4(.0005,.001,-.044,.022),Vector4(.008,.011,-.042,.023),
  Vector4(.0135,.016,-.0375,.024),Vector4(.018,.019,-.030,.023),
  Vector4(.0195,.0205,-.022,.021),Vector4(.0191,.019,-.015,.019),
  Vector4(.0167,.0165,-.009,.017),Vector4(.0138,.0143,-.0059,.0155),
  Vector4(.0115,.012,-.0047,.015),Vector4(.0103,.0108,-.0064,.0151),
  Vector4(.0099,.0106,-.0105,.016),Vector4(.0096,.0104,-.018,.019),
  Vector4(.0072,.0082,-.026,.022),Vector4(.0042,.0046,-.032,.024),
  Vector4(.0007,.0009,-.035,.024)]
 var rings: Array[PackedVector3Array] = []
 var tones: Array[PackedColorArray] = []
 for row in RINGS.size():
  var part: Vector4 = RINGS[row]
  var ring := PackedVector3Array()
  var pigments := PackedColorArray()
  for col in SIDES:
   var angle := col*TAU/SIDES
   var front := sin(angle)
   var crease := 1.0+.019*cos(5.0*angle+.28*row)
   ring.append(throat+side*(part.x*cos(angle)*crease)+face*(part.w+part.y*front)
    +Vector3.UP*(part.z-.39*part.y*front))
   var stripe := .92+.064*cos(13.0*angle+.13*row)+.024*cos(19.0*angle)
   var blush := smoothstep(-.15,.94,front)*smoothstep(.13,.82,float(row)/RIM)*stripe
   var tint := ORCHID_WHITE.lerp(rose,clampf(blush,0.0,.93))
   if row>RIM:
    var spot := pow(.5+.5*cos(11.0*angle+.67*row),5.0)
    var inside := Color("#d8b9b8").lerp(rose.darkened(.32),.17+.35*spot)
    tint = tint.lerp(inside,smoothstep(RIM,RIM+2.0,row))
   pigments.append(tint)
  rings.append(ring)
  tones.append(pigments)
 _orchid_pouch_surface(surface,rings,tones,SHOWY_POUCH_UV)

static func _rams_head_pouch(surface: SurfaceTool, throat: Vector3, face: Vector3, side: Vector3,
                             wine: Color) -> void:
 const SIDES := 56
 const RIM := 7
 const SUBDIVISIONS := 3
 # Width, length, drop from the opening, and distance forward of the throat.
 const RINGS := [Vector4(.0006,.0006,-.0187,.0120),Vector4(.00165,.0016,-.0175,.0115),
  Vector4(.0027,.0025,-.0150,.0111),Vector4(.00385,.0038,-.0116,.0100),
  Vector4(.00520,.0051,-.0079,.0085),Vector4(.00570,.0056,-.0047,.0076),
  Vector4(.00535,.0051,-.0021,.0070),Vector4(.00445,.0043,-.00105,.0067),
  Vector4(.00360,.00345,-.00135,.0067),Vector4(.00334,.00320,-.00245,.0068),
  Vector4(.00305,.0030,-.0058,.0075),Vector4(.00218,.0021,-.0090,.0088),
  Vector4(.00056,.00058,-.0124,.0100)]
 var rings: Array[PackedVector3Array] = []
 var tones: Array[PackedColorArray] = []
 for layer in (RINGS.size()-1)*SUBDIVISIONS+1:
  var row := float(layer)/SUBDIVISIONS
  var lo := floori(row)
  var part: Vector4 = RINGS[lo].lerp(RINGS[mini(lo+1,RINGS.size()-1)],row-lo)
  var ring := PackedVector3Array()
  var pigments := PackedColorArray()
  for col in SIDES:
   var angle := col*TAU/SIDES
   var front := sin(angle)
   var crease := 1.0+.032*cos(4.0*angle+.40*row)
   ring.append(throat+side*(part.x*cos(angle)*crease)+face*(part.w+part.y*front)
    +Vector3.UP*(part.z-.49*part.y*front))
   var lengthwise := pow(.5+.5*cos(12.0*angle+.26*row+.62*sin(5.0*angle)),7.0)
   var crosswise := pow(.5+.5*cos(2.07*row+1.36*sin(9.0*angle+.30*row)),5.0)
   var network := maxf(lengthwise,.86*crosswise)
   var pigment := lerpf(.91,.063,smoothstep(1.0,RIM,row))
   pigment += .53*network*(1.0-smoothstep(5.5,RIM+1.0,row))
   var tint := ORCHID_WHITE.lerp(wine,clampf(pigment,0.0,.97))
   if row<=1:
    tint = tint.lerp(Color("#816647"),.32)
   elif row>RIM:
    tint = tint.lerp(Color("#bda3a2").lerp(wine,.32*network),smoothstep(RIM,RIM+2.0,row))
   pigments.append(tint)
  rings.append(ring)
  tones.append(pigments)
 _orchid_pouch_surface(surface,rings,tones,RAMS_HEAD_POUCH_UV)

 # Short pale hairs fringe the rolled mouth and lean over the opening.
 for col in SIDES:
  var angle := col*TAU/SIDES
  var inward := (side*cos(angle)+face*sin(angle))*-.00045
  var foot := rings[RIM*SUBDIVISIONS][col]
  var rise := .00062+.00027*sin(7.0*angle)
  var tip := foot+inward+Vector3.UP*rise
  Forms.tube(surface,[foot,foot.lerp(tip,.55)+Vector3.UP*.00017,tip],
   [.000085,.00006,.000018],ORCHID_WHITE,4)

static func _orchid_pouch_surface(surface: SurfaceTool, rings: Array[PackedVector3Array],
                                  tones: Array[PackedColorArray], tag: float) -> void:
 var sides := rings[0].size()
 for row in range(1,rings.size()):
  for col in sides:
   var next := (col+1)%sides
   for sample: Vector2i in [Vector2i(row-1,col),Vector2i(row,col),Vector2i(row,next),
    Vector2i(row-1,col),Vector2i(row,next),Vector2i(row-1,next)]:
    surface.set_uv2(Vector2(float(sample.y)/sides,tag))
    surface.set_color(tones[sample.x][sample.y])
    surface.add_vertex(rings[sample.x][sample.y])
 surface.set_uv2(Vector2(-1.0,-1.0))

static func _orchid_capsule(surface: SurfaceTool, base: Vector3, axis: Vector3, side: Vector3,
                            length := .044, width := .0069, tag := SHOWY_CAPSULE_UV) -> void:
 const SIDES := 36
 const ROWS := 14
 var prior := PackedVector3Array()
 for row in ROWS+1:
  var t := float(row)/ROWS
  var center := base+axis*length*t
  var radius := width*(.066+.934*pow(maxf(0.0,sin(PI*pow(t,.76))),.70))
  var band := PackedVector3Array()
  for col in SIDES:
   var angle := col*TAU/SIDES
   var rib := pow(.5+.5*cos(6.0*angle),2.25)
   band.append(center+side.rotated(axis,angle)*radius*(.88+.21*rib))
  if row>0:
   surface.set_uv2(Vector2(.5,tag))
   for col in SIDES:
    var next := (col+1)%SIDES
    var crease := pow(.5+.5*cos((col+.5)*TAU/6.0),3.5)
    var tint := Color("#778a48").lerp(Color("#b2aa63"),.20+.22*t+.37*crease)
    tint = tint.lerp(Color("#816953"),.58*smoothstep(.83,1.0,t))
    Forms.triangle(surface,prior[col],band[col],prior[next],tint)
    Forms.triangle(surface,prior[next],band[col],band[next],tint)
  prior = band
 surface.set_uv2(Vector2(-1.0,-1.0))

static func _pleated_leaf(surface: SurfaceTool, base: Vector3, tip: Vector3, across: Vector3,
                          width: float, tone: Color) -> void:
 var path := PackedVector3Array()
 var widths := PackedFloat32Array()
 for row in 8:
  var t := row/7.0
  var arc := maxf(0.0,sin(t*PI))
  path.append(base.lerp(tip,t)+Vector3.UP*.006*arc)
  widths.append(pow(arc,1.27)*(1.08-.16*t)+.004)
 for row in 7:
  var previous := path[row]
  var next := path[row+1]
  for ridge in 6:
   var f := (ridge-3.0)/3.0
   var g := (ridge-2.0)/3.0
   var fold := Vector3.UP*.0023*(1.0 if ridge%2==0 else -.62)
   var a := previous+(across*width*f+fold)*float(widths[row])
   var b := previous+(across*width*g-fold)*float(widths[row])
   var c := next+(across*width*f+fold)*float(widths[row+1])
   var d := next+(across*width*g-fold)*float(widths[row+1])
   var color := tone.lightened(.055) if ridge%2==0 else tone.darkened(.075)
   Forms.triangle(surface,a,c,d,color)
   Forms.triangle(surface,a,d,b,color)

static func _twisted_part(surface: SurfaceTool, base: Vector3, tip: Vector3, across: Vector3,
                          width: float, twist: float) -> void:
 var direction := (tip-base).normalized()
 var tint := ORCHID_TWIST
 var normal := across.cross(direction).normalized()
 var prior_left := base
 var prior_right := base
 for row in range(1,8):
  var t := row/7.0
  var center := base.lerp(tip,t)+normal*sin(t*PI)*width*.45
  var edge := across.rotated(direction,twist*t)*width*pow(maxf(0.0,sin(t*PI)),.68)
  var left := center-edge
  var right := center+edge
  Forms.triangle(surface,prior_left,left,right,tint)
  Forms.triangle(surface,prior_left,right,prior_right,tint.darkened(.09))
  if row in [2,4,5]:
   var mark := center+normal*.0002
   Forms.triangle(surface,mark-edge*.45,mark-edge*.26+direction*.002,
    mark-edge*.13-direction*.001,Color("#795650"))
  prior_left = left
  prior_right = right

static func _pod(surface: SurfaceTool, base: Vector3, tip: Vector3, width: float,
                 tone: Color, sides: int) -> void:
 Forms.tube(surface,[base,base.lerp(tip,.24),base.lerp(tip,.62),tip],
  [width*.23,width,width*.84,.00035],tone,sides,.82,.02)

static func _ray(angle: float) -> Vector3:
 return Vector3(cos(angle),0.0,sin(angle))

static func parnassia(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var height := rng.randf_range(.242,.343)
 var lean := _ray(phase)*rng.randf_range(.022,.050)
 var stem := Color("#758453")
 for leaf in 5+variant:
  var ray := _ray(phase+leaf*2.399963)
  var base := ray*rng.randf_range(.032,.061)+Vector3.UP*rng.randf_range(.017,.034)
  var length := rng.randf_range(.030,.048)
  Forms.tube(surface,[-Vector3.UP*.004,base*.46-Vector3.UP*.006,base],
   [.0016,.00122,.00093],stem,5)
  var tip := base+ray*length+Vector3.UP*rng.randf_range(-.004,.017)
  var green := Color("#5d7751").lerp(Color("#6d8970"),rng.randf())
  _parnassia_blade(surface,base,tip,length*.39,green)
 var foot := Vector3.DOWN*.005
 var clasp := Vector3.UP*height*.35+lean*.22
 var head := Vector3.UP*height+lean
 Forms.tube(surface,[foot,clasp,clasp.lerp(head,.46)-lean*.13,head],
  [.0019,.00146,.00112,.00087],stem,6)
 var clasp_tip := clasp+_ray(phase+1.9)*.014+Vector3.UP*.023
 _parnassia_blade(surface,clasp,clasp_tip,.008,Color("#687c59"))
 var axis := (Vector3.UP+lean.normalized()*(.25+.11*variant)).normalized()
 _parnassia_head(surface,head,axis,phase,variant)

static func _parnassia_blade(surface: SurfaceTool, base: Vector3, tip: Vector3, width: float, tint: Color) -> void:
 var outward := base.direction_to(tip)
 var side := outward.cross(Vector3.UP).normalized()
 var normal := side.cross(outward)
 var last := PackedVector3Array()
 for row in 10:
  var t := row/9.0
  var swell := pow(maxf(0.0,sin(PI*t)),.60)*(1.21-.35*t)
  var rib := base.lerp(tip,t)+normal*(.15*width*sin(PI*t))
  var rim := side*(width*swell)
  var edge := rib-normal*(width*.17*swell)-outward*(width*.31*swell*(1.0-t))
  var points := PackedVector3Array([edge-rim,rib,edge+rim])
  if row>0:
   var previous := float(row-1)/9.0
   var rib_uv := Vector2(.5,t)
   var last_uv := Vector2(.5,previous)
   Forms.leaf_triangle(surface,last[0],last[1],points[0],Vector2(0,previous),last_uv,Vector2(0,t),tint)
   Forms.leaf_triangle(surface,last[1],points[1],points[0],last_uv,rib_uv,Vector2(0,t),tint)
   Forms.leaf_triangle(surface,last[1],last[2],points[1],last_uv,Vector2(1,previous),rib_uv,tint.darkened(.045))
   Forms.leaf_triangle(surface,last[2],points[2],points[1],Vector2(1,previous),Vector2(1,t),rib_uv,tint.darkened(.045))
  last = points

static func _parnassia_head(surface: SurfaceTool, base: Vector3, axis: Vector3,
 phase: float, variant: int) -> void:
 var side := axis.cross(Vector3.FORWARD).normalized()
 var ripe := variant==2
 var center := base+axis*.001
 var ovary := Color("#8fa759")
 for segment in 5:
  var direction := side.rotated(axis,phase+segment*TAU/5.0)
  var sepal := base+direction*.0043-axis*(.0027 if ripe else .0009)
  Forms.leaflet(surface,base,sepal,direction.cross(axis),.00098,.00042,ovary.darkened(.18))
  if not ripe:
   _parnassia_petal(surface,center+direction*.0006,direction,axis,.0118+.00058*sin(phase+segment*2.3))
   var fertile := direction.rotated(axis,PI/5.0)
   var joint := center+fertile*.0024+axis*.0027
   var anther := center+fertile*(.0059 if variant==0 else .0050)+axis*.0041
   Forms.tube(surface,[center,joint,anther],[.00039,.00032,.00024],Color("#e5e5c4"),4)
   Forms.cluster(surface,anther,Vector3(.00066,.00063,.00098),phase,Color("#af9068"),6,4)
  for branch: float in [-1.0,0.0,1.0]:
   var prong := direction.rotated(axis,branch*.205)
   var fork := center+direction*.0018+axis*.0016
   var drop := center+prong*.0047+axis*(.0033-.0005*absf(branch))
   Forms.tube(surface,[center,fork,drop],[.00022,.00016,.00012],Color("#efebc9"),4)
   Forms.cluster(surface,drop,Vector3.ONE*(.00033 if ripe else .00043),phase,
    Color("#d3bb61" if ripe else "#dfc44d"),5,3)
 var tip := center+axis*(.0101 if ripe else .0046)
 surface.set_uv2(Vector2(.5,PARNASSIA_CAPSULE_UV if ripe else -1.0))
 _pod(surface,center,tip,.00345 if ripe else .0022,ovary,8)
 surface.set_uv2(Vector2(-1,-1))
 Forms.cluster(surface,tip,Vector3(.00086,.00047,.00084),phase,ovary.lightened(.25),7,3)

static func _parnassia_petal(surface: SurfaceTool, root: Vector3, ray: Vector3, axis: Vector3, length: float) -> void:
 var axes := Basis(ray.cross(axis),axis,ray)
 var petal_uv := Vector2(.5,PARNASSIA_PETAL_UV)
 var white := Color("#f5f3e4")
 # Closely spaced rings at the tip follow the rounded petal margin.
 var rows := [0.0,.10,.22,.34,.47,.59,.70,.80,.88,.94,.98,1.0]
 for row in rows.size()-1:
  var a: float = rows[row]
  var b: float = rows[row+1]
  for lane in 6:
   var left := lane/3.0-1.0
   var right := (lane+1)/3.0-1.0
   var p00 := root+axes*_parnassia_petal_point(a,left,length)
   var p01 := root+axes*_parnassia_petal_point(a,right,length)
   var p10 := root+axes*_parnassia_petal_point(b,left,length)
   var p11 := root+axes*_parnassia_petal_point(b,right,length)
   var tone := white.lerp(Color("#d1daaf"),.33*(1.0-a)*(1.0-a))
   Forms.leaf_triangle(surface,p00,p10,p01,petal_uv,petal_uv,petal_uv,tone)
   Forms.leaf_triangle(surface,p01,p10,p11,petal_uv,petal_uv,petal_uv,tone)
 for vein in 7:
  var center := float(vein-3)*.24
  for row in range(1,rows.size()-1):
   var a: float = rows[row]
   var b: float = rows[row+1]
   var width := .021*(1.0-.42*a)
   var p00 := root+axes*_parnassia_petal_point(a,center-width,length)+axis*.00012
   var p01 := root+axes*_parnassia_petal_point(a,center+width,length)+axis*.00012
   var p10 := root+axes*_parnassia_petal_point(b,center-width,length)+axis*.00012
   var p11 := root+axes*_parnassia_petal_point(b,center+width,length)+axis*.00012
   var tone := Color("#8b9b65").lerp(white,smoothstep(.64,1.0,a)*.54)
   Forms.leaf_triangle(surface,p00,p10,p01,petal_uv,petal_uv,petal_uv,tone)
   Forms.leaf_triangle(surface,p01,p10,p11,petal_uv,petal_uv,petal_uv,tone)

static func _parnassia_petal_point(t: float, u: float, length: float) -> Vector3:
 var spread := pow(maxf(0.0,sin(PI*t)),.50)*(1.0+.24*t)
 var edge := u*u
 var curl := .16*t*t+.052*t*sin(t*4.3)-.044*edge*t
 return Vector3(u*length*.38*spread,length*curl,length*(t-.067*t*edge*spread))
