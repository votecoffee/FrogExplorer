extends "res://scripts/activities/echo_valley_vowel_feature_view.gd"
const Syllables = preload("res://scripts/activities/echo_valley_syllables.gd")
const FOLLOW_UP := {
 "F088.closed":[["F088.final","Change the second word"],["F088.single","Try a noncompound"]],
 "F088.single":[["F089.join","Observe the join separately"]],
 "F090.open":[["F090.closed","Compare a closed first part"]],
 "F090.closed":[["F090.switch","Mix both divisions"]],
 "F091.early":[["F091.late","Try final e later in a word"]],
 "F092.ia":[["F093.compare","Compare a vowel team with separate vowels"]],
 "F093.ea":[["F093.compare","Compare a different boundary"]],
 "F094.beforeLe":[["F095.cluster","Check the ending separately"]],
 "F095.cluster":[["F095.double","Compare single and double consonants"]],
 "F095.el":[["F096.el","Check el separately"]],
 "F095.al":[["F096.al","Check al separately"]],
}

var syllables: Syllables:
 get: return panel.journal.course.syllables

func _init() -> void:
 section = "syllables"
 caption = "Syllables and longer words"
 prefix = "course_syllable_"
 plan_heading = "Chosen longer word practice"

func back() -> void:
 if panel.mode == prefix + "report":
  _save_report()
 else:
  super()

func _summary() -> void:
 super()
 if _outcome() == "Recheck the missing part before deciding about final e":
  _label("Ask for the missing part alone. Keep the vowel decision open.")

func _after_visit() -> void:
 var text := syllables.report_for(visit)
 if not text.is_empty():
  _report_actions(text)
 elif visit.has("report"):
  _label("The earlier report is unavailable. Its observations are preserved separately.")
 super()
 _follow_up(FOLLOW_UP.get(visit.key,[]))

func _report_actions(text: Dictionary) -> void:
 _label("Reading in context · Form " + form,22)
 if visit.has("report"):
  _report_status()
  for field: String in Syllables.REPORT_FIELDS:
   _label(Syllables.REPORT_FIELDS[field][0] + " · " + visit.report.get(field,"Open"))
  _button("Review report notes",_report_notes)
  _button("Show report again",_show_report.bind(false))
  return
 _label("Optional · Try this before teaching. One report is shared across this lesson and form. Check earlier visits, paper and other devices.")
 var seen: bool = panel.journal.course.exposures.has(text.word)
 if seen:
  _label("Earlier encounter · Rehearsal only")
 _button("Show short report",_show_report.bind(false))
 if not seen:
  _button("Seen elsewhere · show as rehearsal",_show_report.bind(true))

func _show_report(outside: bool) -> void:
 var previous: Dictionary = visit.get("report",{}).duplicate()
 var text := syllables.begin_report(visit,panel.journal.course.exposures,outside)
 if text.is_empty():
  return
 # _display saves the record and all words on the line before revealing it.
 if not _display(text.line,_report_notes,"Your turn"):
  if previous.is_empty():
   visit.erase("report")
  else:
   visit.report = previous

func _report_status() -> void:
 if visit.report.outside:
  _label("Seen elsewhere · Rehearsal only")
 elif visit.report.replay:
  _label("Earlier encounter · Rehearsal only")
 if visit.report.repeated:
  _label("Report displayed again. Keep the first attempt separate.")

func _report_notes() -> void:
 var text := syllables.report_for(visit)
 if text.is_empty() or not visit.has("report"):
  return
 _begin("report","Private · Report notes","Save and return")
 _report_status()
 _label("Target word · " + text.word,22)
 _label(text.question,23)
 _label("Possible answer · " + text.key)
 _label("Accept a paraphrase, pointing or a communication aid. Record the first reading and any help with meaning separately.")
 var first: OptionButton
 for field: String in Syllables.REPORT_FIELDS:
  var picker := _observation_picker("Report_" + field,Syllables.REPORT_FIELDS[field],visit.report.get(field,"Open"))
  if first == null:
   first = picker
 _button("Save and return to visit",_save_report)
 first.grab_focus()

func _save_report() -> void:
 var before: Dictionary = visit.report.duplicate()
 for field: String in Syllables.REPORT_FIELDS:
  _read_observation("Report_" + field,field,visit.report)
 if _save():
  _record(visit)
 else:
  visit.report = before
