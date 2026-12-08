extends Node3D
## The morning before it all goes wrong. Half playable, half cutscene:
##  1. HOME (play): Mom's leaving for an early shift at dispatch. Grab your backpack, feed Bella, catch the bus.
##  2. BUS (cutscene): riding in with Jordan. Ambulances, someone coughing in the back.
##  3. HALL (play): find Mina at her locker and Anna on the bench, then head to lunch.
##  4. LUNCH (cutscene): half the tables are empty, a kid collapses. The bell rings for 5th period.
## Then the classroom scene in Intro.tscn takes over. Hold anywhere during a cutscene to skip it.

const HOME := Vector3(0, 0, 0)
const BUS := Vector3(100, 0, 0)
const HALL := Vector3(200, 0, 0)
const CAF := Vector3(300, 0, 0)

var player: Player
var hud: Node
var cam: Camera3D
var bella: Node3D
var _ui: CanvasLayer
var _sub: SubtitleBox
var _goal: Label
var _caption: Label
var _fade: ColorRect
var _skip_lbl: Label
var _stage := ""
var _t := 0.0
var _beats: Array = []
var _beat := 0
var _q: Array = []          # queued lines while you play: [who, text, seconds]
var _q_t := 0.0
var _yaw := 0.0
var _yaw_goal := 0.0
var _holding := {}
var _skip_hold := 0.0
var _done := {}
var _scenery: Node3D
var _ambulance: Node3D
var _collapse_kid: Node3D
var _teacher: Node3D
var _tv_said := false
var _music: AudioStreamPlayer
var _bars: Array = []
var _bars_k := 0.0
var _chat_t := 6.0
var _cough_t := 3.0
var _chat_i := 0
const HALL_CHAT := [
	["Kid", "Bro, Mr. Briggs coughed so hard he threw up in the trash can. In FRONT of us."],
	["Girl", "Did you see OCTAVE dropped a new song at midnight? I've played it like forty times."],
	["Kid", "My mom said the highway's backed up all the way to Port Ashford. Everybody's leaving."],
	["Girl", "Why is the nurse's door locked? I just need an ice pack..."],
	["Kid", "Yo, there's a video of somebody BITING a cop at the gas station. It's on everybody's feed."],
	["Girl", "That's AI. That's so obviously AI. ...Right?"],
	["Kid", "Wi-fi's been down since second period. I'm actually losing it."],
	["Girl", "Group chat says they're cancelling school tomorrow. No cap."],
	["Teacher", "Keep moving, people. And cover your mouths when you cough, please!"],
]
var _door: Usable
var _mom: SpriteRig
var _caf_door: Usable
var _school_bus: Node3D
var _bus_world: Node3D
var _bus_doors: Array = []
var _bus_flash: Array = []


func _ready() -> void:
	Game.loading.call_deferred(false)
	get_tree().process_frame.connect(func(): Perf.cull(self), CONNECT_ONE_SHOT)   # once everything is built
	Game.calm = true
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("a8cce8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d8d0c0")
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.6, 0)
	sun.light_energy = 0.8
	add_child(sun)
	_home()
	_bus()
	_hall()
	_cafeteria()
	for d in _decos.values():
		MeshBake.bake(d, Tex.vc_mat())
	_decos.clear()
	player = Player.new()
	player.unarmed = true
	add_child(player)
	player.global_position = HOME + Vector3(-4.2, 0.2, -0.8)
	player.spawn_point = player.global_position
	player.yaw = -PI * 0.5
	bella = Bella3D.new()
	add_child(bella)
	bella.global_position = HOME + Vector3(-4.4, 0.8, -2.8)
	cam = Camera3D.new()
	cam.fov = 70.0
	add_child(cam)
	add_child(load("res://scripts/PauseMenu.gd").new())
	add_child(load("res://scripts/TouchControls.gd").new())
	hud = load("res://scripts/HUD.gd").new()
	hud.player = player
	add_child(hud)
	_build_ui()
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	_play_music("prologue_morning", -9.0)
	_go_home()
	if Engine.has_meta("dbg_auto"):
		_auto_tour()


