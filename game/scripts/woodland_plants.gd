extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const BRANCH_SPRAYS = preload("res://assets/woodland/branch_sprays.png")
static var _mipmapped_crown: Texture2D
const FERN := &"ChristmasFern"
const BLUEBERRY := &"LowbushBlueberry"
const CABBAGE := &"SkunkCabbage"
const SEDGE := &"TussockSedge"
const CATTAIL := &"BroadleafCattail"
const IRIS := &"NorthernBlueFlag"
const DRY_SEDGE := &"PennsylvaniaSedge"
const MAYAPPLE := &"Mayapple"
const MARIGOLD := &"MarshMarigold"
const CARDINAL := &"CardinalFlower"
const PICKEREL := &"Pickerelweed"
const SPATTERDOCK := &"Spatterdock"
const CELERY := &"WildCelery"
const ARROWHEAD := &"BroadleafArrowhead"
const DUCKWEED := &"CommonDuckweed"
const SPECIES := [FERN,BLUEBERRY,CABBAGE,SEDGE,CATTAIL,IRIS,DRY_SEDGE,MAYAPPLE,MARIGOLD,CARDINAL]
const AQUATIC_DEPTHS := {PICKEREL:.22,SPATTERDOCK:.43,CELERY:.79,ARROWHEAD:.14}
const AQUATIC_SPECIES := [PICKEREL,SPATTERDOCK,CELERY,ARROWHEAD,DUCKWEED]
const VARIED_SPECIES := [FERN,BLUEBERRY,CABBAGE,MAYAPPLE]
const SPATTERDOCK_STEM_DEPTH := .92
const DUCKWEED_PATCH_RADIUS := .145
# The fronds clear the shallow wave mesh. Their root tips hang below it.
const DUCKWEED_FROND_HEIGHT := .014
const SOIL_TONE := Color(.165,.115,.073)
const FERN_PINNA := [
 Vector2(0,0),Vector2(-.66,.16),Vector2(-.94,.38),Vector2(-.86,.59),
 Vector2(-.49,.83),Vector2(0,1),Vector2(.43,.81),Vector2(.71,.55),
 Vector2(.79,.30),Vector2(1.37,.14),Vector2(.58,.06)
]
const BLUEBERRY_LEAF := [
 Vector2(0,0),Vector2(-.48,.12),Vector2(-.81,.24),Vector2(-.78,.32),
 Vector2(-.97,.40),Vector2(-.89,.49),Vector2(-.93,.55),Vector2(-.68,.71),
 Vector2(-.41,.87),Vector2(0,1),Vector2(.47,.86),Vector2(.67,.69),
 Vector2(.89,.57),Vector2(.84,.46),Vector2(.96,.38),Vector2(.75,.28),
 Vector2(.80,.20),Vector2(.47,.11)
]
const ARROWHEAD_LEAF := [
 Vector2(0,1),Vector2(.31,.74),Vector2(.64,.52),Vector2(.77,.32),
 Vector2(.71,.16),Vector2(.68,0),Vector2(.35,.19),Vector2(0,.34),
 Vector2(-.35,.18),Vector2(-.66,.025),Vector2(-.78,.25),Vector2(-.68,.46),Vector2(-.42,.69)
]

static func planting_pose(support: Transform3D, yaw: float, size: float, embed: float) -> Transform3D:
 # The roots follow the bank, while the leaves and stems stay closer to upright.
 var incline := support.basis.get_rotation_quaternion()
 var tilt := minf(.70,.34/maxf(.001,incline.get_angle()))
 var bank := Basis(Quaternion.IDENTITY.slerp(incline,tilt))
 var turn := bank*Basis(Vector3.UP,yaw)
 return Transform3D(turn.scaled_local(Vector3.ONE*size),support.origin-bank.y*embed)

static func material() -> ShaderMaterial:
 var leaves := ShaderMaterial.new()
 leaves.shader = preload("res://shaders/woodland_foliage.gdshader")
 return leaves

static func canopy_material(pattern: Texture2D) -> ShaderMaterial:
 var leaves := material()
 leaves.set_shader_parameter("canopy",true)
 leaves.set_shader_parameter("wind_strength",.19)
 leaves.set_shader_parameter("crown_leaves",pattern)
 return leaves

