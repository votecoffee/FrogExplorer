extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")

# Profile components are base radius, trunk height, end taper, and half a facet angle.
static func birch(trunk: Vector4, rng: RandomNumberGenerator) -> ArrayMesh:
 var bark := Forms.start()
 var phase := rng.randf_range(0,TAU)
 for index in 24:
  var height := lerpf(.48,trunk.y*.90,(index+rng.randf_range(0.0,.85))/24.0)
  var angle := phase+index*2.39996+rng.randf_range(-.42,.42)
  var span := rng.randf_range(.057,.182)
  var curl := rng.randf_range(.006,.018)
  var arc := rng.randf_range(1.46,3.52)
  var slope := rng.randf_range(-.025,.025)
  var outer := PackedVector3Array()
  var inner := PackedVector3Array()
  for row in 8:
   var t := row/7.0
   for col in 7:
    var u := col/6.0
    var across := u-.5
    var tear := sin(u*11.6+phase)*.005+sin(u*27.0+index*1.3)*.0032
    var roll := t*arc*(.72+.27*sin(u*PI)+.14*sin(u*7.5+index))
    var attachment := height+slope*across+.24*tear
    var y := attachment+sin(roll)*curl+tear*t
    var lift := (1.0-cos(roll))*curl+.0008
    var width := 1.0-(.11+.086*sin(index*4.1))*t
    var heading := angle+across*span*width/_bole_radius(trunk,attachment)
    outer.append(_on_bole(trunk,heading,y,lift))
    var thickness := .00085
    inner.append(_on_bole(trunk,heading,y+sin(roll)*thickness,lift-cos(roll)*thickness))
  var paper := Color("#cec6b1").lightened(rng.randf_range(-.06,.14))
  var uv_size := Vector2(span*1.50,curl*arc*1.4)
  _shell(bark,outer,inner,7,paper,Color("#a08063").lightened(rng.randf_range(-.12,.13)),uv_size,phase+index)
 return Forms.finish(bark)

static func hickory(trunk: Vector4, rng: RandomNumberGenerator) -> ArrayMesh:
 var bark := Forms.start()
 var phase := rng.randf_range(0,TAU)
 for lane in 14:
  var angle := phase+lane*TAU/14.0+rng.randf_range(-.098,.098)
  var height := rng.randf_range(.25,.76)
  while height+.24<trunk.y*.94:
   var length := minf(rng.randf_range(.34,.96),trunk.y*.94-height)
   var width := rng.randf_range(.145,.409)
   var lean := rng.randf_range(-.14,.14)
   var bottom := rng.randf_range(.006,.053)
   var top := rng.randf_range(.006,.051)
   var heading := angle+rng.randf_range(-.052,.052)
   _hickory_plate(bark,trunk,Vector2(heading,height),Vector2(width,length),Vector3(lean,bottom,top),rng)
   height += length+rng.randf_range(.032,.19)
 return Forms.finish(bark)

static func sycamore(trunk: Vector4, rng: RandomNumberGenerator) -> ArrayMesh:
 var bark := Forms.start()
 var turn := rng.randf_range(0,TAU)
 var colors := [Color("#a59070"),Color("#858776"),Color("#746a5d")]
 for index in 19:
  var station := (index+rng.randf_range(.16,.81))/19.0
  var height := trunk.y*lerpf(.24,.87,station)
  var angle := turn+index*2.399963+rng.randf_range(-.27,.27)
  var width := rng.randf_range(.057,.162)
  var length := rng.randf_range(.073,.224)
  var phase := rng.randf_range(0,TAU)
  var curl := rng.randf_range(.011,.025)
  var side := -1.0 if index%2==0 else 1.0
  var outer := PackedVector3Array()
  var inner := PackedVector3Array()
  for row in 7:
   var t := row/6.0
   var span := .45+.55*pow(sin(PI*t),.57)
   for column in 6:
    var u := column/5.0
    var edge := .5+side*(u-.5)
    var skew := .18*sin(PI*t+phase)+.055*sin(19.0*t+phase+u*3.0)
    var y := height+length*(t-.5+.066*sin(u*9.2+phase))
    var heading := angle+width*((u-.5)*span+skew)/_bole_radius(trunk,y)
    var lift := .0014+curl*pow(edge,2.45)*(.30+.70*sin(PI*t))+.005*sin(PI*u)*t*t
    outer.append(_on_bole(trunk,heading,y,lift))
    inner.append(_on_bole(trunk,heading,y,lift-.0019))
  var tone: Color = colors[index%colors.size()]
  var sample := tone.lightened(rng.randf_range(-.06,.10))
  _shell(bark,outer,inner,6,sample,Color("#b29373"),Vector2(width,length)*1.7,phase)
 return Forms.finish(bark)

