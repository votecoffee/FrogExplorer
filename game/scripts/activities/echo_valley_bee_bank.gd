extends RefCounted
## Skill and mixed rounds share an oldest-first history for each player.
const SOURCE := "res://data/echo_course/spelling_bee.json"
const ROUND_SIZE := 8
const PATTERN_SIZE := 4
const STARTING_LEVEL := "long"
const ADAPTIVE_MIN_ATTEMPTS := 6
const ADAPTIVE_LEVELS := ["first", "teams", "clusters", "long", "teams-vowels", "r-vowels",
 "tricky", "parts", "endings", "usage", "building", "roots", "challenge"]

var levels: Dictionary = {}
var skills: Dictionary = {}
var by_word: Dictionary = {}
var prompts: Dictionary = {}
var review_sentences: Dictionary = {}
var partners: Dictionary = {}
var patterns: Dictionary = {}
var recent: Array[String] = []
var review: Array[String] = []
var followups: Dictionary = {}
var _days: Array
static var _clue_tokens := RegEx.create_from_string("[a-z]+(?:'[a-z]*)?")

func _init(review_days: Array) -> void:
 _days = review_days

func adaptive_level(saved: String) -> String:
 if not load_bank():
  return ""
 if saved in ADAPTIVE_LEVELS and levels.has(saved):
  return saved
 return STARTING_LEVEL if levels.has(STARTING_LEVEL) else ""

func restore_adaptive_round(saved: Variant) -> Dictionary:
 if not saved is Dictionary or saved.is_empty():
  return {}
 var level: Variant = saved.get("level")
 var words: Variant = saved.get("words")
 var marks: Variant = saved.get("marks")
 var hinted: Variant = saved.get("hinted", false)
 if not level is String or level not in ADAPTIVE_LEVELS or not words is Array or words.size() != ROUND_SIZE \
   or not marks is Array or marks.size() >= ROUND_SIZE or not hinted is bool or not load_bank() or not levels.has(level):
  return {}
 var seen := {}
 for word: Variant in words:
  if not word is String or not by_word.has(word):
   return {}
  var skill: Dictionary = by_word[word]
  if seen.has(skill.id) or skill not in levels[level].skills:
   return {}
  seen[skill.id] = true
 var restored_marks: Array[Dictionary] = []
 for mark: Variant in marks:
  if not mark is Dictionary or not mark.get("correct") is bool or not mark.get("helped") is bool \
    or not mark.get("attempted") is bool or (mark.correct and not mark.attempted):
   return {}
  var at: Variant = mark.get("at")
  if not (at is float or at is int) or not is_finite(float(at)) or at < 0 or at > 253402300799 or at != int(at):
   return {}
  restored_marks.append({"correct":mark.correct, "helped":mark.helped, "attempted":mark.attempted, "at":int(at)})
 return {"level":level, "words":words.duplicate(), "marks":restored_marks, "hinted":hinted}

static func adaptive_result(level: String, answers: Array[Dictionary]) -> Dictionary:
 var rank := ADAPTIVE_LEVELS.find(level)
 var attempted := 0
 var independent := 0
 for answer in answers:
  if not answer.get("attempted", str(answer.get("entered", "")) != ""):
   continue
  attempted += 1
  if answer.correct and not answer.helped:
   independent += 1
 var step := 0
 if rank >= 0 and answers.size() == ROUND_SIZE:
  if independent >= 7:
   step = 1
  elif attempted >= ADAPTIVE_MIN_ATTEMPTS and independent <= 4:
   step = -1
  level = ADAPTIVE_LEVELS[clampi(rank + step, 0, ADAPTIVE_LEVELS.size() - 1)]
 return {"level":level, "unaided":independent, "attempted":attempted, "step":step}

