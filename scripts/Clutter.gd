class_name Clutter
extends RefCounted
## The "nobody has cleaned up in weeks" layer: cracks, oil stains, skid marks and potholes on the
## roads, weeds pushing through, dead leaves and trash blowing around, trash bags piled at the curb,
## cones and barriers from the evacuation, suitcases people dropped, and power poles with sagging
## lines along the highway. Almost all of it is MultiMesh, so it costs a few draw calls total.

static var _blob: ImageTexture
static var _crack: ImageTexture


static func build(w: Node3D) -> void:
	var q := clampf(float(Game.gq("trees")), 0.3, 1.5)
	_make_textures()
	var c := Clutter.new()
	c._roads(w, q)
	c._litter(w, q)
	c._street_junk(w, q)
	c._power_lines(w)
	c._evacuation(w)


# ---------- helpers ----------

static func _make_textures() -> void:
	if _blob:
		return
	var b := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			var n := 0.85 + 0.15 * sin(x * 1.7 + y * 2.3)
			b.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - d) * 1.6 * n, 0.0, 1.0)))
	_blob = ImageTexture.create_from_image(b)
	var c := Image.create(128, 16, false, Image.FORMAT_RGBA8)
	c.fill(Color(1, 1, 1, 0))
	var yy := 8.0
	for x in 128:
		yy = clampf(yy + randf_range(-1.2, 1.2), 3.0, 12.0)
		var wdt := 1 if randf() < 0.6 else 2
		for k in wdt:
			c.set_pixel(x, int(yy) + k, Color(1, 1, 1, 0.9))
		if randf() < 0.05:   # little side branches
			var by := yy
			for j in randi_range(3, 8):
				by += randf_range(-1.5, 1.5)
				var bx := mini(x + j, 127)
				c.set_pixel(bx, clampi(int(by), 0, 15), Color(1, 1, 1, 0.7))
	_crack = ImageTexture.create_from_image(c)


