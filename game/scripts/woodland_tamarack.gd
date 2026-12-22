extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const Fruit = preload("res://scripts/woodland_tree_fruit.gd")
const BARK = preload("res://shaders/woodland_tamarack_bark.gdshader")
const NEEDLES = preload("res://shaders/woodland_tamarack_needles.gdshader")
const BARK_PHOTO = preload("res://assets/woodland/field_guide/tamarack-bark.jpg")
const SPECIES := &"Tamarack"
const HEIGHTS := [4.45,2.73]
const TRUNK_RADII := [.113,.069]
const NEEDLE_TONE := Color("#779d52")
const TWIG_TONE := Color("#806f5d")

static var _templates: Dictionary[int, ArrayMesh] = {}
static var _bark: ShaderMaterial

static func bark_material() -> ShaderMaterial:
 if _bark==null:
  _bark = ShaderMaterial.new()
  _bark.shader = BARK
  var texture: Texture2D = BARK_PHOTO
  var scan := texture.get_image()
  if not scan.has_mipmaps() and (not scan.is_compressed() or scan.decompress()==OK):
   scan.generate_mipmaps()
   texture = ImageTexture.create_from_image(scan)
  _bark.set_shader_parameter("bark_photo",texture)
 return _bark

static func prototype(form: int) -> ArrayMesh:
 if _templates.has(form):
  return _templates[form]
 var rng := RandomNumberGenerator.new()
 rng.seed = 521321+form*4487
 var wood := Forms.start()
 var needles := Forms.start()
 needles.set_custom_format(0,SurfaceTool.CUSTOM_RGB_FLOAT)
 var cones := Forms.start()
 var height: float = HEIGHTS[form]
 var girth: float = TRUNK_RADII[form]
 var lean := Vector3(-.11,0.0,.10) if form==0 else Vector3(.07,0.0,.042)
 var trunk := PackedVector3Array([Vector3.DOWN*.078])
 var radii := PackedFloat32Array([girth*1.11])
 var bole := func(t: float) -> Vector3:
  return Vector3.UP*height*t+lean*t*t+Vector3(.032*sin(t*11.0),0,.022*sin(t*8.2))
 for t: float in [.014,.080,.23,.41,.58,.76,.90,1.0]:
  trunk.append(bole.call(t))
  radii.append(girth*(1.0-.975*pow(t,.65))*(1.0+.12*exp(-17.0*t)))
 Forms.tube(wood,trunk,radii,Color("#81756a"),13,1.0,.062,true)

 var tiers := 9 if form==0 else 7
 var rotation := rng.randf_range(0.0,TAU)
 for tier in tiers:
  var level := lerpf(.315,.949,float(tier)/(tiers-1))
  var branches := (2 if tier>=tiers-2 else 3+rng.randi_range(0,1))
  for arm in branches:
   var phase := rotation+tier*2.19+arm*TAU/branches+rng.randf_range(-.24,.27)
   var ray := Vector3(cos(phase),0.0,sin(phase))
   var attachment := level+rng.randf_range(-.028,.024)
   var joint: Vector3 = bole.call(attachment)
   var reach := height*lerpf(.245,.046,smoothstep(.30,1.0,level))*rng.randf_range(.74,1.16)
   var rise := reach*rng.randf_range(.070,.27)
   var sag := reach*rng.randf_range(.031,.079)
   var sweep := ray.cross(Vector3.UP)*reach*rng.randf_range(-.12,.11)
   var limb := PackedVector3Array()
   for step in 5:
    var t := float(step)*.25
    limb.append(joint+ray*reach*t+sweep*t*t+Vector3.UP*(rise*t*t-sag*sin(PI*t)))
   var width := girth*lerpf(.35,.098,level)
   Forms.tube(wood,limb,[width,width*.73,width*.51,width*.28,.00140],TWIG_TONE,7,1.0,.076,true)
   _branchlets(wood,needles,cones,limb,ray,reach,level,form,rng)
  if tier<tiers-1 and rng.randf()<.62:
   var joint: Vector3 = bole.call(level-.060)
   var ray := Vector3(cos(rotation+tier*3.7),.23,sin(rotation+tier*3.7))
   var tip := joint+ray*rng.randf_range(.05,.14)
   Forms.tube(wood,[joint,tip],[girth*.162,.0021],TWIG_TONE.darkened(.14),6,1.0,.065,true)
 var leader: Vector3 = bole.call(.965)
 _leafy_twig(wood,needles,cones,leader,trunk[-1],NEEDLE_TONE.lightened(.11),false,false,rng)

 wood.set_material(bark_material())
 var foliage := ShaderMaterial.new()
 foliage.shader = NEEDLES
 needles.set_material(foliage)
 var detail := StandardMaterial3D.new()
 detail.vertex_color_use_as_albedo = true
 detail.vertex_color_is_srgb = true
 detail.cull_mode = BaseMaterial3D.CULL_DISABLED
 detail.roughness = .86
 cones.set_material(detail)
 var tree := Forms.finish(wood)
 Forms.finish(needles,tree)
 if form==0:
  Forms.finish(cones,tree)
 _templates[form] = tree
 return tree

