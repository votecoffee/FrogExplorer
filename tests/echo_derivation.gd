extends "echo_sentence_visits.gd"
## Test-only helper, learner and persistence paths. No real profiles.
const Derivation = preload("res://scripts/activities/echo_valley_derivation.gd")

func _initialize() -> void:
 tag = "DERIVATION"
 test_slug = "derivation"
 super()

func _open() -> void:
 panel.open_station("lesson")
 _click("Word Study Course")
 _click("Prefixes and word families")
 check(_labels() == ["Hand the screen to the helper."],"Private at entry")
 _click("Open with helper")

func _catalog() -> void:
 var state := panel.journal.course
 var catalog := state.catalog
 var bank := state.derivation
 var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(catalog.ROOT + "checks.json"))
 var course: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(catalog.ROOT + "course.json"))
 var source: Dictionary = data.focus.derivation
 check(bank.cards == source.cards and bank.lessons == source.lessons and bank.cards.size() == 32
  and bank.lessons.size() == 6,"All reviewed words available · missing " + str(source.cards.keys().filter(func(k): return not bank.cards.has(k))))
 var bad := state.Catalog.new()
 source.cards["F110.un"].forms.A[0].part = ["u","n","clasp"]
 source.cards["F110.look"].forms.A[1].link = "sin"
 source.cards["F112.look"].forms.B[0].gloss = "A second target · injection"
 source.cards["F112.im"].forms.A[1].line += " [answer]"
 source.cards["F112.bridge"].modes.spell = "pair"
 source.cards["F113.apply"].forms.A[0].line = "We saw interstellar gas."
 source.cards["F113.over"].forms.A[1].line = "Never overpack or overfeed."
 source.cards["F115.ive"].fields.spell.reverse()
 source.cards["F115.ous"].forms.B[1].gloss = ""
 source.cards["F116.ion"].forms.A[0].link = "injec"
 source.cards["F116.mix"].forms.B.pop_back()
 source.lessons.F119.together += " This contains refraction."
 check(bad.load_pair(course,data) and bad.derivation_cards.size() == 16 and bad.ending_cards.size() == 29
  and not bad.review_cards.has("F119"),"Reject damaged spans, glosses, relatives, labels, directions, guides and reports locally")
 data.focus.erase("derivation")
 check(bad.load_pair(course,data) and bad.derivation_cards.is_empty() and bad.derivation_lessons.is_empty(),"Legacy course")
 var mock := Derivation.new(catalog)
 for key in ["F112.bridge","F119.rhythm","F119.family"]:
  for direction in ["read","spell"]:
   check(mock.start_words(key,"A",direction,true,{}).is_empty(),"Keep a context word in practice " + key)
 var visit := mock.start_words("F113.over","B","spell",true,{"water":true})
 check(not visit.is_empty() and visit.seen.is_empty(),"Related word alone does not consume a form")
 if visit.is_empty():
  return
 visit.rows[0] = {"opened":true,"mark":"ok","knownStem":true,"rhythm":"Local variation","familyLink":"With help",
  "familiarity":"Invalid","interpretation":"Explained with help","parts":["Observed","Observed"],"replay":false}
 var snapshot := mock.snapshot().duplicate(true)
 var history := {}
 mock.restore(snapshot,history)
 var row: Dictionary = mock.visits[0].rows[0]
 check(row.knownStem and not row.has("rhythm") and not row.has("familiarity") and row.familyLink == "With help"
  and row.interpretation == "Explained with help" and history.has_all(["overwater","herbs"]) and not history.has("overbook"),
  "Restore the opened spelling sentence without accepting a pronunciation or invalid familiarity")
 snapshot.visits[0].revision = "0".repeat(64)
 history.clear()
 mock.restore(snapshot,history)
 check(mock.visits.is_empty() and mock.unavailable.size() == 1 and history.is_empty(),"Keep an unavailable revision separate")
 var second := mock.start_words("F113.over","A","read",true,{})
 mock.present(second,state)
 check(mock.too_soon("F113.over","B",second.day) and mock.start_words("F113.over","B","read",true,{}).is_empty(),
  "Reserve another form after a same-day presentation")
 state.restore({"version":1})

