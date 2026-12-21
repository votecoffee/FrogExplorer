extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const Shoots = preload("res://scripts/woodland_tree_shoots.gd")
const Crown = preload("res://scripts/woodland_crown_detail.gd")
const Fruit = preload("res://scripts/woodland_tree_fruit.gd")
const BARK_SHADER = preload("res://shaders/woodland_bark.gdshader")
static var _sapling_templates: Dictionary[Vector2i, ArrayMesh] = {}
static var _forest_templates: Dictionary[Vector3i, ArrayMesh] = {}
static var _fruiting_willow: ArrayMesh
static var _cone_bearing_fir: ArrayMesh
static var _krummholz_templates: Dictionary[int, ArrayMesh] = {}
const BIRCH_SHADER = preload("res://shaders/paper_birch.gdshader")
const OAK := &"WhiteOak"
const PINE := &"EasternWhitePine"
const BIRCH := &"PaperBirch"
const WILLOW := &"BlackWillow"
const MAPLE := &"RedMaple"
const HEMLOCK := &"EasternHemlock"
const CEDAR := &"NorthernWhiteCedar"
const SUGAR_MAPLE := &"SugarMaple"
const BEECH := &"AmericanBeech"
const HICKORY := &"ShagbarkHickory"
const TULIP := &"TulipTree"
const SYCAMORE := &"AmericanSycamore"
const BASSWOOD := &"AmericanBasswood"
const FIR := &"BalsamFir"
const COTTONWOOD := &"EasternCottonwood"
const SPRUCE := &"RedSpruce"
const SPRUCE_PERCH := Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(1.23,1.70,0.0))
const REGIONAL_HARDWOODS := [SUGAR_MAPLE,BEECH,HICKORY,TULIP,SYCAMORE]
const SPECIES := [OAK,PINE,BIRCH,WILLOW,MAPLE,HEMLOCK,CEDAR]+REGIONAL_HARDWOODS+[FIR,COTTONWOOD,SPRUCE,BASSWOOD]
const CROWN_ATLAS_GRID := Vector2i(8,4)
const CROWN_SPRAYS_PER_SPECIES := 2
const CONIFERS := [PINE,HEMLOCK,CEDAR,FIR,SPRUCE]
const MAPLES := [MAPLE,SUGAR_MAPLE]
const SAPLING_SPECIES := [BEECH,HEMLOCK,BIRCH,MAPLE]
const SAPLING_GROWTH := {
 BEECH:Vector4(1.60,.68,.20,.43), HEMLOCK:Vector4(1.49,.56,-.10,.19),
 BIRCH:Vector4(1.85,.52,.36,.40), MAPLE:Vector4(1.51,.61,.28,.37)
}
const SAPLING_BARK := {
 BEECH:Color("#77766d"), HEMLOCK:Color("#69503d"),
 BIRCH:Color("#744f42"), MAPLE:Color("#71624d")
}
const SAPLING_LEAVES := {
 BEECH:Color("#5a7541"), HEMLOCK:Color("#3d6849"),
 BIRCH:Color("#6c813d"), MAPLE:Color("#617841")
}
const BARK_TONES := {
 OAK:Color(.53,.51,.43), PINE:Color(.56,.42,.33),
 BIRCH:Color(.81,.79,.71), WILLOW:Color(.44,.39,.30),
 MAPLE:Color(.52,.49,.44), HEMLOCK:Color(.50,.32,.25), CEDAR:Color(.48,.36,.30),
 SUGAR_MAPLE:Color(.47,.42,.36), BEECH:Color(.59,.59,.54), HICKORY:Color(.42,.40,.36),
 TULIP:Color(.47,.50,.39), SYCAMORE:Color(.71,.69,.59), FIR:Color(.54,.53,.49), COTTONWOOD:Color(.54,.52,.45),
 SPRUCE:Color(.49,.43,.39), BASSWOOD:Color(.50,.49,.42)
}
const LEAF_TONES := {
 OAK:Color("#698450"), PINE:Color("#426759"),
 BIRCH:Color(.44,.54,.21), WILLOW:Color(.34,.47,.25),
 MAPLE:Color("#738641"), HEMLOCK:Color("#36563a"), CEDAR:Color("#4a6b32"),
 SUGAR_MAPLE:Color("#779452"), BEECH:Color("#637d41"), HICKORY:Color("#728447"),
 TULIP:Color(.36,.52,.25), SYCAMORE:Color("#6c8b43"), FIR:Color(.23,.36,.27), COTTONWOOD:Color(.36,.50,.25),
 SPRUCE:Color(.28,.38,.19), BASSWOOD:Color("#63834b")
}
const BARK_STRUCTURE := {
 OAK:Vector4(9,1.8,.46,.55), PINE:Vector4(7,1.52,.54,.77),
 WILLOW:Vector4(11,2.7,.43,.27), MAPLE:Vector4(8,4.2,.31,.83),
 HEMLOCK:Vector4(10,2.25,.62,.68), CEDAR:Vector4(17,1.22,.44,.19),
 SUGAR_MAPLE:Vector4(13,2.4,.43,.62), BEECH:Vector4(6,6.0,.12,.86),
 HICKORY:Vector4(11,1.6,.59,.70), TULIP:Vector4(13,1.9,.56,.32),
 SYCAMORE:Vector4(8,3.7,.29,.72), FIR:Vector4(6,5.5,.16,.85), COTTONWOOD:Vector4(12,1.55,.59,.45),
 SPRUCE:Vector4(12,4.8,.31,.78), BASSWOOD:Vector4(15,2.25,.37,.47)
}
const SPECIAL_BARK := {BEECH:1,HICKORY:2,SYCAMORE:3,COTTONWOOD:4,BASSWOOD:5,MAPLE:6,SUGAR_MAPLE:7,TULIP:8,OAK:9,HEMLOCK:10,PINE:11,CEDAR:12}
const BARK_PHOTOS := {
 OAK:preload("res://assets/woodland/tree_bark/white-oak.png"),
 PINE:preload("res://assets/woodland/tree_bark/eastern-white-pine.png"),
 BIRCH:preload("res://assets/woodland/tree_bark/paper-birch.png"),
 WILLOW:preload("res://assets/woodland/tree_bark/black-willow.png"),
 MAPLE:preload("res://assets/woodland/tree_bark/red-maple.png"),
 HEMLOCK:preload("res://assets/woodland/tree_bark/eastern-hemlock.png"),
 CEDAR:preload("res://assets/woodland/tree_bark/northern-white-cedar.png"),
 SUGAR_MAPLE:preload("res://assets/woodland/tree_bark/sugar-maple.png"),
 BEECH:preload("res://assets/woodland/tree_bark/american-beech.png"),
 HICKORY:preload("res://assets/woodland/tree_bark/shagbark-hickory.png"),
 TULIP:preload("res://assets/woodland/tree_bark/tulip-tree.png"),
 SYCAMORE:preload("res://assets/woodland/tree_bark/american-sycamore.png"),
 FIR:preload("res://assets/woodland/tree_bark/balsam-fir.png"),
 COTTONWOOD:preload("res://assets/woodland/tree_bark/eastern-cottonwood.png"),
 SPRUCE:preload("res://assets/woodland/tree_bark/red-spruce.png"),
 BASSWOOD:preload("res://assets/woodland/tree_bark/american-basswood.png")
}
# Texture repeats around the bark, repeats per metre up the trunk, and relief.
const BARK_PHOTO_SCALE := {
 OAK:Vector3(2,1.40,.92),PINE:Vector3(2,.96,.79),BIRCH:Vector3(2,1.10,.36),
 WILLOW:Vector3(2,.71,1.12),MAPLE:Vector3(2,1.03,.76),HEMLOCK:Vector3(2,1.07,.91),
 CEDAR:Vector3(2,.69,.84),SUGAR_MAPLE:Vector3(2,.88,.76),BEECH:Vector3(1,.98,.091),
 HICKORY:Vector3(2,.65,1.06),TULIP:Vector3(2,.92,.89),SYCAMORE:Vector3(2,.92,.48),
 FIR:Vector3(1,1.46,.37),COTTONWOOD:Vector3(2,.52,1.02),SPRUCE:Vector3(2,1.10,.66),BASSWOOD:Vector3(2,.92,.77)
}
static var _bark_mipmaps: Dictionary[StringName, Texture2D] = {}
# Lateral reach, collar height, and how quickly the tips dive into the soil.
const ROOT_PROFILES := {
 OAK:Vector3(1.0,1.12,1.0), PINE:Vector3(.86,.78,1.21), BIRCH:Vector3(.78,.66,1.16),
 WILLOW:Vector3(1.25,.76,.94), MAPLE:Vector3(1.30,.85,.82),
 HEMLOCK:Vector3(1.01,.94,.91), CEDAR:Vector3(1.40,1.02,.80),
 SUGAR_MAPLE:Vector3(1.23,1.01,.90), BEECH:Vector3(1.43,1.04,.75),
 HICKORY:Vector3(.87,.82,1.18), TULIP:Vector3(1.06,.74,1.13), SYCAMORE:Vector3(1.25,1.17,.86),
 FIR:Vector3(.78,.76,1.16), COTTONWOOD:Vector3(1.14,.91,.97),SPRUCE:Vector3(1.15,.76,1.14),BASSWOOD:Vector3(1.20,.96,.89)
}
const ROOT_COUNTS := {
 OAK:5,PINE:4,BIRCH:4,WILLOW:7,MAPLE:6,HEMLOCK:5,CEDAR:7,
 SUGAR_MAPLE:6,BEECH:7,HICKORY:4,TULIP:5,SYCAMORE:7,FIR:4,COTTONWOOD:6,SPRUCE:5,BASSWOOD:6
}
const TRUNK_RADII := {
 OAK:.40,PINE:.30,BIRCH:.20,WILLOW:.31,MAPLE:.32,HEMLOCK:.31,CEDAR:.38,
 SUGAR_MAPLE:.40,BEECH:.35,HICKORY:.35,TULIP:.37,SYCAMORE:.51,FIR:.27,COTTONWOOD:.47,SPRUCE:.32,BASSWOOD:.42
}
# Each tier records attachment height as a fraction of the trunk, lateral reach,
# and rise in meters. The lower beech limbs spread and the tulip tree clears its bole.
const HARDWOOD_GROWTH := {
 MAPLE:{"height":8.45,"lean":Vector2(.46,-.31),"leaf_pack":Vector3(.88,.77,.82),"starter_spread":.91,
  "tiers":[Vector3(.34,1.59,1.29),Vector3(.44,2.16,1.30),Vector3(.55,2.13,1.47),
   Vector3(.66,1.73,1.46),Vector3(.77,1.27,1.29),Vector3(.86,.79,.92)]},
 SUGAR_MAPLE:{"height":9.1,"lean":Vector2(.27,-.20),"leaf_pack":Vector3(1.15,.79,1.08),"starter_spread":1.18,
  "tiers":[Vector3(.34,2.38,.63),Vector3(.44,2.88,.92),Vector3(.55,2.75,1.08),
   Vector3(.67,2.30,1.28),Vector3(.78,1.43,1.36)]},
 BEECH:{"height":8.45,"lean":Vector2(.51,.29),"leaf_pack":Vector3(1.15,.51,1.09),"starter_spread":1.36,
  "tiers":[Vector3(.27,2.75,.38),Vector3(.37,3.33,.53),Vector3(.49,3.28,.72),
   Vector3(.60,2.72,.91),Vector3(.72,2.01,1.10),Vector3(.84,1.23,.81)]},
 HICKORY:{"height":11.7,"lean":Vector2(.19,-.105),"leaf_pack":Vector3(.95,.675,.86),"starter_spread":.94,
  "tiers":[Vector3(.46,1.60,.21),Vector3(.54,2.08,.61),Vector3(.63,2.12,.89),
   Vector3(.73,1.77,1.11),Vector3(.82,1.55,1.16),Vector3(.90,.81,.88)]},
 TULIP:{"height":13.4,"lean":Vector2(.105,.09),"leaf_pack":Vector3(.98,.81,.89),"starter_spread":.82,
  "tiers":[Vector3(.56,1.55,.86),Vector3(.61,2.15,1.04),Vector3(.66,2.49,1.14),
   Vector3(.73,2.22,1.24),Vector3(.80,1.75,1.20),Vector3(.88,1.09,.97),Vector3(.94,.60,.69)]},
 SYCAMORE:{"height":11.8,"lean":Vector2(.87,-.53),"leaf_pack":Vector3(1.25,.69,1.11),"starter_spread":1.47,
  "tiers":[Vector3(.31,2.98,1.72),Vector3(.42,3.76,1.31),Vector3(.53,3.67,1.59),
   Vector3(.65,2.92,1.51),Vector3(.77,2.11,1.32),Vector3(.88,1.21,1.13)]},
 COTTONWOOD:{"height":12.6,"lean":Vector2(.80,.38),"leaf_pack":Vector3(1.21,.94,1.05),"starter_spread":1.32,
  "tiers":[Vector3(.35,2.65,2.12),Vector3(.44,3.29,2.23),Vector3(.57,3.18,1.94),Vector3(.70,2.61,1.62),Vector3(.82,1.49,1.29)]},
 BASSWOOD:{"height":10.2,"lean":Vector2(.36,.23),"leaf_pack":Vector3(1.22,.77,1.08),"starter_spread":1.43,
  "tiers":[Vector3(.30,2.18,.47),Vector3(.40,3.08,.61),Vector3(.51,3.13,.70),
   Vector3(.62,2.61,.98),Vector3(.73,1.94,1.16),Vector3(.84,1.09,1.12)]}
}

