extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const BLADES = preload("res://data/woodland_tree_blades.json")
const PINE := &"EasternWhitePine"
const PINE_NEEDLE_UV := 11.0
const PINE_NEEDLE_PROFILE := [Vector2(0,.56),Vector2(.31,1.0),Vector2(.72,.76),Vector2(.93,.33),Vector2(1,.034)]
const HEMLOCK := &"EasternHemlock"
const HEMLOCK_NEEDLE_UV := 10.0
const HEMLOCK_PROFILE := [Vector2(0,.22),Vector2(.125,.28),Vector2(.24,.90),
 Vector2(.62,1.0),Vector2(.88,.81),Vector2(.971,.46),Vector2(1,.13)]
const FIR := &"BalsamFir"
const SPRUCE := &"RedSpruce"
const BLACK_SPRUCE := &"BlackSpruce"
const CEDAR := &"NorthernWhiteCedar"
const CEDAR_SCALE_UV := 12.0
const BEECH := &"AmericanBeech"
const BEECH_VEIN_UV := 5.0
const BASSWOOD := &"AmericanBasswood"
const BASSWOOD_VEIN_UV := 7.0
const SYCAMORE := &"AmericanSycamore"
const SYCAMORE_VEIN_UV := 6.0
const HICKORY := &"ShagbarkHickory"
const HICKORY_VEIN_UV := 8.0
const HICKORY_RACHIS := 1.43
const OAK := &"WhiteOak"
const OAK_VEIN_UV := 9.0
const WILLOW := &"BlackWillow"
const TULIP := &"TulipTree"
const TULIP_VEIN_UV := 4.0
const RED_MAPLE := &"RedMaple"
const RED_MAPLE_VEIN_UV := 2.0
const SUGAR_MAPLE := &"SugarMaple"
const SUGAR_MAPLE_VEIN_UV := 3.0
const SUGAR_MAPLE_TISSUE = preload("res://assets/woodland/sugar_maple_tissue.png")
const MAPLES := [RED_MAPLE,SUGAR_MAPLE]

const FIR_BLADE_PROFILE := [Vector2(0,.24),Vector2(.21,1),Vector2(.84,.90),Vector2(1,.27)]

static var _shapes: Dictionary[StringName, Dictionary] = {}
static var _compact_shapes: Dictionary[StringName, Dictionary] = {}
static var _sugar_tissue: Texture2D

static func sugar_maple_tissue() -> Texture2D:
 if _sugar_tissue==null:
  var image := SUGAR_MAPLE_TISSUE.get_image()
  if not image.has_mipmaps():
   image.generate_mipmaps()
  _sugar_tissue = ImageTexture.create_from_image(image)
 return _sugar_tissue

static func append(wood: SurfaceTool, leaves: SurfaceTool, root: Vector3, heading: Vector3,
                   species: StringName, base_tone: Color, rng: RandomNumberGenerator,
                   shoot_scale := 1.0) -> Vector3:
 if species in [BEECH,SYCAMORE,BASSWOOD]:
  return _zigzag_shoot(wood,leaves,root,heading,species,base_tone,rng,shoot_scale)
 if species==HEMLOCK:
  return _hemlock_shoot(wood,leaves,root,heading,base_tone,rng,shoot_scale)
 if species==PINE:
  return _pine_shoot(wood,leaves,root,heading,base_tone,rng,shoot_scale)
 if species==CEDAR:
  return _cedar_spray(wood,leaves,root,heading,base_tone,rng,shoot_scale)
 var direction := heading.normalized()
 var reference := Vector3.UP if absf(direction.y)<.86 else Vector3.RIGHT
 var across := direction.cross(reference).normalized()
 var tone := base_tone.lerp(Color(.44,.51,.24),rng.randf_range(.03,.13))
 var twig := Color("#766547")
 if species in MAPLES:
  twig = Color("#77443d") if species==RED_MAPLE else Color("#80654d")
 elif species==TULIP:
  twig = Color("#795a4c")
 elif species==WILLOW:
  twig = twig.lerp(Color("#936d43"),.68)
 elif species==SPRUCE:
  twig = Color("#986042")
 elif species==FIR:
  twig = Color("#797864")
 elif species==HICKORY:
  twig = Color("#877961")
 var reach := rng.randf_range(.28,.43)
 if species==FIR:
  reach *= .76
 if species in [FIR,SPRUCE]:
  reach *= .42
 var elbow := root+direction*reach*.48+Vector3.UP*.024
 var tip := root+direction*reach+Vector3.UP*.018+across*rng.randf_range(-.049,.049)
 var radii := PackedFloat32Array([.009,.005,.0014])
 if species==WILLOW:
  elbow.y -= .038
  tip.y -= .091
  radii = [.0044,.0026,.0009]
 elif species in [FIR,SPRUCE]:
  elbow.y -= .014
  tip.y -= .004
  radii = [.0028,.0016,.00075]
 elif species==HICKORY:
  radii = [.0068,.0042,.0017]
 Forms.tube(wood,[root,elbow,tip],radii,twig,5,1.0,.025)
 match species:
  FIR: _fir_needles(wood,leaves,root,elbow,tip,tone,rng)
  SPRUCE: spruce_needles(wood,leaves,root,elbow,tip,tone,twig,rng)
  _: _broad_leaves(wood,leaves,root,elbow,tip,direction,across,tone,twig,species,rng)
 if species==TULIP:
  _tulip_bud(wood,tip,(tip-elbow).normalized(),across)
 elif species==RED_MAPLE:
  var bud_axis := (tip-elbow).normalized()
  Forms.tube(wood,[tip,tip+bud_axis*.0032,tip+bud_axis*.0068,tip+bud_axis*.0083],
   [.0010,.0024,.0021,.00055],Color("#954748"),7,1.0,.038)
 elif species==HICKORY:
  var axis := (tip-elbow).normalized()
  Forms.tube(wood,[tip,tip+axis*.0039,tip+axis*.0094,tip+axis*.0148,tip+axis*.0175],
   [.0018,.0042,.0041,.0024,.0004],Color("#9a7c57"),8,.88,.048)
 elif species==OAK:
  var axis := (tip-elbow).normalized()
  for side: float in [-.8,0.0,.85]:
   var foot := tip-axis*.0035*absf(side)+across*side*.002
   var bud := (axis+across*side*.42+Vector3.UP*.29).normalized()*(.0068-.0012*absf(side))
   Forms.tube(wood,[foot,foot+bud*.32,foot+bud*.72,foot+bud],
    [.00115,.00246,.00192,.00036],Color("#907551").lightened(side*.045),7,.88,.04)
 return elbow.lerp(tip,.50)

