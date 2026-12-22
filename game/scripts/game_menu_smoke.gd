extends SceneTree

const FieldGuide = preload("res://scripts/woodland_field_guide.gd")

var game: Node3D
var checks := 0
var failures: Array[String] = []

func _initialize() -> void:
 _run.call_deferred()

func _check(passed: bool, description: String) -> void:
 checks += 1
 if not passed:
  failures.append(description)

func _press(event: InputEvent) -> void:
 event.pressed = true
 Input.parse_input_event(event)
 event = event.duplicate()
 event.pressed = false
 Input.parse_input_event(event)
 Input.flush_buffered_events()
 await physics_frame
 await process_frame

func _key(code: Key) -> void:
 var event := InputEventKey.new()
 event.keycode = code
 event.physical_keycode = code
 await _press(event)

func _left_click(point: Vector2, twice := false) -> void:
 var event := InputEventMouseButton.new()
 event.button_index = MOUSE_BUTTON_LEFT
 event.position = point
 event.global_position = point
 event.pressed = true
 event.double_click = twice
 root.push_input(event,true)
 var released := event.duplicate() as InputEventMouseButton
 released.pressed = false
 released.double_click = false
 root.push_input(released,true)
 await physics_frame
 await process_frame

func _pad(device: int, button: JoyButton) -> void:
 var event := InputEventJoypadButton.new()
 event.device = device
 event.button_index = button
 await _press(event)

func _select(action: String) -> bool:
 var button := game.game_menu.rows.get_node_or_null(action) as Button
 _check(button != null and not button.disabled, "Menu can select " + action)
 if button != null and not button.disabled:
  button.pressed.emit()
  await physics_frame
  await process_frame
  return true
 return false

func _has_label(text: String) -> bool:
 for label: Label in game.game_menu.rows.find_children("*", "Label", true, false):
  if label.text == text:
   return true
 return false

func _arrive(place: String) -> bool:
 for i in 900:
  if not game.travel.busy:
   return game.travel.current_id == place
  await physics_frame
 return false

func _species_labels() -> void:
 var world: WoodlandWorld = game.woodland
 var original := world.field_guide
 var guide := FieldGuide.new()
 world.field_guide = guide
 var pilot: FrogPilot = game.pilot
 var camera: ExplorerCamera = game.camera_rig
 var labels := game.hud.species_labels as ExplorerHUD.SpeciesLabels
 var at := world.to_local(pilot.global_position)+Vector3.UP*.38
 var plant := at+Vector3.LEFT*.65
 guide.add_plant(&"WhiteOak",plant,.36,.10)
 var turtle := Node3D.new()
 world.add_child(turtle)
 turtle.position = at+Vector3.RIGHT*.65
 guide.add_animals([{"node":turtle,"name":"Painted turtle","center":.11}])
 camera.initialized = false
 camera._process(.13)
 labels.clear()
 labels.update(.13,pilot,camera,true)
 _check(labels.captions.size()==2, "A plant and an animal each get an outlined caption")
 var first: Dictionary = {}
 for caption in labels.captions:
  first[caption.text] = caption.box.get_center()
 turtle.position.x += .3
 labels.update(.13,pilot,camera,true)
 for caption in labels.captions:
  if caption.text=="Painted turtle":
   _check(first.has(caption.text) and caption.box.get_center().x>first[caption.text].x+2.0,
    "The turtle caption follows the moving animal")
 labels.update(4.8,pilot,camera,true)
 _check(labels.captions.size()==2,"Captions stay visible during the five-second window")
 labels.update(.08,pilot,camera,true)
 _check(labels.captions.is_empty(),"Timed captions expire while the same subjects stay nearby")
 await _key(KEY_F6)
 labels.update(.13,pilot,camera,true)
 _check(labels.captions.size()==2,"F6 reveals the expired captions again")

 var saves_root: String = game.player_saves.root
 var saves_enabled: bool = game.travel.persist_history
 var test_root := "user://species-labels-test-%d" % OS.get_process_id()
 DirAccess.make_dir_recursive_absolute(test_root)
 game.player_saves.root = test_root
 game.travel.persist_history = true
 await _key(KEY_ESCAPE)
 await _select("more")
 await _select("species_labels")
 await _select("species_labels_always")
 _check(game.player_saves.read_settings(game.player_slot).get("species_labels")=="always",
  "Always show is saved for the active player")
 game.game_menu.close()
 labels.update(.13,pilot,camera,true)
 labels.update(6.0,pilot,camera,true)
 _check(labels.captions.size()==2,"Always show keeps nearby captions beyond the timeout")

 await _key(KEY_ESCAPE)
 await _select("more")
 await _select("species_labels")
 await _select("species_labels_off")
 game.game_menu.close()
 game._apply_player_settings()
 labels.update(.13,pilot,camera,true)
 _check(labels.mode=="off" and labels.captions.is_empty(),"Reloading the saved Off option suppresses automatic captions")
 await _key(KEY_F6)
 labels.update(.13,pilot,camera,true)
 _check(labels.captions.size()==2,"F6 also provides a temporary reveal in Off mode")
 labels.update(5.15,pilot,camera,true)
 _check(labels.captions.is_empty(),"The temporary reveal ends without changing Off mode")

 var popup = game.field_guide_popup
 var target := camera.unproject_position(world.to_global(plant+Vector3.UP*.18))
 await _left_click(target)
 _check(not popup.visible,"A single click leaves the guide closed")
 await _left_click(target,true)
 _check(popup.visible and popup.heading.text=="White oak","Double-click opens the specific plant card with captions off")
 popup.close()
 await _left_click(camera.unproject_position(turtle.global_position+Vector3.UP*.11),true)
 _check(popup.visible and popup.heading.text=="Painted turtle","Double-click opens the specific moving animal card")
 popup.close()
 game.travel.persist_history = saves_enabled
 game.player_saves.root = saves_root
 DirAccess.remove_absolute(test_root.path_join(game.PlayerSaves.SETTINGS_FILE))
 DirAccess.remove_absolute(test_root)
 labels.set_mode("timed")
 turtle.free()
 world.field_guide = original

