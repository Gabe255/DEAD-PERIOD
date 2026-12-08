class_name Arcade
extends Node
## PIXEL PALACE: the arcade at the east end of Main Street. It's still running on its own generator, so the
## neon is on, the cabinets glow, and the chiptunes play. Two cabinets still work: SPACE RAIDERS (shoot the
## falling invaders) and NEON RALLY (dodge the traffic). High scores stick; scores turn into XP.

const AT := Vector2(54, 78)          # front door faces +z, toward Main Street
const NAMES := [["SPACE RAIDERS", Color("40e0ff")], ["NEON RALLY", Color("ff40c0")], ["BLOCK DROP", Color("ffd040")], ["STAR HOPPER", Color("80ff60")],
	["TANK CLASH", Color("ff7040")], ["TURBO KART Z", Color("a070ff")], ["GHOST MAZE", Color("40ffb0")], ["DRAGON PUNCH", Color("ff4060")]]

var w: Node
var inside := false
var _neon: Array = []
var _t := 0.0
var _bld: Bld


func build() -> void:
	var b := Bld.new()
	w.add_child(b)
	_bld = b
	b.global_position = Vector3(AT.x, w.height_at(AT.x, AT.y), AT.y)
	b.add_to_group("map_bld"); b.set_meta("foot", Vector2(14, 11)); b.set_meta("label", "ARCADE")
	var H := 4.0
	var WALL := Color("2a2440")
	b.box(Vector3(14, 0.15, 11), Vector3(0, 0.075, 0), Color("1a1830"), true)
	# carpet: dark with bright squiggles
	b.box(Vector3(13.4, 0.02, 10.4), Vector3(0, 0.16, 0), Color("241a3a"))
	for i in 40:
		var c: Color = [Color("ff40c0"), Color("40e0ff"), Color("ffd040"), Color("80ff60")][i % 4]
		b.d(Vector3(randf_range(0.2, 0.5), 0.005, 0.05), Vector3(randf_range(-6.4, 6.4), 0.175, randf_range(-5, 5)), c.darkened(0.3), false, randf() * TAU)
	b.wall(Vector2(-7, 5.5), Vector2(7, 5.5), H, WALL, [[0.0, 2.4, 2.5], [-4.2, 2.6, 2.0], [4.2, 2.6, 2.0]], "", 0.25)    # front: door + 2 windows
	b.wall(Vector2(-7, -5.5), Vector2(7, -5.5), H, WALL, [], "", 0.25)
	b.wall(Vector2(-7, -5.5), Vector2(-7, 5.5), H, WALL, [], "", 0.25)
	b.wall(Vector2(7, -5.5), Vector2(7, 5.5), H, WALL, [], "", 0.25)
	for wx in [-4.2, 4.2]:   # window sills under the window gaps, and glass
		b.box(Vector3(2.6, 0.9, 0.25), Vector3(wx, 0.45, 5.5), WALL, true)
		b.d(Vector3(2.6, 1.1, 0.04), Vector3(wx, 1.45, 5.52), Color("402a60"))
	b.box(Vector3(14.6, 0.3, 11.6), Vector3(0, H + 0.15, 0), Color("1a1828"), true)
	b.box(Vector3(13.4, 0.05, 10.4), Vector3(0, H - 0.03, 0), Color("1e1a30"))
	# the big sign + neon trim (glow, flickers a little)
	b.d(Vector3(9.0, 1.4, 0.2), Vector3(0, H + 0.9, 5.6), Color("120e20"))
	var sign := b.label("PIXEL PALACE", Vector3(0, H + 1.05, 5.72), 0.0, 0.018, Color("ff50d0"), Color("40102a"), 64)
	sign.visibility_range_end = 160.0
	var sub := b.label("A R C A D E", Vector3(0, H + 0.45, 5.72), 0.0, 0.012, Color("50e8ff"), Color("0a2030"), 64)
	sub.visibility_range_end = 160.0
	for p in [[Vector3(14.2, 0.08, 0.08), Vector3(0, H, 5.66), Color("ff40c0")], [Vector3(14.2, 0.08, 0.08), Vector3(0, 0.25, 5.66), Color("40e0ff")],
			[Vector3(0.08, H, 0.08), Vector3(-7.05, H * 0.5, 5.66), Color("ffd040")], [Vector3(0.08, H, 0.08), Vector3(7.05, H * 0.5, 5.66), Color("ffd040")],
			[Vector3(2.6, 0.06, 0.06), Vector3(0, 2.58, 5.66), Color("80ff60")]]:
		var n := b.glow(p[0], p[1], p[2], 3.0)
		n.visibility_range_end = 160.0
		_neon.append(n)
	# inside: two rows of cabinets facing each other, a prize counter, a change machine, posters
	var cabs := 0
	for row in 2:
		for k in 4:
			var x := -4.8 + k * 3.2
			var z := -4.6 if row == 0 else 0.6
			_cabinet(b, Vector3(x + (1.6 if row == 1 else 0.0) - (0.8 if row == 1 else 0.0), 0.15, z), 0.0, NAMES[cabs])
			cabs += 1
	# prize counter
	b.d(Vector3(0.8, 1.0, 4.0), Vector3(-6.0, 0.65, 2.6), Color("4a2a6a"), true)
	b.glow(Vector3(0.6, 0.6, 3.6), Vector3(-6.0, 1.45, 2.6), Color("6040a0"), 0.6)
	for i in 10:
		b.d(Vector3(0.2, 0.2, 0.2), Vector3(-6.1, 1.3 + (i / 5) * 0.3, 1.0 + (i % 5) * 0.7), [Color("ff8ac0"), Color("8ad0ff"), Color("ffe080"), Color("a0ff8a")][i % 4])
	b.label("PRIZES", Vector3(-5.58, 2.3, 2.6), PI * 0.5, 0.008, Color("ffd040"), Color("2a1a00"), 64)
	b.d(Vector3(0.6, 1.6, 0.5), Vector3(6.4, 0.95, 4.4), Color("8a8e94"), true)    # change machine
	b.glow(Vector3(0.3, 0.15, 0.02), Vector3(6.4, 1.4, 4.14), Color("40ff60"), 1.5)
	# posters on the walls (the ones from Elijah's room, bigger)
	for p in [["neon_rally", Vector3(-6.85, 2.3, -2.0), PI * 0.5], ["space_raiders", Vector3(6.85, 2.3, -2.0), -PI * 0.5], ["octave", Vector3(6.85, 2.3, 1.8), -PI * 0.5]]:
		var tex: Texture2D = load("res://assets/posters/%s.png" % p[0])
		if tex:
			var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(1.2, 1.7); q.mesh = qm
			var m := StandardMaterial3D.new(); m.albedo_texture = tex; m.emission_enabled = true; m.emission_texture = tex; m.emission = Color.WHITE; m.emission_energy_multiplier = 0.35
			q.material_override = m; q.position = p[1]; q.rotation.y = p[2]
			b.add_child(q)
	b.light(Vector3(0, 3.6, -1.2), 0.9, 10.0, Color("c080ff"))
	b.light(Vector3(-3, 3.6, 3), 0.6, 8.0, Color("60d0ff"))
	b.light(Vector3(3, 3.6, 3), 0.6, 8.0, Color("ff60c0"))
	var out := OmniLight3D.new(); out.position = Vector3(0, H + 0.6, 7.0); out.omni_range = 12.0; out.light_energy = 1.6; out.light_color = Color("ff50d0")
	out.distance_fade_enabled = true; out.distance_fade_begin = 60.0; out.distance_fade_length = 20.0
	b.add_child(out)
	b.finish()
	# a few of the dead still feeding quarters into the machines
	for i in 3:
		w._spawn_at("walker", AT + Vector2(randf_range(-5, 5), randf_range(-3, 3)))


