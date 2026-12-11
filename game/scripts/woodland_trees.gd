extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const OAK := &"WhiteOak"
const PINE := &"EasternWhitePine"
const BIRCH := &"PaperBirch"
const WILLOW := &"BlackWillow"
const SPECIES := [OAK,PINE,BIRCH,WILLOW]
const BARK_TONES := {
 OAK:Color(.53,.51,.43), PINE:Color(.56,.42,.33),
 BIRCH:Color(.81,.79,.71), WILLOW:Color(.44,.39,.30)
}
const LEAF_TONES := {
 OAK:Color(.18,.30,.083), PINE:Color(.105,.24,.164),
 BIRCH:Color(.28,.40,.12), WILLOW:Color(.19,.35,.16)
}

static func bark_material(species: StringName, albedo: Texture2D, normal: Texture2D) -> Material:
 if species==BIRCH:
  var birch := ShaderMaterial.new()
  birch.shader = preload("res://shaders/paper_birch.gdshader")
  return birch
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
 var radii := {OAK:.40,PINE:.30,BIRCH:.20,WILLOW:.31}
 if detailed:
  Forms.roots(wood,Vector3.ZERO,radii[species],5,5537+SPECIES.find(species),Callable(),Color(.69,.64,.50))
 var mesh := Forms.finish(wood)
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
 var pine := species==PINE
 var slender := species==BIRCH
 for branch in 12 if pine else 7:
  @warning_ignore("integer_division")
  var tier := branch/4
  var angle := rng.randf_range(-.29,.29)+branch*(TAU/4 if pine else 2.40)+seed
  var outward := Vector3(cos(angle),0,sin(angle))
  var spread := (1.28-tier*.28) if pine else rng.randf_range(.64,1.48)*(0.70 if slender else 1.0)
  var fork := Vector3.UP*(height*(.58+tier*.12) if pine else height*(.67+branch*.023))
  var bend := fork+outward*spread*.57+Vector3.UP*(.06 if pine else .20+.03*branch)
  var tip := bend+outward*spread*.45+Vector3.UP*(rng.randf_range(.16,.37) if pine else rng.randf_range(.28,.65))
  Forms.tube(wood,[fork,bend,tip],[radius*.42,radius*.23,.015],Color.WHITE,6)
  var shape := Vector3(.60,.24,.55) if pine else Vector3(.68,.52,.62)
  leaf_bough(leaves,tip,shape,rng,true,species)
 return [Forms.finish(wood),Forms.finish(leaves)]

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

static func leaf_bough(surface: SurfaceTool, center: Vector3, size: Vector3,
                       rng: RandomNumberGenerator, detailed: bool, species: StringName) -> void:
 var tone: Color = LEAF_TONES[species]
 var phase := rng.randf()*TAU
 if not detailed:
  _crown_clump(surface,center,size,phase,tone,6,3)
  return
 _crown_clump(surface,center,size*.79,phase,tone,9,4)
 for index in 3:
  var angle := phase+2.37*index
  var rise := .28 if species==PINE else .59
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
 for index in (4 if species==PINE else 9):
  var angle := rng.randf_range(0,TAU)
  var slope := rng.randf_range(-.78,.83)
  var outward := Vector3(cos(angle),slope,sin(angle))
  var base := center+outward*size*.80
  var across := Vector3(-outward.z,.16,outward.x)
  var leaf_tone := tone.lightened(rng.randf_range(.02,.14))
  if species==PINE:
   for needle in range(-2,3):
    var tip := base+outward*rng.randf_range(.29,.44)+across*needle*.077
    Forms.leaflet(surface,base,tip,across,.010,.010,leaf_tone)
  else:
   for offset: float in [-1.0,1.0]:
    var tip := base+outward*.21+across*offset*.11
    if species==OAK:
     _oak_leaf(surface,base,tip,across,leaf_tone)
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