static func _zigzag_shoot(wood: SurfaceTool, leaves: SurfaceTool, root: Vector3, heading: Vector3,
                          species: StringName, tone: Color, rng: RandomNumberGenerator, scale: float) -> Vector3:
 var sycamore := species==SYCAMORE
 var basswood := species==BASSWOOD
 var forward := heading.normalized()
 var reference := Vector3.UP if absf(forward.y)<.86 or species==BEECH else Vector3.RIGHT
 var across := forward.cross(reference).normalized()
 var reach := (rng.randf_range(.32,.46) if sycamore else rng.randf_range(.265,.383))*scale
 if basswood:
  reach *= 1.13
 var stem := PackedVector3Array([root])
 var thickness := .0092 if sycamore else .0053
 var radii := PackedFloat32Array([thickness*scale])
 var profile := _shape(species)
 var twig := Color("#966c49") if sycamore else Color("#8b7057")
 if basswood:
  twig = Color("#788057")
 var season := rng.randf_range(.09,.69)
 for node in range(1,8):
  var station := node/7.0
  var side := 1.0 if node%2==0 else -1.0
  var offset := (.045 if sycamore or basswood else .020)-.006*station
  var point := root+forward*reach*station+across*side*reach*offset
  point += Vector3.UP*(sin(station*PI)*.018-.036*station*station)*scale
  stem.append(point)
  var twig_radius := lerpf(thickness,.0016 if sycamore else .0009,station)*scale
  radii.append(twig_radius)
  if node==7:
   continue
  var outward := (forward*rng.randf_range(.29,.71)+across*side+Vector3.UP*rng.randf_range(-.22,.20)).normalized()
  var blade: Dictionary = profile
  if sycamore and (node==2 or node==5 or rng.randf()<.32):
   blade = profile.alternate
  var length := float(blade.length)*lerpf(.83,1.0,scale)*rng.randf_range(.81,1.25)
  var base := point+outward*length*float(blade.petiole)+Vector3.UP*.0028
  if sycamore:
   # The swollen petiole base encloses the bud. A fine stipule scar rings each node.
   var swell := point.lerp(base,.16)
   Forms.tube(wood,[point,swell,point.lerp(base,.63)+Vector3.UP*.009,base],
    [.78*twig_radius,.0026,.0019,.0014],Color("#969652"),6,1.0,.015,true)
   var seam := (point-stem[-2]).normalized()*.0015
   Forms.tube(wood,[point-seam,point+seam],[twig_radius+.00052,twig_radius+.00042],
    twig.lightened(.13),6,1.0,.0,true)
  elif basswood:
   Forms.tube(wood,[point,point.lerp(base,.52)+Vector3.UP*.003,base],
    [.00165,.00118,.00085],Color("#8d945a"),5,1.0,.0,true)
  else:
   Forms.tube(wood,[point,base],[.00124,.00068],Color("#92934e"),5,1.0,.0,true)
  var leaf_tone := tone.lightened(rng.randf_range(.045,.20)).darkened(rng.randf_range(.0,.10))
  var age := clampf(season+rng.randf_range(-.25,.23),0.0,1.0)
  var tag := SYCAMORE_VEIN_UV if sycamore else BEECH_VEIN_UV
  if basswood:
   tag = BASSWOOD_VEIN_UV
  _blade(leaves,blade,base,outward,length,rng.randf_range(-.49,.49),leaf_tone,tag+.40*age)
  if node==5 and species==BEECH:
   _beech_bud(wood,point,(forward+across*side*.73+Vector3.UP*.36).normalized(),.72)
 Forms.tube(wood,stem,radii,twig,6,1.0,.022,true)
 if species==BEECH:
  _beech_bud(wood,stem[-1],(stem[-1]-stem[-2]+Vector3.UP*.012).normalized(),1.0)
 elif basswood:
  var last := stem[-1]
  var axis := (forward+Vector3.UP*.18).normalized()*scale
  Forms.tube(wood,[last,last+axis*.0032-across*.0006*scale,last+axis*.0067,last+axis*.0089],
   [.0013*scale,.0031*scale,.0025*scale,.0007*scale],Color("#837150"),7,.87,.028)
 return stem[3]

static func _beech_bud(wood: SurfaceTool, origin: Vector3, heading: Vector3, scale: float) -> void:
 var length := .020*scale
 var end := heading*length
 var bud := Color("#9d7960")
 Forms.tube(wood,[origin,origin+end*.23,origin+end*.55,origin+end*.81,origin+end],
  [.0011*scale,.0025*scale,.00225*scale,.0013*scale,.00010],
  bud,6,.83,.035,true)

static func _tulip_bud(wood: SurfaceTool, tip: Vector3, heading: Vector3, across: Vector3) -> void:
 # Two smooth scales meet lengthwise on the flattened tip bud.
 for side: float in [-1.0,1.0]:
  var half := across*side*.0021
  Forms.tube(wood,[tip+half*.24,tip+heading*.006+half,tip+heading*.014+half*.82,
   tip+heading*.020+half*.29],[.0016,.0029,.0025,.0013],
   Color("#8d6d50").lightened(side*.09),6,.61,.027)

static func deciduous_litter(surface: SurfaceTool, species: StringName, base: Vector3, tip: Vector3,
                              tone: Color) -> void:
 var profile := _shape(species)
 var forward := (tip-base).normalized()
 var stem_fraction := .16
 var inset := float(profile.get("blade_base",0.0))
 if species in MAPLES or species in [BASSWOOD,OAK]:
  stem_fraction = profile.petiole/(profile.petiole+1.0-inset)
 var blade_base := base.lerp(tip,stem_fraction)
 Forms.tube(surface,[base,blade_base],[.009,.005],tone.darkened(.31),4,1.0,0)
 var roll := .17 if species==SUGAR_MAPLE else .093
 var blade_length := blade_base.distance_to(tip)/(1.0-inset)
 _blade(surface,profile,blade_base,forward,blade_length,roll,tone)

static func hickory_litter(surface: SurfaceTool, base: Vector3, tip: Vector3, tone: Color) -> void:
 var length := base.distance_to(tip)/(1.0+HICKORY_RACHIS)
 _compound_leaf(surface,surface,_shape(HICKORY),base,(tip-base).normalized(),length,.09,
  tone,tone.darkened(.24),HICKORY_VEIN_UV)


static func finish(wood: SurfaceTool, leaves: SurfaceTool, fruit: SurfaceTool) -> ArrayMesh:
 var mesh := Forms.finish(wood)
 Forms.finish(leaves,mesh)
 if fruit!=null:
  Forms.finish(fruit,mesh)
 return mesh

