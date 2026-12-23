extends RefCounted

const Forms = preload("res://scripts/woodland_forms.gd")
const SPECIES := &"TawnyCottongrass"
enum Stage { FLOWERING, TAWNY, RIPE }
const SHEATH := Color("#778755")
const BLADE := Color("#6d8348")
const SCALE := Color("#797152")
const SEED := Color("#755037")
const FILAMENT := -1.46

static func shoot(stage: Stage, skin: Material) -> ArrayMesh:
 var rng := RandomNumberGenerator.new()
 rng.seed = 76955+int(stage)*353
 var surface := Forms.start()
 var height := [.48,.58,.66][stage] as float
 var lean := Vector3(.050,.0,-.033)
 var crown := Vector3.UP*height+lean
 var foot := Vector3.DOWN*.008
 var middle := foot.lerp(crown,.46)-lean*.19
 var shoulder := foot.lerp(crown,.78)-lean*.13
 Forms.tube(surface,[foot,middle,shoulder,crown],[.0018,.00158,.00118,.00085],
  SHEATH,5,1.0,.04)
 for leaf in 4:
  var joint := foot+Vector3.UP*(.025+.027*leaf) if leaf<3 else middle
  var direction := _radial(float(leaf)*2.399963+.44)
  var sheath_height := .044 if leaf==3 else .025
  Forms.tube(surface,[joint-Vector3.UP*sheath_height,joint,joint+Vector3.UP*.004],
   [.0029,.0023,.00185],SHEATH.darkened(.17 if leaf==0 else .0),5,1.0,.03)
  var length := rng.randf_range(.17,.29)
  _blade(surface,joint,direction,length,length*rng.randf_range(.51,.80),rng.randf_range(.0026,.0040),
   BLADE.lightened(rng.randf_range(-.12,.11)))
 for bract in 3:
  var ray := _radial(float(bract)*2.46+.32)
  var reach := [.115,.074,.048][bract] as float
  _blade(surface,crown+ray*.002,ray,reach,reach*(.43 if bract<2 else -.26),.0028,
   BLADE.lightened(.07))
 for index in 5:
  var angle := float(index)*2.399963+rng.randf_range(-.14,.14)
  var ray := _radial(angle)
  var stalk := crown+ray*rng.randf_range(.003,.007)+Vector3.UP*rng.randf_range(.003,.011)
  var axis := (Vector3.UP+ray*rng.randf_range(.23,.83)).normalized()
  Forms.tube(surface,[crown,stalk],[.00073,.00039],SHEATH,4,1.0,.02)
  _spike(surface,stalk,axis,stage,rng)
 surface.set_material(skin)
 return Forms.finish(surface)

static func _radial(angle: float) -> Vector3:
 return Vector3(cos(angle),0,sin(angle))

static func _blade(surface: SurfaceTool, base: Vector3, direction: Vector3, reach: float,
 rise: float, width: float, tone: Color) -> void:
 var across := direction.cross(Vector3.UP)
 var previous := PackedVector3Array()
 for row in 9:
  var t := float(row)/8.0
  var middle := base+direction*reach*pow(t,1.52)+Vector3.UP*(rise*t+reach*.34*sin(PI*t))
  var half := width*.5*maxf(.018,(1.0-pow(t,1.9))*(.77+.38*t))
  var fold := half*smoothstep(.39,.88,t)*.72
  var section := PackedVector3Array([middle-across*half,middle+Vector3.UP*fold,middle+across*half])
  if row>0:
   for side in 2:
    var shade := tone.lightened(.036 if side==0 else -.052)
    Forms.triangle(surface,previous[side],section[side],section[side+1],shade)
    Forms.triangle(surface,previous[side],section[side+1],previous[side+1],shade)
  previous = section

static func _spike(surface: SurfaceTool, base: Vector3, axis: Vector3, stage: Stage,
 rng: RandomNumberGenerator) -> void:
 var opening := stage!=Stage.FLOWERING
 var length := rng.randf_range(.009,.013) if opening else rng.randf_range(.006,.009)
 var across := axis.cross(Vector3.FORWARD).normalized()
 var along := axis.cross(across)
 for index in 24:
  var t := float(index)/23.0
  var turn := index*2.399963
  var out := across*cos(turn)+along*sin(turn)
  var spread := .0033*pow(sin(lerpf(.19,2.93,t)),.7)
  var center := base+axis*(length*t)+out*spread
  var wing := out.cross(axis)
  var tint := SCALE.lerp(SHEATH,rng.randf_range(.10,.76))
  var heel := center-axis*.0015
  var hood := center+axis*.0012+out*.00045
  Forms.triangle(surface,heel,center-wing*.0011,hood,tint)
  Forms.triangle(surface,heel,hood,center+wing*.0011,tint.darkened(.11))
  if opening:
   if index%4==1:
    Forms.cluster(surface,hood,Vector3(.00066,.00142,.00066),turn,SEED,5,3,.14)
   for thread in 11:
    var direction := (out.rotated(axis,rng.randf_range(-1.02,1.02))+axis*rng.randf_range(.04,2.7)).normalized()
    var reach := rng.randf_range(.008,.013) if stage==Stage.TAWNY else rng.randf_range(.011,.018)
    if thread<4:
     reach *= rng.randf_range(.54,.78)
    var color := Color("#c79d75") if stage==Stage.TAWNY else Color("#e1c3a5")
    _thread(surface,center+wing*rng.randf_range(-.0010,.0010),direction,wing,reach,
     rng.randf_range(-.28,.28),color.lightened(rng.randf_range(-.12,.17)))
  elif index%2==0 and t>.17:
   var tip := hood+out*.0014+axis*.0009
   Forms.tube(surface,[hood,tip],[.00012,.000062],Color("#abaf76"),3,1.0,.0)
   Forms.cluster(surface,tip,Vector3(.00031,.00066,.00029),turn,Color("#c0a65f"),5,3,.05)

static func _thread(surface: SurfaceTool, base: Vector3, direction: Vector3, side: Vector3,
 reach: float, curl: float, tip_tone: Color) -> void:
 var width := .00013
 var start := side*width
 var knee := base+direction*reach*.43+Vector3.UP*reach*.17
 var bend := base+direction*reach*.77+Vector3.UP*reach*.24+side*reach*curl*.37
 var end := base+direction*reach+Vector3.UP*reach*.19+side*reach*curl
 var root_uv := Vector2(0,FILAMENT)
 var knee_uv := Vector2(.43,FILAMENT)
 var bend_uv := Vector2(.77,FILAMENT)
 var inner := tip_tone.lerp(SEED,.55)
 Forms.leaf_triangle(surface,base-start,knee-start,knee+start,root_uv,knee_uv,knee_uv,inner)
 Forms.leaf_triangle(surface,base-start,knee+start,base+start,root_uv,knee_uv,root_uv,inner)
 Forms.leaf_triangle(surface,knee-start,bend-start*.69,bend+start*.69,knee_uv,bend_uv,bend_uv,tip_tone)
 Forms.leaf_triangle(surface,knee-start,bend+start*.69,knee+start,knee_uv,bend_uv,knee_uv,tip_tone)
 Forms.leaf_triangle(surface,bend-start*.69,end,bend+start*.69,bend_uv,Vector2(1,FILAMENT),bend_uv,tip_tone)
