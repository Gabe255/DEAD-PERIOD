extends CanvasLayer
## First-person screen layer: the gun in Elijah's hands (bob, kick, reload dip, aim),
## muzzle flash, crosshair that opens up when you move, hit markers, ammo, objective, hurt flash.

var player: Node
var gun_rect: TextureRect
var melee_rect: TextureRect   # bat / machete / crowbar swing
var _melee_id := ""
var lh_rect: TextureRect      # Elijah's left hand: grips, drops to grab a mag, pumps, shoves
var rh_rect: TextureRect      # right hand, only when the gun is put away (bandaging, vaulting)
var _held := {}               # what to draw in a hand this frame: {"kind": ..., "at": screen pos, "s": scale}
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
var _mdir := Vector2.UP
var _msc := 1.0
var _hit := 0.0
var _hit_kill := false
var _hurt := 0.0
var _sway := Vector2.ZERO     # gun lags behind your turns
var _ly := 0.0
var _lp := 0.0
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
	for k in ["pistol", "shotgun", "ar", "lhand_grip", "lhand_pump", "lhand_mag", "lhand_palm", "lhand_fist", "bat", "machete", "crowbar", "knife"]:
		_tex[k] = load("res://assets/sprites/vm_%s.png" % k)
	lh_rect = _layer()
	gun_rect = _layer()
	rh_rect = _layer()
	rh_rect.flip_h = true
	rh_rect.visible = false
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
	var dyaw := wrapf(player.yaw - _ly, -PI, PI) / maxf(delta, 0.001)
	var dpit: float = (player.pitch - _lp) / maxf(delta, 0.001)
	_ly = player.yaw; _lp = player.pitch
	var want := Vector2(dyaw * 4.0, dpit * 3.5).limit_length(24.0) * (1.0 - 0.7 * _aim)
	_sway = _sway.lerp(want, 1.0 - exp(-9.0 * delta))
	off += _sway + Vector2(0, sin(player.land_dip * PI) * 16.0)
	var rot := -_kick * 0.06 + _sprint * 0.22 + _sway.x * 0.003
	# reload: tilt the gun, left hand drops away, comes back with a mag, slaps it in, back to the grip
	var lh_tex: String = L["lh"]
	var lh_off := Vector2.ZERO
	var lh_scale := 1.0
	var magp0: Vector2 = (L["mag"] - L["grip"]) * k
	if player.reload_t > 0.0 and player.reload_kind == "shell":
		# shotgun: tip it up, thumb one shell at a time into the loading port
		var sp: float = 1.0 - player.reload_t / player.SHELL_TIME
		rot += 0.28
		off += Vector2(-6.0, 8.0)
		lh_tex = "lhand_mag"
		lh_off = magp0 + Vector2(-4, 46).lerp(Vector2.ZERO, sin(clampf(sp, 0.0, 1.0) * PI * 0.5)) + Vector2(0, 30.0 * maxf(sp - 0.75, 0.0) * 4.0)
	elif player.reload_t > 0.0:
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
		elif player.gun == "ar" and p < 0.9:
			# rifle: reach up and yank the charging handle back
			lh_tex = "lhand_grip"
			var pull := clampf((p - 0.62) / 0.28, 0.0, 1.0)
			lh_off = magp.lerp(Vector2(34, -34), minf(pull * 2.0, 1.0)) + Vector2(16.0 * sin(pull * PI), 0)
		elif player.gun == "pistol" and p < 0.86:
			# pistol: rack the slide
			lh_tex = "lhand_grip"
			var rk := clampf((p - 0.62) / 0.24, 0.0, 1.0)
			lh_off = magp.lerp(Vector2(10, -38), minf(rk * 2.5, 1.0)) + Vector2(12.0 * sin(rk * PI), 0)
			rot -= 0.08 * sin(rk * PI)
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
	if player.holstered:
		_melee_id = player.melee_id
	var holster_rest: bool = player.holstered and _shove <= 0.0 and player.act == ""
	melee_rect.visible = (_shove > 0.0 or holster_rest) and _melee_id != "" and player.state == 0
	var fist_jab := -1.0
	var fists_up := false
	if holster_rest and _melee_id != "":
		# weapon held low at the right, bobbing with your steps
		var mt0: Texture2D = _tex[_melee_id]
		melee_rect.texture = mt0
		melee_rect.size = mt0.get_size() * S * 1.35
		melee_rect.pivot_offset = Vector2(62, 118) * S * 1.35
		var bobv: Vector2 = Vector2(sin(_t * 7.0) * 4.0, absf(cos(_t * 7.0)) * 6.0) * player.speed01 * 2.0
		melee_rect.position = origin + (Vector2(236, 200) + bobv) * S - melee_rect.pivot_offset
		melee_rect.rotation = 0.35
	elif holster_rest:
		fists_up = true
	elif melee_rect.visible:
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
	# out of breath: shoulders heave
	if player.winded > 0.0:
		var wk: float = minf(player.winded, 1.0)
		off += Vector2(sin(_t * 3.1) * 3.0, sin(_t * 6.2) * 6.0) * wk
	# hands-busy actions (eat / bandage / kick / vault)
	_held = {}
	var act: String = player.act
	var ap: float = player.act_p
	var env2 := clampf(ap / 0.2, 0.0, 1.0) * clampf((1.0 - ap) / 0.2, 0.0, 1.0)
	env2 = env2 * env2 * (3.0 - 2.0 * env2)
	var lh_abs := Vector2.INF       # left hand placed on the screen directly (virtual px), not on the gun
	var rh_abs := Vector2.INF
	if fists_up:   # holstered, nothing in hand: both fists up, guard bobbing
		var bb: Vector2 = Vector2(0, absf(sin(_t * 7.0)) * 8.0) * player.speed01 * 2.0
		lh_tex = "lhand_fist"
		lh_abs = Vector2(104, 214) + bb
		rh_abs = Vector2(222, 214) + bb
	match act:
		"eat":
			off += Vector2(24.0, 80.0) * env2
			lh_tex = "lhand_palm"
			lh_abs = Vector2(190, 240).lerp(Vector2(205, 128), env2) + Vector2(0, sin(ap * 34.0) * 2.0 * env2)
			_held = {"kind": player.eat_item, "s": 1.0 - 0.55 * clampf((ap - 0.35) / 0.5, 0.0, 1.0)}
		"bandage":
			off += Vector2(40.0, 170.0) * env2
			lh_tex = "lhand_palm"
			var wob := sin(ap * 26.0) * 6.0
			lh_abs = Vector2(150, 250).lerp(Vector2(130, 150 + wob), env2)
			rh_abs = Vector2(170, 250).lerp(Vector2(196, 154 - wob), env2)
			_held = {"kind": "wrap", "s": env2}
		"kick":
			var kk := sin(clampf(ap / 0.9, 0.0, 1.0) * PI)
			off += Vector2(-26.0, 46.0) * kk
			_held = {"kind": "boot", "s": kk}
		"takedown":
			var style: String = player.takedown_style
			off += Vector2(30.0, 150.0) * env2
			lh_tex = "lhand_palm"
			var grabk := clampf(ap / 0.3, 0.0, 1.0)
			lh_abs = Vector2(110, 250).lerp(Vector2(150, 120), grabk) + Vector2(sin(ap * 40.0) * 3.0 * (1.0 - ap), 0)   # hand clamps on the head
			var hit := clampf((ap - 0.35) / 0.25, 0.0, 1.0)
			if style == "knife":
				_held = {"kind": "stab", "s": hit}
			elif style == "heavy":
				_held = {"kind": "club", "s": hit, "id": player.melee_id}
			else:
				lh_tex = "lhand_fist" if ap > 0.4 else "lhand_palm"
				_held = {"kind": "stomp", "s": sin(clampf((ap - 0.45) / 0.5, 0.0, 1.0) * PI)}
		"grab":   # reach out, close the hand on it, pull it back
			var r := sin(clampf(ap, 0.0, 1.0) * PI)
			off += Vector2(30.0, 120.0) * env2
			lh_tex = "lhand_palm"
			lh_abs = Vector2(120, 250).lerp(Vector2(166, 112), r)
			if ap > 0.5:
				_held = {"kind": player.grab_item, "s": 0.8}
		"vault":
			off += Vector2(0.0, 110.0) * env2
			lh_tex = "lhand_palm"
			lh_abs = Vector2(110, 250).lerp(Vector2(112, 196), env2)
			rh_abs = Vector2(210, 250).lerp(Vector2(208, 196), env2)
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
	if lh_abs != Vector2.INF:
		lh_target = origin + lh_abs * S
	if _held.has("kind"):
		_held["at"] = lh_target
		_held["S"] = S
		_held["o"] = origin
	rh_rect.visible = rh_abs != Vector2.INF and player.state == 0
	if rh_rect.visible:
		rh_rect.texture = _tex["lhand_fist" if fists_up else "lhand_palm"]
		rh_rect.size = rh_rect.texture.get_size() * S
		rh_rect.pivot_offset = LH_CENTER * S
		rh_rect.position = origin + rh_abs * S - LH_CENTER * S
		rh_rect.rotation = 0.0
	lh_rect.position = lh_target - LH_CENTER * S * lh_scale
	lh_rect.rotation = (rot if lh_abs == Vector2.INF else 0.0) if fist_jab < 0.0 else lerpf(0.35, 1.05, fist_jab)
	lh_rect.visible = player.state == 0
	_muzzle = gpos + gun_rect.pivot_offset + ((L["tip"] - L["grip"]) * k * S).rotated(rot)
	_mdir = (L["tip"] - L["grip"]).rotated(rot).normalized()
	_msc = k * S
	gun_rect.visible = player.state == 0 and not player.holstered
	var g2: Dictionary = player.GUNS[player.gun]
	_ammo.text = "%s   %d / %d" % [g2["name"], player.mag[player.gun], Game.count(g2["ammo"])]
	# phones: the FIRE button lives bottom-right, so the ammo count moves up above the button cluster
	var touch := Game.input_mode == "touch"
	_ammo.offset_top = -470.0 if touch else -132.0
	_ammo.offset_bottom = _ammo.offset_top + 48.0
	_ammo.offset_right = -36.0
	if player.reload_t > 0.0:
		_ammo.text = "%s   reloading..." % g2["name"]
	if player.holstered:
		_ammo.text = ("%s   %d" % [player.MELEE[player.melee_id]["name"], player.melee_uses]) if player.melee_id != "" else "Fists"
	var key := {"kb": "R", "pad": "R1", "touch": "RELOAD"}.get(Game.input_mode, "R") as String
	var left: int = player.mag[player.gun]
	if player.reload_t > 0.0 or player.state != 0 or player.holstered:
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
	var sup: bool = player.gun != "shotgun" and int(Game.supp.get(player.gun, 0)) > 0
	var can_len := 13.0
	if sup and gun_rect.visible:   # the suppressor: a matte can with a highlight, grip rings and a bore at the tip
		var ctr := vs * 0.5
		# never let it reach into the crosshair: cut it short if the tip would come within 70 px of the centre
		var tip0 := _muzzle + _mdir * _msc * can_len
		if tip0.distance_to(ctr) < 70.0:
			can_len = maxf(4.0, can_len - (70.0 - tip0.distance_to(ctr)) / maxf(_msc, 0.01))
		var o := _mdir.orthogonal()
		var a2 := _muzzle - _mdir * _msc * 1.5
		var b2 := _muzzle + _mdir * _msc * can_len
		var wdt := _msc * 6.5
		_draw.draw_line(a2, b2, Color("1c1d21"), wdt)                                   # body
		_draw.draw_line(a2 + o * wdt * 0.28, b2 + o * wdt * 0.28, Color("2f3138"), wdt * 0.22)   # soft side
		_draw.draw_line(a2 + o * wdt * 0.36, b2 + o * wdt * 0.36, Color("5a5e68"), _msc * 0.9)  # shine
		for r in 4:   # grip rings near the back
			var p2 := a2 + _mdir * _msc * (1.5 + r * 1.6)
			_draw.draw_line(p2 - o * wdt * 0.5, p2 + o * wdt * 0.5, Color("101114"), _msc * 0.7)
		_draw.draw_line(b2 - _mdir * _msc * 1.2 - o * wdt * 0.5, b2 - _mdir * _msc * 1.2 + o * wdt * 0.5, Color("3a3d45"), _msc * 1.6)  # end cap
		_draw.draw_circle(b2, wdt * 0.5, Color("26282e"))
		_draw.draw_circle(b2, wdt * 0.2, Color("050506"))                              # bore
	if _flash > 0.0 and gun_rect.visible and Game.setting("flash", 1.0) > 0.05:
		var muzzle := _muzzle + (_mdir * _msc * can_len if sup else Vector2.ZERO)
		var fa := Game.setting("flash", 1.0) * (0.25 if sup else 1.0)
		_draw.draw_circle(muzzle, 46.0, Color(1.0, 0.85, 0.4, 0.55 * fa))
		_draw.draw_circle(muzzle, 22.0, Color(1.0, 1.0, 0.85, 0.9 * fa))
	if player.state != 0:
		return
	_paint_held()
	if player.act != "":
		return     # no crosshair while your hands are busy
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