static func bark_material(species: StringName, albedo: Texture2D, normal: Texture2D,
 moss: Texture2D = null, along_tubes: bool = false) -> Material:
 var scan := bark_photo(species)
 var scale: Vector3 = BARK_PHOTO_SCALE[species]
 if species==BIRCH:
  var birch := ShaderMaterial.new()
  birch.shader = BIRCH_SHADER
  birch.set_shader_parameter("tube_uv",along_tubes)
  birch.set_shader_parameter("bark_photo",scan)
  return birch
 if albedo and normal and moss:
  var detail := ShaderMaterial.new()
  detail.shader = BARK_SHADER
  detail.set_shader_parameter("bark_color",albedo)
  detail.set_shader_parameter("bark_normal",normal)
  detail.set_shader_parameter("moss_color",moss)
  detail.set_shader_parameter("hardwood_bark",SPECIAL_BARK.get(species,0))
  detail.set_shader_parameter("bark_photo",scan)
  detail.set_shader_parameter("bark_photo_scale",scale)
  detail.set_shader_parameter("use_bark_photo",true)
  var tint: Color = BARK_TONES[species].lightened(.15)
  detail.set_shader_parameter("bark_tint",Vector3(tint.r,tint.g,tint.b))
  detail.set_shader_parameter("bark_profile",BARK_STRUCTURE[species])
  detail.set_shader_parameter("tube_uv",along_tubes)
  return detail
 var bark := StandardMaterial3D.new()
 bark.albedo_texture = scan
 bark.uv1_scale = Vector3(scale.x,scale.y,1)
 bark.normal_enabled = normal!=null
 bark.normal_texture = normal
 bark.normal_scale = .34
 bark.vertex_color_use_as_albedo = true
 bark.roughness = .93
 return bark

static func bark_photo(species: StringName) -> Texture2D:
 if not _bark_mipmaps.has(species):
  var raw: Texture2D = BARK_PHOTOS[species]
  var image := raw.get_image()
  if image and not image.is_empty() and not image.has_mipmaps():
   if not image.is_compressed() or image.decompress()==OK:
    image.generate_mipmaps()
    raw = ImageTexture.create_from_image(image)
  _bark_mipmaps[species] = raw
 return _bark_mipmaps[species]

static func prototype(species: StringName, bark: Material, foliage: Material, detailed: bool,
 old_pine := false) -> ArrayMesh:
 var slot := Vector3i(SPECIES.find(species),int(detailed),int(old_pine))
 if not _forest_templates.has(slot):
  _forest_templates[slot] = _mature_shape(species,detailed,old_pine)
 return _tree_materials(_forest_templates[slot],bark,foliage,species==BASSWOOD)

static func fruiting_willow(bark: Material, foliage: Material) -> ArrayMesh:
 if _fruiting_willow==null:
  _fruiting_willow = _mature_shape(WILLOW,true,false,true)
 return _tree_materials(_fruiting_willow,bark,foliage)

static func cone_bearing_fir(bark: Material, foliage: Material) -> ArrayMesh:
 if _cone_bearing_fir==null:
  _cone_bearing_fir = _mature_shape(FIR,true,false,true)
 return _tree_materials(_cone_bearing_fir,bark,foliage)

static func krummholz_fir(bark: Material, foliage: Material, form: int) -> ArrayMesh:
 if not _krummholz_templates.has(form):
  _krummholz_templates[form] = _krummholz_shape(form)
 return _tree_materials(_krummholz_templates[form],bark,foliage)

static func _krummholz_shape(form: int) -> ArrayMesh:
 var wood := Forms.start()
 var needles := Forms.start()
 var distant := Forms.start()
 var rng := RandomNumberGenerator.new()
 rng.seed = 187429+form*2213
 var cards := RandomNumberGenerator.new()
 cards.seed = rng.seed+81829
 var leaf: Color = LEAF_TONES[FIR].lerp(Color("#4d704a"),.56)
 # Low mats, bank-side thickets, and a single taller flag mixed into the treeline.
 var height: float = [.49,.80,1.36][form]
 var leaders := 4 if form<2 else 3
 for leader in leaders:
  var offset := Vector3(0.05*leader,0.0,(leader%2*2-1)*(.038+.068*leader))
  var tall := height if leader==0 else height*rng.randf_range(.38,.80)
  if form==2 and leader>0:
   tall = rng.randf_range(.35,.63)
  # The bole starts upright, then bends in the direction of the surviving limbs.
  var lean := Vector3(rng.randf_range(.18,.41),0,rng.randf_range(-.15,.14))
  var stem := func(t: float) -> Vector3:
   return offset+lean*t*t+Vector3(0,tall*t,-.034*sin(t*PI*2.1+leader)*sin(t*PI))
  var path := PackedVector3Array([offset-Vector3.UP*.086])
  var girth := .049 if leader==0 else .022+leader*.003
  var radii := PackedFloat32Array([girth*.99])
  for t: float in [.19,.43,.68,.87,1.0]:
   path.append(stem.call(t))
   radii.append(girth*(1.0-.946*pow(t,.87)))
  Forms.tube(wood,path,radii,Color.WHITE,8,1.0,.079,true)

  for tier in 3:
   var t := .28+.23*tier+rng.randf_range(-.041,.043)
   var joint: Vector3 = stem.call(t)
   var spread := lerpf(1.00,.65,float(tier)*.5)
   for hand: float in [-1.0,1.0]:
    var yaw := hand*rng.randf_range(.25,.98)+.10*sin(leader*2.1+tier)
    var heading := Vector3(cos(yaw),0,sin(yaw))
    var reach := rng.randf_range(.47,.79)*spread
    if form==0:
     reach *= 1.19
    var branch_tint := leaf.lerp(Color("#515d3c"),rng.randf_range(.12,.46))
    _krummholz_branch(wood,needles,distant,joint,heading,reach,girth*lerpf(.57,.35,t),
     rng.randf_range(.045,.133),branch_tint,rng,cards)
   # Small clipped branches remain visible on the exposed side.
   var weather := joint+Vector3(-rng.randf_range(.115,.234),.05,rng.randf_range(-.14,.15))
   var elbow := joint.lerp(weather,.63)-Vector3.UP*.015
   Forms.tube(wood,[joint,elbow,weather],[girth*.32,girth*.17,.0041],Color("#a99d84"),6,1.0,.047,true)
   var splinter := weather+elbow.direction_to(weather)*rng.randf_range(.012,.033)+Vector3.UP*.013
   Forms.tube(wood,[weather,splinter],[.0032,.0007],Color("#c3b597"),5,1.0,.069,true)
  var peak: Vector3 = stem.call(.90)
  if form!=2 or leader!=0:
   var heading := Vector3(.72,.38,(leader%2*2-1)*.22).normalized()
   _krummholz_branch(wood,needles,distant,peak,heading,.30,girth*.19,.11,leaf.lightened(.09),rng,cards)
   if leader==0:
    Shoots.append(wood,needles,peak+heading*.28,heading,FIR,leaf.lightened(.19),rng)
  elif form==2:
   var top: Vector3 = path[-1]
   Forms.tube(wood,[path[-2],top,top+Vector3(.022,.045,.013)],
    [.0084,.0044,.0007],Color("#bbac92"),6,1.0,.057,true)

 # A few low, spreading limbs hug the snow-sheltered part of the crown.
 for runner in 3:
  var fan: float = [-.94,.04,1.03][runner]
  var heading := Vector3(cos(fan),0,sin(fan))
  _krummholz_branch(wood,needles,distant,Vector3(.075,.115,(runner-1)*.105),heading,
   rng.randf_range(.57,.86),.023,.046,leaf.darkened(.04),rng,cards)
 Shoots.fir_spray(wood,needles,Vector3(.008,.081,0),Vector3(-.21,.158,-.058),leaf,rng)
 Shoots.fir_spray(wood,needles,Vector3(.058,.113,.085),Vector3(-.102,.145,.161),leaf,rng)
 var tree := Forms.finish(distant,Forms.finish(wood,null,true))
 Crown.attach_modeled_foliage(tree,needles)
 return tree

