class_name Look
extends Node
## Town dressing that makes the world read better: neon on the shops that lights up after dark, burn
## barrels with real firelight, wear on the roads (cracks, oil, skids, leaves), puddles that swell
## and ripple in the rain, signs of the outbreak (barricades, tape, spray paint, abandoned stuff),
## and the wind: trees and grass sway harder in a storm, dead leaves blow past.

static var ROADS: Array = []      # [a: Vector2, b: Vector2, width] added by Landmarks._road and the like

var w: Node
var _neon: Array = []             # [material, day energy, night energy]
var _neon_lights: Array = []
var _fires: Array = []            # [light, flame node, base energy]
var _puddle_mat: ShaderMaterial
var _leaves: CPUParticles3D
var wet := 0.35
var wind := 1.0
var _t := 0.0


func build() -> void:
	_roads_list()
	_wear()
	_puddles()
	_shop_neon()
	_barrels()
	_outbreak()
	_wind_leaves()
	for cf in w.find_children("*", "Campfire", true, false):
		cf.add_child(_embers(Vector3(0, 0.4, 0), 14))


func _roads_list() -> void:
	ROADS.append([Vector2(-72, w.MAIN.y), Vector2(68, w.MAIN.y), 8.0])
	ROADS.append([Vector2(w.STREET.x - 38, w.STREET.y), Vector2(w.STREET.x + 38, w.STREET.y), 5.0])
	var half: float = w.SIZE * 0.5 - 10.0
	var x := -half
	while x < half:   # the long winding road out of town
		ROADS.append([Vector2(x, w._road_z(x)), Vector2(x + 12.0, w._road_z(x + 12.0)), 6.0])
		x += 12.0


func _y(x: float, z: float) -> float:
	return w.height_at(x, z)


# ---- road wear ------------------------------------------------------------------------------------
func _wear() -> void:
	var xs := []
	var cs := []
	for r in ROADS:
		var a: Vector2 = r[0]; var b: Vector2 = r[1]; var wd: float = r[2]
		var len := a.distance_to(b)
		var n := int(len / 7.0)
		var dir := (b - a).normalized(); var side := Vector2(-dir.y, dir.x)
		for i in n:
			if randf() < 0.35:
				continue
			var p := a + dir * randf() * len + side * randf_range(-0.45, 0.45) * wd
			var kind: int = [0, 0, 1, 1, 2, 3, 5, 6, 7][randi() % 9]
			var s := randf_range(1.2, 2.6) if kind != 6 else randf_range(2.5, 4.5)
			var basis := Basis(Vector3.UP, atan2(dir.x, dir.y) if kind == 6 else randf() * TAU).scaled(Vector3(s, 1, s))
			xs.append(Transform3D(basis, Vector3(p.x, _y(p.x, p.y) + 0.105, p.y)))
			cs.append(Color(kind / 8.0, randf_range(0.55, 0.9), 0, 0))
	# blood smears and grime near the shops, the school and the hospital doors
	for spot in [Vector2(-28, 86), Vector2(-12, 86), Vector2(4, 86), Vector2(-20, 98), Vector2(-46, 96), Vector2(-90, -10), Vector2(-60, -44)]:
		for k in 3:
			var p: Vector2 = spot + Vector2(randf_range(-4, 4), randf_range(-2, 2))
			var s := randf_range(1.0, 2.0)
			xs.append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(s, 1, s)), Vector3(p.x, _y(p.x, p.y) + 0.12, p.y)))
			cs.append(Color([4, 3, 7][k] / 8.0, randf_range(0.5, 0.8), 0, 0))
	var mesh := PlaneMesh.new(); mesh.size = Vector2.ONE
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/decal.gdshader")
	m.set_shader_parameter("atlas", load("res://assets/decals.png"))
	_multi(mesh, m, xs, cs, 70.0)


