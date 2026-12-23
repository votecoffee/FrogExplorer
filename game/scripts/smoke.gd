extends Node

var failures=[]
var checks=[]
func check(condition,message):
 checks.append({"check":message,"passed":bool(condition)})
 if not condition:failures.append(message)

func wait(seconds=.15):
 await get_tree().create_timer(seconds).timeout

func check_crawl(game):
 var p:FrogPilot=game.pilot
 var controls:ExplorerControls=game.controls
 var key=InputEventKey.new();key.keycode=KEY_W;key.physical_keycode=KEY_W;key.pressed=true
 var pad=InputEventJoypadButton.new();pad.device=42;pad.button_index=JOY_BUTTON_DPAD_UP;pad.pressed=true
 controls.device=42
 for press in [key,pad]:
  var label="Keyboard" if press==key else "D-pad"
  p.reset_position();await wait(.18)
  Input.parse_input_event(press);await wait(.18)
  var early=absf(p.velocity.z);var cadence=p.player.speed_scale
  await wait(.70)
  var cruising=absf(p.velocity.z)
  check(early>.05 and early<.25 and absf(cruising-.52)<.055,label+" crawl ramps from rest to full speed")
  check(p.current_clip=="Slow_Walk" and p.player.speed_scale>cadence+.9,label+" crawl speeds up the walking cadence")

  var release=press.duplicate();release.pressed=false;Input.parse_input_event(release)
  await wait(.08)
  check(absf(p.velocity.z)>.05 and absf(p.velocity.z)<cruising-.06 and p.current_clip=="Slow_Walk",label+" release brakes while the frog is still walking")
  await wait(.22)
  check(absf(p.velocity.z)<.02 and p.current_clip=="Living_Idle",label+" crawl settles to idle")

 p.reset_position();await wait(.18)
 var axis=InputEventJoypadMotion.new();axis.device=42;axis.axis=JOY_AXIS_LEFT_Y
 axis.axis_value=-.5;Input.parse_input_event(axis);await wait(.48)
 var partial=absf(p.velocity.z)
 axis.axis_value=-1;Input.parse_input_event(axis);await wait(.72)
 check(partial>.12 and partial<.32 and absf(p.velocity.z)>.47,"Partial stick deflection gives a slower crawl")
 axis.axis_value=1;Input.parse_input_event(axis);await wait(.08)
 check(p.velocity.z<-.05 and p.velocity.z>-.45,"Reversing the stick brakes the forward crawl first")
 await wait(.27)
 check(p.velocity.z>.04 and p.velocity.z<.32,"Reversing the stick ramps speed in the new direction")
 axis.axis_value=0;Input.parse_input_event(axis);controls._find_device()

func check_folded_rest(p:FrogPilot):
 p.reset_position()
 await wait(.30)
 p.quiet_ground_time=FrogPilot.FOLDED_REST_DELAY-.05
 await wait(.24)
 check(p.current_clip==FrogPilot.FOLDED_REST and not p.foot_plant.standing,
  "The red-eyed tree frog folds after quiet ground idle")
 await wait(1.25)
 check(p.current_clip==FrogPilot.FOLDED_REST
  and p.player.current_animation_position>=p.player.get_animation(FrogPilot.FOLDED_REST).length-.02,
  "The folded rest pose holds after the transition")
 var move=InputEventKey.new();move.keycode=KEY_W;move.physical_keycode=KEY_W;move.pressed=true
 Input.parse_input_event(move);await wait(.20)
 check(p.current_clip=="Slow_Walk" and is_zero_approx(p.quiet_ground_time),
  "Walking opens the folded red-eyed tree frog")
 move=move.duplicate();move.pressed=false;Input.parse_input_event(move)
 p.reset_position()

