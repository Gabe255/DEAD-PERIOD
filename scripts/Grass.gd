class_name Grass
extends Node3D
## Real grass: clumps of blades that sway in the wind, grown in 12 m chunks around the player
## (one MultiMesh = one draw call per chunk) and faded out at the edge so they never pop in.
## Only on open ground: not on roads, paths, town lots or under buildings (those spots are flattened).

const CHUNK := 12.0
var radius := 26.0
var per_chunk := 280
var world: Node
var player: Node3D
var _chunks := {}          # Vector2i -> MultiMeshInstance3D
var _mesh: ArrayMesh
var _mat: ShaderMaterial
var _queue: Array = []


func _ready() -> void:
	radius = float(Game.gq("grass_r")); per_chunk = int(Game.gq("grass_n"))
	_mesh = _clump()
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/grass.gdshader")
	_mat.set_shader_parameter("fade_end", radius - 2.0)


## Three crossed bent blades per clump, darker at the root.
func _clump() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	for b in 5:
		var a := b * TAU / 5.0 + rng.randf() * 0.5
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x) * 0.035
		var off := d * rng.randf_range(0.0, 0.12)
		var h := rng.randf_range(0.32, 0.55)
		var lean := d * rng.randf_range(0.06, 0.16)
		var p0 := off - side; var p1 := off + side
		var pm0 := off - side * 0.6 + Vector3(0, h * 0.55, 0) + lean * 0.4
		var pm1 := off + side * 0.6 + Vector3(0, h * 0.55, 0) + lean * 0.4
		var tip := off + Vector3(0, h, 0) + lean
		var base := Color(0.27, 0.37, 0.17, 0.0); var mid := Color(0.32, 0.44, 0.2, 0.55); var top := Color(0.44, 0.54, 0.27, 1.0)
		for tri in [[p0, base, p1, base, pm1, mid], [p0, base, pm1, mid, pm0, mid], [pm0, mid, pm1, mid, tip, top]]:
			for k in 3:
				st.set_uv(Vector2.ZERO)
				st.set_color(tri[k * 2 + 1])
				st.set_normal(Vector3.UP)    # lit like the ground under it, so it blends in
				st.add_vertex(tri[k * 2])
	# a flower on a stem: hidden (squashed to nothing) unless this clump's custom data says it flowers
	var stem_s := Vector3(0.012, 0, 0)
	var fh := 0.42
	var sc := Color(0.3, 0.45, 0.2, 0.5)
	for v in [Vector3.ZERO - stem_s, Vector3.ZERO + stem_s, Vector3(0.03, fh, 0) + stem_s, Vector3.ZERO - stem_s, Vector3(0.03, fh, 0) + stem_s, Vector3(0.03, fh, 0) - stem_s]:
		st.set_uv(Vector2(1, 0)); st.set_color(sc); st.set_normal(Vector3.UP); st.add_vertex(v)
	var head := Vector3(0.03, fh, 0)
	for i in 5:
		var a := i * TAU / 5.0
		var pa := head + Vector3(cos(a - 0.45), 0.02, sin(a - 0.45)) * 0.09
		var pb := head + Vector3(cos(a), 0.04, sin(a)) * 0.16
		var pc := head + Vector3(cos(a + 0.45), 0.02, sin(a + 0.45)) * 0.09
		for v in [head, pa, pb, head, pb, pc]:
			st.set_uv(Vector2(1, 1)); st.set_color(Color(1, 1, 1, 0.6)); st.set_normal(Vector3.UP); st.add_vertex(v)
	return st.commit()


const PETALS := [Color("f4f0e8"), Color("f0d040"), Color("9a6ad0"), Color("e88aa8"), Color("e8603a")]


func _process(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
		return
	var p := player.global_position
	var cx := int(floor(p.x / CHUNK)); var cz := int(floor(p.z / CHUNK))
	var r := int(ceil(radius / CHUNK))
	var want := {}
	for j in range(-r, r + 1):
		for i in range(-r, r + 1):
			var k := Vector2i(cx + i, cz + j)
			var centre := Vector2((k.x + 0.5) * CHUNK, (k.y + 0.5) * CHUNK)
			if centre.distance_to(Vector2(p.x, p.z)) < radius + CHUNK * 0.71:
				want[k] = true
				if not _chunks.has(k) and not _queue.has(k):
					_queue.append(k)
	for k in _chunks.keys():
		if not want.has(k):
			_chunks[k].queue_free()
			_chunks.erase(k)
	_queue = _queue.filter(func(k): return want.has(k))
	if not _queue.is_empty():     # one new chunk per frame: no hitch
		var k: Vector2i = _queue.pop_front()
		_chunks[k] = _grow(k)


func _grow(k: Vector2i) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(k)
	var xf: Array = []
	for n in per_chunk:
		var x := (k.x + rng.randf()) * CHUNK
		var z := (k.y + rng.randf()) * CHUNK
		if world._near_flat(x, z, 1.0) or _on_trail(x, z):
			continue
		var y: float = Trails.ground_y(world, x, z)
		var s := rng.randf_range(0.7, 1.35)
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.3), s)), Vector3(x, y - 0.02, z))
		xf.append(t)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _mesh
	mm.instance_count = xf.size()
	var patch := rng.randf() < 0.45          # some chunks have a patch of wildflowers
	var pc: Color = PETALS[rng.randi() % PETALS.size()]
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		var bloom := rng.randf() < (0.3 if patch else 0.06)
		var c: Color = pc if rng.randf() < 0.7 else PETALS[rng.randi() % PETALS.size()]
		c.a = 1.0 if bloom else 0.0
		mm.set_instance_custom_data(i, c)
		mm.set_instance_color(i, Color.WHITE)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _on_trail(x: float, z: float) -> bool:
	var q := Vector2(x, z)
	for l in Trails.lines:
		var a: Vector2 = l[0]; var b: Vector2 = l[l.size() - 1]
		if q.distance_to(Geometry2D.get_closest_point_to_segment(q, a, b)) > 6.0:
			continue
		for i in range(0, l.size() - 1):
			if q.distance_to(Geometry2D.get_closest_point_to_segment(q, l[i], l[i + 1])) < 1.6:
				return true
	return false


## Graphics setting changed: new radius/density, regrow every chunk.
func requality() -> void:
	radius = float(Game.gq("grass_r")); per_chunk = int(Game.gq("grass_n"))
	if _mat:
		_mat.set_shader_parameter("fade_end", radius - 2.0)
	for k in _chunks.keys():
		_chunks[k].queue_free()
	_chunks.clear(); _queue.clear()
