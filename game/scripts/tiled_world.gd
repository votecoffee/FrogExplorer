class_name TiledMeshWorld
extends LocalMeshWorld

# Each visit owns its detail resources. Texture paths are shared across tiles.
# The overview has no collision and never references the original full mesh.
var manifest:Dictionary
var game:Node3D
var scene_integrity:WorldTiles.SceneIntegrity
var overview:Node3D
var tiles={}
var resident={}
var pending={}
var headless_sources={}
var wanted={}
var wanted_lod={}
var pinned={}
var urgent={}
var failed_lods:Dictionary={}
var layer=2
var active=false
var refresh_elapsed=0.0
var stream_error=""
var stalls=0
var peak_resident=0
var frames=0
var notice_after=0
const SOFT_LIMIT=96
const TileCheck=preload("res://scripts/tile_check.gd")

func _ready():
 _configure_pack()
 var p=pack.spawn;spawn_point=Vector3(p[0],p[1],p[2])
 overview=packed_scene.instantiate();add_child(overview)
 for tile in manifest.tiles:tiles[Vector2i(int(tile.cell[0]),int(tile.cell[1]))]=tile
 for point in [spawn_point]+recovery_points:
  for cell in _region(point,24):pinned[cell]=true
 _refresh()

func activate():
 super.activate();active=true;_refresh()

func set_collision_layers(value:int,node:Node=self):
 # The base traversal dispatches this method again for children. A visual-only
 # LOD must not change the layer used for later fine collision integrations.
 if node==self:layer=value
 super.set_collision_layers(value,node)

func _region(point:Vector3,radius:float)->Array:
 var result=[];var size=float(manifest.tile_size)
 var low=Vector2i(floori((point.x-radius)/size),floori((point.z-radius)/size))
 var high=Vector2i(floori((point.x+radius)/size),floori((point.z+radius)/size))
 for x in range(low.x,high.x+1):
  for z in range(low.y,high.y+1):
   var cell=Vector2i(x,z)
   if tiles.has(cell):result.append(cell)
 return result

func _demand(point:Vector3,radius:float,priority:float,collision_only=false):
 var size=float(manifest.tile_size)
 for cell in _region(point,radius):
  var center=Vector2((cell.x+.5)*size,(cell.y+.5)*size)
  var distance=center.distance_to(Vector2(point.x,point.z))
  var distances=manifest.get("lod_distances",[])
  if not collision_only and not distances.is_empty() and distance>radius:continue
  var score=priority+distance
  wanted[cell]=minf(float(wanted.get(cell,INF)),score)
  var level=0
  if not collision_only:
   while level+1<distances.size() and distance>float(distances[level]):level+=1
  wanted_lod[cell]=mini(int(wanted_lod.get(cell,level)),level)

func _refresh():
 wanted.clear()
 wanted_lod.clear()
 for cell in pinned:wanted[cell]=-20000.0;wanted_lod[cell]=0
 var now=Time.get_ticks_msec()
 for cell in urgent.keys():
  if urgent[cell]>now:wanted[cell]=-10000.0;wanted_lod[cell]=0
  else:urgent.erase(cell)
 if active and game.party:
  for record in game.party.records:
   var pilot=record.slot.pilot
   var actor=record.slot.rides.body if record.slot.rides.active() else pilot
   if not is_instance_valid(actor):continue
   var radius=maxf(16.0,1.0*pilot.metrics.factor)
   _demand(actor.position,radius,-5000,true)
   _demand(actor.position+actor.velocity*1.5,radius,-4000,true)
   if scene_integrity:
    # Begin checks for the following stretch before fast movement reaches it.
    var ahead=Vector2(actor.velocity.x,actor.velocity.z).limit_length(float(manifest.tile_size)/2.5)
    _demand(actor.position+Vector3(ahead.x,0,ahead.y)*4.0,radius,-3000,true)
   _demand(actor.position,float(manifest.detail_radius),10000)
 var ordered=wanted.keys();ordered.sort_custom(func(a,b):return wanted[a]<wanted[b])
 for i in range(SOFT_LIMIT,ordered.size()):
  if wanted[ordered[i]]>=0:wanted.erase(ordered[i])

