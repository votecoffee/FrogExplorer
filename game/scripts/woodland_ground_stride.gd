extends RefCounted

# The painted turtle and opossum both have a two-link chain from the girdle
# to the palm. Fit the chain once, before any of the swimming or action poses.
var legs: Array[Dictionary] = []
var turtle: bool
var cycle := 0.0
var last_heading := NAN

func fit(animal: Node3D, sockets: Array, palms: Array, is_turtle: bool) -> void:
 turtle = is_turtle
 for index in sockets.size():
  var socket: Node3D = sockets[index]
  var palm: Node3D = palms[index]
  var hinge := palm.get_parent() as Node3D
  var center: Vector3 = Vector3.ZERO if turtle else socket.get_parent().position
  var rest: Vector3 = center+socket.position+hinge.position+palm.position
  var side := signf(socket.position.x)
  var hind := index%2==1
  if turtle:
   # Pull the outstretched swimming pose in under the rim so the elbow
   # can open during stance without stretching either segment.
   rest.x -= side*.016
   rest.z += -.014 if hind else .018
  var pole := Vector3.FORWARD if hind else Vector3.BACK
  if turtle:
   pole = Vector3(side*.35,.34,pole.z).normalized()
  legs.append({"socket":socket,"hinge":hinge,"palm":palm,"rest":rest,
   "base":socket.position,"pole":pole,"hind":hind,"side":side,
   "height":maxf(.005,rest.y+animal.position.y/animal.scale.y),
   "contact":Vector3.INF,"normal":Vector3.UP,"stance":false})

func release() -> void:
 last_heading = NAN
 for leg in legs:
  leg.contact = Vector3.INF
  leg.stance = false

func walk(animal: Node3D, velocity: Vector3, delta: float, floor_probe: Callable) -> void:
 var frame := animal.global_basis.orthonormalized()
 var heading := atan2(frame.z.x,frame.z.z)
 var turn := 0.0
 if is_finite(last_heading) and delta>0:
  turn = clampf(angle_difference(last_heading,heading)/delta,-4.0,4.0)
 last_heading = heading
 var motion := frame.transposed()*Vector3(velocity.x,0,velocity.z)/animal.scale.x
 motion.y = 0
 var speed := maxf(motion.length(),absf(turn)*.17)
 var effort := smoothstep(.007,.14 if turtle else .28,speed)
 var length := .105 if turtle else lerpf(.192,.266,smoothstep(.18,.87,speed))
 var duty := .73 if turtle else lerpf(.70,.58,smoothstep(.23,.88,speed))
 cycle = fposmod(cycle+delta*speed/length,1.0)
 var size := animal.global_basis.x.length()
 for leg in legs:
  var rest: Vector3 = leg.rest
  var lead := (.21 if turtle else .27) if leg.hind else 0.0
  var step := fposmod(cycle+(.5 if leg.side>0.0 else 0.0)+lead,1.0)
  var stance := step<duty or speed<.007
  var sweep := minf(step,duty)-.5*duty
  var lift := 0.0
  var pitch := 0.0
  if not stance:
   var t := (step-duty)/(1.0-duty)
   # Match velocity at toe-off and touchdown and flatten the top of the arc.
   sweep = duty*(.5-smoothstep(0,1,t))+(1.0-duty)*t*(t-1.0)*(2.0*t-1.0)
   lift = sin(PI*t)*effort
   pitch = (.29 if turtle else -.40*cos(PI*t))*lift
  var direction := ((motion+Vector3.UP.cross(rest)*turn)/maxf(speed,.001)).limit_length(1.15)
  var target := rest-direction*(length*sweep*effort)
  target.y += (.020 if turtle else .034)*lift*lift
  if turtle:
   target.x += leg.side*(.006*lift-.011*absf(sweep)*effort)
  var normal := Vector3.UP
  if stance and floor_probe.is_valid():
   var world := animal.to_global(target)
   var contact: Vector3 = leg.contact
   if not leg.stance or not contact.is_finite() or contact.distance_to(world)>size*length*.43:
    var hit: Dictionary = floor_probe.call(world,size)
    leg.contact = hit.position+Vector3.UP*(leg.height*size) if not hit.is_empty() else Vector3.INF
    leg.normal = hit.normal if not hit.is_empty() else Vector3.UP
   if leg.contact.is_finite():
    var grip := 1.0 if speed<.007 else 1.0-smoothstep(duty-.02,duty,step)
    target = target.lerp(animal.to_local(leg.contact),grip)
    normal = Vector3.UP.lerp(frame.transposed()*leg.normal,grip).normalized()
  else:
   leg.contact = Vector3.INF
  leg.stance = stance
  var parent := Transform3D.IDENTITY if turtle else (leg.socket.get_parent() as Node3D).transform
  var glide := (target-rest)*(.22 if turtle else .31)
  glide.y = 0
  leg.socket.position = leg.base+glide
  var palm_basis := Basis(Quaternion(Vector3.UP,normal))*Basis(Vector3.RIGHT,pitch)
  _solve(leg,parent.affine_inverse()*target,parent.basis.inverse()*palm_basis)

static func _solve(leg: Dictionary, target: Vector3, palm_basis: Basis) -> void:
 var socket: Node3D = leg.socket
 var hinge: Node3D = leg.hinge
 var palm: Node3D = leg.palm
 var a := hinge.position.length()
 var b := palm.position.length()
 var reach := target-socket.position
 var distance := clampf(reach.length(),absf(a-b)+.0002,(a+b)*.9995)
 var axis := reach.normalized() if reach.length_squared()>.000001 else Vector3.DOWN
 var along := (a*a-b*b+distance*distance)/(2*distance)
 var pole: Vector3 = leg.pole
 var outward := pole.slide(axis)
 if outward.length_squared()<.0001:
  outward = Vector3.UP.slide(axis)
 var bend := axis*along+outward.normalized()*sqrt(maxf(0.0,a*a-along*along))
 socket.quaternion = Quaternion(hinge.position.normalized(),bend.normalized())
 var forearm := Basis(Quaternion(palm.position.normalized(),(axis*distance-bend).normalized()))
 hinge.basis = socket.basis.inverse()*forearm
 palm.basis = forearm.inverse()*palm_basis
