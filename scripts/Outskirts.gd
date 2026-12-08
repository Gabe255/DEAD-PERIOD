class_name Outskirts
## The outer ring of the bigger map: places to go once town's picked over.
## Oak Street (more houses), Hollowbrook Foods (a big supermarket), Pinecrest Farm (farmhouse + a barn
## with a hayloft), the lake cabins, and the Pine Hollow trailer park. Each has people stuck in it.

const OAK := Vector2(148, 105)
const FOODS := Vector2(-20, 154)
const FARM := Vector2(-140, -125)
const LAKE := Vector2(40, -160)
const PARK := Vector2(-150, 50)
const OAK_X := [126.0, 140.0, 154.0, 168.0]


## Level the ground under everything (must run before the terrain is built).
static func flatten(w: Node) -> void:
	var oh: float = w._raw_height(OAK.x, OAK.y) * 0.4
	for x in range(int(OAK.x) - 30, int(OAK.x) + 32, 8):
		w._flatten.append([Vector2(x, OAK.y), 9.0, oh])
	for hx in OAK_X:
		w._flatten.append([Vector2(hx, OAK.y - 12.0), 8.0, oh])
		w._flatten.append([Vector2(hx, OAK.y + 12.0), 8.0, oh])
	w._flatten.append([FOODS, 24.0, w._raw_height(FOODS.x, FOODS.y) * 0.4])
	w._flatten.append([FARM, 30.0, w._raw_height(FARM.x, FARM.y) * 0.4])
	var lh: float = w._raw_height(LAKE.x, LAKE.y) * 0.4
	w._flatten.append([LAKE, 30.0, lh])
	w._flatten.append([LAKE, 13.0, lh - 1.6])     # the lake bed
	w._flatten.append([PARK, 24.0, w._raw_height(PARK.x, PARK.y) * 0.4])


static func build(w: Node) -> void:
	_oak_street(w)
	_supermarket(w)
	_farm(w)
	_lake(w)
	_trailer_park(w)


static func _y(w: Node, x: float, z: float) -> float:
	return w.height_at(x, z)


static func _sign(w: Node, text: String, at: Vector3, col := Color("1a5a2a")) -> void:
	var s := Label3D.new()
	s.text = text
	s.font_size = 64; s.outline_size = 14
	s.outline_modulate = col
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.pixel_size = 0.014
	s.position = at
	w.add_child(s)


