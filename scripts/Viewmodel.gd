extends CanvasLayer
## First-person screen layer: the gun in Elijah's hands (bob, kick, reload dip, aim),
## muzzle flash, crosshair that opens up when you move, hit markers, ammo, objective, hurt flash.

var player: Node
var gun_rect: TextureRect
var melee_rect: TextureRect   # bat / machete / crowbar swing
var _melee_id := ""
var lh_rect: TextureRect      # Elijah's left hand: grips, drops to grab a mag, pumps, shoves
var _tex := {}
var _pump := 0.0
var _last_gun := ""
## Pixel layout on a 320 x 220 virtual screen. base: where the gun layer's top-left goes.
## tip: muzzle inside the gun image. grip: where the left hand holds on. k: extra scale.
const LAYOUT := {
	"pistol": {"base": Vector2(85, 93), "tip": Vector2(60, 26), "grip": Vector2(52, 80), "mag": Vector2(60, 96), "k": 1.25, "behind": false, "lh": "lhand_grip"},
	"shotgun": {"base": Vector2(112, 102), "tip": Vector2(53, 40), "grip": Vector2(97, 69), "mag": Vector2(140, 92), "k": 1.0, "behind": false, "lh": "lhand_pump"},
	"ar": {"base": Vector2(112, 102), "tip": Vector2(53, 40), "grip": Vector2(94, 68), "mag": Vector2(118, 98), "k": 1.0, "behind": false, "lh": "lhand_pump"},
}
const LH_CENTER := Vector2(46, 16)   # the hand inside the left-hand images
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
var _muzzle := Vector2.ZERO


func _ready() -> void:
	layer = 5
	add_to_group("vm")
	for k in ["pistol", "shotgun", "ar", "lhand_grip", "lhand_pump", "lhand_mag", "lhand_palm", "lhand_fist", "bat", "machete", "crowbar"]:
		_tex[k] = load("res://assets/sprites/vm_%s.png" % k)
	lh_rect = _layer()
	gun_rect = _layer()
	melee_rect = _layer()
	melee_rect.visible = false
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
	_obj.position = Vector2(28, 122)
	_hs = _label(22, Color("ffd166"))
	_hs.anchor_left = 0.5; _hs.anchor_right = 0.5; _hs.anchor_top = 0.5; _hs.anchor_bottom = 0.5
	_hs.offset_left = -120; _hs.offset_right = 120; _hs.offset_top = 34; _hs.offset_bottom = 64
	_hs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint = _label(24, Color("ffffff"))
	_hint.anchor_left = 0.5; _hint.anchor_right = 0.5; _hint.anchor_top = 0.5; _hint.anchor_bottom = 0.5
	_hint.offset_left = -220; _hint.offset_right = 220; _hint.offset_top = 70; _hint.offset_bottom = 104
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _layer() -> TextureRect:
	var r := TextureRect.new()
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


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


## V / R3 / PUNCH: Elijah throws a left jab (or swings his melee weapon).
func on_shove(id := "") -> void:
	_shove = 1.0
	_melee_id = id