func _multi(mesh: Mesh, mat: Material, xs: Array, cs: Array, far: float) -> void:
	# split into chunks so far-away ones are culled
	var groups := {}
	for i in xs.size():
		var o: Vector3 = xs[i].origin
		var key := Vector2i(floori(o.x / 60.0), floori(o.z / 60.0))
		if not groups.has(key):
			groups[key] = []
		groups[key].append(i)
	for key in groups:
		var idx: Array = groups[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = idx.size()
		for k in idx.size():
			mm.set_instance_transform(k, xs[idx[k]])
			mm.set_instance_custom_data(k, cs[idx[k]])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = far
		w.add_child(mi)


# ---- puddles --------------------------------------------------------------------------------------
func _puddles() -> void:
	var xs := []
	var cs := []
	for r in ROADS:
		var a: Vector2 = r[0]; var b: Vector2 = r[1]; var wd: float = r[2]
		var len := a.distance_to(b)
		var dir := (b - a).normalized(); var side := Vector2(-dir.y, dir.x)
		for i in int(len / 16.0):
			if randf() < 0.4:
				continue
			var p := a + dir * randf() * len + side * randf_range(-0.4, 0.4) * wd
			var s := randf_range(1.6, 3.6)
			xs.append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(s, 1, s * randf_range(0.6, 1.0))), Vector3(p.x, _y(p.x, p.y) + 0.115, p.y)))
			cs.append(Color(randf(), 0, 0, 0))
	var mesh := PlaneMesh.new(); mesh.size = Vector2.ONE
	_puddle_mat = ShaderMaterial.new(); _puddle_mat.shader = load("res://shaders/puddle.gdshader")
	_multi(mesh, _puddle_mat, xs, cs, 60.0)


# ---- neon ---------------------------------------------------------------------------------------
func _shop_neon() -> void:
	for h in w.get_children():
		if not (h is House) or not h.store:
			continue
		var hz: float = h.D * 0.5
		var col: Color = Color.from_hsv(h.band.h, 0.85, 1.0)
		var top: float = House.WALL_H - 0.35
		for dy in [0.29, -0.29]:   # neon tubes above and below the name band
			_neon_tube(h, Vector3(h.W - 0.2, 0.05, 0.05), Vector3(0, top + dy, hz + 0.2), col)
		for sx in [-1.0, 1.0]:
			_neon_tube(h, Vector3(0.05, 0.58, 0.05), Vector3(sx * (h.W * 0.5 - 0.1), top, hz + 0.2), col)
		# OPEN sign in the window (they never switched it off)
		var open := Label3D.new(); open.text = "OPEN"; open.font_size = 48; open.pixel_size = 0.005; open.outline_size = 6
		open.modulate = Color("ff5050"); open.outline_modulate = Color("ff2020", 0.5)
		open.position = Vector3(-h.W * 0.3, 1.75, hz + 0.16); open.shaded = false
		open.visibility_range_end = 70.0
		h.add_child(open)
		_neon.append([open, -1.0, -1.0])
		var l := OmniLight3D.new(); l.light_color = col; l.omni_range = 7.0; l.light_energy = 0.0
		l.position = Vector3(0, top, hz + 1.4)
		l.distance_fade_enabled = true; l.distance_fade_begin = 45.0; l.distance_fade_length = 15.0
		h.add_child(l)
		_neon_lights.append(l)


func _neon_tube(parent: Node3D, size: Vector3, pos: Vector3, col: Color) -> void:
	var mi := MeshInstance3D.new(); mi.mesh = Tex.box(size); mi.position = pos
	var m := StandardMaterial3D.new(); m.albedo_color = col; m.emission_enabled = true; m.emission = col
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 120.0
	parent.add_child(mi)
	_neon.append([m, 0.6, 3.2])


