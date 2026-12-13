extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")

static func mountain_mint_head(surface: SurfaceTool, crown: Vector3, phase: float, spent: bool) -> Vector3:
 var bract_tone := Color("#586b43") if not spent else Color("#77766a")
 for index in 8:
  var heading := _radial(phase+index*TAU/8.0)
  var foot := crown+heading*.002+Vector3.UP*.003
  var tip := foot+heading*(.010+.003*cos(index*3.1))+Vector3.UP*.003
  Forms.leaflet(surface,foot,tip,heading.cross(Vector3.UP),.00135,.00065,bract_tone)
 var perch := Vector3.INF
 for index in 28:
  var spread := sqrt((index+.52)/28.0)
  var heading := _radial(phase+index*2.399963)
  var seat := crown+heading*spread*.0082+Vector3.UP*(.0025+.0045*(1.0-spread*spread))
  var axis := (Vector3.UP+heading*(.30+.83*spread)).normalized()
  var side := heading.cross(Vector3.UP)
  var opened := not spent and index>=6 and (index+int(phase))%5<3
  var dry := spent or (not opened and (index+int(phase))%3==0)
  var calyx := _mint_calyx(surface,seat,axis,side,phase+index,dry)
  if opened:
   var lip := _mint_flower(surface,calyx,heading,axis,side)
   if not perch.is_finite() or perch.y<lip.y:
    perch = lip
 return perch

static func _mint_calyx(surface: SurfaceTool, seat: Vector3, axis: Vector3, side: Vector3,
                        phase: float, dry: bool) -> Vector3:
 var upper := seat+axis*.00305
 var tone := Color("#878376") if dry else Color("#7f8e58")
 tone = tone.lightened(.10*sin(phase*2.16))
 Forms.tube(surface,[seat,seat.lerp(upper,.62),upper],[.00067,.00113,.00106],tone,7,1.0,.03)
 for index in 5:
  var outward := side.rotated(axis,phase+index*TAU/5.0)
  var edge := axis.cross(outward)
  var foot := upper+outward*.00089-axis*.00090
  var tip := upper+outward*.00119+axis*(.00054+.00014*sin(phase+index))
  Forms.triangle(surface,foot-edge*.00054,foot+edge*.00054,tip,tone.lightened(.14))
  if (index+int(phase))%2==0:
   var hair := foot.lerp(tip,.61)
   Forms.triangle(surface,hair-edge*.000075,hair+edge*.000075,
    hair+outward*.00037+axis*.00028,tone.lightened(.28))
 if dry:
  Forms.cluster(surface,upper-axis*.00053,Vector3(.00061,.00044,.00061),phase,Color("#514c3e"),5,2)
 return upper

static func _mint_flower(surface: SurfaceTool, calyx: Vector3, heading: Vector3, axis: Vector3,
                        side: Vector3) -> Vector3:
 var white := Color("#d7d3ce")
 var face := (heading*.65+axis*.65).normalized()
 var up := side.cross(face)
 var throat := calyx+axis*.00105+face*.00101
 Forms.tube(surface,[calyx,throat],[.00068,.00091],white.darkened(.09),5)
 var crest := throat+face*.00074+up*.00108
 for sign_value: float in [-1.0,1.0]:
  Forms.leaflet(surface,throat+side*sign_value*.00036,crest+side*sign_value*.00066,
   side,.00050,.00018,white)
 var palate := throat+face*.00085-up*.00051
 var uv := PackedVector2Array([
  Vector2(.5,-12.0),Vector2(.0,-12.45),Vector2(.17,-12.86),Vector2(.50,-13.0),
  Vector2(.83,-12.86),Vector2(1.0,-12.45)
 ])
 for lobe in range(-1,2):
  var shoulder := palate+side*lobe*.00064
  var mid := shoulder+face*.00032
  var tip := shoulder+face*(.00108-.00024*absf(lobe))+side*lobe*.00030-up*.00048
  var outline := PackedVector3Array([
   throat+side*lobe*.00037-up*.00030,
   shoulder-side*.00039-up*.00016,
   mid.lerp(tip,.64)-side*.00027-up*.00013,
   tip,
   mid.lerp(tip,.64)+side*.00027-up*.00013,
   shoulder+side*.00039-up*.00016
  ])
  for index in outline.size():
   var next := (index+1)%outline.size()
   Forms.leaf_triangle(surface,mid,outline[index],outline[next],Vector2(.5,-12.56),uv[index],uv[next],white)
 return crest+side*.00066