func _on_fired(g: String) -> void:
	_kick = 1.0
	if g == "shotgun":
		_pump = 1.0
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
	var S := vs.y / 220.0                                   # one virtual pixel on screen
	var origin := Vector2(vs.x * 0.5 - 160.0 * S, 0.0)
	var L: Dictionary = LAYOUT[player.gun]
	var k: float = L["k"]
	if player.gun != _last_gun:
		_last_gun = player.gun
		gun_rect.texture = _tex[player.gun]
		move_child(lh_rect, gun_rect.get_index() if L["behind"] else gun_rect.get_index() + 1)
	var bob: float = player.speed01
	_sprint = lerpf(_sprint, 1.0 if player.sprinting else 0.0, 1.0 - exp(-8.0 * delta))
	var rate := 8.0 + 1.2 * _sprint
	# figure-eight bob: side to side once per two steps, up and down every step
	var off := Vector2(sin(_t * rate * 0.5) * (5.0 + 4.0 * _sprint), absf(sin(_t * rate * 0.5)) * (3.5 + 3.5 * _sprint)) * bob
	off += Vector2(sin(_t * 1.3), sin(_t * 2.1) * 0.8) * (1.0 - bob)          # breathing sway
	off += Vector2(2.0, 10.0) * _kick + Vector2(0, 14.0) * _sprint - Vector2(4.0, 6.0) * _aim
	var rot := -_kick * 0.06 + _sprint * 0.22
	# reload: tilt the gun, left hand drops away, comes back with a mag, slaps it in, back to the grip
	var lh_tex: String = L["lh"]
	var lh_off := Vector2.ZERO
	var lh_scale := 1.0
	if player.reload_t > 0.0:
		var g: Dictionary = player.GUNS[player.gun]
		var p: float = 1.0 - player.reload_t / float(g["reload"])
		var env := clampf(p / 0.18, 0.0, 1.0) * clampf((1.0 - p) / 0.18, 0.0, 1.0)
		env = env * env * (3.0 - 2.0 * env)
		rot += 0.32 * env
		off += Vector2(-6.0, 10.0) * env
		var magp: Vector2 = (L["mag"] - L["grip"]) * k
		if p < 0.25:
			lh_off = Vector2(-10, 100) * (p / 0.25)
		elif p < 0.5:
			lh_tex = "lhand_mag"
			lh_off = magp + Vector2(-10, 100).lerp(Vector2.ZERO, (p - 0.25) / 0.25)
		elif p < 0.62:
			lh_tex = "lhand_mag"
			lh_off = magp + Vector2(0, -6.0 * sin((p - 0.5) / 0.12 * PI))   # slap
		else:
			lh_tex = L["lh"]
			lh_off = magp.lerp(Vector2.ZERO, clampf((p - 0.62) / 0.2, 0.0, 1.0))
	# shotgun pump after each shot
	_pump = move_toward(_pump, 0.0, delta * 2.6)
	if _pump > 0.0:
		lh_off += Vector2(12.0, 7.5) * sin((1.0 - _pump) * PI) * (1.0 if _pump < 0.85 else 0.0)
	# shove: gun swings out of the way, open left hand pushes into the middle
	_shove = move_toward(_shove, 0.0, delta * (2.2 if _melee_id != "" else 3.2))
	var sp := sin(_shove * PI)
	melee_rect.visible = _shove > 0.0 and _melee_id != "" and player.state == 0
	var fist_jab := -1.0
	if melee_rect.visible:
		# gun drops away, the weapon swings from upper right across to the lower left
		off += Vector2(30.0, 70.0) * sp
		var sw: float = 1.0 - _shove                       # 0 -> 1 through the swing
		var arc: float = clampf((sw - 0.15) / 0.5, 0.0, 1.0)
		arc = arc * arc * (3.0 - 2.0 * arc)
		var mt: Texture2D = _tex[_melee_id]
		var ms := 1.35
		melee_rect.texture = mt
		melee_rect.size = mt.get_size() * S * ms
		melee_rect.pivot_offset = Vector2(62, 118) * S * ms
		var hand: Vector2 = Vector2(250, 150).lerp(Vector2(130, 205), arc) + Vector2(0, 40.0 * (1.0 - sp))
		melee_rect.position = origin + hand * S - melee_rect.pivot_offset
		melee_rect.rotation = lerpf(0.5, -1.5, arc)
		lh_off = Vector2(-10, 90) * sp
	elif _shove > 0.0:
		# punch: gun dips out of the way, the left fist snaps out to the middle and back
		lh_tex = "lhand_fist"
		var jab: float = sin(clampf((1.0 - _shove) / 0.55, 0.0, 1.0) * PI)   # fast out, quick back
		off += Vector2(36.0, 34.0) * sp
		rot += 0.25 * sp
		fist_jab = jab
		lh_scale = 1.55 - 0.35 * jab
	# place the layers
	var gtex: Texture2D = gun_rect.texture
	gun_rect.size = gtex.get_size() * S * k
	var gpos: Vector2 = origin + (L["base"] + off) * S
	gun_rect.position = gpos
	gun_rect.pivot_offset = L["grip"] * S * k
	gun_rect.rotation = rot
	var ltex: Texture2D = _tex[lh_tex]
	lh_rect.texture = ltex
	lh_rect.size = ltex.get_size() * S * lh_scale
	lh_rect.pivot_offset = LH_CENTER * S * lh_scale
	# the left hand follows the gun's grip point when the gun tilts
	var grip_screen := gpos + gun_rect.pivot_offset
	var lh_target := grip_screen + (lh_off * S).rotated(rot)   # stays glued to the gun as it tilts
	if fist_jab >= 0.0:   # left hook: the fist swings in from the left side, across to the crosshair
		var a: float = fist_jab
		var hook: Vector2 = Vector2(30, 150).lerp(Vector2(158, 108), a) + Vector2(0, -26.0 * sin(a * PI * 0.5))
		lh_target = origin + hook * S
	lh_rect.position = lh_target - LH_CENTER * S * lh_scale
	lh_rect.rotation = rot if fist_jab < 0.0 else lerpf(0.35, 1.05, fist_jab)
	lh_rect.visible = player.state == 0
	_muzzle = gpos + gun_rect.pivot_offset + ((L["tip"] - L["grip"]) * k * S).rotated(rot)
	gun_rect.visible = player.state == 0
	var g2: Dictionary = player.GUNS[player.gun]
	_ammo.text = "%s   %d / %d" % [g2["name"], player.mag[player.gun], Game.count(g2["ammo"])]
	# phones: the FIRE button lives bottom-right, so the ammo count moves up above the button cluster
	var touch := Game.input_mode == "touch"
	_ammo.offset_top = -470.0 if touch else -132.0
	_ammo.offset_bottom = _ammo.offset_top + 48.0
	_ammo.offset_right = -36.0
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
	if w and w.get("daynight"):
		var dnl: String = w.daynight.label()
		if w.horde and w.horde.active:
			dnl += "   HORDE!"
		elif w.daynight.f > 0.5 and w.horde and w.horde.horde_tonight(w.daynight.day):
			dnl += "   horde tonight"
		_obj.text += "\n" + dnl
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
		var muzzle := _muzzle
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
