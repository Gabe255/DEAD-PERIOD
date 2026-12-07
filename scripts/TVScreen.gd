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
			# cuts every few seconds: anchor desk -> street footage -> map of cases -> anchor...
			var shot := int(_t / 5.0) % 3
			if shot == 0:
				draw_rect(Rect2(Vector2.ZERO, s), Color("14244a"))
				draw_rect(Rect2(0, s.y * 0.62, s.x, s.y * 0.2), Color("0c1830"))           # desk
				draw_rect(Rect2(s.x * 0.58, 18, s.x * 0.36, s.y * 0.38), Color("2a4a7a"))   # over-the-shoulder box
				draw_string(f, Vector2(s.x * 0.6, 50), "HEALTH ALERT", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ffd040"))
				draw_circle(Vector2(s.x * 0.76, s.y * 0.3), 16.0, Color("d83030"))
				var ax := s.x * 0.3
				draw_rect(Rect2(ax - 46, s.y * 0.42, 92, s.y * 0.22), Color("2a2a3a"))      # suit
				draw_rect(Rect2(ax - 6, s.y * 0.42, 12, 26), Color("c02828"))               # tie
				draw_circle(Vector2(ax, s.y * 0.33), 28.0, Color("8a5a3a"))                 # head
				draw_rect(Rect2(ax - 28, s.y * 0.33 - 30, 56, 16), Color("201410"))         # hair
				draw_circle(Vector2(ax - 10, s.y * 0.32), 3.0, Color("101010"))
				draw_circle(Vector2(ax + 10, s.y * 0.32), 3.0, Color("101010"))
				var mo := absf(sin(_t * 13.0)) * 7.0 * (0.4 + 0.6 * absf(sin(_t * 2.3)))   # talking
				draw_rect(Rect2(ax - 8, s.y * 0.33 + 12, 16, 2 + mo), Color("401818"))
			elif shot == 1:
				# shaky phone footage outside the hospital: flashing lights, people running
				var shake := Vector2(sin(_t * 23.0) * 3.0, cos(_t * 19.0) * 3.0)
				draw_rect(Rect2(Vector2.ZERO, s), Color("2a2a30"))
				draw_rect(Rect2(shake + Vector2(0, s.y * 0.15), Vector2(s.x, s.y * 0.4)), Color("6a6a72"))   # building
				for i in 8:
					draw_rect(Rect2(shake + Vector2(20 + i * 60, s.y * 0.2), Vector2(30, 24)), Color("e8e0a0") if (i + int(_t)) % 3 else Color("3a3a40"))
				draw_rect(Rect2(shake + Vector2(0, s.y * 0.55), Vector2(s.x, s.y * 0.45)), Color("3a3a40"))
				var blink := fmod(_t * 4.0, 1.0) < 0.5
				draw_rect(Rect2(shake + Vector2(s.x * 0.6, s.y * 0.45), Vector2(120, 50)), Color("f0f0f0"))   # ambulance
				draw_rect(Rect2(shake + Vector2(s.x * 0.6 + 10, s.y * 0.43), Vector2(30, 8)), Color("ff3030") if blink else Color("3050ff"))
				for i in 5:
					var px := fmod(i * 97.0 + _t * (60.0 + i * 15.0), s.x + 40.0) - 20.0
					var py := s.y * 0.7 + (i % 3) * 14.0
					var leg := sin(_t * 14.0 + i) * 6.0
					draw_rect(Rect2(shake + Vector2(px - 5, py - 30), Vector2(10, 22)), Color("4a5a8a") if i % 2 else Color("8a4a3a"))
					draw_circle(shake + Vector2(px, py - 36), 6.0, Color("c09070"))
					draw_line(shake + Vector2(px, py - 8), shake + Vector2(px + leg, py + 6), Color("202020"), 3.0)
				draw_string(f, Vector2(10, 28), "LIVE - HOLLOWBROOK GENERAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ffffff"))
			else:
				# map of the county with case dots spreading
				draw_rect(Rect2(Vector2.ZERO, s), Color("1a3050"))
				draw_rect(Rect2(s.x * 0.1, 30, s.x * 0.8, s.y * 0.55), Color("3a6a4a"))
				draw_line(Vector2(s.x * 0.1, s.y * 0.35), Vector2(s.x * 0.9, s.y * 0.3), Color("5a8ac0"), 6.0)   # river
				var spread := fmod(_t, 5.0) / 5.0
				for i in 14:
					var pt := Vector2(s.x * (0.2 + fmod(i * 0.137, 0.6)), 40 + fmod(i * 41.0, s.y * 0.5))
					if float(i) / 14.0 < 0.3 + spread * 0.7:
						draw_circle(pt, 5.0 + sin(_t * 5.0 + i) * 1.5, Color(1, 0.15, 0.15, 0.85))
				draw_string(f, Vector2(s.x * 0.12, 26), "CONFIRMED CASES - HOLLOWBROOK CO.", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ffffff"))
			draw_rect(Rect2(0, s.y - 70, s.x, 30), Color("d82020"))
			draw_string(f, Vector2(10, s.y - 48), "BREAKING NEWS", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("ffffff"))
			draw_rect(Rect2(0, s.y - 40, s.x, 40), Color("f0f0f0"))
			var crawl := "   " + headline + "   STAY INDOORS   " + headline
			var x := s.x - fmod(_t * 70.0, 1400.0)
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
