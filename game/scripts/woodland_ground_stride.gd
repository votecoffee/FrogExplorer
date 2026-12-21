extends RefCounted

# The painted turtle and opossum both have a two-link chain from the girdle
# to the palm. Fit the chain once, before any of the swimming or action poses.
var legs: Array[Dictionary] = []
var turtle: bool
var cycle := 0.0
var last_heading := NAN
var last_phase := NAN
var prior_origin := Vector3.INF
var bark_direction := Vector3.FORWARD
var bark_axis := Vector3.FORWARD
var bark_effort := 0.0
var bark_cycle := .08
var bark_reaching := 0
var facing_down := false
var turn_wait := 0.
var turn_time := -1.
var transfer := {}
var base_y := -INF
var fore_prints := PackedVector3Array([Vector3.INF,Vector3.INF])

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
   "digits":palm.get_node_or_null("Digits"),"thumb":palm.get_node_or_null("Hallux"),
   "thumb_tip":palm.get_node_or_null("Hallux/Distal"),"thumb_pad":palm.get_node_or_null("Hallux/Distal/Pad"),
   "knuckles":palm.get_node_or_null("Digits/Knuckles"),
   "height":maxf(.005,rest.y+animal.position.y/animal.scale.y),
   "contact":Vector3.INF,"normal":Vector3.UP,"stance":false,"previous_pad":Vector3.INF,"follow_mark":Vector3.INF})

func release() -> void:
 transfer.clear()
 facing_down = false
 turn_wait = 0.
 turn_time = -1.
 base_y = -INF
 last_heading = NAN
 last_phase = NAN
 prior_origin = Vector3.INF
 bark_direction = Vector3.FORWARD
 bark_axis = Vector3.FORWARD
 bark_effort = 0.0
 bark_cycle = .08
 bark_reaching = 0
 fore_prints.fill(Vector3.INF)
 for leg in legs:
  leg.follow_mark = Vector3.INF
  leg.contact = Vector3.INF
  leg.stance = false
  leg.previous_pad = Vector3.INF
  if leg.digits:leg.digits.rotation.x = 0.
  if leg.knuckles:leg.knuckles.rotation.x = 0.
  if leg.thumb:leg.thumb.rotation = Vector3.ZERO
  if leg.thumb_tip:leg.thumb_tip.rotation.z = 0.

