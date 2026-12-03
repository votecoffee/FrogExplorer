extends ResourceFormatLoader

# Native city meshes refer to the original photographs by path. A ROS install
# copies those photographs and the meshes, but has its own Godot import cache.
const EXTENSIONS = ["jpg", "jpeg", "png", "svg"]
var folders: Dictionary = {}

func _init(catalog: Array[Dictionary]) -> void:
 for place in catalog:
  if place.get("distribution") != "optional_download":continue
  var manifest = str(place.get("tile_manifest", ""))
  if not manifest.begins_with("res://assets/worlds/") or not FileAccess.file_exists(manifest):continue
  var pack = manifest.get_base_dir().simplify_path()
  if not pack.begins_with("res://assets/worlds/"):continue
  folders[pack.path_join("shared")] = true
  folders[pack.path_join("credits")] = true

func _get_recognized_extensions() -> PackedStringArray:
 return PackedStringArray(EXTENSIONS)

func _handles_type(type: StringName) -> bool:
 return type == &"" or type == &"Texture2D" or type == &"ImageTexture"

func _recognize_path(path: String, type: StringName) -> bool:
 return (_handles_type(type) and path.get_extension().to_lower() in EXTENSIONS
  and folders.has(path.get_base_dir()) and FileAccess.file_exists(path))

func _get_resource_type(path: String) -> String:
 return "ImageTexture" if _recognize_path(path, &"") else ""

func _exists(path: String) -> bool:
 return _recognize_path(path, &"")

func _load(path: String, _original_path: String, _use_sub_threads: bool, _cache_mode: int) -> Variant:
 var bytes := FileAccess.get_file_as_bytes(path)
 if bytes.is_empty():return ERR_CANT_OPEN
 var image := Image.new()
 var result := ERR_FILE_UNRECOGNIZED
 match path.get_extension().to_lower():
  "jpg","jpeg":result=image.load_jpg_from_buffer(bytes)
  "png":result=image.load_png_from_buffer(bytes)
  "svg":result=image.load_svg_from_buffer(bytes)
 return ImageTexture.create_from_image(image) if result == OK else result