static func turtlehead_flower(surface: SurfaceTool, heel: Vector3, heading: Vector3,
                             size: float, blush: float) -> void:
 var side := heading.cross(Vector3.UP)
 var ivory := Color("#dad5c6").lerp(Color("#e2cecd"),blush)
 var previous := PackedVector3Array()
 _turtlehead_calyx(surface,heel,heading,size,Color("#788957"))
 var sections: Array[Vector4] = [
  Vector4(.006,.002,.0040,.0037), Vector4(.014,.004,.0072,.0071),
  Vector4(.021,.005,.0084,.0094), Vector4(.028,.006,.0062,.0092),
 ]
 for section in sections:
  var ring := PackedVector3Array()
  for facet in 17:
   var angle := facet*TAU/16.0
   ring.append(heel+size*(heading*section.x+Vector3.UP*(section.y+sin(angle)*section.z)
    +side*cos(angle)*section.w))
  _ring_band(surface,previous,ring,ivory)
  previous = ring
 var rim := PackedVector3Array()
 var interior := PackedVector3Array()
 for facet in 17:
  var angle := facet*TAU/16.0
  var vertical := sin(angle)
  var crosswise := cos(angle)
  # Two shallow lobes on the hood meet three flatter lobes on the lower lip.
  var bulge := .0021*sin(absf(crosswise)*PI) if vertical>=0.0 else .0014*cos(crosswise*TAU*1.55)
  var reach := .0305+absf(vertical)*(.0040+bulge)
  var rise := .006+maxf(0.0,vertical)*.0029+minf(0.0,vertical)*.0022
  rim.append(heel+size*(heading*reach+Vector3.UP*rise+side*crosswise*.0089))
  interior.append(heel+size*(heading*.0253+Vector3.UP*(.0051+vertical*.0017)+side*crosswise*.0048))
 _ring_band(surface,previous.slice(0,9),rim.slice(0,9),ivory.lightened(.065))
 _ring_band(surface,previous.slice(8,17),rim.slice(8,17),
  ivory.lerp(Color("#c79ca7"),.12+.49*blush))
 _ring_band(surface,rim,interior,Color("#d6b7ad").lerp(Color("#d9a8af"),blush))
 var throat := heel+size*(heading*.022+Vector3.UP*.0049)
 for facet in 16:
  Forms.triangle(surface,interior[facet],throat,interior[facet+1],Color("#766250"))
 for fiber in 23:
  var s := sin(fiber*2.399963)
  var foot := heel+size*(heading*(.0283+.0038*sin(fiber*1.7))+side*s*.00435+Vector3.UP*.00475)
  var tip := foot+size*(heading*.00115+Vector3.UP*(.0010+.00065*cos(fiber*2.7))+side*s*.00039)
  var thread := side*size*.00017
  Forms.triangle(surface,foot-thread,foot+thread,tip,Color("#e2d6b3").lightened(.16*cos(fiber)))

static func turtlehead_bud(surface: SurfaceTool, heel: Vector3, heading: Vector3, size: float,
                          phase: float) -> void:
 var axis := (heading*.57+Vector3.UP*.82).normalized()
 var pale := Color("#c7cd9a").lightened(.09*cos(phase))
 var base := heel+axis*.006*size
 var bud := base+axis*.0072*size
 var tip := base+axis*.0164*size
 Forms.tube(surface,[base,bud,base.lerp(tip,.80),tip],
  [.0033*size,.0052*size,.0042*size,.00048*size],pale,8,.94,.03)
 _turtlehead_calyx(surface,heel,heading,size,Color("#789451"))

static func turtlehead_capsule(surface: SurfaceTool, heel: Vector3, heading: Vector3, size: float,
                              phase: float, open: bool) -> void:
 var axis := (Vector3.UP+heading*.65).normalized()
 var side := heading.cross(Vector3.UP)
 var face := side.cross(axis)
 var base := heel+axis*.0045*size
 var shell := Color("#776c5b") if open else Color("#858473")
 _turtlehead_calyx(surface,heel,heading,size,Color("#8d8e73"))
 for valve: float in [-1.0,1.0]:
  var previous := PackedVector3Array()
  for row in 8:
   var t := row/7.0
   var center := base+axis*t*.0135*size
   var width := (.00048+.0052*pow(sin(PI*t),.70)*(1.0-.27*t))*size
   var seam := (.00019+.00155*t*t)*size if open else .00016*size
   var ring := PackedVector3Array()
   for facet in 9:
    var angle := facet*PI/8.0
    ring.append(center+side*width*cos(angle)+face*valve*(seam+width*sin(angle)))
   if open and row>0:
    for edge: int in [0,8]:
     var floor := previous[edge]-face*valve*.00046*size
     var lip := ring[edge]-face*valve*.00046*size
     Forms.triangle(surface,previous[edge],ring[edge],floor,shell.lightened(.18))
     Forms.triangle(surface,floor,ring[edge],lip,shell.lightened(.18))
   _ring_band(surface,previous,ring,shell.lightened(.12*sin(t*3.7+phase)))
   previous = ring
 if open:
  for index in 5:
   var seat := base+axis*(.0078+.0009*index)*size
   var toward := face.rotated(axis,.7+index*2.39)
   var tip := seat+size*(axis*.00238+toward*.00135)
   Forms.leaflet(surface,seat,tip,axis.cross(toward),.00082*size,.0002*size,Color("#a58359"))
   Forms.leaflet(surface,seat.lerp(tip,.23),seat.lerp(tip,.82),axis.cross(toward),
    .00043*size,.00030*size,Color("#654a36"))

static func _turtlehead_calyx(surface: SurfaceTool, heel: Vector3, heading: Vector3,
                             size: float, shade: Color) -> void:
 var axis := (heading*.56+Vector3.UP*.83).normalized()
 var side := heading.cross(Vector3.UP)
 var base := heel+axis*.0028*size
 Forms.tube(surface,[heel,base],[.0033*size,.0040*size],shade.darkened(.08),5,1.0,.02)
 for sepal in 5:
  var outward := side.rotated(axis,(sepal+.25)*TAU/5.0)
  var start := base+outward*.0033*size
  var tip := start+(axis*.0067+outward*.00115)*size
  Forms.leaflet(surface,start,tip,axis.cross(outward),.0020*size,.0006*size,
   shade.lightened(.065*cos(sepal*2.1)))

static func _ring_band(surface: SurfaceTool, previous: PackedVector3Array,
                       ring: PackedVector3Array, tone: Color) -> void:
 for facet in range(previous.size()-1):
  Forms.triangle(surface,previous[facet],ring[facet],previous[facet+1],tone)
  Forms.triangle(surface,previous[facet+1],ring[facet],ring[facet+1],tone)

static func _radial(phase: float) -> Vector3:
 return Vector3(cos(phase),0,sin(phase))
