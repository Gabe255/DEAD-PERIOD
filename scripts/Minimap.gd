class_name Minimap
extends Control
## A small map in the top-right corner that turns with you (up = the way you're facing).
## Roads and buildings are read from the world once; dots for your goal, camp, crew, Bella,
## and only the zombies already chasing you (so it never gives away the sneaky ones).

const RANGE := 30.0          # metres from the centre to the edge
var player: Node3D
var _roads: Array = []        # [center Vector2, size Vector2, rot float]
var _blds: Array = []         # [center, size, rot, color, label]
var _road_z: Callable
var _scanned := false
const BG_RES := 256
var _bg: ImageTexture
var _bg_half := 210.0
static var area_labels: Array = []   # [Vector2 position, name]: the place names, shown here instead of floating in the sky


## The big floating place names (MAIN ST, OAK ST, BIRCH LAKE...) move onto the map instead.
static func take_area_labels(w: Node) -> void:
	area_labels.clear()
	for l in w.find_children("*", "Label3D", true, false):
		if l.billboard == BaseMaterial3D.BILLBOARD_FIXED_Y and l.pixel_size >= 0.0135:
			var at: Vector3 = l.global_position
			area_labels.append([Vector2(at.x, at.z), l.text.replace("\n", " ")])
			l.queue_free()
var _t := 0.0


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func scan(w: Node) -> void:
	_scanned = true
	_roads.clear(); _blds.clear()
	var asphalt: Texture2D = Tex.get_tex("asphalt")
	var stack: Array = [w]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and n.mesh is BoxMesh:
			var m = n.material_override
			if m is StandardMaterial3D and m.albedo_texture == asphalt and asphalt != null:
				var sz: Vector3 = (n.mesh as BoxMesh).size
				var g: Transform3D = n.global_transform
				var sx := g.basis.x.length() * sz.x
				var sz2 := g.basis.z.length() * sz.z
				if sx * sz2 > 20.0:
					_roads.append([Vector2(g.origin.x, g.origin.z), Vector2(sx, sz2), -g.basis.get_euler().y])
				continue
		if n is House:
			continue
		for c in n.get_children():
			stack.append(c)
	for h in w.get_tree().get_nodes_in_group("houses"):
		var sz: Vector2 = h.size if h.size != Vector2.ZERO else Vector2(h.W, h.D)
		var col := Color("c8a060") if h.store else (Color("ffb060") if h.home else Color("9a9488"))
		var lab: String = h.store_name if h.store else ("HOME" if h.home else "")
		var kind := ""
		if h.home:
			kind = "home"
		elif h.store:
			kind = "pharmacy" if "PHARM" in lab else "store"
		var roof := Color("b8a07a") if h.store else (Color("e09050") if h.home else Color("8a7a6e").lerp(Color("7a6a62"), randf()))
		_blds.append([Vector2(h.global_position.x, h.global_position.z), sz, -h.global_rotation.y, roof, lab, kind])
	for b in w.get_tree().get_nodes_in_group("map_bld"):
		var lb: String = b.get_meta("label", "")
		var kd := "police" if "POLICE" in lb else ("school" if lb == "SCHOOL" else "")
		_blds.append([Vector2(b.global_position.x, b.global_position.z), b.get_meta("foot"), -b.global_rotation.y, Color("a8a49c"), lb, kd])
	if w.has_method("_road_z"):
		_road_z = Callable(w, "_road_z")
	_scanned = not _blds.is_empty()   # nothing built yet: try again next frame
	if _scanned:
		_paint(w)


func _process(delta: float) -> void:
	_t += delta
	if _t > 0.1:      # 10 times a second is plenty
		_t = 0.0
		queue_redraw()