static func _branchlets(wood: SurfaceTool, needles: SurfaceTool, cones: SurfaceTool, limb: PackedVector3Array,
                        heading: Vector3, reach: float, height: float, form: int,
                        rng: RandomNumberGenerator) -> void:
 var side := heading.cross(Vector3.UP)
 var pairs := 6 if reach>.64 else 4
 var spray := NEEDLE_TONE.lerp(Color("#547544"),rng.randf_range(.04,.52))
 for fork in pairs:
  var t := lerpf(.21,.97,(fork+.29)/pairs)
  var segment := floori(t*4.0)
  var foot := limb[segment].lerp(limb[segment+1],t*4.0-segment)
  var hand := -1.0 if fork%2==0 else 1.0
  var direction := (heading*rng.randf_range(.41,.77)+side*hand*rng.randf_range(.43,.92)
   +Vector3.UP*rng.randf_range(-.23,.32)).normalized()
  var length := maxf(.109,reach*lerpf(.51,.30,t))*rng.randf_range(.84,1.17)
  var bearing := form==0 and height>.45 and rng.randf()<.24
  _leafy_twig(wood,needles,cones,foot,foot+direction*length,spray,bearing,fork%3==0,rng)
 var tip := limb[-1]
 var foot := tip.lerp(limb[-2],.61)
 _leafy_twig(wood,needles,cones,foot,tip,spray.lightened(.09),form==0 and height>.62 and rng.randf()<.32,
  false,rng)

static func _leafy_twig(wood: SurfaceTool, needles: SurfaceTool, cones: SurfaceTool, foot: Vector3,
                        tip: Vector3, tone: Color, bearing: bool, young_cone: bool,
                        rng: RandomNumberGenerator) -> void:
 var direction := foot.direction_to(tip)
 var side := direction.cross(Vector3.UP).normalized()
 var elbow := foot.lerp(tip,.56)-Vector3.UP*.007
 var span := foot.distance_to(tip)
 Forms.tube(wood,[foot,elbow,tip],[minf(.0032,.009*span),.00126,.00046],TWIG_TONE,5,1.0,.048,true)
 var tufts := clampi(roundi(span/.037),3,8)
 for spur in tufts:
  var t := lerpf(.094,.88,(spur+.22)/tufts)
  var junction := foot.lerp(elbow,t/.56) if t<.56 else elbow.lerp(tip,inverse_lerp(.56,1.0,t))
  var offset := side*rng.randf_range(-.71,.71)+Vector3.UP*rng.randf_range(.54,.94)
  var stem := junction+offset*rng.randf_range(.0026,.0058)
  Forms.tube(wood,[junction,stem],[.00132,.00088],TWIG_TONE.darkened(.09),5,1.0,.037,true)
  _needle_tuft(needles,stem,offset.normalized(),direction,tone,rng)
  if bearing and spur==tufts/2:
   var cone_axis := (Vector3.UP+side*rng.randf_range(-.30,.30)+direction*.18).normalized()
   _upright_cone(cones,junction+Vector3.UP*.0018,cone_axis,side,young_cone,rng)

 # Needles on the growing tip attach one at a time, ahead of the older spurs.
 for leaf in 6:
  var phase := leaf*2.399963
  var out := (side*cos(phase)+Vector3.UP*sin(phase)+direction*.66).normalized()
  var start := tip.lerp(elbow,.021+.23*(1.0-float(leaf)/6.0))
  _needle(needles,start,out,direction.cross(out),rng.randf_range(.011,.018),.00056,tone.lightened(.12))

