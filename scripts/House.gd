class_name House
extends Node3D
## A little suburban house you can break into: kick the front door in (E), loot what's inside.
## Kicking is loud - zombies nearby come to check it out. Sometimes one is already inside.

const SIDING := [Color("8aa0ae"), Color("b8ac90"), Color("8a9a7c"), Color("b4b0a8"), Color("a88a7c")]
var W := 8.0     # width (x)
var D := 7.0     # depth (z), front door faces +z
const WALL_H := 3.0
const INSIDE_VIS := 26.0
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
			_store_shelf(body, Vector2(x0, -0.8), D - 5.0, 0.8, 1.7, 4, true)
			x0 += 2.8
		for k in 2:
			_piece(body, Vector3(1.6, 1.0, 0.6), Vector3(hx - 2.2 - k * 2.4, 0.5, hz - 1.6), Color("6a5a4a"))
		_piece(body, Vector3(W - 1.0, 2.0, 0.6), Vector3(0, 1.0, -hz + 0.5), Color("b8c8d0"))   # coolers
	elif store:
		# shelves + counter
		for sx in [-2.0, 0.4]:
			_store_shelf(body, Vector2(sx, -0.6), 2.6, 0.6, 1.5, 2)
		_piece(body, Vector3(1.8, 1.0, 0.7), Vector3(2.4, 0.5, 1.2), Color("6a5a4a"))
	elif home:
		var inside := Node3D.new(); inside.position.y = 0.15; add_child(inside)
		for wall in [[Vector3(0.02, WALL_H, D - 0.4), Vector3(-hx + 0.11, 0, 0)], [Vector3(0.02, WALL_H, D - 0.4), Vector3(hx - 0.11, 0, 0)],
				[Vector3(W - 0.4, WALL_H, 0.02), Vector3(0, 0, -hz + 0.11)],
				# the front wall: left and right of the doorway, and above it (the door has to show from inside)
				[Vector3(hx - 0.2 + dx - 0.7, WALL_H, 0.02), Vector3((-hx + 0.2 + dx - 0.7) * 0.5, 0, hz - 0.11)],
				[Vector3(hx - 0.2 - dx - 0.7, WALL_H, 0.02), Vector3((hx - 0.2 + dx + 0.7) * 0.5, 0, hz - 0.11)],
				[Vector3(1.4, WALL_H - 2.2, 0.02), Vector3(dx, (2.35 + (WALL_H - 2.2) * 0.5) - (WALL_H * 0.5 - 0.15), hz - 0.11)]]:
			_piece(null, wall[0], wall[1] + Vector3(0, WALL_H * 0.5 - 0.15, 0), Color("d8c8a8"))   # painted inside
		HomeSet.build(inside, true)
		var l := OmniLight3D.new(); l.position = Vector3(0, 2.6, 0); l.light_color = Color("ffe8c8")
		l.light_energy = 0.7; l.omni_range = 9.0; inside.add_child(l)
	else:
		_interior(body)
	if not store:
		_trim(hx, hz)
	_bake_deco()
	# fewer draw calls: walls, floor, ceiling, solid furniture (in the body) and the windows and roof
	# bits (on the house) that share a material become one mesh each
	MeshBake.merge_same(body)
	MeshBake.merge_same(self, _glow)


