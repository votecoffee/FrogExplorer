extends RefCounted
## Contact phases use the original mesh joints and are shared by NPCs and players.
const Sounds := preload("res://scripts/woodland_insect_sounds.gd")
const MantisMesh := preload("res://scripts/woodland_mantis_mesh.gd")
const OrbSpiderMesh := preload("res://scripts/woodland_orb_spider_mesh.gd")
const CicadaMesh := preload("res://scripts/woodland_cicada_mesh.gd")

# Joints run from the first leg pair to the rear, in the positive-X half of
# the model. Each row is the hip, knee, toe, and radius of the fitted limb.
const FITS := {
 "cicada":{"kind":CicadaMesh.KIND,"gait":Vector4(.167,.093,.69,.028),"legs":CicadaMesh.LEGS},
 "garden-orb-weaver-spider":{"kind":OrbSpiderMesh.KIND,"gait":Vector4(.166,.102,.72,.023),"legs":OrbSpiderMesh.LEGS},
 "green-praying-mantis":{"kind":10,"gait":MantisMesh.GAIT,"legs":MantisMesh.LEGS},
 "acorn-weevil": {
  "kind":8, "gait":Vector4(.150,.087,.68,.024),
  "legs":[
   [Vector3(.231,-.064,.122),Vector3(.470,-.032,.154),Vector3(.544,-.479,.610),.100],
   [Vector3(.277,-.064,-.087),Vector3(.524,-.033,-.054),Vector3(.937,-.480,.099),.095],
   [Vector3(.277,-.062,-.303),Vector3(.510,-.037,-.344),Vector3(.755,-.478,-.862),.111],
  ],
 },
 "aphid": {
  "kind":9, "gait":Vector4(.133,.091,.73,.042), "level":-.67, "sole":-.468,
  "legs":[
   [Vector3(.207,-.170,.199),Vector3(.403,-.315,.336),Vector3(.498,-.477,.508),.085],
   [Vector3(.244,-.103,.090),Vector3(.470,-.161,.118),Vector3(.683,-.132,.177),.080],
   [Vector3(.262,-.118,-.317),Vector3(.430,-.133,-.352),Vector3(.671,-.031,-.608),.092],
  ],
 },
 "black-garden-ant": {
  "kind":1, "gait":Vector4(.18,.105,.62,.018),
  "legs":[
   [Vector3(.075,-.065,.065),Vector3(.155,.115,.235),Vector3(.400,-.35,.590),.080],
   [Vector3(.085,-.060,-.050),Vector3(.320,.104,-.070),Vector3(.660,-.350,-.114),.090],
   [Vector3(.080,-.010,-.220),Vector3(.275,.140,-.385),Vector3(.464,-.370,-.913),.100],
  ],
 },
 "red-ladybug": {
  "kind":2, "gait":Vector4(.14,.085,.70,.025),
  "legs":[
   [Vector3(.225,-.235,.354),Vector3(.423,-.220,.475),Vector3(.564,-.523,.603),.125],
   [Vector3(.311,-.240,.102),Vector3(.594,-.232,.117),Vector3(.823,-.522,.129),.131],
   [Vector3(.293,-.253,-.437),Vector3(.552,-.253,-.518),Vector3(.698,-.524,-.584),.115],
  ],
 },
 "jewel-beetle": {
  "kind":3, "gait":Vector4(.17,.084,.72,.035),
  "legs":[
   [Vector3(.170,-.090,.384),Vector3(.322,-.059,.437),Vector3(.449,-.340,.873),.105],
   [Vector3(.210,-.089,.098),Vector3(.406,-.056,.102),Vector3(.795,-.344,.098),.109],
   [Vector3(.165,-.085,-.307),Vector3(.412,-.061,-.405),Vector3(.538,-.341,-.906),.111],
  ],
 },
 "wolf-spider": {
  "kind":4, "gait":Vector4(.23,.135,.67,.07),
  "legs":[
   [Vector3(.166,-.079,.299),Vector3(.424,.133,.507),Vector3(.639,-.355,.881),.117],
   [Vector3(.203,-.078,.157),Vector3(.608,.143,.218),Vector3(.920,-.358,.323),.126],
   [Vector3(.208,-.078,-.052),Vector3(.571,.163,-.163),Vector3(.888,-.358,-.333),.128],
   [Vector3(.166,-.088,-.160),Vector3(.439,.191,-.412),Vector3(.517,-.358,-.902),.124],
  ],
 },
 "green-grasshopper": {
  "kind":5, "gait":Vector4(.17,.095,.66,.022), "spring":Vector3(-.25,1.05,.15),
  "legs":[
   [Vector3(.125,-.105,.434),Vector3(.399,-.166,.653),Vector3(.527,-.594,.855),.139],
   [Vector3(.169,-.221,.204),Vector3(.612,-.197,.013),Vector3(.779,-.595,-.060),.135],
   [Vector3(.213,-.145,-.045),Vector3(.559,.336,-.681),Vector3(.507,-.587,-.742),.165],
  ],
 },
 "green-katydid": {
  "kind":6, "gait":Vector4(.135,.072,.73,.031), "forward":-1., "spring":Vector3(-.10,.64,.095),
  "legs":[
   [Vector3(.086,.029,.156),Vector3(.219,.039,.500),Vector3(.218,.015,.834),.073],
   [Vector3(.106,-.118,.095),Vector3(.351,-.205,.341),Vector3(.480,-.910,.391),.128],
   [Vector3(.133,-.155,-.252),Vector3(.305,-.197,-.547),Vector3(.361,-.901,-.799),.133],
  ],
 },
 "house-cricket": {
  "kind":7, "gait":Vector4(.185,.110,.64,.025), "forward":-1., "spring":Vector3(-.15,.76,.084),
  "legs":[
   [Vector3(.169,-.406,.127),Vector3(.328,-.315,.365),Vector3(.475,-.904,.671),.141],
   [Vector3(.193,-.410,-.094),Vector3(.537,-.312,-.145),Vector3(.768,-.904,-.194),.149],
   [Vector3(.191,-.401,-.230),Vector3(.378,-.337,-.508),Vector3(.489,-.909,-.681),.155],
  ],
 },
}