static func _shoot_position(root: Vector3, elbow: Vector3, tip: Vector3, t: float) -> Vector3:
 return root.lerp(elbow,t*2.0) if t<.5 else elbow.lerp(tip,(t-.5)*2.0)

static func crown_twig(wood: SurfaceTool, leaves: SurfaceTool, root: Vector3, tip: Vector3,
 species: StringName, tone: Color, rng: RandomNumberGenerator) -> void:
 var forward := root.direction_to(tip)
 var across := forward.cross(Vector3.UP if absf(forward.y)<.92 else Vector3.RIGHT).normalized()
 var black_spruce := species==BLACK_SPRUCE
 var elbow := root.lerp(tip,.52)+Vector3.UP*(.007 if black_spruce else .018)
 var twig := Color("#84634f") if black_spruce else Color("#776447").lerp(tone,.19)
 var radii := [.0018,.00112,.00042] if black_spruce else [.0048,.0029,.0010]
 Forms.tube(wood,[root,elbow,tip],radii,twig,4,1.0,.036)
 if species in [PINE,HEMLOCK,FIR,SPRUCE,BLACK_SPRUCE,CEDAR]:
  _crown_needles(leaves,root,elbow,tip,forward,across,species,tone,rng)
 else:
  _broad_leaves(wood,leaves,root,elbow,tip,forward,across,tone,twig,species,rng,true)

static func fir_spray(wood: SurfaceTool, leaves: SurfaceTool, root: Vector3, tip: Vector3,
 tone: Color, rng: RandomNumberGenerator) -> void:
 var forward := root.direction_to(tip)
 var across := forward.cross(Vector3.UP if absf(forward.y)<.92 else Vector3.RIGHT).normalized()
 var elbow := root.lerp(tip,.52)+Vector3.UP*.017
 Forms.tube(wood,[root,elbow,tip],[.0031,.0019,.0007],Color("#766d54"),5,1.0,.034)
 var count := clampi(roundi(root.distance_to(tip)/.00355),18,57)
 var roll := rng.randf_range(-.23,.23)
 leaves.set_uv(Vector2(1,0))
 for index in count:
  var t := lerpf(.06,.99,(index+.31)/count)
  var joint := _shoot_position(root,elbow,tip,t)
  var side := -1.0 if index%2==0 else 1.0
  var raised := index%5 in [1,3]
  var spread := across.rotated(forward,roll+(side*.69 if raised else -.10))*side
  var aim := (spread+forward*(.34+.49*t)+Vector3.UP*rng.randf_range(-.16,.18)).normalized()
  var width := aim.cross(Vector3.UP).normalized().rotated(aim,rng.randf_range(-.68,.68))
  width *= rng.randf_range(.00108,.00149)
  var lift := width.cross(aim).normalized()*.00057
  var length := rng.randf_range(.018,.028)*(1.0-.19*smoothstep(.81,1.0,t))
  var middle := joint+aim*length*.35
  var heel := middle+lift
  var end := joint+aim*length+lift*.54
  var shade := tone.lightened(rng.randf_range(.03,.17))
  Forms.leaf_triangle(leaves,joint,middle+width,middle-width,Vector2(.5,0),Vector2(1,.35),Vector2(0,.35),shade)
  Forms.leaf_triangle(leaves,middle-width,heel,end,Vector2(0,.35),Vector2(.5,.35),Vector2(.5,1),shade)
  Forms.leaf_triangle(leaves,heel,middle+width,end,Vector2(.5,.35),Vector2(1,.35),Vector2(.5,1),shade.lightened(.044))

static func _crown_needles(leaves: SurfaceTool, root: Vector3, elbow: Vector3, tip: Vector3,
 forward: Vector3, across: Vector3, species: StringName, tone: Color, rng: RandomNumberGenerator) -> void:
 var pine := species==PINE
 var cedar := species==CEDAR
 var black_spruce := species==BLACK_SPRUCE
 var spruce := species in [SPRUCE,BLACK_SPRUCE]
 var size := .098 if pine else .0072 if cedar else .021 if species==FIR else (.0118 if black_spruce else .015)
 var width := .00105 if pine or black_spruce else .00195 if cedar else .00132
 var interval := .0058 if cedar else (.0033 if black_spruce else .008)
 var count := 7 if pine else clampi(roundi(root.distance_to(tip)/interval),12,52 if black_spruce else 35)
 var leaf_code := PINE_NEEDLE_UV if pine else CEDAR_SCALE_UV if cedar else HEMLOCK_NEEDLE_UV if species==HEMLOCK else 0.0
 var phase := rng.randf_range(0.0,TAU)
 leaves.set_uv(Vector2(1,leaf_code))
 for index in count:
  var t := lerpf(.13,.98,(index+.35)/count)
  var joint := _shoot_position(root,elbow,tip,t)
  var side := across*(-1.0 if index%2==0 else 1.0)
  if pine or spruce:
   side = across.rotated(forward,phase+index*2.399963)
  var fan := joint.direction_to(tip)
  for blade in (5 if pine else 1):
   var offset := side.rotated(fan,blade*.31-.62) if pine else side
   var aim := (fan*(.94 if pine or cedar else .52)+offset*(.36 if cedar else .83)
    + Vector3.UP*rng.randf_range(-.21,.20)).normalized()
   var length := size*rng.randf_range(.77,1.24)
   var wing := aim.cross(Vector3.UP if absf(aim.y)<.92 else Vector3.RIGHT).normalized()*width
   var shoulder := joint+aim*length*.33
   var end := joint+aim*length-Vector3.UP*length*.073
   var ridge := shoulder+wing.cross(aim).normalized()*width*.46
   var tint := tone.lightened(rng.randf_range(.11,.36))
   if black_spruce:
    Forms.leaf_triangle(leaves,joint,shoulder+wing,end,Vector2(.5,0),Vector2(1,.33),Vector2(.5,1),tint)
    Forms.leaf_triangle(leaves,joint,end,shoulder-wing,Vector2(.5,0),Vector2(.5,1),Vector2(0,.33),tint.darkened(.07))
    continue
   for edge: float in [-1.0,1.0]:
    var rim := Vector2(.5+edge*.5,.33)
    Forms.leaf_triangle(leaves,joint,shoulder+wing*edge,ridge,Vector2(.5,0),rim,Vector2(.5,.33),tint)
    Forms.leaf_triangle(leaves,ridge,shoulder+wing*edge,end,Vector2(.5,.33),rim,Vector2(.5,1),tint)

