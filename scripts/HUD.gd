extends CanvasLayer
## HUD: HP (with orange rally chunk), stamina, combo counter, items, toasts,
## lock-on reticle, controls, and the click-to-play mouse capture.

var player: Player
const HINT_KB := "WASD move · Mouse aim · LMB shoot · RMB aim · R reload · Tab swap / holster · Shift sprint · Space jump · X crouch · T quick turn
V melee · E use / grab / talk · Q eat & drink · hold F bandage · G crew (hold = point orders) · C Bella · B spikes · H campfire"
const HINT_PAD := "L-stick move · R-stick aim · R2 shoot · L2 aim · R1 reload · L1 swap / holster · hold L3 sprint · Cross jump · Circle crouch · Square melee · R3 quick turn
Triangle use / grab / talk · D-pad: up eat & drink, hold down bandage, left crew (hold = point orders), right Bella · Create spikes · Touchpad campfire"
const HINT_TOUCH := "Left thumb: move (all the way = jog, RUN = sprint) · drag right side to aim, even while holding FIRE · PUNCH knocks zombies back"
var _bars: Control
var _toast: Label
var _toast_t := 0.0
var _combo: Label
var _items: Label
var _hint: Label
var _overlay: Control
var _combo_scale := 1.0
var _last_streak := 0
var _prompt: Label
var _dlg: SubtitleBox
var _lines: Array = []
var _dlg_done: Callable
var _dlg_t := 0.0
var _craft: PanelContainer
var _craft_list: VBoxContainer
var _craft_t := 0.0
var _crew_lbl: Label
var _map: Minimap
var _was_captured := false
var _started_pad := false


func _ready() -> void:
	layer = 10
	add_to_group("hud")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bars = Control.new()
	_bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars.draw.connect(_draw_hud)
	add_child(_bars)
	_toast = _label(28, Color("f4e8ff"))
	_wide(_toast, 150.0, 40.0)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo = _label(40, Color("ffd166"))
	_combo.anchor_left = 1.0; _combo.anchor_right = 1.0
	_combo.anchor_top = 0.5; _combo.anchor_bottom = 0.5
	_combo.offset_left = -260.0; _combo.offset_right = -40.0
	_combo.offset_top = -60.0; _combo.offset_bottom = 0.0
	_combo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo.pivot_offset = Vector2(220, 30)
	_items = _label(18, Color("d8ccff"))
	_items.position = Vector2(28, 92)
	_hint = _label(15, Color(0.85, 0.8, 1.0, 0.75))
	_hint.anchor_top = 1.0; _hint.anchor_bottom = 1.0
	_hint.offset_left = 24.0; _hint.offset_top = -60.0; _hint.offset_bottom = -12.0
	_hint.text = HINT_KB
	Game.toast.connect(_on_toast)
	_prompt = _label(22, Color("fff0c8"))
	_prompt.anchor_left = 0.0; _prompt.anchor_right = 1.0
	_prompt.anchor_top = 0.5; _prompt.anchor_bottom = 0.5
	_prompt.offset_top = 70.0; _prompt.offset_bottom = 100.0   # just under the crosshair, clear of the subtitles
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_crew_lbl = _label(17, Color("c8ffe0"))
	_crew_lbl.anchor_left = 1.0; _crew_lbl.anchor_right = 1.0
	_crew_lbl.offset_left = -280.0; _crew_lbl.offset_right = -24.0
	_crew_lbl.offset_top = 24.0; _crew_lbl.offset_bottom = 220.0
	_crew_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(SideCard.new())
	_map = Minimap.new()
	_map.anchor_left = 1.0; _map.anchor_right = 1.0
	add_child(_map)
	_build_dialogue()
	_build_craft()
	_overlay = ColorRect.new()
	(_overlay as ColorRect).color = Color(0.02, 0.02, 0.03, 0.5)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay)
	var t := _label(54, Color("ffb860"), _overlay)
	t.text = "HOLLOWBROOK" if Game.calm else "HOLLOWBROOK - DAY 1"
	t.anchor_right = 1.0; t.anchor_top = 0.5; t.anchor_bottom = 0.5
	t.offset_top = -110.0; t.offset_bottom = -40.0
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var s := _label(22, Color("f0e6d8"), _overlay)
	s.text = "Click to play\n(Esc for settings and to free the mouse)"
	s.anchor_right = 1.0; s.anchor_top = 0.5; s.anchor_bottom = 0.5
	s.offset_top = -20.0; s.offset_bottom = 60.0
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _wide(l: Label, top: float, h: float) -> void:
	l.anchor_left = 0.0; l.anchor_right = 1.0
	l.offset_top = top; l.offset_bottom = top + h