func walk(animal: Node3D, velocity: Vector3, delta: float, floor_probe: Callable,
          paddle := Vector4.ZERO, wading := 0., pad_speed := 0.) -> int:
 if prior_origin.is_finite():release()
 var touchdowns := 0
 var frame := animal.global_basis.orthonormalized()
 var heading := atan2(frame.z.x,frame.z.z)
 var turn := 0.0
 if is_finite(last_heading) and delta>0:
  turn = clampf(angle_difference(last_heading,heading)/delta,-4.0,4.0)
 last_heading = heading
 var travel := Vector3(velocity.x,0,velocity.z)
 travel.y = -travel.dot(frame.y)/maxf(.65,frame.y.y)
 var motion := frame.transposed()*travel/animal.scale.x
 motion.y = 0
 var speed := maxf(motion.length(),absf(turn)*.17)
 # In a deliberate straight walk, the hind paws land beside and just
 # behind the same-side fore prints. Let sidesteps and turns pick fresh pads.
 var tracking := 0.
 if not turtle:
  tracking = smoothstep(.50,.92,-motion.z/maxf(speed,.001))*(1.-smoothstep(.12,.60,absf(turn)))
  tracking *= smoothstep(.035,.16,speed)*(1.-smoothstep(.60,.94,speed))*(1.-smoothstep(.02,.28,wading))
  if maxf(paddle.x,paddle.y)>.06:fore_prints.fill(Vector3.INF)
 var effort := smoothstep(.007,.14 if turtle else .28,speed)
 var length := .105 if turtle else lerpf(.192,.266,smoothstep(.18,.87,speed))*(1.-.25*wading)
 var duty := .73 if turtle else lerpf(.70,.58,smoothstep(.23,.88,speed))
 cycle = fposmod(cycle+delta*speed/length,1.0)
 var size := animal.global_basis.x.length()
 # The mount tilts with the bottom. Measure reach from the player frame
 # so following a new slope cannot pull a moving paw sideways.
 var mount := animal.get_parent_node_3d()
 var root := mount.get_parent_node_3d() if mount else null
 var origin := root.global_position if root else animal.global_position
 for index in legs.size():
  var leg := legs[index]
  var rest: Vector3 = leg.rest
  var lead := (.21 if turtle else .27) if leg.hind else 0.0
  var step := fposmod(cycle+(.5 if leg.side>0.0 else 0.0)+lead,1.0)
  var stance := step<duty or speed<.007
  var sweep := minf(step,duty)-.5*duty
  var lift := 0.0
  var pitch := 0.0
  var swing_time := 0.
  if not stance:
   var t := (step-duty)/(1.0-duty)
   swing_time = t
   # Match velocity at toe-off and touchdown and flatten the top of the arc.
   sweep = duty*(.5-smoothstep(0,1,t))+(1.0-duty)*t*(t-1.0)*(2.0*t-1.0)
   lift = sin(PI*t)*effort
   pitch = (.29 if turtle else -.40*cos(PI*t))*lift
  var direction := ((motion+Vector3.UP.cross(rest)*turn)/maxf(speed,.001)).limit_length(1.15)
  var target := rest-direction*(length*sweep*effort)
  target.y += (.020 if turtle else .034)*lift*lift
  if turtle:
   target.x += leg.side*(.006*lift-.011*absf(sweep)*effort)
   # Replicas and previews can lack a floor ray. Keep the wrists above
   # the local ground plane while the shell drops between them.
   if not floor_probe.is_valid():
    target.y = maxf(target.y,leg.height-animal.position.y/animal.scale.y)
  var water := smoothstep(0.,1.,paddle.y if leg.hind else paddle.x)
  if not turtle and leg.hind:
   if water>=.06:leg.follow_mark=Vector3.INF
   elif not stance and (leg.stance or not leg.previous_pad.is_finite()):
    leg.follow_mark = fore_prints[index/2]
   if tracking>0. and water<.06 and leg.follow_mark.is_finite():
    var nearby := animal.to_local(leg.follow_mark)+Vector3(leg.side*.028,0,.051)
    var correction := nearby-target
    correction.y = 0.
    var reach := 1. if stance else smoothstep(.22,.94,swing_time)
    target += correction.limit_length(.074)*tracking*reach
  var shore := paddle.y-paddle.x
  # Offset the hind stroke by about a quarter of a cycle from the fore
  # stroke on the same side. The backward push is shorter than recovery.
  var swim_step := fposmod(paddle.z+(.5 if leg.side>0. else 0.)+(.73 if leg.hind else 0.),1.)
  var supporting: bool = not leg.hind and shore>.075 and floor_probe.is_valid() and (
   leg.contact.is_finite() or swim_step<.39)
  if supporting:
   target = animal.to_local(leg.palm.global_position)
   water *= 1.-smoothstep(.075,.27,shore)
   stance = true
   pitch = 0.
   lift = 0.
  var normal := Vector3.UP
  if stance and water<.72 and floor_probe.is_valid():
   var world := animal.to_global(target)
   if water>0. or supporting:world.y = maxf(world.y,mount.global_position.y if mount else origin.y)
   var contact: Vector3 = leg.contact
   if not leg.stance or not contact.is_finite() or contact.distance_to(world)>size*length*.43:
    var hit: Dictionary = floor_probe.call(world,size)
    leg.contact = hit.position+hit.normal*(leg.height*size) if not hit.is_empty() else Vector3.INF
    leg.normal = hit.normal if not hit.is_empty() else Vector3.UP
   if leg.contact.is_finite():
    var grip := 1.0 if speed<.007 or supporting else 1.0-smoothstep(duty-.02,duty,step)
    target = target.lerp(animal.to_local(leg.contact),grip)
    normal = Vector3.UP.lerp(frame.transposed()*leg.normal,grip).normalized()
  else:
   leg.contact = Vector3.INF
  # Report a completed swing, excluding the first stance after reset.
  var planted := stance and water<.72
  if planted and not leg.stance and step<duty and speed>.012 and leg.previous_pad.is_finite():
   if leg.contact.is_finite() or not floor_probe.is_valid():touchdowns |= 1<<index
  leg.stance = planted
  if water>0.:
   var power_time := .30 if leg.hind else .38
   var power := smoothstep(0.,power_time,swim_step)
   var recovery := smoothstep(power_time,1.,swim_step)
   var tuck := sin(PI*recovery)
   var press := sin(PI*power)
   var reach := (-1.+2.*power-2.*recovery)*paddle.w
   var heel := rest+Vector3(leg.side*.012,.044+(.046*tuck-.045*press)*paddle.w,
    reach*(.090 if leg.hind else .109))
   target = target.lerp(heel,water)
   pitch = lerpf(pitch,.18+(.34*press-.66*tuck)*paddle.w,water)
   lift = lerpf(lift,tuck*paddle.w,water)
   normal = normal.lerp(Vector3.UP,water).normalized()
   if floor_probe.is_valid():
    var point := animal.to_global(target)
    var bed := Vector3(point.x,maxf(point.y,mount.global_position.y if mount else origin.y),point.z)
    var hit: Dictionary = floor_probe.call(bed,size)
    if not hit.is_empty():
     var pad_height: float = hit.position.y+leg.height*size
     point.y += maxf(0.,pad_height-point.y)*smoothstep(0.,.13,water)
     target = animal.to_local(point)
  var prior: Vector3 = leg.previous_pad
  if (water>0. or wading>0. or pad_speed>0.) and prior.is_finite():
   var next := (animal.to_global(target)-origin)/size
   var limit := pad_speed if pad_speed>0. else 2.7
   target = animal.to_local(origin+prior.move_toward(next,delta*limit)*size)
  if leg.knuckles:leg.knuckles.rotation.x = -.50*lift*lift
  var parent := Transform3D.IDENTITY if turtle else (leg.socket.get_parent() as Node3D).transform
  var glide := (target-rest)*(.22 if turtle else .31)
  glide.y = 0
  leg.socket.position = leg.base+glide
  var toe_out: float = 0. if turtle else -leg.side*(.16 if leg.hind else .045)*(1.-water)
  var palm_basis := Basis(Quaternion(Vector3.UP,normal))*Basis(Vector3.UP,toe_out)*Basis(Vector3.RIGHT,pitch)
  _solve(leg,parent.affine_inverse()*target,parent.basis.inverse()*palm_basis)
  leg.previous_pad = (leg.palm.global_position-origin)/size
  if not turtle and not leg.hind and (touchdowns & (1<<index))!=0 and water<.06:
   fore_prints[index/2] = leg.contact
 return touchdowns

