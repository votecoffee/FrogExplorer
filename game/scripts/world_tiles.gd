class_name WorldTiles
extends RefCounted

static var cache={}
static var verified={}
static var verification_mutex=Mutex.new()

static func manifest(item:Dictionary)->Dictionary:
 if "--whole-scenes" in OS.get_cmdline_user_args():return {}
 var path=str(item.get("tile_manifest",""))
 # The optional derived pack is not required by the original asset bundle.
 if path.is_empty() or not FileAccess.file_exists(path):return {}
 if cache.has(path):return cache[path]
 var result=_read(path);cache[path]=result;return result

static func safe_relative(path:String)->bool:
 return not path.is_empty() and not path.is_absolute_path() and not ":" in path and not "\\" in path and not ".." in path.split("/")

static func _read(path:String)->Dictionary:
 var invalid={"error":"The tile pack is incomplete or invalid: "+path.get_file()}
 if not path.begins_with("res://assets/worlds/") or ".." in path.split("/"):return invalid
 var parsed=JSON.parse_string(FileAccess.get_file_as_string(path))
 if not parsed is Dictionary or parsed.get("version",0)!=1:return invalid
 if not parsed.get("tiles") is Array or not parsed.get("files") is Dictionary:return invalid
 var size=float(parsed.get("tile_size",0))
 if size<16 or size>512 or parsed.tiles.is_empty():return invalid
 if not parsed.get("detail_radius") is float and not parsed.get("detail_radius") is int:return invalid
 if float(parsed.detail_radius)<size or float(parsed.detail_radius)>size*4:return invalid
 if not parsed.get("overview_triangles") is float and not parsed.get("overview_triangles") is int:return invalid
 var distances=parsed.get("lod_distances",[])
 if not distances is Array or distances.size()>4:return invalid
 var previous=0.0
 for distance in distances:
  if not (distance is float or distance is int) or not is_finite(float(distance)) or float(distance)<=previous or float(distance)>size*4:return invalid
  previous=float(distance)
 var folder=path.get_base_dir()
 for file in parsed.files:
  if not safe_relative(file) or str(parsed.files[file]).length()!=64:return invalid
 var overview=str(parsed.get("overview_scene",""))
 if not safe_relative(overview) or not parsed.files.has(overview):return invalid
 var seen={}
 for tile in parsed.tiles:
  if not tile is Dictionary or not tile.get("cell") is Array or tile.cell.size()!=2 or not tile.get("origin") is Array or tile.origin.size()!=3:return invalid
  var scene=str(tile.get("scene",""));var id=str(tile.get("id",""));var cell=Vector2i(int(tile.cell[0]),int(tile.cell[1]))
  if id.is_empty() or seen.has(cell) or not safe_relative(scene) or not parsed.files.has(scene):return invalid
  if not is_equal_approx(float(tile.origin[0]),cell.x*size) or not is_zero_approx(float(tile.origin[1])) or not is_equal_approx(float(tile.origin[2]),cell.y*size):return invalid
  if not distances.is_empty():
   if not tile.get("lods") is Array or tile.lods.size()!=distances.size():return invalid
   for level in tile.lods.size():
    var lod=tile.lods[level]
    if not lod is Dictionary or not safe_relative(str(lod.get("scene",""))) or not parsed.files.has(str(lod.scene)):return invalid
    if not (lod.get("triangles") is int or lod.get("triangles") is float) or float(lod.triangles)<=0:return invalid
    if lod.get("collision")!=(level==0):return invalid
   if str(tile.lods[0].scene)!=scene or int(tile.lods[0].triangles)!=int(tile.triangles):return invalid
  elif tile.has("lods"):return invalid
  seen[cell]=true
 parsed["folder"]=folder;parsed["path"]=path
 return parsed

static func verification_key(data:Dictionary)->String:
 return (str(data.folder)+"\n"+JSON.stringify(data.files)).sha256_text()

static func is_verified(data:Dictionary)->bool:
 var key=verification_key(data)
 verification_mutex.lock();var found=verified.has(key);verification_mutex.unlock()
 return found

static func verify(data:Dictionary,job=null)->String:
 # Packs are immutable during play. Cache the exact expected file table for
 # this process; a changed digest table always requires a new check.
 var key=verification_key(data)
 verification_mutex.lock();var found=verified.has(key);verification_mutex.unlock()
 if found:return ""
 for file in data.files:
  if job and job.is_cancelled():return "cancelled"
  var path:String=data.folder+"/"+file
  if OS.has_feature("frog_portable"):
   # The builder verifies the original bytes. The PCK contains Godot's
   # imported resources, so their runtime paths can resolve through remaps.
   if not ResourceLoader.exists(path):return "Packaged scenery is missing: "+str(file)
  else:
   if not FileAccess.file_exists(path):return "The scenery file %s is missing."%file
   if FileAccess.get_sha256(path)!=data.files[file]:return "The scenery file %s failed its checksum check."%file
  if job:job.advance()
 if job and job.is_cancelled():return "cancelled"
 verification_mutex.lock();verified[key]=true;verification_mutex.unlock()
 return ""

# Optional cities check each scene and its dependencies before loading them.
# A session can reuse a fully checked dependency tree across tiles and visits.
class SceneIntegrity extends RefCounted:
 var folder:String
 var hashes:Dictionary
 var checked:Dictionary={}
 var mutex:=Mutex.new()

 func _init(data:Dictionary):
  folder=str(data.folder)+"/"
  hashes=data.files.duplicate()
  hashes.make_read_only()

 func has_checked(path:String)->bool:
  mutex.lock()
  var found=checked.has(path)
  mutex.unlock()
  return found

 func count()->int:
  mutex.lock()
  var total=checked.size()
  mutex.unlock()
  return total

 func verify(roots:PackedStringArray,job)->String:
  var pending:Array[String]=[]
  pending.assign(roots)
  var seen:Dictionary={}
  while not pending.is_empty():
   if job.is_cancelled():return "cancelled"
   var path:String=pending.pop_back()
   if seen.has(path) or has_checked(path):continue
   var relative=path.trim_prefix(folder)
   if relative==path or not WorldTiles.safe_relative(relative) or not hashes.has(relative):
    return "Scenery dependency is outside the pack manifest: "+path
   if not FileAccess.file_exists(path):
    return "The scenery file %s is missing."%relative
   if FileAccess.get_sha256(path)!=hashes[relative]:
    return "The scenery file %s failed its checksum check."%relative
   seen[path]=true
   job.advance()
   for dependency in ResourceLoader.get_dependencies(path):
    var reference=dependency.get_slice("::",0)
    var uid=ResourceUID.text_to_id(reference) if reference.begins_with("uid://") else -1
    if ResourceUID.has_id(uid):pending.append(ResourceUID.get_id_path(uid))
    elif dependency.contains("::"):pending.append(dependency.get_slice("::",2))
    else:pending.append(dependency)
  if job.is_cancelled():return "cancelled"
  mutex.lock()
  checked.merge(seen)
  mutex.unlock()
  return ""