# Keep the mixed round balanced while sampling a new example of a pending
# review pattern. Exact retries are still available in the review queue.
func focus_adaptive_round(items: Array) -> Array:
 var slots := {}
 for i in items.size():
  var skill: Dictionary = by_word[items[i][0]]
  slots[skill.id] = i
 var blocked := followups.duplicate()
 for word: String in recent:
  blocked[word] = true
 for word: String in review:
  blocked[word] = true
 var planned := items.duplicate()
 var tokens := RegEx.create_from_string("[a-z]+(?:'[a-z]*)?")
 var count := 0
 for source: String in review:
  var skill: Dictionary = by_word.get(source, {})
  var id: String = skill.get("id", "")
  if not slots.has(id) or not patterns.has(source):
   continue
  var slot: int = slots[id]
  var row := _adaptive_example(source, skill, planned, slot, blocked, tokens)
  if row.is_empty():
   continue
  planned[slot] = row
  slots.erase(id)
  count += 1
  if count == 2:
   break
 return planned

func _adaptive_example(source: String, skill: Dictionary, items: Array, slot: int,
                        blocked: Dictionary, tokens: RegEx) -> Array:
 var other_answers := {}
 var visible := {}
 for i in items.size():
  if i == slot:
   continue
  var row: Array = items[i]
  other_answers[row[0]] = true
  var sentence := str(row[1]).replace("{word}", " ").replace("’", "'").to_lower()
  for token in tokens.search_all(sentence):
   visible[token.get_string()] = true
 var group: Dictionary = patterns[source]
 var choices: Array = group.words.duplicate()
 choices.shuffle()
 for word: String in choices:
  if blocked.has(word) or visible.has(word) or word == partners.get(source, "") or by_word.get(word, {}) != skill:
   continue
  var row: Array = prompts[word]
  var sentence := str(row[1]).replace("{word}", " ").replace("’", "'").to_lower()
  var leaks := tokens.search_all(sentence).any(
   func(token: RegExMatch) -> bool: return other_answers.has(token.get_string()))
  if not leaks:
   return row
 return []

func load_bank() -> bool:
 if not levels.is_empty():
  return true
 var file := FileAccess.open(SOURCE, FileAccess.READ)
 if file == null:
  return false
 var data: Variant = JSON.parse_string(file.get_as_text())
 if not data is Dictionary or data.get("version") != 1 or not data.get("levels") is Array:
  return false
 var groups := {}
 var topics := {}
 var words := {}
 var rows := {}
 var pairs := {}
 var related := {}
 var card_number := 0
 var sentence_targets := {}
 for level: Variant in data.levels:
  if not level is Dictionary or not level.get("id") is String or not level.get("title") is String or not level.get("band") is String:
   return false
  if groups.has(level.id) or topics.has(level.id) or not level.get("skills") is Array or level.skills.size() != ROUND_SIZE:
   return false
  groups[level.id] = level
  for skill: Variant in level.skills:
   if not skill is Dictionary or not skill.get("id") is String or not skill.get("title") is String or not skill.get("tip") is String:
    return false
   if groups.has(skill.id) or topics.has(skill.id) or not skill.get("items") is Array or skill.items.size() < ROUND_SIZE:
    return false
   topics[skill.id] = skill
   for group: Variant in skill.get("patterns", []):
    if not group is Dictionary or not group.get("words") is Array or not group.get("title") is String or not group.get("write") is String:
     return false
    for source: Variant in group.words:
     if not source is String or related.has(source):
      return false
     related[source] = group
   for row: Variant in skill.items:
    if not row is Array or row.size() != 2 or not row[0] is String or not row[1] is String:
     return false
    if words.has(row[0]) or row[0].length() < 2 or row[0].length() > 24 or row[1].count("{word}") != 1:
     return false
    words[row[0]] = skill
    rows[row[0]] = row
   if not skill.get("pairs", []) is Array:
    return false
   for pair: Variant in skill.get("pairs", []):
    if not pair is Array or pair.size() != 2 or pair[0] == pair[1]:
     return false
    for word: Variant in pair:
     if not word is String or pairs.has(word) or words.get(word) != skill:
      return false
    pairs[pair[0]] = pair[1]
    pairs[pair[1]] = pair[0]
  if not level.get("contrasts", []) is Array:
   return false
  for entry: Variant in level.get("contrasts", []):
   if not entry is Dictionary or not entry.get("anchors") is Array or entry.anchors.size() != 2:
    return false
   if not entry.get("title") is String or not entry.get("model") is String or not entry.get("explain") is String:
    return false
   for word: Variant in entry.anchors:
    if not word is String or not related.has(word) or not words.has(word) or words[word] not in level.skills:
     return false
   if related[entry.anchors[0]] == related[entry.anchors[1]]:
    return false
   if not entry.get("sentences") is Array or entry.sentences.size() != 2:
    return false
   card_number += 1
   entry.card_number = card_number
   for line: Variant in entry.sentences:
    if not line is String or line.count("[") != 2 or line.count("]") != 2:
     return false
    var parts: PackedStringArray = line.replace("]", "[").split("[")
    if line != "%s[%s]%s[%s]%s" % [parts[0], parts[1], parts[2], parts[3], parts[4]]:
     return false
    var sides := [related[entry.anchors[0]], related[entry.anchors[1]]]
    for i in [1, 3]:
     var word := parts[i].to_lower()
     if not words.has(word) or word in entry.anchors or sentence_targets.has(word) or related.get(word) not in sides:
      return false
     sides.erase(related[word])
     sentence_targets[word] = true
 levels = groups
 skills = topics
 by_word = words
 prompts = rows
 if data.get("review_sentences") is Dictionary:
  review_sentences = data.review_sentences
 partners = pairs
 patterns = related
 return not levels.is_empty()

