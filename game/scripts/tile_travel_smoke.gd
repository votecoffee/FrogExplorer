extends SceneTree

# Optional actual-pack travel failure/cancellation checks. Source-only streaming
# physics is covered separately by stream_smoke.gd.
var game
var failures=[]
var checks=[]
func _initialize():run.call_deferred()
func check(ok:bool,text:String):
 checks.append({"test":text,"passed":ok})
 if not ok:failures.append(text)
 print(("PASS " if ok else "FAIL ")+text)
func wait_idle():
 var end=Time.get_ticks_msec()+120000
 while game.travel.busy and Time.get_ticks_msec()<end:await process_frame
func press(event):
 event.pressed=true;Input.parse_input_event(event)
 await create_timer(.09).timeout
 event.pressed=false;Input.parse_input_event(event)
func press_pad(button:int):
 var event=InputEventJoypadButton.new();event.device=game.controls.device;event.button_index=button
 await press(event)
func check_coverage_toggle(debug_key:InputEventKey):
 var travel=game.travel
 var menu:ExplorerTravelMenu=game.travel_menu
 var action=ExplorerTravelMenu.COVERAGE_ACTION
 var epoch=travel.map_epoch
 var history=travel.history.duplicate()
 var previous_device:int=game.controls.device
 game.controls.assign_device(42)
 await press(debug_key)
 check(not game.hud.coverage_panel.visible and not game.hud.debug_enabled,"F2 closes the map and diagnostics together")
 await press_pad(JOY_BUTTON_RIGHT_STICK)
 check(menu.visible and menu.destinations.back()==action and menu.buttons.back().text=="Show coverage map",
  "R3 opens Places with the map control at the bottom")
 await press_pad(JOY_BUTTON_DPAD_UP)
 check(menu.destinations[menu.selected]==action,"D-pad Up wraps to the map control")
 await press_pad(JOY_BUTTON_A)
 check(game.hud.coverage_panel.visible and not game.hud.debug_label.visible and not menu.visible and not game.pilot.paused,
  "A opens coverage alone and resumes play")
 await press_pad(JOY_BUTTON_RIGHT_STICK)
 check(menu.buttons.back().text=="Hide coverage map","Places offers to hide the active coverage map")
 await press_pad(JOY_BUTTON_DPAD_UP)
 await press_pad(JOY_BUTTON_A)
 check(not game.hud.coverage_panel.visible and not menu.visible and not game.pilot.paused,
  "The same controller action hides coverage and returns to play")
 await press_pad(JOY_BUTTON_RIGHT_STICK)
 await press_pad(JOY_BUTTON_DPAD_UP)
 await press_pad(JOY_BUTTON_A)
 check(game.hud.coverage_panel.visible and not travel.busy and travel.map_epoch==epoch and travel.history==history,
  "Opening and closing coverage leaves the destination and travel history intact")
 game.controls.assign_device(previous_device)
