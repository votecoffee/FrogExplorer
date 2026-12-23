extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPECIES := &"TuberousGrassPink"
const STEM := Color("#607547")
const SHEATH := Color("#877251")
const SEPAL := [.06,.23,.42,.64,.80,.94,1.0,.96,.84,.64,.39,.15,.018]
const PETAL := [.06,.28,.52,.61,.63,.71,.88,1.0,.96,.77,.55,.25,.025]
const LIP := [.06,.18,.23,.26,.28,.34,.44,.68,.90,1.0,.96,.79,.50]
const STRAP := [.56,.82,1.0,.99,.94,.87,.76,.64,.52,.37,.24,.12,.018]

static func plant(variant: int, skin: Material) -> ArrayMesh:
 var surface := Forms.start()
 var hue := Color("#b541bc").lerp(Color("#db5dba"),variant*.32)
 var lower := Vector3(.007,.114,-.009)
 var middle := Vector3(.016,.211,-.019)
 var spike := Vector3(.028,.353,-.029)
 var stem := PackedVector3Array([Vector3.DOWN*.003,Vector3(.001,.052,-.005),lower,
  middle,Vector3(.021,.264,-.023),Vector3(.025,.315,-.027),spike])
 Forms.tube(surface,stem,[.00172,.00163,.00145,.00124,.00104,.00086,.00030],STEM,7)
 _blade(surface,Vector3(-.002,.002,.002),Vector3(-.072,.229+.016*variant,.027),
  Vector3(.13,0,.99),Vector3(-.98,-.13,.10),.0056,.018,Color("#5e803c"),STRAP,.0018)
 _blade(surface,Vector3(.001,.002,0),Vector3(.005,.062,-.006),Vector3.FORWARD,
  Vector3.RIGHT,.0028,.0007,SHEATH,STRAP,.0008)
 var open_count := 2 if variant==1 else 3
 for index in 4:
  var height := .221+float(index)*.036
  var foot := Vector3(lerpf(middle.x,spike.x,(height-middle.y)/(spike.y-middle.y)),height,
   lerpf(middle.z,spike.z,(height-middle.y)/(spike.y-middle.y)))
  var bearing: float = [0.0,.77,-.54,1.24][index]+float(variant)*.19
  var facing := Vector3.FORWARD.rotated(Vector3.UP,bearing)
  var across := facing.cross(Vector3.UP)
  var open := index<open_count
  var end := foot+facing*(.012 if open else .006)+Vector3.UP*(.008 if open else .010)
  Forms.tube(surface,[foot,foot.lerp(end,.53)-Vector3.UP*.0015,end],
   [.00122,.00132,.00153],STEM.lerp(hue,.25),6,1.0,.16)
  _blade(surface,foot,foot+facing*.005+Vector3.UP*.014,across,facing,
   .00155,.0008,STEM,STRAP,.00035)
  if open:
   _flower(surface,end,facing,hue.lightened(.043*index),1.0-.085*index)
  else:
   _bud(surface,end,facing,hue,index)
 surface.set_material(skin)
 return Forms.finish(surface)

static func _flower(surface: SurfaceTool, base: Vector3, facing: Vector3, tone: Color,
 size: float) -> void:
 var across := facing.cross(Vector3.UP)
 var normal := (facing+Vector3.UP*.18).normalized()
 var up := across.cross(normal)
 for side: float in [-1.0,1.0]:
  var out := across*side
  var sepal_tip := base+(out*.019+up*.015-facing*.004)*size
  _blade(surface,base,sepal_tip,(up*.79-out*.61).normalized(),normal,.0056*size,
   .0031,tone.darkened(.045),SEPAL,.00115)
  var petal_tip := base+(out*.0195-up*.0047+facing*.0042)*size
  _blade(surface,base+out*.0008,petal_tip,(up+out*.24).normalized(),normal,.0055*size,
   .0044,tone.lightened(.085),PETAL,.00105)
 var lower := base+(facing*.005-up*.0175)*size
 _blade(surface,base,lower,across,normal,.0059*size,.0039,tone,SEPAL,.00115)
 var lip_root := base+normal*.0020
 var lip_tip := lip_root+(up*.020+normal*.009)*size
 _blade(surface,lip_root,lip_tip,across,normal,.0065*size,.0014,tone.lightened(.10),LIP,.00094)
 _beard(surface,lip_root,lip_tip,across,normal,up,size)
 # The reproductive column curves outward below the upright lip.
 var column := base+(normal*.011-up*.005)*size
 Forms.tube(surface,[base,base.lerp(column,.55)-up*.0016,column],
  [.00120,.00103,.00138],tone.lightened(.19),7)
 Forms.cluster(surface,column,Vector3(.00152,.00107,.00135)*size,.63,tone.darkened(.24),7,4,.21)