var coat: ShaderMaterial
var fit: Dictionary
var source: String
var spring: Vector3
var stride_meters: float
var cycle := 0.
var contact := -1
var moving := 0.
var reach := PackedFloat32Array()
var lift := PackedFloat32Array()


static func fitted_mesh(mesh: Mesh, source: String) -> Mesh:
 if source==OrbSpiderMesh.SOURCE:return OrbSpiderMesh.fit(mesh)
 var arrays := mesh.surface_get_arrays(0)
 if source==CicadaMesh.SOURCE:CicadaMesh.upright(arrays)
 if source=="green-praying-mantis":MantisMesh.recover_walking_pair(arrays)
 var fit: Dictionary = FITS[source]
 var legs: Array = fit.legs
 var forward: float = fit.get("forward",1.)
 var mantis: bool = fit.kind==10
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
 var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
 var level := Basis(Vector3.RIGHT,float(fit.get("level",0.)))
 var planted_legs: Array[Quaternion] = []
 var level_pose := fit.has("sole")
 if level_pose:
  for joint: Array in legs:
   var axis: Vector3 = joint[2]-joint[0]
   var y := clampf(float(fit.sole)-joint[0].y,-axis.length()*.92,axis.length()*.92)
   var support := Vector2(axis.x,axis.z).normalized()*sqrt(axis.length_squared()-y*y)
   planted_legs.append(Quaternion(axis.normalized(),Vector3(support.x,y,support.y).normalized()))
 var trim := PackedByteArray()
 trim.resize(vertices.size())
 var skin := PackedFloat32Array()
 skin.resize(vertices.size()*4)
 for i in vertices.size():
  var original := level*vertices[i]
  if mantis and MantisMesh.floating_shard(original):continue
  var side := -1. if original.x<0. else 1.
  var point := Vector3(absf(original.x),original.y,original.z*forward)
  var best := 0.
  var leg_id := 0
  for leg in legs.size():
   var joint: Array = legs[leg]
   var thigh := _segment(point,joint[0],joint[1])
   var shin := _segment(point,joint[1],joint[2])
   var radius: float = joint[3]
   var distance := minf(thigh.y,shin.y)
   var leverage := .55*smoothstep(.15,1.,thigh.x) if thigh.y<=shin.y else .55+.45*smoothstep(0.,.86,shin.x)
   var weight := leverage*(1.-smoothstep(radius*.58,radius,distance))
   var distal := smoothstep(0.,.29,shin.x) if shin.y<thigh.y else 0.
   if mantis and leg==0:
    # Hold each segment rigid across its spines. Only the shoulder and
    # the short band around the hinge blend between segments.
    weight = smoothstep(.101,.174,point.x)*smoothstep(.097,.161,point.y)
    distal = smoothstep(.446,.548,point.z)
   if weight>best:
    best = weight
    leg_id = leg
    skin[4*i] = float(leg+4*int(original.x>0.))
    skin[4*i+1] = weight
    skin[4*i+2] = distal
  if level_pose:
   # The source aphid has raised toes and an extra spur beside each foreleg.
   trim[i] = int(point.x>.328 and point.y>-.285 and point.y<-.012 and point.z>.388 and point.z<.720)
   var rotation := Quaternion.IDENTITY.slerp(planted_legs[leg_id],smoothstep(.0,.78,best))
   var hip: Vector3 = legs[leg_id][0]
   var fixed := hip+rotation*(point-hip)
   vertices[i] = Vector3(fixed.x*side,fixed.y,fixed.z)
   normals[i] = _reflect_rotation(level*normals[i],side,rotation)
   if not tangents.is_empty():
    var offset := i*4
    var tangent := Vector3(tangents[offset],tangents[offset+1],tangents[offset+2])
    tangent = _reflect_rotation(level*tangent,side,rotation)
    tangents[offset] = tangent.x
    tangents[offset+1] = tangent.y
    tangents[offset+2] = tangent.z
 if level_pose:
  var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
  var cleaned := PackedInt32Array()
  for i in range(0,indices.size(),3):
   if trim[indices[i]]>0 or trim[indices[i+1]]>0 or trim[indices[i+2]]>0:continue
   cleaned.append_array(PackedInt32Array([indices[i],indices[i+1],indices[i+2]]))
  arrays[Mesh.ARRAY_INDEX] = cleaned
  arrays[Mesh.ARRAY_VERTEX] = vertices
  arrays[Mesh.ARRAY_NORMAL] = normals
  arrays[Mesh.ARRAY_TANGENT] = tangents
 arrays[Mesh.ARRAY_CUSTOM0] = skin
 var result := ArrayMesh.new()
 var format := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},format)
 result.surface_set_material(0,mesh.surface_get_material(0))
 return result


