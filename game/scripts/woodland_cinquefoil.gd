extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPECIES := &"ShrubbyCinquefoil"
const BARK_UV := -1.55
const LEAFLET_UV := -1.56
const PETAL_UV := -1.57
const ACHENE_UV := -1.58
const YOUNG_BARK := Color("#847345")
const OLD_BARK := Color("#78503d")
const BLOOM := Color("#e4b42e")

static func shrub(variant: int, material: Material) -> ArrayMesh:
 var rng := RandomNumberGenerator.new()
 rng.seed = 481021+variant*307
 var surface := Forms.start()
 var offset := rng.randf_range(0,TAU)
 for stem in 8:
  var angle := offset+stem*TAU/8+rng.randf_range(-.39,.39)
  var ray := _ray(angle)
  var across := ray.cross(Vector3.UP)
  var spread := rng.randf_range(.075,.25)
  var rise := rng.randf_range(.22,.49)-spread*.25
  var root := ray*rng.randf_range(.010,.025)-Vector3.UP*.017
  var bend := root+ray*spread*.42+Vector3.UP*rise*.51
  var top := root+ray*spread+Vector3.UP*rise+across*rng.randf_range(-.035,.035)
  var width := rng.randf_range(.0032,.0057)
  Forms.tube(surface,[root,bend,top],[width,width*.69,width*.22],OLD_BARK,8,1.0,.14)
  _bark_strips(surface,root,bend,width,across,rng)
  for twig in 5:
   var at := bend.lerp(top,-.18+twig*.245)
   var pitch := (twig%2*2-1)*rng.randf_range(.42,1.47)
   var outward := _ray(angle+pitch)
   var length := rng.randf_range(.065,.121)*(1.0-.102*twig)
   var tip := at+outward*length+Vector3.UP*length*rng.randf_range(.46,.92)
   var joint := at.lerp(tip,.57)-Vector3.UP*.009
   Forms.tube(surface,[at,joint,tip],[.00143,.00095,.00049],YOUNG_BARK,6)
   _twig_leaves(surface,at.lerp(joint,.47),tip,angle+pitch,rng)
   if twig in [1,3]:
    var fan := _ray(angle+pitch*.42)
    var shoot := joint+fan*length*.44+Vector3.UP*length*.46
    Forms.tube(surface,[joint,shoot],[.00062,.00028],YOUNG_BARK,5)
    _twig_leaves(surface,joint,shoot,angle+pitch*.42,rng)
   if twig==1 and stem%2==0:
    _flower(surface,tip,outward,variant==2,rng)
  _twig_leaves(surface,bend.lerp(top,.32),top,angle,rng)
  var flowers := 2 if stem%3==variant else 1
  for bloom in flowers:
   var stem_tip := top+_ray(angle+.9*bloom)*(.011+.011*bloom)+Vector3.UP*(.019-.008*bloom)
   Forms.tube(surface,[top,stem_tip],[.00063,.00034],YOUNG_BARK,5)
   if variant==2 and (stem+bloom)%3!=0:
    _flower(surface,stem_tip,ray,true,rng)
   else:
    _flower(surface,stem_tip,ray,false,rng)
 surface.set_material(material)
 return Forms.finish(surface)

static func _bark_strips(surface: SurfaceTool, root: Vector3, bend: Vector3, width: float,
                         across: Vector3, rng: RandomNumberGenerator) -> void:
 var axis := root.direction_to(bend)
 for index in 9:
  var ray := across.rotated(axis,index*2.399963)
  var side := axis.cross(ray)*width*rng.randf_range(.09,.20)
  var start := rng.randf_range(.08,.67)
  var stop := minf(.98,start+rng.randf_range(.17,.42))
  var base := root.lerp(bend,start)+ray*width*lerpf(1.06,.74,start)
  var tip := root.lerp(bend,stop)+ray*width*lerpf(1.08,.79,stop)
  var lip := base.lerp(tip,.62)+ray*width*.28
  var bark := OLD_BARK.lerp(Color("#bb8b60"),rng.randf_range(.32,.91))
  _triangle(surface,base,base.lerp(tip,.3)+side,lip,bark,BARK_UV)
  _triangle(surface,lip,base.lerp(tip,.3)+side,tip,bark.darkened(.14),BARK_UV)

