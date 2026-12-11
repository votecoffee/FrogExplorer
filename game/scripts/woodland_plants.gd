extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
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
const SPECIES := [FERN,BLUEBERRY,CABBAGE,SEDGE,CATTAIL,IRIS,DRY_SEDGE,MAYAPPLE,MARIGOLD,CARDINAL]
const AQUATIC_SPECIES := [PICKEREL,SPATTERDOCK,CELERY]
const SPATTERDOCK_STEM_DEPTH := .92
const SOIL_TONE := Color(.165,.115,.073)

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

static func distant_material() -> StandardMaterial3D:
 var leaves := StandardMaterial3D.new()
 leaves.vertex_color_use_as_albedo = true
 leaves.cull_mode = BaseMaterial3D.CULL_DISABLED
 leaves.roughness = .91
 return leaves

static func crown_texture() -> ImageTexture:
 # A repeating grayscale pattern of overlapping leaves. The canopy meshes supply tint.
 const SIZE := 192
 var image := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGBA8)
 image.fill(Color(0,0,0,0))
 var rng := RandomNumberGenerator.new()
 rng.seed = 29721
 for index in 424:
  var center := Vector2i(rng.randi_range(0,SIZE-1),rng.randi_range(0,SIZE-1))
  var length := rng.randf_range(5.2,10.3)
  var width := length*rng.randf_range(.39,.65)
  var direction := Vector2.from_angle(rng.randf_range(0,TAU))
  var across := direction.orthogonal()
  var tone := rng.randf_range(.53,.99)
  var extent := ceili(length)+1
  for y in range(-extent,extent+1):
   for x in range(-extent,extent+1):
    var pixel := Vector2(x,y)+Vector2(.5,.5)
    var along := pixel.dot(direction)/length
    var across_leaf := pixel.dot(across)/width
    var edge := absf(across_leaf)+along*along+.040*sin(along*31.0+3*across_leaf)
    if edge>=1.0:
     continue
    var margin := 1.0-smoothstep(.80,1.0,edge)
    var vein := (1.0-smoothstep(.015,.13,absf(across_leaf)))*.13
    var branching := (1.0-smoothstep(.035,.16,absf(fposmod(along*4.8-absf(across_leaf)*1.1,1.0)-.5)))*.066
    var shade := clampf(tone*(.86+.19*across_leaf)+vein+branching,0.0,1.0)
    var at := Vector2i(posmod(center.x+x,SIZE),posmod(center.y+y,SIZE))
    var previous := image.get_pixelv(at)
    image.set_pixelv(at,previous.blend(Color(shade,shade,shade,margin)))
 image.generate_mipmaps()
 return ImageTexture.create_from_image(image)

static func mesh_for(species: StringName, leaves: Material) -> ArrayMesh:
 var surface := Forms.start()
 var rng := RandomNumberGenerator.new()
 rng.seed = 202067+(SPECIES+AQUATIC_SPECIES).find(species)*137
 match species:
  FERN: _fern(surface,rng)
  BLUEBERRY: _blueberry(surface,rng)
  CABBAGE: _cabbage(surface,rng)
  SEDGE: _sedge(surface,rng)
  CATTAIL: _cattail(surface,rng)
  IRIS: _iris(surface,rng)
  DRY_SEDGE: _dry_sedge(surface,rng)
  MAYAPPLE: _mayapple(surface,rng)
  MARIGOLD: _marigold(surface,rng)
  CARDINAL,PICKEREL: _flower_spikes(surface,rng,species)
  SPATTERDOCK: _spatterdock(surface,rng)
  CELERY: _wild_celery(surface,rng)
 var mesh := Forms.finish(surface)
 mesh.surface_set_material(0,leaves)
 return mesh

static func _radial(angle: float) -> Vector3:
 return Vector3(cos(angle),0,sin(angle))

static func _ribbon(surface: SurfaceTool, path: PackedVector3Array, width: float,
                    across: Vector3, tone: Color, ribbed: bool = false, veined: bool = true) -> void:
 var rows: Array[PackedVector3Array] = []
 var segments := 4 if ribbed else 2
 var ends := path.size()-1
 for row in path.size():
  var t := float(row)/ends
  var lobes := 1.0+.068*sin(t*57.0) if ribbed else 1.0
  var spread := width*(.05+.95*pow(sin(PI*t),.64))*(1.16-.41*t)*lobes
  var pleat := sin(t*42.0)*width*.052 if ribbed else 0.0
  var cross_section := PackedVector3Array()
  for edge in range(segments+1):
   var side := 2.0*edge/segments-1.0
   var bend := pow(absf(side),1.55)
   var camber := (spread*.32+pleat)*bend if ribbed else spread*.15*bend
   cross_section.append(path[row]+across*spread*side-Vector3.UP*camber)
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

