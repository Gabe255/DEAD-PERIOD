extends CanvasLayer
## On-screen controls for phones / tablets. Turns on at the first touch.
## Left side: floating joystick. Right side: drag to turn the camera.
## Buttons: attack, jump, dodge, block (hold), plus lock-on, Bella, crew,
## eat, bandage, talk / craft (only when there's something to talk to) and build.

var active := false
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _buttons: Array = []       # [action, label, anchor(Vector2 0..1 of screen), offset px, radius, hold]
var _draw: Control
const STICK_R := 70.0


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("touch")
	_draw = Control.new()
	_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw.draw.connect(_paint)
	add_child(_draw)
	# right thumb: FIRE in the corner, everything you need in a fight in an arc around it
	_buttons = [
		["fire", "FIRE", Vector2(1, 1), Vector2(-130, -150), 72.0],
		["aim", "AIM", Vector2(1, 1), Vector2(-135, -315), 46.0],
		["throw", "THROW", Vector2(1, 1), Vector2(-135, -315), 46.0],   # same spot as AIM: only while the gun's away
		["reload", "RELOAD", Vector2(1, 1), Vector2(-265, -265), 42.0],
		["melee", "PUNCH", Vector2(1, 1), Vector2(-300, -130), 44.0],
		["jump", "JUMP", Vector2(1, 1), Vector2(-260, -30), 36.0],
		["interact", "USE", Vector2(1, 1), Vector2(-430, -230), 50.0],
		["sprint", "RUN", Vector2(1, 1), Vector2(-52, -265), 38.0],      # right thumb, with everything else
		["crouch", "CROUCH", Vector2(1, 1), Vector2(-415, -85), 40.0],
		["pause", "II", Vector2(0.5, 0), Vector2(0, 104), 28.0],
		["bag", "BAG", Vector2(0.5, 0), Vector2(-74, 104), 28.0],
		["flashlight", "LIGHT", Vector2(0.5, 0), Vector2(74, 104), 28.0],   # small, up top, only when it's dark
		["swap", "SWAP", Vector2(1, 0), Vector2(-60, 250), 34.0],
		["bella", "BELLA", Vector2(1, 0), Vector2(-145, 250), 34.0],
		["crew", "CREW", Vector2(1, 0), Vector2(-230, 250), 34.0],
		["heal", "EAT", Vector2(1, 0), Vector2(-60, 335), 34.0],
		["bandage", "HEAL", Vector2(1, 0), Vector2(-145, 335), 34.0],
		["place_spikes", "SPIKES", Vector2(1, 0), Vector2(-230, 335), 34.0],
		["place_fire", "CAMP", Vector2(1, 0), Vector2(-315, 335), 34.0],
		["build", "BUILD", Vector2(1, 0), Vector2(-315, 250), 34.0],
	]
	if Game.low_spec:   # phones and tablets (Game also spots iPads, which say they are a Mac)
		_activate()


func _activate() -> void:
	if active:
		return
	active = true
	Game.touch_device = true
	if Input.get_connected_joypads().is_empty():
		Game.input_mode = "touch"
	# taps must not count as mouse clicks (that would punch on every tap)
	for action in ["attack", "block", "lock_on", "fire", "aim"]:
		for ev in InputMap.action_get_events(action):
			if ev is InputEventMouseButton:
				InputMap.action_erase_event(action, ev)