func restore(order: Variant) -> void:
 recent.clear()
 if not order is Array or order.is_empty() or not load_bank():
  return
 var seen := {}
 for word: Variant in order:
  if word is String and by_word.has(word) and not seen.has(word):
   seen[word] = true
   recent.append(word)

func remember(word: String) -> void:
 if by_word.has(word):
  recent.erase(word)
  recent.append(word)

func restore_review(order: Variant, quick: Dictionary, saved: Variant = null) -> void:
 review.clear()
 followups.clear()
 if (not order is Array or order.is_empty()) and (not saved is Dictionary or saved.is_empty()):
  return
 load_bank()
 var valid := prompts.duplicate()
 for group: Dictionary in quick.values():
  for item: Array in group.items:
   valid[item[0]] = item
 if order is Array:
  for word: Variant in order:
   if word is String and valid.erase(word):
    review.append(word)
 # Immediate review takes priority if a damaged save lists a word twice.
 if saved is Dictionary:
  for word: Variant in saved:
   var entry: Variant = saved[word]
   if not valid.has(word) or not entry is Dictionary:
    continue
   var step: Variant = entry.get("step")
   var due: Variant = entry.get("due")
   if (step is int or step is float) and step >= 0 and step < _days.size() and step == int(step) \
     and (due is int or due is float) and due > 0 and due <= 253402300799 and due == int(due):
    followups[word] = {"step":int(step), "due":int(due)}

# Change the queue only at the end of a round. Repeated misses go to the back
# so that a small set of difficult words cannot block the rest of the queue.
func finish_round(answers: Array[Dictionary], now: int) -> void:
 for answer: Dictionary in answers:
  var word: String = answer.word
  if not answer.correct or answer.helped:
   followups.erase(word)
   review.erase(word)
   review.append(word)
   continue
  var step := 0
  if review.has(word):
   review.erase(word)
  elif followups.has(word) and answer.get("at", now) >= followups[word].due:
   step = followups[word].step + 1
  else:
   # A first success or an early repeat in a regular round needs no change.
   continue
  if step < _days.size():
   followups[word] = {"step":step, "due":now + _days[step] * 86400}
  else:
   followups.erase(word)

func due_words(now: int) -> Array[String]:
 var due: Array[String] = []
 for word: String in followups:
  if followups[word].due <= now:
   due.append(word)
 due.sort_custom(func(a: String, b: String) -> bool:
  if followups[a].due == followups[b].due:
   return a < b
  return followups[a].due < followups[b].due)
 return due

# Include words beyond the eight on screen and the other review queue. Future
# appointments are not active yet. This lookup never advances either list.
func pending_review_words(now: int) -> Dictionary:
 var pending := {}
 for word in review:
  pending[word] = true
 for word: String in followups:
  if followups[word].due <= now:
   pending[word] = true
 return pending

