class_name SideCard
extends Control
## The big moments get a card that slides in from the right side of the screen: house raids (GHOST /
## QUIET / SEEN / LOUD), survivors saved, achievements. A coloured bar sweeps in, the title punches in,
## stars pop one by one, a couple of stat lines, then it slides back out. Cards queue up if several land
## at once. Show one with Game.card.emit({...}) - keys: head, title, sub, stars (0-3, or -1 for none),
## accent (Color), rows ([["Time", "1:42"], ...]).

const W := 340.0
const HOLD := 4.2

var _queue: Array = []
var _cur: Dictionary = {}
var _t := 0.0          # time since this card started
var _slide := 0.0      # 0 = off screen, 1 = in place
var _font: Font
var _font_b: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_font = load("res://assets/fonts/InterDisplay-Bold.otf")
	_font_b = load("res://assets/fonts/Anton-Regular.ttf")
	Game.card.connect(func(d: Dictionary): _queue.append(d))


func _process(delta: float) -> void:
	if _cur.is_empty():
		if _queue.is_empty():
			return
		_cur = _queue.pop_front()
		_t = 0.0
		Sfx.ui("dash", -10.0)
	_t += delta
	var total := (1.9 if _cur.has("icon") else (2.6 if _cur.get("small", false) else HOLD + 0.9 + 0.3 * maxi(int(_cur.get("stars", -1)), 0)))
	if _t < 0.35:
		_slide = ease(_t / 0.35, 0.25)         # fast in, soft landing
	elif _t > total:
		_slide = 1.0 - ease(clampf((_t - total) / 0.3, 0.0, 1.0), 2.5)
	else:
		_slide = 1.0
	# a pop for every star as it lands
	var n := int(_cur.get("stars", -1))
	for i in n:
		var at := 0.55 + i * 0.3
		if _t - delta < at and _t >= at:
			Sfx.ui("blip", -6.0 + i * 1.5)
	if _t > total + 0.32:
		_cur = {}
	queue_redraw()