static func _broad_leaves(wood: SurfaceTool, leaves: SurfaceTool, root: Vector3, elbow: Vector3,
                         tip: Vector3, forward: Vector3, across: Vector3, tone: Color, twig: Color,
                         species: StringName, rng: RandomNumberGenerator, compact := false) -> void:
 var profile := _compact_shape(species) if compact else _shape(species)
 var opposite := species in MAPLES
 var red := species==RED_MAPLE
 var sugar := species==SUGAR_MAPLE
 var tulip := species==TULIP
 var veins := TULIP_VEIN_UV if tulip else 0.0
 if compact:
  veins = {BEECH:BEECH_VEIN_UV,SYCAMORE:SYCAMORE_VEIN_UV,BASSWOOD:BASSWOOD_VEIN_UV}.get(species,veins)
 var nodes := 3 if opposite or species==HICKORY else 7 if species==WILLOW else 6
 if compact:
  nodes = maxi(2,nodes-1)
 var stalk := twig.lerp(tone,.61)
 if opposite:
  stalk = Color("#a45353") if red else Color("#8a9155")
 elif tulip:
  stalk = Color("#7c8b4f")
 var shoot_color := rng.randf_range(.08,.62) if sugar else 0.0
 if red:
  shoot_color = rng.randf_range(.02,.68)
 elif species==HICKORY:
  shoot_color = rng.randf_range(.11,.66)
 for node in nodes:
  var t := lerpf(.17,.95,float(node)/(nodes-1))
  if species==OAK:
   # New oak leaves crowd toward the end of the twig.
   t = lerpf(.24,.98,pow(float(node)/(nodes-1),.70))
  var joint := _shoot_position(root,elbow,tip,t)
  var side_direction := -1.0 if node%2==0 else 1.0
  var sides := [-1.0,1.0] if opposite else [side_direction]
  for side: float in sides:
   var blade_profile := profile
   var leaf_uv := veins
   if sugar:
    if rng.randf()<.48:
     blade_profile = profile.shade
    var maturity := clampf(shoot_color+rng.randf_range(-.25,.27)+.10*(1.0-t)-.085*t,0.0,1.0)
    leaf_uv = SUGAR_MAPLE_VEIN_UV+.4*maturity
   elif red:
    if rng.randf()<.37:
     blade_profile = profile.alternate
    var maturity := clampf(shoot_color+rng.randf_range(-.23,.31)+.12*t,0.0,1.0)
    leaf_uv = RED_MAPLE_VEIN_UV+.4*maturity
   elif species==OAK:
    var cluster := int(absf(root.x*19.0+root.z*31.0))
    if (node+cluster)%5>=3:
     blade_profile = profile.alternate
    var turning := clampf(.39+.29*sin(root.z*13.0+root.x*6.0+node*1.4)+.08*t,.02,.98)
    leaf_uv = OAK_VEIN_UV+.4*turning
   var outward := (forward*rng.randf_range(.22,.78)+across*side+Vector3.UP*rng.randf_range(-.31,.28)).normalized()
   var length := float(blade_profile.length)*rng.randf_range(.76,1.16)
   var roll := rng.randf_range(-.55,.55)
   var tint := tone.lightened(rng.randf_range(.08,.30)).darkened(rng.randf_range(.0,.15))
   if species==HICKORY:
    var turning := clampf(shoot_color+rng.randf_range(-.16,.28)+.12*t,.02,.98)
    _compound_leaf(wood,leaves,profile,joint,outward,length,roll,tint,Color("#8b8b52"),
     HICKORY_VEIN_UV+turning*.40)
    continue
   var base := joint+outward*length*float(blade_profile.petiole)+Vector3.UP*(.0015 if species==WILLOW else .009)
   if tulip or opposite or species==OAK:
    Forms.tube(wood,[joint,joint.lerp(base,.54)+Vector3.UP*.006,base],[.0019,.0015,.0010],stalk,5,1.0,0)
   else:
    Forms.tube(wood,[joint,base],[.0018,.0009],stalk,4,1.0,0)
   _blade(leaves,blade_profile,base,outward,length,roll,tint,leaf_uv)

static func _compound_leaf(wood: SurfaceTool, leaves: SurfaceTool, profile: Dictionary, joint: Vector3,
                           forward: Vector3, length: float, roll: float, tone: Color, stalk: Color,
                           tag: float) -> void:
 var frame := forward.cross(Vector3.UP).normalized().rotated(forward,roll)
 var top := joint+forward*length*HICKORY_RACHIS+Vector3.UP*length*.14
 var bend := joint.lerp(top,.55)+Vector3.UP*length*.085
 var scale := length/float(profile.length)
 Forms.tube(wood,[joint,bend,top],[.0022*scale,.0013*scale,.00072*scale],stalk,5,1.0,0)
 for station in 2:
  var junction := joint.lerp(bend,.72) if station==0 else bend.lerp(top,.48)
  for side: float in [-1.0,1.0]:
   var wing := (forward*(.27+.45*station)+frame*side-Vector3.UP*(.23-.10*station)).normalized()
   var base := junction+wing*length*(.062-.031*station)
   Forms.tube(wood,[junction,base],[.00092*scale,.00061*scale],stalk,4,1.0,0)
   var leaflet_length := length*(.491+.321*station)*(.979+.021*side)
   _blade(leaves,profile.alternate,base,wing,leaflet_length,roll*.54+side*.14,tone.darkened(.034*station),tag)
 _blade(leaves,profile,top,forward,length,roll,tone.lightened(.046),tag)

static func _shape(species: StringName) -> Dictionary:
 if _shapes.has(species):
  return _shapes[species]
 var profile: Dictionary = BLADES.data[species].duplicate()
 var red := species==RED_MAPLE
 var sugar := species==SUGAR_MAPLE
 var sycamore := species==SYCAMORE
 var basswood := species==BASSWOOD
 var hickory := species==HICKORY
 var oak := species==OAK
 _triangulate_blade(profile,profile.outline,red or sugar or sycamore or basswood or hickory or oak)
 profile.red_maple = red
 profile.sugar_maple = sugar
 profile.sycamore = sycamore
 profile.beech = species==BEECH
 profile.basswood = basswood
 profile.hickory = hickory
 profile.oak = oak
 if sugar or basswood:
  var opposite := {}
  _triangulate_blade(opposite,profile.opposite_outline,true)
  profile.opposite_margin = opposite
 if sugar:
  var shade := profile.duplicate()
  shade.half_width = profile.shade_half_width
  profile.shade = shade
 elif red or sycamore or hickory or oak:
  var alternate := {"length":profile.length,"petiole":profile.petiole,"half_width":profile.alternate_half_width,
   "red_maple":red,"sugar_maple":false,"sycamore":sycamore,"hickory":hickory,"oak":oak,"shallow_oak":oak}
  _triangulate_blade(alternate,profile.alternate_outline,true)
  profile.alternate = alternate
 _shapes[species] = profile
 return profile

