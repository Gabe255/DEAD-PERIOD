class_name SpriteRig
extends Rig
## A hand-drawn 2D character standing in the 3D world (2.5D).
## Always faces the camera and flips left / right with the way the character is facing.
## Same interface as Rig (pose_*, apply, flash, joints), so the gameplay code does not care.
## Characters with full sprite sets play real frames; the rest get procedural bob / lunge / squash.

const DIR := "res://assets/sprites/"

## strip: folder of horizontal strips (fw = frame width). files: numbered single frames.
## single: one still image. tres: a ready SpriteFrames resource. h = standing height in metres.
const CHARS := {
	"elijah": {"strip": "elijah2", "fw": 75, "h": 1.8, "anims": {
		"idle": 8, "guard_idle": 8, "walk": 10, "run": 14, "guard_run": 13, "jump": 12,
		"hurt": 16, "death": 12, "jab": 0, "cross": 0, "hook": 0, "uppercut": 0, "low_kick": 0,
		"air_kick": 0, "dash": 18, "block": 0, "pockets_out": 8}},
	"elijah_p": {"strip": "people/elijah", "fw": 100, "h": 1.8, "front": true, "anims": {"idle": 5, "walk": 9, "talk": 7, "guard_idle": 3, "guard_run": 9, "wave": 6}},   # his current look
	"jordan": {"strip": "people/jordan", "fw": 100, "h": 1.85, "front": true, "anims": {"idle": 5, "walk": 9, "talk": 7, "guard_idle": 3, "guard_run": 9, "wave": 6, "jab": 10, "cross": 10, "hook": 10, "aim": 4, "shoot": 12, "search": 6}},
	"mina": {"strip": "people/mina", "fw": 100, "h": 1.62, "front": true, "anims": {"idle": 5, "walk": 9, "talk": 7, "guard_idle": 3, "guard_run": 9, "wave": 6, "jab": 10, "cross": 10, "hook": 10, "aim": 4, "shoot": 12, "search": 6}},
	"anna": {"strip": "people/anna", "fw": 100, "h": 1.68, "front": true, "anims": {"idle": 5, "walk": 9, "talk": 7, "guard_idle": 3, "guard_run": 9, "wave": 6, "jab": 10, "cross": 10, "hook": 10, "aim": 4, "shoot": 12, "search": 6}},
	"ray": {"strip": "people/ray", "fw": 100, "h": 1.82, "front": true, "anims": {"idle": 5, "walk": 9, "talk": 7, "guard_idle": 3, "guard_run": 9, "wave": 6, "jab": 10, "cross": 10, "hook": 10, "aim": 4, "shoot": 12, "search": 6}},
	"student": {"strip": "people/student", "fw": 100, "h": 1.75, "front": true, "anims": {"idle": 5, "walk": 9, "talk": 7, "guard_idle": 3, "guard_run": 9, "wave": 6}},
	"rosa": {"strip": "people/rosa", "fw": 100, "h": 1.66, "front": true, "anims": {"idle": 5, "walk": 9, "talk": 7, "guard_idle": 3, "guard_run": 9, "wave": 6}},
	"dev": {"strip": "people/dev", "fw": 100, "h": 1.78, "front": true, "anims": {"idle": 5, "walk": 9, "talk": 7, "guard_idle": 3, "guard_run": 9, "wave": 6}},
	"okafor": {"strip": "people/okafor", "fw": 100, "h": 1.76, "front": true, "anims": {"idle": 5, "walk": 9, "talk": 7, "guard_idle": 3, "guard_run": 9, "wave": 6}},
	"tyler": {"strip": "people/tyler", "fw": 100, "h": 1.74, "front": true, "anims": {"idle": 5, "walk": 9, "talk": 7, "guard_idle": 3, "guard_run": 9, "wave": 6}},
	"girl": {"strip": "people/girl", "fw": 100, "h": 1.64, "front": true, "anims": {"idle": 5, "walk": 9, "talk": 7, "guard_idle": 3, "guard_run": 9, "wave": 6}},
	"civ": {"strip": "people/civ", "fw": 100, "h": 1.8, "front": true, "anims": {"idle": 5, "walk": 9, "talk": 7, "guard_idle": 3, "guard_run": 9, "wave": 6}},
	"mom": {"strip": "people/mom", "fw": 100, "h": 1.68, "front": true, "anims": {"idle": 5, "walk": 9, "talk": 7, "guard_idle": 3, "guard_run": 9, "wave": 6}},
	"lunch": {"strip": "people/lunch", "fw": 100, "h": 1.7, "front": true, "anims": {"idle": 5, "walk": 9, "talk": 7, "guard_idle": 3, "guard_run": 9, "wave": 6}},
	"marcus": {"strip": "people/marcus", "fw": 100, "h": 1.84, "front": true, "anims": {"idle": 5, "walk": 9, "talk": 7, "guard_idle": 3, "guard_run": 9, "wave": 6, "search": 6}},
	"keisha": {"strip": "people/keisha", "fw": 100, "h": 1.68, "front": true, "anims": {"idle": 5, "walk": 9, "talk": 7, "guard_idle": 3, "guard_run": 9, "wave": 6, "search": 6}},
	"lou": {"strip": "people/lou", "fw": 100, "h": 1.74, "front": true, "anims": {"idle": 5, "walk": 9, "talk": 7, "guard_idle": 3, "guard_run": 9, "wave": 6, "search": 6}},
	"ava": {"strip": "people/ava", "fw": 100, "h": 1.22, "front": true, "anims": {"idle": 5, "walk": 9, "talk": 7, "guard_idle": 3, "guard_run": 9, "wave": 6, "search": 6}},
	"ben": {"strip": "people/ben", "fw": 100, "h": 0.98, "front": true, "anims": {"idle": 5, "walk": 9, "talk": 7, "guard_idle": 3, "guard_run": 9, "wave": 6, "search": 6}},
	"kid2": {"strip": "people/kid2", "fw": 100, "h": 1.72, "front": true, "anims": {"idle": 5, "walk": 9, "talk": 7, "guard_idle": 3, "guard_run": 9, "wave": 6}},
	"husk": {"single": "enemies/husk.png", "h": 2.05},
	"brute": {"single": "enemies/brute.png", "h": 2.3},
	"mite": {"single": "enemies/skitter_mite.png", "h": 0.62},
	"spitter": {"single": "enemies/spitter.png", "h": 1.7},
	"bella": {"strip": "people/bella", "fw": 64, "h": 0.78, "anims": {"idle": 4, "walk": 10, "run": 14, "bark": 8, "bite": 12, "hurt": 8, "lie": 2, "sit": 2, "sleep": 1, "sniff": 6}},
	"z_walker": {"strip": "zombies/walker", "fw": 100, "h": 1.85, "anims": {"idle": 5, "walk": 7, "run": 11, "attack": 0, "hurt": 10, "death": 10, "death_hs": 10, "crawl": 7, "crawl_death": 8}},
	"z_runner": {"strip": "zombies/runner", "fw": 100, "h": 1.8, "anims": {"idle": 5, "walk": 7, "run": 11, "attack": 0, "hurt": 10, "death": 10, "death_hs": 10, "crawl": 7, "crawl_death": 8}},
	"z_tank": {"strip": "zombies/tank", "fw": 100, "h": 2.4, "anims": {"idle": 5, "walk": 7, "run": 11, "attack": 0, "hurt": 10, "death": 10, "death_hs": 10, "crawl": 7, "crawl_death": 8}},
	"z_screamer": {"strip": "zombies/screamer", "fw": 100, "h": 1.75, "anims": {"idle": 5, "walk": 7, "run": 11, "attack": 0, "hurt": 10, "death": 10, "death_hs": 10, "crawl": 7, "crawl_death": 8, "scream": 8}},
	"z_riot": {"strip": "zombies/riot", "fw": 100, "h": 1.9, "anims": {"idle": 5, "walk": 7, "run": 11, "attack": 0, "hurt": 10, "death": 10, "death_hs": 10, "crawl": 7, "crawl_death": 8}},
	"z_worker": {"strip": "zombies/worker", "fw": 100, "h": 1.88, "anims": {"idle": 5, "walk": 7, "run": 11, "attack": 0, "hurt": 10, "death": 10, "death_hs": 10, "crawl": 7, "crawl_death": 8}},
}

