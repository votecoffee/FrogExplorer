extends RefCounted

const BERRY_BLOOM_UV := -1.33

static func start() -> SurfaceTool:
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 surface.set_uv(Vector2.ZERO)
 surface.set_uv2(Vector2(-1,-1))
 return surface

static func finish(surface: SurfaceTool, mesh: ArrayMesh = null, tangents: bool = false) -> ArrayMesh:
 surface.generate_normals()
 if tangents:
  surface.generate_tangents()
 surface.index()
 return surface.commit(mesh)

static func triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tone: Color) -> void:
 surface.set_color(tone)
 surface.add_vertex(a)
 surface.add_vertex(b)
 surface.add_vertex(c)

static func leaf_triangle(surface: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,
 uva: Vector2,uvb: Vector2,uvc: Vector2,tone: Color) -> void:
 surface.set_color(tone)
 surface.set_uv2(uva)
 surface.add_vertex(a)
 surface.set_uv2(uvb)
 surface.add_vertex(b)
 surface.set_uv2(uvc)
 surface.add_vertex(c)
 surface.set_uv2(Vector2(-1,-1))

static func tube(surface: SurfaceTool, points: PackedVector3Array, radii: PackedFloat32Array,
                 tone: Color, sides: int = 7, oval: float = 1.0, irregularity: float = .08,
                 bark_radius := false) -> void:
 var rings: Array[PackedVector3Array] = []
 var lengths := PackedFloat32Array([0.0])
 var initial := (points[1]-points[0]).normalized()
 var reference := Vector3.UP if absf(initial.y)<.74 else Vector3.RIGHT
 for row in points.size():
  var tangent := (points[mini(row+1,points.size()-1)]-points[maxi(0,row-1)]).normalized()
  var across := reference.cross(tangent).normalized()
  var up := tangent.cross(across)
  var ring := PackedVector3Array()
  for side in sides:
   var angle := side*TAU/sides
   var thickness := radii[row]*(1.0+irregularity*sin(side*2.8+float(row)*.74))
   ring.append(points[row]+(across*cos(angle)+up*oval*sin(angle))*thickness)
  rings.append(ring)
  if row>0:
   lengths.append(lengths[row-1]+points[row].distance_to(points[row-1]))
 for row in range(1,points.size()):
  for side in sides:
   var next := side+1
   for sample: Vector2i in [Vector2i(row-1,side),Vector2i(row,side),Vector2i(row-1,next),
    Vector2i(row-1,next),Vector2i(row,side),Vector2i(row,next)]:
    surface.set_color(tone)
    surface.set_uv(Vector2(float(sample.y)/sides,lengths[sample.x]))
    if bark_radius:
     surface.set_uv2(Vector2(radii[sample.x],-1.0))
    surface.add_vertex(rings[sample.x][sample.y%sides])
 if bark_radius:
  surface.set_uv2(Vector2(-1,-1))

static func leaflet(surface: SurfaceTool, base: Vector3, tip: Vector3, side: Vector3,
                    width: float, rise: float, tone: Color) -> void:
 var across := side.normalized()*width
 var shoulder := base.lerp(tip,.39)
 var ridge := shoulder+Vector3.UP*rise
 var foot_uv := Vector2(.5,0)
 var spine_uv := Vector2(.5,.39)
 var end_uv := Vector2(.5,1)
 var west := Vector2(0,.39)
 var east := Vector2(1,.39)
 leaf_triangle(surface,base,shoulder-across,ridge,foot_uv,west,spine_uv,tone.darkened(.07))
 leaf_triangle(surface,shoulder-across,tip,ridge,west,end_uv,spine_uv,tone.darkened(.07))
 leaf_triangle(surface,base,ridge,shoulder+across,foot_uv,spine_uv,east,tone.lightened(.05))
 leaf_triangle(surface,ridge,tip,shoulder+across,spine_uv,end_uv,east,tone.lightened(.05))

