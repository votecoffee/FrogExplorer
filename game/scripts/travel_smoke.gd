extends Node

var checks=[]
var failures=[]
func check(condition:bool,text:String):
 checks.append({"test":text,"passed":condition})
 if not condition:failures.append(text)
 print(("PASS " if condition else "FAIL ")+text)

func wait(seconds:float):await get_tree().create_timer(seconds).timeout

func finish_trip(travel:WorldTravel):
 var deadline=Time.get_ticks_msec()+15000
 while travel.busy and Time.get_ticks_msec()<deadline:await get_tree().process_frame
 check(not travel.busy,"Travel completes within 15 seconds")
 await wait(.25)

func check_places_filters(game):
 var menu:ExplorerTravelMenu=game.travel_menu
 var filters=ExplorerTravelMenu.BrowseFilter
 var travel:WorldTravel=game.travel
 var random_category=travel.category
 var device:int=game.controls.device
 menu.open()
 check(game.pilot.paused and menu.destinations.has("home_woodland_pond"),"Places opens on All with the frog paused")

 var right=InputEventKey.new();right.keycode=KEY_RIGHT;right.physical_keycode=KEY_RIGHT;right.pressed=true
 Input.parse_input_event(right);await wait(.05)
 right.pressed=false;Input.parse_input_event(right)
 check(menu.browse_filter==filters.CITIES and menu.destinations.has("helsinki_senate_square"),"Right arrow selects the Cities filter")
 check(menu.destinations.all(func(id):return id.begins_with("@") or travel.place(id).category=="city"),"Cities shows only city destinations")

 game.controls.device=42
 var pad=InputEventJoypadButton.new();pad.device=42;pad.button_index=JOY_BUTTON_DPAD_RIGHT;pad.pressed=true
 Input.parse_input_event(pad);await wait(.05)
 pad.pressed=false;Input.parse_input_event(pad)
 game.controls.device=device
 check(menu.browse_filter==filters.LANDMARKS and menu.destinations.has("machu_picchu"),"The assigned D-pad can switch to Landmarks")

 menu.filter_buttons[filters.ACTIVITIES].pressed.emit()
 check(menu.destinations.has("lily_code_garden") and not menu.destinations.has("helsinki_senate_square"),"Activity filter shows Lily Code Garden and hides city destinations")
 menu.filter_buttons[filters.LARGE].pressed.emit()
 check(menu.destinations.has("tokyo_imperial_palace") and menu.destinations.all(func(id):return id.begins_with("@") or menu._badge_kind(travel.place(id)) in ["large","large_detail"]),"Large maps uses the same coverage rule as the map badge")

 var catalog=travel.catalog.duplicate()
 var helsinki=travel.place("helsinki_senate_square").duplicate()
 helsinki.detail_tier="high"
 travel.catalog.assign([helsinki,travel.place("home_woodland_pond")])
 menu.filter_buttons[filters.DETAIL].pressed.emit()
 check(menu.destinations.has("helsinki_senate_square") and not menu.destinations.has("home_woodland_pond"),"High detail shows places with the HD badge")
 travel.catalog.assign(catalog.filter(func(item):return item.get("detail_tier","")!="high"))
 menu.filter_buttons[filters.DETAIL].pressed.emit()
 check(menu.destinations[menu.selected]=="@show_all" and "No places" in menu.details.text,"An empty filter offers a return to All")
 menu.handle_action("croak")
 travel.catalog.assign(catalog)
 check(menu.visible and menu.browse_filter==filters.ALL and menu.destinations.has("home_woodland_pond"),"Show all resets the filter and keeps Places open")
 check(travel.category==random_category,"Browsing filters preserve the random travel category")
 menu.handle_action("help")
 check(not game.pilot.paused and not menu.visible,"Closing Places restores the previous pause state")

func press_places_key(key:Key, codepoint:int=0):
 var event=InputEventKey.new()
 event.keycode=key;event.physical_keycode=key;event.unicode=codepoint;event.pressed=true
 Input.parse_input_event(event);await wait(.05)
 event.pressed=false;Input.parse_input_event(event)

func check_places_search(game):
 var menu:ExplorerTravelMenu=game.travel_menu
 var travel:WorldTravel=game.travel
 menu.open()
 await press_places_key(KEY_SLASH,47)
 check(menu.search.has_focus() and menu.search.text.is_empty(),"Slash focuses the Places search field")
 await press_places_key(KEY_H,104)
 await press_places_key(KEY_N,110)
 await press_places_key(KEY_T,116)
 check(menu.visible and not travel.busy and menu.search.text=="hnt","Typing H, N, and T searches without invoking travel shortcuts")

 menu.search.text="MONTREAL";menu.search.text_changed.emit(menu.search.text)
 check(menu.destinations[menu.selected]=="montreal_sainte_elisabeth","A case-insensitive search finds Montréal by its unaccented identifier")
 menu.filter_buttons[ExplorerTravelMenu.BrowseFilter.ACTIVITIES].pressed.emit()
 check(menu.destinations[menu.selected]=="@show_all","Search respects the active browse filter")
 await press_places_key(KEY_ENTER)
 check(menu.visible and menu.search.text.is_empty() and menu.browse_filter==ExplorerTravelMenu.BrowseFilter.ALL,"Show all clears both search and filter without travelling")

 menu.search.text="FINLAND  Senate";menu.search.text_changed.emit(menu.search.text)
 check(menu.destinations[menu.selected]=="helsinki_senate_square","Search matches multiple words in any order")
 menu.search.caret_column=menu.search.text.length()
 await press_places_key(KEY_LEFT)
 check(menu.search.caret_column==menu.search.text.length()-1 and menu.browse_filter==ExplorerTravelMenu.BrowseFilter.ALL,"Left moves the text cursor while search has focus")
 await press_places_key(KEY_DOWN)
 check(menu.destinations[menu.selected]=="@random","Down moves through search results while the field has focus")
 await press_places_key(KEY_UP)
 await press_places_key(KEY_ESCAPE)
 check(menu.visible and not menu.search.has_focus(),"Escape leaves search focus and keeps Places open")
 await press_places_key(KEY_ESCAPE)
 check(not menu.visible,"Escape closes Places after leaving the field")

 menu.open()
 check(menu.search.text.is_empty(),"Reopening Places starts with a blank search")
 await press_places_key(KEY_SLASH,47)
 menu.search.text="senate finland";menu.search.text_changed.emit(menu.search.text)
 await press_places_key(KEY_ENTER)
 await finish_trip(travel)
 check(not menu.visible and travel.current_id=="helsinki_senate_square","Enter in Search travels to the selected destination")

func check_places_favorites(game):
 var menu:ExplorerTravelMenu=game.travel_menu
 var travel:WorldTravel=game.travel
 var helsinki="helsinki_senate_square"
 var montreal="montreal_sainte_elisabeth"
 var epoch=travel.map_epoch
 var history=travel.history.duplicate()
 menu.open()
 menu.selected=menu.destinations.find(helsinki);menu._highlight()
 await press_places_key(KEY_F,102)
 var star:Button=menu.buttons[menu.selected].get_parent().get_node("Favorite")
 check(helsinki in travel.favorites and star.text=="★","F stars the selected destination and fills its star")

 menu.selected=menu.destinations.find(montreal);menu._highlight()
 var device:int=game.controls.device
 game.controls.device=42
 var pad=InputEventJoypadButton.new();pad.device=42;pad.button_index=JOY_BUTTON_Y;pad.pressed=true
 Input.parse_input_event(pad);await wait(.05)
 pad.pressed=false;Input.parse_input_event(pad)
 game.controls.device=device
 check(montreal in travel.favorites,"Y on the assigned gamepad stars the selected destination")
 await press_places_key(KEY_LEFT)
 var shown_places=menu.destinations.filter(func(id):return not id.begins_with("@"))
 check(menu.browse_filter==ExplorerTravelMenu.BrowseFilter.FAVORITES and shown_places==[helsinki,montreal],"Favorites lists the two starred destinations")

 var path="res://../state/favorites-smoke.json"
 var saved=WorldTravel.new()
 saved.catalog.assign(travel.catalog)
 check(travel._save_favorites(travel.favorites,path)==OK,"Favorites can be saved to the test profile")
 saved._load_favorites(path)
 check(saved.favorites==travel.favorites,"A new travel instance loads both stored favorites")

 star=menu.buttons[menu.selected].get_parent().get_node("Favorite")
 star.pressed.emit()
 check(travel.favorites==[helsinki] and not menu.destinations.has(montreal),"Clicking a filled star removes the place from Favorites")
 check(travel._save_favorites(travel.favorites,path)==OK,"Updating favorites replaces the previous save")
 saved._load_favorites(path)
 check(saved.favorites==[helsinki],"Reloaded favorites reflect the removal")
 saved.free()

 await press_places_key(KEY_F,102)
 check(travel.favorites.is_empty() and menu.destinations[menu.selected]=="@show_all","Removing the last favorite offers Show all places")
 check(menu.visible and travel.map_epoch==epoch and travel.history==history and not travel.busy,"Starring and unstarring preserve the current map and travel history")
 menu.handle_action("help")

func check_recent_places(game):
 var menu:ExplorerTravelMenu=game.travel_menu
 var travel:WorldTravel=game.travel
 var home="home_woodland_pond"
 var helsinki="helsinki_senate_square"
 var montreal="montreal_sainte_elisabeth"
 var history=travel.history.duplicate()
 var catalog=travel.catalog.duplicate()
 var unavailable=travel.place(helsinki).duplicate()
 unavailable.id="recent_unavailable";unavailable.status="planned"
 travel.catalog.append(unavailable)

 travel.history.clear()
 menu.open(ExplorerTravelMenu.BrowseFilter.FAVORITES)
 await press_places_key(KEY_LEFT)
 check(menu.browse_filter==ExplorerTravelMenu.BrowseFilter.RECENT and menu.destinations[menu.selected]=="@show_all","Recent offers Show all places when the history is empty")
 check("No recent destinations" in menu.details.text,"Recent explains how to start a travel history")

 var visits=[helsinki,home,montreal,helsinki,unavailable.id]
 travel.history.assign(visits)
 menu.filter_buttons[ExplorerTravelMenu.BrowseFilter.RECENT].pressed.emit()
 var shown_places=menu.destinations.filter(func(id):return not id.begins_with("@"))
 check(shown_places==[unavailable.id,helsinki,montreal,home],"Recent shows each known destination once, newest visit first")
 check(menu.buttons[menu.selected].disabled and "still being prepared" in menu.details.text,"An unavailable recent destination keeps its explanation")
 check(travel.history==visits,"Browsing Recent preserves the complete travel history")
 menu.search.text="pond";menu.search.text_changed.emit(menu.search.text)
 shown_places=menu.destinations.filter(func(id):return not id.begins_with("@"))
 check(menu.destinations[menu.selected]==home and shown_places==[home],"Search can narrow the Recent list")

 travel.catalog.assign(catalog);travel.history.assign(history)
 var epoch=travel.map_epoch
 await press_places_key(KEY_ENTER)
 await finish_trip(travel)
 check(not menu.visible and travel.current_id==home and travel.map_epoch==epoch+1,"Enter revisits the selected recent destination")

func check_hd_place_status(game):
 var menu:ExplorerTravelMenu=game.travel_menu
 var travel:WorldTravel=game.travel
 var catalog=travel.catalog.duplicate()
 var history=travel.history.duplicate()
 var epoch=travel.map_epoch
 var pack=travel.place("helsinki_city_center").duplicate()
 pack.name="Test HD district"
 pack.profiles=[travel.profile()]
 pack.scene="res://assets/worlds/hd_menu_test/no_scene.glb"
 pack.tile_manifest=""
 travel.catalog[travel.catalog.find(travel.place(pack.id))]=pack
 var smaller=travel.place("helsinki_senate_square")
 var action=ExplorerTravelMenu.SMALLER_MAP_ACTION+str(smaller.id)
 menu.open()
 menu.filter_buttons[ExplorerTravelMenu.BrowseFilter.ALL].pressed.emit()
 var pack_row:=menu.destinations.find(pack.id)
 check(pack_row>=0 and menu.buttons[pack_row].disabled,"All lists uninstalled HD maps with travel disabled")
 check(not travel.available_places().has(pack) and not travel.random_candidates().has(pack),"Uninstalled HD maps are excluded from available and random travel")

 menu.search.text="test HD district";menu.search.text_changed.emit(menu.search.text)
 check(menu.destinations[menu.selected]==pack.id and "unavailable" in menu.buttons[menu.selected].text,"All search finds uninstalled HD destinations")
 check("has not been registered" in menu.details.text and "Windows source" in menu.details.text and pack.id in menu.details.text,
  "An unavailable destination names the pack and explains how to set it up")
 check(menu.destinations.has("@hd_setup"),"HD setup guide is available in All search")
 menu.filter_buttons[ExplorerTravelMenu.BrowseFilter.CITIES].pressed.emit()
 check(menu.destinations[menu.selected]==pack.id and menu.buttons[menu.selected].disabled,"Cities retains and disables the matching missing pack")
 menu.filter_buttons[ExplorerTravelMenu.BrowseFilter.DETAIL].pressed.emit()
 check(menu.destinations[menu.selected]==pack.id and menu.buttons[menu.selected].disabled,"High detail retains and disables the matching missing pack")
 await press_places_key(KEY_UP)
 var rect:=menu.buttons[menu.destinations.find(pack.id)].get_global_rect()
 var click:=InputEventMouseButton.new()
 click.button_index=MOUSE_BUTTON_LEFT;click.position=rect.get_center();click.pressed=true
 get_viewport().push_input(click,true);await wait(.05)
 click.pressed=false;get_viewport().push_input(click,true)
 check(menu.destinations[menu.selected]==pack.id and "Windows source" in menu.details.text,"Clicking the disabled row selects its setup details")
 await press_places_key(KEY_ENTER)
 var old_device:int=game.controls.device
 game.controls.device=42
 var confirm:=InputEventJoypadButton.new();confirm.device=42;confirm.button_index=JOY_BUTTON_A;confirm.pressed=true
 Input.parse_input_event(confirm);await wait(.05)
 confirm.pressed=false;Input.parse_input_event(confirm)
 game.controls.device=old_device
 await press_places_key(KEY_F,102)
 check(menu.visible and not travel.busy and travel.map_epoch==epoch and travel.history==history,"Activating an unavailable HD pack keeps Places open and preserves the trip")
 check(pack.id not in travel.favorites,"Unavailable HD packs cannot be starred from their status row")
 travel.favorites.append(pack.id)
 menu.filter_buttons[ExplorerTravelMenu.BrowseFilter.FAVORITES].pressed.emit()
 check(menu.destinations[menu.selected]==pack.id and menu.buttons[menu.selected].disabled,"An existing favorite stays visible when its map pack is missing")
 await press_places_key(KEY_F,102)
 check(pack.id not in travel.favorites,"A missing favorite can be removed")
 menu.filter_buttons[ExplorerTravelMenu.BrowseFilter.DETAIL].pressed.emit()
 check(menu.destinations.find(action)==menu.selected+1,"Search keeps the smaller Helsinki map action next to the unavailable larger map")

 var ready_status=smaller.status
 smaller.status="planned";menu.search.text_changed.emit(menu.search.text)
 check(not menu.destinations.has(action),"Places hides the smaller map action when its scenery is unavailable")
 smaller.status=ready_status;menu.search.text_changed.emit(menu.search.text)
 await press_places_key(KEY_DOWN)
 check(menu.destinations[menu.selected]==action and "Mapped extent" in menu.details.text,"Down selects the smaller map and shows its coverage")
 await press_places_key(KEY_ENTER)
 await finish_trip(travel)
 check(not menu.visible and travel.current_id==smaller.id and travel.map_epoch==epoch+1 and game.pilot.is_on_floor(),
  "Enter travels directly to the bundled Senate Square collision")
 check(travel.history.size()==history.size()+1 and travel.history.back()==smaller.id,"Only the selected smaller map is added to travel history")
 menu.open()
 check(not menu.destinations.has(action),"The smaller map action is hidden when already there")
 menu.close()
 travel.catalog.assign(catalog)
 travel.request("home_woodland_pond");await finish_trip(travel)

func check_hd_pack_diagnostics(travel:WorldTravel):
 var item=travel.place("helsinki_city_center").duplicate()
 item.scene="res://assets/worlds/hd_diagnostics_test/no_scene.glb"
 item.tile_manifest=""
 check("has not been registered" in travel.unavailable(item),"HD diagnostics distinguish unregistered packs")
 item.tile_manifest="res://assets/worlds/hd_diagnostics_test/manifest.json"
 check("pack is missing" in travel.unavailable(item),"HD diagnostics distinguish packs whose files are absent")

 var bundled=travel.place("helsinki_senate_square")
 var path=str(bundled.tile_manifest)
 item.tile_manifest=path.get_base_dir()+"/missing_hd_test_manifest.json"
 check("manifest is missing" in travel.unavailable(item),"HD diagnostics distinguish an existing folder without its manifest")

 var manifest=WorldTiles.manifest(bundled)
 item.tile_manifest=path
 WorldTiles.cache[path]={"error":"Synthetic manifest error"}
 check("manifest is invalid" in travel.unavailable(item),"HD diagnostics distinguish a malformed manifest")
 var partial=manifest.duplicate()
 partial.overview_scene="missing_hd_test_overview.tscn"
 WorldTiles.cache[path]=partial
 check("overview is missing" in travel.unavailable(item),"HD diagnostics distinguish a manifest with a missing overview")
 WorldTiles.cache[path]=manifest

func check_hd_trip_failure(game):
 var menu:ExplorerTravelMenu=game.travel_menu
 var travel:WorldTravel=game.travel
 var original=travel.place("helsinki_city_center")
 var index=travel.catalog.find(original)
 var pack=travel.place("helsinki_senate_square").duplicate()
 pack.id=original.id;pack.name="Test HD trip";pack.distribution="optional_download";pack.detail_tier="high"
 var action=ExplorerTravelMenu.SMALLER_MAP_ACTION+"helsinki_senate_square"
 var manifest=WorldTiles.manifest(pack)
 var damaged=manifest.duplicate(true)
 var missing="missing_hd_test_credit.png"
 var other_missing="other_missing_hd_test_credit.png"
 damaged.files[missing]="0".repeat(64)
 damaged.files[other_missing]="0".repeat(64)
 pack.credit_logos=[manifest.folder+"/"+missing]
 var other=pack.duplicate()
 other.id="other_hd_test";other.name="Another HD district"
 other.credit_logos=[manifest.folder+"/"+other_missing]
 WorldTiles.cache[pack.tile_manifest]=damaged
 travel.catalog[index]=pack
 var old=game.woodland
 var epoch=travel.map_epoch
 var history=travel.history.duplicate()

 check(travel.random_candidates().has(pack),"A ready HD map is eligible for random travel")
 travel.request(pack.id);travel.cancel()
 check(travel.random_candidates().has(pack),"Cancelling a trip leaves the HD map eligible for random travel")
 menu.open()
 menu.filter_buttons[ExplorerTravelMenu.BrowseFilter.DETAIL].pressed.emit()
 menu.search.text=pack.name;menu.search.text_changed.emit(pack.name)
 check(menu.destinations[menu.selected]==pack.id and not menu.unavailable_places.has(pack.id),"An HD map can pass availability before its dependencies are checked")
 check(not menu.destinations.has(action),"A ready larger map does not show a recovery action before a failed trip")
 await press_places_key(KEY_ENTER)
 await finish_trip(travel)
 check(not menu.visible and travel.status=="failed" and game.woodland==old and travel.map_epoch==epoch and travel.history==history,
  "A missing HD dependency preserves the current scenery and travel history")
 check(not travel.random_candidates().has(pack) and travel.available_places().has(pack),
  "A failed HD map leaves the random pool and remains available for manual retry")
 var catalog=travel.catalog.duplicate()
 travel.catalog.assign([pack])
 check(travel.choose_random().is_empty(),"Random travel skips a failed HD map even when it is the only option")
 travel.catalog.assign(catalog)
 menu.open()
 check(menu.destinations[menu.selected]==pack.id and "last trip failed" in menu.buttons[menu.selected].text,
  "Reopening Places selects and marks the failed HD map in the active filter")
 check(("The scenery file %s is missing."%missing) in menu.details.text and menu.destinations.has("@hd_setup"),
  "The failed map keeps the exact filename and the HD setup guide available after the toast")
 check(menu.destinations.find(action)==menu.selected+1,"A failed Helsinki HD trip offers the smaller map beside the retry")

 menu.close()
 travel.catalog.append(other)
 travel.request(other.id);await finish_trip(travel)
 menu.open()
 check(menu.destinations[menu.selected]==other.id and ("The scenery file %s is missing."%other_missing) in menu.details.text,
  "Places selects the newest failure and shows that destination's own filename")
 menu.search.text=pack.name;menu.search.text_changed.emit(pack.name)
 check(menu.destinations[menu.selected]==pack.id and "last trip failed" in menu.buttons[menu.selected].text
  and ("The scenery file %s is missing."%missing) in menu.details.text and menu.destinations.find(action)==menu.selected+1,
  "A second HD failure preserves the earlier error and smaller-map option")

 var portable=OS.has_feature("frog_portable")
 if portable:
  # Exported tiles resolve through Godot's resource remaps. A source-only HD
  # retry needs the original pack files. Unshare the injected manifest before
  # selecting Senate Square, which uses the same fixture geometry.
  WorldTiles.cache[pack.tile_manifest]=manifest
  await press_places_key(KEY_DOWN)
  await press_places_key(KEY_ENTER)
  await finish_trip(travel)
  check(travel.current_id=="helsinki_senate_square" and travel.map_epoch==epoch+1 and travel.last_error.is_empty() and game.pilot.is_on_floor(),
   "The portable game recovers from an HD file error by travelling to Senate Square")
 else:
  pack.credit_logos=[]
  await press_places_key(KEY_ENTER)
  await finish_trip(travel)
  check(travel.current_id==pack.id and travel.map_epoch==epoch+1 and travel.last_error.is_empty() and game.pilot.is_on_floor(),
   "Retrying a working pack arrives on its collision and clears the travel error")
 menu.open()
 menu.search.text=other.name;menu.search.text_changed.emit(other.name)
 check(menu.destinations[menu.selected]==other.id and "last trip failed" in menu.buttons[menu.selected].text
  and ("The scenery file %s is missing."%other_missing) in menu.details.text,
  "A successful visit elsewhere preserves the other HD map's error")
 menu.search.text=pack.name;menu.search.text_changed.emit(pack.name)
 if portable:
  check("last trip failed" in menu.buttons[menu.selected].text and ("The scenery file %s is missing."%missing) in menu.details.text,
   "The smaller map visit keeps the larger map's error visible")
 else:
  check("you are here" in menu.buttons[menu.selected].text and "Mapped extent" in menu.details.text,
   "A successful HD retry clears only that destination's failure marker")
 check(not menu.destinations.has(action),"A successful trip removes the smaller-map recovery action")
 menu.close()
 travel.request("home_woodland_pond");await finish_trip(travel)
 if portable:
  check(not travel.random_candidates().has(pack),"Successful travel to the smaller map preserves the HD exclusion")
 else:
  check(travel.random_candidates().has(pack),"Successful HD retry restores random eligibility after leaving the map")
 travel.catalog[index]=original
 travel.catalog.erase(other)
 travel.failed_hd_trips.erase(pack.id)
 travel.failed_hd_trips.erase(other.id)
 travel.city_checks.erase(pack.tile_manifest)
 WorldTiles.cache[pack.tile_manifest]=manifest

