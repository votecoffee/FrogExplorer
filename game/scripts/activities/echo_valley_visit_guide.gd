extends RefCounted
## Starting points mirror visitStarts in the offline fieldbook. No learner
## band or recommendation is stored. Derive it from one current record.
const SETTINGS := [
 ["Preschool","Share a story","Use a familiar language. Accept a look, a gesture or an action.",["O01.detail","O05.choose"]],
 ["K–1","Join sounds","Choose one action. Check the letter history for this direction before trying a word.",["O09.two","LM","F001"]],
 ["Grades 2–3","Notice a spelling","Listen for one opening sound or look for the vowel and final letter.",["F014.start","F043.long"]],
 ["Grades 4–5","Take a word apart","Listen for two smaller words or for one strong syllable.",["F088.closed","F094.ar"]],
 ["Grades 6–8","Build from a base","Choose a familiar action or a relationship between groups.",["F110.re","F113.inter"]],
 ["Grades 9–12","Use a subject term","Choose a process or a water topic. Save the field report for a separate transfer visit.",["F116.ion","F121.hydro","F123.fieldSteady"]],
]
const SECTIONS := {
 "O01.detail":"play", "O05.choose":"play", "O09.two":"play",
 "LM":"first_steps", "F001":"first_steps", "F014.start":"consonants", "F043.long":"vowels",
 "F088.closed":"syllables", "F094.ar":"syllables", "F110.re":"derivation",
 "F113.inter":"derivation", "F116.ion":"derivation", "F121.hydro":"secondary", "F123.fieldSteady":"secondary",
}
const PLAY_IDEAS := {
 "O01.detail":"Act out one event with familiar objects. Invite the learner to show a detail in a different story.",
 "O05.choose":"Name both pictures together. Pair a rhyme with a gesture and try a familiar name another day.",
 "O09.two":"Move two counters together as you join the sounds. Later invite a blend without the counters.",
}
const IDEAS := {
 "F001":["Map each sound to a counter. Check one uncertain letter, then sweep through the whole word in order.","Try one different short vowel in a label for a supply list."],
 "F014.start":["Compare the opening sound with a familiar example in local speech. Move one counter for the two letters.","Find the same opening in a different instruction. Check a final sound separately."],
 "F043.long":["Build a short vowel word with tiles. Add final e, compare the vowel and keep the consonants still.","Apply the same pattern to a new label. Then compare a different vowel with final e."],
 "F088.closed":["Place each smaller word on its own strip. Work on the uncertain part. If both are intact, slide the strips together.","Find a new compound on an equipment list. Explain how its parts relate to the whole."],
 "F094.ar":["Mark the strong beat and compare it with the quieter part. Accept the local vowel. Check written r separately.","Use a different strong syllable with r in a field note. Discuss its meaning after the attempt."],
 "F110.re":["Show the action once and repeat it. Keep the whole base visible as you add the opening.","Use another action in a repair log. Ask which step needs doing again."],
 "F113.inter":["Sketch the two groups. Box the opening and trace the intact base. Ask what connects the groups.","Find a new relationship in a science report and explain what the opening adds."],
 "F116.ion":["Recover the verb and keep its final t. Attach ion and say the entire noun ending together.","Use a new process noun in a lab note. Recover its verb after the attempt."],
}

static func available(state: RefCounted, key: String) -> bool:
 if not SECTIONS.has(key) or not state.available():
  return false
 var section: String = SECTIONS[key]
 match section:
  "play": return state.play.cards.has(key)
  "secondary": return state.catalog.secondary_cards.has(key)
  "first_steps": return state.first_steps.letters.has(key) if key == "LM" else state.first_steps.words.has(key)
  _: return state[section].cards.has(key)

static func play_idea(play: RefCounted, visit: Dictionary) -> String:
 if PLAY_IDEAS.has(visit.key):
  for turn in visit.rows.size():
   for field in ["first","later"]:
    if not play.note(visit,turn,field).strip_edges().is_empty():
     return PLAY_IDEAS[visit.key] + " Leave listening and print separate."
 return ""

static func _open_reason(rows: Array, partial: bool) -> String:
 var marks := rows.map(func(row: Dictionary): return row.get("mark"))
 if "access" in marks:
  return "Try an accessible response mode and check what assistance it supplies."
 if "unfamiliar" in marks or rows.any(func(row: Dictionary): return row.get("familiarity") == "Unfamiliar word"):
  return "Build the spoken meaning first. Choose a different familiar example later."
 if "help" in marks or rows.any(func(row: Dictionary): return "With support" in row.get("parts",[])):
  return "Record the cue. Model together and fade that cue during practice."
 if "skip" in marks:
  return "Respect the pause. Leave skipped work open."
 if partial:
  return "Stop here or resume before teaching. Once help or teaching begins, use a different unused pair on a later day."
 return "Check familiarity, local speech and each part separately. Keep mixed or uncertain evidence open."

static func advice(records: RefCounted, visit: Dictionary, exposures: Dictionary) -> Array:
 if visit.key == "LM" and visit.rows[0].has("mark"):
  return ["One letter observation","Keep " + records.task(visit).title + " separate from other letter skills. Try that same action with a familiar letter on another day. Update history only from earlier evidence."]
 if not IDEAS.has(visit.key):
  return []
 # The same outcome shown in the private record controls the advice. Recheck
 # it after corrections and check intervening exposure on unopened words.
 var result: String = records.outcome(visit,exposures)
 if result == "Rehearsal only":
  if not visit.get("missing",[]).is_empty():
   return ["Guided practice only","Check the missing mappings in this direction. Use counters or tiles together while the history is open."]
  return ["Guided practice only","Work together on the familiar material. Reserve a different unused sample for another day."]
 var ideas: Array = IDEAS[visit.key]
 var reading: bool = visit.direction == "read"
 var direction := "Read" if reading else "Spell"
 if result == "Observed twice":
  var action := "Invite a fresh reading. " if reading else "Dictate privately before showing print. "
  return ["Optional transfer · " + direction,action + ideas[1] + " Record the new attempt separately."]
 if result == "Try focused practice" or result.begins_with("Try focused practice · "):
  var heading := "Practice · " + direction + result.trim_prefix("Try focused practice")
  var action := " Read a different example together." if reading else " Cover the model and dictate a different example."
  return [heading,ideas[0] + action + " On a later day, check this same feature and direction with unused material."]
 var partial := result == "Partial visit"
 return ["Keep the visit open" if partial else "No practice decision",_open_reason(visit.rows,partial)]