## The ground, painted once: grass with hill shading, dark forest, the lake, the highway.
func _paint(w: Node) -> void:
	var size_w: float = w.SIZE
	var half := size_w * 0.5
	var mpp := size_w / BG_RES
	var hs := PackedFloat32Array(); hs.resize((BG_RES + 1) * (BG_RES + 1))
	for j in BG_RES + 1:
		for i in BG_RES + 1:
			hs[j * (BG_RES + 1) + i] = w._raw_height(-half + i * mpp, -half + j * mpp)
	var img := Image.create(BG_RES, BG_RES, false, Image.FORMAT_RGB8)
	var g1 := Color("4c6a36"); var g2 := Color("62804a")
	var lake: Vector2 = Outskirts.LAKE
	for j in BG_RES:
		for i in BG_RES:
			var x := -half + (i + 0.5) * mpp; var z := -half + (j + 0.5) * mpp
			var h0 := hs[j * (BG_RES + 1) + i]
			var shade := clampf((hs[j * (BG_RES + 1) + i + 1] - h0) * 0.35 - (hs[(j + 1) * (BG_RES + 1) + i] - h0) * 0.35, -0.25, 0.25)
			var t := clampf(w.detail.get_noise_2d(x * 0.3, z * 0.3) * 0.5 + 0.5, 0.0, 1.0)
			var col := g1.lerp(g2, t)
			col = col.lightened(shade) if shade > 0.0 else col.darkened(-shade)
			if absf(z - w._road_z(x)) < 4.5:
				col = Color("6e6e72")
			var dl := Vector2(x, z).distance_to(lake)
			if dl < 15.5:
				col = Color("3c6e8e").lerp(Color("5a90aa"), clampf((dl - 12.0) / 3.5, 0.0, 1.0))
			img.set_pixel(i, j, col)
	for t in w.trees:   # forest canopy: dark blobs
		var tp: Vector3 = t["pos"]
		var ci := int((tp.x + half) / mpp); var cj := int((tp.z + half) / mpp)
		for dj in range(-2, 3):
			for di in range(-2, 3):
				if di * di + dj * dj <= 5 and ci + di >= 0 and ci + di < BG_RES and cj + dj >= 0 and cj + dj < BG_RES:
					var c0 := img.get_pixel(ci + di, cj + dj)
					img.set_pixel(ci + di, cj + dj, c0.lerp(Color("2c4426"), 0.3 if di * di + dj * dj > 2 else 0.5))
	_bg = ImageTexture.create_from_image(img)
	_bg_half = half


