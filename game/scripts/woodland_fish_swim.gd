extends RefCounted
## Geometry fits are in the reviewed GLBs' units. All five meshes face +Z.
## Swim and fin timing are inspired by the observed mechanics in
## doi:10.1093/icb/icq092 and PMID 9318295, 17170154, 10460730 and 8873247.
const Sturgeon := preload("res://scripts/woodland_sturgeon_sift.gd")
const PikeStrike := preload("res://scripts/woodland_pike_strike.gd")
const Catfish := preload("res://scripts/woodland_catfish_rasp.gd")
const BASS := "largemouth-bass"
const BASS_FEED_TIME := .60
const BASS_CONTACT := BASS_FEED_TIME*.5
const BASS_MOUTH := Vector3(0.,-.056,.931)
const SECTIONS := 9
const FRONT := .69
const SEPARATION := .21
const FITS := {
 BASS:{
  "start":.35,"bend":.61,"lag":5.3,"beat":Vector2(1.0,3.6),"coast":.034,
  "burst":.47,"fins":Vector4(.180,-.245,.275,.067),
  "fin_mask":Vector4(.043,.400,-.111,.37),"gill":.57,"waterline":.275,"tone":.94,
  "jaw":Vector4(-.107,.65,-.095,-.44),"eye":Vector3(0.,.050,.665),"swim":Vector3(1.61,3.55,2.42),
 },
 Catfish.SOURCE:{
  "start":.49,"bend":.67,"lag":5.9,"beat":Vector2(.89,2.9),"coast":.070,
  "burst":.36,"fins":Vector4(Catfish.HINGE.x,Catfish.HINGE.y,Catfish.HINGE.z,.082),
  "fin_mask":Vector4(.145,.529,-.085,.25),"gill":.61,"waterline":.26,"tone":.91,
  "eye":Vector3(0.,.029,.69),"swim":Vector3(1.24,2.51,2.83),
 },
 "rainbow-trout":{
  "start":.56,"bend":.52,"lag":5.4,"beat":Vector2(1.16,3.9),"coast":.080,
  "burst":.37,"fins":Vector4(.078,-.158,.486,.040),
  "fin_mask":Vector4(.169,.523,-.081,.33),"gill":.583,"waterline":.197,"tone":.94,
  "eye":Vector3(0.,.054,.715),"swim":Vector3(1.69,3.16,2.19),
 },
 Sturgeon.SOURCE:{
  "start":.32,"bend":.58,"lag":5.1,"beat":Vector2(.77,2.8),"coast":.055,
  "burst":.31,"fins":Vector4(.135,-.117,.354,.094),
  "fin_mask":Vector4(.003,.390,-.064,.052),"gill":.52,"waterline":.185,"tone":.91,
  "eye":Vector3(0.,.026,.603),"swim":Vector3(1.35,2.34,2.05),
 },
 PikeStrike.SOURCE:{
  "start":.095,"bend":.72,"lag":4.9,"beat":Vector2(.70,3.2),"coast":.014,
  "burst":.76,"fins":Vector4(.080,-.140,.512,.029),
  "fin_mask":Vector4(.240,.543,-.077,.197),"gill":.606,"waterline":.178,"tone":.93,
  "jaw":Vector4(-.054,.629,-.029,-.21),"eye":Vector3(0.,.058,.743),"swim":Vector3(1.77,3.76,2.26),
 },
}

var source: String
var fit: Dictionary
var coat: ShaderMaterial
var phase := 0.
var elapsed := 0.
var effort := 0.
var turn := 0.
var trim := 0.
var fin_angles := Vector2.ZERO
var centerline := PackedVector4Array()
var previous_heading := NAN
var burst_side := 1.
var was_bursting := false
var burst_time := 1.
var sift: Sturgeon
var pike: PikeStrike

func bind(model: MeshInstance3D, id: String) -> void:
 source = id
 fit = FITS[id]
 coat = model.material_override
 centerline.resize(SECTIONS)
 coat.set_shader_parameter("fish_swim",true)
 coat.set_shader_parameter("fish_pectoral",fit.fins)
 coat.set_shader_parameter("fish_fin_mask",fit.fin_mask)
 coat.set_shader_parameter("fish_gill_z",fit.gill)
 coat.set_shader_parameter("fish_jaw",fit.get("jaw",Vector4.ZERO))
 coat.set_shader_parameter("fish_skin_gain",fit.tone)
 coat.set_shader_parameter("fish_whiskers",id==Catfish.SOURCE)
 var material := model.mesh.surface_get_material(0) as StandardMaterial3D
 if material and material.roughness_texture:
  coat.set_shader_parameter("fish_roughness",material.roughness_texture)
  coat.set_shader_parameter("fish_roughness_channel",material.roughness_texture_channel)
 if id==Sturgeon.SOURCE:
  sift = Sturgeon.new()
  sift.bind(model)
 if id==PikeStrike.SOURCE:pike = PikeStrike.new()
 pose(0.,0.,0.,false)

