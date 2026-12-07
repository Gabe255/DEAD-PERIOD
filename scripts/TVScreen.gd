extends Control
## What's on the living room TV: Elijah's cartoon, then breaking news, then no signal.

var mode := "show"
var headline := ""
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var s := size
	var f := ThemeDB.fallback_font
	match mode:
		"show":
			draw_rect(Rect2(Vector2.ZERO, s), Color("5ab8f0"))
			draw_rect(Rect2(0, s.y * 0.72, s.x, s.y * 0.28), Color("6ad050"))
			for i in 6:
				var x := fmod(i * 61.0 + _t * 40.0, s.x + 40.0) - 20.0
				draw_circle(Vector2(x, 30 + sin(_t * 3.0 + i) * 10.0), 10.0, Color(1, 1, 1, 0.9))
			var hx := s.x * 0.5 + sin(_t * 2.0) * 60.0
			var hy := s.y * 0.6 - absf(sin(_t * 5.0)) * 40.0
			draw_rect(Rect2(hx - 12, hy - 30, 24, 30), Color("e83a3a"))     # hero
			draw_circle(Vector2(hx, hy - 38), 10.0, Color("f0c090"))
			draw_rect(Rect2(hx - 20, hy - 26, 8, 20), Color("ffd030"))     # cape
			draw_string(f, Vector2(12, 26), "CAPTAIN COMET  ep.6", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("ffffff"))
		"news":
			draw_rect(Rect2(Vector2.ZERO, s), Color("14244a"))
			draw_rect(Rect2(s.x * 0.55, 20, s.x * 0.4, s.y * 0.5), Color("2a4a7a"))   # city map box
			for i in 5:
				draw_circle(Vector2(s.x * 0.6 + fmod(i * 37.0, s.x * 0.3), 40 + fmod(i * 23.0, s.y * 0.4)), 5.0,
					Color(1, 0.2, 0.2, 0.6 + 0.4 * sin(_t * 6.0 + i)))
			draw_circle(Vector2(s.x * 0.25, s.y * 0.42), 24.0, Color("3a2a22"))      # anchor
			draw_rect(Rect2(s.x * 0.25 - 40, s.y * 0.42 + 20, 80, 60), Color("2a2a3a"))
			draw_rect(Rect2(0, s.y - 70, s.x, 30), Color("d82020"))
			draw_string(f, Vector2(10, s.y - 48), "BREAKING NEWS", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("ffffff"))
			draw_rect(Rect2(0, s.y - 40, s.x, 40), Color("f0f0f0"))
			var crawl := "   " + headline + "   STAY INDOORS   " + headline
			var x := s.x - fmod(_t * 70.0, 900.0)
			draw_string(f, Vector2(x, s.y - 14), crawl, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("101010"))
			if fmod(_t, 1.0) < 0.6:
				draw_rect(Rect2(s.x - 58, 8, 50, 22), Color("d82020"))
				draw_string(f, Vector2(s.x - 52, 25), "LIVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ffffff"))
		"static":
			for i in 260:
				var g := randf()
				draw_rect(Rect2(randf() * s.x, randf() * s.y, 8, 4), Color(g, g, g))
		"nosignal":
			var bars := [Color("c0c0c0"), Color("c0c000"), Color("00c0c0"), Color("00c000"), Color("c000c0"), Color("c00000"), Color("0000c0")]
			for i in bars.size():
				draw_rect(Rect2(s.x * i / bars.size(), 0, s.x / bars.size() + 1, s.y), bars[i])
			draw_rect(Rect2(s.x * 0.25, s.y * 0.4, s.x * 0.5, 40), Color(0, 0, 0, 0.8))
			draw_string(f, Vector2(s.x * 0.33, s.y * 0.4 + 28), "NO SIGNAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("ffffff"))
