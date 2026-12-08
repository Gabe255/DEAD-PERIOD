class_name Landmarks
## The big places the story needs: Hollowbrook High (walk-in: hallway with lockers, two classrooms,
## the cafeteria, the gym where people tried to hide, the main office with the PA, the nurse's office)
## and the county 911 dispatch center out east, where Mom worked.

const SCHOOL := Vector3(-76, 0, 92)          # centre of the building; the front doors face +x, down Main Street
const DISPATCH := Vector2(128, -30)          # the 911 center; front faces -x, toward town
const BRICK := Color("a8584a")
const TILE := Color("9a8e78")
const PAINT := Color("d8d0b8")
const LOCKER := Color("2e4a86")
const OPEN_LOCKERS := [-17.1, -8.6, 6.4, 11.4]   # lockers you can open (their left edge x)


## Level the ground under both (before the terrain is built).
static func flatten(w: Node) -> void:
	var dh: float = w._raw_height(0.0, 92.0) * 0.4      # same as Main Street
	for x in range(-98, -52, 8):
		for z in range(68, 118, 8):
			w._flatten.append([Vector2(x, z), 7.0, dh])
	var h2: float = w._raw_height(DISPATCH.x, DISPATCH.y) * 0.4
	for x in range(-24, 26, 8):
		for z in range(-20, 22, 8):
			w._flatten.append([DISPATCH + Vector2(x, z), 7.0, h2])
	# the access road from the end of Maple Street
	for z in range(46, -34, -6):
		w._flatten.append([Vector2(104, z), 5.0, lerpf(w._raw_height(104.0, 46.0) * 0.4, h2, (46.0 - z) / 80.0)])
	for x in range(104, 116, 6):
		w._flatten.append([Vector2(x, -30), 5.0, h2])


static func build(w: Node) -> void:
	_school(w)
	_dispatch(w)


# =============================================================================================
# HOLLOWBROOK HIGH   (local x: back -20 .. front +20, z: -22 .. 22)
# =============================================================================================
static func _school(w: Node) -> void:
	var b := Bld.new()
	w.add_child(b)
	var y: float = w.height_at(SCHOOL.x, SCHOOL.z)
	b.global_position = Vector3(SCHOOL.x, y, SCHOOL.z)
	b.add_to_group("map_bld"); b.set_meta("foot", Vector2(40, 44)); b.set_meta("label", "SCHOOL")
	var H := 4.5; var GH := 7.5
	# floors
	b.box(Vector3(40, 0.15, 44), Vector3(0, 0.075, 0), TILE, true)
	b.box(Vector3(29.6, 0.02, 19.6), Vector3(-5, 0.16, 12), Color("c8924a"), false, "planks")    # gym floor
	b.box(Vector3(13.6, 0.02, 19.6), Vector3(-13, 0.16, -12), Color("c8c0a8"))                  # cafeteria tile
	# outside walls
	b.wall(Vector2(20, -22), Vector2(20, 22), H, BRICK, [[0.0, 3.2, 2.9]], "brick", 0.3)           # front, main doors
	b.wall(Vector2(-20, -22), Vector2(-20, 2), H, BRICK, [], "brick", 0.3)
	b.wall(Vector2(-20, 2), Vector2(-20, 22), GH, BRICK, [], "brick", 0.3)
	b.wall(Vector2(-20, -22), Vector2(20, -22), H, BRICK, [], "brick", 0.3)
	b.wall(Vector2(-20, 22), Vector2(10, 22), GH, BRICK, [], "brick", 0.3)
	b.wall(Vector2(10, 22), Vector2(20, 22), H, BRICK, [], "brick", 0.3)
	# inside walls
	b.wall(Vector2(-20, -2), Vector2(20, -2), H, PAINT, [[14.0, 1.6, 2.3], [1.0, 1.6, 2.3], [-13.0, 3.0, 2.6]], "", 0.15)
	b.wall(Vector2(-20, 2), Vector2(10, 2), H, PAINT, [[-5.0, 3.0, 2.6]], "", 0.15)
	b.box(Vector3(30, GH - H, 0.3), Vector3(-5, (H + GH) * 0.5, 2), BRICK, true, "siding")    # gym walls above the roofline
	b.wall(Vector2(10, 2), Vector2(20, 2), H, PAINT, [[15.0, 1.6, 2.3]], "", 0.15)
	b.wall(Vector2(8, -22), Vector2(8, -2), H, PAINT, [], "", 0.15)
	b.wall(Vector2(-6, -22), Vector2(-6, -2), H, PAINT, [], "", 0.15)
	b.wall(Vector2(10, 2), Vector2(10, 22), H, PAINT, [], "", 0.15)
	b.box(Vector3(0.3, GH - H, 20), Vector3(10, (H + GH) * 0.5, 12), BRICK, true, "siding")
	b.wall(Vector2(10, 12), Vector2(20, 12), H, PAINT, [[15.0, 1.6, 2.3]], "", 0.15)
	# roofs + ceilings
	b.box(Vector3(40.6, 0.3, 24.6), Vector3(0, H + 0.15, -10), Color("5a5650"), true)
	b.box(Vector3(10.6, 0.3, 20.6), Vector3(15, H + 0.15, 12), Color("5a5650"), true)
	b.box(Vector3(30.6, 0.3, 20.6), Vector3(-5, GH + 0.15, 12), Color("5a5650"), true)
	b.box(Vector3(39.4, 0.05, 23.6), Vector3(0, H - 0.03, -10), Color("e8e4dc"))
	# windows outside (front and sides) + a stripe of trim
	for z in [-18.0, -14.0, -10.0, -6.0, 6.0, 10.0, 14.0, 18.0]:
		b.d(Vector3(0.08, 1.4, 2.4), Vector3(20.16, 2.1, z), Color("3a4658"))
		b.d(Vector3(0.1, 0.12, 2.6), Vector3(20.18, 1.35, z), Color("e8e0d0"))
	for x in [-16.0, -10.0, -2.0, 4.0, 12.0, 17.0]:
		for s in [-1, 1]:
			if s > 0 and x < 10.0:
				continue
			b.d(Vector3(2.4, 1.4, 0.08), Vector3(x, 2.1, s * 22.16), Color("3a4658"))
	for x in [-16.0, -10.0, -2.0, 4.0]:    # high gym windows
		b.d(Vector3(2.4, 1.2, 0.08), Vector3(x, 6.0, 22.16), Color("3a4658"))
	b.d(Vector3(0.1, 0.3, 44.6), Vector3(20.2, H - 0.3, 0), Color("e8e0d0"))
	# entrance: two brick pillars and a tall front over the doors, with the name on it
	for s in [-1, 1]:
		b.d(Vector3(0.6, H + 2.2, 0.6), Vector3(20.45, (H + 2.2) * 0.5, s * 2.1), BRICK.lightened(0.1), true)
	b.d(Vector3(0.6, H + 2.2 - 3.0, 4.8), Vector3(20.45, 3.0 + (H + 2.2 - 3.0) * 0.5, 0), BRICK.lightened(0.1))
	b.label("HOLLOWBROOK HIGH", Vector3(20.8, H + 0.4, 0), PI * 0.5, 0.012, Color("f0e8d8"), Color("301010"), 96)
	b.d(Vector3(3, 0.3, 6), Vector3(21.6, 0.15, 0), Color("9a9890"))                                # front step
	for s in [-1, 1]:   # flagpole, bike rack
		b.d(Vector3(0.12, 0.8, 0.12), Vector3(23.5, 0.4, s * 5.0), Color("8a8a8a"))
	b.d(Vector3(0.1, 0.7, 4.0), Vector3(22.5, 0.35, 10.0), Color("6a6a70"), true)
	# the front doors: shut (zombies inside can't get out) until you push them open
	var doors: Array = []
	for s in [-1, 1]:
		var dp := b.part(Vector3(20, 0.15, s * 1.6), 0.0)
		b.on(dp, Vector3(0.1, 2.7, 1.58), Vector3(0, 1.35, -s * 0.8), Color("2a3a4a"))
		b.on(dp, Vector3(0.12, 0.9, 1.0), Vector3(0, 1.7, -s * 0.8), Color("8aa0b0"))
		doors.append(dp)
	var dcs := CollisionShape3D.new(); var dsh := BoxShape3D.new(); dsh.size = Vector3(0.3, 2.8, 3.2)
	dcs.shape = dsh; dcs.position = Vector3(20, 1.5, 0); b.body.add_child(dcs)
	var du: Array = []
	du.append(b.use(Vector3(20.6, 1.0, 0), "E  Push open the school doors", func():
		du[0].enabled = false
		dcs.disabled = true
		Sfx.play("door", b.to_global(Vector3(20, 1, 0)), -2.0)
		for k in 2:
			var tw: Tween = doors[k].create_tween()
			tw.tween_property(doors[k], "rotation:y", [-1.4, 1.4][k], 0.5)
		Game.toast.emit("Hollowbrook High. Quiet. Too quiet.")
		Game.journal_note("Went back inside the school. Didn't think I'd ever see it again.")))
	_hallway(b)
	_classroom(b, 14.0, "LAST DAY!!\nHave an AMAZING summer\n- Ms. Carter", true)
	_classroom(b, 1.0, "STAY IN YOUR SEATS.\nWAIT FOR YOUR PARENTS.\nDO NOT OPEN THE DOOR.", false)
	_cafeteria(b)
	_gym(b, w)
	_office(b, w)
	_nurse(b)
	b.finish()
	# who's still here
	var spots := [Vector3(6, 0, 0), Vector3(-12, 0, 0.5), Vector3(15, 0, -9), Vector3(-1, 0, -15), Vector3(-12, 0, -10.2), Vector3(-16, 0, -14.8),
		Vector3(-12, 0, 8), Vector3(0, 0, 15), Vector3(3, 0, 6), Vector3(12, 0, 7.5)]
	for i in spots.size():
		var p: Vector3 = b.to_global(spots[i])
		var z = w._spawn_at("runner" if i == 7 else "walker", Vector2(p.x, p.z))
		z.global_position.y = y + 0.4
	# a kid who hid in the gym
	w._survivor(Survivor.make_generic(66), b.to_global(Vector3(-4, 1.06, 19.6)), 0.0)