func check_expanded_woodland(game) -> void:
 var pond: WoodlandWorld = game.woodland
 var expansion := pond.get_node("WoodlandExpansion")
 var lake := WoodlandWorld.WoodlandExpansion.LAKE_CENTER
 check(pond.travel_bounds.size == Vector2(420,420) and pond.pond_material != pond.lake_material,
  "Home expands to 420 m square with distinct pond and lake surfaces")
 var lake_surface := pond.get_node("WoodlandLake") as MeshInstance3D
 var reflection := pond.get_node("LakeReflection") as ReflectionProbe
 var rocks := expansion.get_node("LakeBoulders")
 check(reflection.update_mode==ReflectionProbe.UPDATE_ONCE and reflection.box_projection
  and reflection.cull_mask==expansion.LAKE_REFLECTION_SOURCES
  and (lake_surface.layers & reflection.reflection_mask)!=0
  and (lake_surface.layers & reflection.cull_mask)==0
  and rocks.get_children().all(func(rock): return (rock.layers & reflection.cull_mask)!=0),
  "The lake captures static shoreline reflections once for its water surface")
 var daylight := pond.environment.sky
 var clouds := daylight.sky_material as ShaderMaterial
 check(clouds!=null and clouds.shader==preload("res://shaders/woodland_sky.gdshader")
  and daylight.process_mode==Sky.PROCESS_MODE_INCREMENTAL and daylight.radiance_size==Sky.RADIANCE_SIZE_512
  and pond.environment.fog_sky_affect<.5 and pond.environment.fog_aerial_perspective>0.0,
  "The shared daylight sky supplies cloud reflections and color for the distance haze")
 var origin := Vector3(lake.x,0,lake.y)
 var bed := pond.ground_hit(origin+Vector3.UP*10,-8,1)
 check(is_equal_approx(pond.water_level_at(origin.x,origin.z),0.0)
  and not bed.is_empty() and bed.position.y < -7.0
  and not is_finite(pond.water_level_at(205,199)),
  "The lake holds over 7 m of water with a solid bottom and dry outer woodland")
 var seams_are_solid := true
 for point: Vector2 in [Vector2(18,-4.7),Vector2(53.998,-14),Vector2(54.002,-14),Vector2(209,203)]:
  var terrain := pond.ground_hit(Vector3(point.x,22,point.y),-9,1)
  seams_are_solid = seams_are_solid and not terrain.is_empty()
  if not terrain.is_empty():
   seams_are_solid = seams_are_solid and absf(terrain.position.y-pond.ground_height(point.x,point.y)) < .15
 check(seams_are_solid,"Terrain collision is continuous from the clearing across tile seams to the edge")
 check_woodland_creek(pond,expansion)
 check_trail_margins(pond,expansion)
 check_woodland_wetlands(pond,expansion)
 var cover := expansion.get_node("GroundCover")
 var cover_batches := cover.get_children().filter(func(child): return child is MultiMeshInstance3D)
 check(cover_batches.size()==pond.Trees.SPECIES.size()+4
  and cover_batches.all(func(batch): return batch.multimesh.instance_count>0)
  and cover.find_children("*","CollisionObject3D",true,false).is_empty(),
  "Species-specific litter, stranded leaves, pebble bars and driftwood populate the map without blocking it")
 check_deadwood(pond,expansion,cover)
 check_stranded_leaves(pond,expansion,cover)
 check_forest_floor_detail(expansion,cover)
 check_log_fungi(pond)
 var exact_contacts := true
 for point: Vector2 in [Vector2(8.13,-4.81),Vector2(17.997,-6.13),Vector2(18.004,-6.13),
   Vector2(36.76,-26.27),Vector2(54.01,-13.73),Vector2(69.12,-1.81)]:
  var foot: Transform3D = expansion.terrain_pose(point)
  var support := pond.ground_hit(foot.origin+Vector3.UP*.08,foot.origin.y-.08,1)
  exact_contacts = exact_contacts and not support.is_empty()
  if not support.is_empty():
   exact_contacts = exact_contacts and support.position.distance_to(foot.origin)<.002 and support.normal.dot(foot.basis.y)>.995
 check(exact_contacts,"Litter and pebbles follow the exact terrain triangles across the clearing seam and lakebed")
 var clearing_floor := pond.get_node("PondGround").material_override as ShaderMaterial
 var outer_floor := expansion.floor_material as ShaderMaterial
 check(clearing_floor!=null and outer_floor!=null and outer_floor.shader==clearing_floor.shader
  and outer_floor.get_shader_parameter("exterior_tile")==true
  and clearing_floor.get_shader_parameter("exterior_tile")==false
  and clearing_floor.get_shader_parameter("pond_half_extent")==pond.POND
  and outer_floor.get_shader_parameter("lake_center")==expansion.LAKE_CENTER,
  "The clearing and terrain tiles share a floor shader with both shoreline profiles")
 var mist := expansion.get_node("LakeMist")
 var fragments := expansion.get_node("LakeRockFragments")
 check(fragments.get_child_count()==3
  and fragments.get_children().all(func(batch): return batch.multimesh.instance_count>0)
  and fragments.find_children("*","CollisionObject3D",true,false).is_empty(),
  "Small fragments of all three rock types sit beside the solid boulders")
 check(mist.get_child_count()==4 and rocks.get_child_count()>=12
  and rocks.get_children().all(func(rock): return rock.get_child(0) is StaticBody3D),
  "Localized mist and solid boulder formations are present at the lake")
 var stone_types := {}
 for rock: MeshInstance3D in rocks.get_children():
  var surface := rock.material_override as ShaderMaterial
  if surface:
   stone_types[surface.get_shader_parameter("stone_type")] = true
 check(stone_types.size()==3,"Lake boulders use granite, slate and sandstone surface profiles")
 check_lake_outcrops(pond,expansion,reflection.cull_mask)
 var forest_roots := expansion.get_node("ForestSurfaceRoots")
 check(forest_roots.get_child_count()==pond.Trees.SPECIES.size() and
  forest_roots.find_children("*","CollisionObject3D",true,false).is_empty(),
  "Detailed forest trees have terrain-following roots clear of player collision")
 var grove := expansion.get_node("MixedForest/TrailsideTrees")
 var ridge := expansion.get_node("MixedForest/AdirondackRidgeForest")
 var understory := expansion.get_node("NativeUnderstory")
 check(pond.Trees.SPECIES.all(func(species):return grove.has_node(NodePath(species)) or ridge.has_node(NodePath(species)))
  and pond.Plants.SPECIES.all(func(species):return understory.has_node(NodePath(species))),
  "The woodland route, lakeshore and ridge contain their tree and understory rosters")
 check_regional_hardwoods(pond,expansion,grove,cover)
 check_understory_variants(pond,understory)
 check_lake_ground_cover(pond,expansion)
 check_wetland_bands(pond,expansion,understory)
 check_regional_understory(pond,expansion,understory)
 check_spicebush(pond,expansion,understory)
 check_creeping_plants(understory)
 check_aquatic_plants(pond,expansion)
 check_riparian_plants(pond,expansion)
 check_lake_water_lilies(pond,expansion)
 check_frog_life(pond,float(game.clock))
 check_field_guide(game,pond)
 var added_trees := [pond.Trees.MAPLE,pond.Trees.HEMLOCK,pond.Trees.CEDAR]
 var batches_ready := true
 for index in added_trees.size():
  var species: StringName = added_trees[index]
  var batch: MultiMeshInstance3D = grove.get_node_or_null(NodePath(species))
  var litter: StringName = [&"MapleLeafLitter",&"HemlockNeedleLitter",&"CedarSprayLitter"][index]
  var climbable := pond.trees.any(func(tree):return tree.species==species and is_instance_valid(tree.collider))
  var specimens := batch.multimesh.instance_count if is_instance_valid(batch) else 0
  var crown := batch.multimesh.mesh.get_surface_count()==2 if is_instance_valid(batch) else false
  var has_litter := cover.has_node(NodePath(litter))
  if specimens<3 or not crown or not has_litter or not climbable:
   print("NEW_TREE %s trailside=%d separate_crown=%s litter=%s climbable=%s" %
    [species,specimens,crown,has_litter,climbable])
  batches_ready = batches_ready and specimens>=3 and crown and has_litter and climbable
 check(batches_ready,"New tree species have trailside crowns, leaf litter and climbable trunks in the clearing")
 check_conifer_crowns(expansion,grove)
 var cattail: Mesh = understory.get_node("BroadleafCattail").multimesh.mesh
 var leaves := cattail.surface_get_material(0) as ShaderMaterial
 var atlas := pond.canopy_material.get_shader_parameter("crown_leaves") as Texture2D
 var distant: StandardMaterial3D
 for woodlot in expansion.get_node("MixedForest").get_children():
  if not String(woodlot.name).begins_with("Grove_"):
   continue
  var stand := woodlot.get_node_or_null(^"WhiteOak") as MultiMeshInstance3D
  if stand:
   distant = stand.multimesh.mesh.surface_get_material(1) as StandardMaterial3D
   if distant:
    break
 check(leaves!=null and leaves.shader==pond.canopy_material.shader
  and atlas!=null and atlas.get_image().has_mipmaps()
  and distant!=null and distant.albedo_texture==atlas
  and distant.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR,
  "Near crowns animate and distant crowns share the mipmapped cutout atlas")
 var crown_sprays := true
 var grid := Vector2(pond.Trees.CROWN_ATLAS_GRID)
 var variants: int = pond.Trees.CROWN_SPRAYS_PER_SPECIES
 for index in pond.Trees.SPECIES.size():
  var species: StringName = pond.Trees.SPECIES[index]
  if not grove.has_node(NodePath(species)):
   continue
  var mesh: Mesh = grove.get_node(NodePath(species)).multimesh.mesh
  var arrays := mesh.surface_get_arrays(1)
  var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
  var shading: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
  var used := {}
  crown_sprays = crown_sprays and mesh.surface_get_material(1)==pond.canopy_material and uv.size()>=12
  for vertex in uv.size():
   if shading[vertex].y>-2.0 or shading[vertex].y<-3.0:
    continue
   var point := uv[vertex]
   var valid_tile := false
   for variant in variants:
    var slot := index*variants+variant
    var tile := Vector2(slot%pond.Trees.CROWN_ATLAS_GRID.x,floori(slot/grid.x))
    var local_uv := point*grid-tile
    valid_tile = valid_tile or Rect2(-.001,-.001,1.002,1.002).has_point(local_uv)
    if Rect2(.01,.01,.98,.98).has_point(local_uv):
     used[variant] = true
   crown_sprays = crown_sprays and valid_tile
  crown_sprays = crown_sprays and used.size()==variants
 check(crown_sprays,"Each trailside crown mixes its own two branch sprays and folds the nearby foliage")
 check_basswood(grove)
 check_grounded_woodland(pond,expansion)
 check_woodland_saplings(pond,expansion)
 var wildlife := expansion.get_node("LakeWildlife")
 var residents := {"Duck":0,"Goose":0,"Fish":0,"Crawdad":0}
 var habitat_ok := true
 # The first 21 actors are the inland lake's residents. The bay has its own population.
 for actor: Dictionary in wildlife.animals.slice(0,21):
  var animal: Node3D = actor.node
  var kind := str(animal.name).get_slice("_",0)
  residents[kind] += 1
  var position := animal.global_position
  var surface := pond.water_level_at(position.x,position.z)
  habitat_ok = habitat_ok and is_finite(surface)
  if kind == "Duck" or kind == "Goose":
   habitat_ok = habitat_ok and absf(position.y-surface)<.10
  elif kind == "Fish":
   habitat_ok = habitat_ok and surface-position.y>.20
  else:
   habitat_ok = habitat_ok and absf(position.y-pond.ground_height(position.x,position.z))<.03 and position.y<surface
 check(habitat_ok and residents=={"Duck":4,"Goose":3,"Fish":9,"Crawdad":5},
  "Ducks and geese paddle on the surface while fish swim below and crawdads follow the bed")
 var lake_time: float = wildlife.elapsed
 wildlife.elapsed = 0.0
 wildlife._process(0.0)
 var duck: Dictionary = wildlife.animals[0]
 var fish: Dictionary = wildlife.animals[7]
 var crayfish: Dictionary = wildlife.animals[16]
 var wake: MeshInstance3D = duck.wake
 var foot_angle: float = duck.feet[0].rotation.x
 var tail_angle: float = fish.tail.rotation.y
 var claw_angle: float = crayfish.jaws[0].rotation.y
 wildlife._process(.17)
 check(absf(duck.feet[0].rotation.x-foot_angle)>.1 and absf(fish.tail.rotation.y-tail_angle)>.1
  and absf(crayfish.jaws[0].rotation.y-claw_angle)>.03
  and absf(wake.global_position.y-pond.water_level_at(wake.global_position.x,wake.global_position.z)-.012)<.002,
  "The lake animates webbed feet, fish tails and claw joints while the wake stays at the waterline")
 wildlife.elapsed = lake_time
 wildlife._process(0.0)
 check_lake_reactions(game,wildlife)
 check_fish_escape_wave(game,wildlife)
 check_crayfish_tail_flip(game,wildlife)
 check_waterfowl_flocks(game,wildlife)
 check_waterfowl_feeding(game,wildlife)
 var visitors := pond.visitors
 check(visitors.herons.size()==2 and visitors.muskrats.size()==3 and visitors.salamanders.size()==3
  and visitors.swallowtails.size()==6 and visitors.striders.size()==15
  and visitors.find_children("*","CollisionObject3D",true,false).is_empty(),
  "The woodland adds five ambient wildlife types without blocking frog movement")
 var marsh_ready := true
 for actor in visitors.herons+visitors.muskrats+visitors.striders:
  var at: Vector3 = actor.node.global_position
  var level := pond.water_level_at(at.x,at.z)
  marsh_ready = marsh_ready and is_finite(level) and absf(at.y-level)<.22
 var salamanders_ready := true
 for actor in visitors.salamanders:
  salamanders_ready = salamanders_ready and not pond.in_water(actor.node.global_position) and pond.nearest_tree(actor.node.position,.08)<0
 check(marsh_ready and salamanders_ready,
  "Herons wade in the shallows, muskrats and striders stay at the surface, and salamanders stay on land")
 var clock := visitors.seconds
 visitors.seconds = 1.03
 visitors._process(0.0)
 var heron_before: Vector3 = visitors.herons[0].node.position
 var strider_before: Vector3 = visitors.striders[0].node.feet[1].pad.position
 var swimmer_before: Vector3 = visitors.muskrats[0].node.position
 var wing_before: float = visitors.swallowtails[0].wings[0].rotation.z
 visitors._process(.17)
 check(heron_before.distance_to(visitors.herons[0].node.position)>.035
  and swimmer_before.distance_to(visitors.muskrats[0].node.position)>.03
  and wing_before!=visitors.swallowtails[0].wings[0].rotation.z
  and strider_before!=visitors.striders[0].node.feet[1].pad.position,
  "Shoreline wildlife moves and the strider articulates its paired strokes")
 visitors.seconds = 6.18
 visitors._process(0.0)
 check(visitors.herons[0].neck.rotation.x< -1.0,"A wading heron lowers its neck in a fishing strike")
 visitors.seconds = clock
 visitors._process(0.0)
 check_heron_behavior(game,visitors)
 check_heron_flight(game,visitors)
 check_shore_wildlife_reactions(game,visitors)
 check_woodland_fauna(pond)
 check_western_ny_wildlife(game,pond.edge_fauna)
 check_land_reactions(game,pond.land_fauna)

 var pilot: FrogPilot = game.pilot
 var controls: ExplorerControls = game.controls
 pilot.reset_position(origin+Vector3.DOWN*.18)
 controls.remote_until = Time.get_ticks_msec()/1000.0+10.0
 controls.remote_move = Vector2.UP
 controls.remote_aux = Vector2.DOWN
 await wait(1.65)
 check(pilot.mode=="SWIM" and pilot.position.y < -1.0 and pilot.position.z < origin.z-.45,
  "The frog swims forward and dives below the old pond's depth with normal input")
 controls.remote_move = Vector2.ZERO
 controls.remote_aux = Vector2.UP
 await wait(.65)
 check(pilot.mode=="SWIM" and pilot.velocity.y>.20,"The frog can ascend from deeper water")

 var tree: Dictionary = pond.trees.back()
 var tree_index := pond.trees.size()-1
 var perch: Dictionary = tree.perch
 check(pond.tree_index_for_collider(tree.collider)==tree_index
  and pond.tree_index_for_perch(perch.collider)==tree_index and tree.canopy.size()>=20,
  "The Great Oak registers its thick trunk and lower branch with the climb system")
 var direction := .40
 var radial := Vector3(sin(direction),0,cos(direction))
 var foot: Vector3 = tree.center+radial*(tree.radius+.16)
 foot.y = pond.ground_height(foot.x,foot.z)+.02
 pilot.reset_position(foot)
 pilot.grab_cooldown = 0
 pilot.velocity = -radial*pilot.metrics.walk_speed()
 controls.remote_move = Vector2(-radial.x,-radial.z)
 controls.remote_aux = Vector2.ZERO
 await wait(.55)
 var angle: float = pilot.climb_angle
 check(pilot.mode=="CLIMB" and pilot.tree_index==tree_index and pilot.position.y>foot.y+.19,
  "Walking into the Great Oak attaches the frog and continues upward")
 controls.remote_move = Vector2.ZERO
 controls.remote_aux = Vector2.RIGHT
 await wait(.4)
 check(pilot.mode=="CLIMB" and absf(angle_difference(angle,pilot.climb_angle))>.035,
  "The frog can circle around the Great Oak's trunk")
 var entry: Vector3 = perch.entry
 pilot.climb_angle = atan2(entry.x,entry.z)
 pilot.position = pilot._trunk_position(tree,pilot.climb_angle,entry.y+.77,pilot.metrics.factor)
 controls.remote_move = Vector2.DOWN
 controls.remote_aux = Vector2.ZERO
 await wait(.75)
 check(pilot.mode=="LAND" and pilot.is_on_floor() and pilot._grounded_perch_tree()==tree_index,
  "Climbing down the Great Oak steps onto its broad lower branch")
 controls.neutralize()
 pilot.reset_position()
 await wait(.30)

func sample_wildlife_frog(game, point: Vector3) -> void:
 var frog: Node3D = game.pilot
 var original := frog.global_position
 frog.global_position = point
 game.woodland.update_wildlife_players(game.party.records)
 frog.global_position = original

func check_conifer_crowns(expansion: Node3D, trailside: Node3D) -> void:
 var forest := expansion.get_node("MixedForest")
 var old: Mesh = trailside.get_node("EasternWhitePine").multimesh.mesh
 var compact: MultiMeshInstance3D = forest.get_node_or_null("Grove_4_3/EasternWhitePine")
 var ridge: MultiMeshInstance3D = forest.get_node_or_null("Grove_4_2/EasternWhitePine")
 var compact_size := Vector3.ZERO if not compact else compact.multimesh.mesh.get_aabb().size
 var old_size := old.get_aabb().size
 check(compact!=null and ridge!=null and ridge.multimesh.mesh==old
  and old_size.x*old_size.z>1.15*compact_size.x*compact_size.z,
  "The shoreline ridge and trail carry broad old white pines while another grove grows tapered pines")
 var crown_base: Array[float] = []
 for species: String in ["NorthernWhiteCedar","EasternHemlock","EasternWhitePine"]:
  var mesh: Mesh = trailside.get_node(species).multimesh.mesh
  var points: PackedVector3Array = mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
  var lowest := INF
  for point in points:
   lowest = minf(lowest,point.y)
  crown_base.append(lowest/mesh.get_aabb().size.y)
 check(crown_base[0]+.12<crown_base[2] and crown_base[1]+.12<crown_base[2],
  "Cedar fans and hanging hemlock sprays reach lower on the trunk than the old pine crown")

func check_western_ny_wildlife(game, wildlife: Node3D) -> void:
 var world: WoodlandWorld = game.woodland
 check(wildlife.deer.size()==2 and wildlife.rabbits.size()==6 and wildlife.kingfishers.size()==2
  and wildlife.find_children("*","CollisionObject3D",true,false).is_empty(),
  "White-tailed deer, eastern cottontails and belted kingfishers inhabit the woodland")
 var saved_time: float = wildlife.seconds
 var doe: Dictionary = wildlife.deer[0]
 var doe_clock: float = doe.clock
 doe.clock = 6.36
 wildlife._walk_deer(0.0)
 var hoof: Vector3 = doe.legs[0].hoof.global_position
 var pose: Transform3D = wildlife.terrain_at.call(Vector2(hoof.x,hoof.z))
 var looked_down: bool = doe.neck.rotation.x< -1.25 and absf(hoof.y-pose.origin.y-.032)<.006
 sample_wildlife_frog(game,doe.node.global_position+Vector3.RIGHT*1.1)
 for step in 24:
  wildlife.seconds += .02
  wildlife._walk_deer(.02)
 check(looked_down and doe.alert>.98 and doe.neck.rotation.x>.09
  and absf(doe.neck.rotation.y)>.21,
  "A white-tailed deer grazes with grounded hooves, then raises its head to watch the frog")
 world.update_wildlife_players(game.party.records)
 var rabbit: Dictionary = wildlife.rabbits[0]
 var rabbit_clock: float = rabbit.clock
 rabbit.clock = .55
 wildlife._hop_rabbits(0.0)
 var apex: Vector3 = rabbit.node.global_position
 var hop_bed: Transform3D = wildlife.terrain_at.call(Vector2(apex.x,apex.z))
 rabbit.clock = 1.27
 wildlife._hop_rabbits(0.0)
 var resting: Vector3 = rabbit.node.global_position
 sample_wildlife_frog(game,resting+Vector3.RIGHT*.38)
 for step in 14:
  wildlife.seconds += .02
  wildlife._hop_rabbits(.02)
 check(apex.y-hop_bed.origin.y>.14 and rabbit.node.global_position.distance_to(resting)<.01
  and rabbit.alert>.95 and rabbit.ears[0].rotation.x<-.23,
  "An eastern cottontail hops above the trail edge and holds still when the frog comes close")
 world.update_wildlife_players(game.party.records)

 var kingfisher: Dictionary = wildlife.kingfishers[0]
 var kingfisher_clock: float = kingfisher.clock
 var lake_bird: Dictionary = wildlife.kingfishers[1]
 var lake_clock: float = lake_bird.clock
 kingfisher.clock = wildlife.KINGFISHER_REST+1.12
 lake_bird.clock = wildlife.KINGFISHER_REST+1.12
 wildlife._fly_kingfishers(0.0)
 var pool_dives := true
 for bird in wildlife.kingfishers:
  var dip: Vector3 = bird.node.global_position
  var water := world.water_level_at(dip.x,dip.z)
  pool_dives = pool_dives and is_finite(water) and dip.y<water-.05 and bird.ring.visible
 kingfisher.clock += 2.78
 lake_bird.clock += 2.78
 wildlife._fly_kingfishers(0.0)
 check(pool_dives and kingfisher.node.position.distance_to(kingfisher.perch)<.004
  and lake_bird.node.position.distance_to(lake_bird.perch)<.004,
  "Kingfishers plunge into both pools, make a ripple, and return to their perches")

 doe.clock = doe_clock
 doe.alert = 0.0
 doe.watch_until = -INF
 rabbit.clock = rabbit_clock
 rabbit.alert = 0.0
 rabbit.watch_until = -INF
 kingfisher.clock = kingfisher_clock
 lake_bird.clock = lake_clock
 wildlife.seconds = saved_time
 wildlife._process(0.0)