static var _cache := {}        # id -> [SpriteFrames, pixel_size, feet_y]

var id := "elijah"
var spr: AnimatedSprite3D
var cfg: Dictionary
var _anim := ""
var _driven := -1.0            # 0..1 = we pick the frame (attacks), -1 = it plays itself
var _speed := 1.0
var _right := true
var _t2 := 0.0
var _move := 0.0               # 0..1 how fast we are moving (for procedural bob)
var _lunge := 0.0              # procedural attack lunge for characters without attack frames
var _windup := 0.0
var _hurt_t := 0.0
var _base_y := 0.0
var _down := false
var _kick := 0.0               # gun recoil: jolts back and squashes for a moment


func recoil() -> void:
	_kick = 1.0


func build(s: Dictionary) -> void:
	style = DEFAULT.duplicate()
	style.merge(s, true)
	id = s.get("sprite", "elijah")
	var c: Array
	var gen_mat: ShaderMaterial = null
	if s.has("gen"):   # a generated person (NPCGen): one body sheet, painted by a palette shader
		var lk: Dictionary = s["gen"]
		var zed: bool = lk.get("zombie", false)
		id = "z_gen" if zed else "gen"
		cfg = {"front": true, "h": lk["h"], "anims": ZGEN_ROWS if zed else GEN_ROWS}
		var g0: Array = _load_gen(lk["sheet"], zed)
		var px: float = float(lk["h"]) / g0[1]
		c = [g0[0], px, g0[2] * px]
		gen_mat = NPCGen.material(lk, g0[3])
	else:
		cfg = CHARS[id]
		c = _load(id)
	spr = AnimatedSprite3D.new()
	spr.sprite_frames = c[0]
	spr.pixel_size = c[1]
	if gen_mat:
		spr.material_override = gen_mat
	spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.shaded = false
	spr.double_sided = true
	var g := get_node_or_null("/root/Game")
	var low: bool = g != null and g.get("low_spec") == true
	spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if low else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_base_y = c[2]
	spr.position.y = _base_y
	add_child(spr)
	# invisible joints so old code that hangs things off the body still works
	hips = Node3D.new(); add_child(hips)
	for j in ["chest", "head", "arm_l", "arm_r", "fore_l", "fore_r", "leg_l", "leg_r", "shin_l", "shin_r"]:
		var p := Node3D.new(); p.name = j; p.visible = false
		hips.add_child(p)
		joints[j] = p
	_play("idle")


