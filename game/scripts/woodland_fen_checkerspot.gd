extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const INK := Color("#261f20")
const RUST := Color("#cf6730")
const IVORY := Color("#e5d8aa")
const BODY_LENGTH := .027

static func wing() -> ImageTexture:
 const SIZE := 144
 var fore := PackedVector2Array([
  Vector2(.028,.49),Vector2(.19,.32),Vector2(.44,.18),Vector2(.68,.095),
  Vector2(.93,.102),Vector2(.97,.14),Vector2(.958,.22),Vector2(.918,.29),
  Vector2(.860,.343),Vector2(.784,.395),Vector2(.72,.459),Vector2(.633,.49),Vector2(.38,.552)])
 var hind := PackedVector2Array([
  Vector2(.031,.50),Vector2(.30,.423),Vector2(.57,.433),Vector2(.716,.482),
  Vector2(.77,.548),Vector2(.753,.624),Vector2(.709,.698),Vector2(.656,.753),
  Vector2(.556,.803),Vector2(.46,.819),Vector2(.351,.815),Vector2(.251,.781),
  Vector2(.153,.721),Vector2(.081,.629)])
 var fore_orange := [
  Vector4(.901,.161,.032,.027),Vector4(.879,.233,.036,.022),Vector4(.841,.293,.035,.021),
  Vector4(.785,.348,.035,.023),Vector4(.722,.405,.037,.025),Vector4(.645,.454,.035,.023)
 ]
 var fore_cream := [
  Vector4(.796,.149,.025,.018),Vector4(.761,.210,.033,.019),Vector4(.711,.273,.031,.018),
  Vector4(.642,.331,.035,.022),Vector4(.565,.378,.030,.018),Vector4(.490,.423,.025,.019),
  Vector4(.708,.162,.020,.017),Vector4(.616,.216,.035,.014),Vector4(.542,.271,.036,.016),
  Vector4(.471,.327,.031,.019),Vector4(.356,.383,.022,.014)
 ]
 var hind_orange := [
  Vector4(.687,.511,.035,.022),Vector4(.705,.579,.036,.025),Vector4(.671,.653,.035,.023),
  Vector4(.598,.721,.035,.023),Vector4(.516,.765,.037,.023),Vector4(.414,.775,.039,.025),
  Vector4(.317,.756,.036,.023),Vector4(.229,.712,.032,.020),Vector4(.164,.663,.025,.015)
 ]
 var hind_cream := [
  Vector4(.606,.525,.029,.020),Vector4(.626,.581,.025,.019),Vector4(.572,.640,.030,.020),
  Vector4(.494,.688,.036,.020),Vector4(.404,.707,.029,.018),Vector4(.324,.684,.025,.016),
  Vector4(.532,.520,.021,.014),Vector4(.459,.550,.023,.016),Vector4(.419,.598,.033,.017),
  Vector4(.344,.621,.025,.015),Vector4(.277,.603,.022,.013)
 ]
 var source := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGBA8)
 for row in SIZE:
  for column in SIZE:
   var point := (Vector2(column,row)+Vector2.ONE*.5)/SIZE
   var color := Color.TRANSPARENT
   if Geometry2D.is_point_in_polygon(point,fore):
    color = _paint_checks(point,fore_orange,fore_cream)
   elif Geometry2D.is_point_in_polygon(point,hind):
    color = _paint_checks(point,hind_orange,hind_cream)
   source.set_pixel(column,row,color)
 source.fix_alpha_edges()
 source.generate_mipmaps()
 return ImageTexture.create_from_image(source)

static func _paint_checks(point: Vector2, orange: Array, cream: Array) -> Color:
 var tone := INK.lerp(RUST,_spots(point,orange))
 tone = tone.lerp(IVORY,_spots(point,cream))
 var scales := sin(point.x*1802.0+point.y*973.0)*sin(point.x*581.0-point.y*1390.0)
 return tone.lightened(.039*scales)

