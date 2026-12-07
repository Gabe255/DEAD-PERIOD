extends CanvasLayer
## First-person screen layer: the gun in Elijah's hands (bob, kick, reload dip, aim),
## muzzle flash, crosshair that opens up when you move, hit markers, ammo, objective, hurt flash.

var player: Node
var gun_rect: TextureRect
var _draw: Control
var _ammo: Label
var _obj: Label
var _hs: Label
var _kick := 0.0
var _flash := 0.0
var _hit := 0.0
var _hit_kill := false
var _hurt := 0.0
var _t := 0.0
var _aim := 0.0
var _hs_t := 0.0
var _base_size := Vector2.ZERO
var _shove := 0.0
var _hint: Label
var _sprint := 0.0


func _ready() -> void:
	layer = 5
	add_to_group("vm")
	gun_rect = TextureRect.new()
	gun_rect.texture = load("res://assets/sprites/fps_pistol.png")
	gun_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gun_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gun_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gun_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gun_rect)
	_draw = Control.new()
	_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw.draw.connect(_paint)
	add_child(_draw)
	_ammo = _label(34, Color("fff2d0"))
	_ammo.anchor_left = 1.0; _ammo.anchor_right = 1.0; _ammo.anchor_top = 1.0; _ammo.anchor_bottom = 1.0
	_ammo.offset_left = -330; _ammo.offset_right = -36; _ammo.offset_top = -132; _ammo.offset_bottom = -84
	_ammo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_obj = _label(19, Color("ffe6a8"))
	_obj.position = Vector2(28, 104)
	_hs = _label(22, Color("ffd166"))
	_hs.anchor_left = 0.5; _hs.anchor_right = 0.5; _hs.anchor_top = 0.5; _hs.anchor_bottom = 0.5
	_hs.offset_left = -120; _hs.offset_right = 120; _hs.offset_top = 34; _hs.offset_bottom = 64
	_hs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint = _label(24, Color("ffffff"))
	_hint.anchor_left = 0.5; _hint.anchor_right = 0.5; _hint.anchor_top = 0.5; _hint.anchor_bottom = 0.5
	_hint.offset_left = -220; _hint.offset_right = 220; _hint.offset_top = 70; _hint.offset_bottom = 104
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _label(sz: int, c: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func hurt_flash() -> void:
	_hurt = 1.0


## V / R3 / SHOVE: Elijah jabs the gun forward and to the side.
func on_shove() -> void:
	_shove = 1.0


func _on_fired(_g: String) -> void:
	_kick = 1.0
	_flash = 0.06


func _on_hit(head: bool, kill: bool) -> void:
	_hit = 0.18
	_hit_kill = kill
	if head:
		_hs.text = "HEADSHOT" if not kill else "HEADSHOT KILL"
		_hs_t = 0.7


func _process(delta: float) -> void:
	_t += delta
	if player == null:
		player = get_tree().get_first_node_in_group("player")
		if player:
			player.fired.connect(_on_fired)
			player.hit_marker.connect(_on_hit)
		return
	_kick = move_toward(_kick, 0.0, delta * 7.0)
	_flash = maxf(_flash - delta, 0.0)
	_hit = maxf(_hit - delta, 0.0)
	_hurt = maxf(_hurt - delta * 2.2, 0.0)
	_hs_t -= delta
	_hs.visible = _hs_t > 0.0
	_aim = lerpf(_aim, 1.0 if player.aiming else 0.0, 1.0 - exp(-14.0 * delta))
	var vs := get_viewport().get_visible_rect().size
	var h := vs.y * 0.62
	var sz := Vector2(h, h)
	var bob: float = player.speed01
	_sprint = lerpf(_sprint, 1.0 if player.sprinting else 0.0, 1.0 - exp(-8.0 * delta))
	var rate := 9.0 + 3.0 * _sprint
	# figure-eight bob: side to side once per two steps, up and down every step
	var bx := sin(_t * rate * 0.5) * (16.0 + 22.0 * _sprint) * bob
	var by := absf(sin(_t * rate * 0.5)) * (10.0 + 18.0 * _sprint) * bob
	var idle_sway := Vector2(sin(_t * 1.3) * 3.0, sin(_t * 2.1) * 2.5) * (1.0 - bob)
	# reload: lower and tilt, slap the mag in, bring it back up
	var reload := 0.0
	var slap := 0.0
	if player.reload_t > 0.0:
		var g: Dictionary = player.GUNS[player.gun]
		var p: float = 1.0 - player.reload_t / float(g["reload"])
		reload = clampf(p / 0.25, 0.0, 1.0) * clampf((1.0 - p) / 0.2, 0.0, 1.0)
		reload = reload * reload * (3.0 - 2.0 * reload)
		slap = maxf(0.0, 1.0 - absf(p - 0.55) / 0.08)
	# shove: gun swings left and thrusts forward, then settles
	_shove = move_toward(_shove, 0.0, delta * 3.2)
	var sp := sin(_shove * PI)
	# held in the middle of the screen, slightly low; aiming raises it to the crosshair
	var home := Vector2(vs.x * 0.5 - sz.x * 0.5 + vs.x * 0.02 * (1.0 - _aim), vs.y - sz.y * 0.9)
	home.y += _aim * sz.y * 0.04
	gun_rect.size = sz
	gun_rect.pivot_offset = Vector2(sz.x * 0.5, sz.y * 0.8)
	gun_rect.position = home + idle_sway + Vector2(bx - sp * sz.x * 0.22, by + _kick * 34.0 + reload * sz.y * 0.32 + slap * 26.0 - sp * sz.y * 0.12 + _sprint * 40.0)
	gun_rect.rotation = -_kick * 0.06 + 0.55 * reload - sp * 0.7 + _sprint * 0.35 + bx * 0.002
	gun_rect.scale = Vector2.ONE * (1.0 + sp * 0.18)
	gun_rect.modulate = Color(0.85, 0.85, 0.95) if player.gun == "shotgun" else Color.WHITE
	gun_rect.visible = player.state == 0
	var g2: Dictionary = player.GUNS[player.gun]
	_ammo.text = "%s   %d / %d" % [g2["name"], player.mag[player.gun], Game.count(g2["ammo"])]
	if player.reload_t > 0.0:
		_ammo.text = "%s   reloading..." % g2["name"]
	var key := {"kb": "R", "pad": "Square", "touch": "RELOAD"}.get(Game.input_mode, "R") as String
	var left: int = player.mag[player.gun]
	if player.reload_t > 0.0 or player.state != 0:
		_hint.text = ""
	elif left == 0 and Game.count(g2["ammo"]) <= 0:
		_hint.text = "Out of ammo - search boxes, or swap guns"
		_hint.add_theme_color_override("font_color", Color("ff9070"))
	elif left <= int(g2["mag"]) / 4:
		_hint.text = "Press %s to reload" % key if Game.input_mode != "touch" else "Tap RELOAD"
		_hint.add_theme_color_override("font_color", Color("ffe6a8") if left > 0 else Color("ff9070"))
	else:
		_hint.text = ""
	var w := get_tree().current_scene
	_obj.text = ("GOAL: " + w.objective()) if w and w.has_method("objective") else ""
	_draw.queue_redraw()


func _paint() -> void:
	if player == null:
		return
	var vs := get_viewport().get_visible_rect().size
	var c := vs * 0.5
	if _hurt > 0.0:   # red edges
		var a := _hurt * 0.45 * maxf(Game.setting("flash", 1.0), 0.3)
		_draw.draw_rect(Rect2(0, 0, vs.x, 26), Color(0.7, 0, 0, a))
		_draw.draw_rect(Rect2(0, vs.y - 26, vs.x, 26), Color(0.7, 0, 0, a))
		_draw.draw_rect(Rect2(0, 0, 26, vs.y), Color(0.7, 0, 0, a))
		_draw.draw_rect(Rect2(vs.x - 26, 0, 26, vs.y), Color(0.7, 0, 0, a))
	if _flash > 0.0 and gun_rect.visible and Game.setting("flash", 1.0) > 0.05:
		var muzzle := gun_rect.position + Vector2(gun_rect.size.x * 0.5, gun_rect.size.y * 0.06)
		var fa := Game.setting("flash", 1.0)
		_draw.draw_circle(muzzle, 46.0, Color(1.0, 0.85, 0.4, 0.55 * fa))
		_draw.draw_circle(muzzle, 22.0, Color(1.0, 1.0, 0.85, 0.9 * fa))
	if player.state != 0:
		return
	var spread: float = 7.0 + player.speed01 * 14.0 + _kick * 12.0
	spread *= lerpf(1.0, 0.45, _aim)
	var col := Color(1, 1, 1, 0.85)
	for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		_draw.draw_line(c + d * spread, c + d * (spread + 9.0), Color(0, 0, 0, 0.6), 4.0)
		_draw.draw_line(c + d * spread, c + d * (spread + 9.0), col, 2.0)
	_draw.draw_circle(c, 1.6, col)
	if _hit > 0.0:
		var hc := Color(1, 0.25, 0.2) if _hit_kill else Color(1, 1, 1)
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			_draw.draw_line(c + d * 7.0, c + d * 15.0, hc, 3.0)