static func _reflect_rotation(direction: Vector3, side: float, rotation: Quaternion) -> Vector3:
 var result := rotation*Vector3(direction.x*side,direction.y,direction.z)
 result.x *= side
 return result


static func _segment(point: Vector3, start: Vector3, end: Vector3) -> Vector2:
 var line := end-start
 var fraction := clampf((point-start).dot(line)/line.length_squared(),0.,1.)
 return Vector2(fraction,point.distance_to(start+line*fraction))


func bind(visual: MeshInstance3D, model: String) -> void:
 coat = visual.material_override as ShaderMaterial
 source = model
 fit = FITS[source]
 spring = fit.get("spring",Vector3.ZERO)
 var gait: Vector4 = fit.gait
 stride_meters = visual.basis.x.length()*2.*gait.x/gait.z
 reach.resize(8)
 lift.resize(8)
 coat.set_shader_parameter(&"arthropod_kind",fit.kind)
 if fit.kind==10:
  var hip: Vector3 = fit.legs[0][0]
  var elbow: Vector3 = fit.legs[0][1]
  coat.set_shader_parameter(&"mantis_joint",Vector4(hip.y,hip.z,elbow.y,elbow.z))
 if spring!=Vector3.ZERO:
  var joints: Array = fit.legs[2]
  var hip: Vector3 = joints[0]
  var knee: Vector3 = joints[1]
  coat.set_shader_parameter(&"orthoptera_joint",Vector4(hip.y,hip.z,knee.y,knee.z))
  coat.set_shader_parameter(&"arthropod_forward",fit.get("forward",1.))


