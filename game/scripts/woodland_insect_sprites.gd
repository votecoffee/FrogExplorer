extends RefCounted

const STRIDER_STROKES := 3
const STRIDER_FRAMES := STRIDER_STROKES*2

static var swallowtail_textures: Dictionary[bool, ImageTexture] = {}
static var strider_texture: ImageTexture
static var woodland_textures: Dictionary[bool, ImageTexture] = {}

static func swallowtail_wing(canadian := false) -> ImageTexture:
 if swallowtail_textures.has(canadian):
  return swallowtail_textures[canadian]
 const SIZE := 144
 var fore := PackedVector2Array([
  Vector2(.063,.49),Vector2(.19,.30),Vector2(.42,.10),Vector2(.78,.036),
  Vector2(.95,.072),Vector2(.92,.23),Vector2(.80,.45),Vector2(.64,.55),Vector2(.30,.58)])
 var hind := PackedVector2Array([
  Vector2(.045,.50),Vector2(.45,.43),Vector2(.74,.47),Vector2(.79,.58),
  Vector2(.74,.67),Vector2(.63,.72),Vector2(.63,.80),Vector2(.55,.82),
  Vector2(.47,.97),Vector2(.42,.98),Vector2(.45,.82),Vector2(.29,.79),
  Vector2(.19,.72),Vector2(.10,.62)])
 fore = _round_outline(fore)
 hind = _round_outline(hind)
 var image := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGBA8)
 for y in SIZE:
  for x in SIZE:
   var point := (Vector2(x,y)+Vector2.ONE*.5)/SIZE
   var color := Color.TRANSPARENT
   if Geometry2D.is_point_in_polygon(point,hind):
    color = _paint_wing(point,hind,Vector2(.17,.55),true,canadian)
   if Geometry2D.is_point_in_polygon(point,fore):
    color = _paint_wing(point,fore,Vector2(.18,.51),false,canadian)
   image.set_pixel(x,y,_wing_scales(color,point))
 image.fix_alpha_edges()
 image.generate_mipmaps()
 swallowtail_textures[canadian] = ImageTexture.create_from_image(image)
 return swallowtail_textures[canadian]

static func _paint_wing(point: Vector2, edge: PackedVector2Array, hinge: Vector2, hind: bool, canadian: bool) -> Color:
 var delta := point-hinge
 var border := INF
 for index in edge.size():
  var near := Geometry2D.get_closest_point_to_segment(point,edge[index],edge[(index+1)%edge.size()])
  border = minf(border,point.distance_to(near))
 var golden := Color("#eab43f").lerp(Color("#fff1a0"),smoothstep(.11,.72,delta.length()))
 if canadian:
  golden = golden.lerp(Color("#efd986"),.42)
 var angle := delta.angle()
 var vein := absf(sin(angle*13.0))
 golden = golden.darkened(.17*(1.0-smoothstep(.0,.10,vein)))
 var dark := Color("#272427")
 var boundary := (.033 if hind else .055) if canadian else (.026 if hind else .045)
 if hind and canadian and point.x<.23+.33*(point.y-.50):
  return dark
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
  var stripe_width := .31 if canadian else .19
  if stripes<stripe_width+.32*taper and point.y<.51-point.x*.14:
   return dark
 if hind and Vector2((point.x-.391)*1.3,point.y-.744).length()<.026:
  return Color("#e28a41")
 return golden

static func strider_sheet() -> ImageTexture:
 if strider_texture!=null:
  return strider_texture
 const SIZE := 104
 var image := Image.create_empty(SIZE*STRIDER_FRAMES,SIZE,false,Image.FORMAT_RGBA8)
 var ink := Color("#302b29")
 for frame in STRIDER_FRAMES:
  var pose := frame%STRIDER_STROKES
  var in_air := frame>=STRIDER_STROKES
  var bend := 0.12*float(pose-1)
  var strokes: Array[PackedVector2Array] = []
  var reaches := [.21,.39,.34]
  var angles := [.22,.51+bend,.79-bend*.38]
  var tuck := .80 if in_air else 1.0
  for side: float in [-1.0,1.0]:
   for leg in 3:
    var base := Vector2(.50+side*.028,.40+leg*.091)
    var tip := Vector2(.50+side*float(reaches[leg])*tuck,angles[leg])
    var elbow := base.lerp(tip,.59)+Vector2(0,-.044-.028*leg)
    strokes.append(PackedVector2Array([base,elbow,tip]))
  for y in SIZE:
   for x in SIZE:
    var point := (Vector2(x,y)+Vector2.ONE*.5)/SIZE
    var color := Color.TRANSPARENT
    var body := (point-Vector2(.50,.515))/Vector2(.045,.162)
    if body.length_squared()<1.0:
     var arch := sqrt(1.0-body.length_squared())
     color = ink.lerp(Color("#817053"),arch*(.57-.27*body.x))
    if point.distance_to(Vector2(.50,.325))<.036:
     color = ink
    for index in strokes.size():
     var stroke := strokes[index]
     var paddling := index%3==1
     var distance := _distance_to_leg(point,stroke[0],stroke[1],stroke[2])
     var width := .009 if paddling else .007
     if distance<width+.004:
      var joint := clampf(1.0-point.distance_to(stroke[1])*11.0,0.0,1.0)
      var tone := ink.lightened(joint*.12)
      tone.a = 1.0-smoothstep(width-.004,width+.004,distance)
      color = color.blend(tone)
     elif paddling and not in_air and color.a<.1:
      var ring := absf(point.distance_to(stroke[2])-(.026+.009*pose))
      color = Color(.52,.72,.72,.46*(1.0-smoothstep(.003,.010,ring)))
    image.set_pixel(frame*SIZE+x,y,color)
 image.fix_alpha_edges()
 image.generate_mipmaps()
 strider_texture = ImageTexture.create_from_image(image)
 return strider_texture

