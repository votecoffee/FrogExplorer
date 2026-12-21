extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const ASTER_BRACT_UV := 4.0
const ASTER_OPEN_DISK_UV := -1.76
const ASTER_AGED_DISK_UV := -1.77
const ASTER_CYPSELA_UV := -1.78
const ASTER_PAPPUS_UV := -1.79


static func milkweed_floret(surface: SurfaceTool, flower: Vector3, face: Vector3,
                            side: Vector3, corolla: Color, corona: Color) -> Vector3:
 var summit := flower+face*.0050
 var column := flower+face*.0023
 Forms.tube(surface,[flower,column,flower+face*.0044],[.0015,.00109,.00096],Color("#c6be7a"),5)
 for part in 5:
  var out := side.rotated(face,part*TAU/5.0)
  var edge := face.cross(out)
  var base := flower+out*.0010
  var shoulder := flower+out*.0033-face*.0007
  var bend := flower+out*.0047-face*.0022
  var tip := flower+out*.0054-face*.0038
  var west := shoulder-edge*.00138
  var east := shoulder+edge*.00138
  Forms.triangle(surface,base,west,bend,corolla)
  Forms.triangle(surface,base,bend,east,corolla.lightened(.083))
  Forms.triangle(surface,west,tip,bend,corolla.darkened(.058))
  Forms.triangle(surface,bend,tip,east,corolla)
  var foot := column+out*.00122
  var hood := flower+out*.00261+face*.00385
  var lip := flower+out*.00203+face*.00530
  var left := lip-edge*.00082
  var right := lip+edge*.00082
  var hollow := foot.lerp(hood,.40)+face*.00082
  Forms.triangle(surface,foot,hood,left,corona.darkened(.045))
  Forms.triangle(surface,foot,right,hood,corona)
  Forms.triangle(surface,foot,left,hollow,corona.lightened(.12))
  Forms.triangle(surface,foot,hollow,right,corona.lightened(.087))
  Forms.triangle(surface,hood,right,left,corona)
  Forms.triangle(surface,hollow-edge*.00027,hollow+edge*.00027,summit+out*.0013,corona.lightened(.24))
  var brim := flower+out*.00098+face*.0044
  var brim_next := flower+out.rotated(face,TAU/5.0)*.00098+face*.0044
  Forms.triangle(surface,brim,brim_next,summit,Color("#ddd4a0"))
 return summit

static func milkweed_pod(surface: SurfaceTool, head: Vector3, heading: Vector3,
                         size: Vector2, warty: bool, split: bool) -> void:
 var base := head+heading*.021-Vector3.UP*.008
 var axis := (Vector3.UP+heading*(.49 if warty else .67)).normalized()
 var across := heading.cross(Vector3.UP)
 var opening := axis.cross(across).normalized()
 var hull: Array[PackedVector3Array] = []
 var shell := Color("#8d9b63") if warty else Color("#8aa36d")
 if split:
  shell = Color("#a58d69")
 Forms.tube(surface,[head,head.lerp(base,.55)+Vector3.UP*.003,base],[.0022,.0018,.0015],shell.darkened(.21),6)
 for row in 16:
  var t := row/15.0
  var center := _pod_axis(base,axis,heading,t,size.x)
  var width := _pod_width(t)*size.y
  var gap := sin(PI*t)*.77 if split else 0.0
  var ring := PackedVector3Array()
  for slot in 15:
   var angle := lerpf(gap,TAU-gap,slot/14.0)
   var radius := width*(1.0+.035*cos(slot*2.7+row*.66))
   ring.append(center+(opening*cos(angle)+across*.79*sin(angle))*radius)
  hull.append(ring)
  if row>0:
   var tone := shell.lightened(.045*sin(t*PI))
   for slot in 14:
    Forms.triangle(surface,hull[row-1][slot],ring[slot],hull[row-1][slot+1],tone)
    Forms.triangle(surface,hull[row-1][slot+1],ring[slot],ring[slot+1],tone)
   if split:
    for edge: int in [0,14]:
     var lip := hull[row-1][edge]
     var rim := ring[edge]
     Forms.triangle(surface,lip,rim,lip-opening*.0024,Color("#c1a67c"))
     Forms.triangle(surface,rim,rim-opening*.0024,lip-opening*.0024,Color("#c1a67c"))
 if warty:
  var leaving := 58 if split else 90
  for wart in leaving:
   var t := lerpf(.098,.865,(wart+.5)/leaving)
   var angle := fposmod(wart*2.399963,TAU)
   if split and (angle<.82 or angle>TAU-.82):
    continue
   var direction := opening*cos(angle)+across*.79*sin(angle)
   var at := _pod_axis(base,axis,heading,t,size.x)+direction*_pod_width(t)*size.y
   var shoulder := at+direction*.0012+axis*.0011
   var tip := shoulder+direction*(.00072+.00062*sin(wart*3.1))+axis*.00094
   Forms.tube(surface,[at,shoulder,tip],[.00102,.00068,.00013],shell.lightened(.13+.076*cos(wart*2.7)),4,1.0,.04)
 if split:
  _milkweed_silk(surface,base,axis,heading,opening,across,size)