static func _spots(point: Vector2, spots: Array) -> float:
 var mask := 0.0
 for spot: Vector4 in spots:
  var delta := point-Vector2(spot.x,spot.y)
  var p := delta.rotated(.27)/Vector2(spot.z,spot.w)
  var edge := p.length()+.05*sin(p.angle()*5.0+spot.x*13.0)
  mask = maxf(mask,1.0-smoothstep(.81,1.04,edge))
 return mask

static func add_adult_legs(adult: Node3D) -> void:
 var surface := Forms.start()
 for side: float in [-1.0,1.0]:
  for z: float in [-.010,.001]:
   var hip := Vector3(side*.006,-.001,z)
   var knee := hip+Vector3(side*.005,-.004,.003)
   var foot := Vector3(side*.009,-.014,z+.008)
   Forms.tube(surface,[hip,knee,foot],[.00076,.00047,.00019],INK,5)
  var folded := Vector3(side*.006,-.001,-.018)
  Forms.tube(surface,[folded,folded+Vector3(side*.002,-.006,-.002),
   folded+Vector3(side*.003,-.007,.003)],[.00077,.00043,.00018],INK,5)
 var legs := MeshInstance3D.new()
 legs.name = "Legs"
 legs.mesh = Forms.finish(surface)
 var material := StandardMaterial3D.new()
 material.vertex_color_use_as_albedo = true
 legs.material_override = material
 legs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 adult.add_child(legs)

static func larva_segments(parent: Node3D) -> Array[MeshInstance3D]:
 var segments: Array[MeshInstance3D] = []
 var material := StandardMaterial3D.new()
 material.vertex_color_use_as_albedo = true
 material.roughness = .84
 for index in 11:
  var surface := Forms.start()
  var radius := .00155+sin(index*PI/10.0)*.00060
  var center := Vector3.UP*radius
  Forms.cluster(surface,center,Vector3(radius,radius*.90,.00156),.12*index,INK,10,6,.18)
  if index>=2 and index<10:
   var saddle := center+Vector3.UP*radius*.24
   Forms.cluster(surface,saddle,Vector3(radius*1.01,radius*.81,.00074),.12*index,RUST.darkened(.13),12,6,.10)
  if index>0:
   for ridge in 5:
    var spoke := Vector3(cos(ridge*PI/4.0),sin(ridge*PI/4.0),0.0)
    var start := center+spoke*radius*.78
    var tip := start+spoke*.00148+Vector3.BACK*.00054
    Forms.tube(surface,[start,tip],[.00030,.00004],INK,4,1.0,.01)
    for sign_z: float in [-1.0,1.0]:
     var joint := start.lerp(tip,.57)
     Forms.tube(surface,[joint,joint+spoke*.00042+Vector3.BACK*.00046*sign_z],
      [.000071,.000015],INK,3)
  var part := MeshInstance3D.new()
  part.name = "LarvalSegment_%02d"%index
  part.mesh = Forms.finish(surface)
  part.material_override = material
  part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  parent.add_child(part)
  segments.append(part)
 return segments

static func crawl(actor: Dictionary, seconds: float) -> void:
 var leaf: PackedVector3Array = actor.leaf
 var body: Node3D = actor.node
 var segments: Array[MeshInstance3D] = actor.segments
 var reach := leaf[0].distance_to(leaf[1])+leaf[1].distance_to(leaf[2])
 var age: float = seconds+actor.phase
 var travel := .69+.095*sin(age*.83)
 var face := leaf[0].direction_to(leaf[2])
 var front := _leaf_contact(leaf,travel)
 body.position = front
 for index in segments.size():
  var wave := sin(age*10.2-index*.64)
  var across_leaf := travel-index*BODY_LENGTH/(reach*segments.size())
  var at := _leaf_contact(leaf,clampf(across_leaf,.033,.965))
  segments[index].position = at-front+Vector3.UP*(.00072+.00065*maxf(0.0,wave))
  segments[index].basis = Basis.looking_at(face)

static func _leaf_contact(leaf: PackedVector3Array, t: float) -> Vector3:
 if t<=.39:
  return leaf[0].lerp(leaf[1],t/.39)
 return leaf[1].lerp(leaf[2],(t-.39)/.61)