func _decal_mat(tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.6
	m.render_priority = 1
	return m


func _flat_mesh() -> PlaneMesh:
	var p := PlaneMesh.new()
	p.size = Vector2(1, 1)
	return p


## A transform lying flat on the ground (tilted with the slope), turned by yaw, size sx by sz.
func _on_ground(w: Node3D, x: float, z: float, yaw: float, sx: float, sz: float, lift := 0.05) -> Transform3D:
	var h: float = w.height_at(x, z)
	var hx: float = w.height_at(x + 0.6, z) - w.height_at(x - 0.6, z)
	var hz: float = w.height_at(x, z + 0.6) - w.height_at(x, z - 0.6)
	var n := Vector3(-hx / 1.2, 1.0, -hz / 1.2).normalized()
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var right := n.cross(fwd).normalized()
	fwd = right.cross(n).normalized()
	var top := maxf(h, maxf(w.height_at(x + sx * 0.5, z), w.height_at(x, z + sz * 0.5)))
	return Transform3D(Basis(right * sx, n, fwd * sz), Vector3(x, top + lift, z))


func _mm(w: Node3D, mesh: Mesh, mat: Material, xf: Array, cols: Array, shadows := false) -> void:
	if xf.is_empty():
		return
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = not cols.is_empty()
	m.mesh = mesh
	m.instance_count = xf.size()
	for i in xf.size():
		m.set_instance_transform(i, xf[i])
		if m.use_colors:
			m.set_instance_color(i, cols[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 160.0
	w.add_child(mi)


func _busy(w: Node3D, x: float, z: float, pad: float) -> bool:
	for f in w._flatten:
		if Vector2(x, z).distance_to(f[0]) < f[1] * 0.55 + pad:
			return true
	return false


## A random spot on one of the paved roads: [x, z, lift, along-road yaw].
func _road_spot(w: Node3D) -> Array:
	var r := randf()
	if r < 0.55:    # the highway
		var x := randf_range(-185.0, 185.0)
		return [x, w._road_z(x) + randf_range(-4.2, 4.2), 0.04, PI * 0.5 + atan(cos(x * 0.02) * 0.2)]
	if r < 0.85:    # Main Street downtown (road + both sidewalks)
		var x2 := randf_range(w.MAIN.x - 70.0, w.MAIN.x + 66.0)
		return [x2, w.MAIN.y + randf_range(-7.4, 7.4), 0.1, PI * 0.5]
	var s: Vector2 = w.STREET     # Maple Street
	return [s.x + randf_range(-40.0, 40.0), s.y + randf_range(-3.5, 3.5), 0.06, PI * 0.5]


# ---------- the layers ----------

func _roads(w: Node3D, q: float) -> void:
	var blob := _decal_mat(_blob)
	var crack := _decal_mat(_crack)
	var bx := []; var bc := []
	var cx := []; var cc := []
	# cracks running every which way
	for i in int(260 * q):
		var s := _road_spot(w)
		cx.append(_on_ground(w, s[0], s[1], randf() * TAU, randf_range(1.5, 4.0), randf_range(0.25, 0.5), s[2]))
		cc.append(Color(0.08, 0.08, 0.08, randf_range(0.5, 0.85)))
	# oil stains, potholes, dark wet patches
	for i in int(140 * q):
		var s := _road_spot(w)
		var big := randf() < 0.3
		var sz := randf_range(1.2, 2.6) if big else randf_range(0.4, 1.1)
		bx.append(_on_ground(w, s[0], s[1], randf() * TAU, sz * randf_range(0.7, 1.3), sz, s[2]))
		bc.append(Color(0.04, 0.04, 0.05, 0.75) if big else Color(0.12, 0.1, 0.12, randf_range(0.35, 0.6)))
	# skid marks: long dark pairs on the highway where people swerved
	for i in int(26 * q):
		var x := randf_range(-180.0, 180.0)
		var z: float = w._road_z(x) + randf_range(-3.0, 3.0)
		var yaw := PI * 0.5 + randf_range(-0.5, 0.5)
		var ln := randf_range(5.0, 12.0)
		for side in [-0.8, 0.8]:
			var off: Vector3 = Vector3(cos(yaw), 0, -sin(yaw)) * float(side)
			for k in int(ln / 2.0):
				var t := (k + 0.5) * 2.0 - ln * 0.5
				var p: Vector3 = Vector3(x, 0, z) + off + Vector3(sin(yaw), 0, cos(yaw)) * t
				bx.append(_on_ground(w, p.x, p.z, yaw, 0.28, 2.3, 0.045))
				bc.append(Color(0.03, 0.03, 0.03, 0.55))
	# faded center line on the highway
	var lx := []; var lc := []
	var x0 := -190.0
	while x0 < 190.0:
		if randf() < 0.85:
			var yaw2 := PI * 0.5 + atan(cos(x0 * 0.02) * 0.2)
			lx.append(_on_ground(w, x0, w._road_z(x0), yaw2, 0.16, 3.0, 0.035))
			lc.append(Color(0.85, 0.7, 0.25, randf_range(0.25, 0.6)))
		x0 += 7.0
	var line := StandardMaterial3D.new()
	line.vertex_color_use_as_albedo = true
	line.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	line.render_priority = 1
	_mm(w, _flat_mesh(), line, lx, lc)
	_mm(w, _flat_mesh(), blob, bx, bc)
	_mm(w, _flat_mesh(), crack, cx, cc)
	# weeds pushing up through the cracks and along the curbs
	var tuft := _tuft_mesh()
	var tm := StandardMaterial3D.new()
	tm.vertex_color_use_as_albedo = true
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	tm.roughness = 1.0
	var tx := []; var tc := []
	for i in int(520 * q):
		var s := _road_spot(w)
		var edge := randf() < 0.6
		var x: float = s[0]; var z: float = s[1]
		if edge and absf(z - w._road_z(x)) < 5.0 and randf() < 0.55:
			z = w._road_z(x) + (4.3 if randf() < 0.5 else -4.3) + randf_range(-0.4, 0.4)
		var sc := randf_range(0.35, 0.9)
		var y: float = w.height_at(x, z) + (s[2] - 0.03)
		tx.append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(sc, sc * randf_range(0.8, 1.6), sc)), Vector3(x, y, z)))
		tc.append(Color("4a6a2a").lerp(Color("8a8a3a"), randf()))
	_mm(w, tuft, tm, tx, tc)