## The little things: trim, switches, cushions, the stuff on the counters, the clutter of a life.
## All merged into the house's one decoration mesh, so none of it costs a draw call.
func _details(hx: float, hz: float, wood: Color, fab: Color) -> void:
	var trim := Color("e8e2d4") if randf() < 0.6 else wood.darkened(0.25)
	# baseboards and crown moulding on the painted walls
	for wl in [[Vector3(0.03, 0.12, D - 0.5), Vector3(-hx + 0.14, 0.06, 0)], [Vector3(0.03, 0.12, D - 0.5), Vector3(hx - 0.14, 0.06, 0)],
			[Vector3(W - 0.5, 0.12, 0.03), Vector3(0, 0.06, -hz + 0.14)]]:
		_f(wl[0], wl[1], trim)
		_f(wl[0] * Vector3(1, 0.6, 1), wl[1] + Vector3(0, WALL_H - 0.38, 0), trim)
	# light switches and outlets
	for sp in [Vector3(-hx + 0.14, 1.2, hz - 1.0), Vector3(-0.53, 1.2, -hz + 2.7), Vector3(hx - 0.14, 1.2, -0.4)]:
		var sz := Vector3(0.02, 0.12, 0.08) if absf(sp.x) > 1.0 else Vector3(0.02, 0.12, 0.08)
		_f(sz, sp, Color("f4f0e8"))
	for op in [Vector3(-hx + 0.14, 0.3, 0.4), Vector3(hx - 0.14, 0.3, 2.4), Vector3(-hx + 0.14, 0.3, -2.0)]:
		_f(Vector3(0.02, 0.1, 0.07), op, Color("f4f0e8"))
	# ---- living room: cushions, a throw, pillows, a lamp, a rug with a border, the TV setup
	var cx := -hx + 0.6
	for cz in [1.25, 2.35]:
		_f(Vector3(0.66, 0.12, 1.0), Vector3(cx + 0.05, 0.51, cz), fab.lightened(0.06))
		_f(Vector3(0.18, 0.42, 0.98), Vector3(cx - 0.2, 0.75, cz), fab.lightened(0.02))
	var pil: Color = [Color("e8d8b0"), Color("c84a3a"), Color("f0f0e8"), Color("3a6a8a")][randi() % 4]
	_f(Vector3(0.14, 0.34, 0.34), Vector3(cx - 0.05, 0.72, 0.98), pil)
	_f(Vector3(0.14, 0.3, 0.3), Vector3(cx - 0.05, 0.7, 2.62), pil.darkened(0.15))
	if randf() < 0.7:   # a knitted throw over the arm
		_f(Vector3(0.6, 0.04, 0.5), Vector3(cx, 0.68, 2.85), Color("c8b088").lerp(Color("8a5a6a"), randf()))
		_f(Vector3(0.6, 0.35, 0.04), Vector3(cx, 0.5, 3.1), Color("c8b088").lerp(Color("8a5a6a"), randf()))
	_f(Vector3(0.04, 1.4, 0.04), Vector3(cx + 0.1, 0.7, 3.25), Color("2a2a2a"))          # floor lamp
	_f(Vector3(0.32, 0.28, 0.32), Vector3(cx + 0.1, 1.5, 3.25), Color("f0e4c8"))
	_f(Vector3(2.4, 0.015, 2.8), Vector3(-2.3, 0.008, 1.8), fab.darkened(0.35))           # rug + border
	_f(Vector3(2.1, 0.018, 2.5), Vector3(-2.3, 0.01, 1.8), Color("c8b898").lerp(fab, 0.3))
	# coffee table clutter
	_f(Vector3(0.22, 0.01, 0.3), Vector3(-2.45, 0.365, 1.5), Color("d8504a"))            # magazine
	_f(Vector3(0.2, 0.01, 0.28), Vector3(-2.35, 0.375, 1.55), Color("3a8ac8"))
	_f(Vector3(0.08, 0.1, 0.08), Vector3(-2.3, 0.41, 2.1), Color("f0ece0"))              # mug
	_f(Vector3(0.05, 0.02, 0.16), Vector3(-2.5, 0.37, 2.05), Color("1a1a1a"))            # remote
	# TV: bezel, a dark screen with a sheen, a console and a controller
	_f(Vector3(0.01, 0.6, 1.1), Vector3(-0.35, 0.86, 1.8), Color("1c2430"))
	_f(Vector3(0.01, 0.2, 0.5), Vector3(-0.352, 1.0, 1.55), Color("2c3644"))
	_f(Vector3(0.25, 0.06, 0.32), Vector3(-0.3, 0.53, 1.25), Color("e8e8ec"))            # console
	_f(Vector3(0.1, 0.03, 0.14), Vector3(-0.3, 0.52, 2.3), Color("2a2a30"))              # controller
	_f(Vector3(0.12, 0.12, 0.6), Vector3(-0.3, 0.56, 2.1), Color("1a1a1a"))              # speaker bar
	# wall clock and a calendar
	_f(Vector3(0.03, 0.34, 0.34), Vector3(-hx + 0.15, 2.05, 1.8), Color("2a2a2a"))
	_f(Vector3(0.035, 0.28, 0.28), Vector3(-hx + 0.15, 2.05, 1.8), Color("f4f0e4"))
	_f(Vector3(0.04, 0.1, 0.015), Vector3(-hx + 0.17, 2.08, 1.8), Color("1a1a1a"))
	_f(Vector3(0.04, 0.015, 0.09), Vector3(-hx + 0.17, 2.05, 1.84), Color("1a1a1a"))
	_f(Vector3(0.02, 0.42, 0.3), Vector3(hx - 0.14, 1.55, -0.1), Color("f4f0e8"))       # calendar
	_f(Vector3(0.022, 0.14, 0.3), Vector3(hx - 0.14, 1.7, -0.1), Color("c84a3a"))
	# ---- kitchen: stuff on the counter
	var top := 0.945
	var kz := -hz + 0.42
	for bx in [2.45, 2.75]:     # burners
		for bz in [-0.1, 0.12]:
			_f(Vector3(0.16, 0.012, 0.16), Vector3(bx, top + 0.03, kz + bz), Color("3a3a3a"))
	_f(Vector3(0.18, 0.2, 0.18), Vector3(2.45, top + 0.13, kz - 0.1), Color("b8bcc4"))   # kettle
	_f(Vector3(0.05, 0.04, 0.12), Vector3(2.45, top + 0.2, kz + 0.03), Color("2a2a2a"))
	_f(Vector3(0.28, 0.18, 0.16), Vector3(0.65, top + 0.1, kz - 0.05), [Color("c8ccd0"), Color("c83a3a"), Color("2a2a30")][randi() % 3])   # toaster
	_f(Vector3(0.48, 0.28, 0.34), Vector3(3.15, top + 0.15, kz - 0.02), Color("2a2a30"))  # microwave
	_f(Vector3(0.02, 0.18, 0.24), Vector3(3.05, top + 0.15, kz + 0.16), Color("101418"))
	_f(Vector3(0.12, 0.2, 0.1), Vector3(0.95, top + 0.11, kz - 0.12), Color("6a4a30"))   # knife block
	_f(Vector3(0.1, 0.24, 0.1), Vector3(1.85, top + 0.13, kz - 0.15), Color("f4f4f0"))   # paper towels
	_f(Vector3(0.3, 0.08, 0.22), Vector3(1.0, top + 0.05, kz + 0.02), Color("c8ccd0"))   # dish rack
	for i in 3:
		_f(Vector3(0.02, 0.2, 0.2), Vector3(0.92 + i * 0.07, top + 0.13, kz + 0.02), Color("f0f0e8"))
	for hxp in [0.6, 1.4, 2.2, 3.0]:   # handles on the wall cabinets
		_f(Vector3(0.12, 0.02, 0.025), Vector3(hxp, 1.82, -hz + 0.49), Color("b8bcc4"))
	_f(Vector3(0.3, 0.5, 0.3), Vector3(-0.2, 0.25, -hz + 0.5), Color("5a5a60"))           # trash can
	_f(Vector3(0.32, 0.03, 0.32), Vector3(-0.2, 0.51, -hz + 0.5), Color("3a3a40"))
	# fruit bowl and placemats on the dining table
	_f(Vector3(0.3, 0.07, 0.3), Vector3(2.1, 0.81, 0.6), Color("e8e0d0"))
	for i in 3:
		_f(Vector3(0.07, 0.07, 0.07), Vector3(2.04 + i * 0.06, 0.86, 0.58 + (i % 2) * 0.05), [Color("c83a2a"), Color("e0c040"), Color("e88a30")][i])
	for pz in [0.35, 0.85]:
		_f(Vector3(0.32, 0.005, 0.24), Vector3(1.85, 0.78, pz), fab.lightened(0.3))
	# ---- bedroom: a second pillow, a folded blanket, clothes on the floor, shoes, a backpack, an alarm clock
	_f(Vector3(0.5, 0.12, 0.35), Vector3(-3.15, 0.66, -3.0), Color("dcdce8"))
	_f(Vector3(1.3, 0.1, 0.4), Vector3(-2.9, 0.58, -1.45), fab.lightened(0.15))
	for i in randi() % 3 + 1:
		_f(Vector3(randf_range(0.3, 0.5), 0.05, randf_range(0.25, 0.4)), Vector3(randf_range(-2.2, -1.2), 0.03, randf_range(-1.8, -0.6)),
			[Color("3a5a8a"), Color("2a2a2e"), Color("c8c0b0"), Color("8a3a3a")][randi() % 4])
	_f(Vector3(0.28, 0.08, 0.12), Vector3(-2.2, 0.04, -1.15), Color("e8e8e8"))           # shoes
	_f(Vector3(0.28, 0.08, 0.12), Vector3(-2.2, 0.04, -1.0), Color("e8e8e8"))
	if randf() < 0.6:
		_f(Vector3(0.3, 0.42, 0.18), Vector3(-1.4, 0.21, -1.4), [Color("2a5a3a"), Color("8a2a3a"), Color("2a3a6a")][randi() % 3])   # backpack
	_f(Vector3(0.12, 0.07, 0.06), Vector3(-1.48, 0.6, -3.08), Color("1a1a1a"))           # alarm clock
	_f(Vector3(0.09, 0.04, 0.005), Vector3(-1.48, 0.61, -3.048), Color("ff4030"))
	# by the front door: coat hooks with a jacket, an umbrella, shoes on a mat
	var door_x := dx
	_f(Vector3(0.6, 0.04, 0.03), Vector3(door_x + 1.2, 1.7, hz - 0.16), wood.darkened(0.2))
	_f(Vector3(0.32, 0.6, 0.1), Vector3(door_x + 1.1, 1.35, hz - 0.2), [Color("6a4a2a"), Color("2a3a5a"), Color("5a2a2a")][randi() % 3])
	_f(Vector3(0.7, 0.01, 0.45), Vector3(door_x, 0.006, hz - 0.45), Color("6a5a40"))
	_f(Vector3(0.26, 0.09, 0.11), Vector3(door_x - 0.15, 0.05, hz - 0.45), Color("3a2a1a"))
	_f(Vector3(0.26, 0.09, 0.11), Vector3(door_x + 0.18, 0.05, hz - 0.5), Color("3a2a1a"))
	_f(Vector3(0.05, 0.8, 0.05), Vector3(door_x + 0.6, 0.4, hz - 0.25), Color("1a1a3a"))   # umbrella


