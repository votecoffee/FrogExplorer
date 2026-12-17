extends "echo_vowels.gd"
## Use the same isolated panel, input and fieldbook comparison as the vowel tests.
const Syllables = preload("res://scripts/activities/echo_valley_syllables.gd")

func _initialize() -> void:
 tag = "SYLLABLE"
 test_slug = "syllable"
 super()

func _open() -> void:
 panel.open_station("lesson")
 _click("Word Study Course")
 _click("Syllables and longer words")
 check(_labels() == ["Hand the screen to the helper."],"Private at entry")
 _click("Open with helper")

func _catalog() -> void:
 var state := panel.journal.course
 var catalog := state.catalog
 var bank := state.syllables
 var checks_json: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(catalog.ROOT + "checks.json"))
 var course: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(catalog.ROOT + "course.json"))
 var source: Dictionary = checks_json.focus.syllables
 check(bank.cards == source.cards and bank.lessons == source.lessons and catalog.syllable_reports == source.reports
  and bank.cards.size() == 22 and bank.lessons.size() == 7,"Pass through all reviewed longer words and reports")
 var bad := state.Catalog.new()
 source.cards["F088.closed"].forms.A[1].part = ["hand","bell",""]
 source.cards["F090.open"].forms.B[0].cue += " rodent"
 source.cards["F091.late"].fields.read.reverse()
 source.cards["F092.ia"].modes.spell = "pair"
 source.cards["F095.double"].fields.spell.erase("Consonant count")
 source.lessons.F093.model += " miner"
 source.reports.F088.A.line = "This is plain. The target is missing."
 source.reports.F090.A.question = "Where is the nylon rope?"
 source.reports.F091.A.key = "great"
 source.reports.F094.A.line += " [answer]"
 source.reports.F095.A.key += " huddle"
 source.reports.F092.B = null
 check(bad.load_pair(course,checks_json) and bad.syllable_cards.size() == 14 and not bad.review_cards.has("F093")
  and bad.vowel_cards.size() == 49 and bad.alternative_cards.size() == 35 and bad.is_join("F089.join"),
  "Reject malformed positions, disclosures and directions locally")
 for id: String in ["F088","F090","F091","F094","F095"]:
  check(bad.syllable_reports[id].keys() == ["B"],"Keep the unaffected report form " + id)
 check(bad.syllable_reports.F092.keys() == ["A"],"Reject a malformed optional report")
 checks_json.focus.erase("syllables")
 check(bad.load_pair(course,checks_json) and bad.syllable_cards.is_empty() and bad.syllable_reports.is_empty()
  and bad.is_join("F089.join"),"Old catalog with no optional extension")
 var mock := Syllables.new(catalog)
 var visit := mock.start_words("F090.open","A","read",true,{})
 check(mock.begin_report(visit,{},false).is_empty(),"No report on an unopened pair")
 visit.rows = [{"mark":"ok","opened":true,"replay":false,"repair":"Changed after a cue","detail":"Read as a whole"},{}]
 check(mock.begin_report(visit,{},false).is_empty(),"No report after one reading")
 visit.rows[1] = {"mark":"skip","opened":true,"replay":false}
 check(mock.begin_report(visit,{},false).word == "miner" and not visit.report.replay,"A recorded skip may lead to a report")
 visit.report.reading = "Self-corrected"
 visit.report.meaning = "Explained with help"
 var spelling := mock.start_words("F090.closed","A","spell",true,{})
 spelling.rows = visit.rows.duplicate(true)
 check(mock.begin_report(spelling,{},false).is_empty(),"No report after spelling")
 spelling.report = visit.report.duplicate()
 var saved := mock.snapshot().duplicate(true)
 saved.visits[0].rows[1].repair = "not reviewed"
 saved.visits[0].report.meaning = ["Explained"]
 saved.visits[0].report.erase("replay")
 var exposures := {}
 mock.restore(saved,exposures)
 check(mock.visits[0].rows[0].repair == "Changed after a cue" and not mock.visits[0].rows[1].has("repair")
  and not mock.visits[1].rows[0].has("detail") and not mock.visits[1].rows[0].has("repair") and not mock.visits[1].has("report"),
  "Only recognized, direction-specific observations survive")
 check(mock.visits[0].report.replay and not mock.visits[0].report.has("meaning")
  and exposures.has_all(catalog.tokens(catalog.syllable_reports.F090.A.line)),
  "Restore actual report exposure independently of missing or malformed notes")
 saved.visits[0].report.revision = "0".repeat(64)
 mock.restore(saved,{})
 check(mock.report_for(mock.visits[0]).is_empty() and mock.visits[0].report.reading == "Self-corrected"
  and mock.visits[0].rows[0].mark == "ok","Preserve an older report without attaching it to a changed question")

