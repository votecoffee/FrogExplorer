extends RefCounted

static func start() -> SurfaceTool:
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 surface.set_uv(Vector2.ZERO)
 return surface

static func finish(surface: SurfaceTool, mesh: ArrayMesh = null) -> ArrayMesh:
 surface.generate_normals()
 surface.index()
 return surface.commit(mesh)

static func triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tone: Color) -> void:
 surface.set_color(tone)
 surface.add_vertex(a)
 surface.add_vertex(b)
 surface.add_vertex(c)

static func tube(surface: SurfaceTool, points: PackedVector3Array, radii: PackedFloat32Array,
                 tone: Color, sides: int = 7, oval: float = 1.0, irregularity: float = .08) -> void:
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
    surface.add_vertex(rings[sample.x][sample.y%sides])

static func leaflet(surface: SurfaceTool, base: Vector3, tip: Vector3, side: Vector3,
                    width: float, rise: float, tone: Color) -> void:
 var across := side.normalized()*width
 var shoulder := base.lerp(tip,.39)
 var ridge := shoulder+Vector3.UP*rise
 triangle(surface,base,shoulder-across,ridge,tone.darkened(.11))
 triangle(surface,shoulder-across,tip,ridge,tone.darkened(.11))
 triangle(surface,base,ridge,shoulder+across,tone.lightened(.08))
 triangle(surface,ridge,tip,shoulder+across,tone.lightened(.08))

static func cluster(surface: SurfaceTool, center: Vector3, size: Vector3, phase: float,
                    tone: Color, sides: int = 7, rows: int = 4) -> void:
 var rings: Array[PackedVector3Array] = []
 for row in range(1,rows):
  var latitude := row*PI/rows
  var ring := PackedVector3Array()
  for side in sides:
   var angle := side*TAU/sides+phase+.22*row
   var rough := 1.0+.14*sin(side*4.17+row*6.24+phase)+.08*cos(row+side)
   ring.append(center+Vector3(cos(angle)*sin(latitude),cos(latitude),sin(angle)*sin(latitude))*size*rough)
  rings.append(ring)
 for side in sides:
  var next := (side+1)%sides
  var tint := tone.lightened(.085*sin(phase+side*3.1))
  triangle(surface,center+Vector3.UP*size.y,rings[0][side],rings[0][next],tint)
  for row in range(1,rings.size()):
   triangle(surface,rings[row-1][side],rings[row][side],rings[row][next],tint)
   triangle(surface,rings[row-1][side],rings[row][next],rings[row-1][next],tint)
  triangle(surface,rings[-1][side],center-Vector3.UP*size.y,rings[-1][next],tint.darkened(.08))

static func roots(surface: SurfaceTool, foot: Vector3, radius: float, count: int, seed: int,
                  ground_at: Callable, tone: Color) -> PackedVector2Array:
 var rng := RandomNumberGenerator.new()
 rng.seed = seed
 var layout := PackedVector2Array()
 for index in count:
  var angle := (index+rng.randf_range(-.26,.26))*TAU/count
  var heading := Vector2.from_angle(angle)
  var turn := rng.randf_range(.48,.94)*(1.0 if index%2==0 else -1.0)
  var length := radius*rng.randf_range(1.8,3.7)
  var thickness := radius*rng.randf_range(.145,.255)
  layout.append(Vector2(angle,thickness/radius))
  var path := PackedVector3Array()
  var sizes := PackedFloat32Array()
  for row in 8:
   var t := row/7.0
   var direction := heading.rotated(turn*pow(t,1.35)+.15*sin(t*5.6)*t)
   var step := direction*lerpf(radius*.56,length,t)
   var point := foot+Vector3(step.x,0,step.y)
   var floor: float = ground_at.call(point.x,point.z) if ground_at.is_valid() else foot.y
   point.y = floor+radius*(.48*pow(1.0-t,4.1)-.10*t+.036*sin(t*9.6+index)*t)
   path.append(point)
   sizes.append(thickness*(.025+.975*pow(1.0-t,1.2))*(1.0+.09*sin(row*1.29+index)))
  tube(surface,path,sizes,tone,8,.57)
  if index%2==0:
   var mid := path[4]
   var offset := heading.rotated(turn+(1.03 if index%4==0 else -.93))*length*.42
   var tip := mid+Vector3(offset.x,0,offset.y)
   tip.y = (ground_at.call(tip.x,tip.z) if ground_at.is_valid() else foot.y)-thickness*.21
   tube(surface,[mid,mid.lerp(tip,.31)+Vector3.UP*thickness*.09,mid.lerp(tip,.70),tip],
    [thickness*.42,thickness*.29,thickness*.14,thickness*.015],tone,6,.61)
 return layout

static func rooted_trunk(foot: Vector3, radius: float, height: float, top_ratio: float, trunk_sides: int,
                         layout: PackedVector2Array, ground_at: Callable) -> ArrayMesh:
 # Keep the upper trunk aligned to the climbing hull and grow its ridges down
 # into the surface roots through the same continuous bark mesh.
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
   var flare := (1.0-smoothstep(-.07,.51,level))*(.033+ridge*1.64)
   var shell := lerpf(1.0,top_ratio,clampf(local_height/height,0,1))
   var radial := radius*(shell*cos(facet)/cos(wrapf(angle,0,facet*2.0)-facet)+flare)
   var point := Vector3(cos(angle)*radial,local_height-height*.5,sin(angle)*radial)
   if level<.54:
    var floor: float = ground_at.call(point.x+foot.x,point.z+foot.z)
    point.y += (floor-foot.y)*(1.0-smoothstep(.0,.54,level))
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
 return finish(surface)