func _compare(path: String) -> void:
 _compare_sentences(path,panel.journal.course.derivation,256,45824)

func _choose(field: String, value: String) -> void:
 var picker: OptionButton = panel.body.get_node(field.capitalize())
 for index in picker.item_count:
  if picker.get_item_text(index) == value:
   picker.select(index)
   return
 check(false,"Missing choice " + value)

func _inventory() -> void:
 panel.journal.path = ""
 var state := panel.journal.course
 var bank := state.derivation
 var totals := {"read":0,"spell":0,"pair":0,"compare":0,"word":0,"context":0,"turns":0,"reports":0}
 var words := {}
 var relatives := {}
 var unlinked := {}
 _open()
 for direction in ["read","spell"]:
  if direction == "spell":
   _click("Switch to spelling")
  for form in ["B","A"]:
   _click("Use Form " + form)
   for key: String in bank.cards:
    var card: Dictionary = bank.cards[key]
    var id := key.get_slice(".",0)
    var group: Array = card.forms[form]
    var prior := state.exposures.duplicate()
    _preview(key)
    check(prior == state.exposures and card.watch in _labels(),"Preview keeps both targets covered " + key)
    if card.modes[direction] == "context":
     _click("Read in context" if direction == "read" else "Spell in context")
    else:
     if direction == "spell":
      check(_button("Both unused") == null and _button("Later day") == null,"Same targets across directions " + key)
     _click("Practice or prior exposure")
    if not failures.is_empty():
     return
    var visit: Dictionary = bank.visits.back()
    check(visit.key == key and visit.form == form and visit.direction == direction and visit.kind == card.modes[direction],"Visit identity " + key)
    totals[direction] += 1
    totals[visit.kind] += 1
    for turn in 2:
     if turn == 1:
      _click("Continue turn 2")
     var item: Dictionary = group[turn]
     var task := bank.task(visit)
     check(task.ask in _labels() and task.note in _labels() and item.gloss in task.note and _button("Model, repair") == null,"Helper key " + key)
     var fields := bank.row_options(visit)
     check(panel.body.has_node("Rhythm") == (direction == "read"),"Pronunciation in reading only")
     for field: String in fields:
      var picker: OptionButton = panel.body.get_node(field.capitalize())
      check(picker.selected == 0 and picker.accessibility_name == fields[field][0] and picker.item_count == fields[field].size(),
       "Blank accessible field " + field)
      picker.select(turn + 1)
     var observed := []
     for i in card.fields[direction].size():
      var part: OptionButton = panel.body.get_node("Part%d" % i)
      check(part.selected == 0 and part.accessibility_name == card.fields[direction][i],"Correct feature labels " + key)
      observed.append("Observed")
     _parts(observed)
     if direction == "read":
      _click("Show learner card")
      _private(item.line)
      _return()
     else:
      check(_button("Show learner card") == null and task.board.is_empty() and item.line in task.ask,"No spelling print")
      _click("Cover screen")
      _private("Hand the screen to the helper.")
      _click("Resume with helper")
     _click("Observed independently")
     var row: Dictionary = visit.rows[turn]
     check(row.mark == "ok" and row.parts == observed and state.exposures.has_all(state.catalog.tokens(item.line))
      and row.replay == prior.has(item.word),"First response and sentence exposure " + key)
     for field: String in fields:
      check(row[field] == fields[field][turn + 1],"Hold the separate response through cover " + field)
     if item.link.is_empty():
      check(not row.has("knownStem") and "No shorter family word required" in task.note,"No false split " + key)
      unlinked[item.word] = true
     else:
      check(row.knownStem == prior.has(item.link) and item.link in task.note,"Prior relative tracked separately " + key)
      relatives[item.link] = true
     words[item.word] = true
     totals.turns += 1
     if key.ends_with(".apply"):
      totals.reports += 1
     if turn == 0:
      check(_button("Model, repair") == null and group[1].line not in "\n".join(_labels()),"No early teaching or second sentence")
    var original: Array = visit.rows.duplicate(true)
    _try_practice(bank.lessons[id],group)
    check(visit.rows == original and visit.shown == [bank.lessons[id].line],"Practice keeps all four notes independent")
    _click("Pause or finish")
    await process_frame
    if not failures.is_empty():
     return
 var snapshot: Dictionary = JSON.parse_string(JSON.stringify(state.snapshot()))
 state.restore(snapshot)
 check(JSON.parse_string(JSON.stringify(state.snapshot())) == snapshot and bank.visits.size() == 128,"Restore every visit")
 check(totals.read == 64 and totals.spell == 64 and totals.turns == 256 and totals.reports == 48
  and words.size() == 128 and relatives.size() == 118 and unlinked.size() == 7,"Inventory totals")
 await _guided_menu(bank,"Prefix and suffix practice")
 print("DERIVATION_INVENTORY ",JSON.stringify({"checks":checks,"coverage":totals,"words":words.size(),"relatives":relatives.size(),"failures":failures}))

