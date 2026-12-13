extends RefCounted

const SIZE := 104
const FRAMES := 4
const CRICKET := &"Cricket"
const TIGER_BEETLE := &"BeachTigerBeetle"
const WATER_BUG := &"WaterBug"
const ANT := &"Ant"
const PILLBUG := &"RolyPoly"
const WORM := &"Earthworm"
const INK := Color("#2c221f")

static var sheets: Dictionary[StringName, ImageTexture] = {}

static func sheet(kind: StringName) -> ImageTexture:
 if sheets.has(kind):
  return sheets[kind]
 var image := Image.create_empty(SIZE*FRAMES,SIZE,false,Image.FORMAT_RGBA8)
 for frame in FRAMES:
  var stride := sin(float(frame)*TAU/FRAMES)
  match kind:
   CRICKET: _cricket(image,frame,stride)
   TIGER_BEETLE: _tiger_beetle(image,frame,stride)
   WATER_BUG: _water_bug(image,frame,stride)
   ANT: _ant(image,frame,stride)
   PILLBUG: _pillbug(image,frame,stride)
   WORM: _worm(image,frame)
 image.fix_alpha_edges()
 image.generate_mipmaps()
 var texture := ImageTexture.create_from_image(image)
 sheets[kind] = texture
 return texture

static func _tiger_beetle(image: Image, frame: int, stride: float) -> void:
 var cream := Color("#d0b089")
 var bronze := Color("#775438")
 for side: float in [-1.0,1.0]:
  for pair in 3:
   var y := .39+pair*.13
   var swing := stride*side*(.072 if pair%2==0 else -.072)
   _leg(image,frame,Vector2(.5+side*.07,y),Vector2(.5+side*.26,y-.03),
    Vector2(.5+side*.38,y+.02+swing),.013,bronze.darkened(.24))
  _leg(image,frame,Vector2(.5+side*.06,.24),Vector2(.5+side*.17,.11),
   Vector2(.5+side*.28,.06),.009,INK)
 _oval(image,frame,Vector2(.5,.606),Vector2(.145,.229),0.0,bronze)
 for side: float in [-1.0,1.0]:
  _oval(image,frame,Vector2(.5+side*.083,.61),Vector2(.048,.181),side*.10,bronze.lightened(.12))
  _line(image,frame,Vector2(.5+side*.082,.423),Vector2(.5+side*.127,.50),.021,cream)
  _leg(image,frame,Vector2(.5+side*.139,.561),Vector2(.5+side*.073,.60),
   Vector2(.5+side*.102,.65),.021,cream)
  _line(image,frame,Vector2(.5+side*.119,.744),Vector2(.5+side*.066,.802),.024,cream)
 _line(image,frame,Vector2(.5,.388),Vector2(.5,.813),.009,INK)
 _oval(image,frame,Vector2(.5,.383),Vector2(.108,.075),0.0,bronze.darkened(.22))
 _oval(image,frame,Vector2(.5,.284),Vector2(.124,.080),0.0,bronze.darkened(.17))
 for side: float in [-1.0,1.0]:
  _oval(image,frame,Vector2(.5+side*.096,.275),Vector2(.039,.044),0.0,INK)
  _line(image,frame,Vector2(.5+side*.052,.23),Vector2(.5+side*.018,.169),.021,cream.darkened(.24))