## Two crossed blades-of-grass cards, as a little clump.
func _tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:
		var a := k * TAU / 5.0 + randf() * 0.4
		var d := Vector3(cos(a), 0, sin(a))
		var tip := d * 0.18 + Vector3(0, 0.42 + randf() * 0.15, 0)
		var side := Vector3(-d.z, 0, d.x) * 0.05
		st.set_color(Color(0.55, 0.55, 0.55)); st.add_vertex(-side)
		st.set_color(Color(0.55, 0.55, 0.55)); st.add_vertex(side)
		st.set_color(Color(1.25, 1.25, 1.1)); st.add_vertex(tip)
	st.generate_normals()
	return st.commit()


func _litter(w: Node3D, q: float) -> void:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.95
	var xf := []; var cols := []
	var leaf := [Color("6a4a20"), Color("8a5a24"), Color("a06a2a"), Color("5a4a2a"), Color("7a3a1a")]
	var trash := [Color("d8d4c8"), Color("e8e0d0"), Color("b03030"), Color("3060a0"), Color("d0a030"), Color("ffffff")]
	for i in int(900 * q):
		var s := _road_spot(w)
		var paper := randf() < 0.3
		var sz := randf_range(0.18, 0.34) if paper else randf_range(0.08, 0.16)
		var t := _on_ground(w, s[0], s[1], randf() * TAU, sz, sz * randf_range(0.6, 1.3), s[2] + 0.005)
		t.basis = t.basis.rotated(t.basis.x.normalized(), randf_range(-0.25, 0.25))
		xf.append(t)
		cols.append(trash[randi() % trash.size()] if paper else leaf[randi() % leaf.size()].darkened(randf() * 0.3))
	_mm(w, _flat_mesh(), m, xf, cols)


func _street_junk(w: Node3D, q: float) -> void:
	# trash bags piled at the curbs downtown and along Maple, a few tipped cans, cones, a mattress
	var bag := SphereMesh.new(); bag.radius = 0.42; bag.height = 0.62; bag.radial_segments = 8; bag.rings = 5
	var bag_m := StandardMaterial3D.new(); bag_m.vertex_color_use_as_albedo = true; bag_m.roughness = 0.35; bag_m.metallic = 0.1
	var bx := []; var bc := []
	var can := CylinderMesh.new(); can.top_radius = 0.32; can.bottom_radius = 0.28; can.height = 0.9; can.radial_segments = 10
	var cx := []
	var cone := CylinderMesh.new(); cone.top_radius = 0.03; cone.bottom_radius = 0.2; cone.height = 0.7; cone.radial_segments = 8
	var kx := []
	var piles := []
	for i in int(34 * q):
		var down := randf() < 0.7
		var x: float; var z: float
		if down:
			x = w.MAIN.x + randf_range(-66.0, 62.0)
			z = w.MAIN.y + (7.1 if randf() < 0.5 else -7.1) * randf_range(0.97, 1.03)
		else:
			x = w.STREET.x + randf_range(-36.0, 36.0)
			z = w.STREET.y + (4.6 if randf() < 0.5 else -4.6)
		if _busy(w, x, z, 0.0) and not down:
			continue
		piles.append(Vector2(x, z))
	for p in piles:
		var y: float = w.height_at(p.x, p.y) + (0.1 if absf(p.y - w.MAIN.y) < 9.0 else 0.0)
		for k in randi_range(2, 5):
			var o := Vector3(randf_range(-0.7, 0.7), 0, randf_range(-0.35, 0.35))
			var s := randf_range(0.75, 1.15)
			bx.append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(s, s * randf_range(0.8, 1.05), s)), Vector3(p.x, y + 0.26 * s, p.y) + o))
			bc.append([Color("1a1a1e"), Color("22242a"), Color("2a2a20"), Color("3a5a8a")][randi() % 4] if randf() > 0.15 else Color("d0d0c8"))
		if randf() < 0.45:   # a tipped can spilling into the pile
			var b := Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5)
			cx.append(Transform3D(b, Vector3(p.x + randf_range(-1.2, 1.2), y + 0.3, p.y)))
	# cones: kicked over, dragged around the road
	for i in int(40 * q):
		var s := _road_spot(w)
		var y2: float = w.height_at(s[0], s[1]) + s[2] - 0.04
		if randf() < 0.55:
			kx.append(Transform3D(Basis(Vector3.UP, randf() * TAU), Vector3(s[0], y2 + 0.35, s[1])))
		else:
			var b2 := Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5)
			kx.append(Transform3D(b2, Vector3(s[0], y2 + 0.2, s[1])))
	_mm(w, bag, bag_m, bx, bc, true)
	_mm(w, can, Tex.mat(Color("5a5e60"), "grain", 1.0, 0.6), cx, [], true)
	var cone_m := StandardMaterial3D.new(); cone_m.albedo_color = Color("e86a1a"); cone_m.roughness = 0.6
	_mm(w, cone, cone_m, kx, [], true)