func run(game):
 var p=game.pilot
 await wait(.25)
 if "--require-ros" in OS.get_cmdline_user_args():check(game.ros.connected,"Windows launcher starts a connected ROS bridge")
 check(p.is_on_floor(),"Spawn has physical ground contact")
 check(game.woodland.trees.size()>=20 and game.woodland.flies.size()>=12,"Woodland contains trees and catchable flies")
 for i in range(FrogPilot.SPECIES.size()):
  p.select_species(i);await wait(.05)
  var folded:bool=FrogPilot.SPECIES[i].file=="red_eye_original" and not p.model.get_meta("starter_model",false)
  check(p.player.get_animation_list().size()==(29 if folded else 28)
   and p.player.has_animation(FrogPilot.FOLDED_REST)==folded,"Animation clips load for "+FrogPilot.SPECIES[i].name)
  if folded:await check_folded_rest(p)
 check(p.species==FrogPilot.SPECIES.size()-1,"All registered species can be selected")
 check(FrogPilot.SPECIES[p.species].file=="american_toad","American toad is selectable")
 check(p.sound.stream==load("res://assets/audio/american_toad.wav"),"American toad loads its authored trill")
 game.controls.pending.append("next_frog");await wait(.08)
 check(game.character_picker.visible and p.species==FrogPilot.SPECIES.size()-1,"Character picker opens on the current frog")
 game.character_picker.close()
 p.select_species(FrogPilot.SPECIES.size()-1)
 var base_camera=game.camera_rig.view_mode
 for i in range(3):game.camera_rig.cycle()
 check(game.camera_rig.view_mode==base_camera,"Three camera modes cycle correctly")
 for button in [JOY_BUTTON_X,JOY_BUTTON_Y,JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
  game.controls.device=42;var event=InputEventJoypadButton.new();event.device=42;event.button_index=button;event.pressed=true;game.controls._input(event)
  check(game.controls.pending.size()>0,"Gamepad button maps: "+str(button));game.controls.pending.clear()
 game.controls._find_device()
 await check_crawl(game)
 game.camera_rig.view_mode=1;p.reset_position();await wait(.1)
 var steer_start=p.heading;game.controls.remote_move=Vector2(.8,0);game.controls.remote_aux=Vector2.ZERO;game.controls.remote_until=Time.get_ticks_msec()/1000.0+.3
 await wait(.15);check(angle_difference(steer_start,p.heading)<-.05,"Right stick direction on left control steers right in chase view")
 game.controls.remote_until=0;game.camera_rig.view_mode=0
 p.reset_position();await wait(.25);var y=p.position.y;p.request_action("jump");await wait(.12);check(p.position.y>y+.08,"Jump lifts the physical character")
 p.action_timer=0;p.position=Vector3(0,-.3,0);p.velocity=Vector3.ZERO;await wait(.12);check(p.mode=="SWIM","Entering pond switches to swimming")
 check(p.current_clip=="Water_Entry","Pond entry plays its transition clip")
 game.controls.remote_aux=Vector2(0,1);game.controls.remote_move=Vector2.ZERO;game.controls.remote_until=Time.get_ticks_msec()/1000.0+1
 var depth=p.position.y;await wait(.35);check(p.position.y<depth-.03,"Right-stick down dives below the surface")
 game.controls.remote_until=0
 await wait(.25);check(p.current_clip=="Swim","Water entry settles into swimming")
 p.position=game.woodland.spawn_point;p.velocity=Vector3.ZERO;await wait(.12)
 check(p.mode=="LAND" and p.current_clip=="Shore_Exit","Leaving the pond plays shore exit")
 await wait(.65);check(p.current_clip=="Living_Idle","Shore exit returns to the land idle")
 p.request_action("croak");p.position=Vector3(0,-.3,0);p.velocity=Vector3.ZERO;await wait(.12)
 check(p.current_clip=="Croak" and p.mode=="SWIM","Pond entry preserves an active croak")
 p.action_timer=0;p.mode="LAND";p.position=Vector3(0,-.3,0);await wait(.12)
 p.position=game.woodland.spawn_point;p.velocity=Vector3.ZERO;await wait(.12)
 check(p.current_clip=="Shore_Exit","Reversing a pond crossing replaces the transition")
 p.position=Vector3(0,-.3,0);p.velocity=Vector3.ZERO;await wait(.12);p.request_action("croak")
 check(p.current_clip=="Croak","Action buttons can interrupt a water transition")
 p.action_timer=0;p.mode="LAND";p.position=Vector3(0,-.3,0);await wait(.12);p.request_action("jump")
 var queued=p.swim_jump_pending
 for tick in range(95):
  await get_tree().physics_frame
  if p.jump_phase==FrogPilot.JumpPhase.FLIGHT:break
 check(queued and p.current_clip=="Big_Jump" and p.mode=="LAND","Jump interrupts water entry, rises, and jumps from the surface")
 for index in range(FrogPilot.SPECIES.size()):
  p.reset_position();p.select_species(index);await wait(.05)
  p.position=Vector3(0,-.3,0);p.velocity=Vector3.ZERO;await wait(.08)
  check(p.current_clip=="Water_Entry","Water entry clip plays for "+FrogPilot.SPECIES[index].name)
  p.position=game.woodland.spawn_point;p.velocity=Vector3.ZERO
  for tick in range(20):
   await get_tree().physics_frame
   if p.current_clip=="Shore_Exit" and p.is_on_floor():break
  check(p.current_clip=="Shore_Exit","Shore exit clip plays for "+FrogPilot.SPECIES[index].name)
 p.reset_position();await wait(.2)
 var tree=game.woodland.trees[0];p.position=tree.center+Vector3(0,0,tree.radius+.30);p.position.y=game.woodland.ground_height(p.position.x,p.position.z)+.01;p.grab_cooldown=0
 game.controls.remote_move=Vector2(0,-1);game.controls.remote_aux=Vector2.ZERO;game.controls.remote_until=Time.get_ticks_msec()/1000.0+3
 await wait(.5);check(p.mode=="CLIMB","Moving into trunk automatically engages climbing")
 if p.mode=="CLIMB":
  var height=p.position.y;game.controls.remote_aux=Vector2(.8,0);var angle=p.climb_angle;await wait(.4)
  check(p.position.y>height+.08,"Left-stick up climbs the trunk")
  check(absf(p.climb_angle-angle)>.1,"Right-stick strafe traverses around the trunk")
  var spine=p.skeleton.get_bone_global_pose(p.skeleton.find_bone("DEF-spine.003")).basis.get_rotation_quaternion()
  var back=(p.skeleton.global_basis*((spine*p.idle_spine_rotation.inverse())*Vector3.UP)).normalized()
  check(back.dot(p.facing_basis().y)>.70,"Climbing back faces outward from trunk")
  for index in range(FrogPilot.SPECIES.size()):
   p.select_species(index);await wait(.20)
   var rotation=p.skeleton.get_bone_global_pose(p.skeleton.find_bone("DEF-spine.003")).basis.get_rotation_quaternion()
   var facing=(p.skeleton.global_basis*((rotation*p.idle_spine_rotation.inverse())*Vector3.UP)).normalized()
   check(facing.dot(p.facing_basis().y)>.70,"Correct wall orientation: "+FrogPilot.SPECIES[index].name)
  p.request_action("jump");check(p.mode!="CLIMB","Jump detaches from the tree")
 game.controls.remote_until=0;p.reset_position();await wait(.2);p.action_timer=0
 var fly=game.woodland.flies[0];fly.home=p.eye_position()+Vector3(0,0,-.45);fly.respawn=0;await wait(.05)
 var count=p.flies_caught;p.request_action("catch_fly");await wait(.5);check(p.flies_caught==count+1,"Tongue action catches a nearby fly")
 p.action_timer=0;p.request_action("croak");check(p.current_clip=="Croak","A action plays croak")
 p.action_timer=0;p.request_action("silly");check(p.current_clip in FrogPilot.SILLY,"B action selects a silly animation")
 game.controls.remote_until=0;game.controls.velocity_until=0
 game.controls.accept_remote({"kind":"velocity","forward":.4,"ttl":.1});check(game.controls.velocity_active(),"ROS velocity command becomes active")
 await wait(.2);check(not game.controls.velocity_active(),"ROS velocity command expires without renewal")
 var path=ProjectSettings.globalize_path("res://../state/game_smoke.json")
 var report={"engine":Engine.get_version_info(),"checks":checks,"failures":failures,"gamepads":Input.get_connected_joypads(),"scope":"Windows game logic and injected SDL-style input; physical F710, Linux and Pi untested."}
 var file=FileAccess.open(path,FileAccess.WRITE);file.store_string(JSON.stringify(report,"\t"));file.close()
 print("FROG_SMOKE "+JSON.stringify(report));await game.shutdown(0 if failures.is_empty() else 1)