func _draw() -> void:
	if _cur.is_empty():
		return
	if _cur.has("icon"):
		_draw_icon()
		return
	if _cur.get("small", false):
		_draw_small()
		return
	var vs := get_viewport_rect().size
	var sc := clampf(vs.y / 720.0, 0.75, 1.4)
	var w := W * sc
	var rows: Array = _cur.get("rows", [])
	var h := (118.0 + 24.0 * rows.size()) * sc
	var x := vs.x - (w + 24.0 * sc) * _slide
	var y := vs.y * 0.3
	var accent: Color = _cur.get("accent", Color("9ee860"))
	draw_set_transform(Vector2(x, y))
	# panel: dark, slanted left edge, accent bar that sweeps across the top
	var sl := 18.0 * sc
	draw_colored_polygon(PackedVector2Array([Vector2(sl, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]), Color(0.04, 0.03, 0.07, 0.86))
	var sweep := clampf((_t - 0.1) / 0.35, 0.0, 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(sl, 0), Vector2(sl + (w - sl) * sweep, 0),
		Vector2(sl + (w - sl) * sweep - 3.0 * sc, 5.0 * sc), Vector2(sl - 3.0 * sc, 5.0 * sc)]), accent)
	draw_rect(Rect2(w - 5.0 * sc, 5.0 * sc, 5.0 * sc, h - 5.0 * sc), accent.darkened(0.35))
	# header + title (title slams in: starts big and settles)
	var hx := 30.0 * sc
	draw_string(_font, Vector2(hx, 30.0 * sc), String(_cur.get("head", "")).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * sc), Color(1, 1, 1, 0.7))
	var punch := 1.0 + 0.35 * maxf(0.0, 1.0 - (_t - 0.2) / 0.18) if _t > 0.2 else 0.0
	if punch > 0.0:
		var ts := int(46 * sc * punch)
		draw_string_outline(_font_b, Vector2(hx, 78.0 * sc), String(_cur.get("title", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, ts, int(8 * sc), Color(0, 0, 0, 0.6))
		draw_string(_font_b, Vector2(hx, 78.0 * sc), String(_cur.get("title", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, ts, accent)
	# stars on the right of the title
	var n := int(_cur.get("stars", -1))
	if n >= 0:
		for i in 3:
			var c := Vector2(w - (34.0 + (2 - i) * 34.0) * sc, 58.0 * sc)
			var at := 0.55 + i * 0.3
			var lit := i < n and _t >= at
			var k := 1.0
			if lit:
				k = 1.0 + 0.6 * maxf(0.0, 1.0 - (_t - at) / 0.15)   # pops, then settles
			_star(c, 13.0 * sc * k, accent if lit else Color(1, 1, 1, 0.18))
	draw_string(_font, Vector2(hx, 102.0 * sc), String(_cur.get("sub", "")), HORIZONTAL_ALIGNMENT_LEFT, w - hx - 14.0 * sc, int(15 * sc), Color(1, 1, 1, 0.85))
	for i in rows.size():
		var ry := (128.0 + i * 24.0) * sc
		var fade := clampf((_t - 0.5 - i * 0.12) / 0.2, 0.0, 1.0)
		draw_line(Vector2(hx, ry - 17.0 * sc), Vector2(w - 18.0 * sc, ry - 17.0 * sc), Color(1, 1, 1, 0.08 * fade), 1.0)
		draw_string(_font, Vector2(hx, ry), String(rows[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * sc), Color(1, 1, 1, 0.6 * fade))
		draw_string(_font, Vector2(hx, ry), String(rows[i][1]), HORIZONTAL_ALIGNMENT_RIGHT, w - hx - 18.0 * sc, int(15 * sc), Color(1, 1, 1, fade))
	draw_set_transform(Vector2.ZERO)


## Emblem only: a big icon (ghost face, eye, burst) pops in on the right side, holds, then drifts up and fades.
## A slim banner under the compass (achievements): one line, out of the way.
func _draw_small() -> void:
	var vs := get_viewport_rect().size
	var sc := clampf(vs.y / 720.0, 0.7, 1.2)
	var accent: Color = _cur.get("accent", Color("ffc83a"))
	var txt := "%s  ·  %s" % [String(_cur.get("title", "")), String(_cur.get("sub", ""))]
	var fs := int(15 * sc)
	var tw := _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var w := tw + 58.0 * sc
	var h := 30.0 * sc
	var y := 44.0 * sc - (1.0 - _slide) * 60.0 * sc
	var x := (vs.x - w) * 0.5
	draw_rect(Rect2(x, y, w, h), Color(0.04, 0.03, 0.07, 0.82 * _slide))
	draw_rect(Rect2(x, y + h - 2.0 * sc, w, 2.0 * sc), Color(accent, _slide))
	draw_circle(Vector2(x + 16.0 * sc, y + h * 0.5), 6.0 * sc, Color(accent, _slide))    # medal
	draw_string(_font, Vector2(x + 32.0 * sc, y + h * 0.5 + fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, _slide))


func _draw_icon() -> void:
	var vs := get_viewport_rect().size
	var sc := clampf(vs.y / 720.0, 0.75, 1.4)
	var accent: Color = _cur.get("accent", Color.WHITE)
	var total := 1.9
	var a := clampf(_t / 0.15, 0.0, 1.0) * (1.0 - clampf((_t - total) / 0.32, 0.0, 1.0))
	var pop := 1.0 + 0.45 * maxf(0.0, 1.0 - _t / 0.22)          # starts big, snaps to size
	var lift := maxf(0.0, _t - total) * 60.0 * sc
	var c := Vector2(vs.x - 120.0 * sc, vs.y * 0.42 - lift)
	var r := 46.0 * sc * pop
	var col := Color(accent, a)
	var dark := Color(0.04, 0.03, 0.08, a * 0.9)
	draw_circle(c, r * 1.25, Color(accent, a * 0.12))         # soft halo
	match String(_cur["icon"]):
		"ghost":
			var pts := PackedVector2Array()
			for i in 17:                                       # dome
				var ang := PI + i * PI / 16.0
				pts.append(c + Vector2(cos(ang) * r * 0.8, sin(ang) * r * 0.8 - r * 0.1))
			for i in 7:                                        # wavy hem
				var x := c.x + r * 0.8 - i * (r * 1.6 / 6.0)
				pts.append(Vector2(x, c.y + r * (0.85 if i % 2 == 0 else 0.6)))
			draw_colored_polygon(pts, col)
			for ex in [-0.3, 0.3]:                             # hollow eyes
				_oval(c + Vector2(ex * r, -r * 0.15), Vector2(r * 0.13, r * 0.2), dark)
			_oval(c + Vector2(0, r * 0.25), Vector2(r * 0.1, r * 0.13), dark)   # "ooo" mouth
		"eye_closed":
			var arc := PackedVector2Array()
			for i in 13:
				var ang := i * PI / 12.0
				arc.append(c + Vector2(cos(ang) * r * 0.85, sin(ang) * r * 0.45))
			draw_polyline(arc, col, 6.0 * sc, true)
			for i in 5:
				var ang := 0.35 + i * (PI - 0.7) / 4.0
				var p0 := c + Vector2(cos(ang) * r * 0.85, sin(ang) * r * 0.45)
				draw_line(p0, p0 + Vector2(cos(ang), sin(ang)) * r * 0.25, col, 4.0 * sc)
		"eye":
			var top := PackedVector2Array(); var bot := PackedVector2Array()
			for i in 13:
				var x := -1.0 + i / 6.0
				top.append(c + Vector2(x * r * 0.9, -(1.0 - x * x) * r * 0.5))
				bot.append(c + Vector2(x * r * 0.9, (1.0 - x * x) * r * 0.5))
			bot.reverse()
			draw_colored_polygon(top + bot, col)
			draw_circle(c, r * 0.3, dark)
			draw_circle(c + Vector2(r * 0.09, -r * 0.09), r * 0.08, col)
		"burst":
			var pts := PackedVector2Array()
			for i in 24:
				var ang := i * TAU / 24.0
				pts.append(c + Vector2(cos(ang), sin(ang)) * r * (1.0 if i % 2 == 0 else 0.55))
			draw_colored_polygon(pts, col)
			draw_string(_font_b, c + Vector2(-r * 0.32, r * 0.25), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, int(r * 0.9), dark)
	var word := String(_cur.get("title", ""))
	var fs := int(34 * sc)
	var tw := _font_b.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string_outline(_font_b, Vector2(c.x - tw * 0.5, c.y + r * 1.0 + 40.0 * sc), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(8 * sc), Color(0, 0, 0, a * 0.7))
	draw_string(_font_b, Vector2(c.x - tw * 0.5, c.y + r * 1.0 + 40.0 * sc), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _oval(c: Vector2, rad: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var ang := i * TAU / 16.0
		pts.append(c + Vector2(cos(ang) * rad.x, sin(ang) * rad.y))
	draw_colored_polygon(pts, col)


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + i * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, col)
