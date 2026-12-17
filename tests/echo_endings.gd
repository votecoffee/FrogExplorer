extends "echo_vowels.gd"
## Synthetic visits only. Keep the native helper aligned with the fieldbook.
const Endings = preload("res://scripts/activities/echo_valley_endings.gd")

func _initialize() -> void:
 tag = "ENDING"
 test_slug = "ending"
 super()

func _open() -> void:
 panel.open_station("lesson")
 _click("Word Study Course")
 _click("Word endings and contractions")
 check(_labels() == ["Hand the screen to the helper."],"Private at entry")
 _click("Open with helper")

func _catalog() -> void:
 var state := panel.journal.course
 var catalog := state.catalog
 var bank := state.endings
 var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(catalog.ROOT + "checks.json"))
 var course: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(catalog.ROOT + "course.json"))
 var source: Dictionary = data.focus.endings
 check(bank.cards == source.cards and bank.lessons == source.lessons and bank.cards.size() == 29
  and bank.lessons.size() == 8,"All reviewed endings available · missing " + str(source.cards.keys().filter(func(k): return not bank.cards.has(k))))
 var bad := state.Catalog.new()
 source.cards["F097.nouns"].forms.B[0].sound = "/z/"
 source.cards["F098.verbs"].forms.A[0].part = ["gleams","",""]
 source.cards["F099.finalE"].forms.A[0].stem = "cag"
 source.cards["F099.review"].forms.B.pop_back()
 source.cards["F099.dictate"].modes.read = "compare"
 source.cards["F100.stops"].fields.spell.reverse()
 source.cards["F100.hush"].forms.A[0].line += " He plowed."
 source.cards["F101.voice"].forms.A[0].line += " [help]."
 source.cards["F102.afterT"].forms.A[0].line += " A seed."
 source.cards["F104.double"].forms.A[1].change = "Keep"
 source.cards["F108.meaning"].forms.A[1].full = "she is"
 source.cards["F108.future"].forms.A[0].omitted = "ill"
 source.lessons.F101.model += " He’s here."
 check(bad.load_pair(course,data) and bad.ending_cards.size() == 16 and bad.syllable_cards.size() == 22
  and not bad.review_cards.has("F101") and bad.focused_checks.has("F109.one"),"Reject invalid features locally")
 data.focus.erase("endings")
 check(bad.load_pair(course,data) and bad.ending_cards.is_empty() and bad.ending_lessons.is_empty(),"Old catalog with no endings")
 var mock := Endings.new(catalog)
 check(mock.start_words("F099.review","A","spell",false,{}).is_empty()
  and mock.start_words("F102.dictate","B","read",true,{}).is_empty()
  and mock.start_words("F108.meaning","A","spell",true,{}).is_empty(),"No invalid routes or fresh contractions")
 var visit := mock.start_words("F102.review","A","read",true,{"seed":true})
 check(not visit.is_empty() and visit.rows.size() == 3 and visit.seen.is_empty(),"Earlier base does not consume the inflection")
 if visit.is_empty():
  return
 var prior := state.exposures.duplicate()
 for index in [-1,1,2,3]:
  visit.turn = index
  mock.present(visit,state)
 visit.turn = 0
 visit.direction = "spell"
 mock.present(visit,state)
 visit.direction = "read"
 check(state.exposures == prior and visit.rows == [{},{},{}],"No exposure from an invalid cursor or direction")
 var snapshot := mock.snapshot().duplicate(true)
 for fault in ["turn","gap","jump","short","long","direction","words"]:
  var invalid := snapshot.duplicate(true)
  var row: Dictionary = invalid.visits[0]
  match fault:
   "turn": row.turn = 0.5
   "gap": row.rows[2] = {"opened":true,"mark":"ok"}
   "jump": row.turn = 2
   "short": row.rows.pop_back()
   "long": row.rows.append({})
   "direction": row.direction = "spell"
   "words": row.pair.reverse()
  var exposure := {}
  mock.restore(invalid,exposure)
  check(mock.visits.is_empty() and exposure.is_empty(),"Invalid save cannot expose a word · " + fault)
 var first: Dictionary = snapshot.visits[0]
 first.rows[0] = {"opened":true,"mark":"skip","ending":"Recovered","knownStem":"true"}
 first.rows[1] = {"opened":true,"mark":"ok","ending":"Extra beat","knownStem":true}
 first.turn = 2
 var rebuilt := {}
 mock.restore(snapshot,rebuilt)
 check(mock.visits.size() == 1 and not mock.visits[0].rows[0].has("ending") and not mock.visits[0].rows[0].has("knownStem")
  and mock.visits[0].rows[1].knownStem and rebuilt.has_all(["plucked","pear","seeded","lawn"]) and not rebuilt.has("plowed"),
  "Rebuild sentence history from opened rows only")
 first.revision = "0".repeat(64)
 rebuilt.clear()
 mock.restore(snapshot,rebuilt)
 check(mock.visits.is_empty() and mock.unavailable == [first] and rebuilt.is_empty(),"Preserve a changed version without interpreting it")