static func _krummholz_branch(wood: SurfaceTool, needles: SurfaceTool, distant: SurfaceTool, joint: Vector3,
 heading: Vector3, reach: float, girth: float, rise: float, tone: Color,
 rng: RandomNumberGenerator, cards: RandomNumberGenerator) -> void:
 var across := heading.cross(Vector3.UP).normalized()
 var sag := joint+heading*reach*.48+Vector3.DOWN*(.027+.04*reach)
 var tip := joint+heading*reach+Vector3.UP*rise+across*rng.randf_range(-.076,.074)
 var shoulder := sag.lerp(tip,.50)-Vector3.UP*.038
 Forms.tube(wood,[joint,sag,shoulder,tip],[girth,girth*.67,girth*.37,.0017],Color.WHITE,6,1.0,.068,true)
 for fork in 4:
  var t := fork/3.0
  var along := .09+.83*t
  var start := sag.lerp(shoulder,along*2.0) if along<.50 else shoulder.lerp(tip,(along-.50)*2.0)
  for side: float in [-1.0,1.0]:
   var forward := (heading*(.50+.29*t)+across*side*(.87-.23*t)+Vector3.UP*(.23+.16*sin(fork+side))).normalized()
   var end := start+forward*lerpf(.26,.11,t)*rng.randf_range(.86,1.18)
   Shoots.fir_spray(wood,needles,start,end,tone,rng)
   if fork in [0,2]:
    var collar := start.lerp(end,.52)+Vector3.UP*.017
    var spray := collar+(heading*.64-across*side*.34+Vector3.UP*.49).normalized()*.126
    Shoots.fir_spray(wood,needles,collar,spray,tone.lightened(.08),rng)
 var top := tip+heading*.107+Vector3.UP*.069
 Shoots.fir_spray(wood,needles,shoulder.lerp(tip,.46),top,tone.lightened(.12),rng)
 # Match distant foliage to the authored sprays and let the shader fade it at eye level.
 var pack := Vector3(.29,.145,.23)*lerpf(.65,1.15,smoothstep(.3,.9,reach))
 leaf_bough(distant,sag.lerp(shoulder,.56),pack,cards,false,FIR,heading,tone,false)
 leaf_bough(distant,shoulder.lerp(tip,.70),pack*.88,cards,false,FIR,heading,tone,false)

static func _mature_shape(species: StringName, detailed: bool, old_pine: bool, reproductive := false) -> ArrayMesh:
 var wood := Forms.start()
 var leaves := Forms.start()
 var details := Forms.start() if species in [SPRUCE,FIR,HEMLOCK,PINE,CEDAR,WILLOW,BASSWOOD] and detailed else null
 var rng := RandomNumberGenerator.new()
 rng.seed = 116232+SPECIES.find(species)*973+int(old_pine)*6581
 match species:
  OAK: _oak(wood,leaves,rng,detailed)
  PINE: _pine(wood,leaves,details,rng,detailed,old_pine)
  BIRCH: _birch(wood,leaves,rng,detailed)
  WILLOW: _willow(wood,leaves,details,rng,detailed,reproductive)
  HEMLOCK: _hemlock(wood,leaves,details,rng,detailed)
  CEDAR: _cedar(wood,leaves,details,rng,detailed)
  FIR: _fir(wood,leaves,details,rng,detailed,reproductive)
  SPRUCE: _spruce(wood,leaves,details,rng,detailed)
  _: _regional_hardwood(wood,leaves,rng,detailed,species,details)
 var mesh := Crown.finish_cards(leaves,Forms.finish(wood,null,true))
 if details!=null:
  Forms.finish(details,mesh)
 return mesh

static func sapling(species: StringName, bark: Material, foliage: Material, variant: int) -> ArrayMesh:
 var slot := Vector2i(SAPLING_SPECIES.find(species),variant)
 if not _sapling_templates.has(slot):
  _sapling_templates[slot] = _sapling_shape(species,slot)
 return _tree_materials(_sapling_templates[slot],bark,foliage)

static func _tree_materials(template: ArrayMesh, bark: Material, foliage: Material, double_sided_details := false) -> ArrayMesh:
 # Geometry persists between visits, while each scene binds its own skin and foliage.
 var mesh := template.duplicate() as ArrayMesh
 if template.has_meta(Crown.CROWN):
  mesh.set_meta(Crown.CROWN,template.get_meta(Crown.CROWN))
 mesh.surface_set_material(0,bark)
 mesh.surface_set_material(1,foliage)
 if mesh.get_surface_count()>2:
  var skin := StandardMaterial3D.new()
  skin.vertex_color_use_as_albedo = true
  skin.roughness = .89
  if double_sided_details:
   skin.cull_mode = BaseMaterial3D.CULL_DISABLED
  mesh.surface_set_material(2,skin)
 return mesh

static func _sapling_shape(species: StringName, slot: Vector2i) -> ArrayMesh:
 var wood := Forms.start()
 var leaves := Forms.start()
 var rng := RandomNumberGenerator.new()
 var variant := slot.y
 rng.seed = 72317+slot.x*530+variant*1493
 var profile: Vector4 = SAPLING_GROWTH[species]
 var height := profile.x*(.77 if variant==0 else 1.15)
 var reach := profile.y*(.79 if variant==0 else 1.14)
 var radius := .022 if variant==0 else .036
 if species==HEMLOCK:
  radius *= .84
 var shade: Color = SAPLING_BARK[species]
 var tone: Color = SAPLING_LEAVES[species]
 var phase := rng.randf_range(-PI,PI)
 var sideways := Vector3(cos(phase),0,sin(phase))
 var hemlock := species==HEMLOCK
 var lean := sideways*reach*(.24 if hemlock else .43)
 var stem := PackedVector3Array()
 var radii := PackedFloat32Array()
 for node in 7:
  var t := float(node)/6.0
  var bend := lean*(.45*t+.55*t*t)+sideways.cross(Vector3.UP)*(.11*reach*sin(PI*t))
  var node_height := lerpf(-.055,height,t)
  if hemlock and node>=5:
   # The soft terminal shoot arches and nods past the upper tier.
   bend += sideways*reach*(.045 if node==5 else .29)
   node_height = height*(.955 if node==5 else .917)
  stem.append(bend+Vector3.UP*node_height)
  radii.append(lerpf(radius,.0026,pow(t,.83)))
 var maple := species==MAPLE
 var beech := species==BEECH
 var bark_taper := maple or beech or hemlock
 Forms.tube(wood,stem,radii,shade,8,.91,.058,bark_taper)

 var tiers := 4 if variant==0 else 6
 for tier in tiers:
  var t := lerpf(profile.w,.89,float(tier)/float(tiers-1))
  var segment := t*6.0
  var node := mini(5,floori(segment))
  var attach := stem[node].lerp(stem[node+1],segment-node)
  var angle := tier*(PI*.5 if maple else 2.39996)+rng.randf_range(-.24,.24)+(phase if maple else 0.0)
  var spread := reach*lerpf(1.0,.34,smoothstep(.28,.91,t))
  var branch_count := (2 if (tier+variant)%3==1 else 3) if hemlock else (2 if maple else 1)
  for branch in branch_count:
   var azimuth := angle+branch*(TAU/branch_count if hemlock else PI)
   if hemlock:
    azimuth += rng.randf_range(-.30,.26)
   var outward := Vector3(cos(azimuth),0,sin(azimuth))
   var collar := radius*lerpf(.61,.20,t)
   if hemlock:
    _hemlock_sapling_bough(wood,leaves,attach,outward,spread*rng.randf_range(.81,1.20),
     collar*.70,tone.lightened(.048*t),shade,rng,variant)
    continue
   var side := outward.cross(Vector3.UP)
   var lift := spread*profile.z
   var elbow := attach+outward*spread*.58+side*rng.randf_range(-.08,.08)+Vector3.UP*(.036+lift*.78)
   var tip := attach+outward*spread*rng.randf_range(.81,1.16)+Vector3.UP*lift
   Forms.tube(wood,[attach,elbow,tip],[collar,collar*.52,.0017],shade.lightened(.074),6,1.0,.08,bark_taper)
   var twig := elbow.lerp(tip,.61)+side*spread*(.37 if branch%2==0 else -.44)+Vector3.UP*.075
   Forms.tube(wood,[elbow,twig],[collar*.43,.00145],shade.lightened(.12),5,1.0,.08,bark_taper)
   if beech:
    Shoots.append(wood,leaves,tip,tip-elbow,species,tone,rng,.64)
    Shoots.append(wood,leaves,twig,twig-elbow,species,tone,rng,.52)
    if tier%2==0:
     var interior := attach.lerp(elbow,.7)
     Shoots.append(wood,leaves,interior,outward-side*.76+Vector3.UP*.33,species,tone,rng,.51)
    continue
   var leaves_size := Vector3(.37,.18,.30)*lerpf(.87,1.12,variant)
   leaf_bough(leaves,tip,leaves_size,rng,false,species,tip-elbow,tone.lightened(.075*t))
   leaf_bough(leaves,twig,leaves_size*.64,rng,false,species,twig-elbow,tone)
 var tip := stem[-1]
 if hemlock:
  var leader := tip-stem[-2]
  var fresh := tone.lerp(Color("#77985b"),.40)
  Shoots.append(wood,leaves,stem[-2].lerp(tip,.56),leader,species,fresh,rng,.57)
  leaf_bough(leaves,stem[-2].lerp(tip,.64),Vector3(.122,.088,.112),rng,false,species,leader,fresh)
 elif beech:
  Shoots.append(wood,leaves,tip,(tip-stem[-2]).normalized()*.23+sideways,species,tone,rng,.49)
 else:
  leaf_bough(leaves,tip,Vector3(.244,.25,.21),rng,true,species,tip-stem[-2],tone.lightened(.13))
 var mesh := Forms.finish(wood,null,species==BIRCH or bark_taper)
 return Crown.finish_cards(leaves,mesh)

