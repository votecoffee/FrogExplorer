extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")

const BUR_BRACT_UV := -2.65
const BUR_MALE_BUD_UV := -2.66
const BUR_ANTHER_UV := -2.67
const BUR_OVARY_UV := -2.68
const BUR_STIGMA_UV := -2.69
const BUR_DRUPE_UV := -2.70
const BUR_BEAK_UV := -2.71
const BUR_SPENT_UV := -2.72

static func sedge(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 var phase := rng.randf_range(0,TAU)
 var peat := Color("#4d4131")
 Forms.cluster(surface,Vector3.UP*.038,Vector3(.128,.092,.119),phase,peat,12,6)
 Forms.plant_roots(surface,Vector3.DOWN*.019,.057,.173,9,27,Color("#63533c"))
 for blade in 16:
  var heading := _radial(phase+blade*2.399963)
  var base := heading*rng.randf_range(.022,.060)+Vector3.UP*rng.randf_range(.046,.095)
  var shape := Vector4(rng.randf_range(.040,.092),rng.randf_range(.096,.187),.0031,2.54)
  _strap(surface,base,heading,shape,Color("#90734e").lightened(.15*cos(blade*3.6)),.29)
  # Split basal sheaths fray into fine strips above the packed old leaves.
  for shred in 3:
   var foot := base+heading*.025+Vector3.UP*(.015+.012*shred)
   var tip := foot+heading*rng.randf_range(.031,.068)-Vector3.UP*rng.randf_range(.021,.048)
   Forms.triangle(surface,foot-heading.cross(Vector3.UP)*.0012,foot+heading.cross(Vector3.UP)*.0012,
    tip,Color("#a58a60").darkened(.135*rng.randf()))
 for blade in 26:
  var heading := _radial(phase+blade*2.399963+.35)
  var height := rng.randf_range(.268,.457)
  var reach := rng.randf_range(.141,.340)
  var tip_angle := rng.randf_range(1.99,2.70) if blade>8 else rng.randf_range(1.45,1.93)
  var base := heading*rng.randf_range(.015,.053)+Vector3.UP*rng.randf_range(.073,.097)
  var tone := Color("#4c7236").lerp(Color("#74854c"),rng.randf_range(.031,.60))
  _strap(surface,base,heading,Vector4(height,reach,rng.randf_range(.0022,.0037),tip_angle),tone,.65)
 for culm in 3:
  var heading := _radial(phase+culm*2.399963+.31)
  var base := heading*.038+Vector3.UP*.086
  var top := heading*rng.randf_range(.080,.157)+Vector3.UP*rng.randf_range(.56,.73)
  var halfway := base.lerp(top,.55)-heading*.024
  var green := Color("#698044")
  Forms.tube(surface,[base,halfway,top],[.003,.0023,.0013],green,3,1.0,0.0)
  var axis := (top-halfway).normalized()
  var male_length := rng.randf_range(.039,.059)
  _sedge_spike(surface,top-axis*male_length,top,.0028,phase+culm,false,false)
  for rank in 2+culm%2:
   var joint := top.lerp(halfway,.27+rank*.22)
   var side := heading.rotated(Vector3.UP,1.23+rank*2.21)
   var foot := joint+side*(.006+.005*rank)+axis*.006
   var end := foot+axis*rng.randf_range(.039,.063)+side*(.004+.013*rank)
   Forms.tube(surface,[joint,foot],[.00122,.00083],green,4)
   _sedge_spike(surface,foot,end,.0048+rank*.00025,phase+rank,true,culm==0)
   if rank==1:
    _strap(surface,joint,side,Vector4(.105,.048,.0019,1.36),green,.55)

static func _sedge_spike(surface: SurfaceTool, base: Vector3, tip: Vector3, radius: float,
                         phase: float, female: bool, blooming: bool) -> void:
 var axis := (tip-base).normalized()
 var side := axis.cross(Vector3.RIGHT).normalized()
 var across := axis.cross(side)
 var core := Color("#6e7240") if female else Color("#674e34")
 Forms.tube(surface,[base,base.lerp(tip,.19),base.lerp(tip,.76),tip],
  [radius*.26,radius*.56,radius*.58,radius*.08],core.darkened(.21),6)
 var florets := 52 if female else 33
 for floret in florets:
  var t := (floret+.56)/florets
  var angle := floret*2.399963+phase
  var outward := side*cos(angle)+across*sin(angle)
  var width := radius*pow(sin(PI*t),.31)
  var center := base.lerp(tip,t)+outward*width*.74
  var edge := axis.cross(outward)*width*.34
  var ridge := center+axis*.0016+outward*width*.27
  var end := center+axis*(.0042 if female else .0032)+outward*width*.25
  var tone := core.lightened(.16*sin(floret*3.9+phase))
  Forms.triangle(surface,center,center+edge+axis*.0018,ridge,tone)
  Forms.triangle(surface,center,ridge,center-edge+axis*.0018,tone.lightened(.12))
  Forms.triangle(surface,ridge,center+edge+axis*.0018,end,tone.lightened(.091))
  Forms.triangle(surface,ridge,end,center-edge+axis*.0018,tone.darkened(.25))
  if blooming:
   for sign: float in [-1.0,1.0]:
    var fork := end+outward*.0013+axis*.0005
    var branch := fork+outward*.0016+edge*sign*1.19
    var white := Color("#e7deb4")
    Forms.triangle(surface,end-edge*.19,end+edge*.19,fork,white)
    Forms.triangle(surface,fork-edge*.17,fork+edge*.16,branch,white)

static func crawe_sedge(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var green := Color("#718450")
 # Creeping rhizomes leave small, offset fans rather than a mound of old foliage.
 for index in 9+variant:
  var heading := _radial(phase+index*2.399963)
  var offset := heading*.023 if index%3==0 else Vector3.ZERO
  var height := rng.randf_range(.081,.183)
  var reach := rng.randf_range(.031,.112)
  _strap(surface,offset,heading,Vector4(height,reach,rng.randf_range(.0008,.00168),
   rng.randf_range(1.30,1.96)),green.lightened(rng.randf_range(-.13,.11)),.46)
 for culm in 2:
  var heading := _radial(phase+culm*2.399963)
  var base := heading*.018
  var top := heading*rng.randf_range(.025,.066)+Vector3.UP*rng.randf_range(.143,.287)
  var middle := base.lerp(top,.46)-heading*.009
  Forms.tube(surface,[base,middle,top],[.00126,.00088,.00060],green,3,1.0,0.0)
  var axis := (top-middle).normalized()
  _crawe_spike(surface,top-axis*.018,top,.00165,Color("#aa9464"),phase)
  for rank in 2+culm%2:
   var joint := base.lerp(top,.24+rank*.218)
   var side := heading.rotated(Vector3.UP,rank*2.21+.9)
   var peduncle := lerpf(.048,.010,rank*.45)
   var foot := joint+axis*peduncle+side*peduncle*.58
   Forms.tube(surface,[joint,foot],[.00073,.00046],green,4)
   var end := foot+axis*(.018+.003*rank)+side*.0034
   var fruit := Color("#82904f").lerp(Color("#9d8352"),variant*.37)
   _crawe_spike(surface,foot,end,.0026+.00020*rank,fruit,phase+rank)
   if rank==0:
    _strap(surface,joint,side,Vector4(.080,.035,.0015,1.5),green,.45)

static func _crawe_spike(surface: SurfaceTool, base: Vector3, tip: Vector3, width: float, tone: Color, phase: float) -> void:
 var axis := (tip-base).normalized()
 var side := axis.cross(Vector3.RIGHT).normalized()
 var across := axis.cross(side)
 Forms.tube(surface,[base,base.lerp(tip,.22),base.lerp(tip,.79),tip],
  [width*.23,width*.55,width*.52,width*.07],tone.darkened(.15),6)
 for index in 18:
  var t := (index+.55)/18
  var angle := phase+index*2.399963
  var outward := side*cos(angle)+across*sin(angle)
  var mid := base.lerp(tip,t)+outward*width*.57
  var rim := axis.cross(outward)*width*.39
  var ridge := mid+outward*width*.40+axis*.0011
  var beak := mid+outward*width*.28+axis*.0030
  var shade := tone.lightened(.11*sin(index*3.2))
  Forms.triangle(surface,mid-rim,mid+rim,ridge,shade)
  Forms.triangle(surface,mid+rim,beak,ridge,shade.lightened(.07))
  Forms.triangle(surface,ridge,beak,mid-rim,shade.darkened(.10))

static func cattail(surface: SurfaceTool, rng: RandomNumberGenerator) -> PackedVector3Array:
 var grips := PackedVector3Array()
 var phase := rng.randf_range(0,TAU)
 var stem_tone := Color("#687b4a")
 Forms.plant_roots(surface,Vector3.DOWN*.018,.043,.237,7,31,Color("#6a5638"))
 for stalk in 3:
  var heading := _radial(phase+stalk*2.399963)
  var root := heading*rng.randf_range(.081,.134)-Vector3.UP*.029
  var base := root+heading*rng.randf_range(.047,.111)+Vector3.UP*rng.randf_range(.94,1.37)
  var length := rng.randf_range(.155,.238)
  var radius := rng.randf_range(.013,.019)
  var axis := (Vector3.UP+heading*.113).normalized()
  var junction := base+axis*length
  var upper_length := rng.randf_range(.108,.149)
  var tip := junction+axis*upper_length
  var stem_mid := root.lerp(base,.56)-heading*.027
  grips.append(base.lerp(stem_mid,.06))
  grips.append(base.lerp(stem_mid,.59))
  Forms.tube(surface,[root,stem_mid,base,junction,tip],
   [.0073,.0059,.004,.0023,.00125],stem_tone,7)
  var felt := Color("#673b24") if stalk==1 else Color("#58311f")
  _cattail_spike(surface,base,axis,Vector2(length,radius),felt,phase+stalk)
  if stalk==1:
   # In broadleaf cattail the pollen spike meets the seed-bearing spike.
   _cattail_spike(surface,junction,axis,Vector2(upper_length,radius*.61),Color("#b3a06c"),phase+1.33)
  else:
   _cattail_spike(surface,junction,axis,Vector2(upper_length*.54,.0039),Color("#837352"),phase+stalk)
  if stalk==2:
   _cattail_floss(surface,base+axis*length*.31,axis,radius,phase,rng)
  for leaf in 6:
   var facing := heading.rotated(Vector3.UP,float(leaf%2*2-1)*(.34+.28*leaf))
   var height := (base.y+rng.randf_range(-.23,.25))*lerpf(1.0,.58,leaf/5.0)
   var reach := rng.randf_range(.137,.470)*(1.0+.15*leaf)
   var width := rng.randf_range(.0073,.0121)
   var leaf_tone := Color("#587545").lerp(Color("#84904b"),rng.randf_range(.10,.68))
   var sweep := rng.randf_range(1.49,2.10) if leaf<3 else rng.randf_range(2.01,2.61)
   _strap(surface,root+facing*.010+Vector3.UP*.023,facing,Vector4(height,reach,width,sweep),leaf_tone,.11)
 return grips

static func _cattail_spike(surface: SurfaceTool, base: Vector3, axis: Vector3, size: Vector2,
                           tone: Color, phase: float) -> void:
 var rings: Array[PackedVector3Array] = []
 var heights := PackedFloat32Array()
 var segments := 26 if size.y>=.006 else 12
 var across := axis.cross(Vector3.RIGHT).normalized()
 var normal := axis.cross(across)
 for row in 13:
  var t := (1.0-cos(PI*row/12.0))*.5
  heights.append(-7.0-t)
  var center := base+axis*size.x*t
  var profile := maxf(.14,pow(sin(PI*t),.176))*(1.06-.115*t)
  var ring := PackedVector3Array()
  for slot in segments:
   var angle := slot*TAU/segments
   var direction := across*cos(angle)+normal*sin(angle)
   var rough := 1.0+.013*sin(row*1.69+slot*1.72+phase)
   ring.append(center+direction*size.y*profile*rough)
  rings.append(ring)
 for row in 12:
  for slot in segments:
   var next := (slot+1)%segments
   var a := Vector2(float(slot)/segments,heights[row])
   var b := Vector2(float(slot+1)/segments,heights[row])
   var c := Vector2(a.x,heights[row+1])
   var d := Vector2(b.x,heights[row+1])
   Forms.leaf_triangle(surface,rings[row][slot],rings[row+1][slot],rings[row][next],a,c,b,tone)
   Forms.leaf_triangle(surface,rings[row][next],rings[row+1][slot],rings[row+1][next],b,c,d,tone)

static func _cattail_floss(surface: SurfaceTool, split: Vector3, axis: Vector3, radius: float,
                           phase: float, rng: RandomNumberGenerator) -> void:
 var across := axis.cross(Vector3.RIGHT).normalized()
 var side := axis.cross(across)
 for fiber in 215:
  var angle := phase+rng.randf_range(-1.29,1.29)
  var outward := across*cos(angle)+side*sin(angle)
  var width := outward.cross(axis)*rng.randf_range(.00023,.00068)
  var offset := clampf(rng.randfn(0.0,.012),-.032,.036)
  var base := split+axis*offset+outward*radius*.77
  var lift := rng.randf_range(.009,.032)*(1.0-absf(offset)*12.0)
  var lean := axis*rng.randf_range(-.021,.014)+width*rng.randf_range(-4.0,4.0)
  var middle := base+outward*lift*.74+lean*.21
  var bend := base+outward*lift+lean*.62
  var tip := base+outward*lift*.97+lean
  var straw := Color("#b9a58a").lerp(Color("#e9dec7"),rng.randf_range(.10,.91))
  Forms.triangle(surface,base,middle-width,middle+width,straw.darkened(.12))
  Forms.triangle(surface,middle-width,bend-width*.58,middle+width,straw)
  Forms.triangle(surface,bend-width*.58,bend+width*.58,middle+width,straw)
  Forms.triangle(surface,bend-width*.58,tip,bend+width*.58,straw.lightened(.08))

static func bur_reed(surface: SurfaceTool, rng: RandomNumberGenerator, stage: int) -> PackedVector3Array:
 var phase := rng.randf_range(0.0,TAU)
 var axis := _radial(phase)
 var across := axis.cross(Vector3.UP)
 var base := Vector3.DOWN*.016
 var stem := Color("#678248")
 Forms.plant_roots(surface,base,.030,.184,7,114,Color("#645739"))
 Forms.tube(surface,[base-axis*.069,base-across*.008,base+axis*.056],
  [.0050,.0063,.0054],Color("#78704c"),6,.89,.06)
 # The leaves alternate in two ranks and open into a fan from their sheaths.
 for blade in 11:
  var direction := axis * (1.0 if blade%2==0 else -1.0)
  direction = direction.rotated(Vector3.UP,rng.randf_range(-.23,.23))
  var outside := blade<6
  var rise := rng.randf_range(.57,.91) if outside else rng.randf_range(.59,1.02)
  var reach := rng.randf_range(.14,.29) if outside else rng.randf_range(.041,.15)
  var bend := rng.randf_range(1.66,2.15) if outside else rng.randf_range(1.22,1.63)
  var origin := base+direction*(.014+.0039*blade)+across*.013*sin(blade*1.71)
  var green := Color("#456e37").lerp(Color("#7f954f"),rng.randf_range(.10,.68))
  _bur_blade(surface,origin,direction,Vector4(rise,reach,rng.randf_range(.0061,.0118),bend),green)
 var foot := base+across*.033
 var knee := foot+axis*.035+Vector3.UP*.51
 var top := foot+axis*.111+Vector3.UP*rng.randf_range(.95,1.14)
 var lower := knee.lerp(top,.18)+across*.012
 var upper := knee.lerp(top,.49)-across*.013
 var crest := knee.lerp(top,.77)+across*.008
 Forms.tube(surface,[foot,foot.lerp(knee,.46)-axis*.018,knee,lower,upper,crest,top],
  [.0061,.0053,.0047,.0040,.00325,.00235,.00118],stem,7,.96,.055)
 var grips := PackedVector3Array([knee.lerp(lower,.64),upper.lerp(crest,.49)])
 var fruit_color := rng.randf_range(.48,.81)
 for branch in 3:
  var joint := [lower,upper,crest][branch] as Vector3
  var out := axis.rotated(Vector3.UP,(-1.0 if branch==1 else 1.0)*(1.06+.17*branch))
  var elbow := joint+out*(.075-.016*branch)+Vector3.UP*(.019+.010*branch)
  var tip := elbow+out*(.071-.012*branch)+Vector3.UP*(.113-.018*branch)
  Forms.tube(surface,[joint,elbow,tip],[.00318,.00227,.00110],stem,6,.95,.048)
  _bur_bract(surface,joint,-out,.136-.022*branch,stem)
  var female := elbow+out*.012+Vector3.UP*.010
  if branch==0:
   # The lowest female head has a short stalk of its own.
   female += out.cross(Vector3.UP)*.027
   Forms.tube(surface,[elbow,female],[.00210,.00147],stem,5)
  var radius := rng.randf_range(.0096,.0119)*(1.0-.081*branch)
  _bur_female_head(surface,female,radius,phase+branch,stage,clampf(fruit_color+.19-.23*branch,.09,1.0))
  var heads := 4 if branch==0 else 3
  for male in heads:
   var t := .25+.24*male
   var at := elbow.lerp(tip,t)
   var male_stage := 0 if stage==1 and male==heads-1 else stage
   _bur_male_head(surface,at,lerpf(.0057,.0038,t),phase+branch*1.1+male,male_stage)
 for male in 5:
  var t := (male+.8)/5.0
  var at := upper.lerp(crest,t/.44) if t<.44 else crest.lerp(top,(t-.44)/.56)
  var male_stage := stage
  if stage==1 and male in [0,4]:
   male_stage = 2 if male==0 else 0
  _bur_male_head(surface,at,lerpf(.0055,.0037,t),phase+male*1.3,male_stage)
 return grips

static func _bur_blade(surface: SurfaceTool, root: Vector3, heading: Vector3, shape: Vector4, tint: Color) -> void:
 var across := heading.cross(Vector3.UP)
 var previous := PackedVector3Array()
 const ROWS := 20
 const PROFILE := [0.0,.5,1.0,.73,.5,.27]
 for row in ROWS+1:
  var t := float(row)/ROWS
  var sweep := shape.w*t
  var center := root+heading*shape.y*t*t+Vector3.UP*shape.x*sin(sweep)
  center += across*.021*sin(t*4.6+shape.w)*t*t
  var tangent := (heading*(.016+shape.y*2.0*t)+Vector3.UP*shape.x*cos(sweep)*shape.w).normalized()
  var side := across.rotated(tangent,.31*t*t*sin(shape.w*3.86))
  var normal := tangent.cross(side)
  var broad := shape.z*(.77+.23*smoothstep(.04,.19,t))*maxf(.018,1.0-pow(t,5.3))
  var keel := broad*(.69*(1.0-smoothstep(.28,.98,t))+.045)
  var band := PackedVector3Array([center-side*broad,center+normal*broad*.11,center+side*broad,
   center+side*broad*.43-normal*keel*.52,center-normal*keel,center-side*broad*.43-normal*keel*.52])
  if row>0:
   var earlier := float(row-1)/ROWS
   for face in band.size():
    var next := (face+1)%band.size()
    var a := float(PROFILE[face])
    var b := float(PROFILE[next])
    var color := tint.lerp(Color("#a7a578"),.39*(1.0-smoothstep(.034,.16,t)))
    if face>=2:
     color = color.lerp(Color("#829363"),.24)
    Forms.leaf_triangle(surface,previous[face],band[face],previous[next],
     Vector2(a,earlier),Vector2(a,t),Vector2(b,earlier),color)
    Forms.leaf_triangle(surface,previous[next],band[face],band[next],
     Vector2(b,earlier),Vector2(a,t),Vector2(b,t),color)
  previous = band

static func _bur_bract(surface: SurfaceTool, joint: Vector3, heading: Vector3, length: float, tint: Color) -> void:
 var side := heading.cross(Vector3.UP)
 var elbow := joint+(heading*.40+Vector3.UP*.52)*length
 var tip := joint+(heading*.59+Vector3.UP*.79)*length
 var ridge := elbow+heading*.0018
 surface.set_uv2(Vector2(.50,BUR_BRACT_UV))
 Forms.triangle(surface,joint,elbow-side*.0042,ridge,tint.darkened(.075))
 Forms.triangle(surface,joint,ridge,elbow+side*.0042,tint)
 Forms.triangle(surface,elbow-side*.0042,tip,ridge,tint.darkened(.035))
 Forms.triangle(surface,ridge,tip,elbow+side*.0042,tint.lightened(.06))
 surface.set_uv2(Vector2(-1,-1))

static func _bur_female_head(surface: SurfaceTool, center: Vector3, radius: float, phase: float,
                             stage: int, ripeness: float) -> void:
 var count := 38 if stage==2 else 41
 var size := radius*(1.40 if stage==2 else 1.0)
 var heart := Color("#576c3c").lerp(Color("#7b5b3c"),ripeness if stage==2 else 0.0)
 Forms.cluster(surface,center,Vector3.ONE*size*.70,phase,heart,10,6,.13)
 for flower in count:
  var y := 1.0-(flower+.5)*2.0/count
  var ring := sqrt(1.0-y*y)
  var angle := flower*2.399963+phase
  var normal := Vector3(cos(angle)*ring,y,sin(angle)*ring)
  var foot := center+normal*size*.59
  if stage==2:
   _bur_drupe(surface,foot,normal,size,ripeness,angle)
  else:
   _bur_pistil(surface,foot,normal,size,angle,stage==1,flower%8!=0)

static func _bur_pistil(surface: SurfaceTool, foot: Vector3, axis: Vector3, size: float, phase: float,
                        open: bool, paired: bool) -> void:
 var cross := axis.cross(Vector3.UP).normalized()
 var shoulder := foot+axis*size*.32
 var mouth := foot+axis*size*.44
 var tide := Color("#496538").lerp(Color("#819b54"),.31+.34*sin(phase*1.7))
 surface.set_uv2(Vector2(.5,BUR_OVARY_UV))
 Forms.tube(surface,[foot,shoulder,mouth],[size*.117,size*.194,size*.101],tide,5,.84,.048)
 var neck := mouth+axis*(.00128 if open else .00103)
 Forms.tube(surface,[mouth,neck],[.00043,.00026],tide.lightened(.16),4)
 if open:
  surface.set_uv2(Vector2(.5,BUR_STIGMA_UV))
  var stalk_color := Color("#cac6a5").lerp(Color("#e7dbc1"),.40+.27*sin(phase))
  for fork in (2 if paired else 1):
   var side := cross*(1.0 if fork==0 else -1.0)
   var rise := neck+axis*.00102+side*.00040
   var bend := neck+axis*.00201+side*.00116
   var tip := neck+axis*(.00238+.00049*sin(phase))+side*.00192
   Forms.tube(surface,[neck,rise,bend,tip],[.00022,.00032,.00029,.00011],stalk_color,4,.68,.025)
 surface.set_uv2(Vector2(-1,-1))

static func _bur_drupe(surface: SurfaceTool, foot: Vector3, axis: Vector3, size: float,
                       ripeness: float, phase: float) -> void:
 # The widest shoulder faces out. A short, straight beak rises from its flat cap.
 var length := size*(.46+.032*sin(phase))
 var shoulder := foot+axis*length*.78
 var cap := foot+axis*length
 var beak := cap+axis*(.00260+.0006*cos(phase))
 var cross := axis.cross(Vector3.UP).normalized()
 var shade := clampf(ripeness+.15*sin(phase*1.7),0.0,1.0)
 var skin := Color("#6d8a47").lerp(Color("#ad8764"),shade)
 surface.set_uv2(Vector2(.5,BUR_DRUPE_UV))
 Forms.tube(surface,[foot,foot.lerp(shoulder,.41),shoulder,cap,cap+axis*.00029],
  [size*.071,size*.175,size*.281,size*.204,size*.071],skin,5,.91,.048)
 # Two persistent tepals cup the fruit and turn pale at the outer edge.
 for direction: float in [-1.0,1.0]:
  var edge := cross*direction
  var lip := shoulder+edge*size*.215
  var root := foot+edge*size*.059
  Forms.triangle(surface,root,lip-axis*.00168,lip,skin.lerp(Color("#bda67f"),.34))
 surface.set_uv2(Vector2(.5,BUR_BEAK_UV))
 Forms.tube(surface,[cap,cap.lerp(beak,.60),beak],[.00091,.00054,.00020],
  skin.lerp(Color("#785e43"),.33),5,.91,.050)
 surface.set_uv2(Vector2(-1,-1))

static func _bur_male_head(surface: SurfaceTool, center: Vector3, radius: float, phase: float, stage: int) -> void:
 if stage==2:
  surface.set_uv2(Vector2(.5,BUR_SPENT_UV))
  Forms.cluster(surface,center,Vector3(.00167,.00114,.00167),phase,Color("#796a45"),6,3,.22)
  surface.set_uv2(Vector2(-1,-1))
  return
 var open := stage==1
 var core := Color("#a58f57") if open else Color("#738844")
 if not open:
  surface.set_uv2(Vector2(.5,BUR_MALE_BUD_UV))
 var core_radius := radius*(.86 if open else 1.0)
 Forms.cluster(surface,center,Vector3(core_radius,core_radius*.91,core_radius),phase,core,9,5,.17)
 const FLOWERS := 22
 for flower in FLOWERS:
  var y := 1.0-(flower+.5)*2.0/FLOWERS
  var ring := sqrt(1.0-y*y)
  var angle := phase+flower*2.399963
  var out := Vector3(cos(angle)*ring,y,sin(angle)*ring)
  var side := out.cross(Vector3.UP).normalized()
  var foot := center+out*radius*.84
  if open:
   surface.set_uv2(Vector2(.5,BUR_ANTHER_UV))
   for stamen: float in [-1.0,0.0,1.0]:
    var aim := (out+side*stamen*.33).normalized()
    var stalk := foot+aim*radius*(.34+.068*sin(angle))
    var tip := stalk+aim*.00103
    var filament := Color("#cec2a1")
    var anther := Color("#d2ad61").lerp(Color("#e5c990"),.45+.27*sin(angle+stamen))
    var top := tip+aim*.00058
    var base := tip-aim*.00055
    var edge := side*.00042
    var wing := aim.cross(side)*.00041
    var ridge := tip+wing
    Forms.triangle(surface,foot+side*.00018,foot-side*.00018,base,filament)
    Forms.triangle(surface,base,tip+edge,ridge,anther)
    Forms.triangle(surface,ridge,tip+edge,top,anther.lightened(.06))
    Forms.triangle(surface,base,ridge,tip-edge,anther.darkened(.10))
    Forms.triangle(surface,ridge,top,tip-edge,anther)
    Forms.triangle(surface,tip+edge+aim*.00022,tip-wing,tip-edge+aim*.00022,anther.darkened(.04))
  else:
   Forms.cluster(surface,foot+out*radius*.11,Vector3.ONE*radius*.21,angle,core.lightened(.08),5,2,.15)
 surface.set_uv2(Vector2(-1,-1))

# Shape holds height, spread, half width, and the bend of the leaf.
static func _strap(surface: SurfaceTool, base: Vector3, heading: Vector3, shape: Vector4,
                   green: Color, keel: float) -> void:
 var across := heading.cross(Vector3.UP)
 var last := PackedVector3Array()
 for row in 13:
  var t := row/12.0
  var sweep := shape.w*t
  var middle := base+heading*shape.y*t*t+Vector3.UP*shape.x*sin(sweep)
  var tangent := (heading*(.015+shape.y*2.0*t)+Vector3.UP*shape.x*cos(sweep)*shape.w).normalized()
  var side := across.rotated(tangent,.31*t*t*sin(shape.w*3.86))
  var width := shape.z*(.72+.28*smoothstep(0.0,.16,t))*maxf(.025,1.0-pow(t,3.2))
  var ridge := width*keel*(1.0-.80*t)
  var edges := PackedVector3Array([middle-side*width,middle+side*width,middle+tangent.cross(side)*ridge])
  if row>0:
   var tones := [green.lightened(.075),green.darkened(.11),green]
   for face in 3:
    var next := (face+1)%3
    Forms.triangle(surface,last[face],edges[face],last[next],tones[face])
    Forms.triangle(surface,last[next],edges[face],edges[next],tones[face])
  last = edges

static func _radial(angle: float) -> Vector3:
 return Vector3(cos(angle),0,sin(angle))
