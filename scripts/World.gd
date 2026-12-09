extends Node3D
## DEAD PERIOD: Hollowbrook on Day 1. You start outside the high school on Main Street (downtown),
## help who you can, get Bella from home on Maple Street, then make it to Ray's camp in the woods.
## Around the camp: the highway, two places to search for radio parts, and zombies wandering in.

const SIZE := 420.0
const MORE := 1.8   # how much more scenery than the old 260 m map (it has ~2.6x the ground)
const STEP := 2.0
## Where the radio parts are: a crashed news van and a ranger shack. A few zombies hang around each.
const PART_SPOTS := [
	{"title": "NEWS VAN", "pos": Vector2(0, -46), "r": 13.0, "crowd": [["walker", 4], ["runner", 1]]},
	{"title": "RANGER SHACK", "pos": Vector2(44, -100), "r": 15.0, "crowd": [["walker", 4], ["runner", 2], ["tank", 1]]},
]
const ARENAS := PART_SPOTS
const ROAD_Z := -78.0
## Maple Street: a little neighborhood east of camp with houses you can break into.
const STREET := Vector2(66, 46)
const HOUSE_X := [42.0, 58.0, 74.0, 90.0]

var noise := FastNoiseLite.new()
var detail := FastNoiseLite.new()
var player: Player
var quest := -3           # -3 get home, -2 find Bella, -1 get to camp, 0 talk to Ray, 2 radio parts, 3 bring them back, 4 build
var kills := 0
var banter: Node
var daynight: Node
var music: MusicDirector
var story: Story2
var memories: Memories
var build: BuildMode
var arcade: Arcade
var camp: CampLife
var favors: Favors
var look: Look
var weather: Node
var horde: Node
var env: Environment
var sky_mat: ShaderMaterial
var pine_mat: ShaderMaterial
var grass_node: Node
var sun: DirectionalLight3D
var _spawn_t := 3.0
var _flatten: Array = []      # [Vector2 center, radius, height]
var trees: Array = []
var rocks: Array = []
var bushes: Array = []
const CREW_SPOTS := {"ray": Vector2(-3.5, 3.0)}
const GAS := Vector2(-30, -66)
## Downtown: Main Street runs east from the high school.
const MAIN := Vector2(0, 92)
const START := Vector2(-42, 92)
var can_spot := Vector3.ZERO       # tutorial cans sit on a wrecked car's hood
var can_side := Vector3(0, 0, 1)
var home: House
var bella: Bella3D
var _runners: Array = []           # people running for their lives: [rig, velocity, time left]


func _ready() -> void:
	randomize()
	Look.ROADS.clear()
	noise.seed = 7
	noise.frequency = 0.012
	noise.fractal_octaves = 3
	detail.seed = 31
	detail.frequency = 0.08
	_flatten = [[Vector2(0, 0), 14.0, 0.0]]
	_flatten.append([GAS, 14.0, _raw_height(GAS.x, GAS.y) * 0.5])
	var dh := _raw_height(MAIN.x, MAIN.y) * 0.4
	for x in range(-74, 72, 8):
		_flatten.append([Vector2(x, MAIN.y), 17.0, dh])
	for a in ARENAS:
		_flatten.append([a["pos"], a["r"] + 4.0, _raw_height(a["pos"].x, a["pos"].y) * 0.4])
	var sh := _raw_height(STREET.x, STREET.y) * 0.4
	for x in range(int(STREET.x) - 34, int(STREET.x) + 36, 8):
		_flatten.append([Vector2(x, STREET.y), 9.0, sh])
	for hx in HOUSE_X:
		_flatten.append([Vector2(hx, STREET.y - 12.0), 8.0, sh])
		_flatten.append([Vector2(hx, STREET.y + 12.0), 8.0, sh])
	Outskirts.flatten(self)
	Landmarks.flatten(self)
	Story2.flatten(self)
	_flatten.append([Arcade.AT, 10.0, _raw_height(MAIN.x, MAIN.y) * 0.4])
	_environment()
	_terrain()
	_props()
	_camp()
	_road()
	_gas_station(GAS)
	player = Player.new()
	add_child(player)
	player.global_position = Vector3(START.x, height_at(START.x, START.y) + 0.2, START.y)
	player.spawn_point = player.global_position
	player.yaw = -PI * 0.5      # looking east down Main Street
	add_child(load("res://scripts/Viewmodel.gd").new())
	banter = load("res://scripts/Banter.gd").new()
	add_child(banter)
	music = MusicDirector.new()
	music.world = self
	add_child(music)
	add_child(load("res://scripts/PauseMenu.gd").new())
	add_child(load("res://scripts/Backpack.gd").new())
	add_child(load("res://scripts/TouchControls.gd").new())
	var hud: Node = load("res://scripts/HUD.gd").new()
	hud.player = player
	add_child(hud)
	for a in PART_SPOTS:
		_part_spot(a)
	_maple_street()
	_downtown()
	Outskirts.build(self)
	Landmarks.build(self)
	Clutter.build(self)
	story = Story2.new()
	story.w = self
	add_child(story)
	story.build()
	memories = Memories.new()
	memories.w = self
	add_child(memories)
	memories.build()
	build = BuildMode.new()
	build.w = self
	add_child(build)
	var post := Post.new()
	post.w = self
	add_child(post)
	arcade = Arcade.new()
	arcade.w = self
	add_child(arcade)
	arcade.build()
	look = Look.new()
	look.w = self
	add_child(look)
	look.build()
	daynight = load("res://scripts/DayNight.gd").new()
	daynight.env = env; daynight.sky = sky_mat; daynight.sun = sun
	add_child(daynight)
	weather = load("res://scripts/Weather.gd").new()
	weather.env = env; weather.sun = sun; weather.sky = sky_mat
	add_child(weather)
	daynight.f = 0.3     # early afternoon: school let out after 5th period
	horde = load("res://scripts/Horde.gd").new()
	horde.world = self; horde.dn = daynight
	add_child(horde)
	_camp_fence()
	_supply_crate()
	camp = CampLife.new(); camp.w = self; add_child(camp); camp.build()
	favors = Favors.new(); favors.w = self; add_child(favors)
	for k in CREW_SPOTS:
		var c := Crew.new()
		c.id = k
		var cp: Vector2 = CREW_SPOTS[k]
		add_child(c)
		c.global_position = Vector3(cp.x, height_at(cp.x, cp.y) + 0.3, cp.y)
		c.hold_pos = c.global_position
	# the crew got out of school with you: they're already following
	var offs := [Vector3(-2, 0, 2), Vector3(-2, 0, -2), Vector3(-3.5, 0, 0)]
	var ids := ["jordan", "mina", "anna"]
	for i in 3:
		var c := Crew.new()
		c.id = ids[i]
		add_child(c)
		var cp3: Vector3 = player.global_position + offs[i]
		c.global_position = Vector3(cp3.x, height_at(cp3.x, cp3.z) + 0.3, cp3.z)
		c.start_joined()
	# guns to find: shotgun in the gas station, the AR by a crashed police cruiser out east
	var gs: Vector2 = GAS
	Loot.place(self, Vector3(gs.x + 4.0, height_at(gs.x + 4.0, gs.y + 3.0) + 0.05, gs.y + 3.0), "gun:shotgun")
	_police_car(Vector2(92, -30))
	Loot.place(self, Vector3(94.5, height_at(94.5, -28.0) + 0.05, -28.0), "gun:ar")
	# supply boxes scattered around (more on easy)
	var placed_boxes := 0
	while placed_boxes < int(26 * MORE * Game.loot_mult()):
		var bx := randf_range(-SIZE * 0.42, SIZE * 0.42)
		var bz := randf_range(-SIZE * 0.42, SIZE * 0.42)
		if Vector2(bx, bz).length() < 12.0 or absf(bz - MAIN.y) < 10.0:
			continue
		Loot.place(self, Vector3(bx, height_at(bx, bz), bz), "box")
		placed_boxes += 1
	Loot.place(self, Vector3(3.5, height_at(3.5, -3.0), -3.0), "box")   # one waiting at camp
	var start_box := Loot.place(self, Vector3(START.x + 6.0, height_at(START.x + 6.0, START.y - 4.0), START.y - 4.0), "box")
	if Game.setting("tutorial", 1.0) > 0.5 and not Engine.has_meta("autoplay") and Game.resume == null:
		var tut: Node = load("res://scripts/Tutorial.gd").new()
		tut.world = self; tut.player = player; tut.box = start_box
		add_child(tut)
	Trails.build(self)
	Minimap.take_area_labels(self)
	var grass := Grass.new(); grass.world = self; add_child(grass); grass_node = grass
	print("perf: culled ", Perf.cull(self), " meshes by distance")
	Game.loading(false)
	daynight.dawn.connect(func(d: int):
		if d - 1 > Game.days_best:
			Game.days_best = d - 1
			Game.save_progress()
		Game.stat("days", 1)
		Game.journal_day(d - 1)
		_save_t = minf(_save_t, 4.0)
		Game.toast.emit("Survived day %d   (best: %d)" % [d - 1, Game.days_best]))
	Game.inventory["ammo"] = 24
	Game.inventory["fruit"] = 1
	if Game.resume != null:
		SaveGame.apply(self)
		_last_q = quest
		return
	if not Game.tutorial:
		Game.toast.emit("Main Street. Get home to Bella on Maple Street - help who you can on the way.")


