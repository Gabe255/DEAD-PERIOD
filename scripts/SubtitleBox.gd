class_name SubtitleBox
extends Control
## Cutscene / dialogue box: dark panel along the bottom, the speaker's name on a colored tag,
## the line typed out letter by letter. say("Jordan", "...") or say_line("Jordan: ...").

const COLORS := {
	"Elijah": Color("c8a8ff"), "Jordan": Color("6ad0ff"), "Mina": Color("ff8ac8"), "Anna": Color("ffb460"),
	"Ray": Color("d8c08a"), "Bella": Color("ffd890"), "Mom": Color("ff9a8a"), "PA": Color("e0e0e0"),
	"TV": Color("e0e0e0"),
}
var _name_tag: PanelContainer
var _panel: PanelContainer
var _name: Label
var _text: Label
var _type: TypeText
var _style: StyleBoxFlat
var _tag_style: StyleBoxFlat
var _hint: Label


func _init(width := 900.0, font := 24) -> void:
	_style = StyleBoxFlat.new()
	_style.bg_color = Color(0.04, 0.04, 0.06, 0.88)
	_style.border_color = Color("c8a8ff")
	_style.border_width_left = 6
	_style.border_width_top = 2; _style.border_width_bottom = 2; _style.border_width_right = 2
	_style.set_corner_radius_all(4)
	_style.content_margin_left = 22; _style.content_margin_right = 22
	_style.content_margin_top = 30; _style.content_margin_bottom = 16
	_style.shadow_color = Color(0, 0, 0, 0.5); _style.shadow_size = 8
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", _style)
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	anchor_left = 0.5; anchor_right = 0.5; anchor_top = 1.0; anchor_bottom = 1.0
	offset_left = -width * 0.5; offset_right = width * 0.5
	offset_top = -210; offset_bottom = -60
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(width - 50.0, 56)
	_text.add_theme_font_size_override("font_size", font)
	_text.add_theme_color_override("font_color", Color("f4f0ff"))
	_text.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_text.add_theme_constant_override("shadow_offset_x", 2)
	_text.add_theme_constant_override("shadow_offset_y", 2)
	_panel.add_child(_text)
	# name tag sits on the top edge of the box
	_name_tag = PanelContainer.new()
	_tag_style = StyleBoxFlat.new()
	_tag_style.bg_color = Color("c8a8ff")
	_tag_style.set_corner_radius_all(3)
	_tag_style.content_margin_left = 12; _tag_style.content_margin_right = 12
	_tag_style.content_margin_top = 2; _tag_style.content_margin_bottom = 2
	_name_tag.add_theme_stylebox_override("panel", _tag_style)
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", int(font * 0.8))
	_name.add_theme_color_override("font_color", Color("12101a"))
	_name_tag.add_child(_name)
	_name_tag.position = Vector2(16, -16)
	_name_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_name_tag)   # plain Control parent: the tag floats over the box's top edge
	_hint = Label.new()   # "[E]" / "[tap TALK]" in the bottom-right corner while talking
	_hint.add_theme_font_size_override("font_size", int(font * 0.7))
	_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	_hint.anchor_left = 1.0; _hint.anchor_right = 1.0; _hint.anchor_top = 1.0; _hint.anchor_bottom = 1.0
	_hint.offset_left = -170; _hint.offset_right = -14; _hint.offset_top = -30; _hint.offset_bottom = -6
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)
	visible = false


func _ready() -> void:
	_type = TypeText.new(_text)
	add_child(_type)


func say(who: String, text: String) -> void:
	if text == "":
		visible = false
		return
	visible = true
	var c: Color = COLORS.get(who.get_slice(" ", 0), Color("ffb8a0"))
	_style.border_color = c
	_tag_style.bg_color = c
	_name_tag.visible = who != ""
	_name.text = who.to_upper()
	# each character's lines are tinted their own color (narration stays plain)
	_text.add_theme_color_override("font_color", Color("f4f0ff") if who == "" else c.lerp(Color.WHITE, 0.45))
	_type.show(text, who.get_slice(" ", 0))


## "Jordan: yo" -> name tag "JORDAN", text "yo".
func say_line(line: String) -> void:
	var i := line.find(": ")
	if i > 0 and i < 24:
		say(line.substr(0, i), line.substr(i + 2))
	else:
		say("", line)


func set_hint(h: String) -> void:
	_hint.text = h


func set_text_tail(extra: String) -> void:
	_text.text += extra


func typing() -> bool:
	return _type.typing()


func finish() -> void:
	_type.finish()