static func _compact_shape(species: StringName) -> Dictionary:
 if not _compact_shapes.has(species):
  var source: Dictionary = BLADES.data[species]
  var profile := _shape(species).duplicate()
  _triangulate_blade(profile,_crown_outline(source.outline),false)
  if source.has("opposite_outline"):
   profile.opposite_margin = {}
   _triangulate_blade(profile.opposite_margin,_crown_outline(source.opposite_outline),false)
  if species==SUGAR_MAPLE:
   profile.shade = profile.duplicate()
   profile.shade.half_width = source.shade_half_width
  elif profile.has("alternate"):
   profile.alternate = profile.alternate.duplicate()
   _triangulate_blade(profile.alternate,_crown_outline(source.alternate_outline),false)
  _compact_shapes[species] = profile
 return _compact_shapes[species]

static func _crown_outline(outline: Array) -> Array:
 # Retain the lobes and sinuses while shedding fine serrations on massed leaves.
 var spans := [Vector2i(0,outline.size()-1)]
 var keep := PackedByteArray()
 keep.resize(outline.size())
 keep[0] = 1
 keep[-1] = 1
 while not spans.is_empty():
  var span: Vector2i = spans.pop_back()
  var start := Vector2(outline[span.x][0],outline[span.x][1])
  var end := Vector2(outline[span.y][0],outline[span.y][1])
  var furthest := .056*.056
  var split := -1
  for index in range(span.x+1,span.y):
   var at := Vector2(outline[index][0],outline[index][1])
   var gap := at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at,start,end))
   if gap>furthest:
    furthest = gap
    split = index
  if split>=0:
   keep[split] = 1
   spans.append(Vector2i(span.x,split))
   spans.append(Vector2i(split,span.y))
 var compact := []
 for index in outline.size():
  if keep[index]:
   compact.append(outline[index])
 return compact

static func _triangulate_blade(profile: Dictionary, outline: Array, lobed: bool) -> void:
 var points := PackedVector2Array()
 for coordinate: Array in outline:
  var point := Vector2(float(coordinate[1]),float(coordinate[0]))
  if points.is_empty() or not point.is_equal_approx(points[-1]):
   points.append(point)
 # Close each half on the midrib to keep the fold in the triangulated blade.
 points.append(Vector2(0,.70))
 points.append(Vector2(0,.43))
 points.append(Vector2(0,.18))
 var triangles := Geometry2D.triangulate_polygon(points)
 if lobed:
  # Interior vertices let the blade cup between the midrib and lobe edges.
  for sample: Vector2 in [Vector2(.24,.155),Vector2(.57,.233),Vector2(.36,.361),Vector2(.65,.468),
   Vector2(.18,.55),Vector2(.25,.734),Vector2(.101,.877)]:
   for corner in range(0,triangles.size(),3):
    var a := triangles[corner]
    var b := triangles[corner+1]
    var c := triangles[corner+2]
    var ab := (points[b]-points[a]).cross(sample-points[a])
    var bc := (points[c]-points[b]).cross(sample-points[b])
    var ca := (points[a]-points[c]).cross(sample-points[c])
    if minf(ab,minf(bc,ca))>.00001:
     var interior := points.size()
     points.append(sample)
     triangles[corner+2] = interior
     triangles.append_array(PackedInt32Array([b,c,interior,c,a,interior]))
     break
 profile.points = points
 profile.triangles = triangles

static func _blade(leaves: SurfaceTool, profile: Dictionary, base: Vector3,
                   forward: Vector3, length: float, roll: float, tone: Color, veins := 0.0) -> void:
 var side_axis := forward.cross(Vector3.UP).normalized().rotated(forward,roll)
 var normal := side_axis.cross(forward)
 var width := float(profile.half_width)*length
 var bow: float = profile.get("bow",0.0)*length
 var blade_base := float(profile.get("blade_base",0.0))
 var red: bool = profile.red_maple
 var sugar: bool = profile.sugar_maple
 var sycamore: bool = profile.sycamore
 var beech: bool = profile.get("beech",false)
 var basswood: bool = profile.get("basswood",false)
 var hickory: bool = profile.get("hickory",false)
 var oak: bool = profile.get("oak",false)
 leaves.set_uv(Vector2(1.1 if profile.get("shallow_oak",false) else 1.0,veins))
 for side: float in [1.0,-1.0]:
  var margin: Dictionary = profile.opposite_margin if (sugar or basswood) and side>0.0 else profile
  var points: PackedVector2Array = margin.points
  var indices: PackedInt32Array = margin.triangles
  leaves.set_color(tone.darkened(.075 if side<0.0 else 0.0))
  var reverse := (side<0.0)!=(red or sugar or beech or sycamore or basswood or hickory or oak)
  for index in range(0,indices.size(),3):
   for corner in 3:
    var point := points[indices[index+(2-corner if reverse else corner)]]
    var along := point.y-blade_base
    var spread := point.x
    var camber := sin(PI*point.y)*length*(.092-.085*point.x)-point.y*point.y*length*.055
    if sugar:
     var span := along/(1.0-blade_base)
     var curl := .026*point.x*point.x*sin(span*7.5+roll*2.7+side*.76)
     camber = length*(.051*sin(PI*span)*(1.0-.68*point.x*point.x)-.066*span*span+curl)
    elif red:
     var fold := .055*point.x*point.x*(.8+.4*sin(point.y*PI+roll+side*.73))
     camber = length*(.059*sin(PI*point.y)*(1.0-.62*point.x)-.095*point.y*point.y-fold)
    elif sycamore:
     var fold := point.x*point.x*(.076+.026*sin(point.y*6.7+roll+side*.4))
     camber = length*(.082*sin(PI*point.y)*(1.0-.58*point.x)-.079*point.y*point.y-fold)
    elif beech:
     var rib := cos(TAU*(point.y-.117*point.x-.047)/.068)
     camber = length*(.061*sin(PI*point.y)*(1.0-.57*point.x)-.080*point.y*point.y+.0068*rib*point.x)
    elif basswood:
     var span := along/(1.0-blade_base)
     var lip := point.x*point.x*(.055+.028*sin(point.y*8.6+side*.7+roll))
     camber = length*(.067*sin(PI*span)*(1.0-.41*point.x)-.105*span*span-lip)
    elif hickory:
     var fold := point.x*point.x*(.059+.021*sin(along*8.3+side*.9+roll))
     camber = length*(.064*sin(PI*along)*(1.0-.53*point.x)-.101*along*along-fold)
    elif oak:
     var curl := .029*sin(along*17.8+side*.6+roll)
     var fold := point.x*point.x*(.062+curl)
     camber = length*(.043*sin(PI*along)*(1.0-.36*point.x)-.066*along*along-fold)
     var offset := side*sin(along*10.8+roll)
     along += .031*point.x*sin(PI*along)*offset
     spread *= 1.0+.094*offset
    leaves.set_uv2(Vector2(.5+side*point.x*.49,point.y))
    var sweep := bow*along*along
    leaves.add_vertex(base+forward*length*along+side_axis*(width*spread*side+sweep)+normal*camber)