static func _hallway(b: Bld) -> void:
	# lockers down both walls of the hallway, with gaps at the doorways
	var doors_n := [14.0, 1.0, -13.0]
	var doors_s := [-5.0, 15.0]
	for side in [-1, 1]:
		var zz: float = side * 1.72
		var gaps: Array = doors_n if side < 0 else doors_s
		var run_start := -19.6
		var x := -19.6
		while x < 16.0:
			var blocked := false
			for g in gaps:
				if absf(x - g) < (2.0 if g in [-13.0, -5.0] else 1.2):
					blocked = true
			if blocked or x >= 15.5:
				if x - run_start > 0.4:
					b.solid(Vector3(x - run_start, 1.9, 0.45), Vector3((x + run_start) * 0.5, 1.1, zz))
				run_start = x + 0.5
			else:
				var c: Color = LOCKER if int(x * 2) % 7 != 0 else LOCKER.darkened(0.15)
				var openable := false
				for ox in OPEN_LOCKERS:
					if absf(x - ox) < 0.05:
						openable = true
				if openable:   # see-through: back, sides, a shelf (the door is its own part)
					b.d(Vector3(0.48, 1.9, 0.03), Vector3(x + 0.25, 1.1, zz + side * 0.19), c.darkened(0.3))
					for sx in [-0.225, 0.225]:
						b.d(Vector3(0.03, 1.9, 0.42), Vector3(x + 0.25 + sx, 1.1, zz), c)
					b.d(Vector3(0.44, 0.03, 0.4), Vector3(x + 0.25, 1.205, zz), c.darkened(0.2))
					b.d(Vector3(0.44, 0.05, 0.4), Vector3(x + 0.25, 0.175, zz), c.darkened(0.2))
					b.d(Vector3(0.48, 0.03, 0.42), Vector3(x + 0.25, 2.035, zz), c)
					x += 0.5
					continue
				b.d(Vector3(0.48, 1.9, 0.42), Vector3(x + 0.25, 1.1, zz), c)
				for vy in [1.75, 1.85]:
					b.d(Vector3(0.3, 0.03, 0.02), Vector3(x + 0.25, vy, zz - side * 0.22), c.darkened(0.4))
			x += 0.5
		if x - run_start > 0.4:
			b.solid(Vector3(x - run_start, 1.9, 0.45), Vector3((x + run_start) * 0.5, 1.1, zz))
	# a few lockers you can open: whatever kids left behind
	for ox in OPEN_LOCKERS:
		var lx: float = ox + 0.25          # the locker's centre
		var side := -1 if lx < 0 else 1
		var zf: float = side * 1.72 - side * 0.225
		var dp := b.part(Vector3(lx + 0.235, 0.15, zf), 0.0)
		b.on(dp, Vector3(0.46, 1.86, 0.03), Vector3(-0.235, 0.95, 0), LOCKER.lightened(0.15))
		b.on(dp, Vector3(0.3, 0.03, 0.02), Vector3(-0.235, 1.65, -side * 0.02), LOCKER.darkened(0.4))
		b.stash("locker", dp, "swing", -1.7 * side, Vector3(lx, 1.0, zf - side * 0.3), b, [Vector3(lx, 1.23, side * 1.72), Vector3(lx, 0.21, side * 1.72)],
			randi() % 2 + 1, [[["fruit", 1], ["water", 1], ["bandage", 1], ["battery", 2], ["firecracker", 2], ["note", 1]][randi() % 6]])
	# trophy case by the front doors, banner, floor clutter, ceiling lights
	b.d(Vector3(2.6, 2.0, 0.5), Vector3(18.4, 1.15, -1.7), Color("6a4a30"), true)
	b.d(Vector3(2.4, 1.2, 0.05), Vector3(18.4, 1.5, -1.43), Color("a0c0d0"))
	for k in 4:
		b.d(Vector3(0.2, 0.35, 0.2), Vector3(17.6 + k * 0.5, 1.15 + (k % 2) * 0.55, -1.65), Color("d8b040"))
	b.label("GO HAWKS!", Vector3(-19.82, 3.1, 0), PI * 0.5, 0.012, Color("f0d040"), Color("5a1010"), 64)
	b.d(Vector3(0.05, 1.0, 3.4), Vector3(-19.84, 3.1, 0), Color("7a1a1a"))
	for k in 9:
		b.d(Vector3(0.35, 0.04, 0.45), Vector3(randf_range(-18, 18), 0.17, randf_range(-1.2, 1.2)), Color("eeeae0"), false, randf() * TAU)
	for k in 3:
		b.d(Vector3(0.45, 0.35, 0.25), Vector3(randf_range(-16, 16), 0.32, randf_range(-1.0, 1.0)), [Color("c03030"), Color("3050a0"), Color("2a2a2a")][k], false, randf() * TAU)
	b.d(Vector3(1.4, 0.01, 0.6), Vector3(4.0, 0.17, 0.3), Color(0.35, 0.03, 0.03))
	for x in range(-18, 20, 6):
		b.glow(Vector3(1.2, 0.04, 0.5), Vector3(x, H_CEIL() - 0.05, 0), Color("f4f0e0"), 0.6)
	b.light(Vector3(10, 3.8, 0), 0.7, 11.0)
	b.light(Vector3(-8, 3.8, 0), 0.7, 11.0)


