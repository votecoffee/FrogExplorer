extends RefCounted
## Mesh-local paw centers and hinges. The textured skins face +Z.
const Contact := preload("res://scripts/woodland_canid_gait.gd")
const FootAudio := preload("res://scripts/playable_grazer.gd")
const Quills := preload("res://scripts/woodland_porcupine_quills.gd")
const RaccoonProbe := preload("res://scripts/woodland_raccoon_probe.gd")
const SkunkGrubbing := preload("res://scripts/woodland_skunk_grubbing.gd")
const GroundhogLookout := preload("res://scripts/woodland_groundhog_lookout.gd")
const BearStand := preload("res://scripts/woodland_bear_stand.gd")
const GROUNDHOG := 1
const PORCUPINE := 2
const BEAR := "black-bear"
const WALK := Vector4(0.,.50,.75,.25)
const FITS := {
 BEAR: {
  "fore":Vector4(.266,.355,-.328,.195),"hind":Vector4(.277,-.626,-.341,-.619),
  "head":Vector4(.210,.368,.430,.670),"tail":Vector4(.050,-.808,.010,-.936),
  "stride":Vector2(.86,1.22),"clearance":.092,"pace":Vector2(1.23,2.34),
  "fast":Vector4(0.,.50,.55,.05),"tone":.75,"waterline":.349,"skunk":false,
  "mouth":Vector3(0.,.214,.908),"nose":Vector3(0.,.255,.943),"chew":Vector2(.72,1.88),
 },
 "raccoon": {
  "fore":Vector4(.160,.582,-.229,.451),"hind":Vector4(.153,-.080,-.244,-.121),
  "head":Vector4(.193,.553,.478,.794),"tail":Vector4(.049,-.347,-.325,-.561),
  "stride":Vector2(.71,1.05),"clearance":.117,"pace":Vector2(1.29,2.17),
  "fast":Vector4(0.,.50,.50,0.),"tone":1.15,"waterline":.346,"skunk":false,
 },
 SkunkGrubbing.SOURCE: {
  "fore":Vector4(.168,.534,-.585,.399),"hind":Vector4(.184,-.161,-.573,-.203),
  "head":Vector4(-.196,.490,.433,.810),"tail":Vector4(-.268,-.457,-.373,-.554),
  "stride":Vector2(.66,.96),"clearance":.087,"pace":Vector2(1.34,2.27),
  "fast":Vector4(0.,.15,.51,.62),"tone":.97,"waterline":.283,"skunk":true,
 },
 "groundhog": {
  "fore":Vector4(.280,.474,-.661,.400),"hind":Vector4(.326,-.074,-.682,-.179),
  "head":Vector4(-.439,.629,.561,1.006),"tail":Vector4(-.511,-.61,-.84,-.99),
  "stride":Vector2(.53,.82),"clearance":.120,"pace":Vector2(1.35,2.68),
  "fast":Vector4(0.,.16,.54,.65),"tone":1.22,"waterline":.195,"skunk":false,
  "rodent":GROUNDHOG,"mouth":Vector3(0,-.526,1.03),"chew":Vector2(.99,2.8),
 },
 Quills.SOURCE: {
  "fore":Vector4(.183,.596,-.417,.462),"hind":Vector4(.176,-.068,-.409,-.168),
  "head":Vector4(-.205,.540,.490,.867),"tail":Vector4(-.212,-.426,-.311,-.699),
  "stride":Vector2(.55,.83),"clearance":.087,"pace":Vector2(1.77,2.73),
  "fast":Vector4(0.,.50,.68,.18),"tone":.91,"waterline":.326,"skunk":false,
  "rodent":PORCUPINE,"mouth":Vector3(0,-.240,.90),"chew":Vector2(.74,2.28),
 },
}

static var leaf_step: AudioStreamWAV
static var plant_bite: AudioStreamWAV
var visual: MeshInstance3D
var coat: ShaderMaterial
var voice: AudioStreamPlayer3D
var fit: Dictionary
var mesh_scale: float
var floor_y: float
var clock := 0.
var phase := 0.
var effort := 0.
var quick := 0.
var contacts := WALK
var reach := Vector4.ZERO
var lift := Vector4.ZERO
var curl := Vector4.ZERO
var chest := Vector2.ZERO
var tail := Vector2.ZERO
var head := Vector2.ZERO
var touch := -1
var stamp := false
var previous_stamp := 0.
var previous_rhythm := 0.
var forage := 0.
var warning := 0.
var rodent := 0
var bear := false
var bear_stand: BearStand
var bear_pose := Vector3.ZERO
var sit := 0.
var quill_power := 0.
var quills: Quills
var raccoon: RaccoonProbe
var skunk_dig: SkunkGrubbing
var lookout: GroundhogLookout
var chew_sound: AudioStreamPlayer3D
var chewing := false


