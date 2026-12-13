extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")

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
 var purple := Color("#7857ad").lerp(Color("#aa72b2"),.46+.42*sin(phase))
 var bract := Color("#526c39")
 Forms.tube(surface,[center-Vector3.UP*size*.27,center-Vector3.UP*size*.16,center],
  [size*.093,size*.24,size*.32],bract,10)
 for tier in 2:
  for index in 15:
   var direction := _radial(phase+(index+.37*tier)*TAU/15.0)
   var heel := center+direction*size*(.15+.078*tier)-Vector3.UP*size*(.238-.072*tier)
   var point := center+direction*size*(.35+.11*tier)+Vector3.UP*size*(.03+.10*tier)
   Forms.leaflet(surface,heel,point,direction.cross(Vector3.UP),size*.040,.0005,
    bract.lightened(.11*sin(index*2.8+tier)))
 for tier in 2:
  for ray in 28:
   var direction := _radial(phase+(ray+.46*tier)*TAU/28.0)
   var width := direction.cross(Vector3.UP)*size*(.039-.006*tier)
   var heel := center+direction*size*(.261+.033*tier)+Vector3.UP*size*.016*tier
   var reach := size*(.99-.086*tier+.045*sin(ray*3.3+tier))
   var point := center+direction*reach-Vector3.UP*size*(.075+.052*sin(ray*2.87+tier))
   var mid := heel.lerp(point,.60)+Vector3.UP*size*.038
   var color := purple.lightened(.10*tier+.085*sin(ray*3.19))
   Forms.triangle(surface,heel,mid-width,mid+width,color.darkened(.07))
   Forms.triangle(surface,mid-width,point-width*.37,mid+width,color)
   Forms.triangle(surface,mid+width,point-width*.37,point+width*.37,color.lightened(.084))
 var disk := Color("#984d43") if older else Color("#cd9c26")
 Forms.cluster(surface,center+Vector3.UP*size*.032,Vector3(.303,.112,.303)*size,phase,disk.darkened(.20),11,4)
 var perch := center
 for flower in 57:
  var t := sqrt((flower+.5)/57.0)
  var direction := _radial(phase+flower*2.399963)
  var seat := center+direction*size*.289*t+Vector3.UP*size*(.025+.065*(1.0-t))
  var tip := seat+Vector3.UP*size*(.079+.021*sin(flower*2.7))+direction*size*.021
  var base_tone := Color("#c48b2e").lerp(disk,smoothstep(.13,.88,t)) if older else disk
  var tone := base_tone.lightened(.17*sin(flower*3.35)+.16*t)
  Forms.tube(surface,[seat,tip],[size*.015,size*.027],tone,5,.95,.04)
  if tip.y>perch.y:perch = tip
 return perch

static func _radial(angle: float) -> Vector3:
 return Vector3(cos(angle),0,sin(angle))