# Let submerged feet brush the bottom without changing the stroke phase
# or stretching the two segments of a leg.
func clear_turtle_paddles(animal: Node3D, floor_probe: Callable) -> void:
 if not floor_probe.is_valid():return
 var size := animal.global_basis.x.length()
 for leg in legs:
  var socket: Node3D = leg.socket
  var palm: Node3D = leg.palm
  var pad := palm.global_position
  var hit: Dictionary = floor_probe.call(pad,size)
  if hit.is_empty():continue
  var normal: Vector3 = hit.normal
  var support: Vector3 = hit.position
  var clearance: float = (pad-support).dot(normal)
  var grip: float = leg.height*size
  if clearance>=grip:continue
  var reach := pad-socket.global_position
  var length := reach.length()
  # Rotate the whole leg about the girdle. Its sweep along the bottom
  # comes from the stroke, so only change elevation to clear the surface.
  var elevation := minf((support-socket.global_position).dot(normal)+grip,length*.92)
  if elevation<=reach.dot(normal):continue
  var along := reach.slide(normal).normalized()
  var target := along*sqrt(length*length-elevation*elevation)+normal*elevation
  var palm_basis := palm.global_basis
  socket.global_basis = Basis(Quaternion(reach.normalized(),target.normalized()))*socket.global_basis
  var contact := smoothstep(0.,.023*size,grip-clearance)
  var align := Quaternion(palm_basis.y.normalized(),normal)
  palm.global_basis = Basis(Quaternion.IDENTITY.slerp(align,contact))*palm_basis