static func _hemlock_sapling_bough(wood: SurfaceTool, leaves: SurfaceTool, attach: Vector3,
 outward: Vector3, reach: float, collar: float, tone: Color, bark: Color,
 rng: RandomNumberGenerator, variant: int) -> void:
 var across := outward.cross(Vector3.UP)
 var sway := across*reach*rng.randf_range(-.18,.18)
 var elbow := attach+outward*reach*.47+Vector3.UP*reach*.145
 var shoulder := attach+outward*reach*.76+sway*.50+Vector3.UP*reach*.068
 var tip := attach+outward*reach+sway+Vector3.DOWN*reach*rng.randf_range(.13,.25)
 Forms.tube(wood,[attach,elbow,shoulder,tip],[collar,collar*.60,collar*.31,.00130],
  bark.lightened(.11),6,.91,.048,true)
 var card := Vector3(.182,.108,.149)*lerpf(.87,1.11,variant)
 for rank: float in [-1.0,1.0]:
  var seat := elbow.lerp(shoulder,.34+rank*.28)
  var heading := (outward*.72+across*rank*.85+Vector3.DOWN*.16).normalized()
  var branch_tip := seat+heading*reach*rng.randf_range(.22,.35)
  var mid := seat.lerp(branch_tip,.57)+Vector3.UP*reach*.058
  Forms.tube(wood,[seat,mid,branch_tip],[collar*.37,collar*.20,.00078],bark.lightened(.14),6,.94,.047,true)
  var spray := (branch_tip-mid).normalized()
  Shoots.hemlock_needle_rows(leaves,seat.lerp(mid,.46),mid,branch_tip,tone,rng,.71+variant*.09)
  var live := Shoots.append(wood,leaves,branch_tip,spray,HEMLOCK,tone,rng,.86+variant*.13)
  leaf_bough(leaves,branch_tip.lerp(live,.29),card*.83,rng,false,HEMLOCK,spray,tone)
 # Short live side shoots between the longer branchlets keep the fan continuous.
 for sprig in 3:
  var seat := attach.lerp(elbow,.65) if sprig==0 else elbow.lerp(shoulder,.21+.24*sprig)
  var side := -1.0 if sprig%2==0 else 1.0
  var heading := (outward*.58+across*side*.95+Vector3.DOWN*.16).normalized()
  var end := Shoots.append(wood,leaves,seat,heading,HEMLOCK,tone,rng,.56+variant*.075)
  leaf_bough(leaves,seat.lerp(end,.57),card*.70,rng,false,HEMLOCK,heading,tone)
 Shoots.hemlock_needle_rows(leaves,elbow.lerp(shoulder,.54),shoulder,tip,tone,rng,.77+variant*.08)
 var heading := tip-shoulder
 var fresh := tone.lerp(Color("#77935b"),.28)
 var growth := Shoots.append(wood,leaves,tip,heading,HEMLOCK,fresh,rng,.74+variant*.08)
 leaf_bough(leaves,tip.lerp(growth,.35),card,rng,false,HEMLOCK,heading,fresh)

static func starter_crown(species: StringName, height: float, radius: float, seed: int,
                          trunk_top_ratio: float) -> Array[ArrayMesh]:
 var wood := Forms.start()
 var leaves := Forms.start()
 var shoot_wood := Forms.start()
 var shoot_leaves := Forms.start()
 var fruit := Forms.start() if species in Fruit.SPECIES else null
 var fruit_rng := RandomNumberGenerator.new()
 fruit_rng.seed = seed+726173
 var rng := RandomNumberGenerator.new()
 rng.seed = seed
 var shoot_rng := RandomNumberGenerator.new()
 shoot_rng.seed = seed+193747
 var shoot_tone: Color = LEAF_TONES[species]
 var conifer := species in CONIFERS
 var maple := species in MAPLES
 var sugar := species==SUGAR_MAPLE
 var tulip := species==TULIP
 var sycamore := species==SYCAMORE
 var basswood := species==BASSWOOD
 var hickory := species==HICKORY
 var oak := species==OAK
 var hemlock := species==HEMLOCK
 var pine := species==PINE
 var cedar := species==CEDAR
 var age_bark := maple or tulip or species==BEECH or sycamore or basswood or hickory or oak or hemlock or pine or cedar
 var direction := Vector3(cos(seed),0,sin(seed))
 var crown := Vector3.UP*height
 var leader_lean := .05 if tulip else .075 if conifer or species==SUGAR_MAPLE else .15
 var leader := crown+direction*(height*leader_lean)+Vector3.UP*height*(.24 if tulip else .19)
 if hemlock:
  leader += direction*height*.064-Vector3.UP*height*.045
 # Join the visual crown just inside the top of the climbable column.
 Forms.tube(wood,[crown-Vector3.UP*.055,crown+Vector3.UP*.016,
  crown.lerp(leader,.37)-direction*.027,crown.lerp(leader,.70)+Vector3.UP*(height*.071 if hemlock else 0.0),leader],
  [radius*(trunk_top_ratio-.04),radius*(trunk_top_ratio+.009),radius*.53,radius*.27,.014],
  Color.WHITE,12,1.0,.009,age_bark)
 leaf_bough(leaves,leader,Vector3(.57,.54,.53),rng,true,species,direction)
 if hemlock:
  Shoots.append(shoot_wood,shoot_leaves,crown.lerp(leader,.79)+Vector3.UP*height*.032,
   direction-Vector3.UP*.45,species,shoot_tone,shoot_rng,.83)
 if pine:
  Shoots.append(shoot_wood,shoot_leaves,crown.lerp(leader,.82),leader-crown,species,shoot_tone,shoot_rng,.91)
 if cedar:
  Shoots.append(shoot_wood,shoot_leaves,crown.lerp(leader,.68),direction+Vector3.UP*.4,species,shoot_tone,shoot_rng,.87)
 if sugar:
  for side: float in [-1.0,1.0]:
   var heading := direction.rotated(Vector3.UP,side*1.09)+Vector3.UP*.39
   Shoots.append(shoot_wood,shoot_leaves,crown.lerp(leader,.70),heading,species,shoot_tone,shoot_rng)
 var slender := species==BIRCH
 var woodland_profile: Dictionary = HARDWOOD_GROWTH.get(species,{})
 var branch_tint := Color(.84,.89,.76) if species==BASSWOOD else Color.WHITE
 for branch in 12 if conifer else 7:
  @warning_ignore("integer_division")
  var tier := branch/4
  var angle := rng.randf_range(-.29,.29)+branch*(TAU/4 if conifer else 2.40)+seed
  if maple:
   # Opposite shoots rotate between tiers. Different reach and lift soften the symmetry.
   tier = int(branch*.5)
   angle = seed+tier*PI*.5+(branch%2)*PI+rng.randf_range(-.24,.24)
  var outward := Vector3(cos(angle),0,sin(angle))
  var spread := (1.28-tier*.28) if conifer else rng.randf_range(.64,1.48)*(0.70 if slender else 1.0)
  if pine:
   angle += tier*.43
   outward = Vector3(cos(angle),0,sin(angle))
   spread *= rng.randf_range(.84,1.16)
  if cedar:
   spread *= .82-.15*tier
  spread *= float(woodland_profile.get("starter_spread",1.0))
  var attach := .59+tier*.12 if conifer else .64+branch*.038
  if maple:
   attach = .62+tier*.074
   spread *= lerpf(1.16,.71,tier/3.0)
  elif tulip:
   attach = .74+branch*.032
   spread *= lerpf(1.08,.68,branch/6.0)
  elif sycamore:
   attach = .53+branch*.056
   spread *= lerpf(1.21,.86,branch/6.0)
  elif hickory:
   attach = .62+branch*.048
   spread *= lerpf(1.12,.72,branch/6.0)
  elif oak:
   attach = .51+branch*.061
   spread *= lerpf(1.43,.98,branch/6.0)
  var fork := Vector3.UP*(height*attach+rng.randf_range(-.13,.14))
  var side := outward.cross(Vector3.UP)
  var rise := rng.randf_range(.12,.34) if conifer else rng.randf_range(.37,.78)
  if species==BEECH:
   rise *= .43
  elif species==TULIP:
   rise *= 1.58
  elif species==MAPLE:
   rise *= 1.26
  elif sycamore:
   rise *= 1.16 if branch%3==0 else .86
  elif oak and branch<4:
   rise *= .68
  elif pine:
   rise *= .56
  var shoulder := fork+outward*spread*.27+Vector3.UP*rise*.63
  var bend := fork+outward*spread*.62+side*rng.randf_range(-.14,.14)+Vector3.UP*rise*.79
  var tip := fork+outward*spread+side*rng.randf_range(-.22,.22)+Vector3.UP*rise
  if hemlock:
   tip.y -= .33
  elif species==BASSWOOD:
   tip.y -= .24
  var curved := PackedVector3Array([fork])
  for unit: float in [.25,.50,.76]:
   curved.append(fork.bezier_interpolate(shoulder,bend,tip,unit))
  curved.append(tip)
  Forms.tube(wood,curved,[radius*.35,radius*.28,radius*.19,radius*.10,.010],branch_tint,7,1.0,.08,age_bark)
  var shape := Vector3(.67,.28,.61) if conifer else Vector3(.73,.52,.65)
  if cedar:
   shape = Vector3(.58,.36,.50)
  if not woodland_profile.is_empty():
   shape = Vector3(woodland_profile.leaf_pack)*.69
  leaf_bough(leaves,tip,shape,rng,true,species,tip-bend)
  if branch<7 or hemlock or pine or cedar:
   var turn := side*(.52 if branch%2==0 else -.49)
   var contact := curved[3].lerp(tip,.80)
   var heading := (tip-bend).normalized()+turn
   var fruit_joint := Shoots.append(shoot_wood,shoot_leaves,contact,heading,species,shoot_tone,shoot_rng)
   if fruit!=null and branch%3==0:
    Fruit.append(fruit,species,fruit_joint,heading,fruit_rng)
  if maple or sycamore or basswood or hickory or oak or ((hemlock or pine or cedar) and tier<2):
   # Inner shoots carry modeled leaves between the tips where the nearby atlas fades.
   var attachment := curved[2].lerp(curved[3],.42)
   var bearing := (curved[3]-curved[2]).normalized()+side*(.90 if branch%2==0 else -.86)
   Shoots.append(shoot_wood,shoot_leaves,attachment,bearing,species,shoot_tone,shoot_rng)
  if not conifer or tier<2:
   var lateral := (outward+side*rng.randf_range(-1.2,1.2)).normalized()
   var joint := curved[3]
   var twig := joint+lateral*spread*.41+Vector3.UP*(.24 if conifer else .36)
   Forms.tube(wood,[joint,joint.lerp(twig,.64),twig],[radius*.14,.018,.006],branch_tint,5,1.0,.08,age_bark)
   leaf_bough(leaves,twig,shape*.63,rng,false,species,twig-joint)
   if branch<5:
    Shoots.append(shoot_wood,shoot_leaves,twig,(twig-joint).normalized()-side*.47,
     species,shoot_tone,shoot_rng)
 if basswood:
  _basswood_shoots(wood,shoot_wood,shoot_leaves,radius,rng,shoot_rng,2)
 return [Forms.finish(wood,null,true),Crown.finish_cards(leaves),Shoots.finish(shoot_wood,shoot_leaves,fruit)]