static func cluster(surface: SurfaceTool, center: Vector3, size: Vector3, phase: float,
                    tone: Color, sides: int = 7, rows: int = 4, irregularity := 1.0) -> void:
 var rings: Array[PackedVector3Array] = []
 for row in range(1,rows):
  var latitude := row*PI/rows
  var ring := PackedVector3Array()
  for side in sides:
   var angle := side*TAU/sides+phase+.22*row
   var rough := 1.0+.14*irregularity*sin(side*4.17+row*6.24+phase)+.08*irregularity*cos(row+side)
   ring.append(center+Vector3(cos(angle)*sin(latitude),cos(latitude),sin(angle)*sin(latitude))*size*rough)
  rings.append(ring)
 for side in sides:
  var next := (side+1)%sides
  var tint := tone.lightened(.085*sin(phase+side*3.1)*irregularity)
  triangle(surface,center+Vector3.UP*size.y,rings[0][side],rings[0][next],tint)
  for row in range(1,rings.size()):
   triangle(surface,rings[row-1][side],rings[row][side],rings[row][next],tint)
   triangle(surface,rings[row-1][side],rings[row][next],rings[row-1][next],tint)
  triangle(surface,rings[-1][side],center-Vector3.UP*size.y,rings[-1][next],tint.darkened(.08))

static func roots(surface: SurfaceTool, foot: Vector3, radius: float, count: int, seed: int,
                  ground_at: Callable, tone: Color, profile := Vector3.ONE) -> PackedVector2Array:
 var rng := RandomNumberGenerator.new()
 rng.seed = seed
 var layout := PackedVector2Array()
 for index in count:
  var angle := (index+rng.randf_range(-.45,.45))*TAU/count
  var heading := Vector2.from_angle(angle)
  var turn := rng.randf_range(-.83,.80)
  var dominant := index%3==0
  var length := radius*rng.randf_range(2.15,4.10)*(1.12 if dominant else .82)*profile.x
  var thickness := radius*rng.randf_range(.15,.28)*(1.24 if dominant else .82)
  layout.append(Vector2(angle,thickness/radius))
  var path := PackedVector3Array()
  var sizes := PackedFloat32Array()
  var pitch := rng.randf_range(-PI,PI)
  for row in 11:
   var t := row/10.0
   var direction := heading.rotated(turn*pow(t,1.35)+.16*sin(t*6.4+pitch)*t)
   var step := direction*lerpf(radius*.55,length,t)
   var point := foot+Vector3(step.x,0,step.y)
   var floor := _root_bed(point,foot.y,ground_at)
   var exposure := .042*sin(t*11.0+pitch)*sin(t*PI)-.074*profile.z*smoothstep(.53,1.0,t)
   point.y = floor+radius*(.49*profile.y*pow(1.0-t,4.5)+exposure)
   path.append(point)
   sizes.append(thickness*(.018+.982*pow(1.0-t,1.17))*(1.0+.11*sin(row*1.29+pitch)))
  var tint := tone.lightened(rng.randf_range(-.08,.10))
  tube(surface,path,sizes,tint,9,.56,.19)
  for fork in (2 if dominant else 1):
   var join := rng.randi_range(3,5)+fork*2
   var direction := heading.rotated(turn+(1 if fork==0 else -1)*rng.randf_range(.50,1.27))
   var offset := direction*length*rng.randf_range(.21,.41)
   _root_branch(surface,path[join],Vector3(offset.x,0,offset.y),sizes[join]*.70,foot.y,ground_at,tint,6)
 return layout

static func _root_bed(at: Vector3, fallback: float, ground_at: Callable) -> float:
 return float(ground_at.call(at.x,at.z)) if ground_at.is_valid() else fallback

