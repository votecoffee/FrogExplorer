extends SceneTree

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
 if "echo_valley" in places.destinations:
  places.selected = places.destinations.find("echo_valley")
  await _key(KEY_ENTER)
 if await _arrive("echo_valley"):
  _check(not menu.visible and not places.visible, "Choosing a destination leaves both menus closed")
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