static func _distance_to_leg(point: Vector2, base: Vector2, elbow: Vector2, tip: Vector2) -> float:
 var a := Geometry2D.get_closest_point_to_segment(point,base,elbow)
 var b := Geometry2D.get_closest_point_to_segment(point,elbow,tip)
 return minf(point.distance_to(a),point.distance_to(b))

static func woodland_wing(luna: bool) -> ImageTexture:
 if woodland_textures.has(luna):
  return woodland_textures[luna]
 const SIZE := 160
 var fore := PackedVector2Array([
  Vector2(.046,.51),Vector2(.21,.30),Vector2(.49,.111),Vector2(.81,.058),
  Vector2(.96,.092),Vector2(.934,.223),Vector2(.814,.399),Vector2(.637,.525),Vector2(.32,.575)])
 var hind := PackedVector2Array([
  Vector2(.038,.50),Vector2(.34,.441),Vector2(.63,.458),Vector2(.77,.549),
  Vector2(.742,.676),Vector2(.63,.763),Vector2(.46,.815),Vector2(.27,.793),Vector2(.114,.676)])
 if luna:
  hind = PackedVector2Array([
   Vector2(.05,.53),Vector2(.40,.42),Vector2(.68,.50),Vector2(.75,.603),
   Vector2(.675,.703),Vector2(.632,.812),Vector2(.560,.908),Vector2(.454,.974),
   Vector2(.379,.972),Vector2(.435,.935),Vector2(.504,.861),Vector2(.538,.782),
   Vector2(.485,.747),Vector2(.374,.758),Vector2(.20,.705),Vector2(.11,.621)])
 fore = _round_outline(fore)
 hind = _round_outline(hind)
 var image := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGBA8)
 for y in SIZE:
  for x in SIZE:
   var point := (Vector2(x,y)+Vector2.ONE*.5)/SIZE
   var color := Color.TRANSPARENT
   if Geometry2D.is_point_in_polygon(point,hind):
    color = _woodland_pattern(point,hind,luna,true)
   if Geometry2D.is_point_in_polygon(point,fore):
    color = _woodland_pattern(point,fore,luna,false)
   image.set_pixel(x,y,_wing_scales(color,point))
 image.fix_alpha_edges()
 image.generate_mipmaps()
 var texture := ImageTexture.create_from_image(image)
 woodland_textures[luna] = texture
 return texture

static func _woodland_pattern(point: Vector2, edge: PackedVector2Array, luna: bool, hind: bool) -> Color:
 var margin := INF
 for index in edge.size():
  var near := Geometry2D.get_closest_point_to_segment(point,edge[index],edge[(index+1)%edge.size()])
  margin = minf(margin,point.distance_to(near))
 var wing_base := Vector2(.12,.50)
 var vein := (point-wing_base).angle()
 if luna:
  var tone := Color("#91b67a").lerp(Color("#c2d699"),smoothstep(.13,.75,point.x))
  if not hind and point.y<.51-.41*point.x:
   tone = Color("#804d54").lerp(tone,smoothstep(.010,.027,margin))
  var eyespot := Vector2(.526,.595) if hind else Vector2(.574,.327)
  var ray := (point-eyespot).rotated(.39)/Vector2(.050,.032)
  var eye := ray.length()
  var rim := Color("#85685a").lerp(Color("#687a46"),smoothstep(.61,.88,eye))
  var center := Color("#e0d8a3").lerp(rim,smoothstep(.43,.61,eye))
  tone = center.lerp(tone,smoothstep(.87,1.07,eye))
  return tone.darkened(.13*(1.0-smoothstep(.01,.14,absf(sin(vein*14.0+.9*point.x)))))
 var dark := Color("#272023")
 var copper := Color("#a83f1f").lerp(Color("#d5782f"),smoothstep(.10,.81,point.x))
 var border_width := .039+.027*smoothstep(.45,.84,point.x)
 var pigment := smoothstep(border_width-.004,border_width+.006,margin)
 var direction := vein+(.21 if hind else -.09)*point.x
 var veins := absf(sin(direction*(11.0 if hind else 9.2)))
 var main_veins := smoothstep(.057,.171,veins)
 var fork := absf(sin(direction*19.6+point.x*3.9))
 var branches := lerpf(1.0,smoothstep(.026,.092,fork),smoothstep(.38,.71,point.x))
 var ivory := Color("#f3e7ca")
 var dots := absf(sin(vein*29.0+point.x*16.3))
 var inner_dots := absf(sin(vein*24.0+point.x*13.3+1.25))
 var speckles := smoothstep(.76,.96,dots)*(1.0-smoothstep(.004,.011,absf(margin-.014)))
 speckles += smoothstep(.87,.99,inner_dots)*(1.0-smoothstep(.003,.011,absf(margin-.037)))
 var band := dark.lerp(ivory,clampf(speckles,0.0,1.0))
 return band.lerp(dark.lerp(copper,main_veins*branches),pigment)

static func _wing_scales(color: Color, point: Vector2) -> Color:
 var grain := fposmod(sin(point.dot(Vector2(1817.21,1999.64)))*946.539,1.0)
 var ridges := sin((point.y+.37*point.x)*723.0)
 var tone := color*(.938+.092*grain+.024*ridges)
 tone.a = color.a
 return tone

static func _round_outline(points: PackedVector2Array) -> PackedVector2Array:
 var outline := PackedVector2Array()
 for index in points.size():
  var previous := points[index-1]
  var current := points[index]
  var next := points[(index+1)%points.size()]
  outline.append(previous.lerp(current,.82))
  outline.append(current.lerp(next,.18))
 return outline
