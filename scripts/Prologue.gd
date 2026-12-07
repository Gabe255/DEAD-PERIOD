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
	["Kid", "Yo, my cousin said somebody BIT a cop at the gas station last night."],
	["Girl", "That's fake. That's so fake. ...Right?"],
	["Teacher", "Keep moving, people. And cover your mouths when you cough, please!"],
]
var _door: Usable
var _mom: SpriteRig
var _caf_door: Usable


func _ready() -> void:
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
func _box(parent: Node3D, size: Vector3, pos: Vector3, c: Color, solid := true, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new(); b.size = size
	mi.mesh = b
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.9
	if glow > 0.0:
		m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = glow
	mi.material_override = m
	mi.position = pos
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
	# daylight through the windows (glowing panes, no extra lights)
	for wx in [-4.4, 1.0, 4.2]:
		_box(r, Vector3(1.6, 1.2, 0.05), Vector3(wx, 1.7, -4.42), Color("cfe6ff"), false, 0.9)
		_box(r, Vector3(1.8, 0.1, 0.12), Vector3(wx, 1.05, -4.38), Color("f0ece0"), false)
	_box(r, Vector3(0.05, 1.2, 1.6), Vector3(-5.92, 1.7, -1.0), Color("cfe6ff"), false, 0.9)
	# bedroom wall with a doorway
	var lav := Color("c8b8e0")
	_box(r, Vector3(0.15, 3, 3.3), Vector3(-1.5, 1.5, -2.85), lav)
	_box(r, Vector3(0.15, 3, 3.3), Vector3(-1.5, 1.5, 2.85), lav)
	_box(r, Vector3(0.15, 0.7, 2.4), Vector3(-1.5, 2.65, 0), lav)
	# ---- Elijah's room
	_box(r, Vector3(1.6, 0.45, 2.2), Vector3(-4.8, 0.22, -3.2), Color("5a3a22"))            # bed frame
	_box(r, Vector3(1.5, 0.15, 2.1), Vector3(-4.8, 0.52, -3.2), Color("3a4a8a"), false)     # blanket
	_box(r, Vector3(1.0, 0.16, 0.45), Vector3(-4.8, 0.66, -4.0), Color("e8e8f0"), false)    # pillow
	_box(r, Vector3(0.5, 0.55, 0.45), Vector3(-3.7, 0.27, -4.1), Color("6a4a30"))           # nightstand
	_box(r, Vector3(0.18, 0.3, 0.18), Vector3(-3.7, 0.7, -4.1), Color("ffe0a0"), false, 1.2) # lamp
	_box(r, Vector3(1.4, 0.8, 0.7), Vector3(-2.5, 0.4, -4.0), Color("6a4a30"))              # desk
	_box(r, Vector3(0.7, 0.45, 0.05), Vector3(-2.5, 1.12, -4.25), Color("202028"), false)
	_box(r, Vector3(0.62, 0.36, 0.02), Vector3(-2.5, 1.12, -4.22), Color("5ab0ff"), false, 1.0)   # monitor glow
	_box(r, Vector3(0.5, 0.5, 0.5), Vector3(-2.5, 0.25, -3.3), Color("2a2a30"))             # chair
	_box(r, Vector3(1.0, 1.0, 0.5), Vector3(-5.6, 0.5, 1.5), Color("7a5a3a"))               # dresser
	_box(r, Vector3(0.9, 0.12, 0.7), Vector3(-4.2, 0.06, -0.6), Color("4a5a3a"), false)     # clothes on the floor
	_box(r, Vector3(0.35, 0.08, 0.25), Vector3(-3.6, 0.05, 0.3), Color("e0e0e0"), false)    # sneakers
	_box(r, Vector3(2.2, 0.02, 1.6), Vector3(-3.8, 0.01, -1.6), Color("2a6a8a"), false)     # rug
	_box(r, Vector3(1.2, 0.9, 0.04), Vector3(-4.8, 1.9, -4.43), Color("f0e8d0"), false)     # poster
	_label(r, "HOLLOWBROOK\nHAWKS", Vector3(-4.8, 1.9, -4.36), 40, Color("c83030"))
	_box(r, Vector3(0.8, 1.0, 0.04), Vector3(-5.93, 1.7, 2.6), Color("1a1a2a"), false)     # game poster
	_label(r, "SPACE\nRAIDERS 3", Vector3(-5.86, 1.7, 2.6), 30, Color("ffd040"), PI * 0.5)
	var pack := _box(r, Vector3(0.4, 0.45, 0.25), Vector3(-2.0, 1.02, -4.0), Color("2a6a4a"), false)
	_usable(r, Vector3(-2.0, 0.9, -3.6), "E  Grab your backpack", func():
		pack.visible = false
		_check("pack", "Got your backpack."))
	# ---- living room
	_box(r, Vector3(4.0, 0.02, 3.0), Vector3(1.8, 0.01, -1.6), Color("8a3a3a"), false)      # rug
	_box(r, Vector3(2.4, 0.45, 0.9), Vector3(1.8, 0.22, -0.4), Color("6a4a6a"))             # couch
	_box(r, Vector3(2.4, 0.5, 0.25), Vector3(1.8, 0.7, -0.0), Color("5a3a5a"), false)       # couch back
	for cx in [0.75, 2.85]:
		_box(r, Vector3(0.3, 0.55, 0.9), Vector3(cx, 0.4, -0.4), Color("5a3a5a"), false)    # arms
	_box(r, Vector3(1.2, 0.4, 0.6), Vector3(1.8, 0.2, -1.8), Color("7a5a3a"))               # coffee table
	_box(r, Vector3(0.3, 0.1, 0.2), Vector3(1.6, 0.45, -1.8), Color("202020"), false)       # remote
	_box(r, Vector3(1.8, 0.5, 0.5), Vector3(1.8, 0.25, -4.1), Color("5a4030"))              # TV stand
	_box(r, Vector3(1.8, 1.0, 0.1), Vector3(1.8, 1.35, -4.2), Color("101014"), false)       # TV
	_tv(r, Vector3(1.8, 1.35, -4.14), Vector2(1.66, 0.86))
	_box(r, Vector3(1.0, 2.0, 0.4), Vector3(-0.8, 1.0, -4.2), Color("6a4a30"))              # bookshelf
	for i in 8:
		_box(r, Vector3(0.1, 0.32, 0.25), Vector3(-1.2 + i * 0.11, 0.62 + (i % 2) * 0.7, -4.05),
			[Color("a03030"), Color("3050a0"), Color("d0a030"), Color("308050")][i % 4], false)
	_box(r, Vector3(0.35, 0.4, 0.35), Vector3(-0.9, 0.2, 3.9), Color("8a5a3a"))             # plant pot
	_box(r, Vector3(0.6, 0.7, 0.6), Vector3(-0.9, 0.75, 3.9), Color("3a7a3a"), false)
	_box(r, Vector3(0.08, 1.6, 0.08), Vector3(3.6, 0.8, -0.2), Color("2a2a2a"), false)     # floor lamp
	_box(r, Vector3(0.4, 0.3, 0.4), Vector3(3.6, 1.7, -0.2), Color("ffe8c0"), false, 1.0)
	for i in 3:   # family photos
		_box(r, Vector3(0.45, 0.35, 0.03), Vector3(-1.42, 1.8 + (i % 2) * 0.3, 1.2 + i * 0.6), Color("d0b070"), false)
		_box(r, Vector3(0.37, 0.27, 0.02), Vector3(-1.4, 1.8 + (i % 2) * 0.3, 1.2 + i * 0.6), Color("8aa0c0"), false)
	# ---- kitchen
	_box(r, Vector3(3.0, 0.95, 0.8), Vector3(4.4, 0.47, -4.0), Color("e8e0d0"))             # counter
	_box(r, Vector3(3.0, 0.06, 0.82), Vector3(4.4, 0.97, -4.0), Color("4a4a50"), false)     # countertop
	_box(r, Vector3(3.0, 0.8, 0.45), Vector3(4.4, 2.2, -4.2), Color("d8d0c0"), false)       # cabinets
	_box(r, Vector3(0.6, 0.05, 0.5), Vector3(4.0, 1.0, -4.0), Color("a0a8b0"), false)       # sink
	_box(r, Vector3(0.7, 0.04, 0.6), Vector3(5.4, 1.0, -4.0), Color("1a1a1a"), false)       # stove top
	_box(r, Vector3(0.12, 0.14, 0.12), Vector3(3.3, 1.07, -3.9), Color("c83a3a"), false)    # Mom's coffee mug
	_box(r, Vector3(0.9, 1.9, 0.8), Vector3(5.4, 0.95, -1.6), Color("dcdcdc"))              # fridge
	_label(r, "Dentist Tues 4pm\nBUY DOG FOOD", Vector3(4.92, 1.3, -1.6), 22, Color("202020"), -PI * 0.5)
	_box(r, Vector3(0.02, 0.5, 0.6), Vector3(4.94, 1.3, -1.6), Color("fff8c0"), false)
	_box(r, Vector3(1.2, 0.06, 0.9), Vector3(4.2, 0.75, 1.2), Color("8a6a46"), false)       # kitchen table
	_box(r, Vector3(0.1, 0.72, 0.1), Vector3(4.2, 0.36, 1.2), Color("6a4a30"))
	for cz in [0.4, 2.0]:
		_box(r, Vector3(0.45, 0.45, 0.45), Vector3(4.2, 0.22, cz), Color("6a4a30"))
	_box(r, Vector3(0.3, 0.02, 0.22), Vector3(4.0, 0.79, 1.3), Color("f4f0e0"), false)     # mail
	# ---- front door corner: shoes, coat hooks, mat
	_box(r, Vector3(1.2, 0.02, 0.7), Vector3(3.0, 0.01, 3.9), Color("6a5a3a"), false)
	_box(r, Vector3(0.9, 0.08, 0.06), Vector3(4.6, 1.7, 4.42), Color("3a2a1a"), false)
	_box(r, Vector3(0.5, 0.8, 0.12), Vector3(4.4, 1.3, 4.36), Color("3a5a8a"), false)       # Mom's jacket
	# Bella's bowl
	_box(r, Vector3(0.4, 0.12, 0.4), Vector3(3.6, 0.06, -2.6), Color("c83030"), false)
	var food := _box(r, Vector3(0.3, 0.05, 0.3), Vector3(3.6, 0.12, -2.6), Color("7a5030"), false)
	food.visible = false
	_usable(r, Vector3(3.6, 0.5, -2.6), "E  Feed Bella", func():
		food.visible = true
		Sfx.ui("eat", -6.0)
		if is_instance_valid(bella):
			bella.eat_at = HOME + Vector3(3.6, 0, -2.1)
			bella.eat_t = 6.0
		_check("feed", "Bella's eating."))
	# Mom at the counter, keys in hand, about to leave for her shift
	_mom = _person(r, "mom", Vector3(3.3, 0, -3.2), "talk")
	_light(r, Vector3(0, 2.7, 0), Color("fff0d8"), 1.3, 10.0)
	_light(r, Vector3(-4, 2.7, -2), Color("ffe8c8"), 0.8, 6.0)
	_door = _usable(r, Vector3(3.0, 1.0, 4.1), "E  Catch the bus", func(): _to_bus())
	_door.enabled = false
	# ---- more of Elijah's room
	_box(r, Vector3(1.4, 1.8, 0.35), Vector3(-3.4, 0.9, 4.25), Color("6a4a30"))            # shelf on the south wall
	for i in 3:
		_box(r, Vector3(1.3, 0.03, 0.3), Vector3(-3.4, 0.5 + i * 0.5, 4.05), Color("4a3020"), false)
	_box(r, Vector3(0.12, 0.3, 0.12), Vector3(-3.8, 1.17, 4.05), Color("e8c040"), false, 0.3)        # little league trophy
	_box(r, Vector3(0.35, 0.22, 0.25), Vector3(-3.0, 1.62, 4.08), Color("ffffff"), false)            # sneaker box
	_box(r, Vector3(0.2, 0.15, 0.03), Vector3(-3.3, 0.6, 4.0), Color("d0b070"), false)               # photo: Elijah + Jordan, age 3
	_box(r, Vector3(0.5, 0.08, 0.3), Vector3(-2.8, 0.84, -3.75), Color("1a1a1a"), false)             # game console
	_box(r, Vector3(0.16, 0.05, 0.1), Vector3(-2.2, 0.83, -3.7), Color("2a2a2a"), false)             # controller
	_box(r, Vector3(0.22, 0.2, 0.08), Vector3(-3.05, 0.92, -4.1), Color("c83030"), false)            # headphones
	_box(r, Vector3(0.3, 0.3, 0.04), Vector3(-3.2, 2.35, -4.42), Color("f0f0f0"), false)             # wall clock
	_box(r, Vector3(0.02, 0.12, 0.02), Vector3(-3.2, 2.38, -4.39), Color("101010"), false)
	_box(r, Vector3(1.2, 1.0, 0.03), Vector3(-1.95, 2.0, -4.43), Color("2a3a6a"), false)            # corkboard + photos
	for i in 5:
		_box(r, Vector3(0.18, 0.13, 0.01), Vector3(-2.4 + (i % 3) * 0.4, 2.2 - (i / 3) * 0.35, -4.41),
			[Color("e8d8b0"), Color("a0c8e8"), Color("e8a0a0")][i % 3], false)
	for i in 9:   # string lights along the top of the wall
		_box(r, Vector3(0.07, 0.07, 0.07), Vector3(-5.6 + i * 0.5, 2.78 - (i % 2) * 0.06, -4.38),
			[Color("ffd080"), Color("ff80a0"), Color("80d0ff")][i % 3], false, 2.0)
	_box(r, Vector3(1.2, 0.18, 0.8), Vector3(-4.7, 0.09, -0.2), Color("8a6a4a"), false)              # Bella's dog bed
	_box(r, Vector3(1.0, 0.1, 0.6), Vector3(-4.7, 0.2, -0.2), Color("c84a4a"), false)
	_box(r, Vector3(0.24, 0.24, 0.24), Vector3(-2.2, 0.12, 1.9), Color("e07020"), false)            # basketball
	_box(r, Vector3(0.5, 0.5, 0.4), Vector3(-5.6, 0.25, 3.6), Color("a09070"))                      # laundry basket
	_box(r, Vector3(0.45, 0.2, 0.35), Vector3(-5.6, 0.55, 3.6), Color("4a6a9a"), false)
	_box(r, Vector3(0.08, 2.1, 1.0), Vector3(-5.9, 1.05, 0.5), Color("e8e0d0"), false)               # closet door
	_box(r, Vector3(0.04, 0.1, 0.04), Vector3(-5.84, 1.0, 0.15), Color("c0c0c0"), false)
	for cz in [-1.95, -0.05]:   # curtains on the side window
		_box(r, Vector3(0.05, 1.5, 0.3), Vector3(-5.88, 1.75, cz), Color("3a4a8a"), false)
	# ---- the front yard and street out the door
	_box(r, Vector3(40, 0.1, 30), Vector3(0, -0.05, 18), Color("5a8a4a"), true)                       # lawn
	_box(r, Vector3(40, 0.12, 4.5), Vector3(0, -0.02, 16), Color("3e3e44"), false)                    # street
	for i in 8:
		_box(r, Vector3(1.6, 0.13, 0.15), Vector3(-17 + i * 5, -0.01, 16), Color("e8d040"), false)    # center line
	_box(r, Vector3(40, 0.14, 1.6), Vector3(0, 0.0, 13), Color("a8a49a"), false)                      # sidewalk
	_box(r, Vector3(1.4, 0.04, 8), Vector3(3.0, 0.0, 8.5), Color("9a988e"), false)                     # front path
	_box(r, Vector3(3.2, 0.05, 5), Vector3(-3.5, 0.0, 9.5), Color("6a6a6e"), false)                    # driveway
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


## A leafy tree: trunk, two branches, three overlapping canopy blobs.
func _tree(parent: Node3D, at: Vector3, h: float) -> void:
	var tr := Color("5a4030")
	_box(parent, Vector3(0.35, h * 0.6, 0.35), at + Vector3(0, h * 0.3, 0), tr, true)
	var br := _box(parent, Vector3(0.14, h * 0.3, 0.14), at + Vector3(0.45, h * 0.55, 0), tr, false)
	br.rotation.z = -0.7
	var br2 := _box(parent, Vector3(0.12, h * 0.25, 0.12), at + Vector3(-0.35, h * 0.62, 0.2), tr, false)
	br2.rotation.z = 0.6
	var g1 := Color("3a6a2e"); var g2 := Color("4a7a34"); var g3 := Color("2e5a26")
	_blob(parent, at + Vector3(0, h * 0.72, 0), Vector3(2.4, 1.9, 2.4) * (h / 5.5), g1)
	_blob(parent, at + Vector3(0.8, h * 0.62, 0.4), Vector3(1.6, 1.3, 1.6) * (h / 5.5), g2)
	_blob(parent, at + Vector3(-0.7, h * 0.66, -0.5), Vector3(1.7, 1.4, 1.7) * (h / 5.5), g3)
	_blob(parent, at + Vector3(0.2, h * 0.9, 0.1), Vector3(1.5, 1.2, 1.5) * (h / 5.5), g2)


func _blob(parent: Node3D, at: Vector3, sz: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.5; sm.height = 1.0; sm.radial_segments = 10; sm.rings = 6
	mi.mesh = sm
	mi.scale = sz
	mi.position = at
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 1.0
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
		_line("Elijah", "Eat up, Bella. I'll be back by four. Don't bark at the mailman.", 3.4)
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
	_person(r, "jordan", Vector3(0.55, 0.35, -0.85), "talk")   # across the aisle
	_person(r, "tyler", Vector3(-3.0, 0.35, 0.7), "idle")
	_person(r, "girl", Vector3(-4.5, 0.35, -0.75), "idle")
	_person(r, "civ", Vector3(4.8, 0.35, 0.9), "idle")    # the driver up front
	# the town sliding past the windows
	_scenery = Node3D.new(); _scenery.position = BUS; add_child(_scenery)
	_box(self, Vector3(400, 0.1, 60), BUS + Vector3(0, -0.05, 0), Color("5a8a4a"), false)
	_box(self, Vector3(400, 0.12, 7), BUS + Vector3(0, 0.0, 0), Color("4a4a4e"), false)
	var cols := [Color("8aa0ae"), Color("b8ac90"), Color("8a9a7c"), Color("b4b0a8"), Color("a88a7c")]
	for i in 26:
		var x := -40.0 - i * 13.0
		for side in [-1, 1]:
			var hz: float = side * randf_range(11.0, 14.0)
			_box(_scenery, Vector3(7, 3.4, 6), Vector3(x + randf_range(-2, 2), 1.7, hz), cols[randi() % cols.size()], false)
			var tree := _box(_scenery, Vector3(1.6, 3.0, 1.6), Vector3(x + 5.5, 2.6, side * 6.2), Color("3a6a3a"), false)
			tree.rotation.y = randf()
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
	[0.5, "sub", "Jordan", "Bro. You look like you slept in a dryer."],
	[3.6, "sub", "Elijah", "Bella woke me up at five. She was barking at the window. At nothing."],
	[7.6, "look", "", "-0.2"],
	[7.8, "sub", "Jordan", "Nothing? Or SOMETHING? Dogs know stuff, bro. Dogs see ghosts."],
	[11.6, "sub", "Elijah", "She barks at the vacuum, Jordan."],
	[14.0, "look", "", "-0.3"],
	[14.2, "ambulance", "", ""],
	[15.0, "sub", "Jordan", "That's like the fourth ambulance I seen this morning."],
	[18.4, "sub", "Elijah", "My mom got called in early. She said half the town called 911 last night."],
	[22.4, "look", "", "0.0"],
	[22.4, "cough", "", ""],
	[22.6, "caption", "", "(somebody in the back won't stop coughing)"],
	[23.9, "cough", "", ""],
	[25.0, "cough", "", ""],
	[25.4, "look", "", "2.4"],
	[25.6, "sub", "Jordan", "Ayo! Cover your mouth back there! ...Nasty."],
	[28.6, "look", "", "-0.2"],
	[28.8, "sub", "Jordan", "If I catch this flu I'm staying home for a WHOLE week."],
	[31.8, "sub", "Elijah", "You'd stay home a whole week anyway."],
	[34.2, "sub", "Jordan", "...Facts."],
	[36.4, "sub", "Jordan", "Oh - Ava made you a card. It's a dog. Or a horse. She said it's Bella."],
	[40.4, "sub", "Elijah", "Tell her it's going on the fridge."],
	[43.0, "sub", "Jordan", "Ben drew one too. It's just a circle. He says it's you. Honestly? Accurate."],
	[47.4, "end", "", ""],
]


func _to_bus() -> void:
	_door.enabled = false
	Sfx.ui("door_open", -4.0)
	await _fade_out()
	_line("", "", 0.0)
	_q.clear()
	_sub.say("", "")
	bella.queue_free()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.visible = false
	cam.current = true
	cam.position = BUS + Vector3(0.6, 1.5, 0.55)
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
			_box(r, Vector3(0.75, 2.0, 0.4), Vector3(lx, 1.0, z), Color("3a5a9a") if i % 2 else Color("34528c"))
			_box(r, Vector3(0.6, 0.06, 0.02), Vector3(lx, 1.6, z + (0.22 if z < 0 else -0.22)), Color("202830"), false)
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
	_box(r, Vector3(1.4, 0.6, 0.02), Vector3(-6, 2.55, -2.06), Color("f8f0d8"), false)
	_label(r, "FLU SEASON!\nWash your hands\nCover your cough", Vector3(-6, 2.55, -1.98), 30, Color("c02020"))
	_box(r, Vector3(1.6, 0.5, 0.02), Vector3(-11, 2.6, 2.06), Color("2a6a3a"), false)
	_label(r, "HOMECOMING\nFRI 7PM", Vector3(-11, 2.6, 1.98), 30, Color("f0f0f0"), PI)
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
	_line("Jordan", "Aight, I'm going to the bathroom. Don't tell nobody I'm scared of the nurse.", 3.8)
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
	_room(r, Vector3(20, 3.6, 16), Vector3.ZERO, Color("e0d8c0"), Color("c8c0b0"))
	for i in 10:
		_box(r, Vector3(2.0, 0.01, 16), Vector3(-9 + i * 2.0, 0.005, 0), Color("b8b0a0") if i % 2 else Color("d0c8b8"), false)
	# windows down the west wall
	for wz in [-4.0, 0.0, 4.0]:
		_box(r, Vector3(0.05, 1.4, 2.4), Vector3(-9.9, 2.0, wz), Color("cfe6ff"), false, 0.9)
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
		_box(r, Vector3(0.08, 0.14, 0.08), Vector3(-0.6 + k * 0.8, 0.9, 1.35), Color("f0f0f0"), false)
	_box(r, Vector3(0.45, 0.04, 0.32), Vector3(-4.4, 0.82, 1.3), Color("c86a3a"), false)
	# serving line along the north wall, lunch lady behind it
	_box(r, Vector3(7.0, 1.0, 0.9), Vector3(0, 0.5, -6.6), Color("a8a8b0"))
	_box(r, Vector3(7.0, 0.05, 1.0), Vector3(0, 1.02, -6.6), Color("d8d8e0"), false)
	_box(r, Vector3(7.0, 0.04, 0.6), Vector3(0, 1.6, -6.4), Color("e8f4ff"), false, 0.3)   # sneeze guard
	for k in 5:
		_box(r, Vector3(1.0, 0.1, 0.6), Vector3(-2.6 + k * 1.3, 1.06, -6.7), Color("e0a050") if k % 2 else Color("8a6a40"), false)
	_person(r, "lunch", Vector3(-1.0, 0, -7.5), "idle")
	_box(r, Vector3(20, 2.0, 0.1), Vector3(0, 1.0, -7.92), Color("d0e0d0"), false)         # tiled back wall
	_box(r, Vector3(6.0, 0.6, 0.03), Vector3(0, 2.6, -7.88), Color("f0f0e0"), false)
	_label(r, "MYSTERY MEAT THURSDAY", Vector3(0, 2.6, -7.78), 48, Color("2a5a2a"))
	_box(r, Vector3(0.9, 1.9, 0.7), Vector3(8.6, 0.95, -6.8), Color("3060a0"))             # vending machine
	_box(r, Vector3(0.7, 1.2, 0.02), Vector3(8.6, 1.2, -6.44), Color("a0d0ff"), false, 0.6)
	_box(r, Vector3(0.6, 0.9, 0.6), Vector3(7.0, 0.45, 7.2), Color("3a6a3a"))              # trash bins
	_box(r, Vector3(0.6, 0.9, 0.6), Vector3(7.8, 0.45, 7.2), Color("3a3a8a"))
	for i in 3:
		_light(r, Vector3(-6 + i * 6, 3.3, 0), Color("fff8e8"), 1.2, 12.0)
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
	[0.6, "sub", "Jordan", "Mystery meat Thursday. Best day of the week."],
	[3.6, "look", "", "2.85"],
	[3.8, "sub", "Mina", "That's not meat. I've SEEN meat."],
	[6.8, "look", "", "4.4"],
	[7.0, "sub", "Anna", "...Half the tables are empty."],
	[9.6, "look", "", "3.35"],
	[9.8, "sub", "Jordan", "'Cause everybody's sick. More fries for us. Elijah, you eating those?"],
	[13.4, "sub", "Elijah", "Touch my fries and you're getting sick too."],
	[16.4, "look", "", "2.05"],
	[15.2, "cough", "", ""],
	[16.0, "cough", "", ""],
	[16.6, "collapse", "", ""],
	[17.6, "cough", "", ""],
	[18.9, "cough", "", ""],
	[17.0, "caption", "", "(a kid at the next table starts coughing... and doesn't stop)"],
	[20.0, "teacher", "", ""],
	[20.4, "sub", "Elijah", "Yo... is he okay?"],
	[23.0, "sub", "Mina", "The nurse's office has been full since first period. They keep sending kids home."],
	[27.2, "look", "", "3.35"],
	[27.4, "sub", "Anna", "...That's what my mom said. It's not the flu."],
	[30.8, "bell", "", ""],
	[31.2, "sub", "Jordan", "Aight, aight, don't make it weird. 5th period - Ms. Carter's free period. NAP TIME."],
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
	_to_bus(); await w.call(8.0)
	_t = 14.5; await w.call(5.0)
	_end_cut(); await w.call(5.0)
	player.global_position = HALL + Vector3(4.5, 0.2, -0.2); player.yaw = PI * 0.5; await w.call(5.0)
	player.yaw = -PI * 0.5; await w.call(4.0)
	_check("mina", ""); _check("anna", ""); _to_lunch(); await w.call(8.0)
	_t = 18.5; await w.call(5.0)
	_end_cut()


func _process(delta: float) -> void:
	_bars_k = move_toward(_bars_k, 1.0 if _stage in ["bus", "lunch"] else 0.0, delta * 2.0)
	Cine.set_bars(_bars, _bars_k)
	_skip_lbl.visible = _stage in ["bus", "lunch"]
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
		_line("Elijah", "Bella, you hear that? Stay inside today. For real.", 3.0)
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
	if not _stage in ["bus", "lunch"]:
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
	if _stage == "bus":
		_stage = "to_hall"
		_sub.say("", "")
		_to_hall()
	elif _stage == "lunch":
		_stage = "done"
		_finish()


func _finish() -> void:
	Game.calm = false
	Engine.set_meta("to_class", true)
	get_tree().change_scene_to_file("res://scenes/Intro.tscn")


func _input(e: InputEvent) -> void:
	if not _stage in ["bus", "lunch"]:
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
