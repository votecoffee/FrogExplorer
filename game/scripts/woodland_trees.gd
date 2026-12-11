extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const BARK_SHADER = preload("res://shaders/woodland_bark.gdshader")
const BIRCH_SHADER = preload("res://shaders/paper_birch.gdshader")
const OAK := &"WhiteOak"
const PINE := &"EasternWhitePine"
const BIRCH := &"PaperBirch"
const WILLOW := &"BlackWillow"
const MAPLE := &"RedMaple"
const HEMLOCK := &"EasternHemlock"
const CEDAR := &"NorthernWhiteCedar"
const SPECIES := [OAK,PINE,BIRCH,WILLOW,MAPLE,HEMLOCK,CEDAR]
const CONIFERS := [PINE,HEMLOCK,CEDAR]
const BARK_TONES := {
 OAK:Color(.53,.51,.43), PINE:Color(.56,.42,.33),
 BIRCH:Color(.81,.79,.71), WILLOW:Color(.44,.39,.30),
 MAPLE:Color(.52,.49,.44), HEMLOCK:Color(.50,.32,.25), CEDAR:Color(.48,.36,.30)
}
const LEAF_TONES := {
 OAK:Color(.18,.30,.083), PINE:Color(.105,.24,.164),
 BIRCH:Color(.28,.40,.12), WILLOW:Color(.19,.35,.16),
 MAPLE:Color(.41,.21,.084), HEMLOCK:Color(.084,.23,.143), CEDAR:Color(.19,.33,.188)
}
const BARK_STRUCTURE := {
 OAK:Vector4(9,1.8,.46,.55), PINE:Vector4(7,1.52,.54,.77),
 WILLOW:Vector4(11,2.7,.43,.27), MAPLE:Vector4(8,4.2,.31,.83),
 HEMLOCK:Vector4(10,2.25,.62,.68), CEDAR:Vector4(17,1.22,.44,.19)
}
# Lateral reach, collar height, and how quickly the tips dive into the soil.
const ROOT_PROFILES := {
 OAK:Vector3(1.0,1.12,1.0), PINE:Vector3(.86,.78,1.21), BIRCH:Vector3(.78,.66,1.16),
 WILLOW:Vector3(1.25,.76,.94), MAPLE:Vector3(1.30,.85,.82),
 HEMLOCK:Vector3(1.01,.94,.91), CEDAR:Vector3(1.40,1.02,.80)
}
const ROOT_COUNTS := {OAK:5,PINE:4,BIRCH:4,WILLOW:7,MAPLE:6,HEMLOCK:5,CEDAR:7}

static func bark_material(species: StringName, albedo: Texture2D, normal: Texture2D,
 moss: Texture2D = null, along_tubes: bool = false) -> Material:
 if species==BIRCH:
  var birch := ShaderMaterial.new()
  birch.shader = BIRCH_SHADER
  birch.set_shader_parameter("tube_uv",along_tubes)
  return birch
 if albedo and normal and moss:
  var detail := ShaderMaterial.new()
  detail.shader = BARK_SHADER
  detail.set_shader_parameter("bark_color",albedo)
  detail.set_shader_parameter("bark_normal",normal)
  detail.set_shader_parameter("moss_color",moss)
  var tint: Color = BARK_TONES[species].lightened(.15)
  detail.set_shader_parameter("bark_tint",Vector3(tint.r,tint.g,tint.b))
  detail.set_shader_parameter("bark_profile",BARK_STRUCTURE[species])
  detail.set_shader_parameter("tube_uv",along_tubes)
  return detail
 var bark := StandardMaterial3D.new()
 bark.albedo_color = BARK_TONES[species]
 bark.albedo_texture = albedo
 bark.normal_enabled = normal!=null
 bark.normal_texture = normal
 bark.normal_scale = .72
 bark.vertex_color_use_as_albedo = true
 bark.roughness = .93
 return bark

