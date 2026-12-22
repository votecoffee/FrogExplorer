extends Control

signal dismissed
signal beacon_changed(color: Color)
signal world_practice_requested(kind: String, lesson_index: int)
signal practice_completed

const Curriculum = preload("res://scripts/activities/echo_valley_lessons.gd")
const Voice = preload("res://scripts/activities/echo_valley_voice.gd")
const Journal = preload("res://scripts/activities/echo_valley_progress.gd")
const WordCheck = Journal.WordCheck
const CourseView = preload("res://scripts/activities/echo_valley_course_view.gd")
const Microphone = preload("res://scripts/activities/echo_valley_microphone.gd")
const Recordings = preload("res://scripts/activities/echo_valley_recordings.gd")
const VoiceBaseline = preload("res://scripts/activities/echo_valley_voice_baseline.gd")
const BaselineReview = preload("res://scripts/activities/echo_valley_baseline_review.gd")
const Pronunciation = preload("res://scripts/activities/echo_valley_pronunciation.gd")
const DictationInput = preload("res://scripts/activities/echo_valley_dictation_input.gd")
const Bee = preload("res://scripts/activities/echo_valley_spelling_bee.gd")
const PracticeExport = preload("res://scripts/activities/echo_valley_export.gd")
const TAKE_COMPARISON_TEXT := {
 Pronunciation.TakeComparison.UNAVAILABLE: "The model could not compare the two takes.",
 Pronunciation.TakeComparison.BOTH_EXAMPLE: "The model heard the example sounds in both takes.",
 Pronunciation.TakeComparison.EARLIER_EXAMPLE: "The model heard the example sounds in the earlier take.",
 Pronunciation.TakeComparison.LATEST_EXAMPLE: "The model heard the example sounds in the latest take.",
 Pronunciation.TakeComparison.SAME_SOUNDS: "The model heard the same sounds in both takes.",
 Pronunciation.TakeComparison.DIFFERENT_SOUNDS: "The model heard different sounds across the two takes.",
}
const MAX_SOUND_BOXES := 8
const HISTORY_PAGE_SIZE := 5
const TITLES := {
 "lesson":"Learning Center", "placement":"Listening Check", "sound_check":"Sound Counting Check",
 "spelling_check":"Spelling Check", "review":"Review", "schedule":"Review Schedule",
 "plan":"Practice Plan", "study":"Word Study Focus", "study_setup":"Choose focus areas",
 "word_check":"Word Study Check", "word_check_results":"Word Study Check Results",
 "crossing":"Lily Pad Crossing", "forge":"Word Forge", "segment":"Sound Boxes",
 "dictation":"Word Dictation", "longer_dictation":"Word Dictation", "word_workshop":"Word Workshop",
 "word_choices":"Word Choices",
 "decode":"Decode Trail", "syllables":"Decode Trail", "speech":"Speech Laboratory",
 "story":"Story Trail", "story_review":"Field Report Review", "speak":"Sound Practice", "sort":"Vowel Team Sort", "pairs":"Sound Pairs",
 "arcade":"Practice Arcade", "voice_baseline":"Voice Baseline", "spelling_bee":"Spelling Bee",
 "shop":"Reward Shop", "crystals":"Crystal Garden", "journal":"Progress",
 "history":"Recent Practice", "export":"Export Progress", "goal":"Practice Goal"
}
const MINT := Color("#a8e1c0")
const GOLD := Color("#f1c682")
const ARCADE_GAMES := {
 "crossing":"Lily Pad Crossing", "forge":"Word Forge", "segment":"Sound Boxes",
 "pairs":"Sound Pairs", "dictation":"Word Dictation", "sort":"Vowel Team Sort",
 "decode":"Decode Trail", "story":"Story Trail", "word_workshop":"Word Workshop",
 "word_choices":"Word Choices", "speech":"Echo Chamber"
}
const STUDY_LABELS := {
 "syllables":"Read longer words", "dictation":"Spell from audio", "decode":"Decode made-up words"
}

var curriculum := Curriculum.new()
var journal := Journal.new()
var course_view := CourseView.new()
var spelling_bee := Bee.new()
var microphone: Node
var save_recordings := false
var recording_slot := 1
var recording_notice: Label
var voice_baseline := VoiceBaseline.new()
var baseline_review := BaselineReview.new()
var baseline_next: Button
var baseline_skip: Button
var sentence_prompt_pending := false
var sentence_prompt_token := 0
var audio_reference: Voice
var body: VBoxContainer
var balance: Label
var section_title: Label
var voice_speed_button: Button
var back_button: Button
var footer: Label
var feedback: Label
var listen: Button
var speech_meter: ProgressBar
var speech_level: Label
var hear_both: Button
var hear_both_takes: Button
var paired_button: Button
var paired_caption := ""
var paired_next_caption := ""
var queued_reference: Variant = null
var pronunciation := Pronunciation.new()
var analysis_button: Button
var use_openpronounce: Button
var retry_openpronounce: Button
var openpronounce_retry := OpenPronounceRetry.NONE
var openpronounce_index := -1
var check_pasketti: Button
var pasketti_available := false
var pasketti_check_source: Dictionary = {}
var checking_with_pasketti := false
var record_and_analyze: Button
var analysis_practice: Button
var analyze_after_capture := false
var speech_return := Callable()
var speech_reading_task: Dictionary = {}
var speech_reading_mode := ""
var speech_review_part := -1
var listening_pair_button: Button
var listening_card: VBoxContainer
var listening_choices: HBoxContainer
var listening_play: Button
var listening_feedback: Label
var listening_words := PackedStringArray()
var listening_order: Array[String] = []
var listening_target := ""
var take_analysis_button: Button
var analysis_engines: OptionButton
var speech_backend := ""
var analysis_summary: Label
var analysis_target := ""
var analysis_preview: Dictionary = {}
var speech_report: Dictionary = {}
var take_analysis_backend := ""
var earlier_take_result := ""
var mode := ""
var selected := 0
var from_study_focus := false
var from_arcade := false
var entrance_station := ""
var at_entrance_home := false
var sort_lesson := -1
var sort_sentence: Label
var pair_practice_position := ""
var pair_review_indices: Array[int] = []
var pairs_to_review: Array[int] = []
var dictation_to_retry: Array[Dictionary] = []
var is_dictation_retry := false
var round_questions: Array[Dictionary] = []
var cursor := 0
var correct := 0
var independent := 0
var placement_rows: Dictionary = {}
var sound_check_rows: Array[Dictionary] = []
var spelling_check_rows: Array[Dictionary] = []
var assisted := false
var revealed := false
var selected_tiles: Array[int] = []
var tile_bar: HBoxContainer
var built_word: Label
var check_word: Button
var undo_tile: Button
var sound_boxes: HBoxContainer
var sound_count := 0
var sound_count_label: Label
var sound_prompt: Label
var question_controls: HBoxContainer
var add_sound: Button
var undo_sound: Button
var check_sounds: Button
var dictation_input: DictationInput
var reveal_spelling: Button
enum DecodeDisplay { WORD, PARTS, REFERENCE }
enum OpenPronounceRetry { NONE, TAKE, PAIR }
var decode_compared := 0
var story_audio_used := false
var report_review_steps: Array[String] = []
var story_lines: Array[Label] = []

func _ready() -> void:
 course_view.panel = self
 baseline_review.panel = self
 tree_exiting.connect(baseline_review.cancel_training)
 spelling_bee.panel = self
 set_anchors_and_offsets_preset(PRESET_FULL_RECT)
 theme = Theme.new()
 theme.default_font_size = 19
 theme.set_stylebox("normal", "Button", _surface("#203d3c", "#45625b"))
 theme.set_stylebox("hover", "Button", _surface("#30564b", "#87c4a3"))
 theme.set_stylebox("pressed", "Button", _surface("#326650", "#a8e1c0"))
 theme.set_stylebox("disabled", "Button", _surface("#182b2d", "#2d4342"))
 var focus := _surface("#00000000", "#f1c682", 2)
 focus.draw_center = false
 theme.set_stylebox("focus", "Button", focus)
 var dim := ColorRect.new()
 dim.color = Color("#09171cc9")
 add_child(dim)
 dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
 var panel := PanelContainer.new()
 panel.add_theme_stylebox_override("panel", _surface("#112624", "#678c7b", 2, 24))
 add_child(panel)
 panel.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
 panel.offset_left = 202
 panel.offset_right = -202
 panel.offset_top = 54
 panel.offset_bottom = -56
 var layout := VBoxContainer.new()
 layout.add_theme_constant_override("separation", 12)
 panel.add_child(layout)
 var top := _row(layout)
 var heading := VBoxContainer.new()
 heading.size_flags_horizontal = SIZE_EXPAND_FILL
 top.add_child(heading)
 _label(heading, "Echo Valley", 34, GOLD)
 section_title = _label(heading, "", 18, MINT)
 balance = _label(top, "", 19, GOLD)
 balance.autowrap_mode = TextServer.AUTOWRAP_OFF
 balance.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 voice_speed_button = _button(top, "Voice · Standard", _toggle_voice_speed)
 voice_speed_button.tooltip_text = "Change the speed of the English system voice."
 back_button = _button(top, "Close", _back)
 layout.add_child(HSeparator.new())
 var scroll := ScrollContainer.new()
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 scroll.follow_focus = true
 scroll.size_flags_vertical = SIZE_EXPAND_FILL
 layout.add_child(scroll)
 body = VBoxContainer.new()
 body.size_flags_horizontal = SIZE_EXPAND_FILL
 body.add_theme_constant_override("separation", 12)
 scroll.add_child(body)
 layout.add_child(HSeparator.new())
 footer = _label(layout, "Arrows or D-pad to move · Enter or A to select · Esc or B to go back", 15, MINT)
 audio_reference = Voice.new()
 add_child(audio_reference)
 audio_reference.finished.connect(_advance_paired_playback)
 audio_reference.reference_ended.connect(_sentence_prompt_ended)
 microphone = Microphone.new()
 add_child(microphone)
 microphone.level_changed.connect(_show_input_level)
 microphone.take_finished.connect(_speech_recording_finished)
 add_child(pronunciation)
 pronunciation.completed.connect(_analysis_finished)
 pronunciation.partial_result.connect(_analysis_partial)
 pronunciation.progress_changed.connect(_analysis_progress)
 hide()

func _surface(fill: String, edge: String, width := 1, padding := 12) -> StyleBoxFlat:
 var style := StyleBoxFlat.new()
 style.bg_color = Color(fill)
 style.border_color = Color(edge)
 style.set_border_width_all(width)
 style.set_corner_radius_all(9)
 style.content_margin_top = padding
 style.content_margin_bottom = padding
 style.content_margin_left = padding
 style.content_margin_right = padding
 return style

func _label(parent: Control, value: String, size := 19, color := Color("#e3ece7")) -> Label:
 var label := Label.new()
 label.text = value
 label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 label.add_theme_font_size_override("font_size", size)
 label.add_theme_color_override("font_color", color)
 parent.add_child(label)
 return label

func _button(parent: Control, value: String, action: Callable) -> Button:
 var button := Button.new()
 button.text = value
 button.custom_minimum_size.y = 43
 button.pressed.connect(action)
 parent.add_child(button)
 return button

func _row(parent: Control) -> HBoxContainer:
 var row := HBoxContainer.new()
 row.add_theme_constant_override("separation", 12)
 parent.add_child(row)
 return row

func open_station(station := "", via_entrance := false) -> void:
 voice_baseline = VoiceBaseline.new()
 from_arcade = false
 entrance_station = station if via_entrance else ""
 show()
 match station:
  "lesson": _learning_center()
  "speech": _speech()
  "arcade": _arcade()
  "spelling_bee": spelling_bee.show_menu()
  "shop": _shop()
  "crystals": _crystal_garden()
  "lookout": _play_arcade("story", -1, true)
  _: _hub()

func close() -> void:
 if not visible:
  return
 baseline_review.cancel_training()
 _reset_sentence_prompt()
 _reset_analysis()
 _stop_paired_playback()
 microphone.clear()
 speech_report.clear()
 speech_backend = ""
 audio_reference.stop_reference()
 voice_baseline = VoiceBaseline.new()
 entrance_station = ""
 at_entrance_home = false
 hide()
 dismissed.emit()

const PAD_SIDES := {
 JOY_BUTTON_DPAD_LEFT:SIDE_LEFT, JOY_BUTTON_DPAD_UP:SIDE_TOP,
 JOY_BUTTON_DPAD_RIGHT:SIDE_RIGHT, JOY_BUTTON_DPAD_DOWN:SIDE_BOTTOM
}

func _input(event: InputEvent) -> void:
 if not visible or (event is InputEventKey and event.echo):
  return
 if event is InputEventJoypadButton:
  var button: JoyButton = event.button_index
  if button == JOY_BUTTON_X and (sound_boxes != null or dictation_input != null):
   get_viewport().set_input_as_handled()
   if event.pressed:
    if dictation_input != null:
     dictation_input.toggle_keyboard()
    else:
     _add_sound_box()
   return
  if button in PAD_SIDES or button in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_Y]:
   get_viewport().set_input_as_handled()
   if event.pressed:
    _gamepad(button)
 elif event.is_action_pressed("ui_cancel"):
  get_viewport().set_input_as_handled()
  _back()
 elif event is InputEventKey and event.pressed:
  if mode == "voice_baseline_take" and get_viewport().gui_get_focus_owner() is LineEdit:
   return
  if mode.begins_with("course_") and get_viewport().gui_get_focus_owner() is LineEdit:
   return
  var replay_key := KEY_F6 if mode in ["dictation", "longer_dictation", "word_workshop", "spelling_check", "bee_prompt",
   "bee_sentence_write", "bee_lesson_write", "bee_practice_write"] else KEY_L
  if event.physical_keycode == replay_key:
   get_viewport().set_input_as_handled()
   _replay()
  elif sound_boxes != null and not revealed and event.physical_keycode == KEY_SPACE:
   get_viewport().set_input_as_handled()
   _add_sound_box()

func _gamepad(button: JoyButton) -> void:
 var focus := get_viewport().gui_get_focus_owner()
 if button == JOY_BUTTON_B:
  _back()
 elif button == JOY_BUTTON_Y:
  _replay()
 elif button == JOY_BUTTON_A and focus is Button and not focus.disabled:
  if focus is OptionButton:
   focus.show_popup()
  elif focus is CheckButton:
   focus.button_pressed = not focus.button_pressed
  else:
   focus.pressed.emit()
 elif focus != null and button in PAD_SIDES:
  if focus is OptionButton and not focus.disabled and button in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
   var step := 1 if button == JOY_BUTTON_DPAD_RIGHT else -1
   var index := posmod(focus.selected + step, focus.item_count)
   focus.select(index)
   focus.item_selected.emit(index)
  else:
   var neighbor := focus.find_valid_focus_neighbor(PAD_SIDES[button])
   if neighbor != null:
    neighbor.grab_focus()

func _replay() -> void:
 if mode == "speech" and is_instance_valid(listening_card) and listening_card.is_visible_in_tree():
  listening_play.pressed.emit()
 elif is_instance_valid(listen) and not listen.disabled:
  listen.pressed.emit()

func _back() -> void:
 if mode == "speech" and voice_baseline.active():
  _voice_baseline_menu()
 elif mode == "voice_baseline":
  _speech()
 elif mode in ["voice_baseline_reviews", "voice_baseline_review_visit", "voice_baseline_take", "voice_baseline_training"]:
  baseline_review.back()
 elif mode == "speech" and speech_return.is_valid():
  _return_from_speech()
 elif mode.is_empty() or at_entrance_home:
  close()
 elif mode == "bee_prompt":
  spelling_bee.pause_round()
 elif mode in ["bee_sentence", "bee_sentence_write"]:
  spelling_bee._show_contrasts(true)
 elif mode in ["bee_lesson", "bee_lesson_write"]:
  spelling_bee.lessons.browse()
 elif mode in ["bee_practice_write", "bee_practice_result"]:
  spelling_bee.checks.practice.show_sets()
 elif mode == "bee_practice_sets":
  spelling_bee.checks.practice.browse()
 elif mode in ["bee_check", "bee_check_word", "bee_check_export"]:
  spelling_bee.checks.back()
 elif mode in ["bee_start_levels", "bee_start_guide", "bee_start_play"]:
  spelling_bee.checks.starts.back()
 elif mode == "bee_patterns":
  spelling_bee._show_skills(spelling_bee.viewed_level)
 elif mode == "bee_skills":
  spelling_bee.show_levels()
 elif mode in ["bee_results", "bee_levels"]:
  spelling_bee.show_menu()
 elif mode == "course" or mode.begins_with("course_"):
  course_view.back()
 elif mode in ["schedule", "plan"]:
  _learning_center()
 elif mode == "study":
  _learning_center()
 elif mode == "word_check":
  _learning_center()
 elif mode in ["word_check_prompt", "word_check_results", "word_check_discard"]:
  _word_check_intro()
 elif mode == "word_check_paper":
  _word_check_results()
 elif mode == "lesson" and entrance_station == "lesson":
  _learning_center()
 elif mode == "study_setup" or (from_study_focus and mode in Journal.STUDY_ACTIVITIES):
  _study_focus()
 elif mode == "speak":
  _introduction(selected)
 elif mode == "arcade_game_picker":
  _arcade()
 elif mode in ["arcade_levels", "pair_menu"]:
  _arcade_game_picker()
 elif mode == "pair_guide":
  _sound_pairs_menu()
 elif mode == "longer_dictation":
  _arcade_levels("dictation")
 elif mode == "story_review":
  _arcade_levels("story", true)
 elif from_arcade:
  _arcade()
 elif mode == "pairs":
  if selected == Curriculum.MIXED_SOUND_PAIRS:
   _sound_pairs_menu()
  else:
   _sound_pair_guide(selected)
 elif mode == "sort":
  if sort_lesson >= 0:
   _introduction(sort_lesson)
  else:
   _arcade()
 elif mode == "listening_comparison":
  _placement_summary()
 elif mode in ["sound_check_words", "sound_check_comparison"]:
  _sound_check_summary()
 elif mode in ["spelling_check_words", "spelling_check_comparison"]:
  _spelling_check_summary()
 elif mode in ["sound_check", "spelling_check"]:
  _placement_intro()
 elif mode == "goal_setup" and _goal_index() >= 0:
  _goal_screen()
 elif mode in ["history", "export", "goal", "goal_setup"]:
  _progress_screen()
 else:
  _hub()

func _begin_screen(next_mode: String, subtitle := "", station_home := false, keep_speech_takes := false) -> void:
 if next_mode != "voice_baseline_training":
  baseline_review.cancel_training()
 speech_return = Callable()
 speech_reading_task = {}
 speech_reading_mode = ""
 _reset_sentence_prompt()
 if next_mode != "speech":
  voice_baseline = VoiceBaseline.new()
 mode = next_mode
 at_entrance_home = station_home and mode == entrance_station
 if mode not in ARCADE_GAMES and mode != "syllables":
  from_arcade = false
 if mode not in Journal.STUDY_ACTIVITIES:
  from_study_focus = false
 _reset_analysis(keep_speech_takes and microphone.recording != null)
 _stop_paired_playback()
 microphone.clear(keep_speech_takes)
 if not keep_speech_takes:
  speech_report.clear()
  speech_backend = ""
 audio_reference.stop_reference()
 listen = null
 sound_boxes = null
 dictation_input = null
 reveal_spelling = null
 sort_sentence = null
 story_lines.clear()
 body.add_theme_constant_override("separation", 12)
 for child in body.get_children():
  body.remove_child(child)
  child.queue_free()
 var scroll := body.get_parent() as ScrollContainer
 scroll.set_deferred("scroll_vertical", 0)
 section_title.text = subtitle if not subtitle.is_empty() else TITLES.get(mode, "Woodland Outpost")
 balance.text = "%d fireflies" % journal.fireflies
 _refresh_voice_speed()
 back_button.text = "Close" if mode.is_empty() else "Outpost"
 if at_entrance_home:
  back_button.text = "Step outside"
 elif from_arcade:
  back_button.text = "Practice Arcade"
 elif mode == "speak":
  back_button.text = "Lesson"
 elif mode in ["study", "word_check"] or (mode == "lesson" and entrance_station == "lesson"):
  back_button.text = "Learning Center"
 elif mode in ["word_check_results", "word_check_discard"]:
  back_button.text = "Word Study Check"
 elif mode == "word_check_prompt":
  back_button.text = "Save and pause"
 elif mode == "word_check_paper":
  back_button.text = "Check results"
 elif mode == "study_setup" or from_study_focus:
  back_button.text = "Word Study Focus"
 elif mode == "pair_menu":
  back_button.text = "Arcade"
 elif mode == "pair_guide" or (mode == "pairs" and selected == Curriculum.MIXED_SOUND_PAIRS):
  back_button.text = "Sound Pairs"
 elif mode == "pairs":
  back_button.text = "Pair guide"
 elif mode == "sort":
  back_button.text = "Lesson" if sort_lesson >= 0 else "Arcade"
 footer.text = "Arrows or D-pad to move · Enter or A to select · Esc or B to go back"