static func _pod_axis(base: Vector3, axis: Vector3, heading: Vector3, t: float, length: float) -> Vector3:
 return base+axis*length*t+heading*length*.22*t*t

static func _pod_width(t: float) -> float:
 return maxf(.042,pow(sin(PI*t),.63)*lerpf(1.24,.45,t))

static func _milkweed_silk(surface: SurfaceTool, base: Vector3, axis: Vector3, heading: Vector3,
                           face: Vector3, across: Vector3, size: Vector2) -> void:
 for rank in 13:
  var t := lerpf(.19,.78,rank/12.0)
  var seat := _pod_axis(base,axis,heading,t,size.x)+face*_pod_width(t)*size.y*.60
  for row: float in [-1.0,1.0]:
   var start := seat+across*row*.0029
   var attachment := start+axis*.0037
   Forms.leaflet(surface,start-axis*.0033,attachment,across,.0023,.00063,Color("#846041"))
   for tuft in 10:
    var angle := rank*2.399963+tuft*.88+row*.94
    var turn := across*cos(angle)+axis*sin(angle)
    var spread := .0061+.0054*sin(angle*2.7)
    var mid := attachment+face*(.005+.0027*cos(angle*3.1))+turn*spread*.63
    var end := attachment+face*(.0079+.0068*sin(angle*1.94))+turn*spread+axis*.0058
    var filament := turn*.00030
    var silk := Color("#e5ddc3").lightened(.21*sin(angle*2.2))
    Forms.triangle(surface,attachment,mid-filament,mid+filament,silk.darkened(.087))
    Forms.triangle(surface,mid-filament,end,mid+filament,silk)

static func bluestem_raceme(surface: SurfaceTool, base: Vector3, side: Vector3, rng: RandomNumberGenerator,
                            ripe: bool) -> void:
 var axis := (Vector3.UP+side*rng.randf_range(.36,.61)).normalized()
 var axis_side := side.cross(Vector3.UP)
 var joint := base+side*.016+Vector3.UP*.018
 var reach := rng.randf_range(.039,.060)
 var tip := joint+axis*reach+axis_side*.008
 var stalk := Color("#95724d") if ripe else Color("#887960")
 Forms.tube(surface,[base,joint,joint.lerp(tip,.49),tip],[.00125,.00072,.00049,.00022],stalk,4,1.0,.04)
 for index in 7:
  var t := (.51+index)/7.0
  var seat := joint.lerp(tip,t)
  var direction := axis_side.rotated(axis,index*PI+.47*t)
  var outward := (direction+axis*.43).normalized()
  var grain := seat+outward*.0034+axis*.0035
  var stalked := seat-outward*.00245+axis*.00395
  var husk := Color("#b18b47").lightened(.19*sin(index*2.8)) if ripe else Color("#89925e")
  Forms.tube(surface,[seat,seat.lerp(grain,.71),grain],[.00084,.00105,.00017],husk,4,.87)
  Forms.tube(surface,[seat,stalked,stalked+axis*.0027],[.00048,.00040,.00015],stalk,4)
  var knee := grain+outward*.0061+axis*.00105
  var point := knee+axis*.0079+direction*.0011
  var width := axis.cross(direction)*.00021
  Forms.triangle(surface,grain,knee-width,knee+width,Color("#c0a171"))
  Forms.triangle(surface,knee-width,point,knee+width,Color("#c9ad83"))
  for hair in (10 if ripe else 5):
   var curl := direction.rotated(axis,hair*2.399963)
   var foot := seat.lerp(grain,.21+.043*hair)
   var flare := curl*(.0024+.00162*sin(hair*2.7+index))
   var center := foot+flare*.68+axis*(.0024+.0016*cos(hair*1.7))
   var end := center+flare*.35+axis*.0031
   var filament := axis.cross(curl)*.00016
   var ivory := Color("#e8ddbd").lightened(.134*sin(hair*3.7))
   Forms.triangle(surface,foot,center-filament,center+filament,ivory.darkened(.083))
   Forms.triangle(surface,center-filament,end,center+filament,ivory)

