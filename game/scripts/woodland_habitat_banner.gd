extends Control

const TINTS := [Color("#ffe290"),Color("#96e8c0"),Color("#dceada"),Color("#f4b9a6")]
const BURST_LENGTH := 2.5

var title: Label
var split := false
var burst_age := BURST_LENGTH

func _ready() -> void:
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
 offset_bottom = 128.0 if split else 176.0
 title = Label.new()
 title.mouse_filter = Control.MOUSE_FILTER_IGNORE
 title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 title.add_theme_color_override("font_color",Color("#fff1c2"))
 title.add_theme_color_override("font_shadow_color",Color("#0b1814"))
 title.add_theme_color_override("font_outline_color",Color("#152620"))
 title.add_theme_constant_override("outline_size",10 if not split else 6)
 title.add_theme_constant_override("shadow_offset_y",3)
 add_child(title)
 title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 resized.connect(_fit)
 _fit()
 hide()

func _fit() -> void:
 title.add_theme_font_size_override("font_size",clampi(roundi(size.x*.045),17,28 if split else 38))
 title.offset_left = size.x*.22 if split else size.x*.24
 title.offset_right = -title.offset_left

func show_notice(text: String, remaining: float, elapsed: float) -> void:
 var visible_now := remaining>0.0
 visible = visible_now
 if not visible_now:return
 title.text = text
 title.modulate.a = smoothstep(0.0,.48,remaining)
 burst_age = elapsed
 queue_redraw()

func _draw() -> void:
 if burst_age>=BURST_LENGTH:return
 var center := Vector2(size.x*.5,size.y*.53)
 for index in 34:
  var angle := index*2.399963
  var age := maxf(0.0,burst_age-float(index%5)*.055)
  var fling := Vector2.from_angle(angle)*Vector2(minf(220.0,size.x*.29),94.0)
  var position := center+fling*(1.0-exp(-3.0*age))+Vector2(0,57.0*age*age)
  var tint: Color = TINTS[index%TINTS.size()]
  tint.a = .92*(1.0-smoothstep(.60,BURST_LENGTH,age))
  draw_circle(position,2.0+float(index%4)*.75,tint,true,-1.0,true)