# ---- terrain --------------------------------------------------------------------------------
func _raw_height(x: float, z: float) -> float:
	var h := noise.get_noise_2d(x, z) * 9.0 + detail.get_noise_2d(x, z) * 0.6
	var edge := maxf(absf(x), absf(z)) / (SIZE * 0.5)
	h += smoothstep(0.75, 1.0, edge) * 22.0     # hills ringing the map
	return h


func height_at(x: float, z: float) -> float:
	var h := _raw_height(x, z)
	for f in _flatten:
		var d := Vector2(x, z).distance_to(f[0])
		var k := 1.0 - smoothstep(f[1] * 0.75, f[1] * 1.35, d)
		h = lerpf(h, f[2], k)
	var rd := absf(z - _road_z(x))
	h = lerpf(h, _raw_height(x, _road_z(x)) * 0.35, 1.0 - smoothstep(4.0, 9.0, rd))
	return h


func _road_z(x: float) -> float:
	return ROAD_Z + sin(x * 0.02) * 10.0


func _terrain() -> void:
	var n := int(SIZE / STEP) + 1
	var half := SIZE * 0.5
	var heights := PackedFloat32Array()
	heights.resize(n * n)
	for j in n:
		for i in n:
			heights[j * n + i] = height_at(-half + i * STEP, -half + j * STEP)
	var tools := {}   # one mesh per ~70 m square so off-screen ground isn't drawn
	var cq := int(CHUNK / STEP)
	var grass_a := Color("3d5a2c")
	var grass_b := Color("4a6432")
	var moss := Color("5a6a34")
	var dirt := Color("5a4632")
	# smooth ground: one normal and one colour per grid point, shared by every triangle that touches it
	var vnrm := PackedVector3Array(); vnrm.resize(n * n)
	var vcol := PackedColorArray(); vcol.resize(n * n)
	for j in n:
		for i in n:
			var hl := heights[j * n + maxi(i - 1, 0)]; var hr := heights[j * n + mini(i + 1, n - 1)]
			var hd := heights[maxi(j - 1, 0) * n + i]; var hu := heights[mini(j + 1, n - 1) * n + i]
			var nrm := Vector3(hl - hr, 2.0 * STEP, hd - hu).normalized()
			vnrm[j * n + i] = nrm
			var x := -half + i * STEP; var z := -half + j * STEP
			var t := clampf(detail.get_noise_2d(x * 0.6, z * 0.6) * 0.5 + 0.5, 0.0, 1.0)
			var col := grass_a.lerp(grass_b, t)
			col = col.lerp(moss, clampf(noise.get_noise_2d(x * 3.0, z * 3.0), 0.0, 1.0))
			col = col.lerp(dirt, clampf(detail.get_noise_2d(x * 2.3 + 90.0, z * 2.3) * 1.6 - 0.45, 0.0, 0.55))   # worn dirt patches
			col = col.lerp(Color("6a665c"), clampf((1.0 - nrm.y) * 3.0, 0.0, 0.8))
			var rd := absf(z - _road_z(x))
			if rd < 6.5:
				col = Color("34343a").lerp(dirt, smoothstep(4.0, 6.5, rd))
			if Vector2(x, z).length() < 6.0:
				col = col.lerp(dirt, 0.6)
			vcol[j * n + i] = col
	for j in n - 1:
		for i in n - 1:
			var ck := Vector2i(i / cq, j / cq)
			if not tools.has(ck):
				var nst := SurfaceTool.new()
				nst.begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[ck] = nst
			var st: SurfaceTool = tools[ck]
			var quad := []
			for o in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var ii: int = i + o.x
				var jj: int = j + o.y
				quad.append(Vector3(-half + ii * STEP, heights[jj * n + ii], -half + jj * STEP))
			for tri in [[0, 1, 2], [0, 2, 3]]:
				for vi in tri:
					var v: Vector3 = quad[vi]
					var ii: int = i + [0, 1, 1, 0][vi]
					var jj: int = j + [0, 0, 1, 1][vi]
					st.set_color(vcol[jj * n + ii])
					st.set_normal(vnrm[jj * n + ii])
					st.add_vertex(v)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/terrain.gdshader")
	m.set_shader_parameter("grass_tex", Tex.get_tex("grass"))
	m.set_shader_parameter("rock_tex", Tex.get_tex("rock"))
	for ck in tools:
		var mi := MeshInstance3D.new()
		mi.mesh = (tools[ck] as SurfaceTool).commit()
		mi.material_override = m
		mi.set_meta("ground", true)
		add_child(mi)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var hm := HeightMapShape3D.new()
	hm.map_width = n
	hm.map_depth = n
	hm.map_data = heights
	cs.shape = hm
	cs.scale = Vector3(STEP, 1.0, STEP)
	body.add_child(cs)
	add_child(body)


# ---- props ----------------------------------------------------------------------------------
func _near_flat(x: float, z: float, pad: float) -> bool:
	for f in _flatten:
		if Vector2(x, z).distance_to(f[0]) < f[1] + pad:
			return true
	return absf(z - _road_z(x)) < 8.0


## [multimesh, index, transform] for Harvest, from a chunked map.
## One layer of a pine tree: a cone whose skirt is cut into drooping branch tips, with a hollow
## underside. Vertex colours are shading only (dark under the branches, light at the top); each
## tree's own green comes from the MultiMesh colour. Same size as the old plain cone (r 1, h 1.6).
func _pine_tier() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 14
	var top := Vector3(0, 0.8, 0)
	var under := Vector3(0, -0.72, 0)
	var ring: Array = []
	for i in segs:
		var a := i * TAU / segs
		var tip := i % 2 == 0
		var r := 1.08 if tip else 0.78
		var y := -0.86 if tip else -0.62
		ring.append(Vector3(cos(a) * r, y, sin(a) * r))
	var add := func(v: Vector3, c: float) -> void:
		st.set_color(Color(c, c, c))
		st.add_vertex(v)
	for i in segs:
		var a: Vector3 = ring[i]; var b: Vector3 = ring[(i + 1) % segs]
		var ca := 0.85 if i % 2 == 0 else 0.72
		var cb := 0.85 if (i + 1) % 2 == 0 else 0.72
		add.call(top, 0.8); add.call(b, cb); add.call(a, ca)          # outside
		add.call(under, 0.45); add.call(a, ca * 0.7); add.call(b, cb * 0.7)   # underside
	st.generate_normals()
	return st.commit()


func _part(map: Array, i: int) -> Array:
	var mm: MultiMesh = map[i][0]
	var k: int = map[i][1]
	return [mm, k, mm.get_instance_transform(k)]


func _mm(mesh: Mesh, material: Material, xforms: Array, colors: Array = []) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		if mm.use_colors:
			mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = material
	add_child(mmi)
	return mm


## Same as _mm, but split into ~70 m squares so the camera only draws the squares it can see
## (one giant multimesh is always drawn whole). Returns, per instance, [its multimesh, its index there].
const CHUNK := 70.0
func _mmc(mesh: Mesh, material: Material, xforms: Array, colors: Array = [], far := 190.0) -> Array:
	var groups := {}
	for i in xforms.size():
		var o: Vector3 = (xforms[i] as Transform3D).origin
		var key := Vector2i(floori(o.x / CHUNK), floori(o.z / CHUNK))
		if not groups.has(key):
			groups[key] = []
		groups[key].append(i)
	var map := []
	map.resize(xforms.size())
	for key in groups:
		var idx: Array = groups[key]
		var xs := []
		var cs := []
		for i in idx:
			xs.append(xforms[i])
			if not colors.is_empty():
				cs.append(colors[i])
		var mm := _mm(mesh, material, xs, cs)
		var mmi: MultiMeshInstance3D = get_child(get_child_count() - 1)
		mmi.set_meta("vr0", far)
		mmi.visibility_range_end = far * float(Game.gq("draw"))
		mmi.visibility_range_end_margin = 10.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		for k in idx.size():
			map[idx[k]] = [mm, k]
	return map