static func distant_material(atlas: Texture2D = null) -> StandardMaterial3D:
 var leaves := StandardMaterial3D.new()
 if atlas:
  leaves.albedo_texture = atlas
  leaves.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
  # Thin needles and leaves need a lower cutoff when a pixel covers several texels.
  leaves.alpha_scissor_threshold = .16
 leaves.vertex_color_use_as_albedo = true
 leaves.cull_mode = BaseMaterial3D.CULL_DISABLED
 leaves.roughness = .91
 return leaves

static func crown_texture() -> Texture2D:
 if _mipmapped_crown == null:
  var plate := BRANCH_SPRAYS.get_image()
  if not plate.has_mipmaps():
   plate.generate_mipmaps()
  _mipmapped_crown = ImageTexture.create_from_image(plate)
 return _mipmapped_crown

static func planting_batches(species: StringName, poses: Array, leaves: Material,
 tints := PackedColorArray()) -> Array[Dictionary]:
 var groups: Array[Dictionary] = []
 var variants := mini(3 if species in VARIED_SPECIES else 1,poses.size())
 for variant in variants:
  var sample: Array[Transform3D] = []
  var colors := PackedColorArray()
  for index in range(variant,poses.size(),variants):
   sample.append(poses[index])
   if not tints.is_empty():
    colors.append(tints[index])
  var label := species if variant==0 else StringName("%s_%d" % [species,variant+1])
  groups.append({"label":label,"mesh":mesh_for(species,leaves,variant),"poses":sample,"colors":colors})
 return groups

static func mesh_for(species: StringName, leaves: Material, variant: int = 0) -> ArrayMesh:
 var surface := Forms.start()
 var rng := RandomNumberGenerator.new()
 rng.seed = 202067+(SPECIES+AQUATIC_SPECIES).find(species)*137+variant*419
 match species:
  FERN: _fern(surface,rng,variant)
  BLUEBERRY: _blueberry(surface,rng,variant)
  CABBAGE: _cabbage(surface,rng,variant)
  SEDGE: _sedge(surface,rng)
  CATTAIL: _cattail(surface,rng)
  IRIS: _iris(surface,rng)
  DRY_SEDGE: _dry_sedge(surface,rng)
  MAYAPPLE: _mayapple(surface,rng,variant)
  MARIGOLD: _marigold(surface,rng)
  CARDINAL,PICKEREL: _flower_spikes(surface,rng,species)
  SPATTERDOCK: _spatterdock(surface,rng)
  CELERY: _wild_celery(surface,rng)
  ARROWHEAD: _arrowhead(surface,rng)
  DUCKWEED: _duckweed(surface,rng)
 var mesh := Forms.finish(surface)
 mesh.surface_set_material(0,leaves)
 return mesh

static func _radial(angle: float) -> Vector3:
 return Vector3(cos(angle),0,sin(angle))

static func _ribbon(surface: SurfaceTool, path: PackedVector3Array, width: float,
                    across: Vector3, tone: Color, ribbed: bool = false, veined: bool = true) -> void:
 var rows: Array[PackedVector3Array] = []
 var segments := 6 if ribbed else 2
 var ends := path.size()-1
 var backward := across.cross(Vector3.UP)
 for row in path.size():
  var t := float(row)/ends
  var profile := pow(sin(PI*t),.64)
  if ribbed:
   # Broad shoulders sweep back around the petiole, creating a heart-shaped base.
   profile = pow(sin(PI*pow(t,.58)),.88)*(1.0+.068*sin(t*57.0))
  var spread := width*(.025+.975*profile)*(1.16-.41*t)
  var pleat := sin(t*43.0)*width*.075 if ribbed else 0.0
  var cross_section := PackedVector3Array()
  for edge in range(segments+1):
   var side := 2.0*edge/segments-1.0
   var bend := pow(absf(side),1.55)
   var camber := (spread*.29+pleat)*bend if ribbed else spread*.15*bend
   var point := path[row]+across*spread*side-Vector3.UP*camber
   if ribbed:
    point += backward*spread*.62*bend*(1.0-smoothstep(.08,.49,t))
    point.y += (sin(t*13.0)+.42)*spread*.13*side
   cross_section.append(point)
  rows.append(cross_section)
 for row in ends:
  var v0 := float(row)/ends if veined else -1.0
  var v1 := float(row+1)/ends if veined else -1.0
  for edge in segments:
   var u0 := float(edge)/segments
   var u1 := float(edge+1)/segments
   Forms.leaf_triangle(surface,rows[row][edge],rows[row+1][edge],rows[row][edge+1],
    Vector2(u0,v0),Vector2(u0,v1),Vector2(u1,v0),tone)
   Forms.leaf_triangle(surface,rows[row+1][edge],rows[row+1][edge+1],rows[row][edge+1],
    Vector2(u0,v1),Vector2(u1,v1),Vector2(u1,v0),tone)

