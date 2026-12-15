extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")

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

static func bur_reed(surface: SurfaceTool, rng: RandomNumberGenerator) -> PackedVector3Array:
 var grips := PackedVector3Array()
 var phase := rng.randf_range(0,TAU)
 Forms.plant_roots(surface,Vector3.DOWN*.013,.030,.184,7,114,Color("#645739"))
 for blade in 10:
  var side := float(blade%2*2-1)
  var heading := _radial(phase+side*PI*.5+rng.randf_range(-.43,.43))
  var base := heading*(.022+.004*blade)-Vector3.UP*.016
  var shape := Vector4(rng.randf_range(.47,.87),rng.randf_range(.12,.28),rng.randf_range(.006,.010),rng.randf_range(1.53,2.08))
  var green := Color("#466c37").lerp(Color("#7c914c"),rng.randf_range(.10,.68))
  _strap(surface,base,heading,shape,green,.92)
 for stalk in 2:
  var heading := _radial(phase+stalk*2.37)
  var stem := Color("#637d3b")
  var top := heading*.092+Vector3.UP*(.87+stalk*.12)
  var bend := top*.55-heading*.022
  Forms.tube(surface,[heading*.033-Vector3.UP*.018,bend,top],[.0068,.0045,.0018],stem,6)
  grips.append(bend.lerp(top,.60))
  for branch in 3-stalk:
   var joint := bend.lerp(top,.20+branch*.23)
   var out := heading.rotated(Vector3.UP,float(branch%2*2-1)*(1.06+.14*stalk))
   var elbow := joint+out*(.051-.010*branch)+Vector3.UP*.019
   var tip := elbow+out*(.097-.013*branch)+Vector3.UP*(.078-.016*branch)
   Forms.tube(surface,[joint,elbow,tip],[.0034,.0024,.0012],stem,5)
   _strap(surface,joint,-out,Vector4(.048,.047,.0034,1.31),stem,.38)
   var head := elbow+out.cross(Vector3.UP)*.014+Vector3.UP*.007
   Forms.tube(surface,[elbow,head],[.0018,.0012],stem,5)
   _bur_head(surface,head,rng.randf_range(.0121,.0154),phase+branch,rng)
   for male in 4:
    var at := elbow.lerp(tip,.31+male*.20)
    _bur_pollen(surface,at,.0039+male*.00024,phase+branch+male)
  for male in 4:
   var at := bend.lerp(top,.72+.083*male)
   _bur_pollen(surface,at,.0045-.00051*male,phase+male)
 return grips

static func _bur_head(surface: SurfaceTool, center: Vector3, radius: float, phase: float,
                      rng: RandomNumberGenerator) -> void:
 Forms.cluster(surface,center,Vector3.ONE*radius*.64,phase,Color("#62763b"),9,5)
 for fruit in 37:
  var y := 1.0-(fruit+.5)*2.0/37.0
  var latitude := sqrt(1.0-y*y)
  var angle := fruit*2.399963+phase
  var axis := Vector3(cos(angle)*latitude,y,sin(angle)*latitude)
  var root := center+axis*radius*.51
  var shoulder := center+axis*radius*rng.randf_range(.91,1.003)
  var crest := shoulder+axis*radius*.078
  var tip := crest+axis*radius*rng.randf_range(.137,.23)+Vector3.UP*radius*.039
  var tone := Color("#587638").lerp(Color("#9a9b4b"),rng.randf_range(.16,.70))
  Forms.tube(surface,[root,shoulder,crest,tip],[radius*.08,radius*.255,radius*.16,.00048],tone,5,.91,.061)

static func _bur_pollen(surface: SurfaceTool, point: Vector3, radius: float, phase: float) -> void:
 Forms.cluster(surface,point,Vector3(radius,radius*.89,radius),phase,Color("#897958"),8,5)
 for piece in 15:
  var y := (piece+.5)*2.0/15.0-1.0
  var ring := sqrt(1.0-y*y)
  var angle := phase+piece*2.399963
  var axis := Vector3(cos(angle)*ring,y,sin(angle)*ring)
  var side := axis.cross(Vector3.UP)*radius*.16
  var foot := point+axis*radius*.83
  Forms.triangle(surface,foot-side,foot+side,foot+axis*radius*.39,Color("#c0ad76").darkened(.20*sin(piece*2.0)))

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