func _cabinet(b: Bld, at: Vector3, rot: float, nm: Array) -> void:
	var col: Color = nm[1]
	var cab := Node3D.new(); cab.position = at; cab.rotation.y = rot; b.add_child(cab)
	var body := Color("16141e")
	var parts := [[Vector3(1.0, 1.9, 0.9), Vector3(0, 0.95, 0), body], [Vector3(1.04, 0.12, 0.94), Vector3(0, 1.96, 0), col.darkened(0.4)],
		[Vector3(1.02, 1.9, 0.06), Vector3(-0.5, 0.95, 0), col.darkened(0.2)], [Vector3(1.02, 1.9, 0.06), Vector3(0.5, 0.95, 0), col.darkened(0.2)],
		[Vector3(1.0, 0.1, 0.4), Vector3(0, 1.0, 0.55), Color("1a1a24")]]
	for p in parts:
		var mi := MeshInstance3D.new(); mi.mesh = Tex.box(p[0]); mi.material_override = Tex.mat(p[2]); mi.position = p[1]
		if p[0].x == 1.02:
			mi.mesh = Tex.box(Vector3(0.06, 1.9, 0.92)); mi.position = p[1]
		cab.add_child(mi)
	# screen (glows), marquee (glows), buttons + stick
	var scr := MeshInstance3D.new(); scr.mesh = Tex.box(Vector3(0.78, 0.6, 0.02)); scr.position = Vector3(0, 1.45, 0.46); scr.rotation.x = -0.2
	var sm := StandardMaterial3D.new(); sm.albedo_color = col.darkened(0.6); sm.emission_enabled = true; sm.emission = col.darkened(0.3); sm.emission_energy_multiplier = 1.6
	sm.albedo_texture = _screen_tex(col); sm.emission_texture = sm.albedo_texture
	scr.material_override = sm; cab.add_child(scr)
	var mq := MeshInstance3D.new(); mq.mesh = Tex.box(Vector3(0.96, 0.22, 0.04)); mq.position = Vector3(0, 1.85, 0.46)
	var mm := StandardMaterial3D.new(); mm.albedo_color = col; mm.emission_enabled = true; mm.emission = col; mm.emission_energy_multiplier = 2.2
	mq.material_override = mm; cab.add_child(mq)
	_neon.append(mq)
	var t := Label3D.new(); t.text = nm[0]; t.font_size = 40; t.pixel_size = 0.0035; t.modulate = Color("101018"); t.position = Vector3(0, 1.85, 0.49)
	cab.add_child(t)
	for i in 3:
		var bt := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.04; cm.bottom_radius = 0.04; cm.height = 0.03
		bt.mesh = cm; bt.position = Vector3(0.05 + i * 0.12, 1.06, 0.6)
		var bm := StandardMaterial3D.new(); bm.albedo_color = [Color("ff3040"), Color("ffd040"), Color("40a0ff")][i]; bm.emission_enabled = true; bm.emission = bm.albedo_color; bm.emission_energy_multiplier = 0.8
		bt.material_override = bm; cab.add_child(bt)
	var st := MeshInstance3D.new(); st.mesh = Tex.box(Vector3(0.03, 0.12, 0.03)); st.position = Vector3(-0.25, 1.11, 0.58); st.material_override = Tex.mat(Color("2a2a2a"))
	cab.add_child(st)
	var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(1.0, 2.0, 0.95)
	cs.shape = sh; cs.position.y = 1.0; sb.add_child(cs); cab.add_child(sb)
	if nm[0] in ["SPACE RAIDERS", "NEON RALLY"]:
		var u := Usable.new(); u.position = Vector3(0, 1.2, 0.9)
		u.text = "E  Play %s  (best %d)" % [nm[0], int(Game.settings.get("hi_" + nm[0], 0))]
		u.on_use = func(): _play(nm[0], u)
		cab.add_child(u)


