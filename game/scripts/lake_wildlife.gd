extends Node3D

var ground_at: Callable
var elapsed := 0.0
var animals: Array[Dictionary] = []
var oval := SphereMesh.new()
var palette := {}
var fish_body: ArrayMesh
var tail_fin: ArrayMesh

func _ready() -> void:
 oval.radial_segments = 9
 oval.rings = 5
 var tones := {
  "slate": Color(.36, .37, .34), "brown": Color(.265, .12, .071), "cream": Color(.83, .81, .69),
  "black": Color(.048, .056, .049), "green": Color(.047, .32, .17), "bill": Color(.89, .57, .12),
  "silver": Color(.65, .72, .55), "olive": Color(.29, .38, .19), "red": Color(.48, .19, .08),
  "rust": Color(.35, .115, .073), "dark": Color(.14, .085, .065), "white": Color(.91, .88, .77)}
 for key: String in tones:
  var material := StandardMaterial3D.new()
  material.albedo_color = tones[key]
  material.roughness = .54 if key in ["silver", "green", "black"] else .84
  palette[key] = material
 for color: String in ["olive", "silver"]:
  palette[color].vertex_color_use_as_albedo = true
 var fin: StandardMaterial3D = palette["olive"].duplicate()
 fin.cull_mode = BaseMaterial3D.CULL_DISABLED
 palette["fin"] = fin
 fish_body = _fish_body_mesh()
 tail_fin = _tail_mesh()
 for index in 4:
  _bird(false, index)
 for index in 3:
  _bird(true, index)
 for index in 9:
  _fish(index)
 for index in 5:
  _crawdad(index)
 _process(0.0)

func _animal(stem: String, index: int) -> Node3D:
 var node := Node3D.new()
 node.name = "%s_%02d" % [stem, index + 1]
 add_child(node)
 return node

func _shape(parent: Node3D, color: String, center: Vector3, size: Vector3) -> MeshInstance3D:
 var part := MeshInstance3D.new()
 part.mesh = oval
 part.material_override = palette[color]
 part.position = center
 part.scale = size
 part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(part)
 return part

func _joint(parent: Node3D, color: String, start: Vector3, finish: Vector3, width: float) -> MeshInstance3D:
 var direction := finish - start
 var piece := _shape(parent, color, (start + finish) * .5, Vector3(width, direction.length() + width * .62, width))
 piece.quaternion = Quaternion(Vector3.UP, direction.normalized())
 return piece

func _bird(goose: bool, index: int) -> void:
 var bird := _animal("Goose" if goose else "Duck", index)
 var is_hen := not goose and index % 3 == 2
 var body := "slate" if goose or not is_hen else "brown"
 var head := "black" if goose else ("brown" if is_hen else "green")
 _shape(bird, body, Vector3(0, .09, .01), Vector3(.35, .32, .71))
 _shape(bird, "cream" if goose else "brown", Vector3(0, .125, -.20), Vector3(.29, .30, .33))
 for side in [-1, 1]:
  _shape(bird, body, Vector3(side * .116, .157, .07), Vector3(.15, .20, .51))
 _shape(bird, "white" if goose else "black", Vector3(0, .16, .33), Vector3(.20, .105, .28)).rotation.x = .17
 var neck_top := .53 if goose else .31
 _joint(bird, head, Vector3(0, .16, -.22), Vector3(0, neck_top, -.29), .115)
 if not goose and not is_hen:
  _shape(bird, "white", Vector3(0, .233, -.245), Vector3(.123, .035, .13))
 _shape(bird, head, Vector3(0, neck_top, -.315), Vector3(.145, .158, .20))
 _shape(bird, "black" if goose else "bill", Vector3(0, neck_top - .026, -.451), Vector3(.105, .053, .18))
 for side in [-1, 1]:
  if goose:
   _shape(bird, "white", Vector3(side * .058, neck_top - .035, -.305), Vector3(.035, .062, .108))
  _shape(bird, "black", Vector3(side * .066, neck_top + .022, -.352), Vector3.ONE * .024)
 bird.scale *= 1.38 if goose else (1.0 - .035 * index)
 var center := Vector2(6, 2) if goose else Vector2(-13, 3.3)
 var radii := Vector2(10, 7) if goose else Vector2(6.5, 7.5)
 animals.append({"node": bird, "center": center, "radii": radii,
  "rate": .085 if goose else .11, "phase": -.7 - index * .12 if goose else .42 - index * .18, "kind": "bird"})

func _fish(index: int) -> void:
 var fish := _animal("Fish", index)
 var tone := "olive" if index >= 5 else "silver"
 _shape(fish, tone, Vector3.ZERO, Vector3.ONE).mesh = fish_body
 _shape(fish, "olive", Vector3(0, .083, .025), Vector3(.018, .12, .20)).rotation.x = -.18
 for side in [-1, 1]:
  _shape(fish, "black", Vector3(side * .056, .033, -.174), Vector3.ONE * .026)
  _shape(fish, "olive", Vector3(side*.063,-.025,-.020),Vector3(.034,.042,.15)).rotation.y = side * .37
 var fin := Node3D.new()
 fin.position.z = .235
 fish.add_child(fin)
 _shape(fin, "fin", Vector3.ZERO, Vector3.ONE).mesh = tail_fin
 fish.scale *= .78 + .11 * (index % 5)
 var school := 0 if index < 5 else 1
 var center := Vector2(-12, 4) if school == 0 else Vector2(9, -4)
 center += Vector2((index % 3) * .78, (index % 4) * .64)
 animals.append({"node": fish, "center": center, "radii": Vector2(6.4, 4.2),
  "rate": .23 if school == 0 else -.18, "phase": school * 1.8 + (index % 5) * .15,
  "depth": .65 + index * .13, "fin": fin, "kind": "fish"})