func _refresh_voice_speed() -> void:
 voice_speed_button.text = "Voice · Slower" if journal.slower_voice else "Voice · Standard"

func _toggle_voice_speed() -> void:
 journal.slower_voice = not journal.slower_voice
 _refresh_voice_speed()
 _save_progress()

func _save_progress() -> void:
 if journal.save() != OK:
  footer.text = "Progress could not be saved. This session can still be played."

func _record_course_print(text: String) -> void:
 if journal.course.record_exposure(text):
  _save_progress()

func _now() -> int:
 return int(Time.get_unix_time_from_system())

func _hub() -> void:
 _begin_screen("")
 _label(body, "Choose a station", 28)
 for id in ["lesson", "arcade", "spelling_bee", "speech", "shop", "crystals", "journal"]:
  var button := _button(body, TITLES[id], open_station.bind(id) if id != "journal" else _progress_screen)
  if id == "lesson":
   button.grab_focus()
 if journal.load_failed:
  footer.text = "The existing progress file could not be opened. Practice is available for this session."

func _picker(parent: Control, index: int) -> OptionButton:
 var chooser := OptionButton.new()
 chooser.custom_minimum_size.y = 43
 for lesson in curriculum.lessons:
  chooser.add_item("%s  ·  %s" % [lesson.title, lesson.unit])
 chooser.select(index)
 chooser.item_selected.connect(func(value: int) -> void: selected = value)
 parent.add_child(chooser)
 return chooser

func _learning_center() -> void:
 _begin_screen("lesson", "", true)
 var now := _now()
 var schedule := journal.review_schedule(curriculum.lessons)
 var starter_count := curriculum.starter_lessons.size()
 var next := journal.next_lesson(curriculum.lessons, starter_count)
 var checkpoint := _checkpoint_index()
 var due := -1
 if not schedule.is_empty() and schedule[0].due <= now:
  due = schedule[0].lesson
 selected = maxi(0, next)
 var primary: Button
 var focus_count := _study_entries().size()
 var focus_title := "Word Study Focus · %d selected" % focus_count if focus_count > 0 else "Word Study Focus"
 var focus := _button(body, focus_title, _study_focus)
 _button(body, "Word Study Check · with a helper", _word_check_intro)
 _button(body, "Word Study Course", course_view.show_home)
 _label(body, "Next up", 28, GOLD)
 if checkpoint >= 0:
  selected = checkpoint
  _label(body, "Continue the lesson you paused.")
  primary = _button(body, "Resume " + str(curriculum.lessons[checkpoint].title), _start_round.bind("lesson", checkpoint, true))
 elif due >= 0:
  selected = due
  _label(body, "This pattern has the oldest review due.")
  primary = _button(body, "Review due · " + str(curriculum.lessons[due].title), _start_round.bind("review", due))
 elif next >= 0:
  var reason := "This lesson is next in the learning sequence."
  if next < starter_count and next == journal.placement:
   reason = "Your listening check suggested this pattern."
  _label(body, reason)
  primary = _button(body, "Suggested lesson · " + str(curriculum.lessons[next].title), _introduction.bind(next))
 else:
  _label(body, "Choose any pattern to practice again.")
 var shortcuts := _row(body)
 _button(shortcuts, "Review schedule", _review_schedule).size_flags_horizontal = SIZE_EXPAND_FILL
 _button(shortcuts, "Practice plan", _practice_plan).size_flags_horizontal = SIZE_EXPAND_FILL
 if _goal_index() >= 0:
  _button(shortcuts, _goal_status(), _goal_screen).size_flags_horizontal = SIZE_EXPAND_FILL

 _label(body, "Browse lessons", 23, MINT)
 var browse := _row(body)
 _picker(browse, selected).size_flags_horizontal = SIZE_EXPAND_FILL
 var lesson_button := _button(browse, "Open lesson", func() -> void: _introduction(selected))
 if focus_count > 0:
  focus.grab_focus()
 elif primary == null:
  lesson_button.grab_focus()
 else:
  primary.grab_focus()
 _button(body, "Check where to start", _placement_intro)
 if not journal.placement_results.is_empty():
  _button(body, "Latest listening check results", _placement_summary)

func _review_schedule() -> void:
 _begin_screen("schedule")
 back_button.text = "Learning Center"
 var now := _now()
 var schedule := journal.review_schedule(curriculum.lessons)
 var first: Button
 _label(body, "Due now", 27, GOLD)
 for review in schedule:
  if review.due > now:
   break
  var title: String = curriculum.lessons[review.lesson].title
  var button := _button(body, "Review " + title, _start_round.bind("review", review.lesson))
  if first == null:
   first = button
 if first == null:
  var detail := "You’re caught up."
  if schedule.is_empty():
   detail = "Finish a lesson to schedule your first review."
  _label(body, detail)
 var upcoming := false
 for review in schedule:
  if review.due <= now:
   continue
  if not upcoming:
   _label(body, "Upcoming", 23, MINT)
   upcoming = true
  var days := ceili((float(review.due) - now) / 86400.0)
  var when := "Within a day" if days == 1 else "Within %d days" % days
  _label(body, "%s · %s" % [curriculum.lessons[review.lesson].title, when])
 if first == null:
  back_button.grab_focus()
 else:
  first.grab_focus()

func _placement_intro() -> void:
 _begin_screen("placement", "Learning Center  /  Check where to start")
 _label(body, "Listening check", 29, GOLD)
 _label(body, "Listen to each word and choose its spelling. Each starter pattern starts with two words.")
 _label(body, "If the answers split or you skip a word, you get a third. Your results suggest a lesson to try.")
 _button(body, "Start listening check", _start_round.bind("placement", 0)).grab_focus()
 _label(body, "Count the sounds you hear", 24, GOLD)
 var counting := _row(body)
 _button(counting, "Sound counting check", _sound_check_intro)
 if not journal.sound_count_results.is_empty():
  _button(counting, "Latest sound counting results", _sound_check_summary)
 _label(body, "Spell the words you hear", 24, GOLD)
 var spelling := _row(body)
 _button(spelling, "Spelling check", _spelling_check_intro)
 if not journal.spelling_check_results.is_empty():
  _button(spelling, "Latest spelling check results", _spelling_check_summary)
 var navigation := _row(body)
 _button(navigation, "Practice plan", _practice_plan)
 _button(navigation, "Browse lessons", _learning_center)

func _sound_check_intro() -> void:
 _begin_screen("sound_check")
 back_button.text = "Checks"
 _label(body, "Count the sounds", 29, GOLD)
 _label(body, "Listen to each word. Add one box for each sound you hear, then choose Check sounds.")
 _label(body, "Replay or skip any of the %d words. The results appear at the end." % curriculum.sound_check_words.size())
 _button(body, "Start sound counting", _start_round.bind("sound_check", 0)).grab_focus()

func _sound_check_summary() -> void:
 _begin_screen("sound_check", "Sound Counting Check  /  Results")
 back_button.text = "Checks"
 _label(body, "Your sound counting check", 29, GOLD)
 var summary := journal.sound_check_summary(curriculum.lessons)
 var suggestion: int = summary.suggestion
 var groups: Dictionary = summary.groups
 if suggestion >= 0:
  _button(body, "Practice Sound Boxes · " + str(curriculum.lessons[suggestion].title),
   _start_round.bind("segment", suggestion)).grab_focus()
 var actions := _row(body)
 var details := _button(actions, "Review word counts", _sound_check_words)
 if suggestion < 0:
  details.grab_focus()
 _button(actions, "Try again", _sound_check_intro)
 _button(actions, "Practice plan", _practice_plan)
 if not journal.previous_sound_count_results.is_empty():
  _button(actions, "Compare attempts", _word_check_comparison.bind("sound_check"))
 var totals: Array = []
 var counts := groups.keys()
 counts.sort()
 for count in counts:
  var group: Dictionary = groups[count]
  totals.append(["%d sounds" % count, group.correct, group.missed, group.skipped])
 _check_results_table(["Sounds in word", "Correct", "Missed", "Skipped"], totals)

func _sound_check_words() -> void:
 _begin_screen("sound_check_words", "Sound Counting Check  /  Word counts")
 back_button.text = "Results"
 var rows: Array = []
 for entry: Dictionary in journal.sound_count_results:
  var marked := int(entry.marked)
  rows.append([entry.word, "Skipped" if marked < 0 else str(marked), int(entry.expected)])
 _check_results_table(["Word", "You marked", "Sound count"], rows)
 back_button.grab_focus()

func _check_results_table(headers: Array, rows: Array, balanced := false) -> void:
 var table := GridContainer.new()
 table.columns = headers.size()
 table.add_theme_constant_override("h_separation", 24)
 table.add_theme_constant_override("v_separation", 6)
 body.add_child(table)
 for column in range(headers.size()):
  var label := _label(table, headers[column], 17, MINT)
  label.autowrap_mode = TextServer.AUTOWRAP_OFF
  if balanced or column == 0:
   label.size_flags_horizontal = SIZE_EXPAND_FILL
 for row: Array in rows:
  for value in row:
   _label(table, str(value), 17).autowrap_mode = TextServer.AUTOWRAP_OFF

func _spelling_check_intro() -> void:
 _begin_screen("spelling_check")
 back_button.text = "Checks"
 _label(body, "Spell each word", 29, GOLD)
 _label(body, "Listen, then type the word and press Enter. Use X for the on-screen letters.")
 _label(body, "Replay or skip any word. Review your spellings at the end.")
 _button(body, "Start spelling check", _start_round.bind("spelling_check", 0)).grab_focus()

func _spelling_check_summary() -> void:
 _begin_screen("spelling_check", "Spelling Check  /  Results")
 back_button.text = "Checks"
 _label(body, "Your spelling check", 29, GOLD)
 var summary := journal.spelling_check_summary(curriculum.lessons)
 var suggestion: int = summary.suggestion
 var groups: Dictionary = summary.groups
 if suggestion >= 0:
  _button(body, "Practice Word Dictation · " + str(curriculum.lessons[suggestion].title),
   _start_round.bind("dictation", suggestion)).grab_focus()
 var actions := _row(body)
 var details := _button(actions, "Review spellings", _spelling_check_words)
 if suggestion < 0:
  details.grab_focus()
 _button(actions, "Try again", _spelling_check_intro)
 _button(actions, "Practice plan", _practice_plan)
 if not journal.previous_spelling_check_results.is_empty():
  _button(actions, "Compare attempts", _word_check_comparison.bind("spelling_check"))
 var totals: Array = []
 for lesson: Dictionary in curriculum.lessons:
  if groups.has(lesson.unit):
   var group: Dictionary = groups[lesson.unit]
   totals.append([lesson.unit, group.correct, group.missed, group.skipped])
   groups.erase(lesson.unit)
 for family in groups:
  var group: Dictionary = groups[family]
  totals.append([family, group.correct, group.missed, group.skipped])
 _check_results_table(["Spelling family", "Correct", "Missed", "Skipped"], totals)

func _spelling_check_words() -> void:
 _begin_screen("spelling_check_words", "Spelling Check  /  Word results")
 back_button.text = "Results"
 var rows: Array = []
 var spellings := PackedStringArray()
 for entry: Dictionary in journal.spelling_check_results:
  var outcome := Journal.spelling_outcome(entry).capitalize()
  rows.append([entry.word, "—" if entry.attempt.is_empty() else entry.attempt, outcome])
  spellings.append(entry.word)
 _check_results_table(["Expected spelling", "You typed", "Result"], rows)
 _record_course_print(" ".join(spellings))
 back_button.grab_focus()

func _placement_summary() -> void:
 _begin_screen("placement", "Listening Check  /  Results")
 _label(body, "Your listening check", 29, GOLD)
 var suggestion := journal.placement
 var starter_count := curriculum.starter_lessons.size()
 var recommended := suggestion >= 0 and suggestion < starter_count
 if recommended:
  _label(body, "Start with %s, the first pattern with two missed words." % curriculum.lessons[suggestion].title, 20)
 elif suggestion == starter_count:
  _label(body, "You matched two words in every starter pattern. Choose any lesson to practice.", 20)
 else:
  _label(body, "Some patterns need more answers. Try again or choose any lesson to practice.", 20)
 var actions := _row(body)
 if recommended:
  _button(actions, "Open suggested lesson", _introduction.bind(suggestion)).grab_focus()
 var browse := _button(actions, "Browse lessons", _learning_center)
 if not recommended:
  browse.grab_focus()
 _button(actions, "Try again", _placement_intro)
 _button(actions, "Practice plan", _practice_plan)
 if not journal.previous_placement_results.is_empty():
  _button(body, "Compare attempts", _listening_comparison)
 var table := GridContainer.new()
 table.columns = 4
 table.add_theme_constant_override("h_separation", 24)
 table.add_theme_constant_override("v_separation", 5)
 body.add_child(table)
 for column in ["Pattern", "Correct", "Skipped", "Result"]:
  _label(table, column, 17, MINT).autowrap_mode = TextServer.AUTOWRAP_OFF
 for lesson: Dictionary in curriculum.starter_lessons:
  var result: Dictionary = journal.placement_results.get(lesson.id, {})
  var matched := int(result.get("matched", 0))
  var missed := int(result.get("missed", 0))
  var skipped := int(result.get("skipped", 0))
  var title_label := _label(table, lesson.title, 17)
  title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
  title_label.size_flags_horizontal = SIZE_EXPAND_FILL
  var score := "—" if matched + missed == 0 else "%d / %d" % [matched, matched + missed]
  for value in [score, str(skipped), _listening_outcome(result)]:
   _label(table, value, 17).autowrap_mode = TextServer.AUTOWRAP_OFF

func _listening_outcome(result: Dictionary) -> String:
 if int(result.get("matched", 0)) >= Journal.PLACEMENT_AGREEMENT:
  return "Matched twice"
 if int(result.get("missed", 0)) >= Journal.PLACEMENT_AGREEMENT:
  return "Practice"
 return "More answers needed"

func _listening_comparison() -> void:
 _begin_screen("listening_comparison", "Listening Check  /  Compare attempts")
 back_button.text = "Results"
 _label(body, "Listening by pattern", 29, GOLD)
 _label(body, "Two correct answers mark a match. Two misses suggest practice.")
 var rows: Array = []
 for lesson: Dictionary in curriculum.starter_lessons:
  var previous: Dictionary = journal.previous_placement_results.get(lesson.id, {})
  var latest: Dictionary = journal.placement_results.get(lesson.id, {})
  if not previous.is_empty() or not latest.is_empty():
   rows.append([lesson.title, _listening_outcome(previous) if not previous.is_empty() else "—",
    _listening_outcome(latest) if not latest.is_empty() else "—"])
 _check_results_table(["Pattern", "Previous", "Latest"], rows, true)
 back_button.grab_focus()

func _word_check_comparison(kind: String) -> void:
 _begin_screen(kind + "_comparison", TITLES[kind] + "  /  Compare attempts")
 back_button.text = "Results"
 _label(body, "Words in both attempts", 29, GOLD)
 var counting := kind == "sound_check"
 var outcome := Callable(Journal.sound_count_outcome) if counting else Callable(Journal.spelling_outcome)
 var previous := journal.previous_sound_count_results if counting else journal.previous_spelling_check_results
 var latest := journal.sound_count_results.duplicate() if counting else journal.spelling_check_results.duplicate()
 latest.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.word < b.word)
 var rows: Array = []
 for entry: Dictionary in latest:
  var index := previous.find_custom(func(earlier: Dictionary) -> bool:
   return earlier.word == entry.word and earlier.lesson == entry.lesson and (not counting or earlier.expected == entry.expected))
  if index >= 0:
   rows.append([entry.word, str(outcome.call(previous[index])).capitalize(), str(outcome.call(entry)).capitalize()])
 if rows.is_empty():
  _label(body, "These attempts have no shared words.")
 else:
  _label(body, "Each row pairs the same word. Skips are shown separately.")
  _check_results_table(["Word", "Previous", "Latest"], rows, true)
 back_button.grab_focus()

func _practice_plan() -> void:
 _begin_screen("plan")
 back_button.text = "Learning Center"
 _plan_listening().grab_focus()
 _plan_sound_counting()
 _plan_spelling()
 _button(body, "Word Study Focus", _study_focus)

func _study_topics(activity: String) -> Array:
 return curriculum.syllable_sets if activity == "syllables" else curriculum.lessons

func _study_entries() -> Array[Dictionary]:
 var entries: Array[Dictionary] = []
 for item: Dictionary in journal.study_focus:
  var topics := _study_topics(item.activity)
  var index := Journal.lesson_index(topics, item.topic)
  if index >= 0:
   entries.append({"target":item, "index":index, "title":topics[index].title})
 return entries

func _study_focus() -> void:
 _begin_screen("study")
 var entries := _study_entries()
 var configure := _button(body, "Choose focus areas", _study_focus_editor)
 if entries.is_empty():
  configure.grab_focus()
  _button(body, "Try two-syllable words", _start_round.bind("syllables", 0, false, true))
  var spelling := journal.spelling_check_summary(curriculum.lessons)
  if spelling.suggestion >= 0:
   var lesson: Dictionary = curriculum.lessons[spelling.suggestion]
   _button(body, "Add spelling check target · %s" % lesson.title, _add_suggested_study_focus.bind(lesson.id))
 else:
  for entry: Dictionary in entries:
   var target: Dictionary = entry.target
   var practice := _button(body, "%s · %s" % [STUDY_LABELS[target.activity], entry.title],
    _start_round.bind(target.activity, entry.index, false, true))
   if entry == entries[0]:
    practice.grab_focus()
 _button(body, "Take spelling check", _spelling_check_intro)

func _add_suggested_study_focus(topic: String) -> void:
 journal.add_study_focus("dictation", topic)
 _study_focus()
 _save_progress()

func _word_check_intro() -> void:
 _begin_screen("word_check")
 _label(body, "Try four to eight words with a helper. Spell on paper, then read aloud. The helper records what happened.", 22)
 var check := journal.word_check
 if not check.draft.is_empty():
  _button(body, "Resume Form " + str(check.draft.form), _word_check_prompt).grab_focus()
  _button(body, "Discard unfinished check", _word_check_discard_confirmation)
 else:
  var first: Button
  var next_form := "B" if "A" in check.used_forms and not "B" in check.used_forms else "A"
  for form: String in WordCheck.FORMS:
   var action := "Rehearse" if form in check.used_forms else "Start"
   var button := _button(body, "%s Form %s" % [action, form], _start_word_check.bind(form))
   if form == next_form:
    first = button
  first.grab_focus()
 if not check.observations.is_empty():
  _button(body, "View saved results", _word_check_results)
 _button(body, "Open Word Study Focus", _study_focus)

func _start_word_check(form: String) -> void:
 if journal.word_check.start(form):
  _word_check_prompt()
  _save_progress()

