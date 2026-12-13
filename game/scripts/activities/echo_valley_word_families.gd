extends RefCounted
## Optional print-only practice. Reading or rebuilding a word never awards a check.
const SOURCE := "res://data/echo_course/word_families.json"
const ROUND_SIZE := 5

var decks: Dictionary = {}
var vocabulary: Dictionary = {}
# One oldest-to-newest queue across menus. Shared words keep their position
# when the learner moves from a named family to a mixed deck or another chapter.
var recent: Array[String] = []

func load_bank() -> bool:
 if not decks.is_empty():
  return true
 var file := FileAccess.open(SOURCE, FileAccess.READ)
 if file == null:
  return false
 var data: Variant = JSON.parse_string(file.get_as_text())
 if not data is Dictionary or data.get("version") != 1 or not data.get("decks") is Array:
  return false
 var entries := {}
 var words := {}
 for deck: Variant in data.decks:
  if not deck is Dictionary or not deck.get("id") is String or entries.has(deck.id) or not deck.get("title") is String:
   return false
  if not deck.get("lessons") is Array or deck.lessons.is_empty() or not deck.get("groups") is Array or deck.groups.is_empty():
   return false
  var pool: Array[String] = []
  for group: Variant in deck.groups:
   if not group is Dictionary or not group.get("label") is String or not group.get("words") is Array or group.words.is_empty():
    return false
   for word: Variant in group.words:
    if not word is String or word.length() < 2 or word in pool:
     return false
    pool.append(word)
    words[word] = true
  deck.pool = pool
  entries[deck.id] = deck
 decks = entries
 vocabulary = words
 return not decks.is_empty()

func restore(order: Variant) -> void:
 recent.clear()
 if not order is Array or order.is_empty() or not load_bank():
  return
 var known := {}
 for word: Variant in order:
  if word is String and vocabulary.has(word) and not known.has(word):
   known[word] = true
   recent.append(word)

func pool_for(id: String, group: int) -> Array:
 if not decks.has(id):
  return []
 var deck: Dictionary = decks[id]
 if group == -1:
  return deck.pool
 if group < 0 or group >= deck.groups.size():
  return []
 return deck.groups[group].words

func draw_word(id: String, group: int) -> String:
 var pool := pool_for(id, group)
 if pool.is_empty():
  return ""
 var unused := {}
 for word: String in pool:
  unused[word] = true
 var oldest := ""
 for word: String in recent:
  if unused.erase(word) and oldest.is_empty():
   oldest = word
 var next: String = oldest if unused.is_empty() else unused.keys().pick_random()
 recent.erase(next)
 recent.append(next)
 return next

static func shuffled_letters(word: String) -> Array[String]:
 var letters: Array[String] = []
 for letter in word:
  letters.append(letter)
 letters.shuffle()
 # A shuffled answer may still match the original, especially on a two-letter word.
 if "".join(letters) == word:
  letters.append(letters.pop_front())
 return letters
