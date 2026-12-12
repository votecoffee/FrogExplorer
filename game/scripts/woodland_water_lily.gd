extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPECIES := &"FragrantWaterLily"
const LANDING_RADIUS := .28
const LANDING_LEAF_RADIUS := .325
const SECTORS := 64

static func leaf_material() -> ShaderMaterial:
 var material := ShaderMaterial.new()
 material.shader = preload("res://shaders/woodland_lily_leaf.gdshader")
 return material

static func flower_material() -> StandardMaterial3D:
 var material := StandardMaterial3D.new()
 material.vertex_color_use_as_albedo = true
 material.cull_mode = BaseMaterial3D.CULL_DISABLED
 material.roughness = .78
 return material

static func leaf(variant: int, landing := false) -> ArrayMesh:
 var surface := Forms.start()
 var rings: Array[PackedVector3Array] = []
 var radii: Array[float] = [.17,.37,.60,.78,.88,.94,1.0]
 var phase := float(variant)*1.67
 var rim_color := Color("#41632d").lerp(Color("#557343"),float(variant)/3.0)
 var center_color := Color("#476d34").lerp(Color("#3f5633"),float(variant)/3.0)
 for radius: float in radii:
  var ring := PackedVector3Array()
  var cleft := .176+.02*variant
  if landing:
   # Close the inner part of the cleft over the walkable disk.
   cleft *= smoothstep(.89,.995,radius)*.83
  for edge in range(SECTORS+1):
   var angle := lerpf(cleft,TAU-cleft,float(edge)/SECTORS)
   var outline := 1.0+.024*sin(3.0*angle+phase)+.012*cos(7.0*angle-phase)
   var bow := .005*radius*radius*sin(angle*2.0+phase)
   var curl := pow(radius,6.0)*(.007 + .004*sin(angle*5.0+phase))
   var height := (.009+bow*.36+curl*.36) if landing else (.002+bow+curl)
   var width := 1.0 if landing else .95+.028*sin(phase)
   ring.append(Vector3(cos(angle)*outline*radius,height,sin(angle)*outline*radius*width))
  rings.append(ring)
 var center := Vector3.UP*(.009 if landing else .002)
 for sector in SECTORS:
  _leaf_vertex(surface,center,0.0,center_color)
  _leaf_vertex(surface,rings[0][sector],radii[0],center_color)
  _leaf_vertex(surface,rings[0][sector+1],radii[0],center_color)
  for row in range(1,rings.size()):
   var inner := rings[row-1]
   var outer := rings[row]
   var inner_tone := center_color.lerp(rim_color,radii[row-1])
   var outer_tone := center_color.lerp(rim_color,radii[row])
   _leaf_vertex(surface,inner[sector],radii[row-1],inner_tone)
   _leaf_vertex(surface,outer[sector],radii[row],outer_tone)
   _leaf_vertex(surface,outer[sector+1],radii[row],outer_tone)
   _leaf_vertex(surface,inner[sector],radii[row-1],inner_tone)
   _leaf_vertex(surface,outer[sector+1],radii[row],outer_tone)
   _leaf_vertex(surface,inner[sector+1],radii[row-1],inner_tone)
 return Forms.finish(surface)

static func _leaf_vertex(surface: SurfaceTool, position: Vector3, radius: float, tint: Color) -> void:
 surface.set_color(tint)
 surface.set_uv(Vector2(position.x,position.z)*.5+Vector2.ONE*.5)
 surface.set_uv2(Vector2(radius,0))
 surface.add_vertex(position)

static func blossom() -> ArrayMesh:
 var surface := Forms.start()
 for index in 4:
  _petal(surface,index*TAU/4.0+.33,.067,.021,.021,Color("#607247"),Color("#917d64"))
 var lengths: Array[float] = [.081,.068,.052]
 var rises: Array[float] = [.026,.042,.056]
 var counts: Array[int] = [8,7,7]
 for tier in counts.size():
  for index: int in counts[tier]:
   var angle := index*TAU/counts[tier]+tier*.42
   var vary := 1.0+.047*sin(index*2.37+tier*2.7)
   _petal(surface,angle,lengths[tier]*vary,.021-tier*.0026,rises[tier]*vary,
    Color("#d9cdac"),Color("#f2ede2"))
 Forms.cluster(surface,Vector3.UP*.025,Vector3(.015,.011,.015),.46,Color("#c99734"),9,5)
 for index in 43:
  var angle := index*2.39996
  var radius := sqrt((float(index)+.5)/43.0)
  var direction := Vector3(cos(angle),0,sin(angle))
  var base := direction*.012*radius+Vector3.UP*.027
  var anther := direction*.029*radius+Vector3.UP*(.040+.015*(1.0-radius)+.004*sin(index*3.59))
  var hue := Color("#deaa37").lerp(Color("#f0cc48"),.5+.5*sin(index*2.1))
  Forms.tube(surface,[base,base.lerp(anther,.69),anther],[.0011,.0010,.0017],hue,5)
 return Forms.finish(surface)

static func _petal(surface: SurfaceTool, angle: float, length: float, width: float, height: float,
 base_color: Color, tip_color: Color) -> void:
 var forward := Vector3(cos(angle),0,sin(angle))
 var side := Vector3(-forward.z,0,forward.x)
 var rows: Array[PackedVector3Array] = []
 for step in 9:
  var t := float(step)/8.0
  var spread := width*(.05+.95*pow(sin(PI*t),.73))*(.73+.38*t)
  var axis := forward*(.009+length*t)+Vector3.UP*(.006+height*pow(t,1.76))
  var row := PackedVector3Array()
  for sample in 5:
   var across := float(sample)*.5-1.0
   row.append(axis+side*spread*across+Vector3.UP*(.38*spread*across*across))
  rows.append(row)
 for step in 8:
  var tint := base_color.lerp(tip_color,smoothstep(.05,.54,float(step)/8.0))
  for edge in 4:
   Forms.triangle(surface,rows[step][edge],rows[step+1][edge],rows[step][edge+1],tint)
   Forms.triangle(surface,rows[step][edge+1],rows[step+1][edge],rows[step+1][edge+1],tint)

static func stalks(tops: PackedVector3Array, terrain_at: Callable) -> ArrayMesh:
 var surface := Forms.start()
 for index in tops.size():
  var tip := tops[index]
  var root_at := Vector2(tip.x,tip.z)+Vector2.from_angle(index*2.39996)*.096
  var contact: Transform3D = terrain_at.call(root_at)
  if tip.y-contact.origin.y<.035:
   continue
  var root := contact.origin-Vector3.UP*.012
  _stalk(surface,root,tip,index)
 return Forms.finish(surface)

static func rooted_stalks(shoots: Array[Dictionary]) -> ArrayMesh:
 var surface := Forms.start()
 for index in shoots.size():
  _stalk(surface,shoots[index].root,shoots[index].tip,index)
 return Forms.finish(surface)

static func _stalk(surface: SurfaceTool, root: Vector3, tip: Vector3, index: int) -> void:
 var curve := root.lerp(tip,.52)+Vector3(.08*sin(index),0,.059*cos(index))
 Forms.tube(surface,[root,root.lerp(curve,.55),curve,curve.lerp(tip,.61),tip],
  [.0069,.0064,.0054,.0048,.0042],Color("#655d39").lerp(Color("#536440"),.5+.5*sin(index*2.3)),7)