func _word_check_prompt(show_key := false) -> void:
 var check := journal.word_check
 var item := check.next_prompt()
 if item.is_empty():
  var rehearsal: bool = check.draft.get("rehearsal", false)
  var observed := check.finish(_now())
  var status := "" if observed else "Your saved results are unchanged."
  if rehearsal:
   status = "Rehearsal complete. Your earlier observations are still saved."
  _word_check_results(status)
  return
 var route: Dictionary = WordCheck.ROUTES[item.route]
 var phase := "Follow-up" if item.follow_up else ("Dictation" if route.spell else "Read aloud")
 _begin_screen("word_check_prompt", "Word Study Check · Form %s · %s" % [check.draft.form, phase])
 if check.draft.rehearsal:
  _label(body, "Rehearsal · This form has been opened before.", 16, MINT)
 if route.spell:
  _label(body, "Helper, face the screen toward yourself. Say the word, read the sentence, and repeat the word. Let the learner write it on paper.", 20)
 else:
  _label(body, "Read this word aloud", 22)
  _label(body, item.word, 42, GOLD)
  _record_course_print(item.word)
  if item.route == "ai-reading":
   _label(body, "This is a made-up word.")
 var focus: Button
 if show_key:
  if route.spell:
   _label(body, item.word, 32, GOLD)
  if not item.helper.is_empty():
   _label(body, item.helper, 21)
  _label(body, route.key, 18, MINT)
 else:
  var caption := "Show helper word" if route.spell else "Show helper note"
  focus = _button(body, caption, _word_check_prompt.bind(true))
  if not route.spell:
   focus.tooltip_text = "Keep the helper note private until the learner has tried."
 _label(body, "Helper, mark the first attempt. Skip if the learner already heard a model or you’re unsure.", 17)
 for code: String in WordCheck.MARKS:
  var mark_button := _button(body, WordCheck.MARKS[code], _mark_word_check.bind(code))
  mark_button.disabled = route.spell and not show_key and code != "S"
  if focus == null:
   focus = mark_button
 focus.grab_focus()

func _mark_word_check(code: String) -> void:
 if journal.word_check.mark(code):
  _word_check_prompt()
  _save_progress()

func _word_check_discard_confirmation() -> void:
 _begin_screen("word_check_discard", "Discard the unfinished check?")
 _label(body, "Your completed results and focus areas will stay saved.")
 _button(body, "Keep unfinished check", _word_check_intro).grab_focus()
 _button(body, "Discard this check", _discard_word_check)

func _discard_word_check() -> void:
 journal.word_check.draft.clear()
 _word_check_intro()
 _save_progress()

func _word_check_results(status := "") -> void:
 _begin_screen("word_check_results")
 if not status.is_empty():
  _label(body, status, 19, MINT)
 var go_to_focus := _button(body, "Open Word Study Focus", _study_focus)
 go_to_focus.grab_focus()
 for id: String in WordCheck.ROUTES:
  var route: Dictionary = WordCheck.ROUTES[id]
  var result: Dictionary = journal.word_check.observations.get(id, {})
  _label(body, route.title, 22, GOLD)
  if result.is_empty():
   _label(body, "No saved observation.", 17)
   continue
  var date := Time.get_date_string_from_unix_time(result.at)
  var marks: Array = result.marks
  var reason: String
  match marks:
   ["H", "H"]: reason = "The target needed help on two words. Try practice for this pattern."
   ["H", "I"]: reason = "Mixed result. One word needed help and one was independent."
   ["H", "O"], ["H", "S"]: reason = "The follow-up did not confirm the first difficulty."
   ["I"]: reason = "Independent on this sample. Try a new word later." if result.improvement else "Independent on this sample."
   _: reason = "Another difficulty came up. Check it with your helper."
  _label(body, "Form %s · %s\n%s" % [result.form, date, reason], 17)
  if marks != ["H", "H"]:
   continue
  if route.activity.is_empty():
   _button(body, "Open longer-word spelling practice on paper", _word_check_paper)
  elif Journal.lesson_index(_study_topics(route.activity), route.topic) >= 0:
   var target := {"activity":route.activity, "topic":route.topic}
   var added: bool = target in journal.study_focus
   var caption := "Saved in Word Study Focus" if added else "Add to Word Study Focus"
   var pin := _button(body, caption, _pin_word_check_target.bind(route))
   pin.name = "Pin_" + id.replace("-", "_")
   pin.tooltip_text = route.title
   pin.disabled = added

func _pin_word_check_target(route: Dictionary) -> void:
 if journal.add_study_focus(route.activity, route.topic):
  _word_check_results("Practice added to Word Study Focus.")
  _save_progress()

func _word_check_paper() -> void:
 _begin_screen("word_check_paper", "Practice spelling longer words")
 _label(body, "Helper, dictate pigpen, dishpan, and catfish one at a time. Ask the learner to say both parts, write the whole word, and read it back.", 23)
 _label(body, "Try a new word later, such as bedspread or eggshell.", 20, MINT)
 _button(body, "Back to check results", _word_check_results).grab_focus()

func _study_focus_editor(activity_index := 0, topic := "") -> void:
 _begin_screen("study_setup")
 _label(body, "Choose targets from a teacher or specialist’s recommendations, or from your practice checks.", 22)
 var activity := OptionButton.new()
 activity.name = "StudyActivity"
 activity.custom_minimum_size.y = 43
 for kind: String in Journal.STUDY_ACTIVITIES:
  activity.add_item(STUDY_LABELS[kind])
 activity.select(activity_index)
 body.add_child(activity)
 var topics := OptionButton.new()
 topics.name = "StudyTopic"
 topics.custom_minimum_size.y = 43
 body.add_child(topics)
 _fill_study_topics(topics, Journal.STUDY_ACTIVITIES[activity_index], topic)
 activity.item_selected.connect(func(index: int) -> void: _fill_study_topics(topics, Journal.STUDY_ACTIVITIES[index]))
 activity.grab_focus()
 _button(body, "Add to focus", _add_study_focus.bind(activity, topics))
 for entry: Dictionary in _study_entries():
  var target: Dictionary = entry.target
  var row := _row(body)
  var detail := _label(row, "%s · %s" % [STUDY_LABELS[target.activity], entry.title], 18, MINT)
  detail.size_flags_horizontal = SIZE_EXPAND_FILL
  detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
  var remove := _button(row, "Remove", _remove_study_focus.bind(target, activity, topics))
  remove.tooltip_text = "Remove %s from Word Study Focus" % entry.title
 _button(body, "Back to practice", _study_focus)

func _fill_study_topics(topics: OptionButton, activity: String, preferred := "") -> void:
 topics.clear()
 var selected_topic := 0
 for topic: Dictionary in _study_topics(activity):
  topics.add_item(topic.title)
  var item := topics.item_count - 1
  topics.set_item_metadata(item, topic.id)
  if topic.id == preferred:
   selected_topic = item
 if topics.item_count > 0:
  topics.select(selected_topic)

func _add_study_focus(activity: OptionButton, topics: OptionButton) -> void:
 if topics.selected < 0:
  return
 var topic := str(topics.get_selected_metadata())
 if journal.add_study_focus(Journal.STUDY_ACTIVITIES[activity.selected], topic):
  _study_focus_editor(activity.selected, topic)
  _save_progress()
 else:
  footer.text = "This area is already in Word Study Focus."

func _remove_study_focus(target: Dictionary, activity: OptionButton, topics: OptionButton) -> void:
 journal.study_focus.erase(target)
 _study_focus_editor(activity.selected, str(topics.get_selected_metadata()))
 _save_progress()

func _plan_listening() -> Button:
 var title := "Listening and matching"
 var suggestion := journal.placement
 var starter_count := curriculum.starter_lessons.size()
 var has_results := not journal.placement_results.is_empty()
 if suggestion >= 0 and suggestion < starter_count:
  var lesson: Dictionary = curriculum.lessons[suggestion]
  var reason := "Your saved listening result suggests %s." % lesson.title
  var results := Callable()
  if has_results:
   var row: Dictionary = journal.placement_results.get(lesson.id, {})
   reason = "%s had %d missed words in the listening check." % [lesson.title, int(row.get("missed", 0))]
   results = _placement_summary
  return _plan_card(title, reason, "Open %s lesson" % lesson.title, _introduction.bind(suggestion), results)
 if not has_results:
  var reason := "Take the listening check to find a starting lesson."
  if suggestion == starter_count:
   reason = "Retake the listening check to see a breakdown of your results."
  return _plan_card(title, reason, "Start listening check", _start_round.bind("placement", 0))
 if suggestion == starter_count:
  return _plan_card(title, "You matched two words in every starter pattern.", "Listening results", _placement_summary)
 return _plan_card(title, "Some patterns need more answers.", "Retake listening check",
  _start_round.bind("placement", 0), _placement_summary)

func _plan_sound_counting() -> void:
 var title := "Counting sounds"
 if journal.sound_count_results.is_empty():
  _plan_card(title, "Hear a word and mark one box per sound.", "Take sound counting check", _sound_check_intro)
  return
 var summary := journal.sound_check_summary(curriculum.lessons)
 var suggestion: int = summary.suggestion
 if suggestion >= 0:
  var sample: Dictionary = summary.sample
  var reason := "You marked %d in “%s”. It has %d sounds." % [sample.marked, sample.word, sample.expected]
  _plan_card(title, reason, "Sound Boxes · " + str(curriculum.lessons[suggestion].title),
   _start_round.bind("segment", suggestion), _sound_check_summary)
 elif int(summary.totals.skipped) > 0:
  _plan_card(title, "Some words were skipped.", "Retake sound counting check", _sound_check_intro, _sound_check_summary)
 else:
  var reason := "Every count matched." if int(summary.totals.missed) == 0 else "Review the counts you entered."
  _plan_card(title, reason, "Sound counting results", _sound_check_summary)

func _plan_spelling() -> void:
 var title := "Spelling from audio"
 if journal.spelling_check_results.is_empty():
  _plan_card(title, "Hear a word and type its spelling.", "Take spelling check", _spelling_check_intro)
  return
 var summary := journal.spelling_check_summary(curriculum.lessons)
 var suggestion: int = summary.suggestion
 if suggestion >= 0:
  var reason := "You entered “%s” for “%s”." % [summary.sample.attempt, summary.sample.word]
  _plan_card(title, reason, "Word Dictation · " + str(curriculum.lessons[suggestion].title),
   _start_round.bind("dictation", suggestion), _spelling_check_summary)
 elif int(summary.totals.skipped) > 0:
  _plan_card(title, "Some words were skipped.", "Retake spelling check", _spelling_check_intro, _spelling_check_summary)
 else:
  var reason := "Every spelling matched." if int(summary.totals.missed) == 0 else "Review the spellings you entered."
  _plan_card(title, reason, "Spelling results", _spelling_check_summary)

func _plan_card(title: String, reason: String, action_label: String, action: Callable, results := Callable()) -> Button:
 var card := PanelContainer.new()
 card.add_theme_stylebox_override("panel", _surface("#203d3c", "#587f71", 1, 10))
 body.add_child(card)
 var content := VBoxContainer.new()
 content.add_theme_constant_override("separation", 5)
 card.add_child(content)
 _label(content, title, 21, GOLD)
 _label(content, reason, 17)
 var actions := _row(content)
 var primary := _button(actions, action_label, action)
 if results.is_valid():
  _button(actions, "View results", results)
 return primary

func _introduction(index: int) -> void:
 _begin_screen("lesson", "Learning Center  /  " + str(curriculum.lessons[index].title))
 var lesson: Dictionary = curriculum.lessons[index]
 _label(body, lesson.title, 31, GOLD)
 _label(body, lesson.rule, 22)
 listen = _button(body, "Listen · " + str(lesson.example), _play.bind(lesson.example))
 listen.grab_focus()
 var examples := "%s %s" % [lesson.rule, lesson.example]
 if lesson.id == "silent-e":
  var pair := _row(body)
  for word in ["cap", "cape", "hop", "hope"]:
   _button(pair, word, _play.bind(word)).size_flags_horizontal = SIZE_EXPAND_FILL
  examples += " cap cape hop hope"
 _record_course_print(examples)
 _button(body, "Start lesson", _start_round.bind("lesson", index))
 _button(body, "Say the sound", _start_round.bind("speak", index))
 _button(body, "Practice sound boxes", _start_round.bind("segment", index))
 _button(body, "Practice word dictation", _start_round.bind("dictation", index))
 _button(body, "Practice decoding", _start_round.bind("decode", index))
 if lesson.has("sort"):
  var course := curriculum.sort_sets.find_custom(func(entry: Dictionary) -> bool: return entry.id == lesson.sort.set)
  if course >= 0:
   _button(body, "Vowel Team Sort · " + str(curriculum.sort_sets[course].title), _start_sort.bind(course, index))
 var story_id: String = lesson.get("story", "")
 var story_index := curriculum.stories.find_custom(func(story: Dictionary) -> bool: return story.id == story_id)
 if story_index >= 0:
  _button(body, "Read " + str(curriculum.stories[story_index].title), _read_story.bind(story_index))
 if journal.record(lesson.id).get("completed", false):
  _button(body, "Practice review", _start_round.bind("review", index))

func _arcade() -> void:
 _begin_screen("arcade", "", true)
 var tools := _row(body)
 _label(tools, "Choose a game to start.", 23).size_flags_horizontal = SIZE_EXPAND_FILL
 _button(tools, "Choose a level or set", _arcade_game_picker)
 var grid := _arcade_grid()
 for kind: String in ARCADE_GAMES:
  var play := _button(grid, ARCADE_GAMES[kind], _play_arcade.bind(kind))
  play.size_flags_horizontal = SIZE_EXPAND_FILL
  if kind == "crossing":
   play.grab_focus()

func _arcade_game_picker() -> void:
 _begin_screen("arcade_game_picker", "Practice Arcade  /  Choose a level or set")
 back_button.text = "Practice Arcade"
 var grid := _arcade_grid()
 for kind: String in ARCADE_GAMES:
  var choice := _button(grid, ARCADE_GAMES[kind], _arcade_levels.bind(kind))
  choice.size_flags_horizontal = SIZE_EXPAND_FILL
  if kind == "crossing":
   choice.grab_focus()

func _arcade_grid() -> GridContainer:
 var grid := GridContainer.new()
 grid.columns = 2
 grid.add_theme_constant_override("h_separation", 12)
 grid.add_theme_constant_override("v_separation", 8)
 body.add_child(grid)
 return grid

func _arcade_levels(kind: String, in_panel := false) -> void:
 if kind == "pairs":
  _sound_pairs_menu()
  return
 _begin_screen("arcade_levels", "%s  /  Choose a level or set" % ARCADE_GAMES[kind])
 back_button.text = "Choose a game"
 var panel_only: CheckButton
 if kind in ["crossing", "forge", "story"]:
  panel_only = CheckButton.new()
  panel_only.text = "Play in the panel"
  panel_only.button_pressed = in_panel
  body.add_child(panel_only)
 var groups: Dictionary = {}
 var topics: Array = curriculum.lessons
 if kind == "story":
  topics = curriculum.stories
 elif kind == "sort":
  topics = curriculum.sort_sets
 elif kind == "word_workshop":
  topics = curriculum.workshop_sets
 elif kind == "word_choices":
  topics = curriculum.word_choice_sets
 for index in topics.size():
  var topic: Dictionary = topics[index]
  var level: String = topic.get("unit", "Vowel teams")
  if kind == "story":
   level = topic.get("unit", "Vowel team stories" if "Long " in topic.focus else ("Silent E stories" if "Silent E" in topic.focus else "Short vowel and consonant stories"))
  elif kind == "sort" and topic.has("sentences"):
   level = "Vowel teams in sentences"
  elif kind == "decode":
   level = "Made-up words · " + level
  if not groups.has(level):
   groups[level] = []
  groups[level].append({"kind":kind, "index":index, "title":topic.title})
 if kind == "decode":
  for index in curriculum.syllable_sets.size():
   var topic: Dictionary = curriculum.syllable_sets[index]
   var level := "Longer-word strategies"
   if not topic.has("course_lesson"):
    level = "Three syllables" if int(topic.get("syllable_count", 2)) == 3 else "Two syllables"
   if not groups.has(level):
    groups[level] = []
   groups[level].append({"kind":"syllables", "index":index, "title":topic.title})
 elif kind == "dictation":
  for topic in curriculum.longer_spelling_topics():
   var unit: String = topic.unit
   if not groups.has(unit):
    groups[unit] = []
   groups[unit].append({"kind":"longer_dictation", "index":topic.index, "title":topic.title})
 var first: Button
 for level: String in groups:
  _label(body, level, 21, GOLD)
  var grid := _arcade_grid()
  for entry: Dictionary in groups[level]:
   var option := _button(grid, entry.title, func() -> void:
    _play_arcade(entry.kind, entry.index, panel_only != null and panel_only.button_pressed))
   option.size_flags_horizontal = SIZE_EXPAND_FILL
   if first == null:
    first = option
 if first != null:
  first.grab_focus()

func _arcade_pattern(kind: String) -> int:
 var goal := journal.practice_goal
 if goal.get("activity") == kind and int(goal.completed) < int(goal.target):
  var index := _lesson_index(str(goal.topic))
  if index >= 0:
   return index
 for entry: Dictionary in _study_entries():
  if entry.target.activity == kind:
   return entry.index
 return journal.suggested(curriculum.lessons, curriculum.starter_lessons.size(), _now())

func _next_arcade_topic(topics: Array, activity: String) -> int:
 for previous: Dictionary in journal.recent_rounds:
  if previous.activity != activity:
   continue
  var index := Journal.lesson_index(topics, str(previous.topic))
  if index >= 0:
   var finished: int = previous.get("correct", previous.get("references", 0))
   var total := int(previous.total)
   return (index + 1) % topics.size() if total > 0 and finished >= total else index
 return 0

func _play_arcade(kind: String, index := -1, in_panel := false) -> void:
 from_arcade = true
 if index < 0:
  match kind:
   "pairs":
    index = Curriculum.MIXED_SOUND_PAIRS
   "sort":
    index = _next_arcade_topic(curriculum.sort_sets, kind)
   "story":
    var stories := curriculum.stories.filter(func(story: Dictionary) -> bool: return not story.has("follow_up_for"))
    index = Journal.lesson_index(curriculum.stories, stories[_next_arcade_topic(stories, kind)].id)
   "word_workshop":
    index = _next_arcade_topic(curriculum.workshop_sets, kind)
   "word_choices":
    index = _next_arcade_topic(curriculum.word_choice_sets, kind)
   "decode":
    _play_next_decode()
    return
   _:
    index = _arcade_pattern(kind)
 match kind:
  "crossing", "forge", "story":
   if not in_panel:
    world_practice_requested.emit(kind, index)
   elif kind == "story":
    _read_story(index)
   else:
    _start_round(kind, index)
  "sort":
   _start_sort(index)
  "speech":
   _speech(index)
  _:
   _start_round(kind, index)

func _play_next_decode() -> void:
 from_arcade = true
 for entry: Dictionary in _study_entries():
  if entry.target.activity in ["decode", "syllables"]:
   _start_round(entry.target.activity, entry.index)
   return
 var pattern := _arcade_pattern("decode")
 var topics: Array = [curriculum.lessons[pattern]]
 topics.append_array(curriculum.syllable_sets)
 var next := _next_arcade_topic(topics, "decode")
 if next == 0:
  _start_round("decode", pattern)
 else:
  _start_round("syllables", next - 1)

func _sound_pairs_menu() -> void:
 _begin_screen("pair_menu", "Sound Pairs")
 back_button.text = "Choose a game"
 _label(body, "Choose a sound position or listen to a pair.", 25)
 _button(body, "Start mixed round", _start_round.bind("pairs", Curriculum.MIXED_SOUND_PAIRS)).grab_focus()
 var groups := _row(body)
 var examples := PackedStringArray()
 for position: String in Curriculum.SOUND_PAIR_POSITIONS:
  var column := VBoxContainer.new()
  column.size_flags_horizontal = SIZE_EXPAND_FILL
  column.add_theme_constant_override("separation", 8)
  groups.add_child(column)
  _button(column, "Practice %s sounds" % position, _start_pair_position.bind(position))
  for index: int in curriculum.sound_pair_indices(position):
   var pair: Dictionary = curriculum.sound_pair(index)
   var words: Array = pair.pair_words
   var title := "%s / %s" % [words[0].word, words[1].word]
   _button(column, title, _sound_pair_guide.bind(index))
   examples.append(title)
 _record_course_print(" ".join(examples))