# For a step at the base of a tree, keep both sets of contacts. The
# forefeet climb the bark while the hind feet still push against the dirt.
func begin_transfer(animal: Node3D, tree: Dictionary, ground: Vector3, perch: Vector3,
                    facing: Basis, ascending: bool, floor_probe: Callable) -> void:
 var size := animal.global_basis.x.length()
 var radial := facing.y
 var lateral := -facing.x
 var out := Vector3(radial.x,0,radial.z).normalized()
 var headfirst := not ascending and facing_down
 var surface := WoodlandWorld.bark_point(tree,perch,0.)
 transfer = {"ground":ground,"tree":tree,"bark":surface-radial*.029*size,"out":radial,
  "ascending":ascending,"headfirst":headfirst,"time":0.}
 for leg in legs:
  var along: float = -leg.rest.z if headfirst else leg.rest.z
  var on_ground: Vector3 = ground+(lateral*leg.rest.x+out*along)*size
  leg.soil = leg.palm.global_position if ascending else _soil_pad(on_ground,leg.height,size,floor_probe)
  leg.bark = leg.palm.global_position
  if ascending:
   var point: Vector3 = surface+(lateral*leg.side*.096-facing.z*(leg.rest.z-(.003 if leg.hind else .076)))*size
   leg.bark = WoodlandWorld.bark_point(tree,point,.021*size)
  elif headfirst:
   var scale := animal.get_parent_node_3d().global_basis.x.length()
   var lower: Vector3 = leg.bark
   leg.early = (leg.side>0.)==leg.hind
   lower.y = ground.y+(.249 if leg.early else .19)*scale
   leg.lower = WoodlandWorld.bark_point(tree,lower,.021*size)
   var stride := .235 if leg.early else .124
   var first := stride if leg.hind else .409 if leg.early else .334
   leg.first = _soil_pad(on_ground-out*first*scale,leg.height,size,floor_probe)
   leg.second = leg.first if leg.hind else _soil_pad(on_ground-out*stride*scale,leg.height,size,floor_probe)
  leg.contact = Vector3.INF

func _soil_pad(point: Vector3, height: float, size: float, floor_probe: Callable) -> Vector3:
 var hit: Dictionary = floor_probe.call(point,size)
 if not hit.is_empty():point=hit.position
 return point+Vector3.UP*height*size

func step_onto_bark(animal: Node3D, rest_y: float) -> float:
 if transfer.headfirst:return _step_off_headfirst(animal,rest_y)
 var t: float = transfer.time if transfer.ascending else 1.-transfer.time
 var ground: Vector3 = transfer.ground+Vector3.UP*rest_y*animal.get_parent_node_3d().global_basis.x.length()
 var bark: Vector3 = transfer.bark
 var path := ground.lerp(bark,smoothstep(.03,.91,t))
 # Reach the trunk before lifting the haunches away from the ground.
 path.y = lerpf(ground.y,bark.y,smoothstep(.23,.97,t))
 var size := animal.global_basis.x.length()
 # Leave space for the muzzle as it sweeps past the trunk.
 path += (transfer.out*.046+Vector3.UP*.031)*size*sin(PI*t)
 animal.global_position = path
 base_y = ground.y
 for leg in legs:
  var start: float = (.49 if leg.hind else .018)+(.084 if leg.side>0 else 0.)
  var reach := smoothstep(start,start+(.38 if leg.hind else .43),t)
  var plant := smoothstep(.52,.97,reach)
  var normal := Vector3.UP.slerp(transfer.out,reach)
  var goal: Vector3 = leg.soil.lerp(leg.bark,reach)
  goal += normal*size*(.034*sin(PI*reach))
  var slide := 0. if leg.hind else smoothstep(.08,.38,t)*(1.-smoothstep(.66,.96,t))
  _transfer_paw(leg,goal,normal,reach,plant,sin(PI*reach),slide)
 return t

