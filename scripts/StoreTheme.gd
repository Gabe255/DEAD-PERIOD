class_name StoreTheme
extends RefCounted
## Dresses each Main Street shop so it looks like what the sign says: an awning in the shop's colours,
## a window display, a sidewalk prop, and a few things inside that only that kind of shop would have.
## Front of a store is local +z (hz = D / 2), door in the middle, display window at x = -2.2.

static func dress(h: House) -> void:
	var b := Bld.new()
	h.add_child(b)
	var hx: float = h.W * 0.5
	var hz: float = h.D * 0.5
	match h.store_name:
		"BAKERY":
			_awning(b, hx, hz, Color("f2a0b8"), Color("fff4f0"))
			for i in 4:   # loaves + a cake in the window
				_blob(b, Vector3(-2.7 + i * 0.32, 1.22, hz - 0.15), Vector3(0.26, 0.12, 0.14), Color("c88a48"))
			_cake(b, Vector3(-1.75, 1.12, hz - 0.2))
			b.d(Vector3(1.3, 0.06, 0.3), Vector3(-2.2, 1.12, hz - 0.18), Color("e8dcc8"))
			# pastry case on the counter, bread racks on the back wall
			b.glow(Vector3(1.6, 0.35, 0.55), Vector3(2.4, 1.2, 1.2), Color("fff0d8"), 0.25)
			for i in 6:
				_blob(b, Vector3(1.8 + (i % 3) * 0.55, 1.12, 1.05 + (i / 3) * 0.3), Vector3(0.16, 0.08, 0.12), [Color("d89a50"), Color("f0c0d0"), Color("8a5030")][i % 3])
			for r in 3:
				b.d(Vector3(2.4, 0.05, 0.35), Vector3(-1.2, 0.7 + r * 0.55, -hz + 0.35), Color("8a6a48"))
				for k in 5:
					_blob(b, Vector3(-2.2 + k * 0.5, 0.79 + r * 0.55, -hz + 0.35), Vector3(0.2, 0.1, 0.12), Color("c88a48").darkened(randf() * 0.2))
			_board(b, Vector3(2.4, 0, hz + 1.0), "FRESH\nBREAD", Color("f0e8d8"))
		"PHARMACY":
			_awning(b, hx, hz, Color("2a9a5a"), Color("f4fff8"))
			# the glowing green cross sticking out from the wall
			b.glow(Vector3(0.12, 0.7, 0.22), Vector3(hx + 0.35, 2.55, hz - 0.4), Color("30ff80"), 2.5)
			b.glow(Vector3(0.12, 0.22, 0.7), Vector3(hx + 0.35, 2.55, hz - 0.4), Color("30ff80"), 2.5)
			b.label("Rx", Vector3(-2.2, 1.3, hz + 0.15), 0.0, 0.006, Color("2a9a5a"), Color(1, 1, 1, 0.8), 64)
			for i in 7:   # pill bottles lined up in the window
				_bottle(b, Vector3(-2.75 + i * 0.18, 1.18, hz - 0.15), [Color("f0a030"), Color("f0f0f0"), Color("3090e0")][i % 3])
			b.d(Vector3(1.3, 0.05, 0.3), Vector3(-2.2, 1.1, hz - 0.15), Color("f0f0f0"))
			b.d(Vector3(3.0, 0.5, 0.06), Vector3(0.6, 2.35, -hz + 0.14), Color("f0f4f0"))
			b.label("PRESCRIPTIONS", Vector3(0.6, 2.35, -hz + 0.18), 0.0, 0.004, Color("1a6a3a"), Color(0, 0, 0, 0), 48)
			for i in 12:
				_bottle(b, Vector3(-0.6 + (i % 6) * 0.45, 1.6 + (i / 6) * 0.4, -hz + 0.25), [Color("f0a030"), Color("e04040"), Color("3090e0"), Color("f0f0f0")][i % 4])
			b.d(Vector3(2.6, 0.06, 0.3), Vector3(0.6, 1.53, -hz + 0.25), Color("e0e4e0"))
			b.d(Vector3(2.6, 0.06, 0.3), Vector3(0.6, 1.93, -hz + 0.25), Color("e0e4e0"))
		"MART":
			_awning(b, hx, hz, Color("d03028"), Color("fff8f0"))
			for i in 2:
				_cart(b, Vector3(2.0 + i * 0.35, 0, hz + 1.2), 0.1 * i)
			b.box(Vector3(1.0, 0.8, 0.6), Vector3(-2.6, 0.4, hz + 0.75), Color("e8eef4"), true)    # ice chest
			b.label("ICE", Vector3(-2.6, 0.5, hz + 1.06), 0.0, 0.005, Color("2060c0"), Color(0, 0, 0, 0), 64)
			for i in 2:
				b.d(Vector3(0.5, 0.35, 0.02), Vector3(-2.5 + i * 0.6, 1.75, hz + 0.15), Color("ffe030"))
				b.label("SALE", Vector3(-2.5 + i * 0.6, 1.75, hz + 0.17), 0.0, 0.004, Color("d02020"), Color(0, 0, 0, 0), 48)
			# drink cooler glowing at the back
			b.glow(Vector3(2.4, 1.9, 0.08), Vector3(1.4, 1.1, -hz + 0.2), Color("c8e8ff"), 0.6)
			for i in 18:
				_bottle(b, Vector3(0.4 + (i % 9) * 0.25, 0.55 + (i / 9) * 0.55, -hz + 0.32), [Color("e02020"), Color("20a040"), Color("f0c020"), Color("2060e0")][i % 4])
		"PAWN":
			_awning(b, hx, hz, Color("2a2420"), Color("c8a030"))
			for i in 6:   # bars over the window
				b.d(Vector3(0.04, 1.1, 0.04), Vector3(-2.75 + i * 0.22, 1.6, hz + 0.2), Color("3a3a3a"))
			b.d(Vector3(1.6, 0.4, 0.04), Vector3(1.8, 2.25, hz + 0.14), Color("1a1a1a"))
			b.label("WE BUY GOLD", Vector3(1.8, 2.25, hz + 0.17), 0.0, 0.004, Color("f0c030"), Color(0, 0, 0, 0), 48)
			_guitar(b, Vector3(-2.6, 1.15, hz - 0.2), Color("c84a20"))
			b.d(Vector3(0.5, 0.38, 0.35), Vector3(-1.85, 1.3, hz - 0.25), Color("2a2a2a"))   # old TV
			b.d(Vector3(0.4, 0.28, 0.02), Vector3(-1.85, 1.32, hz - 0.07), Color("4a5a6a"))
			for i in 3:
				_guitar(b, Vector3(-1.0 + i * 0.9, 1.6, -hz + 0.22), [Color("3a2a1a"), Color("d0a040"), Color("2050a0")][i])
			b.glow(Vector3(1.6, 0.25, 0.6), Vector3(2.4, 1.13, 1.2), Color("e8e0c0"), 0.2)    # glass case
			for i in 5:
				b.d(Vector3(0.08, 0.02, 0.08), Vector3(1.8 + i * 0.3, 1.27, 1.2), Color("f0c030"))
		"DINER":
			_awning(b, hx, hz, Color("20a0b0"), Color("fff8f0"))
			b.glow(Vector3(1.4, 0.55, 0.1), Vector3(0, House.WALL_H + 0.75, hz - 0.3), Color("ff4060"), 2.6)
			b.label("EAT", Vector3(0, House.WALL_H + 0.75, hz - 0.22), 0.0, 0.009, Color("ffffff"), Color(0, 0, 0, 0), 64)
			for i in 3:   # stools along the counter
				var st := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.18; cm.bottom_radius = 0.18; cm.height = 0.08
				st.mesh = cm; st.position = Vector3(1.8 + i * 0.6, 0.7, 1.95); st.material_override = Tex.mat(Color("d02838"))
				b.add_child(st)
				b.d(Vector3(0.06, 0.55, 0.06), Vector3(1.8 + i * 0.6, 0.4, 1.95), Color("b0b4b8"))
			for i in 3:   # coffee mugs + pie
				var mg := MeshInstance3D.new(); var cm2 := CylinderMesh.new(); cm2.top_radius = 0.05; cm2.bottom_radius = 0.045; cm2.height = 0.1
				mg.mesh = cm2; mg.position = Vector3(1.8 + i * 0.6, 1.06, 1.35); mg.material_override = Tex.mat(Color("f4f0e8"))
				b.add_child(mg)
			_cake(b, Vector3(3.0, 1.06, 1.1))
			for x in 7:   # black and white floor
				for z in 5:
					if (x + z) % 2 == 0:
						b.d(Vector3(1.0, 0.01, 1.0), Vector3(-hx + 0.5 + x, 0.17, -hz + 0.5 + z), Color("1a1a1a"))
			_board(b, Vector3(2.4, 0, hz + 1.0), "PIE\n$3", Color("f0e8d8"))
	b.finish()


