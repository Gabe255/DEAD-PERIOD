class_name House
extends Node3D
## A little suburban house you can break into: kick the front door in (E), loot what's inside.
## Kicking is loud - zombies nearby come to check it out. Sometimes one is already inside.

const SIDING := [Color("8aa0ae"), Color("b8ac90"), Color("8a9a7c"), Color("b4b0a8"), Color("a88a7c")]
var W := 8.0     # width (x)
var D := 7.0     # depth (z), front door faces +z
const WALL_H := 3.0
var world: Node
var door: StaticBody3D
var broken := false
var store := false      # the gas station shop: flat roof, shelves, more supplies, no zombie inside
var store_name := "MART"
var band := Color("c03028")
var home := false       # Elijah's house: door unlocked, no zombie, Mom's note
var door_hp := 60.0     # guns can blow the door open: one shotgun blast, a few pistol shots
var _wall_mat: StandardMaterial3D
var dx := 0.0          # front door offset along x
var wrecked := false    # kicked flat: can't be shut again
var _was_opened := false
var barricaded := false
var _door_xf: Transform3D
var _boards: Node3D
var owner_name := ""    # a camp survivor's old house: their family photo is inside
var powered := false     # still on the grid: lit windows and an armed alarm, until you flip the breaker
var _alarm_armed := false
var _glow: Array = []
var _alarm_p: AudioStreamPlayer3D
var size := Vector2.ZERO   # custom footprint (W, D): the supermarket, trailers