func check_heron_behavior(game, visitors: Node3D) -> void:
 var clock: float = visitors.seconds
 var world: WoodlandWorld = game.woodland
 var actor: Dictionary = visitors.herons[0]
 var bird: Node3D = actor.node
 var left: Node3D = actor.legs[0].sole
 var right: Node3D = actor.legs[1].sole
 var neck: Node3D = actor.neck
 var ripple: Node3D = actor.ripple
 visitors.seconds = 1.52
 visitors._process(0.0)
 var stance := left.global_position
 var lifted := right.global_position
 visitors._process(.11)
 var moving := right.global_position.distance_to(lifted)>.025
 var foot_bed: Transform3D = visitors.terrain_at.call(Vector2(stance.x,stance.z))
 check(moving and left.global_position.distance_to(stance)<.002 and absf(stance.y-foot_bed.origin.y-.016)<.002,
  "The heron swings one foot while the opposite foot remains on the same spot on the bed")

 var continuous_shallows := true
 for sample in 48:
  visitors.seconds = .4+sample*.44
  visitors._process(0.0)
  for candidate in visitors.herons:
   var point: Vector3 = candidate.node.global_position
   var surface := world.water_level_at(point.x,point.z)
   continuous_shallows = continuous_shallows and is_finite(surface) and surface-point.y<.24
 check(continuous_shallows,"Both heron paths remain in wading depth on outbound and return passes")
 visitors.seconds = visitors.HERON_PASS-.002
 visitors._process(0.0)
 var end_left := left.global_position
 var end_right := right.global_position
 visitors.seconds += .004
 visitors._process(0.0)
 check(left.global_position.distance_to(end_left)<.003 and right.global_position.distance_to(end_right)<.003,
  "The heron reverses its route without a jump in either planted foot")

 visitors.seconds = 5.77
 visitors._process(0.0)
 for step in 22:
  visitors._process(.02)
 var at := ripple.global_position
 check(ripple.visible and absf(at.y-world.water_level_at(at.x,at.z)-.009)<.002
  and Vector2(at.x,at.z).distance_to(Vector2(bird.position.x,bird.position.z))>.29,
  "A fishing strike places its expanding ripple at the submerged bill tip")

 actor.ripple_at = -INF
 visitors.seconds = 5.90
 visitors._process(0.0)
 var hunting_spot := bird.global_position
 sample_wildlife_frog(game,bird.to_global(Vector3(.94,.36,-.38)))
 for step in 45:
  visitors._process(.02)
 check(bird.global_position.distance_to(hunting_spot)<.003 and neck.rotation.x>.26
  and absf(neck.rotation.y)>.42 and not ripple.visible and visitors.herons[1].alert==0.0,
  "A nearby frog interrupts the heron's strike and the bird watches the frog without disturbing the other heron")
 world.update_wildlife_players(game.party.records)
 for step in 145:
  visitors._process(.02)
 check(absf(neck.rotation.y)<.003 and not ripple.visible and actor.alert==0.0,
  "The heron relaxes after the frog leaves without replaying the interrupted strike")

 actor.paused_for = 0.0
 actor.skipped_pass = -1
 visitors.seconds = 1.63
 visitors._process(0.0)
 var walking_spot := bird.global_position
 sample_wildlife_frog(game,bird.to_global(Vector3(.92,.36,-.33)))
 for step in 48:
  visitors._process(.02)
 var stop := bird.global_position
 var left_bed: Transform3D = visitors.terrain_at.call(Vector2(left.global_position.x,left.global_position.z))
 var right_bed: Transform3D = visitors.terrain_at.call(Vector2(right.global_position.x,right.global_position.z))
 visitors._process(.20)
 check(stop.distance_to(walking_spot)>.04 and stop.distance_to(bird.global_position)<.003
  and absf(left.global_position.y-left_bed.origin.y-.016)<.003
  and absf(right.global_position.y-right_bed.origin.y-.016)<.003,
  "A walking heron finishes the step in progress and waits on both feet")
 world.update_wildlife_players(game.party.records)
 for step in 89:
  visitors._process(.02)
 check(stop.distance_to(bird.global_position)>.10,
  "The heron resumes wading from the paused step after the frog moves away")
 for candidate in visitors.herons:
  candidate.paused_for = 0.0
  candidate.skipped_pass = -1
  candidate.watch_until = -INF
  candidate.ripple_at = -INF
  candidate.alert = 0.0
  candidate.look_yaw = 0.0
 visitors.seconds = clock
 visitors._process(0.0)

func check_heron_flight(game, visitors: Node3D) -> void:
 var clock: float = visitors.seconds
 var world: WoodlandWorld = game.woodland
 var actor: Dictionary = visitors.herons[0]
 var bird: Node3D = actor.node
 var wing: Node3D = actor.wings[0].shoulder
 visitors.seconds = 5.44
 visitors._walk_herons(0.0)
 var start := bird.global_position
 var original_contact: Vector3 = actor.legs[0].sole.global_position
 var near := bird.to_global(Vector3(.32,.20,-.16))
 sample_wildlife_frog(game,near)
 visitors.seconds += .02
 visitors._walk_herons(.02)
 check(not actor.flight.is_empty() and bird.global_position.distance_to(start)<.004
  and visitors.herons[1].flight.is_empty(),
  "A frog within the flush radius launches one heron without jumping its position")
 if not actor.flight.is_empty():
  var shallow_water := true
  for frame in 95:
   visitors.seconds += .02
   visitors._walk_herons(.02)
   shallow_water = shallow_water and not world.wildlife_ground_dry(Vector2(bird.position.x,bird.position.z))
  var stroke := wing.rotation.z
  visitors.seconds += .17
  visitors._walk_herons(.17)
  check(shallow_water and bird.position.y>2.30 and bird.global_position.distance_to(start)>4.0
   and wing.visible and absf(wing.rotation.z-stroke)>.15 and actor.neck_mesh.scale.y<.5
   and actor.legs[0].sole.position.z>.40,
   "The heron flies over open water with active wings, a tucked neck and trailing feet")
  var earlier_approach: float = actor.flight.next_approach
  while visitors.seconds<earlier_approach+.14:
   visitors.seconds += .02
   visitors._walk_herons(.02)
  check(not is_finite(actor.flight.landing_at) and actor.flight.next_approach>=earlier_approach+5.0
   and bird.position.y>2.30,
   "The heron stays on its circuit when a frog blocks the landing area")

  world.update_wildlife_players(game.party.records)
  var open_approach: float = actor.flight.next_approach
  while visitors.seconds<open_approach+.52:
   visitors.seconds += .02
   visitors._walk_herons(.02)
  var approaching := is_finite(actor.flight.landing_at) and bird.position.y<2.40
  var before_abort := bird.global_position
  sample_wildlife_frog(game,near)
  visitors.seconds += .02
  visitors._walk_herons(.02)
  var smooth_abort := bird.global_position.distance_to(before_abort)<.005 and not is_finite(actor.flight.landing_at)
  world.update_wildlife_players(game.party.records)
  for frame in 39:
   visitors.seconds += .02
   visitors._walk_herons(.02)
  check(approaching and smooth_abort and bird.global_position.y>before_abort.y+.10,
   "A frog entering during descent sends the heron back up from its current position")
  var deadline: float = actor.flight.next_approach+2.0
  while not actor.flight.is_empty() and visitors.seconds<deadline:
   visitors.seconds += .02
   visitors._walk_herons(.02)
  var above_bed := bird.position.y>-.25 and not world.wildlife_ground_dry(Vector2(bird.position.x,bird.position.z))
  check(actor.flight.is_empty() and bird.global_position.distance_to(start)<.005 and above_bed
   and not wing.visible and absf(bird.rotation.z)<.002
   and actor.legs[0].sole.global_position.distance_to(original_contact)<.004,
   "The clear approach ends at the original shallow foothold with wings folded and bank removed")
  visitors.seconds += .02
  visitors._walk_herons(.02)
  check(bird.global_position.distance_to(start)<.015 and actor.neck_mesh.scale.is_equal_approx(Vector3.ONE),
   "The grounded heron resumes its routine with no step or neck-shape jump")

 world.update_wildlife_players(game.party.records)
 for candidate in visitors.herons:
  candidate.flight = {}
  candidate.flight_cooldown = 0.0
  candidate.paused_for = 0.0
  candidate.skipped_pass = -1
  candidate.watch_until = -INF
  candidate.ripple_at = -INF
  candidate.alert = 0.0
  candidate.look_yaw = 0.0
 visitors.seconds = clock
 visitors._walk_herons(0.0)

func check_shore_wildlife_reactions(game, visitors: Node3D) -> void:
 var clock: float = visitors.seconds
 var world: WoodlandWorld = game.woodland
 visitors.seconds = .84
 visitors._process(0.0)
 var rat: Node3D = visitors.muskrats[0].node
 var tail: Node3D = visitors.muskrats[0].tail
 sample_wildlife_frog(game,rat.global_position+Vector3.UP*.22)
 visitors._process(.02)
 visitors._process(.08)
 var raised := tail.rotation.x<-.32 and rat.position.y>-.03
 visitors._process(.13)
 check(raised and tail.rotation.x>.15 and rat.position.y>-.10,
  "A nearby frog makes the muskrat raise and slap its tail before diving")
 visitors._process(.61)
 check(world.water_depth_at(rat.global_position)>.32 and rat.position.y>world.ground_height(rat.position.x,rat.position.z)
  and visitors.muskrats[1].node.position.y>-.05,
  "The startled muskrat dives without crossing the bed or startling a distant muskrat")
 world.update_wildlife_players(game.party.records)
 visitors._process(2.1)
 check(absf(rat.position.y)<.02 and is_finite(world.water_level_at(rat.position.x,rat.position.z)),
  "The muskrat resurfaces in the lake")

 var strider: Node3D = visitors.striders[0].node
 var at := strider.global_position
 sample_wildlife_frog(game,at+Vector3.RIGHT*.19)
 visitors._process(.02)
 var begins_here := at.distance_to(strider.global_position)<.002
 visitors._process(.12)
 check(begins_here and strider.global_position.x<at.x-.30 and strider.position.y>.04
  and strider.hop>.8 and not strider.feet[1].film.visible
  and is_finite(world.water_level_at(strider.position.x,strider.position.z)),
  "Water striders hop sharply away from a nearby frog without jumping positions or leaving the pond")
 world.update_wildlife_players(game.party.records)
 visitors._process(.20)
 check(absf(strider.position.y-.013)<.002 and strider.hop<.01 and strider.feet[0].film.visible
  and is_finite(world.water_level_at(strider.position.x,strider.position.z)),
  "The strider lands on the surface after its escape hop")
 var edge := Vector2(at.x,at.z)
 for step in 60:
  if world.wildlife_ground_dry(edge+Vector2.LEFT*.05):
   break
  edge += Vector2.LEFT*.05
 var shore_limit: Vector2 = visitors._clip_escape(edge,edge+Vector2.LEFT*.62,true)
 check(not world.wildlife_ground_dry(shore_limit) and world.wildlife_ground_dry(edge+Vector2.LEFT*.62),
  "An escape aimed at dry shore stops inside the water")

 var salamander: Node3D = visitors.salamanders[0].node
 var before := salamander.global_position
 sample_wildlife_frog(game,before+Vector3.RIGHT*.18)
 visitors._process(.02)
 for step in 27:
  visitors._process(.02)
 var sheltered := salamander.global_position
 var out_of_water := world.wildlife_ground_dry(Vector2(sheltered.x,sheltered.z))
 visitors._process(.22)
 visitors._process(.32)
 visitors._process(.46)
 check(sheltered.x<before.x-.45 and out_of_water and sheltered.distance_to(salamander.global_position)<.005,
  "The spotted salamander scurries across dry ground and waits there while a frog remains close")
 world.update_wildlife_players(game.party.records)
 for step in 105:
  visitors._process(.02)
 check(sheltered.distance_to(salamander.global_position)>.35
  and world.wildlife_ground_dry(Vector2(salamander.position.x,salamander.position.z)),
  "The salamander returns to its dry route after the frog leaves")

 for actor in visitors.muskrats:
  actor.dive_at = -INF
 for actor in visitors.striders+visitors.salamanders:
  actor.escape_at = -INF
 for actor in visitors.salamanders:
  actor.rest_until = -INF
 visitors.seconds = clock
 visitors._process(0.0)

func check_pond_reactions(game, wildlife: Node3D) -> void:
 var clock: float = wildlife.time
 var wake_time: float = wildlife.next_wake
 var wake: MeshInstance3D = wildlife._wake
 var wake_transform := wake.transform
 var wake_visible := wake.visible
 var wake_color: Color = wildlife._wake_material.albedo_color
 var bird_phases: PackedFloat32Array = wildlife._bird_flight_advance.duplicate()
 var darner_phases: PackedFloat32Array = wildlife._darner_flight_advance.duplicate()
 var turtle: Node3D = wildlife.basking_turtle
 var bask_position: Vector3 = wildlife.to_global(wildlife._bask_home)
 var bask_yaw := turtle.rotation.y

 wildlife.time = .70
 wildlife.next_wake = wildlife.time+1.25
 sample_wildlife_frog(game,bask_position+Vector3.RIGHT*.30)
 var entered_with_ripple := false
 for step in 20:
  var above_water := turtle.position.y>0.0
  wildlife.time += .04
  wildlife._update_turtles(.04)
  if above_water and turtle.position.y<=0.0:
   var crossing := turtle.global_position
   var ripple := wake.global_position
   entered_with_ripple = wake.visible and absf(ripple.y-.011)<.002 and is_equal_approx(wildlife.next_wake,wildlife.time+1.25)
   entered_with_ripple = entered_with_ripple and Vector2(crossing.x,crossing.z).distance_to(Vector2(ripple.x,ripple.z))<.002
 var underwater := turtle.global_position
 check(game.woodland.water_depth_at(underwater)>.20 and underwater.distance_to(bask_position)>1.0
  and entered_with_ripple,
  "The basking painted turtle slides off the stone and breaks the surface with a ripple")
 for step in 67:
  wildlife.time += .04
  wildlife._update_turtles(.04)
 check(turtle.global_position.distance_to(underwater)<.002,
  "The turtle stays in the water while the frog waits beside its basking stone")
 game.woodland.update_wildlife_players(game.party.records)
 for step in 120:
  wildlife.time += .04
  wildlife._update_turtles(.04)
 check(turtle.global_position.distance_to(bask_position)<.002,
  "The turtle returns to the original stone after the frog moves away")

 var swimmer: Node3D = wildlife.swimming_turtle
 sample_wildlife_frog(game,swimmer.global_position+Vector3.RIGHT*.30)
 for step in 10:
  wildlife.time += .04
  wildlife._update_turtles(.04)
 wildlife.next_wake = wildlife.time
 wildlife.time += .12
 wildlife._update_turtles(.12)
 check(swimmer.global_position.y<-.20 and wildlife.next_wake<wildlife.time,
  "The swimming painted turtle dives away from a frog and leaves no new wakes while submerged")
 game.woodland.update_wildlife_players(game.party.records)
 for step in 75:
  wildlife.time += .04
  wildlife._update_turtles(.04)
 check(swimmer.global_position.y>-.10 and wildlife.next_wake>wildlife.time,
  "The swimming turtle resurfaces and resumes making wakes once the frog leaves")

 wildlife.time = .70
 wildlife._update_birds()
 var bird: Node3D = wildlife.birds[0]
 var twig := bird.global_position
 sample_wildlife_frog(game,twig+Vector3.RIGHT*.25)
 wildlife._update_birds(.02)
 var push_off := bird.global_position.distance_to(twig)<.01
 wildlife.time += .34
 wildlife._update_birds(.34)
 check(push_off and bird.global_position.distance_to(twig)>.04
  and wildlife.time<wildlife.BIRD_REST,
  "A close frog startles the chickadee into a continuous early takeoff from its branch")

 wildlife.time = .70
 wildlife._update_darners()
 var darner: Node3D = wildlife.dragonflies[0]
 var reed := darner.global_position
 sample_wildlife_frog(game,reed+Vector3.RIGHT*.25)
 wildlife._update_darners(.02)
 var let_go := darner.global_position.distance_to(reed)<.01
 wildlife.time += .34
 wildlife._update_darners(.34)
 check(let_go and darner.global_position.distance_to(reed)>.04
  and wildlife.time<wildlife.DARNER_REST,
  "A close frog startles the hanging darner into an early flight without jumping positions")

 game.woodland.update_wildlife_players(game.party.records)
 wildlife.time = clock
 wildlife._bird_flight_advance = bird_phases
 wildlife._darner_flight_advance = darner_phases
 wildlife._bask_progress = 0.0
 wildlife._bask_hold = 0.0
 wildlife._swimmer_dive = 0.0
 wildlife._swimmer_hold = 0.0
 wildlife.next_wake = wake_time
 turtle.rotation.y = bask_yaw
 wake.transform = wake_transform
 wake.visible = wake_visible
 wildlife._wake_material.albedo_color = wake_color
 wildlife._update_turtles()
 wildlife._update_birds()
 wildlife._update_darners()

func check_lake_reactions(game, wildlife: Node3D) -> void:
 var clock: float = wildlife.elapsed
 var duck: Dictionary = wildlife.animals[0]
 var fish: Dictionary = wildlife.animals[7]
 var schoolmate: Dictionary = wildlife.animals[8]
 var other_school: Dictionary = wildlife.animals[12]
 var crawdad: Dictionary = wildlife.animals[16]
 sample_wildlife_frog(game,fish.node.global_position+Vector3.RIGHT*.24)
 for step in 30:
  wildlife._process(.02)
 check(fish.offset.x<-.68 and schoolmate.offset.length()>.33 and other_school.offset.is_zero_approx()
  and fish.node.position.y<-.22,
  "A nearby frog startles one fish school and its neighbors turn away together below the surface")
 sample_wildlife_frog(game,duck.node.global_position+Vector3.RIGHT*.34)
 wildlife._process(.24)
 check(duck.offset.x<-.65 and duck.wake.scale.z>1.20 and absf(duck.node.position.y)<.06,
  "The duck paddles away from a nearby frog and leaves a longer surface wake")
 var claw: Node3D = crawdad.claws[0]
 var defended := false
 sample_wildlife_frog(game,crawdad.node.global_position+Vector3.RIGHT*.59)
 for step in 16:
  wildlife._process(.02)
  defended = defended or claw.rotation.x>.19
 var retreat: float = crawdad.offset.length()
 var position: Vector3 = crawdad.node.global_position
 var ground: float = game.woodland.ground_height(position.x,position.z)
 check(crawdad.offset.x<-.16 and defended and crawdad.flip.is_empty() and absf(position.y-ground-.015)<.002,
  "The crawdad backs away with raised claws while staying on the lakebed")
 game.woodland.update_wildlife_players(game.party.records)
 wildlife._process(.85)
 var toward_shore := Vector2(66.0,0.0)
 var safe: Vector2 = wildlife._stay_in_water(Vector2.ZERO,toward_shore,-.14)
 check(crawdad.offset.length()<retreat*.71 and wildlife._bed(toward_shore)>=-.14
  and safe.x>0.0 and safe.x<toward_shore.x and wildlife._bed(safe)<-.14,
  "Wildlife settles back toward its route and retreats stop before dry ground")
 wildlife.elapsed = clock
 for animal in wildlife.animals:
  animal.offset = Vector2.ZERO
  animal.extra_beat = 0.0
  if animal.kind=="bird":
   reset_waterfowl_alarm(animal)
  elif animal.kind=="fish":
   animal.escape_at = -INF
  elif animal.kind=="crawdad":
   reset_crayfish_motion(animal)
 wildlife.school_ready_at.fill(0.0)
 wildlife._process(0.0)

func reset_crayfish_motion(crayfish: Dictionary) -> void:
 crayfish.guard = 0.0
 crayfish.flip = {}
 crayfish.next_flip = 0.0
 crayfish.offset = Vector2.ZERO

func check_crayfish_tail_flip(game, wildlife: Node3D) -> void:
 var clock: float = wildlife.elapsed
 var wave_ready: PackedFloat64Array = wildlife.school_ready_at.duplicate()
 var originals: Array[Dictionary] = []
 for index in wildlife.animals.size():
  originals.append(wildlife.animals[index])
  wildlife.animals[index] = originals[-1].duplicate(true)
 var world: WoodlandWorld = game.woodland
 var crayfish: Dictionary = wildlife.animals[16]
 var node: Node3D = crayfish.node
 var tail: Node3D = crayfish.fan
 var front_leg: Node3D = crayfish.legs[0]
 reset_crayfish_motion(crayfish)
 crayfish.center = Vector2(-17.9,7.7)
 crayfish.radii = Vector2.ZERO
 wildlife.elapsed = .76
 wildlife._process(0.0)
 var start := node.global_position
 var other: Dictionary = wildlife.animals[17]
 sample_wildlife_frog(game,start+Vector3.RIGHT*.26)
 wildlife._process(.02)
 check(not crayfish.flip.is_empty() and start.distance_to(node.global_position)<.004 and other.flip.is_empty(),
  "Only the close crayfish braces and starts its tail flip from the existing foothold")
 if not crayfish.flip.is_empty():
  var landing: Vector2 = crayfish.flip.from+crayfish.flip.path
  for step in 14:
   wildlife._process(.02)
  var curl := 0.0
  for joint in crayfish.abdomen:
   curl += joint.rotation.x
  var at := node.global_position
  var bed: float = world.ground_height(at.x,at.z)
  var backward := (node.global_position-start).dot(node.global_transform.basis.z)
  check(curl>2.1 and tail.rotation.x>.16 and backward>.45 and at.y>bed+.12
   and absf(front_leg.rotation.z)>.25 and at.y<-.19,
   "The segmented abdomen curls under the body, the legs tuck, and the crayfish jets backward above the bed")
  world.update_wildlife_players(game.party.records)
  var limit: float = wildlife.elapsed+1.0
  while not crayfish.flip.is_empty() and wildlife.elapsed<limit:
   wildlife._process(.02)
  var landed := node.global_position
  check(crayfish.flip.is_empty() and Vector2(node.position.x,node.position.z).distance_to(landing)<.006
   and absf(landed.y-world.ground_height(landed.x,landed.z)-.015)<.005
   and absf(tail.rotation.x)<.02 and absf(node.rotation.x)<.02,
   "The crayfish unfolds and returns to the lakebed at the end of the escape")
  var stride := front_leg.rotation.y
  wildlife._process(.18)
  check(absf(front_leg.rotation.y-stride)>.035 and node.global_position.distance_to(landed)>.06,
   "Walking resumes after the tail flip ends")

 reset_crayfish_motion(crayfish)
 crayfish.center = wildlife._feeding_shoal(Vector2(19,8),.175,0.0)
 wildlife._process(0.0)
 var bank := node.global_position
 var inward: Vector2 = -crayfish.center.normalized()
 sample_wildlife_frog(game,bank+Vector3(inward.x,0,inward.y)*.19)
 for step in 24:
  wildlife._process(.02)
 var near_bank := node.global_position
 check(crayfish.flip.is_empty() and crayfish.guard>.28
  and is_finite(world.water_level_at(near_bank.x,near_bank.z))
  and absf(near_bank.y-world.ground_height(near_bank.x,near_bank.z)-.015)<.005,
  "A threatened crayfish stays grounded where the water is too shallow to tail flip")
 world.update_wildlife_players(game.party.records)
 for index in originals.size():
  wildlife.animals[index] = originals[index]
 wildlife.school_ready_at = wave_ready
 wildlife.elapsed = clock
 wildlife._process(0.0)