static func _outline_leaf(surface: SurfaceTool, outline: Array, foot: Vector3, tip: Vector3,
 width_axis: Vector3, camber: float, tint: Color) -> void:
 var center := foot.lerp(tip,.39)+Vector3.UP*camber
 for edge in outline.size():
  var a: Vector2 = outline[edge]
  var b: Vector2 = outline[(edge+1)%outline.size()]
  var p := foot.lerp(tip,a.y)+width_axis*a.x-Vector3.UP*camber*.32*absf(a.x)
  var q := foot.lerp(tip,b.y)+width_axis*b.x-Vector3.UP*camber*.32*absf(b.x)
  Forms.leaf_triangle(surface,p,q,center,Vector2(clampf(.5+a.x*.45,0,1),a.y),
   Vector2(clampf(.5+b.x*.45,0,1),b.y),Vector2(.5,.39),tint)

static func _fern_arc(direction: Vector3, unit: float, reach: float, lift: float, upright: bool) -> Vector3:
 return direction*pow(unit,1.24)*reach+Vector3.UP*(.015+lift*sin(unit*(1.76 if upright else 2.14)))

static func _fern(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.031,.165,6,17+variant,SOIL_TONE)
 var stems := 5+variant
 for stem in stems:
  var direction := _radial(float(stem)*TAU/stems+rng.randf_range(-.34,.32))
  var across := Vector3(-direction.z,0,direction.x)
  var upright := variant==2 and stem<3
  var length := rng.randf_range(.37,.64)*(.69 if upright else 1.0)
  var rise := rng.randf_range(.23,.43)*(1.37 if upright else 1.0)
  var axis := PackedVector3Array()
  var radii := PackedFloat32Array()
  for row in 11:
   var t := row/10.0
   axis.append(_fern_arc(direction,t,length,rise,upright))
   radii.append(lerpf(.0055,.0012,t))
  Forms.tube(surface,axis,radii,Color("#596942"),4)
  var pinnae := rng.randi_range(22,27)+variant
  var frond_tone := Color("#345c2b").lerp(Color("#587339"),rng.randf_range(.08,.63))
  for leaf in pinnae:
   var t := lerpf(.18,.985,(leaf+rng.randf_range(-.29,.29))/pinnae)
   var side := float((leaf%2)*2-1)
   var base := _fern_arc(direction,t,length,rise,upright)
   var forward := _fern_arc(direction,minf(t+.035,1.0),length,rise,upright)-base
   forward = forward.normalized()
   var fertile := upright and t>.69
   var size := (.048+.030*sin(t*PI))*lerpf(1.0,.30,smoothstep(.54,1.0,t))
   size *= rng.randf_range(.85,1.14)
   var tip := base+(across*side+forward*.32-Vector3.UP*rng.randf_range(.08,.29))*size
   var tint := frond_tone.lightened(.13*t).darkened(rng.randf_range(0,.13))
   var width := size*(.16 if fertile else .23)
   _outline_leaf(surface,FERN_PINNA,base,tip,forward*width,width*.37,tint)

