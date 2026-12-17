extends "echo_vowels.gd"
## Exercise the same first visit choices in the game and offline fieldbook.
const Guide = preload("res://scripts/activities/echo_valley_visit_guide.gd")
const Steps = preload("res://scripts/activities/echo_valley_first_steps.gd")

func _initialize() -> void:
 tag = "GUIDE"
 test_slug = "guide"
 super()

func _open() -> void:
 panel.open_station("lesson")
 _click("Word Study Course")
 _click("Plan a first visit")
 check(_labels() == ["Hand the screen to the helper."],"Private entry cover")
 _click("Open with helper")

func _catalog() -> void:
 var state := panel.journal.course
 var ids := []
 for setting: Array in Guide.SETTINGS:
  for key: String in setting[3]:
   check(key not in ids and Guide.available(state,key),"Available activity " + key)
   ids.append(key)
 check(Guide.SETTINGS.size() == 6 and ids.size() == 14 and Guide.IDEAS.size() == 8 and Guide.PLAY_IDEAS.size() == 3,
  "Six settings with 14 distinct entry points")
 check(not Guide.available(state,"F043.bad") and not Guide.available(state,"F043"),"Reject unknown or shortened keys")
 var backup: Dictionary = state.vowels.cards["F043.long"]
 state.vowels.cards.erase("F043.long")
 check(not Guide.available(state,"F043.long") and Guide.available(state,"F014.start"),"Optional missing card stays local")
 state.vowels.cards["F043.long"] = backup

func _compare(path: String) -> void:
 var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
 var state := panel.journal.course
 check(source.settings == Guide.SETTINGS,"Same six settings, goals, hints and keys")
 var count := 0
 for route: Dictionary in source.pairs:
  var bank = state[Guide.SECTIONS[route.id]]
  if route.id == "F001":
   bank.histories[route.dir] = Steps.SEVEN.duplicate()
  var visit: Dictionary = bank.start_words(route.id,route.f,route.dir,true,{})
  check(not visit.is_empty() and route.words == visit.pair and route.fields == bank.parts(visit),
   "Form, pair and fields " + route.id)
  if not failures.is_empty():
   return
  for example: Dictionary in route.examples:
   visit.rows = example.rows
   visit.fresh = example.get("fresh",true)
   visit.missing = example.get("missing",[])
   var label: String = bank.outcome(visit,{})
   var idea := Guide.advice(bank,visit,{})
   check(label == example.result and idea == example.advice,"Result and guidance %s %s %s case %d" % [route.id,route.dir,route.f,count])
   if not failures.is_empty():
    print([label,idea,example])
    return
   count += 1
 for example: Dictionary in source.letters:
  var visit := state.first_steps.start_letter(example.id,example.f,example.act,example.casing)
  visit.rows = example.rows
  check(Guide.advice(state.first_steps,visit,{}) == example.advice,"Only the observed letter action " + example.act)
 for example: Dictionary in source.play:
  var visit := {"key":example.id,"id":1,"rows":example.rows}
  check(Guide.play_idea(state.play,visit) == example.text,"Play idea requires an actual note " + example.id)
 check(count == 2984 and source.letters.size() == 216 and source.play.size() == 9,"All reference cases")
 print("GUIDE_REFERENCE ",JSON.stringify({"checks":checks,"pairs":count,"letters":source.letters.size(),"play":source.play.size(),"failures":failures}))

func _activity(key: String, direction := "") -> void:
 var id := "Start_" + key.replace(".","_") + ("_" + direction if not direction.is_empty() else "")
 var button := panel.body.find_child(id,true,false) as Button
 check(button != null and button.accessibility_name.begins_with(button.text + " · "),"Named task " + key)
 _press(id)

