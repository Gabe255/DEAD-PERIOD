class_name Minimap
extends Control
## A small map in the top-right corner that turns with you (up = the way you're facing).
## Roads and buildings are read from the world once; dots for your goal, camp, crew, Bella,
## and only the zombies already chasing you (so it never gives away the sneaky ones).

const RANGE := 55.0          # metres from the centre to the edge
var player: Node3D
var _roads: Array = []        # [center Vector2, size Vector2, rot float]
var _blds: Array = []         # [center, size, rot, color, label]
var _road_z: Callable
var _scanned := false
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
		_blds.append([Vector2(h.global_position.x, h.global_position.z), sz, -h.global_rotation.y, col, lab])
	for b in w.get_tree().get_nodes_in_group("map_bld"):
		_blds.append([Vector2(b.global_position.x, b.global_position.z), b.get_meta("foot"), -b.global_rotation.y, Color("b0aaa0"), b.get_meta("label", "")])
	if w.has_method("_road_z"):
		_road_z = Callable(w, "_road_z")
	_scanned = not _blds.is_empty()   # nothing built yet: try again next frame


func _process(delta: float) -> void:
	_t += delta
	if _t > 0.1:      # 10 times a second is plenty
		_t = 0.0
		queue_redraw()


func _draw() -> void:
	if player == null or not is_instance_valid(player):
		return
	var r := size.x * 0.5
	var c := size * 0.5
	var k := r / RANGE                      # pixels per metre
	var p := Vector2(player.global_position.x, player.global_position.z)
	var yaw: float = player.get("yaw") if player.get("yaw") != null else player.global_rotation.y
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.12, 0.16, 0.12, 0.72))
	# world -> map: forward (-z rotated by yaw) points up
	var to_map := func(wp: Vector2) -> Vector2:
		return c + (wp - p).rotated(yaw) * k
	draw_set_transform(c, yaw, Vector2(k, k))
	var poly := func(ctr: Vector2, sz: Vector2, rot: float, col: Color) -> void:
		var hx := sz * 0.5
		var pts := PackedVector2Array()
		for v in [Vector2(-hx.x, -hx.y), Vector2(hx.x, -hx.y), Vector2(hx.x, hx.y), Vector2(-hx.x, hx.y)]:
			pts.append(ctr - p + v.rotated(rot))
		draw_colored_polygon(pts, col)
	if _road_z.is_valid():
		var line := PackedVector2Array()
		var x0 := p.x - RANGE * 1.5
		while x0 < p.x + RANGE * 1.5:
			line.append(Vector2(x0, _road_z.call(x0)) - p)
			x0 += 6.0
		draw_polyline(line, Color(0.5, 0.5, 0.52, 0.95), 8.0)
	for tl in Trails.lines:
		draw_polyline(_shift(tl, p), Color(0.48, 0.38, 0.26, 0.95), 2.4)
	for rd in _roads:
		if (rd[0] as Vector2).distance_to(p) < RANGE * 1.5 + maxf(rd[1].x, rd[1].y) * 0.5:
			poly.call(rd[0], rd[1], rd[2], Color(0.5, 0.5, 0.52, 0.95))
	for b in _blds:
		if (b[0] as Vector2).distance_to(p) < RANGE * 1.5 + 25.0:
			poly.call(b[0], b[1], b[2], b[3])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var f := ThemeDB.fallback_font
	for b in _blds:
		if b[4] != "" and (b[0] as Vector2).distance_to(p) < RANGE * 1.3:
			var at: Vector2 = to_map.call(b[0])
			_tag(f, at, b[4], Color("ffd890") if b[4] != "HOME" else Color("ffb060"))
	for al in area_labels:
		if (al[0] as Vector2).distance_to(p) < RANGE * 1.3:
			var at2: Vector2 = to_map.call(al[0])
			_tag(f, at2, al[1], Color(1, 0.95, 0.8))
	var dot := func(wp: Vector3, col: Color, rad: float, pin := false) -> void:
		var m: Vector2 = to_map.call(Vector2(wp.x, wp.z))
		if pin:   # off the map: pinned to the edge so you still know which way
			var d := m - c
			var lim := r - rad - 2.0
			if absf(d.x) > lim or absf(d.y) > lim:
				d *= lim / maxf(absf(d.x), absf(d.y))
				m = c + d
		elif m.distance_to(c) > r * 1.42:
			return
		draw_circle(m, rad + 1.5, Color(0, 0, 0, 0.6))
		draw_circle(m, rad, col)
	var w3 := get_tree().current_scene
	dot.call(Vector3.ZERO, Color("ffa040"), 4.0, true)              # camp
	if p.length() < RANGE * 1.3:
		_tag(f, to_map.call(Vector2.ZERO) + Vector2(0, -10), "CAMP", Color("ffa040"))
	var gp = w3.get("goal_pos") if w3 else null
	if gp != null and gp != Vector3.INF:
		dot.call(gp, Color("9ee860"), 4.5, true)
	for s in get_tree().get_nodes_in_group("crew"):
		if s is Node3D:
			dot.call(s.global_position, Color("60c8ff"), 3.0)
	var bl = w3.get("bella") if w3 else null
	if bl and is_instance_valid(bl):
		dot.call(bl.global_position, Color("f0d8a0"), 2.5)
	for z in get_tree().get_nodes_in_group("enemies"):
		if z.get("ai") == "chase" and not z.get("dead"):
			dot.call(z.global_position, Color(1, 0.25, 0.2), 3.0)
	# you: an arrow pointing up
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(5, 5), c + Vector2(0, 2), c + Vector2(-5, 5)]), Color.WHITE)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.9, 0.9, 0.8, 0.5), false, 1.5)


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