# Reach the soil with the forefeet while the hind feet take a lower grip.
# Plant each pad at a sampled location between swings as the hips come down.
func _step_off_headfirst(animal: Node3D, rest_y: float) -> float:
 var t: float = transfer.time
 var size := animal.global_basis.x.length()
 var ground: Vector3 = transfer.ground+Vector3.UP*rest_y*animal.get_parent_node_3d().global_basis.x.length()
 var bark: Vector3 = transfer.bark
 var path := bark.lerp(ground,smoothstep(.215,1.,t))
 path.y = lerpf(ground.y,bark.y,pow(1.-smoothstep(.105,.72,t),1.38))
 animal.global_position = path
 base_y = ground.y
 for leg in legs:
  # Move diagonal pairs out in sequence. One hind foot supports the
  # chest until the first forepaw lands, then the forepaws take the load.
  var early: bool = leg.early
  var lower := 0.
  var touch := 0.
  var step := 0.
  if leg.hind:
   lower = smoothstep(.04,.24,t) if early else smoothstep(.235,.425,t)
   touch = smoothstep(.416,.60,t) if early else smoothstep(.54,.72,t)
  else:
   touch = smoothstep(.16,.365,t) if early else smoothstep(.285,.475,t)
   step = smoothstep(.455,.61,t) if early else smoothstep(.605,.76,t)
  var exit := smoothstep(.72,.88,t) if early else smoothstep(.875,.995,t)
  var goal: Vector3 = leg.bark.lerp(leg.lower,lower).lerp(leg.first,touch)
  goal = goal.lerp(leg.second,step).lerp(leg.soil,exit)
  var normal: Vector3 = leg.normal.slerp(Vector3.UP,touch)
  var lift := absf(sin(PI*(lower+touch+step+exit)))
  goal += normal*size*(.041*lift)
  var grip := (1.-touch)*(1.-lift)
  _transfer_paw(leg,goal,normal,1.-touch,grip,lift,1.)
 return 1.-smoothstep(0.,1.,t)

func _transfer_paw(leg: Dictionary, goal: Vector3, normal: Vector3, reach: float,
                   plant: float, lift: float, load_weight: float) -> void:
 var socket: Node3D = leg.socket
 var body := socket.get_parent_node_3d()
 var point := body.to_local(goal)
 var extension: Vector3 = point-leg.base
 socket.position = leg.base+Vector3(extension.x*.32,0,extension.z*.44)
 # Glide at the shoulder or hip to keep the loaded wrist planted without
 # changing the length of either limb segment.
 var arm := point-socket.position
 var span: float = leg.hinge.position.length()+leg.palm.position.length()
 var slide := clampf(arm.length()-.985*span,0.,.026)
 socket.position += arm.normalized()*slide*load_weight
 var axis := body.global_basis.orthonormalized().transposed()*normal
 var hand := Basis(Quaternion(Vector3.UP,axis))*Basis(Vector3.UP,leg.side*(-.48 if leg.hind else -.18)*reach)
 hand *= Basis(Vector3.RIGHT,.19*plant)
 leg.digits.rotation.x = .22*lift-.10*plant
 leg.knuckles.rotation.x = -.54*plant
 if leg.thumb:leg.thumb.rotation.y=leg.side*(.38*lift-.46*plant)
 _solve(leg,point,hand)
 _curl_hallux(leg,reach*plant,reach*lift,_transfer_bark if reach>.88 else Callable())