# Mask whole spellings in the printed copy only. Preserve punctuation, case and
# the distinction between a contraction, a possessive and a regular plural.
static func cover_spellings(text: String, pending: Dictionary) -> String:
 if pending.is_empty():
  return text
 var normalized := text.to_lower().replace("’", "'").replace("‘", "'")
 var start := 0
 var result := ""
 for token: RegExMatch in _clue_tokens.search_all(normalized):
  if pending.has(token.get_string()):
   result += text.substr(start, token.get_start() - start) + "…"
   start = token.get_end()
 return text if start == 0 else result + text.substr(start)

func review_round(quick: Dictionary, words: Array[String]) -> Array:
 load_bank()
 var pool := []
 for word: String in words.slice(0, ROUND_SIZE):
  # Keep retries familiar, then alternate the two contexts on scheduled visits.
  # Never edit a shared prompt. A missing bank still permits recorded practice.
  if followups.has(word) and int(followups[word].step) % 2 == 0:
   var alternate: Variant = review_sentences.get(word)
   if alternate is String and alternate.count("{word}") == 1:
    pool.append([word, alternate])
    continue
  if prompts.has(word):
   pool.append(prompts[word])
  else:
   for group: Dictionary in quick.values():
    for item: Array in group.items:
     if item[0] == word:
      pool.append(item)
 return pool

func title(id: String) -> String:
 return levels[id].title if levels.has(id) else skills[id].title

# One different library example per successful review pattern. A quick-only
# spelling can start a comparison, but only library words can be drawn here.
# The third field names the source spelling for feedback after the attempt.
func related_round(answers: Array[Dictionary], printed: String) -> Array:
 var blocked := followups.duplicate()
 for word: String in review:
  blocked[word] = true
 for answer: Dictionary in answers:
  blocked[answer.word] = true
  if partners.has(answer.word):
   blocked[partners[answer.word]] = true
 var tokens := RegEx.create_from_string("[a-z]+(?:'[a-z]*)?")
 for token: RegExMatch in tokens.search_all(printed.to_lower()):
  blocked[token.get_string()] = true
 var rank := _recent_rank()
 var result := []
 var selected := {}
 for answer: Dictionary in answers:
  var source: String = answer.word
  if not answer.correct or answer.helped or not patterns.has(source):
   continue
  var group: Dictionary = patterns[source]
  if selected.has(group.words[0]):
   continue
  var choices: Array = group.words.duplicate()
  choices.shuffle()
  choices.sort_custom(func(a: String, b: String) -> bool: return rank.get(a, -1) < rank.get(b, -1))
  for word: String in choices:
   if blocked.has(word) or not prompts.has(word):
    continue
   if group.get("root") == source:
    if word == source + "s":
     continue
   elif mini(source.length(), word.length()) >= 3 and (source.contains(word) or word.contains(source)):
    continue
   # Do not let one visible sentence give away another answer in this round.
   var visible: String = prompts[word][1].replace("{word}", " ").to_lower()
   if result.any(func(row: Array) -> bool: return visible.contains(row[0])):
    continue
   result.append([word, prompts[word][1], source])
   selected[group.words[0]] = true
   blocked[word] = true
   if partners.has(word):
    blocked[partners[word]] = true
   for token: RegExMatch in tokens.search_all(visible):
    blocked[token.get_string()] = true
   break
  if result.size() >= ROUND_SIZE:
   break
 return result

func _recent_rank() -> Dictionary:
 var rank := {}
 for i in recent.size():
  rank[recent[i]] = i
 return rank

func _pick(rows: Array, count: int, rank: Dictionary) -> Array:
 var choices := rows.duplicate()
 # Ties are unseen words. Shuffle them before ordering previously shown words.
 choices.shuffle()
 choices.sort_custom(func(a: Array, b: Array) -> bool: return rank.get(a[0], -1) < rank.get(b[0], -1))
 return choices.slice(0, count)

func draw_pattern(group: Dictionary, count := PATTERN_SIZE, blocked: Dictionary = {}) -> Array:
 # Quick-only anchors can start a related challenge but have no library prompt.
 var rows := []
 for word: String in group.words:
  if prompts.has(word) and not blocked.has(word):
   rows.append(prompts[word])
 return _pick(rows, count, _recent_rank())