func _props() -> void:
	var trunk_x := []
	var crown_x := []
	var crown_c := []
	var shroom_x := []
	var flower_x := []
	var flower_c := []
	var shroom_c := []
	var rock_x := []
	var bodies := StaticBody3D.new()
	bodies.collision_layer = 1
	add_child(bodies)
	var half := SIZE * 0.5 - 6.0
	var placed := 0
	var tries := 0
	var tree_target := int(520 * float(Game.gq("trees")) * MORE)
	while placed < tree_target and tries < 12000:
		tries += 1
		var x := randf_range(-half, half)
		var z := randf_range(-half, half)
		if _near_flat(x, z, 2.0):
			continue
		# clump trees using the noise so there are glades and thickets
		if noise.get_noise_2d(x * 2.0 + 50.0, z * 2.0) < -0.15 and randf() < 0.7:
			continue
		var y := height_at(x, z)
		var h := randf_range(7.5, 14.0)
		var tw := h * 0.06
		var alien := false
		var rec := {"pos": Vector3(x, y, z), "t": trunk_x.size(), "c": [], "r": maxf(tw * 0.9, 0.5)}
		trees.append(rec)
		trunk_x.append(Transform3D(Basis().scaled(Vector3(tw, h, tw)), Vector3(x, y + h * 0.5 - 0.3, z)))
		var layers := 3 if not alien else 2
		for l in layers:
			var cs := (1.0 - l * 0.25) * h * randf_range(0.2, 0.25)
			# canopy starts above camera height so you can see under the trees
			var cy := y + maxf(h * 0.5, 4.6) + cs * 1.05 + l * h * 0.16
			var b := Basis(Vector3.UP, randf() * TAU).scaled(Vector3(cs, cs * (1.3 if not alien else 0.6), cs))
			rec["c"].append(crown_x.size())
			crown_x.append(Transform3D(b, Vector3(x, cy, z)))
			var col := Color("2a4a24").lerp(Color("4a6028"), randf())
			crown_c.append(col)
		var cs3 := CollisionShape3D.new()
		var cyl := CylinderShape3D.new(); cyl.radius = maxf(tw * 0.6, 0.35); cyl.height = h
		cs3.shape = cyl; cs3.position = Vector3(x, y + h * 0.5, z)
		bodies.add_child(cs3)
		rec["shape"] = cs3
		placed += 1
	for i in int(700 * float(Game.gq("trees")) * MORE):
		var x := randf_range(-half, half)
		var z := randf_range(-half, half)
		if Vector2(x, z).length() < 8.0:
			continue
		var y := height_at(x, z)
		var s := randf_range(0.4, 1.2)
		shroom_x.append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(s, s, s)), Vector3(x, y, z)))
		shroom_c.append([Color("4a6a2a"), Color("5a7a30"), Color("6a7a3a"), Color("8a8040")][randi() % 4])
		if randf() < 0.35:   # a few wildflowers next to the grass
			var fx := x + randf_range(-0.6, 0.6); var fz := z + randf_range(-0.6, 0.6)
			flower_x.append(Transform3D(Basis().scaled(Vector3.ONE * randf_range(0.7, 1.1)), Vector3(fx, height_at(fx, fz) + 0.18, fz)))
			flower_c.append([Color("f0e8d0"), Color("f0c840"), Color("b890e0"), Color("e86a5a")][randi() % 4])
	for i in int(160 * MORE):
		var x := randf_range(-half, half)
		var z := randf_range(-half, half)
		if _near_flat(x, z, 0.0):
			continue
		var y := height_at(x, z)
		var s := randf_range(0.6, 2.4)
		var rrec := {"pos": Vector3(x, y, z), "i": rock_x.size(), "r": s * 0.8, "big": s > 1.0}
		rocks.append(rrec)
		rock_x.append(Transform3D(Basis.from_euler(Vector3(randf(), randf() * TAU, randf())).scaled(Vector3(s * 1.3, s * 0.8, s)), Vector3(x, y + s * 0.2, z)))
		if s > 1.4:
			var rc := CollisionShape3D.new()
			var sp := SphereShape3D.new(); sp.radius = s * 0.8
			rc.shape = sp; rc.position = Vector3(x, y + s * 0.2, z)
			bodies.add_child(rc)
			rrec["shape"] = rc
	var bush_x := []
	var bush_c := []
	for i in int(240 * MORE):
		var x := randf_range(-half, half)
		var z := randf_range(-half, half)
		if Vector2(x, z).length() < 6.0 or absf(z - _road_z(x)) < 5.0:
			continue
		var y := height_at(x, z)
		var fruit := randf() < 0.3
		var bs := randf_range(0.5, 0.8)
		bushes.append({"pos": Vector3(x, y, z), "i": bush_x.size(), "fruit": fruit})
		bush_x.append(Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(bs * 1.3, bs * 0.8, bs * 1.3)), Vector3(x, y + bs * 0.3, z)))
		bush_c.append(Color("2e5a26").lerp(Color("44602a"), randf()) if not fruit else Color("3a5a24"))
	var trunk := CylinderMesh.new(); trunk.top_radius = 0.35; trunk.bottom_radius = 0.6; trunk.height = 1.0; trunk.radial_segments = 6; trunk.rings = 1
	var tm := StandardMaterial3D.new(); tm.albedo_color = Color("4a3a2a"); tm.roughness = 1.0
	Tex.apply(tm, "bark", 0.9)
	var trunk_mm := _mmc(trunk, tm, trunk_x, [], 200.0)
	var crown := _pine_tier()
	var cm := ShaderMaterial.new(); cm.shader = load("res://shaders/pine.gdshader")
	cm.set_shader_parameter("tex", Tex.get_tex("needles"))
	pine_mat = cm
	var crown_mm := _mmc(crown, cm, crown_x, crown_c, 200.0)
	var shroom := CylinderMesh.new(); shroom.top_radius = 0.05; shroom.bottom_radius = 0.22; shroom.height = 0.25; shroom.radial_segments = 6; shroom.rings = 1
	var smat := StandardMaterial3D.new(); smat.vertex_color_use_as_albedo = true
	_mmc(shroom, smat, shroom_x, shroom_c, 60.0)
	var flower := SphereMesh.new(); flower.radius = 0.07; flower.height = 0.1; flower.radial_segments = 5; flower.rings = 2
	var fmat := StandardMaterial3D.new(); fmat.vertex_color_use_as_albedo = true; fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mmc(flower, fmat, flower_x, flower_c, 50.0)
	var rock := SphereMesh.new(); rock.radius = 0.5; rock.height = 1.0; rock.radial_segments = 6; rock.rings = 3
	var rm := StandardMaterial3D.new(); rm.albedo_color = Color("74726a"); rm.roughness = 1.0
	Tex.apply(rm, "rock", 0.9)
	var rock_mm := _mmc(rock, rm, rock_x, [], 130.0)
	var bush := SphereMesh.new(); bush.radius = 0.6; bush.height = 1.0; bush.radial_segments = 8; bush.rings = 4
	var bm2 := StandardMaterial3D.new(); bm2.vertex_color_use_as_albedo = true; bm2.roughness = 0.9
	bm2.rim_enabled = true; bm2.rim = 0.4
	Tex.apply(bm2, "needles", 1.2)
	var bush_mm := _mmc(bush, bm2, bush_x, bush_c, 90.0)
	# make them all hittable
	for t in trees:
		var hv := Harvest.new()
		hv.kind = "tree"; hv.item = "wood"; hv.hits = 3; hv.max_hits = 3; hv.radius = t["r"]
		hv.mm_parts = [_part(trunk_mm, t["t"])]
		for ci in t["c"]:
			hv.mm_parts.append(_part(crown_mm, ci))
		hv.blocker = t["shape"]
		hv.position = t["pos"]
		add_child(hv)
	for r in rocks:
		if not r["big"]:
			continue
		var hv := Harvest.new()
		hv.kind = "rock"; hv.item = "stone"; hv.hits = 4; hv.max_hits = 4; hv.radius = r["r"]
		hv.mm_parts = [_part(rock_mm, r["i"])]
		hv.blocker = r.get("shape")
		hv.position = r["pos"]
		add_child(hv)
	for bsh in bushes:
		var hv := Harvest.new()
		hv.kind = "bush"; hv.item = "fruit" if bsh["fruit"] else "fiber"; hv.hits = 1; hv.max_hits = 1; hv.radius = 0.7
		hv.mm_parts = [_part(bush_mm, bsh["i"])]
		hv.position = bsh["pos"]
		add_child(hv)
		if bsh["fruit"]:   # glowing berries so you can spot fruit bushes
			for k in 3:
				var berry := MeshInstance3D.new()
				var sm2 := SphereMesh.new(); sm2.radius = 0.1; sm2.height = 0.2; sm2.radial_segments = 8; sm2.rings = 4
				berry.mesh = sm2
				berry.material_override = _glow_mat(Color("c02a2a"), 0.3)
				berry.position = Vector3(cos(k * 2.1) * 0.45, 0.45 + k * 0.05, sin(k * 2.1) * 0.45)
				hv.add_child(berry)
				hv.visuals.append(berry)
				hv.berry_meshes.append(berry)
	# junk piles (scrap for ammo)
	for i in int(34 * MORE):
		var x := randf_range(-half, half)
		var z := randf_range(-half, half)
		if _near_flat(x, z, 1.0) or Vector2(x, z).length() < 25.0:
			continue
		var hv := Harvest.new()
		hv.kind = "crystal"; hv.item = "scrap"; hv.hits = 3; hv.max_hits = 3; hv.radius = 0.8
		hv.position = Vector3(x, height_at(x, z), z)
		add_child(hv)
		for k in 4:
			var cr := MeshInstance3D.new()
			var pm := BoxMesh.new(); pm.size = Vector3(0.5 + randf() * 0.4, 0.3 + randf() * 0.5, 0.4 + randf() * 0.4)
			cr.mesh = pm
			cr.material_override = _glow_mat([Color("6a6a70"), Color("8a4a2a"), Color("4a5a6a")][k % 3], 0.0)
			cr.position = Vector3(randf_range(-0.4, 0.4), 0.4, randf_range(-0.4, 0.4))
			cr.rotation = Vector3(randf_range(-0.4, 0.4), randf() * TAU, randf_range(-0.4, 0.4))
			hv.add_child(cr)
			hv.visuals.append(cr)
	# a few big glowing spore stalks for landmarks
	for i in 10:
		var a := randf() * TAU
		var r := randf_range(30.0, 110.0)
		var x := cos(a) * r
		var z := sin(a) * r
		if _near_flat(x, z, 4.0):
			continue
		var y := height_at(x, z)
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new(); c.top_radius = 0.15; c.bottom_radius = 0.2; c.height = 16.0; c.radial_segments = 6
		mi.mesh = c
		var mat := StandardMaterial3D.new(); mat.albedo_color = Color("4a3a2a")
		mi.material_override = mat
		mi.position = Vector3(x, y + 8.0, z)
		add_child(mi)
		var bulb := MeshInstance3D.new()
		var s := BoxMesh.new(); s.size = Vector3(3.0, 0.2, 0.2)
		bulb.mesh = s
		var bm := StandardMaterial3D.new(); bm.albedo_color = Color("4a3a2a")
		bulb.material_override = bm
		bulb.position = Vector3(x, y + 15.0, z)
		add_child(bulb)