func _sound_pair_guide(index: int) -> void:
 var pair: Dictionary = curriculum.sound_pair(index)
 _begin_screen("pair_guide", "Sound Pairs  /  %s sound" % str(pair.position).capitalize())
 _label(body, "Listen for the %s sound as you hear both words." % pair.position, 25)
 _show_pair(pair)
 listen = _button(body, "Hear both words  ·  L / Y", _toggle_guide_pair.bind(pair))
 listen.grab_focus()
 _button(body, "Practice this pair", _start_round.bind("pairs", index))

func _toggle_guide_pair(pair: Dictionary) -> void:
 if paired_button == listen:
  _stop_paired_playback()
  return
 var first: String = pair.pair_words[0].word
 var second: String = pair.pair_words[1].word
 _play_reference_pair(listen, first, second, first, second)

func _read_story(index: int) -> void:
 selected = index
 var story: Dictionary = curriculum.stories[index]
 story_audio_used = false
 _begin_screen("story", "Story Trail  /  " + str(story.title))
 _label(body, "Read aloud at your own pace.", 24)
 if story.has("unit"):
  _label(body, story.focus, 19, MINT)
 if story.has("meaning_term"):
  _label(body, "Work out the term from the report, then choose the line that supports your meaning.", 18)
 _story_passage(story)
 listen = _button(body, "Hear story  ·  L / Y", _play_story.bind(story))
 _button(body, "Answer questions", _start_round.bind("story", index)).grab_focus()

func _story_passage(story: Dictionary) -> void:
 var longer: bool = story.sentences.size() > 4
 if longer:
  body.add_theme_constant_override("separation", 8)
 var card := PanelContainer.new()
 card.add_theme_stylebox_override("panel", _surface("#203d3c", "#587f71", 1, 10 if longer else 16))
 body.add_child(card)
 var lines := VBoxContainer.new()
 lines.add_theme_constant_override("separation", 0 if longer else 2)
 card.add_child(lines)
 var font_size := 20 if longer else 25
 for index in story.sentences.size():
  var sentence: String = story.sentences[index]
  if story.has("meaning_term"):
   sentence = "%s · %s" % [Curriculum.story_line_label(index), sentence]
  story_lines.append(_label(lines, sentence, font_size))
 _record_course_print(" ".join(story.sentences))

func _play_story(story: Dictionary) -> void:
 _stop_paired_playback()
 if _speak_reference(Curriculum.story_speech(story), story.id):
  story_audio_used = true
  assisted = true

func _checkpoint_index() -> int:
 return _lesson_index(str(journal.checkpoint.get("lesson", "")))

func _lesson_index(id: String) -> int:
 return Journal.lesson_index(curriculum.lessons, id)

func _start_sort(index: int, from_lesson := -1) -> void:
 sort_lesson = from_lesson
 _start_round("sort", index)

func _start_round(kind: String, index: int, resume := false, study_focus := false) -> void:
 selected = index
 from_study_focus = study_focus
 pair_practice_position = ""
 pair_review_indices.clear()
 _begin_round(kind, curriculum.questions(kind, index), resume)

func review_report(story_id: String, steps: Array[String]) -> void:
 var index := Journal.lesson_index(curriculum.stories, story_id)
 if index < 0:
  return
 var questions := curriculum.questions("story", index)
 var review := questions.filter(func(task: Dictionary) -> bool: return task.get("report_step", "") in steps)
 if review.is_empty():
  return
 selected = index
 story_audio_used = false
 _begin_round("story_review", review)

func _start_pair_position(position: String) -> void:
 selected = Curriculum.MIXED_SOUND_PAIRS
 pair_practice_position = position
 pair_review_indices.clear()
 _begin_round("pairs", curriculum.sound_pair_questions(curriculum.sound_pair_indices(position)))

func _start_pair_review(indices: Array[int]) -> void:
 pair_review_indices = indices.duplicate()
 _begin_round("pairs", curriculum.sound_pair_questions(pair_review_indices))

func _start_dictation_retry(questions: Array[Dictionary]) -> void:
 _begin_round("longer_dictation", questions, false, true)

func _begin_round(kind: String, questions: Array[Dictionary], resume := false, retry_dictation := false,
  keep_speech_takes := false) -> void:
 round_questions = questions
 is_dictation_retry = retry_dictation
 dictation_to_retry.clear()
 pairs_to_review.clear()
 report_review_steps.clear()
 if round_questions.is_empty():
  _hub()
  return
 cursor = 0
 correct = 0
 independent = 0
 decode_compared = 0
 placement_rows.clear()
 sound_check_rows.clear()
 spelling_check_rows.clear()
 assisted = false
 if resume:
  cursor = clampi(int(journal.checkpoint.get("cursor", 0)), 0, round_questions.size() - 1)
  correct = clampi(int(journal.checkpoint.get("correct", 0)), 0, cursor)
  independent = clampi(int(journal.checkpoint.get("independent", 0)), 0, correct)
  assisted = bool(journal.checkpoint.get("assisted", false))
 _question(kind, DecodeDisplay.WORD, -1, keep_speech_takes)

func _question(kind: String, decode_display := DecodeDisplay.WORD, review_part := -1, keep_takes := false) -> void:
 var task := round_questions[cursor]
 var subtitle: String = TITLES[kind]
 if kind == "syllables":
  subtitle += "  /  " + str(curriculum.syllable_sets[selected].title)
 elif kind == "longer_dictation":
  subtitle = _longer_dictation_title()
 elif kind == "word_workshop":
  subtitle += "  /  " + str(curriculum.workshop_sets[selected].title)
 elif kind == "word_choices":
  subtitle += "  /  " + str(curriculum.word_choice_sets[selected].title)
 elif kind in ["story", "story_review"]:
  subtitle += "  /  " + str(curriculum.stories[selected].title)
 elif kind == "sort":
  subtitle += "  /  " + str(curriculum.sort_sets[selected].title)
 elif kind == "pairs":
  if not pair_review_indices.is_empty():
   subtitle += "  /  Review"
  elif not pair_practice_position.is_empty():
   subtitle += "  /  %s sounds" % pair_practice_position.capitalize()
  elif selected == Curriculum.MIXED_SOUND_PAIRS:
   subtitle += "  /  Mixed round"
  else:
   subtitle += "  /  %s sound" % str(task.position).capitalize()
 elif kind not in ["placement", "sound_check", "spelling_check"]:
  subtitle += "  /  " + str(curriculum.lessons[task.lesson].title)
 _begin_screen(kind, subtitle, false, keep_takes)
 if kind in ["sound_check", "spelling_check"]:
  back_button.text = "Checks"
 revealed = false
 selected_tiles.clear()
 if kind == "placement":
  _label(body, "Pattern %d of %d · Word %d" % [task.lesson + 1, curriculum.starter_lessons.size(), task.probe_index + 1], 17, MINT)
 else:
  _label(body, "Exercise %d of %d" % [cursor + 1, round_questions.size()], 17, MINT)
 if task.kind == "decode":
  _decode_question(task, decode_display, review_part)
  return
 if task.kind == "story":
  if kind == "story_review":
   _label(body, "Review a report you already read. Take your time and look for a clue in the text.", 19, MINT)
  _story_question(task)
  return
 if task.kind == "speak":
  _speaking_question(task)
  return
 var prompt := "Which word did you hear?"
 if task.kind == "build":
  prompt = "Build the word you hear."
 elif task.kind == "segment":
  prompt = "Listen, then add one box per sound."
 elif kind == "word_workshop":
  prompt = "Join the parts to make a word that fits the sentence."
 elif kind == "word_choices":
  prompt = "Choose the related word that fits the sentence."
 elif task.kind == "dictation":
  prompt = "Listen to the word. Think about its parts, then spell it." if kind == "longer_dictation" else "Listen, say the word, then spell it."
 elif task.kind == "pairs":
  prompt = "Listen to the word, then choose its spelling."
 elif task.kind == "sort":
  prompt = "Read the sentence. Which spelling fits?" if task.has("sentence") else (
   "Which vowel team spells the %s you hear?" % curriculum.sort_sets[selected].vowel)
 var instruction := _label(body, prompt, 29)
 if task.kind == "pairs":
  instruction.name = "SoundPairPrompt"
 var replay_label := "Listen  ·  F6 / Y" if task.kind == "dictation" else "Listen  ·  L / Y"
 var printed := PackedStringArray()
 if kind == "word_workshop":
  _label(body, task.part_prompt, 36, GOLD)
  printed.append(task.part_prompt)
 if task.has("sentence"):
  sort_sentence = _label(body, task.sentence, 26, GOLD)
  if kind == "longer_dictation":
   replay_label = "Hear word and sentence  ·  F6 / Y"
  elif kind == "word_workshop":
   replay_label = "Hear the prompt  ·  F6 / Y"
  elif kind == "word_choices":
   replay_label = "Hear the sentence and choices  ·  L / Y"
  else:
   replay_label = "Hear the missing word  ·  L / Y"
  printed.append(task.sentence)
 var replay := _play.bind(task.get("audio", task.word), task.get("speech", task.word))
 if kind == "word_choices":
  replay = _hear_word_choices.bind(task.speech)
 listen = _button(body, replay_label, replay)
 listen.grab_focus()
 if task.kind == "build":
  built_word = _label(body, "□ ".repeat(task.tiles.size()).strip_edges(), 34, GOLD)
  tile_bar = _row(body)
  for i in task.choices.size():
   var button := _button(tile_bar, task.choices[i], _add_tile.bind(i))
   button.size_flags_horizontal = SIZE_EXPAND_FILL
   button.add_theme_font_size_override("font_size", 26)
  var actions := _row(body)
  undo_tile = _button(actions, "Undo tile", _remove_tile)
  undo_tile.disabled = true
  check_word = _button(actions, "Check word", _check_tiles)
  check_word.disabled = true
 elif task.kind == "segment":
  sound_prompt = instruction
  _build_sound_box_controls()
 elif task.kind == "dictation":
  dictation_input = DictationInput.new()
  if kind == "spelling_check":
   dictation_input.submit_label = "Submit spelling"
  dictation_input.submitted.connect(_answer)
  body.add_child(dictation_input)
 else:
  var choices := _row(body)
  if task.kind == "pairs":
   choices.name = "SoundPairChoices"
  for word in task.choices:
   printed.append(word)
   var pick := _button(choices, word, _answer.bind(word))
   pick.size_flags_horizontal = SIZE_EXPAND_FILL
   pick.add_theme_font_size_override("font_size", 25 if kind == "word_choices" else 30)
   pick.custom_minimum_size.y = 70
   if kind == "word_choices" and choices.get_child_count() == 1:
    pick.grab_focus()
   if kind == "crossing":
    pick.add_theme_stylebox_override("normal", _surface("#2b5141", "#78a384", 2, 15))
    pick.add_theme_stylebox_override("hover", _surface("#396d4a", "#a8e1c0", 2, 15))
 feedback = _label(body, "", 20, MINT)
 question_controls = _row(body)
 if kind not in ["placement", "sound_check", "spelling_check"]:
  var clue: String
  if kind == "sort":
   clue = task.get("hint", "Say the word slowly. Do you hear any sounds after %s?" % curriculum.sort_sets[selected].vowel)
  elif kind == "pairs":
   clue = "Listen for the %s sound." % task.position
  elif kind in ["longer_dictation", "word_workshop", "word_choices"]:
   clue = task.hint
  else:
   clue = task.get("hint", curriculum.lessons[task.lesson].rule)
  _button(question_controls, "Hint", _hint.bind(clue))
 _button(question_controls, "Skip", _skip)
 if task.kind == "dictation" and kind != "spelling_check":
  reveal_spelling = _button(question_controls, "Show spelling", _finish_dictation.bind(false))
  reveal_spelling.hide()
 if journal.course.record_exposure(" ".join(printed)) and kind != "lesson":
  _save_progress()
 _checkpoint()

func _speaking_question(task: Dictionary) -> void:
 var focus: PackedInt32Array = task.focus
 var has_parts: bool = not task.spelling.is_empty()
 var instruction := "Say the gold sound, then say the whole word." if has_parts else "Say the whole word."
 if focus.size() > 1:
  instruction = "Say the gold sounds together, then say the whole word."
 _label(body, instruction, 27)
 var spelling := _row(body)
 spelling.name = "SpokenWord"
 if not has_parts:
  _label(spelling, task.word, 38, GOLD)
 for index in task.spelling.size():
  var target: bool = index in focus
  _add_sound_visual(spelling, task.spelling[index], task.phones[index] if target else "",
   GOLD if target else Color("#e3ece7"))
 if not task.silent.is_empty():
  var silent := _label(spelling, "%s · silent" % task.silent, 17, MINT)
  silent.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
  silent.autowrap_mode = TextServer.AUTOWRAP_OFF
 _label(body, task.cue, 21, MINT)
 listen = _button(body, "Listen to %s · L / Y" % task.word, _play.bind(task.word))
 listen.grab_focus()
 _show_speech_recap()
 var resume := func() -> void:
  var keep_take := microphone.recording != null and analysis_target == str(task.word)
  _question("speak", DecodeDisplay.WORD, -1, keep_take)
 _speech_take_actions(_speech.bind(selected, task.word, resume), _question.bind("speak"))
 _button(body, "Finish practice" if cursor + 1 == round_questions.size() else "Next word", _advance)
 _record_course_print(task.word)

func _story_question(task: Dictionary) -> void:
 var story: Dictionary = curriculum.stories[selected]
 assisted = story_audio_used
 _story_passage(story)
 _label(body, task.prompt, 24, GOLD)
 var choices := _row(body)
 for choice: String in task.choices:
  var option := _button(choices, choice, _answer.bind(choice))
  option.size_flags_horizontal = SIZE_EXPAND_FILL
  if choices.get_child_count() == 1:
   option.grab_focus()
 feedback = _label(body, "", 19, MINT)
 var actions := _row(body)
 _button(actions, "Hint", func() -> void:
  _hint(task.hint)
  if task.has("report_step"):
   _record_course_print(task.hint)
  else:
   _mark_story_clues(task.evidence)
 )
 listen = _button(actions, "Hear story  ·  L / Y", _play_story.bind(story))
 _button(actions, "Skip", _skip)
 _record_course_print(task.prompt + " " + " ".join(task.choices))

func _mark_story_clues(evidence: PackedInt32Array) -> void:
 for index in evidence:
  story_lines[index].add_theme_color_override("font_color", GOLD)

func _decode_question(task: Dictionary, display: DecodeDisplay, review_part: int) -> void:
 var syllables := task.has("syllables")
 var prompt := "Read the word aloud. Look for parts you can sound out." if syllables else "Sound out this made-up word. Then say it as one word."
 var instruction := _label(body, prompt, 24)
 var word := _label(body, task.word, 52, GOLD)
 word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 _record_course_print(task.word)
 var groups := _row(body)
 groups.alignment = BoxContainer.ALIGNMENT_CENTER
 if review_part >= 0:
  var review := _label(body, _decode_review_prompt(task, review_part), 22, MINT)
  review.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 var actions := _row(body)
 var cue: String = task.get("cue", "")
 var hint_label := "Show syllables" if syllables else "Show letter groups"
 var show_parts := func() -> void:
  _decode_groups(groups, task, false, review_part)
  if not cue.is_empty():
   instruction.text = cue
  else:
   instruction.text = "Read each syllable. Then join them into a word." if syllables else "Say the sounds from left to right. Then blend them."
  listen.grab_focus()
 _button(actions, hint_label, show_parts)
 var continue_reading: Button
 if not cue.is_empty():
  continue_reading = _button(actions, "Read it · Continue", _advance)
 _button(actions, "Skip", _skip)
 var show_reference := func() -> void:
  _decode_groups(groups, task, true, review_part)
  instruction.text = "Compare with the reference. Try saying the word again."
  actions.hide()
  _button(body, "Next word", _advance).grab_focus()
 var has_lab: bool = mode == "syllables" and curriculum.syllable_sets[selected].has("course_lesson")
 listen = _button(body, "Hear and compare  ·  L / Y", func() -> void:
  var played := _play(task.word)
  if not revealed and (not has_lab or (played and not AudioServer.is_bus_mute(0))):
   revealed = true
   decode_compared += 1
   show_reference.call()
 )
 if has_lab:
  _show_speech_recap()
  var open_lab := func() -> void:
   var had_take: bool = microphone.recording != null
   var resume := _resume_decode.bind(review_part, had_take, groups.get_child_count() > 0, from_arcade, from_study_focus)
   _speech(-1, task.word, resume, task, review_part)
  var clear_takes := func() -> void:
   _question("syllables", _decode_display_for(groups.get_child_count() > 0), review_part)
  _speech_take_actions(open_lab, clear_takes)
 if display == DecodeDisplay.REFERENCE:
  revealed = true
  show_reference.call()
 elif display == DecodeDisplay.PARTS:
  show_parts.call()
 elif continue_reading == null:
  listen.grab_focus()
 else:
  continue_reading.grab_focus()

func _decode_review_prompt(task: Dictionary, part: int) -> String:
 return "Practice “%s”, then say the whole word." % task.syllables[part].word

func _decode_display_for(parts_open: bool) -> DecodeDisplay:
 return DecodeDisplay.REFERENCE if revealed else (DecodeDisplay.PARTS if parts_open else DecodeDisplay.WORD)

func _resume_decode(suggested_part: int, review_requested: bool, previous_part: int, had_take: bool,
  parts_open: bool, was_arcade: bool, was_study_focus: bool) -> void:
 var review_part := suggested_part if suggested_part >= 0 else previous_part
 var guide := body.get_node("SpeechSoundGuide") as Control
 var show_parts := parts_open or guide.visible or review_part >= 0
 from_arcade = was_arcade
 from_study_focus = was_study_focus
 _question("syllables", _decode_display_for(show_parts), review_part, review_requested or had_take)

func _decode_groups(row: HBoxContainer, task: Dictionary, with_phones: bool, review_part := -1) -> void:
 if not task.has("syllables"):
  _spellings_for(row, task, with_phones)
  return
 _clear_sound_visuals(row)
 row.add_theme_constant_override("separation", 22)
 for part in task.syllables.size():
  var syllable: Dictionary = task.syllables[part]
  var column := VBoxContainer.new()
  row.add_child(column)
  if syllable.has("role"):
   var role := _label(column, syllable.role, 17, MINT)
   role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
   role.autowrap_mode = TextServer.AUTOWRAP_OFF
  var heading := _label(column, syllable.word, 30, MINT if part == review_part else GOLD)
  heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  heading.autowrap_mode = TextServer.AUTOWRAP_OFF
  if with_phones:
   _spellings_for(_row(column), syllable)

func _build_sound_box_controls() -> void:
 sound_count = 0
 sound_boxes = _row(body)
 sound_boxes.name = "SoundBoxes"
 sound_boxes.custom_minimum_size.y = 84
 sound_count_label = _label(body, "", 17, MINT)
 var actions := _row(body)
 add_sound = _button(actions, "Add sound  ·  Space / X", _add_sound_box)
 undo_sound = _button(actions, "Undo sound", _undo_sound_box)
 check_sounds = _button(actions, "Check sounds", _check_sound_boxes)
 _update_sound_controls()

func _add_sound_box() -> void:
 if not revealed and sound_count < MAX_SOUND_BOXES:
  sound_count += 1
  _add_sound_visual(sound_boxes, "●")
  _update_sound_controls()

func _undo_sound_box() -> void:
 if revealed or sound_count == 0:
  return
 sound_count -= 1
 var last := sound_boxes.get_child(sound_count)
 sound_boxes.remove_child(last)
 last.queue_free()
 var focus_was_undo := undo_sound.has_focus()
 _update_sound_controls()
 if sound_count == 0 and focus_was_undo:
  add_sound.grab_focus()