func _label(sz: int, c: Color, parent: Node = null) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Color("10002b"))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(parent if parent else self).add_child(l)
	return l


func _on_toast(text: String) -> void:
	_toast.text = text
	_toast_t = 2.2


func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not Game.busy \
			and Game.input_mode == "kb" and not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


var _fps_lbl: Label
func _fps_counter() -> void:
	var on: bool = float(Game.settings.get("show_fps", 0.0)) > 0.5
	if on and _fps_lbl == null:
		_fps_lbl = Label.new()
		_fps_lbl.add_theme_font_size_override("font_size", 16)
		_fps_lbl.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
		_fps_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
		_fps_lbl.add_theme_constant_override("outline_size", 4)
		_fps_lbl.position = Vector2(8, 4)
		_fps_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_fps_lbl)
	if _fps_lbl:
		_fps_lbl.visible = on
		_fps_lbl.text = "%d FPS" % Engine.get_frames_per_second()


func _process(delta: float) -> void:
	_fps_counter()
	_place_map()
	_overlay.visible = Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not Engine.has_meta("autoplay") \
		and not Game.busy and Game.input_mode == "kb" and not _started_pad and (player == null or player.visible)
	_hint.text = {"kb": HINT_KB, "pad": HINT_PAD, "touch": HINT_TOUCH}[Game.input_mode]
	_hint.visible = false    # controls list removed from the screen (it was clutter)
	if Game.input_mode == "pad":
		_started_pad = true
	if _craft.visible and _craft_t > 0.2 and Input.is_action_just_pressed("ui_cancel"):
		close_craft()
	_dlg_t += delta
	_craft_t += delta
	if _dlg.visible and _dlg_t > 0.2 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("jump")):
		_next_line()
	if _craft.visible and _craft_t > 0.2 and Input.is_action_just_pressed("interact"):
		close_craft()
	if _craft.visible:
		_refresh_craft()
	var pt := ""
	if player and is_instance_valid(player.focus) and not Game.busy and player.visible:
		pt = player.focus.prompt()
		if Game.input_mode == "pad":
			pt = pt.replace("E  ", "Triangle  ")
		elif Game.input_mode == "touch":
			pt = pt.replace("E  ", "USE  ")
	_prompt.text = pt
	var crew_txt := ""
	for c in get_tree().get_nodes_in_group("crew"):
		if c.recruited:
			crew_txt += "%s  %s\n" % [c.info["name"], "DOWN" if c.down else "%d%%" % int(100.0 * c.hp / c.max_hp)]
	if crew_txt != "":
		crew_txt = ("CREW - holding\n" if Game.crew_hold else "CREW - following\n") + crew_txt
	_crew_lbl.text = crew_txt
	_toast_t -= delta
	_toast.modulate.a = clampf(_toast_t / 0.4, 0.0, 1.0)
	if player:
		var st := player.hit_streak
		if st != _last_streak and st > 1:
			_combo_scale = 1.35
		_last_streak = st
		_combo.visible = st > 1
		_combo.text = "%d HITS" % st
		_combo_scale = lerpf(_combo_scale, 1.0, 1.0 - exp(-12.0 * delta))
		_combo.scale = Vector2.ONE * _combo_scale
	var parts := []
	for id in ["wood", "stone", "fiber", "scrap", "shells", "rifle", "meat", "cooked", "berries", "fruit", "bandage", "part"]:
		if Game.count(id) > 0:
			parts.append("%s %d" % [Game.ITEM_NAMES[id], Game.count(id)])
	_bars.visible = not Game.calm
	_items.visible = not Game.calm
	_hint.visible = _hint.visible and not Game.calm
	_items.text = Game.WEAPONS[Game.weapon_level] + ("    " + "  ·  ".join(parts) if parts.size() > 0 else "")
	_bars.queue_redraw()


