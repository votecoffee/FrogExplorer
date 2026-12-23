extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPECIES := &"DwarfRaspberry"
enum Stage { FOLIAGE, FLOWER, FRUIT }
const LEAF := Color("#466f37")
const STEM := Color("#777852")
const RUNNER := Color("#77503e")

static func runner(surface: SurfaceTool, path: PackedVector3Array) -> void:
 var radii := PackedFloat32Array()
 for node in path.size():
  radii.append(lerpf(.0017,.00065,float(node)/(path.size()-1)))
 Forms.tube(surface,path,radii,RUNNER,5)

static func shoot(stage: Stage, skin: Material) -> ArrayMesh:
 var surface := Forms.start()
 var foot := Vector3.DOWN*.003
 var fork := Vector3(.022,.068,.007)
 var crown := Vector3(.039,.115,-.008)
 Forms.tube(surface,[foot,Vector3(.004,.020,.003),Vector3(.012,.044,.007),fork,
  Vector3(.031,.093,.002),crown],[.00155,.00144,.00131,.00115,.00099,.00082],STEM,6)
 _leaf(surface,fork,Vector3.RIGHT.rotated(Vector3.UP,2.25+float(stage)*.33),.052,.036)
 _leaf(surface,crown,Vector3.RIGHT,.045,.026)
 if stage!=Stage.FOLIAGE:
  var calyx := crown+Vector3(-.030,.035,-.040)
  if stage==Stage.FRUIT:
   calyx.y -= .014
  var rising := crown+Vector3(-.008,.032,-.010)
  var turning := calyx+Vector3(.020,.023 if stage==Stage.FRUIT else -.004,.016)
  var stalk := PackedVector3Array()
  var widths := PackedFloat32Array()
  for sample in 8:
   var t := float(sample)/7.0
   stalk.append(crown.bezier_interpolate(rising,turning,calyx,t))
   widths.append(lerpf(.00074,.00037,t))
  Forms.tube(surface,stalk,widths,STEM,5)
  _flower_head(surface,calyx,stage==Stage.FRUIT)
 surface.set_material(skin)
 return Forms.finish(surface)

static func _leaf(surface: SurfaceTool, base: Vector3, heading: Vector3, length: float, reach: float) -> void:
 var joint := base+heading*reach+Vector3.UP*.014
 Forms.tube(surface,[base,base.lerp(joint,.50)+Vector3.UP*.002,joint],
  [.00085,.00063,.00048],STEM,5)
 for leaflet in range(-1,2):
  var central := leaflet==0
  var direction := heading.rotated(Vector3.UP,float(leaflet)*1.33)
  var foot := joint+direction*(.0075 if central else .0027)
  Forms.tube(surface,[joint,foot],[.00049,.00035],STEM,5)
  var tint := LEAF.lightened(.09 if central else .035*leaflet)
  _blade(surface,foot,direction,length*(1.0 if central else .80),float(leaflet),tint)

static func _blade(surface: SurfaceTool, foot: Vector3, heading: Vector3, length: float,
 handedness: float, tint: Color) -> void:
 const ROWS := 36
 const TEETH := [1.0,.89,1.11,.93]
 var across := heading.cross(Vector3.UP)
 var previous := PackedVector3Array()
 var midrib := PackedVector3Array()
 var midrib_widths := PackedFloat32Array()
 for row in ROWS+1:
  var along := float(row)/ROWS
  var width := maxf(.00004,pow(maxf(0.0,sin(PI*along)),.85)*(1.0-.38*along)*length*.435)
  var center := foot+heading*(along*length)+Vector3.UP*(.0043*sin(PI*along)-.0062*along*along)
  var rib := center+across*handedness*.0028*along*along
  var dip := Vector3.DOWN*(.0019*sin(PI*along))
  var left := rib-across*(width*float(TEETH[row%4])*(1.0-handedness*.14))+dip
  var right := rib+across*(width*float(TEETH[(row+1)%4])*(1.0+handedness*.14))+dip
  if row%4==0:
   midrib.append(rib+Vector3.UP*.00010)
   midrib_widths.append(lerpf(.00031,.00007,along))
  if row>0:
   Forms.triangle(surface,previous[0],left,rib,tint.darkened(.075))
   Forms.triangle(surface,previous[0],rib,previous[1],tint.darkened(.075))
   Forms.triangle(surface,previous[1],rib,right,tint.lightened(.035))
   Forms.triangle(surface,previous[1],right,previous[2],tint.lightened(.035))
   if row%4==3 and row<ROWS-3:
    var vein := tint.lightened(.16)
    var high := Vector3.UP*.00014
    Forms.tube(surface,[previous[1]+high,previous[0].lerp(rib,.56)+high,left.lerp(rib,.12)+high],
     [.00016,.000105,.000048],vein,4)
    Forms.tube(surface,[previous[1]+high,previous[1].lerp(right,.52)+high,right.lerp(rib,.13)+high],
     [.00016,.00010,.000048],vein,4)
  previous = PackedVector3Array([left,rib,right])
 Forms.tube(surface,midrib,midrib_widths,tint.lightened(.18),4)

