class_name WorldTravel
extends Node

signal changed
var game:Node3D
var catalog:Array[Dictionary]=[]
var current_id="home_woodland_pond"
var map_epoch=0
var status="idle"
var progress=0.0
var message=""
var last_error=""
var attempted_id=""
var failed_hd_trips:Dictionary={}
var history:Array[String]=[]
var favorites:Array[String]=[]
var save_root="user://"
var persist_history=true
var category="any"
var busy=false
var ticket=0
var staged:WoodlandWorld
var verification
var city_textures:ResourceFormatLoader
var city_checks:Dictionary={}
var rng=RandomNumberGenerator.new()
const CATALOG="res://data/travel_places.json"
const FAVORITES_FILE="travel_favorites.json"
const HISTORY_FILE="travel_history.json"
const TileCheck=preload("res://scripts/tile_check.gd")
const CityTextures=preload("res://scripts/city_textures.gd")

func _ready():
 rng.randomize()
 var parsed=JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
 if parsed is Dictionary and parsed.get("version",0)==1:
  for item in parsed.get("places",[]):
   if item is Dictionary:catalog.append(item)
 city_textures=CityTextures.new(catalog)
 # Prefer the photographs themselves, including when a partial editor import
 # left a remap pointing to a missing cache file.
 ResourceLoader.add_resource_format_loader(city_textures,true)
 persist_history=saves_enabled(OS.get_cmdline_user_args())
 if persist_history:
  _load_history()
  _load_favorites()

static func saves_enabled(args:PackedStringArray)->bool:
 for flag in ["--smoke","--travel-smoke","--size-smoke","--ride-smoke","--activity-smoke","--test-session"]:
  if flag in args:return false
 return true

func place(id:String)->Dictionary:
 for item in catalog:
  if item.get("id","")==id:return item
 return {}

func hd_trip_error(id:String)->String:
 return failed_hd_trips.get(id,"")

func profile()->String:
 if OS.get_name()=="Windows":return "windows"
 return "pi5" if Engine.get_architecture_name() in ["arm64","arm32"] else "linux"

func in_activity()->bool:
 return place(current_id).get("provider","")=="activity"

func unavailable(item:Dictionary)->String:
 if item.is_empty():return "That place is not in the installed catalog."
 if item.get("status","")!="ready":return "This place is still being prepared."
 if not profile() in item.get("profiles",[]):return "This scene pack has not been qualified for this device yet."
 if game.party and game.party.lan:
  var party_reason=game.party.lan.travel_reason(str(item.get("id","")))
  if not party_reason.is_empty():return party_reason
 var size=FrogBodyMetrics.DEFAULT_FACTOR
 var sizes=item.get("size_range",[FrogBodyMetrics.MIN_FACTOR,FrogBodyMetrics.MAX_FACTOR])
 if sizes.size()!=2 or size<float(sizes[0]) or size>float(sizes[1]):return "This place does not support the default arrival size."
 if item.get("provider","")=="pond":return ""
 if item.get("provider","")=="activity":
  if game.party and (game.party.records.size()!=1 or game.party.lan.role!="local"):
   return "Activities are for single-player sessions."
  return "" if item.get("activity","") in ExplorerActivityWorld.ACTIVITIES else "This activity is not installed."
 if item.get("provider","")!="local_mesh":return "This world provider is not installed."
 var optional=item.get("distribution","")=="optional_download"
 var tiles=WorldTiles.manifest(item)
 if tiles.has("error"):
  if optional:return "The HD pack manifest is invalid. Rebuild and register this pack."
  return tiles.error
 var path=str(item.get("scene","")) if tiles.is_empty() else str(tiles.folder)+"/"+str(tiles.overview_scene)
 if not path.begins_with("res://assets/worlds/") or not ResourceLoader.exists(path):
  return _missing_hd_pack(item,tiles) if optional else "The scene pack is missing."
 if not item.has("spawn") or item.spawn.size()!=3 or not item.has("bounds") or item.bounds.size()!=4:return "The scene pack has no safe arrival definition."
 return ""

func _missing_hd_pack(item:Dictionary,tiles:Dictionary)->String:
 if not tiles.is_empty():return "The HD pack overview is missing. Finish preparing and registering this pack."
 if "--whole-scenes" in OS.get_cmdline_user_args():return "This HD map uses streamed tiles. Restart with tiled scenery enabled."
 var path=str(item.get("tile_manifest",""))
 if path.is_empty():return "Register this HD pack after preparing it."
 if path.begins_with("res://assets/worlds/") and not ".." in path.split("/") and DirAccess.open(path.get_base_dir())!=null:
  return "The HD pack folder is present, but its manifest is missing. Finish preparation and register it."
 return "Install this HD pack through the source setup."