func _icon_heart(c: Vector2) -> void:
	var col := Color("ff4d6d")
	_bars.draw_circle(c + Vector2(-4, -2), 5.5, Color(0, 0, 0, 0.7))
	_bars.draw_circle(c + Vector2(4, -2), 5.5, Color(0, 0, 0, 0.7))
	_bars.draw_colored_polygon(PackedVector2Array([c + Vector2(-10, 0), c + Vector2(10, 0), c + Vector2(0, 11)]), Color(0, 0, 0, 0.7))
	_bars.draw_circle(c + Vector2(-4, -2), 4.5, col)
	_bars.draw_circle(c + Vector2(4, -2), 4.5, col)
	_bars.draw_colored_polygon(PackedVector2Array([c + Vector2(-8.5, -0.5), c + Vector2(8.5, -0.5), c + Vector2(0, 9)]), col)


func _icon_bolt(c: Vector2) -> void:
	var pts := PackedVector2Array([c + Vector2(2, -9), c + Vector2(-6, 1), c + Vector2(-1, 1), c + Vector2(-3, 9), c + Vector2(6, -2), c + Vector2(1, -2)])
	var outline := pts.duplicate()
	outline.append(pts[0])
	_bars.draw_colored_polygon(pts, Color("5ef2ff"))
	_bars.draw_polyline(outline, Color(0, 0, 0, 0.7), 1.5)


func _icon_can(c: Vector2) -> void:
	_bars.draw_rect(Rect2(c.x - 7, c.y - 8, 14, 16), Color(0, 0, 0, 0.7))
	_bars.draw_rect(Rect2(c.x - 6, c.y - 7, 12, 14), Color("c0c4c8"))
	_bars.draw_rect(Rect2(c.x - 6, c.y - 3, 12, 7), Color("e0a040"))
	_bars.draw_rect(Rect2(c.x - 6, c.y - 7, 12, 2), Color("8a8e94"))


