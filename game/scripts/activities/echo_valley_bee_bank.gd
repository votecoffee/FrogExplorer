extends RefCounted
## Skill and mixed rounds share an oldest-first history for each player.
const SOURCE := "res://data/echo_course/spelling_bee.json"
const ROUND_SIZE := 8

var levels: Dictionary = {}
var skills: Dictionary = {}
var by_word: Dictionary = {}
var prompts: Dictionary = {}
var partners: Dictionary = {}
var recent: Array[String] = []
var review: Array[String] = []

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
 levels = groups
 skills = topics
 by_word = words
 prompts = rows
 partners = pairs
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

func restore_review(order: Variant, quick: Dictionary) -> void:
 review.clear()
 if not order is Array or order.is_empty():
  return
 load_bank()
 var valid := prompts.duplicate()
 for group: Dictionary in quick.values():
  for item: Array in group.items:
   valid[item[0]] = item
 for word: Variant in order:
  if word is String and valid.erase(word):
   review.append(word)

# Change the queue only at the end of a round. Repeated misses go to the back
# so that a small set of difficult words cannot block the rest of the queue.
func finish_round(answers: Array[Dictionary]) -> void:
 for answer: Dictionary in answers:
  review.erase(answer.word)
  if not answer.correct or answer.helped:
   review.append(answer.word)

func review_round(quick: Dictionary) -> Array:
 load_bank()
 var pool := []
 for word: String in review.slice(0, ROUND_SIZE):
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

func draw(id: String) -> Array:
 if not levels.has(id) and not skills.has(id):
  return []
 var rank := {}
 for i in recent.size():
  rank[recent[i]] = i
 var result := []
 var mixed := levels.has(id)
 var groups: Array = levels[id].skills if mixed else [skills[id]]
 for skill: Dictionary in groups:
  var choices: Array = skill.items.duplicate()
  # Ties are unseen words. Shuffle them before ordering previously shown words.
  choices.shuffle()
  choices.sort_custom(func(a: Array, b: Array) -> bool: return rank.get(a[0], -1) < rank.get(b[0], -1))
  result.append_array(choices.slice(0, 1 if mixed else ROUND_SIZE))
 if mixed:
  result.shuffle()
 return result