func _inventory() -> void:
 panel.journal.path = ""
 var state := panel.journal.course
 var totals := {"pairs":0,"play":0,"letters":0,"subject":0}
 for form in ["A","B"]:
  for group: Array in Guide.SETTINGS:
   for key: String in group[3]:
    for direction in (["read","spell"] if Guide.IDEAS.has(key) else [""]):
     state.restore({"version":1})
     if key == "F001":
      state.first_steps.histories[direction] = Steps.SEVEN.duplicate()
     var before: Dictionary = state.snapshot().duplicate(true)
     _open()
     if form == "B":
      _click("Later day · Form B")
      check("Later visit only" in "\n".join(_labels()),"B is a later visit")
     _click(group[0] + " ·")
     var menu := "\n".join(_labels())
     check(group[2] in menu and "Private preview" not in menu and "Helper word" not in menu
      and state.snapshot() == before,"No attempt or word exposure in navigation " + key)
     _activity(key,direction)
     if not failures.is_empty():
      return
     var section: String = Guide.SECTIONS[key]
     match section:
      "play":
       totals.play += 1
       check(state.play.draft.key == key and state.play.draft.form == form
        and state.play.item().ask in _labels() and state.exposures.is_empty(),"Correct private invitation " + key)
      "secondary":
       totals.subject += 1
       var draft := state.secondary_draft
       check(draft.id == key and draft.form == form and draft.step == "dictation"
        and _button("Show dictation privately") != null and state.exposures.is_empty(),"Private dictation " + key)
       _click("Show reading words")
       var sample: Dictionary = state.catalog.secondary_cards[key].forms[form]
       check(_labels() == sample.read,"No grade or helper keys on words " + key)
       _click("Show passage")
       check(_labels() == [sample.passage],"Only the plain passage")
       panel.course_view.back()
       check(_labels() == ["Hand the screen to the helper."],"Return through cover from a passage")
      _:
       if key == "LM":
        totals.letters += 1
        _press("Task_sound_lower")
        check(state.first_steps.visits[0].form == form and state.first_steps.visits[0].action == "sound","Letter choice")
        _click("Show learner card")
        _private("m")
        _return()
        _click("Observed independently")
        check("One letter observation" in _labels(),"Letter action alone")
       else:
        totals.pairs += 1
        var bank = state[section]
        check(bank.visits.is_empty() and state.exposures.is_empty(),"Private preview " + key)
        _click("Both unused" if form == "A" else "Later day, both unused")
        if not failures.is_empty():
         return
        var visit: Dictionary = bank.visits[0]
        check(visit.key == key and visit.form == form and visit.direction == direction and visit.fresh,"Exact pair and direction " + key)
        for turn in 2:
         if turn == 1:
          _click("Continue turn 2")
         var feature: Array = bank.parts(visit)
         var values := feature.map(func(_part): return "Observed")
         if form == "B" and not values.is_empty():
          values[0] = "Changed"
         _parts(values)
         if section == "derivation":
          (panel.body.get_node("Familiarity") as OptionButton).select(1)
         if direction == "spell":
          check(_button("Show learner card") == null and state.exposures.has(visit.pair[turn]),"Count private dictation immediately")
         else:
          _click("Show learner card")
          _private(bank.stimulus(visit,turn))
          _return()
         _click("Observed independently" if form == "A" else "Target difficulty")
         var advice := Guide.advice(bank,visit,state.exposures)
         check(advice[0] in _labels() and advice[1] in _labels(),"Report shows the current advice")
         if turn == 0:
          check(advice[0] == "Keep the visit open" and not state.exposures.has(visit.pair[1])
           and visit.pair[1] not in "\n".join(_labels()).split(" "),"Unopened turn stays hidden")
         else:
          var expected: String = ("Optional transfer · " if form == "A" else "Practice · ") + direction.capitalize()
          check(advice[0].begins_with(expected) and bank.choices.is_empty(),"No automatic goal " + key)
     if section not in ["secondary","play"]:
      var bank = state[section]
      var visit: Dictionary = bank.visits[0]
      var current := Guide.advice(bank,visit,state.exposures)
      var saved: Dictionary = state.snapshot().duplicate(true)
      _open()
      _click("Review first visits")
      var action: String = bank.task(visit).title if key == "LM" else direction.capitalize()
      _click("%s · Form %s · %s" % [key,form,action])
      check(current[0] in _labels() and current[1] in _labels() and saved == state.snapshot(),
       "Review preserves this task and adds no presentation " + key)
     await process_frame
     if not failures.is_empty():
      return
 check(totals == {"pairs":32,"play":6,"letters":2,"subject":4},"All 44 entry routes")
 print("GUIDE_INVENTORY ",JSON.stringify({"checks":checks,"coverage":totals,"failures":failures}))