const GEN_ROWS := {"idle": 5, "walk": 9, "talk": 7, "wave": 6}
const GEN_FRAMES := {"idle": 4, "walk": 8, "talk": 4, "wave": 4}
const ZGEN_ROWS := {"idle": 5, "walk": 7, "run": 11, "attack": 12, "hurt": 10, "death": 10, "death_hs": 10, "crawl": 7, "crawl_death": 8}
const ZGEN_FRAMES := {"idle": 4, "walk": 8, "run": 8, "attack": 5, "hurt": 2, "death": 7, "death_hs": 7, "crawl": 6, "crawl_death": 5}


## [SpriteFrames, drawn height in px, feet offset in px from the frame centre, sheet texture]
static func _load_gen(sheet: String, zed := false) -> Array:
	var key := ("zgen:" if zed else "gen:") + sheet
	if _cache.has(key):
		return _cache[key]
	var tex: Texture2D = load(DIR + ("zgen/" if zed else "gen/") + sheet + ".png")
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	var row := 0
	var rows: Dictionary = ZGEN_ROWS if zed else GEN_ROWS
	var frames: Dictionary = ZGEN_FRAMES if zed else GEN_FRAMES
	for a in rows:
		sf.add_animation(a)
		sf.set_animation_speed(a, rows[a])
		sf.set_animation_loop(a, a in ["idle", "walk", "run", "talk", "wave", "crawl"])
		for i in frames[a]:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * 100, row * 100, 100, 100)
			sf.add_frame(a, at)
		row += 1
	var hb: Array = GenSizes.H.get(key, [93, 97])
	_cache[key] = [sf, float(hb[0]), float(hb[1]) - 50.0, tex]
	return _cache[key]


