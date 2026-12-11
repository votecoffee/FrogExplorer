extends RefCounted

static func swallowtail_wing() -> ImageTexture:
 const SIZE := 104
 var fore := PackedVector2Array([
  Vector2(.063,.49),Vector2(.19,.30),Vector2(.42,.10),Vector2(.78,.036),
  Vector2(.95,.072),Vector2(.92,.23),Vector2(.80,.45),Vector2(.64,.55),Vector2(.30,.58)])
 var hind := PackedVector2Array([
  Vector2(.045,.50),Vector2(.45,.43),Vector2(.74,.47),Vector2(.79,.58),
  Vector2(.74,.67),Vector2(.63,.72),Vector2(.63,.80),Vector2(.55,.82),
  Vector2(.47,.97),Vector2(.42,.98),Vector2(.45,.82),Vector2(.29,.79),
  Vector2(.19,.72),Vector2(.10,.62)])
 var image := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGBA8)
 for y in SIZE:
  for x in SIZE:
   var point := (Vector2(x,y)+Vector2.ONE*.5)/SIZE
   var color := Color.TRANSPARENT
   if Geometry2D.is_point_in_polygon(point,hind):
    color = _paint_wing(point,hind,Vector2(.17,.55),true)
   if Geometry2D.is_point_in_polygon(point,fore):
    color = _paint_wing(point,fore,Vector2(.18,.51),false)
   image.set_pixel(x,y,color)
 image.generate_mipmaps()
 return ImageTexture.create_from_image(image)

static func _paint_wing(point: Vector2, edge: PackedVector2Array, hinge: Vector2, hind: bool) -> Color:
 var delta := point-hinge
 var border := INF
 for index in edge.size():
  var near := Geometry2D.get_closest_point_to_segment(point,edge[index],edge[(index+1)%edge.size()])
  border = minf(border,point.distance_to(near))
 var golden := Color("#eab43f").lerp(Color("#fff1a0"),smoothstep(.11,.72,delta.length()))
 var angle := delta.angle()
 var vein := absf(sin(angle*13.0))
 golden = golden.darkened(.17*(1.0-smoothstep(.0,.10,vein)))
 var dark := Color("#272427")
 var boundary := .026 if hind else .045
 if border<boundary:
  var flecks := absf(sin(angle*20.4+point.x*3.2))
  if hind and point.y>.65 and flecks>.72 and border>.009:
   return Color("#6d97ba").lerp(Color("#9bbcc9"),border/boundary)
  if not hind and flecks>.89 and border>.018:
   return golden
  return dark
 if not hind:
  var stripes := absf(sin((point.x+.36*point.y+.081*point.y*point.y)*24.5))
  var taper := 1.0-smoothstep(.24,.53,point.y)
  if stripes<.19+.32*taper and point.y<.51-point.x*.14:
   return dark
 if hind and Vector2((point.x-.391)*1.3,point.y-.744).length()<.026:
  return Color("#e28a41")
 return golden

static func strider_sheet() -> ImageTexture:
 const SIZE := 80
 const FRAMES := 3
 var image := Image.create_empty(SIZE*FRAMES,SIZE,false,Image.FORMAT_RGBA8)
 var ink := Color("#302b29")
 for frame in FRAMES:
  var bend := 0.12*float(frame-1)
  var strokes: Array[PackedVector2Array] = []
  var reaches := [.21,.39,.34]
  var angles := [.22,.51+bend,.79-bend*.38]
  for side: float in [-1.0,1.0]:
   for leg in 3:
    var base := Vector2(.50+side*.028,.40+leg*.091)
    var tip := Vector2(.50+side*float(reaches[leg]),angles[leg])
    var elbow := base.lerp(tip,.59)+Vector2(0,-.044-.028*leg)
    strokes.append(PackedVector2Array([base,elbow,tip]))
  for y in SIZE:
   for x in SIZE:
    var point := (Vector2(x,y)+Vector2.ONE*.5)/SIZE
    var color := Color.TRANSPARENT
    var body := (point-Vector2(.50,.515))/Vector2(.045,.162)
    if body.length_squared()<1.0:
     color = Color("#645740") if point.x<.493 else ink
    if point.distance_to(Vector2(.50,.325))<.036:
     color = ink
    for index in strokes.size():
     var stroke := strokes[index]
     var paddling := index%3==1
     if _distance_to_leg(point,stroke[0],stroke[1],stroke[2])<(.009 if paddling else .007):
      color = ink
     elif paddling and color.a<.1 and absf(point.distance_to(stroke[2])-(.025+.009*frame))<.008:
      color = Color(.62,.82,.80,.56)
    image.set_pixel(frame*SIZE+x,y,color)
 return ImageTexture.create_from_image(image)

