extends RefCounted
## The warning pose keeps the Downloads mesh. The traveling body samples its
## lower coil and joins the original head and rattle in measured end frames.
const SOURCE := "diamondback-rattlesnake"
const FEED_TIME := 1.36
const SOUND_TIME := 1.56
const FLOOR := -.656
const COIL_CENTER := -.432
const COIL_RADIUS := .633
const TAIL_ROOT := Vector3(-.475,.302,.475)
const HEAD_ROOT := Vector3(-.023,.469,.363)
const CRAWL_HEAD := Vector3(0.,FLOOR+.124,2.21)
const CRAWL_TAIL := Vector3(0.,FLOOR+.151,-2.34)
const BODY_ENDS := Vector2(-2.38,2.23)
const RINGS := 112
const SIDES := 24

static var crawl_cache: Mesh
static var cached_rattle: AudioStreamWAV
var visual: MeshInstance3D
var traveler: MeshInstance3D
var tail_voice: AudioStreamPlayer3D
var coat: ShaderMaterial
var crawl_coat: ShaderMaterial
var state := Vector4.ZERO
var action := Vector4.ZERO
var phase := 0.
var effort := 0.
var extent := 0.
var age := 0.
var rattle_age := INF
var visible_shake := Vector2.ZERO
var previous_alert := false
var tail_at := Vector3.ZERO


func bind(model: MeshInstance3D, resident: bool) -> void:
 visual = model
 coat = model.material_override as ShaderMaterial
 if crawl_cache==null:crawl_cache = _travel_mesh(model.mesh)
 traveler = MeshInstance3D.new()
 traveler.name = "UncoiledDiamondback"
 traveler.mesh = crawl_cache
 traveler.custom_aabb = crawl_cache.get_aabb().grow(.48)
 crawl_coat = coat.duplicate() as ShaderMaterial
 crawl_coat.set_shader_parameter(&"snake_travel",true)
 traveler.material_override = crawl_coat
 visual.add_child(traveler)
 traveler.hide()
 if resident:
  tail_voice = AudioStreamPlayer3D.new()
  tail_voice.name = "Rattletip"
  tail_voice.stream = rattle_sound()
  tail_voice.max_distance = 10.
  tail_voice.unit_size = .81
  tail_voice.volume_db = -21.
  visual.add_child(tail_voice)


func sample(delta: float, distance: float, supported: bool, warning: float, cue_age: float,
  meal_age: float, watch: float, swim := false) -> void:
 age += delta
 var speed := distance/(maxf(delta,.001)*visual.basis.x.length())
 var drive := smoothstep(.04,.92,speed)*float(supported or swim)
 effort = move_toward(effort,drive,delta*5.0)
 var alert := absf(warning)
 var traveling := (supported and speed>.035) or swim
 extent = move_toward(extent,float(traveling),delta*4.2)
 phase = fposmod(phase+minf(delta*14.,distance/visual.basis.x.length()*2.82),TAU)
 if tail_voice:
  var active := alert>.28 and supported and visual.get_parent_node_3d().is_visible_in_tree()
  if active and not previous_alert:
   rattle_age = 0.
   tail_voice.play()
  if not active and tail_voice.playing:
   tail_voice.stop()
  previous_alert = active
  rattle_age = rattle_age+delta if active else INF
 else:
  rattle_age = cue_age
 var buzz := rattle_strength(rattle_age)
 var down := _pulse(meal_age,.29,.25,.19)
 var swallow := _pulse(meal_age,.69,.26,.45)
 var sniff := (.13+.074*sin(age*3.1))*(1.-effort)
 var shake := rattle_age*TAU*58. if is_finite(rattle_age) else 0.
 visible_shake = buzz*Vector2(sin(shake),.48*cos(shake))
 state = Vector4(phase,extent,effort,buzz)
 action = Vector4(clampf(watch+sniff,-.66,.66),down,swallow,alert)
 for skin: ShaderMaterial in [coat,crawl_coat]:
  skin.set_shader_parameter(&"snake_state",state)
  skin.set_shader_parameter(&"snake_action",action)
  skin.set_shader_parameter(&"snake_shake",visible_shake)
 # Keep the two meshes under the stable visual node used by the player and NPC.
 traveler.visible = extent>.001
 coat.set_shader_parameter(&"snake_dissolve",extent)
 crawl_coat.set_shader_parameter(&"snake_dissolve",extent)
 var rattle_source := Vector3(-.549,.598,.688)
 rattle_source += Vector3(.080*visible_shake.x,.024*visible_shake.y,0.)
 tail_at = visual.to_global(rattle_source)
 if tail_voice:tail_voice.global_position = tail_at


static func _pulse(value: float, peak: float, before: float, after: float) -> float:
 return smoothstep(peak-before,peak,value)*(1.-smoothstep(peak+.054,peak+after,value))


static func rattle_strength(time: float) -> float:
 if not is_finite(time):return 0.
 return smoothstep(0.,.056,time)*(1.-smoothstep(1.18,SOUND_TIME,time))


static func rattle_sound() -> AudioStreamWAV:
 if cached_rattle!=null:return cached_rattle
 var sound := AudioStreamWAV.new()
 sound.format = AudioStreamWAV.FORMAT_16_BITS
 sound.mix_rate = 24000
 var samples := PackedByteArray()
 var count := roundi(sound.mix_rate*SOUND_TIME)
 samples.resize(count*2)
 var rng := RandomNumberGenerator.new()
 rng.seed = 40821
 var prior := 0.
 var filtered := 0.
 for tick in count:
  var time := float(tick)/sound.mix_rate
  var grain := rng.randf_range(-1.,1.)
  filtered = lerpf(filtered,grain,.24)
  var beat := fposmod(58.*time+.18*sin(TAU*5.8*time)+.08*sin(TAU*11.1*time),1.)
  var impact := exp(-beat*7.1)
  var chaff := (.33*(grain-filtered)+.13*(grain-prior))*(.44+.43*impact)
  var shell := (.20*sin(TAU*2690.*time)+.13*sin(TAU*3929.*time))*impact
  var tail := (.04*filtered+.021*sin(TAU*1770.*time))*(1.-impact)
  var pcm := rattle_strength(time)*(.89+.11*sin(TAU*7.6*time))*(chaff+shell+tail)
  samples.encode_s16(tick*2,roundi(32767.*pcm))
  prior = grain
 sound.data = samples
 cached_rattle = sound
 return sound