func _draw_hud() -> void:
	var x := 58.0
	var y := 28.0
	var w := 300.0
	# icons: heart = health, lightning = stamina (running), can = hunger
	_icon_heart(Vector2(36, y + 9))
	_icon_bolt(Vector2(36, y + 33))
	_icon_can(Vector2(36, y + 51))
	_bars.draw_rect(Rect2(x - 3, y - 3, w + 6, 24), Color(0.05, 0.0, 0.1, 0.8))
	var hpw := w * Game.hp / Game.max_hp
	var rally := player.rally if player else 0.0
	var rw := w * minf(Game.hp + rally, Game.max_hp) / Game.max_hp
	_bars.draw_rect(Rect2(x, y, rw, 18), Color("ff9f1c"))
	_bars.draw_rect(Rect2(x, y, hpw, 18), Color("ff4d6d"))
	_bars.draw_rect(Rect2(x, y, hpw, 5), Color(1, 1, 1, 0.18))
	_bars.draw_rect(Rect2(x - 3, y + 26, w * 0.75 + 6, 14), Color(0.05, 0.0, 0.1, 0.8))
	_bars.draw_rect(Rect2(x, y + 29, w * 0.75 * Game.stamina / Game.max_stamina, 8), Color("5ef2ff"))
	_bars.draw_rect(Rect2(x - 3, y + 44, w * 0.5 + 6, 14), Color(0.05, 0.0, 0.1, 0.8))
	var hc := Color("e0a040") if Game.hunger > 25.0 else Color("ff5a3c").lerp(Color("e0a040"), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008))
	_bars.draw_rect(Rect2(x, y + 47, w * 0.5 * Game.hunger / 100.0, 8), hc)
	# thirst: a water drop + blue bar beside hunger
	var tx := x + w * 0.5 + 30.0
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
	_bars.draw_circle(Vector2(tx - 12, y + 53), 5.0, Color("5ab0ff"))
	_bars.draw_colored_polygon(PackedVector2Array([Vector2(tx - 16.5, y + 51), Vector2(tx - 7.5, y + 51), Vector2(tx - 12, y + 43)]), Color("5ab0ff"))
	_bars.draw_rect(Rect2(tx - 3, y + 44, w * 0.32 + 6, 14), Color(0.05, 0.0, 0.1, 0.8))
	var tc := Color("5ab0ff") if Game.thirst > 25.0 else Color("ff5a3c").lerp(Color("5ab0ff"), pulse)
	_bars.draw_rect(Rect2(tx, y + 47, w * 0.32 * Game.thirst / 100.0, 8), tc)
	# warmth (Hard only): a little flame + bar that goes icy blue as you freeze
	if Game.difficulty >= 2:
		var wx := tx + w * 0.32 + 30.0
		_bars.draw_colored_polygon(PackedVector2Array([Vector2(wx - 16, y + 57), Vector2(wx - 8, y + 57), Vector2(wx - 12, y + 43)]), Color("ffa040"))
		_bars.draw_rect(Rect2(wx - 3, y + 44, w * 0.25 + 6, 14), Color(0.05, 0.0, 0.1, 0.8))
		var wc := Color("a0d8ff").lerp(Color("ffa040"), Game.warmth / 100.0)
		if Game.warmth < 25.0:
			wc = wc.lerp(Color.WHITE, pulse * 0.5)
		_bars.draw_rect(Rect2(wx, y + 47, w * 0.25 * Game.warmth / 100.0, 8), wc)
	# bleeding: blood drops next to the health bar
	if Game.bleeding > 0.0:
		var bx := x + w + 16.0
		for i in 3:
			var dy := fmod(Time.get_ticks_msec() * 0.03 + i * 7.0, 20.0)
			_bars.draw_circle(Vector2(bx + i * 9.0, y + 4 + dy), 3.5, Color(0.85, 0.05, 0.08, 1.0 - dy / 20.0))
		_bars.draw_string(ThemeDB.fallback_font, Vector2(bx + 30, y + 16), "BLEEDING", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 0.25, 0.25, 0.6 + 0.4 * pulse))
	_compass()
	_noise_meter()
	# lock-on reticle
	if player and player.lock_target and is_instance_valid(player.lock_target):
		var cam := _bars.get_viewport().get_camera_3d()
		var tp: Vector3 = player.lock_target.global_position + Vector3(0, 1.0, 0)
		if cam and not cam.is_position_behind(tp):
			var p := cam.unproject_position(tp)
			var r := 18.0
			var a := Time.get_ticks_msec() / 400.0
			for i in 4:
				var ang := a + i * PI / 2.0
				var dir: Vector2 = Vector2(cos(ang), sin(ang))
				_bars.draw_line(p + dir * r, p + dir * (r + 10.0), Color("ff6ad5"), 3.0)
			_bars.draw_arc(p, r, 0, TAU, 24, Color(1, 0.4, 0.8, 0.6), 2.0)


## The minimap sits in the top-right corner; the crew list moves to its left.
func _place_map() -> void:
	if _map == null:
		return
	var vs := get_viewport().get_visible_rect().size
	var m := clampf(vs.y * 0.28, 110.0, 190.0)
	_map.offset_left = -m - 16.0; _map.offset_right = -16.0
	_map.offset_top = 16.0; _map.offset_bottom = 16.0 + m
	_crew_lbl.offset_right = -m - 30.0; _crew_lbl.offset_left = -m - 300.0
	_map.visible = player != null and not Game.calm and not Game.cutscene and Game.setting("minimap", 1.0) > 0.5
	_map.player = player
	if _map.visible and not _map._scanned and get_tree().current_scene:
		_map.scan(get_tree().current_scene)