static func H_CEIL() -> float:
	return 4.45


static func _desk(b: Bld, at: Vector3, face: float) -> void:
	b.d(Vector3(0.7, 0.05, 0.55), at + Vector3(0, 0.76, 0), Color("c8a878"), false, face)
	b.d(Vector3(0.6, 0.6, 0.04), at + Vector3(0, 0.45, 0), Color("6a6a70"), false, face)
	b.d(Vector3(0.42, 0.05, 0.42), at + Vector3(0.5 * cos(face), 0.47, -0.5 * sin(face)), Color("3a5a8a"), false, face)
	b.d(Vector3(0.05, 0.45, 0.42), at + Vector3(0.72 * cos(face), 0.7, -0.72 * sin(face)), Color("3a5a8a"), false, face)
	b.solid(Vector3(0.7, 0.8, 0.55), at + Vector3(0, 0.4, 0), face)


static func _classroom(b: Bld, cx: float, board: String, board_east: bool) -> void:
	# cx = the doorway's x; the room is the 14x20 block south of the hallway (z -22..-2)
	var x0 := 8.0 if board_east else -6.0
	var x1 := 20.0 if board_east else 8.0
	var front := x0 + 0.12 if board_east else x1 - 0.12     # the wall with the chalkboard
	var facing := 0.0 if board_east else PI                 # desks face the board
	var dir := -1.0 if board_east else 1.0                  # toward the board
	b.d(Vector3(0.05, 1.3, 4.0), Vector3(front - dir * 0.04, 1.9, -12), Color("2a4a3a"))
	b.d(Vector3(0.12, 0.08, 4.0), Vector3(front - dir * 0.1, 1.22, -12), Color("8a6a4a"))
	var lb := b.label(board, Vector3(front - dir * 0.08, 1.95, -12), PI * 0.5 if board_east else -PI * 0.5, 0.0045, Color("f0f0e8"), Color(0, 0, 0, 0), 48)
	lb.modulate = Color(1, 1, 1, 0.9)
	# teacher's desk, with a drawer
	var tx: float = front - dir * 1.6
	b.d(Vector3(0.8, 0.78, 1.6), Vector3(tx, 0.54, -9.5), Color("7a5a3a"), true)
	var dr := b.part(Vector3(tx - dir * 0.42, 0.66, -9.5), PI * 0.5 * -dir)
	b.on(dr, Vector3(0.6, 0.14, 0.03), Vector3(0, 0, 0), Color("8a6a4a"))
	b.on(dr, Vector3(0.56, 0.02, 0.4), Vector3(0, -0.06, -0.2), Color("6a4a2a"))
	b.stash("desk drawer", dr, "slide", 0.4, Vector3(tx - dir * 0.6, 0.6, -9.5), dr, [Vector3(0, -0.05, -0.15)], 1,
		[[["ammo", 6], ["bandage", 1], ["note", 1], ["battery", 2]][randi() % 4]])
	b.d(Vector3(0.3, 0.25, 0.2), Vector3(tx, 1.06, -10.0), Color("c84a3a"))      # apple / mug
	# 4 rows of 4 desks, a few knocked out of line
	for r in 4:
		for c in 4:
			var px: float = front - dir * (3.2 + r * 1.9)
			var pz: float = -18.5 + c * 2.2
			var f2 := facing + (randf_range(-0.5, 0.5) if randf() < 0.2 else 0.0)
			if not board_east and r == 3 and c >= 2:
				continue    # dragged to the door as a barricade
			_desk(b, Vector3(px, 0.15, pz), f2)
	if not board_east:   # the barricade
		for k in 3:
			_desk(b, Vector3(1.0 + k * 0.6 - 0.6, 0.15, -3.0), randf() * TAU)
	# windows on the outside wall, light, a clock
	for wx in [x0 + 3.0, x0 + 7.0, x0 + 11.0]:
		if wx < x1:
			b.d(Vector3(2.4, 1.4, 0.05), Vector3(wx, 2.1, -21.82), Color("a8c0d0"))
	b.d(Vector3(0.05, 0.4, 0.4), Vector3(front - dir * 0.04, 3.4, -12), Color("f0f0f0"))
	b.glow(Vector3(1.2, 0.04, 0.5), Vector3((x0 + x1) * 0.5, 4.4, -12), Color("f4f0e0"), 0.5)
	b.light(Vector3((x0 + x1) * 0.5, 3.6, -12), 0.55, 10.0)