static func pine_litter(surface: SurfaceTool, tone: Color) -> void:
 var rng := RandomNumberGenerator.new()
 rng.seed = 5911
 for group in 3:
  var angle := float(group)*2.39
  var base := Vector3((group-1)*.22,.061+.009*group,.19*sin(angle))
  var heading := Vector3(cos(angle),.048,sin(angle)).normalized()
  _pine_fascicle(surface,base,heading,tone.darkened(.075*group),rng,6.1,.061)

static func _pine_shoot(wood: SurfaceTool, leaves: SurfaceTool, root: Vector3, heading: Vector3,
                        tone: Color, rng: RandomNumberGenerator, scale: float) -> Vector3:
 var axis := heading.normalized()
 var across := axis.cross(Vector3.UP if absf(axis.y)<.92 else Vector3.RIGHT).normalized()
 var reach := rng.randf_range(.212,.324)*scale
 var elbow := root+axis*reach*.46+Vector3.UP*reach*.090
 var tip := root+axis*reach+across*rng.randf_range(-.021,.030)*scale+Vector3.UP*reach*.047
 var twig := Color("#887058")
 Forms.tube(wood,[root,elbow,tip],[.0066*scale,.0041*scale,.0016*scale],twig,6,1.0,.048,true)
 for index in 11:
  var t := lerpf(.27,.983,pow(index/10.0,.89))
  var point := _shoot_position(root,elbow,tip,t)
  var forward := point.direction_to(_shoot_position(root,elbow,tip,minf(1.0,t+.02)))
  var radial := across.rotated(axis,index*2.399963+.251)
  var base := point+radial*lerpf(.0053,.00179,t)*scale
  var aim := (forward*rng.randf_range(.64,.91)+radial*.60+Vector3.UP*.11).normalized()
  var fresh := smoothstep(.57,.92,t)
  var shade := tone.lerp(Color("#598661"),.22+.27*fresh+rng.randf_range(-.10,.09))
  if index>=6:
   # The thin basal sheath remains on the youngest bundles.
   Forms.tube(wood,[base,base+aim*.0032*scale],[.00135*scale,.00079*scale],
    Color("#a19370"),5,1.0,.035,true)
  _pine_fascicle(leaves,base,aim,shade,rng,scale,.20)
 Forms.tube(wood,[tip,tip+axis*.0041*scale,tip+axis*.0095*scale,tip+axis*.012*scale],
  [.00139*scale,.00265*scale,.00173*scale,.00043*scale],Color("#997263"),7,.91,.03)
 return tip

static func _pine_fascicle(leaves: SurfaceTool, base: Vector3, heading: Vector3,
                           tone: Color, rng: RandomNumberGenerator, scale: float, sag: float) -> void:
 var across := heading.cross(Vector3.UP if absf(heading.y)<.91 else Vector3.RIGHT).normalized()
 var phase := rng.randf_range(-.30,TAU)
 for finger in 5:
  var ray := across.rotated(heading,phase+finger*TAU/5)
  var direction := (heading+ray*rng.randf_range(.18,.41)).normalized()
  var origin := base+ray*.00054*scale
  var length := rng.randf_range(.078,.123)*scale
  _pine_needle(leaves,origin,direction,length,scale,tone.lightened(rng.randf_range(-.048,.09)),
   sag*rng.randf_range(.82,1.13),rng.randf_range(-.46,.54))

static func _pine_needle(leaves: SurfaceTool, origin: Vector3, axis: Vector3, length: float, scale: float,
                         tone: Color, sag: float, twist: float) -> void:
 var across := axis.cross(Vector3.UP if absf(axis.y)<.91 else Vector3.RIGHT).normalized()
 var previous := PackedVector3Array()
 var radius := .00055*scale
 for row in PINE_NEEDLE_PROFILE.size():
  var section: Vector2 = PINE_NEEDLE_PROFILE[row]
  var t := section.x
  var ring := PackedVector3Array()
  var center := origin+axis*length*t-Vector3.UP*length*sag*t*t+across*length*.069*t*t*twist
  for side in 3:
   ring.append(center+across.rotated(axis,side*TAU/3.0+t*twist)*radius*section.y)
  if row>0:
   var last: float = PINE_NEEDLE_PROFILE[row-1].x
   for side in 3:
    var end := (side+1)%3
    leaves.set_uv(Vector2(1.0 if side==0 else 1.1,PINE_NEEDLE_UV))
    Forms.leaf_triangle(leaves,previous[side],ring[side],previous[end],Vector2(0,last),Vector2(0,t),Vector2(1,last),tone)
    Forms.leaf_triangle(leaves,previous[end],ring[side],ring[end],Vector2(1,last),Vector2(0,t),Vector2(1,t),tone)
  previous = ring

static func _hemlock_shoot(wood: SurfaceTool, leaves: SurfaceTool, root: Vector3, heading: Vector3,
                           tone: Color, rng: RandomNumberGenerator, scale: float) -> Vector3:
 var forward := heading.normalized()
 var across := forward.cross(Vector3.UP if absf(forward.y)<.90 else Vector3.RIGHT).normalized()
 var reach := rng.randf_range(.126,.179)*scale
 var elbow := root+forward*reach*.52+Vector3.UP*reach*.08
 var tip := root+forward*reach+across*rng.randf_range(-.011,.011)*scale-Vector3.UP*reach*.16
 var twig := Color("#8c7556")
 Forms.tube(wood,[root,elbow,tip],[.00223*scale,.00130*scale,.00063*scale],twig,5,1.0,.043,true)
 hemlock_needle_rows(leaves,root,elbow,tip,tone,rng,scale)
 if scale>=.74:
  for side: float in [-1.0,1.0]:
   var foot := _shoot_position(root,elbow,tip,.52+side*.17)
   var shoot := (forward*.87+across*side*.81-Vector3.UP*.16).normalized()
   var end := foot+shoot*reach*rng.randf_range(.46,.60)
   var bend := foot.lerp(end,.53)+Vector3.UP*.009*scale
   Forms.tube(wood,[foot,bend,end],[.00162*scale,.00117*scale,.00050*scale],twig.lightened(.08),5,1.0,.039,true)
   hemlock_needle_rows(leaves,foot,bend,end,tone.lightened(.06),rng,scale*.83)
 return tip