func bind(model: MeshInstance3D, source: String) -> void:
 visual = model
 coat = model.material_override as ShaderMaterial
 fit = FITS[source]
 rodent = fit.get("rodent",0)
 bear = source==BEAR
 mesh_scale = model.basis.x.length()
 floor_y = model.mesh.get_aabb().position.y
 coat.set_shader_parameter(&"forager_fit",true)
 coat.set_shader_parameter(&"forager_front",fit.fore)
 coat.set_shader_parameter(&"forager_rear",fit.hind)
 coat.set_shader_parameter(&"forager_neck",fit.head)
 coat.set_shader_parameter(&"forager_tail",fit.tail)
 coat.set_shader_parameter(&"bear_fit",bear)
 tail.x = -.63 if fit.skunk else 0.
 coat.set_shader_parameter(&"forager_tail_pose",tail)
 if rodent!=0 or bear:
  coat.set_shader_parameter(&"rodent_form",rodent)
  coat.set_shader_parameter(&"forager_mouth",fit.mouth)
  if plant_bite==null:plant_bite = FootAudio.Rodent.Voice.synthesize(FootAudio.Rodent.CHEW,430)
  chew_sound = AudioStreamPlayer3D.new()
  chew_sound.name = "ForagerCrop"
  chew_sound.stream = plant_bite
  chew_sound.position = fit.mouth
  chew_sound.unit_size = .70
  chew_sound.max_distance = 4.1
  chew_sound.volume_db = -30. if bear else (-25. if rodent==GROUNDHOG else -27.)
  var chew: Vector2 = fit.chew
  chew_sound.pitch_scale = chew.x
  visual.add_child(chew_sound)
 if rodent==PORCUPINE:
  quills = Quills.new()
  quills.bind(model,fit.tail)
 if leaf_step==null:leaf_step = FootAudio._footfall(false)
 if bear:
  bear_stand = BearStand.new()
  bear_stand.bind(model,Vector3(0.,floor_y,fit.fore.y),leaf_step)
 voice = AudioStreamPlayer3D.new()
 voice.name = "ForagerPawContact"
 voice.stream = leaf_step
 voice.max_distance = 5.5
 voice.unit_size = .64
 visual.add_child(voice)
 if rodent==GROUNDHOG:
  lookout = GroundhogLookout.new()
  var fore: Vector4 = fit.fore
  lookout.bind(model,Vector3(fore.x,floor_y,fore.y),leaf_step)
 if source==RaccoonProbe.SOURCE:
  raccoon = RaccoonProbe.new()
  raccoon.bind(visual,fit.fore,floor_y,voice)
  coat.set_shader_parameter(&"raccoon_fit",true)
 if source==SkunkGrubbing.SOURCE:
  skunk_dig = SkunkGrubbing.new()
  skunk_dig.bind(visual,floor_y,fit.fore.y)