static func _cafeteria(b: Bld) -> void:
	for k in 3:   # long tables with benches
		var z := -17.0 + k * 4.5
		b.d(Vector3(9.0, 0.06, 1.0), Vector3(-13, 0.78, z), Color("c8c0b0"), false)
		b.solid(Vector3(9.0, 0.8, 1.0), Vector3(-13, 0.45, z))
		for s in [-1, 1]:
			b.d(Vector3(9.0, 0.06, 0.35), Vector3(-13, 0.47, z + s * 0.8), Color("4a6a9a"))
		for t in 4:
			if randf() < 0.6:
				b.d(Vector3(0.45, 0.03, 0.32), Vector3(-16.5 + t * 2.2 + randf(), 0.83, z + randf_range(-0.2, 0.2)), Color("7a8a9a"), false, randf_range(-0.3, 0.3))
				b.d(Vector3(0.14, 0.06, 0.14), Vector3(-16.5 + t * 2.2 + 0.3, 0.87, z), Color("e0c040"))
	# serving line along the back wall
	b.d(Vector3(10.0, 1.0, 0.9), Vector3(-13, 0.65, -21.2), Color("b8bcc0"), true)
	b.d(Vector3(10.0, 0.05, 1.1), Vector3(-13, 1.17, -21.2), Color("e0e4e8"))
	for k in 4:
		b.d(Vector3(0.9, 0.12, 0.6), Vector3(-17 + k * 2.4, 1.24, -21.2), Color("8a8e92"))
	b.label("LUNCH", Vector3(-13, 3.2, -21.85), 0.0, 0.012, Color("f0e8d0"), Color("2a5a2a"), 64)
	# the kitchen fridge: open it for what's left
	b.d(Vector3(1.0, 2.0, 0.05), Vector3(-7.2, 1.15, -21.6), Color("d8dcdc"))
	b.d(Vector3(0.05, 2.0, 0.85), Vector3(-7.72, 1.15, -21.2), Color("d8dcdc"))
	b.d(Vector3(0.05, 2.0, 0.85), Vector3(-6.68, 1.15, -21.2), Color("d8dcdc"))
	b.d(Vector3(1.0, 0.05, 0.85), Vector3(-7.2, 2.13, -21.2), Color("d8dcdc"))
	b.d(Vector3(0.95, 0.03, 0.8), Vector3(-7.2, 0.9, -21.2), Color("eef0f0"))
	b.d(Vector3(0.95, 0.03, 0.8), Vector3(-7.2, 1.5, -21.2), Color("eef0f0"))
	b.d(Vector3(1.0, 0.1, 0.85), Vector3(-7.2, 0.2, -21.2), Color("d8dcdc"))
	b.solid(Vector3(1.0, 2.0, 0.9), Vector3(-7.2, 1.15, -21.2))
	var fd := b.part(Vector3(-7.7, 0.15, -20.76), 0.0)
	b.on(fd, Vector3(1.0, 2.0, 0.05), Vector3(0.5, 1.0, 0), Color("e8ecec"))
	b.on(fd, Vector3(0.05, 0.6, 0.06), Vector3(0.9, 1.2, 0.05), Color("9aa0a8"))
	b.stash("fridge", fd, "swing", -1.6, Vector3(-7.2, 1.0, -20.2), b, [Vector3(-7.3, 0.92, -21.2), Vector3(-7.1, 1.52, -21.25)], 2, [["water", 1], ["fruit", 1]], "fridge")
	# vending machine: give it a shake
	b.d(Vector3(1.0, 1.9, 0.8), Vector3(-6.75, 1.1, -5.0), Color("c83a2a"), true, PI * 0.5)
	b.glow(Vector3(0.05, 1.1, 0.6), Vector3(-7.27, 1.35, -5.0), Color("e0e8f0"), 0.4)
	var shook := [0]
	var vu: Array = []
	vu.append(b.use(Vector3(-7.6, 1.0, -5.0), "E  Shake the vending machine", func():
		shook[0] += 1
		var at: Vector3 = b.to_global(Vector3(-7, 1, -5))
		Sfx.play("knock", at, 0.0)
		for z in b.get_tree().get_nodes_in_group("enemies"):   # it's LOUD
			if not z.dead and z.global_position.distance_to(at) < 14.0 and z.has_method("lure"):
				z.lure(at)
		if shook[0] >= 2:
			Game.add_item(["fruit", "water"][randi() % 2], 1)
			Game.toast.emit("Something drops out. Lunch.")
			vu[0].enabled = false
		else:
			Game.toast.emit("It rattles. Something's stuck in there. (Loud!)")))
	b.glow(Vector3(1.2, 0.04, 0.5), Vector3(-13, 4.4, -12), Color("f4f0e0"), 0.5)
	b.light(Vector3(-13, 3.6, -12), 0.6, 12.0)


static func _gym(b: Bld, _w: Node) -> void:
	# court lines, two hoops, bleachers, and a little camp where people tried to wait it out
	b.d(Vector3(26, 0.01, 0.1), Vector3(-5, 0.175, 12), Color("f0f0f0"))
	b.d(Vector3(0.1, 0.01, 18), Vector3(-5, 0.175, 12), Color("f0f0f0"))
	for hx in [-19.4, 9.4]:
		var s := 1.0 if hx < 0 else -1.0
		b.d(Vector3(0.12, 3.2, 0.12), Vector3(hx, 1.75, 12), Color("8a8a90"), true)
		b.d(Vector3(0.1, 1.1, 1.8), Vector3(hx + s * 0.6, 3.3, 12), Color("f0f0f0"))
		b.d(Vector3(0.1, 0.45, 0.6), Vector3(hx + s * 0.62, 3.2, 12), Color("c03030"))
		b.d(Vector3(0.45, 0.04, 0.45), Vector3(hx + s * 0.9, 3.0, 12), Color("e86a20"))
		b.d(Vector3(0.6, 0.06, 0.06), Vector3(hx + s * 0.35, 3.3, 12), Color("8a8a90"))
	for k in 4:   # bleachers up the north wall
		b.d(Vector3(22, 0.45, 0.9), Vector3(-6, 0.38 + k * 0.45, 21.4 - (3 - k) * 0.9), Color("a07a4a"), true)
	b.label("HAWKS", Vector3(-5, 5.8, 21.82), PI, 0.03, Color("e0c040"), Color("5a1010"), 96)
	for k in 5:   # cots and blankets, a pile of supplies
		var cz := 6.0 + k * 1.6
		b.d(Vector3(1.9, 0.35, 0.8), Vector3(4.5, 0.33, cz), Color("5a6a4a"), true)
		b.d(Vector3(1.6, 0.06, 0.75), Vector3(4.4, 0.53, cz), [Color("8a3a3a"), Color("3a5a8a"), Color("c8b070")][k % 3])
	for k in 6:
		b.d(Vector3(0.6, 0.45, 0.5), Vector3(7.5 + (k % 2) * 0.7, 0.38 + (k / 2) * 0.45, 18.5), Color("a08a5a"), true)
	b.d(Vector3(3.0, 0.9, 2.0), Vector3(-15, 0.6, 4.0), Color("3a6a9a"), true)      # stacked mats by the door
	b.d(Vector3(1.2, 0.01, 0.7), Vector3(-2.0, 0.18, 9.0), Color(0.35, 0.03, 0.03))
	b.light(Vector3(-5, 6.5, 12), 0.9, 20.0)
	for gx in [-14.0, -5.0, 4.0]:
		b.glow(Vector3(1.0, 0.1, 1.0), Vector3(gx, 7.3, 12), Color("f4f0e0"), 0.5)