static func _box(w: Node, body: StaticBody3D, size: Vector3, pos: Vector3, col: Color, tex := "", rot := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new(); m.albedo_color = col; m.roughness = 1.0
	if tex != "":
		Tex.apply(m, tex, 0.9)
	mi.material_override = m
	mi.position = pos
	mi.rotation.y = rot
	w.add_child(mi)
	if body:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new(); sh.size = size
		cs.shape = sh
		cs.position = pos
		cs.rotation.y = rot
		body.add_child(cs)
	return mi


static func _road(w: Node, center: Vector2, length: float, along_x := true) -> void:
	var road := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(length, 0.1, 6) if along_x else Vector3(6, 0.1, length)
	road.mesh = bm
	var rm := StandardMaterial3D.new(); rm.albedo_color = Color("4a4a4e"); rm.roughness = 1.0
	Tex.apply(rm, "asphalt", 0.3)
	road.material_override = rm
	road.position = Vector3(center.x, _y(w, center.x, center.y) + 0.02, center.y)
	w.add_child(road)


static func _house(w: Node, x: float, z: float, rot: float) -> House:
	var h := House.new()
	h.world = w
	w.add_child(h)
	h.global_position = Vector3(x, _y(w, x, z), z)
	h.rotation.y = rot
	h.stock()
	return h


static func _crowd(w: Node, at: Vector2, n: int, r: float, runners := 0) -> void:
	for i in n + runners:
		var a := randf() * TAU
		var d := randf_range(r * 0.4, r)
		w._spawn_at("runner" if i >= n else "walker", Vector2(at.x + cos(a) * d, at.y + sin(a) * d))


# ---- Oak Street: the nicer side of town ------------------------------------------------------
static func _oak_street(w: Node) -> void:
	_road(w, OAK, 60.0)
	var hs: Array = []
	for hx in OAK_X:
		for side in [-1, 1]:
			var hz: float = OAK.y + side * 12.0
			hs.append(_house(w, hx + randf_range(-1.2, 1.2), hz, 0.0 if side < 0 else PI))
	_sign(w, "OAK ST", Vector3(OAK.x - 32, _y(w, OAK.x - 32, OAK.y) + 3.4, OAK.y))
	for i in 3:
		w._wreck(Vector2(OAK.x + randf_range(-24, 24), OAK.y + randf_range(-1.5, 1.5)), randf() * TAU,
			[Color("3a5a8a"), Color("8a2a2a"), Color("d8d8d0")][i])
	w._survivor(Survivor.make_generic(22), hs[2].to_global(Vector3(1.5, 0.15, -1.5)))
	w._survivor(Survivor.make_generic(33), hs[5].to_global(Vector3(-1.5, 0.15, -1.5)))
	_crowd(w, OAK, 7, 20.0, 1)


# ---- Hollowbrook Foods -----------------------------------------------------------------------
static func _supermarket(w: Node) -> void:
	var h := House.new()
	h.store = true
	h.store_name = "HOLLOWBROOK FOODS"
	h.band = Color("2a7a4a")
	h.size = Vector2(18.0, 12.0)
	h.world = w
	w.add_child(h)
	h.global_position = Vector3(FOODS.x, _y(w, FOODS.x, FOODS.y), FOODS.y)
	h.rotation.y = PI    # doors face north, toward Main Street
	h.stock()
	# the parking lot, with a few cars that never left
	var lot := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(30, 0.08, 14)
	lot.mesh = bm
	var lm := StandardMaterial3D.new(); lm.albedo_color = Color("3e3e44"); lm.roughness = 1.0
	Tex.apply(lm, "asphalt", 0.3)
	lot.material_override = lm
	lot.position = Vector3(FOODS.x, _y(w, FOODS.x, FOODS.y - 15) + 0.03, FOODS.y - 15)
	w.add_child(lot)
	for i in 5:   # parking lines
		_box(w, null, Vector3(0.12, 0.02, 4.0), lot.position + Vector3(-12 + i * 6, 0.05, 2.5), Color("d8d8c8"))
	for i in 4:
		w._wreck(Vector2(FOODS.x - 12 + i * 7 + randf_range(-1, 1), FOODS.y - 13 + randf_range(-1, 1)), randf_range(-0.3, 0.3) + PI * 0.5,
			[Color("6a6a70"), Color("2a4a6a"), Color("a82a2a"), Color("e0e0d8")][i])
	# carts
	for i in 3:
		var c := _box(w, null, Vector3(0.6, 0.7, 0.9), Vector3(FOODS.x + randf_range(-10, 10), _y(w, FOODS.x, FOODS.y - 10) + 0.45, FOODS.y - 10 + randf_range(-3, 3)), Color("a8a8b0"))
		c.rotation.y = randf() * TAU
	w._survivor("keisha", h.to_global(Vector3(-7.0, 0.15, -4.2)))
	for i in 3:
		var ins: Vector3 = h.to_global(Vector3(randf_range(-6, 6), 0, randf_range(-3, 3)))
		var z: Enemy3D = w._spawn_at("walker", Vector2(ins.x, ins.z))
		z.global_position.y = h.global_position.y + 0.5
	_crowd(w, Vector2(FOODS.x, FOODS.y - 15), 6, 14.0, 1)


# ---- Pinecrest Farm --------------------------------------------------------------------------
static func _farm(w: Node) -> void:
	var fh := _house(w, FARM.x - 12, FARM.y + 14, PI * 0.5)
	_sign(w, "PINECREST FARM", Vector3(FARM.x + 2, _y(w, FARM.x, FARM.y + 26) + 3.4, FARM.y + 26), Color("6a3a1a"))
	# the barn: open doorway on the +z side, a hayloft you climb to on hay bales
	var bx := FARM.x + 10.0; var bz := FARM.y - 4.0
	var by := _y(w, bx, bz)
	var body := StaticBody3D.new(); body.collision_layer = 1
	w.add_child(body)
	var red := Color("8a2a22")
	var BW := 12.0; var BD := 16.0; var BH := 6.0
	_box(w, body, Vector3(BW, 0.15, BD), Vector3(bx, by + 0.07, bz), Color("7a5a3a"), "planks")                        # floor
	_box(w, body, Vector3(0.25, BH, BD), Vector3(bx - BW * 0.5, by + BH * 0.5, bz), red, "planks")
	_box(w, body, Vector3(0.25, BH, BD), Vector3(bx + BW * 0.5, by + BH * 0.5, bz), red, "planks")
	_box(w, body, Vector3(BW, BH, 0.25), Vector3(bx, by + BH * 0.5, bz - BD * 0.5), red, "planks")
	_box(w, body, Vector3((BW - 4.0) * 0.5, BH, 0.25), Vector3(bx - BW * 0.5 + (BW - 4.0) * 0.25, by + BH * 0.5, bz + BD * 0.5), red, "planks")
	_box(w, body, Vector3((BW - 4.0) * 0.5, BH, 0.25), Vector3(bx + BW * 0.5 - (BW - 4.0) * 0.25, by + BH * 0.5, bz + BD * 0.5), red, "planks")
	_box(w, body, Vector3(4.0, BH - 3.6, 0.25), Vector3(bx, by + 3.6 + (BH - 3.6) * 0.5, bz + BD * 0.5), red, "planks")  # over the doorway
	for side in [-1, 1]:   # white X trim on the big doors (decor)
		_box(w, null, Vector3(0.2, 3.6, 0.1), Vector3(bx + side * 2.7, by + 1.8, bz + BD * 0.5 + 0.15), Color("e8e0d0"))
	for side in [-1, 1]:   # roof
		var r := _box(w, null, Vector3(BW * 0.58, 0.2, BD + 0.6), Vector3(bx + side * BW * 0.25, by + BH + 1.35, bz), Color("4a3a34"), "planks")
		r.rotation.z = -side * 0.42
	for gz in [-1, 1]:   # triangle gables front and back
		var gb := MeshInstance3D.new()
		var pm := PrismMesh.new(); pm.size = Vector3(BW, 2.55, 0.25)
		gb.mesh = pm
		var gm := StandardMaterial3D.new(); gm.albedo_color = red; gm.roughness = 1.0
		Tex.apply(gm, "planks", 0.9)
		gb.material_override = gm
		gb.position = Vector3(bx, by + BH + 1.27, bz + gz * BD * 0.5)
		w.add_child(gb)
	# hayloft over the back half, bales stepping up to it
	_box(w, body, Vector3(BW - 0.4, 0.25, BD * 0.45), Vector3(bx, by + 3.0, bz - BD * 0.275), Color("8a6a46"), "planks")
	var hay := Color("d8b860")
	for k in 5:
		_box(w, body, Vector3(1.4, 0.6 * (k + 1), 1.0), Vector3(bx + BW * 0.5 - 1.0, by + 0.3 * (k + 1), bz + 3.0 - k * 1.0), hay)
	for k in 6:
		_box(w, body, Vector3(1.2, 0.6, 0.9), Vector3(bx - 3.5 + (k % 3) * 1.3, by + 0.3 + (k / 3) * 0.6, bz + 4.5), hay)
		_box(w, null, Vector3(1.1, 0.55, 0.8), Vector3(bx - 3.0 + k * 1.2, by + 3.4, bz - BD * 0.45), hay)
	Loot.place(w, Vector3(bx - 2.0, by + 3.2, bz - 5.0), "box")
	Loot.place(w, Vector3(bx + 1.5, by + 0.2, bz - 6.5), "box")
	Loot.place(w, Vector3(bx - 4.5, by + 0.2, bz - 2.0), "melee:machete")
	w._survivor("marcus", Vector3(bx + 1.0, by + 3.15, bz - 6.0))
	# silo, tractor, fences, a little corn field
	var silo := MeshInstance3D.new()
	var cy := CylinderMesh.new(); cy.top_radius = 2.2; cy.bottom_radius = 2.2; cy.height = 11.0; cy.radial_segments = 12; cy.rings = 1
	silo.mesh = cy
	var sm := StandardMaterial3D.new(); sm.albedo_color = Color("9aa0a4"); sm.metallic = 0.3; sm.roughness = 0.6
	silo.material_override = sm
	silo.position = Vector3(bx + 10, by + 5.5, bz - 4)
	w.add_child(silo)
	var scs := CollisionShape3D.new(); var ssh := CylinderShape3D.new(); ssh.radius = 2.2; ssh.height = 11.0
	scs.shape = ssh; scs.position = silo.position; body.add_child(scs)
	var tx := FARM.x - 4.0; var tz := FARM.y + 8.0; var ty := _y(w, tx, tz)
	_box(w, body, Vector3(1.6, 1.1, 2.6), Vector3(tx, ty + 1.0, tz), Color("2a7a3a"))
	_box(w, null, Vector3(1.0, 0.9, 0.9), Vector3(tx, ty + 1.9, tz - 0.4), Color("1e1e22"))
	for k in 4:
		var wh := MeshInstance3D.new()
		var wc := CylinderMesh.new()
		var big: bool = k < 2
		wc.top_radius = 0.75 if big else 0.45; wc.bottom_radius = wc.top_radius; wc.height = 0.4; wc.radial_segments = 10; wc.rings = 1
		wh.mesh = wc
		var wm := StandardMaterial3D.new(); wm.albedo_color = Color("1a1a1a")
		wh.material_override = wm
		wh.rotation.z = PI * 0.5
		wh.position = Vector3(tx + (1.0 if k % 2 == 0 else -1.0), ty + (0.75 if big else 0.45), tz + (0.7 if big else -1.0))
		w.add_child(wh)
	for k in 14:   # corn rows
		for j in 6:
			var cx := FARM.x - 26.0 + j * 1.4; var cz := FARM.y - 14.0 + k * 1.3
			_box(w, null, Vector3(0.18, 1.9, 0.18), Vector3(cx, _y(w, cx, cz) + 0.95, cz), Color("6a8a2a").lerp(Color("b0a040"), randf() * 0.5))
	w._survivor(Survivor.make_generic(55), fh.to_global(Vector3(-1.5, 0.15, -1.5)))
	_crowd(w, FARM, 7, 22.0, 2)
	for i in 2:
		var z: Enemy3D = w._spawn_at("walker", Vector2(bx + randf_range(-4, 4), bz + randf_range(0, 6)))
		z.global_position.y = by + 0.5


# ---- the lake cabins -------------------------------------------------------------------------
static func _lake(w: Node) -> void:
	var lh: float = _y(w, LAKE.x, LAKE.y + 22)
	var water := MeshInstance3D.new()
	var cy := CylinderMesh.new(); cy.top_radius = 15.5; cy.bottom_radius = 15.5; cy.height = 0.1; cy.radial_segments = 28; cy.rings = 1
	water.mesh = cy
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.16, 0.32, 0.42, 0.82)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.metallic = 0.4; wm.roughness = 0.1
	water.material_override = wm
	water.position = Vector3(LAKE.x, lh - 0.45, LAKE.y)
	w.add_child(water)
	# the dock
	var body := StaticBody3D.new(); body.collision_layer = 1
	w.add_child(body)
	_box(w, body, Vector3(2.2, 0.2, 9.0), Vector3(LAKE.x, lh + 0.1, LAKE.y + 12.0), Color("7a5a3a"), "planks")
	for k in 3:
		for side in [-1, 1]:
			_box(w, null, Vector3(0.2, 1.6, 0.2), Vector3(LAKE.x + side * 1.0, lh - 0.6, LAKE.y + 9.0 + k * 3.0), Color("5a4028"))
	var boat := _box(w, null, Vector3(1.3, 0.5, 3.2), Vector3(LAKE.x + 2.2, lh - 0.3, LAKE.y + 9.5), Color("c8c0b0"))
	boat.rotation.y = 0.3
	_sign(w, "BIRCH LAKE", Vector3(LAKE.x, lh + 3.6, LAKE.y + 26), Color("1a3a5a"))
	var cabins: Array = []
	for a in [0.6, PI * 0.5, PI - 0.6]:
		var p := Vector2(LAKE.x + cos(a) * 23.0, LAKE.y + sin(a) * 23.0)
		var dir := LAKE - p
		cabins.append(_house(w, p.x, p.y, atan2(dir.x, dir.y)))
	w._survivor(Survivor.make_generic(11), cabins[0].to_global(Vector3(1.5, 0.15, -1.5)))
	_crowd(w, LAKE, 6, 26.0, 1)


