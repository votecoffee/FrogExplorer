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
const CROWN_ATLAS_GRID := Vector2i(4,2)
const CONIFERS := [PINE,HEMLOCK,CEDAR]
const BARK_TONES := {
 OAK:Color(.53,.51,.43), PINE:Color(.56,.42,.33),
 BIRCH:Color(.81,.79,.71), WILLOW:Color(.44,.39,.30),
 MAPLE:Color(.52,.49,.44), HEMLOCK:Color(.50,.32,.25), CEDAR:Color(.48,.36,.30)
}
const LEAF_TONES := {
 OAK:Color(.29,.40,.16), PINE:Color(.23,.37,.28),
 BIRCH:Color(.44,.54,.21), WILLOW:Color(.34,.47,.25),
 MAPLE:Color(.54,.37,.17), HEMLOCK:Color(.20,.34,.24), CEDAR:Color(.32,.43,.21)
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

static func starter_crown(species: StringName, height: float, radius: float, seed: int,
                          trunk_top_ratio: float) -> Array[ArrayMesh]:
 var wood := Forms.start()
 var leaves := Forms.start()
 var rng := RandomNumberGenerator.new()
 rng.seed = seed
 var conifer := species in CONIFERS
 var direction := Vector3(cos(seed),0,sin(seed))
 var crown := Vector3.UP*height
 var leader := crown+direction*(height*(.075 if conifer else .15))+Vector3.UP*(height*.19)
 # Join the visual crown just inside the top of the climbable column.
 Forms.tube(wood,[crown-Vector3.UP*.055,crown+Vector3.UP*.016,
  crown.lerp(leader,.37)-direction*.027,crown.lerp(leader,.70),leader],
  [radius*(trunk_top_ratio-.04),radius*(trunk_top_ratio+.009),radius*.53,radius*.27,.014],
  Color.WHITE,12,1.0,.009)
 leaf_bough(leaves,leader,Vector3(.57,.54,.53),rng,true,species,direction)
 var slender := species==BIRCH
 for branch in 12 if conifer else 7:
  @warning_ignore("integer_division")
  var tier := branch/4
  var angle := rng.randf_range(-.29,.29)+branch*(TAU/4 if conifer else 2.40)+seed
  var outward := Vector3(cos(angle),0,sin(angle))
  var spread := (1.28-tier*.28) if conifer else rng.randf_range(.64,1.48)*(0.70 if slender else 1.0)
  if species==CEDAR:
   spread *= .64
  var fork := Vector3.UP*(height*(.59+tier*.12) if conifer else height*(.64+branch*.038))
  fork.y += rng.randf_range(-.13,.14)
  var side := outward.cross(Vector3.UP)
  var rise := rng.randf_range(.12,.34) if conifer else rng.randf_range(.37,.78)
  var shoulder := fork+outward*spread*.27+Vector3.UP*rise*.63
  var bend := fork+outward*spread*.62+side*rng.randf_range(-.14,.14)+Vector3.UP*rise*.79
  var tip := fork+outward*spread+side*rng.randf_range(-.22,.22)+Vector3.UP*rise
  if species==HEMLOCK:
   tip.y -= .33
  var curved := PackedVector3Array([fork])
  for unit: float in [.25,.50,.76]:
   curved.append(fork.bezier_interpolate(shoulder,bend,tip,unit))
  curved.append(tip)
  Forms.tube(wood,curved,[radius*.35,radius*.28,radius*.19,radius*.10,.010],Color.WHITE,7)
  var shape := Vector3(.67,.28,.61) if conifer else Vector3(.73,.52,.65)
  if species==CEDAR:
   shape = Vector3(.46,.47,.44)
  leaf_bough(leaves,tip,shape,rng,true,species,tip-bend)
  if not conifer or tier<2:
   var lateral := (outward+side*rng.randf_range(-1.2,1.2)).normalized()
   var joint := curved[3]
   var twig := joint+lateral*spread*.41+Vector3.UP*(.24 if conifer else .36)
   Forms.tube(wood,[joint,joint.lerp(twig,.64),twig],[radius*.14,.018,.006],Color.WHITE,5)
   leaf_bough(leaves,twig,shape*.63,rng,false,species,twig-joint)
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
  leaf_bough(leaves,tip,Vector3(1.42,.87,1.23),rng,detailed,OAK,tip-elbow)
  if detailed:
   var offshoot := elbow+lateral*.83+span*.31+Vector3.UP*1.07
   Forms.tube(wood,[elbow,elbow.lerp(offshoot,.58),offshoot],[.070,.039,.009],Color.WHITE,5)
   leaf_bough(leaves,offshoot,Vector3(.82,.55,.68),rng,false,OAK,offshoot-elbow)
 leaf_bough(leaves,Vector3(.54,7.31,.21),Vector3(1.34,1.04,1.14),rng,detailed,OAK)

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
   var tuft_scale := 1.0-tier*.064
   leaf_bough(leaves,elbow.lerp(tip,.71),Vector3(.80,.40,.69)*tuft_scale,rng,detailed,PINE,tip-elbow)
   if detailed:
    var side := Vector3(-radial.z,0,radial.x)
    for offset in [-1,1]:
     var shoot: Vector3 = tip-radial*.17+side*offset*length*.23
     Forms.tube(wood,[elbow,elbow.lerp(shoot,.65),shoot],[.027,.016,.004],Color.WHITE,5)
     leaf_bough(leaves,shoot,Vector3(.61,.27,.49)*tuft_scale,rng,false,PINE,shoot-elbow)
 leaf_bough(leaves,Vector3(.27,7.99,.15),Vector3(.58,.75,.52),rng,detailed,PINE,Vector3(.3,.82,0))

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
  leaf_bough(leaves,arch+direction*.21,Vector3(1.01,.59,.92),rng,detailed,WILLOW,direction)
  leaf_bough(leaves,tip-Vector3.UP*.28,Vector3(.67,.64,.57),rng,detailed,WILLOW,direction-Vector3.UP*.41)
  if detailed:
   for index in 3:
    var sideways := direction.rotated(Vector3.UP,-.82+.82*index)
    var twig := tip+sideways*.48-Vector3.UP*.40
    var end := twig+sideways*.12-Vector3.UP*.33
    Forms.tube(wood,[tip,twig,end],[.026,.012,.004],Color.WHITE,5)
    leaf_bough(leaves,twig,Vector3(.37,.46,.37),rng,false,WILLOW,end-tip)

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
  leaf_bough(leaves,tip,Vector3(1.06,.84,1.02),rng,detailed,MAPLE,tip-bend)
  if detailed and branch<5:
   var outer := tip-outward*.44+outward.cross(Vector3.UP)*.79+Vector3.UP*.48
   Forms.tube(wood,[bend,bend.lerp(outer,.54),outer],[.060,.031,.009],Color.WHITE,5)
   leaf_bough(leaves,outer,Vector3(.72,.57,.68),rng,false,MAPLE,outer-bend)
 leaf_bough(leaves,Vector3(.41,8.12,-.24),Vector3(.95,.81,.91),rng,detailed,MAPLE)

static func _evergreen(wood: SurfaceTool, leaves: SurfaceTool, rng: RandomNumberGenerator,
 detailed: bool, species: StringName) -> void:
 var cedar := species==CEDAR
 var height := 7.25 if cedar else 9.18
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
   leaf_bough(leaves,middle,size,rng,detailed,species,tip-bend)
   if detailed and tier<4:
    var side := outward.cross(Vector3.UP)
    for offset: float in [-1.0,1.0]:
     var fork := bend.lerp(tip,.44)
     var shoot := tip+side*width*.26*offset+Vector3.UP*(.23 if cedar else -.12)
     Forms.tube(wood,[fork,fork.lerp(shoot,.48),shoot],[.019,.013,.004],Color.WHITE,5)
     leaf_bough(leaves,shoot,size*.72,rng,false,species,shoot-fork)
 leaf_bough(leaves,top.lerp(crown,.8),Vector3(.41,.60,.39),rng,detailed,species,top-crown)

static func leaf_bough(surface: SurfaceTool, center: Vector3, size: Vector3,
                       rng: RandomNumberGenerator, detailed: bool, species: StringName,
                       heading: Vector3 = Vector3.ZERO) -> void:
 var tone: Color = LEAF_TONES[species]
 if species==MAPLE:
  # Mix stages of early fall color within the same crown.
  tone = tone.lerp(Color("#9a6336") if rng.randf()>.56 else Color("#6e7439"),rng.randf_range(.37,.84))
 var tile := SPECIES.find(species)
 var phase := rng.randf()*TAU
 var conifer := species in CONIFERS
 var spread_width := maxf(size.x,size.z)
 var card_length := spread_width-.34*maxf(0.0,spread_width-1.0)
 var count := (15 if conifer else 18) if detailed else (7 if conifer else 8)
 if detailed:
  count += ceili(10.0*maxf(0.0,spread_width-1.0))
 var bias := heading.normalized()*.64
 for index in count:
  var angle := phase+2.399963*index
  var vertical := (index+.50)*2.0/count-1.0
  var latitude := sqrt(1.0-vertical*vertical)
  var radial := Vector3(cos(angle)*latitude,vertical,sin(angle)*latitude)
  var reach := rng.randf_range(.58,.91)
  var spread := center+radial*size*reach
  var direction := (Vector3(radial.x,radial.y*(.40 if conifer else .68),radial.z)+bias).normalized()
  var length := card_length*rng.randf_range(.93,1.38)
  var width := length*rng.randf_range(.39,.58)
  var reference := Vector3.UP if absf(direction.y)<.94 else Vector3.RIGHT
  var side := direction.cross(reference).normalized()
  var roll := rng.randf_range(-.52,.52) if conifer else rng.randf_range(-1.35,1.35)
  if index%4==0:
   roll += PI*.39
  side = side.rotated(direction,roll)
  var lift := size.y*rng.randf_range(.08,.28)
  var tint := tone.lerp(Color(.56,.57,.33),rng.randf_range(.02,.19)).darkened(rng.randf_range(0,.23))
  _branch_spray(surface,spread-direction*length*.57,direction*length,side*width,lift,tile,tint)

static func _branch_spray(surface: SurfaceTool, base: Vector3, axis: Vector3, across: Vector3,
                          lift: float, tile: int, tint: Color) -> void:
 # Two gently folded sections give each spray different lighting along its length.
 var grid := Vector2(CROWN_ATLAS_GRID)
 var tile_origin := Vector2(tile%CROWN_ATLAS_GRID.x,floori(tile/grid.x))
 for segment in 2:
  for corner: Vector2 in [Vector2(0,0),Vector2(0,1),Vector2(1,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]:
   var t := (segment+corner.x)*.5
   var side := 2.0*corner.y-1.0
   var camber := lift*sin(PI*t)-lift*.53*t*t*side
   var width := (.72+.28*sin(PI*t))*side
   surface.set_uv((tile_origin+Vector2(t,corner.y))/grid)
   surface.set_uv2(Vector2(t,-2))
   surface.set_color(tint)
   surface.add_vertex(base+axis*t+across*width+Vector3.UP*camber)
 surface.set_uv(Vector2.ZERO)
 surface.set_uv2(Vector2(-1,-1))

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