const GOODS := [Color("c84a3a"), Color("e0c040"), Color("3a7ac0"), Color("40a060"), Color("e88a30"), Color("e8e4d8"),
	Color("8a4ab0"), Color("6a3a2a"), Color("d86a8a"), Color("2a6a6a")]

## A two-sided store shelf unit running along z: metal frame, shelf boards, rows of boxes and cans on both
## sides (gaps where it's been picked over), and a few real things you can grab off it.
func _store_shelf(body: StaticBody3D, c: Vector2, length: float, dep: float, h: float, grabs: int, big := false) -> void:
	var metal := Color("8a8a90")
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new(); sh.size = Vector3(dep, h, length)
	cs.shape = sh; cs.position = Vector3(c.x, h * 0.5 + 0.15, c.y)
	body.add_child(cs)
	_f(Vector3(dep, 0.1, length), Vector3(c.x, 0.05, c.y), metal.darkened(0.35))           # kick plate
	_f(Vector3(0.04, h, length), Vector3(c.x, h * 0.5, c.y), metal.darkened(0.15))        # back divider
	for ez in [-length * 0.5, length * 0.5]:
		_f(Vector3(dep, h, 0.05), Vector3(c.x, h * 0.5, c.y + ez), metal)                    # end uprights
	var levels: Array = [0.1, 0.5, 0.9, 1.3] if h < 1.6 else [0.1, 0.55, 1.0, 1.45]
	for ly in levels:
		_f(Vector3(dep, 0.03, length), Vector3(c.x, ly, c.y), metal.lightened(0.12))
	_f(Vector3(dep, 0.03, length), Vector3(c.x, h, c.y), metal.lightened(0.12))
	var wmin := 0.22 if big else 0.12
	var wmax := 0.45 if big else 0.28
	for side in [-1.0, 1.0]:
		for li in levels.size():
			var ly: float = levels[li]
			var room: float = (levels[li + 1] if li + 1 < levels.size() else h) - ly - 0.06
			var z := -length * 0.5 + 0.08
			while z < length * 0.5 - 0.2:
				var w := randf_range(wmin, wmax)
				if randf() < 0.18:     # picked over
					z += w
					continue
				var bh := randf_range(0.4, 0.95) * room
				var col: Color = GOODS[randi() % GOODS.size()]
				_f(Vector3(dep * 0.42, bh, w * 0.88), Vector3(c.x + side * dep * 0.26, ly + 0.015 + bh * 0.5, c.y + z + w * 0.5), col)
				if randf() < 0.5:    # a label band across the front
					_f(Vector3(0.01, bh * 0.3, w * 0.7), Vector3(c.x + side * (dep * 0.47 + 0.005), ly + 0.015 + bh * 0.55, c.y + z + w * 0.5), col.lightened(0.5))
				z += w
	for i in grabs:
		var side := -1.0 if randf() < 0.5 else 1.0
		var ly: float = levels[randi() % 3]
		var g := Grab.make(self, Vector3(c.x + side * dep * 0.36, ly + 0.165, c.y + randf_range(-length * 0.42, length * 0.42)))
		g.enabled = true