## Elijah's house: the first house on Maple Street coming from downtown. Door unlocked, Bella inside, Mom's note.
func _make_home(h: House) -> void:
	home = h
	h.home = true
	h.open_door()
	bella = Bella3D.new()
	bella.waiting = true
	add_child(bella)
	bella.global_position = h.to_global(Vector3(-4.7, 0.55, -0.2))   # curled up on her bed


func _maple_street() -> void:
	var y := height_at(STREET.x, STREET.y)
	var road := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(76, 0.1, 6)
	road.mesh = bm
	var rm := StandardMaterial3D.new(); rm.albedo_color = Color("4a4a4e"); rm.roughness = 1.0
	Tex.apply(rm, "asphalt", 0.3)
	road.material_override = rm
	road.position = Vector3(STREET.x, y + 0.02, STREET.y)
	add_child(road)
	var owners: Array = CampWalls.OWNERS.duplicate()
	owners.shuffle()
	for hx in HOUSE_X:
		for side in [-1, 1]:
			var h := House.new()
			h.world = self
			h.home = hx == HOUSE_X[0] and side > 0
			if not h.home and not owners.is_empty() and randf() < 0.6:
				h.owner_name = owners.pop_back()
			add_child(h)
			var hz: float = STREET.y + side * 12.0
			h.global_position = Vector3(hx + randf_range(-1.5, 1.5), height_at(hx, hz), hz)
			h.rotation.y = 0.0 if side < 0 else PI      # front door faces the street
			h.stock()
			if hx == HOUSE_X[0] and side > 0:
				_make_home(h)
	var sign := Label3D.new()
	sign.text = "MAPLE ST"
	sign.font_size = 64; sign.outline_size = 14
	sign.modulate = Color("ffffff"); sign.outline_modulate = Color("1a5a2a")
	sign.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sign.pixel_size = 0.014
	sign.position = Vector3(STREET.x - 40, y + 3.4, STREET.y)
	add_child(sign)
	for i in 3:
		_spawn_at("walker", Vector2(STREET.x + randf_range(-30, 30), STREET.y + randf_range(-3, 3)))


## A crashed van or a little shack with the radio part inside, and some zombies around it.
func _part_spot(a: Dictionary) -> void:
	var p: Vector2 = a["pos"]
	var y := height_at(p.x, p.y)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.position = Vector3(p.x, y, p.y)
	body.rotation.y = 0.5
	add_child(body)
	var piece := func(size: Vector3, pos: Vector3, c: Color) -> void:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new(); b.size = size
		mi.mesh = b
		var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.9
		mi.material_override = m
		mi.position = pos
		body.add_child(mi)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new(); sh.size = size
		cs.shape = sh; cs.position = pos
		body.add_child(cs)
	if a["title"] == "NEWS VAN":
		# hollow van you can climb into: sliding side door open on the +x side
		var vw := Color("e8e4dc")
		piece.call(Vector3(2.2, 0.2, 5.0), Vector3(-2.5, 0.1, 0), Color("4a4a50"))       # floor (low step)
		piece.call(Vector3(2.2, 0.15, 5.0), Vector3(-2.5, 2.35, 0), vw)                  # roof
		piece.call(Vector3(0.12, 2.3, 5.0), Vector3(-3.54, 1.2, 0), vw)                  # far side
		piece.call(Vector3(2.2, 2.3, 0.12), Vector3(-2.5, 1.2, -2.44), vw)               # cab wall
		piece.call(Vector3(2.2, 2.3, 0.12), Vector3(-2.5, 1.2, 2.44), vw)                # back doors
		piece.call(Vector3(0.12, 2.3, 1.3), Vector3(-1.46, 1.2, -1.85), vw)              # door side, front part
		piece.call(Vector3(0.12, 2.3, 1.3), Vector3(-1.46, 1.2, 1.85), vw)               # door side, back part
		piece.call(Vector3(0.12, 0.35, 2.4), Vector3(-1.46, 2.12, 0), vw)                # over the door
		piece.call(Vector3(0.14, 0.4, 5.02), Vector3(-3.56, 0.9, 0), Color("3a6aa8"))   # blue stripe
		piece.call(Vector3(2.25, 0.5, 1.4), Vector3(-2.5, 2.65, 0.6), Color("3a6aa8"))   # roof dish base
		piece.call(Vector3(0.6, 0.8, 3.0), Vector3(-3.15, 0.6, -0.3), Color("2a2a30"))   # equipment desk
		for k in 3:   # glowing monitors (unlit, no lights - cheap on phones)
			var mon := MeshInstance3D.new()
			var mb := BoxMesh.new(); mb.size = Vector3(0.05, 0.38, 0.55)
			mon.mesh = mb
			var mm := StandardMaterial3D.new()
			mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mm.albedo_color = [Color("6ab0ff"), Color("9aff9a"), Color("ff6a5a")][k]
			mon.material_override = mm
			mon.position = Vector3(-3.4, 1.35, -1.3 + k * 0.7)
			body.add_child(mon)
		var desk_top := body.to_global(Vector3(-3.0, 1.02, 0.4))
		Loot.place(self, desk_top, "part")
		Loot.place(self, body.to_global(Vector3(-2.3, 0.22, 1.6)), "box")
	else:
		piece.call(Vector3(4.0, 0.2, 4.0), Vector3(-3.0, 2.9, 0), Color("5a3a26"))      # shack roof
		piece.call(Vector3(0.2, 2.8, 4.0), Vector3(-4.9, 1.4, 0), Color("7a5a3a"))      # back wall
		piece.call(Vector3(4.0, 2.8, 0.2), Vector3(-3.0, 1.4, -1.9), Color("6a4a30"))
		piece.call(Vector3(4.0, 2.8, 0.2), Vector3(-3.0, 1.4, 1.9), Color("6a4a30"))
	var sign := Label3D.new()
	sign.text = a["title"]
	sign.font_size = 64; sign.outline_size = 14
	sign.modulate = Color("ffd8a0"); sign.outline_modulate = Color("201008")
	sign.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sign.pixel_size = 0.014
	sign.position = Vector3(p.x, y + 4.4, p.y)
	add_child(sign)
	if a["title"] != "NEWS VAN":
		Loot.place(self, Vector3(p.x - 0.5, y + 0.05, p.y + 0.4), "part")
	Loot.place(self, Vector3(p.x + 2.5, y, p.y - 2.0), "box")
	for c in a["crowd"]:
		for i in int(c[1]):
			var q := p + Vector2(randf_range(-9, 9), randf_range(-9, 9))
			_spawn_at(c[0], q)


## Low plank fence around camp: inside it you're safe, zombies won't follow you in.
## Everyone you rescued pulls their weight: Rosa cooks, Mr. Okafor makes bandages, Dev strips scrap,
## Tyler fills water bottles. It piles up in the crate by Ray until you come grab it.
const CAMP_JOBS := {"rosa": ["cooked", 1, "Rosa cooked"], "okafor": ["bandage", 1, "Mr. Okafor made"], "dev": ["scrap", 3, "Dev pulled"], "tyler": ["water", 1, "Tyler filled"],
	"marcus": ["fruit", 2, "Marcus grew"], "keisha": ["ammo", 5, "Keisha packed"], "lou": ["firecracker", 1, "Lou made"]}
var camp_supply := {}
var _supply_t := 0.0
var _crate_use: Usable


func _supply_crate() -> void:
	var at := Vector3(-5.5, 0, 4.6)
	at.y = height_at(at.x, at.z)
	var crate := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(1.1, 0.6, 0.7)
	crate.mesh = bm
	var m := StandardMaterial3D.new(); m.albedo_color = Color("8a6a40"); m.roughness = 1.0
	Tex.apply(m, "planks", 1.4)
	crate.material_override = m
	crate.position = at + Vector3(0, 0.3, 0)
	add_child(crate)
	var lbl := Label3D.new()
	lbl.text = "CAMP SUPPLIES"
	lbl.font_size = 28; lbl.outline_size = 8; lbl.pixel_size = 0.008
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = at + Vector3(0, 1.1, 0)
	add_child(lbl)
	_crate_use = Usable.new()
	_crate_use.position = at + Vector3(0, 0.6, 0)
	_crate_use.text = "Camp supplies: empty for now"
	_crate_use.on_use = func():
		if camp_supply.is_empty():
			Game.toast.emit("Nothing yet - the people you rescue work here and fill this up.")
			return
		var parts: Array = []
		for k in camp_supply:
			Game.inventory[k] = Game.count(k) + int(camp_supply[k])
			parts.append("%d %s" % [camp_supply[k], Game.ITEM_NAMES.get(k, k)])
		Game.toast.emit("Took from the crate: " + ", ".join(parts))
		Sfx.play("drawer", _crate_use.global_position, -4.0)
		camp_supply = {}
		_crate_text()
	add_child(_crate_use)