func _transfer_bark(point: Vector3) -> Dictionary:
 var tree: Dictionary = transfer.tree
 var surface := WoodlandWorld.bark_point(tree,point,0.)
 var radial := WoodlandWorld.trunk_local_point(tree,surface)
 radial.y = 0.
 return {"position":surface,"normal":tree.basis*radial.normalized()}

# Pass the loaded palms to the first stride so ending the turn onto
# the trunk doesn't move every foot to a new place in one frame.
func finish_transfer(animal: Node3D) -> void:
 var up: bool = transfer.ascending
 facing_down = false
 turn_time = -1.
 turn_wait = 0.
 prior_origin = animal.get_parent_node_3d().global_position if up else Vector3.INF
 last_phase = NAN
 last_heading = NAN
 bark_cycle = .08
 bark_direction = Vector3.FORWARD
 bark_axis = Vector3.FORWARD
 bark_effort = 0.
 bark_reaching = 0
 for leg in legs:
  leg.contact = leg.bark if up else leg.soil
  leg.normal = transfer.out if up else Vector3.UP
  leg.stance = true
  if not up:
   leg.digits.rotation.x = 0.
   leg.knuckles.rotation.x = 0.
   if leg.thumb:leg.thumb.rotation = Vector3.ZERO
   if leg.thumb_tip:leg.thumb_tip.rotation.z = 0.
 transfer.clear()

# A short reverse step still backs down. On a longer descent the pilot
# holds the capsule on the trunk while the animal walks its feet around it.
func turn_on_trunk(delta: float, command: float, room: bool) -> bool:
 var toward := command if facing_down else -command
 if turn_time<0.:
  turn_wait = turn_wait+delta if toward>.035 and (room or facing_down) else 0.
  if turn_wait<.12:return false
  turn_time = 0.
  for leg in legs:
   leg.start_grip = leg.palm.global_position
   leg.start_normal = leg.palm.global_basis.orthonormalized().y
 turn_time = move_toward(turn_time,0. if toward<-.035 else 1.,delta/1.38)
 return true

func trunk_angle() -> float:
 var fraction := smoothstep(0.,1.,maxf(0.,turn_time))
 return PI*(1.-fraction if facing_down else fraction)

# Plan each purchase in the trunk frame, independently of the torso turning
# above it. Each paw swings for less than two beats of a four-beat cycle.
func _pivot_grip(leg: Dictionary, animal: Node3D, probe: Callable, size: float) -> void:
 var order := 1 if leg.hind else 0
 if (leg.side>0.)==leg.hind:order += 2
 var beat := 21.*turn_time-order
 var step := clampi(floori(beat/4.),0,4)
 var swing := smoothstep(0.,1.8,beat-4.*step)
 var start := (4.*step+order-1.1)/21.
 var finish := 1. if step==4 else start+4./21.
 var at := lerpf(start,finish,swing)
 var angle := PI*(1.-smoothstep(0.,1.,at) if facing_down else smoothstep(0.,1.,at))
 var direction := Basis(Vector3.UP,angle-trunk_angle())
 var reach := Vector3(leg.side*.093,0.,.088 if leg.hind else -.156)
 # Place the last grip at the start of the next climbing stroke.
 if step==4:
  var phase := (.5 if leg.side>0. else 0.)+(.26 if leg.hind else 0.)
  var next: float = leg.rest.z-(.003 if leg.hind else .029)+.218*(minf(.74,phase)-.37)
  reach.z = lerpf(reach.z,next,swing)
 var world := animal.to_global(direction*reach)
 var hit: Dictionary = probe.call(world)
 var up: Vector3 = hit.normal
 var pad: Vector3 = hit.position+up*.021*size
 if step==0:
  pad = leg.start_grip.lerp(pad,swing)
  up = leg.start_normal.slerp(up,swing)
 var lift := sin(PI*swing)
 leg.contact = pad if lift<.001 else Vector3.INF
 leg.normal = up
 var target := animal.to_local(pad+up*(.028*size*lift))
 var normal := animal.global_basis.orthonormalized().transposed()*up
 _grip(leg,target,normal,lift,_bark_aperture(swing),direction,probe)