static func _load(cid: String) -> Array:
	if _cache.has(cid):
		return _cache[cid]
	var c: Dictionary = CHARS[cid]
	var sf: SpriteFrames
	if c.has("tres"):
		sf = load(DIR + c["tres"])
	else:
		sf = SpriteFrames.new()
		sf.remove_animation("default")
		if c.has("single"):
			sf.add_animation("idle")
			sf.add_frame("idle", load(DIR + c["single"]))
		else:
			for a in c["anims"]:
				sf.add_animation(a)
				var fps: float = c["anims"][a]
				sf.set_animation_speed(a, fps if fps > 0.0 else 12.0)
				sf.set_animation_loop(a, a in ["idle", "guard_idle", "walk", "run", "guard_run", "talk", "wave", "lie", "sit", "sleep", "sniff"])
				if c.has("files"):
					for i in int(c["n"]):
						var path: String = DIR + (c["files"] % [a, i])
						if ResourceLoader.exists(path):
							sf.add_frame(a, load(path))
				else:
					var tex: Texture2D = load(DIR + c["strip"] + "/" + a + ".png")
					var fw: int = c["fw"]
					for i in int(tex.get_width() / fw):
						var at := AtlasTexture.new()
						at.atlas = tex
						at.region = Rect2(i * fw, 0, fw, tex.get_height())
						sf.add_frame(a, at)
	# size from the drawn pixels of the first idle frame: feet on the ground, height in metres
	var first: Texture2D = sf.get_frame_texture("idle", 0)
	var img: Image = first.get_image()
	var used := Rect2i(0, 0, first.get_width(), first.get_height())
	if img:
		if img.is_compressed():
			img.decompress()
		used = img.get_used_rect()
	var px: float = float(c["h"]) / maxf(used.size.y, 1.0)
	var feet_y := (used.end.y - first.get_height() * 0.5) * px
	_cache[cid] = [sf, px, feet_y]
	return _cache[cid]


func has_anim(a: String) -> bool:
	return spr.sprite_frames.has_animation(a)


func _play(a: String, speed := 1.0) -> void:
	_driven = -1.0
	_speed = speed
	if not has_anim(a):
		a = "idle"
	if a != _anim:
		_anim = a
		spr.play(a)
		spr.speed_scale = speed
	else:
		spr.speed_scale = lerpf(spr.speed_scale, speed, 0.15)   # ease into a new pace


func _drive(a: String, p: float) -> bool:
	if not has_anim(a):
		return false
	if a != _anim:
		_anim = a
		spr.animation = a
		spr.pause()
	_driven = clampf(p, 0.0, 0.999)
	return true


# ---- the Rig interface --------------------------------------------------------------------
func pose_locomotion(t: float, s: float, guard: bool, pockets: bool) -> void:
	_move = s
	_lunge = 0.0
	_windup = 0.0
	# hysteresis: a speed right on the edge doesn't flicker between idle / walk / run
	var cur := _anim
	var idle_cut := 0.12 if cur in ["walk", "run", "guard_run"] else 0.06
	var run_cut := 0.55 if cur in ["run", "guard_run"] else 0.7
	if s < idle_cut:
		_play("guard_idle" if guard and has_anim("guard_idle") else "idle")
	elif s < run_cut and not guard:
		_play("walk", lerpf(0.8, 1.25, s))
	else:
		if guard and has_anim("guard_run"):
			_play("guard_run", lerpf(0.8, 1.2, s))
		else:
			_play("run" if has_anim("run") else "walk", lerpf(0.9, 1.4, s))


func pose_air(up: bool) -> void:
	_move = 0.0
	if not _drive("jump", 0.3 if up else 0.62):
		_play("idle")


func pose_attack(kind: String, p: float) -> void:
	_move = 0.0
	if _drive(kind, p):
		_lunge = 0.0
		_windup = 0.0
		return
	# no frames for this move: wind up (stretch), then snap forward (squash + lunge)
	_play("idle")
	_windup = clampf(1.0 - absf(p - 0.25) / 0.25, 0.0, 1.0) if p < 0.4 else 0.0
	_lunge = sin(clampf((p - 0.3) / 0.45, 0.0, 1.0) * PI)


func pose_block() -> void:
	_move = 0.0
	if not _drive("block", 0.55):
		_play("idle")