func initial_ready()->bool:
 for cell in pinned:
  if not _ready_cell(cell):return false
 return true

func _ready_cell(cell:Vector2i)->bool:
 return resident.has(cell) and int(resident[cell].get("lod",0))==0 and frames>=resident[cell].ready_frame

func _target_level(cell:Vector2i)->int:
 var level=int(wanted_lod.get(cell,0))
 if not failed_lods.has(cell) or not failed_lods[cell].has(level):return level
 if resident.has(cell) and int(resident[cell].lod)<level:return int(resident[cell].lod)
 var count=tiles[cell].get("lods",[]).size()
 for candidate in range(level+1,count):
  if not failed_lods[cell].has(candidate):return candidate
 return -1

func _has_coverage(point:Vector3)->bool:
 return has_map_coverage(Vector2(point.x,point.z))

func has_map_coverage(point:Vector2)->bool:
 var size=float(manifest.tile_size)
 return tiles.has(Vector2i(floori(point.x/size),floori(point.y/size)))

func surface_load_failed(point:Vector3,radius:float)->bool:
 return _region(point,radius).any(func(cell):return failed_lods.has(cell) and failed_lods[cell].has(0))

func surface_ready(point:Vector3,radius:float)->bool:
 if not _has_coverage(point):return false
 var ready=true
 for cell in _region(point,radius):
  if not _ready_cell(cell):
   if not failed_lods.has(cell) or not failed_lods[cell].has(0):
    urgent[cell]=Time.get_ticks_msec()+2000;wanted[cell]=-10000.0;wanted_lod[cell]=0
   ready=false
 return ready

func allow_motion(body:CharacterBody3D,radius:float,delta:float)->bool:
 var next=body.position+body.velocity*delta
 var center=(body.position+next)*.5
 var extent=radius+Vector2(next.x-body.position.x,next.z-body.position.z).length()*.5+.04
 var mapped=_has_coverage(next) and _has_coverage(center)
 if mapped and surface_ready(center,extent):return true
 if active and Time.get_ticks_msec()>notice_after:
  var message="Edge of the mapped scenery. Turn back or press H for the pond."
  if mapped:
   var blocked=surface_load_failed(center,extent)
   message="Scenery ahead is unavailable. Try another route or press H for the pond." if blocked else "Loading nearby scenery..."
  game.party.tell(message)
  notice_after=Time.get_ticks_msec()+4000
 stalls+=1;return false

func _physics_process(_delta):frames+=1