# Hold the loaded palms in world space, even on sloping or tapered trunks.
# Local +Y is the outward bark normal. Local -Z follows the head.
func climb(animal: Node3D, delta: float, phase: float, probe: Callable) -> int:
 var size := animal.global_basis.x.length()
 var frame := animal.global_basis.orthonormalized()
 var origin := animal.get_parent_node_3d().global_position
 var grip := 1.0
 var offset := -.14*size/animal.scale.x
 if probe.is_valid():
  var center: Dictionary = probe.call(origin)
  offset = (center.position-origin).dot(frame.y)
  grip = center.grip
  base_y = center.get("base_y",-INF)
 animal.position.y = (offset/size-.029)*animal.scale.x*grip
 var travel := Vector3.ZERO
 if prior_origin.is_finite():
  travel = frame.transposed()*(origin-prior_origin)/size
  travel.y = 0
 prior_origin = origin
 if turn_time>=0. and probe.is_valid():
  bark_effort = 0.
  for leg in legs:_pivot_grip(leg,animal,probe,size)
  if turn_time==1. or turn_time==0.:
   # Cancelling returns to the same four contacts and stride phase.
   if turn_time==1.:
    facing_down = not facing_down
    bark_direction = Vector3.FORWARD
    bark_axis = Vector3.FORWARD
    bark_cycle = 0.
   turn_time = -1.
   turn_wait = 0.
   last_phase = phase
  return _bark_contacts(size,grip>=.999)
 if travel.length_squared()>.000001:
  bark_direction = travel.normalized()
 bark_effort = move_toward(bark_effort,smoothstep(.015,.12,travel.length()/maxf(delta,.001)),delta*9.0)
 # Reverse the stroke along the same axis when backing down. Flipping
 # the axis instead would jump each reaching paw across its whole step.
 var reverse := bark_direction.dot(bark_axis)<0.
 bark_axis = bark_axis.slerp(-bark_direction if reverse else bark_direction,minf(1.,delta*12.))
 var step_length := .218
 if is_finite(last_phase):
  var advance := absf(phase-last_phase)*.46/(animal.scale.x*step_length)
  bark_cycle = fposmod(bark_cycle+(-advance if reverse else advance),1.0)
 last_phase = phase
 var duty := .74
 for leg in legs:
  var step := fposmod(bark_cycle+(.50 if leg.side>0 else 0.)+(.26 if leg.hind else 0.),1.)
  var swing := clampf((step-duty)/(1.-duty),0.,1.)
  var lift := sin(PI*swing)*bark_effort
  var sweep := minf(step,duty)-.5*duty-smoothstep(0.,1.,swing)*duty
  var rest: Vector3 = leg.rest
  var target := rest-bark_axis*step_length*sweep
  target.z -= .003 if leg.hind else .029
  target.x = leg.side*(.093 if leg.hind else .100)+target.x-rest.x
  var world := animal.to_global(target)
  var normal := Vector3.UP
  var stance := swing<=0.0 or bark_effort<.01
  if not stance or grip<.999 or leg.contact.distance_to(world)>.10*size:
   leg.contact = Vector3.INF
  if leg.contact.is_finite():
   target = animal.to_local(leg.contact)
   normal = frame.transposed()*leg.normal
  elif probe.is_valid() and grip>.001:
   var bark: Dictionary = probe.call(world)
   var pad: Vector3 = bark.position+bark.normal*size*.021
   target = target.lerp(animal.to_local(pad),grip)
   normal = Vector3.UP.lerp(frame.transposed()*bark.normal,grip).normalized()
   if stance and grip>=.999:
    leg.contact = pad
    leg.normal = bark.normal
  else:
   target.y = .050
  target += normal*.026*lift*lift
  var aperture := _bark_aperture(swing) if not stance else 0.
  _grip(leg,target,normal,lift,aperture,Basis.IDENTITY,probe if grip>=.999 else Callable())
 return _bark_contacts(size,probe.is_valid() and grip>=.999)