static func hemlock_needle_rows(leaves: SurfaceTool, root: Vector3, elbow: Vector3, tip: Vector3,
                          tone: Color, rng: RandomNumberGenerator, scale: float) -> void:
 var count := maxi(12,roundi(root.distance_to(tip)/.00312))
 var phase := rng.randi_range(0,5)
 for index in count:
  var t := lerpf(.10,.975,float(index)/(count-1))
  var center := _shoot_position(root,elbow,tip,t)
  var next := _shoot_position(root,elbow,tip,minf(.998,t+.022))
  var forward := center.direction_to(next)
  var across := forward.cross(Vector3.UP if absf(forward.y)<.90 else Vector3.RIGHT).normalized()
  var normal := across.cross(forward)
  var side := -1.0 if index%2==0 else 1.0
  var upper := (index+phase)%6==0
  var aim := (across*side*(.38 if upper else 1.0)+forward*rng.randf_range(.32,.64)
   +normal*(.77 if upper else rng.randf_range(-.18,.14))).normalized()
  var base := center+across*side*lerpf(.0019,.00059,t)*scale+normal*(.0011 if upper else .0002)*scale
  var length := rng.randf_range(.0104,.0172)*lerpf(.83,1.0,scale)*(1.0-.36*pow(t,3.0))*(.65 if upper else 1.0)
  var new_growth := smoothstep(.62,.98,t)*.38
  var color := tone.lerp(Color("#587b45"),.18+new_growth+rng.randf_range(-.07,.09))
  _hemlock_blade(leaves,base,aim,length,color)

static func _hemlock_blade(leaves: SurfaceTool, base: Vector3, aim: Vector3, length: float, tone: Color) -> void:
 var across := aim.cross(Vector3.UP if absf(aim.y)<.92 else Vector3.RIGHT).normalized()
 var normal := across.cross(aim)
 var width := clampf(length*.073,.00056,.00117)
 var left := Vector3.ZERO
 var right := Vector3.ZERO
 leaves.set_uv(Vector2(1,HEMLOCK_NEEDLE_UV))
 for row in HEMLOCK_PROFILE.size():
  var section: Vector2 = HEMLOCK_PROFILE[row]
  var t := section.x
  var rib := base+aim*length*t+normal*length*(.081*sin(t*PI)-.034*t*t)
  var next_left := rib-across*width*section.y
  var next_right := rib+across*width*section.y
  if row>0:
   var prev_t: float = HEMLOCK_PROFILE[row-1].x
   Forms.leaf_triangle(leaves,left,next_left,right,Vector2(0,prev_t),Vector2(0,t),Vector2(1,prev_t),tone)
   Forms.leaf_triangle(leaves,right,next_left,next_right,Vector2(1,prev_t),Vector2(0,t),Vector2(1,t),tone)
  left = next_left
  right = next_right

static func spruce_needles(wood: SurfaceTool, leaves: SurfaceTool, root: Vector3, elbow: Vector3,
 tip: Vector3, tone: Color, twig: Color, rng: RandomNumberGenerator, black_spruce := false) -> void:
 var forward := root.direction_to(tip)
 var across := forward.cross(Vector3.UP if not black_spruce or absf(forward.y)<.93 else Vector3.RIGHT).normalized()
 var count := clampi(roundi(root.distance_to(tip)/.0055),11,30) if black_spruce else 53
 for index in count:
  var t := lerpf(.085,.970,float(index)/(count-1))
  var outward := across.rotated(forward,index*2.399963)
  var center := _shoot_position(root,elbow,tip,t)
  var foot := center+outward*lerpf(.0025,.0008,t)
  var base := foot+outward*.0017+forward*.0008
  Forms.tube(wood,[foot,base],[.00072,.00054],twig.lightened(.11),3 if black_spruce else 4,1.0,0.0)
  var direction := (outward*.71+forward*.92+Vector3.UP*.20).normalized()
  var length := rng.randf_range(.0068,.0121) if black_spruce else rng.randf_range(.0118,.0163)
  var side := direction.cross(forward).normalized()
  var spine := side.cross(direction)
  var shoulder := base+direction*length*.32
  var points := PackedVector3Array([spine*.00078,side*.00070,-spine*.00072,-side*.00070])
  if black_spruce:
   for corner in points.size():
    points[corner] *= .73
  var apex := base+direction*length+Vector3.UP*(.00086 if black_spruce else .0021)
  var green := tone.lerp(Color("#668c79") if black_spruce else Color("#597640"),rng.randf_range(.27,.59))
  leaves.set_uv(Vector2(1,0))
  leaves.set_smooth_group(-1)
  for face in 4:
   var edge := points[face]
   var next := points[(face+1)%4]
   var uv0 := face*.25
   var uv1 := (face+1)*.25
   var color := green.lightened(.12 if face<2 else .02)
   if black_spruce:
    Forms.leaf_triangle(leaves,base+edge*.79,apex+edge*.13,apex+next*.13,
     Vector2(uv0,0),Vector2(uv0,1),Vector2(uv1,1),color)
    Forms.leaf_triangle(leaves,base+edge*.79,apex+next*.13,base+next*.79,
     Vector2(uv0,0),Vector2(uv1,1),Vector2(uv1,0),color)
    continue
   Forms.leaf_triangle(leaves,base+edge*.35,shoulder+edge,shoulder+next,
    Vector2(uv0,0),Vector2(uv0,.32),Vector2(uv1,.32),color)
   Forms.leaf_triangle(leaves,base+edge*.35,shoulder+next,base+next*.35,
    Vector2(uv0,0),Vector2(uv1,.32),Vector2(uv1,0),color)
   Forms.leaf_triangle(leaves,shoulder+edge,apex,shoulder+next,
    Vector2(uv0,.32),Vector2(.5,1),Vector2(uv1,.32),color)
  leaves.set_smooth_group(0)
 Forms.cluster(wood,tip+forward*.0018,Vector3(.0021,.002,.0029),.40,Color("#a1714f"),6,4,.17)