func available_places()->Array[Dictionary]:
 var result:Array[Dictionary]=[]
 for item in catalog:
  if unavailable(item).is_empty():result.append(item)
 return result

func recent_places()->Array[Dictionary]:
 var result:Array[Dictionary]=[]
 if history.is_empty():return result
 var available={}
 for item in available_places():available[str(item.id)]=item
 for index in range(history.size()-1,-1,-1):
  var id=history[index]
  if not available.has(id):continue
  result.append(available[id])
  available.erase(id)
 return result

func toggle_favorite(id:String)->bool:
 if place(id).is_empty():return false
 var updated=favorites.duplicate()
 if id in updated:updated.erase(id)
 else:updated.append(id)
 if persist_history and _save_favorites(updated)!=OK:return false
 favorites.assign(updated)
 return true

func random_candidates()->Array[Dictionary]:
 var options:Array[Dictionary]=[]
 for item in available_places():
  if item.id==current_id or failed_hd_trips.has(item.id):continue
  if item.get("provider","")=="activity" or not item.get("random_eligible",false):continue
  if category=="any" or item.get("category","")==category:options.append(item)
 return options

func choose_random()->String:
 var options=random_candidates()
 if options.is_empty():return ""
 # Prefer places absent from the last ten visits, shorten for a small pool.
 var recent=history.slice(maxi(0,history.size()-10))
 var fresh=options.filter(func(item):return item.id not in recent)
 if not fresh.is_empty():options.assign(fresh)
 return str(options[rng.randi_range(0,options.size()-1)].id)

func random_trip():
 if busy:cancel();return
 var id=choose_random()
 if id.is_empty():
  game.hud.toast("No other destination is available for random travel. N opens Places.")
  return
 request(id)

func request(id:String):
 if game.party and game.party.lan.is_client() and not game.party.lan.suppress_world:
  game.party.tell("The host chooses travel for the whole group.");return
 if busy:return
 var item=place(id)
 var reason=unavailable(item)
 if reason.is_empty() and id==current_id:game.hud.toast("You are already here.");return
 attempted_id=id
 if not reason.is_empty():_fail(reason);return
 ticket+=1;busy=true;last_error="";progress=.02;status="checking";message="Preparing "+str(item.name)+"...";changed.emit()
 _prepare.call_deferred(item,ticket)

func cancel():
 if not busy:return
 ticket+=1;busy=false;status="cancelled";progress=0;message="Travel cancelled. You are still in "+str(place(current_id).get("name","the pond"))+"."
 if verification:verification.cancel()
 _discard_stage();changed.emit();game.hud.toast(message)

func _valid(token:int)->bool:return busy and token==ticket and not game.quitting