static func _oak(wood: SurfaceTool, leaves: SurfaceTool, rng: RandomNumberGenerator, detailed: bool) -> void:
 var leaf_rng := RandomNumberGenerator.new()
 leaf_rng.seed = rng.seed+24773
 var leaders := [Vector3(0,-.16,0),Vector3(0,.35,0),Vector3(.04,2.1,-.09),Vector3(-.13,3.8,.19),
  Vector3(.26,5.9,.29),Vector3(.76,7.6,.35),Vector3(.64,8.8,.44)]
 Forms.tube(wood,leaders,[.64,.49,.39,.313,.227,.143,.039],Color.WHITE,12 if detailed else 9,1.0,.048,true)
 var phase := rng.randf_range(0,TAU)
 for branch in 8:
  var angle := phase+branch*2.399963+rng.randf_range(-.22,.22)
  var span := Vector3(cos(angle),0,sin(angle))
  var lateral := Vector3(-span.z,0,span.x)
  var tier := branch/7.0
  var fork := Vector3(lerpf(-.06,.31,tier),3.02+branch*.55,.10+branch*.031)
  var spread := lerpf(3.28,2.06,tier)*rng.randf_range(.87,1.10)
  var knob := fork+span*spread*.38+Vector3.UP*rng.randf_range(.21,.48)
  var elbow := fork+span*spread*.73+lateral*rng.randf_range(-.28,.31)+Vector3.UP*(.43+.53*tier)
  var tip := elbow+span*spread*.27+lateral*rng.randf_range(-.53,.56)+Vector3.UP*rng.randf_range(.39,1.16)
  var girth := lerpf(.30,.129,tier)
  Forms.tube(wood,[fork,knob,elbow,tip],[girth,girth*.75,girth*.49,.016],Color.WHITE,8,1.0,.047,true)
  leaf_bough(leaves,tip,Vector3(1.63,.91,1.39)*(1.0-tier*.16),leaf_rng,detailed,OAK,tip-elbow)
  for side: float in [-1.0,1.0]:
   var joint := knob.lerp(elbow,.40+.20*side)
   var offshoot := joint+span*spread*.27+lateral*side*rng.randf_range(.58,1.17)+Vector3.UP*rng.randf_range(.58,1.17)
   if detailed:
    Forms.tube(wood,[joint,joint.lerp(offshoot,.54)+Vector3.UP*.15,offshoot],
     [girth*.42,girth*.23,.008],Color.WHITE,6,1.0,.054,true)
   leaf_bough(leaves,offshoot,Vector3(.92,.67,.81),leaf_rng,false,OAK,offshoot-joint)
 leaf_bough(leaves,leaders[-1],Vector3(1.49,.98,1.22),leaf_rng,detailed,OAK)

static func _pine(wood: SurfaceTool, leaves: SurfaceTool, cones: SurfaceTool, rng: RandomNumberGenerator,
                  detailed: bool, old_growth: bool) -> void:
 var leaf_rng := RandomNumberGenerator.new()
 leaf_rng.seed = rng.seed+17719
 var cone_rng := RandomNumberGenerator.new()
 cone_rng.seed = rng.seed+31141
 var height := 11.27 if old_growth else 8.80
 var lean := Vector3(.62,0,-.34) if old_growth else Vector3(.16,0,.09)
 var top := Vector3.UP*height+lean
 var butt := .49 if old_growth else .30
 Forms.tube(wood,[Vector3.DOWN*.12,Vector3.UP*.65,Vector3.UP*height*.35+lean*.1225,
  Vector3.UP*height*.61+lean*.3721,Vector3.UP*height*.84+lean*.7056,top],
  [butt,butt*.78,butt*.57,butt*.38,butt*.18,.012],Color.WHITE,10 if detailed else 7,1.0,.035,true)
 var first_tier := .49 if old_growth else .23
 for tier in 6:
  var level := tier/5.0
  var fraction := lerpf(first_tier,.91,level)
  var start := Vector3.UP*(height*fraction)+lean*fraction*fraction
  var reach := lerpf(3.05,1.77,pow(level,1.4)) if old_growth else lerpf(2.53,.58,level)
  var spokes := 3 if tier%3==1 else 4
  for index in spokes:
   var angle := index*TAU/spokes+tier*.83+rng.randf_range(-.25,.25)
   var radial := Vector3(cos(angle),0,sin(angle))
   var side := radial.cross(Vector3.UP)
   var span := reach*rng.randf_range(.75,1.23)
   var joint := start+Vector3.UP*rng.randf_range(-.095,.095)
   var shoulder := joint+radial*span*.29+Vector3.UP*.07
   var bend := shoulder+radial*span*.33+side*rng.randf_range(-.13,.15)-Vector3.UP*(.18-.08*level)
   var tip := joint+radial*span+side*rng.randf_range(-.29,.30)+Vector3.UP*rng.randf_range(.16,.52)
   var girth := butt*lerpf(.31,.104,level)
   Forms.tube(wood,[joint,shoulder,bend,tip],[girth,girth*.78,girth*.39,.006],Color.WHITE,6,1.0,.041,true)
   var needles := lerpf(1.0,.72,level)
   leaf_bough(leaves,bend.lerp(tip,.79),Vector3(.86,.39,.79)*needles,leaf_rng,detailed,PINE,tip-bend)
   for flank: float in [-1.0,1.0]:
    var branch := shoulder.lerp(bend,.84+.10*flank)
    var shoot := branch+radial*span*.26+side*flank*span*rng.randf_range(.22,.35)+Vector3.UP*rng.randf_range(.11,.37)
    if detailed:
     Forms.tube(wood,[branch,branch.lerp(shoot,.55)-Vector3.UP*.059,shoot],
      [girth*.31,girth*.14,.0034],Color.WHITE,5,1.0,.043,true)
    leaf_bough(leaves,shoot,Vector3(.64,.29,.56)*needles,leaf_rng,false,PINE,shoot-branch)
   if cones!=null and tier>=2 and (tier+index)%3==0:
    Fruit.append(cones,PINE,bend.lerp(tip,.88),tip-bend,cone_rng)
    if old_growth and tier%2==0:
     Fruit.append(cones,PINE,bend.lerp(tip,.77),tip-bend,cone_rng)
 if old_growth:
  # The second leader helps broaden the old crown above the clear trunk.
  var joint := Vector3.UP*(height*.71)+lean*.5041
  var bend := joint+Vector3(-.75,.89,.42)
  var tip := bend+Vector3(-.90,height*.277-1.1,.44)
  Forms.tube(wood,[joint,bend,tip],[.113,.063,.010],Color.WHITE,7,1.0,.047,true)
  leaf_bough(leaves,bend.lerp(tip,.71),Vector3(.94,.46,.80),leaf_rng,detailed,PINE,tip-bend)
  leaf_bough(leaves,tip,Vector3(.63,.48,.53),leaf_rng,false,PINE,tip-bend)
 leaf_bough(leaves,top-Vector3.UP*.19,Vector3(.60,.61,.51),leaf_rng,detailed,PINE,Vector3.UP)

static func _birch(wood: SurfaceTool, leaves: SurfaceTool, rng: RandomNumberGenerator, detailed: bool) -> void:
 for trunk in 3:
  var angle := trunk*2.4+.6
  var direction := Vector3(cos(angle),0,sin(angle))
  var h := 8.05-trunk*.87
  var radius := .205-trunk*.035
  var elbow := direction*.55+Vector3.UP*(h*.69)
  var terminal := direction*(1.13+trunk*.1)+Vector3.UP*h
  Forms.tube(wood,[direction*.14-Vector3.UP*.14,direction*.18+Vector3.UP*.68,direction*.32+Vector3.UP*(h*.41),elbow,terminal],
   [radius*1.21,radius,radius*.76,radius*.56,.016],Color.WHITE,8)
  for index in 3 if detailed else 2:
   var fork := elbow+Vector3.UP*(.1*index)
   var outward := direction.rotated(Vector3.UP,index*1.6-1.4)
   var tip := elbow.lerp(terminal,.66)+outward*rng.randf_range(.65,1.19)
   Forms.tube(wood,[fork,fork.lerp(tip,.58)+outward*.13,tip],[.071,.031,.009],Color.WHITE,5)
   leaf_bough(leaves,tip,Vector3(.84,.68,.73),rng,detailed,BIRCH,tip-fork)
  leaf_bough(leaves,terminal,Vector3(.92,.76,.72),rng,detailed,BIRCH,terminal-elbow)

static func _willow(wood: SurfaceTool, leaves: SurfaceTool, details: SurfaceTool,
                    rng: RandomNumberGenerator, detailed: bool, seed_catkins: bool) -> void:
 var shoots := RandomNumberGenerator.new()
 shoots.seed = 72819
 var seeds := RandomNumberGenerator.new()
 seeds.seed = 57836
 Forms.tube(wood,[Vector3(0,-.20,0),Vector3(.04,.41,.03),Vector3(.28,1.63,-.16),Vector3(.80,3.37,-.34),Vector3(1.51,5.2,-.67)],
  [.44,.33,.25,.157,.049],Color.WHITE,9)
 for branch in 7 if detailed else 5:
  var angle := branch*2.4-1.1
  var direction := Vector3(cos(angle),0,sin(angle))
  var start := Vector3(.34+branch*.14,1.44+branch*.43,-.27)
  var arch := start+direction*rng.randf_range(.83,1.84)+Vector3.UP*(1.55+.09*branch)
  var tip := arch+direction*rng.randf_range(.59,1.16)+Vector3.UP*.31
  Forms.tube(wood,[start,start.lerp(arch,.45)-direction*.18,arch,tip],[.144-.012*branch,.104,.050,.011],Color.WHITE,6)
  leaf_bough(leaves,arch+direction*.21,Vector3(1.01,.59,.92),rng,detailed,WILLOW,direction)
  leaf_bough(leaves,tip-Vector3.UP*.28,Vector3(.67,.64,.57),rng,detailed,WILLOW,direction-Vector3.UP*.41)
  if detailed:
   for index in 3:
    var sideways := direction.rotated(Vector3.UP,-.82+.82*index)
    var twig := tip+sideways*.48-Vector3.UP*.40
    var end := twig+sideways*.12-Vector3.UP*.33
    Forms.tube(wood,[tip,twig,end],[.026,.012,.004],Color.WHITE,5)
    var heading := (end-twig).normalized()
    var joint := Shoots.append(details,leaves,end,heading,WILLOW,LEAF_TONES[WILLOW],shoots)
    if seed_catkins and index==1 and branch%2==0:
     Fruit.willow_catkin(details,joint,sideways,seeds)