func arrange_school(wildlife: Node3D, centers: Array[Vector2]) -> void:
 wildlife.school_ready_at.fill(0.0)
 for index in centers.size():
  var fish: Dictionary = wildlife.animals[index+7]
  fish.center = centers[index]
  fish.radii = Vector2.ZERO
  fish.escape_at = -INF
  fish.offset = Vector2.ZERO
  fish.extra_beat = 0.0
 wildlife._process(0.0)

func check_fish_escape_wave(game, wildlife: Node3D) -> void:
 var clock: float = wildlife.elapsed
 var prior_wave: PackedFloat64Array = wildlife.school_ready_at.duplicate()
 var originals: Array[Dictionary] = []
 for index in wildlife.animals.size():
  originals.append(wildlife.animals[index])
  wildlife.animals[index] = originals[-1].duplicate(true)
 var world: WoodlandWorld = game.woodland
 var first: Dictionary = wildlife.animals[7]
 var follower: Dictionary = wildlife.animals[8]
 var near_side: Dictionary = wildlife.animals[9]
 var far_side: Dictionary = wildlife.animals[10]
 var perch: Dictionary = wildlife.animals[12]
 wildlife.elapsed = .64
 var stations: Array[Vector2] = [
  Vector2(-10,4.5),Vector2(-7.98,4.8),Vector2(-8.4,5.7),Vector2(-8.05,3.5),Vector2(-6.86,4.5),
  Vector2(7,-5),Vector2(9,-5.4),Vector2(7.9,-6.3),Vector2(8.7,-4.2)]
 arrange_school(wildlife,stations)
 var initial_width: float = near_side.node.position.z-far_side.node.position.z
 var initial_depth: float = follower.node.position.y
 var follower_at: Vector3 = follower.node.global_position
 sample_wildlife_frog(game,first.node.global_position+Vector3.LEFT*.29)
 wildlife._process(.02)
 check(first.escape_at<=wildlife.elapsed and follower.escape_at>wildlife.elapsed+.10
  and follower.node.global_position.distance_to(follower_at)<.015 and not is_finite(perch.escape_at),
  "The shiner nearest the frog starts the escape while its neighbors respond later and perch stay on course")
 for step in 2:
  wildlife._process(.02)
 var body_bend: float = first.coat.get_shader_parameter("fish_bend")
 check(absf(body_bend)>.77 and absf(first.tail.position.x)>.09 and first.offset.length()<.09,
  "The startled fish coils its body and shifts its tail socket before darting")
 world.update_wildlife_players(game.party.records)
 for step in 32:
  wildlife._process(.02)
 var expanded: float = near_side.node.position.z-far_side.node.position.z
 check(follower.offset.x>.50 and follower.node.position.y<initial_depth-.17
  and expanded>initial_width+.48 and not is_finite(perch.escape_at),
  "The escape wave continues after the frog passes, sending shiners into different lanes and depths")
 for step in 200:
  wildlife._process(.03)
 check(follower.offset.length()<.10 and absf(near_side.node.position.z-far_side.node.position.z-initial_width)<.15,
  "The shiners close their gaps and return to their cruising route after the escape")

 var shallows: Vector2 = wildlife._feeding_shoal(Vector2(20,7),.81,0.0)
 var outward := shallows.normalized()
 var across := Vector2(-outward.y,outward.x)
 stations[5] = shallows-outward*.13
 stations[6] = shallows-outward*1.30+across*.94
 stations[7] = shallows-outward*1.72-across*.66
 stations[8] = shallows-outward*2.67
 arrange_school(wildlife,stations)
 var shore_start: Vector3 = perch.node.global_position
 sample_wildlife_frog(game,shore_start-Vector3(outward.x,0,outward.y)*.35)
 var clear := true
 for step in 38:
  wildlife._process(.022)
  for index in range(12,16):
   var point: Vector3 = wildlife.animals[index].node.global_position
   var below_surface := point.y<world.water_level_at(point.x,point.z)-.19
   clear = clear and below_surface and point.y>world.ground_height(point.x,point.z)+.18
 check(clear and is_finite(perch.escape_at) and wildlife.animals[13].offset.length()>.21
  and not is_finite(first.escape_at),
  "Yellow perch transmit their own escape wave and stay underwater and above the lakebed near shore")
 world.update_wildlife_players(game.party.records)
 for index in originals.size():
  wildlife.animals[index] = originals[index]
 wildlife.school_ready_at = prior_wave
 wildlife.elapsed = clock
 wildlife._process(0.0)

func reset_waterfowl_alarm(bird: Dictionary) -> void:
 bird.nearby_frog = Vector2.ZERO
 bird.retreat = Vector2.ZERO
 bird.signal = Vector2.ZERO
 bird.alarm_until = -INF
 bird.heard = Vector2.ZERO
 bird.heard_until = -INF
 bird.spacing = Vector2.ZERO
 bird.watch = 0.0

func flock_fixture(wildlife: Node3D, centers: Array[Vector2]) -> void:
 for index in centers.size():
  var bird: Dictionary = wildlife.animals[index]
  reset_waterfowl_alarm(bird)
  bird.offset = Vector2.ZERO
  bird.foraging = {}
  bird.next_feed = INF
  bird.center = centers[index]
  bird.radii = Vector2.ZERO
 wildlife._process(0.0)

func check_waterfowl_flocks(game, wildlife: Node3D) -> void:
 var clock: float = wildlife.elapsed
 var originals: Array[Dictionary] = []
 for index in wildlife.animals.size():
  originals.append(wildlife.animals[index])
  wildlife.animals[index] = originals[-1].duplicate(true)
 var world: WoodlandWorld = game.woodland
 var leader: Dictionary = wildlife.animals[0]
 var follower: Dictionary = wildlife.animals[1]
 var remote: Dictionary = wildlife.animals[2]
 var goose: Dictionary = wildlife.animals[4]
 wildlife.elapsed = .60
 flock_fixture(wildlife,[Vector2(-10,4.5),Vector2(-6.65,4.5),Vector2(-3.35,4.5),Vector2(-12,12),
  Vector2(-6.55,6.0),Vector2(6,1),Vector2(10,1)])
 var threat: Vector3 = leader.node.global_position+Vector3.LEFT*.72
 var original: Vector3 = follower.node.global_position
 sample_wildlife_frog(game,threat)
 for step in 6:
  wildlife._process(.02)
 check(leader.offset.x>.38 and leader.watch>.22 and follower.nearby_frog.is_zero_approx()
  and follower.retreat.is_zero_approx() and absf(follower.node.global_position.x-original.x)<.015,
  "The nearest mallard reacts first while an unsighted neighbor stays on course briefly")
 var followed := false
 for step in 28:
  wildlife._process(.02)
  followed = followed or (follower.heard.x>.28 and follower.watch>.30 and follower.neck.position.y>.143)
 check(follower.nearby_frog.is_zero_approx() and followed and follower.offset.x>.48,
  "The other mallard reads its nearby flockmate's cue, raises its head, and paddles away")
 check(remote.retreat.is_zero_approx() and goose.retreat.is_zero_approx() and goose.nearby_frog.is_zero_approx(),
  "The cue reaches neither a distant mallard nor a nearby goose outside the flock")
 world.update_wildlife_players(game.party.records)
 for step in 200:
  wildlife._process(.045)
 check(follower.retreat.is_zero_approx() and follower.watch<.02
  and absf(follower.node.global_position.x-original.x)<.05,
  "Once the area is quiet, the mallards lower their heads and rejoin their previous route")

 flock_fixture(wildlife,[Vector2(-12,9),Vector2(-11.69,9),Vector2(-7,4),Vector2(-12,14),
  Vector2(5,1),Vector2(8.5,1),Vector2(13,2)])
 var initial_gap: float = follower.node.position.distance_to(leader.node.position)
 for step in 33:
  wildlife._process(.02)
 var follower_at: Vector3 = follower.node.global_position
 var leader_at: Vector3 = leader.node.global_position
 check(follower_at.distance_to(leader_at)>initial_gap+.22 and follower_at.x>leader_at.x
  and is_finite(world.water_level_at(follower_at.x,follower_at.z))
  and leader.retreat.is_zero_approx() and follower.retreat.is_zero_approx(),
  "Nearby mallards make room for each other on the surface without an alarm")
 var goose_follower: Dictionary = wildlife.animals[5]
 sample_wildlife_frog(game,goose.node.global_position+Vector3.LEFT*.74)
 var goose_followed := false
 for step in 36:
  wildlife._process(.02)
  goose_followed = goose_followed or (goose_follower.heard.x>.25 and goose_follower.watch>.28)
 check(goose_follower.nearby_frog.is_zero_approx() and goose_followed and goose_follower.offset.x>.40,
  "Canada geese respond to a nearby goose's alarm with the same delayed group behavior")

 world.update_wildlife_players(game.party.records)
 for index in originals.size():
  wildlife.animals[index] = originals[index]
 wildlife.elapsed = clock
 wildlife._process(0.0)

func check_waterfowl_feeding(game, wildlife: Node3D) -> void:
 var clock: float = wildlife.elapsed
 var pond: WoodlandWorld = game.woodland
 var waterfowl: Array[Dictionary] = []
 var ring_positions: Array[Vector3] = []
 for index in 7:
  var original: Dictionary = wildlife.animals[index]
  waterfowl.append(original)
  ring_positions.append(original.ring.global_position)
  wildlife.animals[index] = original.duplicate(true)
  var member: Dictionary = wildlife.animals[index]
  reset_waterfowl_alarm(member)
  member.foraging = {}
  member.feeding = 0.0
  member.wake_factor = 1.0
  member.wet_bill = false
  member.ring_at = -INF
  member.next_feed = INF
  member.offset = Vector2.ZERO
 var duck: Dictionary = wildlife.animals[0]
 var goose: Dictionary = wildlife.animals[4]
 wildlife.elapsed = .60
 wildlife._process(0.0)
 var first_position: Vector3 = duck.node.global_position
 duck.next_feed = wildlife.elapsed
 wildlife._process(.02)
 check(not duck.foraging.is_empty() and duck.node.global_position.distance_to(first_position)<.008
  and goose.foraging.is_empty(),"One mallard starts toward the shallows without snapping off its route or moving the geese")

 if not duck.foraging.is_empty():
  var depth_valid := true
  var feed_peak: float = duck.foraging.started+duck.foraging.travel+1.05
  while wildlife.elapsed<feed_peak:
   wildlife._process(.025)
   var p: Vector3 = duck.node.position
   depth_valid = depth_valid and wildlife._bed(Vector2(p.x,p.z))<-.14
  var duck_bill: Vector3 = duck.bill.global_position
  var duck_bank: float = pond.ground_height(duck_bill.x,duck_bill.z)
  var rear: Vector3 = duck.tail.to_global(Vector3(0,.025,.170))
  check(depth_valid and duck.hull.rotation.x<-.98 and absf(duck.node.position.y)<.08
   and duck_bill.y<-.30 and duck_bill.y>duck_bank+.03 and rear.y>.33,
   "A feeding mallard reaches the shoal, submerges its bill above the bed and tips its tail out of the water")
  var ripple: MeshInstance3D = duck.ring
  var at := ripple.global_position
  check(ripple.visible and absf(at.y-.009)<.002 and is_finite(pond.water_level_at(at.x,at.z))
   and absf(duck.wake.global_position.y-.012)<.002 and duck.wake.scale.z<.72,
   "Feeding makes a small bill ripple while the flat swimming wake contracts")
  var near: Vector3 = duck.node.global_position+Vector3.RIGHT*.32
  var old_root: Vector3 = duck.node.global_position
  sample_wildlife_frog(game,near)
  wildlife._process(.025)
  var no_jump: bool = duck.node.global_position.distance_to(old_root)<.32
  for frame in 18:
   wildlife._process(.025)
  check(no_jump and is_finite(duck.foraging.leave_at) and duck.feeding<.08
   and duck.bill.global_position.y>.12 and duck.wake.scale.z>1.0,
   "A nearby frog interrupts the dive and the mallard paddles away upright with a stronger wake")
  pond.update_wildlife_players(game.party.records)

 goose.next_feed = wildlife.elapsed
 wildlife._process(.025)
 if goose.foraging.is_empty():
  check(false,"A Canada goose can start an independent feeding trip")
 else:
  var feed_peak: float = goose.foraging.started+goose.foraging.travel+1.10
  while wildlife.elapsed<feed_peak:
   wildlife._process(.025)
  var goose_bill: Vector3 = goose.bill.global_position
  var bed: float = pond.ground_height(goose_bill.x,goose_bill.z)
  check(goose.neck.rotation.x<-.84 and goose.hull.rotation.x>-.49 and goose.hull.rotation.x<-.28
   and goose_bill.y<-.20 and goose_bill.y>bed+.03,
   "A Canada goose reaches underwater with its long neck and a shallower body tilt")
  var patch: Vector2 = goose.foraging.patch
  var max_run: float = wildlife.elapsed+19.0
  while not goose.foraging.is_empty() and wildlife.elapsed<max_run:
   wildlife._process(.04)
  var position: Vector3 = goose.node.position
  check(goose.foraging.is_empty() and goose.next_feed>wildlife.elapsed and goose.feeding<.05
   and Vector2(position.x,position.z).distance_to(patch)>3.0 and wildlife._bed(Vector2(position.x,position.z))<-.14,
   "After feeding, the goose returns to its regular swimming route")
 for index in waterfowl.size():
  wildlife.animals[index] = waterfowl[index]
  var ring: MeshInstance3D = waterfowl[index].ring
  ring.global_position = ring_positions[index]
 wildlife.elapsed = clock
 wildlife._process(0.0)

func check_land_reactions(game, land: Node3D) -> void:
 var clock: float = land.seconds
 land.seconds = 1.21
 land._process(0.0)
 var possum: Dictionary = land.opossums[0]
 var possum_start: Vector3 = possum.node.global_position
 sample_wildlife_frog(game,possum_start+Vector3.RIGHT*.39)
 land._process(.31)
 check(possum.alert>.9 and possum.node.global_position.distance_to(possum_start)<.045
  and absf(possum.head.rotation.y)>.29,
  "An opossum pauses its walk and turns its head toward the frog")
 var chipmunk: Dictionary = land.chipmunks[0]
 var chip_start: Vector3 = chipmunk.node.global_position
 sample_wildlife_frog(game,chip_start+Vector3.RIGHT*.32)
 land._process(.32)
 var running: bool = chipmunk.cover_clock>0.0 and chipmunk.cover_clock<land.BOLT
 running = running and chipmunk.node.global_position.distance_to(chip_start)>.39
 land._process(.40)
 var cover: Vector2 = chipmunk.cover_to
 var sheltered: Vector3 = chipmunk.node.global_position
 check(running and chipmunk.shelters.has(cover) and Vector2(sheltered.x,sheltered.z).distance_to(cover)<.015
  and land.has_node("ChipmunkBrush") and not game.woodland.in_water(sheltered),
  "A chipmunk dashes into the farther dry brush when approached")
 sample_wildlife_frog(game,sheltered+Vector3.BACK*.38)
 land._process(1.0)
 var waits: bool = chipmunk.node.global_position.distance_to(sheltered)<.015
 game.woodland.update_wildlife_players(game.party.records)
 land._process(.52)
 check(waits and chipmunk.node.global_position.distance_to(sheltered)>.20,
  "The chipmunk waits in cover until the frog leaves, then rejoins its route")
 var snake: Dictionary = land.snakes[0]
 var head: Node3D = snake.head
 var snake_start := head.global_position
 sample_wildlife_frog(game,snake_start+Vector3.RIGHT*.32)
 land._process(.39)
 var spine: Skeleton3D = snake.spine
 var all_dry := true
 for index in spine.get_bone_count():
  all_dry = all_dry and not game.woodland.in_water(snake.node.to_global(spine.get_bone_pose_position(index)))
 check(snake.retreat.x<-.46 and head.global_position.x<snake_start.x-.25
  and all_dry and not snake.tongue.visible,
  "The rat snake retreats from the frog while its entire body stays on dry ground")
 var shore_track := PackedVector2Array([Vector2(33.6,-22),Vector2(33.5,-21.9),Vector2(33.4,-21.8)])
 var shore_retreat := Vector2(5,0)
 var limit: float = land._snake_clearance(shore_track,shore_retreat)
 check(limit>0.0 and limit<1.0 and game.woodland.wildlife_ground_dry(shore_track[0]+shore_retreat*limit),
  "All snake segments share a shortened retreat at the lake edge")
 game.woodland.update_wildlife_players(game.party.records)
 land.seconds = clock
 for animal in land.opossums:
  animal.alert = 0.0
  animal.rest_time = 0.0
  animal.look_yaw = 0.0
 for animal in land.chipmunks:
  animal.cover_clock = -1.0
 for animal in land.snakes:
  animal.retreat = Vector2.ZERO
  animal.extra_time = 0.0
 land._process(0.0)

func check_woodland_creek(pond: WoodlandWorld, expansion: Node3D) -> void:
 const Creek = WoodlandWorld.WoodlandCreek
 var downstream := INF
 var connected := true
 for x: float in [21.2,22.7,24.1,25.35,27.2,29.46,30.65,32.1,34.43,36.05]:
  var point := Vector2(x,Creek.center(x))
  var contact: Transform3D = expansion.terrain_pose(point)
  var water := pond.water_level_at(x,point.y)
  var depth := water-contact.origin.y
  connected = connected and depth>.08 and depth<.46 and water<=downstream+.001
  downstream = water
 var creek := expansion.get_node("WoodlandCreek")
 var flow := creek.get_node("Flow") as MeshInstance3D
 var bank := Vector2(27.2,Creek.center(27.2)+1.65*Creek.width(27.2))
 check(connected and absf(downstream)<.001 and flow.mesh.get_surface_count()==1
  and not is_finite(pond.water_level_at(bank.x,bank.y)) and creek.get_child_count()>=10,
  "The rocky creek runs downhill into the lake with a walkable dry bank")
 var water_material := flow.material_override as ShaderMaterial
 var wake_count := int(water_material.get_shader_parameter("wake_count"))
 var wakes: PackedVector4Array = water_material.get_shader_parameter("rock_wakes")
 var wakes_fit := wake_count>=2 and wake_count<=wakes.size()
 var shaped := false
 for index in mini(wake_count,wakes.size()):
  var wake := wakes[index]
  wakes_fit = wakes_fit and wake.z>=.13 and wake.w>=.12
  var source := Vector2(wake.y+Creek.SOURCE,Creek.center(wake.y+Creek.SOURCE)+wake.x)
  var rock_found := false
  for node: Node3D in creek.get_children():
   if String(node.name).begins_with("CreekStone_"):
    rock_found = rock_found or source.distance_to(Vector2(node.position.x,node.position.z))<.001
  wakes_fit = wakes_fit and rock_found
  shaped = shaped or absf(wake.z-wake.w)>.045
 var inlet: Vector4 = pond.lake_material.get_shader_parameter("creek_inlet")
 var water_center: Vector2 = pond.lake_material.get_shader_parameter("ripple_origin")
 var inlet_point := Vector2(inlet.x,inlet.y)+water_center
 check(wakes_fit and shaped
  and absf(inlet_point.y-Creek.center(inlet_point.x))<.01
  and is_equal_approx(Vector2(inlet.z,inlet.w).length(),1.0),
  "Creek wakes carry the placed rocks' distinct cross-stream and downstream radii")
 check_creek_current(flow.mesh)
 check_creek_bed(pond,expansion,creek)
 check_creek_spring(pond,expansion,creek,water_material)
 var trail_clear := true
 var trail := WoodlandWorld.WoodlandExpansion.TRAIL
 for i in range(1,trail.size()):
  var start: Vector2 = trail[i-1]
  var finish: Vector2 = trail[i]
  for step in 20:
   var point := start.lerp(finish,(float(step)+.5)/20.0)
   var foot: Transform3D = expansion.terrain_pose(point)
   trail_clear = trail_clear and not is_finite(pond.water_level_at(point.x,point.y)) and foot.basis.y.y>.77
 var hill: float = pond.ground_height(-22,-32)
 var hollow: float = pond.ground_height(0,-22)
 check(trail_clear and hill-hollow>3.0,"Woodland relief leaves a dry, walkable trail between the pond and the lake")
 if FileAccess.file_exists(WoodlandWorld.Deadwood.HOLLOW_TRUNK):
  var trunk := expansion.get_node_or_null("HollowTreeTrunk") as Node3D
  check(trunk!=null and not trunk.find_children("*","StaticBody3D",true,false).is_empty(),
   "The local hollow trunk loads with collision along its visible surfaces")

func check_woodland_wetlands(pond: WoodlandWorld, expansion: Node3D) -> void:
 const Wetlands = WoodlandWorld.WoodlandWetlands
 const Plants = WoodlandWorld.Plants
 const Trees = WoodlandWorld.Trees
 var site := expansion.get_node_or_null(^"WoodlandWetlands") as Wetlands
 if not site:
  check(false,"Woodland Marsh and Maple Swamp are present")
  return
 var water := site.get_node(^"WetlandSurface") as MeshInstance3D
 var reflection := site.get_node(^"WetlandReflection") as ReflectionProbe
 var connected := water.material_override==pond.wetland_material and pond.wetland_material!=pond.lake_material
 connected = connected and (water.layers & reflection.reflection_mask)!=0 and (water.layers & reflection.cull_mask)==0
 for pair: Array in [[Wetlands.MARSH,Wetlands.CHANNEL],[Wetlands.CHANNEL,Wetlands.SWAMP]]:
  var start: Vector2 = pair[0]
  var finish: Vector2 = pair[1]
  for step in 17:
   var point := start.lerp(finish,float(step)/16.0)
   var floor: Transform3D = expansion.terrain_pose(point)
   var level := pond.water_level_at(point.x,point.y)
   connected = connected and is_zero_approx(level) and level-floor.origin.y>.041
 var floor_contact := pond.ground_hit(Vector3(Wetlands.MARSH.x,1.0,Wetlands.MARSH.y),-1.2,1)
 check(connected and not floor_contact.is_empty() and floor_contact.position.y<-.40
  and not is_finite(pond.water_level_at(31.0,-26.0)),
  "The marsh, channel and swamp have connected playable water over solid terrain with dry outer banks")

 var reachable: bool = expansion.trail_distance(Wetlands.TRAIL[0])<.36
 for index in range(1,Wetlands.TRAIL.size()):
  var start: Vector2 = Wetlands.TRAIL[index-1]
  var finish: Vector2 = Wetlands.TRAIL[index]
  for step in 13:
   var point := start.lerp(finish,float(step)/12.0)
   var foot: Transform3D = expansion.terrain_pose(point)
   reachable = reachable and foot.basis.y.y>.73 and not is_finite(pond.water_level_at(point.x,point.y))
 var signs := expansion.find_children("*","Label3D",true,false)
 check(reachable and signs.any(func(label: Label3D) -> bool: return "Marsh & Maple Swamp" in label.text),
  "A signed dry spur leads from the shore trail to the marsh edge")

 var layout := site.planting_layout()
 var reeds := site.get_node(^"OpenMarsh/DenseReedBed")
 var dense := 0
 var stems_fit := reeds.find_children("*","CollisionObject3D",true,false).is_empty()
 for species: StringName in [Plants.CATTAIL,Plants.BULRUSH]:
  var poses: Array = layout[&"DenseReedBed"][species]
  dense += poses.size()
  var rendered := 0
  for node: MultiMeshInstance3D in reeds.get_children():
   if String(node.name).begins_with(String(species)):
    rendered += node.multimesh.instance_count
  stems_fit = stems_fit and rendered==poses.size() and rendered>=9
  for pose: Transform3D in poses:
   var point := Vector2(pose.origin.x,pose.origin.z)
   stems_fit = stems_fit and point.distance_to(Wetlands.REED_BED)<2.25
   stems_fit = stems_fit and is_finite(pond.water_level_at(point.x,point.y))
 var reed_free_pool := dense>=49 and Wetlands.MARSH.distance_to(Wetlands.REED_BED)>2.25
 check(stems_fit and reed_free_pool and layout[&"OpenMarsh"][Plants.MARIGOLD].size()>=4,
  "A dense cattail and bulrush bed borders clear swimming water and marsh marigolds")
 check_marsh_chokeberry(pond,site.get_node(^"OpenMarsh"),layout[&"OpenMarsh"][Plants.CHOKEBERRY])

 var trees := site.get_node(^"MapleSwamp/FloodplainTrees")
 var flooded := site.get_node(^"OpenMarsh/FloodplainTrees")
 var roots_fit := trees.get_node(^"RedMaple") is MultiMeshInstance3D
 var trunks_fit := true
 for group in [trees,flooded]:
  for node in group.get_children():
   if node is StaticBody3D:
    var point: Vector3 = node.position
    trunks_fit = trunks_fit and is_finite(pond.water_level_at(point.x,point.z))==(group==flooded)
 var jacks: Array = layout[&"MapleSwamp"][Plants.JACK_IN_PULPIT]
 var discoverable := false
 if not jacks.is_empty():
  var present := {}
  for name: String in pond.FieldGuide.PLANT_NAMES.values():
   if name!="Jack-in-the-pulpit":
    present[name] = true
  var sample: Transform3D = jacks[0]
  discoverable = pond.field_guide.nearest(sample.origin+Vector3.UP*.22,pond.global_position,.15,present)=="Jack-in-the-pulpit"
 check(roots_fit and trunks_fit and jacks.size()>=8 and discoverable
  and not site.get_node(^"MapleSwamp/SwampDeadfall_00").find_children("*","StaticBody3D",true,false).is_empty(),
  "The swamp has dry tree mounds, solid deadfall and discoverable Jack-in-the-pulpit beside flooded willows")
 check_allegheny_vine(pond,site.get_node(^"MapleSwamp"))
 check_sphagnum_bog(pond,expansion,site.get_node_or_null(^"SphagnumBog"))

