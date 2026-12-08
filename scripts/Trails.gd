class_name Trails
## Worn dirt footpaths between places off the roads: camp, the news van, the ranger shack, the gas
## station, the farm, the lake, the park, the school. All of them are ONE mesh (one draw call) laid
## on the ground, and they show on the minimap.

static var lines: Array = []    # each a PackedVector2Array, for the minimap

const LINKS := [
	[Vector2(0, -6), Vector2(0, -46)],          # camp -> news van
	[Vector2(0, -46), Vector2(44, -100)],       # news van -> ranger shack
	[Vector2(44, -100), Vector2(40, -134)],     # ranger shack -> birch lake
	[Vector2(-6, -4), Vector2(-30, -60)],       # camp -> gas station
	[Vector2(-34, -70), Vector2(-132, -112)],   # gas station -> farm
	[Vector2(6, 4), Vector2(60, 40)],           # camp -> maple street
	[Vector2(-8, 6), Vector2(-40, 84)],         # camp -> main street
	[Vector2(-96, 80), Vector2(-140, 56)],      # school -> pine hollow
]


static func build(w: Node) -> void:
	lines.clear()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new(); rng.seed = 404
	for l in LINKS:
		var a: Vector2 = l[0]; var b: Vector2 = l[1]
		var dir := (b - a).normalized(); var side := Vector2(-dir.y, dir.x)
		var n := int(a.distance_to(b) / 2.0)
		var ph := rng.randf() * TAU
		var pts := PackedVector2Array()
		for i in n + 1:
			var t := float(i) / n
			var wob := sin(t * PI) * (sin(t * 7.0 + ph) * 3.0 + sin(t * 17.0 + ph * 2.0) * 0.8)   # wanders, ends pinned
			pts.append(a.lerp(b, t) + side * wob)
		lines.append(pts)
		for i in pts.size() - 1:
			var p0 := pts[i]; var p1 := pts[i + 1]
			var d := (p1 - p0).normalized(); var s := Vector2(-d.y, d.x)
			var w0 := 1.1 + 0.3 * sin(i * 0.9 + ph); var w1 := 1.1 + 0.3 * sin((i + 1) * 0.9 + ph)
			var q := [p0 + s * w0, p0 - s * w0, p1 - s * w1, p1 + s * w1]
			var v := []
			for c in q:
				v.append(Vector3(c.x, ground_y(w, c.x, c.y) + 0.06, c.y))
			var col := Color("4e3e2a").lerp(Color("5c4a34"), rng.randf())
			for tri in [[0, 1, 2], [0, 2, 3]]:
				for k in tri:
					st.set_color(col)
					st.set_normal(Vector3.UP)
					st.add_vertex(v[k])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	Tex.apply(m, "rock", 0.6)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(mi)


## The height of the ground MESH (2 m triangles) at x, z, not the smooth height function: so flat
## things laid on it don't sink into the bumps.
static func ground_y(w: Node, x: float, z: float) -> float:
	var half: float = w.SIZE * 0.5
	var stp: float = w.STEP
	var fx := (x + half) / stp; var fz := (z + half) / stp
	var i := floorf(fx); var j := floorf(fz)
	var u := fx - i; var v := fz - j
	var x0 := -half + i * stp; var z0 := -half + j * stp
	var h00: float = w.height_at(x0, z0)
	var h10: float = w.height_at(x0 + stp, z0)
	var h11: float = w.height_at(x0 + stp, z0 + stp)
	var h01: float = w.height_at(x0, z0 + stp)
	# the quad is split along the (0,0)-(1,1) diagonal
	if u >= v:
		return h00 + (h10 - h00) * u + (h11 - h10) * v
	return h00 + (h11 - h01) * u + (h01 - h00) * v