func _update_sound_controls() -> void:
 sound_count_label.text = "%d %s marked" % [sound_count, "sound" if sound_count == 1 else "sounds"]
 add_sound.disabled = sound_count == MAX_SOUND_BOXES
 undo_sound.disabled = sound_count == 0
 check_sounds.disabled = sound_count == 0

func _check_sound_boxes() -> void:
 var phones: PackedStringArray = round_questions[cursor].phones
 if sound_count > 0:
  if mode == "sound_check":
   _record_sound_count(sound_count)
  else:
   _grade(sound_count == phones.size())

func _add_sound_visual(row: HBoxContainer, spelling: String, phoneme := "", spelling_color := GOLD) -> void:
 var box := PanelContainer.new()
 box.custom_minimum_size = Vector2(80, 80)
 box.add_theme_stylebox_override("panel", _surface("#203d3c", "#678c7b", 1, 10))
 row.add_child(box)
 var column := VBoxContainer.new()
 box.add_child(column)
 column.alignment = BoxContainer.ALIGNMENT_CENTER
 _label(column, spelling, 26, spelling_color).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 if not phoneme.is_empty():
  _label(column, "/%s/" % phoneme, 16, MINT).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _show_sound_mapping(task: Dictionary) -> void:
 _spellings_for(sound_boxes, task)
 sound_prompt.text = "The sounds in %s" % task.word
 sound_count_label.text = "%d sounds" % task.phones.size()
 add_sound.get_parent().hide()
 question_controls.hide()

func _clear_sound_visuals(row: HBoxContainer) -> void:
 for child in row.get_children():
  row.remove_child(child)
  child.queue_free()

func _spellings_for(row: HBoxContainer, task: Dictionary, with_phones := true) -> void:
 _clear_sound_visuals(row)
 for index in task.phones.size():
  _add_sound_visual(row, task.spelling[index], task.phones[index] if with_phones else "")
 if not task.silent.is_empty():
  var silent := _label(row, "%s · silent" % task.silent, 17, MINT)
  silent.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
  silent.autowrap_mode = TextServer.AUTOWRAP_OFF

func _play(word: String, spoken_text := "") -> bool:
 _stop_paired_playback()
 return _speak_reference(word if spoken_text.is_empty() else spoken_text, word, mode == "decode")

func _hear_word_choices(spoken: String) -> void:
 _stop_paired_playback()
 if _speak_reference(spoken, "") and not revealed:
  assisted = true

func _speak_reference(text: String, fallback_word: String, exact := false) -> bool:
 microphone.stop_playback()
 audio_reference.slower = journal.slower_voice
 var started := audio_reference.speak(text, fallback_word, exact)
 _playback_status(started)
 return started

func _play_pair_item(item: Variant) -> bool:
 if item is String:
  var started := _speak_reference(item, item)
  if started and not AudioServer.is_bus_mute(0) and mode == "speech" and speech_reading_mode == "syllables" and not revealed and speech_reading_task.get("word") == item:
   revealed = true
   decode_compared += 1
  return started
 if not item is AudioStream:
  return false
 microphone.stop_playback()
 audio_reference.stop_reference()
 audio_reference.stream = item
 audio_reference.play()
 _playback_status(true)
 return true

func _playback_status(started: bool) -> void:
 if AudioServer.is_bus_mute(0):
  footer.text = "Game audio is muted. Close the outpost and press M to unmute."
 elif not started:
  footer.text = "Speech is unavailable. An English system voice can read this prompt."

func _add_tile(index: int) -> void:
 if not index in selected_tiles and selected_tiles.size() < round_questions[cursor].tiles.size():
  selected_tiles.append(index)
  _show_tiles()

func _remove_tile() -> void:
 if not selected_tiles.is_empty():
  selected_tiles.pop_back()
  _show_tiles()

func _show_tiles() -> void:
 var task := round_questions[cursor]
 var letters: Array[String] = []
 for index in selected_tiles:
  letters.append(task.choices[index])
 for blank in range(letters.size(), task.tiles.size()):
  letters.append("□")
 built_word.text = "  ".join(letters)
 for index in tile_bar.get_child_count():
  var button: Button = tile_bar.get_child(index)
  button.disabled = index in selected_tiles or selected_tiles.size() == task.tiles.size()
 undo_tile.disabled = selected_tiles.is_empty()
 check_word.disabled = selected_tiles.size() != task.tiles.size()
 if not check_word.disabled:
  check_word.grab_focus()
 else:
  for child in tile_bar.get_children():
   if not child.disabled:
    child.grab_focus()
    break

func _check_tiles() -> void:
 var task := round_questions[cursor]
 var spelling := ""
 for index in selected_tiles:
  spelling += task.choices[index]
 _answer(spelling)

func _hint(rule: String) -> void:
 if not revealed:
  feedback.text = rule
  assisted = true
  _remember_report_step()
  if mode in ["longer_dictation", "word_workshop", "word_choices"]:
   _record_course_print(rule)
  _checkpoint()

func _answer(word: String) -> void:
 if mode == "spelling_check":
  _record_spelling(word)
  return
 var task := round_questions[cursor]
 var is_correct: bool = word == task.get("answer", task.word)
 if mode == "placement":
  _placement_answer("matched" if is_correct else "missed")
 else:
  _grade(is_correct)

func _grade(is_correct: bool) -> void:
 if revealed:
  return
 var task := round_questions[cursor]
 if task.kind == "dictation":
  if not is_correct:
   if mode == "word_workshop":
    feedback.text = "Check how the base and affix meet. Keep the parts that stay the same."
   elif mode == "longer_dictation":
    feedback.text = "Listen again. Check the spelling of each part, then try the whole word."
   else:
    feedback.text = "Listen again, then check one sound at a time."
   assisted = true
   reveal_spelling.show()
   dictation_input.focus_for_retry()
   return
 if not is_correct:
  if task.kind == "story":
   _hint(task.hint if task.has("report_step") else "Look back at the story and try again.")
   if task.has("report_step"):
    _record_course_print(task.hint)
   return
  if task.kind == "word_choices":
   _hint(task.hint)
   return
  var retry := "Listen again. Try another spelling."
  if task.kind == "segment":
   retry = "Listen again and tap once for each sound you hear."
  elif task.kind == "sort":
   retry = "Read the sentence again. Which word fits?" if sort_sentence != null else (
    "Listen again. Where do you hear %s?" % curriculum.sort_sets[selected].vowel)
  feedback.text = retry
  assisted = true
  _checkpoint()
  listen.grab_focus()
  return
 correct += 1
 if not assisted:
  independent += 1
 if task.kind == "dictation":
  _finish_dictation(true)
  return
 revealed = true
 if task.kind == "segment":
  _show_sound_mapping(task)
  feedback.text = "Listen again and say each sound in order."
 elif task.kind == "story":
  if task.get("report_step") == "meaning":
   feedback.text = ("That meaning fits. Say what in the report helped you work it out." if mode == "story_review"
    else "That meaning fits. Now find the line that supports it.")
  else:
   _mark_story_clues(task.evidence)
   if task.get("report_step") == "clue":
    feedback.text = task.evidence_text
    _record_course_print(task.evidence_text)
   elif task.evidence.size() > 1:
    feedback.text = "Say how the highlighted clues support your answer."
   else:
    feedback.text = "You found it. " + str(task.evidence_text)
 elif task.kind == "word_choices":
  sort_sentence.text = task.sentence.replace("___", task.word)
  feedback.text = task.explain
  question_controls.hide()
  _record_course_print(task.explain)
 elif task.kind == "sort":
  var course: Dictionary = curriculum.sort_sets[selected]
  if sort_sentence != null:
   sort_sentence.text = task.sentence.replace("___", task.word)
   feedback.text = "Both choices sound alike. Read the completed sentence aloud."
  else:
   var position := "The word ends with %s." if task.spelling.back() == task.team else "You hear another sound after %s."
   feedback.text = position % course.vowel
  question_controls.hide()
  var spelling := _row(body)
  for group: String in task.spelling:
   _add_sound_visual(spelling, group, course.sound if group == task.team else "", GOLD if group == task.team else Color.WHITE)
 elif task.kind == "pairs":
  var pair_prompt := body.get_node("SoundPairPrompt") as Label
  pair_prompt.text = "Compare the two words."
  listen.text = "Replay prompt  ·  L / Y"
  feedback.text = "You heard %s. The %s sound changes." % [task.word, task.position]
  body.get_node("SoundPairChoices").hide()
  question_controls.hide()
 else:
  feedback.text = "That's right. The word is " + str(task.word) + "."
 for child in body.find_children("*", "Button", true, false):
  if child != listen:
   child.disabled = true
 if task.kind == "pairs":
  _show_pair(task)
 elif task.kind != "story":
  _record_course_print(task.word)
 var continue_row: Control = body
 if task.kind == "story":
  continue_row = listen.get_parent()
  for control in continue_row.get_children():
   if control != listen:
    control.hide()
 _button(continue_row, "Continue", _advance).grab_focus()

func _show_pair(task: Dictionary) -> void:
 var comparison := _row(body)
 comparison.name = "SoundPairComparison"
 var examples := PackedStringArray()
 for entry: Dictionary in task.pair_words:
  var column := VBoxContainer.new()
  column.size_flags_horizontal = SIZE_EXPAND_FILL
  comparison.add_child(column)
  _button(column, "Hear %s" % entry.word, _play.bind(entry.word))
  examples.append(entry.word)
  var sounds := _row(column)
  sounds.alignment = BoxContainer.ALIGNMENT_CENTER
  for index in entry.spelling.size():
   _add_sound_visual(sounds, entry.spelling[index], entry.phones[index],
    GOLD if index == task.contrast else Color.WHITE)
 var note: String = task.note
 if not note.is_empty():
  _label(body, note, 17, MINT)
 _record_course_print(" ".join(examples))

func _finish_dictation(solved: bool) -> void:
 if revealed:
  return
 assisted = assisted or not solved
 revealed = true
 var task := round_questions[cursor]
 var wording := "That's right. The word is %s." if solved else "The word is %s."
 var result := wording % task.word
 var draft := dictation_input.entry.text.strip_edges()
 if not solved and not draft.is_empty():
  result += "\nYou typed %s." % draft
 if mode == "longer_dictation":
  _longer_dictation_result(result)
  _record_course_print(task.explain)
  _record_course_print(task.word)
  return
 feedback.text = result
 dictation_input.hide()
 dictation_input = null
 question_controls.hide()
 if mode == "word_workshop":
  sort_sentence.text = task.sentence.replace("___", task.word)
  _label(body, task.explain, 20, MINT)
  _record_course_print(task.explain)
 else:
  _spellings_for(_row(body), task)
 _button(body, "Continue", _advance).grab_focus()
 _record_course_print(task.word)

func _longer_dictation_title() -> String:
 var heading: String = "Spelling retry" if is_dictation_retry else TITLES.longer_dictation
 return "%s  /  %s" % [heading, curriculum.longer_spelling_sets[selected].title]

func _longer_dictation_result(result: String, keep_takes := false) -> void:
 var task := round_questions[cursor]
 _begin_screen("longer_dictation", _longer_dictation_title(), false, keep_takes)
 revealed = true
 _label(body, "Exercise %d of %d" % [cursor + 1, round_questions.size()], 17, MINT)
 sort_sentence = _label(body, task.sentence.replace("___", task.word), 26, GOLD)
 listen = _button(body, "Hear word and sentence  ·  F6 / Y", _play.bind(task.word, task.speech))
 feedback = _label(body, result, 20, MINT)
 _decode_groups(_row(body), task, false)
 _label(body, task.explain, 18, MINT)
 _show_speech_recap()
 if not task.phones.is_empty():
  _speech_take_actions(_record_dictation_word.bind(result), _longer_dictation_result.bind(result))
 _button(body, "Continue", _advance).grab_focus()

func _record_dictation_word(result: String) -> void:
 var task := round_questions[cursor]
 var was_arcade := from_arcade
 var was_study_focus := from_study_focus
 var resume := func() -> void:
  from_arcade = was_arcade
  from_study_focus = was_study_focus
  _longer_dictation_result(result, true)
 _speech(-1, task.word, resume, task)

func _skip() -> void:
 if mode == "spelling_check":
  _record_spelling("")
  return
 if mode == "sound_check":
  _record_sound_count(-1)
  return
 if mode == "placement":
  _placement_answer("skipped")
  return
 _advance()

func _record_spelling(attempt: String) -> void:
 var task := round_questions[cursor]
 spelling_check_rows.append({"word":task.word, "lesson":curriculum.lessons[task.lesson].id, "attempt":attempt})
 _advance()

func _record_sound_count(marked: int) -> void:
 var task := round_questions[cursor]
 sound_check_rows.append({"word":task.word, "lesson":curriculum.lessons[task.lesson].id,
  "marked":marked, "expected":task.phones.size()})
 _advance()

func _placement_answer(outcome: String) -> void:
 var lesson_index: int = round_questions[cursor].lesson
 var id: String = curriculum.lessons[lesson_index].id
 var result: Dictionary = placement_rows.get(id, {"matched":0, "missed":0, "skipped":0})
 result[outcome] += 1
 placement_rows[id] = result
 # Two agreeing answers settle this pattern. The third is only a tie-breaker.
 if result[outcome] >= Journal.PLACEMENT_AGREEMENT and outcome != "skipped":
  var next := cursor + 1
  if next < round_questions.size() and round_questions[next].lesson == lesson_index:
   cursor = next
 _advance()

func _remember_report_step() -> void:
 if mode != "story":
  return
 var step: String = round_questions[cursor].get("report_step", "")
 if not step.is_empty() and step not in report_review_steps:
  report_review_steps.append(step)

func _advance() -> void:
 var kind := mode
 if not revealed:
  _remember_report_step()
 if kind == "pairs" and (assisted or not revealed):
  var pair_index: int = round_questions[cursor].pair_index
  if pair_index not in pairs_to_review:
   pairs_to_review.append(pair_index)
 if kind == "longer_dictation" and (assisted or not revealed):
  dictation_to_retry.append(round_questions[cursor])
 cursor += 1
 assisted = false
 if cursor < round_questions.size():
  _question(kind)
 else:
  _finish(kind)

func _checkpoint() -> void:
 if mode == "lesson":
  journal.checkpoint = {
   "lesson":curriculum.lessons[selected].id, "cursor":cursor,
   "correct":correct, "independent":independent, "assisted":assisted
  }
  _save_progress()

func _story_result_navigation(preferred: Button = null) -> void:
 var story: Dictionary = curriculum.stories[selected]
 var story_id: String = story.id
 var follow_up := curriculum.stories.find_custom(func(candidate: Dictionary) -> bool:
  return candidate.get("follow_up_for", "") == story_id)
 if follow_up >= 0:
  var practice := _button(body, "Try a new report · " + str(curriculum.stories[follow_up].title),
   _play_arcade.bind("story", follow_up, true))
  if preferred == null:
   preferred = practice
 if story.has("meaning_term"):
  var spelling := curriculum.longer_spelling_sets.find_custom(func(course: Dictionary) -> bool:
   return course.get("course_lesson", "") == story.course_lesson)
  if spelling >= 0:
   _button(body, "Spell related words", _play_arcade.bind("longer_dictation", spelling))
 var next_story := _button(body, "Read next story", _play_arcade.bind("story", -1, true))
 _button(body, "Choose another story", _arcade_levels.bind("story", true))
 (preferred if preferred != null else next_story).grab_focus()

func _dictation_result_navigation() -> void:
 var retry: Button
 if not dictation_to_retry.is_empty():
  var count := dictation_to_retry.size()
  var caption := "Retry 1 word" if count == 1 else "Retry %d words" % count
  retry = _button(body, caption, _start_dictation_retry.bind(dictation_to_retry.duplicate()))
 var course: Dictionary = curriculum.longer_spelling_sets[selected]
 if course.has("course_lesson"):
  var report := curriculum.stories.find_custom(func(story: Dictionary) -> bool:
   return story.has("meaning_term") and not story.has("follow_up_for") and story.course_lesson == course.course_lesson)
  if report >= 0:
   _button(body, "Read a related report", _play_arcade.bind("story", report, true))
 var other_sets := _button(body, "Choose another spelling set", _arcade_levels.bind("dictation"))
 (retry if retry != null else other_sets).grab_focus()

func _finish(kind: String) -> void:
 if kind == "longer_dictation" and is_dictation_retry:
  _begin_screen(kind, "Spelling retry  /  " + str(curriculum.longer_spelling_sets[selected].title))
  _label(body, "Retry complete", 30, GOLD)
  _label(body, "%d of %d spelled on the first try without hints" % [independent, round_questions.size()])
  _dictation_result_navigation()
  _button(body, "Try the full set", _start_round.bind(kind, selected))
  return
 if kind == "story_review":
  _begin_screen(kind)
  _label(body, "Report review complete", 29, GOLD)
  _story_result_navigation()
  return
 if kind == "spelling_check":
  journal.finish_spelling_check(spelling_check_rows)
  _spelling_check_summary()
  _save_progress()
  return
 if kind == "sound_check":
  journal.finish_sound_count_check(sound_check_rows)
  _sound_check_summary()
  _save_progress()
  return
 if kind == "speak":
  _begin_screen(kind)
  _label(body, "Sound practice complete", 29, GOLD)
  _button(body, "Back to lesson", _introduction.bind(selected)).grab_focus()
  _button(body, "Practice again", _start_round.bind(kind, selected))
  return
 if kind == "pairs":
  _finish_sound_pairs()
  return
 if kind == "placement":
  journal.finish_placement(curriculum.starter_lessons, placement_rows)
  _placement_summary()
  _save_progress()
  return
 var previously_lit := lit_crystals()
 _begin_screen(kind)
 if kind in ["decode", "syllables"]:
  var course: Dictionary = curriculum.syllable_sets[selected] if kind == "syllables" else curriculum.lessons[selected]
  journal.record_decoding(course.id, decode_compared, round_questions.size(), _now())
  _label(body, "Trail complete", 29, GOLD)
  _label(body, "References opened for %d of %d words." % [decode_compared, round_questions.size()])
  var field_report := Journal.lesson_index(curriculum.stories, course.get("application_story", ""))
  if field_report >= 0:
   _button(body, "Read field report · " + str(curriculum.stories[field_report].title),
    _play_arcade.bind("story", field_report, true))
  if kind == "syllables" and not course.get("dictation", []).is_empty():
   _button(body, "Spell different words with this pattern", _play_arcade.bind("longer_dictation", selected))
  if from_study_focus:
   _button(body, "Back to Word Study Focus", _study_focus).grab_focus()
  else:
   _button(body, "Play next", _play_next_decode).grab_focus()
   _button(body, "Choose another set", _arcade_levels.bind("decode"))
  _button(body, "Read these words again", _start_round.bind(kind, selected, false, from_study_focus))
 elif kind == "story":
  var story: Dictionary = curriculum.stories[selected]
  var total := round_questions.size()
  journal.finish(story.id, kind, correct, independent, total, _now())
  _label(body, "Story complete", 29, GOLD)
  _label(body, "%d of %d answered  ·  %d on the first try without help" % [correct, total, independent])
  var review: Button
  if not report_review_steps.is_empty():
   var label := "Review the meaning" if report_review_steps.front() == "meaning" else "Review the evidence"
   if report_review_steps.size() > 1:
    label = "Review meaning and evidence"
   review = _button(body, label, review_report.bind(story.id, report_review_steps.duplicate()))
  _story_result_navigation(review)
  _button(body, "Read it again", _read_story.bind(selected))
 elif kind == "sort":
  var total := round_questions.size()
  journal.finish(curriculum.sort_sets[selected].id, kind, correct, independent, total, _now())
  _label(body, "Sort complete", 30, GOLD)
  _label(body, "%d of %d sorted  ·  %d on the first try without hints" % [correct, total, independent])
  _button(body, "Sort again", _start_round.bind(kind, selected)).grab_focus()
  if sort_lesson < 0:
   _button(body, "Play next", _play_arcade.bind("sort"))
  _button(body, "Back to lesson" if sort_lesson >= 0 else "Back to Practice Arcade", _back)
 else:
  if kind == "lesson":
   journal.checkpoint.clear()
  var total := round_questions.size()
  var goal_before := int(journal.practice_goal.get("completed", 0))
  var topic_id: String
  var activity := kind
  if kind == "longer_dictation":
   topic_id = curriculum.longer_spelling_id(selected)
   activity = "dictation"
  elif kind == "word_workshop":
   topic_id = curriculum.workshop_sets[selected].id
  elif kind == "word_choices":
   topic_id = curriculum.word_choice_sets[selected].id
  else:
   topic_id = curriculum.lessons[selected].id
  var reward := journal.finish(topic_id, activity, correct, independent, total, _now())
  balance.text = "%d fireflies" % journal.fireflies
  _label(body, "Round complete", 30, GOLD)
  _label(body, "%d of %d solved  ·  %d on the first try without hints" % [correct, total, independent])
  if reward > 0:
   _label(body, "+%d fireflies" % reward, 24, GOLD)
  if int(journal.practice_goal.get("completed", 0)) > goal_before:
   _label(body, _goal_status(), 20, MINT)
  if correct < total:
   _label(body, "You can revisit the pattern and try again.")
  if kind == "longer_dictation":
   _dictation_result_navigation()
  elif kind in ["word_workshop", "word_choices"]:
   _button(body, "Continue " + str(TITLES[kind]), _play_arcade.bind(kind)).grab_focus()
   _button(body, "Choose another word set", _arcade_levels.bind(kind))
   if kind == "word_choices":
    _button(body, "Try a subject field report", _play_subject_report)
  elif from_study_focus:
   _button(body, "Back to Word Study Focus", _study_focus).grab_focus()
  elif kind == "review":
   _button(body, "Review schedule", _review_schedule).grab_focus()
   _button(body, "Open Learning Center", _learning_center)
  else:
   _button(body, "Choose another pattern", _learning_center if kind == "lesson" else _arcade).grab_focus()
  _button(body, "Try this round again", _start_round.bind(kind, selected, false, from_study_focus))
 _save_progress()
 var lit := lit_crystals()
 for crystal: Dictionary in Journal.CRYSTALS:
  if crystal.id in lit and crystal.id not in previously_lit:
   _label(body, "%s crystal lit" % crystal.title, 20, Color(crystal.color))
 if lit.size() == Journal.CRYSTALS.size() and lit.size() > previously_lit.size():
  _label(body, "North footbridge restored · Lantern Lookout Cup earned!", 20, GOLD)
  _label(body, "Follow the path north and cross the bridge for fireworks.")
 practice_completed.emit()