func _draw() -> void:
	if player == null or not is_instance_valid(player):
		return
	var r := size.x * 0.5
	var c := size * 0.5
	var k := r / RANGE                      # pixels per metre
	var p := Vector2(player.global_position.x, player.global_position.z)
	var yaw: float = player.get("yaw") if player.get("yaw") != null else player.global_rotation.y
	draw_rect(Rect2(Vector2.ZERO, size), Color("3c5a30"))
	var to_map := func(wp: Vector2) -> Vector2:
		return c + (wp - p).rotated(yaw) * k
	draw_set_transform(c, yaw, Vector2(k, k))
	if _bg:
		draw_texture_rect(_bg, Rect2(Vector2(-_bg_half, -_bg_half) - p, Vector2(_bg_half, _bg_half) * 2.0), false)
	var poly := func(ctr: Vector2, sz: Vector2, rot: float, col: Color, grow: float, off: Vector2) -> PackedVector2Array:
		var hx := sz * 0.5 + Vector2(grow, grow)
		var pts := PackedVector2Array()
		for v in [Vector2(-hx.x, -hx.y), Vector2(hx.x, -hx.y), Vector2(hx.x, hx.y), Vector2(-hx.x, hx.y)]:
			pts.append(ctr - p + v.rotated(rot) + off)
		if col.a > 0.0:
			draw_colored_polygon(pts, col)
		return pts
	for tl in Trails.lines:
		draw_polyline(_shift(tl, p), Color("8a7050"), 2.2)
	var near := RANGE * 1.5
	for rd in _roads:     # kerb first, then the tarmac, so roads have a crisp edge
		if (rd[0] as Vector2).distance_to(p) < near + maxf(rd[1].x, rd[1].y) * 0.5:
			poly.call(rd[0], rd[1], rd[2], Color("9a9a90"), 0.9, Vector2.ZERO)
	for rd in _roads:
		if (rd[0] as Vector2).distance_to(p) < near + maxf(rd[1].x, rd[1].y) * 0.5:
			poly.call(rd[0], rd[1], rd[2], Color("55555a"), 0.0, Vector2.ZERO)
	for b in _blds:
		if (b[0] as Vector2).distance_to(p) < near + 25.0:
			poly.call(b[0], b[1], b[2], Color(0, 0, 0, 0.35), 0.0, Vector2(0.9, 0.9).rotated(-yaw))   # shadow
			var pts: PackedVector2Array = poly.call(b[0], b[1], b[2], b[3], 0.0, Vector2.ZERO)
			pts.append(pts[0])
			draw_polyline(pts, (b[3] as Color).darkened(0.55), 0.45)
			# a ridge line down the roof
			var rd2: Vector2 = Vector2(b[1].x * 0.5, 0).rotated(b[2])
			draw_line(b[0] - p - rd2, b[0] - p + rd2, (b[3] as Color).darkened(0.2), 0.35)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var f := ThemeDB.fallback_font
	# place icons (always) and their names (only when you're close, so it doesn't get busy)
	for b in _blds:
		if b[5] == "":
			continue
		var d: float = (b[0] as Vector2).distance_to(p)
		if d < RANGE * 1.3:
			var at: Vector2 = to_map.call(b[0])
			_icon(at + Vector2(0, -2), b[5])
			if d < 24.0 and b[4] != "":
				_tag(f, at + Vector2(0, 13), b[4], Color(1, 0.95, 0.85))
	for al in area_labels:
		if (al[0] as Vector2).distance_to(p) < RANGE * 1.2:
			_tag(f, to_map.call(al[0]), al[1], Color(0.92, 0.95, 1.0, 0.9))
	var dot := func(wp: Vector3, col: Color, rad: float, pin: bool) -> void:
		var m: Vector2 = to_map.call(Vector2(wp.x, wp.z))
		if pin:   # off the map: pinned to the edge so you still know which way
			var dd := m - c
			var lim := r - rad - 3.0
			if absf(dd.x) > lim or absf(dd.y) > lim:
				dd *= lim / maxf(absf(dd.x), absf(dd.y))
				m = c + dd
		elif m.distance_to(c) > r * 1.42:
			return
		draw_circle(m, rad + 1.5, Color(0, 0, 0, 0.7))
		draw_circle(m, rad, col)
	var w3 := get_tree().current_scene
	var cm: Vector2 = to_map.call(Vector2.ZERO)
	if cm.distance_to(c) < r * 1.4:
		_icon(cm, "camp")
	else:
		dot.call(Vector3.ZERO, Color("ffa040"), 4.0, true)
	var gp = w3.get("goal_pos") if w3 else null
	if gp != null and gp != Vector3.INF:
		dot.call(gp, Color("9ee860"), 4.5, true)
	var fv = w3.get("favors") if w3 else null
	if fv and fv.target != Vector3.INF:
		dot.call(fv.target, Color("c89aff"), 4.0, true)
	for s2 in get_tree().get_nodes_in_group("crew"):
		if s2 is Node3D:
			dot.call(s2.global_position, Color("60c8ff"), 3.0, false)
	var bl = w3.get("bella") if w3 else null
	if bl and is_instance_valid(bl):
		dot.call(bl.global_position, Color("f0d8a0"), 2.5, false)
	for z in get_tree().get_nodes_in_group("enemies"):
		if z.get("ai") == "chase" and not z.get("dead"):
			dot.call(z.global_position, Color(1, 0.25, 0.2), 3.0, false)
	# you: an arrow with a soft view cone
	draw_colored_polygon(PackedVector2Array([c, c + Vector2(-22, -40), c + Vector2(22, -40)]), Color(1, 1, 1, 0.12))
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(6, 6), c + Vector2(0, 3), c + Vector2(-6, 6)]), Color.WHITE)
	draw_polyline(PackedVector2Array([c + Vector2(0, -8), c + Vector2(6, 6), c + Vector2(0, 3), c + Vector2(-6, 6), c + Vector2(0, -8)]), Color(0, 0, 0, 0.8), 1.2)
	# frame + north marker riding the edge
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.05, 0.9), false, 3.0)
	draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Color(0.85, 0.85, 0.78, 0.6), false, 1.0)
	var nd := Vector2(0, -1).rotated(yaw)
	var np := c + nd * (r - 9.0) / maxf(absf(nd.x), absf(nd.y))
	np = c + (np - c).limit_length(r * 1.4)
	np.x = clampf(np.x, 9.0, size.x - 9.0); np.y = clampf(np.y, 9.0, size.y - 9.0)
	draw_circle(np, 8.0, Color(0.1, 0.1, 0.1, 0.9))
	draw_string(f, np + Vector2(-4.5, 4.5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("ff5a4a"))


## A round badge with a little symbol for each kind of place.
func _icon(at: Vector2, kind: String) -> void:
	var bg: Color = {"store": Color("d8a030"), "pharmacy": Color("2a9a4a"), "police": Color("2a4a9a"), "school": Color("8a3a2a"),
		"home": Color("e07a30"), "camp": Color("e07a30"), "gas": Color("c03028"), "farm": Color("7a5a2a")}.get(kind, Color("6a6a6a"))
	draw_circle(at, 7.0, Color(0, 0, 0, 0.75))
	draw_circle(at, 5.8, bg)
	var wc := Color.WHITE
	draw_set_transform(at * 0.2, 0.0, Vector2(0.8, 0.8))
	match kind:
		"pharmacy":
			draw_rect(Rect2(at + Vector2(-1.5, -4.5), Vector2(3, 9)), wc)
			draw_rect(Rect2(at + Vector2(-4.5, -1.5), Vector2(9, 3)), wc)
		"police":
			var pts := PackedVector2Array()
			for i in 10:
				var rr := 4.8 if i % 2 == 0 else 2.0
				var a := -PI * 0.5 + i * PI / 5.0
				pts.append(at + Vector2(cos(a), sin(a)) * rr)
			draw_colored_polygon(pts, wc)
		"school":
			draw_rect(Rect2(at + Vector2(-4, -3), Vector2(3.5, 6)), wc)
			draw_rect(Rect2(at + Vector2(0.5, -3), Vector2(3.5, 6)), wc)
		"home":
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -5), at + Vector2(5, 0), at + Vector2(-5, 0)]), wc)
			draw_rect(Rect2(at + Vector2(-3.5, 0), Vector2(7, 4)), wc)
		"camp":
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -5), at + Vector2(5, 4), at + Vector2(-5, 4)]), wc)
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -1), at + Vector2(1.6, 4), at + Vector2(-1.6, 4)]), bg)
		"gas":
			draw_rect(Rect2(at + Vector2(-3.5, -4), Vector2(5, 8)), wc)
			draw_rect(Rect2(at + Vector2(1.5, -2), Vector2(2, 1.2)), wc)
		_:   # a shopping cart
			draw_polyline(PackedVector2Array([at + Vector2(-5, -4), at + Vector2(-3, -4), at + Vector2(-1.5, 2), at + Vector2(4, 2), at + Vector2(5, -2), at + Vector2(-2.5, -2)]), wc, 1.4)
			draw_circle(at + Vector2(-1, 3.8), 1.1, wc)
			draw_circle(at + Vector2(3.2, 3.8), 1.1, wc)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A place name on the map, outlined so it reads over anything.
func _tag(f: Font, at: Vector2, text: String, col: Color) -> void:
	var fs := 10 if size.x < 130 else 11
	draw_string_outline(f, at + Vector2(-60, 4), text, HORIZONTAL_ALIGNMENT_CENTER, 120, fs, 3, Color(0, 0, 0, 0.85))
	draw_string(f, at + Vector2(-60, 4), text, HORIZONTAL_ALIGNMENT_CENTER, 120, fs, col)


func _shift(pts: PackedVector2Array, p: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(pts.size())
	for i in pts.size():
		out[i] = pts[i] - p
	return out