func _ready() -> void:
	add_to_group("houses")
	if store:
		W = 7.0; D = 5.0
	if size != Vector2.ZERO:
		W = size.x; D = size.y
	if home:   # Elijah's house: same size and layout as the opening (HomeSet)
		W = HomeSet.W; D = HomeSet.D; dx = HomeSet.DOOR_X
	_wall_mat = StandardMaterial3D.new()
	_wall_mat.albedo_color = Color("a8a49a") if store else SIDING[randi() % SIDING.size()]
	_wall_mat.roughness = 0.95
	var body := StaticBody3D.new()
	body.collision_layer = 1
	add_child(body)
	var hx := W * 0.5; var hz := D * 0.5; var t := 0.2
	var dw := 1.4   # door gap
	_piece(body, Vector3(W, 0.15, D), Vector3(0, 0.075, 0), Color("8a6a4a"), "planks")             # floor
	_piece(body, Vector3(t, WALL_H, D), Vector3(-hx, WALL_H * 0.5, 0), _wall_mat.albedo_color, "siding")
	_piece(body, Vector3(t, WALL_H, D), Vector3(hx, WALL_H * 0.5, 0), _wall_mat.albedo_color, "siding")
	_piece(body, Vector3(W, WALL_H, t), Vector3(0, WALL_H * 0.5, -hz), _wall_mat.albedo_color, "siding")
	var sl := hx + dx - dw * 0.5; var sr := hx - dx - dw * 0.5
	_piece(body, Vector3(sl, WALL_H, t), Vector3(-hx + sl * 0.5, WALL_H * 0.5, hz), _wall_mat.albedo_color, "siding")
	_piece(body, Vector3(sr, WALL_H, t), Vector3(hx - sr * 0.5, WALL_H * 0.5, hz), _wall_mat.albedo_color, "siding")
	_piece(body, Vector3(dw, WALL_H - 2.2, t), Vector3(dx, 2.2 + (WALL_H - 2.2) * 0.5, hz), _wall_mat.albedo_color, "siding")
	_piece(body, Vector3(2.4, 0.2, 1.6), Vector3(dx, 0.1, hz + 0.9), Color("9a9a96"))               # porch step
	powered = not store and not home and randf() < 0.35
	_alarm_armed = powered
	# windows (some boarded up)
	for wx in ([-2.2] if store else ([-3.6, 0.2] if home else [-2.6, 2.6])):
		var pane := _piece(null, Vector3(1.3, 1.0, 0.06), Vector3(wx, 1.6, hz + 0.11), Color("3a4a62"))
		if powered:
			_glow.append(pane)
		if randf() < 0.5:
			_piece(null, Vector3(1.5, 0.16, 0.08), Vector3(wx, 1.6, hz + 0.15), Color("7a5a3a"))
	_piece(null, Vector3(0.06, 1.0, 1.3), Vector3(-hx - 0.11, 1.6, 0), Color("3a4a62"))
	_piece(null, Vector3(0.06, 1.0, 1.3), Vector3(hx + 0.11, 1.6, 0), Color("3a4a62"))
	if store:
		_piece(null, Vector3(W + 0.6, 0.35, D + 0.6), Vector3(0, WALL_H + 0.17, 0), Color("6a6660"))   # flat roof
		_piece(null, Vector3(W, 0.5, 0.1), Vector3(0, WALL_H - 0.35, hz + 0.12), band)    # color band
		var sg := Label3D.new()
		sg.text = store_name
		sg.font_size = 48; sg.outline_size = 8; sg.pixel_size = 0.006
		sg.modulate = Color("ffe8c0"); sg.outline_modulate = Color("401008")
		sg.position = Vector3(0, WALL_H - 0.35, hz + 0.2)
		add_child(sg)
		_piece(body, Vector3(W, 0.12, D), Vector3(0, WALL_H, 0), Color("d8d0c0"))    # ceiling
	else:
		_gable_roof()
		_piece(body, Vector3(W, 0.12, D), Vector3(0, WALL_H, 0), Color("d8d0c0"))    # ceiling
	_make_door(dw, hz)
	if powered:
		_power_on(hx)
	if store and size != Vector2.ZERO:
		# a real supermarket: aisles of shelves, checkout counters by the door, a cooler wall at the back
		var x0 := -hx + 2.0
		while x0 < hx - 3.0:
			_piece(body, Vector3(0.7, 1.6, D - 5.0), Vector3(x0, 0.8, -0.8), Color("8a8a90"))
			for k in 6:   # stuff on the shelves
				var cc: Color = [Color("c84a3a"), Color("e0c040"), Color("3a7ac0"), Color("40a060"), Color("e88a30")][(k + int(x0)) % 5]
				_piece(null, Vector3(0.74, 0.22, 0.5), Vector3(x0, 0.45 + (k % 3) * 0.5, -0.8 - D * 0.3 + (k / 3) * D * 0.4), cc)
			x0 += 2.8
		for k in 2:
			_piece(body, Vector3(1.6, 1.0, 0.6), Vector3(hx - 2.2 - k * 2.4, 0.5, hz - 1.6), Color("6a5a4a"))
		_piece(body, Vector3(W - 1.0, 2.0, 0.6), Vector3(0, 1.0, -hz + 0.5), Color("b8c8d0"))   # coolers
	elif store:
		# shelves + counter
		for sx in [-2.0, 0.4]:
			_piece(body, Vector3(0.6, 1.5, 2.6), Vector3(sx, 0.75, -0.6), Color("8a8a90"))
		_piece(body, Vector3(1.8, 1.0, 0.7), Vector3(2.4, 0.5, 1.2), Color("6a5a4a"))
	elif home:
		var inside := Node3D.new(); inside.position.y = 0.15; add_child(inside)
		for wall in [[Vector3(0.02, WALL_H, D - 0.4), Vector3(-hx + 0.11, 0, 0)], [Vector3(0.02, WALL_H, D - 0.4), Vector3(hx - 0.11, 0, 0)],
				[Vector3(W - 0.4, WALL_H, 0.02), Vector3(0, 0, -hz + 0.11)], [Vector3(W - 0.4, WALL_H, 0.02), Vector3(0, 0, hz - 0.11)]]:
			_piece(null, wall[0], wall[1] + Vector3(0, WALL_H * 0.5 - 0.15, 0), Color("d8c8a8"))   # painted inside
		HomeSet.build(inside, true)
		var l := OmniLight3D.new(); l.position = Vector3(0, 2.6, 0); l.light_color = Color("ffe8c8")
		l.light_energy = 0.7; l.omni_range = 9.0; inside.add_child(l)
	else:
		_interior(body)


func _gable_roof() -> void:
	var roof := MeshInstance3D.new()
	var pr := PrismMesh.new(); pr.size = Vector3(W + 1.0, 2.0, D + 1.0)
	roof.mesh = pr
	var rm := StandardMaterial3D.new(); rm.albedo_color = Color("5a4a44").lerp(Color("4a4a56"), randf())
	Tex.apply(rm, "shingles", 0.9)
	roof.material_override = rm
	roof.position.y = WALL_H + 1.0
	add_child(roof)


