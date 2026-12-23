extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const Shoots = preload("res://scripts/woodland_tree_shoots.gd")
const FADE := Vector2(2.2, 4.1)
const CROWN := &"close_crown"

class CrownRecipe:
 extends RefCounted
 var boughs: Array[Dictionary] = []
 var mesh: ArrayMesh

static var _twig_skin: StandardMaterial3D
static var _blade_skin: ShaderMaterial

static func add_bough(cards: SurfaceTool, center: Vector3, spread: Vector3, heading: Vector3,
 species: StringName, tint: Color, seed: int) -> void:
 var recipe: CrownRecipe = cards.get_meta(CROWN) if cards.has_meta(CROWN) else null
 if recipe == null:
  recipe = CrownRecipe.new()
  cards.set_meta(CROWN, recipe)
 recipe.boughs.append({"center":center,"spread":spread,"heading":heading,"species":species,"tint":tint,"seed":seed})

static func finish_cards(cards: SurfaceTool, tree: ArrayMesh = null) -> ArrayMesh:
 var mesh := Forms.finish(cards, tree)
 if cards.has_meta(CROWN):
  mesh.set_meta(CROWN, cards.get_meta(CROWN))
 return mesh

static func attach_modeled_foliage(tree: ArrayMesh, leaves: SurfaceTool, twigs: SurfaceTool = null) -> void:
 var recipe := CrownRecipe.new()
 var model: ArrayMesh
 if twigs:
  twigs.set_material(_crown_twigs())
  model = Forms.finish(twigs)
 leaves.set_material(_crown_blades())
 recipe.mesh = Forms.finish(leaves,model)
 tree.set_meta(CROWN,recipe)

static func add_instance(parent: Node3D, source: Mesh, pose: Transform3D, layers: int) -> MeshInstance3D:
 if not source.has_meta(CROWN):
  return null
 var recipe: CrownRecipe = source.get_meta(CROWN)
 if recipe.mesh == null:
  recipe.mesh = _make_mesh(recipe.boughs)
 var detail := MeshInstance3D.new()
 detail.name = "ModeledCrown"
 detail.mesh = recipe.mesh
 detail.transform = pose
 detail.layers = layers
 detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var radius := (detail.get_aabb().size * pose.basis.get_scale().abs()).length() * .5
 # Visibility is measured from the transformed crown bounds' center.
 detail.visibility_range_end = radius + FADE.y + .35
 detail.extra_cull_margin = .19
 parent.add_child(detail, true)
 return detail

static func _make_mesh(boughs: Array[Dictionary]) -> ArrayMesh:
 var wood := Forms.start()
 var leaves := Forms.start()
 var rng := RandomNumberGenerator.new()
 for bough in boughs:
  rng.seed = bough.seed
  _model_bough(wood, leaves, bough, rng)
 wood.set_material(_crown_twigs())
 leaves.set_material(_crown_blades())
 return Forms.finish(leaves, Forms.finish(wood))

static func _crown_twigs() -> StandardMaterial3D:
 if _twig_skin == null:
  _twig_skin = StandardMaterial3D.new()
  _twig_skin.vertex_color_use_as_albedo = true
  _twig_skin.roughness = .90
 return _twig_skin

static func _crown_blades() -> ShaderMaterial:
 if _blade_skin == null:
  _blade_skin = ShaderMaterial.new()
  _blade_skin.shader = preload("res://shaders/woodland_foliage.gdshader")
  _blade_skin.set_shader_parameter("attached_leaf", true)
  _blade_skin.set_shader_parameter("close_crown", true)
  _blade_skin.set_shader_parameter("crown_card_fade", FADE)
  _blade_skin.set_shader_parameter("wind_strength", .075)
  _blade_skin.set_shader_parameter("sugar_maple_tissue", Shoots.sugar_maple_tissue())
 return _blade_skin

static func _model_bough(wood: SurfaceTool, leaves: SurfaceTool, bough: Dictionary,
 rng: RandomNumberGenerator) -> void:
 var center: Vector3 = bough.center
 var spread: Vector3 = bough.spread
 var heading: Vector3 = bough.heading.normalized()
 var span := maxf(spread.x, spread.z)
 var forks := clampi(roundi(1.7 + 3.1*span), 2, 7)
 var tone: Color = bough.tint
 var phase := rng.randf_range(0.0, TAU)
 for fork in forks:
  var angle := phase + fork*2.399963
  var height := (fork+.5)*2.0/forks-1.0
  var radial := Vector3(cos(angle), height*.86, sin(angle)) + heading*.47
  var end := center + radial*spread*rng.randf_range(.60,.89)
  var bend := center.lerp(end, .57) - Vector3.UP*spread.y*.14
  var outward := center.direction_to(end)
  var side := outward.cross(Vector3.UP).normalized()
  Forms.tube(wood, [center,bend,end], [.015*span,.008*span,.0024*span], Color("#78694d"), 4, 1.0, .047)
  var shoots := 2 if span<1.04 else 3
  for shoot in shoots:
   var along := (shoot+.64)/shoots
   var joint := bend.lerp(end, along)
   var skew := -1.0 if shoot%2==0 else 1.0
   var aim := (outward*.72 + side*skew*rng.randf_range(.49,.97)
    + Vector3.UP*rng.randf_range(-.44,.51)).normalized()
   var length := clampf(span*rng.randf_range(.29,.50), .082, .40)
   Shoots.crown_twig(wood, leaves, joint, joint+aim*length, bough.species, tone, rng)