static func _spruce(wood: SurfaceTool, leaves: SurfaceTool, details: SurfaceTool,
                   rng: RandomNumberGenerator, detailed: bool) -> void:
 var shoots := RandomNumberGenerator.new()
 shoots.seed = 579713
 const HEIGHT := 9.8
 const TIERS := [.190,.273,.371,.485,.593,.696,.79,.877,.945]
 var top := Vector3(.12,HEIGHT,.035)
 Forms.tube(wood,[Vector3.DOWN*.15,Vector3.UP*.43,Vector3.UP*3.5,
  Vector3(.045,6.67,.012),top],[.39,.31,.183,.084,.008],Color.WHITE,9,1.0,.062)
 for tier in TIERS.size():
  var fraction: float = TIERS[tier]
  var joint := Vector3(.09*fraction*fraction,HEIGHT*fraction,.035*fraction*fraction)
  var width := 2.53*pow((1.0-fraction)/.81,1.16)
  var spokes := 5 if tier==0 else (5 if detailed else 3)
  for branch in spokes:
   var first := tier==0 and branch==0
   var azimuth := 0.0 if first else branch*TAU/spokes+tier*.89+rng.randf_range(-.22,.22)
   var heading := Vector3(cos(azimuth),0,sin(azimuth))
   var side := heading.cross(Vector3.UP)
   var reach := width*(.90 if first else rng.randf_range(.73,1.12))
   var dip := lerpf(.29,.045,fraction)
   var bow := joint+heading*reach*.54-Vector3.UP*dip
   if first:
    bow = SPRUCE_PERCH.origin
   var tip := joint+heading*reach+Vector3.UP*(.035+.16*fraction)
   Forms.tube(wood,[joint,bow,tip],[.084*(1.0-fraction),.035*(1.0-fraction),.005],Color.WHITE,5)
   var spread := (1.0-.63*fraction)*Vector3(.84,.36,.77)
   leaf_bough(leaves,bow.lerp(tip,.68),spread,rng,detailed,SPRUCE,tip-bow)
   for fork: float in [-1.0,1.0]:
    var foot := joint.lerp(bow,.44+.16*fork)
    var end := foot+heading*reach*.34+side*fork*reach*.29-Vector3.UP*dip*.74
    if detailed:
     Forms.tube(wood,[foot,foot.lerp(end,.59),end],[.021,.013,.003],Color.WHITE,5)
    leaf_bough(leaves,foot.lerp(end,.75),spread*.74,rng,false,SPRUCE,end-foot)
   if details!=null and branch%2==0:
    if tier<4:
     Shoots.append(details,leaves,tip,(tip-bow).normalized(),SPRUCE,LEAF_TONES[SPRUCE],shoots)
    if tier>=1:
     Fruit.append(details,SPRUCE,bow.lerp(tip,.72),heading,rng)
 leaf_bough(leaves,top-Vector3.UP*.24,Vector3(.32,.48,.32),rng,detailed,SPRUCE,Vector3.UP)

static func _hemlock(wood: SurfaceTool, leaves: SurfaceTool, cones: SurfaceTool,
                     rng: RandomNumberGenerator, detailed: bool) -> void:
 var leaf_rng := RandomNumberGenerator.new()
 leaf_rng.seed = rng.seed+29395
 var cone_rng := RandomNumberGenerator.new()
 cone_rng.seed = rng.seed+31256
 const HEIGHT := 10.4
 var lean := rng.randf_range(.93,1.22)
 var heading := Vector3(cos(lean),0,sin(lean))
 var crown := heading*.43+Vector3.UP*(HEIGHT-.54)
 var hook := crown+heading*.20+Vector3.UP*.67
 var leader := hook+heading*.42-Vector3.UP*.22
 var shaft := [Vector3.DOWN*.14,Vector3(.027,.61,-.039),Vector3(-.074,3.39,-.04),
  heading*.17+Vector3.UP*6.48,crown,hook,leader]
 Forms.tube(wood,shaft,[.44,.355,.282,.170,.061,.028,.005],Color.WHITE,10,1.0,.059,true)
 for tier in 8:
  var stage := tier/7.0
  var level := lerpf(1.12,9.64,stage)
  var spread := 2.62*pow(1.0-.87*stage,.91)
  var phase := lean+tier*1.37+rng.randf_range(-.22,.22)
  var spokes := 4 if tier<6 else 3
  for limb in spokes:
   var angle := phase+limb*TAU/spokes+rng.randf_range(-.19,.19)
   var outward := Vector3(cos(angle),0,sin(angle))
   var side := outward.cross(Vector3.UP)
   var start := Vector3(.11*sin(2.6*stage),level+rng.randf_range(-.27,.31)*(1.0-stage*.54),.16*stage)
   var reach := spread*rng.randf_range(.88,1.12)
   var bend := start+outward*reach*.60+Vector3.UP*(.14-.04*stage)
   var sweep := bend+outward*reach*.29+side*rng.randf_range(-.11,.12)-Vector3.UP*(.12+.041*reach)
   var tip := sweep+outward*reach*.21-Vector3.UP*(.13+.092*reach)
   var radius := lerpf(.112,.034,stage)
   Forms.tube(wood,[start,bend,sweep,tip],[radius,radius*.65,radius*.29,.0048],Color.WHITE,6,1.0,.056,true)
   var layers := Vector3(.82,.30,.68)*lerpf(1.06,.57,stage)
   leaf_bough(leaves,sweep.lerp(tip,.39),layers,leaf_rng,detailed,HEMLOCK,tip-sweep)
   if tier<7:
    var hanging := bend.lerp(sweep,.27)-Vector3.UP*reach*.139+side*.24*sin(angle+stage)
    leaf_bough(leaves,hanging,layers*Vector3(.67,1.19,.76),leaf_rng,false,HEMLOCK,tip-bend)
   for offset: float in [-1.0,1.0]:
    var joint := bend.lerp(sweep,.14+.19*(offset+1.0))
    var end := joint+side*offset*reach*rng.randf_range(.23,.38)+outward*reach*.25-Vector3.UP*reach*.123
    if detailed and tier<6:
     Forms.tube(wood,[joint,joint.lerp(end,.57)+Vector3.UP*.038,end],
      [radius*.34,radius*.19,.0035],Color.WHITE,5,1.0,.037,true)
    if tier<6 or offset>0:
     leaf_bough(leaves,end,layers*.82,leaf_rng,false,HEMLOCK,end-joint)
   if cones!=null and limb==0 and tier in [0,2,3,5]:
    Fruit.append(cones,HEMLOCK,sweep.lerp(tip,.84),tip-sweep,cone_rng)
 leaf_bough(leaves,hook.lerp(leader,.76),Vector3(.49,.30,.41),leaf_rng,detailed,HEMLOCK,leader-hook)
 leaf_bough(leaves,crown.lerp(shaft[3],.17)-heading*.28,Vector3(.48,.41,.43),leaf_rng,false,HEMLOCK,-heading)
 leaf_bough(leaves,crown,Vector3(.51,.42,.45),leaf_rng,false,HEMLOCK,heading)

static func _cedar(wood: SurfaceTool, leaves: SurfaceTool, cones: SurfaceTool, rng: RandomNumberGenerator,
                   detailed: bool) -> void:
 var foliage_rng := RandomNumberGenerator.new()
 foliage_rng.seed = rng.seed+4819
 var shoot_rng := RandomNumberGenerator.new()
 shoot_rng.seed = rng.seed+8421
 var height := 7.62
 var stem := func(t: float) -> Vector3:
  return Vector3(.40*t-.32*sin(t*PI*1.54),height*t,-.22*sin(t*TAU))
 var top: Vector3 = stem.call(1.0)
 Forms.tube(wood,[Vector3.DOWN*.14,stem.call(.085),stem.call(.25),stem.call(.49),
  stem.call(.72),stem.call(.91),top],[.445,.29,.215,.152,.092,.042,.007],
  Color.WHITE,9 if detailed else 7,1.0,.099,true)
 var fork: Vector3 = stem.call(.31)
 var second := Vector3(-.66,height*.60,.19)
 var second_top := Vector3(-.83,height*.87,.37)
 Forms.tube(wood,[fork,Vector3(-.39,height*.46,.065),second,second_top],
  [.146,.118,.072,.008],Color.WHITE,7,1.0,.072,true)
 leaf_bough(leaves,second.lerp(second_top,.84),Vector3(.45,.54,.44),foliage_rng,detailed,CEDAR,second_top-second)
 for tier in 7:
  var level := tier/6.0
  var fraction := lerpf(.25,.90,level)
  var reach := lerpf(1.69,.40,pow(level,.82))
  for spoke in 4:
   var angle := spoke*TAU*.25+tier*.73+rng.randf_range(-.36,.36)
   var outward := Vector3(cos(angle),0,sin(angle))
   var side := outward.cross(Vector3.UP)
   var base: Vector3 = stem.call(fraction+rng.randf_range(-.032,.026))
   if outward.x<-.44 and tier in [2,3,4,5]:
    base = fork.lerp(second,clampf((fraction-.31)/.29,0.0,1.0)) if fraction<.60 else second.lerp(second_top,(fraction-.60)/.27)
   var length := reach*rng.randf_range(.81,1.19)
   var bend := base+outward*length*.58+side*rng.randf_range(-.11,.10)-Vector3.UP*.085
   var tip := base+outward*length+Vector3.UP*rng.randf_range(.14,.39)
   var radius := lerpf(.093,.029,level)
   Forms.tube(wood,[base,bend,tip],[radius,radius*.58,.005],Color.WHITE,6,1.0,.056,true)
   var pack := Vector3(.68,.35,.60)*(1.0-.41*level)
   leaf_bough(leaves,bend.lerp(tip,.63),pack,foliage_rng,detailed,CEDAR,tip-bend)
   for flank: float in [-1.0,1.0]:
    var joint := base.lerp(bend,.72)
    var branchlet := joint+outward*length*.31+flank*side*length*.36+Vector3.UP*.12
    if detailed:
     Forms.tube(wood,[joint,branchlet],[radius*.31,.003],Color.WHITE,5,1.0,.039,true)
    leaf_bough(leaves,branchlet,pack*.77,foliage_rng,false,CEDAR,branchlet-joint)
   if detailed and tier<3 and (tier+spoke)%2==0:
    var stem_tip := Shoots.append(wood,leaves,tip,tip-bend,CEDAR,LEAF_TONES[CEDAR],shoot_rng)
    if tier>0:
     Fruit.append(cones,CEDAR,stem_tip,tip-bend,shoot_rng)
     Fruit.append(cones,CEDAR,stem_tip.lerp(tip,.11)+side*.006,tip-bend,shoot_rng)
 leaf_bough(leaves,top-Vector3.UP*.19,Vector3(.42,.54,.40),foliage_rng,detailed,CEDAR,Vector3.UP)