func run():
 game=load("res://main.tscn").instantiate();root.add_child(game);await create_timer(.2).timeout
 var debug_key=InputEventKey.new();debug_key.physical_keycode=KEY_F2
 await press(debug_key)
 check(game.hud.debug_enabled and not game.hud.coverage_panel.visible,"F2 enables diagnostics and hides the coverage map at the pond")
 var travel=game.travel;var item=travel.place("tokyo_imperial_palace");var data=WorldTiles.manifest(item)
 check(not data.is_empty() and not data.has("error"),"Actual Tokyo tile pack is installed and structurally valid")
 if data.is_empty() or data.has("error"):await game.shutdown(1);return
 var old=game.woodland;var path=str(item.tile_manifest)
 WorldTiles.cache[path]={"error":"Injected invalid tile manifest"};travel.request(item.id);await process_frame
 check(game.woodland==old and travel.current_id=="home_woodland_pond" and not travel.busy,"Invalid manifest leaves the current world active")
 var damaged=data.duplicate()
 # Check the injected bad entry first, even on a cold pack or a slow drive.
 var bad_files:Dictionary={}
 bad_files[data.overview_scene]="0".repeat(64)
 bad_files.merge(data.files)
 damaged.files=bad_files;WorldTiles.cache[path]=damaged
 travel.request(item.id);await wait_idle()
 check(not travel.busy and game.woodland==old and travel.current_id=="home_woodland_pond"
  and travel.last_error=="The scenery file %s failed its checksum check."%data.overview_scene,
  "A failed overview checksum names the file and preserves the old world and collision")
 var staged_seen=[]
 var cancel_staged=func():
  if is_instance_valid(travel.staged):
   staged_seen.append(true)
   travel.cancel()
 travel.changed.connect(cancel_staged)
 WorldTiles.cache[path]=data;travel.request(item.id);await wait_idle()
 travel.changed.disconnect(cancel_staged)
 check(staged_seen.size()==1,"Travel stages arrival tiles before switching worlds")
 await create_timer(.2).timeout
 check(game.woodland==old and travel.current_id=="home_woodland_pond" and game.pilot.is_on_floor(),"Cancelling staged tile loading preserves the playable old world")
 travel.request(item.id);await wait_idle();await create_timer(3).timeout
 check(game.woodland is TiledMeshWorld and travel.current_id==item.id,"A cancelled tile pack can be requested again successfully")
 check(not ResourceLoader.has_cached(str(item.scene)),"Tiled travel never loads the original full-resolution GLB")
 if game.woodland is TiledMeshWorld:
  var stream=game.woodland.streaming_state()
  check(stream.resident<stream.total and stream.pending==0 and stream.error.is_empty(),"Settled arrival keeps only nearby detail resources resident")
  check(game.pilot.is_on_floor() and game.pilot.position.distance_to(game.woodland.spawn_point)<.2,"Checked arrival stands on real source collision")
  var map=game.hud.coverage_map
  check(game.hud.coverage_panel.visible and map.world==game.woodland,"F2 shows the coverage map for a streamed destination")
  var marker=Vector2(game.pilot.position.x,game.pilot.position.z)/float(game.woodland.manifest.tile_size)
  check(marker.is_equal_approx(map.marker_cell) and map.cell_bounds.has_point(Vector2i(marker.floor())),"The position marker uses the same tile coordinates as coverage")
  check(game.woodland.tiles.keys().all(func(cell):return map.cell_bounds.has_point(cell)),"The coverage map fits every tile, including negative grid coordinates")
  await check_coverage_toggle(debug_key)
 travel.request("rome_colosseum");await wait_idle();await create_timer(.5).timeout
 check(game.woodland is TiledMeshWorld and travel.current_id=="rome_colosseum" and game.pilot.is_on_floor(),"Travel between two tiled packs registers the correct collision")
 check(game.hud.coverage_panel.visible and game.hud.coverage_map.world==game.woodland,"The coverage map switches to the newly loaded destination")
 travel.request("home_woodland_pond");await wait_idle();await create_timer(.3).timeout
 check(not game.woodland is TiledMeshWorld and game.pilot.is_on_floor(),"Returning to the procedural pond restores the original world contract")
 check(not game.hud.coverage_panel.visible,"Returning to the pond hides the coverage map")
 game.travel_menu.open()
 check(not game.travel_menu.destinations.has(ExplorerTravelMenu.COVERAGE_ACTION),"Places omits the map control at the pond")
 game.travel_menu.close()
 var missing=item.duplicate();missing.tile_manifest="res://assets/worlds/not_installed/manifest.json"
 check(WorldTiles.manifest(missing).is_empty(),"An absent optional tile pack retains compatibility with original asset imports")
 var file=FileAccess.open("res://../state/tile_travel_smoke.json",FileAccess.WRITE);file.store_string(JSON.stringify({"checks":checks,"failures":failures}," ")+"\n");file.close()
 print("TILE_TRAVEL_SMOKE "+JSON.stringify({"checks":checks.size(),"failures":failures}))
 await game.shutdown(0 if failures.is_empty() else 1)