## Compass strip across the top: N / E / S / W, your goal (green), camp (orange), and anything chasing you (red).
func _compass() -> void:
	if player == null or Game.calm or Game.cutscene:
		return
	var vs := get_viewport().get_visible_rect().size
	var cx := vs.x * 0.5
	var w := minf(520.0, vs.x * 0.42)
	var y := 10.0
	var span := deg_to_rad(100.0)   # how much of the world the strip shows
	var f := ThemeDB.fallback_font
	_bars.draw_rect(Rect2(cx - w * 0.5, y, w, 26), Color(0.02, 0.04, 0.02, 0.55))
	var to_x := func(ang: float) -> float:
		var a := wrapf(ang - player.yaw, -PI, PI)
		return cx - a / span * w
	var names := ["N", "NW", "W", "SW", "S", "SE", "E", "NE"]
	for i in 24:
		var ang := i * TAU / 24.0
		var x: float = to_x.call(ang)
		if absf(x - cx) > w * 0.5 - 4:
			continue
		var fade := 1.0 - absf(x - cx) / (w * 0.5)
		if i % 3 == 0:
			var nm: String = names[i / 3]
			var big := nm.length() == 1
			_bars.draw_string(f, Vector2(x - (6 if big else 9), y + 19), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 17 if big else 13,
				Color(0.93, 0.9, 0.8, fade) if nm != "N" else Color(1, 0.4, 0.3, fade))
		else:
			_bars.draw_line(Vector2(x, y + 18), Vector2(x, y + 24), Color(0.8, 0.8, 0.75, fade * 0.6), 1.0)
	var p := player.global_position
	var mark := func(at: Vector3, col: Color, label: String, size: float) -> void:
		var d := at - p
		if Vector2(d.x, d.z).length() < 3.0:
			return
		var x: float = to_x.call(atan2(-d.x, -d.z))
		x = clampf(x, cx - w * 0.5 + 6, cx + w * 0.5 - 6)   # off the strip: pinned to the edge
		_bars.draw_colored_polygon(PackedVector2Array([Vector2(x, y + 26 + size), Vector2(x - size, y + 26), Vector2(x + size, y + 26)]), col)
		if label != "":
			_bars.draw_string(f, Vector2(x - 20, y + 44 + size), label, HORIZONTAL_ALIGNMENT_CENTER, 40, 12, col)
	var w3 := get_tree().current_scene
	var gp = w3.get("goal_pos") if w3 else null
	if gp != null and gp != Vector3.INF:
		mark.call(gp, Color("9ee860"), "%dm" % int(Vector2(gp.x - p.x, gp.z - p.z).length()), 7.0)
	if Vector2(p.x, p.z).length() > 25.0:
		mark.call(Vector3.ZERO, Color("ffa040"), "CAMP", 5.0)
	for z in get_tree().get_nodes_in_group("enemies"):
		if z.get("ai") == "chase" and z.global_position.distance_to(p) < 25.0:
			mark.call(z.global_position, Color(1, 0.25, 0.2, 0.9), "", 4.0)
	_bars.draw_line(Vector2(cx, y - 2), Vector2(cx, y + 6), Color(1, 1, 1, 0.9), 2.0)


## Stealth readout built into the compass: a thin line UNDER the strip for how loud you are (grows from the
## middle, green -> red), and a line ALONG THE TOP for how close the nearest zombie is to spotting you
## (yellow -> red; the whole strip gets a red edge and a little eye when you've been spotted).
func _noise_meter() -> void:
	if player == null or Game.calm or Game.cutscene:
		return
	var vs := _bars.get_viewport_rect().size
	var cx := vs.x * 0.5
	var w := minf(520.0, vs.x * 0.42)
	var y := 10.0
	var lvl := clampf(float(player.noise) / 16.0, 0.0, 1.0)
	if player.hidden_in:
		lvl = 0.0
	_bars.draw_rect(Rect2(cx - w * 0.5, y + 26, w, 3), Color(0, 0, 0, 0.35))
	if lvl > 0.02:
		var nc := Color("7be05a").lerp(Color("ff4a3a"), lvl)
		_bars.draw_rect(Rect2(cx - w * 0.5 * lvl, y + 26, w * lvl, 3), nc)
	var watch := 0.0
	var hunted := false
	for z in get_tree().get_nodes_in_group("enemies"):
		if z.get("dead") or z.global_position.distance_squared_to(player.global_position) > 900.0:
			continue
		var a: float = z.get("alert") if z.get("alert") != null else 0.0
		watch = maxf(watch, a)
		if z.get("ai") == "chase" and z.get("player") == player:
			hunted = true
	if hunted:
		watch = 1.0
	if watch > 0.04:
		var col := Color("ffd040").lerp(Color("ff3030"), watch)
		_bars.draw_rect(Rect2(cx - w * 0.5 * watch, y - 3, w * watch, 3), col)
		# small eye at the left end of the compass
		var e := Vector2(cx - w * 0.5 - 16, y + 13)
		var pts := PackedVector2Array()
		for i in 13:
			var t := PI * i / 12.0
			pts.append(e + Vector2(-cos(t) * 10, -sin(t) * 5))
		for i in range(1, 12):
			var t := PI * i / 12.0
			pts.append(e + Vector2(cos(t) * 10, sin(t) * 5))
		_bars.draw_colored_polygon(pts, Color(0, 0, 0, 0.45))
		_bars.draw_polyline(pts + PackedVector2Array([pts[0]]), col, 1.5)
		_bars.draw_circle(e, 1.5 + 2.5 * watch, col)
		if hunted:
			_bars.draw_rect(Rect2(cx - w * 0.5, y, w, 26), Color(1, 0.2, 0.2, 0.9), false, 1.5)