static func _blueberry(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.049,.212,7,19+variant,SOIL_TONE)
 for stem in 5+variant:
  var outward := _radial(stem*2.4+rng.randf_range(-.24,.24))
  var side := Vector3(-outward.z,0,outward.x)
  var vigor := .82+variant*.13
  var top := (outward*rng.randf_range(.14,.29)+Vector3.UP*rng.randf_range(.22,.47))*vigor
  var bend := top*.56+outward*.075
  Forms.tube(surface,[Vector3.DOWN*.026,bend,top],[.0062,.0041,.0014],Color("#675340"),5)
  _blueberry_leaves(surface,rng,bend,top,outward,8+variant)
  for branch in 1+(stem+variant)%2:
   var heading := (outward+side*float(branch*2-1)*.88).normalized()
   var fork := bend.lerp(top,.23+branch*.29)
   var twig := fork+heading*rng.randf_range(.037,.092)+Vector3.UP*rng.randf_range(.04,.091)
   var elbow := fork.lerp(twig,.54)+heading*.008
   Forms.tube(surface,[fork,elbow,twig],[.0029,.0020,.0009],Color("#725b43"),5)
   _blueberry_leaves(surface,rng,elbow,twig,heading,4)
  if variant==0 or (stem+variant)%3==0:
   continue
  for fruit in (3 if variant==1 else 5):
   var at := top*.86+side*float(fruit%2*2-1)*(.007+fruit*.005)-Vector3.UP*float(fruit)*.010
   var size := rng.randf_range(.0037,.0058)
   Forms.tube(surface,[top*.82,at],[.00125,.00065],Color("#6e7440"),4)
   var ripe := Color("#778aa1").lerp(Color("#314768"),rng.randf())
   var tint := Color("#8f8e4c") if variant==1 and fruit==2 else ripe
   Forms.cluster(surface,at,Vector3(size,size*.88,size),float(fruit),tint,7,4)
   Forms.cluster(surface,at-Vector3.UP*size*.76,Vector3(size*.43,size*.17,size*.43),float(fruit),tint.darkened(.46),5,2)

static func _blueberry_leaves(surface: SurfaceTool, rng: RandomNumberGenerator, foot: Vector3,
 tip: Vector3, outward: Vector3, count: int) -> void:
 var side := outward.cross(Vector3.UP)
 for row in count:
  var around := float(row)*2.40
  var joint := foot.lerp(tip,float(row)/count)
  var heading := (side*sin(around)+outward*cos(around)+Vector3.UP*.43).normalized()
  var length := rng.randf_range(.026,.049)
  var blade := joint+heading*.004
  var green := Color("#3d632c").lerp(Color("#728443"),rng.randf_range(.04,.70))
  Forms.tube(surface,[joint,blade],[.00135,.0009],Color("#777142"),4)
  _outline_leaf(surface,BLUEBERRY_LEAF,blade,blade+heading*length,
   heading.cross(Vector3.UP).normalized()*length*.26,length*.095,green)

static func _cabbage(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.005,.044,.204,7,23+variant,SOIL_TONE)
 for stem in 4+variant*2:
  var direction := _radial(stem*2.4+rng.randf_range(-.26,.24))
  var across := Vector3(-direction.z,0,direction.x)
  var inner := (stem%3)==0
  var height := rng.randf_range(.26,.43)*(1.2 if inner else .81)
  var reach := rng.randf_range(.28,.47)*(.75 if inner else 1.13)
  var start := direction*.083+Vector3.UP*height*.48
  var tip := start+Vector3.UP*height*.42+direction*reach
  Forms.tube(surface,[Vector3.DOWN*.022,start*.54,start,start.lerp(tip,.28)],
   [.014,.011,.008,.003],Color("#536a40"),6)
  var strip := PackedVector3Array()
  var tip_drop := rng.randf_range(.02,.13) if not inner else 0.0
  for row in 15:
   var t := row/14.0
   var bend := sin(t*PI)*.145-tip_drop*t*t
   strip.append(start.lerp(tip,t)+Vector3.UP*bend+across*.042*sin(PI*t)*float(stem%2*2-1))
  var color := Color("#416533").lerp(Color("#7b9854"),rng.randf_range(.0,.68) if inner else rng.randf_range(.0,.28))
  _ribbon(surface,strip,rng.randf_range(.105,.166)*(.85 if inner else 1.0),across,color,true)