static func aster_head(surface: SurfaceTool, center: Vector3, size: float, phase: float, older: bool) -> Vector3:
 var violet := Color("#7444a5").lerp(Color("#b460b4"),.32+.27*sin(phase))
 _aster_involucre(surface,center,size,phase,false)
 var count := 27+int(3.0*sin(phase))
 for tier in 2:
  for ray in count:
   var angle := phase+(ray+.47*tier)*TAU/count+.023*sin(ray*5.81+phase)
   var direction := _radial(angle)
   var length := size*(.72-.071*tier+.072*sin(ray*3.3+tier+phase))
   var heel := center+direction*size*(.282+.035*tier)+Vector3.UP*size*.018*tier
   var droop := (.09 if not older else .19)+.076*sin(ray*3.7+phase)
   var color := violet.lightened(.078*tier+.101*sin(ray*3.19+phase))
   _aster_ray(surface,heel,direction,length,size*(.044-.007*tier),droop,color)

 var disk := Color("#aa693c") if older else Color("#c19c2b")
 Forms.cluster(surface,center+Vector3.UP*size*.016,Vector3(.310,.107,.310)*size,
  phase,disk.darkened(.28),12,4,.08)
 var mark := ASTER_AGED_DISK_UV if older else ASTER_OPEN_DISK_UV
 var perch := center
 for floret in 67:
  var t := sqrt((floret+.46)/67.0)
  var direction := _radial(phase+floret*2.399963)
  var seat := center+direction*size*.286*t+Vector3.UP*size*(.016+.076*(1.0-t*t))
  var spread := smoothstep(.22,.84,t)
  var tint := Color("#e5bc37").lerp(Color("#b47227"),spread*.13)
  if older:
   tint = tint.lerp(Color("#a2516b"),smoothstep(.20,.82,t)*.92)
  tint = tint.lightened(.091*sin(floret*4.97+phase))
  var open := t>(.31 if older else .50)
  var tip := _aster_disc_floret(surface,seat,direction,size,mark,tint,open)
  if tip.y>perch.y:
   perch = tip
 return perch

static func _aster_ray(surface: SurfaceTool, base: Vector3, ray: Vector3, length: float,
                       width: float, droop: float, color: Color) -> void:
 var side := ray.cross(Vector3.UP)
 var prior := PackedVector3Array()
 const ROWS := 4
 for row in ROWS+1:
  var t := float(row)/ROWS
  var half_width := width*(.41+.59*sin(PI*t*.89))*(1.0-.94*smoothstep(.82,1.0,t))
  var center := base+ray*(length*t)+Vector3.UP*length*(.113*sin(PI*t)-droop*t*t)
  var camber := half_width*.24*sin(PI*t)
  var cap := ray*length*.055*smoothstep(.76,1.0,t)
  var band := PackedVector3Array([center-side*half_width-cap,center+Vector3.UP*camber,center+side*half_width-cap])
  if row>0:
   for col in 2:
    Forms.triangle(surface,prior[col],band[col],prior[col+1],color)
    Forms.triangle(surface,prior[col+1],band[col],band[col+1],color)
  prior = band

static func _aster_disc_floret(surface: SurfaceTool, base: Vector3, direction: Vector3, size: float,
                               mark: float, tint: Color, open: bool) -> Vector3:
 var hood := base+Vector3.UP*size*(.065 if open else .063)
 var crest := hood+Vector3.UP*size*(.045 if open else .024)
 var rim := size*(.037 if open else .023)
 var crown := crest-Vector3.UP*size*.023
 surface.set_uv2(Vector2(.52,mark))
 for petal in 5:
  var heading := direction.rotated(Vector3.UP,petal*TAU/5.0)
  var next := direction.rotated(Vector3.UP,(petal+1)*TAU/5.0)
  var half := direction.rotated(Vector3.UP,(petal+.5)*TAU/5.0)
  var left := hood+heading*rim*.73
  var right := hood+next*rim*.73
  var edge := crest+half*rim
  Forms.triangle(surface,crown,left,edge,tint)
  Forms.triangle(surface,crown,edge,right,tint)
  Forms.triangle(surface,left,base,right,tint)
 surface.set_uv2(Vector2(-1,-1))
 return crown

static func _aster_involucre(surface: SurfaceTool, center: Vector3, size: float, phase: float, dry: bool) -> void:
 var green := Color("#56703d") if not dry else Color("#87734a")
 Forms.tube(surface,[center-Vector3.UP*size*.39,center-Vector3.UP*size*.18,center],
  [size*.094,size*.243,size*.315],green,10,1.0,.059)
 for tier in 3:
  var count := 12+3*tier
  for scale in count:
   var direction := _radial(phase+(scale+.45*tier)*TAU/count)
   var side := direction.cross(Vector3.UP)*size*(.041-.004*tier)
   var base := center+direction*size*(.128+.074*tier)-Vector3.UP*size*(.35-.083*tier)
   var elbow := center+direction*size*(.259+.058*tier)-Vector3.UP*size*(.126-.066*tier)
   var tip := center+direction*size*(.430+.047*tier+.034*sin(scale*3.21+phase))+Vector3.UP*size*(.079+.041*tier)
   var ridge := elbow+direction*size*.028
   var ink := green.lerp(Color("#8b7580"),.12+.19*sin(scale*4.1+tier+phase))
   var u0 := ASTER_BRACT_UV
   var um := ASTER_BRACT_UV+.58
   var u1 := ASTER_BRACT_UV+1.0
   Forms.leaf_triangle(surface,base,elbow-side,ridge,Vector2(.5,u0),Vector2(0,um),Vector2(.5,um),ink)
   Forms.leaf_triangle(surface,base,ridge,elbow+side,Vector2(.5,u0),Vector2(.5,um),Vector2(1,um),ink)
   Forms.leaf_triangle(surface,elbow-side,tip,ridge,Vector2(0,um),Vector2(.5,u1),Vector2(.5,um),ink)
   Forms.leaf_triangle(surface,elbow+side,ridge,tip,Vector2(1,um),Vector2(.5,um),Vector2(.5,u1),ink)