func advance(delta: float, distance: float, grounded: bool, clock: float,
  feed: float = 0., display: float = 0., cue_age: float = INF) -> bool:
 var gait: Vector4 = fit.gait
 var pace := distance/maxf(delta,.001)
 var effort := smoothstep(.0,stride_meters*1.9,pace) if grounded else 0.
 moving = move_toward(moving,effort,delta*11.)
 cycle += minf(9.5*delta,distance/stride_meters) if grounded else 0.
 var phase := fposmod(cycle,1.)
 var planted := 1.-moving
 var spider: bool = fit.kind==4
 var mantis: bool = fit.kind==10
 var strike_age := cue_age if is_finite(cue_age) else -1.
 var sound_phase := fposmod(strike_age,Sounds.SPIDER_SCRAPE.x)
 # Lift at the end of the preceding interval and land on the percussive onset.
 var strike := (smoothstep(.092,.134,sound_phase)+1.-smoothstep(.005,.021,sound_phase))
 strike *= float(strike_age>=0.)*(1.-smoothstep(.55,.67,strike_age))
 var tap := 0.
 if not spider and spring==Vector3.ZERO and strike_age>=0.:
  var phrase := fposmod(strike_age,Sounds.CONTACT_PHRASE_SPACING)
  tap = smoothstep(.043,.066,phrase)*(1.-smoothstep(.066,.085,phrase))
  tap *= 1.-smoothstep(Sounds.CONTACT_PHRASE_SPACING*1.95,Sounds.CONTACT_PHRASE_SPACING*2.,strike_age)
 var leg_count: int = fit.legs.size()
 for side in 2:
  for leg in leg_count:
   var index := side*4+leg
   if mantis and leg==0:continue
   var offset := float((leg+side)%2)*.5+(leg-1 if mantis else leg)*gait.w
   var step_phase := fposmod(phase-offset,1.)
   var swing := clampf((step_phase-gait.z)/(1.-gait.z),0.,1.)
   var sweep := 1.-2.*minf(step_phase/gait.z,1.)+2.*smoothstep(0.,1.,swing)
   reach[index] = sweep*gait.x*moving
   lift[index] = sin(PI*swing)*gait.y*moving
   if leg==0:
    if spider:
     var first := absf(sin(clock*6.+side*.91))
     reach[index] += planted*(.16*display-.076*feed)
     lift[index] += planted*(.22*strike+.36*display*(.54+.46*first))
    elif side==int(strike_age/Sounds.CONTACT_PHRASE_SPACING)%2:
     lift[index] += planted*.090*tap
 var inspect := (.16+.58*display+.30*feed)*planted+.09*moving
 var left := inspect*sin(clock*8.4)+.28*feed
 var right := inspect*sin(clock*10.6+1.2)-.28*feed
 coat.set_shader_parameter(&"arthropod_reach",reach)
 coat.set_shader_parameter(&"arthropod_lift",lift)
 coat.set_shader_parameter(&"arthropod_action",Vector4(left,right,feed*(.58+.42*sin(clock*24.)),display*sin(clock*6.5)))
 var step_index := floori(cycle*2.)
 var hit := contact>=0 and step_index!=contact and moving>.25
 contact = step_index
 return hit


# Air phase begins at the push and runs through the foreleg reach at landing.
# A negative phase denotes a planted animal which may be loading its rear legs.
func pose_spring(load: float, air_phase: float, landing: float, cue_age: float, display: float) -> void:
 var push := 0.
 var tuck := 0.
 var reach_ahead := 0.
 if air_phase>=0.:
  push = 1.-smoothstep(.10,.34,air_phase)
  tuck = smoothstep(.24,.58,air_phase)*(1.-smoothstep(.75,.98,air_phase))
  reach_ahead = smoothstep(.60,.98,air_phase)
 var rasp := Sounds.orthoptera_stroke(source,cue_age)
 var grasshopper := source=="green-grasshopper"
 var rub := rasp.x+.62*display
 var hip := spring.x*push+.085*tuck+.12*load
 var knee := spring.y*push-.22*tuck-.23*load-.12*landing
 if grasshopper:
  hip += .23*rub
  knee -= .19*rub
 coat.set_shader_parameter(&"orthoptera_spring",Vector4(hip,knee,reach_ahead,.052*load+.062*landing))
 coat.set_shader_parameter(&"orthoptera_wings",Vector2.ZERO if grasshopper else Vector2(maxf(rasp.y,.62*display),rub))