static func _office(b: Bld, w: Node) -> void:
	b.d(Vector3(8.0, 1.1, 0.6), Vector3(15, 0.7, 5.0), Color("8a6a4a"), true)        # front counter
	b.d(Vector3(8.2, 0.05, 0.8), Vector3(15, 1.27, 5.0), Color("c8b898"))
	for k in 2:
		b.d(Vector3(1.4, 0.75, 0.7), Vector3(13 + k * 4, 0.52, 9.5), Color("7a5a3a"), true)
		b.d(Vector3(0.5, 0.35, 0.05), Vector3(13 + k * 4, 1.1, 9.6), Color("1a1a20"))
	b.d(Vector3(0.6, 1.4, 0.6), Vector3(19.4, 0.85, 10.8), Color("8a8e92"), true)     # filing cabinet
	var fc := b.part(Vector3(19.4, 1.25, 10.49), PI)
	b.on(fc, Vector3(0.5, 0.3, 0.03), Vector3(0, 0, 0), Color("9aa0a4"))
	b.on(fc, Vector3(0.48, 0.02, 0.45), Vector3(0, -0.12, -0.24), Color("8a8e92"))
	b.stash("filing cabinet", fc, "slide", 0.45, Vector3(19.0, 1.2, 10.2), fc, [Vector3(0, -0.11, -0.22)], 1, [["note", 1]])
	b.label("MAIN OFFICE", Vector3(15, 2.9, 2.12), 0.0, 0.008, Color("1a1a1a"), Color(0, 0, 0, 0), 48)
	b.light(Vector3(15, 3.6, 7), 0.55, 9.0)
	# the PA system: your voice in every room. Calls every zombie in the school to the gym.
	b.d(Vector3(0.4, 0.3, 0.3), Vector3(17, 1.2, 9.5), Color("3a3a40"))
	b.d(Vector3(0.04, 0.3, 0.04), Vector3(17, 1.45, 9.4), Color("2a2a2a"))
	var used := [0.0]
	b.use(Vector3(17, 1.1, 9.0), "E  Use the PA system (calls them to the gym)", func():
		var now := Time.get_ticks_msec() / 1000.0
		if now - used[0] < 45.0:
			Game.toast.emit("The PA's still crackling. Give it a minute.")
			return
		used[0] = now
		var gym: Vector3 = b.to_global(Vector3(-5, 0.2, 12))
		Sfx.play("pop", b.to_global(Vector3(17, 2, 9)), 2.0)
		Game.toast.emit("Your voice booms through the whole school. Everything shuffles toward the gym.")
		var bt = w.get("banter")
		if bt:
			bt.say("Elijah", "Attention students... the gym is now serving... you. Go 'head.")
		for z in b.get_tree().get_nodes_in_group("enemies"):
			if not z.dead and z.global_position.distance_to(gym) < 70.0 and z.has_method("lure"):
				z.lure(gym)
		Game.stat("pa", 1))


static func _nurse(b: Bld) -> void:
	b.d(Vector3(2.0, 0.6, 0.9), Vector3(17.5, 0.45, 20.6), Color("e8e8f0"), true)    # cot
	b.d(Vector3(0.6, 0.12, 0.8), Vector3(18.2, 0.8, 20.6), Color("f8f8ff"))
	b.label("E\nF P\nT O Z\nL P E D", Vector3(10.13, 1.8, 17), PI * 0.5, 0.004, Color("1a1a1a"), Color(0, 0, 0, 0), 48)
	b.d(Vector3(0.03, 0.9, 0.6), Vector3(10.1, 1.8, 17), Color("f8f8f0"))
	b.d(Vector3(0.6, 0.85, 0.5), Vector3(11.0, 0.58, 21.4), Color("e8e8e8"), true)  # sink
	# the medicine cabinet: bandages if you're lucky
	b.d(Vector3(1.0, 1.0, 0.05), Vector3(14.5, 1.7, 21.82), Color("e0e0e8"))
	b.d(Vector3(0.05, 1.0, 0.35), Vector3(14.0, 1.7, 21.65), Color("e0e0e8"))
	b.d(Vector3(0.05, 1.0, 0.35), Vector3(15.0, 1.7, 21.65), Color("e0e0e8"))
	b.d(Vector3(1.0, 0.05, 0.35), Vector3(14.5, 1.2, 21.65), Color("e0e0e8"))
	b.d(Vector3(1.0, 0.05, 0.35), Vector3(14.5, 2.2, 21.65), Color("e0e0e8"))
	b.d(Vector3(0.95, 0.03, 0.3), Vector3(14.5, 1.7, 21.65), Color("f0f0f8"))
	var md := b.part(Vector3(14.0, 1.7, 21.47), 0.0)
	b.on(md, Vector3(1.0, 1.0, 0.04), Vector3(0.5, 0, 0), Color("f0f0f8"))
	b.on(md, Vector3(0.2, 0.2, 0.05), Vector3(0.5, 0.1, 0.02), Color("d03030"))
	b.stash("medicine cabinet", md, "swing", -1.6, Vector3(14.5, 1.5, 20.8), b, [Vector3(14.3, 1.23, 21.65), Vector3(14.7, 1.73, 21.65)], 2, [["bandage", 2], ["bandage", 1]])
	b.light(Vector3(15, 3.6, 17), 0.5, 8.0)