static func flat_topped_aster_head(surface: SurfaceTool, center: Vector3, size: float,
 phase: float, rays: int) -> Vector3:
 var green := Color("#738049")
 Forms.tube(surface,[center-Vector3.UP*size*.43,center-Vector3.UP*size*.20,center],
  [size*.10,size*.275,size*.278],green,9)
 for bract in 13:
  var direction := _radial(phase+TAU*bract/13.0)
  var base := center+direction*size*.158-Vector3.UP*size*.35
  var tip := center+direction*size*.294+Vector3.UP*size*(.022+.06*sin(bract*1.7))
  Forms.leaflet(surface,base,tip,direction.cross(Vector3.UP),size*.12,size*.012,green.lightened(.12))
 for ray in rays:
  var direction := _radial(phase+ray*TAU/rays)
  var base := center+direction*size*.25+Vector3.UP*size*.02
  _aster_ray(surface,base,direction,size*(.75+.10*sin(ray*2.5+phase)),size*.096,
   .16+.068*sin(ray*2.3),Color("#f7f3de").lightened(.22*sin(ray+phase)))
 var perch := center
 var count := 18+roundi(6.0*(1.0+sin(phase)))
 for floret in count:
  var progress := sqrt((floret+.5)/count)
  var direction := _radial(phase+floret*2.399963)
  var base := center+direction*size*.235*progress+Vector3.UP*size*(.03+.049*(1.0-progress))
  var tint := Color("#e3bb30").lerp(Color("#ae732d"),progress*.37)
  var tip := _aster_disc_floret(surface,base,direction,size*1.14,ASTER_OPEN_DISK_UV,tint,progress>.28)
  if tip.y>perch.y:
   perch = tip
 return perch

static func aster_seed_head(surface: SurfaceTool, center: Vector3, size: float, phase: float,
 seeds := 42) -> void:
 _aster_involucre(surface,center,size,phase,true)
 var disk := center+Vector3.UP*size*.065
 Forms.cluster(surface,disk,Vector3(.278,.151,.278)*size,phase,Color("#806d4a"),11,4,.17)
 for seed in seeds:
  var reach := sqrt((seed+.51)/float(seeds))
  var direction := _radial(phase+seed*2.399963)
  var axis := (Vector3.UP+direction*(.22+.92*reach)).normalized()
  var side := axis.cross(direction).normalized()
  var base := disk+direction*size*.259*reach+Vector3.UP*size*.061*(1.0-reach)
  var fruit := base+axis*size*(.095+.019*sin(seed*4.37))
  var hue := Color("#69473d").lerp(Color("#9a7451"),.31+.28*sin(seed*8.11+phase))
  surface.set_uv2(Vector2(.51,ASTER_CYPSELA_UV))
  Forms.tube(surface,[base,base.lerp(fruit,.64),fruit],[size*.013,size*.029,size*.021],hue,6,.84,.075)
  surface.set_uv2(Vector2(.51,ASTER_PAPPUS_UV))
  for hair in 7:
   var flare := side.rotated(axis,(hair+.31*seed)*TAU/7.0)
   var toe := fruit+flare*size*.016
   var shoulder := toe+size*(axis*.135+flare*.055)
   var tip := toe+size*(axis*(.22+.025*sin(hair*4.6+seed))+flare*(.105+.034*cos(seed*4.1+hair)))
   var width := axis.cross(flare)*size*.0058
   var straw := Color("#c3a577").lerp(Color("#e5d4ae"),.38+.31*sin(seed*3.1+hair*2.13))
   Forms.triangle(surface,toe,shoulder-width,shoulder+width,straw)
   Forms.triangle(surface,shoulder-width,tip,shoulder+width,straw)
 surface.set_uv2(Vector2(-1,-1))

static func _radial(angle: float) -> Vector3:
 return Vector3(cos(angle),0,sin(angle))
