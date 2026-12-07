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


const PORTRAITS := {"Elijah": "elijah", "Jordan": "jordan", "Mina": "mina", "Anna": "anna", "Ray": "ray",
	"Mom": "mom", "Bella": "bella", "Rosa": "rosa", "Dev": "dev", "Mr.": "okafor", "Tyler": "tyler",
	"Kid": "kid2", "Girl": "girl", "Teacher": "civ"}
static var _font_body: Font
static var _font_name: Font
var _portrait: TextureRect
var _pframe: PanelContainer
var _pstyle: StyleBoxFlat
var _accent: ColorRect
var _box_h := 150.0
var _who := ""
var _t := 0.0


func _init(width := 900.0, font := 24) -> void:
	if _font_body == null:
		_font_body = load("res://assets/fonts/Inter-SemiBold.otf")
		_font_name = load("res://assets/fonts/InterDisplay-Bold.otf")
	_style = StyleBoxFlat.new()
	_style.bg_color = Color(0.035, 0.035, 0.05, 0.92)
	_style.border_color = Color(1, 1, 1, 0.08)
	_style.set_border_width_all(1)
	_style.set_corner_radius_all(14)
	_style.content_margin_left = 16; _style.content_margin_right = 22
	_style.content_margin_top = 14; _style.content_margin_bottom = 14
	_style.shadow_color = Color(0, 0, 0, 0.55); _style.shadow_size = 14
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", _style)
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	anchor_left = 0.5; anchor_right = 0.5; anchor_top = 1.0; anchor_bottom = 1.0
	offset_left = -width * 0.5; offset_right = width * 0.5
	offset_top = -210; offset_bottom = -60
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(row)
	# portrait: the speaker's face in a frame of their color
	_pframe = PanelContainer.new()
	_pstyle = StyleBoxFlat.new()
	_pstyle.bg_color = Color(0.12, 0.12, 0.16)
	_pstyle.set_border_width_all(3)
	_pstyle.set_corner_radius_all(10)
	_pstyle.content_margin_left = 3; _pstyle.content_margin_right = 3; _pstyle.content_margin_top = 3; _pstyle.content_margin_bottom = 3
	_pframe.add_theme_stylebox_override("panel", _pstyle)
	_pframe.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_pframe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_pframe)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(96, 96)
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.pivot_offset = Vector2(48, 96)
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pframe.add_child(_portrait)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	_name_tag = PanelContainer.new()        # kept for older callers; the name is plain bold text now
	_name = Label.new()
	_name.add_theme_font_override("font", _font_name)
	_name.add_theme_font_size_override("font_size", int(font * 0.95))
	_name.add_theme_color_override("font_color", Color("c8a8ff"))
	_name.add_theme_constant_override("outline_size", 0)
	col.add_child(_name)
	_accent = ColorRect.new()                  # thin colored underline under the name
	_accent.custom_minimum_size = Vector2(46, 3)
	_accent.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_accent)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(width - 190.0, 56)
	_text.add_theme_font_override("font", _font_body)
	_text.add_theme_font_size_override("font_size", font)
	_text.add_theme_color_override("font_color", Color("f4f0ff"))
	_text.add_theme_constant_override("line_spacing", 4)
	_text.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_text.add_theme_constant_override("shadow_offset_x", 1)
	_text.add_theme_constant_override("shadow_offset_y", 2)
	col.add_child(_text)
	_tag_style = StyleBoxFlat.new()
	_hint = Label.new()   # "[E]" / "[tap TALK]" in the bottom-right corner while talking
	_hint.add_theme_font_override("font", _font_body)
	_hint.add_theme_font_size_override("font_size", int(font * 0.62))
	_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	_hint.anchor_left = 1.0; _hint.anchor_right = 1.0; _hint.anchor_top = 1.0; _hint.anchor_bottom = 1.0
	_hint.offset_left = -190; _hint.offset_right = -16; _hint.offset_top = -28; _hint.offset_bottom = -6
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
		_who = ""
		return
	var first := who.get_slice(" ", 0)
	var c: Color = COLORS.get(first, Color("ffb8a0"))
	var narr := who == ""
	if not visible or who != _who:
		# new speaker: the box slides up a little and fades in
		modulate.a = 0.0
		var tw := create_tween().set_parallel()
		tw.tween_property(self, "modulate:a", 1.0, 0.18)
		_panel.position.y = 14.0
		tw.tween_property(_panel, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	visible = true
	_who = who
	_pstyle.border_color = c
	_accent.color = c
	_accent.visible = not narr
	_name.visible = not narr
	_name.text = who
	_name.add_theme_color_override("font_color", c.lightened(0.15))
	var pid: String = PORTRAITS.get(first, "")
	_pframe.visible = pid != ""
	if pid != "":
		_portrait.texture = load("res://assets/portraits/%s.png" % pid)
	_style.border_color = Color(c.r, c.g, c.b, 0.35) if not narr else Color(1, 1, 1, 0.08)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if narr else HORIZONTAL_ALIGNMENT_LEFT
	_text.add_theme_color_override("font_color", Color("e8e4f0") if narr else Color("f8f6ff"))
	_type.show(text, first)


func _process(delta: float) -> void:
	# the portrait bobs while the line is being "spoken"
	_t += delta
	if visible and _portrait and _type:
		var talking := _type.typing()
		_portrait.scale = Vector2.ONE * (1.0 + (0.035 * absf(sin(_t * 14.0)) if talking else 0.0))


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