static func _flower_head(surface: SurfaceTool, calyx: Vector3, fruit: bool) -> void:
 var normal := Vector3(-.38,-.83,-.40).normalized() if fruit else Vector3(-.30,.85,-.43).normalized()
 var u := normal.cross(Vector3.FORWARD).normalized()
 var v := normal.cross(u)
 for lobe in 5:
  var angle := TAU*lobe/5.0
  var axis := u*cos(angle)+v*sin(angle)
  var across := axis.cross(normal)
  Forms.leaflet(surface,calyx+axis*.0008,calyx+axis*.0053-normal*.002,across,
   .00105,.00045,LEAF.lightened(.10))
  if not fruit:
   _petal(surface,calyx+axis*.00105,axis,across,normal,lobe)
 if fruit:
  _aggregate(surface,calyx,normal,u,v)
  return
 Forms.cluster(surface,calyx+normal*.00155,Vector3(.00165,.00135,.00165),.4,Color("#99a85d"),7,3,.3)
 for stamen in 18:
  var angle := stamen*2.399963
  var axis := u*cos(angle)+v*sin(angle)
  var tip := calyx+axis*(.00165+.0009*sin(stamen*2.1))+normal*(.00235+.00050*cos(angle))
  Forms.tube(surface,[calyx+axis*.001,tip],[.00014,.00013],Color("#eee6cb"),4)
  Forms.cluster(surface,tip,Vector3(.00037,.00024,.00034),angle,Color("#c4b875"),5,2,.13)

static func _petal(surface: SurfaceTool, base: Vector3, axis: Vector3, across: Vector3,
 normal: Vector3, index: int) -> void:
 const WIDTH := [.17,.54,.89,1.0,.70,.035]
 var prior := PackedVector3Array()
 for row in WIDTH.size():
  var t := float(row)/(WIDTH.size()-1)
  var center := base+axis*(.00465+.00044*sin(index*2.14))*t+normal*(.00125*t*t)
  var wing := across*float(WIDTH[row])*.00190
  var cup := normal*.00042*sin(PI*t)
  var left := center-wing+cup
  var right := center+wing*.91+cup
  if row>0:
   Forms.triangle(surface,prior[0],left,center,Color("#f2ecdf"))
   Forms.triangle(surface,prior[0],center,prior[1],Color("#f2ecdf"))
   Forms.triangle(surface,prior[1],center,right,Color("#f8f2e7"))
   Forms.triangle(surface,prior[1],right,prior[2],Color("#f8f2e7"))
  prior = PackedVector3Array([left,center,right])

static func _aggregate(surface: SurfaceTool, calyx: Vector3, axis: Vector3, u: Vector3, v: Vector3) -> void:
 # The widest drupelet ring sits at the shoulder. The tip has only three.
 const COUNTS := [5,8,6,3]
 const RADII := [.0030,.0040,.00315,.00138]
 for row in COUNTS.size():
  for cell in COUNTS[row]:
   var angle := TAU*float(cell)/float(COUNTS[row])+row*.62
   var radial := u*cos(angle)+v*sin(angle)
   var rough := .93+.14*sin(cell*2.17+row*3.72)
   var center := calyx+radial*float(RADII[row])*rough+axis*(.00135+.00185*row)
   var tone := Color("#a3243a").lerp(Color("#c13d50"),.48+.41*sin(angle*3.3+.92*row))
   Forms.cluster(surface,center,Vector3(.00188,.00202,.00186)*rough,angle,tone,7,4,.24)
