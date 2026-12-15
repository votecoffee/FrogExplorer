extends RefCounted
## Contact phases use the original mesh joints and are shared by NPCs and players.
const Sounds := preload("res://scripts/woodland_insect_sounds.gd")

# Joints run from the first leg pair to the rear, in the positive-X half of
# the model. Each row is the hip, knee, toe, and radius of the fitted limb.
const FITS := {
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
}

var coat: ShaderMaterial
var fit: Dictionary
var stride_meters: float
var cycle := 0.
var contact := -1
var moving := 0.
var reach := PackedFloat32Array()
var lift := PackedFloat32Array()


static func fitted_mesh(mesh: Mesh, source: String) -> Mesh:
 var arrays := mesh.surface_get_arrays(0)
 var legs: Array = FITS[source].legs
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var skin := PackedFloat32Array()
 skin.resize(vertices.size()*4)
 for i in vertices.size():
  var original := vertices[i]
  var point := Vector3(absf(original.x),original.y,original.z)
  var best := 0.
  for leg in legs.size():
   var joint: Array = legs[leg]
   var thigh := _segment(point,joint[0],joint[1])
   var shin := _segment(point,joint[1],joint[2])
   var radius: float = joint[3]
   var distance := minf(thigh.y,shin.y)
   var leverage := .55*smoothstep(.15,1.,thigh.x) if thigh.y<=shin.y else .55+.45*smoothstep(0.,.86,shin.x)
   var weight := leverage*(1.-smoothstep(radius*.58,radius,distance))
   if weight>best:
    best = weight
    skin[4*i] = float(leg+4*int(original.x>0.))
    skin[4*i+1] = weight
 arrays[Mesh.ARRAY_CUSTOM0] = skin
 var result := ArrayMesh.new()
 var format := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},format)
 result.surface_set_material(0,mesh.surface_get_material(0))
 return result


static func _segment(point: Vector3, start: Vector3, end: Vector3) -> Vector2:
 var line := end-start
 var fraction := clampf((point-start).dot(line)/line.length_squared(),0.,1.)
 return Vector2(fraction,point.distance_to(start+line*fraction))


func bind(visual: MeshInstance3D, source: String) -> void:
 coat = visual.material_override as ShaderMaterial
 fit = FITS[source]
 var gait: Vector4 = fit.gait
 stride_meters = visual.basis.x.length()*2.*gait.x/gait.z
 reach.resize(8)
 lift.resize(8)
 coat.set_shader_parameter(&"arthropod_kind",fit.kind)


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
 var strike_age := cue_age if is_finite(cue_age) else -1.
 var sound_phase := fposmod(strike_age,Sounds.SPIDER_SCRAPE.x)
 # Lift at the end of the preceding interval and land on the percussive onset.
 var strike := (smoothstep(.092,.134,sound_phase)+1.-smoothstep(.005,.021,sound_phase))
 strike *= float(strike_age>=0.)*(1.-smoothstep(.55,.67,strike_age))
 var tap := 0.
 if not spider and strike_age>=0.:
  var phrase := fposmod(strike_age,Sounds.CONTACT_PHRASE_SPACING)
  tap = smoothstep(.043,.066,phrase)*(1.-smoothstep(.066,.085,phrase))
  tap *= 1.-smoothstep(Sounds.CONTACT_PHRASE_SPACING*1.95,Sounds.CONTACT_PHRASE_SPACING*2.,strike_age)
 var leg_count: int = fit.legs.size()
 for side in 2:
  for leg in leg_count:
   var index := side*4+leg
   var offset := float((leg+side)%2)*.5+leg*gait.w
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