func suggested_practice(answers: Array[Dictionary], printed: String, reserved: Dictionary = {}) -> Dictionary:
 var tokens := RegEx.create_from_string("[a-z]+(?:'[a-z]*)?")
 var blocked := followups.duplicate()
 blocked.merge(reserved)
 for word in review:
  blocked[word] = true
 _exclude_printed(blocked, printed, tokens)
 for answer in answers:
  blocked[answer.word] = true
  _exclude_printed(blocked, answer.entered, tokens)
 var comparison := _suggested_comparison(answers, blocked, tokens)
 return _suggested_pattern(answers, blocked, tokens) if comparison.is_empty() else comparison

func _suggested_comparison(answers: Array[Dictionary], blocked: Dictionary, tokens: RegEx) -> Dictionary:
 for answer in answers:
  var expected: String = answer.word
  var entered: String = str(answer.entered).to_lower().replace("’", "'")
  if answer.correct or not answer.attempted or entered != partners.get(expected, ""):
   continue
  if not patterns.has(expected) or not patterns.has(entered) or not by_word.has(expected):
   continue
  var expected_group: Dictionary = patterns[expected]
  var entered_group: Dictionary = patterns[entered]
  if expected_group == entered_group:
   continue
  var level := _level_for_skill(by_word[expected])
  for entry: Dictionary in level.get("contrasts", []):
   var pair := [patterns[entry.anchors[0]], patterns[entry.anchors[1]]]
   if expected_group not in pair or entered_group not in pair:
    continue
   var excluded := blocked.duplicate()
   _exclude_printed(excluded, entry.title, tokens)
   var rows := draw_contrast(entry, excluded)
   if rows.size() == PATTERN_SIZE:
    return {"title":entry.title, "level":level.id, "rows":rows, "contrast":entry, "word":expected}
 return {}

func _suggested_pattern(answers: Array[Dictionary], blocked: Dictionary, tokens: RegEx) -> Dictionary:
 var needs := {}
 for answer in answers:
  var word: String = answer.word
  if not answer.attempted or (answer.correct and not answer.helped) or not patterns.has(word):
   continue
  var group: Dictionary = patterns[word]
  var anchor: String = group.words[0]
  if not needs.has(anchor):
   needs[anchor] = {"group":group, "weight":0, "word":word, "missed":not answer.correct}
  var need: Dictionary = needs[anchor]
  if not answer.correct and not need.missed:
   need.word = word
   need.missed = true
  need.weight += 1 if answer.correct else 2
 var best := {}
 for need: Dictionary in needs.values():
  if need.weight <= best.get("weight", 0):
   continue
  var excluded := blocked.duplicate()
  _exclude_printed(excluded, need.group.title, tokens)
  var rows := draw_pattern(need.group, PATTERN_SIZE, excluded)
  if rows.size() == PATTERN_SIZE:
   best = need
   best.rows = rows
 if not best.is_empty():
  var level := _level_for_skill(by_word[best.rows[0][0]])
  if not level.is_empty():
   return {"title":best.group.title, "level":level.id, "rows":best.rows, "word":best.word}
 return {}

func _level_for_skill(skill: Dictionary) -> Dictionary:
 for level: Dictionary in levels.values():
  if skill in level.skills:
   return level
 return {}

static func _exclude_printed(blocked: Dictionary, printed: String, tokens: RegEx) -> void:
 for token in tokens.search_all(printed.to_lower().replace("’", "'")):
  blocked[token.get_string()] = true

func draw_contrast(entry: Dictionary, blocked: Dictionary = {}) -> Array:
 # Draw separately so a larger group cannot crowd out the smaller one.
 var result := []
 for word: String in entry.anchors:
  var group: Dictionary = patterns[word]
  var rows := draw_pattern(group, 2, blocked)
  if rows.size() != 2:
   return []
  result.append_array(rows)
 result.shuffle()
 return result

func draw(id: String) -> Array:
 if not levels.has(id) and not skills.has(id):
  return []
 var rank := _recent_rank()
 var result := []
 var mixed := levels.has(id)
 var groups: Array = levels[id].skills if mixed else [skills[id]]
 for skill: Dictionary in groups:
  result.append_array(_pick(skill.items, 1 if mixed else ROUND_SIZE, rank))
 if mixed:
  result.shuffle()
 return result