static func _fir(wood: SurfaceTool, leaves: SurfaceTool, details: SurfaceTool, rng: RandomNumberGenerator,
                  detailed: bool, reproductive: bool) -> void:
 var shoots := RandomNumberGenerator.new()
 shoots.seed = 59247
 var height := 8.65
 var crown := Vector3(.07,height-.78,.04)
 var top := Vector3(.04,height,0)
 Forms.tube(wood,[Vector3(0,-.16,0),Vector3(.025,.53,0),Vector3(.08,height*.35,-.06),
  Vector3(-.07,height*.65,.05),crown,top],[.37,.27,.19,.105,.033,.011],Color.WHITE,9,1.0,.073)
 var tiers := 9 if detailed else 7
 for tier in tiers:
  var unit := tier/float(tiers)
  var start := Vector3(.10*sin(tier),height*(.17+.77*unit),.08*unit)
  var width := 1.79*pow(1.0-unit,1.13)
  for spoke in (5 if detailed else 3):
   var angle := spoke*TAU/(5 if detailed else 3)+tier*.79+rng.randf_range(-.22,.22)
   var outward := Vector3(cos(angle),0,sin(angle))
   var bend := start+outward*width*.61+Vector3.UP*.02
   var tip := start+outward*width+Vector3.UP*.23*(1.0-unit*.6)
   Forms.tube(wood,[start,bend,tip],[.078*(1.0-unit*.57),.034,.007],Color.WHITE,5)
   var middle := bend.lerp(tip,.48)
   var size := Vector3(.68,.27,.52)
   size *= 1.0-.41*unit
   leaf_bough(leaves,middle,size,rng,detailed,FIR,tip-bend)
   leaf_bough(leaves,start.lerp(bend,.69)+Vector3.UP*.12,size*.83,rng,false,FIR,bend-start)
   if details!=null and spoke%2==0 and tier<3:
    Shoots.append(details,leaves,tip,(tip-bend).normalized(),FIR,LEAF_TONES[FIR],shoots)
   if reproductive and tier>=6 and spoke in [0,2]:
    Fruit.balsam_fir_cone(details,bend.lerp(tip,.62),outward,shoots)
   if detailed and tier<4:
    var side := outward.cross(Vector3.UP)
    for offset: float in [-1.0,1.0]:
     var fork := bend.lerp(tip,.44)
     var shoot := tip+side*width*.26*offset-Vector3.UP*.12
     Forms.tube(wood,[fork,fork.lerp(shoot,.48),shoot],[.019,.013,.004],Color.WHITE,5)
     leaf_bough(leaves,shoot,size*.72,rng,false,FIR,shoot-fork)
 leaf_bough(leaves,top.lerp(crown,.8),Vector3(.41,.60,.39),rng,detailed,FIR,top-crown)

static func _regional_hardwood(wood: SurfaceTool, leaves: SurfaceTool, rng: RandomNumberGenerator,
                                detailed: bool, species: StringName, details: SurfaceTool) -> void:
 var profile: Dictionary = HARDWOOD_GROWTH[species]
 var height: float = profile.height
 var radius: float = TRUNK_RADII[species]
 var lean: Vector2 = profile.lean
 var shape: Vector3 = profile.leaf_pack
 var maple := species in MAPLES
 var tulip := species==TULIP
 var beech := species==BEECH
 var sycamore := species==SYCAMORE
 var basswood := species==BASSWOOD
 var hickory := species==HICKORY
 var stable_limbs := maple or tulip or beech or sycamore or basswood or hickory
 var leaf_rng := rng
 var fruit_rng := RandomNumberGenerator.new() if details!=null else null
 if fruit_rng!=null:
  fruit_rng.seed = rng.seed+53281
 if stable_limbs:
  # Foliage detail can vary by LOD while limb shape stays seeded the same way.
  leaf_rng = RandomNumberGenerator.new()
  leaf_rng.seed = rng.seed+8927
 var shaft := func(t: float) -> Vector3:
  var sweep := -.22*sin(t*TAU) if beech else 0.0
  return Vector3(lean.x*t*t+sweep,height*t,lean.y*t*t)
 var points := PackedVector3Array([Vector3.DOWN*.17])
 var radii := PackedFloat32Array([radius*1.21])
 for t: float in [.047,.22,.39,.57,.74,.90,1.0]:
  points.append(shaft.call(t))
  radii.append(radius*lerpf(.98,.055,pow(t,1.19)))
 Forms.tube(wood,points,radii,Color.WHITE,11 if detailed else 8,1.0,.022 if hickory else .075,stable_limbs)
 var tiers: Array = profile.tiers
 var turn := rng.randf_range(0,TAU)
 var branch_tint := Color(.84,.89,.76) if species==BASSWOOD else Color.WHITE
 for tier in tiers.size():
  var limb: Vector3 = tiers[tier]
  var branch_count := 2 if stable_limbs or detailed or tier%2==0 else 1
  if (tulip or sycamore or basswood or hickory) and tier in [0,tiers.size()-1]:
   branch_count = 1
  for branch in branch_count:
   var azimuth := turn+(tier*2+branch)*2.399963+rng.randf_range(-.28,.28)
   if maple:
    azimuth = turn+tier*1.64+branch*PI+rng.randf_range(-.23,.23)
   var out := Vector3(cos(azimuth),0,sin(azimuth))
   var side := out.cross(Vector3.UP)
   var joint: Vector3 = shaft.call(limb.x+rng.randf_range(-.023,.023))
   var spread := limb.y*rng.randf_range(.83,1.14)
   var climb := limb.z*rng.randf_range(.76,1.23)
   var shoulder := joint+out*spread*.33+Vector3.UP*climb*.52
   var elbow := joint+out*spread*.67+side*rng.randf_range(-.29,.29)+Vector3.UP*climb*.77
   var tip := joint+out*spread+side*rng.randf_range(-.31,.31)+Vector3.UP*climb
   if species==BASSWOOD:
    tip.y -= .26 if tier<3 else .14
   elif beech and tier<3:
    tip.y -= .21+tier*.035
   elif sycamore:
    tip += side*spread*(.14 if branch==0 else -.18)
   elif hickory and tier==0:
    tip.y -= .29
   var taper := .78-.084*tier if sycamore else .72-.088*tier
   var thickness := radius*taper*(.87 if branch==1 else 1.0)
   Forms.tube(wood,[joint,shoulder,elbow,tip],[thickness,thickness*.69,thickness*.37,.009],
    branch_tint,6,1.0,.08,stable_limbs)
   var extent := shape*(1.0-tier*.052)
   leaf_bough(leaves,tip,extent,leaf_rng,detailed,species,tip-elbow)
   if details!=null and tier in [0,2,3] and branch==0:
    Fruit.append(details,species,elbow.lerp(tip,.76),tip-elbow,fruit_rng)
   var offshoots := 2 if (stable_limbs or detailed) and tier<4 else 1
   for fork in offshoots:
    var fork_side := float(fork*2-1)
    var sprout := shoulder.lerp(elbow,.48+fork*.39)
    var fork_span := spread*rng.randf_range(.17,.28)
    var fork_rise := (.19+climb*rng.randf_range(.26,.51))*(.67 if species==BEECH else 1.0)
    var new_tip := sprout+out*spread*.24+side*fork_side*fork_span+Vector3.UP*fork_rise
    if detailed:
     Forms.tube(wood,[sprout,sprout.lerp(new_tip,.58),new_tip],
      [thickness*.32,thickness*.15,.005],branch_tint,5,1.0,.08,stable_limbs)
    leaf_bough(leaves,new_tip,extent*(.72 if detailed or stable_limbs else .57),leaf_rng,false,species,new_tip-sprout)
   if (species==SUGAR_MAPLE or basswood or (hickory and tier>0)) and tier<4:
    # Interior laterals fill the crown between the main limbs.
    var inner_joint := elbow
    var inner_tip := elbow.lerp(tip,.21)+Vector3.UP*(.53-tier*.039)+side*.21*(1-2*branch)
    if basswood:
     inner_joint = shoulder.lerp(elbow,.43)
     inner_tip = inner_joint+Vector3.UP*(.81-tier*.072)+side*.41*(1-2*branch)
    elif hickory:
     inner_joint = shoulder.lerp(elbow,.28)
     inner_tip = inner_joint+Vector3.UP*(.65-tier*.055)+side*.32*(1-2*branch)
    if detailed:
     Forms.tube(wood,[inner_joint,inner_joint.lerp(inner_tip,.53),inner_tip],
      [thickness*.28,thickness*.128,.004],branch_tint,5,1.0,.08,true)
    leaf_bough(leaves,inner_tip,extent*Vector3(.86,1.01,.92),leaf_rng,false,species,inner_tip-inner_joint)
 var top: Vector3 = shaft.call(.97)
 leaf_bough(leaves,top,shape*.91,leaf_rng,detailed,species,Vector3(lean.x,.83,lean.y).normalized())
 if detailed and hickory:
  _hickory_plates(wood,rng,points,radii)
 if species==COTTONWOOD:
  # An upright secondary leader breaks up the silhouette of the wide crown.
  var split: Vector3 = shaft.call(.35)
  var outward := Vector3(cos(turn+.89),0,sin(turn+.89))
  var bend := split+Vector3.UP*2.1+outward*.58
  var shoulder := split+Vector3.UP*4.34+outward*1.39
  var tip := split+Vector3.UP*6.75+outward*2.02
  Forms.tube(wood,[split,bend,shoulder,tip],[radius*.67,radius*.41,radius*.22,.018],Color.WHITE,8,1.0,.045)
  var fork := shoulder+outward*.91+Vector3.UP*1.36
  Forms.tube(wood,[shoulder,shoulder.lerp(fork,.54),fork],[radius*.20,.041,.008],Color.WHITE,5)
  leaf_bough(leaves,tip,shape*.95,rng,detailed,species,tip-shoulder)
  leaf_bough(leaves,fork,shape*.77,rng,detailed,species,fork-shoulder)
 elif sycamore:
  # A second heavy stem splits low and opens away from the main crown.
  var split: Vector3 = shaft.call(.36)
  var dir := Vector3(cos(turn+1.47),0,sin(turn+1.47))
  var side := dir.cross(Vector3.UP)
  var elbow := split+dir*1.03+Vector3.UP*1.60
  var shoulder := split+dir*2.08+side*.31+Vector3.UP*3.82
  var tip := split+dir*2.83-side*.36+Vector3.UP*6.10
  Forms.tube(wood,[split,elbow,shoulder,tip],[radius*.66,radius*.48,radius*.27,.018],Color.WHITE,9,1.0,.066,true)
  var outside := shoulder+dir*1.33+side*.83+Vector3.UP*1.03
  Forms.tube(wood,[shoulder,shoulder.lerp(outside,.68),outside],[radius*.17,.044,.007],Color.WHITE,6,1.0,.08,true)
  leaf_bough(leaves,tip,shape*.80,leaf_rng,detailed,species,tip-shoulder)
  leaf_bough(leaves,outside,shape*.66,leaf_rng,false,species,outside-shoulder)
 elif detailed and basswood:
  _basswood_shoots(wood,wood,leaves,radius,rng,leaf_rng,3)