## A little pixel title screen for each cabinet.
func _screen_tex(c: Color) -> ImageTexture:
	var im := Image.create(32, 24, false, Image.FORMAT_RGB8)
	im.fill(Color("06040c"))
	for i in 18:
		im.set_pixel(randi() % 32, randi() % 24, Color(1, 1, 1))
	for y in 4:
		for x in 7:
			if (x + y) % 2 == 0:
				im.fill_rect(Rect2i(3 + x * 4, 3 + y * 3, 2, 2), c)
	im.fill_rect(Rect2i(14, 20, 4, 2), c.lightened(0.4))
	return ImageTexture.create_from_image(im)


func _play(game: String, u: Usable) -> void:
	var mg := ArcadeGame.new()
	mg.game = game
	mg.done = func(score: int):
		var key := "hi_" + game
		var best := int(Game.settings.get(key, 0))
		var rows := [["Score", str(score)], ["Best", str(maxi(best, score))]]
		if score > best:
			Game.settings[key] = score
			Game.save_settings()
			rows.append(["", "NEW HIGH SCORE!"])
		Game.add_xp(score / 10)
		Game.stat("arcade", 1)
		u.text = "E  Play %s  (best %d)" % [game, maxi(best, score)]
		Game.card.emit({"head": "Arcade", "title": game, "sub": "+%d XP" % (score / 10), "stars": -1, "accent": Color("ff50d0"), "rows": rows})
	w.add_child(mg)