static func _sedge(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.cluster(surface,Vector3(0,.013,0),Vector3(.14,.063,.125),.19,SOIL_TONE,8,4)
 Forms.plant_roots(surface,Vector3(0,.018,0),.063,.217,10,27,Color(.25,.19,.108))
 for blade in 27:
  var direction := _radial(blade*2.4+.12)
  var height := rng.randf_range(.145,.37)
  var length := rng.randf_range(.11,.39)
  _blade(surface,direction,Vector3.ZERO,height,length,.016,Color(.29,.40,.107).darkened(rng.randf_range(0,.23)),true)

static func _dry_sedge(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 for blade in 9:
  var direction := _radial(blade*2.4)
  var height := rng.randf_range(.12,.22)
  var reach := rng.randf_range(.088,.26)
  var base := direction*.023-Vector3.UP*.01
  var tone := Color(.32,.41,.16).darkened(rng.randf_range(.0,.17))
  _blade(surface,direction,base,height,reach,.009,tone,true)

static func _cattail(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.015,.044,.231,7,31,Color(.29,.22,.14))
 for index in 3:
  var direction := _radial(index*2.4)
  var root := direction*.105-Vector3.UP*.03
  var tip := root+Vector3.UP*rng.randf_range(.90,1.38)+direction*.085
  Forms.tube(surface,[root,root.lerp(tip,.58),tip+Vector3.UP*.17],[.011,.008,.003],Color("#687249"),6)
  var head := rng.randf_range(.76,1.14)
  Forms.tube(surface,[tip-Vector3.UP*.18*head,tip-Vector3.UP*.15*head,tip-Vector3.UP*.085*head,
   tip+Vector3.UP*.045*head,tip+Vector3.UP*.105*head,tip+Vector3.UP*.13*head],
   [.007,.021,.025,.024,.019,.006],Color("#603c24").lerp(Color("#8b5933"),rng.randf()),10,.94,.047)
  for blade in 5:
   var leaf_tip := direction.rotated(Vector3.UP,blade*1.45+rng.randf_range(-.32,.32))
   var outer := blade>=3
   var tone := Color("#7a7742") if blade==4 else Color("#4c713c").darkened(rng.randf_range(0,.17))
   _blade(surface,leaf_tip,root,rng.randf_range(.33,.66) if outer else rng.randf_range(.66,1.03),
    rng.randf_range(.18,.46),rng.randf_range(.014,.028),tone,outer)

static func _iris(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.008,.039,.165,7,43,SOIL_TONE)
 for blade in 9:
  var angle := float(blade%2)*PI+(blade/2)*.18
  var direction := _radial(angle)
  _blade(surface,direction,Vector3.ZERO,rng.randf_range(.23,.57),rng.randf_range(.12,.28),.032,Color(.22,.37,.19),false)
 for stem in 2:
  var tip := Vector3(.13*stem,.52+stem*.17,.065*stem)
  Forms.tube(surface,[Vector3.ZERO,tip*.55,tip],[.012,.009,.006],Color(.21,.34,.15),5)
  for petal in 3:
   var direction := _radial(petal*TAU/3+.38*stem)
   var across := Vector3(-direction.z,0,direction.x)
   _ribbon(surface,[tip,tip+direction*.047+Vector3.UP*.020,tip+direction*.088+Vector3.UP*.002,tip+direction*.115-Vector3.UP*.036],
    .027,across,Color(.295,.24,.61),false,false)
   Forms.leaflet(surface,tip+direction*.018,tip+direction*.057+Vector3.UP*.006,across,.010,.005,Color(.75,.69,.28))
   Forms.leaflet(surface,tip,tip+direction.rotated(Vector3.UP,1.05)*.039+Vector3.UP*.068,across,.024,.005,Color(.44,.40,.76))

static func _blade(surface: SurfaceTool, direction: Vector3, base: Vector3, height: float, length: float,
                   width: float, tone: Color, droop: bool) -> void:
 var path := PackedVector3Array()
 for row in 6:
  var t := row/5.0
  var rise := sin(t*(2.43 if droop else 1.68))*height
  path.append(base+direction*pow(t,1.9)*length+Vector3.UP*rise)
 _ribbon(surface,path,width,Vector3(-direction.z,0,direction.x),tone)

static func _mayapple(surface: SurfaceTool, rng: RandomNumberGenerator, variant: int) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.004,.023,.143,5,36+variant,SOIL_TONE)
 var green := Color("#597044")
 var lean := _radial(rng.randf_range(0,TAU))
 var fork := lean*.045+Vector3.UP*rng.randf_range(.23,.29)
 Forms.tube(surface,[Vector3.DOWN*.016,fork*.51,fork],[.010,.008,.006],green,6)
 for leaf in (1 if variant==0 else 2):
  var side := lean.rotated(Vector3.UP,leaf*2.80)
  var span := rng.randf_range(.16,.184)
  var reach := .027 if variant==0 else span*.91
  var crown := fork+side*reach+Vector3.UP*rng.randf_range(.075,.128)
  Forms.tube(surface,[fork,fork.lerp(crown,.54),crown],[.006,.005,.003],green,5)
  _mayapple_blade(surface,crown,span,7+leaf*2,rng.randf_range(0,TAU))
 if variant==0:
  return
 var hanging := fork+lean.cross(Vector3.UP)*.027-Vector3.UP*.068
 Forms.tube(surface,[fork,fork+Vector3.DOWN*.027,hanging],[.004,.004,.0027],green,5)
 if variant==2:
  Forms.cluster(surface,hanging-Vector3.UP*.014,Vector3(.014,.021,.014),.44,Color("#c0bd61"),10,6)
  return
 for petal in 7:
  var outward := _radial(petal*TAU/7)
  var rim := hanging+outward*.027-Vector3.UP*.022
  _ribbon(surface,[hanging,hanging.lerp(rim,.6)+Vector3.UP*.006,rim],.011,
   outward.cross(Vector3.UP),Color("#eae4cd"),false,false)
 Forms.cluster(surface,hanging-Vector3.UP*.016,Vector3(.009,.008,.009),.41,Color("#d2aa4f"),7,4)

static func _mayapple_blade(surface: SurfaceTool, crown: Vector3, span: float, lobes: int, phase: float) -> void:
 for lobe in lobes:
  var rim := PackedVector3Array()
  var rib := PackedVector3Array()
  var edges := 6
  for edge in range(edges+1):
   var along := float(edge)/edges
   var angle := phase+(lobe+along-.5)*TAU/lobes
   var petal := sin(PI*along)
   var irregularity := 1.0+.09*sin(angle*3.0)+.023*cos(edge*PI)
   var reach := span*(.58+.42*pow(petal,.75))*irregularity
   var point := crown+_radial(angle)*reach-Vector3.UP*span*(.13+.10*petal)
   rim.append(point)
   rib.append(crown.lerp(point,.48)+Vector3.UP*span*(.10+.032*petal))
  var green := Color("#42672d").lightened(.08*sin(lobe*1.8+phase))
  for edge in edges:
   var a := float(edge)/edges
   var b := float(edge+1)/edges
   Forms.leaf_triangle(surface,crown,rib[edge],rib[edge+1],Vector2(.5,0),
    Vector2(a,.48),Vector2(b,.48),green)
   Forms.leaf_triangle(surface,rib[edge],rim[edge],rim[edge+1],
    Vector2(a,.48),Vector2(a,1),Vector2(b,1),green)
   Forms.leaf_triangle(surface,rib[edge],rim[edge+1],rib[edge+1],
    Vector2(a,.48),Vector2(b,1),Vector2(b,.48),green)

static func _marigold(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.024,.112,6,47,SOIL_TONE)
 for index in 6:
  var heading := _radial(index*2.4)
  var fork := heading*.090+Vector3.UP*.12
  var leaf := fork+heading*.12+Vector3.UP*.070
  var flower := fork+heading*.065+Vector3.UP*rng.randf_range(.12,.25)
  Forms.tube(surface,[Vector3.DOWN*.012,fork,flower],[.012,.008,.0035],Color("#547137"),5)
  _heart_leaf(surface,leaf,heading,.075,Color("#366b2b"))
  if index<4:
   _bloom(surface,flower,.043,Color("#edbd28"),5)

static func _flower_spikes(surface: SurfaceTool, rng: RandomNumberGenerator, species: StringName) -> void:
 var pickerel := species==PICKEREL
 var green := Color("#42682b") if pickerel else Color("#354d29")
 var flower := Color("#9878da") if pickerel else Color("#dc282b")
 Forms.plant_roots(surface,Vector3.DOWN*.008,.029,.17,6,83,SOIL_TONE)
 for stem in 3:
  var heading := _radial(stem*2.4)
  var across := heading.cross(Vector3.UP)
  var base := heading*.064
  var top := heading*.14+Vector3.UP*rng.randf_range(.63,.84)
  Forms.tube(surface,[base-Vector3.UP*.035,base.lerp(top,.47),top],[.014,.010,.004],green,6)
  for leaf in (3 if pickerel else 6):
   var side := heading.rotated(Vector3.UP,PI*.88*leaf)
   var joint := base.lerp(top,.13+.082*leaf)
   var tip := joint+side*.18+Vector3.UP*(.16 if pickerel else .063)
   if pickerel:
    Forms.tube(surface,[joint,joint.lerp(tip,.48),tip],[.008,.005,.004],green,5)
    _heart_leaf(surface,tip,side,.119,green)
   else:
    Forms.leaflet(surface,joint,tip,across,.033,.013,green)
  for tier in (7 if pickerel else 5):
   var level := top-Vector3.UP*(.022+tier*.028)
   for petal in (4 if pickerel else 3):
    var facing := _radial(petal*TAU/(4 if pickerel else 3)+tier*1.17)
    var blossom := level+facing*(.018+.003*tier)
    if pickerel:
     var tint := flower.lightened(.025*tier)
     for petal_index in 3:
      var direction := facing.rotated(Vector3.UP,petal_index*2.094)
      var petal_tip := blossom+direction*.015+Vector3.UP*.004
      var edge := direction.cross(Vector3.UP)*.009
      Forms.triangle(surface,blossom,petal_tip-edge,petal_tip+edge,tint)
    else:
     Forms.tube(surface,[level,blossom,blossom+facing*.027+Vector3.UP*.013],
      [.007,.008,.005],flower,5)
     var lip := blossom+facing*.028
     Forms.leaflet(surface,blossom,lip+facing*.014-Vector3.UP*.018,facing.cross(Vector3.UP),.019,.005,flower.lightened(.07))

static func _spatterdock(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 var root := Vector3.DOWN*SPATTERDOCK_STEM_DEPTH
 for leaf in 4:
  var heading := _radial(leaf*2.4)
  var tip := heading*rng.randf_range(.14,.32)+Vector3.UP*rng.randf_range(.015,.070)
  Forms.tube(surface,[root,root.lerp(tip,.65)+heading*.08,tip],[.014,.010,.006],Color("#627143"),5)
  _heart_leaf(surface,tip,heading,rng.randf_range(.16,.21),Color("#537b2d"))
 var top := Vector3(-.072,.126,-.036)
 Forms.tube(surface,[root,Vector3(0,-.22,0),top],[.014,.012,.008],Color("#657a32"),6)
 for petal in 6:
  var heading := _radial(petal*TAU/6)
  var outside := top+heading*.038+Vector3.UP*.024
  _ribbon(surface,[top-Vector3.UP*.018,outside,outside+Vector3.UP*.025],
   .021,heading.cross(Vector3.UP),Color("#ebb52b"),false,false)
 Forms.cluster(surface,top+Vector3.UP*.037,Vector3(.024,.014,.024),.3,Color("#a9861c"),8,4)

static func _wild_celery(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.018,.166,7,113,SOIL_TONE)
 for leaf in 9:
  var heading := _radial(leaf*2.4)
  var across := heading.cross(Vector3.UP)
  var path := PackedVector3Array()
  var height := rng.randf_range(.22,.56)
  for row in 11:
   var t := row/10.0
   path.append(heading*(.024+.20*t*t)+Vector3.UP*(height*sin(t*1.96))+across*.049*sin(t*4.6)*t)
  _ribbon(surface,path,rng.randf_range(.013,.027),across,Color("#48753d").lightened(.020*leaf))

static func _arrowhead(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 var stalk := Color("#6a8541")
 var blade := Color("#547a35")
 Forms.plant_roots(surface,Vector3.ZERO,.023,.16,7,145,SOIL_TONE)
 for leaf in 6:
  var heading := _radial(leaf*2.39996)
  var across := heading.cross(Vector3.UP)
  var length := rng.randf_range(.148,.241)
  var height := rng.randf_range(.31,.61)
  var petiole := heading*rng.randf_range(.098,.193)+Vector3.UP*height
  var axis := (heading*.86+Vector3.UP*.45)*length
  var ridge := length*.079
  var foot := petiole-axis*.39-Vector3.UP*ridge
  Forms.tube(surface,[heading*.017,petiole*.48+Vector3.UP*.05,petiole],[.008,.006,.0034],stalk,5)
  _outline_leaf(surface,ARROWHEAD_LEAF,foot,foot+axis,across*length*.70,ridge,blade.lightened(.026*leaf))
 var inflorescence := Vector3(.053,.82,-.026)
 Forms.tube(surface,[Vector3.ZERO,inflorescence*.56,inflorescence],[.009,.005,.0025],stalk,6)
 for tier in 3:
  var ring := inflorescence-Vector3.UP*tier*.059
  for index in 3:
   var facing := _radial((index+tier*.17)*TAU/3)
   var flower := ring+facing*(.035+tier*.008)+Vector3.UP*.012
   Forms.tube(surface,[ring,flower],[.0026,.0018],stalk,5)
   _arrowhead_bloom(surface,flower,index*.78,.021+tier*.0016)

static func _arrowhead_bloom(surface: SurfaceTool, flower: Vector3, phase: float, size: float) -> void:
 for index in 3:
  var heading := _radial(phase+index*TAU/3)
  var petal := PackedVector3Array()
  for row in 6:
   var t := row/5.0
   petal.append(flower+heading*size*t+Vector3.UP*size*(.32*t*t-.11*sin(PI*t)))
  _ribbon(surface,petal,size*.49,heading.cross(Vector3.UP),Color("#f8f0dd"),false,false)
 Forms.cluster(surface,flower+Vector3.UP*size*.12,Vector3(size*.24,size*.12,size*.24),
  phase,Color("#d8a83a"),6,3)

static func _duckweed(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 # Many small groups leave water visible between the fronds.
 for cluster in 76:
  var angle := cluster*2.39996+rng.randf_range(-.26,.26)
  var radius := DUCKWEED_PATCH_RADIUS*rng.randf_range(.72,.92)*pow(float(cluster)/76,.73)
  var center := _radial(angle)*radius+Vector3.UP*DUCKWEED_FROND_HEIGHT
  center.z *= .75+.16*sin(angle*3.0)
  var count := rng.randi_range(2,3)
  for frond in count:
   var heading := _radial(angle+frond*TAU/count)
   var across := heading.cross(Vector3.UP)
   var length := rng.randf_range(.0023,.0038)
   var foot := center+heading*length*.82
   var tint := Color("#527835").lerp(Color("#839a4d"),rng.randf_range(0,1))
   var crown := foot+Vector3.UP*.0007
   for edge in 7:
    var a := float(edge)*TAU/7
    var b := float(edge+1)*TAU/7
    var p := foot+heading*cos(a)*length+across*sin(a)*length*.64
    var q := foot+heading*cos(b)*length+across*sin(b)*length*.64
    Forms.triangle(surface,crown,p,q,tint)
   var root := foot+heading*length*.57-Vector3.UP*rng.randf_range(.024,.036)
   Forms.triangle(surface,foot-across*.00022,foot+across*.00022,root,Color("#a39b65"))

static func _heart_leaf(surface: SurfaceTool, base: Vector3, heading: Vector3, size: float, tone: Color) -> void:
 var across := heading.cross(Vector3.UP)
 var border := PackedVector3Array()
 for edge in 16:
  var angle := edge*TAU/16
  var forward := cos(angle)
  var contour := .72+.23*forward
  var tip := (forward*1.10+.33)*size
  var notch := .30*smoothstep(.8,1.0,-forward)*absf(cos(angle))*size
  border.append(base+heading*(tip+notch)+across*(sin(angle)*contour*size)+Vector3.UP*(.013*forward))
 for edge in border.size():
  var tint := tone.lightened(.07*sin(edge*1.46))
  var first := border[edge]-base
  var second := border[(edge+1)%border.size()]-base
  var first_uv := Vector2(.5+first.dot(across)/(2.1*size),clampf((first.dot(heading)/size+.45)/1.94,0,1))
  var second_uv := Vector2(.5+second.dot(across)/(2.1*size),clampf((second.dot(heading)/size+.45)/1.94,0,1))
  Forms.leaf_triangle(surface,base+Vector3.UP*.014,base+first,base+second,Vector2(.5,.23),first_uv,second_uv,tint)

static func _bloom(surface: SurfaceTool, center: Vector3, size: float, tint: Color, petals: int) -> void:
 for petal in petals:
  var heading := _radial(petal*TAU/petals)
  var tip := center+heading*size+Vector3.UP*size*.19
  _ribbon(surface,[center,center.lerp(tip,.50),tip],size*.37,
   heading.cross(Vector3.UP),tint.lightened(.045*sin(petal*2.7)),false,false)
 Forms.cluster(surface,center+Vector3.UP*size*.11,Vector3(size*.29,size*.15,size*.29),
  .4,Color("#d99625"),6,3)
