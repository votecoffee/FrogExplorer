class_name ExplorerTravelMenu
extends CanvasLayer

signal return_to_travel(action: String)

var game:Node3D
var panel:PanelContainer
var rows:VBoxContainer
var scroll:ScrollContainer
var search:LineEdit
var details:Label
var buttons:Array[Button]=[]
var filter_buttons:Array[Button]=[]
var destinations:Array[String]=[]
var unavailable_places:Dictionary={}
var selected=0
var was_paused=false
var return_action := ""
var back_button:Button
enum BrowseFilter {ALL, CITIES, LANDMARKS, ACTIVITIES, LARGE, DETAIL, RECENT, FAVORITES}
var browse_filter=BrowseFilter.ALL
const FILTER_LABELS=["All","Cities","Landmarks","Activities","Large maps","High detail","Recent","Favorites"]
const CATEGORIES=["any","city","history","nature"]
const HD_SETUP_GUIDE="https://github.com/votecoffee/FrogExplorer/blob/main/docs/CITY_PACKS.md"
const SMALLER_MAPS={"helsinki_city_center":"helsinki_senate_square"}
const SMALLER_MAP_ACTION="@smaller/"
const COVERAGE_ACTION="@coverage"
const PLAYERS_ACTION="@players"
const BADGE_ICONS={
 "large":preload("res://ui/icons/place_large.svg"),
 "detail":preload("res://ui/icons/place_detail.svg"),
 "large_detail":preload("res://ui/icons/place_large_detail.svg")
}

func _ready():
 visible=false;layer=5
 var backdrop:=ColorRect.new()
 backdrop.color=Color("#071513ba")
 add_child(backdrop)
 backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 panel=game.hud.panel();panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 panel.position=Vector2(-350,-330);panel.custom_minimum_size=Vector2(700,660);add_child(panel)
 var box=VBoxContainer.new();box.add_theme_constant_override("separation",10);panel.add_child(box)
 var header:=HBoxContainer.new();box.add_child(header)
 var heading:Label=game.hud.label("Places",25,Color(.93,.92,.66))
 heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL;header.add_child(heading)
 back_button=Button.new();back_button.focus_mode=Control.FOCUS_NONE;header.add_child(back_button)
 back_button.pressed.connect(dismiss)
 box.add_child(game.hud.label("Left / right filters · up / down selects · A / Enter goes",16))
 var filters=GridContainer.new();filters.name="PlaceFilters";filters.columns=4;box.add_child(filters)
 for index in FILTER_LABELS.size():
  var button=Button.new();button.text=FILTER_LABELS[index];button.toggle_mode=true
  button.focus_mode=Control.FOCUS_NONE;button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  button.add_theme_font_size_override("font_size",16)
  button.pressed.connect(_set_filter.bind(index));filters.add_child(button);filter_buttons.append(button)
 filter_buttons[browse_filter].set_pressed_no_signal(true)
 search=LineEdit.new();search.name="PlaceSearch";search.placeholder_text="Search places ( / )"
 search.clear_button_enabled=true;search.keep_editing_on_text_submit=true
 search.add_theme_font_size_override("font_size",16);box.add_child(search)
 search.text_changed.connect(func(_text):_refresh_places())
 search.text_submitted.connect(func(_text):_activate())
 game.controls.keyboard_text_entry=search
 var legend=HBoxContainer.new();legend.name="MapBadgeLegend";legend.add_theme_constant_override("separation",10);box.add_child(legend)
 for kind in ["large","detail"]:
  var icon=TextureRect.new();icon.texture=BADGE_ICONS[kind];icon.stretch_mode=TextureRect.STRETCH_KEEP_CENTERED;legend.add_child(icon)
  legend.add_child(game.hud.label("Large area (1 km²+)" if kind=="large" else "High-detail photomesh",14))
 scroll=ScrollContainer.new();scroll.custom_minimum_size=Vector2(650,250);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;box.add_child(scroll)
 rows=VBoxContainer.new();rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL;rows.add_theme_constant_override("separation",8);scroll.add_child(rows)
 details=game.hud.label("",16);details.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;details.custom_minimum_size=Vector2(650,90);box.add_child(details)
 box.add_child(game.hud.label("Y / F stars a place · B / Esc goes back · H home · Back / T random",15))
 game.travel.changed.connect(_on_travel_changed)