static func _distance_to_leg(point: Vector2, base: Vector2, elbow: Vector2, tip: Vector2) -> float:
 var a := Geometry2D.get_closest_point_to_segment(point,base,elbow)
 var b := Geometry2D.get_closest_point_to_segment(point,elbow,tip)
 return minf(point.distance_to(a),point.distance_to(b))

static func woodland_wing(luna: bool) -> ImageTexture:
 const SIZE := 112
 var fore := PackedVector2Array([
  Vector2(.046,.51),Vector2(.21,.30),Vector2(.49,.111),Vector2(.81,.058),
  Vector2(.96,.092),Vector2(.934,.223),Vector2(.814,.399),Vector2(.637,.525),Vector2(.32,.575)])
 var hind := PackedVector2Array([
  Vector2(.038,.50),Vector2(.34,.441),Vector2(.63,.458),Vector2(.77,.549),
  Vector2(.742,.676),Vector2(.63,.763),Vector2(.46,.815),Vector2(.27,.793),Vector2(.114,.676)])
 if luna:
  hind = PackedVector2Array([
   Vector2(.05,.53),Vector2(.40,.42),Vector2(.68,.50),Vector2(.75,.603),
   Vector2(.675,.703),Vector2(.647,.815),Vector2(.504,.967),Vector2(.40,.994),
   Vector2(.44,.921),Vector2(.54,.807),Vector2(.522,.755),Vector2(.374,.759),Vector2(.20,.705),Vector2(.11,.621)])
 var image := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGBA8)
 for y in SIZE:
  for x in SIZE:
   var point := (Vector2(x,y)+Vector2.ONE*.5)/SIZE
   var color := Color.TRANSPARENT
   if Geometry2D.is_point_in_polygon(point,hind):
    color = _woodland_pattern(point,hind,luna,true)
   if Geometry2D.is_point_in_polygon(point,fore):
    color = _woodland_pattern(point,fore,luna,false)
   image.set_pixel(x,y,color)
 image.generate_mipmaps()
 return ImageTexture.create_from_image(image)

static func _woodland_pattern(point: Vector2, edge: PackedVector2Array, luna: bool, hind: bool) -> Color:
 var margin := INF
 for index in edge.size():
  var near := Geometry2D.get_closest_point_to_segment(point,edge[index],edge[(index+1)%edge.size()])
  margin = minf(margin,point.distance_to(near))
 var wing_base := Vector2(.12,.50)
 var vein := (point-wing_base).angle()
 if luna:
  var tone := Color("#96bf82").lerp(Color("#d5d8a1"),smoothstep(.13,.75,point.x))
  if margin<.018:
   return Color("#928d75") if point.y>.31 else Color("#824f5c")
  var eyespot := Vector2(.526,.595) if hind else Vector2(.574,.327)
  var ray := (point-eyespot).rotated(.39)/Vector2(.050,.032)
  if ray.length_squared()<1.0:
   return Color("#7e6658") if ray.length_squared()>.50 else Color("#e2d8a2")
  return tone.darkened(.10*sin(vein*13.0+.9*point.x))
 var dark := Color("#272023")
 if margin<.06:
  var fleck := absf(sin(vein*32.0+point.x*9.6))
  if margin>.015 and margin<.041 and fleck>.78:
   return Color("#f1e4c8")
  return dark
 var gold := Color("#cb5624").lerp(Color("#f59534"),smoothstep(.10,.81,point.x))
 if absf(sin(vein*(10.8 if hind else 8.6)+point.x*2.45))<.10:
  return dark
 return gold