func _speech_recording_preference() -> void:
 var original_root: String = game.player_saves.root
 var original_persistence: bool = game.travel.persist_history
 var test_root := "user://recordings-menu-test-%d" % OS.get_process_id()
 DirAccess.make_dir_recursive_absolute(test_root)
 game.player_saves.root = test_root
 game.travel.persist_history = true
 game._apply_player_settings()
 _check(not game.activities.echo.save_recordings, "Player settings default speech recordings to off")
 await _key(KEY_ESCAPE)
 await _select("more")
 await _select("speech_recordings")
 await _select("speech_recordings_on")
 _check(game.game_menu.screen == "speech_recordings" and game.activities.echo.save_recordings
  and game.player_saves.read_settings(game.player_slot).get("speech_recordings") == true,
  "The general menu opts the active slot into recording storage")
 _check(game.player_saves.create(2, "") == OK and not game.player_saves.read_settings(2).get("speech_recordings", false),
  "A new player slot remains opted out")
 game.activities.echo.save_recordings = false
 game._apply_player_settings()
 _check(game.activities.echo.save_recordings, "Reapplying the active slot's settings restores its recording choice")
 await _select("speech_recordings_off")
 _check(not game.activities.echo.save_recordings and game.player_saves.read_settings(game.player_slot).get("speech_recordings") == false,
  "The menu can disable archiving and remembers the new choice")
 await _key(KEY_ESCAPE)
 _check(game.game_menu.screen == "more", "Back returns from Speech recordings to More actions")
 game.game_menu.close()
 DirAccess.remove_absolute(game.player_saves.folder(2))
 DirAccess.remove_absolute(test_root.path_join(game.PlayerSaves.SLOTS_DIRECTORY))
 DirAccess.remove_absolute(test_root.path_join(game.PlayerSaves.SETTINGS_FILE))
 DirAccess.remove_absolute(test_root)
 game.player_saves.root = original_root
 game.travel.persist_history = original_persistence
 game._apply_player_settings()