func open(initial_filter: int = -1, opened_from: String = ""):
 if visible:return
 return_action=opened_from
 back_button.text="Back to Travel" if not return_action.is_empty() else "Close"
 if initial_filter>=0:_select_filter(initial_filter)
 search.text=""
 was_paused=game.pilot.paused;game.pilot.paused=true;visible=true
 _populate(_latest_failed_hd_place() if initial_filter<0 else "")

func close():
 if not visible:return
 search.release_focus()
 visible=false;game.pilot.paused=was_paused
 return_action=""

func dismiss():
 var action:=return_action
 close()
 if not action.is_empty():return_to_travel.emit(action)

func _set_filter(index:int):
 _select_filter(index)
 _refresh_places()

func _select_filter(index:int):
 browse_filter=index
 for i in filter_buttons.size():filter_buttons[i].set_pressed_no_signal(i==browse_filter)

func _refresh_places():
 var keep=destinations[selected] if not destinations.is_empty() else ""
 _populate("" if keep.begins_with("@") else keep)

func _on_travel_changed():
 if visible and not game.travel.busy:_refresh_places()

func _latest_failed_hd_place()->String:
 if game.travel.status!="failed":return ""
 var id:String=game.travel.attempted_id
 return id if game.travel.place(id).get("distribution","")=="optional_download" else ""

func _matches_filter(item:Dictionary)->bool:
 var category=str(item.get("category",""))
 match browse_filter:
  BrowseFilter.CITIES:return category=="city"
  BrowseFilter.LANDMARKS:return category in ["history","nature"]
  BrowseFilter.ACTIVITIES:return category=="activity"
  BrowseFilter.LARGE:return _badge_kind(item) in ["large","large_detail"]
  BrowseFilter.DETAIL:return _badge_kind(item) in ["detail","large_detail"]
  BrowseFilter.FAVORITES:return str(item.id) in game.travel.favorites
 return true

func _populate(keep:String=""):
 for row in rows.get_children():rows.remove_child(row);row.queue_free()
 buttons.clear();destinations.clear();unavailable_places.clear()
 var terms=Array(search.text.to_lower().split(" ",false))
 var places:Array[Dictionary]=game.travel.recent_places() if browse_filter==BrowseFilter.RECENT else game.travel.catalog
 var show_setup:bool=browse_filter==BrowseFilter.DETAIL
 destinations.append(PLAYERS_ACTION)
 _button("Players & saves · "+game.player_saves.title(game.player_slot))
 for item in places:
  if not _matches_filter(item):continue
  var searchable=("%s %s"%[item.name,str(item.id).replace("_"," ")]).to_lower()
  if not terms.all(func(word):return searchable.contains(word)):continue
  var id=str(item.id)
  var failed:bool=not game.travel.hd_trip_error(id).is_empty()
  var suffix="  · you are here" if id==game.travel.current_id else ""
  if failed:suffix="  · last trip failed"
  var reason:String=game.travel.unavailable(item)
  if not reason.is_empty():
   unavailable_places[id]=reason
   suffix="  · unavailable"
  if item.get("distribution","")=="optional_download":show_setup=true
  destinations.append(id);_button(str(item.name)+suffix,item)
  if (failed or unavailable_places.has(id)) and SMALLER_MAPS.has(id):
   var alternate:Dictionary=game.travel.place(SMALLER_MAPS[id])
   if game.travel.unavailable(alternate).is_empty() and alternate.id!=game.travel.current_id:
    destinations.append(SMALLER_MAP_ACTION+str(alternate.id))
    _button("Visit smaller map · "+str(alternate.name))
 if destinations.size()==1 and (browse_filter!=BrowseFilter.ALL or not terms.is_empty()):
  destinations.append("@show_all");_button("Show all places")
 if show_setup:
  destinations.append("@hd_setup");_button("HD map setup guide (opens browser)")
 destinations.append("@random");_button("Take me somewhere new")
 destinations.append("@category");_button("Random travel category: "+game.travel.category.capitalize())
 destinations.append("@close");_button("Back to Travel" if not return_action.is_empty() else "Keep exploring")
 if game.hud.supports_coverage(game.woodland):
  destinations.append(COVERAGE_ACTION)
  _button("Hide coverage map" if game.hud.coverage_enabled else "Show coverage map")
 var kept:=destinations.find(keep)
 selected=kept if kept>=0 else 1
 _highlight()