func _process(delta):
 refresh_elapsed+=delta
 if refresh_elapsed>.15:refresh_elapsed=0;_refresh()
 # Retire detail only after it has stayed outside every player's demand.
 var now=Time.get_ticks_msec()
 for cell in resident.keys():
  if wanted.has(cell):resident[cell].last_wanted=now
  elif now-int(resident[cell].last_wanted)>2000:
   var detail=resident[cell].node
   var had_collision=int(resident[cell].get("lod",0))==0
   remove_child(detail);detail.queue_free();resident.erase(cell);collision_count-=int(had_collision);_overview_visible(cell,true)
 # Integrate at most one tile per frame; baked shapes avoid synchronous mesh cooking.
 for cell in pending.keys():
  var path=str(pending[cell].path);var level=int(pending[cell].lod)
  var check=pending[cell].get("check")
  if check:
   if check.is_alive():continue
   var reason=check.finish()
   if not reason.is_empty():
    _fail_tile(cell,level,reason)
    continue
   if not wanted.has(cell) or _target_level(cell)!=level:
    pending.erase(cell)
    continue
   pending[cell].erase("check")
   _request_scene(cell,path)
   break
  var state=ResourceLoader.THREAD_LOAD_LOADED if headless_sources.has(cell) else ResourceLoader.load_threaded_get_status(path)
  if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:continue
  pending.erase(cell)
  var source:PackedScene
  if headless_sources.has(cell):
   source=headless_sources[cell] as PackedScene
   headless_sources.erase(cell)
  elif state!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
   source=ResourceLoader.load_threaded_get(path) as PackedScene
  if not source:
   _fail_tile(cell,level,"Could not load scenery: "+path)
   continue
  if not wanted.has(cell):continue
  # A completed request can still fill an empty cell after demand changes.
  # Preserve resident fine collision when an older downgrade arrives late.
  if resident.has(cell) and int(resident[cell].lod)<level and _target_level(cell)<level:continue
  var detail=source.instantiate();add_child(detail);super.set_collision_layers(layer if level==0 else 0,detail)
  if resident.has(cell):
   var old=resident[cell];remove_child(old.node);old.node.queue_free();collision_count-=int(int(old.get("lod",0))==0)
  resident[cell]={"node":detail,"source":source,"ready_frame":frames+2,"last_wanted":now,"lod":level}
  collision_count+=int(level==0);peak_resident=maxi(peak_resident,resident.size());break
 for cell in resident:
  if frames>=resident[cell].ready_frame:_overview_visible(cell,false)
 # The travel controller aborts if staging ever loses a required arrival tile.
 if not active and not stream_error.is_empty():return
 var queue=wanted.keys();queue.sort_custom(func(a,b):return wanted[a]<wanted[b])
 for cell in queue:
  # HD collision checks can proceed while both scenery slots are busy.
  if pending.size()>=2 and (not scene_integrity or pending.size()>=3 or wanted[cell]>=0):break
  var level=_target_level(cell)
  if level<0 or pending.has(cell) or (resident.has(cell) and int(resident[cell].lod)==level):continue
  var lod=tiles[cell].lods[level] if tiles[cell].has("lods") else tiles[cell]
  var path=str(manifest.folder)+"/"+str(lod.scene)
  pending[cell]={"path":path,"lod":level}
  if scene_integrity and not scene_integrity.has_checked(path):
   var check=TileCheck.new()
   if check.start_scenes(scene_integrity,PackedStringArray([path]))!=OK:
    _fail_tile(cell,level,"Could not check scenery: "+path)
    if not active:break
    continue
   pending[cell]["check"]=check
  else:
   _request_scene(cell,path)
   if DisplayServer.get_name()=="headless" or (not active and not stream_error.is_empty()):break

func _fail_tile(cell:Vector2i,level:int,reason:String):
 pending.erase(cell)
 if not failed_lods.has(cell):failed_lods[cell]={}
 failed_lods[cell][level]=true
 stream_error=reason
 print("SCENERY_UNAVAILABLE %s LOD %d %s"%[tiles[cell].id,level,reason])

func _request_scene(cell:Vector2i,path:String):
 # The dummy renderer cannot allocate mesh/texture RIDs on a loading worker.
 if not ResourceLoader.exists(path,"PackedScene"):
  _fail_tile(cell,int(pending[cell].lod),"Missing scenery: "+path)
 elif DisplayServer.get_name()=="headless":
  headless_sources[cell]=load(path)
 elif ResourceLoader.load_threaded_request(path,"PackedScene")!=OK:
  _fail_tile(cell,int(pending[cell].lod),"Could not request scenery: "+path)

func _overview_visible(cell:Vector2i,value:bool):
 var node=overview.get_node_or_null(NodePath(str(tiles[cell].id)))
 if node:node.visible=value

func _exit_tree():
 # A cancelled visit still consumes its bounded outstanding requests. No stale
 # resource task is left behind to race the next visit to this pack.
 for cell in pending:
  var check=pending[cell].get("check")
  if check:check.cancel()
 for cell in pending:
  var check=pending[cell].get("check")
  if check:check.finish()
  elif not headless_sources.has(cell):ResourceLoader.load_threaded_get(str(pending[cell].path))
 pending.clear();headless_sources.clear()

func streaming_state()->Dictionary:
 var triangles=0
 var levels={}
 for cell in resident:
  var level=int(resident[cell].get("lod",0));levels[level]=int(levels.get(level,0))+1
  triangles+=int(tiles[cell].lods[level].triangles if tiles[cell].has("lods") else tiles[cell].triangles)
 return {"mode":"tiles","resident":resident.size(),"total":tiles.size(),"pending":pending.size(),"peak_resident":peak_resident,"detail_triangles":triangles,"lod_cells":levels,"overview_triangles":manifest.overview_triangles,"stalls":stalls,"unavailable_cells":failed_lods.size(),"error":stream_error}