func _play_subject_report() -> void:
 var reports := curriculum.stories.filter(func(story: Dictionary) -> bool:
  return story.has("meaning_term") and not story.has("follow_up_for"))
 if not reports.is_empty():
  var next := _next_arcade_topic(reports, "story")
  var index := Journal.lesson_index(curriculum.stories, reports[next].id)
  _play_arcade("story", index, true)

func _finish_sound_pairs() -> void:
 _begin_screen("pairs")
 var is_review := not pair_review_indices.is_empty()
 _label(body, "Review complete" if is_review else "Sound Pairs complete", 29, GOLD)
 _label(body, "%d of %d matched · %d on the first try without hints" % [correct, round_questions.size(), independent])
 if not pairs_to_review.is_empty():
  pairs_to_review.sort()
  var names := PackedStringArray()
  for index in pairs_to_review:
   var pair: Dictionary = curriculum.sound_pair(index)
   names.append("%s / %s" % [pair.pair_words[0].word, pair.pair_words[1].word])
  _label(body, " · ".join(names), 21, MINT)
  var caption := "Review 1 pair" if pairs_to_review.size() == 1 else "Review %d pairs" % pairs_to_review.size()
  _button(body, caption, _start_pair_review.bind(pairs_to_review.duplicate())).grab_focus()
 var restart := _start_round.bind("pairs", selected)
 if is_review:
  restart = _start_pair_review.bind(pair_review_indices.duplicate())
 elif not pair_practice_position.is_empty():
  restart = _start_pair_position.bind(pair_practice_position)
 var again := _button(body, "Play again", restart)
 if pairs_to_review.is_empty():
  again.grab_focus()
 var back_label := "Back to Sound Pairs" if selected == Curriculum.MIXED_SOUND_PAIRS else "Back to pair guide"
 _button(body, "Back to Practice Arcade" if from_arcade else back_label, _back)

func lit_crystals() -> Array[String]:
 return journal.lit_crystals(curriculum.lessons + curriculum.longer_spelling_topics(), curriculum.stories)

func _crystal_garden() -> void:
 _begin_screen("crystals")
 var lit := lit_crystals()
 _label(body, "%d of %d crystals lit" % [lit.size(), Journal.CRYSTALS.size()], 28, GOLD)
 for crystal: Dictionary in Journal.CRYSTALS:
  var active: bool = crystal.id in lit
  var tint := Color(crystal.color) if active else MINT
  var card := PanelContainer.new()
  card.add_theme_stylebox_override("panel", _surface("#203d3c", "#56776c", 1, 12))
  body.add_child(card)
  var text := VBoxContainer.new()
  card.add_child(text)
  var row := _row(text)
  _label(row, crystal.title, 21, tint).size_flags_horizontal = SIZE_EXPAND_FILL
  _label(row, "Lit" if active else "Dormant", 17, tint).autowrap_mode = TextServer.AUTOWRAP_OFF
  _label(text, crystal.goal, 17)
 var bridge := ("North footbridge restored. Cross it to visit your Lantern Lookout Cup."
  if lit.size() == Journal.CRYSTALS.size() else "Light all three crystals to restore the north footbridge and earn the Lantern Lookout Cup.")
 _label(body, bridge, 17, GOLD)
 _button(body, "Open Practice Arcade", _arcade).grab_focus()

func _progress_screen() -> void:
 _begin_screen("journal")
 var actions := _row(body)
 _button(actions, "Recent practice", _practice_history).grab_focus()
 _button(actions, "Review schedule", _review_schedule)
 _button(actions, "Open Learning Center", _learning_center)
 _button(actions, "Export CSVs", _export_progress)
 _button(body, "Practice goal", _goal_screen)
 _label(body, "Practice by pattern", 27, GOLD)
 for lesson in curriculum.lessons:
  var skill := journal.record(lesson.id)
  var total := int(skill.get("total", 0))
  var detail := "Ready to practice"
  if total > 0:
   detail = "%d%% first try · %d exercises" % [roundi(100.0 * float(skill.independent) / total), total]
  if skill.get("completed", false):
   detail += " · lesson complete"
   var due := int(skill.get("due", 0))
   if due > 0 and _now() >= due:
    detail += " · review due"
  _label(body, "%s  /  %s" % [lesson.title, detail], 17)
  for exercise in ["segment", "dictation"]:
   var practiced := int(skill.get(exercise + "_total", 0))
   if practiced > 0:
    var first_try := int(skill.get(exercise + "_independent", 0))
    _label(body, "%s · %d of %d first try" % [TITLES[exercise], first_try, practiced], 15, MINT)
  _decode_progress("Decode Trail", skill)
 for course: Dictionary in curriculum.sort_sets:
  var sort := journal.record(course.id)
  if int(sort.get("total", 0)) > 0:
   _label(body, "%s · %s · %d of %d first try" % [TITLES.sort, course.title, sort.independent, sort.total], 17, MINT)
 for course: Dictionary in curriculum.syllable_sets:
  _decode_progress(course.title, journal.record(course.id))
 for topic in curriculum.longer_spelling_topics():
  var recorded := journal.record(topic.id)
  if int(recorded.get("dictation_total", 0)) > 0:
   _label(body, "%s · %d of %d spellings first try" % [topic.title, recorded.dictation_independent,
    recorded.dictation_total], 17, MINT)
 for topic: Dictionary in curriculum.workshop_sets + curriculum.word_choice_sets:
  var recorded := journal.record(topic.id)
  if int(recorded.get("total", 0)) > 0:
   _label(body, "%s · %d of %d first try" % [topic.title, recorded.independent, recorded.total], 17, MINT)
 for story: Dictionary in curriculum.stories:
  var practice := journal.record(story.id)
  if int(practice.get("total", 0)) > 0:
   _label(body, "%s · %d of %d story questions first try" % [story.title, practice.independent, practice.total], 15, MINT)

func _goal_index() -> int:
 return _lesson_index(str(journal.practice_goal.get("topic", "")))

func _goal_status() -> String:
 var goal := journal.practice_goal
 if goal.completed >= goal.target:
  return "Practice goal complete"
 return "Practice goal · %d of %d rounds" % [goal.completed, goal.target]

func _goal_screen() -> void:
 var index := _goal_index()
 if index < 0:
  _goal_editor()
  return
 _begin_screen("goal")
 back_button.text = "Progress"
 var goal := journal.practice_goal
 var activity: String = goal.activity
 _label(body, _goal_status(), 28, GOLD)
 _label(body, "%s · %s" % [curriculum.lessons[index].title, TITLES[activity]], 22)
 _label(body, "Solve every prompt in a round to count it. You can use hints and retry.")
 var complete: bool = goal.completed >= goal.target
 _button(body, "Practice again" if complete else "Start goal practice", _start_round.bind(activity, index)).grab_focus()
 if activity in ["crossing", "forge"]:
  _button(body, "Start outpost course", func() -> void: world_practice_requested.emit(activity, index))
 var actions := _row(body)
 _button(actions, "Set a new goal", _goal_editor)
 _button(actions, "Remove goal", _remove_goal)

func _goal_editor() -> void:
 _begin_screen("goal_setup", "Practice Goal")
 var previous := _goal_index()
 back_button.text = "Practice Goal" if previous >= 0 else "Progress"
 _label(body, "Set a new practice goal" if previous >= 0 else "Set a practice goal", 28, GOLD)
 _label(body, "Pattern", 17, MINT)
 var pattern := _picker(body, previous if previous >= 0 else journal.suggested(curriculum.lessons, curriculum.starter_lessons.size(), _now()))
 pattern.name = "GoalPattern"
 pattern.grab_focus()
 _label(body, "Activity", 17, MINT)
 var activity := OptionButton.new()
 activity.custom_minimum_size.y = 43
 for kind: String in Journal.GOAL_ACTIVITIES:
  activity.add_item(TITLES[kind])
 activity.select(maxi(0, Journal.GOAL_ACTIVITIES.find(journal.practice_goal.get("activity", ""))))
 body.add_child(activity)
 _label(body, "Rounds to solve", 17, MINT)
 var rounds := OptionButton.new()
 rounds.name = "GoalRounds"
 rounds.custom_minimum_size.y = 43
 for count in range(1, Journal.GOAL_ROUND_LIMIT + 1):
  rounds.add_item(str(count), count)
 rounds.select(int(journal.practice_goal.get("target", 3)) - 1)
 body.add_child(rounds)
 _button(body, "Replace goal" if previous >= 0 else "Save goal", _save_goal.bind(pattern, activity, rounds))

func _save_goal(pattern: OptionButton, activity: OptionButton, rounds: OptionButton) -> void:
 journal.set_practice_goal(curriculum.lessons[pattern.selected].id,
  Journal.GOAL_ACTIVITIES[activity.selected], rounds.get_selected_id())
 _goal_screen()
 _save_progress()

func _remove_goal() -> void:
 journal.practice_goal.clear()
 _progress_screen()
 _save_progress()

func _export_progress(folder := "") -> void:
 _begin_screen("export")
 back_button.text = "Progress"
 var title := "Export practice data" if folder.is_empty() else "Practice export saved"
 _label(body, title, 27, GOLD)
 _label(body, "practice-totals.csv · Lifetime totals by practice topic.")
 _label(body, "recent-rounds.csv · Up to 50 completed rounds with dates in UTC.")
 if folder.is_empty():
  _label(body, "The files are saved locally in a new folder each time.")
  _button(body, "Save CSV files", _save_export).grab_focus()
 else:
  _label(body, folder, 16, MINT)
  _button(body, "Open export folder", _open_export_folder.bind(folder)).grab_focus()
  _button(body, "Save another copy", _save_export)

func _save_export() -> void:
 var save_path := Journal.SAVE_PATH if journal.path.is_empty() else journal.path
 var root := ProjectSettings.globalize_path(save_path).get_base_dir().path_join("echo-valley-exports")
 var report := PracticeExport.write(root, curriculum, journal, _now())
 if report.error == OK:
  _export_progress(report.path)
 else:
  footer.text = "Could not save the CSV files. %s" % error_string(report.error)

func _open_export_folder(folder: String) -> void:
 if OS.shell_open(folder) != OK:
  footer.text = "Could not open the file manager. Open the folder shown above."

func _practice_history(page := 0, go_back := false) -> void:
 _begin_screen("history")
 back_button.text = "Progress"
 var count := journal.recent_rounds.size()
 if count == 0:
  _label(body, "Finish a round to start your practice history.", 23)
  back_button.grab_focus()
  return
 var start := page * HISTORY_PAGE_SIZE
 var stop := mini(start + HISTORY_PAGE_SIZE, count)
 _label(body, "Rounds %d–%d of %d · Dates in UTC" % [start + 1, stop, count], 17, MINT)
 if count > HISTORY_PAGE_SIZE:
  var pages := _row(body)
  var previous := _button(pages, "Previous", _practice_history.bind(page - 1, true))
  previous.disabled = start == 0
  var next := _button(pages, "Next", _practice_history.bind(page + 1))
  next.disabled = stop == count
  if not previous.disabled and (go_back or next.disabled):
   previous.grab_focus()
  else:
   next.grab_focus()
 else:
  back_button.grab_focus()
 var names := {}
 for topics: Array in curriculum.topic_groups().values():
  for topic: Dictionary in topics:
   names[topic.id] = topic.title
 for item: Dictionary in journal.recent_rounds.slice(start, stop):
  var kind: String = item.get("activity", "")
  var topic: String = item.get("topic", "")
  var from_course: bool = item.get("in_world", false)
  var activity: String = TITLES.get(kind, "Practice")
  if kind == "lesson":
   activity = "Lesson"
  elif kind == "story" and from_course:
   activity = "Story Walk"
  var entry := VBoxContainer.new()
  body.add_child(entry)
  var header := _row(entry)
  _label(header, "%s · %s" % [activity, names.get(topic, topic)], 20).size_flags_horizontal = SIZE_EXPAND_FILL
  var day := Time.get_date_string_from_unix_time(int(item.get("finished_at", 0)))
  _label(header, day, 16, MINT).autowrap_mode = TextServer.AUTOWRAP_OFF
  var result: String
  if item.has("references"):
   result = "Opened %d of %d references" % [item.references, item.total]
  else:
   result = "%d of %d correct · %d first try" % [item.get("correct", 0), item.get("total", 0), item.get("first_try", 0)]
  if from_course:
   result += " · Outpost course"
  _label(entry, result, 17, MINT)

func _decode_progress(title: String, skill: Dictionary) -> void:
 var compared := int(skill.get("decode_compared", 0))
 if compared > 0:
  var unit := "reference" if compared == 1 else "references"
  _label(body, "%s · %d %s opened" % [title, compared, unit], 15, MINT)

func _shop() -> void:
 _begin_screen("shop", "", true)
 _label(body, "Outpost beacons", 27, GOLD)
 _label(body, "Spend fireflies to change the color of the four station lights.")
 for id in Journal.SHOP:
  var item: Dictionary = Journal.SHOP[id]
  var state := "Equipped" if journal.beacon == id else "Equip" if id in journal.owned else "%d fireflies" % item.cost
  var buy := _button(body, "%s  ·  %s" % [item.name, state], _buy.bind(id))
  buy.disabled = journal.beacon == id or (id not in journal.owned and journal.fireflies < int(item.cost))
 back_button.grab_focus()

func _buy(id: String) -> void:
 if journal.choose_beacon(id):
  beacon_changed.emit(Color(Journal.SHOP[id].color))
  _shop()
  _save_progress()

func _voice_baseline_menu(summary := "") -> void:
 var was_arcade := from_arcade
 _begin_screen("voice_baseline")
 from_arcade = was_arcade
 back_button.text = "Speech Laboratory"
 if not summary.is_empty():
  _label(body, summary, 20, GOLD)
 _label(body, "Record familiar words in your usual voice. Use Set A for your first visit and Set B in a separate visit to compare the recognizers on different words.", 18)
 if not save_recordings:
  _label(body, "To save samples for this player, enable Speech recordings under Game menu → More actions.", 17, MINT)
 var choices := _row(body)
 var first := _button(choices, "Set A · 12 words", _start_voice_baseline.bind("a"))
 var second := _button(choices, "Set B · 12 words", _start_voice_baseline.bind("b"))
 first.disabled = not save_recordings
 second.disabled = not save_recordings
 var sentence_sets := VoiceBaseline.sentence_sets()
 _label(body, "Hear and repeat each sentence in your usual voice. Use the separate sentence check for comparison.", 17, MINT)
 var reading_choices := VBoxContainer.new()
 body.add_child(reading_choices)
 var enroll := _button(reading_choices, "Sentence enrollment · %d prompts" % sentence_sets.get("sentence-enrollment", []).size(),
  _start_voice_baseline.bind("sentence-enrollment"))
 var compare := _button(reading_choices, "Sentence check · %d prompts" % sentence_sets.get("sentence-check", []).size(),
  _start_voice_baseline.bind("sentence-check"))
 enroll.disabled = not save_recordings or sentence_sets.get("sentence-enrollment", []).is_empty()
 compare.disabled = not save_recordings or sentence_sets.get("sentence-check", []).is_empty()
 var review := _button(body, "Review saved samples", baseline_review.open)
 _button(body, "Train my voice", baseline_review.train_menu)
 (review if first.disabled else enroll).grab_focus()

func _start_voice_baseline(id: String) -> void:
 if not save_recordings:
  return
 if not voice_baseline.begin(id, curriculum):
  _voice_baseline_menu("Couldn’t open this voice sample set.")
  return
 _speech()

func _advance_voice_baseline() -> void:
 if not voice_baseline.active() or sentence_prompt_pending or not microphone.operation.is_empty():
  return
 var noun := "sentences" if voice_baseline.is_sentence() else "words"
 voice_baseline.advance()
 if voice_baseline.active():
  _speech()
 else:
  _voice_baseline_menu("%s complete. Saved %d of %d %s to Recordings." % [
   VoiceBaseline.set_title(voice_baseline.set_id), voice_baseline.saved_prompts, voice_baseline.prompts.size(), noun])

func _update_voice_baseline_controls() -> void:
 var busy: bool = sentence_prompt_pending or not microphone.operation.is_empty()
 baseline_next.disabled = busy or not voice_baseline.saved_current
 baseline_skip.disabled = busy or voice_baseline.saved_current

func _reset_sentence_prompt() -> void:
 sentence_prompt_pending = false
 sentence_prompt_token += 1

func _toggle_sentence_prompt() -> void:
 if not visible or mode != "speech" or not voice_baseline.is_sentence() or not microphone.operation.is_empty():
  return
 if sentence_prompt_pending:
  _reset_sentence_prompt()
  audio_reference.stop_reference()
  microphone.report.call("Prompt stopped. Choose Hear and record to start again.", "", microphone.recording != null)
  return
 sentence_prompt_pending = true
 sentence_prompt_token += 1
 var prompt := voice_baseline.current()
 if not AudioServer.is_bus_mute(0) and _speak_reference(prompt.word, prompt.voice_key):
  microphone.report.call("Listen to the sentence. Recording starts after the voice stops.", "", microphone.recording != null)
 else:
  _sentence_prompt_ended(false)

func _autoplay_sentence_prompt(token: int) -> void:
 if token == sentence_prompt_token and not sentence_prompt_pending:
  _toggle_sentence_prompt()