func _prepare(item:Dictionary,token:int):
 if not _valid(token):return
 var scene:PackedScene
 var tiles=WorldTiles.manifest(item)
 var scene_integrity:WorldTiles.SceneIntegrity
 if item.provider=="local_mesh":
  var path=str(item.scene) if tiles.is_empty() else str(tiles.folder)+"/"+str(tiles.overview_scene)
  if not tiles.is_empty():
   var roots:=PackedStringArray([path])
   if item.get("distribution")=="optional_download":
    if not city_checks.has(tiles.path):city_checks[tiles.path]=WorldTiles.SceneIntegrity.new(tiles)
    scene_integrity=city_checks[tiles.path]
    roots.append_array(PackedStringArray(item.get("credit_logos",[])))
   var integrity=await _verify_pack(tiles,token,scene_integrity,roots)
   if not _valid(token):return
   if not integrity.is_empty():_fail(integrity);return
  status="loading";message="Loading scenery...";changed.emit()
  if not _valid(token):return
  if DisplayServer.get_name()=="headless":
   # The dummy rendering backend cannot safely allocate mesh/texture RIDs
   # concurrently with the active scene. Keep headless server loading serial.
   scene=load(path) as PackedScene
  else:
   scene=await _load_scene(path,token)
  if not _valid(token):return
  if not scene:_fail("The scene pack has no usable scene.");return
 if not _valid(token):return
 status="collision";progress=.65;message="Preparing the ground...";changed.emit()
 if item.provider=="pond":staged=WoodlandWorld.new()
 elif item.provider=="activity":
  var activity:=ExplorerActivityWorld.new()
  activity.activity=item.activity
  staged=activity
 else:
  var local_world=LocalMeshWorld.new() if tiles.is_empty() else TiledMeshWorld.new()
  local_world.packed_scene=scene;local_world.pack=item
  if local_world is TiledMeshWorld:
   local_world.manifest=tiles;local_world.game=game
   local_world.scene_integrity=scene_integrity
  staged=local_world
 staged.staging=true;staged.visible=false;staged.name="IncomingWorld"
 game.add_child(staged) # Keep static bodies registered; layer 2 isolates them from the frog.
 staged.set_collision_layers(2);changed.emit()
 if not _valid(token):return
 if staged is TiledMeshWorld:
  var deadline=Time.get_ticks_msec()+60000
  while not staged.initial_ready():
   if not _valid(token):return
   if not staged.stream_error.is_empty():_fail(staged.stream_error);return
   if Time.get_ticks_msec()>deadline:_fail("The arrival tiles did not finish loading. Staying here.");return
   await get_tree().process_frame
   if not _valid(token):return
 # Let the physics server register the isolated collision layer before queries.
 await get_tree().physics_frame
 await get_tree().physics_frame
 if not _valid(token):return
 var reason=unavailable(item)
 if not reason.is_empty():_fail(reason);return
 status="arrival";progress=.85;message="Checking a safe arrival...";changed.emit()
 var p=item.get("spawn",[2.8,.2,3.5]);var expected=Vector3(float(p[0]),float(p[1]),float(p[2]))
 var spawn=_safe_spawn(staged,staged.spawn_point if item.provider=="pond" or staged is ExplorerActivityWorld else expected)
 if spawn.is_empty():_fail("There is no clear, walkable ground at this arrival point. Staying here.");return
 _commit(item,spawn)

func _verify_pack(data:Dictionary,token:int,scene_integrity:WorldTiles.SceneIntegrity,roots:PackedStringArray)->String:
 # At most one hashing worker exists, including a recently cancelled visit.
 while verification:
  if not _valid(token):return "cancelled"
  await get_tree().process_frame
 if not _valid(token):return "cancelled"
 if not scene_integrity and WorldTiles.is_verified(data):return ""
 var job=TileCheck.new();verification=job
 var result_code=job.start_scenes(scene_integrity,roots) if scene_integrity else job.start(data)
 if result_code!=OK:verification=null;return "Could not start the scene integrity check."
 status="checking";message="Checking the city overview..." if scene_integrity else "Checking scene pack..."
 changed.emit()
 while job.is_alive():
  if not _valid(token):job.cancel()
  elif not scene_integrity:progress=.02+.08*job.fraction()
  await get_tree().process_frame
 var result=job.finish();verification=null
 return result

func _exit_tree():
 if verification:
  verification.cancel();verification.finish();verification=null
 if city_textures:
  ResourceLoader.remove_resource_format_loader(city_textures);city_textures=null

func _load_scene(path:String,token:int)->PackedScene:
 var existing=ResourceLoader.load_threaded_get_status(path)
 if existing not in [ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED]:
  var error=ResourceLoader.load_threaded_request(path,"PackedScene")
  if error!=OK:_fail("The scene pack could not be opened.");return null
 while true:
  if not _valid(token):
   ResourceLoader.load_threaded_get(path);return null
  var amount=[];var state=ResourceLoader.load_threaded_get_status(path,amount)
  if not amount.is_empty():progress=.05+.55*float(amount[0])
  changed.emit()
  if state==ResourceLoader.THREAD_LOAD_LOADED:break
  if state!=ResourceLoader.THREAD_LOAD_IN_PROGRESS:_fail("The scene pack could not be loaded.");return null
  await get_tree().process_frame
 return ResourceLoader.load_threaded_get(path) as PackedScene