func _compare(path: String) -> void:
 var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
 var bank := panel.journal.course.syllables
 check(source.repairOptions == ["Open"] + Syllables.REPAIR.slice(1) and source.reportChoices == Syllables.REPORT_FIELDS,
  "Same repair, reading and meaning options as the fieldbook")
 var mock := Syllables.new(panel.journal.course.catalog)
 for route: Dictionary in source.routes:
  var sample := mock.start_words(route.id,route.f,route.dir,false,{})
  sample.rows = [{"mark":"ok"},{"mark":"skip"}]
  check(mock.report_for(sample) == route.report,"Same optional report for " + route.id + " " + route.f + " " + route.dir)
 _compare_routes(source,bank,176)

func _inventory() -> void:
 panel.journal.path = ""
 var state := panel.journal.course
 var bank := state.syllables
 var totals := {"read":0,"spell":0,"compare":0,"word":0,"pair":0,"turns":0,"reports":0,"repairs":0}
 var unique := {}
 var report_words := {}
 check(state.start_ea("steak","spell",true),"Retain a separate family")
 _open()
 for direction: String in ["read","spell"]:
  if direction == "spell":
   _click("Switch to spelling")
  for form: String in ["B","A"]:
   _click("Use Form " + form)
   for key: String in bank.cards:
    var card: Dictionary = bank.cards[key]
    var id := key.get_slice(".",0)
    var text: Dictionary = state.catalog.syllable_reports[id][form]
    var pair: Array = card.forms[form]
    var prior := state.exposures.duplicate()
    _preview(key)
    check(prior == state.exposures and card.watch in _labels(),"Private preview " + key)
    if direction == "spell":
     check(_button("Both unused") == null and _button("Later day") == null,"Earlier reading protects the same pair")
    _click("Practice or prior exposure")
    if not failures.is_empty():
     return
    var visit: Dictionary = bank.visits.back()
    check(visit.key == key and visit.form == form and visit.direction == direction and visit.kind == card.modes[direction],
     "Visit identity " + key)
    totals[direction] += 1
    totals[visit.kind] += 1
    for turn in 2:
     if turn == 1:
      _click("Continue turn 2")
     var item: Dictionary = pair[turn]
     var private_text := "\n".join(_labels())
     check("Helper focus · " + item.part[1] in private_text and text.question not in private_text
      and text.key not in private_text and _button("Show short report") == null,"Keep report and helper keys separate " + key)
     var fields := bank.row_options(visit)
     var divide: bool = direction == "read" and card.task == "divide"
     check(panel.body.has_node("Repair") == divide and panel.body.has_node("Detail") == fields.has("detail"),"Task-specific observations")
     for field: String in fields:
      var picker: OptionButton = panel.body.get_node(field.capitalize())
      check(picker.selected == 0 and picker.accessibility_name == fields[field][0] and picker.item_count == fields[field].size(),
       "Correct option order for " + field)
      picker.select(1 + turn)
     if divide:
      totals.repairs += 1
     var observed := []
     for i in card.fields[direction].size():
      var part: OptionButton = panel.body.get_node("Part%d" % i)
      check(part.selected == 0 and part.accessibility_name == card.fields[direction][i],"Part name and order " + key)
      observed.append("Observed")
     _parts(observed)
     if direction == "read":
      _click("Show learner card")
      _private(item.word)
      _return()
     else:
      check(item.cue in private_text and _button("Show learner card") == null and visit.rows[turn].replay,"Private spelling cue")
      _click("Cover screen")
      _private("Hand the screen to the helper.")
      _click("Resume with helper")
     _click("Observed independently")
     check(visit.rows[turn].parts == observed and visit.rows[turn].mark == "ok" and state.exposures.has(item.word),"Save each attempt")
     for field: String in fields:
      check(visit.rows[turn][field] == fields[field][1 + turn],"Keep notes through cover " + field)
     if turn == 0 or direction == "spell":
      check(_button("Show short report") == null and not visit.has("report"),"No early or spelling report " + key)
     unique[item.word] = true
     totals.turns += 1
    var original: Array = visit.rows.duplicate(true)
    if direction == "read":
     var seen := report_words.has(text.word)
     check(state.exposures.has(text.word) == seen and text.question not in _labels() and text.key not in _labels(),
      "First exposure scoped to the report shared within one form")
     _click("Show short report")
     _private(text.line)
     check(state.exposures.has_all(state.catalog.tokens(text.line)) and visit.report.replay == seen
      and not visit.report.repeated,"Remember every displayed word and the original status " + key)
     _return()
     check(text.question in _labels() and "Possible answer · " + text.key in _labels(),"Private question and key")
     (panel.body.get_node("Report_reading") as OptionButton).select(1)
     (panel.body.get_node("Report_meaning") as OptionButton).select(2)
     _click("Save and return")
     check(visit.report.reading == "Read independently" and visit.report.meaning == "Explained with help","Two distinct observations")
     report_words[text.word] = true
     totals.reports += 1
    _try_practice(bank.lessons[id],pair)
    check(visit.rows == original and visit.shown == [bank.lessons[id].line] and bank.outcome(visit,state.exposures) == "Rehearsal only",
     "Transfer and report cannot replace the isolated record")
    _click("Pause or finish")
    if not failures.is_empty():
     return
    await process_frame
 check(unique.size() == 88 and report_words.size() == 14 and totals.turns == 176 and totals.read == 44 and totals.spell == 44
  and totals.reports == 44 and totals.repairs == 12,"All isolated prompts and reports across all routes")
 check(state.ea_exposures.is_empty() and not state.ea_draft.shown and state.goals.is_empty() and state.observations.is_empty()
  and panel.journal.placement == -1 and bank.visits.size() == 88,"Keep scores, family and original check queue unchanged")
 var snapshot: Dictionary = JSON.parse_string(JSON.stringify(state.snapshot()))
 state.restore(snapshot)
 check(JSON.parse_string(JSON.stringify(state.snapshot())) == snapshot,"Restore all 88 visits and shared report records")
 print("SYLLABLE_INVENTORY ",JSON.stringify({"checks":checks,"coverage":totals,"words":unique.size(),"texts":report_words.size(),"failures":failures}))