static var _trim_mat: StandardMaterial3D
static func _trim_material() -> StandardMaterial3D:
	return Tex.vc_mat()


## Outside detail: window frames and sills, a door frame, a chimney, a mailbox, a porch light, gutters.
func _trim(hx: float, hz: float) -> void:
	var white := Color("e8e4da") if randf() < 0.7 else Color("3a3a40")
	var tr := Node3D.new()
	add_child(tr)
	var bits: Array = []
	for wx in ([-3.6, 0.2] if home else [-2.6, 2.6]):
		bits.append(_piece(tr, Vector3(1.5, 0.08, 0.14), Vector3(wx, 2.14, hz + 0.12), white))
		bits.append(_piece(tr, Vector3(1.6, 0.08, 0.22), Vector3(wx, 1.06, hz + 0.14), white))   # sill
		bits.append(_piece(tr, Vector3(0.06, 1.0, 0.04), Vector3(wx, 1.6, hz + 0.15), white))    # cross bar
		if not home and randf() < 0.6:   # a flower box
			bits.append(_piece(tr, Vector3(1.3, 0.2, 0.22), Vector3(wx, 0.92, hz + 0.25), Color("6a4a30")))
	bits.append(_piece(tr, Vector3(1.6, 0.12, 0.16), Vector3(dx, 2.28, hz + 0.12), white))           # door frame
	for sx in [-0.72, 0.72]:
		bits.append(_piece(tr, Vector3(0.08, 2.2, 0.16), Vector3(dx + sx, 1.1, hz + 0.12), white))
	var lamp := _piece(tr, Vector3(0.14, 0.22, 0.14), Vector3(dx + 0.95, 2.1, hz + 0.18), Color("ffe8a0") if powered else Color("6a6a60"))
	bits.append(lamp)
	bits.append(_piece(tr, Vector3(W + 0.6, 0.1, 0.12), Vector3(0, WALL_H + 0.02, hz + 0.52), Color("8a8a8a")))   # gutter
	bits.append(_piece(tr, Vector3(0.1, WALL_H, 0.1), Vector3(hx + 0.2, WALL_H * 0.5, hz + 0.48), Color("8a8a8a")))  # downspout
	if randf() < 0.7:   # chimney
		var cx := randf_range(-hx + 1.2, hx - 1.2)
		bits.append(_piece(tr, Vector3(0.7, 2.6, 0.7), Vector3(cx, WALL_H + 1.4, -hz * 0.35), Color("8a4a3a"), "rock"))
	if not home:   # mailbox by the walk
		bits.append(_piece(tr, Vector3(0.08, 2.0, 0.08), Vector3(dx + 2.2, 0.0, hz + 3.2), Color("4a4a4a")))
		bits.append(_piece(tr, Vector3(0.24, 0.24, 0.45), Vector3(dx + 2.2, 1.1, hz + 3.2), [Color("2a2a30"), Color("3a5a8a"), Color("8a2a2a")][randi() % 3]))
	MeshBake.bake(tr, _trim_material())   # all of it is one draw call
	for c in tr.get_children():
		c.visibility_range_end = 90.0
	# inside: curtains, a ceiling light, pictures, a plant
	if not home:
		for wx in [-2.6, 2.6]:
			for sx in [-0.72, 0.72]:
				_f(Vector3(0.3, 1.3, 0.04), Vector3(wx + sx, 1.35, hz - 0.2), FABRIC[randi() % FABRIC.size()].lightened(0.2))
		_f(Vector3(0.5, 0.1, 0.5), Vector3(0.0, WALL_H - 0.25, 0.8), Color("f0e8d0"))
		for k in 2:
			_f(Vector3(0.04, 0.5, 0.65), Vector3(hx - 0.15, 1.7, -0.2 + k * 1.0), [Color("6a4a30"), Color("2a2a2a"), Color("c8a060")][randi() % 3])
			_f(Vector3(0.05, 0.4, 0.55), Vector3(hx - 0.16, 1.7, -0.2 + k * 1.0), [Color("6a8aa0"), Color("a07a5a"), Color("7a9a6a")][randi() % 3])
		_f(Vector3(0.35, 0.4, 0.35), Vector3(-hx + 0.5, 0.2, hz - 0.5), Color("8a5a3a"))      # pot
		_f(Vector3(0.5, 0.6, 0.5), Vector3(-hx + 0.5, 0.7, hz - 0.5), Color("5a7a3a") if randf() < 0.5 else Color("7a6a3a"))   # plant (maybe dead)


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