func _coverage(item:Dictionary)->Vector2:
 var bounds=item.get("bounds",[])
 if bounds.size()!=4:return Vector2.ZERO
 return Vector2(maxf(0,float(bounds[2])-float(bounds[0])),maxf(0,float(bounds[3])-float(bounds[1])))

func _badge_kind(item:Dictionary)->String:
 var extent=_coverage(item)
 var large=extent.x*extent.y>=1000000
 var detail=item.get("detail_tier","")=="high"
 return "large_detail" if large and detail else "large" if large else "detail" if detail else ""

func _distance(meters:float)->String:
 return "%.2f km"%(meters/1000) if meters>=1000 else "%.0f m"%meters

func _place_details(item:Dictionary)->String:
 var extent=_coverage(item);var summary=""
 if item.get("provider","")=="activity":summary="Select from Places · Single player"
 if extent.x>0 and extent.y>0:summary="Mapped extent: %s × %s"%[_distance(extent.x),_distance(extent.y)]
 var kind=_badge_kind(item)
 if kind in ["large","large_detail"]:summary+=" · Large area"
 if kind in ["detail","large_detail"]:summary+=" · High-detail photomesh"
 return (summary+"\n" if not summary.is_empty() else "")+str(item.get("description",""))

func _button(text:String,item:Dictionary={}):
 var row=HBoxContainer.new();rows.add_child(row)
 var index=buttons.size();var button=Button.new();button.text=text;button.alignment=HORIZONTAL_ALIGNMENT_LEFT
 var id=str(item.get("id",""))
 var kind=_badge_kind(item)
 if not kind.is_empty():button.icon=BADGE_ICONS[kind];button.add_theme_constant_override("h_separation",10)
 button.tooltip_text=unavailable_places.get(id,_place_details(item).get_slice("\n",0))
 button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;button.custom_minimum_size.y=39
 button.add_theme_font_size_override("font_size",18);button.focus_mode=Control.FOCUS_NONE
 button.disabled=unavailable_places.has(id)
 if button.disabled:
  button.gui_input.connect(_inspect_unavailable.bind(index))
 else:
  button.pressed.connect(_click.bind(index))
 row.add_child(button);buttons.append(button)
 if item.is_empty():return
 var favored=id in game.travel.favorites
 if button.disabled and not favored:return
 var star=Button.new();star.name="Favorite";star.text="★" if favored else "☆"
 star.tooltip_text="Remove from Favorites" if favored else "Add to Favorites"
 star.custom_minimum_size.x=44;star.add_theme_font_size_override("font_size",23);star.focus_mode=Control.FOCUS_NONE
 star.pressed.connect(_toggle_favorite.bind(id));row.add_child(star)

func _toggle_favorite(id:String):
 if id.begins_with("@") or (unavailable_places.has(id) and id not in game.travel.favorites):return
 if not game.travel.toggle_favorite(id):
  details.text="Could not save Favorites."
  return
 _populate(id)

func _click(index:int):selected=index;_activate()

func _inspect_unavailable(event:InputEvent,index:int):
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
  selected=index
  _highlight()