func _compare(path: String) -> void:
 var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
 var bank := panel.journal.course.endings
 var boards := 0
 var outcomes := 0
 for route: Dictionary in source.routes:
  var name := "%s %s %s" % [route.id,route.f,route.dir]
  var visit := bank.start_words(route.id,route.f,route.dir,route.edge != "context",{})
  check(not visit.is_empty() and visit.kind == route.edge and bank.parts(visit) == route.parts
   and bank.row_options(visit).ending == route.options,"Same route, fields and observation choices " + name)
  if not failures.is_empty():
   return
  for i in visit.rows.size():
   visit.turn = i
   var task := bank.task(visit)
   var reference: Dictionary = route.tasks[i]
   check(task.ask == reference.ask and task.note == reference.note and task.board == reference.print
    and task.title == reference.title,"Same private and public prompts " + name)
   boards += 1
  var examples: Array = source.mixed if visit.rows.size() == 3 else source.examples[route.parts.size()]
  for i in examples.size():
   visit.rows = examples[i]
   check(bank.outcome(visit,{}) == route.labels[i],"Same judgment %s · example %d" % [name,i])
   if not failures.is_empty():
    return
   outcomes += 1
  for extra: Dictionary in route.extra:
   visit.rows = extra.responses
   check(bank.outcome(visit,{}) == extra.label,"Same observation rule " + name)
   outcomes += 1
 check(boards == 224 and outcomes == 51384,"All forms compared")
 print("ENDING_REFERENCE ",JSON.stringify({"checks":checks,"boards":boards,"outcomes":outcomes,"failures":failures}))