func check_sphagnum_bog(pond: WoodlandWorld, expansion: Node3D, habitat: Node3D) -> void:
 const Wetlands = WoodlandWorld.WoodlandWetlands
 const Bog = Wetlands.Bog
 var center := Bog.CENTER
 var saddle: Vector2 = center.lerp(Wetlands.SWAMP,.26)
 var floor: Transform3D = expansion.terrain_pose(center)
 var hit := pond.ground_hit(floor.origin+Vector3.UP,-.75,1)
 var wet := is_zero_approx(pond.water_level_at(center.x,center.y)) and floor.origin.y<-.16
 var separated := not is_finite(pond.water_level_at(saddle.x,saddle.y))
 var signs := expansion.find_children("*","Label3D",true,false)
 var signed := signs.any(func(label: Label3D) -> bool: return "Sphagnum Bog" in label.text)
 check(wet and separated and signed and not hit.is_empty() and absf(hit.position.y-floor.origin.y)<.015,
  "A signed rise separates the sphagnum bog's shallow playable pool from the swamp")

 var layout := Bog.pitcher_layout(expansion.terrain_pose)
 var rooted := habitat!=null and layout.size()>=20
 var rendered := 0
 var moss := 0
 if habitat:
  for stand: MultiMeshInstance3D in habitat.get_children():
   if String(stand.name).begins_with("PurplePitcherPlant"):
    var leaves := stand.multimesh.mesh.surface_get_material(0) as ShaderMaterial
    rooted = rooted and bool(leaves.get_shader_parameter("pitcher_veins"))
    rendered += stand.multimesh.instance_count
   elif String(stand.name).begins_with("SphagnumTufts"):
    moss += stand.multimesh.instance_count
 var seen := {}
 for label: String in pond.FieldGuide.PLANT_NAMES.values():
  if label!="Purple pitcher plant":
   seen[label] = true
 for pose in layout:
  var foot := pose.origin
  var point := Vector2(foot.x,foot.z)
  rooted = rooted and Bog.mat_cover(point)>.40 and foot.y>.045
  rooted = rooted and not is_finite(pond.water_level_at(point.x,point.y))
  rooted = rooted and pond.field_guide.nearest(foot+Vector3.UP*.09,pond.global_position,.14,seen)=="Purple pitcher plant"
 check(rooted and rendered==layout.size() and moss>135,
  "Discoverable purple pitcher plants grow among sphagnum tufts on raised hummocks")

func check_allegheny_vine(pond: WoodlandWorld, swamp: Node3D) -> void:
 var supported := true
 for index in 2:
  var snag := swamp.get_node_or_null(NodePath("VineSnag_%02d"%index)) as MeshInstance3D
  var climber := swamp.get_node_or_null(NodePath("AlleghenyVine_%02d"%index)) as MultiMeshInstance3D
  var rosette := swamp.get_node_or_null(NodePath("AlleghenyRosette_%02d"%index)) as MultiMeshInstance3D
  if not snag or not climber or not rosette:
   supported = false
   continue
  var flowering := climber.multimesh.mesh
  var pigments: PackedColorArray = flowering.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
  var petals := 0
  for tint in pigments:
   petals += int(tint.r>.77 and tint.b>.54)
  supported = supported and petals>100 and flowering.get_aabb().size.y>.43
  supported = supported and rosette.multimesh.mesh.get_aabb().size.y<.26
  supported = supported and climber.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 var seen := {}
 for label: String in pond.FieldGuide.PLANT_NAMES.values():
  if label!="Allegheny vine":
   seen[label] = true
 var specimens := 0
 for cell: Array in pond.field_guide.cells.values():
  for plant: Dictionary in cell:
   if plant.name!="Allegheny vine":
    continue
   specimens += 1
   var foot: Vector3 = plant.base
   supported = supported and foot.y>.03 and not is_finite(pond.water_level_at(foot.x,foot.z))
   supported = supported and pond.field_guide.nearest(foot+Vector3.UP*.09,pond.global_position,.12,seen)=="Allegheny vine"
 check(supported and specimens==4,
  "Allegheny vine climbs deadfall limbs and grows first-year rosettes on dry ground within field-guide reach")

func check_marsh_chokeberry(pond: WoodlandWorld, marsh: Node3D, poses: Array) -> void:
 const Wetlands = WoodlandWorld.WoodlandWetlands
 var valid := poses.size()>=12
 var rendered := 0
 for variant in 3:
  var label := "BlackChokeberry" if variant==0 else "BlackChokeberry_%d"%(variant+1)
  var batch := marsh.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if not batch:
   valid = false
   continue
  rendered += batch.multimesh.instance_count
  var mesh := batch.multimesh.mesh
  var material := mesh.surface_get_material(0) as ShaderMaterial
  var surface := mesh.surface_get_arrays(0)
  var coords: PackedVector2Array = surface[Mesh.ARRAY_TEX_UV2]
  var fruit := 0
  for uv in coords:
   fruit += int(uv.y< -1.5)
  valid = valid and (fruit>0)==(variant!=0) and material.get_shader_parameter("leaf_gloss")>.4
 var seen := {}
 for label: String in pond.FieldGuide.PLANT_NAMES.values():
  if label!="Black chokeberry":
   seen[label] = true
 for pose: Transform3D in poses:
  var point := Vector2(pose.origin.x,pose.origin.z)
  valid = valid and pose.origin.y>.045 and pose.origin.y<.44 and Wetlands.path_distance(point)>=1.48
  valid = valid and not is_finite(pond.water_level_at(point.x,point.y))
  valid = valid and pond.field_guide.nearest(pose.origin+Vector3.UP*.4,pond.global_position,.14,seen)=="Black chokeberry"
 check(valid and rendered==poses.size(),
  "Black chokeberry grows discoverable leafy and fruiting thickets above marsh water and clear of the trail")

func check_trail_margins(pond: WoodlandWorld, expansion: Node3D) -> void:
 const Trail = WoodlandWorld.WoodlandExpansion
 var start: Vector2 = Trail.TRAIL[2]
 var finish: Vector2 = Trail.TRAIL[3]
 var across := start.direction_to(finish).orthogonal()
 var center := start.lerp(finish,.5)
 var foot: Transform3D = expansion.terrain_pose(center)
 var high: Transform3D = expansion.terrain_pose(center+across*.88)
 var low: Transform3D = expansion.terrain_pose(center-across*.88)
 var flattened := minf(high.origin.y,low.origin.y)-foot.origin.y>.024
 var inland := Trail.trail_cut(center)
 start = Trail.TRAIL[3]
 finish = Trail.TRAIL[4]
 center = start.lerp(finish,.53)
 across = start.direction_to(finish).orthogonal()
 var shoulder_cut := Trail.trail_cut(center+across*.55)
 var lower_cut := Trail.trail_cut(center-across*.55)
 check(inland>.032 and flattened and shoulder_cut>lower_cut+.033
  and is_zero_approx(Trail.trail_cut(center+across*1.8)),
  "The worn trail sits below its margins and cuts farther into the uphill lake bank")

 var track := expansion.get_node_or_null("TrailMargins")
 if not track:
  check(false,"The route has grounded flat stone chips and low sedge on the dry margins")
  return
 var layout: Dictionary = expansion.trail_margin_layout()
 var fitted := track.find_children("*","CollisionObject3D",true,false).is_empty()
 var close_chips := 0
 for kind in 2:
  var path := ^"SlateChips" if kind==0 else ^"SandstoneChips"
  var batch := track.get_node_or_null(path) as MultiMeshInstance3D
  var stones: Array = layout.chips[kind]
  if batch==null:
   fitted = false
   continue
  fitted = fitted and stones.size()>25 and batch.multimesh.use_colors and batch.multimesh.instance_count==stones.size()
  for pose: Transform3D in stones:
   var at := Vector2(pose.origin.x,pose.origin.z)
   var bed: Transform3D = expansion.terrain_pose(at)
   var gap := Trail.trail_distance(at)
   fitted = fitted and gap<1.82 and absf(bed.origin.y-pose.origin.y)<.02
   fitted = fitted and not is_finite(pond.water_level_at(at.x,at.y))
   if gap<.53:
    close_chips += 1
    fitted = fitted and pose.basis.y.length()<.057
 var sedges := 0
 for label: String in ["PennsylvaniaSedge","PennsylvaniaSedge_2","PennsylvaniaSedge_3"]:
  var sedge := track.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if sedge:
   sedges += sedge.multimesh.instance_count
 fitted = fitted and sedges==layout.sedges.size()
 for pose: Transform3D in layout.sedges:
  var p := Vector2(pose.origin.x,pose.origin.z)
  var bed: Transform3D = expansion.terrain_pose(p)
  fitted = fitted and Trail.trail_distance(p)>.99 and absf(bed.origin.y-pose.origin.y)<.016
  fitted = fitted and not is_finite(pond.water_level_at(p.x,p.y))
 check(fitted and close_chips>24 and layout.sedges.size()>15,
  "The route has grounded flat stone chips and low sedge on the dry margins")

func check_creek_spring(pond: WoodlandWorld, expansion: Node3D, creek: Node3D, water: ShaderMaterial) -> void:
 const Creek = WoodlandWorld.WoodlandCreek
 const Plants = WoodlandWorld.WoodlandExpansion.Plants
 var spring := creek.get_node_or_null("SpringHeadwater")
 var rills := creek.get_node_or_null("SpringHeadwater/SeepRills") as MeshInstance3D
 check(spring!=null and rills!=null,"The creek has a distinct spring headwater and seep surface")
 if spring==null or rills==null:
  return
 var ledges_fit := true
 for label in ["LowerShale","FracturedShale","SandstoneCap"]:
  var ledge := spring.get_node_or_null(label) as MeshInstance3D
  if ledge==null:
   ledges_fit = false
   continue
  var skin := ledge.material_override as ShaderMaterial
  var stains: Vector4 = skin.get_shader_parameter("spring_channels")
  var stone_type := int(skin.get_shader_parameter("stone_type"))
  ledges_fit = ledges_fit and stone_type==(2 if label=="SandstoneCap" else 1) and stains.w>0.0
  ledges_fit = ledges_fit and not ledge.find_children("*","StaticBody3D",true,false).is_empty()
 var planted := true
 for species: StringName in [Plants.MARIGOLD,Plants.SENSITIVE_FERN,Plants.FERN]:
  planted = planted and spring.has_node(NodePath(String(species)))
 check(ledges_fit and planted,"The spring has collidable shale and sandstone with wet stains and planted banks")

 var film := rills.material_override as ShaderMaterial
 var arrays := rills.mesh.surface_get_arrays(0)
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
 var impacts: Vector4 = water.get_shader_parameter("spring_impacts")
 var all_flowing := film.shader==water.shader and bool(film.get_shader_parameter("seep_film"))
 all_flowing = all_flowing and rills.find_children("*","CollisionObject3D",true,false).is_empty()
 for outlet in Creek.SPRING_OUTLETS.size():
  var spill := false
  var lands := false
  var channel: Vector2 = Creek.SPRING_OUTLETS[outlet]
  for index in vertices.size():
   var point := vertices[index]
   if colors[index].g<.12 or absf(point.z-Creek.center(point.x)-channel.x)>.13:
    continue
   var height := point.y-Creek.grade(point.x)
   spill = spill or height>.22
   lands = lands or (height<.03 and absf(point.x-Creek.SOURCE-impacts.w)<.18)
  all_flowing = all_flowing and spill and lands and is_equal_approx(impacts[outlet],channel.x)
 check(all_flowing,"Each visible trickle descends from the ledges to ripples in the spring pool")

 var connected := true
 for x: float in [Creek.SPRING_POOL,Creek.SPRING_POOL+.20,21.10]:
  var point := Vector2(x,Creek.center(x))
  var bed: Transform3D = expansion.terrain_pose(point)
  var level := pond.water_level_at(point.x,point.y)
  connected = connected and is_equal_approx(level,Creek.grade(x)) and level-bed.origin.y>.09
  connected = connected and not is_finite(pond.water_level_at(x,point.y+1.25*Creek.width(x)))
 var upstream := Creek.SPRING_FACE-.10
 check(connected and not is_finite(pond.water_level_at(upstream,Creek.center(upstream))),
  "The headwater pools on the creek grade and leaves dry banks beside and above it")

func check_creek_current(mesh: Mesh) -> void:
 const Creek = WoodlandWorld.WoodlandCreek
 var surface := mesh.surface_get_arrays(0)
 var positions: PackedVector2Array = surface[Mesh.ARRAY_TEX_UV]
 var current: PackedVector2Array = surface[Mesh.ARRAY_TEX_UV2]
 var times := {}
 for index in positions.size():
  if absf(positions[index].x)<.001:
   times[positions[index].y] = current[index]
 var stations := times.keys()
 stations.sort()
 var runs_downstream := stations.size()>100
 var riffle_rates := Vector2.ZERO
 var pool_rates := Vector2.ZERO
 for index in stations.size():
  var distance: float = stations[index]
  var x := distance+Creek.SOURCE
  var clock: Vector2 = times[distance]
  if index>0:
   var previous: Vector2 = times[stations[index-1]]
   runs_downstream = runs_downstream and clock.x>previous.x
  if Creek.riffle_strength(x)>.78:
   riffle_rates += Vector2(clock.y,1)
  elif Creek.riffle_strength(x)<.12:
   pool_rates += Vector2(clock.y,1)
 check(runs_downstream and riffle_rates.y>0 and pool_rates.y>0
  and riffle_rates.x/riffle_rates.y>1.8*pool_rates.x/pool_rates.y,
  "The creek surface carries increasing travel time and moves faster over riffles than in pools")

func check_creek_bed(pond: WoodlandWorld, expansion: Node3D, creek: Node3D) -> void:
 const Creek = WoodlandWorld.WoodlandCreek
 const Stone = WoodlandWorld.WoodlandExpansion.Stone
 var riffle_depth := 0.0
 for riffle: Vector2 in Creek.RIFFLES:
  var point := Vector2(riffle.x,Creek.center(riffle.x))
  var surface := pond.water_level_at(point.x,point.y)
  var bed: Transform3D = expansion.terrain_pose(point)
  riffle_depth += surface-bed.origin.y
 var runs := [23.43,26.48,31.33,33.78]
 var pool_depth := 0.0
 for x: float in runs:
  var point := Vector2(x,Creek.center(x))
  var surface := pond.water_level_at(point.x,point.y)
  var bed: Transform3D = expansion.terrain_pose(point)
  pool_depth += surface-bed.origin.y
 check(pool_depth/runs.size()>riffle_depth/Creek.RIFFLES.size()+.09,
  "The sampled creek bed is shallower over its cobble sills than in the pools between")
 var gravel := creek.get_node("GravelBeds")
 var plan: Array[Dictionary] = expansion.creek_gravel_placements()
 var rendered := DisplayServer.get_name()!="headless"
 var valid := gravel.find_children("*","CollisionObject3D",true,false).is_empty()
 var wet := 0
 var dry := 0
 var bar_head := Vector2.ZERO
 var bar_tail := Vector2.ZERO
 for kind in Stone.NAMES.size():
  for coarse in 2:
   var label := "%s_%d"%[Stone.NAMES[kind],coarse]
   var batch := gravel.get_node(label) as MultiMeshInstance3D
   var group := plan[kind*2+coarse]
   valid = valid and batch.multimesh.use_custom_data and batch.multimesh.instance_count==group.poses.size()
   for index in group.poses.size():
    var pose: Transform3D = group.poses[index]
    var data: Color = group.custom[index]
    var local_grade := Creek.grade(pose.origin.x)
    var point := Vector2(pose.origin.x,pose.origin.z)
    var bed: Transform3D = expansion.terrain_pose(point)
    valid = valid and absf(bed.origin.y-pose.origin.y)<.041 and expansion.trail_distance(point)>1.9
    valid = valid and absf(pose.origin.y+data.r-local_grade)<.001
    if rendered:
     var stored := batch.multimesh.get_instance_custom_data(index)
     valid = valid and absf(stored.r-data.r)<.002 and absf(stored.g-data.g)<.002 and absf(stored.b-data.b)<.002
    wet += int(data.r>.085)
    dry += int(data.r<-.045)
    for bar: Vector3 in Creek.GRAVEL_BARS:
     var along := (point.x-bar.x)/bar.z
     var offset := (point.y-Creek.center(point.x))/Creek.width(point.x)
     if absf(along)>.92 or absf(offset-bar.y*.95)>.40:
      continue
     if along<-.21:
      bar_head += Vector2(pose.basis.x.length(),1.0)
     elif along>.21:
      bar_tail += Vector2(pose.basis.x.length(),1.0)
 check(valid and wet>100 and dry>65,
  "Creek gravel rests in wet and dry clusters and each pebble receives the local water height")
 check(bar_head.y>=20 and bar_tail.y>=20 and bar_head.x/bar_head.y>1.18*bar_tail.x/bar_tail.y,
  "Creek bars have larger pebbles at their upstream ends and finer shingle downstream")
 check_creek_bank_contacts(expansion,creek)

func check_creek_bank_contacts(expansion: Node3D, creek: Node3D) -> void:
 const Creek = WoodlandWorld.WoodlandCreek
 var seated := 0
 var wet := 0
 var dry := 0
 var local_depth := true
 for boulder: Node3D in creek.get_children():
  if not String(boulder.name).begins_with("CreekStone_"):
   continue
  var support: Transform3D = expansion.terrain_pose(Vector2(boulder.position.x,boulder.position.z))
  seated += int(support.basis.y.y<.95 and boulder.position.y<support.origin.y+.055)
 for tile: MeshInstance3D in expansion.get_node("TerrainTiles").get_children():
  var mesh := tile.mesh as ArrayMesh
  var format := mesh.surface_get_format(0)
  if (format & Mesh.ARRAY_FORMAT_COLOR)==0 or (format & Mesh.ARRAY_FORMAT_TEX_UV2)==0:
   continue
  var surface := mesh.surface_get_arrays(0)
  var ground: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
  var positions: PackedVector2Array = surface[Mesh.ARRAY_TEX_UV]
  var masks: PackedVector2Array = surface[Mesh.ARRAY_TEX_UV2]
  var colors: PackedColorArray = surface[Mesh.ARRAY_COLOR]
  for index in positions.size():
   if masks[index].x<.22:
    continue
   var depth := Creek.grade(positions[index].x)-ground[index].y
   local_depth = local_depth and absf(colors[index].r-clampf(depth+.5,0.0,1.0))<.006
   wet += int(depth>.06)
   dry += int(depth<-.03)
 check(seated>=2 and local_depth and wet>=30 and dry>=20,
  "Bank boulders follow the downhill soil and wet sediment follows the creek's sloping waterline")

func check_stranded_leaves(pond: WoodlandWorld, expansion: Node3D, cover: Node3D) -> void:
 var aligned := true
 for label: StringName in [&"PondShoreWrack",&"LakeShoreWrack"]:
  var batch := cover.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  var poses: Array = cover.wrack_sites.get(label,[])
  if batch==null or poses.size()<25 or batch.multimesh.instance_count!=poses.size():
   aligned = false
   continue
  for index in range(0,poses.size(),7):
   var pose: Transform3D = poses[index]
   var point := Vector2(pose.origin.x,pose.origin.z)
   var contact: Transform3D = expansion.terrain_pose(point)
   var lake: bool = label==&"LakeShoreWrack"
   var bank_limit := .214 if lake else .123
   var near_water: bool = expansion.lake_radius(point)<1.12 if lake else point.length()<4.35
   var hit := pond.ground_hit(pond.to_global(pose.origin)+Vector3.UP*.065,pose.origin.y-.08,1)
   aligned = aligned and near_water and pose.origin.y>.018 and pose.origin.y<bank_limit
   aligned = aligned and contact.origin.distance_to(pose.origin)<.009 and not hit.is_empty()
 check(aligned,"Stranded leaf fragments rest on the exposed wet ledges of both ponds")

func check_forest_floor_detail(expansion: Node3D, cover: Node3D) -> void:
 const Creek = WoodlandWorld.WoodlandCreek
 var detail := cover.get_node("ForestFloorDetails")
 var moss := detail.get_node("MossCushions") as MeshInstance3D
 var vertices: PackedVector3Array = moss.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var grounded := vertices.size()>1000
 for index in range(0,vertices.size(),47):
  var at := vertices[index]
  var bed: Transform3D = expansion.terrain_pose(Vector2(at.x,at.z))
  var height := at.y-bed.origin.y
  grounded = grounded and height>.002 and height<.038
 var acorns := detail.get_node("WhiteOakAcorns") as MultiMeshInstance3D
 var cones := detail.get_node("WhitePineCones") as MultiMeshInstance3D
 var twigs := detail.get_node("FallenTwigs") as MeshInstance3D
 var bark := detail.get_node("BarkFlakes") as MeshInstance3D
 check(grounded and acorns.multimesh.instance_count>=10 and cones.multimesh.instance_count>=10
  and twigs.mesh.get_surface_count()==1 and bark.mesh.get_surface_count()==1,
  "Grounded moss cushions, twig fragments, acorns and pine cones populate the forest floor")
 var creek_wrack := detail.get_node("CreekWrack") as MultiMeshInstance3D
 var deposits: Array = cover.wrack_sites[&"CreekWrack"]
 var creek_bends := {}
 var follows_bank := deposits.size()>=12 and creek_wrack.multimesh.instance_count==deposits.size()
 for patch: Transform3D in deposits:
  var point := Vector2(patch.origin.x,patch.origin.z)
  var bed: Transform3D = expansion.terrain_pose(point)
  var above := bed.origin.y-Creek.grade(point.x)
  follows_bank = follows_bank and patch.origin.distance_to(bed.origin)<.006
  follows_bank = follows_bank and above>.010 and above<.090 and Creek.bank_distance(point)>.72
  creek_bends[floori(point.x)] = true
 check(follows_bank and creek_bends.size()>3,"Creek debris collects just above the water at several bends")