func _make_door(dw: float, hz: float) -> void:
	# the front door: a solid slab until you kick it in (or shoot it open)
	door = StaticBody3D.new()
	door.set_meta("house", self)
	door.collision_layer = 1
	door.position = Vector3(dx, 1.1, hz)
	add_child(door)
	_door_xf = door.transform
	_piece(door, Vector3(dw - 0.1, 2.2, 0.12), Vector3.ZERO, Color("6a4428"), "planks")
	var knob := _piece(null, Vector3(0.1, 0.1, 0.1), Vector3(0.45, 0, 0.1), Color("d8b860"))
	knob.reparent(door, false)
	var dn := Node3D.new()
	dn.set_script(load("res://scripts/HouseDoor.gd"))
	dn.set("house", self)
	dn.position = Vector3(dx, 0.0, hz + 0.9)
	add_child(dn)


func stock() -> void:
	# called after the house is placed in the world
	var spots := [Vector3(-1.6, 0.2, -1.6), Vector3(1.2, 0.2, -1.8), Vector3(0.6, 0.2, 2.4), Vector3(-1.0, 0.2, 0.8)]
	if store:
		spots = [Vector3(-2.9, 0.2, 1.4), Vector3(-0.8, 0.2, -1.6), Vector3(1.6, 0.2, -1.6), Vector3(2.6, 0.2, -1.2)]
	if size != Vector2.ZERO:
		spots = []
		for k in 8:
			spots.append(Vector3(randf_range(-W * 0.5 + 1.0, W * 0.5 - 1.0), 0.2, randf_range(-D * 0.5 + 1.5, D * 0.5 - 1.5)))
	spots.shuffle()
	var n := (randi() % 2 + (1 if randf() < 0.3 * Game.loot_mult() else 0)) if not home else 0
	if store:
		n = 3 if size == Vector2.ZERO else 6
	for i in n:
		Loot.place(get_parent(), to_global(spots[i]), "box")
	if randf() < 0.45:
		var m: String = ["bat", "bat", "crowbar", "machete", "knife", "knife"][randi() % 6]
		Loot.place(get_parent(), to_global(spots[n % spots.size()]), "melee:" + m)
	if not store and not home and randf() < [0.2, 0.35, 0.55][Game.difficulty]:
		var z = Zombie3D.new().setup("walker")
		get_parent().add_child(z)
		z.global_position = to_global(Vector3(0, 0.5, -1.0))


## A bullet hit the door. Enough damage and it bursts open.
func shoot_door(dmg: float, by: Node) -> void:
	if broken:
		return
	door_hp -= dmg
	Fx.burst(get_parent(), door.global_position + Vector3(randf_range(-0.4, 0.4), randf_range(-0.6, 0.6), 0).rotated(Vector3.UP, global_rotation.y), Color("7a5a3a"), 5, 3.0)
	if door_hp <= 0.0:
		kick_in(by, true)
	else:
		Sfx.play("creak", door.global_position, -4.0)


## Unlocked: swing the door open quietly (your own house).
func open_door() -> void:
	broken = true
	door.collision_layer = 0
	door.transform = _door_xf
	door.rotation.y = -1.4
	door.position += Vector3(-0.6, 0, 0.6)


## Quietly swing it open (pried, or just unlatched from inside).
func swing_open() -> void:
	Sfx.play("creak", door.global_position, -8.0)
	open_door()
	_trip_alarm()
	if _boards:
		_boards.queue_free()
		_boards = null
	barricaded = false


## Shut it behind you. Zombies have to bash through now.
func close_door() -> void:
	if wrecked:
		return
	broken = false
	door.transform = _door_xf
	door.collision_layer = 1
	door_hp = 45.0
	Sfx.play("knock", door.global_position, -6.0)


func barricade() -> void:
	if broken or barricaded or Game.count("scrap") < 2:
		return
	Game.add_item("scrap", -2)
	barricaded = true
	door_hp += 110.0
	_boards = Node3D.new()
	add_child(_boards)
	for i in 3:
		var b := _piece(_boards, Vector3(1.6, 0.16, 0.06), Vector3(dx, 0.7 + i * 0.55, D * 0.5 - 0.16), Color("8a6a46"), "planks")
		b.rotation.z = [0.25, -0.2, 0.1][i]
	Sfx.play("kick", door.global_position, -2.0)
	Game.stat("barricades", 1)