static func _fern(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.031,.165,6,17,SOIL_TONE)
 for stem in 8:
  var direction := _radial(stem*2.4+rng.randf_range(-.12,.12))
  var across := Vector3(-direction.z,0,direction.x)
  var length := rng.randf_range(.40,.75)
  var rise := rng.randf_range(.22,.48)
  var axis := PackedVector3Array()
  var radii := PackedFloat32Array()
  for row in 13:
   var t := row/12.0
   axis.append(direction*pow(t,1.19)*length+Vector3.UP*(sin(t*2.10)*rise+.015))
   radii.append(lerpf(.009,.0014,t))
  Forms.tube(surface,axis,radii,Color(.32,.35,.13),4)
  for row in range(2,12):
   var size := (.064+.021*sin(row*.47))*lerpf(1.0,.33,smoothstep(5,12,row))
   for side in [-1,1]:
    var base: Vector3 = axis[row]+direction*side*.007
    var tip: Vector3 = base+across*side*size+direction*size*.45-Vector3.UP*size*.16
    var tone := Color(.122,.306,.080).lerp(Color(.19,.39,.10),rng.randf())
    Forms.leaflet(surface,base,tip,direction,size*.235,.008,tone)
    if row<9:
     var auricle: Vector3 = base+across*side*size*.29-direction*size*.28
     Forms.leaflet(surface,base,auricle,across,.010,.003,tone)

static func _blueberry(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.plant_roots(surface,Vector3.ZERO,.049,.212,7,19,SOIL_TONE)
 for stem in 7:
  var outward := _radial(stem*2.4)
  var side := Vector3(-outward.z,0,outward.x)
  var top := outward*rng.randf_range(.13,.34)+Vector3.UP*rng.randf_range(.34,.68)
  var bend := top*.56+outward*.075
  Forms.tube(surface,[Vector3.DOWN*.035,bend,top],[.015,.009,.0026],Color(.28,.20,.13),5)
  for row in 8:
   var zig := float(row%2*2-1)
   var base := bend.lerp(top,float(row)/8.0)
   var direction := (side*zig+outward*.42+Vector3.UP*.36).normalized()
   Forms.leaflet(surface,base,base+direction*rng.randf_range(.060,.105),outward,.026,.005,Color(.26,.37,.13))
  for fruit in 4:
   var point := top*.91+side*float(fruit%2*2-1)*(.016+fruit*.009)-Vector3.UP*fruit*.023
   Forms.cluster(surface,point,Vector3(.016,.014,.016),float(fruit),Color(.20,.27,.43),6,3)

static func _cabbage(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.005,.044,.204,7,23,SOIL_TONE)
 for stem in 6:
  var direction := _radial(stem*2.4)
  var across := Vector3(-direction.z,0,direction.x)
  var height := rng.randf_range(.25,.43)
  var reach := rng.randf_range(.27,.43)
  var start := direction*.055+Vector3.UP*height*.46
  var tip := start+Vector3.UP*height*.45+direction*reach
  Forms.tube(surface,[Vector3.DOWN*.022,start,start.lerp(tip,.36)],[.017,.012,.004],Color(.23,.35,.096),5)
  var strip := PackedVector3Array()
  for row in 15:
   var t := row/14.0
   strip.append(start.lerp(tip,t)+Vector3.UP*sin(t*PI)*.14+across*.031*sin(PI*t)*float(stem%2*2-1))
  _ribbon(surface,strip,.145,across,Color(.19,.37,.092),true)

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
  Forms.tube(surface,[root,root.lerp(tip,.58),tip],[.018,.012,.006],Color(.35,.40,.12),5)
  Forms.tube(surface,[tip-Vector3.UP*.18,tip-Vector3.UP*.153,tip+Vector3.UP*.11,tip+Vector3.UP*.133],
   [.014,.032,.026,.008],Color(.30,.145,.057),8)
  for blade in 4:
   var leaf_tip := direction.rotated(Vector3.UP,blade*1.45)
   _blade(surface,leaf_tip,root,rng.randf_range(.31,.91),rng.randf_range(.13,.42),.030,Color(.26,.40,.13),false)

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

static func _mayapple(surface: SurfaceTool, rng: RandomNumberGenerator) -> void:
 Forms.plant_roots(surface,Vector3.DOWN*.004,.024,.139,5,36,SOIL_TONE)
 for index in 3:
  var heading := _radial(index*2.4)
  var fork := heading*.10+Vector3.UP*.22
  var crown := heading*.22+Vector3.UP*rng.randf_range(.31,.46)
  Forms.tube(surface,[heading*.074, fork, crown],[.012,.009,.005],Color("#5b7042"),5)
  var blade := PackedVector3Array()
  for edge in 49:
   var angle := edge*TAU/49
   var lobes := (.74+.26*cos(angle*7))*(.180+.023*sin(angle+index))
   var serration := 1.0+.027*sin(edge*2.4)
   blade.append(crown+_radial(angle)*lobes*serration+Vector3.UP*(.024+.018*cos(angle*7)-.011*sin(angle*3.0)))
  for edge in blade.size():
   var vein := crown.lerp(blade[edge],.56)+Vector3.UP*(.019+.008*cos(edge*TAU/7))
   var next := blade[(edge+1)%blade.size()]
   var green := Color("#3c671f").lightened(.058*cos(edge*TAU/7)+.019*sin(edge*2.4))
   Forms.triangle(surface,crown,vein,next,green.lightened(.09))
   Forms.triangle(surface,vein,blade[edge],next,green)
  if index==0:
   _bloom(surface,fork+heading*.070+Vector3.UP*.072,.052,Color("#e2ddc1"),7)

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