# ---- fire -----------------------------------------------------------------------------------------
func _barrels() -> void:
	for p in [Vector2(-8, 97.5), Vector2(w.GAS.x + 7, w.GAS.y + 5), Vector2(51, 50), Vector2(-56, -40), Vector2(30, 86.5)]:
		var root := Node3D.new()
		w.add_child(root)
		root.global_position = Vector3(p.x, _y(p.x, p.y), p.y)
		var drum := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.32; cm.bottom_radius = 0.32; cm.height = 0.9; cm.radial_segments = 10
		drum.mesh = cm; drum.position.y = 0.45
		drum.material_override = Tex.mat(Color("5a3a24"))
		root.add_child(drum)
		var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = 0.34; sh.height = 0.9
		cs.shape = sh; cs.position.y = 0.45; sb.add_child(cs); root.add_child(sb)
		var flame := Node3D.new(); flame.position.y = 0.95; root.add_child(flame)
		for i in 3:
			var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(0.5, 0.75); q.mesh = qm
			var fm := StandardMaterial3D.new(); fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			fm.albedo_color = [Color("ffb040"), Color("ff7020"), Color("ffe080")][i]; fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			fm.albedo_color.a = 0.85; fm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
			fm.albedo_texture = _flame_tex()
			q.material_override = fm; q.position = Vector3(randf_range(-0.08, 0.08), 0.1 + i * 0.05, 0); q.scale = Vector3.ONE * (1.0 - i * 0.25)
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			flame.add_child(q)
		root.add_child(_embers(Vector3(0, 1.1, 0), 12))
		var l := OmniLight3D.new(); l.light_color = Color("ff8a3a"); l.omni_range = 9.0; l.light_energy = 1.6; l.position.y = 1.5
		l.distance_fade_enabled = true; l.distance_fade_begin = 55.0; l.distance_fade_length = 15.0
		root.add_child(l)
		_fires.append([l, flame, 1.6])
		var snd := AudioStreamPlayer3D.new(); snd.stream = Sfx.looped("fire")
		if snd.stream:
			snd.volume_db = -14.0; snd.max_distance = 12.0; snd.autoplay = true
			root.add_child(snd)


static var _ftex: Texture2D
func _flame_tex() -> Texture2D:
	if _ftex:
		return _ftex
	var im := Image.create(32, 48, false, Image.FORMAT_RGBA8)
	for y in 48:
		for x in 32:
			var u := (x - 15.5) / 16.0
			var v := y / 47.0                       # 0 top .. 1 bottom
			var wdt := 0.15 + 0.85 * pow(v, 0.7)
			var a := clampf(1.0 - absf(u) / wdt, 0.0, 1.0) * clampf(v * 3.0, 0.0, 1.0) * clampf((1.0 - v) * 6.0, 0.0, 1.0)
			im.set_pixel(x, y, Color(1, 1, 1, a * a))
	_ftex = ImageTexture.create_from_image(im)
	return _ftex


