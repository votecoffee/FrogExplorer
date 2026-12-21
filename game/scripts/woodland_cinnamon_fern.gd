extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPORE_MARK := -1.74
const WOOL := Color("#bdab88")

static func grow(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 var count := 5 if variant==2 else 6+variant
 for index in count:
  var direction := _radial(phase+TAU*(index+rng.randf_range(-.21,.21))/count)
  var vigor := rng.randf_range(.87,1.10)*(.69 if variant==2 else 1.0)
  _green_frond(surface,direction,vigor,index%3==0,rng)
 if variant==2:
  _fiddlehead(surface,_radial(phase+.71),.96)
  _fiddlehead(surface,_radial(phase+3.86),.79)
 else:
  for index in 2+variant:
   var direction := _radial(phase+TAU*(index+.12)/(2+variant))
   _spore_frond(surface,direction,rng.randf_range(.49,.64),.86+.13*rng.randf())

static func _radial(angle: float) -> Vector3:
 return Vector3(cos(angle),0,sin(angle))

static func _green_axis(direction: Vector3, t: float, reach: float, rise: float) -> Vector3:
 var bend := direction.cross(Vector3.UP)*(.11*reach*t*t)
 return direction*(.025+reach*pow(t,1.79))+bend+Vector3.UP*(rise*sin(t*2.37)-.023)

static func _green_frond(surface: SurfaceTool, direction: Vector3, vigor: float,
 upright: bool, rng: RandomNumberGenerator) -> void:
 var reach := vigor*(.52 if upright else .73)
 var rise := vigor*(.79 if upright else .63)
 var points := PackedVector3Array()
 var radii := PackedFloat32Array()
 for index in 19:
  var t := index/18.0
  points.append(_green_axis(direction,t,reach,rise))
  radii.append(vigor*lerpf(.0055,.0006,pow(t,.71)))
 Forms.tube(surface,points,radii,Color("#81974c"),5,.88,.06)
 var side := direction.cross(Vector3.UP)
 var tone := Color("#4d723d").lerp(Color("#6e9047"),rng.randf())
 var pairs := rng.randi_range(19,23)
 for pair in pairs:
  var rank := float(pair)/(pairs-1)
  for sign_side: float in [-1.0,1.0]:
   var t := lerpf(.26,.98,rank)+sign_side*.005*(1.0-rank)
   var base := _green_axis(direction,t,reach,rise)
   var tangent := base.direction_to(_green_axis(direction,t+.012,reach,rise))
   var outward := (side*sign_side+tangent*lerpf(.06,.61,rank)-Vector3.UP*.06).normalized()
   var length := vigor*(.082+.071*sin(rank*PI))*pow(1.0-rank,.6)
   length = maxf(.008,length*rng.randf_range(.93,1.10))
   _pinna(surface,base,outward,tangent,length,tone.lightened(rng.randf_range(-.07,.12)))
   if pair<3:
    _wool(surface,base+outward*.006-Vector3.UP*.002,tangent,outward,vigor*.010)

static func _pinna(surface: SurfaceTool, base: Vector3, outward: Vector3,
 forward: Vector3, length: float, tone: Color) -> void:
 var across := (forward-outward*forward.dot(outward)).normalized()
 var lift := outward.cross(across)
 if lift.y<0.0:
  across = -across
  lift = -lift
 var rows := 14 if length>.06 else 8
 var previous := base
 var previous_edge := PackedVector3Array([base,base])
 for index in range(1,rows+1):
  var t := float(index)/rows
  var rib := base+outward*length*t+lift*(length*.043*sin(PI*t)-length*.14*t*t)
  var edge_width := length*.136*pow(maxf(0.0,sin(PI*t)),.51)*(1.0 if index%2 else .29)
  var cuff := rib+outward*length*(.046 if index%2 else 0.0)-lift*edge_width*.33
  var edge := PackedVector3Array([cuff-across*edge_width,cuff+across*edge_width*.93])
  var from_t := float(index-1)/rows
  var old_uv := Vector2(.5,from_t)
  var rib_uv := Vector2(.5,t)
  var left_uv := Vector2(0,t)
  var right_uv := Vector2(1,t)
  Forms.leaf_triangle(surface,previous,rib,edge[0],old_uv,rib_uv,left_uv,tone)
  Forms.leaf_triangle(surface,previous,edge[1],rib,old_uv,right_uv,rib_uv,tone.darkened(.075))
  if index>1:
   Forms.leaf_triangle(surface,previous,edge[0],previous_edge[0],old_uv,left_uv,Vector2(0,from_t),tone)
   Forms.leaf_triangle(surface,previous,previous_edge[1],edge[1],old_uv,Vector2(1,from_t),right_uv,tone.darkened(.075))
  previous = rib
  previous_edge = edge

static func _spore_frond(surface: SurfaceTool, ray: Vector3, height: float, maturity: float) -> void:
 var foot := ray*.025-Vector3.UP*.020
 var top := foot+Vector3.UP*height+ray*.09
 var mid := foot.lerp(top,.55)-ray*.018
 var points := PackedVector3Array([foot,mid,top])
 var axis := mid.direction_to(top)
 Forms.tube(surface,points,PackedFloat32Array([.0052,.0033,.0007]),Color("#867351"),6)
 for row in 16:
  var t := row/15.0
  var level := mid.lerp(top,t)
  var breadth := (1.0-.78*pow(t,2.0))*smoothstep(-.16,.25,t)
  for chamber in 3:
   var side := _radial(chamber*TAU/3.0+row*1.24)
   var bend := level+side*.016*breadth+axis*.006
   var tip := level+side*.021*breadth+axis*.016
   var tone := Color("#8d5131").lerp(Color("#a97442"),.5+.5*sin(row*2.17+chamber*1.6))
   tone = Color("#849546").lerp(tone,maturity)
   var scale := maxf(.32,breadth)
   surface.set_uv2(Vector2(.5,SPORE_MARK))
   Forms.tube(surface,PackedVector3Array([level,bend,tip]),
    PackedFloat32Array([.0055*scale,.0098*scale,.0031*scale]),tone,5,.79,.24)
   surface.set_uv2(Vector2(-1,-1))

static func _fiddlehead(surface: SurfaceTool, ray: Vector3, vigor: float) -> void:
 var center := ray*.117+Vector3.UP*(.398*vigor)
 var axis := PackedVector3Array([ray*.027-Vector3.UP*.018,ray*.044+Vector3.UP*.14*vigor,
  ray*.050+Vector3.UP*.28*vigor,center-ray*.062])
 var radii := PackedFloat32Array([.0075,.007,.0068,.0066])
 for row in range(1,23):
  var t := row/22.0
  var theta := PI-t*TAU*1.13
  axis.append(center+(ray*cos(theta)+Vector3.UP*sin(theta))*lerpf(.062,.009,t))
  radii.append(lerpf(.0066,.0025,t))
 Forms.tube(surface,axis,radii,Color("#8a9d52"),7,.96,.07)
 for row in range(1,axis.size()-1):
  var up := axis[row-1].direction_to(axis[row+1])
  _wool(surface,axis[row],up,ray.cross(Vector3.UP),.013 if row<9 else .008)

static func _wool(surface: SurfaceTool, at: Vector3, axis: Vector3, outward: Vector3, length: float) -> void:
 var across := (outward-axis*outward.dot(axis)).normalized()
 for fiber in 7:
  var ray := across.rotated(axis,fiber*TAU/7.0)
  var root := at+ray*length*.30
  var edge := ray.cross(axis)*length*.12
  var tip := at+(ray*.72+axis*(.42+.4*sin(fiber*2.4)))*length
  Forms.triangle(surface,root-edge,root+edge,tip,WOOL.darkened(.13+.11*cos(fiber*2.4)))