func _field_guide() -> void:
 var world: WoodlandWorld = game.woodland
 var original = world.field_guide
 var guide = FieldGuide.new()
 world.field_guide = guide
 var at := world.to_local(game.pilot.global_position)
 var popup = game.field_guide_popup
 var illustrated := FieldGuide.read_catalog(FieldGuide.CATALOG)
 for common: String in illustrated:
  _check(FieldGuide.all_species().has(common), "The catalog uses an in-game species name for " + common)
  for block: Dictionary in illustrated[common].content:
   if block.type=="photo":
    _check(FieldGuide.photo_texture(block.file,false)!=null, "The bundled photo loads for " + common)
 await _key(KEY_O)
 _check(popup.visible and popup.species.size()>70 and popup.nearby_button.disabled
  and popup.species.count("Green frog")==1 and popup.track_button.disabled,
  "With nothing nearby the full catalog opens, deduplicates species and disables tracking unavailable entries")
 await _key(KEY_END)
 _check(popup.heading.text==popup.species.back(), "End browses directly to the final catalog entry")
 await _key(KEY_HOME)
 _check(popup.heading.text==popup.species.front(), "Home returns to the first catalog entry")
 await _key(KEY_ESCAPE)
 guide.add_plant(&"FragrantWaterLily",at,.4,.1)
 guide.add_plant(&"FragrantWaterLily",at+Vector3.RIGHT*.6,.4,.1)
 guide.add_plant(&"WhiteOak",at+Vector3.RIGHT*1.8,.4,.1)
 guide.add_plant(&"WhiteOak",at+Vector3.RIGHT*39.0,.4,.1)
 guide.add_plant(&"RedMaple",at+Vector3.UP*8.0,.4,.1)
 var turtle := Node3D.new()
 world.add_child(turtle)
 turtle.position = at+Vector3.RIGHT
 guide.add_animals([{"node":turtle,"name":"Painted turtle","center":0.0}])
 await _key(KEY_O)
 _check(popup.visible and game.pilot.paused and popup.heading.text=="Fragrant water lily",
  "Observe opens the closest entry")
 _check(popup.species==["Fragrant water lily","Painted turtle","White oak"],
  "Nearby results combine plants and animals, deduplicate, sort by distance and exclude distant elevations")
 _check(popup.subtitle.text=="Plant  ·  Nymphaea odorata"
  and popup.content.find_children("*","TextureRect",true,false).size()>=2,
  "The water lily entry loads its botanical name and multiple photographs")
 await _key(KEY_RIGHT)
 _check(popup.heading.text=="Painted turtle" and popup.subtitle.text=="Animal  ·  Chrysemys picta"
  and popup.content.find_children("*","TextureRect",true,false).size()==1
  and popup.content.find_children("*","LinkButton",true,false).size()>=2,
  "Browsing to the turtle loads its photograph and sources")
 await _key(KEY_DOWN)
 _check(popup.scroll.scroll_vertical>0, "The field card scrolls with the arrow keys")
 await _key(KEY_TAB)
 _check(popup.species.size()>70 and popup.heading.text=="Painted turtle" and not popup.track_button.disabled,
  "Tab opens the full catalog and keeps the selected species")
 await _key(KEY_TAB)
 _check(popup.notes_button.button_pressed and popup.heading.text=="Painted turtle"
  and "Yellow perch" in popup.species and "Pickerelweed" in popup.species and "White oak" in popup.species
  and "American toad" in popup.species and "Purple pitcher plant" in popup.species,
  "The notes list retains the selection and includes habitat, playable frog and reference plant cards")
 await _key(KEY_ENTER)
 _check(not popup.visible and game.hud.tracked_species=="Painted turtle"
  and game.hud.tracking_label.is_visible_in_tree(), "Enter tracks the selected species when the guide closes")
 turtle.position = at+Vector3.RIGHT*12.0
 game.hud.update_tracking(.21,game.pilot,game.camera_rig)
 _check(game.hud.tracking_position==turtle.global_position and "12 m" in game.hud.tracking_label.text,
  "Tracking follows a living animal and updates its distance")
 _check(game.hud.tracking_caption(Vector3.ZERO,Vector3.RIGHT*8.0,Vector3.RIGHT).begins_with("→")
  and game.hud.tracking_caption(Vector3.ZERO,Vector3.RIGHT*8.0,Vector3.LEFT).begins_with("←")
  and "below" in game.hud.tracking_caption(Vector3.ZERO,Vector3.DOWN*8.0,Vector3.RIGHT),
  "The bearing rotates with the camera and handles targets below the frog")
 turtle.hide()
 game.hud.update_tracking(.21,game.pilot,game.camera_rig)
 _check("Looking for Painted turtle" in game.hud.tracking_label.text,
  "A hidden animal drops the bearing until a visible match returns")
 turtle.show()
 await _key(KEY_O)
 _check(popup.heading.text=="Painted turtle" and popup.track_button.text=="Stop tracking"
  and popup.species.size()>70, "Reopening the guide selects the tracked species even outside the nearby list")
 await _key(KEY_ENTER)
 _check(game.hud.tracked_species.is_empty() and not game.hud.tracking_label.visible,
  "Stop tracking clears the directional cue")
 turtle.position = at+Vector3.RIGHT
 await _key(KEY_O)
 await _key(KEY_RIGHT)
 await _key(KEY_RIGHT)
 _check(popup.heading.text=="White oak" and popup.subtitle.text=="Plant  ·  Quercus alba"
  and popup.content.find_children("*","TextureRect",true,false).size()>=4,
  "The white oak card shows its scientific name and photos of its bark, leaves, acorn and seed")
 await _key(KEY_C)
 _check(game.camera_rig.view_mode==0, "Gameplay shortcuts stay suspended while reading")
 await _key(KEY_ESCAPE)
 _check(not popup.visible and not game.pilot.paused, "Escape closes the field card and restores movement")
 _check(game.party.join_local(40), "Assign a controller for the Field Guide check")
 turtle.hide()
 await _pad(40,JOY_BUTTON_START)
 for i in 6:
  await _pad(40,JOY_BUTTON_DPAD_DOWN)
 await _pad(40,JOY_BUTTON_A)
 await physics_frame
 _check(popup.visible and popup.owner_slot==game and popup.species==["Fragrant water lily","White oak"],
  "Start menu opens Field Guide for the controller and ignores invisible animals")
 await _pad(40,JOY_BUTTON_DPAD_RIGHT)
 _check(popup.heading.text=="White oak", "D-pad browses the nearby species")
 await _pad(40,JOY_BUTTON_LEFT_SHOULDER)
 _check(popup.species.size()>70 and popup.heading.text=="White oak", "LB opens the complete catalog")
 await _pad(40,JOY_BUTTON_LEFT_SHOULDER)
 _check(popup.notes_button.button_pressed and "Mallard" in popup.species and "White oak" in popup.species,
  "LB switches from the full catalog to cards with notes")
 await _pad(40,JOY_BUTTON_LEFT_SHOULDER)
 _check(popup.nearby_button.button_pressed and popup.species==["Fragrant water lily","White oak"],
  "LB cycles to the nearby list")
 await _pad(40,JOY_BUTTON_DPAD_RIGHT)
 await _pad(40,JOY_BUTTON_A)
 _check(not popup.visible and not game.pilot.paused and game.hud.tracked_species=="White oak",
  "Controller A starts tracking and resumes play")
 game.hud.update_tracking(.21,game.pilot,game.camera_rig)
 _check(game.hud.tracking_position is Vector3 and game.pilot.global_position.distance_to(game.hud.tracking_position)<2.0,
  "A plant tracker chooses the nearest instance across the map")
 game.hud.track_species("")
 await _key(KEY_O)
 await _pad(40,JOY_BUTTON_B)
 _check(not popup.visible and not game.pilot.paused, "Controller B dismisses the guide")
 game.party._connection(40,false)
 turtle.queue_free()
 world.field_guide = original