static func prototype(species: StringName, bark: Material, foliage: Material, detailed: bool) -> ArrayMesh:
 var wood := Forms.start()
 var leaves := Forms.start()
 var rng := RandomNumberGenerator.new()
 rng.seed = 116232+SPECIES.find(species)*973
 match species:
  OAK: _oak(wood,leaves,rng,detailed)
  PINE: _pine(wood,leaves,rng,detailed)
  BIRCH: _birch(wood,leaves,rng,detailed)
  WILLOW: _willow(wood,leaves,rng,detailed)
  MAPLE: _maple(wood,leaves,rng,detailed)
  HEMLOCK,CEDAR: _evergreen(wood,leaves,rng,detailed,species)
 var radii := {OAK:.40,PINE:.30,BIRCH:.20,WILLOW:.31,MAPLE:.32,HEMLOCK:.31,CEDAR:.38}
 if detailed:
  Forms.roots(wood,Vector3.ZERO,radii[species],ROOT_COUNTS[species],
   5537+SPECIES.find(species),Callable(),Color(.69,.64,.50),ROOT_PROFILES[species])
 var mesh := Forms.finish(wood,null,true)
 Forms.finish(leaves,mesh)
 mesh.surface_set_material(0,bark)
 mesh.surface_set_material(1,foliage)
 return mesh

static func starter_crown(species: StringName, height: float, radius: float, seed: int) -> Array[ArrayMesh]:
 var wood := Forms.start()
 var leaves := Forms.start()
 var rng := RandomNumberGenerator.new()
 rng.seed = seed
 var tone: Color = LEAF_TONES[species]
 var direction := Vector3(cos(seed),0,sin(seed))
 var crown := Vector3.UP*height
 var leader := crown+direction*(height*.15)+Vector3.UP*(height*.19)
 Forms.tube(wood,[crown-Vector3.UP*(height*.19),crown+direction*.06,leader],[radius*.68,radius*.41,.018],Color.WHITE,7)
 _crown_clump(leaves,leader,Vector3(.53,.64,.57),rng.randf(),tone,9,5)
 var conifer := species in CONIFERS
 var slender := species==BIRCH
 for branch in 12 if conifer else 7:
  @warning_ignore("integer_division")
  var tier := branch/4
  var angle := rng.randf_range(-.29,.29)+branch*(TAU/4 if conifer else 2.40)+seed
  var outward := Vector3(cos(angle),0,sin(angle))
  var spread := (1.28-tier*.28) if conifer else rng.randf_range(.64,1.48)*(0.70 if slender else 1.0)
  if species==CEDAR:
   spread *= .64
  var fork := Vector3.UP*(height*(.58+tier*.12) if conifer else height*(.67+branch*.023))
  var bend := fork+outward*spread*.57+Vector3.UP*(.06 if conifer else .20+.03*branch)
  var tip := bend+outward*spread*.45+Vector3.UP*(rng.randf_range(.16,.37) if conifer else rng.randf_range(.28,.65))
  if species==HEMLOCK:
   tip.y -= .36
  Forms.tube(wood,[fork,bend,tip],[radius*.42,radius*.23,.015],Color.WHITE,6)
  var shape := Vector3(.60,.24,.55) if conifer else Vector3(.68,.52,.62)
  if species==CEDAR:
   shape = Vector3(.41,.46,.42)
  leaf_bough(leaves,tip,shape,rng,true,species)
 return [Forms.finish(wood,null,true),Forms.finish(leaves)]

static func _oak(wood: SurfaceTool, leaves: SurfaceTool, rng: RandomNumberGenerator, detailed: bool) -> void:
 Forms.tube(wood,[Vector3(0,-.16,0),Vector3(0,.32,0),Vector3(.09,1.85,-.08),Vector3(-.10,3.6,.16),Vector3(.24,5.8,.24),Vector3(.67,7.4,.12)],
  [.52,.37,.29,.24,.157,.042],Color.WHITE,10)
 for branch in 7 if detailed else 5:
  var angle := branch*2.4+.25
  var span := Vector3(cos(angle),0,sin(angle))
  var lateral := Vector3(-span.z,0,span.x)
  var fork := Vector3(.06,3.5+branch*.37,.14)
  var elbow := fork+span*rng.randf_range(1.18,1.58)+Vector3.UP*rng.randf_range(.42,.76)
  var tip := elbow+span*rng.randf_range(.74,1.26)+lateral*rng.randf_range(-.48,.52)+Vector3.UP*rng.randf_range(.53,1.3)
  Forms.tube(wood,[fork,elbow,tip],[.185-.013*branch,.093,.025],Color.WHITE,6)
  leaf_bough(leaves,tip,Vector3(1.42,.87,1.23),rng,detailed,OAK)
  if detailed:
   var offshoot := elbow+lateral*.83+span*.31+Vector3.UP*1.07
   Forms.tube(wood,[elbow,elbow.lerp(offshoot,.58),offshoot],[.070,.039,.009],Color.WHITE,5)
   leaf_bough(leaves,offshoot,Vector3(.82,.55,.68),rng,false,OAK)
 _crown_clump(leaves,Vector3(.54,7.31,.21),Vector3(1.34,1.04,1.14),.2,LEAF_TONES[OAK])

