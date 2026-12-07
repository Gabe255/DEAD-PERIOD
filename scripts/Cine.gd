class_name Cine
## Movie touches for cutscenes: black bars that slide in top and bottom, and the story-caption style
## (bold font, soft shadow, letter-spaced) for "Behind the school..." style lines and title cards.

## Two black bars on `parent` (a full-screen Control or CanvasLayer). Returns [top, bottom].
static func bars(parent: Node) -> Array:
	var out := []
	for top in [true, false]:
		var b := ColorRect.new()
		b.color = Color(0, 0, 0, 1)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.anchor_left = 0.0; b.anchor_right = 1.0
		b.anchor_top = 0.0 if top else 1.0
		b.anchor_bottom = 0.0 if top else 1.0
		parent.add_child(b)
		out.append(b)
	return out


## k: 0 (hidden) .. 1 (full). Bars are 9% of the screen height.
static func set_bars(b: Array, k: float) -> void:
	if b.is_empty():
		return
	var h: float = b[0].get_viewport_rect().size.y * 0.07 * k
	b[0].offset_top = 0.0; b[0].offset_bottom = h
	b[1].offset_top = -h; b[1].offset_bottom = 0.0


static func style_caption(l: Label, size := 30) -> void:
	l.add_theme_font_override("font", load("res://assets/fonts/InterDisplay-Bold.otf"))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_y", 4)
	l.add_theme_constant_override("line_spacing", 6)
