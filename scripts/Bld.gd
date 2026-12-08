class_name Bld
extends Node3D
## A walk-in building made of boxes: walls with doorways, rooms full of furniture.
## Big parts (walls, floors, roof) are separate meshes with textures; all the small stuff goes into
## `deco` and gets merged into ONE mesh per building at the end (finish()), drawn only when you're near.
## One StaticBody holds every collision box.

var body: StaticBody3D
var deco: Node3D
var vis := 45.0
static var _mat: StandardMaterial3D


func _init() -> void:
	body = StaticBody3D.new()
	body.collision_layer = 1
	add_child(body)
	deco = Node3D.new()
	add_child(deco)


func solid(size: Vector3, pos: Vector3, rot := 0.0) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new(); sh.size = size
	cs.shape = sh; cs.position = pos; cs.rotation.y = rot
	body.add_child(cs)


## A big textured part (wall, floor, roof).
func box(size: Vector3, pos: Vector3, c: Color, is_solid := false, tex := "", rot := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Tex.box(size)
	mi.material_override = Tex.mat(c, tex, 1.0)
	mi.position = pos; mi.rotation.y = rot
	add_child(mi)
	if is_solid:
		solid(size, pos, rot)
	return mi


## A small part: merged into the building's one decoration mesh.
func d(size: Vector3, pos: Vector3, c: Color, is_solid := false, rot := 0.0, rotx := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Tex.box(size)
	var m := StandardMaterial3D.new(); m.albedo_color = c
	mi.material_override = m
	mi.position = pos; mi.rotation = Vector3(rotx, rot, 0)
	deco.add_child(mi)
	if is_solid:
		solid(size, pos, rot)
	return mi


## Something that glows (screens, lights): stays its own mesh.
func glow(size: Vector3, pos: Vector3, c: Color, energy := 1.0, rot := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Tex.box(size)
	var m := StandardMaterial3D.new(); m.albedo_color = c
	m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = energy
	mi.material_override = m
	mi.position = pos; mi.rotation.y = rot
	mi.visibility_range_end = vis
	add_child(mi)
	return mi


## A straight wall from a to b (x,z; must line up with an axis), `gaps` = [[centre along the wall, width, height]].
func wall(a: Vector2, b: Vector2, h: float, c: Color, gaps: Array = [], tex := "", t := 0.2, y0 := 0.0) -> void:
	var along_x := absf(a.y - b.y) < 0.01
	var s0 := minf(a.x, b.x) if along_x else minf(a.y, b.y)
	var s1 := maxf(a.x, b.x) if along_x else maxf(a.y, b.y)
	var fixed := a.y if along_x else a.x
	var cuts: Array = gaps.duplicate()
	cuts.sort_custom(func(p, q): return p[0] < q[0])
	var cur := s0
	var seg := func(u0: float, u1: float, y_lo: float, y_hi: float) -> void:
		if u1 - u0 < 0.02 or y_hi - y_lo < 0.02:
			return
		var mid := (u0 + u1) * 0.5
		var size := Vector3(u1 - u0, y_hi - y_lo, t) if along_x else Vector3(t, y_hi - y_lo, u1 - u0)
		var pos := Vector3(mid, y0 + (y_lo + y_hi) * 0.5, fixed) if along_x else Vector3(fixed, y0 + (y_lo + y_hi) * 0.5, mid)
		box(size, pos, c, true, tex)
	for g in cuts:
		var g0: float = g[0] - g[1] * 0.5
		var g1: float = g[0] + g[1] * 0.5
		seg.call(cur, g0, 0.0, h)
		seg.call(g0, g1, g[2], h)    # above the doorway
		cur = g1
	seg.call(cur, s1, 0.0, h)


func light(pos: Vector3, energy := 0.8, rng := 10.0, c := Color("fff0d8")) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos; l.light_energy = energy; l.omni_range = rng; l.light_color = c
	l.distance_fade_enabled = true; l.distance_fade_begin = 30.0; l.distance_fade_length = 10.0
	l.shadow_enabled = false
	add_child(l)
	return l


func label(text: String, pos: Vector3, rot := 0.0, px := 0.006, c := Color("f0f0e8"), outline := Color(0, 0, 0, 0), size := 48) -> Label3D:
	var l := Label3D.new()
	l.text = text; l.font_size = size; l.pixel_size = px
	l.modulate = c
	l.outline_size = 8 if outline.a > 0.0 else 0
	l.outline_modulate = outline
	l.position = pos; l.rotation.y = rot
	l.visibility_range_end = vis
	add_child(l)
	return l


func use(pos: Vector3, text: String, cb: Callable) -> Usable:
	var u := Usable.new()
	u.text = text; u.on_use = cb
	u.position = pos
	add_child(u)
	return u


## A door/drawer/locker that opens: `mover` is built by the caller; grabs sit at `spots` (local to `holder`).
func stash(label_: String, mover: Node3D, mode: String, amount: float, at: Vector3, holder: Node3D, spots: Array, n: int, kinds: Array = [], snd := "drawer") -> Stash:
	var st := Stash.new()
	st.label = label_; st.mover = mover; st.mode = mode; st.amount = amount; st.sound = snd
	st.position = at
	add_child(st)
	st.fill(holder, spots, n, kinds)
	for g in st.grabs:
		if g.kind == "note":
			g.note_id = Notes.next_house_note()
	return st


## A cupboard / fridge / locker you can see into: panels on every side but the open one (`open` = +x, -x, +z or -z).
func hollow(size: Vector3, pos: Vector3, open: Vector3, c: Color, shelves: Array = [], inner := Color(0, 0, 0, 0)) -> void:
	var t := 0.03
	var inn := inner if inner.a > 0.0 else c.lightened(0.08)
	var hx := size.x * 0.5; var hy := size.y * 0.5; var hz := size.z * 0.5
	if open != Vector3(1, 0, 0): d(Vector3(t, size.y, size.z), pos + Vector3(hx - t * 0.5, 0, 0), c)
	if open != Vector3(-1, 0, 0): d(Vector3(t, size.y, size.z), pos + Vector3(-hx + t * 0.5, 0, 0), c)
	if open != Vector3(0, 0, 1): d(Vector3(size.x, size.y, t), pos + Vector3(0, 0, hz - t * 0.5), c)
	if open != Vector3(0, 0, -1): d(Vector3(size.x, size.y, t), pos + Vector3(0, 0, -hz + t * 0.5), c)
	d(Vector3(size.x, t, size.z), pos + Vector3(0, hy - t * 0.5, 0), c)
	d(Vector3(size.x, 0.06, size.z), pos + Vector3(0, -hy + 0.03, 0), c)
	for sy in shelves:
		d(Vector3(size.x - t * 2.0, 0.025, size.z - t * 2.0), pos + Vector3(0, sy, 0), inn)
	solid(size, pos)


## A movable part (door, drawer) that isn't merged: a pivot with boxes on it.
func part(pivot_pos: Vector3, rot := 0.0) -> Node3D:
	var p := Node3D.new()
	p.position = pivot_pos; p.rotation.y = rot
	add_child(p)
	return p


func on(p: Node3D, size: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Tex.box(size)
	mi.material_override = Tex.mat(c)
	mi.position = pos
	mi.visibility_range_end = vis
	p.add_child(mi)
	return mi


## Merge all the small stuff into one mesh.
func finish() -> void:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.9
	MeshBake.bake(deco, _mat)
	for c in deco.get_children():
		if c is GeometryInstance3D:
			c.visibility_range_end = vis