# ---- dialogue -------------------------------------------------------------------------------
func _panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.02, 0.12, 0.92)
	sb.border_color = Color("8a5ad0")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(18)
	return sb


func _build_dialogue() -> void:
	_dlg = SubtitleBox.new(860, 22)
	_dlg.offset_top = -250; _dlg.offset_bottom = -100
	add_child(_dlg)


func dialogue(lines: Array, done: Callable) -> void:
	_lines = lines.duplicate()
	_dlg_done = done
	Game.busy = true
	_dlg_t = 0.0
	_dlg.set_hint(_cont())
	_dlg.say_line(_lines.pop_front())


func _cont() -> String:
	return {"kb": "[E]  next", "pad": "[Triangle]  next", "touch": "tap USE"}[Game.input_mode]


func _next_line() -> void:
	_dlg_t = 0.0
	if _dlg.typing():
		_dlg.finish()   # first press shows the whole line, next press moves on
		return
	if _lines.is_empty():
		_dlg.visible = false
		Game.busy = false
		if _dlg_done.is_valid():
			_dlg_done.call()
		return
	_dlg.say_line(_lines.pop_front())


# ---- crafting -------------------------------------------------------------------------------
func _build_craft() -> void:
	_craft = PanelContainer.new()
	_craft.add_theme_stylebox_override("panel", _panel_style())
	_craft.anchor_left = 0.5; _craft.anchor_right = 0.5; _craft.anchor_top = 0.5; _craft.anchor_bottom = 0.5
	_craft.offset_left = -300.0; _craft.offset_right = 300.0; _craft.offset_top = -230.0
	_craft.custom_minimum_size = Vector2(600, 0)
	add_child(_craft)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_craft.add_child(v)
	var title := _label(28, Color("ffd8a0"), v)
	title.text = "CAMPFIRE - craft & cook"
	_craft_list = VBoxContainer.new()
	_craft_list.add_theme_constant_override("separation", 6)
	v.add_child(_craft_list)
	for id in Game.RECIPES:
		var b := Button.new()
		b.name = id
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 18)
		b.custom_minimum_size = Vector2(560, 38)
		b.pressed.connect(func(): Game.craft(id))
		_craft_list.add_child(b)
	var close := Button.new()
	close.text = "Close"
	close.add_theme_font_size_override("font_size", 18)
	close.pressed.connect(close_craft)
	v.add_child(close)
	var tip := _label(15, Color(0.8, 0.75, 1.0, 0.8), v)
	tip.text = "Resting here sets your respawn point."
	_craft.visible = false


func _refresh_craft() -> void:
	for b in _craft_list.get_children():
		var r: Array = Game.RECIPES[b.name]
		var cost: Dictionary = r[1]
		var parts := []
		for k in cost:
			parts.append("%d %s (%d)" % [cost[k], Game.ITEM_NAMES[k], Game.count(k)])
		b.text = "%s  -  %s   ·   %s" % [r[0], r[2], ", ".join(parts)]
		b.disabled = not Game.can_craft(b.name)


func open_craft() -> void:
	Game.busy = true
	_was_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_craft.visible = true
	_craft_t = 0.0
	_refresh_craft()
	for b in _craft_list.get_children():
		if not b.disabled:
			b.grab_focus()
			break
	Game.toast.emit("Respawn point set")


func close_craft() -> void:
	_craft.visible = false
	Game.busy = false
	if _was_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
