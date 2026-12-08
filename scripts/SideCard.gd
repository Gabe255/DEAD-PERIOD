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
	var total := HOLD + 0.9 + 0.3 * maxi(int(_cur.get("stars", -1)), 0)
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


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + i * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, col)