static func _twig_leaves(surface: SurfaceTool, start: Vector3, tip: Vector3, heading: float,
                          rng: RandomNumberGenerator) -> void:
 for node in 7:
  var t := (node+.35)/7.0
  var axis := _ray(heading+node*2.399963)
  var length := rng.randf_range(.025,.042)*(1.0-.23*t)
  var base := start.lerp(tip,t)
  var end := base+axis*length*.62+Vector3.UP*length*rng.randf_range(.12,.38)
  var crown := base.lerp(end,.84)
  var side := axis.cross(Vector3.UP)
  var tint := Color("#5e7846").lerp(Color("#8a9a63"),rng.randf_range(.12,.76))
  Forms.tube(surface,[base,base.lerp(end,.31),crown],[.00040,.00029,.00018],YOUNG_BARK,5)
  for pair in 2:
   var foot := base.lerp(end,.43+.41*pair)
   for sign_x: float in [-1.0,1.0]:
    var ray := (axis*(.46+pair*.23)+side*sign_x*(.83-pair*.25)).normalized()
    var reach := length*rng.randf_range(.40,.52)
    _leaflet(surface,foot,foot+ray*reach+Vector3.UP*reach*.20,
     length*(.075+.012*pair),tint.lightened(rng.randf_range(-.09,.09)))
  _leaflet(surface,crown,crown+axis*length*.5+Vector3.UP*length*.11,length*.102,tint)

static func _leaflet(surface: SurfaceTool, foot: Vector3, tip: Vector3, width: float, tone: Color) -> void:
 var across := foot.direction_to(tip).cross(Vector3.UP).normalized()*width
 var shoulder := foot.lerp(tip,.45)
 var near_tip := foot.lerp(tip,.79)
 var keel := foot.lerp(tip,.54)+Vector3.UP*width*.16
 for sign_x: float in [-1.0,1.0]:
  var side := across*sign_x
  var low := foot.lerp(tip,.22)+side*.66-Vector3.UP*width*.04
  var margin := shoulder+side-Vector3.UP*width*.09
  var outer := near_tip+side*.68-Vector3.UP*width*.13
  var tint := tone.lightened(.026) if sign_x>0 else tone.darkened(.029)
  _triangle(surface,foot,low,keel,tint,LEAFLET_UV)
  _triangle(surface,keel,low,margin,tint,LEAFLET_UV)
  _triangle(surface,keel,margin,outer,tint,LEAFLET_UV)
  _triangle(surface,keel,outer,tip,tint,LEAFLET_UV)