# Jaw, throat, gill covers, and the preceding tail-driven forward pulse.
# The mouth opens quickly, then the throat and gill chamber expand in sequence.
static func bass_strike(age: float) -> Vector4:
 var jaw := smoothstep(.169,.277,age)*(1.-smoothstep(.301,.421,age))
 var throat := smoothstep(.190,.300,age)*(1.-smoothstep(.327,.465,age))
 var gills := smoothstep(.215,.322,age)*(1.-smoothstep(.347,.495,age))
 var lunge := smoothstep(.077,.172,age)*(1.-smoothstep(.232,.344,age))
 return Vector4(jaw,throat,gills,lunge)

func pose(delta: float, speed: float, heading: float, burst: bool,
  vertical := 0., braking := 0., gape := 0., coil := 0., suction := Vector2.ZERO) -> void:
 elapsed += delta
 var yaw := 0.
 if delta>0. and is_finite(previous_heading):
  yaw = clampf(angle_difference(previous_heading,heading)/delta*.25,-1.,1.)
 previous_heading = heading
 turn = lerpf(turn,yaw,1.-exp(-8.2*delta))
 trim = move_toward(trim,clampf(vertical,-1.,1.),delta*2.9)
 var target := clampf(speed,0.,1.)
 effort = move_toward(effort,target,delta*(4.6 if target>effort else 2.4))
 if burst and not was_bursting:
  burst_side = -burst_side if absf(turn)<.12 else signf(turn)
  burst_time = 0.
 was_bursting = burst
 burst_time += delta
 # The first sweep gathers the body into a curve. The counterstroke arrives
 # as it accelerates out of that curve, then joins the regular tail beat.
 var repay := sin(TAU*clampf(burst_time/.44,0.,1.))*(1.-smoothstep(.17,.46,burst_time))
 var kick := float(fit.burst)*repay*burst_side
 var beats: Vector2 = fit.beat
 var frequency := lerpf(beats.x,beats.y,sqrt(effort))+(0.8 if burst else 0.)
 phase = fposmod(phase+TAU*delta*frequency,TAU)
 _bend(kick+coil,burst)
 var mask: Vector4 = fit.fin_mask
 var working_fin := mask.w*(1.-.67*effort)
 var fins := Vector2(sin(elapsed*8.2-.31),sin(elapsed*8.2+.31))*working_fin
 fins += Vector2(-turn,turn)*.22
 fins += Vector2.ONE*(trim*.28+braking*.36)
 fin_angles = fin_angles.lerp(fins,1.-exp(-delta*19.))
 coat.set_shader_parameter("fish_fin_angles",fin_angles)
 coat.set_shader_parameter("fish_gape",clampf(gape,0.,1.))
 if source==BASS:coat.set_shader_parameter("bass_suction",suction)
 if pike:coat.set_shader_parameter("pike_fins",Vector2(.81*pike.motion.x+.19*absf(pike.motion.y),pike.motion.z))
 coat.set_shader_parameter("fish_breath",(.50+.50*sin(elapsed*(4.9+effort*3.1)))*(.30+.44*effort))
 coat.set_shader_parameter("fish_barbel_motion",.104*sin(phase-.65)*(.22+.78*effort)+.13*turn)

func _bend(kick: float, burst: bool) -> void:
 var pos := Vector2(0.,FRONT)
 var previous_yaw := 0.
 var start: float = fit.start
 var power := float(fit.coast)+float(fit.bend)*effort+(.19 if burst else 0.)
 if pike:power *= 1.-.93*maxf(pike.motion.x,absf(pike.motion.y))
 for index in SECTIONS:
  var z := FRONT-SEPARATION*index
  var reach := clampf((start-z)/(start-FRONT+SEPARATION*(SECTIONS-1)),0.,1.)
  var yaw := power*pow(reach,1.44)*sin(phase-float(fit.lag)*reach)
  yaw += (turn*.58+kick)*smoothstep(0.,.89,reach)
  if pike:yaw += PikeStrike.BODY_YAW[index]*pike.motion.y
  yaw = clampf(yaw,-1.07,1.07)
  if index>0:
   var average := (previous_yaw+yaw)*.5
   pos += Vector2(sin(average),-cos(average))*SEPARATION
  centerline[index] = Vector4(pos.x,pos.y,sin(yaw),cos(yaw))
  previous_yaw = yaw
 coat.set_shader_parameter("fish_spine",centerline)


func tail_base() -> Vector3:
 var frame := centerline[SECTIONS-2]
 return Vector3(frame.x,0.,frame.y)


func catfish_spine_root(side: float) -> Vector3:
 var hinge := Catfish.HINGE
 var section := (FRONT-hinge.z)/SEPARATION
 var index := floori(section)
 var frame := centerline[index].lerp(centerline[index+1],section-float(index))
 var angle := atan2(frame.z,frame.w)
 return Vector3(frame.x+side*hinge.x*cos(angle),hinge.y,frame.y+side*hinge.x*sin(angle))