static func _basswood_shoots(stems: SurfaceTool, twigs: SurfaceTool, leaves: SurfaceTool,
                             radius: float, rng: RandomNumberGenerator,
                             shoot_rng: RandomNumberGenerator, count: int) -> void:
 var phase := rng.randf_range(0.0,TAU)
 for shoot in count:
  var angle := phase+shoot*2.399963
  var heading := Vector3(cos(angle),0,sin(angle))
  var across := heading.cross(Vector3.UP)
  var base := heading*radius*.72+Vector3.DOWN*.058
  var knee := base+heading*(radius*.56+.11)+Vector3.UP*rng.randf_range(.30,.49)
  var bend := knee+heading*rng.randf_range(.13,.23)+across*.058+Vector3.UP*rng.randf_range(.25,.40)
  var tip := bend+heading*rng.randf_range(.07,.14)-across*.049+Vector3.UP*rng.randf_range(.29,.54)
  var thickness := radius*.077
  Forms.tube(stems,[base,knee,bend,tip],[thickness,thickness*.70,thickness*.37,.0026],
   Color(.71,.78,.66),6,1.0,.063,true)
  Shoots.append(twigs,leaves,knee.lerp(bend,.70),heading+across*.97+Vector3.UP*.27,
   BASSWOOD,LEAF_TONES[BASSWOOD],shoot_rng,.76)
  Shoots.append(twigs,leaves,tip,heading-across*.72+Vector3.UP*.38,
   BASSWOOD,LEAF_TONES[BASSWOOD],shoot_rng,.61)

static func _hickory_plates(wood: SurfaceTool, rng: RandomNumberGenerator,
                            trunk: PackedVector3Array, radii: PackedFloat32Array) -> void:
 # Follow the tapered trunk segment by segment so the center of each strip hugs the bole.
 const QUAD := [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),
  Vector2i(0,1),Vector2i(1,0),Vector2i(1,1)]
 var phase := rng.randf_range(0,TAU)
 for index in 42:
  var angle := phase+index*2.399963
  var base := rng.randf_range(.30,trunk[-1].y*.45)
  var length := rng.randf_range(.39,1.21)
  var width := rng.randf_range(.059,.18)
  var lower := rng.randf_range(.018,.072)
  var upper := rng.randf_range(.012,.076)
  var wash := Color("#c0b9ac").darkened(rng.randf_range(.02,.19))
  for segment in 5:
   for corner: Vector2i in QUAD:
    var t := float(segment+corner.x)/5.0
    var y := base+t*length
    var row := 0
    while row+1<trunk.size()-1 and y>trunk[row+1].y:
     row += 1
    var blend := inverse_lerp(trunk[row].y,trunk[row+1].y,y)
    var center := trunk[row].lerp(trunk[row+1],blend)
    var radius := lerpf(radii[row],radii[row+1],blend)
    var taper := .45+.55*sin(PI*t)
    var a := angle+width*(2.0*corner.y-1.0)*taper+.041*sin(t*5.87+angle)
    var lift := lower*pow(1.0-smoothstep(0.0,.48,t),2.0)+upper*pow(smoothstep(.56,1.0,t),1.8)
    var reach := Forms.trunk_facet_radius(radius,a,PI/11.0)+.003+lift
    wood.set_uv(Vector2(a/TAU,y))
    wood.set_uv2(Vector2(radius,-1))
    wood.set_color(wash)
    wood.add_vertex(center+Vector3(sin(a),0,cos(a))*reach)
 wood.set_uv2(Vector2(-1,-1))

static func leaf_bough(surface: SurfaceTool, center: Vector3, size: Vector3,
                       rng: RandomNumberGenerator, detailed: bool, species: StringName,
                       heading: Vector3 = Vector3.ZERO, young_tone := Color.TRANSPARENT,
                       register_detail := true) -> void:
 var tone: Color = LEAF_TONES[species]
 if young_tone.a>0.0:
  tone = young_tone
 elif species==MAPLE:
  # Mix stages of early fall color within the same crown.
  tone = tone.lerp(Color("#bb6241") if rng.randf()>.51 else Color("#737e3c"),rng.randf_range(.28,.78))
 elif species==SUGAR_MAPLE:
  tone = tone.lerp(Color("#c99a40") if rng.randf()<.68 else Color("#7f853a"),rng.randf_range(.23,.71))
 elif species==BEECH or species==HICKORY:
  tone = tone.lerp(Color("#a48c35"),rng.randf_range(.0,.48))
 if register_detail:
  Crown.add_bough(surface,center,size,heading,species,tone,rng.state)
 var first_tile := SPECIES.find(species)*CROWN_SPRAYS_PER_SPECIES
 var phase := rng.randf()*TAU
 var conifer := species in CONIFERS
 var spread_width := maxf(size.x,size.z)
 var card_length := spread_width-.34*maxf(0.0,spread_width-1.0)
 var count := (18 if conifer else 21) if detailed else (8 if conifer else 9)
 if detailed:
  count += ceili(8.0*maxf(0.0,spread_width-1.0))
 var bias := heading.normalized()*.64
 for index in count:
  var angle := phase+2.399963*index
  var vertical := (index+.50)*2.0/count-1.0
  var latitude := sqrt(1.0-vertical*vertical)
  var radial := Vector3(cos(angle)*latitude,vertical,sin(angle)*latitude)
  var reach := rng.randf_range(.58,.91)
  var spread := center+radial*size*reach
  var direction := (Vector3(radial.x,radial.y*(.40 if conifer else .68),radial.z)+bias).normalized()
  var length := card_length*rng.randf_range(.78,1.22)
  var width := length*rng.randf_range(.38,.60)
  var reference := Vector3.UP if absf(direction.y)<.94 else Vector3.RIGHT
  var side := direction.cross(reference).normalized()
  var roll := rng.randf_range(-.58,.58) if conifer else rng.randf_range(-1.35,1.35)
  if index%5==0:
   roll += PI*.29
  side = side.rotated(direction,roll)
  var lift := size.y*rng.randf_range(.08,.28)
  var tint := tone.lerp(Color(.56,.57,.33),rng.randf_range(.02,.19)).darkened(rng.randf_range(0,.23))
  var tile := first_tile+(index+floori(phase*3.0))%CROWN_SPRAYS_PER_SPECIES
  _branch_spray(surface,spread-direction*length*.57,direction*length,side*width,lift,tile,tint,species==COTTONWOOD,detailed)

static func _branch_spray(surface: SurfaceTool, base: Vector3, axis: Vector3, across: Vector3,
                          lift: float, tile: int, tint: Color, flutter: bool, detailed: bool) -> void:
 # Two gently folded sections give each spray different lighting along its length.
 var grid := Vector2(CROWN_ATLAS_GRID)
 var tile_origin := Vector2(tile%CROWN_ATLAS_GRID.x,floori(tile/grid.x))
 var normal := across.cross(axis).normalized()
 var lanes := 2 if detailed else 1
 for segment in 2:
  for lane in lanes:
   for corner: Vector2 in [Vector2(0,0),Vector2(0,1),Vector2(1,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
    var t := (segment+corner.x)*.5
    var u := (lane+corner.y)/lanes
    var side := 2.0*u-1.0
    var ridge := sin(PI*t)*lift*.43*(1.0-side*side)
    var camber := lift*sin(PI*t)-lift*.53*t*t*side
    var width := (.72+.28*sin(PI*t))*side
    surface.set_uv((tile_origin+Vector2(t,u))/grid)
    surface.set_uv2(Vector2(t,-3 if flutter else -2))
    surface.set_color(tint)
    surface.add_vertex(base+axis*t+across*width+Vector3.UP*camber+normal*ridge)
 surface.set_uv(Vector2.ZERO)
 surface.set_uv2(Vector2(-1,-1))

static func lobed_leaf(surface: SurfaceTool, species: StringName, base: Vector3, tip: Vector3,
                       across: Vector3, tone: Color) -> void:
 if species in MAPLES or species in [OAK,TULIP,BEECH,SYCAMORE]:
  Shoots.deciduous_litter(surface,species,base,tip,tone)
  return
 var outline := [Vector2(0,0),Vector2(.19,.17),Vector2(.35,.34),Vector2(.185,.39),
  Vector2(.43,.67),Vector2(.13,.60),Vector2(.20,.80),Vector2(0,1)]
 match species:
  COTTONWOOD:
   outline = [Vector2(0,0),Vector2(.32,.06),Vector2(.46,.16),Vector2(.42,.20),
    Vector2(.46,.25),Vector2(.37,.31),Vector2(.40,.36),Vector2(.31,.43),
    Vector2(.33,.48),Vector2(.24,.55),Vector2(.26,.60),Vector2(.15,.69),Vector2(.10,.77),Vector2(0,1)]
 var blade := tip-base
 var width := across.normalized()*blade.length()
 var crease := base+blade*.47+Vector3.UP*blade.length()*.045
 for side: float in [-1.0,1.0]:
  for index in range(1,outline.size()):
   var from: Vector2 = outline[index-1]
   var to: Vector2 = outline[index]
   Forms.triangle(surface,crease,base+blade*from.y+width*from.x*side,
    base+blade*to.y+width*to.x*side,tone.lightened(side*.075))