static func _beard(surface: SurfaceTool, foot: Vector3, tip: Vector3, across: Vector3,
 normal: Vector3, up: Vector3, scale: float) -> void:
 var cream := Color("#f6eacf")
 var gold := Color("#efbf49")
 for hair in 34:
  var angle := hair*2.399963
  var radius := sqrt(float(hair)/34.0)
  var along := .664+.163*radius*cos(angle)
  var spread := .00236*radius*sin(angle)
  var crown := sin(along*PI)*(.00140+.00026*radius)-.00019
  var root := foot.lerp(tip,along)+normal*crown+across*spread*scale
  var reach := .00137+.00129*smoothstep(.48,.82,along)+.00039*sin(hair*3.9)
  var bend := root+(normal*reach*.62+up*.00047)*scale
  var hook := root+(normal*reach+up*(.00067+.00040*cos(angle))+across*spread*.28)*scale
  var tint := cream.lerp(gold,smoothstep(.59,.79,along))
  Forms.tube(surface,[root,bend,hook],[.00012,.00010,.00014],tint,4)
  Forms.cluster(surface,hook,Vector3(.00024,.00028,.00025),float(hair),tint,5,2,.16)

static func _bud(surface: SurfaceTool, base: Vector3, facing: Vector3, tint: Color, seed: int) -> void:
 var tip := base+Vector3.UP*.0072+facing*.0047
 Forms.tube(surface,[base,base.lerp(tip,.24),base.lerp(tip,.53),base.lerp(tip,.79),tip],
  [.00084,.00216,.00237,.00155,.00027],tint.darkened(.13),8,.82,.13)
 var across := facing.cross(Vector3.UP)
 for side: float in [-1.0,1.0]:
  var seam := base.lerp(tip,.21)+across*(.00194*side)
  Forms.tube(surface,[seam,base.lerp(tip,.67)+across*(.00206*side),tip],
   [.00013,.00016,.00006],tint.lightened(.15+.018*seed),4)

static func _blade(surface: SurfaceTool, base: Vector3, end: Vector3, across: Vector3,
 normal: Vector3, width: float, arch: float, tone: Color, profile: Array, fold: float) -> void:
 var previous := PackedVector3Array()
 var count := profile.size()-1
 for row in count+1:
  var t := float(row)/count
  var wing := across*float(profile[row])*width
  var ridge := base.lerp(end,t)+normal*(arch*sin(t*PI))
  var edge := normal*(fold*sin(t*PI)*float(profile[row]))
  var left := ridge-wing+edge
  var right := ridge+wing*(.97+.04*sin(t*6.81))+edge
  var mid_left := ridge.lerp(left,.28)
  var mid_right := ridge.lerp(right,.29)
  var current := PackedVector3Array([left,mid_left,ridge,mid_right,right])
  if row>0:
   var shade := tone.darkened(.14*(1.0-t))
   for strip in 4:
    var tint := shade.lightened(.10*(1.0-t)) if strip in [1,2] else shade
    Forms.triangle(surface,previous[strip],current[strip],current[strip+1],tint)
    Forms.triangle(surface,previous[strip],current[strip+1],previous[strip+1],tint)
  previous = current