# ---- Pine Hollow trailer park ----------------------------------------------------------------
static func _trailer_park(w: Node) -> void:
	var lane := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(44, 0.08, 6)
	lane.mesh = bm
	var lm := StandardMaterial3D.new(); lm.albedo_color = Color("8a8070"); lm.roughness = 1.0
	Tex.apply(lm, "rock", 0.5)
	lane.material_override = lm
	lane.position = Vector3(PARK.x, _y(w, PARK.x, PARK.y) + 0.03, PARK.y)
	w.add_child(lane)
	var homes: Array = []
	for k in 3:
		var x: float = PARK.x - 15.0 + k * 15.0
		homes.append(_house(w, x, PARK.y - 11.0, 0.0))
		homes.append(_house(w, x, PARK.y + 11.0, PI))
	_sign(w, "PINE HOLLOW", Vector3(PARK.x - 24, _y(w, PARK.x - 24, PARK.y) + 3.2, PARK.y), Color("5a3a6a"))
	# lawn chairs, a grill, a kiddie pool
	_box(w, null, Vector3(0.6, 0.8, 0.6), Vector3(PARK.x - 4, _y(w, PARK.x - 4, PARK.y - 4) + 0.4, PARK.y - 4), Color("e0d060"))
	_box(w, null, Vector3(0.6, 0.8, 0.6), Vector3(PARK.x - 3, _y(w, PARK.x - 3, PARK.y - 4) + 0.4, PARK.y - 4.4), Color("40a0c0"))
	_box(w, null, Vector3(0.7, 1.0, 0.7), Vector3(PARK.x + 5, _y(w, PARK.x + 5, PARK.y + 4) + 0.5, PARK.y + 4), Color("2a2a2a"))
	var pool := MeshInstance3D.new()
	var pc := CylinderMesh.new(); pc.top_radius = 1.4; pc.bottom_radius = 1.4; pc.height = 0.35; pc.radial_segments = 14; pc.rings = 1
	pool.mesh = pc
	var pm := StandardMaterial3D.new(); pm.albedo_color = Color("4ab0e0")
	pool.material_override = pm
	pool.position = Vector3(PARK.x + 10, _y(w, PARK.x + 10, PARK.y - 4) + 0.18, PARK.y - 4)
	w.add_child(pool)
	w._survivor("lou", homes[3].to_global(Vector3(1.5, 0.15, -1.5)))
	w._survivor(Survivor.make_generic(44), homes[4].to_global(Vector3(-1.5, 0.15, -1.5)))
	_crowd(w, PARK, 7, 18.0, 1)