func _exercise(path: String) -> void:
 var state := panel.journal.course
 state.restore({"version":1,"goals":["F050.read"]})
 var rewards := panel.journal.fireflies
 _open()
 check(_button("Review first visits") == null,"New profile has no invented visit")
 await _pad(JOY_BUTTON_A)
 check(_button("Invite play") != null,"Controller opens the first setting")
 await _pad(JOY_BUTTON_B)
 check(panel.mode == "course_starter_menu","Controller returns to settings")
 _click("Check letter history")
 _click("Reading history")
 _click("Include first seven")
 _click("Review reading pairs")
 _open()
 _click("K–1 ·")
 _activity("F001","spell")
 check(_button("Both unused") == null,"Reading history cannot establish spelling")
 _click("Practice or prior exposure")
 _click("Skipped")
 check("Guided practice only" in _labels() and "missing mappings" in "\n".join(_labels()),"Direction-specific history advice")
 _open()
 _click("Grades 2–3 ·")
 _activity("F043.long","read")
 _click("Both unused")
 if not failures.is_empty():
  return
 var visit: Dictionary = state.vowels.visits[0]
 _button("Show learner card").grab_focus()
 await _pad(JOY_BUTTON_A)
 _private(visit.pair[0])
 await _pad(JOY_BUTTON_B)
 _private("Hand the screen to the helper.")
 _click("Resume with helper")
 (panel.body.get_node("FirstResponse") as LineEdit).text = PRIVATE
 _click("Save private text")
 _parts(["Observed","Observed"])
 _click("Observed independently")
 check("Keep the visit open" in _labels() and visit.rows[1].is_empty(),"First turn stays open")
 _click("Pause or finish")
 var absolute := ProjectSettings.globalize_path(path)
 check(DirAccess.copy_absolute(absolute,absolute + ".paused") == OK,"Retain a paused visit for restart")
 panel.journal = _read(path)
 state = panel.journal.course
 panel.course_view.show_home()
 _click("My Course Plan")
 _click("Review first visits")
 check(_labels() == ["Hand the screen to the helper."],"Review cover")
 _click("Open with helper")
 _click("F043.long · Form A · Read")
 check("First response · " + PRIVATE in _labels() and "Turn 2 · Not presented" in _labels(),"Resume the right record privately")
 _click("Continue turn 2")
 _click("Show learner card")
 _private(visit.pair[1])
 _return()
 _parts(["Observed","Observed"])
 _click("Observed independently")
 check("Optional transfer · Read" in _labels() and state.vowels.choices.is_empty(),"Transfer is optional")
 _open()
 _click("Grades 2–3 ·")
 _activity("F043.long","spell")
 check(_button("Both unused") == null,"No second independent check with the same print")
 _click("Review Form B")
 check(_button("Later day, both unused") == null,"No second form today")
 if not failures.is_empty():
  return
 _open()
 _click("Preschool ·")
 _activity("O05.choose")
 (panel.body.get_node("Play_first") as LineEdit).text = PRIVATE
 (panel.body.get_node("Play_mode") as OptionButton).select(2)
 _click("Save private text")
 _open()
 _click("Later day · Form B")
 _click("Preschool ·")
 check(_button("Go to paused play") != null and _button("Invite play") == null
  and state.play.draft.form == "A","Keep the paused invitation")
 _open()
 _click("Review first visits")
 _click("Resume paused play")
 _click("Resume with helper")
 _click("Finish here")
 _open()
 _click("Review first visits")
 _click("O05.choose · Form A")
 check("Optional play · no score" in _labels() and "First response · " + PRIVATE in _labels(),"Return to optional play")
 _open()
 _click("Grades 9–12 ·")
 _activity("F121.hydro")
 panel.course_view.back()
 _click("Open with helper")
 _click("Grades 9–12 ·")
 check(_button("Go to paused subject") != null and _button("Later transfer") == null,"No conflicting subject launch")
 _click("All settings")
 _click("Review first visits")
 _click("F121.hydro · Form A · Resume subject visit")
 _click("Show reading words")
 _click("Show passage")
 _click("Return to helper")
 _click("Open private observations")
 _click("Save observations")
 _click("Open with helper")
 _click("F121.hydro · Form A · Review observations")
 _click("Open private observations")
 check(_button("Show reading words") == null and state.secondary_records.size() == 1,"Edit observations without replay")
 _click("Save observations")
 check(state.goals == ["F050.read"] and panel.journal.fireflies == rewards and panel.journal.placement == -1,
  "No rewards, placement or automatic goals")
 if not failures.is_empty():
  return
 panel.journal = _read(path + ".other")
 state = panel.journal.course
 _open()
 check(_button("Review first visits") == null,"Private visits stay with their player")
 _click("Grades 2–3 ·")
 _activity("F043.long","spell")
 _click("Both unused")
 for i in 2:
  if i == 1:
   _click("Continue turn 2")
  _parts(["Observed","Changed","Observed"])
  _click("Target difficulty")
 check("Practice · Spell · Final e" in _labels(),"Suggest only the repeated spelling feature")
 _click("Choose this practice")
 _click("Correct turn 2")
 _parts(["Changed","Observed","Observed"])
 _click("Target difficulty")
 check("No practice decision" in _labels() and "Practice · Spell · Final e" not in _labels()
  and state.vowels.choices == ["F043.long"] and state.vowels.visits.size() == 1,"Correction replaces advice only")
 print("GUIDE_VISITS ",JSON.stringify({"checks":checks,"failures":failures}))

func _verify(path: String) -> void:
 var before := _read(path + ".paused").course
 var visit: Dictionary = before.vowels.visits[0]
 check(Guide.advice(before.vowels,visit,before.exposures)[0] == "Keep the visit open"
  and not before.exposures.has(visit.pair[1]) and before.vowels.note(visit,0) == PRIVATE,"Paused advice and one word")
 var state := _read(path).course
 check(Guide.advice(state.vowels,state.vowels.visits[0],state.exposures)[0] == "Optional transfer · Read"
  and state.first_steps.histories.spell.is_empty() and state.vowels.choices.is_empty(),"Rebuild advice on restart")
 check(not Guide.play_idea(state.play,state.play.visits[0]).is_empty() and state.secondary_records.size() == 1
  and state.secondary_draft.is_empty(),"One play note and one saved subject visit")
 var other := _read(path + ".other").course
 check(Guide.advice(other.vowels,other.vowels.visits[0],other.exposures)[0] == "No practice decision"
  and other.vowels.choices == ["F043.long"] and PRIVATE not in FileAccess.get_file_as_string(path + ".other"),
  "Keep a deliberate practice choice and no other player's private text")