static func _flower(surface: SurfaceTool, foot: Vector3, outward: Vector3, fruit: bool,
                     rng: RandomNumberGenerator) -> void:
 var normal := (Vector3.UP+outward*rng.randf_range(.22,.93)).normalized()
 var side := normal.cross(outward).normalized()
 var scale := rng.randf_range(.82,1.19)
 var bowl := foot+normal*.0014*scale
 var offset := rng.randf_range(0,TAU)
 for index in 5:
  var ray := side.rotated(normal,offset+index*TAU/5+.62)
  var base := foot+ray*.0017*scale
  var end := base+(ray*.0037+normal*(.0028 if fruit else -.0012))*scale
  var bract := Color("#95663a") if fruit else YOUNG_BARK
  if fruit:
   var edge := base+ray*.0030*scale
   var flank := normal.cross(ray)*.00185*scale
   var lip := end+normal*.0014*scale
   var crease := base.lerp(edge,.83)
   Forms.triangle(surface,base,edge-flank,crease,bract.darkened(.19))
   Forms.triangle(surface,crease,edge-flank,lip,bract)
   Forms.triangle(surface,base,crease,edge+flank,bract)
   Forms.triangle(surface,crease,lip,edge+flank,bract.lightened(.095))
  else:
   Forms.leaflet(surface,base,end,normal.cross(ray),.00119*scale,.00025,bract)
  Forms.leaflet(surface,base-ray*.00092,end+ray*.0018,normal.cross(ray),.00043*scale,.0002,bract)
 if fruit:
  _fruit(surface,bowl,normal,side,scale)
  return
 for index in 5:
  var ray := side.rotated(normal,offset+index*TAU/5)
  _petal(surface,bowl,ray,normal,scale*rng.randf_range(.94,1.06),BLOOM.lightened(rng.randf_range(-.08,.14)))
 Forms.cluster(surface,bowl+normal*.00095,Vector3(.00225,.0017,.00225)*scale,offset,Color("#d49f2b"),9,4,.07)
 for stamen in 23:
  var radius := sqrt((stamen+.25)/23.0)*.0036*scale
  var ray := side.rotated(normal,stamen*2.399963+offset)
  var base := bowl+ray*radius*.65
  var end := bowl+ray*radius+normal*rng.randf_range(.0015,.0028)*scale
  Forms.tube(surface,[base,end],[.00017,.00010],Color("#e8ac29"),4)
  Forms.cluster(surface,end,Vector3(.00037,.00026,.00035)*scale,offset,Color("#dc9432"),5,2,.06)

static func _petal(surface: SurfaceTool, base: Vector3, ray: Vector3, normal: Vector3, scale: float,
                    tone: Color) -> void:
 var across := normal.cross(ray)
 var waist := PackedVector3Array()
 var edge := PackedVector3Array()
 for step in 9:
  var u := float(step)/4.0-1.0
  waist.append(base+(ray*.0052+across*.0045*u+normal*.00094*u*u)*scale)
  edge.append(base+(ray*(.0057+.0055*sqrt(1.0-u*u))+across*.0058*u+normal*(.0013+.0022*u*u))*scale)
 for index in 8:
  _triangle(surface,base+ray*.0007*scale,waist[index],waist[index+1],tone.darkened(.095),PETAL_UV)
  _triangle(surface,waist[index],edge[index],edge[index+1],tone,PETAL_UV)
  _triangle(surface,waist[index],edge[index+1],waist[index+1],tone,PETAL_UV)

static func _fruit(surface: SurfaceTool, base: Vector3, normal: Vector3, side: Vector3, scale: float) -> void:
 Forms.cluster(surface,base+normal*.0011,Vector3(.0021,.0018,.0021)*scale,0,Color("#86623f"),8,4,.18)
 for seed in 14:
  var ray := side.rotated(normal,seed*2.399963)
  var spread := sqrt(float(seed)/14.0)
  var at := base+(ray*spread*.0025+normal*(.0032-.0012*spread))*scale
  var tint := Color("#ac8c5e").lerp(Color("#bbaa83"),.5+.5*cos(seed*1.73))
  surface.set_uv2(Vector2(.5,ACHENE_UV))
  Forms.cluster(surface,at,Vector3(.00069,.00102,.00066)*scale,float(seed),tint,6,3,.19)
  surface.set_uv2(Vector2(-1,-1))
  for hair in 3:
   var drift := side.rotated(normal,seed+hair*TAU/3)
   _triangle(surface,at-drift*.00010,at+drift*.00014,
    at+(drift*.00075+normal*.0014)*scale,tint.lightened(.20),ACHENE_UV)

static func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
                      tone: Color, tag: float) -> void:
 var uv := Vector2(.5,tag)
 Forms.leaf_triangle(surface,a,b,c,uv,uv,uv,tone)

static func _ray(heading: float) -> Vector3:
 return Vector3(cos(heading),0,sin(heading))