func _sentence_prompt_ended(success: bool) -> void:
 if not sentence_prompt_pending or not visible or mode != "speech" or not voice_baseline.is_sentence():
  return
 if not success or AudioServer.is_bus_mute(0):
  _reset_sentence_prompt()
  microphone.report.call("Couldn’t play the sentence. Check the game audio and try again.", "", microphone.recording != null)
  return
 var token := sentence_prompt_token
 await get_tree().create_timer(0.35).timeout
 if token != sentence_prompt_token or not sentence_prompt_pending or not visible or mode != "speech":
  return
 _reset_sentence_prompt()
 voice_baseline.heard_example = true
 _start_sentence_capture()

func _start_sentence_capture() -> void:
 _toggle_microphone(true)

func _speech(index := -1, target_word := "", resume_speaking := Callable(), reading_task := {}, review_part := -1) -> void:
 var collecting := voice_baseline.active()
 var collecting_sentence := voice_baseline.is_sentence()
 var reading := not reading_task.is_empty()
 var reading_mode := mode if reading else ""
 var spelling_review := reading_mode == "longer_dictation"
 var sentence: String = reading_task.sentence.replace("___", reading_task.word) if spelling_review else ""
 var return_title := str(TITLES.get(reading_mode, "Speaking practice"))
 var keep_takes := reading or (mode == "speak" and resume_speaking.is_valid() and target_word == analysis_target)
 _begin_screen("speech", "", not resume_speaking.is_valid(), keep_takes)
 speech_return = resume_speaking
 speech_reading_task = reading_task
 speech_reading_mode = reading_mode
 if speech_return.is_valid():
  back_button.text = return_title
 var heading := _row(body)
 var heading_text := "Voice Baseline" if collecting else ("Record and compare" if reading else "Echo Chamber")
 _label(heading, heading_text, 27, GOLD).size_flags_horizontal = SIZE_EXPAND_FILL
 var guide_title := "Show spelling parts" if spelling_review else ("Show syllables" if reading else "Sound guide")
 _button(heading, guide_title, _toggle_sound_guide).visible = not collecting
 var choose_level := _button(body, "Choose a level", _arcade_levels.bind("speech"))
 choose_level.visible = not reading and not collecting
 if collecting:
  back_button.text = "Voice Baseline"
  _label(body, "%s · %s %d of %d" % [VoiceBaseline.set_title(voice_baseline.set_id),
   "Sentence" if collecting_sentence else "Word", voice_baseline.turn + 1, voice_baseline.prompts.size()], 18, MINT)
 elif not reading and not speech_return.is_valid():
  var baseline_button := _button(body, "Voice Baseline", _voice_baseline_menu)
  baseline_button.size_flags_horizontal = SIZE_SHRINK_BEGIN
 var guide: Control
 if reading:
  guide = VBoxContainer.new()
  body.add_child(guide)
  var cue: String = reading_task.explain if spelling_review else reading_task.cue
  if review_part >= 0:
   cue = _decode_review_prompt(reading_task, review_part)
  _label(guide, cue, 17, MINT)
  _decode_groups(_row(guide), reading_task, false, review_part)
  if spelling_review:
   _label(guide, sentence, 18)
 else:
  selected = _arcade_pattern("speech") if index < 0 else index
  guide = _label(body, str(curriculum.lessons[selected].rule), 17, MINT)
 guide.name = "SpeechSoundGuide"
 guide.visible = review_part >= 0
 var word_row := _row(body)
 var word := _label(word_row, "", 38, GOLD)
 word.name = "SpeechWord"
 word.size_flags_horizontal = SIZE_EXPAND_FILL
 if collecting_sentence:
  listen = _button(body, "Hear and record", _toggle_sentence_prompt)
  listen.size_flags_horizontal = SIZE_SHRINK_BEGIN
 else:
  listen = _button(word_row, "Hear example", func() -> void:
   _stop_paired_playback()
   if _play_pair_item(word.text) and collecting and not AudioServer.is_bus_mute(0):
    voice_baseline.heard_example = true
  )
 hear_both = _button(word_row, "Hear both", _toggle_paired_playback)
 hear_both.disabled = true
 hear_both.visible = not collecting
 if collecting:
  word.text = voice_baseline.current().word
  if collecting_sentence:
   word.add_theme_font_size_override("font_size", 30)
 elif reading:
  word.text = reading_task.word
 else:
  word.text = target_word if target_word in curriculum.speech_words(selected) else str(curriculum.lessons[selected].example)
 var next_word := _button(word_row, "Next word", func() -> void:
  _set_speech_word(word, curriculum.speech_words(selected), 1)
 )
 next_word.visible = not reading and not collecting
 var hear_sentence: Button
 if spelling_review:
  hear_sentence = _button(body, "Hear sentence", _play.bind("", sentence))
  hear_sentence.name = "SpeechSentenceReplay"
  hear_sentence.size_flags_horizontal = SIZE_SHRINK_BEGIN
 body.add_child(HSeparator.new())

 var device_row := _row(body)
 var device_label := _label(device_row, "Microphone", 18)
 device_label.autowrap_mode = TextServer.AUTOWRAP_OFF
 device_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 var input := OptionButton.new()
 input.name = "MicrophoneDevice"
 input.fit_to_longest_item = false
 input.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
 input.size_flags_horizontal = SIZE_EXPAND_FILL
 device_row.add_child(input)
 input.item_selected.connect(func(index: int) -> void:
  microphone.preferred_device = str(input.get_item_metadata(index))
  microphone.clear_recording()
  _clear_analysis(word.text)
 )
 var status := _label(body, "Check your input or record the word, then listen back.", 17, MINT)
 status.name = "MicrophoneStatus"
 var refresh := _button(device_row, "Refresh", _refresh_devices.bind(input, status))
 _refresh_devices(input, status)

 var levels := _row(body)
 speech_meter = ProgressBar.new()
 speech_meter.name = "MicrophoneLevel"
 speech_meter.size_flags_horizontal = SIZE_EXPAND_FILL
 speech_meter.custom_minimum_size.y = 14
 speech_meter.min_value = Microphone.METER_FLOOR_DB
 speech_meter.max_value = 0
 speech_meter.show_percentage = false
 speech_meter.add_theme_stylebox_override("background", _surface("#182b2d", "#436059", 1, 0))
 speech_meter.add_theme_stylebox_override("fill", _surface("#84c795", "#84c795", 0, 0))
 levels.add_child(speech_meter)
 speech_level = _label(levels, "", 16, MINT)
 speech_level.autowrap_mode = TextServer.AUTOWRAP_OFF
 speech_level.custom_minimum_size.x = 124
 _show_input_level(Microphone.METER_FLOOR_DB)

 var row := _row(body)
 var check := _button(row, "Check mic", _toggle_microphone.bind(false))
 var record := _button(row, "Record", _toggle_microphone.bind(true))
 var playback := _button(row, "Play my recording", _play_latest_take)
 playback.disabled = true
 var analysis_row := _row(body)
 analysis_row.visible = not collecting
 analysis_engines = OptionButton.new()
 analysis_engines.name = "PronunciationBackend"
 analysis_engines.fit_to_longest_item = false
 analysis_engines.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
 analysis_engines.size_flags_horizontal = SIZE_EXPAND_FILL
 var engines := PackedStringArray() if collecting else pronunciation.engines()
 openpronounce_index = engines.find("openpronounce")
 pasketti_available = "pasketti" in engines
 if speech_backend not in engines:
  pronunciation.cancel()
 for backend in engines:
  analysis_engines.add_item(Pronunciation.backend_label(backend))
  analysis_engines.set_item_metadata(analysis_engines.item_count - 1, backend)
 if not engines.is_empty():
  var engine_index := engines.find(speech_backend)
  if engine_index < 0:
   engine_index = maxi(0, openpronounce_index)
  analysis_engines.select(engine_index)
  speech_backend = engines[engine_index]
 else:
  speech_backend = ""
  analysis_engines.hide()
 analysis_engines.disabled = analysis_engines.item_count < 2
 analysis_engines.item_selected.connect(func(engine_index: int) -> void:
  var backend := str(analysis_engines.get_item_metadata(engine_index))
  if speech_backend == backend:
   return
  speech_backend = backend
  pronunciation.cancel()
  _clear_analysis(word.text)
 )
 analysis_row.add_child(analysis_engines)
 analysis_button = _button(analysis_row, "Analyze", _analyze)
 record_and_analyze = _button(analysis_row, "Record and analyze", _toggle_microphone.bind(true, true))
 take_analysis_button = _button(body, "Analyze both takes", _analyze_takes)
 take_analysis_button.size_flags_horizontal = SIZE_SHRINK_BEGIN
 analysis_summary = _label(body, "", 17, MINT)
 analysis_summary.name = "PronunciationResult"
 analysis_summary.visible = not collecting
 use_openpronounce = _button(body, "Use OpenPronounce result", _use_openpronounce_result)
 use_openpronounce.size_flags_horizontal = SIZE_SHRINK_BEGIN
 retry_openpronounce = _button(body, "Try OpenPronounce", _retry_with_openpronounce)
 retry_openpronounce.size_flags_horizontal = SIZE_SHRINK_BEGIN
 check_pasketti = _button(body, "Check with Pasketti", _check_with_pasketti)
 check_pasketti.size_flags_horizontal = SIZE_SHRINK_BEGIN
 hear_both_takes = _button(body, "Hear both takes", _toggle_paired_playback.bind(true))
 hear_both_takes.size_flags_horizontal = SIZE_SHRINK_BEGIN
 hear_both_takes.hide()
 analysis_practice = _button(body, "Return to " + return_title if reading else "Practice this sound", _practice_speech_feedback)
 analysis_practice.size_flags_horizontal = SIZE_SHRINK_BEGIN
 listening_pair_button = _button(body, "Try a listening pair", _toggle_speech_listening)
 listening_pair_button.size_flags_horizontal = SIZE_SHRINK_BEGIN
 listening_pair_button.visible = not collecting
 listening_card = VBoxContainer.new()
 listening_card.add_theme_constant_override("separation", 10)
 body.add_child(listening_card)
 _reset_speech_listening(word.text)
 _clear_analysis(word.text, keep_takes)
 if keep_takes and not speech_report.is_empty():
  analysis_summary.text = speech_report.summary
  _restore_speech_report_action()
 var notice := "Accepted takes and their context are saved to Recordings." if save_recordings else (
  "Recordings stay in memory while you practice this word.")
 recording_notice = _label(body, notice, 15, MINT)
 recording_notice.name = "SpeechRecordingNotice"
 if collecting:
  var actions := _row(body)
  baseline_next = _button(actions, "Finish set" if voice_baseline.turn + 1 == voice_baseline.prompts.size()
   else "Next sample", _advance_voice_baseline)
  baseline_skip = _button(actions, "Skip sentence" if collecting_sentence else "Skip word", _advance_voice_baseline)
  _update_voice_baseline_controls()

 microphone.report = func(message: String, operation: String, can_play: bool) -> void:
  var busy := not operation.is_empty() or sentence_prompt_pending
  status.text = "Recording. Repeat the sentence." if collecting_sentence and operation == "recording" else message
  check.text = "Stop check" if operation == "checking" else "Check mic"
  record.text = "Stop recording" if operation == "recording" else "Record"
  check.disabled = sentence_prompt_pending or operation == "recording"
  record.disabled = sentence_prompt_pending or operation == "checking" or (operation == "recording" and analyze_after_capture)
  playback.disabled = busy or not can_play
  hear_both.disabled = busy or not can_play
  hear_both_takes.visible = microphone.previous_recording != null
  hear_both_takes.disabled = hear_both.disabled
  if hear_both.disabled:
   _stop_paired_playback()
  analysis_engines.disabled = busy or analysis_engines.item_count < 2
  _update_analysis_controls()
  if busy and listening_card.visible:
   _reset_speech_listening(word.text)
  listening_pair_button.disabled = busy
  listen.disabled = not operation.is_empty()
  if collecting_sentence:
   listen.text = "Stop prompt" if sentence_prompt_pending else "Hear and record"
  if hear_sentence != null:
   hear_sentence.disabled = busy
  next_word.disabled = busy
  choose_level.disabled = busy
  input.disabled = busy
  refresh.disabled = busy
  if collecting:
   _update_voice_baseline_controls()
 if microphone.recording != null:
  microphone.report.call("Your previous recording is ready to play. Record another take to compare.", "", true)
 (record if collecting and not collecting_sentence else listen).grab_focus()
 if collecting_sentence:
  _autoplay_sentence_prompt.call_deferred(sentence_prompt_token)

func _show_speech_recap() -> void:
 if not speech_report.is_empty():
  var recap := _label(body, "Last speech feedback\n" + str(speech_report.cue), 18, MINT)
  recap.name = "SpeechFeedbackRecap"

func _speech_take_actions(open_lab: Callable, clear_takes: Callable) -> void:
 var can_replay: bool = microphone.recording != null
 if can_replay:
  _button(body, "Play my last take", _play_latest_take)
 _button(body, "Record another take" if can_replay else "Record this word", open_lab)
 if can_replay:
  _button(body, "Clear recordings", clear_takes)

func _play_latest_take() -> void:
 _stop_paired_playback()
 audio_reference.stop_reference()
 microphone.play_recording()

func _reset_speech_listening(word: String) -> void:
 listening_card.hide()
 for child in listening_card.get_children():
  listening_card.remove_child(child)
  child.queue_free()
 listening_target = ""
 listening_order.clear()
 listening_words = curriculum.listening_contrast(selected, word) if speech_reading_task.is_empty() else PackedStringArray()
 listening_pair_button.text = "Try a listening pair"
 listening_pair_button.visible = listening_words.size() == 2

func _toggle_speech_listening() -> void:
 if not microphone.operation.is_empty():
  return
 if listening_card.visible:
  audio_reference.stop_reference()
  _reset_speech_listening(analysis_target)
  return
 listening_pair_button.text = "Close listening pair"
 var examples := _row(listening_card)
 for word: String in listening_words:
  _button(examples, "Hear " + word, _hear_listening_example.bind(word))
 listening_play = _button(examples, "Hear a mystery word · L / Y", _hear_listening_target)
 listening_choices = _row(listening_card)
 for word: String in listening_words:
  _button(listening_choices, word, _choose_listening_word.bind(word))
 listening_choices.hide()
 listening_feedback = _label(listening_card, "", 19, MINT)
 listening_card.show()
 _record_course_print(" ".join(listening_words))
 listening_play.grab_focus()
 _scroll_to_listening_pair.call_deferred()

func _scroll_to_listening_pair() -> void:
 if mode == "speech" and visible and is_instance_valid(listening_card) and listening_card.is_visible_in_tree():
  var scroll := body.get_parent() as ScrollContainer
  scroll.ensure_control_visible(listening_card)

func _hear_listening_example(word: String) -> void:
 listening_choices.hide()
 listening_feedback.text = ""
 _play(word)

func _hear_listening_target() -> void:
 if listening_target.is_empty():
  if listening_order.is_empty():
   listening_order.assign(listening_words)
   listening_order.shuffle()
  listening_target = listening_order.pop_back()
 _stop_paired_playback()
 var muted := AudioServer.is_bus_mute(0)
 var started := not muted and _play_pair_item(listening_target)
 listening_choices.visible = started
 if started:
  listening_feedback.text = "Which word did you hear?"
  (listening_choices.get_child(0) as Button).grab_focus()
 else:
  listening_feedback.text = "Game audio is muted." if muted else "Could not play the mystery word."

func _choose_listening_word(word: String) -> void:
 if not listening_choices.visible or listening_target.is_empty():
  return
 listening_choices.hide()
 if word == listening_target:
  listening_feedback.text = "You heard %s. Hear another mystery word." % word
  listening_target = ""
 else:
  listening_feedback.text = "Listen again for the sound that changes."
 listening_play.grab_focus()

func _toggle_paired_playback(compare_takes := false) -> void:
 var button := hear_both_takes if compare_takes else hear_both
 if paired_button == button:
  _stop_paired_playback()
  return
 if microphone.recording == null or not microphone.operation.is_empty():
  return
 var first: Variant = microphone.previous_recording if compare_takes else analysis_target
 _play_reference_pair(button, first, microphone.recording, "Earlier take" if compare_takes else "Example",
  "Latest take" if compare_takes else "Your take")

func _play_reference_pair(button: Button, first: Variant, second: Variant, first_label: String, second_label: String) -> void:
 if first == null or second == null:
  return
 _stop_paired_playback()
 paired_button = button
 paired_caption = button.text
 paired_next_caption = "Stop · " + second_label
 queued_reference = second
 button.text = "Stop · " + first_label
 if not _play_pair_item(first):
  _stop_paired_playback()

func _advance_paired_playback() -> void:
 if queued_reference == null or AudioServer.is_bus_mute(0):
  _stop_paired_playback()
  return
 paired_button.text = paired_next_caption
 var item: Variant = queued_reference
 queued_reference = null
 if not _play_pair_item(item):
  _stop_paired_playback()

func _stop_paired_playback() -> void:
 if paired_button == null:
  return
 paired_button.text = paired_caption
 paired_button = null
 queued_reference = null
 paired_caption = ""
 paired_next_caption = ""
 audio_reference.stop_reference()
 audio_reference.stream = null

func _toggle_sound_guide() -> void:
 var guide := body.get_node("SpeechSoundGuide") as Control
 guide.visible = not guide.visible

func _set_speech_word(word: Label, words: Array[String], step: int) -> void:
 _stop_paired_playback()
 audio_reference.stop_reference()
 word.text = words[0 if step == 0 else posmod(words.find(word.text) + step, words.size())]
 _reset_speech_listening(word.text)
 microphone.clear_recording()
 _clear_analysis(word.text)

func _refresh_devices(input: OptionButton, status: Label) -> void:
 input.clear()
 var devices: PackedStringArray = microphone.devices()
 var index := devices.find(microphone.preferred_device)
 for device in devices:
  input.add_item("System default" if device == Microphone.DEFAULT_DEVICE else device)
  input.set_item_metadata(input.item_count - 1, device)
 if index < 0:
  microphone.preferred_device = Microphone.DEFAULT_DEVICE
  microphone.clear_recording()
  if is_instance_valid(analysis_summary) and analysis_summary.is_inside_tree():
   _clear_analysis(analysis_target)
  status.text = "The previous microphone is unavailable. Choose an input."
 input.select(maxi(0, index))

func _show_input_level(db: float) -> void:
 if mode != "speech" or not is_instance_valid(speech_level):
  return
 speech_meter.value = db
 speech_level.text = "Input  ·  %s" % ("%d dBFS" % roundi(db) if db > Microphone.METER_FLOOR_DB else "—")

func _toggle_microphone(take_recording: bool, run_analysis := false) -> void:
 if sentence_prompt_pending:
  return
 _stop_paired_playback()
 audio_reference.stop_reference()
 if microphone.operation.is_empty():
  if pronunciation.busy():
   _analyze()
  analyze_after_capture = run_analysis
 microphone.toggle(take_recording, 15.0 if voice_baseline.is_sentence() else Microphone.RECORD_SECONDS)
 if microphone.operation.is_empty():
  analyze_after_capture = false

func _speech_recording_finished(accepted: bool) -> void:
 var run_analysis := analyze_after_capture
 analyze_after_capture = false
 if mode != "speech" or not visible:
  return
 if accepted:
  _clear_analysis(analysis_target)
  if save_recordings:
   var error := Recordings.save_take(microphone.recording, recording_slot, _recording_context(run_analysis))
   recording_notice.text = ("Saved the take and its context to Recordings." if error == OK else
    "Couldn’t save this take to Recordings. Your take is still available to replay.")
   if voice_baseline.active():
    voice_baseline.saved_current = voice_baseline.saved_current or error == OK
    _update_voice_baseline_controls()
    if error == OK and voice_baseline.is_sentence():
     baseline_next.grab_focus()
  if run_analysis:
   _analyze()