func check_deadwood(pond: WoodlandWorld, expansion: Node3D, cover: Node3D) -> void:
 var deadwood := expansion.get_node("WoodlandDeadwood")
 var weathering := {}
 var grounded := true
 for log: MeshInstance3D in deadwood.get_children():
  var center := log.global_position
  var support := pond.ground_hit(center+Vector3.UP,center.y-.80,1)
  grounded = grounded and not support.is_empty() and support.collider==log.get_child(0)
  grounded = grounded and pond.WoodlandExpansion.trail_distance(Vector2(center.x,center.z))>2.30
  weathering[log.get_instance_shader_parameter("wood_decay")] = true
 var drift := cover.get_node("WaterlineDriftwood") as MultiMeshInstance3D
 check(grounded and deadwood.get_child_count()==3 and weathering.size()==3
  and deadwood.get_node("TrailsideLog").has_node("SnappedLimb")
  and deadwood.get_node("LakesideLog").get_child_count()==1
  and drift.get_instance_shader_parameter("wood_decay")>.80,
  "Logs at different stages of decay sit off the trail and driftwood stays weathered at the waterline")

func check_woodland_saplings(pond: WoodlandWorld, expansion: Node3D) -> void:
 const Trees = WoodlandWorld.Trees
 const Creek = WoodlandWorld.WoodlandCreek
 var young := expansion.get_node("YoungTrees")
 var layout: Dictionary = expansion.sapling_placements()
 var rooted := true
 var varied := true
 for species: StringName in Trees.SAPLING_SPECIES:
  var small := young.get_node_or_null(NodePath(species)) as MultiMeshInstance3D
  var large := young.get_node_or_null(NodePath("%sSaplings"%species)) as MultiMeshInstance3D
  if not small or not large:
   varied = false
   continue
  var small_mesh := small.multimesh.mesh
  var large_mesh := large.multimesh.mesh
  varied = varied and small_mesh!=large_mesh and small_mesh.get_surface_count()==2 and large_mesh.get_surface_count()==2
  varied = varied and small_mesh.get_aabb().end.y+.24<large_mesh.get_aabb().end.y
  varied = varied and small.multimesh.instance_count>=4 and large.multimesh.instance_count>=4
  varied = varied and small.multimesh.instance_count==layout[species][0].size()
  varied = varied and large.multimesh.instance_count==layout[species][1].size()
  for ages: Array in layout[species]:
   for pose: Transform3D in ages:
    var root := pose.origin+Vector3.UP*.022
    var point := Vector2(root.x,root.z)
    var bed: Transform3D = expansion.terrain_pose(point)
    rooted = rooted and bed.origin.distance_to(root)<.002
    rooted = rooted and expansion.trail_distance(point)>2.24 and Creek.bank_distance(point)>1.52
    rooted = rooted and WoodlandWorld.WoodlandWetlands.path_distance(point)>1.45
    rooted = rooted and not is_finite(pond.water_level_at(point.x,point.y))
 check(varied and rooted and young.find_children("*","CollisionObject3D",true,false).is_empty(),
  "Four native trees have independently shaped juveniles and saplings rooted clear of the trail and creek")

func check_understory_variants(pond: WoodlandWorld, understory: Node3D) -> void:
 const Plants = WoodlandWorld.Plants
 var shores := [Plants.FERN,Plants.BLUEBERRY,Plants.CABBAGE,Plants.IRIS,Plants.MAYAPPLE,
  Plants.MARIGOLD,Plants.CARDINAL,Plants.TRILLIUM,Plants.GINGER,Plants.SENSITIVE_FERN,
  Plants.JEWELWEED,Plants.DOGWOOD,Plants.STRAWBERRY,Plants.PARTRIDGEBERRY,Plants.SPICEBUSH]
 var distinct := true
 var variants := 0
 for placement in [pond.vegetation,understory]:
  for species: StringName in shores:
   var meshes := {}
   for variant in 3:
    var label := String(species) if variant==0 else "%s_%d" % [species,variant+1]
    var batch := placement.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
    if batch==null or batch.multimesh.instance_count==0:
     distinct = false
     continue
    meshes[batch.multimesh.mesh] = true
    variants += 1
   distinct = distinct and meshes.size()==3
 check(distinct and variants==shores.size()*6,
  "Native understory plants mix three different forms around both waters")

func check_wetland_bands(pond: WoodlandWorld, expansion: Node3D, understory: Node3D) -> void:
 const Plants = WoodlandWorld.Plants
 const Creek = WoodlandWorld.WoodlandCreek
 var planted := true
 var creek_irises := 0
 for large: bool in [false,true]:
  var plan: Dictionary = expansion.wetland_placements(large)
  var group: Node3D = understory if large else pond.vegetation
  for species: StringName in plan:
   var cattail := species==Plants.CATTAIL
   var stand: Array = plan[species]
   var count := 0
   for variant in 3:
    var label := String(species) if variant==0 else "%s_%d" % [species,variant+1]
    var batch := group.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
    if batch:
     count += batch.multimesh.instance_count
   planted = planted and count==stand.size() and count>=(40 if large else 15)
   for index in stand.size():
    var position: Vector3 = stand[index].origin
    var site := Vector2(position.x,position.z)
    var ground: Transform3D = expansion.terrain_pose(site)
    var wet := is_finite(pond.water_level_at(site.x,site.y))
    planted = planted and wet==cattail and absf(position.y-ground.origin.y)<.013
    planted = planted and expansion.trail_distance(site)>2.14
    planted = planted and site.distance_to(expansion.lily_landing_center)>1.05
    for other in range(index):
     var neighbor: Vector3 = stand[other].origin
     planted = planted and site.distance_squared_to(Vector2(neighbor.x,neighbor.z))>.20*.20
    if not cattail and Creek.bank_distance(site)<1.35:
     creek_irises += 1
 check(planted and creek_irises>=4,
  "Cattail beds emerge from the shallows and iris fans root on damp banks clear of the trail and lily pad")

func check_regional_understory(pond: WoodlandWorld, expansion: Node3D, understory: Node3D) -> void:
 const Plants = WoodlandWorld.Plants
 const Creek = WoodlandWorld.WoodlandCreek
 const Fen = WoodlandWorld.WoodlandFen
 var catalog := {}
 var species_list := Plants.COLONY_SPECIES
 for species: StringName in species_list:
  catalog[pond.FieldGuide.PLANT_NAMES[species]] = species
 var plot_bands := {}
 for plot in pond.habitat_population.plant_beds:
  if plot.species in species_list:
   for pose: Transform3D in plot.plants:
    plot_bands[pose.origin] = plot
 var clearing := {}
 var outer := {}
 var grounded := true
 for cell: Array in pond.field_guide.cells.values():
  for specimen: Dictionary in cell:
   if not catalog.has(specimen.name):
    continue
   var species: StringName = catalog[specimen.name]
   var foot: Vector3 = specimen.base
   var point := Vector2(foot.x,foot.z)
   var support: Transform3D = expansion.terrain_pose(point)
   var habitat: Vector3 = Plants.UNDERSTORY_HABITAT[species]
   grounded = grounded and absf(foot.y-support.origin.y)<.018
   if plot_bands.has(foot):
    var plot: Dictionary = plot_bands[foot]
    grounded = grounded and pond.habitat_population.contact(point,plot.region,plot.medium,plot.band).origin!=Vector3.INF
    continue
   var elevation := support.origin.y
   # The headwater colony uses the local waterline high above the lake.
   var spring_bank := point.x>=Creek.SPRING_FACE-.13 and point.x<=Creek.SPRING_POOL+.55
   if species==Plants.SENSITIVE_FERN and spring_bank and Creek.bank_distance(point)<=1.62:
    elevation -= Creek.grade(point.x)
   elif species==Plants.SENSITIVE_FERN and Fen.habitat_contains(point,Fen.CEDARS):
    elevation -= Fen.grade(point.y)
   grounded = grounded and elevation>=habitat.y-.014 and elevation<=habitat.z+.014
   var around_pond := maxf(absf(point.x),absf(point.y))<8.0
   var area := clearing if around_pond else outer
   area[species] = area.get(species,0)+1
   if not around_pond:
    grounded = grounded and float(expansion.trail_distance(point))>=1.83
 var colonies := true
 for species: StringName in species_list:
  colonies = colonies and clearing.get(species,0)>=6 and outer.get(species,0)>=6
  colonies = colonies and pond.vegetation.has_node(NodePath(species)) and understory.has_node(NodePath(species))
 check(colonies,"Regional plants have colonies and field-guide entries around both waters")
 check(grounded and understory.find_children("*","CollisionObject3D",true,false).is_empty(),
  "Regional colonies follow the ground at their habitat elevations and leave the trail clear")

func check_spicebush(pond: WoodlandWorld, expansion: Node3D, understory: Node3D) -> void:
 const Plants = WoodlandWorld.Plants
 const Creek = WoodlandWorld.WoodlandCreek
 var forms_fit := true
 for variant in 3:
  var label := String(Plants.SPICEBUSH) if variant==0 else "%s_%d"%[Plants.SPICEBUSH,variant+1]
  var batch := understory.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
  if not batch:
   forms_fit = false
   continue
  var mesh := batch.multimesh.mesh
  var bounds := mesh.get_aabb()
  var surface: Array = mesh.surface_get_arrays(0)
  var coordinates: PackedVector2Array = surface[Mesh.ARRAY_TEX_UV2]
  var fruit_count := 0
  for uv in coordinates:
   if uv.y< -1.5:
    fruit_count += 1
  forms_fit = forms_fit and bounds.end.y>.91 and minf(bounds.size.x,bounds.size.z)>.56
  forms_fit = forms_fit and (fruit_count>0)==(variant!=0)
  forms_fit = forms_fit and batch.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 var along_creek := 0
 var clear := true
 var label: String = pond.FieldGuide.PLANT_NAMES[Plants.SPICEBUSH]
 var seen := {}
 for name: String in pond.FieldGuide.PLANT_NAMES.values():
  if name!=label:
   seen[name] = true
 for cell: Array in pond.field_guide.cells.values():
  for specimen: Dictionary in cell:
   if specimen.name!=label:
    continue
   var foot: Vector3 = specimen.base
   var point := Vector2(foot.x,foot.z)
   if Creek.bank_distance(point)>3.2:
    continue
   along_creek += 1
   clear = clear and expansion.trail_distance(point)>=2.30
   clear = clear and pond.field_guide.nearest(foot+Vector3.UP*.8,pond.global_position,.16,seen)==label
 check(forms_fit and clear and along_creek>=4,
  "Spicebush casts shade and grows leafy and fruiting forms along the creek within field-guide reach")

func check_creeping_plants(understory: Node3D) -> void:
 const Plants = WoodlandWorld.Plants
 var correct := true
 for species: StringName in Plants.CREEPING_SPECIES:
  var height_limit := .085 if species==Plants.PARTRIDGEBERRY else .23
  for variant in 3:
   var label := String(species) if variant==0 else "%s_%d"%[species,variant+1]
   var batch := understory.get_node_or_null(label) as MultiMeshInstance3D
   if not batch:
    correct = false
    continue
   var mesh := batch.multimesh.mesh
   var bounds := mesh.get_aabb()
   var arrays := mesh.surface_get_arrays(0)
   var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
   var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
   var petals := false
   var fruit := false
   for index in colors.size():
    var tint := colors[index]
    petals = petals or (tint.r>.72 and tint.g>.68 and tint.b>.60)
    if species==Plants.STRAWBERRY:
     fruit = fruit or is_equal_approx(uv[index].y,Plants.STRAWBERRY_FRUIT_UV)
    else:
     fruit = fruit or (tint.r>.55 and tint.g<.43 and tint.r>1.7*tint.g)
   correct = correct and bounds.end.y<height_limit and minf(bounds.size.x,bounds.size.z)>.24
   correct = correct and petals==(variant==1) and fruit==(variant==2)
 check(correct,"Strawberry and partridgeberry spread close to the soil with distinct leaf, bloom and fruit stages")

func check_regional_hardwoods(pond: WoodlandWorld, expansion: Node3D, grove: Node3D, cover: Node3D) -> void:
 const Trees = WoodlandWorld.Trees
 var litter_names: Dictionary = cover.LITTER_NAMES
 var all_planted := true
 var all_climbable := true
 var bark_patterns := {}
 for species: StringName in Trees.REGIONAL_HARDWOODS+[Trees.BASSWOOD]:
  var stand := grove.get_node_or_null(NodePath(species)) as MultiMeshInstance3D
  all_planted = all_planted and stand!=null and stand.multimesh.instance_count>=3 and cover.has_node(NodePath(litter_names[species]))
  for tree: Dictionary in pond.trees:
   if tree.species==species and is_instance_valid(tree.collider):
    var skin := tree.collider.get_parent().material_override as ShaderMaterial
    bark_patterns[species] = skin.get_shader_parameter("hardwood_bark") if skin else -1
    break
  all_climbable = all_climbable and bark_patterns.has(species)
 check(all_planted and all_climbable,"Regional hardwoods have trailside specimens, their own litter, and climbable trunks")
 check(bark_patterns.get(Trees.BEECH,-1)==1 and bark_patterns.get(Trees.HICKORY,-1)==2
  and bark_patterns.get(Trees.SYCAMORE,-1)==3 and bark_patterns.get(Trees.BASSWOOD,-1)==5,
  "Beech, hickory, sycamore and basswood use their own smooth, shaggy, peeling and ridged bark")
 var shoreline_trees := 0
 var common_name: String = pond.FieldGuide.PLANT_NAMES[Trees.SYCAMORE]
 for cell: Array in pond.field_guide.cells.values():
  for specimen: Dictionary in cell:
   if specimen.name==common_name and specimen.base.y>0.0:
    var base: Vector3 = specimen.base
    var shoreline: float = expansion.lake_radius(Vector2(base.x,base.z))
    if shoreline>1.0 and shoreline<1.24:
     shoreline_trees += 1
 check(shoreline_trees>=4,"The field guide indexes American sycamores on the dry side of the lake bank")

func check_basswood(grove: Node3D) -> void:
 const Trees = WoodlandWorld.Trees
 var stand := grove.get_node_or_null(^"AmericanBasswood") as MultiMeshInstance3D
 if not stand:
  check(false,"Basswood has leafy basal shoots and modeled bracts with hanging nutlets")
  return
 var mesh := stand.multimesh.mesh
 var arrays := mesh.surface_get_arrays(1)
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var sprays: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
 var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
 var low_leaves := 0
 var bracts := 0
 var nuts := 0
 for index in vertices.size():
  if sprays[index].y>=0.0 or sprays[index].y<=-2.0:
   continue
  var y := vertices[index].y
  var tone := colors[index]
  if y<1.45 and tone.g>tone.r*1.16:
   low_leaves += 1
  elif y>3.0 and tone.r>.66 and tone.g>.60 and tone.b>.39:
   bracts += 1
  elif y>3.0 and tone.r>.52 and tone.g>.44 and tone.b>.30:
   nuts += 1
 var material := mesh.surface_get_material(1) as ShaderMaterial
 var atlas := material.get_shader_parameter("crown_leaves") as Texture2D
 var tiles_fit := atlas!=null and atlas.get_width()==Trees.CROWN_ATLAS_GRID.x*512
 tiles_fit = tiles_fit and atlas.get_height()==Trees.CROWN_ATLAS_GRID.y*512
 check(low_leaves>100 and bracts>6 and nuts>24 and tiles_fit,
  "Basswood has leafy basal shoots and modeled bracts with hanging nutlets")

func check_lake_outcrops(pond: WoodlandWorld, expansion: Node3D, reflection_mask: int) -> void:
 var outcrops := expansion.get_node("LakesideOutcrops")
 var types := {}
 var embedded: bool = outcrops.get_child_count()==expansion.OUTCROP_SITES.size()*3
 var bedding := Vector4.ZERO
 for index in outcrops.get_child_count():
  var shelf := outcrops.get_child(index) as MeshInstance3D
  var body := shelf.get_child(0) as StaticBody3D
  var collision := body.get_child(0) as CollisionShape3D
  var shape := collision.shape as ConcavePolygonShape3D
  var skin := shelf.material_override as ShaderMaterial
  var contact: Transform3D = expansion.terrain_pose(Vector2(shelf.position.x,shelf.position.z))
  var bounds := shelf.get_aabb()
  var plane: Vector4 = skin.get_shader_parameter("bedding_plane")
  if index%3==0:
   bedding = plane
  embedded = embedded and plane.is_equal_approx(bedding) and plane.y>.99 and skin.get_shader_parameter("bedded_outcrop")==true
  embedded = embedded and shelf.position.y<contact.origin.y and (shelf.layers & reflection_mask)!=0
  embedded = embedded and bounds.size.x>3.0 and bounds.size.x>bounds.size.y*2.0
  embedded = embedded and shape!=null and shape.get_faces().size()==shelf.mesh.get_faces().size()
  var supports := 0
  for width: float in [-.27,-.12,.06,.21,.30]:
   for reach: float in [-.12,.19]:
    var point := shelf.to_global(Vector3(bounds.size.x*width,bounds.end.y+.14,bounds.size.z*reach))
    var hit := pond.ground_hit(point,point.y-2.8,1)
    if hit.get("collider")==body and hit.normal.y>.59:
     supports += 1
  embedded = embedded and supports>=2
  types[skin.get_shader_parameter("stone_type")] = true
 check(embedded and types.size()==2,
  "Sandstone and shale beds share layers, support the frog on their exposed surfaces and reflect in the lake")

 var talus := expansion.get_node("LakesideTalus")
 var plan: Array[Array] = expansion.talus_placements()
 var total := 0
 var grounded := talus.get_child_count()==plan.size()
 for index in plan.size():
  var batch := talus.get_child(index) as MultiMeshInstance3D
  grounded = grounded and batch.multimesh.instance_count==plan[index].size()
  total += plan[index].size()
  for pose: Transform3D in plan[index]:
   var point := Vector2(pose.origin.x,pose.origin.z)
   var foot: Transform3D = expansion.terrain_pose(point)
   grounded = grounded and foot.origin.y-pose.origin.y>.005 and foot.origin.y-pose.origin.y<.09
   grounded = grounded and not is_finite(pond.water_level_at(point.x,point.y)) and expansion.trail_distance(point)>2.18
 var soil_tiles := 0
 for tile: MeshInstance3D in expansion.get_node("TerrainTiles").get_children():
  if (tile.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV2)==0:
   continue
  var masks: PackedVector2Array = tile.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
  for mask: Vector2 in masks:
   if mask.y<-.35:
    soil_tiles += 1
    break
 check(grounded and total>115 and soil_tiles>=3 and talus.find_children("*","CollisionObject3D",true,false).is_empty(),
  "Angular talus sits in gravelly soil below the lake outcrops and leaves the banks passable")

func check_lake_ground_cover(pond: WoodlandWorld, expansion: Node3D) -> void:
 var colonies := expansion.get_node("LakesideGroundCover")
 var floor_material: ShaderMaterial = expansion.floor_material
 var carpet := floor_material.get_shader_parameter("lake_plant_cover") as Texture2D
 var color := carpet.get_image()
 var region: Rect2 = expansion.LAKE_GROUND_COVER
 var pixel_size := Vector2(color.get_size())
 var planned: Dictionary = expansion.lake_ground_cover_placements()
 var grounded := colonies.get_child_count()==planned.size()
 var counts := {}
 var painted := 0
 var steep := 0
 for sector: Vector2i in planned:
  var plot := colonies.get_node("Slope_%d_%d"%[sector.x,sector.y])
  var rendered := {}
  for batch: MultiMeshInstance3D in plot.get_children():
   var label := StringName(String(batch.name).get_slice("_",0))
   rendered[label] = rendered.get(label,0)+batch.multimesh.instance_count
  for species: StringName in planned[sector]:
   var poses: Array = planned[sector][species]
   grounded = grounded and rendered.get(species,0)==poses.size()
   counts[species] = counts.get(species,0)+poses.size()
   for pose: Transform3D in poses:
    var base := pose.origin
    var point := Vector2(base.x,base.z)
    var bed: Transform3D = expansion.terrain_pose(point)
    var gap := bed.origin.y-base.y
    grounded = grounded and gap>=.008 and gap<=.073 and region.has_point(point)
    grounded = grounded and expansion.trail_distance(point)>2.11
    grounded = grounded and WoodlandWorld.WoodlandCreek.bank_distance(point)>1.61
    grounded = grounded and not is_finite(pond.water_level_at(point.x,point.y))
    if species==pond.Plants.DRY_SEDGE and bed.basis.y.y<.80:
     steep += 1
    var pixel := Vector2i((point-region.position)/region.size*pixel_size)
    if region.has_point(point) and color.get_pixelv(pixel).r>.25:
     painted += 1
 var total: int = counts.values().reduce(func(sum: int, count: int) -> int: return sum+count,0)
 check(grounded and colonies.get_child_count()>=9 and counts.size()==3 and total>=1500 and steep>=30
  and colonies.find_children("*","CollisionObject3D",true,false).is_empty(),
  "Sedges, ferns and blueberry colonies follow the lake slopes and leave the trail, creek and water clear")
 var lake_pixel := Vector2i((expansion.LAKE_CENTER-region.position)/region.size*pixel_size)
 check(painted>.95*total and color.get_pixelv(lake_pixel).r==0.0 and color.has_mipmaps(),
  "The terrain mask darkens the soil under the live colonies and stays clear of the open lake")

func check_grounded_woodland(pond: WoodlandWorld, expansion: Node3D) -> void:
 var roots := pond.get_node("ClearingTreeRoots")
 var anchored := true
 var bark_species := {}
 for tree in pond.trees:
  var trunk: MeshInstance3D = tree.collider.get_parent()
  anchored = anchored and trunk.mesh is ArrayMesh and trunk.mesh.get_aabb().position.y < -tree.bark_height*.5
  if tree!=pond.trees.back():
   bark_species[tree.species] = true
   anchored = anchored and roots.has_node(NodePath(tree.species))
 check(anchored and pond.has_node("GreatOak/SurfaceRoots") and roots.get_child_count()==bark_species.size()
  and roots.find_children("*","CollisionObject3D",true,false).is_empty(),
  "Climbable trunks flare into terrain-following roots, grouped by bark species")
 var edge_pose: Transform3D = expansion.terrain_pose(Vector2(-1.72,2.08))
 var planting := WoodlandWorld.Plants.planting_pose(edge_pose,.85,.92,.012)
 check((planting.origin+planting.basis.y.normalized()*.012).distance_to(edge_pose.origin)<.0001
  and planting.basis.y.normalized().angle_to(Vector3.UP)<=.341,
  "Understory planting follows the terrain while keeping a near-upright stem")