func _crate_text() -> void:
	if _crate_use == null:
		return
	var n := 0
	for k in camp_supply:
		n += int(camp_supply[k])
	_crate_use.text = ("E  Take camp supplies (%d things)" % n) if n > 0 else "Camp supplies: empty for now"


func _camp_work(delta: float) -> void:
	_supply_t += delta
	if _supply_t < 75.0:
		return
	_supply_t = 0.0
	for who in Game.saved:
		var j: Array = CAMP_JOBS.get(who, Game.npcs.get(who, {}).get("job", []))
		if j.is_empty():
			continue
		var cap := 8 if j[0] != "scrap" else 20
		camp_supply[j[0]] = mini(int(camp_supply.get(j[0], 0)) + int(j[1]), cap)
	if camp:
		camp.produce(camp_supply)
	_crate_text()


func _camp_fence() -> void:
	var r := 17.0
	var wood := StandardMaterial3D.new(); wood.albedo_color = Color("7a5636"); wood.roughness = 1.0
	Tex.apply(wood, "planks", 0.9)
	var n := 34
	for i in n:
		var a := TAU * (i + 0.5) / n
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.2:
			continue   # gate facing the start
		var x := cos(a) * r; var z := sin(a) * r
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new(); b.size = Vector3(r * TAU / n, 0.9, 0.12)
		mi.mesh = b
		mi.material_override = wood
		mi.position = Vector3(x, height_at(x, z) + 0.6, z)
		mi.rotation = Vector3(0, -a + PI / 2, randf_range(-0.05, 0.05))
		add_child(mi)
		var post := MeshInstance3D.new()
		var pb := BoxMesh.new(); pb.size = Vector3(0.18, 1.3, 0.18)
		post.mesh = pb
		post.material_override = wood
		post.position = Vector3(cos(TAU * i / n) * r, height_at(x, z) + 0.6, sin(TAU * i / n) * r)
		add_child(post)


func _camp() -> void:
	var y := height_at(0, 0)
	_rain_barrel(Vector3(5.5, 0, -3.5))
	var walls := CampWalls.new()
	add_child(walls)
	walls.build(self, Vector3(-2.6, height_at(-2.6, -7.0), -7.0), Vector3(2.8, height_at(2.8, -7.0), -7.0))
	var fire := Campfire.new()
	add_child(fire)
	fire.position = Vector3(0, y, 0)
	# tent + logs
	var tent := MeshInstance3D.new()
	var pr := PrismMesh.new(); pr.size = Vector3(3.0, 2.0, 3.4)
	tent.mesh = pr
	var tm := StandardMaterial3D.new(); tm.albedo_color = Color("3c5a4a")
	tent.material_override = tm
	tent.position = Vector3(-5.5, y + 1.0, 2.0)
	tent.rotation.y = 0.4
	add_child(tent)
	for p in [Vector3(2.2, 0, 1.2), Vector3(-1.6, 0, -2.0)]:
		var lg := MeshInstance3D.new()
		var lc := CylinderMesh.new(); lc.top_radius = 0.22; lc.bottom_radius = 0.22; lc.height = 1.8; lc.radial_segments = 6
		lg.mesh = lc
		var lm := StandardMaterial3D.new(); lm.albedo_color = Color("4a3428")
		Tex.apply(lm, "bark", 1.2)
		lg.material_override = lm
		lg.position = p + Vector3(0, y + 0.22, 0)
		lg.rotation = Vector3(0, randf() * TAU, PI / 2)
		add_child(lg)
	# Ray's beat-up boombox on a crate, playing Octave's tape
	var crate := MeshInstance3D.new(); crate.mesh = Tex.box(Vector3(0.6, 0.45, 0.6))
	crate.material_override = Tex.mat(Color("6a5038")); crate.position = Vector3(3.4, y + 0.225, 2.6)
	add_child(crate)
	var bb := Node3D.new(); bb.position = Vector3(3.4, y + 0.45, 2.6); bb.rotation.y = -2.2
	add_child(bb)
	var body := MeshInstance3D.new(); body.mesh = Tex.box(Vector3(0.5, 0.24, 0.14)); body.position.y = 0.12
	body.material_override = Tex.mat(Color("22232a")); bb.add_child(body)
	for sx in [-0.14, 0.14]:
		var cone := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.075; cm.bottom_radius = 0.075; cm.height = 0.02
		cone.mesh = cm; cone.rotation.x = PI / 2; cone.position = Vector3(sx, 0.12, 0.071)
		cone.material_override = Tex.mat(Color("101014")); bb.add_child(cone)
	var handle := MeshInstance3D.new(); handle.mesh = Tex.box(Vector3(0.36, 0.03, 0.03)); handle.position.y = 0.29
	handle.material_override = Tex.mat(Color("8a8a90")); bb.add_child(handle)
	var led := MeshInstance3D.new(); led.mesh = Tex.box(Vector3(0.06, 0.03, 0.01)); led.position = Vector3(0, 0.2, 0.071)
	var lm2 := StandardMaterial3D.new(); lm2.albedo_color = Color("ff6a3a"); lm2.emission_enabled = true; lm2.emission = Color("ff6a3a"); lm2.emission_energy_multiplier = 2.0
	led.material_override = lm2; bb.add_child(led)
	MusicDirector.octave_speaker(bb, Vector3(0, 0.15, 0), -9.0, 1)
	var sign := Label3D.new()
	sign.text = "RAY'S CAMP"
	sign.font_size = 64; sign.outline_size = 14
	sign.modulate = Color("ffd8a0"); sign.outline_modulate = Color("201008")
	sign.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sign.pixel_size = 0.012
	sign.position = Vector3(-5.5, y + 3.0, 2.0)
	add_child(sign)


## Mina's gas station: canopy on posts, two pumps, a little shop with a sign.
func _gas_station(at: Vector2) -> void:
	var y := height_at(at.x, at.y)
	var base := Vector3(at.x + 3.5, y, at.y - 2.0)
	var root := StaticBody3D.new()
	root.collision_layer = 1
	root.position = base
	add_child(root)
	var box := func(size: Vector3, pos: Vector3, c: Color, solid := true, glow := 0.0) -> void:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new(); b.size = size
		mi.mesh = b
		var m := StandardMaterial3D.new(); m.albedo_color = c
		if glow > 0.0:
			m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = glow
		mi.material_override = m
		mi.position = pos
		root.add_child(mi)
		if solid:
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new(); sh.size = size
			cs.shape = sh; cs.position = pos
			root.add_child(cs)
	box.call(Vector3(9.0, 0.5, 6.0), Vector3(0, 4.2, 0), Color("d8d4c8"), false)        # canopy
	box.call(Vector3(9.1, 0.3, 6.1), Vector3(0, 3.95, 0), Color("c03028"), false)       # red stripe
	for px in [-3.8, 3.8]:
		for pz in [-2.4, 2.4]:
			box.call(Vector3(0.35, 4.0, 0.35), Vector3(px, 2.0, pz), Color("bcb8ac"))
	for px in [-1.6, 1.6]:
		box.call(Vector3(0.7, 1.5, 0.5), Vector3(px, 0.75, 0), Color("c03028"))
		box.call(Vector3(0.5, 0.35, 0.05), Vector3(px, 1.15, -0.28), Color("e8f0ff"), false, 0.6)
	# the shop: a little mart you can kick or shoot your way into
	var shop := House.new()
	shop.store = true
	shop.world = self
	add_child(shop)
	shop.global_position = base + Vector3(0, 0, 7.5)
	shop.rotation.y = PI      # door faces the pumps
	for px in [-1.6, 1.6]:    # the pumps still have gas in the tank if you know how to work them
		var pu := Usable.new()
		pu.position = Vector3(px, 1.0, -0.5)
		pu.text = "E  Fill a gas can"
		pu.on_use = func():
			Game.add_item("gas", 1)
			Sfx.play("squelch", root.global_position, -6.0)
			Game.toast.emit("+1 Gas can")
		root.add_child(pu)
	shop.stock()
	var sign := Label3D.new()
	sign.text = "GAS"
	sign.font_size = 96; sign.outline_size = 16
	sign.modulate = Color("ffe0a0"); sign.outline_modulate = Color("401008")
	sign.pixel_size = 0.016
	sign.position = Vector3(0, 4.25, -3.1)
	sign.rotation.y = PI
	root.add_child(sign)


func _police_car(at: Vector2) -> void:
	var y := height_at(at.x, at.y)
	var car := StaticBody3D.new()
	car.collision_layer = 1
	car.position = Vector3(at.x, y, at.y)
	car.rotation = Vector3(0.05, 0.7, 0.12)
	add_child(car)
	Loot.place(self, car.global_position + car.global_basis.x * 1.4 + Vector3(0, 0.1, 0), "car")
	_car_box(car, Vector3(2.0, 0.9, 4.4), Vector3(0, 0.75, 0), Color("e8e8ec"))
	_car_box(car, Vector3(2.02, 0.5, 2.0), Vector3(0, 0.6, 0.2), Color("1a1c24"))
	_car_box(car, Vector3(1.82, 0.5, 2.0), Vector3(0, 1.45, 0.2), Color("10141c"))
	_car_box(car, Vector3(0.5, 0.15, 0.3), Vector3(-0.35, 1.78, 0.2), Color("ff2a2a"), 2.0)
	_car_box(car, Vector3(0.5, 0.15, 0.3), Vector3(0.35, 1.78, 0.2), Color("2a5aff"), 2.0)
	CarParts.wheels(car, 1.4, 0.95)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new(); sh.size = Vector3(2.0, 1.6, 4.4)
	cs.shape = sh; cs.position.y = 0.8
	car.add_child(cs)


