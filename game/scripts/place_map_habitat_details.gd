extends PanelContainer

signal back_requested

const PROFILES = preload("res://data/woodland_habitat_profiles.json")
const SECTIONS := {
 "reference":"Real-world reference",
 "plants":"Plants",
 "animals":"Animals",
 "insects":"Insects",
 "tip":"Where to look",
}

var habitat_name: Label
var description: Label
var back_button: Button
var scroll: ScrollContainer
var section_labels := {}

func _init() -> void:
 name = "HabitatDetails"
 var skin := StyleBoxFlat.new()
 skin.bg_color = Color("#10211d")
 skin.border_color = Color("#35564b")
 skin.set_border_width_all(1)
 skin.set_corner_radius_all(9)
 skin.set_content_margin_all(11)
 add_theme_stylebox_override("panel",skin)
 var layout := VBoxContainer.new()
 layout.add_theme_constant_override("separation",8)
 add_child(layout)
 back_button = Button.new()
 back_button.text = "Back to legend"
 back_button.focus_mode = Control.FOCUS_NONE
 back_button.pressed.connect(func() -> void: back_requested.emit())
 back_button.hide()
 layout.add_child(back_button)
 scroll = ScrollContainer.new()
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
 layout.add_child(scroll)
 var article := VBoxContainer.new()
 article.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 article.add_theme_constant_override("separation",10)
 scroll.add_child(article)
 habitat_name = _text(19,Color("#f0d698"))
 article.add_child(habitat_name)
 description = _text(14,Color("#e6eee4"))
 article.add_child(description)
 for field: String in SECTIONS:
  var section := VBoxContainer.new()
  section.add_theme_constant_override("separation",1)
  article.add_child(section)
  var heading := _text(14,Color("#afceb8"))
  heading.text = SECTIONS[field]
  section.add_child(heading)
  var label := _text(14,Color("#e6eee4"))
  section.add_child(label)
  section_labels[field] = label
 set_profile(&"","Habitat details",Color("#f0d698"))

func _text(points: int, color: Color) -> Label:
 var label := Label.new()
 label.add_theme_font_size_override("font_size",points)
 label.add_theme_color_override("font_color",color)
 label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 return label

func set_profile(id: StringName, title: String, color: Color) -> void:
 var profile: Dictionary = PROFILES.data.get(String(id),{})
 habitat_name.text = title
 habitat_name.add_theme_color_override("font_color",color.lightened(.30))
 var prompt := "Select a habitat or landmark in the legend." if id.is_empty() else "Habitat notes are unavailable."
 description.text = profile.get("description",prompt)
 for field: String in section_labels:
  var label: Label = section_labels[field]
  label.text = profile.get(field,"")
  label.get_parent().visible = not label.text.is_empty()
 scroll.scroll_vertical = 0