# ---- interior culling: the furniture, clutter and loot inside only draw when you could actually see them
# (you're in the house, or near the front with the door open). Walls hide them otherwise, but they still
# cost draw calls - this was half of everything drawn in town. Uses the draw distance, not `visible`, so it
# never fights code that hides or shows things itself.
var _inner: Array = []
var _inner_on := true
var _inner_t := 1.5     # after Perf.cull has given everything its draw distance
var _inner_ready := false


func _collect_inner() -> void:
	_inner.clear()
	var hx := W * 0.5 - 0.02; var hz := D * 0.5 - 0.02
	var inv := global_transform.affine_inverse()
	for n in find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		var ab: AABB = (inv * gi.global_transform) * gi.get_aabb()
		if ab.position.x >= -hx and ab.end.x <= hx and ab.position.z >= -hz and ab.end.z <= hz and ab.end.y < WALL_H + 0.2:
			_inner.append(gi)
	_inner_ready = true


func _process(delta: float) -> void:
	_inner_t -= delta
	if _inner_t > 0.0:
		return
	_inner_t = 0.25
	if not _inner_ready:
		_collect_inner()
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p == null:
		return
	var lp := to_local(p.global_position)
	var hx := W * 0.5; var hz := D * 0.5
	var inside := absf(lp.x) < hx + 1.2 and absf(lp.z) < hz + 1.2
	var at_door := broken and lp.z > 0.0 and lp.distance_to(Vector3(dx, 0, hz)) < 14.0
	var on := inside or at_door
	if on == _inner_on:
		return
	_inner_on = on
	var k := float(Game.gq("draw"))
	for gi in _inner:
		if not is_instance_valid(gi):
			continue
		if on:
			var vr: float = gi.get_meta("vr_in", 0.0)
			gi.visibility_range_end = float(gi.get_meta("vr0")) * k if gi.has_meta("vr0") else vr
		else:
			if not gi.has_meta("vr_in"):
				gi.set_meta("vr_in", gi.visibility_range_end)
			gi.visibility_range_end = 0.01


## Sit level on a concrete foundation: the floor goes just above the highest ground under the house,
## and the foundation fills the gap down to the lowest, so hills never poke through the floor.
var _settled := false
func settle() -> void:
	if _settled or world == null or not world.has_method("height_at"):
		return
	_settled = true
	var hx := W * 0.5 + 0.25; var hz := D * 0.5 + 0.25
	var lo := INF; var hi := -INF
	for i in 6:
		for j in 6:
			var p := to_global(Vector3(lerpf(-hx, hx, i / 5.0), 0, lerpf(-hz, hz, j / 5.0)))
			var y: float = world.height_at(p.x, p.z)
			lo = minf(lo, y); hi = maxf(hi, y)
	global_position.y = hi + 0.08
	var drop := global_position.y - lo + 0.45
	var fn := Node3D.new(); add_child(fn)
	_piece(fn, Vector3(W + 0.3, drop, D + 0.3), Vector3(0, -drop * 0.5 + 0.02, 0), Color("8a8680"))
	# steps up to the porch, as many as the slope needs
	var pz := D * 0.5 + 0.9
	var pg := to_global(Vector3(dx, 0, pz + 0.8))
	var rise := global_position.y - float(world.height_at(pg.x, pg.z))
	_piece(fn, Vector3(2.4, rise + 0.4, 1.6), Vector3(dx, 0.2 - (rise + 0.4) * 0.5, pz), Color("9a9a96"))
	var steps := int(ceil((rise + 0.2) / 0.22)) - 1
	if steps > 0:
		var stairs := StaticBody3D.new(); stairs.collision_layer = 1; add_child(stairs)
		for k in steps:
			var top := 0.2 - (k + 1) * (rise + 0.2) / (steps + 1)
			var hgt := top + rise + 0.3
			var sz := Vector3(1.6, hgt, 0.36); var at := Vector3(dx, top - hgt * 0.5, pz + 0.98 + k * 0.36)
			_piece(fn, sz, at, Color("9a9a96").darkened(0.04 * (k % 2)))
			var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = sz
			cs.shape = sh; cs.position = at; stairs.add_child(cs)
	MeshBake.bake(fn, _trim_material())


func stock() -> void:
	# called after the house is placed in the world
	settle()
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
		n = 1 if size == Vector2.ZERO else 3   # most of a store's stuff is on the shelves now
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
	if parent and parent.has_meta("vis"):
		mi.visibility_range_end = INSIDE_VIS
	return mi