func _visible_button(b: Array) -> bool:
	var a: String = b[0]
	if Game.busy:
		return a == "interact"
	if Game.calm and not a in ["interact", "pause", "sprint", "jump"]:
		return false
	match a:
		"aim", "reload":
			var ph: Node = get_tree().get_first_node_in_group("player")
			return ph == null or not ph.get("holstered")
		"throw":
			var pt: Node = get_tree().get_first_node_in_group("player")
			return pt != null and pt.get("holstered") and Game.THROWABLES.any(func(t): return Game.count(t) > 0)
		"flashlight":
			var pf: Node = get_tree().get_first_node_in_group("player")
			var st: Node = pf.get("stealth") if pf else null
			return (st != null and st.light_on) or _dark()
		"interact":
			var p: Node = get_tree().get_first_node_in_group("player")
			return p != null and is_instance_valid(p.focus)
		"crew":
			return not Game.recruited.is_empty()
		"swap":   # always there: it's also how you put the gun away (sneaking, throwing, melee)
			var pl: Node = get_tree().get_first_node_in_group("player")
			return pl != null and not pl.get("unarmed")
		"heal":
			return Game.count("cooked") + Game.count("fruit") + Game.count("berries") > 0
		"bandage":
			return Game.count("bandage") > 0
		"place_spikes":
			return Game.count("spikes") > 0
		"place_fire":
			return Game.count("campfire") > 0
	return true


func _dark() -> bool:
	if Game.indoors:
		return true
	var w: Node = get_tree().current_scene
	var dn: Variant = w.get("daynight") if w else null
	return dn != null and dn.is_night()


func _btn_pos(b: Array) -> Vector2:
	var vs := _draw.get_viewport_rect().size
	return Vector2(vs.x * b[2].x, vs.y * b[2].y) + b[3]


## Every finger is tracked by its own slot. Browsers don't always report the same
## touch index for a finger's press, drags and release (that's what mixed up the
## stick and the camera), so a drag or release is matched to the finger whose last
## position is closest when the index doesn't line up.
var _fingers := {}   # slot id -> {"idx": touch index, "pos": Vector2, "role": "stick"/"look"/action}
var _next_slot := 0


func _find_finger(idx: int, pos: Vector2) -> int:
	var best := -1
	var bd := INF
	for sid in _fingers:
		var f: Dictionary = _fingers[sid]
		var d: float = f["pos"].distance_to(pos)
		if f["idx"] == idx and d < 160.0:
			return sid
		if d < bd:
			bd = d
			best = sid
	return best if bd < 220.0 else -1


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		_activate()
		if not Input.get_connected_joypads().is_empty():
			return   # controller in charge: taps only go to menus
		Game._set_mode("touch")   # no controller: touching the screen brings the buttons back
	else:
		return
	if not Game.busy:
		get_viewport().set_input_as_handled()
	var vs := _draw.get_viewport_rect().size
	if e is InputEventScreenTouch and e.pressed:
		var role := ""
		for b in _buttons:
			if _visible_button(b) and e.position.distance_to(_btn_pos(b)) < b[4] + 14.0:
				role = b[0]
				break
		if role == "":
			if Game.busy:
				return   # let menus get the tap
			if e.position.x < vs.x * 0.45 and not _has_role("stick"):
				role = "stick"
				_stick_origin = e.position
				_stick_pos = e.position
			else:
				role = "look"
		elif role == "sprint":
			_run_on = not _run_on
			if _run_on:
				Input.action_press("sprint")
			else:
				Input.action_release("sprint")
		else:
			Input.action_press(role)
			if role in ["pause", "bag"]:   # menus listen in _input, which action_press never reaches
				var ev := InputEventAction.new()
				ev.action = role
				ev.pressed = true
				Input.parse_input_event(ev)
		_fingers[_next_slot] = {"idx": e.index, "pos": e.position, "role": role}
		_next_slot += 1
	elif e is InputEventScreenTouch:
		var sid := _find_finger(e.index, e.position)
		if sid < 0:
			return
		var role: String = _fingers[sid]["role"]
		_fingers.erase(sid)
		if role == "stick":
			_set_move(Vector2.ZERO)
		elif role != "look" and not _has_role(role):
			Input.action_release(role)
	elif e is InputEventScreenDrag:
		var sid := _find_finger(e.index, e.position)
		if sid < 0:
			return
		var f: Dictionary = _fingers[sid]
		var delta: Vector2 = e.position - f["pos"]
		f["pos"] = e.position
		f["idx"] = e.index
		match f["role"]:
			"stick":
				_stick_pos = e.position
				var v: Vector2 = (_stick_pos - _stick_origin) / STICK_R
				if v.length() > 1.0:
					_stick_origin = _stick_pos - v.normalized() * STICK_R   # stick follows your thumb
					v = v.normalized()
				_set_move(v)
			"look", "fire", "aim":   # you can steer the aim while holding FIRE / AIM
				var cam: Node = get_tree().get_first_node_in_group("camera")
				if cam:
					cam.touch_look(delta)