func _fish_body_mesh() -> ArrayMesh:
 # Rings store longitudinal position, half-width and half-height.
 var rings := [Vector3(-.268,.004,.005), Vector3(-.235,.037,.033), Vector3(-.171,.061,.065),
  Vector3(-.079,.079,.091), Vector3(.031,.071,.085), Vector3(.125,.049,.059),
  Vector3(.211,.025,.035), Vector3(.264,.014,.026)]
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 const SIDES := 12
 for row in range(rings.size()-1):
  for side in SIDES:
   var section := [Vector2i(row,side),Vector2i(row+1,side),Vector2i(row,side+1),
    Vector2i(row,side+1),Vector2i(row+1,side),Vector2i(row+1,side+1)]
   for index: Vector2i in section:
    var ring: Vector3 = rings[index.x]
    var angle := float(index.y%SIDES)*TAU/SIDES
    var gradient := .5+.5*sin(angle)
    surface.set_color(Color(.96,.96,.91).lerp(Color(.42,.53,.31),gradient))
    surface.add_vertex(Vector3(ring.y*cos(angle),ring.z*sin(angle),ring.x))
 surface.generate_normals()
 return surface.commit()

func _tail_mesh() -> ArrayMesh:
 var outline := [Vector3(0,.026,-.012),Vector3(0,.106,.143),Vector3(0,.013,.108),
  Vector3(0,-.088,.142),Vector3(0,-.026,-.012)]
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for index in outline.size():
  var shade := Color(.82,.79,.59) if index%2 == 0 else Color(.60,.63,.46)
  for point in [Vector3(.009,0,.063),outline[index],outline[(index+1)%outline.size()]]:
   surface.set_color(shade)
   surface.add_vertex(point)
 surface.generate_normals()
 return surface.commit()

func _crawdad(index: int) -> void:
 var crawdad := _animal("Crawdad", index)
 _shape(crawdad, "red", Vector3(0, .11, -.035), Vector3(.16, .135, .24))
 for segment in 4:
  var width := .14 - segment * .023
  _shape(crawdad, "rust" if segment % 2 == 0 else "red", Vector3(0, .095 - segment * .012, .069 + segment * .040), Vector3(width, width * .74, .088))
 _shape(crawdad, "dark", Vector3(0, .045, .217), Vector3(.105, .03, .08))
 var legs: Array[MeshInstance3D] = []
 for side in [-1, 1]:
  _shape(crawdad, "black", Vector3(side * .05, .154, -.111), Vector3.ONE * .028)
  _joint(crawdad, "dark", Vector3(side * .038, .13, -.127), Vector3(side * .112, .175, -.304), .010)
  _joint(crawdad, "rust", Vector3(side * .063, .10, -.082), Vector3(side * .197, .104, -.170), .039)
  _shape(crawdad, "red", Vector3(side * .195, .116, -.205), Vector3(.091, .059, .110))
  for tip in [-1, 1]:
   _joint(crawdad, "red", Vector3(side * .198 + tip * .023, .116, -.213), Vector3(side * .203 + tip * .048, .11, -.277), .033)
  for leg in 3:
   var z := -.053 + .049 * leg
   var limb := _joint(crawdad, "dark", Vector3(side * .06, .105, z), Vector3(side * .14, .023, z + .04), .019)
   legs.append(limb)
 var homes := [Vector2(-19, 7), Vector2(-14, 12.9), Vector2(-22, -2.0), Vector2(7, 18), Vector2(19, 9)]
 animals.append({"node": crawdad, "center": homes[index], "radii": Vector2(1.3, 1.1),
  "rate": .18, "phase": index * 1.74, "legs": legs, "kind": "crawdad"})

func _process(delta: float) -> void:
 elapsed += delta
 for animal in animals:
  var node: Node3D = animal.node
  var radius: Vector2 = animal.radii
  var t: float = elapsed * animal.rate + animal.phase
  var point: Vector2 = animal.center + Vector2(cos(t), sin(t)) * radius
  var heading := Vector2(-sin(t) * radius.x, cos(t) * radius.y) * signf(animal.rate)
  var y := .015 + .027 * sin(elapsed * 2.28 + animal.phase)
  if animal.kind == "fish":
   var bed := _bed(point)
   y = clampf(-animal.depth + .20 * sin(t * 4.0), bed + .22, -.22)
   animal.fin.rotation.y = .44 * sin(elapsed * 10.0 + animal.phase)
  elif animal.kind == "crawdad":
   y = _bed(point) + .015
   var legs: Array[MeshInstance3D] = animal.legs
   for index in legs.size():
    legs[index].rotation.y = .12 * sin(elapsed * 5.0 + index * 2.0 + animal.phase)
  node.position = Vector3(point.x, y, point.y)
  node.rotation.y = atan2(-heading.x, -heading.y)

func _bed(point: Vector2) -> float:
 return ground_at.call(point.x + position.x, point.y + position.z)
