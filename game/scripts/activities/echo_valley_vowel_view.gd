extends "res://scripts/activities/echo_valley_vowel_feature_view.gd"
const FOLLOW_UP := {
 "F044.long":[["F044.short","Compare the exceptions"]],
 "F045.switch":[["F045.meaning","Try spelling by meaning"]],
 "F049.suffix":[["F105.softC","Keep e before able · c"],["F105.softG","Keep e before able · g"],["F105.drop","Drop e before ing"]],
 "F050.inside":[["F050.choice","Dictate ai and ay"]],
 "F053.inside":[["F053.choice","Dictate ee and ea"]],
 "F054.inside":[["F054.compare","Compare two readings of ea"]],
 "F054.compare":[["F076.short","Check short e separately"]],
 "F062.one":[["F072.one","Compare another ow vowel"]],
 "F061.inside":[["F061.choice","Dictate oa and ow"]],
 "F064.local":[["F065.choice","Dictate ue and ew"]],
 "F066.moon":[["F066.compare","Compare two oo vowels"]],
 "F068.book":[["F068.other","Check another spelling"],["F068.blood","Check other oo words"]],
}

func _init() -> void:
 section = "vowels"
 caption = "Long vowels and final e checks"
 prefix = "course_vowel_"
 plan_heading = "Chosen vowel practice"

func _summary() -> void:
 super()
 if bank.cards[visit.key].has("after") and visit.fresh and not bank.source_valid(visit):
  _label("The earlier reading no longer qualifies. Recheck both readings before another independent attempt.")

func _after_visit() -> void:
 super()
 _follow_up(FOLLOW_UP.get(visit.key,[]))