## A zombie throws itself at the closed door.
func bash(dmg: float) -> void:
	if broken:
		return
	door_hp -= dmg
	Sfx.play("knock", door.global_position, 2.0)
	if _boards and door_hp < 60.0 and _boards.get_child_count() > 1:
		_boards.get_child(0).queue_free()
	if door_hp <= 0.0:
		if _boards:
			_boards.queue_free()
			_boards = null
		barricaded = false
		kick_in(null)


func inside(pos: Vector3) -> bool:
	var l := to_local(pos)
	return absf(l.x) < W * 0.5 and absf(l.z) < D * 0.5


func kick_in(by: Node, shot := false) -> void:
	if broken:
		return
	broken = true
	wrecked = true
	_trip_alarm()
	door.transform = _door_xf
	Sfx.play("door_kick", door.global_position, 2.0)
	if shot:
		Fx.burst(get_parent(), door.global_position, Color("5a3a20"), 22, 6.0)
	Fx.burst(get_parent(), door.global_position, Color("7a5a3a"), 16, 4.0)
	door.collision_layer = 0
	var tw := door.create_tween()
	tw.tween_property(door, "position", door.position + Vector3(0, -0.95, -0.9), 0.25)
	tw.parallel().tween_property(door, "rotation:x", -PI * 0.5, 0.25)
	if by and by.has_method("shake"):
		by.shake(0.3)
	# noise: zombies close by come looking
	for e in get_tree().get_nodes_in_group("enemies"):
		var ed: float = e.global_position.distance_to(global_position)
		if ed < 12.0 and e.get("ai") == "idle":
			e.set_ai("chase")
		elif ed < 28.0 and e.has_method("distract"):
			e.distract(door.global_position)
	var b = get_tree().current_scene.get("banter")
	if b and randf() < 0.5:
		b.react("house")


