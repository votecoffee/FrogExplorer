extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPECIES := &"MarshRamshorn"
const WHOLE := 0
const CHIPPED := 1
const FRAGMENT := 2
const KINDS := 3
const SECTIONS := 18
const TURN := TAU*3.12
const MOUTH := .92

static func mesh(kind: int, skin: Material) -> ArrayMesh:
 var surface := Forms.start()
 var prior := PackedVector3Array()
 var prior_colors := PackedColorArray()
 # Leave the end of the outer whorl open for the mouth of the shell.
 for station in 144+1:
  if kind==FRAGMENT and station<130:
   continue
  var t := float(station)/144.0
  var contour := PackedVector3Array()
  var colors := PackedColorArray()
  var count := 10 if kind==FRAGMENT else SECTIONS+1
  for side in count:
   var section := TAU*float(side)/SECTIONS+(1.36 if kind==FRAGMENT else 0.0)
   var angle := _rim_angle(t,section,kind)
   contour.append(_coil_point(angle,section,1.0))
   colors.append(_outer_tint(angle,section,kind))
  if not prior.is_empty():
   _join(surface,prior,contour,prior_colors,colors)
  prior = contour
  prior_colors = colors
 if kind!=FRAGMENT:
  _mouth(surface,prior,prior_colors,kind)
 else:
  # Thicken the fractured outer wall by turning the torn edge back underneath.
  var underside := PackedVector3Array()
  var pale := PackedColorArray()
  for side in prior.size():
   var section := TAU*float(side)/SECTIONS+1.36
   underside.append(_coil_point(_rim_angle(1.0,section,kind),section,.86))
   pale.append(Color("#e1d2bb"))
  _join(surface,prior,underside,prior_colors,pale)
 surface.set_material(skin)
 return Forms.finish(surface)

static func _rim_angle(t: float, section: float, kind: int) -> float:
 if kind==WHOLE:
  return t*TURN
 # Missing pieces on the weathered apertural rim are well behind the surviving edge.
 var ragged := pow(.5+.5*sin(section*3.0+.77),3)*.34+.050*sin(section*7.0)
 return t*TURN-ragged*smoothstep(.91,1.0,t)

static func _coil_point(angle: float, section: float, wall: float) -> Vector3:
 var radial := Vector3(cos(angle),0,sin(angle))
 var tangent := radial.cross(Vector3.UP)
 var r := .354*exp(.1515*(angle-TURN))
 var flare := smoothstep(TURN-.90,TURN,angle)
 var growth := .006*sin(angle*31.0)+.004*sin(angle*49.3+.8)
 var lateral := r*(cos(section)+.074*cos(2.0*section))*(.417+.064*flare+growth)
 var crest := pow(absf(sin(section)),.83)*signf(sin(section))
 var height := r*crest*(.53+.055*cos(section)+.099*flare)*wall
 return radial*(r+lateral*wall)+Vector3.UP*(height+r*.115)+tangent*(.033*r*sin(section))

static func _outer_tint(angle: float, section: float, kind: int) -> Color:
 var bands := .48+.18*cos(section*2.0+.55)+.11*sin(section*5.0+.95)
 var seam := smoothstep(.23,.88,-cos(section))*.22
 var ribs := .062*cos(angle*26.0)+.046*sin(angle*47.5)
 var patches := .054*sin(angle*6.8+section*4.0)+.042*cos(angle*4.9-section*6.0)
 var base := Color("#95846a").lerp(Color("#eee1c7"),bands-seam+ribs+patches)
 if kind!=WHOLE:
  var chalk := smoothstep(-.38,.58,sin(angle*4.3+section*3.0))
  base = base.lerp(Color("#dfd0b4"),.18+.51*chalk)
 return base

static func _mouth(surface: SurfaceTool, lip: PackedVector3Array, lip_colors: PackedColorArray, kind: int) -> void:
 var prior := lip
 var colors := lip_colors
 for station in range(0,13):
  var t := float(station)/12
  var contour := PackedVector3Array()
  var inside := PackedColorArray()
  for side in SECTIONS+1:
   var section := TAU*float(side%SECTIONS)/SECTIONS
   var angle := _rim_angle(1.0,section,kind)-MOUTH*t
   var wall := lerpf(.92,.67,t)
   contour.append(_coil_point(angle,section,wall))
   inside.append(Color("#d7c4a6").lerp(Color("#514333"),smoothstep(.06,.73,t)))
  _join(surface,prior,contour,colors,inside)
  prior = contour
  colors = inside
 var far := _coil_point(TURN-MOUTH,0.0,0.0)
 for side in SECTIONS:
  Forms.triangle(surface,prior[side],far,prior[side+1],Color("#514333"))

static func _join(surface: SurfaceTool, a: PackedVector3Array, b: PackedVector3Array,
 colors_a: PackedColorArray, colors_b: PackedColorArray) -> void:
 for side in a.size()-1:
  _vertex(surface,a[side],colors_a[side])
  _vertex(surface,b[side],colors_b[side])
  _vertex(surface,b[side+1],colors_b[side+1])
  _vertex(surface,a[side],colors_a[side])
  _vertex(surface,b[side+1],colors_b[side+1])
  _vertex(surface,a[side+1],colors_a[side+1])

static func _vertex(surface: SurfaceTool, point: Vector3, tint: Color) -> void:
 surface.set_color(tint)
 surface.add_vertex(point)