func _find(text: String) -> void:
 var entry: LineEdit = panel.body.get_node("FamilyQuery")
 entry.text = text
 _click("Search")

func _exercise(path: String) -> void:
 var state := panel.journal.course
 state.restore({"version":1,"goals":["F050.read"],"endings":{"choices":["F102.review"]}})
 var bank := state.derivation
 check(bank.visits.is_empty() and state.start("A",["F111.dis"],["read"]) and state.present(),"Independent original prefix check")
 var draft := state.draft.duplicate(true)
 var rewards := panel.journal.fireflies
 state.record_exposure("water")
 var prior := state.exposures.duplicate()
 _open()
 _click("Find a word or lesson")
 _find("over")
 check(_button("F113.over") == null,"No partial target lookup")
 _find("F116")
 check(_button("F116.ion · Form A") != null and _button("F116.apply · Form B") != null,"Find the full lesson")
 _find("inject")
 check(_button("F116.ion · Form A") != null and _button("F116.ion · Form B") == null,"Related word finds just its form")
 _find("  OverWater ")
 _click("F113.over · Form B · Reading")
 check(bank.visits.is_empty() and state.exposures == prior,"Private search and preview leave the record untouched")
 _click("Later day, both unused")
 if not failures.is_empty():
  return
 var visit: Dictionary = bank.visits.back()
 var group := bank.items(visit)
 check(visit.pair == ["overwater","overbook"] and visit.fresh and visit.form == "B","Keep reviewed order and direction")
 panel.journal.load_failed = true
 _click("Show learner card")
 check(not visit.rows[0].has("opened") and state.exposures == prior and _button("Show learner card") != null,"Failed save holds display and exposure")
 panel.journal.load_failed = false
 _button("Show learner card").grab_focus()
 await _pad(JOY_BUTTON_A)
 _private(group[0].line)
 await _pad(JOY_BUTTON_B)
 _private("Hand the screen to the helper.")
 _click("Resume with helper")
 (panel.body.get_node("FirstResponse") as LineEdit).text = PRIVATE
 (panel.body.get_node("FirstMode") as OptionButton).select(2)
 _choose("familiarity","Known word")
 _choose("interpretation","Explained with help")
 _choose("rhythm","Familiar reading")
 _choose("familyLink","Related word given")
 _parts(["Observed","Observed"])
 _click("Save private text")
 _click("Observed independently")
 check(visit.rows[0].knownStem and not visit.rows[0].replay and visit.rows[1].is_empty()
  and "Related word seen earlier · water" in _labels() and _button("Model, repair") == null
  and "overbook" not in "\n".join(_labels()) and not state.exposures.has("overbook"),"Family history separate, next word hidden")
 _click("Pause or finish")
 var absolute := ProjectSettings.globalize_path(path)
 check(DirAccess.copy_absolute(absolute,absolute + ".paused") == OK,"Preserve the interrupted visit")
 panel.journal = _read(path)
 state = panel.journal.course
 bank = state.derivation
 visit = bank.visits[0]
 _open()
 _click("Resume visit 1 ·")
 check("Meaning in this text · Explained with help" in _labels() and "Family connection · Related word given" in _labels()
  and visit.rows[0].mark == "ok" and not state.exposures.has("overbook"),"Supported explanation and independent word survive separately")
 _click("Continue turn 2")
 _click("Show learner card")
 _private(group[1].line)
 _return()
 (panel.body.get_node("FirstResponse") as LineEdit).text = SESSION
 _choose("familiarity","Unfamiliar word")
 _parts(["Observed","Observed"])
 _click("Observed independently")
 check("Leave open" in _labels() and visit.rows[0].mark == "ok" and visit.rows[1].mark == "ok","An unfamiliar second word keeps inference open")
 _click("Choose this practice")
 _try_practice(bank.lessons.F113,group)
 _click("Pause or finish")
 _click("Switch to spelling")
 _click("Find a word or lesson")
 _find("overbook")
 _click("F113.over · Form B · Spelling")
 check(_button("Later day, both unused") == null,"Other direction stays rehearsal")
 _click("Practice or prior exposure")
 _click("Skipped")
 _click("Continue turn 2")
 _click("Skipped")
 check("Rehearsal only" in _labels(),"Contaminated dictation retained as practice")
 _click("Pause or finish")
 _click("Use Form A")
 _preview("F116.ion")
 _click("Both unused")
 visit = bank.visits.back()
 check("Check the letters ion. Related word · inject." in "\n".join(_labels())
  and not panel.body.has_node("Rhythm") and _button("Show learner card") == null,"Private suffix key and no reading pronunciation field")
 for i in 2:
  if i > 0:
   _click("Continue turn 2")
  _choose("familiarity","Known word")
  _choose("interpretation","Explained with help")
  _choose("familyLink","With help")
  _parts(["Changed","Observed"])
  _click("Target difficulty")
 check("Try focused practice · Added ion" in _labels(),"Two matching unaided changes despite subsequent vocabulary help")
 _click("Correct turn 2")
 _choose("familiarity","Unsure")
 _click("Target difficulty")
 check("Leave open" in _labels() and visit.rows[1].familyLink == "With help","Revise the judgment when spoken familiarity is uncertain")
 _click("Pause or finish")
 _click("Switch to reading")
 _preview("F116.apply")
 _click("Both unused")
 visit = bank.visits.back()
 group = bank.items(visit)
 for i in 2:
  if i > 0:
   _click("Continue turn 2")
  _click("Show learner card")
  _private(group[i].line)
  var line: Label = panel.body.get_node("FirstCard")
  line.add_theme_font_size_override("font_size",54)
  await process_frame
  await process_frame
  check(line.size.x <= panel.body.get_parent().size.x and line.get_line_count() >= 2 and line.text_direction == Control.TEXT_DIRECTION_LTR,
   "Unmarked two-sentence report wraps at 150 percent")
  _return()
  _choose("familiarity","Known word")
  _choose("interpretation","Explained")
  _parts(["Observed","Observed"])
  _click("Observed independently")
 check("Compare separately" in _labels() and state.exposures.has_all(["straw","refraction","collapsed","implosion"]),
  "Both report lines count toward exposure and remain descriptive")
 _click("Pause or finish")
 panel.course_view.show_home()
 _click("My Course Plan")
 check(_button("Chosen word ending practice") != null,"Retain previous plan")
 _click("Chosen prefix and suffix practice")
 _click("Open chosen practice")
 check(_button("F113.over ·") != null and state.draft == draft and state.goals == ["F050.read"]
  and state.observations.is_empty() and state.secondary_records.is_empty() and panel.journal.fireflies == rewards
  and panel.journal.placement == -1,"Original check, other histories, placement and rewards unchanged")
 panel.journal = _read(path + ".other")
 state = panel.journal.course
 bank = state.derivation
 _open()
 _preview("F112.bridge")
 check(state.exposures.is_empty() and _button("Both unused") == null,"Context only on clean profile")
 _click("Read in context")
 _click("Skipped")
 _click("Continue turn 2")
 _click("Skipped")
 check("Context practice only" in _labels(),"No fresh D47 claim")
 _click("Pause or finish")
 _click("Use Form B")
 _preview("F113.over")
 _click("Later day, both unused")
 _click("Show learner card")
 _private(bank.items(bank.visits[1])[0].line)
 _return()
 _choose("familiarity","Known word")
 _choose("interpretation","Different meaning")
 _choose("familyLink","No useful split")
 _choose("rhythm","Local variation")
 _parts(["Observed","Observed"])
 _click("Save and pause")
 check(not bank.visits[1].rows[0].knownStem and not bank.visits[1].rows[0].replay
  and bank.choices.is_empty() and not state.exposures.has("overbook"),"Separate history and a mid-attempt pause")
 print("DERIVATION_VISITS ",JSON.stringify({"checks":checks,"failures":failures}))