func _piece(parent: Node, size: Vector3, pos: Vector3, c: Color, tex := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Tex.box(size)
	mi.material_override = Tex.mat(c, tex, 1.0)
	mi.position = pos
	if parent:
		parent.add_child(mi)
		if parent is StaticBody3D:
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new(); sh.size = size
			cs.shape = sh; cs.position = pos
			parent.add_child(cs)
	else:
		add_child(mi)
	return mi


# ---- inside: a bedroom (back left), a kitchen (back right), a living room up front ----------
const WALLPAPER := [Color("c8b898"), Color("a8b8a0"), Color("b8a8b8"), Color("d0c0a0"), Color("a0b0c0")]
const FABRIC := [Color("6a4a6a"), Color("3a5a7a"), Color("7a3a3a"), Color("4a6a4a"), Color("8a7a5a")]


func _f(size: Vector3, pos: Vector3, c: Color, solid: StaticBody3D = null, tex := "") -> MeshInstance3D:
	return _piece(solid, size, pos + Vector3(0, 0.15, 0), c, tex) if solid else _piece(null, size, pos + Vector3(0, 0.15, 0), c, tex)


## A drawer / cabinet / fridge door that opens (Stash) with things inside to grab.
func _stash(label: String, mover: Node3D, mode: String, amount: float, at: Vector3, spots: Array, n: int, snd := "drawer", kinds: Array = []) -> Stash:
	var st := Stash.new()
	st.label = label; st.mover = mover; st.mode = mode; st.amount = amount; st.sound = snd
	st.position = at + Vector3(0, 0.15, 0)
	add_child(st)
	st.fill(self, spots.map(func(v): return v + Vector3(0, 0.15, 0)), n, kinds)
	for g in st.grabs:
		if g.kind == "note":
			g.note_id = Notes.next_house_note()
	return st


func _interior(body: StaticBody3D) -> void:
	var paper: Color = WALLPAPER[randi() % WALLPAPER.size()]
	var fab: Color = FABRIC[randi() % FABRIC.size()]
	var wood := Color("6a4a30").lerp(Color("8a6a46"), randf())
	var hx := W * 0.5; var hz := D * 0.5
	# painted inside walls (so it's a home, not a shed)
	for w in [[Vector3(0.02, WALL_H - 0.2, D - 0.5), Vector3(-hx + 0.12, 1.4, 0)], [Vector3(0.02, WALL_H - 0.2, D - 0.5), Vector3(hx - 0.12, 1.4, 0)],
			[Vector3(W - 0.5, WALL_H - 0.2, 0.02), Vector3(0, 1.4, -hz + 0.12)]]:
		_f(w[0], w[1], paper)
	# the bedroom wall, with a doorway at the front end
	_f(Vector3(0.12, WALL_H - 0.15, 2.4), Vector3(-0.6, (WALL_H - 0.15) * 0.5, -hz + 1.3), paper.darkened(0.08), body)
	# ---- bedroom
	var bed_c: Color = FABRIC[randi() % FABRIC.size()]
	_f(Vector3(1.4, 0.4, 2.0), Vector3(-2.9, 0.2, -2.3), wood, body)                  # bed frame
	_f(Vector3(1.35, 0.14, 1.9), Vector3(-2.9, 0.47, -2.25), bed_c)                    # blanket
	_f(Vector3(0.9, 0.14, 0.4), Vector3(-2.9, 0.6, -3.05), Color("e8e8f0"))             # pillow
	_f(Vector3(1.4, 0.9, 0.08), Vector3(-2.9, 0.45, -3.3), wood.darkened(0.2))          # headboard
	# nightstand with a drawer
	_f(Vector3(0.5, 0.55, 0.45), Vector3(-1.6, 0.27, -3.0), wood, body)
	var nd := Node3D.new(); nd.position = Vector3(-1.6, 0.55, -2.76); add_child(nd)
	_piece(nd, Vector3(0.44, 0.16, 0.42), Vector3(0, 0, -0.2), wood.lightened(0.1))
	_stash("nightstand", nd, "slide", 0.32, Vector3(-1.6, 0.45, -2.5), [Vector3(-1.6, 0.5, -2.75)], 1, "drawer",
		[["note", 1]] if randf() < 0.3 else [])
	_f(Vector3(0.14, 0.24, 0.14), Vector3(-1.6, 0.67, -3.05), Color("ffe0a0"))          # lamp
	# dresser with two drawers
	_f(Vector3(1.1, 0.9, 0.5), Vector3(-3.4, 0.45, 0.0), wood, body)
	for i in 2:
		var dd := Node3D.new(); dd.position = Vector3(-3.13, 0.28 + i * 0.36, 0.0); dd.rotation.y = PI * 0.5; add_child(dd)
		_piece(dd, Vector3(1.0, 0.28, 0.46), Vector3(0, 0.15, -0.23), wood.lightened(0.08))
		_stash("dresser drawer", dd, "slide", 0.35, Vector3(-2.75, 0.4 + i * 0.36, 0.0), [Vector3(-3.4, 0.35 + i * 0.36, 0.1)], 1 if randf() < 0.75 else 0)
	_f(Vector3(1.6, 0.02, 1.2), Vector3(-2.6, 0.01, -1.0), bed_c.darkened(0.3))         # rug
	_poster_box(Vector3(-2.9, 1.9, -hz + 0.15), Vector2(0.7, 0.9), 0.0)
	# ---- kitchen
	var cab := Color("e0d8c8") if randf() < 0.5 else Color("7a8a6a")
	_f(Vector3(3.2, 0.9, 0.6), Vector3(1.9, 0.45, -hz + 0.45), cab, body)               # counter
	_f(Vector3(3.2, 0.05, 0.62), Vector3(1.9, 0.92, -hz + 0.45), Color("3a3a40"))      # countertop
	_f(Vector3(0.6, 0.05, 0.45), Vector3(1.4, 0.95, -hz + 0.45), Color("a0a8b0"))       # sink
	_f(Vector3(0.6, 0.04, 0.5), Vector3(2.6, 0.95, -hz + 0.45), Color("1a1a1a"))        # stove
	for i in 2:   # cabinet doors under the counter
		var cd := Node3D.new(); cd.position = Vector3(0.6 + i * 0.9, 0.5, -hz + 0.76); add_child(cd)
		_piece(cd, Vector3(0.8, 0.7, 0.04), Vector3(0.4, 0, 0), cab.darkened(0.08))
		var cst := _stash("cabinet", cd, "swing", -1.5, Vector3(1.0 + i * 0.9, 0.5, -hz + 1.1), [Vector3(1.0 + i * 0.9, 0.2, -hz + 0.45)], 1 if randf() < 0.7 else 0)
		if i == 1 and randf() < 0.18:
			_cat_in(cst, cd)
	_f(Vector3(3.2, 0.7, 0.35), Vector3(1.9, 2.1, -hz + 0.3), cab)                      # wall cabinets
	# fridge: door swings open, water and food inside
	_f(Vector3(0.85, 1.85, 0.75), Vector3(hx - 0.6, 0.92, -1.4), Color("dcdcdc"), body)
	var fd := Node3D.new(); fd.position = Vector3(hx - 1.04, 0.15, -1.0); add_child(fd)
	_piece(fd, Vector3(0.04, 1.8, 0.8), Vector3(0, 0.92, -0.4), Color("e8e8e8"))
	_piece(fd, Vector3(0.05, 0.5, 0.05), Vector3(-0.04, 1.1, -0.7), Color("a0a0a8"))
	_stash("fridge", fd, "swing", 1.6, Vector3(hx - 1.3, 1.0, -1.4), [Vector3(hx - 0.6, 1.25, -1.4), Vector3(hx - 0.6, 0.8, -1.5), Vector3(hx - 0.6, 0.35, -1.3)],
		randi() % 3, "fridge", [["water", 1]] if randf() < 0.6 else [])
	_f(Vector3(0.02, 0.4, 0.3), Vector3(hx - 1.03, 1.3, -1.5), Color("fff8c0"))         # something on the fridge
	# ---- living room
	var couch_x := -hx + 0.6
	_f(Vector3(0.9, 0.45, 2.2), Vector3(couch_x, 0.22, 1.8), fab, body)                # couch
	_f(Vector3(0.25, 0.5, 2.2), Vector3(couch_x - 0.33, 0.65, 1.8), fab.darkened(0.15))
	for cz in [0.75, 2.85]:
		_f(Vector3(0.9, 0.55, 0.22), Vector3(couch_x, 0.38, cz), fab.darkened(0.1))
	_f(Vector3(0.6, 0.35, 1.0), Vector3(-2.4, 0.18, 1.8), wood, body)                  # coffee table
	_f(Vector3(0.35, 0.5, 1.6), Vector3(-0.3, 0.25, 1.8), Color("3a3028"), body)        # TV stand
	_f(Vector3(0.08, 0.7, 1.2), Vector3(-0.3, 0.85, 1.8), Color("101014"))              # TV
	_f(Vector3(0.6, 1.8, 0.3), Vector3(hx - 0.3, 0.9, 1.6), wood, body)                 # bookshelf
	for i in 6:
		_f(Vector3(0.12, 0.28, 0.22), Vector3(hx - 0.34, 0.45 + (i % 3) * 0.55, 1.4 + (i / 3) * 0.3),
			[Color("a03030"), Color("3050a0"), Color("d0a030"), Color("308050")][i % 4])
	_f(Vector3(1.0, 0.05, 0.8), Vector3(2.1, 0.75, 0.6), wood.lightened(0.1))          # dining table
	_f(Vector3(0.1, 0.72, 0.1), Vector3(2.1, 0.36, 0.6), wood)
	var chair := _f(Vector3(0.42, 0.45, 0.42), Vector3(2.1, 0.22, 1.3), wood, body)
	if randf() < 0.5:
		chair.rotation = Vector3(0, 0.6, 1.4)   # knocked over
		chair.position.y = 0.36
	# signs of what happened: a blood smear, papers, a dropped bag
	if randf() < 0.6:
		_f(Vector3(0.9, 0.01, 0.5), Vector3(randf_range(-1.5, 1.5), 0.005, randf_range(0.3, 2.5)), Color(0.35, 0.03, 0.03))
	for i in randi() % 4:
		_f(Vector3(0.22, 0.005, 0.3), Vector3(randf_range(-2.5, 2.5), 0.01, randf_range(-1.0, 2.8)), Color("e8e4d8"))
	# a story note left out on the table, sometimes
	if randf() < 0.35:
		var g := Grab.make(self, Vector3(2.0, 0.93, 0.5), "note", 1)
		g.note_id = Notes.next_house_note()
		g.enabled = true
	# a coat closet by the front door: hide in it
	Hideout.build(self, Vector3(hx - 1.6, 0.15, hz - 0.5), wood.darkened(0.1), _piece)
	# empty bottles on the counter: throw one to send them the other way
	for i in randi() % 3:
		Grab.make(self, Vector3(0.5 + i * 0.25, 1.09, -hz + 0.5), "bottle", 1).enabled = true
	# a camp survivor's family photo, framed on the shelf
	if owner_name != "":
		var ph := Grab.make(self, Vector3(hx - 0.32, 1.97, 1.6), "photo", 1)
		ph.enabled = true
		ph.set_meta("owner", owner_name)
		_label3d(Vector3(hx - 0.3, 2.3, 1.6), "%s's family" % owner_name)
	# a loose floorboard with the good stuff: no prompt until Bella sniffs it out
	if randf() < 0.4:
		var fb := Node3D.new(); fb.position = Vector3(0.6, 0.16, -0.4); add_child(fb)
		_piece(fb, Vector3(0.9, 0.03, 0.25), Vector3(0, 0, 0), Color("8a6a4a").darkened(0.12))
		var hs := _stash("loose floorboard", fb, "lift", -1.2, Vector3(0.6, 0.1, -0.4), [Vector3(0.45, 0.02, -0.4), Vector3(0.75, 0.02, -0.4)], 2, "creak",
			[[["rifle", 12], ["shells", 4], ["bandage", 2], ["ammo", 14]][randi() % 4], [["bandage", 1], ["water", 1], ["fruit", 2]][randi() % 3]])
		hs.hidden = true
		hs.goodies = true
		for gg in hs.grabs:
			gg.position.y -= 0.05
	var l := OmniLight3D.new(); l.position = Vector3(0, 2.6, 0); l.light_color = Color("ffe0b8")
	l.light_energy = 0.55; l.omni_range = 7.5; add_child(l)


func _poster_box(pos: Vector3, sz: Vector2, rot: float) -> void:
	var names := ["octave", "port_ashford", "lake_merrin", "greywater", "hawks", "space_raiders", "homecoming"]
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new(); qm.size = sz
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/posters/%s.png" % names[randi() % names.size()])
	q.material_override = m
	q.position = pos + Vector3(0, 0.15, 0); q.rotation.y = rot
	add_child(q)


func _label3d(at: Vector3, txt: String) -> void:
	var l := Label3D.new()
	l.text = txt
	l.font_size = 22
	l.pixel_size = 0.004
	l.modulate = Color(1, 0.95, 0.8, 0.8)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = at + Vector3(0, 0.15, 0)
	add_child(l)


## Something scratching and mewing in the cabinet... and then it explodes out at you.
func _cat_in(st: Stash, door_node: Node3D) -> void:
	var t := Timer.new()
	t.wait_time = 3.5
	t.autostart = true
	st.add_child(t)
	t.timeout.connect(func():
		var p := get_tree().get_first_node_in_group("player")
		if p and not st.opened and p.global_position.distance_to(st.global_position) < 7.0:
			Sfx.play("meow", st.global_position, -6.0)
			var dn := door_node.create_tween()   # the door rattles
			dn.tween_property(door_node, "rotation:y", door_node.rotation.y - 0.08, 0.06)
			dn.tween_property(door_node, "rotation:y", door_node.rotation.y, 0.08))
	st.on_open = func():
		t.queue_free()
		_cat_bolt(st.global_position)


func _cat_bolt(at: Vector3) -> void:
	var cat := Node3D.new()
	add_child(cat)
	cat.global_position = at + Vector3(0, -0.3, 0)
	var fur: Color = [Color("d08a3a"), Color("2a2a2a"), Color("8a8a8a"), Color("e8e0d0")][randi() % 4]
	_piece(cat, Vector3(0.18, 0.16, 0.42), Vector3(0, 0.12, 0), fur)
	_piece(cat, Vector3(0.16, 0.15, 0.14), Vector3(0, 0.22, -0.26), fur)
	for sx in [-0.05, 0.05]:
		_piece(cat, Vector3(0.04, 0.06, 0.03), Vector3(sx, 0.32, -0.26), fur)
		_piece(cat, Vector3(0.03, 0.03, 0.01), Vector3(sx, 0.24, -0.335), Color("c8f040"))
	_piece(cat, Vector3(0.04, 0.04, 0.3), Vector3(0, 0.25, 0.3), fur).rotation.x = -0.7
	Sfx.play("hiss", at, 6.0)
	var p := get_tree().get_first_node_in_group("player")
	if p:
		p.shake(0.7)
	var out := to_global(Vector3(dx, 0.15, D * 0.5 + 6.0))
	if not broken:
		out = to_global(Vector3(dx - 2.5, 0.15, 1.5))   # door's shut: it hides under the couch
	cat.look_at(Vector3(out.x, cat.global_position.y, out.z), Vector3.UP)
	var tw := cat.create_tween()
	tw.tween_property(cat, "global_position", Vector3(cat.global_position.x, at.y - 0.4, cat.global_position.z) + (out - at).normalized() * 0.6, 0.12)
	tw.tween_property(cat, "global_position", out, 0.9)
	tw.tween_callback(cat.queue_free)
	Game.stat("cat", 1)
	var b = get_tree().current_scene.get("banter")
	if b:
		var who: Array = Game.recruited.keys()
		var lines := [["Elijah", "AH- it's a CAT. It's just a cat. My heart, bro."]]
		if "jordan" in who:
			lines.append(["Jordan", "I did NOT scream. That was you. That was all you."])
		if "anna" in who:
			lines.append(["Anna", "...Poor thing. It's been alone in there for days."])
		if "mina" in who:
			lines.append(["Mina", "Cat: one. Elijah: zero."])
		var l: Array = lines[randi() % lines.size()]
		b.say(l[0], l[1])


# ---- power: lit windows, a house alarm, and the breaker box that shuts it all off ------------
func _power_on(hx: float) -> void:
	for pane in _glow:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("ffd890"); m.emission_enabled = true
		m.emission = Color("ffc870"); m.emission_energy_multiplier = 1.4
		pane.material_override = m
	var box := _piece(null, Vector3(0.45, 0.6, 0.14), Vector3(hx + 0.17, 1.3, -1.6), Color("6a7078"))   # breaker box
	_piece(null, Vector3(0.08, 0.08, 0.04), Vector3(hx + 0.25, 1.45, -1.6), Color("40e060"))       # little green "on" light
	var u := Usable.new()
	u.text = "E  Flip the breaker (kill the power + the house alarm)"
	u.position = box.position
	u.on_use = func():
		cut_power()
		u.enabled = false
	add_child(u)


func cut_power() -> void:
	if not powered:
		return
	powered = false
	_alarm_armed = false
	Sfx.play("click", global_position, 0.0)
	Sfx.play("alarm_die", global_position, -10.0)
	for pane in _glow:
		pane.material_override = null
	Game.toast.emit("Power's off. The alarm won't go now.")
	Game.stat("breakers", 1)


func _trip_alarm() -> void:
	if not _alarm_armed:
		return
	_alarm_armed = false
	if not Game.raid.is_empty():
		Game.raid["alarm"] = true
	Game.toast.emit("HOUSE ALARM! Should've flipped the breaker first.")
	_alarm_p = AudioStreamPlayer3D.new()
	_alarm_p.stream = Sfx.looped("car_alarm")
	_alarm_p.pitch_scale = 1.3
	_alarm_p.max_distance = 70.0
	_alarm_p.volume_db = 4.0
	add_child(_alarm_p)
	_alarm_p.position = Vector3(0, WALL_H, D * 0.5)
	_alarm_p.play()
	var at := global_position
	for z in get_tree().get_nodes_in_group("enemies"):
		if z.has_method("hear") and z.global_position.distance_to(at) < 35.0:
			z.hear(at, 1.0)
	var bt = get_tree().current_scene.get("banter")
	if bt:
		bt.react("alarm")
	Game.push_style(0.15)
	get_tree().create_timer(9.0).timeout.connect(func():
		if is_instance_valid(_alarm_p):
			_alarm_p.queue_free())