# ---- building blocks ----------------------------------------------------------------------
## Plain, non-solid, non-glowing pieces go into a per-parent "deco" node that gets merged into one mesh
## once the sets are built (hundreds of little props, a handful of draw calls). keep = it stays its own
## mesh (it moves, hides or has its own texture later).
var _decos := {}
func _box(parent: Node3D, size: Vector3, pos: Vector3, c: Color, solid := true, glow := 0.0, keep := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Tex.box(size)
	mi.position = pos
	if glow > 0.0:
		var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.9
		m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = glow
		mi.material_override = m
	else:
		mi.material_override = Tex.mat(c, "", 1.0, 0.9)
	if not solid and glow <= 0.0 and not keep and c.a >= 1.0:
		var k := parent.get_instance_id()
		if not _decos.has(k):
			var d := Node3D.new(); d.name = "Deco"; parent.add_child(d); _decos[k] = d
		_decos[k].add_child(mi)
		return mi
	parent.add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new(); sh.size = size
		cs.shape = sh
		body.add_child(cs)
		mi.add_child(body)
	return mi


func _label(parent: Node3D, text: String, pos: Vector3, size := 32, c := Color("202020"), rot := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.005
	l.modulate = c
	l.outline_size = 0
	l.position = pos
	l.rotation.y = rot
	parent.add_child(l)
	return l


func _person(parent: Node3D, sprite: String, pos: Vector3, anim := "idle") -> SpriteRig:
	var r := SpriteRig.new()
	parent.add_child(r)
	r.build({"sprite": sprite})
	r.position = pos
	r._play(anim)
	return r


func _usable(parent: Node3D, pos: Vector3, text: String, cb: Callable) -> Usable:
	var u := Usable.new()
	u.text = text
	u.on_use = cb
	u.position = pos
	parent.add_child(u)
	return u


func _light(parent: Node3D, pos: Vector3, c := Color("fff0d8"), energy := 1.2, rng := 9.0) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = c
	l.light_energy = energy
	l.omni_range = rng
	parent.add_child(l)


## Four walls, floor, ceiling. `gaps` = door openings on the walls: [side, offset, width] with side in "n s e w".
func _room(parent: Node3D, size: Vector3, center: Vector3, wall: Color, floor_c: Color, gaps: Array = []) -> void:
	var hx := size.x * 0.5; var hz := size.z * 0.5; var h := size.y
	_box(parent, Vector3(size.x, 0.2, size.z), center + Vector3(0, -0.1, 0), floor_c)
	_box(parent, Vector3(size.x, 0.1, size.z), center + Vector3(0, h, 0), Color("ecebe4"))
	for side in ["n", "s", "e", "w"]:
		var along: float = size.x if side in ["n", "s"] else size.z
		var g: Array = []
		for gp in gaps:
			if gp[0] == side:
				g = gp
		var segs: Array = [[-along * 0.5, along * 0.5]]
		if not g.is_empty():
			segs = [[-along * 0.5, g[1] - g[2] * 0.5], [g[1] + g[2] * 0.5, along * 0.5]]
			var top: bool = side in ["n", "s"]
			var mid := float(g[1])
			var lintel: Vector3 = Vector3(g[2], h - 2.3, 0.15) if top else Vector3(0.15, h - 2.3, g[2])
			var lp: Vector3 = Vector3(mid, 2.3 + (h - 2.3) * 0.5, -hz if side == "n" else hz) if top \
				else Vector3(-hx if side == "w" else hx, 2.3 + (h - 2.3) * 0.5, mid)
			_box(parent, lintel, center + lp, wall)
		for s in segs:
			var ln: float = s[1] - s[0]
			if ln <= 0.01:
				continue
			var m: float = (s[0] + s[1]) * 0.5
			if side in ["n", "s"]:
				_box(parent, Vector3(ln, h, 0.15), center + Vector3(m, h * 0.5, -hz if side == "n" else hz), wall)
			else:
				_box(parent, Vector3(0.15, h, ln), center + Vector3(-hx if side == "w" else hx, h * 0.5, m), wall)


# ---- 1. home ------------------------------------------------------------------------------
func _home() -> void:
	var r := Node3D.new(); r.position = HOME; add_child(r)
	_room(r, Vector3(12, 3, 9), Vector3.ZERO, Color("d8c8a8"), Color("8a6a4a"), [["s", 3.0, 1.3]])
	HomeSet.build(r, false)
	var pack := _backpack(r, Vector3(-1.95, 0.8, -3.95), Color("2a6a4a"), 0.25, true)
	var pu: Array = []
	pu.append(_usable(r, Vector3(-2.0, 0.9, -3.6), "E  Grab your backpack", func():
		pu[0].enabled = false
		pack.visible = false
		_check("pack", "Got your backpack.")))
	_tv(r, Vector3(1.8, 1.35, -4.14), Vector2(1.66, 0.86))
	var food := _box(r, Vector3(0.3, 0.05, 0.3), Vector3(3.6, 0.12, -2.6), Color("7a5030"), false, 0.0, true)
	food.visible = false
	var fu: Array = []
	fu.append(_usable(r, Vector3(3.6, 0.5, -2.6), "E  Feed Bella", func():
		fu[0].enabled = false
		food.visible = true
		Sfx.ui("eat", -6.0)
		if is_instance_valid(bella):
			bella.eat_at = HOME + Vector3(3.6, 0, -2.15)
			bella.eat_t = 7.0
			if bella.global_position.x < HOME.x - 1.5:   # she's in the bedroom: out the door first
				bella.eat_via = HOME + Vector3(-1.2, 0, 0)
			var shrink := food.create_tween()
			shrink.tween_interval(2.5)
			shrink.tween_property(food, "scale", Vector3(0.15, 0.4, 0.15), 6.0)
		_check("feed", "Bella's eating.")))
	# Mom at the counter, keys in hand, about to leave for her shift
	_mom = _person(r, "mom", Vector3(3.3, 0, -3.2), "talk")
	_light(r, Vector3(0, 2.7, 0), Color("fff0d8"), 1.3, 10.0)
	_light(r, Vector3(-4, 2.7, -2), Color("ffe8c8"), 0.8, 6.0)
	_door = _usable(r, Vector3(3.0, 1.0, 4.1), "E  Catch the bus", func(): _bus_stop())
	_school_bus = _make_school_bus(r)
	_school_bus.position = Vector3(60, 0, 14.9)
	_school_bus.visible = false
	_door.enabled = false
	# ---- the front yard and street out the door
	var lawn := _box(r, Vector3(40, 0.1, 29.4), Vector3(0, -0.07, 19.3), Color("5a8a4a"), true)          # lawn
	var lm := StandardMaterial3D.new(); lm.albedo_color = Color("6a9a52"); Tex.apply(lm, "grass", 1.0)
	lawn.material_override = lm
	_box(r, Vector3(40, 0.12, 4.5), Vector3(0, -0.02, 16), Color("3e3e44"), false)                    # street
	for i in 8:
		_box(r, Vector3(1.6, 0.13, 0.15), Vector3(-17 + i * 5, -0.01, 16), Color("e8d040"), false)    # center line
	_box(r, Vector3(40, 0.14, 1.6), Vector3(0, 0.0, 13), Color("a8a49a"), false)                      # sidewalk
	_box(r, Vector3(1.4, 0.08, 7.0), Vector3(3.0, 0.0, 9.0), Color("9a988e"), false)                     # front path
	_box(r, Vector3(3.2, 0.1, 5), Vector3(-3.5, 0.0, 9.5), Color("6a6a6e"), false)                    # driveway
	_box(r, Vector3(2.4, 0.15, 1.2), Vector3(3.0, 0.07, 4.9), Color("8a8a84"), false)                  # porch step
	for i in 16:   # white picket fence along the sidewalk, gap for the path and the driveway
		var fx := -15.0 + i * 2.0
		if absf(fx - 3.0) < 1.2 or absf(fx + 3.5) < 2.0:
			continue
		_box(r, Vector3(2.0, 0.08, 0.06), Vector3(fx, 0.75, 12.0), Color("f0f0ea"), false)
		_box(r, Vector3(2.0, 0.08, 0.06), Vector3(fx, 0.4, 12.0), Color("f0f0ea"), false)
		for k in 4:
			_box(r, Vector3(0.1, 1.0, 0.05), Vector3(fx - 0.75 + k * 0.5, 0.5, 12.0), Color("f8f8f2"), false)
	var mb := Node3D.new(); mb.position = Vector3(1.4, 0, 12.4); r.add_child(mb)        # mailbox
	_box(mb, Vector3(0.08, 1.1, 0.08), Vector3(0, 0.55, 0), Color("4a3a2a"), false)
	_box(mb, Vector3(0.3, 0.3, 0.5), Vector3(0, 1.2, 0), Color("2a4a8a"), false)
	_box(mb, Vector3(0.04, 0.2, 0.06), Vector3(0.17, 1.35, 0.1), Color("d82020"), false)
	# Mom's car's gone (she left for work); a neighbor's car on the street
	var car := Node3D.new(); car.position = Vector3(-9.0, 0, 15.0); r.add_child(car)
	_box(car, Vector3(4.2, 0.8, 2.0), Vector3(0, 0.65, 0), Color("7a2a2a"), false)
	_box(car, Vector3(2.2, 0.65, 1.8), Vector3(0.2, 1.35, 0), Color("5a1e1e"), false)
	_box(car, Vector3(2.0, 0.45, 1.82), Vector3(0.2, 1.38, 0), Color("10141c"), false)
	CarParts.wheels(car, 1.35, 0.95, 0.36, 999.0, false)
	_box(r, Vector3(0.15, 4.5, 0.15), Vector3(9.0, 2.25, 13.6), Color("5a5a60"), false)               # streetlight
	_box(r, Vector3(1.2, 0.12, 0.3), Vector3(8.5, 4.5, 13.6), Color("5a5a60"), false)
	# trees: trunk, a few branches, layered leafy canopy in a couple of greens
	for tp in [Vector3(-8, 0, 7), Vector3(9, 0, 8), Vector3(-14, 0, 10), Vector3(14, 0, 6), Vector3(-6, 0, 21), Vector3(6, 0, 22), Vector3(17, 0, 21)]:
		_tree(r, tp, randf_range(4.5, 6.5))
	for bp in [Vector3(-1.2, 0, 5.2), Vector3(5.6, 0, 5.2), Vector3(7.2, 0, 5.3), Vector3(-1.0, 0, 11.4)]:
		_blob(r, bp + Vector3(0, 0.4, 0), Vector3(1.2, 0.8, 0.9), Color("3a6a2e"))
	# the neighbors' houses across the street
	for hx in [-12.0, 0.0, 12.0]:
		var hc: Color = [Color("c8b89a"), Color("9ab0c0"), Color("d0a08a")][int(hx / 12.0 + 1)]
		_box(r, Vector3(8, 3.4, 6), Vector3(hx, 1.7, 23), hc, false)
		var roof := MeshInstance3D.new(); var pm := PrismMesh.new(); pm.size = Vector3(8.6, 1.8, 6.4)
		roof.mesh = pm; roof.position = Vector3(hx, 4.3, 23)
		var rm := StandardMaterial3D.new(); rm.albedo_color = Color("5a3a32"); roof.material_override = rm
		r.add_child(roof)
		_box(r, Vector3(1.1, 2.1, 0.05), Vector3(hx, 1.05, 19.98), Color("6a4a30"), false)
		for wx in [-2.6, 2.6]:
			_box(r, Vector3(1.3, 1.0, 0.05), Vector3(hx + wx, 1.9, 19.98), Color("cfe6ff"), false, 0.3)


## A leafy tree: bark trunk that narrows, a few branches, and a full crown of a dozen leaf clusters
## in different greens (darker inside, lighter where the sun hits the top).
func _tree(parent: Node3D, at: Vector3, h: float) -> void:
	var bark := StandardMaterial3D.new(); bark.albedo_color = Color("6a4a34")
	Tex.apply(bark, "bark", 1.5)
	var t1 := _box(parent, Vector3(0.45, h * 0.4, 0.45), at + Vector3(0, h * 0.2, 0), Color.WHITE, true)
	t1.material_override = bark
	var t2 := _box(parent, Vector3(0.32, h * 0.32, 0.32), at + Vector3(0.05, h * 0.52, 0), Color.WHITE, false, 0.0, true)
	t2.material_override = bark; t2.rotation.z = -0.08
	for k in 3:   # branches reaching into the crown
		var ang := k * TAU / 3.0 + randf()
		var br := _box(parent, Vector3(0.13, h * 0.28, 0.13), at + Vector3(cos(ang) * 0.4, h * 0.6, sin(ang) * 0.4), Color.WHITE, false, 0.0, true)
		br.material_override = bark
		br.rotation = Vector3(sin(ang) * 0.7, 0, -cos(ang) * 0.7)
	for k in 4:   # roots
		var ra := k * TAU / 4.0 + 0.4
		var rt := _box(parent, Vector3(0.5, 0.14, 0.16), at + Vector3(cos(ra) * 0.35, 0.05, sin(ra) * 0.35), Color.WHITE, false, 0.0, true)
		rt.material_override = bark; rt.rotation.y = -ra
	var cy := h * 0.74
	var R := h * 0.3
	_blob(parent, at + Vector3(0, cy, 0), Vector3(1.6, 1.3, 1.6) * R, Color("2a4a22"))   # dark core
	var greens := [Color("3a6a2e"), Color("4a7a34"), Color("2e5a26"), Color("5a8a3a"), Color("447234")]
	for k in 13:
		var th := randf() * TAU
		var ph := randf_range(-0.35, 1.2)          # mostly upper half
		var off := Vector3(cos(th) * cos(ph), sin(ph) * 0.8, sin(th) * cos(ph)) * R * 0.85
		var sz := randf_range(0.55, 0.85) * R
		var c: Color = greens[randi() % greens.size()]
		if off.y > R * 0.4:
			c = c.lightened(0.12)                   # sunlit top
		_blob(parent, at + Vector3(0, cy, 0) + off, Vector3(sz, sz * 0.85, sz), c)


func _blob(parent: Node3D, at: Vector3, sz: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.5; sm.height = 1.0; sm.radial_segments = 10; sm.rings = 6
	mi.mesh = sm
	mi.scale = sz
	mi.position = at
	mi.rotation.y = randf() * TAU
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 1.0
	Tex.apply(m, "needles", 2.0)
	mi.material_override = m
	parent.add_child(mi)


func _go_home() -> void:
	_stage = "home"
	cam.current = false
	player.cam.current = true
	_goal_text()
	_line("Mom", "Elijah! You're up? FINALLY. Bus is in ten minutes!", 3.2)
	_line("Elijah", "...I'm up. I'm up.", 2.2)
	_line("Mom", "They called me in early - the phones at dispatch haven't stopped since midnight. Everybody's sick.", 4.6)
	_line("Mom", "Feed Bella. Don't miss the bus. Love you!", 3.0)
	_line("", "", 0.5)
	_fade_in()
	# Mom heads out the front door once she's said her piece
	await get_tree().create_timer(12.0).timeout
	if _stage != "home" or not is_instance_valid(_mom):
		return
	_mom._play("walk")
	var tw := _mom.create_tween()
	tw.tween_property(_mom, "position", Vector3(3.0, 0, 0.8), 1.8)
	tw.tween_property(_mom, "position", Vector3(3.0, 0, 4.3), 1.6)
	await tw.finished
	Sfx.ui("door_open", -6.0)
	_mom.visible = false


func _check(what: String, toast: String) -> void:
	if _done.has(what):
		return
	_done[what] = true
	Game.toast.emit(toast)
	Sfx.ui("pickup", -8.0)
	if what == "feed":
		_line("Elijah", "Eat up, Bella. I'll be back by four. Leave the mailman alone.", 3.4)
	_goal_text()
	if _done.has("pack") and _done.has("feed"):
		_door.enabled = true
	if _done.has("mina") and _done.has("anna"):
		_caf_door.enabled = true
		_line("Mina", "Lunch. Come on, before Jordan eats everybody's fries.", 3.0)


func _goal_text() -> void:
	var g := ""
	match _stage:
		"home":
			g = "Get ready for school:\n%s Grab your backpack (desk)\n%s Feed Bella (kitchen)" % [
				"[x]" if _done.has("pack") else "[ ]", "[x]" if _done.has("feed") else "[ ]"]
			if _done.has("pack") and _done.has("feed"):
				g = "Catch the bus (front door)"
		"hall":
			g = "Find your friends:\n%s Mina (by the lockers)\n%s Anna (on the bench)" % [
				"[x]" if _done.has("mina") else "[ ]", "[x]" if _done.has("anna") else "[ ]"]
			if _done.has("mina") and _done.has("anna"):
				g = "Go to lunch (cafeteria doors at the end of the hall)"
	_goal.text = g


# ---- 2. the bus ---------------------------------------------------------------------------
func _bus() -> void:
	var r := Node3D.new(); r.position = BUS; add_child(r)
	var y := Color("e8b020")
	_box(r, Vector3(11, 0.2, 2.6), Vector3(0, 0.3, 0), Color("4a4a50"), false)        # floor
	_box(r, Vector3(11, 0.15, 2.6), Vector3(0, 2.4, 0), Color("e8e4d8"), false)       # roof
	for z in [-1.3, 1.3]:
		_box(r, Vector3(11, 0.6, 0.1), Vector3(0, 0.7, z), y, false)                  # side below the windows
		_box(r, Vector3(11, 0.5, 0.1), Vector3(0, 2.2, z), y, false)                  # above
		for i in 8:
			_box(r, Vector3(0.18, 1.0, 0.12), Vector3(-5.2 + i * 1.5, 1.5, z), y, false)   # window posts
	for i in 6:
		for z in [-0.75, 0.75]:
			_box(r, Vector3(0.5, 0.5, 1.0), Vector3(-4.0 + i * 1.5, 0.65, z), Color("2a4a7a"), false)
			_box(r, Vector3(0.15, 0.7, 1.0), Vector3(-4.25 + i * 1.5, 1.1, z), Color("2a4a7a"), false)
	# the little things: ribbed rubber floor, ceiling lights, grab rails, seat-back handles, the driver's mirror
	for i in 22:
		_box(r, Vector3(0.04, 0.012, 0.7), Vector3(-5.2 + i * 0.5, 0.41, 0), Color("38383c"), false)
	_box(r, Vector3(10.6, 0.06, 0.4), Vector3(0, 2.3, 0), Color("d0ccc0"), false)
	for i in 5:
		_box(r, Vector3(0.9, 0.03, 0.22), Vector3(-4.0 + i * 2.0, 2.27, 0), Color("fff6e0"), false, 1.2)
	for z in [-1.15, 1.15]:
		_box(r, Vector3(10.6, 0.04, 0.04), Vector3(0, 2.02, z * 0.93), Color("b8b8c0"), false)   # window ledge rail
		for i in 7:
			_box(r, Vector3(1.3, 0.04, 0.06), Vector3(-4.5 + i * 1.5, 1.0, z), Color("c8a018"), false)   # sill
	for i in 6:
		for z in [-0.75, 0.75]:
			_box(r, Vector3(0.05, 0.05, 0.8), Vector3(-4.32 + i * 1.5, 1.47, z), Color("c0c0c8"), false)   # grab bar on the seat back
			_box(r, Vector3(0.02, 0.14, 0.9), Vector3(-4.17 + i * 1.5, 1.1, z), Color("24406a"), false)    # seam
	_box(r, Vector3(0.05, 0.2, 0.6), Vector3(5.3, 2.05, 0), Color("1a1a1a"), false)    # driver's mirror
	_box(r, Vector3(0.03, 0.16, 0.56), Vector3(5.27, 2.05, 0), Color("a0b8c8"), false)
	_box(r, Vector3(0.02, 0.22, 1.2), Vector3(-5.45, 2.1, 0), Color("c82020"), false)  # back door sign
	_label(r, "EMERGENCY EXIT", Vector3(-5.42, 2.1, 0), 24, Color.WHITE, PI * 0.5)
	_box(r, Vector3(0.3, 0.18, 0.02), Vector3(-3.3, 1.75, -1.2), Color("f0e8d0"), false)   # scribbled sticker on the window frame
	_backpack(r, Vector3(-1.0, 0.9, 0.95), Color("8a3a6a"), 0.3)                    # backpacks on the seats
	_backpack(r, Vector3(1.8, 0.9, -0.55), Color("c84a2a"), -0.2)                   # Jordan's, next to him
	_backpack(r, Vector3(-2.6, 0.9, 0.95), Color("3a6a8a"), 0.1)                     # Tyler's
	_backpack(r, Vector3(-4.1, 0.9, -0.55), Color("e8a0b8"), -0.4)                   # hers
	_backpack(r, Vector3(-0.3, 0.42, 0.35), Color("2a6a4a"), 0.5, true)             # Elijah's, at his feet
	_box(r, Vector3(0.08, 0.02, 0.05), Vector3(0.2, 0.42, 0.1), Color("e8e8e8"), false)     # gum wrapper on the floor
	_person(r, "jordan", Vector3(0.55, 0.35, -0.85), "talk")   # across the aisle
	_person(r, "tyler", Vector3(-3.0, 0.35, 0.7), "idle")
	_person(r, "girl", Vector3(-4.5, 0.35, -0.75), "idle")
	_person(r, "civ", Vector3(4.8, 0.35, 0.9), "idle")    # the driver up front
	# the town sliding past the windows
	# (only shown during the ride: it's 400 m long and would run right through the house set)
	_bus_world = Node3D.new(); _bus_world.position = BUS; _bus_world.visible = false; add_child(_bus_world)
	_scenery = Node3D.new(); _bus_world.add_child(_scenery)
	_box(_bus_world, Vector3(400, 0.1, 60), Vector3(0, -0.05, 0), Color("5a8a4a"), false)
	_box(_bus_world, Vector3(400, 0.12, 7), Vector3(0, 0.0, 0), Color("4a4a4e"), false)
	var cols := [Color("8aa0ae"), Color("b8ac90"), Color("8a9a7c"), Color("b4b0a8"), Color("a88a7c")]
	for i in 26:
		var x := -40.0 - i * 13.0
		for side in [-1, 1]:
			var hz: float = side * randf_range(11.0, 14.0)
			_box(_scenery, Vector3(7, 3.4, 6), Vector3(x + randf_range(-2, 2), 1.7, hz), cols[randi() % cols.size()], false)
			var tree := _box(_scenery, Vector3(1.6, 3.0, 1.6), Vector3(x + 5.5, 2.6, side * 6.2), Color("3a6a3a"), false)
			tree.rotation.y = randf()
	for i in 60:
		var px := -20.0 - i * 6.5
		for side in [-1, 1]:
			_box(_scenery, Vector3(6.4, 0.14, 1.8), Vector3(px, 0.02, side * 4.6), Color("a8a49a"), false)   # sidewalk
		if i % 4 == 0:
			_box(_scenery, Vector3(0.18, 6.0, 0.18), Vector3(px, 3.0, -6.0), Color("6a5038"), false)        # power pole
			_box(_scenery, Vector3(0.1, 0.1, 1.6), Vector3(px, 5.6, -6.0), Color("6a5038"), false)
		if i % 7 == 3:   # parked car
			var cc: Color = [Color("8a2a2a"), Color("2a4a7a"), Color("d0d0d0"), Color("3a3a3a")][i % 4]
			_box(_scenery, Vector3(4.0, 0.8, 1.8), Vector3(px, 0.6, 4.5 if i % 2 else -4.5), cc, false)
			_box(_scenery, Vector3(2.0, 0.6, 1.7), Vector3(px + 0.2, 1.3, 4.5 if i % 2 else -4.5), Color("1a1e26"), false)
	# a coughing man at a bus stop, a cop car, a few more people out of it
	var man := _person(_scenery, "civ", Vector3(-150, 0.0, -5.0), "idle")
	man.scale = Vector3.ONE
	_person(_scenery, "rosa", Vector3(-220, 0.0, 5.5), "walk")
	var cop := Node3D.new(); cop.position = Vector3(-260, 0, -2.0); _scenery.add_child(cop)
	_box(cop, Vector3(4.4, 1.0, 2.0), Vector3(0, 0.7, 0), Color("e8e8ec"), false)
	_box(cop, Vector3(2.0, 0.6, 1.8), Vector3(0, 1.45, 0), Color("1a1c24"), false)
	_box(cop, Vector3(0.3, 0.15, 0.6), Vector3(0, 1.82, -0.4), Color("ff2a2a"), false, 3.0)
	_box(cop, Vector3(0.3, 0.15, 0.6), Vector3(0, 1.82, 0.4), Color("2a5aff"), false, 3.0)
	CarParts.wheels(cop, 1.4, 0.95, 0.36, 999.0, false)
	_ambulance = Node3D.new(); _ambulance.position = BUS + Vector3(60, 0, -3.2); add_child(_ambulance)
	_box(_ambulance, Vector3(5.5, 2.4, 2.2), Vector3(0, 1.4, 0), Color("f0f0f0"), false)
	_box(_ambulance, Vector3(5.52, 0.35, 2.22), Vector3(0, 1.2, 0), Color("d82020"), false)
	CarParts.wheels(_ambulance, 1.8, 1.05, 0.42, 999.0, false)
	_box(_ambulance, Vector3(0.4, 0.2, 1.6), Vector3(-2.2, 2.7, 0), Color("ff3030"), false, 4.0)
	_ambulance.visible = false


const BUS_BEATS := [
	[0.5, "sub", "Jordan", "Bruh. You look like you slept in a dryer. Where your durag at?"],
	[3.6, "sub", "Elijah", "Bella had me up at five. Barking at the window. At nothing."],
	[7.6, "look", "", "-0.2"],
	[7.8, "sub", "Jordan", "Nothing? Or SOMETHING? Dogs know stuff, bro. My granny say dogs see spirits."],
	[11.6, "sub", "Elijah", "She bark at the vacuum, Jordan."],
	[14.0, "look", "", "-0.3"],
	[14.2, "ambulance", "", ""],
	[15.0, "sub", "Jordan", "That's like the fourth ambulance I seen this morning. That's crazy."],
	[18.4, "sub", "Elijah", "My mom got called in early. She said half the town called 911 last night."],
	[22.4, "look", "", "0.0"],
	[22.4, "cough", "", ""],
	[22.6, "caption", "", "(somebody in the back won't stop coughing)"],
	[23.9, "cough", "", ""],
	[25.0, "cough", "", ""],
	[25.4, "look", "", "2.4"],
	[25.6, "sub", "Jordan", "Ayo! Cover your mouth back there! ...Nasty."],
	[28.6, "look", "", "-0.2"],
	[28.8, "sub", "Jordan", "If I catch this flu I'm staying home a WHOLE week. Off rip."],
	[31.8, "sub", "Elijah", "You'd stay home a whole week anyway."],
	[34.2, "sub", "Jordan", "...Facts. Can't even lie."],
	[36.4, "sub", "Jordan", "Oh - Ava made you a card. It's a dog. Or a horse. She say it's Bella."],
	[40.4, "sub", "Elijah", "Tell her it's going on the fridge. Front and center."],
	[43.0, "sub", "Jordan", "Ben drew one too. It's just a circle. He say it's you. Honestly? Accurate."],
	[47.4, "end", "", ""],
]


## The big yellow school bus that pulls up out front. Built along x, nose toward -x, door on the -z side.
func _make_school_bus(parent: Node3D) -> Node3D:
	var b := Node3D.new(); parent.add_child(b)
	var y := Color("e8a818"); var blk := Color("1a1a1c"); var gl := Color("27313c")
	_box(b, Vector3(8.6, 2.0, 2.5), Vector3(0.9, 1.55, 0), y, false)                 # body
	_box(b, Vector3(1.6, 1.0, 2.4), Vector3(-4.0, 1.0, 0), y, false)                 # hood
	_box(b, Vector3(0.12, 0.35, 2.5), Vector3(-4.82, 0.75, 0), blk, false)           # front bumper
	_box(b, Vector3(0.12, 0.35, 2.5), Vector3(5.22, 0.75, 0), blk, false)            # back bumper
	_box(b, Vector3(0.06, 0.5, 1.2), Vector3(-4.82, 1.2, 0), Color("3a3a3e"), false) # grille
	_box(b, Vector3(8.6, 0.25, 2.54), Vector3(0.9, 0.62, 0), blk, false)             # skirt
	_box(b, Vector3(8.62, 0.06, 2.54), Vector3(0.9, 1.3, 0), blk, false)             # rub rails
	_box(b, Vector3(8.62, 0.06, 2.54), Vector3(0.9, 1.0, 0), blk, false)
	_box(b, Vector3(8.4, 0.2, 2.3), Vector3(0.9, 2.62, 0), Color("f0ead8"), false)   # white roof
	_box(b, Vector3(0.06, 0.9, 2.2), Vector3(-3.37, 2.0, 0), gl, false)               # windshield
	_box(b, Vector3(0.04, 0.9, 0.06), Vector3(-3.39, 2.0, 0), blk, false)
	for k in 7:   # side windows, both sides
		var wx := -1.9 + k * 1.05
		for z in [-1.26, 1.26]:
			if z < 0 and k == 0:
				continue   # the door is there
			_box(b, Vector3(0.86, 0.62, 0.04), Vector3(wx, 2.05, z), gl, false)
	_box(b, Vector3(0.06, 0.7, 1.0), Vector3(5.22, 2.0, 0), gl, false)               # back window
	_box(b, Vector3(0.04, 0.5, 1.6), Vector3(5.22, 1.25, 0), Color("c8c8c0"), false) # emergency door
	_label(b, "SCHOOL BUS", Vector3(-3.42, 2.42, 0), 40, blk, -PI * 0.5)
	_label(b, "HOLLOWBROOK SCHOOLS", Vector3(1.2, 1.62, -1.27), 46, blk, PI)
	_label(b, "17", Vector3(4.4, 2.05, -1.27), 60, blk, PI)
	for z in [-0.85, 0.85]:
		_box(b, Vector3(0.06, 0.2, 0.3), Vector3(-4.84, 1.05, z), Color("fff4d0"), false, 2.0)   # headlights
		_box(b, Vector3(0.06, 0.2, 0.2), Vector3(5.24, 1.05, z), Color("a02020"), false, 0.6)    # tail lights
	for p in [Vector3(-3.35, 2.6, -0.8), Vector3(-3.35, 2.6, 0.8), Vector3(5.24, 2.6, -0.8), Vector3(5.24, 2.6, 0.8)]:
		var fl := _box(b, Vector3(0.08, 0.16, 0.16), p, Color("ff2a1a"), false, 0.01)   # warning lights: flash when stopped
		_bus_flash.append(fl)
	for d in [-0.25, 0.25]:   # folding doors
		_bus_doors.append(_box(b, Vector3(0.5, 1.85, 0.05), Vector3(-2.95 + d, 1.4, -1.27), gl, false, 0.0, true))
	_box(b, Vector3(0.6, 0.1, 0.4), Vector3(-2.95, 0.45, -1.15), blk, false)          # step
	_box(b, Vector3(0.5, 0.06, 0.04), Vector3(-3.3, 2.2, -1.32), blk, false)          # mirror arm
	_box(b, Vector3(0.1, 0.4, 0.25), Vector3(-3.6, 2.2, -1.5), blk, false)
	var sa := _box(b, Vector3(0.05, 0.5, 0.5), Vector3(-2.2, 1.6, 1.3), Color("c81818"), false, 0.0, true)   # stop arm (driver side)
	sa.set_meta("stop_arm", true)
	_label(sa, "STOP", Vector3(0.03, 0, 0), 30, Color.WHITE, PI * 0.5)
	_person(b, "civ", Vector3(-2.6, 0.55, 0.5), "idle").rotation.y = -PI * 0.5   # the driver
	CarParts.wheels(b, 3.4, 1.05, 0.5, 999.0, false)
	return b


const STOP_BEATS := [
	[0.3, "sub", "Elijah", "Bye, Bella! Be good!"],
	[0.8, "bark", "", ""],
	[1.6, "busin", "", ""],
	[2.6, "sub", "Elijah", "Oh, there it go. Right on time for once."],
	[6.4, "busdoor", "", ""],
	[6.9, "sub", "Driver", "Morning! Hop on, hop on. Half my route's out sick today."],
	[9.6, "walk", "", ""],
	[10.2, "bark", "", ""],
	[11.2, "fade", "", ""],
	[12.6, "end", "", ""],
]


## Out the front door: the porch, the street, and the bus pulling up.
func _bus_stop() -> void:
	_door.enabled = false
	Sfx.ui("door_open", -4.0)
	await _fade_out()
	_line("", "", 0.0)
	_q.clear()
	_sub.say("", "")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.visible = false
	cam.current = true
	cam.position = HOME + Vector3(2.6, 1.6, 6.2)
	_yaw = PI + 0.35; _yaw_goal = PI + 0.25
	_stage = "stop"
	_goal.text = ""
	_start_beats(STOP_BEATS)
	_fade_in()


func _bus_arrive() -> void:
	_school_bus.visible = true
	Sfx.ui("engine_start", -8.0)
	var tw := _school_bus.create_tween()
	tw.tween_property(_school_bus, "position:x", 6.0, 4.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "_yaw_goal", PI - 0.05, 4.0)
	await tw.finished
	if _stage != "stop":
		return
	Sfx.ui("hiss", -14.0)   # air brakes
	var nose := _school_bus.create_tween()          # the bus rocks forward when it stops
	nose.tween_property(_school_bus, "rotation:z", 0.015, 0.25)
	nose.tween_property(_school_bus, "rotation:z", 0.0, 0.5)
	for c in _school_bus.get_children():
		if c.has_meta("stop_arm"):
			c.create_tween().tween_property(c, "position:z", 1.55, 0.6)
	_flash_loop()


func _flash_loop() -> void:
	var on := false
	while _stage == "stop" and is_instance_valid(_school_bus):
		on = not on
		for i in _bus_flash.size():
			var m: StandardMaterial3D = _bus_flash[i].material_override
			m.emission_energy_multiplier = 3.0 if (on == (i % 2 == 0)) else 0.05
		await get_tree().create_timer(0.45).timeout


func _to_bus() -> void:
	_line("", "", 0.0)
	_q.clear()
	_sub.say("", "")
	bella.queue_free()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.visible = false
	cam.current = true
	cam.position = BUS + Vector3(0.6, 1.5, 0.55)
	_bus_world.visible = true
	_yaw = -0.2; _yaw_goal = -0.2
	_stage = "bus"
	_goal.text = ""
	_start_beats(BUS_BEATS)
	_fade_in()


# ---- 3. the hallway -----------------------------------------------------------------------
func _hall() -> void:
	var r := Node3D.new(); r.position = HALL; add_child(r)
	_room(r, Vector3(32, 3.2, 5), Vector3.ZERO, Color("d8d4c8"), Color("b8b0a0"))
	# checkered floor tiles + a stripe along the walls
	for i in 16:
		_box(r, Vector3(1.0, 0.01, 4.8), Vector3(-15 + i * 2.0, 0.005, 0), Color("a89f90"), false)
	for z in [-2.4, 2.4]:
		_box(r, Vector3(32, 0.3, 0.04), Vector3(0, 2.25, z * 0.99), Color("2a4a8a"), false)
	for i in 18:
		for z in [-2.25, 2.25]:
			var lx := -13.5 + i * 1.6
			if absf(lx - 4.0) < 1.2 and z > 0:
				continue   # Anna's bench
			if absf(lx - 9.0) < 1.0 and z > 0:
				continue   # nurse's door
			if absf(lx + 1.5) < 1.0 and z < 0:
				continue   # trophy case
			var lc: Color = Color("3a5a9a") if i % 2 else Color("34528c")
			_box(r, Vector3(0.75, 2.0, 0.4), Vector3(lx, 1.0, z), lc)
			var f: float = z + (0.205 if z < 0 else -0.205)     # the front face
			var fd: float = 0.01 if z < 0 else -0.01
			_box(r, Vector3(0.7, 0.1, 0.03), Vector3(lx, 0.05, f), Color("26324a"), false)              # kick plate
			_box(r, Vector3(0.025, 1.86, 0.03), Vector3(lx + 0.37, 1.02, f), Color("1e2a40"), false)    # gap between doors
			for vy in [1.78, 1.70, 1.62, 0.34, 0.26, 0.18]:                                            # vent slots
				_box(r, Vector3(0.36, 0.025, 0.02), Vector3(lx, vy, f + fd), Color("18202c"), false)
			_box(r, Vector3(0.05, 0.2, 0.03), Vector3(lx + 0.26, 1.05, f + fd), Color("b8bcc4"), false)  # latch handle
			_box(r, Vector3(0.06, 0.06, 0.02), Vector3(lx + 0.26, 0.9, f + fd * 2.0), Color("c8ccd0") if (i * 7 + int(z)) % 3 else Color("d03030"), false)   # padlock
			for hy in [0.4, 1.6]:
				_box(r, Vector3(0.03, 0.1, 0.03), Vector3(lx - 0.35, hy, f + fd), Color("8a8e96"), false)   # hinges
			_box(r, Vector3(0.12, 0.06, 0.01), Vector3(lx, 1.9, f + fd), Color("e8e4d8"), false)          # number plate
			if (i * 5 + int(z * 10.0)) % 4 == 0:   # stickers, a photo, a little dent of scuffs
				_box(r, Vector3(0.12, 0.12, 0.01), Vector3(lx - 0.1, 1.25, f + fd), [Color("f0c040"), Color("e85a8a"), Color("50c0a0")][i % 3], false)
			if (i * 3 + int(z * 10.0)) % 5 == 1:
				_box(r, Vector3(0.18, 0.14, 0.01), Vector3(lx + 0.05, 1.42, f + fd), Color("f4f0e4"), false)
			if i % 6 == 2:
				_box(r, Vector3(0.2, 0.02, 0.01), Vector3(lx - 0.05, 0.7, f + fd), Color("1e2c48"), false)
	for z in [-2.25, 2.25]:
		_box(r, Vector3(29, 0.06, 0.42), Vector3(-0.7, 2.03, z), Color("26324a"), false)   # cap along the top
	# one locker hanging open: somebody's OCTAVE poster taped inside
	_box(r, Vector3(0.05, 1.9, 0.72), Vector3(-8.32, 1.0, -1.68), Color("3a5a9a"), false)
	_box(r, Vector3(0.66, 1.9, 0.02), Vector3(-8.7, 1.0, -2.04), Color("141820"), false)
	_poster(r, "octave", Vector3(-8.7, 1.25, -2.02), Vector2(0.44, 0.66), 0.0)
	# trophy case, lit up, right across from the lockers: an open wooden frame, trophies inside, glass front
	var wood := Color("5a3a22")
	_box(r, Vector3(3.0, 2.2, 0.06), Vector3(-1.5, 1.1, -2.42), Color("1a1a24"))          # dark back
	for sx in [-3.0, 0.0]:
		_box(r, Vector3(0.1, 2.2, 0.5), Vector3(sx, 1.1, -2.2), wood)                     # sides
	_box(r, Vector3(3.0, 0.55, 0.5), Vector3(-1.5, 0.27, -2.2), wood)                      # base
	_box(r, Vector3(3.0, 0.15, 0.5), Vector3(-1.5, 2.12, -2.2), wood)                      # top
	for sh in [0.56, 1.25]:
		_box(r, Vector3(2.9, 0.04, 0.4), Vector3(-1.5, sh, -2.2), Color("d8d8e0"), false)  # glass shelves
	for k in 6:
		var tx := -2.6 + k * 0.44
		var th := 0.28 + (k % 3) * 0.08
		var ty := 0.58 + (k % 2) * 0.69
		_box(r, Vector3(0.14, 0.08, 0.14), Vector3(tx, ty + 0.04, -2.2), Color("2a2a2a"), false)
		_box(r, Vector3(0.12, th, 0.12), Vector3(tx, ty + 0.08 + th * 0.5, -2.2), Color("e8c040"), false, 0.5)
	_box(r, Vector3(2.9, 1.55, 0.02), Vector3(-1.5, 1.3, -1.96), Color(0.8, 0.9, 1.0), true).visible = false   # glass: solid, but you see right through it
	for gy in [0.57, 2.03]:
		_box(r, Vector3(2.9, 0.03, 0.03), Vector3(-1.5, gy, -1.96), Color("c8d8e8"), false)   # glass edges
	_light(r, Vector3(-1.5, 1.95, -2.15), Color("fff0c0"), 0.9, 2.2)
	_box(r, Vector3(2.0, 0.3, 0.02), Vector3(-1.5, 2.45, -2.4), Color("c83030"), false)
	_label(r, "HAWKS STATE CHAMPS", Vector3(-1.5, 2.45, -2.34), 26, Color("ffffff"))
	# travel posters from the geography room
	_poster(r, "port_ashford", Vector3(-12.2, 2.55, -2.05), Vector2(0.9, 0.6), 0.0)
	_poster(r, "lake_merrin", Vector3(6.6, 2.55, 2.05), Vector2(0.9, 0.6), PI)
	_poster(r, "greywater", Vector3(13.5, 2.55, -2.05), Vector2(0.9, 0.6), 0.0)
	_box(r, Vector3(0.6, 0.08, 0.6), Vector3(4.0, 0.47, 2.0), Color("7a5a3a"), false)
	_box(r, Vector3(1.8, 0.45, 0.5), Vector3(4.0, 0.22, 2.0), Color("7a5a3a"))             # bench
	# posters, each on its own backing, text well off the paper
	_poster(r, "flu", Vector3(-6, 2.55, -2.04), Vector2(1.3, 0.68), 0.0)
	_poster(r, "homecoming", Vector3(-11, 2.6, 2.04), Vector2(1.2, 0.75), PI)
	_box(r, Vector3(1.2, 0.5, 0.02), Vector3(1.5, 2.6, 2.06), Color("f0d040"), false)
	_label(r, "ROBOTICS CLUB\nRm 114", Vector3(1.5, 2.6, 1.98), 26, Color("202020"), PI)
	# nurse's office door with a line of kids waiting
	_box(r, Vector3(1.0, 2.2, 0.06), Vector3(9.0, 1.1, 2.4), Color("8a6a4a"), false)
	_box(r, Vector3(0.6, 0.3, 0.02), Vector3(9.0, 2.5, 2.42), Color("f0f0f0"), false)
	_label(r, "NURSE", Vector3(9.0, 2.5, 2.34), 34, Color("2040a0"), PI)
	_box(r, Vector3(2.6, 0.45, 0.45), Vector3(11.6, 0.22, 2.0), Color("7a5a3a"))          # waiting bench
	# the end of the hall: double doors to the cafeteria (the wall is solid)
	_box(r, Vector3(0.08, 2.3, 1.0), Vector3(15.9, 1.15, -0.52), Color("a8a8b0"), false)
	_box(r, Vector3(0.08, 2.3, 1.0), Vector3(15.9, 1.15, 0.52), Color("a8a8b0"), false)
	_box(r, Vector3(0.06, 0.5, 0.35), Vector3(15.86, 1.6, -0.5), Color("cfe6ff"), false, 0.5)
	_box(r, Vector3(0.06, 0.5, 0.35), Vector3(15.86, 1.6, 0.5), Color("cfe6ff"), false, 0.5)
	_box(r, Vector3(0.02, 0.35, 1.6), Vector3(15.88, 2.7, 0), Color("f0f0f0"), false)
	_label(r, "CAFETERIA", Vector3(15.8, 2.7, 0), 34, Color("2a2a2a"), -PI * 0.5)
	_box(r, Vector3(0.02, 0.35, 1.6), Vector3(-15.88, 2.7, 0), Color("c83030"), false, 0.6)
	_label(r, "EXIT", Vector3(-15.8, 2.7, 0), 34, Color("ffffff"), PI * 0.5)
	for i in 4:
		_light(r, Vector3(-12 + i * 8, 2.9, 0), Color("f4f8ff"), 1.0, 9.0)
		_box(r, Vector3(1.2, 0.04, 0.4), Vector3(-12 + i * 8, 3.15, 0), Color("ffffff"), false, 1.0)
	# ceiling tiles, a clock, a water fountain, a fire extinguisher, backpacks, a bulletin board
	for i in 33:
		_box(r, Vector3(0.03, 0.02, 5.0), Vector3(-16 + i * 1.0, 3.14, 0), Color("c8c4b8"), false)
	for z in [-1.25, 1.25]:
		_box(r, Vector3(32, 0.02, 0.03), Vector3(0, 3.14, z), Color("c8c4b8"), false)
	for z in [-2.42, 2.42]:
		_box(r, Vector3(32, 0.14, 0.03), Vector3(0, 0.07, z * 0.995), Color("3a3a40"), false)   # rubber base
	_box(r, Vector3(0.36, 0.36, 0.04), Vector3(-6.0, 2.95, 2.4), Color("f4f4f0"), false)          # clock
	_box(r, Vector3(0.02, 0.14, 0.02), Vector3(-6.0, 2.98, 2.37), Color("101010"), false)
	_box(r, Vector3(0.1, 0.02, 0.02), Vector3(-6.04, 2.94, 2.37), Color("101010"), false)
	_box(r, Vector3(0.5, 0.12, 0.35), Vector3(-4.6, 0.95, -2.2), Color("c8ccd0"), false)          # water fountain
	_box(r, Vector3(0.3, 0.8, 0.2), Vector3(-4.6, 0.45, -2.3), Color("b0b4b8"), false)
	_box(r, Vector3(0.14, 0.4, 0.14), Vector3(7.6, 1.1, -2.32), Color("c82020"), false)          # fire extinguisher
	_box(r, Vector3(0.4, 0.12, 0.02), Vector3(7.6, 1.55, -2.38), Color("c82020"), false)
	_box(r, Vector3(1.6, 1.0, 0.04), Vector3(10.6, 1.65, -2.38), Color("8a6a4a"), false)         # bulletin board
	_box(r, Vector3(1.5, 0.9, 0.02), Vector3(10.6, 1.65, -2.35), Color("c8a878"), false)
	for k in 6:
		_box(r, Vector3(0.3, 0.36, 0.01), Vector3(10.05 + (k % 3) * 0.55, 1.88 - (k / 3) * 0.45, -2.33),
			[Color("f4f0e0"), Color("f0d040"), Color("a0d0f0"), Color("f0a0b0")][k % 4], false)
	_label(r, "FLU SEASON:\nWASH YOUR HANDS", Vector3(10.6, 2.28, -2.31), 18, Color("a02020"))
	for bp in [[Vector3(-9.6, 0, -1.85), Color("8a3a6a")], [Vector3(-2.4, 0, 1.9), Color("3a6a3a")], [Vector3(11.4, 0, 2.15), Color("2a3a6a")],
			[Vector3(-8.6, 0, -1.9), Color("d8b030")], [Vector3(5.4, 0, -1.9), Color("4a4a8a")], [Vector3(12.6, 0, 2.1), Color("c84a2a")]]:
		_backpack(r, bp[0], bp[1], randf_range(-0.5, 0.5) + (PI if bp[0].z > 0 else 0.0))   # dropped at their owners' feet
	_box(r, Vector3(0.5, 0.7, 0.5), Vector3(14.6, 0.35, 2.1), Color("4a6a9a"))                  # recycle bin
	_box(r, Vector3(0.25, 0.25, 0.02), Vector3(14.6, 0.55, 1.84), Color("f0f0f0"), false)
	# kids everywhere; a couple of them look really sick
	_person(r, "student", Vector3(-9, 0, -1.3), "talk")
	_person(r, "girl", Vector3(-8.2, 0, -1.4), "idle")
	_person(r, "tyler", Vector3(-2, 0, 1.4), "talk")
	_person(r, "kid2", Vector3(-2.8, 0, 1.2), "idle")
	_person(r, "civ", Vector3(9.8, 0, 1.2), "idle")       # teacher by the nurse's office
	_person(r, "student", Vector3(11.0, 0, 1.6), "idle")  # waiting for the nurse
	_person(r, "kid2", Vector3(12.2, 0, 1.6), "idle")
	_walker(r, "girl", Vector3(-12, 0, 0.6), Vector3(12, 0, 0.6), 1.3)
	_walker(r, "kid2", Vector3(10, 0, -0.5), Vector3(-12, 0, -0.5), 1.6)
	_walker(r, "student", Vector3(-4, 0, 0.2), Vector3(13, 0, 0.2), 1.1)
	var mina := _person(r, "mina", Vector3(6.0, 0, -1.6), "talk")
	var anna := _person(r, "anna", Vector3(4.0, 0, 1.6), "idle")
	_usable(r, mina.position + Vector3(0, 1, 0.6), "E  Talk to Mina", func(): _talk_mina())
	_usable(r, anna.position + Vector3(0, 1, -0.6), "E  Talk to Anna", func(): _talk_anna())
	_caf_door = _usable(r, Vector3(15.2, 1.0, 0), "E  Go to lunch", func(): _to_lunch())
	_caf_door.enabled = false


## Background music: crossfades from whatever is playing into the named loop.
func _play_music(n: String, vol: float) -> void:
	var st: AudioStreamOggVorbis = load("res://assets/music/%s.ogg" % n)
	st.loop = true
	if _music.playing:
		var tw := create_tween()
		tw.tween_property(_music, "volume_db", -40.0, 1.5)
		await tw.finished
	_music.stream = st
	_music.volume_db = -40.0
	_music.play()
	create_tween().tween_property(_music, "volume_db", vol, 2.0)


## One school lunch on a tray at `at` (tray top).
func _tray_food(parent: Node3D, at: Vector3) -> void:
	_box(parent, Vector3(0.14, 0.04, 0.1), at + Vector3(-0.1, 0.02, -0.04), Color("6a3a22"), false)   # mystery meat
	_box(parent, Vector3(0.15, 0.015, 0.11), at + Vector3(-0.1, 0.045, -0.04), Color("8a5a2a"), false) # gravy
	_box(parent, Vector3(0.08, 0.06, 0.06), at + Vector3(0.1, 0.03, -0.06), Color("c82020"), false)   # fry box
	for k in 4:
		_box(parent, Vector3(0.012, 0.07, 0.012), at + Vector3(0.08 + k * 0.014, 0.07, -0.06), Color("f0c040"), false)
	_box(parent, Vector3(0.08, 0.05, 0.08), at + Vector3(-0.12, 0.025, 0.08), Color("d8a060"), false)   # roll
	_box(parent, Vector3(0.055, 0.1, 0.055), at + Vector3(0.12, 0.05, 0.08), Color("f4f4f4"), false)    # milk carton
	_box(parent, Vector3(0.056, 0.03, 0.056), at + Vector3(0.12, 0.07, 0.08), Color("3a6ac8"), false)
	_box(parent, Vector3(0.06, 0.05, 0.06), at + Vector3(0.0, 0.025, 0.09), Color("c83030"), false)    # apple


## A backpack sitting upright, bottom at `at`, front facing +z (turned by `rot`). Elijah's gets his keychain.
func _backpack(parent: Node3D, at: Vector3, c: Color, rot := 0.0, mine := false) -> Node3D:
	var b := Node3D.new(); b.position = at; b.rotation.y = rot; parent.add_child(b)
	var dk := c.darkened(0.3); var lt := c.lightened(0.12)
	_box(b, Vector3(0.34, 0.4, 0.2), Vector3(0, 0.2, 0), c, false)                 # body
	_box(b, Vector3(0.32, 0.07, 0.21), Vector3(0, 0.42, 0), lt, false)             # rounded top
	_box(b, Vector3(0.36, 0.03, 0.22), Vector3(0, 0.015, 0), Color("1a1a1e"), false)   # rubber bottom
	_box(b, Vector3(0.27, 0.19, 0.06), Vector3(0, 0.14, 0.12), dk, false)          # front pocket
	_box(b, Vector3(0.25, 0.012, 0.01), Vector3(0, 0.235, 0.153), Color("202024"), false)   # pocket zipper
	_box(b, Vector3(0.012, 0.03, 0.012), Vector3(0.1, 0.22, 0.158), Color("c8c8d0"), false) # zipper pull
	_box(b, Vector3(0.3, 0.012, 0.01), Vector3(0, 0.36, 0.103), Color("202024"), false)     # main zipper
	_box(b, Vector3(0.04, 0.2, 0.1), Vector3(-0.19, 0.14, 0.0), dk, false)          # side bottle pockets
	_box(b, Vector3(0.04, 0.2, 0.1), Vector3(0.19, 0.14, 0.0), dk, false)
	_box(b, Vector3(0.1, 0.02, 0.03), Vector3(0, 0.47, 0), Color("1a1a1e"), false)   # carry handle
	for sx in [-0.09, 0.09]:   # shoulder straps on the back
		_box(b, Vector3(0.06, 0.36, 0.03), Vector3(sx, 0.2, -0.115), Color("1a1a1e"), false)
	if mine:
		_box(b, Vector3(0.05, 0.05, 0.01), Vector3(-0.08, 0.15, 0.156), Color("e8c040"), false)   # HAWKS pin
		_box(b, Vector3(0.008, 0.05, 0.008), Vector3(0.1, 0.19, 0.16), Color("c8c8d0"), false)  # keychain ring...
		_box(b, Vector3(0.045, 0.06, 0.02), Vector3(0.1, 0.15, 0.165), Color("ff6a2a"), false)  # ...and a little rubber controller charm
		_box(b, Vector3(0.012, 0.012, 0.005), Vector3(0.09, 0.155, 0.176), Color("1a1a1e"), false)
		_box(b, Vector3(0.18, 0.08, 0.015), Vector3(0.0, 0.3, 0.108), Color("f0f0f0"), false)  # name tag: ELIJAH
		_label(b, "ELIJAH", Vector3(0, 0.3, 0.117), 9, Color("202020"))
	return b


## A printed poster (assets/posters/<n>.png) flat on a wall; rot = which way it faces.
func _poster(parent: Node3D, n: String, pos: Vector3, sz: Vector2, rot: float) -> void:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new(); qm.size = sz
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/posters/%s.png" % n)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.roughness = 0.8
	q.material_override = m
	q.position = pos
	q.rotation.y = rot
	parent.add_child(q)


## A live TV picture: TVScreen drawn into a SubViewport, shown on a quad.
func _tv(parent: Node3D, pos: Vector3, sz: Vector2) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(480, 250)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var scr: Control = load("res://scripts/TVScreen.gd").new()
	scr.mode = "news"
	scr.headline = "HOLLOWBROOK FLU: HOSPITAL AT CAPACITY - SCHOOLS STAY OPEN - AVOID CONTACT WITH THE SICK"
	scr.size = Vector2(480, 250)
	vp.add_child(scr)
	parent.add_child(vp)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new(); qm.size = sz
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = vp.get_texture()
	q.material_override = m
	q.position = pos
	parent.add_child(q)


## A student walking up and down the hall forever.
func _walker(parent: Node3D, sprite: String, a: Vector3, b: Vector3, speed: float) -> void:
	var p := _person(parent, sprite, a, "walk")
	var secs := a.distance_to(b) / speed
	p.look_at(parent.to_global(b), Vector3.UP)
	var tw := p.create_tween().set_loops()
	tw.tween_property(p, "position", b, secs)
	tw.tween_callback(func(): p.look_at(parent.to_global(a), Vector3.UP))
	tw.tween_property(p, "position", a, secs)
	tw.tween_callback(func(): p.look_at(parent.to_global(b), Vector3.UP))


func _to_hall() -> void:
	await _fade_out()
	_bus_world.visible = false
	_stage = "hall"
	cam.current = false
	player.process_mode = Node.PROCESS_MODE_INHERIT
	player.visible = true
	player.global_position = HALL + Vector3(-14, 0.2, 0)
	player.velocity = Vector3.ZERO
	player.yaw = -PI * 0.5
	player.cam.current = true
	_caption.text = ""
	_goal_text()
	_line("Jordan", "Aight, I'm finna go to the bathroom. Don't tell nobody I'm scared of the nurse.", 3.8)
	_line("", "", 0.2)
	_fade_in()


func _talk_mina() -> void:
	if _done.has("mina"):
		return
	hud.dialogue(["Mina: Elijah! Look - I took apart the old radio from shop class.",
		"Elijah: Does it work?",
		"Mina: ...It makes a noise. That's like half of working.",
		"Mina: Mr. Briggs went home sick. Shop's cancelled. AGAIN. Everybody's out with this flu thing."],
		func(): _check("mina", "Talked to Mina"))


func _talk_anna() -> void:
	if _done.has("anna"):
		return
	hud.dialogue(["Anna: ...Hey.",
		"Elijah: What you reading?",
		"Anna: A book about a plague. ...Bad timing, I know.",
		"Anna: My mom pulled a double at the hospital. She texted me: 'This isn't the flu.' Then she stopped answering."],
		func(): _check("anna", "Talked to Anna"))


# ---- 4. lunch -----------------------------------------------------------------------------
func _cafeteria() -> void:
	var r := Node3D.new(); r.position = CAF; add_child(r)
	_room(r, Vector3(20, 3.6, 16), Vector3.ZERO, Color("d4ccb4"), Color("b4ac9c"))
	for i in 10:
		_box(r, Vector3(2.0, 0.01, 16), Vector3(-9 + i * 2.0, 0.005, 0), Color("a8a090") if i % 2 else Color("bcb4a4"), false)
	# windows down the west wall
	for wz in [-4.0, 0.0, 4.0]:
		_box(r, Vector3(0.05, 1.4, 2.4), Vector3(-9.9, 2.0, wz), Color("9cc4e4"), false, 0.35)
		_box(r, Vector3(0.1, 1.55, 0.08), Vector3(-9.86, 2.0, wz), Color("6a6a70"), false)        # mullion
		_box(r, Vector3(0.1, 0.08, 2.5), Vector3(-9.86, 2.0, wz), Color("6a6a70"), false)
		_box(r, Vector3(0.1, 0.1, 2.6), Vector3(-9.86, 1.25, wz), Color("6a6a70"), false)        # sill
		_box(r, Vector3(0.1, 0.1, 2.6), Vector3(-9.86, 2.75, wz), Color("6a6a70"), false)
		_box(r, Vector3(0.06, 0.45, 2.4), Vector3(-9.84, 2.5, wz), Color("e8e0c8"), false)       # blinds half down
		for k in 5:
			_box(r, Vector3(0.07, 0.015, 2.4), Vector3(-9.83, 2.3 + k * 0.09, wz), Color("c8c0a8"), false)
	# wainscot band, rubber base, a big clock, school banners, a lost-and-found table
	for wl in [[Vector3(20, 1.0, 0.04), Vector3(0, 0.5, 7.9)], [Vector3(0.04, 1.0, 16), Vector3(9.9, 0.5, 0)], [Vector3(0.04, 1.0, 16), Vector3(-9.88, 0.5, 0)]]:
		_box(r, wl[0], wl[1], Color("3a5a9a"), false)
		_box(r, wl[0] * Vector3(1, 0.06, 1) + Vector3(0.01, 0, 0.01), wl[1] + Vector3(0, 0.52, 0), Color("e8c040"), false)
	_box(r, Vector3(0.6, 0.6, 0.05), Vector3(0, 3.0, 7.9), Color("f4f4f0"), false)
	_box(r, Vector3(0.03, 0.24, 0.02), Vector3(0, 3.05, 7.86), Color("101010"), false)
	_box(r, Vector3(0.18, 0.03, 0.02), Vector3(0.07, 2.98, 7.86), Color("101010"), false)
	for k in 3:
		_box(r, Vector3(0.04, 1.4, 0.9), Vector3(9.88, 2.4, -4.0 + k * 3.5), [Color("c83030"), Color("2a4a8a"), Color("e8c040")][k], false)
	_label(r, "GO\nHAWKS", Vector3(9.84, 2.45, -4.0), 44, Color.WHITE, -PI * 0.5)
	_label(r, "READ\nMORE", Vector3(9.84, 2.45, -0.5), 44, Color.WHITE, -PI * 0.5)
	_label(r, "BE\nKIND", Vector3(9.84, 2.45, 3.0), 44, Color("2a2a2a"), -PI * 0.5)
	for i in 11:
		_box(r, Vector3(0.03, 0.02, 16), Vector3(-10 + i * 2.0, 3.54, 0), Color("c8c4b8"), false)   # ceiling grid
	for i in 9:
		_box(r, Vector3(20, 0.02, 0.03), Vector3(0, 3.54, -8 + i * 2.0), Color("c8c4b8"), false)
	var tables := [[-5.0, -4.0], [0.0, -4.0], [5.0, -4.0], [-5.0, 1.0], [0.0, 1.0], [5.0, 1.0], [-5.0, 5.0], [0.0, 5.0], [5.0, 5.0]]
	for t in tables:
		var tx: float = t[0]; var tz: float = t[1]
		_box(r, Vector3(3.2, 0.1, 1.2), Vector3(tx, 0.75, tz), Color("d8d0c8"))
		_box(r, Vector3(0.2, 0.7, 0.2), Vector3(tx, 0.35, tz), Color("8a8a90"), false)
		for bz in [-0.85, 0.85]:
			_box(r, Vector3(3.0, 0.08, 0.35), Vector3(tx, 0.45, tz + bz), Color("3a5a9a"), false)
			_box(r, Vector3(0.1, 0.45, 0.1), Vector3(tx, 0.22, tz + bz), Color("8a8a90"), false)
	# trays and drinks on the crew's table and the next one over
	for k in 3:
		_box(r, Vector3(0.45, 0.04, 0.32), Vector3(-0.8 + k * 0.8, 0.82, 1.3), Color("c86a3a"), false)
	_box(r, Vector3(0.45, 0.04, 0.32), Vector3(-4.4, 0.82, 1.3), Color("c86a3a"), false)
	# lunch on every tray: mystery meat, fries, a roll, a milk carton (Jordan's has extra fries)
	for tp in [Vector3(-0.8, 0.84, 1.3), Vector3(0.0, 0.84, 1.3), Vector3(0.8, 0.84, 1.3), Vector3(-4.4, 0.84, 1.3)]:
		_tray_food(r, tp)
	for k in 6:   # Jordan's extra fries spilling over
		var fr := _box(r, Vector3(0.02, 0.02, 0.1), Vector3(0.62 + k * 0.03, 0.87, 1.18 + (k % 2) * 0.03), Color("f0c040"), false)
		fr.rotation.y = k * 0.5
	for t in tables:   # napkins, ketchup, salt and pepper on every table; trash on some
		var tx: float = t[0]; var tz: float = t[1]
		_box(r, Vector3(0.14, 0.14, 0.1), Vector3(tx + 1.2, 0.87, tz), Color("c0c0c8"), false)
		_box(r, Vector3(0.1, 0.1, 0.02), Vector3(tx + 1.2, 0.9, tz + 0.05), Color("f8f8f4"), false)
		_box(r, Vector3(0.05, 0.16, 0.05), Vector3(tx + 1.0, 0.88, tz), Color("c82020"), false)
		_box(r, Vector3(0.035, 0.07, 0.035), Vector3(tx + 0.9, 0.84, tz - 0.05), Color("f0f0f0"), false)
		_box(r, Vector3(0.035, 0.07, 0.035), Vector3(tx + 0.9, 0.84, tz + 0.05), Color("303030"), false)
		if absf(tx) > 1.0 and tz < 0:
			_box(r, Vector3(0.45, 0.04, 0.32), Vector3(tx - 0.6, 0.82, tz - 0.2), Color("c86a3a"), false)   # left-behind tray
			_box(r, Vector3(0.12, 0.06, 0.1), Vector3(tx - 0.6, 0.87, tz - 0.2), Color("e8e0d0"), false)
	_backpack(r, Vector3(-1.6, 0, 2.1), Color("2a6a4a"), PI + 0.3, true)    # Elijah's backpack on the floor
	_backpack(r, Vector3(1.9, 0, 2.3), Color("c84a2a"), PI - 0.4)           # Jordan's
	_backpack(r, Vector3(-1.0, 0, 2.6), Color("3a4a6a"), PI + 0.8)          # Mina's (with a wrench poking out)
	_box(r, Vector3(0.03, 0.18, 0.03), Vector3(-0.98, 0.52, 2.6), Color("a0a4a8"), false)
	_backpack(r, Vector3(1.7, 0, -0.75), Color("6a5a8a"), 0.2)              # Anna's
	_backpack(r, Vector3(-5.8, 0, 2.7), Color("e8a0b8"), PI)
	_backpack(r, Vector3(-4.4, 0, 2.75), Color("3a6a8a"), PI + 0.5)
	# serving line along the north wall, lunch lady behind it
	_box(r, Vector3(7.0, 1.0, 0.9), Vector3(0, 0.5, -6.6), Color("a8a8b0"))
	_box(r, Vector3(7.0, 0.05, 1.0), Vector3(0, 1.02, -6.6), Color("d8d8e0"), false)
	_box(r, Vector3(7.0, 0.04, 0.6), Vector3(0, 1.6, -6.4), Color("e8f4ff"), false, 0.3)   # sneeze guard
	for k in 5:
		_box(r, Vector3(1.0, 0.1, 0.6), Vector3(-2.6 + k * 1.3, 1.06, -6.7), Color("b8bcc4"), false)   # steel pan
		_box(r, Vector3(0.9, 0.04, 0.5), Vector3(-2.6 + k * 1.3, 1.12, -6.7),
			[Color("6a3a22"), Color("f0c040"), Color("e8e0c8"), Color("4a8a3a"), Color("d86a30")][k], false)   # meat, fries, mash, peas, carrots
	_person(r, "lunch", Vector3(-1.0, 0, -7.5), "idle")
	_box(r, Vector3(20, 2.0, 0.1), Vector3(0, 1.0, -7.92), Color("d0e0d0"), false)         # tiled back wall
	_box(r, Vector3(6.0, 0.6, 0.03), Vector3(0, 2.6, -7.88), Color("f0f0e0"), false)
	_label(r, "MYSTERY MEAT THURSDAY", Vector3(0, 2.6, -7.78), 48, Color("2a5a2a"))
	_box(r, Vector3(0.9, 1.9, 0.7), Vector3(8.6, 0.95, -6.8), Color("3060a0"))             # vending machine
	_box(r, Vector3(0.7, 1.2, 0.02), Vector3(8.6, 1.2, -6.44), Color("a0d0ff"), false, 0.6)
	_box(r, Vector3(0.6, 0.9, 0.6), Vector3(7.0, 0.45, 7.2), Color("3a6a3a"))              # trash bins
	_box(r, Vector3(0.6, 0.9, 0.6), Vector3(7.8, 0.45, 7.2), Color("3a3a8a"))
	for i in 3:
		_light(r, Vector3(-6 + i * 6, 3.3, 0), Color("fff8e8"), 0.7, 11.0)
		_box(r, Vector3(1.4, 0.04, 0.5), Vector3(-6 + i * 6, 3.55, 0), Color("ffffff"), false, 1.0)
	# the crew, standing on the floor behind the bench (feet at y = 0)
	_person(r, "jordan", Vector3(0.6, 0, 2.3), "talk")
	_person(r, "mina", Vector3(-0.7, 0, 2.3), "idle")
	_person(r, "anna", Vector3(1.4, 0, -0.3), "idle")
	# a couple of kids at the next table; one of them isn't okay
	_person(r, "girl", Vector3(-5.8, 0, 2.3), "idle")
	_collapse_kid = _person(r, "tyler", Vector3(-4.4, 0, 2.3), "idle")
	# a few more kids, spread thin: half the school is out sick
	_person(r, "kid2", Vector3(5.2, 0, -5.3), "talk")
	_person(r, "student", Vector3(4.4, 0, -5.3), "idle")
	_person(r, "civ", Vector3(-6.0, 0, 6.3), "idle")
	_walker(r, "kid2", Vector3(-8, 0, -1.6), Vector3(8, 0, -1.6), 1.4)
	_teacher = _person(r, "civ", Vector3(-9.0, 0, -5.0), "walk")
	_teacher.visible = false


const LUNCH_BEATS := [
	[0.6, "sub", "Jordan", "Mystery meat Thursday. Honestly? Peak."],
	[3.6, "look", "", "2.85"],
	[3.8, "sub", "Mina", "That's not meat. I've SEEN meat."],
	[6.8, "look", "", "4.4"],
	[7.0, "sub", "Anna", "...Half the tables are empty."],
	[9.6, "look", "", "3.35"],
	[9.8, "sub", "Jordan", "'Cause everybody sick. More fries for us. Elijah, you eating those or nah?"],
	[13.4, "sub", "Elijah", "Touch my fries and you gon' be sick too. Try me."],
	[16.4, "look", "", "2.05"],
	[15.2, "cough", "", ""],
	[16.0, "cough", "", ""],
	[16.6, "collapse", "", ""],
	[17.6, "cough", "", ""],
	[18.9, "cough", "", ""],
	[17.0, "caption", "", "(a kid at the next table starts coughing... and doesn't stop)"],
	[20.0, "teacher", "", ""],
	[20.4, "sub", "Elijah", "Yo... he good?"],
	[23.0, "sub", "Mina", "The nurse's office has been full since first period. They keep sending kids home."],
	[27.2, "look", "", "3.35"],
	[27.4, "sub", "Anna", "...That's what my mom said. It's not the flu."],
	[30.8, "bell", "", ""],
	[31.2, "sub", "Jordan", "Aight, aight, we're not doing this. 5th period - Ms. Carter's free period. Nap time, fr."],
	[35.6, "fade", "", ""],
	[37.0, "card", "", "5th period"],
	[40.0, "end", "", ""],
]


func _to_lunch() -> void:
	_caf_door.enabled = false
	Sfx.ui("door_open", -4.0)
	await _fade_out()
	_q.clear()
	_sub.say("", "")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.visible = false
	cam.current = true
	cam.position = CAF + Vector3(0.0, 1.25, 0.05)
	_yaw = PI + 0.25; _yaw_goal = PI + 0.25
	_stage = "lunch"
	_goal.text = ""
	_start_beats(LUNCH_BEATS)
	_fade_in()


# ---- cutscene runner ----------------------------------------------------------------------
func _start_beats(b: Array) -> void:
	_beats = b
	_beat = 0
	_t = 0.0
	_skip_hold = 0.0


## Web test tour (index.html?dbg=pro&auto): steps through every set on its own so a browser run can screenshot them.
func _auto_tour() -> void:
	var w := func(s: float): await get_tree().create_timer(s).timeout
	await w.call(7.0)
	player.yaw = 0.3; await w.call(5.0)
	_check("pack", ""); _check("feed", ""); player.yaw = -1.2; await w.call(5.0)
	_bus_stop(); await w.call(5.0)
	await w.call(4.0)
	_end_cut(); await w.call(8.0)
	_t = 14.5; await w.call(5.0)
	_end_cut(); await w.call(5.0)
	player.global_position = HALL + Vector3(4.5, 0.2, -0.2); player.yaw = PI * 0.5; await w.call(5.0)
	player.yaw = -PI * 0.5; await w.call(4.0)
	_check("mina", ""); _check("anna", ""); _to_lunch(); await w.call(8.0)
	_t = 18.5; await w.call(5.0)
	_end_cut()


func _process(delta: float) -> void:
	Game.cutscene = _stage in ["stop", "bus", "lunch"]
	_bars_k = move_toward(_bars_k, 1.0 if Game.cutscene else 0.0, delta * 2.0)
	Cine.set_bars(_bars, _bars_k)
	_skip_lbl.visible = _stage in ["stop", "bus", "lunch"]
	# queued lines while you walk around
	if not _q.is_empty():
		_q_t -= delta
		if _q_t <= 0.0:
			var l: Array = _q.pop_front()
			_sub.say(l[0], l[1])
			_q_t = l[2]
	elif _q_t > 0.0:
		_q_t -= delta
		if _q_t <= 0.0 and _stage in ["home", "hall"]:
			_sub.say("", "")
	if _stage == "home" and not _tv_said and player.global_position.distance_to(HOME + Vector3(1.8, 0, -3.0)) < 2.6:
		_tv_said = true
		_line("TV", "...health officials say the so-called 'Hollowbrook flu' is spreading fast. Symptoms include fever, coughing, confusion...", 5.0)
		_line("TV", "...and in some cases, aggression. Residents who feel sick should stay ho- [static]", 4.0)
		_line("Elijah", "...Weird.", 1.8)
		_line("TV", "...Hollowbrook General is now asking people NOT to come to the emergency room unless-", 4.2)
		_line("Elijah", "Bella, you hear that? Stay inside today. For real for real.", 3.0)
	# sick kids coughing down the hall
	if _stage == "hall":
		_cough_t -= delta
		if _cough_t <= 0.0:
			_cough_t = randf_range(5.0, 11.0)
			Sfx.ui("cough%d" % (randi() % 4), randf_range(-16.0, -9.0))
	# the hallway: bits of conversation from kids walking past
	if _stage == "hall" and _q.is_empty() and _q_t <= 0.0:
		_chat_t -= delta
		if _chat_t <= 0.0:
			_chat_t = randf_range(7.0, 11.0)
			var l: Array = HALL_CHAT[_chat_i % HALL_CHAT.size()]
			_chat_i += 1
			_line(l[0], l[1], 3.4)
	if not _stage in ["stop", "bus", "lunch"]:
		return
	_t += delta
	_yaw = lerp_angle(_yaw, _yaw_goal, 1.0 - exp(-3.0 * delta))
	var m := Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	cam.rotation = Vector3(-m.y * 0.2 - 0.05, _yaw - m.x * 0.4, 0)
	if _stage == "bus":
		_scenery.position.x += 9.0 * delta
		cam.position.y = BUS.y + 1.5 + sin(_t * 9.0) * 0.012
		if _ambulance.visible:
			_ambulance.position.x -= 20.0 * delta
	if _teacher.visible:
		var to := (CAF + Vector3(-3.6, 0, 2.6)) - _teacher.global_position
		to.y = 0
		if to.length() > 0.3:
			_teacher.global_position += to.normalized() * 3.5 * delta
	if not _holding.is_empty():
		_skip_hold += delta
		if _skip_hold > 0.9:
			_skip_hold = 0.0
			_holding.clear()
			_end_cut()
			return
	else:
		_skip_hold = maxf(_skip_hold - delta * 2.0, 0.0)
	while _beat < _beats.size() and _t >= _beats[_beat][0]:
		var b: Array = _beats[_beat]
		_beat += 1
		match b[1]:
			"sub":
				_caption.text = ""
				_sub.say(b[2], b[3])
			"look": _yaw_goal = float(b[3])
			"caption":
				_sub.say("", "")
				_caption.text = b[3]
			"ambulance":
				_ambulance.visible = true
				Sfx.ui("alert", -10.0)
			"collapse":
				var tw := _collapse_kid.create_tween()
				tw.tween_property(_collapse_kid, "rotation:x", 1.5, 0.8)
				tw.parallel().tween_property(_collapse_kid, "position:y", 0.12, 0.8)
				Sfx.ui("hurt", -8.0)
				_play_music("prologue_uneasy", -6.0)
			"teacher": _teacher.visible = true
			"bark": Sfx.ui("bark" if randf() < 0.5 else "bark1", -12.0)
			"busin": _bus_arrive()
			"busdoor":
				Sfx.ui("door_open", -6.0)
				for k in _bus_doors.size():
					var dn: Node3D = _bus_doors[k]
					dn.create_tween().tween_property(dn, "position:x", dn.position.x + (-0.22 if k == 0 else 0.22), 0.5)
			"walk":   # down the front path to the bus door
				_yaw_goal = PI - 0.1
				var tw := create_tween()
				tw.tween_property(cam, "position", HOME + Vector3(3.0, 1.6, 13.4), 2.6).set_trans(Tween.TRANS_SINE)
			"cough": Sfx.ui("cough%d" % (randi() % 4), -7.0)
			"bell": Sfx.ui("alert", -4.0)
			"fade":
				_sub.say("", "")
				var tw := create_tween()
				tw.tween_property(_fade, "color:a", 1.0, 1.2)
			"card":
				_caption.text = b[3].to_upper()
				_caption.add_theme_font_size_override("font_size", 52)
			"end":
				_end_cut()
				return


func _end_cut() -> void:
	if _stage == "stop":
		_stage = "to_bus"
		_to_bus()
	elif _stage == "bus":
		_stage = "to_hall"
		_sub.say("", "")
		_to_hall()
	elif _stage == "lunch":
		_stage = "done"
		_finish()


func _finish() -> void:
	Game.calm = false
	Game.cutscene = false
	Engine.set_meta("to_class", true)
	get_tree().change_scene_to_file("res://scenes/Intro.tscn")


func _input(e: InputEvent) -> void:
	if not _stage in ["stop", "bus", "lunch"]:
		_holding.clear()
		return
	var key := ""
	var down := false
	if e is InputEventScreenTouch:
		key = "t%d" % e.index; down = e.pressed
	elif e is InputEventMouseButton:
		key = "m%d" % e.button_index; down = e.pressed
	elif e is InputEventKey and not e.echo:
		key = "k%d" % e.physical_keycode; down = e.pressed
	elif e is InputEventJoypadButton:
		key = "j%d" % e.button_index; down = e.pressed
	if key == "":
		return
	if down:
		_holding[key] = true
	else:
		_holding.erase(key)


# ---- ui -----------------------------------------------------------------------------------
func _line(who: String, text: String, secs: float) -> void:
	_q.append([who, text, secs])


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 15
	add_child(_ui)
	_sub = SubtitleBox.new(860.0, int(22 * Game.setting("sub_size", 1.0)))
	_sub.offset_top = -250; _sub.offset_bottom = -100
	_ui.add_child(_sub)
	_goal = Label.new()
	_goal.position = Vector2(28, 26)
	_goal.add_theme_font_size_override("font_size", 20)
	_goal.add_theme_color_override("font_color", Color("fff0c8"))
	_goal.add_theme_color_override("font_outline_color", Color("10002b"))
	_goal.add_theme_constant_override("outline_size", 8)
	_ui.add_child(_goal)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_fade)
	_caption = Label.new()
	_caption.set_anchors_preset(Control.PRESET_FULL_RECT)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override("font_size", 28)
	_caption.add_theme_color_override("font_color", Color("e8e0d0"))
	_caption.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_caption.add_theme_constant_override("outline_size", 8)
	Cine.style_caption(_caption, 30)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bars = Cine.bars(_ui)
	_ui.add_child(_caption)
	_skip_lbl = Label.new()
	_skip_lbl.text = "HOLD ANYWHERE TO SKIP"
	_skip_lbl.add_theme_font_size_override("font_size", 18)
	_skip_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_skip_lbl.add_theme_constant_override("outline_size", 6)
	_skip_lbl.modulate = Color(1, 1, 1, 0.7)
	_skip_lbl.position = Vector2(20, 14)
	_ui.add_child(_skip_lbl)


func _fade_out() -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.6)
	await tw.finished


func _fade_in() -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 0.0, 0.8)