func _run() -> void:
 if not "--test-session" in OS.get_cmdline_user_args():
  push_error("Run the menu smoke with --test-session.")
  quit(2)
  return

 game = load("res://main.tscn").instantiate()
 root.add_child(game)
 await process_frame
 var menu = game.game_menu
 _check(not menu.visible and game.hud.find_child("KeyboardLegend", true, false) == null,
  "The keyboard legend is absent during gameplay")
 _check(game.hud.menu_button.is_visible_in_tree() and game.hud.menu_button.text == "Menu  ·  Esc",
  "The solo HUD has a visible Menu button labeled with its shortcut")
 await _species_labels()
 await _speech_recording_preference()
 await _field_guide()
 await _key(KEY_ESCAPE)
 _check(menu.visible and menu.screen == "menu" and game.pilot.paused, "Esc opens the menu and pauses the frog")
 await _key(KEY_DOWN)
 await _key(KEY_ENTER)
 _check(menu.screen == "travel" and _has_label("N  ·  R3") and _has_label("Random destination")
  and _has_label("Return to Woodland Pond"), "Travel can be opened with arrows and Enter and teaches the existing shortcuts")
 await _key(KEY_ENTER)
 _check(not menu.visible and game.travel_menu.visible, "Selecting Browse places opens the existing Places list")
 _check(game.travel_menu.browse_filter == ExplorerTravelMenu.BrowseFilter.ALL, "Browse places opens the All filter")
 await _key(KEY_SLASH)
 await _key(KEY_ESCAPE)
 _check(game.travel_menu.visible and not game.travel_menu.search.has_focus(), "Esc leaves the search before leaving Places")
 await _key(KEY_ESCAPE)
 _check(menu.visible and menu.screen == "travel" and menu.rows.get_node("travel_menu").has_focus() and game.pilot.paused,
  "Esc returns to the same Travel row while keeping gameplay paused")
 await _select("travel_favorites")
 _check(game.travel_menu.visible and game.travel_menu.browse_filter == ExplorerTravelMenu.BrowseFilter.FAVORITES
  and "Star a place" in game.travel_menu.details.text, "Empty Favorites opens directly with guidance")
 await _key(KEY_ESCAPE)
 _check(game.travel.toggle_favorite("echo_valley"), "The active player can star Echo Valley")
 await _select("travel_favorites")
 _check(game.travel_menu.destinations.filter(func(id: String) -> bool: return not id.begins_with("@")) == ["echo_valley"],
  "Favorites shows the active profile's starred destinations")
 game.travel_menu.back_button.pressed.emit()
 _check(menu.screen == "travel" and menu.rows.get_node("travel_favorites").has_focus(), "The visible Back button restores Favorites focus")
 game.travel.history.assign(["lily_code_garden", "echo_valley", "lily_code_garden"])
 await _select("travel_recent")
 _check(game.travel_menu.browse_filter == ExplorerTravelMenu.BrowseFilter.RECENT
  and game.travel_menu.destinations.filter(func(id: String) -> bool: return not id.begins_with("@")) == ["lily_code_garden", "echo_valley"],
  "Recent destinations opens with the latest visit first and no duplicates")
 await _key(KEY_ESCAPE)
 await _key(KEY_ESCAPE)
 await _key(KEY_ESCAPE)
 await _key(KEY_N)
 _check(game.travel_menu.visible and game.travel_menu.back_button.text == "Close", "The N shortcut opens Places independently")
 await _key(KEY_ESCAPE)
 _check(not game.travel_menu.visible and not menu.visible and not game.pilot.paused, "Closing Places opened directly resumes play")
 game.hud.menu_button.pressed.emit()
 await _select("players")
 _check(game.player_menu.visible and not menu.visible, "The game menu opens the existing player picker")
 await _key(KEY_ESCAPE)
 _check(not game.player_menu.visible and not game.pilot.paused, "Closing the picker restores movement")

 await _key(KEY_F1)
 await process_frame
 _check(menu.visible and menu.screen == "controls" and menu.scroll.get_v_scroll_bar().visible,
  "F1 opens a scrollable guide directly")
 _check(_has_label("WASD / Arrows") and _has_label("Left stick / D-pad"), "The guide lists both keyboard and gamepad bindings")
 _check(_has_label("Field Guide") and _has_label("Start → Field Guide"), "Controls shows how to open the field guide")
 await _key(KEY_PAGEDOWN)
 _check(menu.scroll.scroll_vertical > 0, "Page Down scrolls the guide")
 await _key(KEY_HOME)
 _check(menu.scroll.scroll_vertical == 0, "Home scrolls back to the top")
 await _key(KEY_C)
 _check(game.camera_rig.view_mode == 0, "Gameplay shortcuts are suspended while the guide is open")
 await _key(KEY_ESCAPE)
 _check(not menu.visible and not game.pilot.paused, "Esc closes a directly opened guide")

 game.hud.set_world_practice_controls("forge")
 await _key(KEY_ESCAPE)
 await _select("controls")
 _check(menu.screen == "controls" and _has_label("Word Forge") and _has_label("Undo tile"),
  "Controls shows Echo Valley's activity-specific bindings")
 await _key(KEY_ESCAPE)
 _check(menu.visible and menu.screen == "menu" and game.pilot.paused, "Closing Controls from the menu returns to the menu")
 await _select("next_camera")
 _check(not menu.visible and game.camera_rig.view_mode == 1, "A menu action follows the ordinary camera command")
 game.hud.set_world_practice_controls("")

 await _key(KEY_ESCAPE)
 await _select("travel")
 await _select("travel_activities")
 var places = game.travel_menu
 _check(places.visible and places.browse_filter == ExplorerTravelMenu.BrowseFilter.ACTIVITIES
  and "echo_valley" in places.destinations and "lily_code_garden" in places.destinations
  and not "home_woodland_pond" in places.destinations, "Activities opens the existing list filtered to games")
 game.hud.track_species("Fragrant water lily")
 if "echo_valley" in places.destinations:
  places.selected = places.destinations.find("echo_valley")
  await _key(KEY_ENTER)
 if await _arrive("echo_valley"):
  _check(not menu.visible and not places.visible, "Choosing a destination leaves both menus closed")
  _check(game.hud.tracked_species.is_empty(), "Travelling clears the previous map's tracking target")
  await _key(KEY_O)
  _check(game.field_guide_popup.visible and game.field_guide_popup.species.size()>70
   and game.field_guide_popup.track_button.disabled, "Other maps permit catalog browsing without a false bearing")
  await _key(KEY_ESCAPE)
  await _key(KEY_ESCAPE)
  await _select("travel")
  await _select("travel_home")
  _check(await _arrive("home_woodland_pond"), "The Travel menu can take the player to Woodland Pond")
 else:
  _check(false, "Echo Valley is available for the return-to-pond check")

 _check(game.party.join_local(40), "Assign a controller to Player 1")
 await _pad(40, JOY_BUTTON_START)
 await _pad(40, JOY_BUTTON_DPAD_DOWN)
 await _pad(40, JOY_BUTTON_A)
 await _pad(40, JOY_BUTTON_DPAD_DOWN)
 await _pad(40, JOY_BUTTON_A)
 _check(places.visible and places.browse_filter == ExplorerTravelMenu.BrowseFilter.FAVORITES,
  "Player 1 can open Favorites with D-pad and A")
 await _pad(40, JOY_BUTTON_B)
 _check(menu.visible and menu.screen == "travel" and menu.rows.get_node("travel_favorites").has_focus(),
  "Controller B returns from Places to the matching action")
 await _pad(40, JOY_BUTTON_START)
 _check(game.party.join_local(41), "Start a local second player")
 var other: Node3D = game.party.local_records()[1].slot
 other.hud.track_species("Fragrant water lily")
 await process_frame
 await process_frame
 _check(not game.party.panels[0].tracking.visible and game.party.panels[1].tracking.visible
  and "Fragrant water lily" in game.party.panels[1].tracking.text,
  "Split-screen shows the tracker only in the pane belonging to the player tracking a species")
 _check(not game.hud.menu_button.is_visible_in_tree() and game.party.split_menu_button.is_visible_in_tree(),
  "Split-screen has its own visible Menu button")
 game.party.split_menu_button.pressed.emit()
 _check(menu.visible and menu.owner_slot == game, "The split-screen Menu button opens the primary player's menu")
 await _key(KEY_ESCAPE)
 await _pad(41, JOY_BUTTON_START)
 _check(menu.visible and menu.owner_slot == other and other.pilot.paused and not game.pilot.paused,
  "Start pauses the controller's own frog in split screen")
 await _pad(41, JOY_BUTTON_DPAD_DOWN)
 await _pad(41, JOY_BUTTON_A)
 var browse := menu.rows.get_node_or_null("travel_menu") as Button
 _check(menu.screen == "travel" and browse != null and browse.disabled, "D-pad and A navigate but travel stays with Player 1")
 await _pad(41, JOY_BUTTON_B)
 _check(menu.visible and menu.screen == "menu", "Gamepad B returns from Travel")
 game.party._connection(41, false)
 await process_frame
 await process_frame
 _check(not menu.visible, "Disconnecting the menu's controller closes its overlay")
 _check(game.hud.menu_button.is_visible_in_tree() and not game.party.split_menu_button.is_visible_in_tree(),
  "Returning to solo play shows the solo Menu button again")
 await _pad(40, JOY_BUTTON_START)
 _check(menu.visible, "Player 1 can open the menu after Player 2 leaves")
 await _pad(40, JOY_BUTTON_START)
 _check(not menu.visible and not game.pilot.paused, "Start resumes the owner")
 print("GAME_MENU_SMOKE " + JSON.stringify({"checks":checks, "failures":failures}))
 await game.shutdown(0 if failures.is_empty() else 1)
