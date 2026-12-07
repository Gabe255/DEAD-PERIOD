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
var _door: Usable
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
	_go_home()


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
	# bedroom wall with a doorway
	_box(r, Vector3(0.15, 3, 3.3), Vector3(-1.5, 1.5, -2.85), Color("c8b8e0"))
	_box(r, Vector3(0.15, 3, 3.3), Vector3(-1.5, 1.5, 2.85), Color("c8b8e0"))
	_box(r, Vector3(0.15, 0.7, 2.4), Vector3(-1.5, 2.65, 0), Color("c8b8e0"))
	_box(r, Vector3(1.6, 0.5, 2.2), Vector3(-4.8, 0.25, -3.2), Color("3a4a8a"))            # bed
	_box(r, Vector3(1.6, 0.2, 0.6), Vector3(-4.8, 0.6, -4.0), Color("e8e8f0"), false)     # pillow
	_box(r, Vector3(1.4, 0.8, 0.7), Vector3(-2.5, 0.4, -4.0), Color("6a4a30"))            # desk
	_box(r, Vector3(0.5, 0.4, 0.05), Vector3(-2.5, 1.2, -4.2), Color("202028"), false, 0.0) # monitor
	_label(r, "HOLLOWBROOK\nHAWKS", Vector3(-4.8, 1.9, -4.42), 40, Color("c83030"))          # poster
	_box(r, Vector3(1.2, 0.9, 0.04), Vector3(-4.8, 1.9, -4.44), Color("f0e8d0"), false)
	var pack := _box(r, Vector3(0.4, 0.45, 0.25), Vector3(-2.2, 1.02, -4.0), Color("2a6a4a"), false)
	_usable(r, Vector3(-2.2, 0.9, -3.6), "E  Grab your backpack", func():
		pack.visible = false
		_check("pack", "Got your backpack."))
	# living room: couch, TV with the news on, kitchen counter, Bella's bowl
	_box(r, Vector3(2.4, 0.8, 0.9), Vector3(1.8, 0.4, -0.6), Color("6a4a6a"))
	_box(r, Vector3(1.8, 1.0, 0.1), Vector3(1.8, 1.4, -4.38), Color("101014"))
	_box(r, Vector3(1.6, 0.85, 0.02), Vector3(1.8, 1.4, -4.32), Color("4a6aa8"), false, 0.9)
	_label(r, "BREAKING NEWS\n\"Hollowbrook flu\"\ncases rising", Vector3(1.8, 1.4, -4.3), 28, Color("ffffff"))
	_box(r, Vector3(1.8, 0.5, 0.5), Vector3(1.8, 0.25, -4.1), Color("5a4030"))
	_box(r, Vector3(3.0, 0.95, 0.8), Vector3(4.4, 0.47, -4.0), Color("e8e0d0"))             # counter
	_box(r, Vector3(0.9, 1.9, 0.8), Vector3(5.4, 0.95, -1.6), Color("dcdcdc"))              # fridge
	_label(r, "Dentist Tues 4pm\nBUY DOG FOOD", Vector3(4.98, 1.3, -1.6), 22, Color("202020"), -PI * 0.5)
	var bowl := _box(r, Vector3(0.4, 0.12, 0.4), Vector3(3.6, 0.06, -2.6), Color("c83030"), false)
	var food := _box(r, Vector3(0.3, 0.05, 0.3), Vector3(3.6, 0.12, -2.6), Color("7a5030"), false)
	food.visible = false
	_usable(r, Vector3(3.6, 0.5, -2.6), "E  Feed Bella", func():
		food.visible = true
		Sfx.ui("eat", -6.0)
		_check("feed", "Bella's eating."))
	bowl.name = "Bowl"
	_light(r, Vector3(0, 2.7, 0), Color("fff0d8"), 1.3, 10.0)
	_light(r, Vector3(-4, 2.7, -2), Color("ffe8c8"), 0.8, 6.0)
	_door = _usable(r, Vector3(3.0, 1.0, 4.1), "E  Catch the bus", func(): _to_bus())
	_door.enabled = false
	# the front lawn through the doorway
	_box(r, Vector3(30, 0.1, 12), Vector3(0, -0.05, 11), Color("5a8a4a"), true)
	_box(r, Vector3(30, 0.12, 3), Vector3(0, -0.02, 13), Color("4a4a4e"), false)