func _power_lines(w: Node3D) -> void:
	# poles along the north shoulder of the highway; a couple snapped, the lines between them sag
	var pole := CylinderMesh.new(); pole.top_radius = 0.11; pole.bottom_radius = 0.15; pole.height = 8.5; pole.radial_segments = 6
	var arm := BoxMesh.new(); arm.size = Vector3(2.2, 0.14, 0.14)
	var wire := BoxMesh.new(); wire.size = Vector3(0.035, 0.035, 1.0)
	var px := []; var ax := []; var wx := []
	var tops := []
	var body := StaticBody3D.new(); body.collision_layer = 1
	w.add_child(body)
	var x := -190.0
	while x <= 190.0:
		var z: float = w._road_z(x) - 7.0
		if not _busy(w, x, z, 3.0):
			var y: float = w.height_at(x, z)
			var broken := randf() < 0.1
			var lean := randf_range(-0.06, 0.06) if not broken else randf_range(0.7, 1.2)
			var b := Basis(Vector3(1, 0, 0), lean)
			var base := Vector3(x, y, z)
			px.append(Transform3D(b, base + b * Vector3(0, 4.0, 0)))
			ax.append(Transform3D(b, base + b * Vector3(0, 7.6, 0)))
			tops.append(null if broken else base + b * Vector3(0, 7.6, 0))
			var cs := CollisionShape3D.new()
			var cyl := CylinderShape3D.new(); cyl.radius = 0.2; cyl.height = 8.0
			cs.shape = cyl; cs.transform = Transform3D(b, base + b * Vector3(0, 4.0, 0))
			body.add_child(cs)
		else:
			tops.append(null)
		x += 26.0
	for i in tops.size() - 1:
		var a = tops[i]; var c = tops[i + 1]
		if a == null or c == null:
			continue
		for side in [-0.9, 0.9]:
			var p0: Vector3 = a + Vector3(side, 0.05, 0)
			var p1: Vector3 = c + Vector3(side, 0.05, 0)
			var segs := 8
			for k in segs:
				var t0 := float(k) / segs; var t1 := float(k + 1) / segs
				var q0 := p0.lerp(p1, t0) - Vector3(0, sin(t0 * PI) * 1.3, 0)
				var q1 := p0.lerp(p1, t1) - Vector3(0, sin(t1 * PI) * 1.3, 0)
				var mid := (q0 + q1) * 0.5
				var fwd := q1 - q0
				var bl := Basis.looking_at(fwd.normalized(), Vector3.UP)
				var bz := Basis(bl.x, bl.y, bl.z * fwd.length() * 1.04)
				wx.append(Transform3D(bz, mid))
	var wood := Tex.mat(Color("4a3a2a"), "bark", 1.0)
	_mm(w, pole, wood, px, [], true)
	_mm(w, arm, wood, ax, [], true)
	var wm := StandardMaterial3D.new(); wm.albedo_color = Color("141414")
	_mm(w, wire, wm, wx, [])