func _finish_two(parts: Array, label: String) -> void:
 for i in 2:
  if i == 1:
   _click("Continue turn 2")
  _parts(parts)
  _click(label)

func _exercise(path: String) -> void:
 var state := panel.journal.course
 var bank := state.syllables
 state.restore({"version":1,"goals":["F050.read"],"alternatives":{"choices":["F078.simple"]}})
 check(bank.visits.is_empty() and state.start("A",["F089.join"],["read"]) and state.present()
  and state.check_parts() and state.mark("H") and state.next_prompt().word == "velvet",
  "Resume the independent join check after the first word")
 var draft := state.draft.duplicate(true)
 var rewards := panel.journal.fireflies
 _open()
 _preview("F090.open")
 _click("Both unused")
 var visit: Dictionary = bank.visits.back()
 check(not state.exposures.has("lotus") and not state.exposures.has("rodent"),"Preview leaves both words covered")
 _button("Show learner card").grab_focus()
 await _pad(JOY_BUTTON_A)
 _private("lotus")
 await _pad(JOY_BUTTON_B)
 _private("Hand the screen to the helper.")
 _click("Resume with helper")
 (panel.body.get_node("FirstResponse") as LineEdit).text = PRIVATE
 (panel.body.get_node("FirstMode") as OptionButton).select(2)
 (panel.body.get_node("Detail") as OptionButton).select(2)
 var repair: OptionButton = panel.body.get_node("Repair")
 repair.select(1)
 repair.grab_focus()
 await _pad(JOY_BUTTON_DPAD_RIGHT)
 _parts(["Changed","Observed","Observed"])
 _click("Save private text")
 _click("Target difficulty")
 check(visit.rows[0].detail == "After the middle consonant" and visit.rows[0].repair == "Independent repair"
  and visit.rows[0].mark == "target" and visit.rows[1].is_empty() and not state.exposures.has("rodent")
  and _button("Show short report") == null and _button("Model, repair") == null,"Keep the first grouping after an unaided repair")
 _click("Pause or finish")
 var absolute := ProjectSettings.globalize_path(path)
 check(DirAccess.copy_absolute(absolute,absolute + ".paused") == OK,"Preserve interrupted visit for restart")
 panel.journal = _read(path)
 state = panel.journal.course
 bank = state.syllables
 visit = bank.visits[0]
 _open()
 _click("Resume visit 1 ·")
 _click("Continue turn 2")
 check(_button("Show short report") == null and not state.exposures.has("rodent")
  and (panel.body.get_node("Detail") as OptionButton).selected == 0 and (panel.body.get_node("Repair") as OptionButton).selected == 0,
  "An unopened second attempt has its own blank fields")
 _click("Show learner card")
 _private("rodent")
 _return()
 (panel.body.get_node("Detail") as OptionButton).select(3)
 (panel.body.get_node("Repair") as OptionButton).select(5)
 _parts(["Observed","Observed","Observed"])
 _click("Observed independently")
 var original: Array = visit.rows.duplicate(true)
 var text: Dictionary = state.catalog.syllable_reports.F090.A
 check("Compare separately" in _labels() and text.question not in _labels() and not state.exposures.has("miner"),
  "Both completed words permit an optional report without exposing the answer")
 var prior := state.exposures.duplicate()
 panel.journal.load_failed = true
 _click("Show short report")
 check(not visit.has("report") and state.exposures == prior and panel.mode == "course_syllable_record",
  "Failed display rolls back both the report and every printed word")
 panel.journal.load_failed = false
 _click("Show short report")
 _private(text.line)
 var line: Label = panel.body.get_node("FirstCard")
 line.add_theme_font_size_override("font_size",54)
 await process_frame
 await process_frame
 check(line.size.x <= panel.body.get_parent().size.x and line.get_line_count() >= 2
  and line.text_direction == Control.TEXT_DIRECTION_LTR,"Two-sentence report wraps at 150 percent")
 var reopened := _read(path)
 check(reopened.course.syllables.visits[0].report.replay == false and reopened.course.exposures.has_all(state.catalog.tokens(text.line))
  and not reopened.course.exposures.has("nylon"),"Exposure and first status persist before any judgment")
 _return()
 check(text.question in _labels() and "Possible answer · " + text.key in _labels(),"Key private behind the cover")
 (panel.body.get_node("Report_reading") as OptionButton).select(2)
 (panel.body.get_node("Report_meaning") as OptionButton).select(2)
 panel.journal.load_failed = true
 _click("Save and return")
 check(not visit.report.has("reading") and not visit.report.has("meaning") and panel.mode == "course_syllable_report",
  "Failed edit leaves original judgments alone and the controls available")
 panel.journal.load_failed = false
 await _pad(JOY_BUTTON_B)
 check(visit.report.reading == "Self-corrected" and visit.report.meaning == "Explained with help"
  and visit.rows == original and visit.report.repeated == false,"Report reading and meaning never overwrite isolated attempts")
 _click("Review report notes")
 check((panel.body.get_node("Report_reading") as OptionButton).selected == 2 and not visit.report.repeated,"Reviewing notes is not another display")
 _click("Save and return")
 panel.journal.load_failed = true
 _click("Show report again")
 check(not visit.report.repeated,"Do not record a blocked repeat")
 panel.journal.load_failed = false
 _click("Show report again")
 _private(text.line)
 _return()
 check(visit.report.repeated and not visit.report.replay and (panel.body.get_node("Report_meaning") as OptionButton).selected == 2,
  "A repeat preserves original status and assistance")
 _click("Save and return")
 _click("Choose this practice")
 _click("Model, repair and transfer")
 (panel.body.get_node("TransferResponse") as LineEdit).text = SESSION
 _click("Show the transfer line")
 _private(bank.lessons.F090.line)
 _return()
 _click("Return to visit")
 check(visit.rows == original and SESSION not in FileAccess.get_file_as_string(path),"Transfer text stays private without opt-in")
 _click("Compare a closed first part")
 _click("Both unused")
 _finish_two(["Observed","Observed","Observed"],"Observed independently")
 check("Earlier encounter · Rehearsal only" in _labels() and _button("Seen elsewhere") == null,"F090.closed shares the A report")
 _click("Show short report")
 _private(text.line)
 _return()
 check(bank.visits[1].report.replay and not bank.visits[1].report.repeated
  and (panel.body.get_node("Report_reading") as OptionButton).selected == 0,"Same text, different visit and no borrowed judgment")
 _click("Save and return")
 _click("Pause or finish")
 _click("Switch to spelling")
 _preview("F090.open")
 check(_button("Both unused") == null,"Earlier reading with a repair still protects dictation")
 _click("Practice or prior exposure")
 _finish_two(["Observed","Observed"],"Observed independently")
 check("Rehearsal only" in _labels() and _button("Show short report") == null,"Rehearsal has no spelling report")
 _click("Pause or finish")
 _click("Switch to reading")
 _preview("F091.late")
 _click("Both unused")
 _finish_two(["Observed","Changed","Observed"],"Target difficulty")
 check("Recheck the missing part before deciding about final e" in _labels(),"Lost opening is not a final e recommendation")
 _click("Pause or finish")
 _preview("F092.ia")
 _click("Both unused")
 (panel.body.get_node("Detail") as OptionButton).select(2)
 _parts(["Observed","Observed","Observed"])
 _click("Observed independently")
 _click("Continue turn 2")
 _click("Skipped")
 check("Vowels in speech · Glide or joined beats" in _labels() and not state.exposures.has("diode"),"Local glide stays a separate detail")
 _click("Seen elsewhere")
 _private(state.catalog.syllable_reports.F092.A.line)
 _return()
 _click("Save and return")
 check(bank.visits[4].report.outside and bank.visits[4].report.replay,"Honor prior paper work for a report")
 _click("Pause or finish")
 _preview("F094.beforeLe")
 _click("Both unused")
 _finish_two(["Observed","Changed","Observed"],"Target difficulty")
 check("Compare separately" in _labels() and _button("Check the ending separately") != null,
  "F094 ending differences leave the vowel intact")
 panel.course_view.show_home()
 _click("My Course Plan")
 check(_button("Chosen alternating vowel practice") != null,"Previous choices preserved")
 _click("Chosen longer word practice")
 _click("Open chosen practice")
 check(state.draft == draft and state.next_prompt().word == "velvet" and state.goals == ["F050.read"]
  and state.observations.is_empty() and panel.journal.fireflies == rewards and panel.journal.placement == -1,
  "F089, scores, rewards and original goals stay independent")
 panel.journal = _read(path + ".other")
 state = panel.journal.course
 bank = state.syllables
 _open()
 _preview("F090.open")
 _click("Both unused")
 _finish_two(["Observed","Observed","Observed"],"Observed independently")
 _click("Show short report")
 _private(text.line)
 _return()
 check(not bank.visits[0].report.replay and not bank.visits[0].report.repeated,"Second player starts with unused report A")
 _click("Save and return")
 _click("Pause or finish")
 _click("Use Form B")
 _preview("F090.closed")
 _click("Later day, both unused")
 _finish_two(["Observed","Observed","Observed"],"Observed independently")
 _click("Show short report")
 _private(state.catalog.syllable_reports.F090.B.line)
 _return()
 check(not bank.visits[1].report.replay and bank.visits[1].report.word == "nylon","B has a different report")
 _click("Save and return")
 _verify(path)
 panel.journal.path = ""
 _open()
 _preview("F088.single")
 _click("Practice or prior exposure")
 _finish_two(["Observed","Observed","Observed"],"Observed independently")
 _click("Observe the join separately")
 check(panel.mode == "course_form" and panel.course_view.focused_form_id == "F089.join"
  and state.draft.is_empty(),"Only offer the separate join setup when there is no original draft")
 panel.course_view.show_home()
 _click("Longer word practice")
 check(panel.body.find_children("*","Button",false,false).size() == 7,"Exactly seven guided lessons")
 _click(bank.lessons.F090.title)
 check(bank.lessons.F090.line in _labels() and bank.lessons.F090.repair not in _labels(),"Line appears before the private model")
 _click("Show helper notes")
 check(bank.lessons.F090.repair in _labels(),"Private repair is available")
 print("SYLLABLE_VISITS ",JSON.stringify({"checks":checks,"failures":failures}))