func _inventory() -> void:
 panel.journal.path = ""
 var state := panel.journal.course
 var bank := state.endings
 var totals := {"read":0,"spell":0,"compare":0,"pair":0,"context":0,"turns":0}
 var unique := {}
 var stems := {}
 _open()
 for direction: String in ["read","spell"]:
  if direction == "spell":
   _click("Switch to spelling")
  for form: String in ["B","A"]:
   _click("Use Form " + form)
   for key: String in bank.cards:
    var card: Dictionary = bank.cards[key]
    if not card.modes.has(direction):
     continue
    var id := key.get_slice(".",0)
    var group: Array = card.forms[form]
    var prior := state.exposures.duplicate()
    _preview(key)
    check(prior == state.exposures and card.watch in _labels(),"Private preview " + key)
    if card.modes[direction] == "context":
     _click("Read in context" if direction == "read" else "Rebuild in context")
    else:
     if direction == "spell" and group.size() == 2:
      check(_button("Both unused") == null and _button("Later day") == null,"Reading protects spelling " + key)
     _click("Practice or prior exposure")
    if not failures.is_empty():
     return
    var visit: Dictionary = bank.visits.back()
    check(visit.key == key and visit.form == form and visit.direction == direction and visit.kind == card.modes[direction],
     "Visit identity " + key)
    totals[direction] += 1
    totals[visit.kind] += 1
    for turn in group.size():
     if turn > 0:
      _click("Continue turn %d" % (turn + 1))
     var item: Dictionary = group[turn]
     var task := bank.task(visit)
     check(task.ask in _labels() and task.note in _labels() and _button("Model, repair") == null,"Prompt and private key " + key)
     var picker: OptionButton = panel.body.get_node("Ending")
     var options: Array = bank.row_options(visit).ending
     check(picker.selected == 0 and picker.accessibility_name == options[0] and picker.item_count == options.size(),"Observation field")
     picker.select(turn + 1)
     for i in 3:
      var part: OptionButton = panel.body.get_node("Part%d" % i)
      check(part.selected == 0 and part.accessibility_name == card.fields[direction][i],"Part name and order " + key)
     _parts(["Observed","Observed","Observed"])
     if direction == "read":
      _click("Show learner card")
      _private(item.line)
      _return()
     else:
      check(_button("Show learner card") == null and task.board.is_empty(),"No spelling print")
      if item.has("full"):
       check(item.word not in task.ask and item.line.replace(item.word,item.full) in task.ask,"Dictate the contextual expansion")
      _click("Cover screen")
      _private("Hand the screen to the helper.")
      _click("Resume with helper")
     _click("Observed independently")
     var row: Dictionary = visit.rows[turn]
     check(row.mark == "ok" and row.ending == options[turn + 1] and state.exposures.has_all(state.catalog.tokens(item.line))
      and row.replay == prior.has(item.word),"Save each attempt and all words in its sentence")
     if item.has("stem"):
      check(row.knownStem == prior.has(item.stem),"Prior base stored separately")
      stems[item.stem] = true
     unique[item.word] = true
     totals.turns += 1
     if turn + 1 < group.size():
      check(_button("Model, repair") == null and group[turn + 1].line not in "\n".join(_labels()),"No early model or future sentence")
    var original: Array = visit.rows.duplicate(true)
    _try_practice(bank.lessons[id],group)
    check(visit.rows == original and visit.shown == [bank.lessons[id].line],"Practice preserves responses")
    _click("Pause or finish")
    await process_frame
    if not failures.is_empty():
     return
 var snapshot: Dictionary = JSON.parse_string(JSON.stringify(state.snapshot()))
 state.restore(snapshot)
 check(JSON.parse_string(JSON.stringify(state.snapshot())) == snapshot and bank.visits.size() == 108,"Restore all 108 visits")
 check(totals.read == 54 and totals.spell == 54 and totals.turns == 224 and unique.size() == 124 and stems.size() == 108,"Complete inventory")
 panel.course_view.show_home()
 _click("Word ending practice")
 check(_button(state.syllables.lessons.F090.title) == null,"Teaching menu stays within endings")
 for id: String in bank.lessons:
  var guide: Dictionary = bank.lessons[id]
  _click(guide.title)
  check(guide.line in _labels() and guide.model not in _labels(),"Start with the teaching sentence alone " + id)
  _click("Show helper notes")
  check(guide.model in _labels() and guide.repair in _labels() and guide.transfer in _labels(),"Teaching notes " + id)
  panel.course_view.back()
  await process_frame
 print("ENDING_INVENTORY ",JSON.stringify({"checks":checks,"coverage":totals,"words":unique.size(),"stems":stems.size(),"failures":failures}))