static func _fir_needles(wood: SurfaceTool, leaves: SurfaceTool, root: Vector3, elbow: Vector3,
                        tip: Vector3, tone: Color, rng: RandomNumberGenerator) -> void:
 var forward := root.direction_to(tip)
 var across := forward.cross(Vector3.UP).normalized()
 for index in 49:
  var t := lerpf(.085,.97,index/48.0)
  var side := -1.0 if index%2==0 else 1.0
  var upper := index%5==2
  var aim := (across*side*(.50 if upper else 1.0)+forward*.52
   +Vector3.UP*(.57 if upper else rng.randf_range(-.18,.17))).normalized()
  var joint := _shoot_position(root,elbow,tip,t)+across*side*lerpf(.0015,.00055,t)
  var length := rng.randf_range(.015,.024)*(.74 if upper else 1.0)
  _fir_blade(leaves,joint,aim,length,tone.lightened(rng.randf_range(.10,.24)))
 for index in 3:
  var offset := across*(index-1)*.0027
  var length_scale := 1.0 if index==1 else .76
  Forms.cluster(wood,tip+forward*(.0028*length_scale)+offset,
   Vector3(.0024,.0021,.0031)*length_scale,float(index),Color("#896b53"),7,4,.13)

static func _fir_blade(leaves: SurfaceTool, base: Vector3, direction: Vector3,
                      length: float, tone: Color) -> void:
 var across := direction.cross(Vector3.UP).normalized()
 var normal := across.cross(direction)
 var upper := PackedVector3Array()
 var lower := PackedVector3Array()
 var lane_widths := [-1.0,-.71,-.22,.22,.71,1.0]
 var width := length*.051
 leaves.set_uv(Vector2(1,0))
 for row in 4:
  var section: Vector2 = FIR_BLADE_PROFILE[row]
  var t := section.x
  var center := base+direction*length*t+normal*(.0011*sin(t*2.1))
  var turn := width*section.y
  var next_top := PackedVector3Array([center-across*turn,center+normal*.00022,center+across*turn])
  var next_lower := PackedVector3Array()
  for lane: float in lane_widths:
   next_lower.append(center+across*turn*lane-normal*.00025)
  if row>0:
   var prior: float = FIR_BLADE_PROFILE[row-1].x
   for col in 2:
    var uv0 := Vector2(col*.5,prior)
    var uv1 := Vector2((col+1)*.5,t)
    Forms.leaf_triangle(leaves,upper[col],next_top[col],upper[col+1],uv0,
     Vector2(uv0.x,t),Vector2(uv1.x,prior),tone)
    Forms.leaf_triangle(leaves,upper[col+1],next_top[col],next_top[col+1],
     Vector2(uv1.x,prior),Vector2(uv0.x,t),uv1,tone)
   for col in 5:
    var bottom := Color("#b4c6b5") if col in [1,3] and row==2 else tone.lightened(.13)
    var uv0 := Vector2((lane_widths[col]+1.0)*.5,prior)
    var uv1 := Vector2((lane_widths[col+1]+1.0)*.5,t)
    Forms.leaf_triangle(leaves,lower[col],lower[col+1],next_lower[col],uv0,
     Vector2(uv1.x,prior),Vector2(uv0.x,t),bottom)
    Forms.leaf_triangle(leaves,lower[col+1],next_lower[col+1],next_lower[col],
     Vector2(uv1.x,prior),uv1,Vector2(uv0.x,t),bottom)
  upper = next_top
  lower = next_lower

static func _cedar_spray(wood: SurfaceTool, leaves: SurfaceTool, root: Vector3, heading: Vector3,
                        tone: Color, rng: RandomNumberGenerator, scale: float) -> Vector3:
 var forward := heading.normalized()
 var cross_axis := forward.cross(Vector3.UP if absf(forward.y)<.90 else Vector3.RIGHT)
 var across := cross_axis.normalized().rotated(forward,rng.randf_range(-.25,.24))
 var normal := across.cross(forward).normalized()
 var length := rng.randf_range(.165,.211)*scale
 var elbow := root+forward*length*.30+normal*.013*scale
 var tip := root+forward*length+normal*.009*scale
 Forms.tube(wood,[root,elbow],[.0041*scale,.0013*scale],Color("#91644d"),6,.91,.043,true)
 _cedar_branchlet(leaves,elbow,tip,normal,tone,1.38*scale)
 for index in 4:
  var t := .13+.22*index
  for side: float in [-1.0,1.0]:
   var base := elbow.lerp(tip,t+side*.027)
   var outward := across*side
   var spread := lerpf(.093,.032,t)*scale*rng.randf_range(.89,1.14)
   var end := base+(forward*.75+outward).normalized()*spread-normal*spread*.098
   var shade := tone.lightened(rng.randf_range(.016,.092))
   _cedar_branchlet(leaves,base,end,normal,shade,scale)
   for fork in 2 if index<3 else 1:
    var joint := base.lerp(end,.43+.25*fork)
    var shoot := joint+(forward*.70+outward*(.28 if fork==0 else 1.0)).normalized()*spread*(.37-.08*fork)
    _cedar_branchlet(leaves,joint,shoot,normal,shade.lightened(.045),.86*scale)
 return tip

static func _cedar_branchlet(leaves: SurfaceTool, start: Vector3, end: Vector3,
                             normal: Vector3, tone: Color, size: float) -> void:
 var axis := start.direction_to(end)
 var lateral := axis.cross(normal).normalized()
 var up := lateral.cross(axis).normalized()
 var count := maxi(3,roundi(start.distance_to(end)/(.0037*size)))
 for node in count:
  var t := node/float(count)
  var center := start.lerp(end,t)
  var width := size*lerpf(.00181,.00080,pow(t,2.8))
  var reach := minf(.0048*size,end.distance_to(center)*1.10)
  var color := tone.lightened(.11*t+.037*sin(node*2.92))
  for face: float in [-1.0,1.0]:
   var top := up*face
   var base := center+top*width*.42
   _cedar_scale(leaves,base,base+axis*reach*.56,axis*reach*.44,top,width*.89,color)
   var rim := center+axis*reach*.24+lateral*face*width*.66
   _cedar_scale(leaves,rim,rim+axis*reach*.37,axis*reach*.39,lateral*face,width*.56,color.darkened(.064))

static func _cedar_scale(leaves: SurfaceTool, base: Vector3, shoulder: Vector3, lead: Vector3,
                         normal: Vector3, width: float, tone: Color) -> void:
 var side := lead.cross(normal).normalized()*width
 var heel := base+normal*width*.29
 var tip := shoulder+lead+normal*width*.11
 var west := shoulder-side
 var east := shoulder+side
 var heel_uv := Vector2(.5,0)
 var tip_uv := Vector2(.5,1)
 var west_uv := Vector2(0,.52)
 var east_uv := Vector2(1,.52)
 leaves.set_uv(Vector2(1.0,CEDAR_SCALE_UV))
 Forms.leaf_triangle(leaves,heel,west,tip,heel_uv,west_uv,tip_uv,tone)
 Forms.leaf_triangle(leaves,heel,tip,east,heel_uv,tip_uv,east_uv,tone)