func _verify(path: String) -> void:
 var paused := _read(path + ".paused")
 var first: Dictionary = paused.course.derivation.visits[0]
 var row: Dictionary = first.rows[0]
 check(first.form == "B" and row.mark == "ok" and row.interpretation == "Explained with help"
  and row.familiarity == "Known word" and row.familyLink == "Related word given" and row.rhythm == "Familiar reading"
  and row.knownStem and not row.replay and first.rows[1].is_empty() and not paused.course.exposures.has("overbook"),
  "Pause before turn two preserves four separate observations")
 var saved := _read(path)
 var state := saved.course
 var bank := state.derivation
 check(bank.visits.size() == 4 and bank.choices == ["F113.over"] and state.endings.choices == ["F102.review"]
  and state.goals == ["F050.read"] and state.next_prompt().lesson == "F111.dis" and saved.placement == -1,"Independent histories")
 if bank.visits.size() != 4:
  return
 first = bank.visits[0]
 check(first.rows[0].note == PRIVATE and first.rows[0].mode == "Point or gaze" and first.rows[1].familiarity == "Unfamiliar word"
  and first.shown == [bank.lessons.F113.line] and SESSION not in FileAccess.get_file_as_string(path),"Explicit notes only")
 check(bank.outcome(first,state.exposures) == "Leave open" and bank.outcome(bank.visits[1],state.exposures) == "Rehearsal only"
  and bank.outcome(bank.visits[2],state.exposures) == "Leave open" and bank.visits[2].rows[1].familiarity == "Unsure"
  and bank.outcome(bank.visits[3],state.exposures) == "Compare separately","Results and corrections survive")
 check(state.exposures.has_all(["straw","refraction","collapsed","implosion","overwater","overbook","injection"])
  and not state.exposures.has("incision"),"Only opened reports and words count")
 var other := _read(path + ".other")
 bank = other.course.derivation
 check(bank.visits.size() == 2 and bank.choices.is_empty() and bank.outcome(bank.visits[0],other.course.exposures) == "Context practice only"
  and not other.course.exposures.has("overbook") and PRIVATE not in FileAccess.get_file_as_string(path + ".other"),"Independent second player")
 row = bank.visits[1].rows[0]
 check(row.opened and not row.has("mark") and row.rhythm == "Local variation" and row.familyLink == "No useful split"
  and row.interpretation == "Different meaning" and not row.knownStem,"Unmarked turn retains notes without an inference")