# =============================================================================================
# HOLLOWBROOK COUNTY 911   (local x: back -12 .. front +12, z: -9 .. 9; rotated so the front faces town)
# =============================================================================================
static func _dispatch(w: Node) -> void:
	var b := Bld.new()
	w.add_child(b)
	var y: float = w.height_at(DISPATCH.x, DISPATCH.y)
	b.global_position = Vector3(DISPATCH.x, y, DISPATCH.y)
	b.rotation.y = PI      # local +x (the front) faces -x in the world, toward Maple Street
	b.add_to_group("map_bld"); b.set_meta("foot", Vector2(24, 18)); b.set_meta("label", "POLICE / 911")
	var H := 4.2
	var CONC := Color("b8b4a8")
	b.box(Vector3(24, 0.15, 18), Vector3(0, 0.075, 0), Color("8a8e94"), true)
	b.box(Vector3(12.8, 0.02, 17.6), Vector3(0.5, 0.16, 0), Color("4a5060"))          # dispatch floor carpet
	b.wall(Vector2(12, -9), Vector2(12, 9), H, CONC, [[-5.0, 1.8, 2.4]], "rock", 0.3)  # front + door
	b.wall(Vector2(-12, -9), Vector2(-12, 9), H, CONC, [], "rock", 0.3)
	b.wall(Vector2(-12, -9), Vector2(12, -9), H, CONC, [], "rock", 0.3)
	b.wall(Vector2(-12, 9), Vector2(12, 9), H, CONC, [[9.5, 1.3, 2.3]], "rock", 0.3)   # door through to the police side
	b.wall(Vector2(7, -9), Vector2(7, 9), H, Color("c8c4b8"), [[-3.0, 1.3, 2.3], [5.0, 1.3, 2.3]], "", 0.15)
	b.wall(Vector2(7, 1), Vector2(12, 1), H, Color("c8c4b8"), [], "", 0.15)
	b.wall(Vector2(-6, -9), Vector2(-6, 9), H, Color("c8c4b8"), [[-4.0, 1.3, 2.3], [4.0, 1.3, 2.3]], "", 0.15)
	b.wall(Vector2(-12, 0), Vector2(-6, 0), H, Color("c8c4b8"), [], "", 0.15)
	b.box(Vector3(24.6, 0.3, 18.6), Vector3(0, H + 0.15, 0), Color("4a4a4e"), true)
	b.box(Vector3(23.4, 0.05, 17.4), Vector3(0, H - 0.03, 0), Color("e0e0dc"))
	# outside: sign, narrow windows, the radio tower, a generator, a fence, cars that never left
	b.label("HOLLOWBROOK POLICE\n& 911 DISPATCH", Vector3(12.2, 3.2, 2.5), PI * 0.5, 0.012, Color("f0f0f0"), Color("1a2a5a"), 64)
	for z in [-7.5, 1.0, 4.0, 7.0]:
		b.d(Vector3(0.08, 0.6, 1.6), Vector3(12.16, 2.4, z), Color("2a3448"))
	b.d(Vector3(2.4, 0.3, 2.6), Vector3(13.4, 0.15, -5.0), Color("9a9890"))
	var tw_at := Vector3(-16, 0, 6)
	for k in 4:   # lattice tower: four legs that lean in, cross bars
		var a := PI * 0.25 + k * PI * 0.5
		var leg := b.d(Vector3(0.12, 22, 0.12), tw_at + Vector3(cos(a) * 0.9, 11, sin(a) * 0.9), Color("b0b4b8"))
		leg.rotation = Vector3(sin(a) * 0.035, 0, -cos(a) * 0.035)
	for h in range(2, 22, 3):
		var r := 1.25 - h * 0.045
		b.d(Vector3(r * 2, 0.06, 0.06), tw_at + Vector3(0, h, r), Color("b0b4b8"))
		b.d(Vector3(r * 2, 0.06, 0.06), tw_at + Vector3(0, h, -r), Color("b0b4b8"))
		b.d(Vector3(0.06, 0.06, r * 2), tw_at + Vector3(r, h, 0), Color("b0b4b8"))
		b.d(Vector3(0.06, 0.06, r * 2), tw_at + Vector3(-r, h, 0), Color("b0b4b8"))
	b.solid(Vector3(2.4, 22, 2.4), tw_at + Vector3(0, 11, 0))
	b.glow(Vector3(0.3, 0.3, 0.3), tw_at + Vector3(0, 22.3, 0), Color("ff3020"), 2.0)
	b.d(Vector3(1.2, 1.2, 0.2), tw_at + Vector3(0.5, 16, 0.8), Color("e0e0e0"))
	b.d(Vector3(2.6, 1.6, 1.4), Vector3(-14.5, 0.9, -4.0), Color("5a6a4a"), true)     # backup generator
	for fz in range(-16, 17, 4):   # chain-link fence frame round the back
		b.d(Vector3(0.08, 2.0, 0.08), Vector3(-19, 1.0, fz), Color("8a8e92"))
	b.d(Vector3(0.05, 0.05, 32), Vector3(-19, 2.0, 0), Color("8a8e92"))
	b.d(Vector3(0.05, 0.05, 32), Vector3(-19, 1.0, 0), Color("8a8e92"))
	b.solid(Vector3(0.2, 2.0, 32), Vector3(-19, 1.0, 0))
	# lobby: a bulletproof window, chairs
	b.d(Vector3(0.2, 1.1, 3.0), Vector3(7.2, 0.7, -6.5), Color("8a8a8a"), true)
	b.d(Vector3(0.05, 1.2, 2.8), Vector3(7.15, 1.9, -6.5), Color("a8c8d8"))
	for k in 3:
		b.d(Vector3(0.5, 0.45, 0.5), Vector3(11.2, 0.38, -7.5 + k * 0.7), Color("3a5a8a"), true)
	b.label("IN AN EMERGENCY DIAL 911\n(we know.)", Vector3(9.5, 2.6, -8.88), 0.0, 0.005, Color("1a1a1a"), Color(0, 0, 0, 0), 48)
	# the dispatch floor: two rows of consoles facing the big wall screen
	b.glow(Vector3(0.06, 1.8, 6.0), Vector3(-5.85, 2.3, 0), Color("1a3a6a"), 0.6, 0.0)
	b.label("ALL LINES BUSY\nCALLS WAITING: 1,284", Vector3(-5.8, 2.4, 0), PI * 0.5, 0.009, Color("ff5040"), Color(0, 0, 0, 0), 64)
	b.label("HOLLOWBROOK", Vector3(0.5, 3.4, 8.85), PI, 0.01, Color("2a2a2a"), Color(0, 0, 0, 0), 64)
	b.d(Vector3(8.0, 2.4, 0.05), Vector3(0.5, 2.1, 8.85), Color("e8e0c8"))             # the town map on the wall
	var mom_desk := Vector3.ZERO
	for row in 2:
		for c in 3:
			var cx := -2.5 + row * 4.0
			var cz := -5.0 + c * 5.0
			b.d(Vector3(1.0, 0.75, 2.6), Vector3(cx, 0.53, cz), Color("6a6e78"), true)
			b.d(Vector3(1.1, 0.05, 2.8), Vector3(cx, 0.93, cz), Color("3a3e48"))
			for m in 3:
				var lit := randf() < 0.5
				var mz := cz - 0.8 + m * 0.8
				b.d(Vector3(0.06, 0.45, 0.7), Vector3(cx - 0.35, 1.25, mz), Color("1a1a1e"))
				if lit:
					b.glow(Vector3(0.02, 0.38, 0.62), Vector3(cx - 0.31, 1.25, mz), [Color("2a5a9a"), Color("9a2a2a"), Color("2a8a5a")][randi() % 3], 0.8)
			b.d(Vector3(0.25, 0.03, 0.6), Vector3(cx + 0.2, 0.97, cz), Color("2a2a2e"))       # keyboard
			b.d(Vector3(0.18, 0.18, 0.06), Vector3(cx + 0.25, 1.02, cz + 0.8), Color("1a1a1a")) # headset
			b.d(Vector3(0.5, 0.5, 0.5), Vector3(cx + 1.0, 0.4, cz + randf_range(-0.4, 0.4)), Color("2a2a30"), false, randf() * TAU)   # chair
			if row == 1 and c == 2:
				mom_desk = Vector3(cx, 0.95, cz)
	# Mom's console: her mug, a photo of you and Bella, and a note
	b.d(Vector3(0.12, 0.14, 0.12), mom_desk + Vector3(0.15, 0.07, -1.1), Color("e8e0d0"))
	b.d(Vector3(0.04, 0.22, 0.28), mom_desk + Vector3(-0.3, 0.12, -1.15), Color("6a4a30"))
	b.d(Vector3(0.02, 0.17, 0.22), mom_desk + Vector3(-0.27, 0.12, -1.15), Color("c8a878"))
	b.label("DISPATCHER 4", mom_desk + Vector3(0.52, -0.2, 0), -PI * 0.5, 0.004, Color("e0e0e0"), Color(0, 0, 0, 0), 48)
	var note := Grab.make(b, mom_desk + Vector3(0.25, 0.0, 0.4), "note", 1)
	note.enabled = true
	note.on_take = func():
		var hud = b.get_tree().get_first_node_in_group("hud")
		var lines := ["Elijah: That's... that's my mama's handwriting.",
			"Mom: Elijah - if you're reading this, you came looking for me. Of course you did. You're as stubborn as me.",
			"Mom: I'm okay. The center got overrun, so I went out with the last rescue crew to get people out of the hospital.",
			"Mom: Keep your radio on. Stay with Ray. Give Bella a hug for me. I love you more than anything. I'll find you.",
			"Elijah: The hospital. Okay. Okay, Mama. Hold on. I'm coming."]
		if hud:
			hud.dialogue(lines, func(): pass)
		Game.journal_note("Found Mom's note at 911 dispatch. She's alive. She went to the hospital with a rescue crew.")
		Game.stat("mom_note", 1)
		var st = b.get_tree().current_scene.get("story")
		if st:
			st.call_deferred("mom_note_read")
	# break room
	b.d(Vector3(1.2, 0.05, 1.2), Vector3(9.5, 0.9, 5.0), Color("c8b898"), true)
	b.d(Vector3(0.6, 0.9, 0.6), Vector3(11.4, 0.6, 8.4), Color("2a2a2e"), true)          # coffee + microwave counter
	b.d(Vector3(0.35, 0.3, 0.3), Vector3(11.4, 1.2, 8.3), Color("1a1a1a"))
	b.hollow(Vector3(0.8, 1.8, 0.75), Vector3(11.5, 1.05, 2.2), Vector3(-1, 0, 0), Color("dcdcdc"), [-0.25, 0.3], Color("f4f6f8"))
	var fd := b.part(Vector3(11.1, 0.15, 1.82), 0.0)
	b.on(fd, Vector3(0.04, 1.8, 0.8), Vector3(0, 0.9, 0.4), Color("e8e8e8"))
	b.stash("fridge", fd, "swing", -1.6, Vector3(10.4, 1.0, 2.2), b, [Vector3(11.5, 1.37, 2.2), Vector3(11.5, 0.82, 2.3)], 2, [["water", 1], ["fruit", 1]], "fridge")
	b.label("WHO TOOK MY YOGURT", Vector3(11.08, 1.6, 2.2), -PI * 0.5, 0.003, Color("1a1a1a"), Color(0, 0, 0, 0), 48)
	_police_wing(w, b, H, CONC)
	# supervisor's office: a gun locker
	b.d(Vector3(1.4, 0.75, 0.7), Vector3(-9, 0.52, -6), Color("6a4a30"), true)
	b.hollow(Vector3(0.5, 1.8, 0.8), Vector3(-11.6, 1.05, -2.0), Vector3(1, 0, 0), Color("3a3e44"), [-0.05], Color("2a2e34"))
	var gl := b.part(Vector3(-11.33, 0.15, -2.4), 0.0)
	b.on(gl, Vector3(0.04, 1.8, 0.8), Vector3(0, 0.9, 0.4), Color("4a4e54"))
	b.stash("gun locker", gl, "swing", 1.6, Vector3(-10.8, 1.0, -2.0), b, [Vector3(-11.6, 1.03, -2.0), Vector3(-11.6, 0.21, -2.0)], 2, [["suppressor", 1], ["ammo", 12]], "drawer")
	# equipment room: racks, blinking lights, and the backup generator switch
	for k in 3:
		b.d(Vector3(0.8, 2.2, 0.6), Vector3(-9.5 + k * 1.2, 1.25, 8.3), Color("1a1a20"), true)
		for l in 4:
			b.glow(Vector3(0.05, 0.05, 0.02), Vector3(-9.7 + k * 1.2 + l * 0.12, 1.4 + l * 0.2, 7.99), [Color("30ff60"), Color("ff3030"), Color("ffc020")][l % 3], 2.0)
	var lights_on := [false]
	var lit: Array = []
	var gen_u: Array = []
	gen_u.append(b.use(Vector3(-11.4, 1.2, 4.0), "E  Start the backup generator", func():
		if lights_on[0]:
			return
		lights_on[0] = true
		gen_u[0].enabled = false
		Sfx.play("pop", b.to_global(Vector3(-14, 1, -4)), 0.0)
		for l in lit:
			l.visible = true
		Game.toast.emit("The generator coughs to life. Lights. Screens. And every zombie nearby heard it.")
		for z in b.get_tree().get_nodes_in_group("enemies"):
			if not z.dead and z.global_position.distance_to(b.global_position) < 45.0 and z.has_method("lure"):
				z.lure(b.global_position)))
	b.d(Vector3(0.1, 0.5, 0.4), Vector3(-11.85, 1.3, 4.0), Color("c8a020"))
	for p in [Vector3(0.5, 3.8, 0), Vector3(9.5, 3.8, -4), Vector3(9.5, 3.8, 5), Vector3(-9, 3.8, -4.5), Vector3(-9, 3.8, 4.5)]:
		var l := b.light(p, 0.7, 10.0)
		l.visible = false
		lit.append(l)
	b.light(Vector3(-5.5, 2.5, 0), 0.35, 7.0, Color("6a8aff"))     # the wall screen's glow, always on
	b.finish()
	# the road from the end of Maple Street, a few cars, the ones who never left
	_road(w, Vector2(104, 46), Vector2(104, -30))
	_road(w, Vector2(104, -30), Vector2(116, -30))
	for i in 3:
		w._wreck(Vector2(DISPATCH.x - 18 + i * 3.0, DISPATCH.y + 12 - i * 2.5), randf() * TAU, [Color("2a3a5a"), Color("e8e8e0"), Color("5a2a2a")][i])
	for sp in [Vector3(1, 0, -2), Vector3(3, 0, 5), Vector3(9, 0, -6), Vector3(-9, 0, 5)]:
		var p: Vector3 = b.to_global(sp)
		var z = w._spawn_at("walker", Vector2(p.x, p.z))
		z.global_position.y = y + 0.4
	for k in 4:
		var a := randf() * TAU
		w._spawn_at("walker" if k < 3 else "runner", DISPATCH + Vector2(cos(a), sin(a)) * randf_range(16, 24))
	var s := Label3D.new()
	s.text = "911 DISPATCH"
	s.font_size = 64; s.outline_size = 14; s.pixel_size = 0.014
	s.outline_modulate = Color("1a2a5a"); s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	w.add_child(s)
	s.global_position = Vector3(104, w.height_at(104, 40) + 3.4, 40)