static func _needle_tuft(needles: SurfaceTool, stem: Vector3, axis: Vector3, forward: Vector3,
                         tone: Color, rng: RandomNumberGenerator) -> void:
 var side := axis.cross(forward).normalized()
 var along := side.cross(axis)
 var spin := rng.randf_range(0,TAU)
 for leaf in rng.randi_range(13,20):
  var phase := spin+leaf*2.399963
  var spread := (side*cos(phase)+along*sin(phase)).normalized()
  var direction := (axis*rng.randf_range(.23,1.54)+spread).normalized()
  var foot := stem+spread*rng.randf_range(.00021,.00074)
  var size := rng.randf_range(.018,.027)
  var color := tone.lerp(Color("#9dbd72"),rng.randf_range(.05,.59))
  _needle(needles,foot,direction,axis.cross(direction),size,rng.randf_range(.00047,.00068),color)

static func _needle(surface: SurfaceTool, foot: Vector3, axis: Vector3, side: Vector3,
                    length: float, half_width: float, tone: Color) -> void:
 const STRIP := [0,1,2, 1,3,2, 2,3,4, 3,5,4]
 var width := side.normalized()*half_width
 var shoulder := foot+axis*length*.17
 var bow := foot+axis*length*.84+Vector3.UP*length*.045
 var point := foot+axis*length+Vector3.UP*length*.071
 var line := [foot,shoulder,shoulder,bow,bow,point]
 var offsets := [Vector3.ZERO,-width,width,-width*.72,width*.72,Vector3.ZERO]
 var colors := [tone.darkened(.05),tone,tone,tone.lightened(.042),tone.lightened(.042),tone.lightened(.056)]
 for index: int in STRIP:
  var lateral: Vector3 = offsets[index]
  surface.set_custom(0,Color(lateral.x,lateral.y,lateral.z))
  surface.set_color(colors[index])
  surface.add_vertex(line[index]+lateral)

static func _upright_cone(surface: SurfaceTool, foot: Vector3, axis: Vector3, side: Vector3,
                          young: bool, rng: RandomNumberGenerator) -> void:
 var length := rng.randf_range(.012,.019)
 var body := Color("#76543f") if not young else Color("#8c3d57")
 var margin := Color("#b28a60") if not young else Color("#ba6471")
 Forms.tube(surface,[foot,foot+axis*.004,foot+axis*length*.56,foot+axis*length],
  [.0011,length*.26,length*.33,.0010],body,8,1.0,.048)
 Forms.cluster(surface,foot+axis*length,Vector3.ONE*.00115,0.0,body,6,3,.12)
 var phase := rng.randf_range(0,TAU)
 for scale in 16:
  var t := float(scale)/16.0
  var radial := side.rotated(axis,phase+scale*2.399963)
  var belly := length*lerpf(.28,.065,smoothstep(.43,1.0,t))
  var base := foot+axis*length*t*.98+radial*belly*.77
  var tip := base+axis*length*(.29-.14*t)+radial*belly*(.66-.26*float(young))
  var tint := body.lerp(margin,lerpf(.49,.84,t))
  var shoulder := base.lerp(tip,.44)+radial*belly*.14
  Fruit.rounded_scale(surface,base,shoulder,axis.cross(radial)*maxf(.00081,belly*.63),
   tip,radial*belly*.13,tint)