func _exercise(path: String) -> void:
 var state := panel.journal.course
 var bank := state.endings
 state.restore({"version":1,"goals":["F050.read"],"syllables":{"choices":["F090.open"]}})
 check(bank.visits.is_empty() and state.start("A",["F109.one"],["spell"]) and state.present(),"Start an independent ownership check")
 var draft := state.draft.duplicate(true)
 var rewards := panel.journal.fireflies
 state.record_exposure("seed")
 _open()
 _preview("F102.review")
 _click("All three unused")
 var visit: Dictionary = bank.visits.back()
 var group := bank.items(visit)
 check(visit.fresh and not state.exposures.has("plucked") and not state.exposures.has("seeded"),"Known base, unused inflections")
 var prior := state.exposures.duplicate()
 panel.journal.load_failed = true
 _click("Show learner card")
 check(not visit.rows[0].has("opened") and prior == state.exposures and _button("Show learner card") != null,"Failed save keeps the sentence covered")
 panel.journal.load_failed = false
 _button("Show learner card").grab_focus()
 await _pad(JOY_BUTTON_A)
 _private(group[0].line)
 await _pad(JOY_BUTTON_B)
 _private("Hand the screen to the helper.")
 _click("Resume with helper")
 (panel.body.get_node("FirstResponse") as LineEdit).text = PRIVATE
 (panel.body.get_node("FirstMode") as OptionButton).select(2)
 var ending: OptionButton = panel.body.get_node("Ending")
 ending.select(2)
 ending.grab_focus()
 await _pad(JOY_BUTTON_DPAD_RIGHT)
 _parts(["Observed","Observed","Observed"])
 _click("Save private text")
 _click("Observed independently")
 panel.course_view.endings._turn(2)
 check(visit.rows[0].ending == "/t/" and visit.rows[1].is_empty() and visit.rows[2].is_empty()
  and _button("Continue turn 2") != null and _button("Continue turn 3") == null and _button("Model, repair") == null,
  "Cannot jump from first to third or open teaching early")
 _click("Continue turn 2")
 _click("Show learner card")
 _private(group[1].line)
 var line: Label = panel.body.get_node("FirstCard")
 line.add_theme_font_size_override("font_size",54)
 await process_frame
 await process_frame
 check(line.size.x <= panel.body.get_parent().size.x and line.text_direction == Control.TEXT_DIRECTION_LTR,
  "Sentence fits the available width at 150 percent")
 check(visit.rows[1].knownStem and not visit.rows[1].replay and not state.exposures.has("plowed"),"Base familiarity without whole-word rehearsal")
 var absolute := ProjectSettings.globalize_path(path)
 check(DirAccess.copy_absolute(absolute,absolute + ".paused") == OK,"Preserve a restart on the second sentence")
 panel.journal = _read(path)
 state = panel.journal.course
 bank = state.endings
 visit = bank.visits[0]
 _open()
 _click("Resume visit 1 ·")
 check("Base encountered earlier · Whole word tracked separately" in _labels() and _button("Continue turn 3") == null
  and group[2].line not in "\n".join(_labels()) and _button("Model, repair") == null,"Resume only the interrupted row")
 _click("Continue turn 2")
 _click("Show learner card")
 _private(group[1].line)
 _return()
 (panel.body.get_node("FirstResponse") as LineEdit).text = SESSION
 _click("Skipped")
 check(visit.rows[1].mark == "skip" and visit.rows[2].is_empty() and not state.exposures.has("plowed"),"Skipped and unvisited are distinct")
 _click("Continue turn 3")
 _click("Show learner card")
 _private(group[2].line)
 _return()
 _click("Observed independently")
 check("Compare separately" in _labels() and _button("Model, repair") != null and not visit.rows[1].replay,
  "No inference across different endings or after a skip")
 _click("Choose this practice")
 _try_practice(bank.lessons.F102,group)
 _click("Pause or finish")
 _click("F102 ·")
 _click("Switch to spelling")
 check(not panel.body.has_node("Feature_F102_review"),"Reading-only review absent in spelling")
 _press("Feature_F102_dictate")
 _click("All three unused")
 visit = bank.visits.back()
 check(visit.pair == ["dented","roared","whisked"] and visit.fresh and visit.rows[0].opened
  and not state.exposures.has("roared") and not state.exposures.has("whisked"),"Independent mixed dictation")
 for i in 3:
  if i > 0:
   _click("Continue turn %d" % (i + 1))
  _parts(["Observed","Observed","Observed"])
  (panel.body.get_node("Ending") as OptionButton).select(1)
  _click("Observed independently")
 check("Compare separately" in _labels() and visit.rows.all(func(row): return not row.replay),"Three fresh spellings stay separate")
 _click("Pause or finish")
 _preview("F104.double")
 _click("Both unused")
 for i in 2:
  if i > 0:
   _click("Continue turn 2")
  _parts(["Observed","Changed","Observed"])
  (panel.body.get_node("Ending") as OptionButton).select(1)
  _click("Target difficulty")
 check("Try focused practice · Consonant choice" in _labels(),"Suggest only the same isolated change twice")
 _click("Pause or finish")
 _click("Switch to reading")
 _preview("F097.nouns")
 _click("Both unused")
 for i in 2:
  if i > 0:
   _click("Continue turn 2")
  _click("Show learner card")
  _return()
  _parts(["Observed","Observed","Observed"])
  (panel.body.get_node("Ending") as OptionButton).select(7 if i else 1)
  _click("Observed independently")
 check("Leave open" in _labels(),"Local variation keeps a judgment open")
 _click("Pause or finish")
 _click("Switch to spelling")
 _preview("F097.nouns")
 check(_button("Both unused") == null,"No fresh repeat in the other direction")
 _click("Practice or prior exposure")
 _click("Skipped")
 _click("Continue turn 2")
 _click("Skipped")
 check("Rehearsal only" in _labels(),"Repeat spelling is practice")
 _click("Pause or finish")
 state.record_exposure("He’s")
 _preview("F108.meaning")
 check("Earlier encounter · he's" in _labels() and _button("Both unused") == null,"Normalize curly apostrophes")
 _click("Rebuild in context")
 visit = bank.visits.back()
 check("Today he is in the garden." in "\n".join(_labels()) and visit.rows[0].replay and _button("Show learner card") == null,
  "Expanded first sentence on private dictation screen")
 (panel.body.get_node("Ending") as OptionButton).select(5)
 (panel.body.get_node("FirstMode") as OptionButton).select(5)
 _click("Access or motor barrier")
 check("Partial visit · context practice only" in _labels(),"An access barrier leaves the context open")
 _click("Continue turn 2")
 check("By now she has eaten lunch." in "\n".join(_labels()),"Use has in its sentence")
 (panel.body.get_node("FirstMode") as OptionButton).select(4)
 (panel.body.get_node("Ending") as OptionButton).select(1)
 _parts(["Observed","Observed","Observed"])
 _click("Observed independently")
 check("Context practice only" in _labels() and visit.rows[0].ending == "Keyboard barrier"
  and visit.rows[1].mode == "Paper","Paper reconstruction stays separate from the earlier barrier")
 _click("Pause or finish")
 panel.course_view.show_home()
 _click("My Course Plan")
 check(_button("Chosen longer word practice") != null,"Earlier practice remains available")
 _click("Chosen word ending practice")
 _click("Open chosen practice")
 check(state.draft == draft and state.goals == ["F050.read"] and state.observations.is_empty()
  and panel.journal.fireflies == rewards and panel.journal.placement == -1,"F109, goals, scores and rewards unchanged")
 panel.journal = _read(path + ".other")
 state = panel.journal.course
 _open()
 _preview("F102.review")
 _click("All three unused")
 _click("Skipped")
 _click("Continue turn 2")
 _click("Show learner card")
 _private(group[1].line)
 _return()
 _click("Observed independently")
 _click("Continue turn 3")
 _click("Save and pause")
 check(not state.endings.visits[0].rows[1].knownStem and not state.exposures.has("plowed") and state.endings.choices.is_empty(),
  "Second player has independent exposure and choices")
 print("ENDING_VISITS ",JSON.stringify({"checks":checks,"failures":failures}))