func _verify(path: String) -> void:
 var paused := _read(path + ".paused")
 var bank := paused.course.syllables
 check(bank.visits.size() == 1 and bank.visits[0].turn == 0 and bank.visits[0].rows[1].is_empty()
  and not paused.course.exposures.has("rodent") and not paused.course.exposures.has("miner")
  and bank.visits[0].rows[0].repair == "Independent repair" and bank.visits[0].rows[0].detail == "After the middle consonant",
  "Partial visit and untouched second word survive restart")
 var saved := _read(path)
 var state := saved.course
 bank = state.syllables
 check(bank.visits.size() == 6 and bank.choices == ["F090.open"] and state.alternatives.choices == ["F078.simple"]
  and state.goals == ["F050.read"] and state.next_prompt().word == "velvet" and saved.placement == -1,"Earlier records coexist")
 if bank.visits.size() != 6:
  return
 var visit: Dictionary = bank.visits[0]
 check(visit.rows[0].mode == "Point or gaze" and visit.rows[0].note == PRIVATE and visit.rows[0].mark == "target"
  and visit.rows[1].repair == "No second attempt" and visit.shown == [bank.lessons.F090.line]
  and SESSION not in FileAccess.get_file_as_string(path),"Keep explicit notes and actual displays")
 check(visit.report.reading == "Self-corrected" and visit.report.meaning == "Explained with help"
  and not visit.report.replay and visit.report.repeated and bank.visits[1].report.replay
  and not bank.visits[1].report.has("reading") and not bank.visits[2].has("report"),"First status, repeats and assistance remain distinct")
 check(bank.visits[4].report.outside and bank.visits[4].report.replay and not state.exposures.has("nylon")
  and state.exposures.has_all(["miner","wall","tunnel","diode"]),"Outside history survives and B stays unused")
 var other := _read(path + ".other")
 bank = other.course.syllables
 check(bank.visits.size() == 2 and bank.choices.is_empty() and not bank.visits[0].report.replay
  and not bank.visits[1].report.replay and other.course.exposures.has_all(["miner","nylon"])
  and not bank.visits[0].report.has("reading") and PRIVATE not in FileAccess.get_file_as_string(path + ".other"),
  "Independent second player, forms and report notes")
 # Use the restored copy in memory only. Both are background words in
 # the miner report, outside the two isolated checks.
 var later := other.course
 check(later.start("A",["F041","F096"],["spell"]),"Open later original course checks")
 for word: String in ["wall","tunnel"]:
  var prompt := later.next_prompt()
  check(prompt.get("word") == word and later.present() and later.rehearsal(prompt) and later.mark("I"),
   "Report print counts as earlier exposure for " + word)