static func _cricket(image: Image, frame: int, stride: float) -> void:
 for side: float in [-1.0,1.0]:
  _leg(image,frame,Vector2(.5+side*.082,.41),Vector2(.5+side*.195,.39),Vector2(.5+side*.229,.28+side*stride*.048),.014,INK)
  _leg(image,frame,Vector2(.5+side*.091,.52),Vector2(.5+side*.201,.56),Vector2(.5+side*.279,.58-side*stride*.046),.015,INK)
  _line(image,frame,Vector2(.5+side*.073,.62),Vector2(.5+side*.234,.57+side*stride*.035),.047,Color("#52453a"))
  _leg(image,frame,Vector2(.5+side*.23,.57+side*stride*.035),Vector2(.5+side*.26,.76),Vector2(.5+side*.32,.90+side*stride*.042),.015,INK)
  var shank := Vector2(.5+side*.23,.57+side*stride*.035)
  for spine in 3:
   var base := shank.lerp(Vector2(.5+side*.26,.76),.31+.19*spine)
   _line(image,frame,base,base+Vector2(side*.042,-.025),.0055,Color("#685545"))
  _leg(image,frame,Vector2(.5+side*.048,.25),Vector2(.5+side*.15,.13),Vector2(.5+side*.19,.024),.008,INK)
 _oval(image,frame,Vector2(.5,.58),Vector2(.125,.224),0.0,Color("#403831"))
 _oval(image,frame,Vector2(.474,.571),Vector2(.080,.190),-.10,Color("#695548"))
 _line(image,frame,Vector2(.49,.428),Vector2(.52,.766),.008,Color("#322823"))
 for side: float in [-1.0,1.0]:
  _line(image,frame,Vector2(.5+side*.039,.43),Vector2(.5+side*.084,.59),.006,Color("#806656"))
  _line(image,frame,Vector2(.5+side*.084,.59),Vector2(.5+side*.060,.741),.005,Color("#59453b"))
 _oval(image,frame,Vector2(.5,.341),Vector2(.114,.084),0.0,Color("#2d2824"))
 _oval(image,frame,Vector2(.5,.255),Vector2(.086,.082),0.0,INK)
 _oval(image,frame,Vector2(.437,.246),Vector2(.016,.025),0.0,Color("#98926e"))
 _oval(image,frame,Vector2(.563,.246),Vector2(.016,.025),0.0,Color("#98926e"))
 for eye: float in [.437,.563]:
  _oval(image,frame,Vector2(eye,.246),Vector2(.012,.019),0.0,Color("#211e1d"))

static func _water_bug(image: Image, frame: int, stride: float) -> void:
 for side: float in [-1.0,1.0]:
  _line(image,frame,Vector2(.5+side*.090,.334),Vector2(.5+side*.229,.229+stride*side*.037),.041,Color("#554936"))
  _leg(image,frame,Vector2(.5+side*.23,.229+stride*side*.037),Vector2(.5+side*.208,.117),Vector2(.5+side*.111,.157),.018,INK)
  _leg(image,frame,Vector2(.5+side*.14,.467),Vector2(.5+side*.268,.481),Vector2(.5+side*.327,.433-stride*side*.072),.018,Color("#504334"))
  _line(image,frame,Vector2(.5+side*.128,.583),Vector2(.5+side*.249,.644),.021,Color("#5d513b"))
  _line(image,frame,Vector2(.5+side*.249,.644),Vector2(.5+side*.385,.732+stride*side*.095),.028,Color("#473e32"))
 _oval(image,frame,Vector2(.5,.530),Vector2(.179,.290),0.0,Color("#52483a"))
 _oval(image,frame,Vector2(.5,.527),Vector2(.151,.258),0.0,Color("#78674e"))
 for side: float in [-1.0,1.0]:
  var wing := Color("#645540")
  _line(image,frame,Vector2(.5+side*.098,.367),Vector2(.5+side*.138,.502),.009,wing)
  _line(image,frame,Vector2(.5+side*.138,.502),Vector2(.5+side*.094,.679),.009,wing)
  _line(image,frame,Vector2(.5+side*.094,.679),Vector2(.5,.783),.009,wing)
 _line(image,frame,Vector2(.5,.338),Vector2(.5,.785),.010,Color("#3d322a"))
 _oval(image,frame,Vector2(.50,.302),Vector2(.130,.117),0.0,Color("#635446"))
 _oval(image,frame,Vector2(.420,.252),Vector2(.036,.040),0.0,INK)
 _oval(image,frame,Vector2(.580,.252),Vector2(.036,.040),0.0,INK)

static func _ant(image: Image, frame: int, stride: float) -> void:
 var chest := Color("#47312a")
 for side: float in [-1.0,1.0]:
  for leg in 3:
   var kick := side*stride*(1.0 if leg%2==0 else -1.0)*.072
   var y := .35+.131*leg
   _leg(image,frame,Vector2(.5+side*.06,y),Vector2(.5+side*(.20+.03*leg),y-.035),
    Vector2(.5+side*.343,y+.115-.067*leg+kick),.015,INK)
  _leg(image,frame,Vector2(.5+side*.06,.206),Vector2(.5+side*.16,.082),Vector2(.5+side*.255,.128),.013,INK)
 _oval(image,frame,Vector2(.5,.725),Vector2(.121,.172),0.0,Color("#41302b"))
 _oval(image,frame,Vector2(.5,.549),Vector2(.029,.059),0.0,INK)
 _oval(image,frame,Vector2(.5,.555),Vector2(.035,.025),0.0,chest)
 _oval(image,frame,Vector2(.5,.444),Vector2(.080,.107),0.0,chest)
 _oval(image,frame,Vector2(.5,.271),Vector2(.101,.112),0.0,Color("#3a2a24"))
 for side: float in [-1.0,1.0]:
  _oval(image,frame,Vector2(.5+side*.080,.249),Vector2(.018,.023),0.0,INK)

