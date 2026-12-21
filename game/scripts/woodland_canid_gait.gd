extends RefCounted
## The three GLBs face +Z. Positions and stride lengths are measured in
## their mesh units, so changing player size keeps contact timing intact.
## Walk and trot timing follows doi:10.1371/journal.pone.0133936.
const FoxPounce := preload("res://scripts/woodland_fox_pounce.gd")
const FITS := {
 "red-fox": {
  "front":Vector2(.087,.445), "hind":Vector2(.102,-.356),
  "reach":Vector2(.78,1.12), "speed":Vector2(.92,1.59),
  "lift":.112, "shoulder":.56, "tail":Vector2(-.53,.19), "waterline":.59,
 },
 "wild-coyote": {
  "front":Vector2(.092,.377), "hind":Vector2(.107,-.495),
  "reach":Vector2(.84,1.23), "speed":Vector2(.97,1.65),
  "lift":.148, "shoulder":.64, "tail":Vector2(-.67,.21), "waterline":.67,
 },
 "wolf": {
  "front":Vector2(.089,.528), "hind":Vector2(.108,-.281),
  "reach":Vector2(.96,1.34), "speed":Vector2(1.09,1.80),
  "lift":.113, "shoulder":.60, "tail":Vector2(-.50,.125), "waterline":.54,
 },
}
# Left front, right front, left hind, right hind.
const WALK_BEATS := Vector4(.25,.75,0.,.50)
const TROT_BEATS := Vector4(.50,0.,0.,.50)

var phase := 0.
var effort := 0.
var trot := 0.
var yaw_rate := 0.
var previous_heading := NAN
var mesh_scale: float
var fit: Dictionary
var coat: ShaderMaterial
var fox: FoxPounce

func bind(model: MeshInstance3D, source: String) -> void:
 fit = FITS[source]
 mesh_scale = model.scale.x
 coat = model.material_override
 coat.set_shader_parameter("canid",true)
 coat.set_shader_parameter("front_paw",fit.front)
 coat.set_shader_parameter("hind_paw",fit.hind)
 coat.set_shader_parameter("shoulder_height",fit.shoulder)
 var tail: Vector2 = fit.tail
 coat.set_shader_parameter("tail_root",tail.x)
 # The downloaded wolf mesh has a strongly upturned tail. Let it hang
 # lower during relaxed travel, retaining the source fur and volume.
 coat.set_shader_parameter("canid_tail_drop",.29 if source=="wolf" else 0.)
 if source==FoxPounce.SOURCE:
  fox = FoxPounce.new()
  fox.bind(model)

func pose(delta: float, distance: float, heading: float, grounded: bool, time: float,
  paddle := Vector2.ZERO, swimming := false) -> void:
 if is_finite(previous_heading):
  var rate := angle_difference(previous_heading,heading)/maxf(.001,delta)
  yaw_rate = lerpf(yaw_rate,clampf(rate,-2.7,2.7),1.-exp(-delta*7.))
 previous_heading = heading
 var speed := distance/(mesh_scale*maxf(delta,.001))
 var phase_speed: Vector2 = fit.speed
 var gait_speed := smoothstep(phase_speed.x,phase_speed.y,speed) if grounded else 0.
 trot = move_toward(trot,gait_speed,delta*3.)
 var stride: Vector2 = fit.reach
 var cycle_length := lerpf(stride.x,stride.y,trot)
 # The phase advances by exactly the distance the actor traveled.
 if grounded:phase = fposmod(phase+distance/(mesh_scale*cycle_length),1.)
 var wanted := smoothstep(.015,.28,speed) if grounded else clampf(paddle.y,0.,1.) if swimming else 0.
 effort = move_toward(effort,wanted,delta*(7. if wanted>effort else 10.))
 var duty := lerpf(.66,.52,trot)
 var contacts := WALK_BEATS.lerp(TROT_BEATS,trot)
 var reach := Vector4.ZERO
 var lift := Vector4.ZERO
 var twist := Vector4.ZERO
 for foot in 4:
  var cycle := fposmod(phase-contacts[foot],1.)
  var sample := paw(cycle,duty,cycle_length,float(fit.lift))
  if swimming:
   var stroke := TAU*(paddle.x-TROT_BEATS[foot])
   # The forepaws sweep back; hind paws recover close to the belly.
   sample = Vector3(.19*cos(stroke),.13+.10*maxf(0.,sin(stroke)),.50*sin(stroke))
  elif not grounded:
   sample = Vector3.ZERO
  reach[foot] = sample.x*effort
  lift[foot] = sample.y*effort
  twist[foot] = sample.z*effort
 var tail: Vector2 = fit.tail
 var sway := tail.y*(.19*sin(time*1.7)+effort*.41*sin(phase*TAU-.62))
 sway -= tail.y*yaw_rate*.24
 coat.set_shader_parameter("canid_reach",reach)
 coat.set_shader_parameter("canid_lift",lift)
 coat.set_shader_parameter("canid_toe_roll",twist)
 coat.set_shader_parameter("canid_tail",sway)
 coat.set_shader_parameter("canid_chest",.008*sin(time*2.65)+.016*effort*cos(phase*TAU*2.))

static func paw(cycle: float, duty: float, cycle_length: float, clearance: float) -> Vector3:
 if cycle<=duty:
  # Constant rearward speed through stance cancels the body's forward travel.
  return Vector3(cycle_length*(.5*duty-cycle),0.,0.)
 var swing := (cycle-duty)/(1.-duty)
 var middle := sin(PI*swing)
 # Match rearward speed at liftoff and touchdown. The cosine term straightens
 # the wrist before weight transfers back onto the pads.
 var tangent := swing*(1.-swing)*(1.-2.*swing)
 var fore_aft := cycle_length*(duty*(smoothstep(0.,1.,swing)-.5)-(1.-duty)*tangent)
 return Vector3(fore_aft,clearance*middle*middle,.57*middle*middle*cos(PI*swing))
