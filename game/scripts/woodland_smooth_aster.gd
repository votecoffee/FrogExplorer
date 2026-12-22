extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const MeadowHeads = preload("res://scripts/woodland_meadow_heads.gd")
const CLASP_UV := -2.29

static func grow(surface: SurfaceTool, rng: RandomNumberGenerator, stage: int) -> PackedVector3Array:
 var nectar := PackedVector3Array()
 var phase := rng.randf_range(0.0,TAU)
 var stem_count := 1 if stage==2 else 2
 for stem in stem_count:
  var facing := _ray(phase+stem*2.399963)
  var height := rng.randf_range(.59,.86)*(1.0-.19*stem)
  var foot := facing*(.034*stem)-Vector3.UP*.014
  var lean := facing*rng.randf_range(.037,.10)*(.75+.49*stem)
  var stalk := Color("#607c6b").lerp(Color("#7a6959"),.12+.18*stage)
  var points := PackedVector3Array()
  var widths := PackedFloat32Array()
  for row in 11:
   var t := row/10.0
   points.append(foot+Vector3.UP*(height*t)+lean*t*t)
   widths.append(lerpf(.0047,.0016,t))
  Forms.tube(surface,points,widths,stalk,8,1.0,.024)
  for node in range(1+stage,9):
   var ray := _ray(phase+node*2.399963+.62*stem)
   var length := rng.randf_range(.104,.137)*(1.0-node*.069)
   var tint := Color("#527c70").lerp(Color("#79968c"),rng.randf_range(.21,.70))
   if stage==2:
    tint = tint.lerp(Color("#86795f"),.43)
   _clasping_leaf(surface,points[node],ray,length,widths[node],tint)
  _panicle(surface,rng,points,phase+stem*1.47,stage,stalk,nectar)
 return nectar

static func _ray(angle: float) -> Vector3:
 return Vector3(cos(angle),0,sin(angle))

static func _clasping_leaf(surface: SurfaceTool, joint: Vector3, ray: Vector3,
 length: float, stem_radius: float, tint: Color) -> void:
 var side := ray.cross(Vector3.UP)
 var last := PackedVector3Array()
 const EDGES := 6
 const ROWS := 12
 for row in ROWS+1:
  var t := float(row)/ROWS
  var collar := 1.0-smoothstep(.0,.24,t)
  var blade := length*.216*pow(maxf(0.0,sin(PI*pow(t,.80))),.85)
  var width := blade+stem_radius*1.29*collar
  var center := joint+ray*(stem_radius*.96+length*t)
  center.y += length*(.15*sin(PI*t)-.16*t*t)
  var band := PackedVector3Array()
  for edge in EDGES+1:
   var u := 2.0*edge/EDGES-1.0
   var shoulder := u*u
   var wrap := stem_radius*2.07*collar*shoulder
   var lift := stem_radius*.75*collar*shoulder-width*.23*shoulder
   band.append(center+side*(u*width)-ray*wrap+Vector3.UP*lift)
  if row>0:
   var v := CLASP_UV if row==1 else t
   var previous := CLASP_UV if row==1 else float(row-1)/ROWS
   for edge in EDGES:
    var a := float(edge)/EDGES
    var b := float(edge+1)/EDGES
    var hue := tint.darkened(.044*absf(a+b-1.0))
    Forms.leaf_triangle(surface,last[edge],band[edge],last[edge+1],
     Vector2(a,previous),Vector2(a,v),Vector2(b,previous),hue)
    Forms.leaf_triangle(surface,last[edge+1],band[edge],band[edge+1],
     Vector2(b,previous),Vector2(a,v),Vector2(b,v),hue)
  last = band

static func _panicle(surface: SurfaceTool, rng: RandomNumberGenerator, points: PackedVector3Array,
 phase: float, stage: int, stalk: Color, nectar: PackedVector3Array) -> void:
 var top := points[10]+Vector3.UP*.004
 _head(surface,top,rng.randf_range(.015,.018),phase,stage,false,nectar)
 # The upper stems carry separate heads on ascending stalks from the leaf axils.
 for branch in 5:
  var ray := _ray(phase+branch*2.399963+rng.randf_range(-.15,.15))
  var joint := points[5+branch]
  var reach := lerpf(.145,.049,branch/4.0)*rng.randf_range(.87,1.17)
  var end := joint+ray*reach+Vector3.UP*lerpf(.132,.061,branch/4.0)*rng.randf_range(.81,1.17)
  var elbow := joint.lerp(end,.49)+ray*.006
  Forms.tube(surface,[joint,elbow,end-Vector3.UP*.003],[.00227,.00144,.00065],stalk,6)
  _clasping_leaf(surface,elbow,-ray,.044*(1.0-.087*branch),.0015,Color("#6a8779"))
  var aged := stage==1 and branch%3!=1
  _head(surface,end,rng.randf_range(.0128,.018),phase+branch*1.37,stage,aged,nectar)
  if branch<3:
   var side := ray.rotated(Vector3.UP,-.82 if branch%2 else .82)
   var second := elbow+side*rng.randf_range(.036,.061)+Vector3.UP*rng.randf_range(.039,.073)
   Forms.tube(surface,[elbow,second-Vector3.UP*.004],[.00111,.00058],stalk,5)
   _head(surface,second,rng.randf_range(.0114,.0158),phase+branch*2.01,stage,branch==1,nectar)

static func _head(surface: SurfaceTool, tip: Vector3, size: float, phase: float, stage: int,
 aged: bool, nectar: PackedVector3Array) -> void:
 if stage==2:
  MeadowHeads.aster_seed_head(surface,tip,size,phase,31,true)
  return
 var perch := MeadowHeads.smooth_aster_head(surface,tip,size,phase,aged)
 if not aged:
  nectar.append(perch)
