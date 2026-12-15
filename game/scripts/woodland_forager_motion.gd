extends RefCounted
## Mesh-local paw centers and hinges. The textured skins face +Z.
const Contact := preload("res://scripts/woodland_canid_gait.gd")
const FootAudio := preload("res://scripts/playable_grazer.gd")
const WALK := Vector4(0.,.50,.75,.25)
const FITS := {
 "raccoon": {
  "fore":Vector4(.160,.582,-.229,.451),"hind":Vector4(.153,-.080,-.244,-.121),
  "head":Vector4(.193,.553,.478,.794),"tail":Vector4(.049,-.347,-.325,-.561),
  "stride":Vector2(.71,1.05),"clearance":.117,"pace":Vector2(1.29,2.17),
  "fast":Vector4(0.,.50,.50,0.),"tone":1.15,"waterline":.346,"skunk":false,
 },
 "striped-skunk": {
  "fore":Vector4(.168,.534,-.585,.399),"hind":Vector4(.184,-.161,-.573,-.203),
  "head":Vector4(-.196,.490,.433,.810),"tail":Vector4(-.268,-.457,-.373,-.554),
  "stride":Vector2(.66,.96),"clearance":.087,"pace":Vector2(1.34,2.27),
  "fast":Vector4(0.,.15,.51,.62),"tone":.97,"waterline":.283,"skunk":true,
 },
}

static var leaf_step: AudioStreamWAV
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


func bind(model: MeshInstance3D, source: String) -> void:
 visual = model
 coat = model.material_override as ShaderMaterial
 fit = FITS[source]
 mesh_scale = model.basis.x.length()
 floor_y = model.mesh.get_aabb().position.y
 coat.set_shader_parameter(&"forager_fit",true)
 coat.set_shader_parameter(&"forager_front",fit.fore)
 coat.set_shader_parameter(&"forager_rear",fit.hind)
 coat.set_shader_parameter(&"forager_neck",fit.head)
 coat.set_shader_parameter(&"forager_tail",fit.tail)
 tail.x = -.63 if fit.skunk else 0.
 coat.set_shader_parameter(&"forager_tail_pose",tail)
 if leaf_step==null:leaf_step = FootAudio._footfall(false)
 voice = AudioStreamPlayer3D.new()
 voice.name = "ForagerPawContact"
 voice.stream = leaf_step
 voice.max_distance = 5.5
 voice.unit_size = .64
 visual.add_child(voice)


func sample(delta: float, distance: float, planted: bool, feeding: float, gesture: float,
  alert := Vector2.ZERO, swim := Vector2(0.,-1.), leap := Vector2.ZERO) -> void:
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
 var raised_paw := gesture*stationary if not skunk else 0.
 forage = move_toward(forage,feeding*stationary,delta*7.)
 warning = move_toward(warning,alert.x,delta*(8.1 if alert.x>warning else 4.2))
 var new_stamp := alert.y*stationary
 stamp = new_stamp<.02 and previous_stamp>=.02 and stationary>.75 and alert.x>.01
 previous_stamp = new_stamp
 var rhythm := fposmod(clock*(3.6 if skunk else 2.65),1.)
 var target_paw := floori(clock*(3.6 if skunk else 2.65))%2
 var dig := sin(PI*rhythm)*forage
 var makes_contact := stationary>.70 and forage>.33 and previous_rhythm<.90 and rhythm>=.90
 previous_rhythm = rhythm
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
  if foot==target_paw and forage>0.:
   var sweep := lerpf(.23,-.12,rhythm) if skunk else lerpf(-.042,.228,rhythm)
   path += Vector3(sweep*dig,.115*dig,.62*dig)
  reach[foot] = path.x
  lift[foot] = path.y
  curl[foot] = path.z
 if makes_contact:touch = target_paw
 if stamp:touch = 0
 var sway := sin(TAU*phase)*effort
 var arch := .092*warning-.098*load
 chest = Vector2(.020*sway+.095*new_stamp-.055*forage-.070*load,.030*sway+arch)
 head = Vector2(.51*forage-.24*warning-.18*float(swim.y>=0.),.070*sway+.075*dig*(1.-2.*float(target_paw))+.14*raised_paw)
 if skunk:
  tail = Vector2(lerpf(-.63,.13,warning)-.12*forage+.050*sway,.07*sway)
 else:
  tail = Vector2(-.048*cos(clock*2.)+.18*airborne+.09*forage,.22*sway*(.37+.63*quick)+.05*sin(clock*2.3))
 coat.set_shader_parameter(&"forager_reach",reach)
 coat.set_shader_parameter(&"forager_lift",lift)
 coat.set_shader_parameter(&"forager_curl",curl)
 coat.set_shader_parameter(&"forager_chest",chest)
 coat.set_shader_parameter(&"forager_head",head)
 coat.set_shader_parameter(&"forager_tail_pose",tail)


func paw_at(foot: int) -> Vector3:
 var joint: Vector4 = fit.fore if foot<2 else fit.hind
 var side := -1. if foot%2==0 else 1.
 return visual.to_global(Vector3(side*joint.x,floor_y+lift[foot],joint.y+reach[foot]))


func footfall() -> void:
 if touch<0 or not visual.is_visible_in_tree():return
 voice.global_position = paw_at(touch)
 voice.pitch_scale = float(fit.tone)*lerpf(.96,1.09,quick)*(.82 if stamp else 1.)
 voice.volume_db = -24.5 if stamp else lerpf(-35.,-29.,quick)
 voice.play()