func _highlight():
 for i in range(buttons.size()):
  var button:=buttons[i]
  if button.disabled:
   if selected==i:button.add_theme_stylebox_override("disabled",button.get_theme_stylebox("hover"))
   else:button.remove_theme_stylebox_override("disabled")
  else:
   button.modulate=Color(1,1,.60) if selected==i else Color(.78,.87,.81)
 _scroll_to_selection.call_deferred()
 var id=destinations[selected]
 var trip_error:String=game.travel.hd_trip_error(id)
 if unavailable_places.has(id):
  var item:Dictionary=game.travel.place(id)
  details.text=str(unavailable_places[id])
  if item.get("distribution","")=="optional_download" and item.get("status","")=="ready":
   details.text+="\nPrepare and register %s in the Windows source installation, then restart FrogExplorer. See HD map setup guide."%id
 elif not trip_error.is_empty():
  details.text="Last trip failed. "+trip_error+"\nSee the HD map setup guide under High detail. Select the map again to retry."
 elif id.begins_with(SMALLER_MAP_ACTION):
  details.text=_place_details(game.travel.place(id.trim_prefix(SMALLER_MAP_ACTION)))
 elif not id.begins_with("@"):details.text=_place_details(game.travel.place(id))
 elif id=="@hd_setup":details.text="Open the setup guide for the optional Helsinki, Lyon, and Strasbourg maps."
 elif id=="@show_all":
  details.text="No places match."
  if search.text.strip_edges().is_empty():
   if browse_filter==BrowseFilter.FAVORITES:details.text="Star a place in All to add it here."
   if browse_filter==BrowseFilter.RECENT:details.text="No recent destinations are available. Visit a place to add it here."
 elif id=="@category":details.text="Choose the kind of place for random travel. Only installed, checked packs are eligible. The 120-place research list is not playable yet."
 elif id=="@random":
  var count:int=game.travel.random_candidates().size()
  var category:String=game.travel.category
  details.text="%d available for random travel in %s. Recently visited destinations are picked less often."%[count,"all categories" if category=="any" else category]
 elif id==COVERAGE_ACTION:details.text="Toggle the current map's coverage overlay and resume play."
 elif id==PLAYERS_ACTION:details.text="Choose who’s playing or add a new save slot."
 elif id=="@close" and not return_action.is_empty():details.text="Return to the Travel menu."
 else:details.text="Return to your frog without changing location."

func _scroll_to_selection():
 if visible:scroll.ensure_control_visible(buttons[selected])

func _activate():
 var id=destinations[selected]
 if id==PLAYERS_ACTION:
  game.open_player_menu()
  return
 if unavailable_places.has(id):
  _highlight();return
 if id=="@hd_setup":
  if OS.shell_open(HD_SETUP_GUIDE)!=OK:details.text="Open docs/CITY_PACKS.md from the FrogExplorer repository."
  return
 if id=="@show_all":
  search.text="";_set_filter(BrowseFilter.ALL);return
 if id=="@category":
  game.travel.category=CATEGORIES[(CATEGORIES.find(game.travel.category)+1)%CATEGORIES.size()];_populate(id);return
 if id=="@close":dismiss();return
 close()
 if id=="@random":game.travel.random_trip()
 elif id==COVERAGE_ACTION:
  if game.hud.supports_coverage(game.woodland):game.hud.coverage_enabled=not game.hud.coverage_enabled
 else:game.travel.request(id.trim_prefix(SMALLER_MAP_ACTION))

func handle_action(action:String)->bool:
 match action:
  "help","travel_menu","silly":dismiss()
  "players":game.open_player_menu()
  "jump","croak":_activate()
  "catch_fly":_toggle_favorite(destinations[selected])
  "travel_random":close();game.travel.random_trip()
  "travel_home":close();game.travel.cancel();game.travel.request("home_woodland_pond")
  "travel_cancel":game.travel.cancel();close()
 return true

func _input(event:InputEvent):
 if not visible:return
 if (event is InputEventJoypadButton or event is InputEventJoypadMotion) and event.device!=game.controls.device:return
 var editing=event is InputEventKey and search.has_focus()
 if event is InputEventKey and event.pressed and not event.echo:
  if editing and event.physical_keycode==KEY_ESCAPE and not search.has_ime_text():
   get_viewport().set_input_as_handled();search.release_focus();return
  if not editing and event.keycode==KEY_SLASH:
   get_viewport().set_input_as_handled();search.edit();search.caret_column=search.text.length();return
 if not editing and not event is InputEventJoypadMotion and event.is_action_pressed("ui_left"):
  _set_filter(posmod(browse_filter-1,FILTER_LABELS.size()));get_viewport().set_input_as_handled()
 elif not editing and not event is InputEventJoypadMotion and event.is_action_pressed("ui_right"):
  _set_filter(posmod(browse_filter+1,FILTER_LABELS.size()));get_viewport().set_input_as_handled()
 elif event.is_action_pressed("ui_down"):
  selected=posmod(selected+1,buttons.size());_highlight();get_viewport().set_input_as_handled()
 elif event.is_action_pressed("ui_up"):
  selected=posmod(selected-1,buttons.size());_highlight();get_viewport().set_input_as_handled()
 elif not editing and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ENTER,KEY_KP_ENTER]:
  _activate();get_viewport().set_input_as_handled()
