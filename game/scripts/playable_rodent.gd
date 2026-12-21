extends RefCounted
## Player input drives the same eleven bones and food island as the bank and cover NPCs.
const Rodent = preload("res://scripts/woodland_rodent.gd")
const CALL_DURATION := .53
const KUK := {
 "syllables":[[.0,.069,1610,2570,920],[.119,.063,1560,2360,880],[.257,.18,1700,1640,660]],
 "harmonics":Vector4(.55,.22,.085,.03),"roughness":.38,"flutter":52.,
}

var rig := Rodent.new()
var time := 0.
var cycle := 0.
var effort := 0.
var feeding := 0.
var look := 0.
var last_heading := NAN

func mount(chip: bool) -> Dictionary:
 var root := Node3D.new()
 root.name = "EasternChipmunk" if chip else "EasternGraySquirrel"
 if not rig.fit(root,chip):
  root.free()
  return {}
 rig.pose(0.,0.,0.,0.,0.)
 return {"node":root,"head":rig.head,"feet":rig.feet,"tail":rig.tail}

func animate(delta: float, movement: Vector3, mode: String, jumping: bool, jump: float,
  climb: float, swim: Vector3, action: String, remaining: float, heading: float) -> void:
 time += delta
 var chip := rig.chip
 var size := .61 if chip else 1.
 var climbing := mode=="CLIMB"
 var swimming := mode=="SWIM"
 var turn := 0.
 if is_finite(last_heading):
  turn = clampf(angle_difference(last_heading,heading)/maxf(.001,delta*6.),-1.,1.)
 last_heading = heading
 rig.turn = lerpf(rig.turn,turn,1.-exp(-delta*16.))
 var speed := Vector2(movement.x,movement.z).length()/rig.actor.scale.x
 var pace := smoothstep(.006,.13,speed)
 var scrambling := climbing or swimming or jumping
 if climbing:
  pace = clampf(absf(wrapf(climb-cycle,-.5,.5))/maxf(delta,.001),0.,1.)
  cycle = climb
 elif swimming:
  cycle = swim.x
  pace = swim.y*float(speed>.06)
 elif not jumping:
  rig.cycle_distance = maxf(.16*size,speed/(7.4 if chip else 5.6))
  cycle = fposmod(cycle+speed*delta/rig.cycle_distance,1.)
 effort = move_toward(effort,pace,delta*10.)
 var release := .31 if rig.pouch else .17
 var feed := action=="Wildlife_Feed" and remaining>release and not scrambling and speed<.15
 feeding = move_toward(feeding,float(feed),delta*5.4)
 var voice := 0.
 if action=="Wildlife_Call" and remaining>0.:
  if chip:
   var elapsed := CALL_DURATION-remaining
   for syllable in Rodent.CHIRP.syllables:
    var age: float = elapsed-float(syllable[0])
    var length := float(syllable[1])
    var nod := smoothstep(0.,.018,age)*(1.-smoothstep(length*.53,length+.026,age))
    voice = maxf(voice,nod)
  else:
   voice = pulse(remaining,CALL_DURATION)
 var flick := pulse(remaining,.94) if action=="Wildlife_TailFlick" else 0.
 var peek := pulse(remaining,1.16) if action=="Wildlife_Lookout" else 0.
 look = move_toward(look,peek*(1.-pace) if not scrambling else 0.,delta*5.)
 var sit := maxf(feeding,look*.86)
 var push := sin(PI*clampf(jump/.20,0.,1.)) if jump<.20 else smoothstep(.80,.87,jump)*(1.-smoothstep(.87,1.,jump))
 rig.pose(time,cycle,0. if scrambling else effort,sit,push,0.,feeding>.01)
 if not chip:
  rig.skeleton.set_bone_pose_scale(rig.nut.bone,Vector3.ONE*maxf(.0001,smoothstep(.38,.88,feeding)))
 elif look>feeding:
  rig.skeleton.set_bone_pose_scale(rig.nut.bone,Vector3.ONE*.0001)
 if rig.pouch:
  var packing := action=="Wildlife_Feed" and remaining>0. and not scrambling and speed<.15
  rig.pouch.sample(delta,Rodent.ChipmunkPouch.FEED_TIME-remaining if packing else INF)
 if climbing or swimming:
  # Reach with diagonal pairs on bark. The wider return stroke clears the chest in water.
  for i in 4:
   var side := -1. if i<2 else 1.
   var foot := rig.feet[i]
   var a := cycle*TAU+PI*float(i in [1,2])
   foot.position.z += size*.044*effort*sin(a)
   foot.position.y += size*effort*.022*maxf(0.,cos(a))
   foot.rotation.x += .65*effort*sin(a)
   if swimming:foot.position.x += side*.024*size*effort*(1.-cos(a))
 if jumping:
  var arch := sin(PI*clampf((jump-.20)/.64,0.,1.))
  for i in 4:
   var front := i%2==0
   var foot := rig.feet[i]
   foot.position += Vector3(0,.026 if front else .043,-.033 if front else .044)*arch*size
   foot.rotation.x += (.42 if front else -.43)*arch
  rig.tail.rotation.x += .28*arch
 if swimming:rig.head.rotation.x += .34
 rig.head.rotation.x += voice*(.21+.085*sin(remaining*52.))+.12*look
 rig.head.rotation.y += look*.61*sin(remaining*7.)
 rig.chest.rotation.x += .072*voice
 rig.tail.rotation.y += flick*.66*sin(remaining*(25. if chip else 16.))
 rig.tail.rotation.x -= .38*flick
 rig.brush.position = rig.tail.position+rig.tail.basis*(rig.rest[rig.brush]-rig.rest[rig.tail])
 rig.brush.rotation = rig.tail.rotation+Vector3(.10*sin(time*5.),flick*.32*sin(remaining*19.-.8),.1*sin(time*3.))

static func pulse(left: float, duration: float) -> float:
 return smoothstep(0.,.13,left)*smoothstep(0.,.13,duration-left)