static func _pine(wood: SurfaceTool, leaves: SurfaceTool, rng: RandomNumberGenerator, detailed: bool) -> void:
 Forms.tube(wood,[Vector3(0,-.12,0),Vector3(.03,.7,0),Vector3(.07,2.8,.10),Vector3(-.08,5.1,.08),Vector3(.23,7.5,.18),Vector3(.46,8.35,.10)],
  [.36,.28,.22,.151,.059,.013],Color.WHITE,8)
 for tier in 5:
  var y := 3.05+tier*1.08
  var length := 2.24-tier*.34
  for index in 4 if detailed else 3:
   var angle := index*TAU/(4.0 if detailed else 3.0)+tier*.65+rng.randf_range(-.18,.18)
   var radial := Vector3(cos(angle),0,sin(angle))
   var start := Vector3(0,y,.10)
   var elbow := start+radial*length*.64-Vector3.UP*.17
   var tip := start+radial*length+Vector3.UP*rng.randf_range(.16,.43)
   Forms.tube(wood,[start,elbow,tip],[.11-tier*.014,.043,.010],Color.WHITE,5)
   var tone: Color = LEAF_TONES[PINE]
   _crown_clump(leaves,elbow.lerp(tip,.63),Vector3(.77,.38,.67)*(1.0-tier*.064),angle,tone,7,3)
   if detailed:
    var side := Vector3(-radial.z,0,radial.x)
    for offset in [-1,1]:
     var spray: Vector3 = tip-radial*.35+side*offset*length*.25
     _crown_clump(leaves,spray,Vector3(.62,.22,.47),angle+offset,tone.lightened(.035),6,3)
     _twig_sprays(leaves,spray,Vector3(.47,.25,.43),tone,rng,PINE)
 _crown_clump(leaves,Vector3(.27,7.99,.15),Vector3(.53,.75,.49),2.4,LEAF_TONES[PINE])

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
   leaf_bough(leaves,tip,Vector3(.84,.68,.73),rng,detailed,BIRCH)
  _crown_clump(leaves,terminal,Vector3(.92,.76,.72),angle,LEAF_TONES[BIRCH],7,4)

static func _willow(wood: SurfaceTool, leaves: SurfaceTool, rng: RandomNumberGenerator, detailed: bool) -> void:
 Forms.tube(wood,[Vector3(0,-.20,0),Vector3(.04,.41,.03),Vector3(.28,1.63,-.16),Vector3(.80,3.37,-.34),Vector3(1.51,5.2,-.67)],
  [.44,.33,.25,.157,.049],Color.WHITE,9)
 for branch in 7 if detailed else 5:
  var angle := branch*2.4-1.1
  var direction := Vector3(cos(angle),0,sin(angle))
  var start := Vector3(.34+branch*.14,1.44+branch*.43,-.27)
  var arch := start+direction*rng.randf_range(.83,1.84)+Vector3.UP*(1.55+.09*branch)
  var tip := arch+direction*rng.randf_range(.59,1.16)+Vector3.UP*.31
  Forms.tube(wood,[start,start.lerp(arch,.45)-direction*.18,arch,tip],[.144-.012*branch,.104,.050,.011],Color.WHITE,6)
  var tone: Color = LEAF_TONES[WILLOW]
  _crown_clump(leaves,arch+direction*.32,Vector3(1.06,.59,.95),angle,tone,8,4)
  _crown_clump(leaves,tip-Vector3.UP*.38,Vector3(.64,.96,.57),angle,tone.lightened(.03),7,4)
  if detailed:
   for index in 3:
    var sideways := direction.rotated(Vector3.UP,-.8+.8*index)
    var twig := tip+sideways*.47-Vector3.UP*.54
    Forms.tube(wood,[tip,twig,twig-Vector3.UP*.44],[.026,.017,.004],Color.WHITE,4)
    _twig_sprays(leaves,twig,Vector3(.34,.59,.36),tone,rng,WILLOW)