func _verify(path: String) -> void:
 var paused := _read(path + ".paused")
 var first: Dictionary = paused.course.endings.visits[0]
 check(first.turn == 1 and first.rows[1].knownStem and first.rows[1].opened and not first.rows[1].has("mark")
  and first.rows[2].is_empty() and not paused.course.exposures.has("plowed") and not paused.course.exposures.has("whisked"),
  "Second reading survives while future reading and dictation remain hidden")
 var saved := _read(path)
 var state := saved.course
 var bank := state.endings
 check(bank.visits.size() == 6 and bank.choices == ["F102.review"] and state.syllables.choices == ["F090.open"]
  and state.goals == ["F050.read"] and state.next_prompt().lesson == "F109.one" and saved.placement == -1,"Independent records survive")
 if bank.visits.size() != 6:
  return
 first = bank.visits[0]
 check(first.turn == 2 and first.rows[0].mode == "Point or gaze" and first.rows[0].note == PRIVATE
  and first.rows[1].mark == "skip" and first.rows[1].knownStem and not first.rows[1].replay
  and first.shown == [bank.lessons.F102.line] and SESSION not in FileAccess.get_file_as_string(path),"Only explicit notes survive")
 check(bank.visits[1].fresh and bank.visits[1].rows[2].ending == "Recovered" and state.exposures.has_all(["whisked","seeded","he's","she's"])
  and not state.exposures.has("churned"),"Original dictation status, sentence exposure and reserved form")
 check(bank.outcome(bank.visits[2],state.exposures) == "Try focused practice · Consonant choice"
  and bank.outcome(bank.visits[3],state.exposures) == "Leave open" and bank.outcome(bank.visits[4],state.exposures) == "Rehearsal only",
  "Isolated change, local variation and rehearsal remain different")
 check(bank.visits[5].rows[0].mark == "access" and bank.visits[5].rows[0].ending == "Keyboard barrier"
  and bank.visits[5].rows[1].mode == "Paper" and bank.outcome(bank.visits[5],state.exposures) == "Context practice only",
  "Contraction reconstruction is descriptive")
 var other := _read(path + ".other")
 var separate: Dictionary = other.course.endings.visits[0]
 check(separate.turn == 2 and separate.rows[0].mark == "skip" and not separate.rows[1].knownStem and not separate.rows[2].has("opened")
  and not other.course.exposures.has("plowed") and other.course.endings.choices.is_empty() and PRIVATE not in FileAccess.get_file_as_string(path + ".other"),
  "Second player paused before opening the third sentence")
