extends RefCounted

const SLOT_COUNT := 6
const MAX_NAME_LENGTH := 24
const SLOTS_DIRECTORY := "players-v1"
const NAME_FILE := "player-name.txt"
const SETTINGS_FILE := "explorer-settings-v1.json"

var root := "user://"

func folder(slot: int) -> String:
 if slot == 1:
  return root
 return root.path_join(SLOTS_DIRECTORY).path_join("slot-%d" % slot)

func exists(slot: int) -> bool:
 return slot == 1 or (slot in range(2, SLOT_COUNT + 1) and DirAccess.dir_exists_absolute(folder(slot)))

func slots() -> Array[int]:
 var result: Array[int] = []
 for slot in range(1, SLOT_COUNT + 1):
  if exists(slot):
   result.append(slot)
 return result

func nickname(slot: int) -> String:
 var path := folder(slot).path_join(NAME_FILE)
 if not FileAccess.file_exists(path):
  return ""
 var file := FileAccess.open(path, FileAccess.READ)
 if file == null or file.get_length() > MAX_NAME_LENGTH * 4 + 1:
  return ""
 var label := file.get_as_text().strip_edges()
 return label if _valid_name(label) else ""

func title(slot: int) -> String:
 var label := nickname(slot)
 return "Player %d" % slot if label.is_empty() else "%s · Slot %d" % [label, slot]

func create(slot: int, label: String) -> Error:
 if slot not in range(2, SLOT_COUNT + 1) or not _valid_name(label):
  return ERR_INVALID_PARAMETER
 if exists(slot):
  return ERR_ALREADY_EXISTS
 var path := folder(slot)
 var result := DirAccess.make_dir_recursive_absolute(path.get_base_dir())
 if result != OK:
  return result
 result = DirAccess.make_dir_absolute(path)
 if result != OK:
  return result
 if not label.is_empty():
  result = rename(slot, label)
  if result != OK:
   DirAccess.remove_absolute(path)
 return result

func rename(slot: int, label: String) -> Error:
 if not exists(slot) or not _valid_name(label):
  return ERR_INVALID_PARAMETER
 return _write(folder(slot).path_join(NAME_FILE), label + "\n")

func read_settings(slot: int) -> Dictionary:
 var path := folder(slot).path_join(SETTINGS_FILE)
 if not FileAccess.file_exists(path):
  return {}
 var stored: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
 return stored if stored is Dictionary else {}

func write_settings(slot: int, settings: Dictionary) -> Error:
 if not exists(slot):
  return ERR_INVALID_PARAMETER
 return _write(folder(slot).path_join(SETTINGS_FILE), JSON.stringify(settings) + "\n")

func _write(destination: String, text: String) -> Error:
 var path := ProjectSettings.globalize_path(destination)
 var temporary := "%s.%d.%d.part" % [path, OS.get_process_id(), Time.get_ticks_usec()]
 var file := FileAccess.open(temporary, FileAccess.WRITE)
 if file == null:
  return FileAccess.get_open_error()
 file.store_string(text)
 file.flush()
 var result := file.get_error()
 file.close()
 if result == OK:
  result = DirAccess.rename_absolute(temporary, path)
 if result != OK:
  DirAccess.remove_absolute(temporary)
 return result

func _valid_name(label: String) -> bool:
 if label.length() > MAX_NAME_LENGTH:
  return false
 for index in label.length():
  var codepoint := label.unicode_at(index)
  if codepoint < 32 or codepoint == 127:
   return false
 return true