static func _hickory_plate(surface: SurfaceTool, trunk: Vector4, root: Vector2,
                           size: Vector2, shape: Vector3, rng: RandomNumberGenerator) -> void:
 var outer := PackedVector3Array()
 var inner := PackedVector3Array()
 var phase := rng.randf_range(0,TAU)
 for row in 10:
  var t := row/9.0
  var lift := shape.y*pow(1.0-smoothstep(0.0,.43,t),1.8)+shape.z*pow(smoothstep(.57,1.0,t),1.7)
  var taper := .56+.44*pow(sin(t*PI),.38)
  for col in 5:
   var u := col/4.0
   var fissure := .016*sin(t*13.0+phase+u*3.0)+.006*cos(t*38.0+u*5.0)
   var twist := shape.x*(t+.12*sin(t*TAU))
   var heading := root.x+twist+(u-.5)*size.x*taper+fissure
   var chip := (.014*sin(u*16.5+phase)+.007*cos(u*29.0+phase)) * (1.0-pow(sin(PI*t),.27))
   var height := root.y+t*size.y+chip
   var relief := lift*(.68+.32*sin(u*3.9+phase))+.004*sin(u*PI)+.0017
   outer.append(_on_bole(trunk,heading,height,relief))
   inner.append(_on_bole(trunk,heading,height,relief-.0045))
 var face := Color("#8d877b").lightened(rng.randf_range(-.12,.12))
 var uv_size := Vector2(size.x*trunk.x*2.9,size.y*1.03)
 _shell(surface,outer,inner,5,face,Color("#51483d"),uv_size,phase)

static func _bole_radius(trunk: Vector4, height: float) -> float:
 return trunk.x*lerpf(1.0,trunk.z,clampf(height/trunk.y,0.0,1.0))

static func _on_bole(trunk: Vector4, angle: float, height: float, lift: float) -> Vector3:
 var radius := Forms.trunk_facet_radius(_bole_radius(trunk,height),angle,trunk.w)+lift
 return Vector3(cos(angle)*radius,height,sin(angle)*radius)

static func _shell(surface: SurfaceTool, outer: PackedVector3Array, inner: PackedVector3Array,
                   columns: int, face: Color, lining: Color, uv_size: Vector2, phase: float) -> void:
 @warning_ignore("integer_division")
 var rows := outer.size()/columns
 var uv := PackedVector2Array()
 var start := Vector2(phase*.71,phase*.34)
 for row in rows:
  for col in columns:
   uv.append(start+Vector2(float(col)/(columns-1),1.0-float(row)/(rows-1))*uv_size)
 surface.set_color(face)
 _skin(surface,outer,uv,columns,rows,false)
 surface.set_color(lining)
 _skin(surface,inner,uv,columns,rows,true)
 surface.set_color(face.lerp(lining,.36))
 for row in range(rows-1):
  var left := row*columns
  var right := left+columns-1
  _rim(surface,outer,inner,uv,left+columns,left)
  _rim(surface,outer,inner,uv,right,right+columns)
 for col in range(columns-1):
  _rim(surface,outer,inner,uv,col,col+1)
  var end := (rows-1)*columns+col
  _rim(surface,outer,inner,uv,end+1,end)

static func _skin(surface: SurfaceTool, points: PackedVector3Array, uv: PackedVector2Array,
                  columns: int, rows: int, flipped: bool) -> void:
 for row in range(rows-1):
  for column in range(columns-1):
   var a := row*columns+column
   var b := a+columns
   var order := [a,b,a+1,a+1,b,b+1] if flipped else [a,a+1,b,a+1,b+1,b]
   for index: int in order:
    surface.set_uv(uv[index])
    surface.add_vertex(points[index])

static func _rim(surface: SurfaceTool, outer: PackedVector3Array, inner: PackedVector3Array,
                  uv: PackedVector2Array, a: int, b: int) -> void:
 surface.set_uv(uv[a])
 surface.add_vertex(outer[a])
 surface.add_vertex(inner[a])
 surface.set_uv(uv[b])
 surface.add_vertex(outer[b])
 surface.add_vertex(outer[b])
 surface.set_uv(uv[a])
 surface.add_vertex(inner[a])
 surface.set_uv(uv[b])
 surface.add_vertex(inner[b])
