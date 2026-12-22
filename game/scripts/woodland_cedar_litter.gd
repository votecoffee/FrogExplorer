extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const Trees = preload("res://scripts/woodland_trees.gd")
const SPRAY_COLORS := [Color("#384b24"),Color("#664824"),Color("#513823")]
const BARK := 3
const CONE := 4
const VARIANTS := 5
const LABELS := ["CedarSpray", "CedarSpray", "CedarSpray", "CedarBarkStrip", "CedarCone"]

static func mesh(variant: int, skin: StandardMaterial3D) -> ArrayMesh:
 var surface := Forms.start()
 var rng := RandomNumberGenerator.new()
 rng.seed = 4929+variant*713
 match variant:
  BARK:
   _bark_strip(surface)
   var fibre_skin := skin.duplicate() as StandardMaterial3D
   fibre_skin.albedo_texture = Trees.bark_photo(Trees.CEDAR)
   fibre_skin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
   skin = fibre_skin
  CONE:
   Trees.Fruit.append(surface,Trees.CEDAR,Vector3.ZERO,Vector3.BACK,rng)
  _:
   var shoot_size := .58+.16*variant
   var foot := Vector3(0.0,.001,-.094*shoot_size)
   Trees.Shoots.append(surface,surface,foot,Vector3(.07*variant,.016,1.0),
    Trees.CEDAR,SPRAY_COLORS[variant],rng,shoot_size)
 surface.set_material(skin)
 return Forms.finish(surface)

static func _bark_strip(surface: SurfaceTool) -> void:
 const LENGTH := .102
 const ROWS := 13
 const FIBRES := 8
 var prior := PackedVector3Array()
 for row in ROWS:
  var along := float(row)/(ROWS-1)
  var ragged := .72+.14*sin(row*2.13)+.11*cos(row*4.19)
  var width := .012*ragged*lerpf(.41,1.0,pow(sin(along*PI),.68))
  var bent := .009*sin(2.17*along)-.003*sin(6.76*along)
  var line := PackedVector3Array()
  for fiber in FIBRES:
   var side := 2.0*float(fiber)/(FIBRES-1)-1.0
   var curl := (.003+.002*sin(along*7.0))*side*side
   var height := .002+.0035*cos((along-.31)*4.9)+curl+.0008*sin(fiber*2.89+along*4.2)
   var tear := .0014*sin(fiber*2.5+row*.21)
   line.append(Vector3(bent+side*width,height,(along-.5)*LENGTH+tear))
  if row>0:
   for fiber in FIBRES-1:
    var tone := Color("#665746").lerp(Color("#aea18d"),.57+.31*cos(fiber*4.85+row*.23))
    for corner: Vector2i in [Vector2i(0,fiber),Vector2i(1,fiber+1),Vector2i(1,fiber),
     Vector2i(0,fiber),Vector2i(0,fiber+1),Vector2i(1,fiber+1)]:
     var u := .26+.17*float(corner.y)/(FIBRES-1)
     var v := .09+.69*float(row-1+corner.x)/(ROWS-1)
     surface.set_color(tone)
     surface.set_uv(Vector2(u,v))
     surface.add_vertex(prior[corner.y] if corner.x==0 else line[corner.y])
  prior = line