static func _travel_mesh(source: Mesh) -> Mesh:
 var arrays := source.surface_get_arrays(0)
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
 var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
 var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
 var material := source.surface_get_material(0) as StandardMaterial3D
 var color_map := material.albedo_texture.get_image()
 if color_map.is_compressed():color_map.decompress()
 var skin := _sample_coil(vertices,uvs,color_map)
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 _swept_body(surface,skin)
 var parts := PackedByteArray()
 parts.resize(vertices.size())
 var tail_frame := Basis.looking_at(Vector3(0.,.43,-.90),Vector3.UP)*  Basis.looking_at(Vector3(-.26,.76,.59),Vector3.UP).inverse()
 for i in vertices.size():
  var point := vertices[i]
  if point.z>.251 and point.y>.387-.094*smoothstep(.395,.611,point.z) and absf(point.x)<.301:
   parts[i] = 1
  elif point.x<-.377 and point.y>.279 and point.z>.417:
   parts[i] = 2
 for offset in range(0,indices.size(),3):
  var a := indices[offset]
  var b := indices[offset+1]
  var c := indices[offset+2]
  var part := parts[a]
  if part==0 or part!=parts[b] or part!=parts[c]:continue
  for i in [a,b,c]:
   var point := vertices[i]
   var normal := normals[i]
   if part==1:
    point = CRAWL_HEAD+(point-HEAD_ROOT)*Vector3(.65,.64,.77)
   else:
    point = CRAWL_TAIL+tail_frame*(point-TAIL_ROOT)*.67
    normal = tail_frame*normal
   surface.set_color(Color(1.,1.,1.,0.))
   surface.set_normal(normal)
   surface.set_uv(uvs[i])
   surface.add_vertex(point)
 surface.index()
 surface.generate_tangents()
 surface.set_material(material)
 return surface.commit()


static func _sample_coil(vertices: PackedVector3Array, uvs: PackedVector2Array, texture: Image) -> PackedColorArray:
 var bins := PackedColorArray()
 bins.resize(RINGS*SIDES)
 bins.fill(Color(0.,0.,0.,0.))
 for i in vertices.size():
  var point := vertices[i]
  var radial := Vector2(point.x,point.z)
  var radius := radial.length()
  var wall := Vector2((COIL_RADIUS-radius)/.306,(point.y-COIL_CENTER)/.225)
  if point.y>-.102 or radius<.28 or wall.length_squared()<.48 or wall.length_squared()>1.63:continue
  var ring := posmod(roundi((atan2(point.x,point.z)/TAU+.5)*RINGS),RINGS)
  var side := posmod(roundi(atan2(wall.y,wall.x)/TAU*SIDES),SIDES)
  var uv := uvs[i].clamp(Vector2.ZERO,Vector2.ONE)
  var color := texture.get_pixel(roundi(uv.x*(texture.get_width()-1)),roundi(uv.y*(texture.get_height()-1)))
  bins[ring*SIDES+side] += Color(color.r,color.g,color.b,1.)
 var result := PackedColorArray()
 result.resize(bins.size())
 for ring in RINGS:
  for side in SIDES:
   var sum := Color(0.,0.,0.,0.)
   for dz in range(-3,4):
    for dc in range(-2,3):
     var address := posmod(ring+dz,RINGS)*SIDES+posmod(side+dc,SIDES)
     var gain := 1./(1.+2.2*dc*dc+1.55*dz*dz)
     sum += bins[address]*gain
   var sample := Color(sum.r/sum.a,sum.g/sum.a,sum.b/sum.a) if sum.a>.00001 else Color("#9b8963")
   result[ring*SIDES+side] = sample
 return result


static func _swept_body(surface: SurfaceTool, skin: PackedColorArray) -> void:
 for ring in RINGS:
  for side in SIDES:
   _body_vertex(surface,skin,ring,side)
   _body_vertex(surface,skin,ring+1,side)
   _body_vertex(surface,skin,ring,side+1)
   _body_vertex(surface,skin,ring+1,side)
   _body_vertex(surface,skin,ring+1,side+1)
   _body_vertex(surface,skin,ring,side+1)


static func _body_vertex(surface: SurfaceTool, skin: PackedColorArray, ring: int, side: int) -> void:
 var u := float(ring)/RINGS
 var v := float(side)/SIDES
 var normal := Vector3(cos(TAU*v),sin(TAU*v),0.)
 var radius := lerpf(.036,.221,smoothstep(0.,.36,u))*lerpf(1.,.50,smoothstep(.68,1.,u))
 var height := .82*radius
 var tail := .115*(1.-smoothstep(0.,.125,u))
 var front := .049*smoothstep(.79,1.,u)
 surface.set_color(skin[mini(ring,RINGS-1)*SIDES+side%SIDES])
 surface.set_normal(normal)
 surface.set_uv(Vector2(u,v))
 surface.add_vertex(Vector3(radius*normal.x,FLOOR+height*(1.+normal.y)+tail+front,lerpf(BODY_ENDS.x,BODY_ENDS.y,u)))