func check_log_fungi(pond: WoodlandWorld) -> void:
 var names: Dictionary = pond.FieldGuide.FUNGUS_NAMES
 var instances := {}
 var labels := true
 var log_sites := {}
 var other_species := {}
 for stationary: Array in pond.field_guide.cells.values():
  for specimen in stationary:
   other_species[specimen.name] = true
 for animal in pond.field_guide.animals:
  other_species[animal.name] = true
 for colony in pond.fungi.colonies:
  var species: StringName = colony.species
  var common: String = names[species]
  instances[species] = instances.get(species,0)+colony.count
  log_sites[colony.log.name] = true
  other_species.erase(common)
  labels = labels and pond.field_guide.nearest(colony.position,pond.global_position,.12,other_species)==common
  other_species[common] = true
 var batches := instances.size()==names.size()
 for species: StringName in names:
  var batch := pond.fungi.get_node_or_null(NodePath(species)) as MultiMeshInstance3D
  batches = batches and batch!=null and batch.multimesh.instance_count==instances.get(species,0)
 check(batches and log_sites.has(&"FallenLog") and log_sites.has(&"LakesideLog") and log_sites.size()>=3,
  "Three woodland fungi grow in instanced colonies on starter and exterior logs")
 check(labels and instances.size()==names.size(),"All three woodland fungi can be discovered by approaching their colonies")

func check_field_guide(game: Node3D, pond: WoodlandWorld) -> void:
 var index := pond.field_guide
 var stationary_names := {}
 for cell: Array in index.cells.values():
  for specimen in cell:
   stationary_names[specimen.name] = true
 var animal_names := {}
 for animal in index.animals:
  animal_names[animal.name] = true
 check(stationary_names.size()==pond.FieldGuide.PLANT_NAMES.size()+pond.FieldGuide.FUNGUS_NAMES.size()
  and animal_names.size()>=28
  and animal_names.has("Yellow perch") and animal_names.has("Golden shiner"),
  "The field guide indexes plants, fungi and moving wildlife across both ponds")
 var other_species := stationary_names.duplicate()
 other_species.merge(animal_names)
 var tree: Dictionary = pond.trees[0]
 var sights := index.nearby_subjects(tree.center+Vector3(.65,.34,0),pond.global_position,1.5)
 check(sights.any(func(row: Dictionary) -> bool: return row.subject.name=="White oak")
  and index.nearby_subjects(Vector3(197,110,177),pond.global_position,1.5).is_empty(),
  "Species captions have individual nearby subjects from the Woodland registry")
 var deer: Node3D = pond.edge_fauna.deer[0].node
 other_species.erase("White-tailed deer")
 var near_deer := pond.to_local(deer.global_position)+Vector3.UP*.67
 var detects_deer := index.nearest(near_deer,pond.global_position,.16,other_species)=="White-tailed deer"
 deer.hide()
 var ignores_hidden := index.nearest(near_deer,pond.global_position,.16,other_species).is_empty()
 deer.show()
 check(detects_deer and ignores_hidden,"Nearby wildlife labels follow visible actors at their current locations")

func check_aquatic_plants(pond: WoodlandWorld, expansion: Node3D) -> void:
 const Plants = WoodlandWorld.Plants
 const Landforms = WoodlandWorld.WoodlandLandforms
 var beds := expansion.get_node("AquaticPlants")
 var plan: Dictionary = expansion.aquatic_placements(pond._pond_shoreline,pond.water_level_at)
 var headless := DisplayServer.get_name()=="headless"
 var all_cohorts := true
 var correctly_rooted := true
 var wave_link := true
 var current_link := true
 var coontail_clearance := true
 var emergent_bands := true
 var marigold_forms := true
 for waterbody in beds.get_children():
  var large: bool = waterbody.name==&"WoodlandLake"
  var center: Vector2 = expansion.LAKE_CENTER if large else Vector2.ZERO
  var world_center: Vector3 = expansion.to_global(Vector3(center.x,0.0,center.y))
  var wave_origin := Vector2(world_center.x,world_center.z)
  var lake_center: Vector2 = Landforms.WATER_BOUNDS.get_center() if large else Vector2.ZERO
  var world_lake_center: Vector3 = expansion.to_global(Vector3(lake_center.x,0.0,lake_center.y))
  var mesh_wave_origin := Vector2(world_lake_center.x,world_lake_center.z)
  var wave_scale: float = expansion.LAKE_WAVE_SCALE if large else 1.0
  var reflection: ReflectionProbe = pond.get_node("LakeReflection") if large else pond.pond_reflection
  var coontail_lifts := Vector2(INF,-INF)
  var emergent_depths := {}
  for species: StringName in Plants.AQUATIC_SPECIES:
   var emergent := species in Plants.EMERGENT_SPECIES
   var placements: Array[Transform3D] = plan[waterbody.name][species]
   var variants := 3 if species in Plants.AQUATIC_VARIANTS else 1
   var batches: Array[MultiMeshInstance3D] = []
   var meshes := {}
   var count := 0
   for variant in variants:
    var label := String(species) if variant==0 else "%s_%d" % [species,variant+1]
    var batch := waterbody.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
    if batch==null:
     continue
    batches.append(batch)
    var mesh := batch.multimesh.mesh
    meshes[mesh] = true
    count += batch.multimesh.instance_count
    if species in Plants.SURFACE_STEM_DEPTHS or species==Plants.DUCKWEED:
     var material := mesh.surface_get_material(0) as ShaderMaterial
     wave_link = wave_link and material!=null and is_equal_approx(material.get_shader_parameter("water_wave_scale"),wave_scale)
     var expected_origin := mesh_wave_origin if species in [Plants.CELERY,Plants.DUCKWEED] else wave_origin
     wave_link = wave_link and material.get_shader_parameter("water_wave_origin")==expected_origin
     if species==Plants.CELERY:
      current_link = current_link and material.get_shader_parameter("underwater_current")==true
      current_link = current_link and is_equal_approx(material.get_shader_parameter("submerged_stem_depth"),
       Plants.CELERY_STEM_DEPTH)
     wave_link = wave_link and (material.get_shader_parameter("free_floating")==true)==(species==Plants.DUCKWEED)
     if species==Plants.DUCKWEED:
      var grid := Vector4.ZERO
      var lift := WoodlandWorld.WATER_MESH_LIFT
      if large:
       var lake: MeshInstance3D = pond.get_node("WoodlandLake")
       var plane := lake.mesh as PlaneMesh
       var start := plane.get_aabb().position
       var cell := plane.size/Vector2(plane.subdivide_width+1,plane.subdivide_depth+1)
       grid = Vector4(start.x,start.z,cell.x,cell.y)
       lift = lake.position.y
      var actual_grid = material.get_shader_parameter("water_wave_grid")
      wave_link = wave_link and actual_grid is Vector4 and actual_grid.is_equal_approx(grid)
      wave_link = wave_link and is_equal_approx(material.get_shader_parameter("water_surface_lift"),lift)
     if species==Plants.WATER_MARIGOLD:
      marigold_forms = marigold_forms and material.get_shader_parameter("underwater_current")==true
      marigold_forms = marigold_forms and is_equal_approx(material.get_shader_parameter("submerged_stem_depth"),
       Plants.WATER_MARIGOLD_STEM_DEPTH) and (batch.layers & reflection.cull_mask)!=0
      marigold_forms = marigold_forms and batch.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON
      marigold_forms = marigold_forms and water_marigold_form(mesh,variant)
    elif species in Plants.SUBMERGED_HEIGHTS:
     var material := mesh.surface_get_material(0) as ShaderMaterial
     current_link = current_link and material!=null and material.get_shader_parameter("underwater_current")==true
     current_link = current_link and (material.get_shader_parameter("loose_stems")==true)==(species==Plants.COONTAIL)
    elif emergent:
     var material := mesh.surface_get_material(0) as ShaderMaterial
     emergent_bands = emergent_bands and material!=null and (batch.layers & reflection.cull_mask)!=0
     emergent_bands = emergent_bands and batch.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON
     emergent_bands = emergent_bands and (material.get_shader_parameter("parallel_veins")==true)==(species==Plants.WATER_PLANTAIN)
   if meshes.size()!=variants or count!=placements.size() or count<4:
    all_cohorts = false
    continue
   var depth_total := 0.0
   for index in placements.size():
    var batch := batches[index%variants]
    var mesh_bounds := batch.multimesh.mesh.get_aabb()
    # Godot's headless rendering backend does not retain MultiMesh transforms.
    var slot := floori(float(index)/variants)
    var planting := placements[index] if headless else batch.multimesh.get_instance_transform(slot)
    if not headless:
     correctly_rooted = correctly_rooted and planting.is_equal_approx(placements[index])
    var foot := planting.origin
    var floor_pose: Transform3D = expansion.terrain_pose(Vector2(foot.x,foot.z))
    var level := pond.water_level_at(foot.x,foot.z)
    var crown := foot.y+planting.basis.y.y*mesh_bounds.end.y
    var rooted := is_finite(level)
    var position := Vector2(foot.x,foot.z)
    var radius := Plants.DUCKWEED_PATCH_RADIUS if species==Plants.DUCKWEED else float(Plants.SHORE_PLANT_RADII.get(species,0.0))
    var plant_radius := radius*planting.basis.x.length()
    if not large and species not in Plants.SUBMERGED_HEIGHTS:
     var landing := Vector2(pond.lily_fly_pad.position.x,pond.lily_fly_pad.position.z)
     rooted = rooted and position.distance_to(landing)>=expansion.LILY_LANDING_CLEARANCE+plant_radius-.001
    if species==Plants.DUCKWEED:
     var below := foot.y+mesh_bounds.position.y
     rooted = rooted and absf(foot.y-level)<.001 and below<level-.020
     rooted = rooted and crown>level+Plants.DUCKWEED_FROND_HEIGHT and crown<level+.0022
     for edge in 8:
      var rim := position+Vector2.from_angle(edge*TAU/8)*plant_radius
      var bed_at_rim: Transform3D = expansion.terrain_pose(rim)
      rooted = rooted and is_finite(pond.water_level_at(rim.x,rim.y)) and bed_at_rim.origin.y<level-.060
    elif species in Plants.SURFACE_STEM_DEPTHS:
     var stem_base := foot.y-planting.basis.y.y*float(Plants.SURFACE_STEM_DEPTHS[species])
     rooted = rooted and absf(foot.y-level)<.001 and absf(stem_base-floor_pose.origin.y)<.001
     if species==Plants.CELERY:
      # The female flower and released male florets sit at the surface. Fruit stays submerged.
      rooted = rooted and (crown<level-.075 if index%variants==2 else absf(crown-level)<.029)
     elif species==Plants.STARGRASS and index%variants==2:
      # The fruiting shoots lack open flowers and stay under the surface.
      rooted = rooted and crown<level-.008
     else:
      rooted = rooted and crown>level+.013
     if species==Plants.WATER_MARIGOLD and large:
      marigold_forms = marigold_forms and expansion.trail_distance(position)>=2.15
      marigold_forms = marigold_forms and WoodlandWorld.WoodlandCreek.bank_distance(position)>=1.45
     for edge in 8:
      var rim := position+Vector2.from_angle(edge*TAU/8)*plant_radius
      var bed_at_rim: Transform3D = expansion.terrain_pose(rim)
      rooted = rooted and is_finite(pond.water_level_at(rim.x,rim.y)) and bed_at_rim.origin.y<level-.030
    elif species in Plants.SUBMERGED_HEIGHTS:
     rooted = rooted and crown<level-.070
     if species==Plants.COONTAIL:
      var lift := foot.y-floor_pose.origin.y
      coontail_lifts = Vector2(minf(coontail_lifts.x,lift),maxf(coontail_lifts.y,lift))
      coontail_clearance = coontail_clearance and lift>=Plants.COONTAIL_BED_CLEARANCE-.001
      var bottom := foot.y+mesh_bounds.position.y*planting.basis.y.y
      for edge in 8:
       var rim := position+Vector2.from_angle(edge*TAU/8)*Plants.COONTAIL_RADIUS*planting.basis.x.length()
       var bed_at_rim: Transform3D = expansion.terrain_pose(rim)
       coontail_clearance = coontail_clearance and bottom>bed_at_rim.origin.y+.052
     else:
      rooted = rooted and absf(foot.y-floor_pose.origin.y)<.001
    else:
     rooted = rooted and absf(foot.y-floor_pose.origin.y)<.001 and crown>level+.08
     if emergent:
      depth_total += level-floor_pose.origin.y
      if large:
       emergent_bands = emergent_bands and expansion.trail_distance(position)>=2.15
       emergent_bands = emergent_bands and WoodlandWorld.WoodlandCreek.bank_distance(position)>=1.45
    if not rooted:
     print("AQUATIC_PLANT %s %s anchor=%.3f bed=%.3f crown=%.3f surface=%.3f" %
      [waterbody.name,species,foot.y,floor_pose.origin.y,crown,level])
    correctly_rooted = correctly_rooted and rooted
   if emergent:
    emergent_depths[species] = depth_total/placements.size()
  coontail_clearance = coontail_clearance and coontail_lifts.y-coontail_lifts.x>.045
  emergent_bands = emergent_bands and emergent_depths.size()==2
  emergent_bands = emergent_bands and emergent_depths.get(Plants.BULRUSH,0.0)>emergent_depths.get(Plants.WATER_PLANTAIN,0.0)+.16
 check(beds.get_child_count()==2 and all_cohorts and beds.find_children("*","CollisionObject3D",true,false).is_empty(),
  "Both waters have every registered shoreline and aquatic plant without collision")
 check(correctly_rooted,"Aquatic plants sit at their habitat depths and leave the lily pad landing clear")
 var pond_surface: MeshInstance3D = pond.get_node("PondSurface")
 check(wave_link and pond_surface.mesh.surface_get_array_len(0)>1000,
  "Floating leaves use each basin's wave origin and the pond surface has interior wave vertices")
 check(current_link and coontail_clearance,
  "Rooted water plants bend in the current and loose coontail stays above the bed across its full spread")
 check(emergent_bands,
  "Bulrush grows in deeper water than water-plantain and both stands reflect clear of the creek approach")
 check(marigold_forms,
  "Water-marigold has submerged leaf fans, aerial leaves and flower stages with current and wave motion")

func water_marigold_form(mesh: Mesh, variant: int) -> bool:
 const Plants = WoodlandWorld.Plants
 var material := mesh.surface_get_material(0) as ShaderMaterial
 if material==null or not material.get_shader_parameter("water_marigold"):
  return false
 var arrays := mesh.surface_get_arrays(0)
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
 var submerged := false
 var transitional := false
 var aerial := false
 var head_parts := {}
 for index in vertices.size():
  var y := vertices[index].y
  var tag := uv[index].y
  submerged = submerged or (is_equal_approx(tag,Plants.WATER_MARIGOLD_FAN_UV) and y<-.055)
  transitional = transitional or (is_equal_approx(tag,Plants.WATER_MARIGOLD_TRANSITION_UV) and absf(y)<.016)
  aerial = aerial or (tag>=0.0 and y>.027 and y<.13)
  if y>.13:
   head_parts[roundi(tag*100.0)] = true
 var bracts := head_parts.has(roundi(Plants.WATER_MARIGOLD_BRACT_UV*100.0))
 var bud := head_parts.has(roundi(Plants.WATER_MARIGOLD_BUD_UV*100.0))
 var flowers := head_parts.has(roundi(Plants.WATER_MARIGOLD_RAY_UV*100.0))
 var florets := head_parts.has(roundi(Plants.WATER_MARIGOLD_DISC_UV*100.0))
 var fruits := head_parts.has(roundi(Plants.WATER_MARIGOLD_FRUIT_UV*100.0))
 var awns := head_parts.has(roundi(Plants.WATER_MARIGOLD_AWN_UV*100.0))
 var barbs := head_parts.has(roundi(Plants.WATER_MARIGOLD_BARB_UV*100.0))
 return submerged and transitional and aerial and bracts and bud==(variant==0) \
  and flowers==(variant==1) and florets==flowers and fruits==(variant==2) and awns==fruits and barbs==fruits

func check_riparian_plants(pond: WoodlandWorld, expansion: Node3D) -> void:
 const Plants = WoodlandWorld.Plants
 const Creek = WoodlandWorld.WoodlandCreek
 var bands := expansion.get_node("RiparianPlants")
 var layout: Dictionary = expansion.riparian_placements(pond.water_level_at)
 var correct_habitat := true
 var planted_and_indexed := true
 for species: StringName in Plants.RIPARIAN_SPECIES:
  var creek_count := 0
  var cove_count := 0
  for pose: Transform3D in layout[species]:
   var root_point := pose.origin+pose.basis.y.normalized()*.008
   var point := Vector2(root_point.x,root_point.z)
   var bed: Transform3D = expansion.terrain_pose(point)
   var beside_creek := Creek.bank_distance(point)<1.56
   var surface := Creek.grade(point.x) if beside_creek else 0.0
   if beside_creek:
    creek_count += 1
   else:
    cove_count += 1
   correct_habitat = correct_habitat and root_point.distance_to(bed.origin)<.001
   correct_habitat = correct_habitat and expansion.trail_distance(point)>=2.03
   if beside_creek:
    correct_habitat = correct_habitat and Creek.bank_distance(point)>.55
   var above := bed.origin.y-surface
   if species==Plants.SCOURING_RUSH:
    correct_habitat = correct_habitat and above>=.042 and above<=.431
   else:
    correct_habitat = correct_habitat and above<-.027 and above>-.281
    correct_habitat = correct_habitat and is_finite(pond.water_level_at(point.x,point.y))
  correct_habitat = correct_habitat and creek_count>=6 and cove_count>=6
  var instances := 0
  for variant in 3:
   var label := species if variant==0 else StringName("%s_%d"%[species,variant+1])
   var batch := bands.get_node_or_null(NodePath(label)) as MultiMeshInstance3D
   if batch:
    instances += batch.multimesh.instance_count
   else:
    planted_and_indexed = false
   var sheltered := bands.get_node_or_null(NodePath(str(label)+"_Sheltered")) as MultiMeshInstance3D
   if sheltered:
    instances += sheltered.multimesh.instance_count
  var names := 0
  var common_name: String = pond.FieldGuide.PLANT_NAMES[species]
  for cell: Array in pond.field_guide.cells.values():
   for specimen: Dictionary in cell:
    if specimen.name==common_name:
     names += 1
  planted_and_indexed = planted_and_indexed and instances==layout[species].size() and names==instances
 check(correct_habitat,"Scouring rush grows on damp ground and American water-willow roots below water beside the creek and lake")
 check(planted_and_indexed and bands.find_children("*","CollisionObject3D",true,false).is_empty(),
  "The creek and lakeshore have varied, discoverable plant colonies with clear passage")

func check_lake_water_lilies(pond: WoodlandWorld, expansion: Node3D) -> void:
 var beds := expansion.get_node_or_null("AquaticPlants/WoodlandLake/WaterLilyBeds")
 var placement: Dictionary = expansion.lake_lily_placements(pond.water_level_at)
 var assembled := beds!=null and beds.get_child_count()==5
 var floats := true
 var headless := DisplayServer.get_name()=="headless"
 var seen := {}
 for name: String in pond.FieldGuide.PLANT_NAMES.values():
  seen[name] = true
 for name: String in pond.FieldGuide.FUNGUS_NAMES.values():
  seen[name] = true
 for name: String in pond.FieldGuide.ANIMAL_NAMES.values():
  seen[name] = true
 seen.erase("Fragrant water lily")
 for label: StringName in placement:
  var plan: Dictionary = placement[label]
  var bed := beds.get_node_or_null(NodePath(label)) if beds else null
  if not bed or plan.pads.is_empty() or plan.flowers.is_empty():
   assembled = false
   continue
  var blooms := bed.get_node_or_null("Flowers") as MultiMeshInstance3D
  assembled = assembled and blooms!=null and blooms.multimesh.instance_count==plan.flowers.size()
  assembled = assembled and bed.has_node("RootedStalks") and bed.find_children("*","CollisionObject3D",true,false).is_empty()
  var rendered_pads := 0
  for variant in 3:
   var batch := bed.get_node_or_null("Pads%d" % (variant+1)) as MultiMeshInstance3D
   if not batch:
    assembled = false
    continue
   rendered_pads += batch.multimesh.instance_count
   if not headless:
    for index in batch.multimesh.instance_count:
     assembled = assembled and batch.multimesh.get_instance_transform(index).is_equal_approx(plan.pads[index*3+variant])
  assembled = assembled and rendered_pads==plan.pads.size()
  var sample: Transform3D = plan.pads[0]
  assembled = assembled and pond.field_guide.nearest(sample.origin,pond.global_position,.08,seen)=="Fragrant water lily"
  floats = floats and plan.shoots.size()==plan.pads.size()+plan.flowers.size()
  for shoot: Dictionary in plan.shoots:
   var root: Vector3 = shoot.root
   var tip: Vector3 = shoot.tip
   var bottom: Transform3D = expansion.terrain_pose(Vector2(root.x,root.z))
   var surface := pond.water_level_at(tip.x,tip.z)
   var shore: float = expansion.lake_radius(Vector2(tip.x,tip.z))
   var grounded := absf(bottom.origin.y-root.y-.012)<.001 and root.y<-.30
   var local_level := tip.y-surface
   var at_surface := is_finite(surface) and local_level>.013 and local_level<.060
   var in_shallows: bool = shore>expansion.LAKE_LILY_INNER_EDGE
   if not (grounded and at_surface and in_shallows):
    print("LAKE_LILY_CONTACT %s root=%s bed=%.3f freeboard=%.3f shore=%.3f" % [
     label,root,bottom.origin.y,local_level,shore
    ])
   floats = floats and grounded and at_surface and in_shallows
 check(assembled,"Five lake lily beds have instanced pads and blooms, field guide names and room to swim through")
 check(floats,"Lake lilies float on the shallows with stalks anchored in the lakebed")

func check_frog_life(pond: WoodlandWorld, scene_clock: float) -> void:
 var life := pond.frog_life
 var stages = pond.PondFrogLife.Stage
 check(life.clutches.size()==6 and life.find_children("*","CollisionObject3D",true,false).is_empty(),
  "Six wood frog and green frog clutches occupy the two waters without blocking travel")
 if life.clutches.size()!=6:
  return
 var tracks: Array[Dictionary] = [life.clutches[0],life.clutches[3]]
 var times := [0.0,120.0,300.0,460.0,525.0,600.0]
 var growth_stages := [stages.EGGS,stages.TADPOLE,stages.HIND_LEGS,stages.FOUR_LEGS,stages.FROGLET,stages.ADULT]
 var staged := true
 var shaped := true
 var placed: bool = tracks[0].wood_frog and not tracks[1].wood_frog
 for index in times.size():
  life.pose_at(times[index])
  for actor in tracks:
   var frog: Node3D = actor.frog
   staged = staged and actor.stage==growth_stages[index]
   shaped = shaped and actor.eggs.visible==(index==0) and frog.visible==(index>0)
   if index==0:
    var offset := .012 if actor.wood_frog else 0.0
    placed = placed and absf(actor.eggs.position.y-float(actor.water)+offset)<.001
    continue
   var rear: Node3D = actor.back_legs[0].hip
   var fore: Node3D = actor.front_legs[0].hip
   var tail: Node3D = actor.tail
   shaped = shaped and rear.visible==(index>=2) and fore.visible==(index>=3)
   shaped = shaped and tail.visible==(index<5) and (index!=4 or tail.scale.z<.48)
   if index<=3:
    placed = placed and frog.position.y<pond.water_level_at(frog.position.x,frog.position.z)
   var floor_pose: Transform3D = life.terrain_at.call(Vector2(frog.position.x,frog.position.z))
   placed = placed and frog.position.y>floor_pose.origin.y
   if index==5:
    placed = placed and floor_pose.origin.y>actor.water and frog.position.y-floor_pose.origin.y<.20
 check(staged and life.stage_at(599.999)==stages.FROGLET and life.stage_at(600.0)==stages.ADULT,
  "A fresh clutch takes exactly ten minutes to reach adult stage through six distinct phases")
 check(shaped and placed,"Tadpoles swim, grow hind then front legs, absorb their tails and leave the water")
 life.pose_at(5.0)
 var initial_stages := {}
 for actor in life.clutches:
  initial_stages[actor.stage] = true
 life.pose_at(life.CLUTCH_PERIOD)
 check(initial_stages.size()==5 and tracks.all(func(actor):return actor.eggs.visible and not actor.frog.visible),
  "Clutches are staggered for observation and fresh eggs appear after the adult interval")
 life.pose_at(scene_clock)

