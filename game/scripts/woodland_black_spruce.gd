extends RefCounted

const Trees = preload("res://scripts/woodland_trees.gd")
const Forms = Trees.Forms
const Shoots = Trees.Shoots
const Fruit = Trees.Fruit
const Crown = Trees.Crown
const SPECIES := &"BlackSpruce"
const BARK_PHOTO = preload("res://assets/woodland/tree_bark/black-spruce.png")
const HEIGHTS := [5.42,2.71]
const RADII := [.113,.062]
const NEEDLE := Color("#4a715c")
const TWIG := Color("#815b45")

static var _templates: Dictionary[int,ArrayMesh] = {}
static var _bark_photo: Texture2D

static func bark_material(base: Material) -> Material:
 if _bark_photo==null:
  var image := BARK_PHOTO.get_image()
  if not image.is_compressed() or image.decompress()==OK:
   image.generate_mipmaps()
   _bark_photo = ImageTexture.create_from_image(image)
  else:
   _bark_photo = BARK_PHOTO
 if base is ShaderMaterial and base.shader==Trees.BARK_SHADER:
  var bark := base.duplicate() as ShaderMaterial
  bark.set_shader_parameter("bark_photo",_bark_photo)
  bark.set_shader_parameter("use_bark_photo",true)
  bark.set_shader_parameter("bark_photo_scale",Vector3(2.0,2.1,.57))
  bark.set_shader_parameter("bark_tint",Vector3(.50,.45,.39))
  bark.set_shader_parameter("bark_profile",Vector4(15,5.1,.34,.68))
  bark.set_shader_parameter("hardwood_bark",0)
  bark.set_shader_parameter("tube_uv",true)
  bark.set_shader_parameter("tube_moss",.38)
  return bark
 var bark := StandardMaterial3D.new()
 bark.albedo_texture = _bark_photo
 bark.uv1_scale = Vector3(2.0,2.1,1.0)
 bark.roughness = .91
 return bark

static func prototype(form: int, bark: Material, foliage: Material) -> ArrayMesh:
 if not _templates.has(form):
  _templates[form] = _shape(form)
 var source := _templates[form]
 var tree := source.duplicate() as ArrayMesh
 tree.set_meta(Crown.CROWN,source.get_meta(Crown.CROWN))
 tree.surface_set_material(0,bark)
 tree.surface_set_material(1,foliage)
 return tree

static func seedling(branched: bool) -> ArrayMesh:
 var rng := RandomNumberGenerator.new()
 rng.seed = 85181+int(branched)*5729
 var surface := Forms.start()
 var height := .208 if branched else .068
 var foot := Vector3.DOWN*.005
 var mids := PackedVector3Array([foot,Vector3(.002,height*.34,-.001),
  Vector3(.005,height*.70,-.004),Vector3(.009,height,-.005)])
 var stem_width := .0027 if branched else .00138
 Forms.tube(surface,mids,[stem_width,stem_width*.77,stem_width*.52,stem_width*.28],TWIG,6)
 if branched:
  for tier in 3:
   var foot_up := mids[tier].lerp(mids[tier+1],.78)
   for arm in (3 if tier==0 else 2):
    var angle := tier*2.31+arm*2.25+rng.randf_range(-.21,.20)
    var ray := Vector3(cos(angle),0,sin(angle))
    var reach := lerpf(.069,.035,tier*.5)*rng.randf_range(.88,1.14)
    var tip := foot_up+ray*reach+Vector3.UP*(.013+.006*tier)
    _sprig(surface,surface,foot_up,tip,NEEDLE.lightened(.24),rng)
    if tier<2:
     var fork := foot_up.lerp(tip,.44)
     var lateral := ray.rotated(Vector3.UP,.79 if arm%2==0 else -.76)
     var growing := fork+lateral*reach*.47+Vector3.UP*.011
     Shoots.crown_twig(surface,surface,fork,growing,SPECIES,NEEDLE.lightened(.32),rng)
 else:
  # Five flat cotyledons sit below the first spiral of true needles.
  for index in 5:
   var head := mids[1]
   var angle := index*TAU/5+.41
   var ray := Vector3(cos(angle),0,sin(angle))
   var tip := head+ray*rng.randf_range(.012,.018)+Vector3.UP*.005
   Forms.leaflet(surface,head,tip,ray.cross(Vector3.UP),.0010,.00042,Color("#7e9d5c"))
 Shoots.spruce_needles(surface,surface,mids[1],mids[2],mids[3],NEEDLE.lightened(.28),TWIG,rng,true)
 var skin := StandardMaterial3D.new()
 skin.vertex_color_use_as_albedo = true
 skin.vertex_color_is_srgb = true
 skin.cull_mode = BaseMaterial3D.CULL_DISABLED
 skin.roughness = .86
 surface.set_material(skin)
 return Forms.finish(surface)