func _go_home() -> void:
	_stage = "home"
	cam.current = false
	player.cam.current = true
	_goal_text()
	_line("Mom", "Elijah! Get UP. Bus is in ten minutes!", 3.0)
	_line("Elijah", "...I'm up. I'm up.", 2.2)
	_line("Mom", "They called me in early - the phones at dispatch haven't stopped since midnight. Everybody's sick.", 4.6)
	_line("Mom", "Feed Bella. Don't miss the bus. Love you!", 3.0)
	_line("", "", 0.5)
	_fade_in()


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
	_person(r, "jordan", Vector3(0.55, -0.1, -0.85), "talk")   # across the aisle, sunk into the seat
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
	_ambulance = Node3D.new(); _ambulance.position = BUS + Vector3(60, 0, -3.2); add_child(_ambulance)
	_box(_ambulance, Vector3(5.5, 2.4, 2.2), Vector3(0, 1.4, 0), Color("f0f0f0"), false)
	_box(_ambulance, Vector3(5.52, 0.35, 2.22), Vector3(0, 1.2, 0), Color("d82020"), false)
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
	[22.6, "caption", "", "(somebody in the back won't stop coughing)"],
	[25.4, "look", "", "2.4"],
	[25.6, "sub", "Jordan", "Ayo! Cover your mouth back there! ...Nasty."],
	[28.6, "look", "", "-0.2"],
	[28.8, "sub", "Jordan", "If I catch this flu I'm staying home for a WHOLE week."],
	[31.8, "sub", "Elijah", "You'd stay home a whole week anyway."],
	[34.2, "sub", "Jordan", "...Facts."],
	[36.6, "end", "", ""],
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
	_room(r, Vector3(32, 3.2, 5), Vector3.ZERO, Color("d8d4c8"), Color("b8b0a0"), [["e", 0.0, 2.2]])
	for i in 18:
		for z in [-2.25, 2.25]:
			if absf(-13.5 + i * 1.6 - 4.0) < 1.2 and z > 0:
				continue   # Anna's bench
			_box(r, Vector3(0.75, 2.0, 0.4), Vector3(-13.5 + i * 1.6, 1.0, z), Color("3a5a9a") if i % 2 else Color("34528c"))
			_box(r, Vector3(0.6, 0.06, 0.02), Vector3(-13.5 + i * 1.6, 1.6, z + (0.21 if z < 0 else -0.21)), Color("202830"), false)
	_box(r, Vector3(1.8, 0.45, 0.5), Vector3(4.0, 0.22, 2.0), Color("7a5a3a"))             # bench
	_label(r, "FLU SEASON!\nWash your hands\nCover your cough", Vector3(-6, 2.55, -2.02), 30, Color("c02020"))
	_box(r, Vector3(1.4, 0.6, 0.02), Vector3(-6, 2.55, -2.04), Color("f8f0d8"), false)
	_label(r, "NURSE", Vector3(9, 2.45, 2.0), 36, Color("2040a0"), PI)
	_label(r, "CAFETERIA ->", Vector3(13.5, 2.6, -2.02), 36, Color("2a2a2a"))
	for i in 4:
		_light(r, Vector3(-12 + i * 8, 2.9, 0), Color("f4f8ff"), 1.0, 9.0)
	# kids everywhere; a couple of them look really sick
	_person(r, "student", Vector3(-9, 0, -1.3), "talk")
	_person(r, "girl", Vector3(-8.2, 0, -1.4), "idle")
	_person(r, "tyler", Vector3(-2, 0, 1.4), "idle")
	_person(r, "civ", Vector3(9.6, 0, 1.5), "idle")       # teacher by the nurse's office
	var sick := _person(r, "student", Vector3(8.4, -0.3, 1.8), "idle")
	sick.rotation.z = 0.25
	var mina := _person(r, "mina", Vector3(6.0, 0, -1.6), "talk")
	var anna := _person(r, "anna", Vector3(4.0, 0, 1.8), "idle")
	_usable(r, mina.position + Vector3(0, 1, 0.6), "E  Talk to Mina", func(): _talk_mina())
	_usable(r, anna.position + Vector3(0, 1, -0.6), "E  Talk to Anna", func(): _talk_anna())
	_caf_door = _usable(r, Vector3(15.4, 1.0, 0), "E  Go to lunch", func(): _to_lunch())
	_caf_door.enabled = false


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
	for tx in [-5.0, 0.0, 5.0]:
		for tz in [-4.0, 1.0, 5.0]:
			_box(r, Vector3(3.2, 0.1, 1.2), Vector3(tx, 0.75, tz), Color("d8d0c8"), false)
			_box(r, Vector3(0.2, 0.7, 0.2), Vector3(tx, 0.35, tz), Color("8a8a90"), false)
			for bz in [-0.85, 0.85]:
				_box(r, Vector3(3.0, 0.08, 0.35), Vector3(tx, 0.45, tz + bz), Color("3a5a9a"), false)
	for i in 3:
		_light(r, Vector3(-6 + i * 6, 3.3, 0), Color("fff8e8"), 1.2, 12.0)
	_label(r, "MYSTERY MEAT THURSDAY", Vector3(0, 2.6, -7.9), 48, Color("2a5a2a"))
	# the crew at the table in the middle
	_person(r, "jordan", Vector3(0.6, -0.3, 1.95), "talk")
	_person(r, "mina", Vector3(-0.6, -0.4, 1.95), "idle")
	_person(r, "anna", Vector3(1.3, -0.4, 0.05), "idle")
	# a couple of kids at the next table; one of them isn't okay
	_person(r, "girl", Vector3(-5.6, -0.35, 1.9), "idle")
	_collapse_kid = _person(r, "tyler", Vector3(-4.4, -0.3, 1.9), "idle")
	_teacher = _person(r, "civ", Vector3(-9.0, 0, -5.0), "walk")
	_teacher.visible = false
	for k in 3:
		_box(r, Vector3(0.4, 0.05, 0.3), Vector3(-0.6 + k * 0.6, 0.82, 1.0), Color("e8e8e8"), false)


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
	[16.6, "collapse", "", ""],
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


func _process(delta: float) -> void:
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
		var to := (CAF + Vector3(-4.4, 0, 1.0)) - _teacher.global_position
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
				tw.tween_property(_collapse_kid, "rotation:z", 1.4, 0.8)
				tw.parallel().tween_property(_collapse_kid, "position:y", -0.75, 0.8)
				Sfx.ui("hurt", -8.0)
			"teacher": _teacher.visible = true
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
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