func _road() -> void:
	# broken highway with wrecked cars
	var cars := [Color("6a2030"), Color("2a4a6a"), Color("8a8a90"), Color("3a3a40"), Color("8a6a20")]
	for i in 14:
		var x := randf_range(-110.0, 110.0)
		var z := _road_z(x) + randf_range(-3.5, 3.5)
		if Vector2(x, z).distance_to(ARENAS[1]["pos"]) < 18.0:
			continue
		var car := _wreck(Vector2(x, z), randf() * TAU, cars[randi() % cars.size()], randf_range(-0.06, 0.06))
		car.rotation.x = randf_range(-0.04, 0.04)
	var sign := Label3D.new()
	sign.text = "HWY 9"
	sign.font_size = 64; sign.outline_size = 12
	sign.modulate = Color("e0f0e0"); sign.outline_modulate = Color("103018")
	sign.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sign.pixel_size = 0.014
	sign.position = Vector3(-14, height_at(-14, _road_z(-14) + 7) + 3.0, _road_z(-14) + 7)
	add_child(sign)


func _glow_mat(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m


func _car_box(p: Node3D, s: Vector3, pos: Vector3, c: Color, glow := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new(); b.size = s
	mi.mesh = b; mi.position = pos
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.6; m.metallic = 0.3
	if glow > 0.0:
		m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = glow
	mi.material_override = m
	p.add_child(mi)


func _environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/sky.gdshader")
	sky_mat = sm
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR     # DayNight tints it; cheaper than sky light
	env.ambient_light_energy = 0.9
	env.ambient_light_color = Color("c8ccd0")
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_height = 2.0
	env.fog_height_density = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color("b8c8d4")
	env.fog_density = 0.0035
	env.fog_sky_affect = 0.25
	# a richer, less washed-out picture: a bit more contrast and colour
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.12
	env.glow_enabled = bool(Game.gq("glow"))
	env.glow_intensity = 0.9
	env.glow_bloom = 0.1
	self.env = env
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.light_color = Color("fff0d8")
	sun.light_energy = 1.3
	sun.rotation = Vector3(-0.35, 2.4, 0)
	sun.shadow_enabled = Game.shadows_on()
	add_child(sun)
	_apply_gfx()
	Game.gfx_changed.connect(_apply_gfx)


## Graphics quality: shadows, glow, draw distances and grass follow Game.gfx() (changes apply right away).
func _apply_gfx() -> void:
	var lvl := Game.gfx()
	sun.shadow_enabled = Game.shadows_on()
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if lvl < 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = maxf(float(Game.gq("shadow_dist")), 10.0)
	RenderingServer.directional_shadow_atlas_set_size(2048 if lvl == 2 else 1024, true)
	env.glow_enabled = bool(Game.gq("glow"))
	if is_inside_tree() and get_child_count() > 0:
		Perf.rescale(self)
	for gr in find_children("*", "Grass", false, false):
		gr.call("requality")


# ---- roaming enemies -------------------------------------------------------------------------
func _spawn_at(kind: String, p: Vector2) -> Enemy3D:
	var e: Enemy3D = Zombie3D.new().setup(kind)
	add_child(e)
	e.global_position = Vector3(p.x, height_at(p.x, p.y) + 0.4, p.y)
	return e


var _env_t := 0.0
var barrel_water := 2.0
var _barrel_lbl: Label3D


## A blue rain barrel at camp: it fills up when it rains. Water for everyone.
func _rain_barrel(at: Vector3) -> void:
	at.y = height_at(at.x, at.z)
	var b := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.42; cm.bottom_radius = 0.42; cm.height = 1.0
	b.mesh = cm
	var m := StandardMaterial3D.new(); m.albedo_color = Color("2a5a9a"); m.roughness = 0.5
	b.material_override = m
	b.position = at + Vector3(0, 0.5, 0)
	add_child(b)
	var u := Usable.new()
	u.position = at + Vector3(0, 0.8, 0)
	u.text = "E  Fill a water bottle"
	u.on_use = func():
		if barrel_water >= 1.0:
			barrel_water -= 1.0
			Game.add_item("water", 1)
			Sfx.ui("pickup", -6.0)
		else:
			Game.toast.emit("The rain barrel's dry. Wait for rain.")
	add_child(u)
	_barrel_lbl = Label3D.new()
	_barrel_lbl.font_size = 32; _barrel_lbl.outline_size = 8; _barrel_lbl.pixel_size = 0.008
	_barrel_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_barrel_lbl.position = at + Vector3(0, 1.4, 0)
	add_child(_barrel_lbl)


## Checkpoint saves: a couple of seconds after every story beat, and once a minute when it's calm.
var _save_t := 60.0
var _last_q := -3
func _autosave(delta: float) -> void:
	if quest != _last_q:
		_last_q = quest
		_save_t = minf(_save_t, 3.0)
	_save_t -= delta
	if _save_t <= 0.0:
		var ok := SaveGame.save(self)
		_save_t = 60.0 if ok else 5.0
		if ok:
			_saved_flash()


## A little spinning-disc "Saved" in the corner, so you know autosave did its thing.
var _save_lbl: Label
func _saved_flash() -> void:
	if _save_lbl == null:
		var cl := CanvasLayer.new(); cl.layer = 6; add_child(cl)
		_save_lbl = Label.new()
		_save_lbl.add_theme_font_size_override("font_size", 18)
		_save_lbl.add_theme_color_override("font_color", Color("9ee860"))
		_save_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		_save_lbl.add_theme_constant_override("outline_size", 6)
		_save_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		_save_lbl.position = Vector2(-150, -96)
		_save_lbl.anchor_left = 1.0; _save_lbl.anchor_top = 1.0
		cl.add_child(_save_lbl)
	_save_lbl.text = "◆ Saved"
	_save_lbl.modulate.a = 0.0
	var tw := _save_lbl.create_tween()
	tw.tween_property(_save_lbl, "modulate:a", 1.0, 0.25)
	tw.tween_interval(1.6)
	tw.tween_property(_save_lbl, "modulate:a", 0.0, 0.6)


func _process(delta: float) -> void:
	_story_tick()
	_autosave(delta)
	if quest >= 6 and player and story:
		story.tick(delta)
	_camp_work(delta)
	_env_t -= delta
	if _env_t <= 0.0 and player:
		_env_t = 0.3
		Game.night = 1.0 if daynight.is_night() else (0.5 if daynight.f >= daynight.DUSK else 0.0)
		var p := player.global_position
		var inside := false
		var in_h: Node = null
		for h in get_tree().get_nodes_in_group("houses"):
			var lp: Vector3 = h.to_local(p)
			if absf(lp.x) < h.W * 0.5 and absf(lp.z) < h.D * 0.5 and lp.y < 3.0:
				inside = true
				in_h = h
				break
		Game.indoors = inside
		_raid_tick(in_h)
		var warm := false
		for c in get_tree().get_nodes_in_group("campfires"):
			if c.global_position.distance_to(p) < 6.0:
				warm = true
				break
		Game.near_fire = warm or Vector2(p.x, p.z).length() < 12.0   # the camp's big fire
		barrel_water = minf(barrel_water + Game.raining * 0.3 / 12.0, 6.0)   # ~1 bottle every 12 s of hard rain
		if _barrel_lbl:
			_barrel_lbl.text = "RAIN BARREL  %d" % int(barrel_water)
	for rn in _runners.duplicate():
		rn[2] -= delta
		var rg: Node3D = rn[0]
		if rn[2] <= 0.0 or not is_instance_valid(rg):
			if is_instance_valid(rg):
				rg.queue_free()
			_runners.erase(rn)
			continue
		var np: Vector3 = rg.global_position + rn[1] * delta
		np.y = height_at(np.x, np.z)
		rg.global_position = np
	if quest == 2 and Game.count("part") >= 2:
		_set_quest(3)
	_spawn_t -= delta
	if _spawn_t > 0.0 or player == null:
		return
	_spawn_t = 5.0
	var wild := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.aggro_range < 30.0:
			wild += 1
	var cap: int = [6, 10, 16][Game.difficulty] + (4 if daynight and daynight.is_night() else 0)
	if wild >= cap:
		return
	var a := randf() * TAU
	var r := randf_range(24.0, 40.0)
	var p := Vector2(player.global_position.x + cos(a) * r, player.global_position.z + sin(a) * r)
	if absf(p.x) > SIZE * 0.45 or absf(p.y) > SIZE * 0.45 or p.length() < 18.0:
		return
	var far := p.length()
	var roll := randf()
	var kind := "walker"
	if far > 70.0 and roll < 0.1:
		kind = "tank"
	elif far > 30.0 and roll < 0.35:
		kind = "runner"
	if kind == "walker":
		for i in randi_range(1, 3):   # walkers come in little groups
			_spawn_at("walker", p + Vector2(randf_range(-2.5, 2.5), randf_range(-2.5, 2.5)))
	else:
		_spawn_at(kind, p)


# ---- downtown -------------------------------------------------------------------------------
func _solid(size: Vector3, pos: Vector3, c: Color, tex := "", rot := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.position = pos
	body.rotation.y = rot
	add_child(body)
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new(); b.size = size
	mi.mesh = b
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.95
	if tex != "":
		Tex.apply(m, tex, 1.0)
	mi.material_override = m
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new(); sh.size = size
	cs.shape = sh
	body.add_child(cs)
	return body


func _shop(title: String, band: Color, x: float, south: bool) -> House:
	var h := House.new()
	h.store = true
	h.store_name = title
	h.band = band
	h.world = self
	add_child(h)
	var z := MAIN.y + (13.0 if south else -13.0)
	h.global_position = Vector3(x, height_at(x, z), z)
	h.rotation.y = PI if south else 0.0      # door faces Main Street
	h.stock()
	StoreTheme.dress(h)
	return h


func _wreck(at: Vector2, rot: float, col: Color, tilt := 0.0, safe := false) -> Car3D:
	var car := Car3D.new()
	car.col = col
	if safe:
		car.alarm_chance = 0.0
		car.zombie_chance = 0.0
	car.position = Vector3(at.x, height_at(at.x, at.y), at.y)
	car.rotation = Vector3(0, rot, tilt)
	add_child(car)
	return car


func _survivor(id: String, pos: Vector3, perch := 0.0) -> Survivor:
	if Game.saved.has(id):
		return null   # already rescued (loaded game): they live at camp now, not stuck here yelling
	var sv := Survivor.new()
	sv.id = id
	sv.world = self
	sv.perch = perch
	add_child(sv)
	sv.global_position = pos
	return sv


## Main Street on the afternoon it all started: the high school at the west end, shops on both sides,
## wrecked cars, people running, and four survivors who need help.
func _downtown() -> void:
	var y := height_at(MAIN.x, MAIN.y)
	var road := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(140, 0.1, 9)
	road.mesh = bm
	var rm := StandardMaterial3D.new(); rm.albedo_color = Color("44444a"); rm.roughness = 1.0
	Tex.apply(rm, "asphalt", 0.3)
	road.material_override = rm
	road.position = Vector3(MAIN.x - 2, y + 0.03, MAIN.y)
	add_child(road)
	for sz in [-6.0, 6.0]:
		var walk := MeshInstance3D.new()
		var wb := BoxMesh.new(); wb.size = Vector3(130, 0.12, 3.0)
		walk.mesh = wb
		var wm := StandardMaterial3D.new(); wm.albedo_color = Color("9a988e")
		walk.material_override = wm
		walk.position = Vector3(MAIN.x, y + 0.04, MAIN.y + sz)
		add_child(walk)
	# Hollowbrook High at the west end (Landmarks: a real building you can walk into)
	# yellow bus crashed into the flagpole, the school cop's car with the door open
	var bus := _solid(Vector3(2.6, 2.8, 11), Vector3(-46, y + 1.5, MAIN.y + 7.5), Color("e8b020"), "", 0.25)
	bus.rotation.z = 0.04
	CarParts.wheels(bus, 3.8, 1.2, 0.52, -0.98, true, 0.34)
	for side in [-1.0, 1.0]:
		var win := MeshInstance3D.new(); var wb := BoxMesh.new(); wb.size = Vector3(0.04, 0.8, 8.6)
		win.mesh = wb; win.position = Vector3(side * 1.31, 0.55, 0.6)
		var wm := StandardMaterial3D.new(); wm.albedo_color = Color("1a2430"); win.material_override = wm
		bus.add_child(win)
		var st := MeshInstance3D.new(); var sb := BoxMesh.new(); sb.size = Vector3(0.04, 0.12, 10.8)
		st.mesh = sb; st.position = Vector3(side * 1.31, -0.15, 0)
		var sm := StandardMaterial3D.new(); sm.albedo_color = Color("101010"); st.material_override = sm
		bus.add_child(st)
	_police_car(Vector2(-47, MAIN.y - 6))
	# shops
	var mart := _shop("MART", Color("c03028"), -28.0, false)
	var bakery := _shop("BAKERY", Color("c8806a"), -12.0, false)
	var pharm := _shop("PHARMACY", Color("2a8a4a"), 4.0, false)
	_shop("PAWN", Color("8a7a20"), -20.0, true)
	_shop("DINER", Color("2a8a9a"), -3.0, true)
	for hx in [22.0, 38.0]:
		for south in [false, true]:
			var h := House.new()
			h.world = self
			add_child(h)
			var hz := MAIN.y + (14.0 if south else -14.0)
			h.global_position = Vector3(hx + randf_range(-1, 1), height_at(hx, hz), hz)
			h.rotation.y = PI if south else 0.0
			h.stock()
	var ms := Label3D.new()
	ms.text = "MAIN ST"
	ms.font_size = 64; ms.outline_size = 14; ms.pixel_size = 0.014
	ms.modulate = Color("ffffff"); ms.outline_modulate = Color("1a5a2a")
	ms.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	ms.position = Vector3(-36, y + 3.4, MAIN.y - 5.5)
	add_child(ms)
	# wrecks; the first one's hood is where the tutorial cans go
	var first := _wreck(Vector2(-34, MAIN.y + 1.5), PI * 0.5, Color("2a4a6a"), 0.0, true)
	can_spot = first.to_global(Vector3(0, 0.97, -1.5))
	can_side = first.global_basis.x
	_wreck(Vector2(-8, MAIN.y - 2), 0.9, Color("8a8a90"), 0.05)
	_wreck(Vector2(28, MAIN.y + 2.5), -0.4, Color("6a2030"))
	_wreck(Vector2(46, MAIN.y - 1), 1.9, Color("3a3a40"), -0.06)
	var tyler_car := _wreck(Vector2(14, MAIN.y), 0.15, Color("8a6a20"), 0.0, true)
	# survivors: inside the bakery and the pharmacy (zombies at the door), behind the mart counter, on a car
	_survivor("rosa", bakery.to_global(Vector3(1.2, 0.15, -1.0)))     # in the aisle (the shelves run front to back at x -2.0 and 0.4)
	_survivor("okafor", pharm.to_global(Vector3(-0.8, 0.15, -1.0)))
	_survivor("dev", mart.to_global(Vector3(2.6, 0.15, 0.1)))
	_survivor("tyler", tyler_car.to_global(Vector3(0, 0, 0.2)), 1.66)
	var ins: Vector3 = mart.to_global(Vector3(-1.0, 0, 0.6))
	var inside: Enemy3D = _spawn_at("walker", Vector2(ins.x, ins.z))
	inside.global_position.y = mart.global_position.y + 0.5
	for shop in [bakery, pharm]:
		for i in 3:
			var fp: Vector3 = shop.to_global(Vector3(randf_range(-2.5, 2.5), 0, randf_range(3.5, 5.5)))
			_spawn_at("walker", Vector2(fp.x, fp.z))
	for i in 4:
		var a := TAU * i / 4.0
		_spawn_at("walker", Vector2(14 + cos(a) * 3.5, MAIN.y + sin(a) * 3.5))
	# the rest of the street
	for i in 6:
		_spawn_at("walker", Vector2(randf_range(-20, 60), MAIN.y + randf_range(-4, 4)))
	_spawn_at("runner", Vector2(55, MAIN.y + 3))
	# people running for their lives as you come out
	var who := ["civ", "girl", "student", "rosa"]
	for i in 4:
		var rg := SpriteRig.new()
		add_child(rg)
		rg.build({"sprite": who[i]})
		rg._play("walk", 2.2)
		var p0 := Vector2(START.x + 8.0 + i * 3.0, MAIN.y + randf_range(-3, 3))
		rg.global_position = Vector3(p0.x, height_at(p0.x, p0.y), p0.y)
		var away := Vector3(randf_range(-0.3, 0.3), 0, 1.0 if i % 2 else -1.0).normalized() * 6.5
		_runners.append([rg, away, 9.0])


# ---- story ------------------------------------------------------------------------------------
func _story_tick() -> void:
	if player == null:
		return
	match quest:
		-3:
			if home and player.global_position.distance_to(home.global_position) < 9.0:
				quest = -2
				Game.toast.emit("That's Bella barking. She's inside!")
		-2:
			if bella and player.global_position.distance_to(bella.global_position) < 2.8 and not Game.busy:
				_found_bella()
		-1:
			if Vector2(player.global_position.x, player.global_position.z).length() < 17.0:
				_arrive_camp()


func _found_bella() -> void:
	quest = -1
	bella.waiting = false
	Sfx.play("bark", bella.global_position, 2.0)
	var hud := get_tree().get_first_node_in_group("hud")
	var lines := ["Bella: *happy barking, tail going a hundred miles an hour*",
		"Elijah: BELLA! That's my girl. That's my girl. I got you. I got you.",
		"Elijah: ...Mama left a note on the table.",
		"Mom: Elijah - they need everybody at dispatch tonight. If anything happens, take Bella and go to Ray's camp in the woods. I radioed him. I'll find you there. Love you. - Mom",
		"Jordan: ...Your mama smart, bro. She always been. Ray's it is.",
		"Mina: The woods are north-west of here. Let's move before it gets dark.",
		"Anna: ...Bella, stay close to us. Okay?"]
	if hud:
		hud.dialogue(lines, func(): Game.toast.emit("NEW GOAL: Get to Ray's camp in the woods"))


func _arrive_camp() -> void:
	quest = 0
	if banter:
		banter.say("Ray", "Over here! Inside the fence, quick!")
	Game.toast.emit("Ray's camp. Inside the fence you're safe. Talk to Ray.")
	spawn_camp_survivors()
	_save_t = 3.0


## The people you saved downtown, hanging around Ray's fire.
func spawn_camp_survivors() -> void:
	var spots := [Vector2(4, 4), Vector2(-4, -5), Vector2(6, -3), Vector2(-7, 2)]
	Game.saved = Game.saved.filter(func(s): return Survivor.PEOPLE.has(s) or Game.npcs.has(s))   # old / broken save entries
	for i in Game.saved.size():
		var sv := Survivor.new()
		sv.id = Game.saved[i]
		sv.world = self
		sv.state = "camp"
		add_child(sv)
		var sp: Vector2 = spots[i % spots.size()]
		sv.global_position = Vector3(sp.x, height_at(sp.x, sp.y), sp.y)

## Elijah sprays a search mark by the front door of a house he's been through: a big X, the day, and
## how clean the raid was, coloured to match. Walk down a street and you can see what's done.
func _tag_house(h: Node, grade: String) -> void:
	if not (h is Node3D) or h.get("W") == null:
		return
	var col: Color = {"GHOST": Color("f0f4ff"), "QUIET": Color("8ee860"), "SEEN": Color("ffc83a"), "LOUD": Color("ff4a3a")}.get(grade, Color.WHITE)
	var tag: Label3D = h.get_meta("tag", null)
	if tag == null:
		tag = Label3D.new()
		tag.font = load("res://assets/fonts/Creepster-Regular.ttf")
		tag.font_size = 96; tag.pixel_size = 0.006; tag.outline_size = 0
		tag.double_sided = false
		tag.position = Vector3(float(h.W) * 0.5 - 1.0, 1.55, float(h.D) * 0.5 + 0.14)
		tag.rotation.z = randf_range(-0.06, 0.06)
		tag.visibility_range_end = 70.0
		h.add_child(tag)
		h.set_meta("tag", tag)
		Sfx.play("spray", (h as Node3D).to_global(tag.position), -4.0)
	var dn = get("daynight")
	tag.text = "X\nDAY %d  %s" % [dn.day if dn else 1, grade]
	tag.modulate = Color(col, 0.9)
	tag.line_spacing = -20.0


## Ghost rating: how clean was that house? Graded when you walk back out.
var _raid_h: Node = null
func _raid_tick(h: Node) -> void:
	if h == _raid_h:
		return
	if _raid_h and is_instance_valid(_raid_h) and not Game.raid.is_empty():
		var r := Game.raid
		var secs := Time.get_ticks_msec() / 1000.0 - float(r["t"])
		if secs > 6.0 and int(Game.stats.get("looted", 0)) > int(r["loot0"]):
			var g := "GHOST"
			var why := "nobody saw you"
			if r.get("alarm", false) or (r.get("spotted", false) and int(r.get("kills", 0)) > 1):
				g = "LOUD"; why = "the whole block heard that"
			elif r.get("spotted", false):
				g = "SEEN"; why = "something spotted you"
			elif int(r.get("found", 0)) > 0 or int(r.get("kills", 0)) > 0:
				g = "QUIET"; why = "clean, but you left a trace"
			Game.card.emit({"icon": {"GHOST": "ghost", "QUIET": "eye_closed", "SEEN": "eye", "LOUD": "burst"}[g], "title": g,
				"accent": {"GHOST": Color("e8f4ff"), "QUIET": Color("9ee860"), "SEEN": Color("ffc83a"), "LOUD": Color("ff5a4a")}[g]})
			if g == "GHOST":
				Game.stat("ghost_houses", 1)
			var best: String = _raid_h.get_meta("grade", "")
			if best == "" or ["LOUD", "SEEN", "QUIET", "GHOST"].find(g) > ["LOUD", "SEEN", "QUIET", "GHOST"].find(best):
				_raid_h.set_meta("grade", g)
			Game.journal_note("Raided a house on %s: %s." % [str(_raid_h.get("street_name")) if _raid_h.get("street_name") else "the block", g.to_lower()])
			_tag_house(_raid_h, String(_raid_h.get_meta("grade", g)))
	_raid_h = h
	Game.raid = {} if h == null else {"t": Time.get_ticks_msec() / 1000.0, "loot0": int(Game.stats.get("looted", 0)), "kills": 0}


func zombie_killed(_z: Node) -> void:
	if not Game.raid.is_empty():
		Game.raid["kills"] = int(Game.raid.get("kills", 0)) + 1
	kills += 1
	Game.stat("kills", 1)
	if banter:
		banter.on_kill()


## Ray's lines for where you are in the story, and what happens after.
func ray_talk() -> Array:
	match quest:
		-3, -2, -1:
			return [["Ray: You made it! Get inside the fence and catch your breath."], func(): pass]
		0:
			var l := ["Ray: Elijah! Your mom got me on the radio this afternoon. Said you'd come. ...And you brought the whole crew.",
				"Ray: Jordan. Mina. Anna. Good. Stay inside the fence - they don't come in here.",
				"Ray: Emergency broadcast's been dead since noon. No army. No buses. Nothing.",
				"Ray: My radio can reach the evac line - but it's busted. I need two parts.",
				"Mina: Radios I can do. Where are the parts?",
				"Ray: One's in that news van that crashed north of here. The other's in my old ranger shack past the highway, north-east.",
				"Ray: Out there, aim for the head. Trust me."]
			if Game.saved.size() > 0:
				l.insert(2, "Ray: And those folks you sent my way from downtown? %d of 'em made it. Good work, kid." % Game.saved.size())
			return [l, func(): _set_quest(2)]
		2:
			return [["Ray: One part's in the crashed news van, just north of camp.",
				"Ray: The other's in the ranger shack up past the highway, north-east. Watch for the big one there.",
				"Ray: Inside the fence you're safe - they won't come in. Out there, aim for the head."], func(): _check_parts()]
		3:
			return [["Ray: That's them! Hold on..."], func(): _finish()]
	if quest >= 6 and quest <= 9:
		return [["Ray: Go find your mom, kid. We'll keep the fire going and the little ones fed."], func(): pass]
	return [["Ray: We hold this camp till it's time to go. You did good, kid."], func(): pass]


func _set_quest(q: int) -> void:
	quest = q
	match q:
		2: Game.toast.emit("NEW GOAL: Find 2 radio parts (news van + ranger shack)")
		3: Game.toast.emit("GOAL: Bring the radio parts back to Ray")


func _check_parts() -> void:
	if Game.count("part") >= 2:
		_set_quest(3)


func _finish() -> void:
	Game.inventory["part"] = Game.count("part") - 2
	story.radio_fixed()


var rescue_day := -1


## Dawn on the third day after the radio call: the convoy rolls into camp.
func _rescue_check(day: int) -> void:
	if quest != 4 or day < rescue_day:
		return
	quest = 5
	var ending: Node = load("res://scripts/Ending.gd").new()
	ending.world = self
	add_child(ending)


func objective() -> String:
	if memories and memories.active != "":
		return memories.objective()
	if camp and camp.raid_on():
		return camp.raid_text()
	var fav := favors.objective() if favors else ""
	if fav != "":
		return _main_objective() + "\n" + fav
	return _main_objective()


func _main_objective() -> String:
	match quest:
		-3:
			var helped := Game.saved.filter(func(s): return s in ["rosa", "dev", "okafor", "tyler"]).size()
			return "Get home to Bella (Maple St)  -  %s%s" % [_point_to(home.global_position) if home else "", ("   ·   survivors helped: %d / 4" % helped) if helped < 4 else "   ·   everyone helped!"]
		-2: return "Find Bella inside your house  -  " + (_point_to(bella.global_position) if bella else "")
		-1: return "Get to Ray's camp in the woods  -  " + _point_to(Vector3(0, 0, 0))
		0: return "Talk to Ray  -  " + _point_to(Vector3(CREW_SPOTS["ray"].x, 0, CREW_SPOTS["ray"].y))
		2:
			var best: Node3D = null
			for n in get_tree().get_nodes_in_group("interact"):
				if n is Loot and n.kind == "part" and (best == null or n.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position)):
					best = n
			var where := ("  -  nearest part " + _point_to(best.global_position)) if best else ""
			return "Radio parts: %d / 2%s" % [mini(Game.count("part"), 2), where]
		3: return "Bring the parts to Ray  -  " + _point_to(Vector3(CREW_SPOTS["ray"].x, 0, CREW_SPOTS["ray"].y))
	if quest >= 4 and story:
		return story.objective()
	return "Rescued"


## "42 m ahead-left": which way to go from where you're looking, no map needed.
var goal_pos := Vector3.INF   # where the current goal is (the HUD compass marks it)
func _point_to(p: Vector3) -> String:
	goal_pos = p
	if player == null:
		return ""
	var d := p - player.global_position
	d.y = 0
	var dist := d.length()
	if dist < 4.0:
		return "right here"
	var a := wrapf(atan2(-d.x, -d.z) - player.yaw, -PI, PI)   # 0 = straight ahead, + = to the left
	var dir := "ahead"
	if absf(a) > 2.6: dir = "behind you"
	elif a > 1.2: dir = "to your left"
	elif a < -1.2: dir = "to your right"
	elif a > 0.35: dir = "ahead-left"
	elif a < -0.35: dir = "ahead-right"
	return "%d m %s" % [int(dist), dir]