func _recording_context(automatic_analysis: bool) -> Dictionary:
 var activity := "voice_baseline" if voice_baseline.active() else speech_reading_mode
 if activity.is_empty():
  activity = "speak" if speech_return.is_valid() else "speech"
 var phones := _speech_phones()
 var context := {
  "location":"echo_valley", "activity":activity, "activity_title":TITLES[activity],
  "prompt_word":analysis_target, "expected_ipa":" ".join(phones), "expected_phones":Array(phones),
  "selected_recognizer":speech_backend, "analyze_after_recording":automatic_analysis,
 }
 if activity == "voice_baseline":
  context.voice_baseline = voice_baseline.context()
  if voice_baseline.is_sentence():
   context.prompt_sentence = analysis_target
   context.erase("prompt_word")
 elif activity == "longer_dictation":
  var lesson_set: Dictionary = curriculum.longer_spelling_sets[selected]
  context.lesson_id = lesson_set.get("course_lesson", lesson_set.get("id", ""))
  context.lesson_title = lesson_set.title
  context.prompt_sentence = str(speech_reading_task.sentence).replace("___", analysis_target)
 elif activity == "syllables":
  var lesson_set: Dictionary = curriculum.syllable_sets[selected]
  context.lesson_id = lesson_set.get("course_lesson", lesson_set.get("id", ""))
  context.lesson_title = lesson_set.title
  context.syllables = speech_reading_task.syllables.map(func(part: Dictionary) -> String: return part.word)
 else:
  var lesson: Dictionary = curriculum.lessons[selected]
  context.lesson_id = lesson.id
  context.lesson_title = lesson.title
 return context

func _save_recording_analysis(result: Dictionary, request: String) -> void:
 if not save_recordings:
  return
 var latest := result
 var role := ""
 var failed := false
 if result.get("takes", []).size() == 2:
  failed = Recordings.save_analysis(microphone.previous_recording, result.takes[0], request, "earlier") != OK
  latest = result.takes[1]
  role = "latest"
 elif result.has("error") and not analysis_preview.is_empty():
  latest = result.merged({"partial":analysis_preview})
 var error := Recordings.save_analysis(microphone.recording, latest, request, role)
 if failed or error != OK:
  recording_notice.text = "Couldn’t save this analysis to Recordings. Your take is still available."

func _reset_analysis(keep_worker := false) -> void:
 speech_review_part = -1
 analyze_after_capture = false
 pronunciation.cancel(keep_worker)
 openpronounce_retry = OpenPronounceRetry.NONE
 analysis_preview = {}
 pasketti_check_source = {}
 checking_with_pasketti = false
 take_analysis_backend = ""
 earlier_take_result = ""

func _clear_analysis(word: String, keep_speech_report := false) -> void:
 _reset_analysis(true)
 if not keep_speech_report or microphone.recording == null:
  speech_report.clear()
 analysis_target = word
 analysis_practice.hide()
 _update_analysis_controls()
 var expected := _expected_sounds()
 var help := pronunciation.setup_status()
 if analysis_engines.selected >= 0:
  help = "Choose Record and analyze. Speak the word, then stop the recording."
  if microphone.recording != null:
   help = "Play your take back or choose Analyze."
 analysis_summary.text = expected + "\n" + help if speech_reading_task.is_empty() else help

func _speech_phones() -> PackedStringArray:
 if voice_baseline.active():
  return voice_baseline.current().phones
 if speech_reading_task.is_empty():
  return curriculum.sounds(analysis_target)
 if speech_reading_mode == "longer_dictation":
  return speech_reading_task.phones
 var phones := PackedStringArray()
 for part: Dictionary in speech_reading_task.syllables:
  phones.append_array(part.phones)
 return phones

func _expected_sounds() -> String:
 var phones := " ".join(_speech_phones())
 return "Expected  /%s/" % phones if not phones.is_empty() else "Expected sounds unavailable"

func _update_analysis_controls() -> void:
 if voice_baseline.active():
  for control in [use_openpronounce, retry_openpronounce, check_pasketti, take_analysis_button]:
   control.hide()
  return
 var configured := analysis_engines.selected >= 0
 var analyzing := pronunciation.busy()
 var capturing: bool = not microphone.operation.is_empty()
 var auto_recording: bool = microphone.operation == "recording" and analyze_after_capture
 analysis_button.text = "Cancel analysis" if analyzing else "Analyze"
 analysis_button.disabled = capturing or (not analyzing and (not configured or microphone.recording == null))
 record_and_analyze.visible = configured
 record_and_analyze.text = "Stop and analyze" if auto_recording else "Record and analyze"
 record_and_analyze.disabled = analyzing or (capturing and not auto_recording)
 use_openpronounce.visible = _can_use_openpronounce()
 retry_openpronounce.visible = (openpronounce_index >= 0 and microphone.recording != null
  and openpronounce_retry != OpenPronounceRetry.NONE)
 retry_openpronounce.disabled = analyzing or capturing
 retry_openpronounce.text = ("Analyze both with OpenPronounce" if openpronounce_retry == OpenPronounceRetry.PAIR
  else "Try OpenPronounce")
 check_pasketti.visible = (pasketti_available and microphone.recording != null
  and not pasketti_check_source.is_empty())
 check_pasketti.disabled = analyzing or capturing
 var backend := _take_recognizer()
 take_analysis_button.visible = microphone.previous_recording != null and not backend.is_empty()
 if not take_analysis_button.visible:
  return
 var compare: bool = analysis_engines.get_selected_metadata() == "compare"
 take_analysis_button.text = "Analyze both with OpenPronounce" if compare else "Analyze both takes"
 take_analysis_button.disabled = analyzing or capturing
 take_analysis_button.tooltip_text = "Use %s on the two recordings of this word." % Pronunciation.backend_label(backend)

func _take_recognizer() -> String:
 if analysis_engines.selected < 0:
  return ""
 var backend := str(analysis_engines.get_selected_metadata())
 if backend == "compare":
  return "openpronounce" if openpronounce_index >= 0 else ""
 return backend

func _analyze_takes() -> void:
 if not take_analysis_button.visible or take_analysis_button.disabled:
  return
 openpronounce_retry = OpenPronounceRetry.NONE
 pasketti_check_source = {}
 take_analysis_backend = _take_recognizer()
 earlier_take_result = ""
 if pronunciation.start(microphone.previous_recording, take_analysis_backend, microphone.recording,
  baseline_review.active_profile(recording_slot)):
  analysis_practice.hide()
  _update_analysis_controls()
  analysis_button.grab_focus()
  _show_take_analysis("Starting the local analyzer…")
 else:
  _finish_take_analysis("Could not start the local analyzer.")

func _show_take_analysis(status: String, observation := "", include_previous := false) -> void:
 var lines := PackedStringArray()
 if not observation.is_empty():
  lines.append(observation)
  lines.append("")
 lines.append(_expected_sounds())
 lines.append(Pronunciation.backend_label(take_analysis_backend))
 if not earlier_take_result.is_empty():
  lines.append(earlier_take_result)
 lines.append(status)
 if include_previous:
  _append_previous_speech_feedback(lines)
 _show_analysis(lines)

func _finish_take_analysis(status: String, observation := "", has_feedback := false) -> void:
 if not has_feedback:
  speech_review_part = -1
  analysis_practice.hide()
 _show_take_analysis(status, observation, not has_feedback)
 take_analysis_backend = ""
 earlier_take_result = ""
 _update_analysis_controls()

func _analyze() -> void:
 if pronunciation.busy():
  pronunciation.cancel()
  if take_analysis_backend.is_empty():
   _analysis_finished({"error":"Analysis canceled. You can try again with this take."})
  else:
   _finish_take_analysis("Analysis canceled. Both takes are still available.")
  return
 if analysis_engines.selected < 0:
  return
 openpronounce_retry = OpenPronounceRetry.NONE
 pasketti_check_source = {}
 var backend := str(analysis_engines.get_selected_metadata())
 if pronunciation.start(microphone.recording, backend, null, baseline_review.active_profile(recording_slot)):
  analysis_practice.hide()
  _update_analysis_controls()
  analysis_summary.text = _expected_sounds() + "\nStarting the local analyzer…"
 else:
  _analysis_finished({"error":"Could not start the local analyzer."})

func _can_use_openpronounce() -> bool:
 return (pronunciation.busy() and microphone.recording != null and microphone.operation.is_empty()
  and take_analysis_backend.is_empty() and analysis_preview.get("backend", "") == "openpronounce"
  and Pronunciation.has_usable_result(analysis_preview))

func _use_openpronounce_result() -> void:
 if not _can_use_openpronounce():
  return
 var estimate := analysis_preview
 var had_focus := use_openpronounce.has_focus()
 pronunciation.cancel()
 analysis_preview = {}
 _update_analysis_controls()
 var cue := _analysis_feedback([estimate], false)
 var lines := PackedStringArray([_expected_sounds(), _comparison_line(estimate), "Using OpenPronounce for this take."])
 if not cue.is_empty():
  lines.append(cue)
 _show_analysis(lines)
 _remember_speech_report(cue)
 _save_recording_analysis(estimate, "use_openpronounce_result")
 if had_focus:
  (analysis_practice if analysis_practice.visible else analysis_button).grab_focus()

func _retry_with_openpronounce() -> void:
 if not retry_openpronounce.visible or retry_openpronounce.disabled:
  return
 var paired := openpronounce_retry == OpenPronounceRetry.PAIR
 var had_focus := retry_openpronounce.has_focus()
 pronunciation.cancel()
 analysis_engines.select(openpronounce_index)
 speech_backend = "openpronounce"
 openpronounce_retry = OpenPronounceRetry.NONE
 _update_analysis_controls()
 if paired:
  _analyze_takes()
 else:
  _analyze()
  if had_focus:
   analysis_button.grab_focus()

func _check_with_pasketti() -> void:
 if not check_pasketti.visible or check_pasketti.disabled:
  return
 if not pronunciation.start(microphone.recording, "pasketti", null, baseline_review.active_profile(recording_slot)):
  _show_analysis(PackedStringArray([_expected_sounds(), _comparison_line(pasketti_check_source),
   "Could not start Pasketti Phonetic. You can try again with this take."]))
  return
 var had_focus := check_pasketti.has_focus()
 analysis_preview = pasketti_check_source
 pasketti_check_source = {}
 checking_with_pasketti = true
 analysis_practice.hide()
 _update_analysis_controls()
 _show_comparison_progress("Starting Pasketti Phonetic…")
 if had_focus:
  analysis_button.grab_focus()

func _analysis_progress(phase: String, backend: String) -> void:
 if mode != "speech" or not visible:
  return
 var engine := Pronunciation.backend_label(backend)
 var status := "Preparing the recording…"
 if phase == "loading":
  status = "Loading %s…" % engine
 elif phase == "decoding":
  if take_analysis_backend.is_empty():
   status = "Listening with %s…" % engine
  else:
   status = "Listening to the earlier take…" if earlier_take_result.is_empty() else "Listening to the latest take…"
 if not take_analysis_backend.is_empty():
  _show_take_analysis(status)
 else:
  _show_comparison_progress(status)

func _show_comparison_progress(status: String) -> void:
 var lines := PackedStringArray([_expected_sounds()])
 if not analysis_preview.is_empty():
  lines.append(_comparison_line(analysis_preview))
 lines.append(status)
 if _can_use_openpronounce():
  var cue := _analysis_feedback([analysis_preview], false)
  if not cue.is_empty():
   lines.append(cue)
 _show_analysis(lines)

func _analysis_partial(result: Dictionary) -> void:
 if mode == "speech" and visible:
  if take_analysis_backend.is_empty():
   analysis_preview = result
   _update_analysis_controls()
   _show_comparison_progress("Waiting for Pasketti Phonetic…")
  else:
   earlier_take_result = _heard_line("Earlier take heard", result)
   _show_take_analysis("Listening to the latest take…")

func _analysis_finished(result: Dictionary) -> void:
 if mode != "speech" or not visible:
  return
 var request := take_analysis_backend if not take_analysis_backend.is_empty() else (
  "pasketti_second_opinion" if checking_with_pasketti else speech_backend)
 pasketti_check_source = {}
 if checking_with_pasketti:
  checking_with_pasketti = false
  if result.has("error"):
   pasketti_check_source = analysis_preview
  result = {"results":[analysis_preview, result.merged({"backend":"pasketti"})]}
 elif result.get("backend") == "openpronounce" and Pronunciation.can_check_estimate(_speech_phones(), result):
  pasketti_check_source = result
 _save_recording_analysis(result, request)
 openpronounce_retry = OpenPronounceRetry.NONE
 if speech_backend == "pasketti":
  var responses: Array = result.get("takes", [result])
  if responses.any(func(item: Dictionary) -> bool: return item.get("backend") == "pasketti" and item.get("model_error", false)):
   openpronounce_retry = OpenPronounceRetry.TAKE if take_analysis_backend.is_empty() else OpenPronounceRetry.PAIR
 if not take_analysis_backend.is_empty():
  if result.get("takes", []).size() == 2:
   _report_take_comparison(result.takes[0], result.takes[1])
  else:
   _finish_take_analysis(str(result.get("error", "Could not analyze both takes.")))
  return
 _update_analysis_controls()
 var lines := PackedStringArray([_expected_sounds()])
 var estimates: Array = []
 if result.has("results"):
  estimates = result.results
  for item: Dictionary in estimates:
   lines.append(_comparison_line(item))
 elif result.has("error"):
  if not analysis_preview.is_empty():
   lines.append(_comparison_line(analysis_preview))
   estimates.append(analysis_preview)
  lines.append(str(result.error))
 else:
  lines.append(_heard_line("Model heard", result))
  estimates.append(result)
 var usable := estimates.filter(Pronunciation.has_usable_result)
 var complete := not result.has("error") and not usable.is_empty() and usable.size() == estimates.size()
 var cue := _analysis_feedback(usable, complete)
 if not cue.is_empty():
  lines.append(cue)
 elif estimates.any(func(item: Dictionary) -> bool: return not item.has("error")):
  lines.append("The recognizer did not identify clear sounds. Play your take or try again.")
 analysis_preview = {}
 var preserve_report := not complete and not speech_report.is_empty()
 if preserve_report:
  _append_previous_speech_feedback(lines)
 _show_analysis(lines)
 if not preserve_report:
  _remember_speech_report(cue)

func _report_take_comparison(earlier: Dictionary, latest: Dictionary) -> void:
 earlier_take_result = _heard_line("Earlier take heard", earlier)
 var comparison := Pronunciation.compare_takes(_speech_phones(), earlier, latest)
 var compared := comparison != Pronunciation.TakeComparison.UNAVAILABLE
 var cue := _analysis_feedback([latest]) if compared else ""
 if not compared and speech_report.is_empty() and Pronunciation.has_usable_result(latest):
  var latest_cue := _analysis_feedback([latest], false)
  if not latest_cue.is_empty():
   cue = "Use the latest take for this practice. " + latest_cue
 var has_feedback := compared or not cue.is_empty()
 if cue.is_empty() or comparison in [Pronunciation.TakeComparison.BOTH_EXAMPLE, Pronunciation.TakeComparison.LATEST_EXAMPLE]:
  cue = "Play both takes and compare them with the example."
 if comparison == Pronunciation.TakeComparison.LATEST_EXAMPLE and speech_reading_mode == "syllables":
  var earlier_part := Pronunciation.syllable_to_review(speech_reading_task.syllables, [earlier])
  if earlier_part >= 0:
   cue = "Play both takes and listen for “%s” in each." % speech_reading_task.syllables[earlier_part].word
 var observation: String = TAKE_COMPARISON_TEXT[comparison]
 var recap := "%s\n%s" % [observation, cue]
 _finish_take_analysis(_heard_line("Latest take heard", latest), recap, has_feedback)
 if has_feedback:
  _remember_speech_report(recap)
 if analysis_button.has_focus() and hear_both_takes.is_visible_in_tree() and not hear_both_takes.disabled:
  hear_both_takes.grab_focus()

func _remember_speech_report(cue: String) -> void:
 if microphone.recording == null or cue.is_empty():
  return
 speech_report = {
  "cue": cue, "summary": analysis_summary.text,
  "review_part": speech_review_part, "action": analysis_practice.text,
  "action_visible": analysis_practice.visible,
 }

func _append_previous_speech_feedback(lines: PackedStringArray) -> void:
 if speech_report.is_empty():
  return
 lines.append("")
 lines.append("Previous feedback for this take")
 lines.append(speech_report.summary)
 _restore_speech_report_action()

func _restore_speech_report_action() -> void:
 speech_review_part = speech_report.review_part
 analysis_practice.text = speech_report.action
 analysis_practice.visible = speech_report.action_visible

func _analysis_feedback(estimates: Array, allow_targeted := true) -> String:
 if not speech_reading_task.is_empty():
  speech_review_part = -1
  if allow_targeted and speech_reading_mode == "syllables":
   speech_review_part = Pronunciation.syllable_to_review(speech_reading_task.syllables, estimates)
  if speech_review_part >= 0:
   var part: String = speech_reading_task.syllables[speech_review_part].word
   analysis_practice.text = "Review “%s” in Decode Trail" % part
   analysis_practice.show()
   return "Try listening for “%s” in the example, then say the whole word." % part
  var reading_cue := Pronunciation.practice_cue(_speech_phones(), estimates, PackedInt32Array(), false)
  analysis_practice.text = "Return to " + str(TITLES[speech_reading_mode])
  analysis_practice.visible = not reading_cue.is_empty()
  return reading_cue
 var focus := curriculum.speaking_focus(selected, analysis_target)
 var cue := Pronunciation.practice_cue(_speech_phones(), estimates, focus, allow_targeted)
 analysis_practice.visible = not cue.is_empty()
 return cue

func _return_from_speech(review_part := -1, review_requested := false) -> void:
 if speech_reading_mode == "syllables":
  speech_return.call(review_part, review_requested)
 else:
  speech_return.call()

func _practice_speech_feedback() -> void:
 if _can_use_openpronounce():
  _use_openpronounce_result()
 if speech_return.is_valid() and (not speech_reading_task.is_empty() or analysis_target == round_questions[cursor].word):
  _return_from_speech(speech_review_part, true)
  return
 var questions := curriculum.questions("speak", selected)
 var index := questions.find_custom(func(task: Dictionary) -> bool: return task.word == analysis_target)
 if index >= 0:
  questions = questions.slice(index)
 else:
  # A lab example may have authored sounds without a guided spelling row.
  questions = [{"kind":"speak", "lesson":selected, "word":analysis_target, "spelling":[],
   "phones":_speech_phones(), "focus":PackedInt32Array(), "silent":"",
   "cue":"Listen to the example, then say the whole word."}]
 _begin_round("speak", questions, false, false, microphone.recording != null)

func _show_analysis(lines: PackedStringArray) -> void:
 analysis_summary.text = "\n".join(lines)
 _scroll_to_analysis.call_deferred()

func _scroll_to_analysis() -> void:
 if mode == "speech" and visible and is_instance_valid(analysis_summary) and analysis_summary.is_inside_tree():
  var scroll := body.get_parent() as ScrollContainer
  var target: Control = analysis_summary
  if retry_openpronounce.visible:
   target = retry_openpronounce
  elif check_pasketti.visible:
   target = check_pasketti
  elif analysis_practice.visible:
   target = analysis_practice
  elif use_openpronounce.visible:
   target = use_openpronounce
  scroll.ensure_control_visible(target)

func _comparison_line(result: Dictionary) -> String:
 var label := Pronunciation.backend_label(str(result.get("backend", "")))
 return _heard_line(label + " heard", result)

func _heard_line(label: String, result: Dictionary) -> String:
 if result.has("error"):
  return "%s  ·  %s" % [label.trim_suffix(" heard"), str(result.error)]
 var heard := str(result.get("heard", "")).strip_edges()
 if heard.is_empty():
  return "%s  ·  No speech sounds detected." % label.trim_suffix(" heard")
 var uncertainty := "  ·  ? marks an unclear sound" if "?" in heard else ""
 var voice_note := "  ·  Trained voice" if result.get("personalized", false) else ""
 return "%s  /%s/  ·  %.1f s%s%s" % [label, heard, float(result.get("seconds", 0)), voice_note, uncertainty]