func _process(delta: float) -> void:
	_t += delta
	var p: Node3D = w.player if w else null
	if p == null or _bld == null:
		return
	var lp := _bld.to_local(p.global_position)
	var now := absf(lp.x) < 7.0 and absf(lp.z) < 5.5 and lp.y < 3.5
	if now != inside:
		inside = now
		if w.get("music"):
			w.music.override = "arcade" if inside else ""
	# neon buzz: once in a while a tube flickers
	if randf() < delta * 0.8 and not _neon.is_empty():
		var n: MeshInstance3D = _neon[randi() % _neon.size()]
		var m := n.material_override as StandardMaterial3D
		if m:
			var e := m.emission_energy_multiplier
			m.emission_energy_multiplier = 0.3
			get_tree().create_timer(randf_range(0.05, 0.2)).timeout.connect(func(): m.emission_energy_multiplier = e)


# =====================================================================================================
## The cabinet's game, full screen, pixel style. Pauses the world while you play.
##   SPACE RAIDERS: move left/right, fire to shoot. Invaders drift down; one reaching the bottom costs a life.
##   NEON RALLY: move left/right between three lanes, dodge the traffic, speed keeps climbing.
class ArcadeGame extends CanvasLayer:
	var game := "SPACE RAIDERS"
	var done: Callable
	var _c: Control
	var _x := 0.5
	var _t := 0.0
	var _score := 0
	var _lives := 3
	var _shots: Array = []
	var _foes: Array = []
	var _spawn := 0.0
	var _cd := 0.0
	var _lane := 1
	var _speed := 0.45
	var _over := -1.0
	var _stars: Array = []
	var _font: Font

	func _ready() -> void:
		layer = 40
		process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().paused = true
		Game.busy = true
		_font = load("res://assets/fonts/Anton-Regular.ttf")
		_c = Control.new(); _c.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(_c)
		_c.draw.connect(_draw_game)
		for i in 60:
			_stars.append(Vector3(randf(), randf(), randf_range(0.2, 1.0)))
		Sfx.ui("ui_ok", -4.0)

	# touch: hold the left / right side of the screen to move, tap the middle-bottom to fire (Space Raiders
	# auto-fires anyway), tap a side in Neon Rally to switch lanes, X in the top corner quits
	var _touches := {}       # finger index -> x position (0..1)
	var _tap_lane := 0
	var _quit_req := false

	func _input(e: InputEvent) -> void:
		var vs := get_viewport().get_visible_rect().size
		if e is InputEventScreenTouch:
			var p: Vector2 = e.position
			if e.pressed:
				if p.x > vs.x - 110.0 and p.y < 110.0:
					_quit_req = true
				else:
					_touches[e.index] = p.x / vs.x
					if p.x / vs.x < 0.4: _tap_lane -= 1
					elif p.x / vs.x > 0.6: _tap_lane += 1
			else:
				_touches.erase(e.index)
			get_viewport().set_input_as_handled()
		elif e is InputEventScreenDrag:
			_touches[e.index] = e.position.x / vs.x
			get_viewport().set_input_as_handled()
		elif e is InputEventMouseButton and e.pressed and e.position.x > vs.x - 110.0 and e.position.y < 110.0:
			_quit_req = true

	func _input_x() -> float:
		var v := Input.get_axis("move_left", "move_right")
		for k in _touches:
			if _touches[k] < 0.4: v -= 1.0
			elif _touches[k] > 0.6: v += 1.0
		if Input.is_action_pressed("cam_left"): v -= 1.0
		if Input.is_action_pressed("cam_right"): v += 1.0
		return clampf(v, -1.0, 1.0)

	func _process(delta: float) -> void:
		_t += delta
		_c.queue_redraw()
		if _over >= 0.0:
			_over += delta
			if _over > 2.5 or _quit_req or (_over > 0.6 and (Input.is_action_just_pressed("fire") or Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_cancel"))):
				_quit()
			return
		if Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("pause") or _quit_req:
			_quit_req = false
			_lives = 0; _over = 0.0
			return
		for s in _stars:
			s.y = fmod(s.y + delta * 0.08 * s.z * (3.0 if game == "NEON RALLY" else 1.0), 1.0)
		if game == "SPACE RAIDERS":
			_raiders(delta)
		else:
			_rally(delta)

	func _raiders(delta: float) -> void:
		_tap_lane = 0
		_x = clampf(_x + _input_x() * delta * 0.9, 0.05, 0.95)
		_cd -= delta
		var touch_fire := Game.input_mode == "touch" and _t > 0.4
		if (Input.is_action_pressed("fire") or Input.is_action_pressed("interact") or touch_fire) and _cd <= 0.0:
			_cd = 0.28
			_shots.append(Vector2(_x, 0.86))
			Sfx.ui("blip", -14.0)
		_spawn -= delta
		if _spawn <= 0.0:
			_spawn = maxf(0.35, 1.2 - _t * 0.015)
			_foes.append(Vector3(randf_range(0.08, 0.92), -0.05, randf_range(0.06, 0.12) + _t * 0.002))
		for s in _shots:
			s.y -= delta * 1.3
		_shots = _shots.filter(func(s): return s.y > -0.05)
		var keep := []
		for f in _foes:
			f.y += f.z * delta
			var hit := false
			for s in _shots:
				if absf(s.x - f.x) < 0.04 and absf(s.y - f.y) < 0.04:
					hit = true; s.y = -1.0; break
			if hit:
				_score += 25
				Sfx.ui("splat", -12.0)
				continue
			if f.y > 0.9:
				_lives -= 1
				Sfx.ui("hurt", -6.0)
				if _lives <= 0:
					_over = 0.0
				continue
			keep.append(f)
		_foes = keep

	func _rally(delta: float) -> void:
		var ix := _input_x()
		if (Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("cam_left")) and _lane > 0:
			_lane -= 1
		if (Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("cam_right")) and _lane < 2:
			_lane += 1
		if _tap_lane != 0:   # touch: each tap on a side moves one lane
			_lane = clampi(_lane + _tap_lane, 0, 2)
		_tap_lane = 0
		_cd -= delta
		_x = lerpf(_x, 0.3 + _lane * 0.2, 1.0 - exp(-14.0 * delta))
		_speed += delta * 0.012
		_score += int(delta * 60.0 * _speed * 2.0) + (1 if randf() < delta * 30.0 else 0)
		_spawn -= delta
		if _spawn <= 0.0:
			_spawn = maxf(0.4, 1.1 - _t * 0.01)
			_foes.append(Vector3(0.3 + (randi() % 3) * 0.2, -0.1, 0))
		var keep := []
		for f in _foes:
			f.y += _speed * delta * 1.6
			if f.y > 0.78 and f.y < 0.92 and absf(f.x - _x) < 0.08:
				_lives -= 1
				Sfx.ui("hurt", -6.0)
				if _lives <= 0:
					_over = 0.0
				continue
			if f.y < 1.1:
				keep.append(f)
		_foes = keep

	func _quit() -> void:
		get_tree().paused = false
		Game.busy = false
		if done.is_valid():
			done.call(_score)
		queue_free()

	func _draw_game() -> void:
		var vs := _c.get_viewport_rect().size
		var sz := minf(vs.x * 0.9, vs.y * 0.92 * 0.75)
		var r := Rect2((vs.x - sz) * 0.5, (vs.y - sz / 0.75) * 0.5, sz, sz / 0.75)
		_c.draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, 0.92))
		_c.draw_rect(r.grow(10), Color("2a2440"))
		_c.draw_rect(r, Color("06040c"))
		var P := func(v: Vector2) -> Vector2: return r.position + Vector2(v.x * r.size.x, v.y * r.size.y)
		var px := r.size.x / 64.0
		for s in _stars:
			_c.draw_rect(Rect2(P.call(Vector2(s.x, s.y)), Vector2(px, px) * (0.5 + s.z * 0.5)), Color(1, 1, 1, s.z * 0.7))
		if game == "SPACE RAIDERS":
			var sp: Vector2 = P.call(Vector2(_x, 0.88))
			_c.draw_rect(Rect2(sp + Vector2(-3, -1) * px, Vector2(6, 2) * px), Color("40e0ff"))
			_c.draw_rect(Rect2(sp + Vector2(-1, -3) * px, Vector2(2, 2) * px), Color("40e0ff"))
			for s in _shots:
				_c.draw_rect(Rect2(P.call(s) - Vector2(0.5, 1.5) * px, Vector2(1, 3) * px), Color("fff080"))
			for f in _foes:
				var fp: Vector2 = P.call(Vector2(f.x, f.y))
				var wob := 1.0 if int(_t * 4.0) % 2 == 0 else 0.0
				_c.draw_rect(Rect2(fp + Vector2(-3, -2) * px, Vector2(6, 3) * px), Color("80ff60"))
				_c.draw_rect(Rect2(fp + Vector2(-2, 1) * px, Vector2(1, 1 + wob) * px), Color("80ff60"))
				_c.draw_rect(Rect2(fp + Vector2(1, 1) * px, Vector2(1, 1 + wob) * px), Color("80ff60"))
				_c.draw_rect(Rect2(fp + Vector2(-2, -1) * px, Vector2(1, 1) * px), Color("06040c"))
				_c.draw_rect(Rect2(fp + Vector2(1, -1) * px, Vector2(1, 1) * px), Color("06040c"))
		else:
			for i in 4:   # road edges + lane dashes scrolling
				var lx: float = 0.2 + i * 0.2
				for k in 12:
					var y := fmod(k / 12.0 + _t * _speed * 1.6, 1.0)
					if i == 0 or i == 3 or k % 2 == 0:
						_c.draw_rect(Rect2(P.call(Vector2(lx, y)) - Vector2(0.5, 0) * px, Vector2(1, 3) * px), Color("ff40c0") if i in [0, 3] else Color(1, 1, 1, 0.5))
			var cp: Vector2 = P.call(Vector2(_x, 0.85))
			_c.draw_rect(Rect2(cp + Vector2(-3, -5) * px, Vector2(6, 9) * px), Color("40e0ff"))
			_c.draw_rect(Rect2(cp + Vector2(-2, -3) * px, Vector2(4, 2) * px), Color("102030"))
			for f in _foes:
				var fp: Vector2 = P.call(Vector2(f.x, f.y))
				_c.draw_rect(Rect2(fp + Vector2(-3, -4) * px, Vector2(6, 8) * px), Color("ffd040"))
				_c.draw_rect(Rect2(fp + Vector2(-2, 2) * px, Vector2(4, 1) * px), Color("ff3030"))
		var vs2 := _c.get_viewport_rect().size
		_c.draw_rect(Rect2(vs2.x - 96.0, 16.0, 80.0, 80.0), Color(1, 1, 1, 0.12))
		_c.draw_string(_font, Vector2(vs2.x - 96.0, 72.0), "X", HORIZONTAL_ALIGNMENT_CENTER, 80.0, 44, Color(1, 1, 1, 0.8))
		if Game.input_mode == "touch":
			_c.draw_string(_font, Vector2(30.0, vs2.y * 0.5), "◀", HORIZONTAL_ALIGNMENT_LEFT, -1, 64, Color(1, 1, 1, 0.25))
			_c.draw_string(_font, Vector2(vs2.x - 90.0, vs2.y * 0.5), "▶", HORIZONTAL_ALIGNMENT_LEFT, -1, 64, Color(1, 1, 1, 0.25))
		_c.draw_string(_font, r.position + Vector2(12, 32), "%06d" % _score, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("ffffff"))
		_c.draw_string(_font, r.position + Vector2(0, 32), game, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color(1, 1, 1, 0.55))
		_c.draw_string(_font, r.position + Vector2(0, 32), "♥".repeat(maxi(_lives, 0)), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 12, 22, Color("ff4060"))
		if _t < 2.0:
			var hint := "MOVE ◀ ▶   ·   " + ("FIRE to shoot" if game == "SPACE RAIDERS" else "switch lanes, dodge the traffic")
			_c.draw_string(_font, r.position + Vector2(0, r.size.y * 0.5), hint, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 24, Color(1, 1, 1, 1.0 - _t * 0.5))
		if _over >= 0.0:
			_c.draw_string(_font, r.position + Vector2(0, r.size.y * 0.45), "GAME OVER", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 56, Color("ff40c0"))
			_c.draw_string(_font, r.position + Vector2(0, r.size.y * 0.55), "SCORE %d" % _score, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 32, Color("ffffff"))