static func _shape(form: int) -> ArrayMesh:
 var rng := RandomNumberGenerator.new()
 rng.seed = 199825+39541*form
 var card_rng := RandomNumberGenerator.new()
 card_rng.seed = rng.seed+7421
 var wood := Forms.start()
 var distant := Forms.start()
 var twigs := Forms.start()
 var needles := Forms.start()
 var cones := Forms.start()
 var height: float = HEIGHTS[form]
 var girth: float = RADII[form]
 var lean := Vector3(-.12,0,.064) if form==0 else Vector3(.087,0,-.055)
 var bole := func(t: float) -> Vector3:
  return Vector3.UP*height*t+lean*t*t+Vector3(.021*sin(t*15.3),0,.013*sin(t*11.9))
 var points := PackedVector3Array([Vector3.DOWN*.064])
 var radii := PackedFloat32Array([girth*1.17])
 for t: float in [.022,.096,.23,.40,.56,.73,.88,1.0]:
  points.append(bole.call(t))
  radii.append(girth*(1.0-.975*pow(t,.70)))
 Forms.tube(wood,points,radii,Color.WHITE,11,1.0,.064,true)
 var tiers := 13 if form==0 else 11
 for tier in tiers:
  var level := 1.0-pow(1.0-float(tier)/(tiers-1),1.18)
  var t := lerpf(.193 if form==0 else .18,.962,level)
  var count := (3 if tier<tiers-2 else 2)+int(tier%3==1 and t<.75)
  for arm in count:
   var angle := tier*2.19+arm*TAU/count+rng.randf_range(-.28,.31)
   var heading := Vector3(cos(angle),0,sin(angle))
   var joint: Vector3 = bole.call(t+rng.randf_range(-.022,.020))
   var reach := height*lerpf(.158,.033,smoothstep(.17,1.0,t))*rng.randf_range(.71,1.21)
   var width := girth*lerpf(.26,.073,t)
   if form==0 and tier<2 and (tier+arm)%3==1:
    var snag := joint+heading*reach*.53-Vector3.UP*reach*.18
    Forms.tube(wood,[joint,joint.lerp(snag,.60),snag],[width,width*.57,.0019],TWIG,6,1.0,.045,true)
    continue
   _bough(wood,distant,twigs,needles,cones,joint,heading,Vector3(reach,width,t),rng,card_rng)
 var leader: Vector3 = bole.call(.948)
 _sprig(twigs,needles,leader,points[-1]+Vector3.UP*.028,NEEDLE.lightened(.08),rng)
 _sprig_cards(distant,points[-1]-Vector3.UP*.069,Vector3.UP,leader.distance_to(points[-1])*.82,
  NEEDLE.lightened(.08),card_rng)
 var cone_skin := StandardMaterial3D.new()
 cone_skin.vertex_color_use_as_albedo = true
 cone_skin.vertex_color_is_srgb = true
 cone_skin.roughness = .87
 cones.set_material(cone_skin)
 var tree := Forms.finish(distant,Forms.finish(wood,null,true))
 Forms.finish(cones,tree)
 Crown.attach_modeled_foliage(tree,needles,twigs)
 return tree

static func _bough(wood: SurfaceTool, distant: SurfaceTool, twigs: SurfaceTool, needles: SurfaceTool, cones: SurfaceTool,
 joint: Vector3, heading: Vector3, profile: Vector3, rng: RandomNumberGenerator,
 card_rng: RandomNumberGenerator) -> void:
 var reach := profile.x
 var radius := profile.y
 var height := profile.z
 var side := heading.cross(Vector3.UP)
 var sag := joint+heading*reach*.58-Vector3.UP*reach*lerpf(.25,.16,height)
 var crook := sag+heading*reach*.24-Vector3.UP*reach*.04
 var tip := joint+heading*reach+Vector3.UP*reach*lerpf(.062,.23,height)+side*reach*rng.randf_range(-.11,.13)
 Forms.tube(wood,[joint,sag,crook,tip],[radius,radius*.59,radius*.33,.00125],TWIG,6,1.0,.037,true)
 var tone := NEEDLE.lerp(Color("#416269"),rng.randf_range(.08,.49))
 var fans := 5 if reach>.61 else 3
 for fork in fans:
  var t := float(fork)/(fans-1)
  var collar := joint.lerp(sag,.66+1.02*t) if t<.34 else sag.lerp(tip,.79*t-.065)
  for hand: float in [-1.0,1.0]:
   var aim := (heading*(.58+.29*t)+side*hand*(.81-.24*t)+Vector3.UP*(.16+.37*t)).normalized()
   var length := minf(.278,reach*lerpf(.52,.32,t))*rng.randf_range(.82,1.15)
   var end := collar+aim*length
   if fork==fans-1:
    _sprig(twigs,needles,collar,end,tone,rng)
   else:
    Shoots.crown_twig(twigs,needles,collar,end,SPECIES,tone,rng)
   for finger: float in [-1.0,1.0]:
    var base := collar.lerp(end,.50+.21*finger)
    var fan := (aim*.78+heading*signf(finger)*.38+Vector3.UP*(.35+.21*finger)).normalized()
    var tiplet := base+fan*length*lerpf(.64,.43,t)
    Shoots.crown_twig(twigs,needles,base,tiplet,SPECIES,tone.lightened(.06),rng)
   _sprig_cards(distant,collar.lerp(end,.57),aim,length,tone,card_rng)
   if height>.61 and fork==0 and rng.randf()<.73:
    Fruit.append(cones,SPECIES,collar.lerp(end,.26),aim,rng)
 _sprig(twigs,needles,crook,tip+heading*.040,tone.lightened(.08),rng)
 _sprig_cards(distant,crook.lerp(tip,.62),crook.direction_to(tip),reach*.34,tone,card_rng)

static func _sprig(twigs: SurfaceTool, needles: SurfaceTool, root: Vector3, tip: Vector3,
 tone: Color, rng: RandomNumberGenerator) -> void:
 var elbow := root.lerp(tip,.59)-Vector3.UP*.0032
 Forms.tube(twigs,[root,elbow,tip],[.0018,.00112,.00042],TWIG,5,1.0,.039)
 Shoots.spruce_needles(twigs,needles,root,elbow,tip,tone,TWIG,rng,true)

static func _sprig_cards(cards: SurfaceTool, center: Vector3, heading: Vector3, reach: float,
 tone: Color, rng: RandomNumberGenerator) -> void:
 var spread := maxf(.092,reach*.98)
 Trees.leaf_bough(cards,center,Vector3(spread,.62*spread,spread),rng,false,Trees.SPRUCE,heading,tone,false)