func _has_role(r: String) -> bool:
	for sid in _fingers:
		if _fingers[sid]["role"] == r:
			return true
	return false


func _set_move(v: Vector2) -> void:
	_axis("move_left", "move_right", v.x)
	_axis("move_forward", "move_back", v.y)
	# stick pushed all the way forward = jog; RUN (a toggle) = full sprint
	Game.jog = v.y < -0.85 and v.length() > 0.95
	_auto_run = Game.jog
	if v.length() < 0.2 and _run_on:   # let go of the stick: stop sprinting
		_run_on = false
		Input.action_release("sprint")


var _auto_run := false
var _run_on := false


func _axis(neg: String, pos: String, x: float) -> void:
	if x < -0.1:
		Input.action_press(neg, -x); Input.action_release(pos)
	elif x > 0.1:
		Input.action_press(pos, x); Input.action_release(neg)
	else:
		Input.action_release(neg); Input.action_release(pos)


func _process(_d: float) -> void:
	_draw.visible = active and not Game.cutscene and Game.input_mode == "touch"   # no buttons over cutscenes, or with a controller / keyboard
	if _draw.visible:
		_draw.queue_redraw()


func _paint() -> void:
	var font := ThemeDB.fallback_font
	if _has_role("stick"):
		_draw.draw_circle(_stick_origin, STICK_R, Color(1, 1, 1, 0.1))
		_draw.draw_arc(_stick_origin, STICK_R, 0, TAU, 40, Color(1, 1, 1, 0.35), 3.0)
		_draw.draw_circle(_stick_pos, 30.0, Color(0.85, 0.75, 1.0, 0.55))
	else:
		var vs := _draw.get_viewport_rect().size
		var hint := Vector2(150, vs.y - 150)
		_draw.draw_arc(hint, STICK_R, 0, TAU, 40, Color(1, 1, 1, 0.15), 2.0)
		_draw.draw_string(font, hint + Vector2(-34, 6), "MOVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.3))
	for b in _buttons:
		if not _visible_button(b):
			continue
		var p := _btn_pos(b)
		var r: float = b[4]
		var held: bool = _has_role(b[0]) or (b[0] == "sprint" and _run_on)
		if held:
			r *= 0.92
		var col := Color(0.06, 0.06, 0.09, 0.5 if held else 0.32)
		var ring := Color(1, 1, 1, 0.75 if held else 0.45)
		if b[0] == "fire":
			col = Color(0.85, 0.25, 0.2, 0.62 if held else 0.42)
		elif b[0] == "interact":
			col = Color(0.95, 0.75, 0.2, 0.55); ring = Color(1, 0.9, 0.5, 0.95)
		_draw.draw_circle(p, r, col)
		_draw.draw_arc(p, r, 0, TAU, 40, ring, 3.0)
		var fs := 22 if r > 60.0 else (18 if r > 40.0 else 15)
		var txt: String = b[1]
		if b[0] == "swap":
			var pl: Node = get_tree().get_first_node_in_group("player")
			if pl and pl.get("holstered"):
				txt = "GUN"
			elif pl and pl.get("owned") != null and not pl.owned.get("shotgun", false):
				txt = "HOLSTER"
			fs = 13 if txt.length() > 5 else fs
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		_draw.draw_string(font, p + Vector2(-w * 0.5, fs * 0.35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.9))


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		for sid in _fingers.keys():
			var r: String = _fingers[sid]["role"]
			if r == "stick":
				_set_move(Vector2.ZERO)
			elif r != "look":
				Input.action_release(r)
		_fingers.clear()