func _commit(item:Dictionary,spawn:Dictionary):
 # This is the only swap point. Nothing in the previous world is changed until
 # the new collision and capsule-clearance checks have passed.
 var old=game.woodland
 if game.party:game.party.before_travel()
 var was_paused=game.pilot.paused;game.pilot.paused=true
 if game.rides:game.rides.clear_for_travel()
 game.pilot.release_contacts() # release the old tree/tongue references first
 staged.spawn_point=spawn.position
 if item.provider!="pond" and not staged is ExplorerActivityWorld:
  staged.spawn_heading=deg_to_rad(float(item.get("heading_degrees",0)))
 old.set_collision_layers(0)
 game.woodland=staged;game.pilot.woodland=staged;game.camera_rig.woodland=staged
 game.remove_child(old);old.queue_free()
 staged.set_collision_layers(1);staged.visible=true;staged.process_mode=Node.PROCESS_MODE_INHERIT;staged.activate()
 game.pilot.arrive_at_default_size(spawn.position);game.pilot.paused=was_paused;game.camera_rig.initialized=false
 game.controls.remote_until=0;game.controls.velocity_until=0;game.controls.size_until=0
 game.controls.remote_move=Vector2.ZERO;game.controls.remote_aux=Vector2.ZERO
 game.controls.size_axis=0;game.controls.resize_wait_for_release=true
 game.set_pond_ambience(item.provider=="pond")
 staged=null;current_id=item.id;map_epoch+=1;busy=false;status="idle";progress=1.0
 failed_hd_trips.erase(current_id)
 if game.party:game.party.after_travel()
 history.append(current_id)
 if history.size()>50:history.pop_front()
 _save_history();message="Arrived in "+str(item.name)+"."
 game._event("place_changed",{"place_id":current_id,"map_epoch":map_epoch,"anchor":item.get("anchor",{}),"scale":FrogBodyMetrics.DEFAULT_FACTOR})
 print("TRAVEL_ARRIVED "+current_id+" epoch="+str(map_epoch))
 game.hud.toast(message);changed.emit()

func _safe_spawn(world:WoodlandWorld,expected:Vector3)->Dictionary:
 var size=FrogBodyMetrics.DEFAULT_FACTOR
 var result=FrogPlacement.arrival(world,expected,size,2)
 if result.is_empty():
  for candidate in world.recovery_points:
   result=FrogPlacement.arrival(world,candidate,size,2)
   if not result.is_empty():break
 return result

func _fail(reason:String):
 print("TRAVEL_FAILED "+reason)
 if busy and place(attempted_id).get("distribution","")=="optional_download":
  failed_hd_trips[attempted_id]=reason
 _discard_stage();busy=false;status="failed";progress=0;last_error=reason;message=reason
 changed.emit();game.hud.toast(reason);game._event("travel_failed",{"reason":reason,"place_id":current_id})

func _discard_stage():
 if is_instance_valid(staged):
  staged.set_collision_layers(0);game.remove_child(staged);staged.queue_free()
 staged=null

func state()->Dictionary:
 var item=place(current_id)
 return {"place_id":current_id,"place_name":item.get("name","Woodland pond"),"map_epoch":map_epoch,"geographic_anchor":item.get("anchor",{}),"travel_state":status,"travel_progress":progress,"world_stream":game.woodland.streaming_state()}

func _load_history():
 var path=save_root.path_join(HISTORY_FILE)
 if not FileAccess.file_exists(path):return
 var parsed=JSON.parse_string(FileAccess.get_file_as_string(path))
 if parsed is Array:
  for id in parsed.slice(maxi(0,parsed.size()-50)):
   if id is String and not place(id).is_empty():history.append(id)

func _save_history():
 if not persist_history:return
 var file=FileAccess.open(save_root.path_join(HISTORY_FILE),FileAccess.WRITE)
 if file:file.store_string(JSON.stringify(history)+"\n")

func _load_favorites(path:String=""):
 if path.is_empty():path=save_root.path_join(FAVORITES_FILE)
 favorites.clear()
 if not FileAccess.file_exists(path):return
 var parsed=JSON.parse_string(FileAccess.get_file_as_string(path))
 if not parsed is Array:return
 for id in parsed:
  if id is String and id not in favorites and not place(id).is_empty():favorites.append(id)

func _save_favorites(values:Array[String],path:String="")->Error:
 if path.is_empty():path=save_root.path_join(FAVORITES_FILE)
 var destination=ProjectSettings.globalize_path(path)
 var temporary="%s.%d.%d.part"%[destination,OS.get_process_id(),Time.get_ticks_usec()]
 var file=FileAccess.open(temporary,FileAccess.WRITE)
 if not file:return FileAccess.get_open_error()
 file.store_string(JSON.stringify(values)+"\n")
 file.flush()
 var error=file.get_error()
 file.close()
 if error==OK:error=DirAccess.rename_absolute(temporary,destination)
 if error!=OK:DirAccess.remove_absolute(temporary)
 return error