static func _root_branch(surface: SurfaceTool, collar: Vector3, offset: Vector3, width: float,
 floor: float, ground_at: Callable, tone: Color, sides: int) -> PackedVector3Array:
 var path := PackedVector3Array([collar])
 var sizes := PackedFloat32Array([width])
 for row in range(1,5):
  var t := row/4.0
  var bend := offset.cross(Vector3.UP)*sin(PI*t)*.15
  var point := collar+offset*t+bend
  point.y = _root_bed(point,floor,ground_at)+width*(.28-.83*t)
  path.append(point)
  sizes.append(width*maxf(.025,1.0-t))
 tube(surface,path,sizes,tone,sides,.66,.14)
 return path

static func plant_roots(surface: SurfaceTool, collar: Vector3, width: float, reach: float,
 count: int, seed: int, color: Color) -> void:
 var rng := RandomNumberGenerator.new()
 rng.seed = seed
 cluster(surface,collar-Vector3.UP*width*.08,Vector3(width*.41,width*.24,width*.41),
  float(seed),color,7,3)
 for branch in count:
  var angle := branch*2.39996+rng.randf_range(-.32,.32)
  var length := reach*rng.randf_range(.44,1.22)
  var offset := Vector3(cos(angle),0,sin(angle))*length
  var radial := offset.normalized()
  var start := collar+radial*width*.22+Vector3.UP*width*.09
  var thickness := width*rng.randf_range(.08,.20)
  var primary := _root_branch(surface,start,offset,thickness,collar.y,Callable(),color,5)
  if branch%2==0:
   _root_branch(surface,primary[2],offset.rotated(Vector3.UP,.82)*.47,thickness*.44,collar.y-.002,
    Callable(),color.darkened(.08),4)

static func trunk_facet_radius(radius: float, angle: float, half_facet: float) -> float:
 return radius*cos(half_facet)/cos(wrapf(angle,0,half_facet*2.0)-half_facet)

static func rooted_trunk(radius: float, height: float, top_ratio: float, trunk_sides: int,
                         layout: PackedVector2Array, local_bed: Callable, shoulder: float = 1.0) -> ArrayMesh:
 # Preserve the faceted climbing hull above the flare. The bottom rings follow the soil.
 var surface := start()
 var sides := trunk_sides*4
 var facet := PI/trunk_sides
 var rings: Array[PackedVector3Array] = []
 var heights := [-.16,.02,.10,.24,.54,.86,height/radius]
 for level: float in heights:
  var ring := PackedVector3Array()
  for side in sides:
   var angle := side*TAU/sides
   var ridge := 0.0
   var local_height := level*radius
   if level<.86:
    for root in layout:
     var distance := absf(angle_difference(angle,root.x))
     ridge = maxf(ridge,root.y*(1.0-smoothstep(.035,.32,distance)))
   var flare := (1.0-smoothstep(-.07,.51,level))*(.033+ridge*1.64)*shoulder
   var shell := lerpf(1.0,top_ratio,clampf(local_height/height,0,1))
   var radial := trunk_facet_radius(radius*shell,angle,facet)+radius*flare
   var point := Vector3(cos(angle)*radial,local_height-height*.5,sin(angle)*radial)
   if level<.54:
    var floor: float = local_bed.call(point.x,point.z)
    point.y += floor*(1.0-smoothstep(.0,.54,level))
   ring.append(point)
  rings.append(ring)
 for row in range(1,heights.size()):
  for side in sides:
   for sample: Vector2i in [Vector2i(row-1,side),Vector2i(row-1,side+1),Vector2i(row,side),
    Vector2i(row-1,side+1),Vector2i(row,side+1),Vector2i(row,side)]:
    var point := rings[sample.x][sample.y%sides]
    surface.set_uv(Vector2(float(sample.y)/sides,1.0-(point.y+height*.5)/height))
    surface.set_color(Color.WHITE)
    surface.add_vertex(point)
 for side in sides:
  triangle(surface,Vector3.UP*height*.5,rings[-1][side],rings[-1][(side+1)%sides],Color.WHITE)
 return finish(surface,null,true)