func _evacuation(w: Node3D) -> void:
	# where the highway was a checkpoint: jersey barriers, dropped luggage, a hand-painted sign
	var at := randf_range(-150.0, -60.0) if randf() < 0.5 else randf_range(40.0, 150.0)
	for tries in 10:
		if not _busy(w, at, w._road_z(at), 10.0):
			break
		at += 25.0
	var z0: float = w._road_z(at)
	var body := StaticBody3D.new(); body.collision_layer = 1
	w.add_child(body)
	var conc := Tex.mat(Color("a8a69c"), "rock", 1.0)
	var bar := BoxMesh.new(); bar.size = Vector3(0.6, 0.85, 3.0)
	var stripe := StandardMaterial3D.new(); stripe.albedo_color = Color("c8a020")
	for i in 4:
		# a gap in the middle so you (and a car) can still get through
		var zz := z0 - 4.5 + i * 3.0 + (1.6 if i >= 2 else -1.6) * 0.5
		var yaw := randf_range(-0.25, 0.25) + PI * 0.5 * 0.0
		var p := Vector3(at + randf_range(-0.5, 0.5), w.height_at(at, zz) + 0.42, zz)
		var mi := MeshInstance3D.new(); mi.mesh = bar; mi.material_override = conc
		mi.position = p; mi.rotation.y = yaw
		w.add_child(mi)
		var st := MeshInstance3D.new(); var sb := BoxMesh.new(); sb.size = Vector3(0.62, 0.12, 3.02)
		st.mesh = sb; st.material_override = stripe; st.position = Vector3(0, 0.25, 0)
		mi.add_child(st)
		var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = bar.size
		cs.shape = sh; cs.position = p; cs.rotation.y = yaw
		body.add_child(cs)
	# luggage people dropped running for the buses
	var colors := [Color("2a2a3a"), Color("6a1a20"), Color("1a3a5a"), Color("4a4a4a"), Color("8a6a3a")]
	for i in 9:
		var x := at + randf_range(4.0, 22.0) * (1 if randf() < 0.5 else -1)
		var z := z0 + randf_range(-4.0, 4.0)
		var s := Vector3(randf_range(0.4, 0.55), randf_range(0.6, 0.75), randf_range(0.2, 0.28))
		var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = s
		mi.mesh = bm; mi.material_override = Tex.mat(colors[randi() % colors.size()], "", 1.0, 0.7)
		var flat := randf() < 0.6
		mi.position = Vector3(x, w.height_at(x, z) + (s.z * 0.5 if flat else s.y * 0.5) + 0.03, z)
		mi.rotation = Vector3(PI * 0.5 if flat else 0.0, randf() * TAU, 0)
		w.add_child(mi)
		var handle := MeshInstance3D.new(); var hb := BoxMesh.new(); hb.size = Vector3(0.18, 0.05, 0.04)
		handle.mesh = hb; handle.material_override = Tex.mat(Color("101010")); handle.position = Vector3(0, s.y * 0.5 + 0.03, 0)
		mi.add_child(handle)
	var sign := Label3D.new()
	sign.text = "EVAC BUSES\nGONE - TRY\nRIVERSIDE"
	sign.font_size = 48; sign.outline_size = 8
	sign.modulate = Color("e8e0d0"); sign.outline_modulate = Color("301810")
	sign.pixel_size = 0.012
	sign.position = Vector3(at, w.height_at(at, z0 + 6.5) + 1.6, z0 + 6.5)
	sign.rotation.y = PI
	w.add_child(sign)
	var board := MeshInstance3D.new(); var bb := BoxMesh.new(); bb.size = Vector3(2.4, 1.3, 0.06)
	board.mesh = bb; board.material_override = Tex.mat(Color("6a5a40"), "planks", 1.0)
	board.position = sign.position + Vector3(0, -0.05, 0.05)
	w.add_child(board)
	for sx in [-1.0, 1.0]:
		var leg := MeshInstance3D.new(); var lb := BoxMesh.new(); lb.size = Vector3(0.08, 1.6, 0.08)
		leg.mesh = lb; leg.material_override = board.material_override
		leg.position = board.position + Vector3(sx * 1.0, -0.8, 0.06)
		w.add_child(leg)