static func _maple(wood: SurfaceTool, leaves: SurfaceTool, rng: RandomNumberGenerator, detailed: bool) -> void:
 Forms.tube(wood,[Vector3(0,-.14,0),Vector3(.02,.32,0),Vector3(-.08,2.66,.04),Vector3(.12,4.91,-.15),
  Vector3(.29,6.78,-.17),Vector3(.44,8.37,-.29)],[.39,.30,.253,.16,.084,.020],Color.WHITE,9,.84,.045)
 for branch in (9 if detailed else 6):
  var angle := .21+branch*2.40
  var outward := Vector3(cos(angle),0,sin(angle))
  var fork := Vector3(branch*.033,3.53+branch*.43,-.12)
  var spread := (2.25-branch*.137)*rng.randf_range(.89,1.15)
  var bend := fork+outward*spread*.48+Vector3.UP*.61
  var tip := fork+outward*spread+Vector3.UP*rng.randf_range(1.03,1.54)
  Forms.tube(wood,[fork,bend,tip],[.139-branch*.009,.056,.013],Color.WHITE,6)
  leaf_bough(leaves,tip,Vector3(1.06,.84,1.02),rng,detailed,MAPLE)
  if detailed and branch<5:
   var outer := tip-outward*.44+outward.cross(Vector3.UP)*.79+Vector3.UP*.48
   Forms.tube(wood,[bend,bend.lerp(outer,.54),outer],[.060,.031,.009],Color.WHITE,5)
   leaf_bough(leaves,outer,Vector3(.72,.57,.68),rng,false,MAPLE)
 _crown_clump(leaves,Vector3(.41,8.12,-.24),Vector3(.95,.81,.91),1.7,Color("#a95728"),8,4)

static func _evergreen(wood: SurfaceTool, leaves: SurfaceTool, rng: RandomNumberGenerator,
 detailed: bool, species: StringName) -> void:
 var cedar := species==CEDAR
 var height := 7.25 if cedar else 9.18
 var tone: Color = LEAF_TONES[species]
 var crown := Vector3(.29,height-.34,.12)
 var top := crown+Vector3(.29,.13,-.15) if not cedar else Vector3(.19,height,.17)
 Forms.tube(wood,[Vector3(0,-.16,0),Vector3(.025,.53,0),Vector3(.08,height*.35,-.06),
  Vector3(-.07,height*.65,.05),crown,top],[.47 if cedar else .37,.27,.19,.105,.033,.011],
  Color.WHITE,9,1.0,.18 if cedar else .073)
 for tier in (7 if detailed else 5):
  var unit := tier/float(7 if detailed else 5)
  var start := Vector3(.10*sin(tier),height*(.24+.67*unit),.08*unit)
  var width := (1.47 if cedar else 2.47)*pow(1.0-unit,.83)
  for spoke in (5 if detailed else 3):
   var angle := spoke*TAU/(5 if detailed else 3)+tier*.79+rng.randf_range(-.22,.22)
   var outward := Vector3(cos(angle),0,sin(angle))
   var bend := start+outward*width*.61+Vector3.UP*(.12 if cedar else .02)
   var tip := start+outward*width+Vector3.UP*(.49 if cedar else -.36)*(1.0-unit*.6)
   Forms.tube(wood,[start,bend,tip],[.078*(1.0-unit*.57),.034,.007],Color.WHITE,5)
   var middle := bend.lerp(tip,.48)
   var size := Vector3(.48,.63,.44) if cedar else Vector3(.68,.27,.52)
   size *= 1.0-.41*unit
   _crown_clump(leaves,middle,size*.88,angle,tone,6,3)
   if detailed:
    _evergreen_sprays(leaves,bend,tip,outward,tone,cedar)
 _crown_clump(leaves,top.lerp(crown,.8),Vector3(.39,.64,.38) if cedar else Vector3(.41,.42,.37),2.1,tone,7,4)

static func _evergreen_sprays(surface: SurfaceTool, base: Vector3, tip: Vector3,
 heading: Vector3, tone: Color, cedar: bool) -> void:
 var across := Vector3(-heading.z,0,heading.x)
 for finger in range(-2,3):
  var spread := float(finger)
  var stalk := base.lerp(tip,.17+.13*(spread+2.0))
  var point := tip+across*spread*.19+Vector3.UP*(.15 if cedar else -.18)*absf(spread)
  Forms.leaflet(surface,stalk,point,across,.082 if cedar else .044,.028,tone.lightened(.05+absf(spread)*.022))
  for tiplet: float in [-1.0,1.0]:
   Forms.leaflet(surface,stalk.lerp(point,.38),point-across*tiplet*.11-heading*.08,
    across,.049 if cedar else .026,.015,tone.lightened(.12))