# ---- inside: a bedroom (back left), a kitchen (back right), a living room up front ----------
const WALLPAPER := [Color("c8b898"), Color("a8b8a0"), Color("b8a8b8"), Color("d0c0a0"), Color("a0b0c0")]
const FABRIC := [Color("6a4a6a"), Color("3a5a7a"), Color("7a3a3a"), Color("4a6a4a"), Color("8a7a5a")]


func _f(size: Vector3, pos: Vector3, c: Color, solid: StaticBody3D = null, tex := "") -> MeshInstance3D:
	if solid:
		var mi := _piece(solid, size, pos + Vector3(0, 0.15, 0), c, tex)
		mi.visibility_range_end = INSIDE_VIS   # furniture only draws when you're close: no lag from 30 houses of stuff
		return mi
	if _deco == null:
		_deco = Node3D.new(); add_child(_deco)
	return _piece(_deco, size, pos + Vector3(0, 0.15, 0), c, tex)   # merged into one mesh once the room is built


var _deco: Node3D
func _bake_deco() -> void:
	if _deco == null:
		return
	MeshBake.bake(_deco, _trim_material())
	for c in _deco.get_children():
		c.visibility_range_end = INSIDE_VIS


## A drawer / cabinet / fridge door that opens (Stash) with things inside to grab.
## `holder`: the things go in the drawer itself (spots local to it), so they slide out with it.
func _stash(label: String, mover: Node3D, mode: String, amount: float, at: Vector3, spots: Array, n: int, snd := "drawer", kinds: Array = [], holder: Node3D = null) -> Stash:
	var st := Stash.new()
	st.label = label; st.mover = mover; st.mode = mode; st.amount = amount; st.sound = snd
	st.position = at + Vector3(0, 0.15, 0)
	add_child(st)
	if holder:
		st.fill(holder, spots, n, kinds)
	else:
		st.fill(self, spots.map(func(v): return v + Vector3(0, 0.15, 0)), n, kinds)
	for g in st.grabs:
		if g.kind == "note":
			g.note_id = Notes.next_house_note()
		if holder:
			_lay_flat(g, 0.14)
	return st


## Tall things (bottles, cans) lie down so they fit in a shallow drawer.
func _lay_flat(g: Grab, max_h: float) -> void:
	var lk: Array = Grab.LOOK.get(g.kind, Grab.LOOK["scrap"])
	if lk[0].y > max_h:
		g.rotation = Vector3(PI * 0.5, 0, 0)
		g.position += Vector3(0, lk[0].x, -lk[0].y * 0.5)


## A cupboard / fridge body you can see into: panels on every side but the open front (+z of `facing`).
## One collision box for the whole thing. size/pos like _f (floor-relative).
func _hollow(body: StaticBody3D, size: Vector3, pos: Vector3, facing: float, outer: Color, inner: Color, shelves: Array = []) -> Node3D:
	var n := Node3D.new()
	n.set_meta("vis", true)
	n.position = pos + Vector3(0, 0.15, 0)
	n.rotation.y = facing
	add_child(n)
	var t := 0.03
	var w := size.x; var h := size.y; var d := size.z
	_piece(n, Vector3(w, h, t), Vector3(0, 0, -d * 0.5 + t * 0.5), outer)              # back
	_piece(n, Vector3(t, h, d), Vector3(-w * 0.5 + t * 0.5, 0, 0), outer)               # sides
	_piece(n, Vector3(t, h, d), Vector3(w * 0.5 - t * 0.5, 0, 0), outer)
	_piece(n, Vector3(w, t, d), Vector3(0, h * 0.5 - t * 0.5, 0), outer)                # top
	_piece(n, Vector3(w, 0.1, d), Vector3(0, -h * 0.5 + 0.05, 0), outer)                # bottom / toe kick
	_piece(n, Vector3(w - t * 2.2, h - 0.14, 0.01), Vector3(0, 0.03, -d * 0.5 + t + 0.006), inner)   # inside lining
	for sy in shelves:
		_piece(n, Vector3(w - t * 2.2, 0.025, d - t * 2.0), Vector3(0, sy, 0.0), inner.lightened(0.1))
	if body:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new(); sh.size = size
		cs.shape = sh; cs.position = n.position; cs.rotation.y = facing
		body.add_child(cs)
	return n


## An open-top drawer tray: front panel, sides, back, bottom. Built inside `dn`, front at z = 0, going back to -d.
func _tray(dn: Node3D, w: float, h: float, d: float, c: Color, y0 := 0.0) -> void:
	dn.set_meta("vis", true)
	_piece(dn, Vector3(w, h, 0.03), Vector3(0, y0, -0.015), c)                          # front
	_piece(dn, Vector3(w - 0.06, 0.02, d), Vector3(0, y0 - h * 0.5 + 0.03, -d * 0.5), c.darkened(0.25))
	_piece(dn, Vector3(w - 0.06, h * 0.7, 0.02), Vector3(0, y0 - h * 0.15, -d + 0.01), c.darkened(0.15))
	for sx in [-1, 1]:
		_piece(dn, Vector3(0.02, h * 0.7, d), Vector3(sx * (w * 0.5 - 0.04), y0 - h * 0.15, -d * 0.5), c.darkened(0.15))
	_piece(dn, Vector3(0.12, 0.03, 0.03), Vector3(0, y0, 0.015), Color("c8b070"))       # handle