func check_woodland_fauna(pond: WoodlandWorld) -> void:
 var land := pond.land_fauna
 var small := pond.small_fauna
 check(land.opossums.size()==2 and land.chipmunks.size()==4 and land.snakes.size()==2 and land.woodpeckers.size()==2
  and small.crickets.size()==7 and small.water_bugs.size()==4 and small.ants.size()==28
  and small.pillbugs.size()==6 and small.worms.size()==4 and small.moths.size()==4 and small.butterflies.size()==5 and small.shore_beetles.size()==3,
  "The woodland spawns the regional insects, invertebrates and land animals")
 var habitats := true
 for actor in small.water_bugs:
  var at: Vector3 = actor.node.global_position
  var level := pond.water_level_at(at.x,at.z)
  habitats = habitats and is_finite(level) and level-at.y>.016
 for actor in land.opossums+land.chipmunks+land.snakes+small.crickets+small.ants+small.pillbugs+small.worms:
  habitats = habitats and not pond.in_water(actor.node.global_position)
 check(habitats,"Water bugs swim below the surface while the land animals stay on dry ground")
 var clock := land.seconds
 var small_clock := small.seconds
 land.seconds = 1.21
 small.seconds = 1.21
 land._process(0.0)
 small._process(0.0)
 var snake: Dictionary = land.snakes[0]
 var spine: Skeleton3D = snake.spine
 var scales: MeshInstance3D = snake.node.get_node("ScaledBody")
 check(scales.mesh.get_surface_count()==1 and scales.skin.get_bind_count()==spine.get_bone_count()
  and spine.get_bone_count()>=24 and scales.get_node(scales.skeleton)==spine,
  "The rat snake uses a continuous skinned body")
 var snake_at := spine.get_bone_pose_position(7)
 var head_at: float = land.woodpeckers[0].head.rotation.x
 var opossum_at: Vector3 = land.opossums[0].node.position
 var ant_at: Vector3 = small.ants[0].node.position
 land._process(.16)
 small._process(.16)
 var ants_move := ant_at.distance_to(small.ants[0].node.position)>.012
 var monarch: Dictionary = small.butterflies[0]
 small.seconds = lerpf(small.NECTAR_STOP,small.NECTAR_LEG,.5)-monarch.phase
 small._process(0.0)
 var wing_at: float = monarch.wings[0].rotation.z
 var monarch_flaps := false
 for sample in 4:
  small._process(.03)
  monarch_flaps = monarch_flaps or absf(wing_at-monarch.wings[0].rotation.z)>.02
 check(snake_at.distance_to(spine.get_bone_pose_position(7))>.012
  and opossum_at.distance_to(land.opossums[0].node.position)>.01
  and absf(head_at-land.woodpeckers[0].head.rotation.x)>.04 and ants_move and monarch_flaps,
  "The snake slithers, opossum walks, woodpecker pecks, ants march and monarch wings move")
 small.seconds = 6.1
 small._process(0.0)
 check(small.pillbugs[0].node.curl>.98 and small.pillbugs[0].node.hips.size()==14 and small.worms[0].sprite.hframes==4
  and small.water_bugs[0].sprite.hframes==4,
  "Pill bugs curl their articulated plates and the earthworm and water bug sprites animate")
 land.seconds = clock
 small.seconds = small_clock
 land._process(0.0)
 small._process(0.0)

func run(game):
 var t:WorldTravel=game.travel;var p:FrogPilot=game.pilot
 if t.profile()!="windows":
  push_error("Travel smoke currently requires the Windows-qualified Helsinki pack.");await game.shutdown(1);return
 check(t.current_id=="home_woodland_pond","Starts at the home pond")
 await check_expanded_woodland(game)
 var pond: WoodlandWorld = game.woodland
 var daylight := pond.environment.sky
 var ground: MeshInstance3D = pond.get_node("PondGround")
 var floor_material := ground.material_override as ShaderMaterial
 check(floor_material!=null and floor_material.get_shader_parameter("floor_regions") is Texture2D
  and floor_material.get_shader_parameter("grass_texture") is Texture2D
  and floor_material.get_shader_parameter("mud_texture") is Texture2D
  and floor_material.get_shader_parameter("moss_texture") is Texture2D,
  "The starting woodland loads the grass, mud and moss maps on its terrain")
 check(ground.get_child_count()==1 and ground.get_child(0) is StaticBody3D
  and ground.get_child(0).get_child(0).shape is ConcavePolygonShape3D,
  "The textured forest floor uses the original terrain collision mesh")
 var log: MeshInstance3D = pond.get_node("FallenLog")
 var trunk: MeshInstance3D = pond.trees[0].collider.get_parent()
 var wood := log.material_override as ShaderMaterial
 check(wood!=null and trunk.material_override==wood and wood.get_shader_parameter("bark_normal") is Texture2D
  and log.get_instance_shader_parameter("cut_ends")==true
  and trunk.get_instance_shader_parameter("cut_ends")==false,
  "The trunks and fallen log share detailed bark, with exposed end grain on the log")
 check(log.get_child(0) is StaticBody3D and log.mesh is ArrayMesh
  and log.get_instance_shader_parameter("wood_decay")>.20 and pond.trees[0].collider.get_parent()==trunk,
  "The south-bank log has a fractured visual shell around the original landing hull")
 var depth_map: Texture2D = pond.pond_material.get_shader_parameter("bed_depth")
 var water: MeshInstance3D = pond.get_node("PondSurface")
 check(depth_map!=null and depth_map.get_size()==Vector2(pond.POND_DEPTH_MAP_SIZE)
  and pond.get_node("PondGravel").multimesh.instance_count>0,
  "The pond supplies a compact depth map and a batch of visible shallow-water gravel")
 check(pond.pond_reflection.update_mode==ReflectionProbe.UPDATE_ONCE
  and (water.layers & pond.pond_reflection.cull_mask)==0
  and (water.layers & pond.pond_reflection.reflection_mask)!=0,
  "The static woodland reflection applies to the surface without capturing itself")
 var woodland_plants: Node3D = game.woodland.vegetation
 check(is_instance_valid(woodland_plants) and woodland_plants.has_node("ChristmasFern")
  and woodland_plants.has_node("ForestFloorLeaves")
  and woodland_plants.get_children().all(func(layer):return layer is MultiMeshInstance3D and layer.multimesh.instance_count>0),
  "The clearing builds populated batches for native understory and forest-floor leaves")
 if is_instance_valid(woodland_plants):
  check(woodland_plants.find_children("*", "CollisionObject3D", true, false).is_empty(),
   "The understory leaves travel and approach routes clear of collision")
 var wildlife=game.woodland.wildlife
 check(is_instance_valid(wildlife)
  and wildlife.birds.filter(func(bird: Node3D) -> bool: return not bird.has_meta("boreal_perch")).size()==2
  and wildlife.dragonflies.size()==4
  and wildlife.swimming_turtle!=null and wildlife.basking_turtle!=null and wildlife.squirrel!=null,
  "The starting pond has birds, dragonflies, turtles and a shoreline squirrel")
 if is_instance_valid(wildlife):
  var turtle_before:Vector3=wildlife.swimming_turtle.position
  await wait(.20)
  check(wildlife.swimming_turtle.position.distance_to(turtle_before)>.02,
   "The painted turtle swims during normal play")
  var clock: float = wildlife.time
  var bird: Node3D = wildlife.birds[0]
  var wing: Node3D = bird.get_meta("wings")[0]
  wildlife.time = .64
  wildlife._update_birds()
  var perch := bird.position
  var folded: bool = absf(wing.rotation.y)>1.2 and bird.get_meta("feet")[0].rotation.x==0.0
  wildlife.time = wildlife.BIRD_REST + .62
  wildlife._update_birds()
  var flying := bird.position.distance_to(perch)>.25 and absf(wing.rotation.y)<.6
  wildlife.time = wildlife.BIRD_REST + wildlife.BIRD_FLIGHT - .02
  wildlife._update_birds()
  check(folded and flying and bird.position.distance_to(perch)<.004
   and perch.distance_to(wildlife.bird_perches[0].origin+Vector3.UP*wildlife.BIRD_FOOT_HEIGHT)<.001,
   "The chickadee folds its wings on the branch, takes off, and returns to the same perch")
  var insect: Node3D = wildlife.dragonflies[0]
  wildlife.time = .62
  wildlife._update_darners()
  var hangs := insect.rotation.x>1.15 and absf(insect.get_meta("wings")[0].rotation.z)<.12
  wildlife.time = wildlife.DARNER_REST + wildlife.DARNER_FLIGHT * .48
  wildlife._update_darners()
  var hover := insect.position
  wildlife.time = wildlife.DARNER_REST + wildlife.DARNER_FLIGHT * .54
  wildlife._update_darners()
  check(hangs and absf(insect.rotation.x)<.30
   and Vector2(insect.position.x,insect.position.z).distance_to(Vector2(hover.x,hover.z))<.002,
   "The green darner grips a reed head-up and holds its place during a hover")
  wildlife.time = 3.69
  wildlife._update_squirrel()
  var stopped: Vector3 = wildlife.squirrel.position
  var muzzle: Node3D = wildlife.squirrel.get_meta("head")
  wildlife.time += .19
  wildlife._update_squirrel()
  check(wildlife.squirrel.position.distance_to(stopped)<.001 and muzzle.position.y<.11
   and muzzle.to_global(Vector3(0,-.012,-.104)).distance_to(wildlife.get_node("ShoreAcorn").global_position)<.085,
   "The gray squirrel stops on the bank and lowers its muzzle to an acorn")
  wildlife.time = .63
  wildlife._update_turtles()
  wildlife._update_squirrel()
  var swimmer: Array = wildlife.swimming_turtle.get_meta("legs")
  var basking_head: Node3D = wildlife.basking_turtle.get_meta("head")
  var squirrel_feet: Array = wildlife.squirrel.get_meta("feet")
  var wing_joints: Array = wildlife.dragonflies[0].get_meta("wings")
  var paddle_angle: float = swimmer[0].rotation.y
  var basking_angle := basking_head.rotation.y
  var bound_angle: float = squirrel_feet[0].rotation.x
  wildlife.time += .18
  wildlife._update_turtles()
  wildlife._update_squirrel()
  check(wing_joints.size()==4 and absf(swimmer[0].rotation.y-paddle_angle)>.04
   and absf(basking_head.rotation.y-basking_angle)>.012
   and absf(squirrel_feet[0].rotation.x-bound_angle)>.05,
   "Painted turtles paddle and bask, the squirrel bounds, and the darner has four wing joints")
  wildlife.time = clock
  wildlife._update_birds()
  wildlife._update_darners()
  wildlife._update_turtles()
  wildlife._update_squirrel()
  check_pond_reactions(game,wildlife)
  var cues=wildlife.get_children().filter(func(node):return node is AudioStreamPlayer3D)
  var chorus := game.woodland.frog_life.chorus as AudioStreamPlayer3D
  check(cues.size()==3 and cues.all(func(cue):return cue.bus==game.POND_AMBIENCE_BUS and cue.stream.get_length()>1.0)
   and chorus!=null and chorus.bus==game.POND_AMBIENCE_BUS and chorus.stream.get_length()>5.0,
   "Spatial bird, frog and cricket clips share the pond's underwater audio bus")
 check(t.catalog.filter(func(item):return item.get("distribution","")!="optional_download" and not t.unavailable(item).is_empty()).is_empty(),"Every bundled catalog entry is ready on Windows")
 check(ExplorerControls.BUTTONS[JOY_BUTTON_BACK]=="travel_random" and ExplorerControls.KEYS[KEY_T]=="travel_random","Back / Select and T request travel")
 check(ExplorerControls.KEYS[KEY_H]=="travel_home" and ExplorerControls.KEYS[KEY_N]=="travel_menu","Keyboard can return home and open places")
 t.category="nature";check(t.choose_random().is_empty(),"Uninstalled nature candidates are excluded")
 var full_catalog=t.catalog.duplicate()
 t.catalog.assign(full_catalog.filter(func(item):return item.id in ["home_woodland_pond","helsinki_senate_square"]))
 t.category="any";t.history.assign(["helsinki_senate_square"])
 check(t.choose_random()=="helsinki_senate_square","Small installed pool shortens the recent-history exclusion")
 t.catalog.assign(full_catalog)
 p.try_resize(2);var before_size=p.metrics.factor
 var old=game.woodland;var epoch=t.map_epoch
 t.request("helsinki_senate_square");t.cancel();await wait(.05)
 check(game.woodland==old and t.current_id=="home_woodland_pond" and t.map_epoch==epoch and is_equal_approx(p.metrics.factor,before_size),"Cancelling before load preserves the old world and epoch")
 var cancel_at_collision=func():
  if is_instance_valid(t.staged):
   check(game.woodland==old and not p.paused,"The current world remains playable while a pack prepares")
   t.cancel()
   check(game.woodland==old and not is_instance_valid(t.staged) and is_equal_approx(p.metrics.factor,before_size),"Cancelling prepared collision removes only the incoming world")
 t.changed.connect(cancel_at_collision)
 t.request("helsinki_senate_square")
 while t.busy:await get_tree().process_frame
 t.changed.disconnect(cancel_at_collision);await wait(.05)
 p.select_species(4);p.flies_caught=7;game.camera_rig.view_mode=1
 var started=game.clock
 t.request("helsinki_senate_square");await finish_trip(t)
 check(t.current_id=="helsinki_senate_square" and game.woodland is LocalMeshWorld,"Arrives in the real Helsinki mesh pack")
 check(is_equal_approx(p.metrics.factor,1),"Successful arrival resets size after preparing the old world at 2x")
 check(p.is_on_floor() and absf(p.position.y)<.15,"Arrival capsule settles on checked mesh collision")
 check(p.species==4 and p.flies_caught==7 and game.camera_rig.view_mode==1,"Species, score and camera survive travel")
 check(game.clock>started and t.map_epoch==epoch+1,"Clock continues and map epoch changes exactly once")
 check(game.woodland.trees.is_empty() and not game.woodland.in_water(Vector3.ZERO),"City scan does not invent climbable trunks or water volumes")
 check(not game.pond_ambience_active and (game.ambience.stream == null or game.ambience.stream_paused),"City travel pauses pond ambience")
 check(game.woodland.wildlife==null and (not is_instance_valid(wildlife) or not wildlife.is_inside_tree()),
  "City travel removes pond wildlife and its spatial sound sources")
 check(game.woodland.vegetation==null and (not is_instance_valid(woodland_plants) or not woodland_plants.is_inside_tree()),
  "City travel removes the pond vegetation batches")
 check(game.woodland.pond_reflection==null,"City travel has no pond reflection probe")
 check(game.woodland.collision_count>0,"Loaded world geometry has registered collision")
 var source=t.state().geographic_anchor
 check(source.horizontal_crs=="EPSG:3879" and source.source_srs=="EPSG:3879+5773","Geographic anchor retains the archive's declared CRS and vertical datum")
 var random_id=t.choose_random()
 check(not random_id.is_empty() and random_id not in ["helsinki_senate_square","home_woodland_pond"],"Random travel avoids the current place and excludes the home pond")
 # Exercise movement outside the old pond clamp and recovery on actual scan.
 p.position=Vector3(20,game.woodland.ground_height(20,0)+.04,0);p.velocity=Vector3.ZERO;await wait(.25)
 check(p.position.x>19.9 and p.is_on_floor(),"City movement uses pack bounds rather than the pond's 10.5 m clamp")
 p.reset_position();await wait(.2)
 p.try_resize(4)
 var city=game.woodland;var city_position=p.position;epoch=t.map_epoch
 t.request("not_installed");await wait(.05)
 check(t.status=="failed" and game.woodland==city and t.map_epoch==epoch and is_equal_approx(p.metrics.factor,4),"Unknown place fails without changing world or epoch")
 var broken=t.place("helsinki_senate_square").duplicate(true);broken.id="missing_test";broken.scene="res://assets/worlds/missing.glb";t.catalog.append(broken)
 broken.erase("tile_manifest") # Exercise a genuinely missing whole-scene pack.
 t.request("missing_test");await wait(.05)
 check(t.last_error.contains("missing") and game.woodland==city and is_equal_approx(p.metrics.factor,4),"Missing pack fails before replacing the current world")
 var unsupported=broken.duplicate(true);unsupported.id="size_test";unsupported.scene=t.place("helsinki_senate_square").scene;unsupported.size_range=[2,4];t.catalog.append(unsupported)
 unsupported.tile_manifest=t.place("helsinki_senate_square").tile_manifest
 t.request("size_test");await wait(.05)
 check(t.last_error.contains("size") and game.woodland==city,"Unsupported default arrival size is rejected without changing current size")
 var unsafe=unsupported.duplicate(true);unsafe.id="unsafe_test";unsafe.size_range=[1,1];unsafe.spawn=[0,500,0];unsafe.spawn_candidates=[];t.catalog.append(unsafe)
 t.request("unsafe_test");await finish_trip(t)
 check(t.status=="failed" and game.woodland==city and t.map_epoch==epoch and p.is_on_floor() and is_equal_approx(p.metrics.factor,4),"Missing arrival ground preserves the current world, collision and epoch")
 p.try_resize(.25)
 var blocked=unsafe.duplicate(true);blocked.id="blocked_test";blocked.spawn=[0,0,0];t.catalog.append(blocked)
 var add_obstacle=func():
  if is_instance_valid(t.staged) and t.staged is LocalMeshWorld and t.staged.pack.id=="blocked_test":
   var body=StaticBody3D.new();body.collision_layer=2;body.position=Vector3(.13,.4,0)
   var collision=CollisionShape3D.new();var shape=BoxShape3D.new();shape.size=Vector3(.1,1,1);collision.shape=shape;body.add_child(collision);t.staged.add_child(body)
 t.changed.connect(add_obstacle);t.request("blocked_test");await finish_trip(t);t.changed.disconnect(add_obstacle)
 check(t.status=="failed" and game.woodland==city and t.map_epoch==epoch and is_equal_approx(p.metrics.factor,.25),"Arrival checks the default capsule even when the current frog is smaller")
 p.try_resize(4)
 var baseline_only=t.place("helsinki_senate_square").duplicate(true);baseline_only.id="baseline_test";baseline_only.size_range=[1,1];t.catalog.append(baseline_only)
 check(t.unavailable(baseline_only).is_empty(),"A default-size destination accepts travel from a larger frog")
 t.request("baseline_test");await finish_trip(t)
 check(t.current_id=="baseline_test" and is_equal_approx(p.metrics.factor,1),"A default-only pack validates and receives a 1x frog")
 t.request("helsinki_senate_square");await finish_trip(t)
 t.catalog=t.catalog.filter(func(item):return not str(item.id).ends_with("_test"))
 await check_places_filters(game)
 p.try_resize(4);game.controls.device=42
 var clock_before_life_test: float = game.clock
 game.clock = 260.0
 var held=InputEventJoypadMotion.new();held.device=42;held.axis=JOY_AXIS_TRIGGER_LEFT;held.axis_value=1;Input.parse_input_event(held)
 t.request("home_woodland_pond");await finish_trip(t)
 check(is_equal_approx(p.metrics.factor,1),"Holding LT through travel cannot undo the default-size arrival")
 held.axis_value=0;Input.parse_input_event(held);await wait(.05)
 held.axis_value=1;Input.parse_input_event(held);await wait(.12)
 check(p.metrics.factor>1.04,"Releasing and pressing LT after travel resumes normal growing")
 held.axis_value=0;Input.parse_input_event(held);game.controls._find_device()
 check(t.current_id=="home_woodland_pond" and p.is_on_floor() and game.woodland.trees.size()>=20,"Return home rebuilds the pond, collision and tree semantics")
 check(is_instance_valid(game.woodland.wildlife) and game.woodland.wildlife.swimming_turtle!=null,
  "Returning home restores wildlife with the rebuilt pond")
 var resumed := game.woodland.frog_life as Node3D
 check(is_instance_valid(resumed) and resumed.clutches.size()==6 and resumed.clutches[0].stage==game.woodland.PondFrogLife.Stage.HIND_LEGS,
  "Wood frog clutches resume their expedition age after travelling away and back")
 game.clock = clock_before_life_test
 check(is_instance_valid(game.woodland.vegetation) and game.woodland.vegetation.has_node("LowbushBlueberry"),
  "Returning home restores the native woodland understory")
 check(is_instance_valid(game.woodland.pond_reflection),"Returning home rebuilds the pond reflection")
 check(game.woodland.environment.sky==daylight,"Returning home reuses the baked daylight sky")
 check(game.woodland.travel_bounds.size==Vector2(420,420) and is_instance_valid(game.woodland.lake_material)
  and game.woodland.has_node("GreatOak"),"Returning home restores the large lake and Great Oak")
 check(is_instance_valid(game.woodland.visitors) and game.woodland.visitors.striders.size()==15,
  "Returning home restores the woodland visitors and their sprite animations")
 check(is_instance_valid(game.woodland.land_fauna) and is_instance_valid(game.woodland.small_fauna)
  and game.woodland.land_fauna.snakes.size()==2 and game.woodland.small_fauna.ants.size()==28,
  "Returning home restores the new animals and insects")
 check(game.pond_ambience_active and (game.ambience.stream == null or not game.ambience.stream_paused) and p.species==4 and p.flies_caught==7,"Returning home restores ambience and preserves the chosen frog and score")
 check(t.history.back()=="home_woodland_pond" and t.history.has("helsinki_senate_square"),"Travel history records successful arrivals")
 game.controls.accept_remote({"kind":"travel","place_id":"helsinki_senate_square"});await wait(.1);await finish_trip(t)
 check(t.current_id=="helsinki_senate_square","Named protocol travel reaches the requested place")
 game.controls.accept_remote({"kind":"action","action":"travel_home"});await wait(.1);await finish_trip(t)
 check(t.current_id=="home_woodland_pond","Protocol return-home action works")
 await check_places_search(game)
 await check_places_favorites(game)
 await check_recent_places(game)
 await check_hd_place_status(game)
 check_hd_pack_diagnostics(t)
 await check_hd_trip_failure(game)
 var report={"checks":checks,"failures":failures,"scope":"Windows headless Godot physics and injected input/protocol; physical F710, rendered frame rate, Linux and Pi untested."}
 var file=FileAccess.open(ProjectSettings.globalize_path("res://../state/travel_smoke.json"),FileAccess.WRITE);file.store_string(JSON.stringify(report,"\t")+"\n");file.close()
 print("TRAVEL_SMOKE "+JSON.stringify(report));await game.shutdown(0 if failures.is_empty() else 1)