static func leaf_bough(surface: SurfaceTool, center: Vector3, size: Vector3,
                       rng: RandomNumberGenerator, detailed: bool, species: StringName) -> void:
 var tone: Color = LEAF_TONES[species]
 if species==MAPLE:
  tone = tone.lerp(Color("#b8632a") if rng.randf()>.29 else Color("#746626"),rng.randf_range(.23,.85))
 var phase := rng.randf()*TAU
 if not detailed:
  _crown_clump(surface,center,size,phase,tone,6,3)
  return
 _crown_clump(surface,center,size*.79,phase,tone,9,4)
 for index in 3:
  var angle := phase+2.37*index
  var rise := .28 if species in CONIFERS else .59
  var offset := Vector3(cos(angle)*.60,rng.randf_range(-.31,rise),sin(angle)*.60)*size
  var shape := size*rng.randf_range(.45,.60)
  _crown_clump(surface,center+offset,shape,angle,tone.lightened(.028*(index+1)),6,3)
 _twig_sprays(surface,center,size,tone,rng,species)

static func _crown_clump(surface: SurfaceTool, center: Vector3, size: Vector3, angle: float,
                         tone: Color, sides: int = 7, rows: int = 4) -> void:
 tone.a = .56
 Forms.cluster(surface,center,size,angle,tone,sides,rows)

static func _twig_sprays(surface: SurfaceTool, center: Vector3, size: Vector3, tone: Color,
                         rng: RandomNumberGenerator, species: StringName) -> void:
 for index in (4 if species in CONIFERS else 9):
  var angle := rng.randf_range(0,TAU)
  var slope := rng.randf_range(-.78,.83)
  var outward := Vector3(cos(angle),slope,sin(angle))
  var base := center+outward*size*.80
  var across := Vector3(-outward.z,.16,outward.x)
  var leaf_tone := tone.lightened(rng.randf_range(.02,.14))
  if species==HEMLOCK or species==CEDAR:
   var heading := Vector3(outward.x,0,outward.z).normalized()
   _evergreen_sprays(surface,base,base+outward*.36,heading,leaf_tone,species==CEDAR)
  elif species==PINE:
   for needle in range(-2,3):
    var tip := base+outward*rng.randf_range(.29,.44)+across*needle*.077
    Forms.leaflet(surface,base,tip,across,.010,.010,leaf_tone)
  else:
   for offset: float in [-1.0,1.0]:
    var tip := base+outward*.21+across*offset*.11
    if species==OAK:
     _oak_leaf(surface,base,tip,across,leaf_tone)
    elif species==MAPLE:
     maple_leaf(surface,base,tip,across,leaf_tone)
    else:
     Forms.leaflet(surface,base,tip,across,.031 if species==WILLOW else .059,.012,leaf_tone)

static func _oak_leaf(surface: SurfaceTool, base: Vector3, tip: Vector3, across: Vector3, tone: Color) -> void:
 var lobes := [.0,.44,.28,.77,.42,.69,.41,.0]
 for row in range(1,lobes.size()):
  var previous := base.lerp(tip,float(row-1)/(lobes.size()-1))
  var next := base.lerp(tip,float(row)/(lobes.size()-1))
  for side: float in [-1.0,1.0]:
   var ridge := across*side*.092
   var a := previous+ridge*float(lobes[row-1])
   var b := next+ridge*float(lobes[row])
   var tint := tone.lightened(side*.073)
   Forms.triangle(surface,previous+Vector3.UP*.011,a,b,tint)
   Forms.triangle(surface,previous+Vector3.UP*.011,b,next+Vector3.UP*.011,tint)

static func maple_leaf(surface: SurfaceTool, base: Vector3, tip: Vector3, across: Vector3, tone: Color) -> void:
 var outline := [Vector2(0,0),Vector2(.19,.17),Vector2(.35,.34),Vector2(.185,.39),
  Vector2(.43,.67),Vector2(.13,.60),Vector2(.20,.80),Vector2(0,1)]
 var blade := tip-base
 var width := across.normalized()*blade.length()
 var crease := base+blade*.47+Vector3.UP*blade.length()*.045
 for side: float in [-1.0,1.0]:
  for index in range(1,outline.size()):
   var from: Vector2 = outline[index-1]
   var to: Vector2 = outline[index]
   Forms.triangle(surface,crease,base+blade*from.y+width*from.x*side,
    base+blade*to.y+width*to.x*side,tone.lightened(side*.075))