func sample(delta: float, distance: float, planted: bool, feeding: float, gesture: float,
  alert := Vector2.ZERO, swim := Vector2(0.,-1.), leap := Vector2.ZERO, lookout_age := -1.,
  quill_age := -1., quill_warning := -1.) -> void:
 clock += delta
 var skunk: bool = fit.skunk
 var speed := distance/(maxf(delta,.001)*mesh_scale)
 var ends: Vector2 = fit.pace
 var lengths: Vector2 = fit.stride
 var fast: Vector4 = fit.fast
 quick = move_toward(quick,smoothstep(ends.x,ends.y,speed) if planted else 0.,delta*4.6)
 effort = move_toward(effort,smoothstep(.024,.40,speed) if planted else 0.,delta*9.)
 var length := lerpf(lengths.x,lengths.y,quick)
 var advance := minf(.75,distance/(length*mesh_scale)) if planted else 0.
 var previous := phase
 var previous_contacts := contacts
 contacts = WALK.lerp(fast,quick)
 phase = fposmod(phase+advance,1.)
 var duty := lerpf(.71,.49,quick)
 var stationary := (1.-smoothstep(.06,.60,speed))*float(planted)
 var raised_paw := 0.
 if raccoon:raccoon.sample(delta,gesture*stationary)
 elif not skunk and rodent==0 and not bear:raised_paw = gesture*stationary
 if rodent==GROUNDHOG:
  lookout.sample(delta,lookout_age if stationary>.88 and swim.y<0. and alert.x<.05 else -1.)
  sit = move_toward(sit,maxf(lookout.height,alert.x*.92)*stationary,delta*(5.9 if stationary>.7 else 10.))
 if rodent==PORCUPINE:
  quills.sample(delta,quill_age,quill_warning,stationary>.76 and swim.y<0.)
  var raise := maxf(alert.x,quills.guard) if swim.y<0. else 0.
  quill_power = move_toward(quill_power,raise,delta*8.1)
 forage = skunk_dig.searching if skunk_dig else move_toward(forage,feeding*stationary,delta*7.)
 warning = move_toward(warning,alert.x,delta*(8.1 if alert.x>warning else 4.2))
 var new_stamp := alert.y*stationary*float(skunk)
 stamp = new_stamp<.02 and previous_stamp>=.02 and stationary>.75 and alert.x>.01
 previous_stamp = new_stamp
 var rhythm_rate := 2.65
 if rodent!=0 or bear:rhythm_rate = fit.chew.y
 var rhythm := fposmod(clock*rhythm_rate,1.)
 var target_paw := floori(clock*rhythm_rate)%2
 var dig := sin(PI*rhythm)*forage
 var makes_contact := not bear and not skunk and stationary>.70 and forage>.33 and previous_rhythm<.90 and rhythm>=.90
 var airborne := sin(PI*clampf((leap.x-.20)/.64,0.,1.))*leap.y
 var load := smoothstep(.0,.20,leap.x) if leap.x<.20 and leap.y==0. else 0.
 touch = -1
 for foot in 4:
  var front := foot<2
  var local_phase := fposmod(phase-contacts[foot],1.)
  var path := Contact.paw(local_phase,duty,length,float(fit.clearance)*(1.+.28*quick))*effort
  var crossing := fposmod(previous_contacts[foot]-previous,1.)
  if planted and advance>.00001 and crossing<=advance+previous_contacts[foot]-contacts[foot] and effort>.56:
   touch = foot
  if not planted:
   path = Vector3(.16*airborne if front else -.131*airborne,
    .143*airborne if front else .118*airborne,.47*airborne if front else -.44*airborne)
  if swim.y>=0.:
   var beat := TAU*(swim.x-.5*float(foot%2)-(.24 if not front else 0.))
   path = Vector3(.18*cos(beat),.064+.104*maxf(0.,sin(beat)),.31*sin(beat))*swim.y
  if front and skunk and new_stamp>0.:
   path += Vector3(.147,.195,.71)*new_stamp
  if foot==0:
   path += Vector3(.056,.162,.46)*raised_paw
  if foot==target_paw and forage>0. and rodent==0 and not bear and not skunk:
   var sweep := lerpf(-.042,.228,rhythm)
   path += Vector3(sweep*dig,.115*dig,.62*dig)
  if front and skunk_dig:path += skunk_dig.paths[foot]
  if front and raccoon:
   path = path.lerp(raccoon.paths[foot],raccoon.strength)
  reach[foot] = path.x
  lift[foot] = path.y
  curl[foot] = path.z
 chewing = (rodent!=0 or bear) and stationary>.78 and sit<.25 and forage>.38 and previous_rhythm<.78 and rhythm>=.78
 previous_rhythm = rhythm
 if makes_contact and rodent==0:touch = target_paw
 if stamp:touch = 0
 var sway := sin(TAU*phase)*effort
 var arch := .092*warning-.098*load
 chest = Vector2(.020*sway+.095*new_stamp-.055*forage-.070*load,.030*sway+arch)
 head = Vector2(.51*forage-.24*warning-.18*float(swim.y>=0.),.070*sway+.075*dig*(1.-2.*float(target_paw))+.14*raised_paw)
 if skunk:
  tail = Vector2(lerpf(-.63,.13,warning)-.12*forage+.050*sway,.07*sway)
  var feel := skunk_dig.paths[0].x-skunk_dig.paths[1].x
  chest.x -= .071*forage
  head = Vector2(.79*forage+.15*skunk_dig.inspecting-.24*warning-.18*float(swim.y>=0.),
   .070*sway-.25*feel)
  tail.y -= .31*feel
  coat.set_shader_parameter(&"skunk_grub_drop",.093*forage+.054*skunk_dig.inspecting)
 else:
  tail = Vector2(-.048*cos(clock*2.)+.18*airborne+.09*forage,.22*sway*(.37+.63*quick)+.05*sin(clock*2.3))
 if raccoon:
  var weight := raccoon.strength
  var shift := (raccoon.paths[0].x-raccoon.paths[1].x)*weight
  chest += Vector2(-.082*weight,-.016*weight)
  head += Vector2(.48*weight,.57*shift)
  tail.y -= .59*shift
  coat.set_shader_parameter(&"raccoon_paws",Vector4(
   raccoon.lateral.x,raccoon.lateral.y,raccoon.fingers.x,raccoon.fingers.y)*weight)
  if weight>.32:touch = -1
 if rodent==GROUNDHOG:
  head = Vector2(.46*forage-.12*warning,.055*sway+.085*sin(clock*7.3)*forage)
  coat.set_shader_parameter(&"groundhog_sit",sit)
  coat.set_shader_parameter(&"groundhog_watch",lookout.scan)
  coat.set_shader_parameter(&"groundhog_paw_sit",lookout.forelegs if lookout.age>=0. else Vector2(sit,sit))
 if rodent==PORCUPINE:
  chest += Vector2(.025,.048)*absf(sway)+Vector2(-.095,.073)*quills.guard
  head = Vector2(.41*forage+.13*quill_power+.19*quills.guard,.059*sway)
  tail = Vector2(.18*quill_power+.30*quills.guard+.052*sway,quills.sweep+.075*sway)
  quills.pose(quill_power,chest,tail)
 if bear:
  var huff := alert.y
  chest.x -= .233*forage+.052*huff
  head = Vector2(.78*forage+.18*huff-.16*warning-.16*float(swim.y>=0.),.064*sway)
  tail = Vector2.ZERO
  bear_pose = Vector3(.043*sway,.272*forage,.72*huff+.48*forage*pow(sin(PI*rhythm),2.))
  coat.set_shader_parameter(&"bear_pose",bear_pose)
  coat.set_shader_parameter(&"bear_stand",bear_stand.posture)
  bear_stand.sound_at(bear_muzzle())
 if rodent!=0 or bear:
  var opening := forage*(1.-sit)*pow(sin(PI*rhythm),2.)
  coat.set_shader_parameter(&"forager_chew",opening)
  if chewing and visual.is_visible_in_tree():
   if bear:chew_sound.position = bear_muzzle()
   chew_sound.play()
 coat.set_shader_parameter(&"forager_reach",reach)
 coat.set_shader_parameter(&"forager_lift",lift)
 coat.set_shader_parameter(&"forager_curl",curl)
 coat.set_shader_parameter(&"forager_chest",chest)
 coat.set_shader_parameter(&"forager_head",head)
 coat.set_shader_parameter(&"forager_tail_pose",tail)