## Little things that were always in there (not loot, just so it doesn't look empty).
func _clutter(parent: Node3D, at: Vector3, area: Vector2, n: int, palette: Array, max_h := 0.24) -> void:
	for i in n:
		var tall := randf() < 0.5
		var sz := Vector3(randf_range(0.05, 0.1), randf_range(0.12, maxf(0.12, max_h)) if tall else randf_range(0.04, 0.08), randf_range(0.05, 0.1))
		var mi := _piece(parent, sz, at + Vector3(randf_range(-area.x, area.x), sz.y * 0.5, randf_range(-area.y, area.y)), palette[randi() % palette.size()])
		mi.rotation.y = randf() * TAU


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
	var nd := Node3D.new(); nd.position = Vector3(-1.6, 0.6, -2.76); add_child(nd)
	_tray(nd, 0.44, 0.16, 0.4, wood.lightened(0.1))
	_clutter(nd, Vector3(0, -0.04, -0.2), Vector2(0.12, 0.1), randi() % 2, [Color("e8e4d8"), Color("3a3a40"), Color("c8a060")], 0.12)
	_stash("nightstand", nd, "slide", 0.34, Vector3(-1.6, 0.45, -2.5), [Vector3(0.05, -0.04, -0.18)], 1, "drawer",
		[["note", 1]] if randf() < 0.3 else [], nd)
	_f(Vector3(0.14, 0.24, 0.14), Vector3(-1.6, 0.67, -3.05), Color("ffe0a0"))          # lamp
	# dresser with two drawers
	_f(Vector3(0.5, 0.9, 1.1), Vector3(-3.45, 0.45, 0.0), wood, body)
	for i in 2:
		var dd := Node3D.new(); dd.position = Vector3(-3.2, 0.43 + i * 0.36, 0.0); dd.rotation.y = PI * 0.5; add_child(dd)
		_tray(dd, 1.0, 0.28, 0.44, wood.lightened(0.08))
		_clutter(dd, Vector3(0, -0.1, -0.22), Vector2(0.35, 0.12), randi() % 3, [Color("3a5a8a"), Color("8a3a3a"), Color("e8e4d8"), Color("4a4a4a")], 0.15)
		_stash("dresser drawer", dd, "slide", 0.38, Vector3(-2.75, 0.4 + i * 0.36, 0.0), [Vector3(randf_range(-0.25, 0.25), -0.1, -0.2)],
			1 if randf() < 0.75 else 0, "drawer", [], dd)
	_f(Vector3(1.6, 0.02, 1.2), Vector3(-2.6, 0.01, -1.0), bed_c.darkened(0.3))         # rug
	_poster_box(Vector3(-2.9, 1.9, -hz + 0.15), Vector2(0.7, 0.9), 0.0)
	# ---- kitchen
	var cab := Color("e0d8c8") if randf() < 0.5 else Color("7a8a6a")
	var ctr := _hollow(body, Vector3(3.2, 0.9, 0.6), Vector3(1.9, 0.45, -hz + 0.45), 0.0, cab, Color("5a5048"), [0.05])   # counter
	for fp in [[0.3, 0.6], [1.4, 1.5], [2.3, 3.5]]:   # the bits of counter front with no door
		_f(Vector3(fp[1] - fp[0], 0.8, 0.03), Vector3((fp[0] + fp[1]) * 0.5, 0.5, -hz + 0.735), cab)
	_f(Vector3(3.2, 0.1, 0.03), Vector3(1.9, 0.05, -hz + 0.735), cab.darkened(0.3))   # toe kick
	for i in 2:
		_clutter(ctr, Vector3(-1.3 + i * 0.9 + 0.4, -0.33, 0.0), Vector2(0.25, 0.12), randi() % 3,
			[Color("e8e4d8"), Color("3a7ac0"), Color("e0c040"), Color("c84a3a"), Color("8a8a90")])
	_f(Vector3(3.2, 0.05, 0.62), Vector3(1.9, 0.92, -hz + 0.45), Color("3a3a40"))      # countertop
	_f(Vector3(0.6, 0.05, 0.45), Vector3(1.4, 0.95, -hz + 0.45), Color("a0a8b0"))       # sink
	_f(Vector3(0.6, 0.04, 0.5), Vector3(2.6, 0.95, -hz + 0.45), Color("1a1a1a"))        # stove
	for i in 2:   # cabinet doors under the counter
		var cd := Node3D.new(); cd.position = Vector3(0.6 + i * 0.9, 0.5, -hz + 0.76); add_child(cd)
		_piece(cd, Vector3(0.8, 0.7, 0.04), Vector3(0.4, 0, 0), cab.darkened(0.08))
		var cst := _stash("cabinet", cd, "swing", -1.5, Vector3(1.0 + i * 0.9, 0.5, -hz + 1.1), [Vector3(1.0 + i * 0.9 + randf_range(-0.15, 0.15), 0.12, -hz + 0.5)], 1 if randf() < 0.7 else 0)
		if i == 1 and randf() < 0.18:
			_cat_in(cst, cd)
	_f(Vector3(3.2, 0.7, 0.35), Vector3(1.9, 2.1, -hz + 0.3), cab)                      # wall cabinets
	# fridge: door swings open, water and food inside
	var fr := _hollow(body, Vector3(0.75, 1.85, 0.85), Vector3(hx - 0.6, 0.92, -1.4), -PI * 0.5, Color("dcdcdc"), Color("f4f6f8"), [-0.35, 0.2])
	_piece(fr, Vector3(0.69, 0.03, 0.7), Vector3(0, 0.62, 0.05), Color("c8ccd0"))     # freezer shelf
	for k in randi() % 4 + 1:   # what's left in there: a jug, takeout, jars gone bad
		var shelf: float = [-0.825, -0.337, 0.213][randi() % 3]
		var it := _piece(fr, Vector3(0.1, 0.18, 0.1) if randf() < 0.4 else Vector3(0.14, 0.08, 0.12),
			Vector3(randf_range(-0.25, 0.25), shelf + 0.1, randf_range(0.05, 0.3)), [Color("f0f0e8"), Color("c8a060"), Color("6a8a3a"), Color("c84a3a"), Color("e8d890")][randi() % 5])
		it.position.y = shelf + it.mesh.size.y * 0.5
	var fd := Node3D.new(); fd.position = Vector3(hx - 1.04, 0.15, -1.0); add_child(fd)
	_piece(fd, Vector3(0.04, 1.8, 0.8), Vector3(0, 0.92, -0.4), Color("e8e8e8"))
	_piece(fd, Vector3(0.05, 0.5, 0.05), Vector3(-0.04, 1.1, -0.7), Color("a0a0a8"))
	_stash("fridge", fd, "swing", 1.6, Vector3(hx - 1.3, 1.0, -1.4), [Vector3(hx - 0.55, 1.14, -1.3), Vector3(hx - 0.55, 0.59, -1.5), Vector3(hx - 0.5, 0.1, -1.4)],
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
	# bookshelf: open front against the side wall, four shelves of books (floor is at y 0.15)
	var bx := hx - 0.28
	_f(Vector3(0.02, 1.8, 0.9), Vector3(hx - 0.13, 1.05, 1.6), wood.darkened(0.15))     # back
	for sz in [1.165, 2.035]:
		_f(Vector3(0.32, 1.8, 0.03), Vector3(bx, 0.9, sz), wood, body)                  # sides
	_f(Vector3(0.34, 0.03, 0.93), Vector3(bx, 1.935, 1.6), wood)                       # top
	for shelf_y in [0.17, 0.6, 1.03, 1.46]:
		_f(Vector3(0.32, 0.025, 0.87), Vector3(bx, shelf_y, 1.6), wood)
		var z := 1.19
		while z < 1.98:
			var bw := randf_range(0.03, 0.06)
			var bh := randf_range(0.2, 0.33)
			if randf() < 0.85:
				_f(Vector3(0.22, bh, bw), Vector3(bx - 0.02, shelf_y + 0.012 + bh * 0.5, z + bw * 0.5),
					[Color("8a2a2a"), Color("2a4a7a"), Color("c8a040"), Color("2a6a4a"), Color("e8e0d0"), Color("4a2a5a"), Color("1a1a1a")][randi() % 7])
			z += bw + 0.005
	_f(Vector3(1.0, 0.05, 0.8), Vector3(2.1, 0.75, 0.6), wood.lightened(0.1))          # dining table
	_f(Vector3(0.1, 0.72, 0.1), Vector3(2.1, 0.36, 0.6), wood)
	var chair := _f(Vector3(0.42, 0.45, 0.42), Vector3(2.1, 0.22, 1.3), wood, body)
	if randf() < 0.5:
		chair.rotation = Vector3(0, 0.6, 1.4)   # knocked over
		chair.position.y = 0.36
	_details(hx, hz, wood, fab)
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
		var ph := Grab.make(self, Vector3(hx - 0.3, 1.952, 1.6), "photo", 1)   # standing on top of the bookshelf
		ph.rotation = Vector3(0, 0, -0.12)     # facing into the room, leaning back on its stand
		ph.enabled = true
		ph.set_meta("owner", owner_name)
		_label3d(Vector3(hx - 0.36, 2.38, 1.6), "%s's family" % owner_name)
	# a loose floorboard with the good stuff: no prompt until Bella sniffs it out
	if randf() < 0.4:
		var fb := Node3D.new(); fb.position = Vector3(0.6, 0.16, -0.4); add_child(fb)
		_piece(fb, Vector3(0.9, 0.03, 0.25), Vector3(0, 0, 0), Color("8a6a4a").darkened(0.12))
		var hs := _stash("loose floorboard", fb, "lift", -1.2, Vector3(0.6, 0.1, -0.4), [Vector3(0.45, 0.02, -0.4), Vector3(0.75, 0.02, -0.4)], 2, "creak",
			[[["rifle", 12], ["shells", 4], ["bandage", 2], ["ammo", 14]][randi() % 4], [["bandage", 1], ["water", 1], ["fruit", 2]][randi() % 3]])
		hs.hidden = true
		hs.goodies = true
		for gg in hs.grabs:   # under the floor until the board comes up, then they're sitting in the hole
			_lay_flat(gg, 0.1)
			gg.position.y -= 0.4
		var hole := _piece(null, Vector3(0.86, 0.01, 0.22), Vector3(0.6, 0.152, -0.4), Color("140e0a"))
		hole.visible = false
		hs.on_open = func():
			hole.visible = true
			for gg in hs.grabs:
				if is_instance_valid(gg):
					gg.position.y += 0.4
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
		var lines := [["Elijah", "AH- it's a CAT. Bruh. It's a cat. My heart was finna give out."]]
		if "jordan" in who:
			lines.append(["Jordan", "I did NOT scream. That was you. On God that was you."])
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