## The small thing in your hand while eating, the bandage being wrapped, the boot on a door kick.
func _paint_held() -> void:
	if not _held.has("at"):
		return
	var S: float = _held["S"]
	var at: Vector2 = _held["at"]
	var sc: float = _held["s"]
	match _held["kind"]:
		"fruit":   # a can of food
			var sz := Vector2(14, 18) * S * sc
			var p := at + Vector2(-sz.x * 0.5, -sz.y - 6.0 * S)
			_draw.draw_rect(Rect2(p, sz), Color("b8b8c0"))
			_draw.draw_rect(Rect2(p + Vector2(0, sz.y * 0.3), Vector2(sz.x, sz.y * 0.4)), Color("c83a2a"))
		"berries":
			for i in 5:
				_draw.draw_circle(at + Vector2(-6 + (i % 3) * 6, -10 - (i / 3) * 6) * S * 0.6, 3.2 * S * sc, Color("5a2a8a"))
		"water":
			var sz := Vector2(10, 26) * S * sc
			var p := at + Vector2(-sz.x * 0.5, -sz.y - 4.0 * S)
			_draw.draw_rect(Rect2(p, sz), Color(0.55, 0.78, 0.95, 0.9))
			_draw.draw_rect(Rect2(p + Vector2(sz.x * 0.25, -4.0 * S), Vector2(sz.x * 0.5, 4.0 * S)), Color("2a5ab0"))
		"ammo", "shells", "rifle", "scrap", "part", "battery", "fiber", "bandage", "note", "bottle", "rock", "photo":
			var c: Color = {"ammo": Color("e8c060"), "shells": Color("c83a2a"), "rifle": Color("6a8a3a"), "scrap": Color("9aa0aa"),
				"part": Color("2a8a4a"), "battery": Color("2a2a2e"), "fiber": Color("8a6ab0"), "bandage": Color("f4f0e8"), "note": Color("f4f0dc"), "bottle": Color("3a7a4a"), "rock": Color("7a7468"), "photo": Color("e8e0d0")}[_held["kind"]]
			var sz := Vector2(18, 12) * S * sc
			_draw.draw_rect(Rect2(at + Vector2(-sz.x * 0.5, -sz.y - 4.0 * S), sz), c)
		"cooked":
			_draw.draw_rect(Rect2(at + Vector2(-9, -16) * S, Vector2(18, 10) * S * sc), Color("8a4a22"))
			_draw.draw_rect(Rect2(at + Vector2(-3, -20) * S, Vector2(4, 6) * S), Color("f0e8d8"))
		"wrap":   # white bandage looping between the hands
			var a := at + Vector2(10, -4) * S
			var b := a + Vector2(56, 2) * S
			var col := Color(0.97, 0.96, 0.92, sc)
			_draw.draw_line(a, b, col, 9.0 * S)
			for i in 4:
				var x := fposmod(Time.get_ticks_msec() * 0.06 + i * 14.0, 56.0)
				_draw.draw_line(a + Vector2(x, -4) * S, a + Vector2(x + 6, 4) * S, Color(0.8, 0.78, 0.74, sc), 1.5 * S)
		"stab":   # the knife comes in from the right and drives up under the hand
			var o: Vector2 = _held["o"]
			var tip: Vector2 = o + Vector2(260, 230).lerp(Vector2(168, 128), sc) * S
			_draw.draw_line(tip + Vector2(40, 60) * S, tip, Color("2a2a2e"), 10.0 * S)
			_draw.draw_line(tip, tip + Vector2(-14, -24) * S, Color("c0c4cc"), 6.0 * S)
			_draw.draw_rect(Rect2(tip + Vector2(30, 48) * S, Vector2(30, 24) * S), Color("7a4a2a"))
		"club":   # bat / crowbar / machete chops down onto the back of the head
			var o2: Vector2 = _held["o"]
			var a0: Vector2 = o2 + Vector2(250, 60).lerp(Vector2(170, 140), sc) * S
			var c: Color = {"bat": Color("b88a50"), "crowbar": Color("8a1e1a"), "machete": Color("9aa0aa")}.get(_held.get("id", ""), Color("8a8a8a"))
			_draw.draw_line(a0 + Vector2(60, 90) * S, a0, c, 14.0 * S)
			if sc > 0.95:
				_draw.draw_circle(a0, 18.0 * S, Color(0.6, 0.05, 0.05, 0.5))
		"stomp":   # boot comes down out of the bottom of the screen
			var o3: Vector2 = _held["o"]
			var foot: Vector2 = o3 + Vector2(160, 300).lerp(Vector2(160, 200), sc) * S
			_draw.draw_rect(Rect2(foot + Vector2(-26, -40) * S, Vector2(52, 60) * S), Color("2a3a5a"))
			_draw.draw_rect(Rect2(foot + Vector2(-30, 14) * S, Vector2(60, 18) * S), Color("3a2a1a"))
		"boot":   # leg comes up from the bottom of the screen and stomps forward
			var o: Vector2 = _held["o"]
			var foot: Vector2 = o + Vector2(172, 250).lerp(Vector2(166, 132), sc) * S
			var knee := o + Vector2(182, 260) * S
			_draw.draw_line(knee, foot, Color("2a3a5a"), 34.0 * S * (0.6 + 0.4 * sc))
			_draw.draw_rect(Rect2(foot + Vector2(-20, -12) * S, Vector2(40, 24) * S), Color("3a2a1a"))
			_draw.draw_rect(Rect2(foot + Vector2(-20, 8) * S, Vector2(40, 5) * S), Color("1a1410"))