static func _pillbug(image: Image, frame: int, stride: float) -> void:
 if frame==3:
  _oval(image,frame,Vector2(.50,.50),Vector2(.252,.258),0.0,Color("#41434a"))
  for band in 5:
   _oval(image,frame,Vector2(.48+band*.016,.37+band*.057),Vector2(.183-band*.027,.077),band*.23,Color("#68666c").lightened(.036*band))
  return
 for side: float in [-1.0,1.0]:
  for leg in 7:
   var y := .27+leg*.071
   var kick := side*stride*(1.0 if leg%2==0 else -1.0)*.029
   _line(image,frame,Vector2(.5+side*.118,y),Vector2(.5+side*.236,y+.045+kick),.017,Color("#333139"))
  _leg(image,frame,Vector2(.5+side*.048,.213),Vector2(.5+side*.117,.123),
   Vector2(.5+side*.141,.088),.013,Color("#333139"))
 _oval(image,frame,Vector2(.50,.505),Vector2(.197,.320),0.0,Color("#41434a"))
 for band in 8:
  var width := .168+.028*sin(band*PI/7.0)
  var center := Vector2(.5,.224+band*.071)
  _oval(image,frame,center+Vector2(0,.012),Vector2(width,.050),0.0,Color("#36363e"))
  _oval(image,frame,center,Vector2(width,.049),0.0,Color("#57565e").lightened(.035*sin(band*.93)))

static func _worm(image: Image, frame: int) -> void:
 var points := PackedVector2Array()
 var phase := float(frame)*TAU/FRAMES
 const SEGMENTS := 32
 for index in SEGMENTS+1:
  var t := float(index)/SEGMENTS
  points.append(Vector2(.5+.146*sin(t*5.7-phase),.12+t*(.68+.127*sin(phase))))
 for index in range(1,points.size()):
  var t := float(index)/SEGMENTS
  var collar := t>.27 and t<.40
  var thickness := lerpf(.043,.018,t)*lerpf(.79,1.0,smoothstep(0.0,.15,t))
  var tone := Color("#ad7468") if index%2==0 else Color("#a36b60")
  if collar:
   tone = Color("#c2937f")
   thickness *= 1.12
  _line(image,frame,points[index-1],points[index],thickness,tone)

static func _leg(image: Image, frame: int, hip: Vector2, knee: Vector2, foot: Vector2, width: float, color: Color) -> void:
 _line(image,frame,hip,knee,width,color)
 _line(image,frame,knee,foot,width*.67,color)

static func _line(image: Image, frame: int, a: Vector2, b: Vector2, width: float, color: Color) -> void:
 var delta := b-a
 _oval(image,frame,(a+b)*.5,Vector2(delta.length()*.63+width*.3,width),delta.angle(),color)

static func _oval(image: Image, frame: int, center: Vector2, radii: Vector2, angle: float, color: Color) -> void:
 var facing := Vector2.from_angle(angle)
 var across := Vector2(-facing.y,facing.x)
 var extent := Vector2(Vector2(facing.x*radii.x,across.x*radii.y).length(),
  Vector2(facing.y*radii.x,across.y*radii.y).length())+Vector2.ONE/SIZE
 var lo := Vector2i(((center-extent)*SIZE).floor()).clamp(Vector2i.ZERO,Vector2i.ONE*(SIZE-1))
 var hi := Vector2i(((center+extent)*SIZE).ceil()).clamp(Vector2i.ZERO,Vector2i.ONE*(SIZE-1))
 for y in range(lo.y,hi.y+1):
  for x in range(lo.x,hi.x+1):
   var at := (Vector2(x,y)+Vector2.ONE*.5)/SIZE-center
   var elliptical := Vector2(at.dot(facing),at.dot(across))/radii
   var radius := elliptical.length()
   var coverage := clampf((1.0-radius)*minf(radii.x,radii.y)*SIZE+.5,0,1)
   if coverage<=0.0:
    continue
   var dome := sqrt(maxf(0.0,1.0-radius*radius))
   var light := .78+.27*dome-.09*(at.x/extent.x+at.y/extent.y)
   var grain := .92+.15*fposmod(sin(float(x*329+y*197))*1973.847,1.0)
   var tint := color*(light*grain)
   tint.a = color.a*coverage
   var pixel := frame*SIZE+x
   image.set_pixel(pixel,y,image.get_pixel(pixel,y).blend(tint))