## A road made of short pieces that follow the ground.
static func _road(w: Node, a: Vector2, b: Vector2) -> void:
	Look.ROADS.append([a, b, 5.0])
	var len := a.distance_to(b)
	var n := int(ceil(len / 6.0))
	var dir := (b - a).normalized()
	var rm := Tex.mat(Color("4a4a4e"), "asphalt", 0.3)
	for i in n:
		var p := a + dir * (i + 0.5) * len / n
		var mi := MeshInstance3D.new()
		mi.mesh = Tex.box(Vector3(len / n + 0.4, 0.12, 6) if absf(dir.x) > 0.5 else Vector3(6, 0.12, len / n + 0.4))
		mi.material_override = rm
		w.add_child(mi)
		mi.global_position = Vector3(p.x, w.height_at(p.x, p.y) + 0.03, p.y)


## The police side of the building (local z 9..19): its own front door, the booking desk, three holding
## cells (one still has somebody in it), and the armory cage with a locker that might not be empty.
static func _police_wing(w: Node, b: Bld, H: float, CONC: Color) -> void:
	var PAINT := Color("c8c8bc")
	var foot := Node3D.new(); foot.position = Vector3(5, 0, 14); b.add_child(foot)
	foot.add_to_group("map_bld"); foot.set_meta("foot", Vector2(14, 10))
	b.box(Vector3(14, 0.15, 10), Vector3(5, 0.075, 14), Color("8e887a"), true)
	b.wall(Vector2(12, 9), Vector2(12, 19), H, CONC, [[14.5, 1.8, 2.4]], "rock", 0.3)    # front + door
	b.wall(Vector2(-2, 9), Vector2(-2, 19), H, CONC, [], "rock", 0.3)
	b.wall(Vector2(-2, 19), Vector2(12, 19), H, CONC, [], "rock", 0.3)
	b.box(Vector3(14.6, 0.3, 10.6), Vector3(5, H + 0.15, 14), Color("4a4a4e"), true)
	b.box(Vector3(13.4, 0.05, 9.4), Vector3(5, H - 0.03, 14), Color("e0e0dc"))
	b.label("HOLLOWBROOK POLICE", Vector3(12.2, 3.3, 14.5), PI * 0.5, 0.009, Color("f0f0f0"), Color("1a2a5a"), 64)
	b.d(Vector3(0.1, 0.5, 2.2), Vector3(12.2, 2.75, 14.5), Color("1a2a5a"))
	b.light(Vector3(5, 3.6, 14), 0.6, 9.0, Color("e8f0ff"))
	# booking desk with a radio and a stack of reports
	b.d(Vector3(0.7, 1.1, 3.2), Vector3(8.4, 0.7, 12.0), Color("4a3a2e"), true)
	b.d(Vector3(0.8, 0.05, 3.3), Vector3(8.4, 1.27, 12.0), Color("2a2a2e"))
	b.d(Vector3(0.3, 0.18, 0.2), Vector3(8.4, 1.38, 11.0), Color("1a1a1a"))
	b.glow(Vector3(0.02, 0.05, 0.08), Vector3(8.56, 1.4, 11.0), Color("40ff60"), 1.0)
	b.d(Vector3(0.3, 0.12, 0.24), Vector3(8.4, 1.36, 12.6), Color("e8e4d8"))
	b.label("BOOKING", Vector3(8.78, 0.9, 12.0), PI * 0.5, 0.004, Color("e0d8c0"), Color(0, 0, 0, 0), 48)
	b.d(Vector3(0.5, 0.5, 0.5), Vector3(7.5, 0.4, 12.4), Color("2a2a30"), false, 0.4)
	# holding cells along the back: bars you can see through but not get past
	var cells := [10.65, 14.0, 17.35]
	for zc in [12.33, 15.66]:
		b.wall(Vector2(-2, zc), Vector2(1.5, zc), 2.6, Color("9a9a96"), [], "", 0.12)
	for zb in range(0, 40):
		var z := 9.15 + zb * 0.25
		b.d(Vector3(0.05, 2.6, 0.05), Vector3(1.5, 1.45, z), Color("3a3c40"))
	b.d(Vector3(0.08, 0.08, 9.8), Vector3(1.5, 2.7, 14), Color("3a3c40"))
	b.d(Vector3(0.08, 0.08, 9.8), Vector3(1.5, 0.25, 14), Color("3a3c40"))
	b.d(Vector3(0.08, 1.1, 9.8), Vector3(1.5, 3.4, 14), PAINT)
	b.solid(Vector3(0.12, 2.6, 9.8), Vector3(1.5, 1.45, 14))
	for i in cells.size():
		var cz: float = cells[i]
		b.d(Vector3(0.55, 0.45, 2.2), Vector3(-1.6, 0.38, cz), Color("8a8a86"), true)    # bench
		b.d(Vector3(0.4, 0.45, 0.4), Vector3(-1.6, 0.38, cz + 1.25), Color("d8dcdc"))   # toilet
		b.label("CELL %d" % (i + 1), Vector3(1.56, 2.9, cz), PI * 0.5, 0.004, Color("f0f0e8"), Color(0, 0, 0, 0), 48)
	b.d(Vector3(0.9, 0.02, 0.6), Vector3(-0.5, 0.16, 10.8), Color("c8c0a8"))             # a blanket on the floor of cell 1
	var lost: Vector3 = b.to_global(Vector3(-0.4, 0.3, 14.0))
	var zl = w._spawn_at("walker", Vector2(lost.x, lost.z))
	if zl:
		zl.global_position = lost
	# the armory cage in the corner, and its locker
	for zc in range(16, 20):
		b.d(Vector3(0.05, 2.4, 0.05), Vector3(9.0, 1.35, zc - 0.1), Color("8a8e92"))
	b.d(Vector3(0.04, 2.2, 2.6), Vector3(9.0, 1.3, 17.6), Color(0.55, 0.57, 0.6, 1.0))
	b.solid(Vector3(0.1, 2.4, 2.4), Vector3(9.0, 1.35, 17.8))
	b.label("ARMORY - AUTHORIZED ONLY", Vector3(8.94, 2.7, 17.6), -PI * 0.5, 0.0035, Color("c83a2a"), Color(0, 0, 0, 0), 48)
	b.hollow(Vector3(0.8, 1.8, 0.5), Vector3(11.0, 1.05, 18.6), Vector3(0, 0, -1), Color("3a3e44"), [-0.05, 0.5], Color("2a2e34"))
	var al := b.part(Vector3(10.6, 0.15, 18.33), 0.0)
	b.on(al, Vector3(0.8, 1.8, 0.04), Vector3(0.4, 0.9, 0), Color("4a4e54"))
	b.stash("armory locker", al, "swing", -1.6, Vector3(11.0, 1.0, 17.6), b, [Vector3(11.0, 1.03, 18.6), Vector3(11.0, 0.21, 18.6), Vector3(11.0, 1.58, 18.6)], 3, [["rifle", 12], ["shells", 6], ["ammo", 18], ["bandage", 2]], "drawer")
	# a sergeant's desk and a corkboard of missing people
	b.d(Vector3(1.4, 0.75, 0.7), Vector3(5.0, 0.52, 18.2), Color("6a4a30"), true)
	b.d(Vector3(2.6, 1.4, 0.05), Vector3(5.0, 2.1, 18.95), Color("b08a5a"))
	for k in 9:
		b.d(Vector3(0.22, 0.28, 0.02), Vector3(4.0 + (k % 3) * 0.95 + randf_range(-0.1, 0.1), 2.5 - (k / 3) * 0.42, 18.92), Color("ece6d8"))
	b.label("MISSING", Vector3(5.0, 2.95, 18.9), PI, 0.005, Color("2a2a2a"), Color(0, 0, 0, 0), 48)