func _embers(at: Vector3, n: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n; p.lifetime = 1.8; p.position = at
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = 0.25
	p.direction = Vector3.UP; p.spread = 25.0; p.initial_velocity_min = 0.6; p.initial_velocity_max = 1.6
	p.gravity = Vector3(0.3, 0.4, 0)
	p.scale_amount_min = 0.5; p.scale_amount_max = 1.0
	var bm := BoxMesh.new(); bm.size = Vector3(0.03, 0.03, 0.03)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("ffb050"); m.emission_enabled = true; m.emission = Color("ff8a30"); m.emission_energy_multiplier = 3.0
	bm.material = m
	p.mesh = bm
	p.visibility_range_end = 50.0
	return p


# ---- signs of the outbreak --------------------------------------------------------------------
func _outbreak() -> void:
	var b := Bld.new()
	w.add_child(b)
	b.global_position = Vector3(64, _y(64, w.MAIN.y), w.MAIN.y)
	# a police line across the east end of Main Street: sawhorses, tape, cones, a sign
	for i in 4:
		var z := -3.3 + i * 2.2
		b.box(Vector3(0.12, 0.9, 0.12), Vector3(0, 0.45, z - 0.7), Color("e8e0d0"))
		b.box(Vector3(0.12, 0.9, 0.12), Vector3(0, 0.45, z + 0.7), Color("e8e0d0"))
		for k in 4:
			b.d(Vector3(0.14, 0.22, 0.4), Vector3(0, 0.82, z - 0.6 + k * 0.4), Color("e03020") if k % 2 == 0 else Color("f8f4ec"), true)
	b.d(Vector3(0.02, 0.06, 9.5), Vector3(0.3, 1.05, 0), Color("f0d020"))       # tape
	b.d(Vector3(0.02, 0.06, 9.5), Vector3(-0.3, 0.6, 0), Color("f0d020"), false, 0.0, 0.05)
	for i in 5:
		var c := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.03; cm.bottom_radius = 0.16; cm.height = 0.5; cm.radial_segments = 8
		c.mesh = cm; c.position = Vector3(-1.4 - randf() * 1.2, 0.25, -3.5 + i * 1.8)
		c.material_override = Tex.mat(Color("f06a10"))
		if i == 3:
			c.rotation.z = PI * 0.5; c.position.y = 0.16
		b.add_child(c)
	b.box(Vector3(0.1, 1.3, 1.6), Vector3(-0.6, 1.4, 3.8), Color("f8f4ec"), true)
	b.label("QUARANTINE ZONE\nDO NOT CROSS", Vector3(-0.66, 1.45, 3.8), -PI * 0.5, 0.0035, Color("c01818"), Color(0, 0, 0, 0), 48)
	for i in 6:   # sandbags
		b.d(Vector3(0.5, 0.25, 0.8), Vector3(1.0, 0.13 + (i / 3) * 0.25, -1.0 + (i % 3) * 0.8), Color("8a7a58"), true)
	b.finish()
	# spray paint on walls the survivors left behind
	var msgs := [["THEY HEAR YOU", Color("e02020")], ["NO WATER HERE", Color("f0f0e8")], ["STAY INSIDE", Color("40a0ff")],
		["TURN BACK", Color("e02020")], ["CAMP ON HILL ->", Color("f0d020")], ["DONT GO IN", Color("f0f0e8")]]
	var k := 0
	for h in w.get_children():
		if not (h is House) or k >= msgs.size():
			continue
		if not h.store and randf() < 0.6:
			continue
		var sp := Label3D.new()
		sp.text = msgs[k][0]; sp.font = load("res://assets/fonts/Creepster-Regular.ttf"); sp.font_size = 64
		sp.pixel_size = 0.006; sp.modulate = msgs[k][1]; sp.modulate.a = 0.85; sp.outline_size = 0
		sp.position = Vector3(h.W * 0.5 + 0.13, 1.5, randf_range(-1.0, 1.0)); sp.rotation.y = PI * 0.5
		sp.rotation.z = randf_range(-0.08, 0.08)
		sp.double_sided = false
		sp.visibility_range_end = 60.0
		h.add_child(sp)
		k += 1
	# abandoned bags, suitcases and paper along Main Street - people ran
	var junk := Bld.new()
	w.add_child(junk)
	junk.global_position = Vector3(0, _y(0, w.MAIN.y), w.MAIN.y)
	for i in 26:
		var x := randf_range(-60, 50)
		var z := randf_range(-5.5, 5.5)
		var r := randf()
		if r < 0.25:
			junk.d(Vector3(0.6, 0.4, 0.22), Vector3(x, 0.32, z), [Color("2a3a6a"), Color("6a2a2a"), Color("2a2a2a"), Color("6a5a3a")][randi() % 4], true, randf() * TAU)
		elif r < 0.45:
			junk.d(Vector3(0.4, 0.3, 0.25), Vector3(x, 0.27, z), [Color("4a6a3a"), Color("8a3a6a"), Color("3a5a8a")][randi() % 3], false, randf() * TAU)
		else:
			junk.d(Vector3(0.28, 0.005, 0.36), Vector3(x, 0.135, z), Color("e8e4d8"), false, randf() * TAU)
	junk.finish()
	# "EVACUATION ROUTE" signs pointing to the bridge
	for p in [Vector2(40, 86.5), Vector2(-40, 86.5), Vector2(62, 52)]:
		var sb := Bld.new()
		w.add_child(sb)
		sb.global_position = Vector3(p.x, _y(p.x, p.y), p.y)
		sb.box(Vector3(0.08, 2.4, 0.08), Vector3(0, 1.2, 0), Color("8a8a8a"))
		sb.d(Vector3(1.4, 0.45, 0.04), Vector3(0, 2.2, 0.05), Color("1a5aa8"))
		sb.label("EVACUATION\nROUTE  >", Vector3(0, 2.2, 0.08), 0.0, 0.0028, Color("f8f8f8"), Color(0, 0, 0, 0), 40)
		sb.finish()


# ---- wind -----------------------------------------------------------------------------------------
func _wind_leaves() -> void:
	_leaves = CPUParticles3D.new()
	_leaves.amount = 36; _leaves.lifetime = 5.0
	_leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; _leaves.emission_box_extents = Vector3(14, 3, 14)
	_leaves.direction = Vector3(1, 0.1, 0.3); _leaves.spread = 25.0
	_leaves.initial_velocity_min = 1.5; _leaves.initial_velocity_max = 3.0
	_leaves.gravity = Vector3(0, -0.5, 0)
	_leaves.angular_velocity_min = -200; _leaves.angular_velocity_max = 200
	_leaves.local_coords = false
	_leaves.scale_amount_min = 0.7; _leaves.scale_amount_max = 1.3
	var qm := QuadMesh.new(); qm.size = Vector2(0.07, 0.05)
	var m := StandardMaterial3D.new(); m.albedo_color = Color("8a5a28"); m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	qm.material = m
	_leaves.mesh = qm
	_leaves.color_ramp = null
	_leaves.hue_variation_min = -0.05; _leaves.hue_variation_max = 0.05
	w.add_child(_leaves)


func _process(delta: float) -> void:
	_t += delta
	var dn = w.get("daynight")
	var nk: float = dn.night_k if dn else 0.0
	# neon: soft by day, bright and buzzing at night
	for n in _neon:
		if n[0] is StandardMaterial3D:
			(n[0] as StandardMaterial3D).emission_energy_multiplier = lerpf(n[1], n[2], nk)
		elif n[0] is Label3D:
			(n[0] as Label3D).modulate.a = lerpf(0.55, 1.0, nk) * (0.4 if fmod(_t * 7.3, 11.0) < 0.15 else 1.0)
	for l in _neon_lights:
		(l as OmniLight3D).light_energy = 1.4 * nk
		(l as OmniLight3D).visible = nk > 0.05
	# fire flicker
	for f in _fires:
		var e: float = f[2] * (0.85 + sin(_t * 13.0 + f[2]) * 0.1 + sin(_t * 29.0) * 0.06 + randf() * 0.05)
		(f[0] as OmniLight3D).light_energy = e * (1.0 + nk * 0.6)
		(f[1] as Node3D).scale = Vector3(1.0, 1.0 + sin(_t * 17.0) * 0.12, 1.0)
	# wet ground: rain fills the puddles, they dry out slowly afterwards
	wet = clampf(wet + (Game.raining * 0.04 - 0.004) * delta, 0.3, 1.0)
	if _puddle_mat and dn:
		_puddle_mat.set_shader_parameter("wet", wet)
		_puddle_mat.set_shader_parameter("rain", Game.raining)
		var sky: ShaderMaterial = w.sky_mat
		var hc = sky.get_shader_parameter("hor_col") if sky else null
		if hc is Color:
			_puddle_mat.set_shader_parameter("sky_col", hc)
	# wind: stronger with weather; trees, grass and the leaves all follow it
	var we = w.get("weather")
	var want := 1.0
	if we:
		want = {"clear": 1.0, "cloudy": 1.4, "rain": 1.9, "storm": 3.0, "fog": 0.5}.get(we.state, 1.0)
	want *= 1.0 + 0.25 * sin(_t * 0.37) * sin(_t * 0.13)      # gusts
	wind = move_toward(wind, want, delta * 0.4)
	if w.pine_mat:
		w.pine_mat.set_shader_parameter("wind", wind)
	if w.grass_node and w.grass_node.get("_mat"):
		w.grass_node._mat.set_shader_parameter("wind", wind)
	var cam := get_viewport().get_camera_3d()
	if cam and _leaves:
		_leaves.global_position = cam.global_position + Vector3(-6, 1.5, 0)
		_leaves.emitting = not Game.indoors and Game.fog < 0.5
		_leaves.speed_scale = 0.6 + wind * 0.4