func _bark_contacts(size: float, attached: bool) -> int:
 if not attached:
  bark_reaching = 0
  return 0
 var landed := 0
 for index in legs.size():
  var leg := legs[index]
  var mask := 1<<index
  if not leg.contact.is_finite():
   bark_reaching |= mask
  elif (bark_reaching & mask)!=0 and leg.palm.global_position.distance_to(leg.contact)<.008*size:
   landed |= mask
   bark_reaching &= ~mask
 return landed

static func _bark_aperture(swing: float) -> float:
 # Spread the digits even during a slow reach, then close onto the bark.
 return smoothstep(0.,.23,swing)*(1.-smoothstep(.73,1.,swing))

func _grip(leg: Dictionary, target: Vector3, normal: Vector3, lift: float, aperture: float, direction: Basis,
           probe: Callable) -> void:
 var socket: Node3D = leg.socket
 var body := socket.get_parent_node_3d().transform
 # Reach from the shoulder, with the elbows and knees remaining flexed.
 var reach := body.affine_inverse()*target
 socket.position = leg.base+Vector3((reach.x-leg.base.x)*.34,0,(reach.z-leg.base.z)*.49)
 if turn_time>=0.:
  var arm := reach-socket.position
  var span: float = leg.hinge.position.length()+leg.palm.position.length()
  socket.position += arm.normalized()*clampf(arm.length()-.99*span,0.,.024)
 var spread := -.48 if leg.hind else -.18
 var hand := Basis(Quaternion(Vector3.UP,normal))*direction*Basis(Vector3.UP,leg.side*spread)
 # Unhook the tips before bringing the wrist up to its next purchase.
 var close := 1.-aperture
 # Raise the wrist as the claws hook into the surface. Keep the pad
 # anchored while the last phalanges open for the next stroke.
 hand *= Basis(Vector3.RIGHT,.19+.12*lift)
 leg.digits.rotation.x = lerpf(.19,-.10,close)
 leg.knuckles.rotation.x = -.54*close
 if leg.thumb:
  leg.thumb.rotation = Vector3(0.,leg.side*lerpf(.42,-.46,close),leg.side*.047*close)
 _solve(leg,reach,body.basis.inverse()*hand)
 _curl_hallux(leg,close,aperture,probe)

static func _curl_hallux(leg: Dictionary, close: float, aperture: float, probe: Callable) -> void:
 var tip: Node3D = leg.thumb_tip
 if not tip:return
 # Let the claws hook first, then finish closing the opposing pad.
 var angle := .93*smoothstep(.49,.99,close)-.24*aperture
 var side: float = leg.side
 if probe.is_valid() and angle>0.:
  angle = _fit_hallux_to_bark(tip,leg.thumb_pad.position,side,angle,probe)
 tip.rotation.z = side*angle

static func _fit_hallux_to_bark(tip: Node3D, pad: Vector3, side: float, angle: float, probe: Callable) -> float:
 var base := tip.get_parent_node_3d().global_transform
 var joint := base*tip.position
 var clearance := .002*base.basis.x.length()
 var point := joint+base.basis*pad.rotated(Vector3.BACK,side*angle)
 if _hallux_clears_bark(point,probe,clearance):return angle
 # Back off the last joint if the pad has reached the bark. The wrist
 # and the base of the toe stay planted throughout the adjustment.
 var open := -.56
 var closed := angle
 for sample in 6:
  var trial := .5*(open+closed)
  point = joint+base.basis*pad.rotated(Vector3.BACK,side*trial)
  if _hallux_clears_bark(point,probe,clearance):open = trial
  else:closed = trial
 return open

static func _hallux_clears_bark(point: Vector3, probe: Callable, clearance: float) -> bool:
 var surface: Dictionary = probe.call(point)
 return (point-surface.position).dot(surface.normal)>=clearance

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