## Model-space snout point follows the same forehead bend as the shader.
func bear_muzzle() -> Vector3:
 var landmark: Vector4 = fit.head
 var nose: Vector3 = fit.nose
 var hinge := Vector2(landmark.x,landmark.y)
 var plane := (Vector2(nose.y+chest.x,nose.z)-hinge).rotated(head.x)+hinge
 var yaw := Vector2(bear_pose.x,plane.y-hinge.y).rotated(head.y)
 var point := Vector3(yaw.x,plane.x-bear_pose.y,yaw.y+hinge.y)
 return bear_stand.muzzle_at(point) if bear_stand else point


func paw_at(foot: int) -> Vector3:
 var joint: Vector4 = fit.fore if foot<2 else fit.hind
 var side := -1. if foot%2==0 else 1.
 return visual.to_global(Vector3(side*joint.x,floor_y+lift[foot],joint.y+reach[foot]))


func footfall(dig_ground := Callable()) -> void:
 if skunk_dig:skunk_dig.play_contact(dig_ground)
 if touch<0 or not visual.is_visible_in_tree():return
 voice.global_position = paw_at(touch)
 voice.pitch_scale = float(fit.tone)*lerpf(.96,1.09,quick)*(.82 if stamp else 1.)
 voice.volume_db = -24.5 if stamp else lerpf(-35.,-29.,quick)+6.*float(bear)
 voice.play()
