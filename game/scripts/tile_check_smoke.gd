extends SceneTree

const TileCheck=preload("res://scripts/tile_check.gd")
class PausedCheck extends "res://scripts/tile_check.gd":
 var paused=Semaphore.new()
 var release=Semaphore.new()
 var held=false
 func advance():
  super.advance()
  if not held:held=true;paused.post();release.wait()

var failures=[]
var checks=[]
func _initialize():run.call_deferred()
func check(ok,text):
 checks.append({"test":text,"passed":bool(ok)})
 if not ok:failures.append(text)
 print(("PASS " if ok else "FAIL ")+text)
func paused(job):
 var end=Time.get_ticks_msec()+5000
 while Time.get_ticks_msec()<end:
  if job.paused.try_wait():return true
  await process_frame
 return false
func finished(job):
 while job.is_alive():await process_frame
 return job.finish()
func fixture():
 var folder="user://tile_check_"+str(Time.get_ticks_usec());DirAccess.make_dir_recursive_absolute(folder)
 var files={}
 for name in ["a.bin","b.bin"]:
  var file=FileAccess.open(folder+"/"+name,FileAccess.WRITE);file.store_buffer(name.repeat(4096).to_utf8_buffer());file.close()
  files[name]=FileAccess.get_sha256(folder+"/"+name)
 return {"folder":folder,"files":files}
func scene_fixture()->Dictionary:
 var folder="user://scene_check_"+str(Time.get_ticks_usec())
 DirAccess.make_dir_recursive_absolute(folder)
 var sources={
  "overview.tscn":"[gd_scene format=3]\n\n[ext_resource type=\"Material\" path=\"%s/surface.tres\" id=\"1\"]\n\n[node name=\"Overview\" type=\"Node3D\"]\nmetadata/material = ExtResource(\"1\")\n"%folder,
  "surface.tres":"[gd_resource type=\"StandardMaterial3D\" format=3]\n\n[ext_resource type=\"Texture2D\" path=\"%s/photo.tres\" id=\"1\"]\n\n[resource]\nalbedo_texture = ExtResource(\"1\")\n"%folder,
  "photo.tres":"[gd_resource type=\"GradientTexture2D\" format=3]\n\n[resource]\n",
 }
 var files={"remote.tscn":"0".repeat(64)}
 for name in sources:
  var path=folder+"/"+name
  var file=FileAccess.open(path,FileAccess.WRITE)
  file.store_string(sources[name]);file.close()
  files[name]=FileAccess.get_sha256(path)
 return {"folder":folder,"files":files}

func check_scenes():
 var data=scene_fixture()
 var path=str(data.folder)+"/overview.tscn"
 var integrity=WorldTiles.SceneIntegrity.new(data)
 var cancelled=PausedCheck.new()
 cancelled.start_scenes(integrity,PackedStringArray([path]))
 check(await paused(cancelled),"Scene integrity worker checks the root before resolving dependencies")
 cancelled.cancel();cancelled.release.post()
 check(await finished(cancelled)=="cancelled" and integrity.count()==0,"Cancellation leaves the scene and its dependencies unchecked")
 var overview=TileCheck.new()
 overview.start_scenes(integrity,PackedStringArray([path]))
 check(await finished(overview)=="" and integrity.count()==3,"The overview checks transitive dependencies and skips unrelated files")
 var remote=TileCheck.new()
 remote.start_scenes(integrity,PackedStringArray([str(data.folder)+"/remote.tscn"]))
 check(await finished(remote)=="The scenery file remote.tscn is missing.","An unavailable distant tile reports the missing file when requested")
 var damaged=data.duplicate(true)
 damaged.files["photo.tres"]="0".repeat(64)
 var damaged_integrity=WorldTiles.SceneIntegrity.new(damaged)
 var photo=TileCheck.new()
 photo.start_scenes(damaged_integrity,PackedStringArray([path]))
 check(await finished(photo)=="The scenery file photo.tres failed its checksum check." and damaged_integrity.count()==0,
  "A corrupted transitive dependency blocks its scene")
 var unlisted=data.duplicate(true)
 unlisted.files.erase("surface.tres")
 var unlisted_integrity=WorldTiles.SceneIntegrity.new(unlisted)
 var unlisted_job=TileCheck.new()
 unlisted_job.start_scenes(unlisted_integrity,PackedStringArray([path]))
 check((await finished(unlisted_job)).contains("outside the pack manifest"),
  "A scene cannot pull resources absent from the manifest")

func run():
 var data=fixture();var job=PausedCheck.new()
 check(job.start(data)==OK,"Integrity worker starts")
 check(await paused(job),"Worker can pause between real file hashes")
 var frame=Engine.get_process_frames()
 for i in range(4):await process_frame
 check(Engine.get_process_frames()>=frame+3 and job.is_alive(),"The main loop continues while integrity IO is pending")
 job.cancel();job.release.post()
 check(await finished(job)=="cancelled" and not job.thread.is_started(),"Cancellation joins the worker cleanly")
 check(not WorldTiles.is_verified(data),"A cancelled check is never cached as successful")
 var normal=TileCheck.new();normal.start(data)
 check(await finished(normal)=="" and WorldTiles.is_verified(data),"Successful verification is cached for the exact file table")
 var cached=PausedCheck.new();cached.start(data)
 check(await finished(cached)=="" and cached.fraction()==0,"A repeat visit skips file hashing")
 var changed=data.duplicate(true);changed.files["b.bin"]="0".repeat(64)
 var damaged=TileCheck.new();damaged.start(changed)
 check(await finished(damaged)=="The scenery file b.bin failed its checksum check." and not WorldTiles.is_verified(changed),"A changed expected digest cannot reuse the cached result")
 var missing=data.duplicate(true);missing.files["missing.bin"]="0".repeat(64)
 var absent=TileCheck.new();absent.start(missing)
 check(await finished(absent)=="The scenery file missing.bin is missing.","A missing dependency is identified before travel")
 var original=fixture();var snapshot=PausedCheck.new();snapshot.start(original)
 check(await paused(snapshot),"A second worker takes its own snapshot")
 original.files["b.bin"]="0".repeat(64);snapshot.release.post()
 check(await finished(snapshot)=="" and not WorldTiles.is_verified(original),"Caller mutations cannot alter an in-flight file table")
 await check_scenes()
 print("TILE_CHECK_SMOKE "+JSON.stringify({"checks":checks.size(),"failures":failures}))
 quit(0 if failures.is_empty() else 1)