func pose_dodge() -> void:
	_move = 1.0
	if has_anim("dash"):
		_play("dash")
	else:
		_play("run" if has_anim("run") else "idle", 1.6)


func pose_hurt() -> void:
	_hurt_t = 0.25
	_play("hurt")


func pose_plunge() -> void:
	if not _drive("air_kick", 0.55):
		_play("idle")


func pose_dead() -> void:
	_play("death")


func apply(_delta: float, _speed_k := 18.0) -> void:
	pass   # the sprite updates itself every frame in _process


var dance := 0.0   # 0..1: how hard this character is dancing right now


var base_tint := Color(1, 1, 1)   # bloaters are sickly green, spitters yellow-ish


func flash(c: Color, amount: float) -> void:
	if spr == null:
		return
	var a := clampf(amount, 0.0, 1.0)
	spr.modulate = base_tint.lerp(Color(c.r * 1.6, c.g * 1.6, c.b * 1.6), a)


func _process(delta: float) -> void:
	if spr == null:
		return
	_t2 += delta
	_hurt_t = maxf(_hurt_t - delta, 0.0)
	if _driven >= 0.0:
		var n := spr.sprite_frames.get_frame_count(_anim)
		spr.frame = mini(int(_driven * n), n - 1)
	# owner without a pose call (static enemies): read speed from the body
	var body := get_parent() as CharacterBody3D
	var spd := 0.0
	if body:
		spd = Vector2(body.velocity.x, body.velocity.z).length()
	var single: bool = cfg.has("single")
	var mv := maxf(_move, clampf(spd / 5.0, 0.0, 1.0)) if single or not has_anim("walk") else 0.0
	# face left / right relative to the camera
	var cam := get_viewport().get_camera_3d()
	if cam:
		var fwd := -global_basis.z
		var d := fwd.dot(cam.global_basis.x)
		if d > 0.15:
			_right = true
		elif d < -0.15:
			_right = false
		spr.flip_h = not _right
		if (id.begins_with("z_") or cfg.get("front", false)) and not _anim in ["jab", "cross", "hook", "aim", "shoot", "search"]:
			spr.flip_h = false    # zombies and the survivors are drawn facing you (except moves that point a way)
		elif single and id in ["husk", "brute", "mite", "spitter"]:
			spr.flip_h = _right   # enemy art is drawn facing left
	# lying down (crew knocked out)
	var down := absf(rotation.x) > 0.6
	if down != _down:
		_down = down
		spr.billboard = BaseMaterial3D.BILLBOARD_DISABLED if down else BaseMaterial3D.BILLBOARD_FIXED_Y
		if spr.material_override is ShaderMaterial:
			(spr.material_override as ShaderMaterial).set_shader_parameter("bill", not down)
	# procedural life: bob when walking, breathe, stretch on wind-up, squash + lunge on strikes
	var bob := absf(sin(_t2 * 11.0)) * 0.07 * mv
	var breathe := sin(_t2 * 2.2) * 0.012
	var sy := 1.0 + breathe + _windup * 0.12 - _lunge * 0.08 + (absf(sin(_t2 * 11.0)) * 0.05 * mv)
	var sx := 1.0 - _windup * 0.06 + _lunge * 0.12
	if _hurt_t > 0.0 and not has_anim("hurt"):
		sx += sin(_t2 * 70.0) * 0.05
	_kick = move_toward(_kick, 0.0, delta * 7.0)
	sx += _kick * 0.08
	sy -= _kick * 0.05
	var side := 0.0
	if dance > 0.0:   # Jordan's dumb dance: bounce on the beat, shimmy side to side, flip every two beats
		var beat := _t2 * 4.2
		bob += absf(sin(beat * PI * 0.5)) * 0.16 * dance
		side = sin(beat * PI * 0.25) * 0.12 * dance
		sy *= 1.0 - absf(cos(beat * PI * 0.5)) * 0.08 * dance
		sx *= 1.0 + absf(cos(beat * PI * 0.5)) * 0.06 * dance
		spr.flip_h = int(beat * 0.5) % 2 == 0
	spr.scale = Vector3(sx, sy, 1.0)
	spr.position = Vector3(side, _base_y * sy + bob, -_lunge * 0.45 + _kick * 0.22)