static func _awning(b: Bld, hx: float, hz: float, c1: Color, c2: Color) -> void:
	var n := int(hx * 2.0 / 0.5)
	for i in n:
		b.d(Vector3(0.5, 0.05, 1.1), Vector3(-hx + 0.25 + i * 0.5, 2.55, hz + 0.6), c1 if i % 2 == 0 else c2, false, 0.0, 0.32)
	b.d(Vector3(hx * 2.0, 0.22, 0.04), Vector3(0, 2.33, hz + 1.12), c1)   # valance


static func _blob(b: Bld, at: Vector3, size: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.5; sm.height = 1.0; sm.radial_segments = 8; sm.rings = 4
	mi.mesh = sm; mi.scale = size; mi.position = at; mi.material_override = Tex.mat(c)
	b.add_child(mi)


static func _cake(b: Bld, at: Vector3) -> void:
	for k in 2:
		var mi := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.16 - k * 0.05; cm.bottom_radius = cm.top_radius; cm.height = 0.12
		mi.mesh = cm; mi.position = at + Vector3(0, k * 0.12, 0); mi.material_override = Tex.mat([Color("f8d0e0"), Color("fff8f0")][k])
		b.add_child(mi)
	b.d(Vector3(0.04, 0.04, 0.04), at + Vector3(0, 0.2, 0), Color("e02030"))


static func _bottle(b: Bld, at: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.04; cm.bottom_radius = 0.045; cm.height = 0.14
	mi.mesh = cm; mi.position = at; mi.material_override = Tex.mat(c)
	b.add_child(mi)


static func _cart(b: Bld, at: Vector3, rot: float) -> void:
	var c := Node3D.new(); c.position = at; c.rotation.y = rot; b.add_child(c)
	var steel := Color("b8bcc4")
	for e in [[Vector3(0.55, 0.03, 0.8), Vector3(0, 0.5, 0)], [Vector3(0.03, 0.45, 0.8), Vector3(-0.27, 0.72, 0)], [Vector3(0.03, 0.45, 0.8), Vector3(0.27, 0.72, 0)],
			[Vector3(0.55, 0.45, 0.03), Vector3(0, 0.72, -0.4)], [Vector3(0.55, 0.45, 0.03), Vector3(0, 0.72, 0.4)], [Vector3(0.55, 0.04, 0.04), Vector3(0, 1.0, 0.5)]]:
		var mi := MeshInstance3D.new(); mi.mesh = Tex.box(e[0]); mi.position = e[1]; mi.material_override = Tex.mat(steel)
		c.add_child(mi)
	for w in [Vector3(-0.22, 0.06, -0.32), Vector3(0.22, 0.06, -0.32), Vector3(-0.22, 0.06, 0.32), Vector3(0.22, 0.06, 0.32)]:
		var mi := MeshInstance3D.new(); mi.mesh = Tex.box(Vector3(0.04, 0.1, 0.1)); mi.position = w; mi.material_override = Tex.mat(Color("202020"))
		c.add_child(mi)
	for k in 4:
		var mi := MeshInstance3D.new(); mi.mesh = Tex.box(Vector3(0.03, 0.45, 0.03)); mi.position = Vector3(0.25 * (1 if k < 2 else -1), 0.28, 0.35 * (1 if k % 2 == 0 else -1))
		mi.material_override = Tex.mat(steel); c.add_child(mi)


static func _guitar(b: Bld, at: Vector3, c: Color) -> void:
	_blob(b, at, Vector3(0.32, 0.4, 0.08), c)
	_blob(b, at + Vector3(0, 0.25, 0), Vector3(0.24, 0.26, 0.08), c)
	b.d(Vector3(0.05, 0.55, 0.03), at + Vector3(0, 0.6, 0), Color("3a2a1a"))
	b.d(Vector3(0.07, 0.07, 0.09), at + Vector3(0, 0.02, 0), Color("101010"))


static func _board(b: Bld, at: Vector3, text: String, c: Color) -> void:
	# a chalk sandwich board on the sidewalk
	b.d(Vector3(0.6, 0.85, 0.05), at + Vector3(0, 0.45, 0.12), Color("2a2a2a"), true, 0.0, -0.18)
	b.d(Vector3(0.6, 0.85, 0.05), at + Vector3(0, 0.45, -0.12), Color("2a2a2a"), false, 0.0, 0.18)
	b.label(text, at + Vector3(0, 0.5, 0.2), 0.0, 0.0035, c, Color(0, 0, 0, 0), 48).rotation.x = -0.18
