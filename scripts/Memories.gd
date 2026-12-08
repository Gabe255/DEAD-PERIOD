class_name Memories
extends Node
## Memory fragments: little glowing shards of Elijah's past hidden around Hollowbrook, three per memory.
## Bella can sniff them out. Find all three and Elijah remembers: a short playable flashback, warm and hazy,
## somewhere far from the dead. Each one is a side mission with its own reward.

const FB := Vector3(0, 320, 0)      # where flashbacks happen: high above camp, nothing can reach you

const LIST := [
	{"id": "bella", "title": "GOT BELLA", "age": "Age 8. The animal shelter.",
		"spots": [Vector2(36, 34), Vector2(72, 32), Vector2(92, 58)], "give": {"fruit": 2, "water": 1},
		"reward": "Bella's nose gets sharper"},
	{"id": "jordan", "title": "JORDAN, AGE 3", "age": "Age 3. The sandbox at Pinecrest Park.",
		"spots": [Vector2(-140, 40), Vector2(-158, 58), Vector2(-132, 64)], "give": {"ammo": 12},
		"reward": "12 pistol ammo"},
	{"id": "shift", "title": "MOM'S FIRST NIGHT SHIFT", "age": "Age 6. Mom's first night at dispatch.",
		"spots": [Vector2(110, -10), Vector2(104, 18), Vector2(116, -42)], "give": {"bandage": 2, "battery": 1},
		"reward": "2 bandages, 1 battery"},
	{"id": "radio", "title": "SHOP CLASS RADIO", "age": "Age 13. Shop class with Mina.",
		"spots": [Vector2(-58, 80), Vector2(-56, 106), Vector2(-34, 98)], "give": {"scrap": 6, "battery": 1},
		"reward": "6 scrap, 1 battery"},
	{"id": "knee", "title": "THE SCRAPED KNEE", "age": "Age 9. A new bike. A bad idea.",
		"spots": [Vector2(14, 98), Vector2(34, 86), Vector2(-12, 140)], "give": {"bandage": 3},
		"reward": "3 bandages"},
	{"id": "lake", "title": "RAY'S LAKE", "age": "Age 11. Fishing with Ray.",
		"spots": [Vector2(26, -138), Vector2(58, -146), Vector2(48, -92)], "give": {"fruit": 3, "water": 2},
		"reward": "3 canned food, 2 water"},
]

var w: Node
var found := {}            # memory id -> fragments found
var picked_keys: Array = []  # "id:n" of every fragment picked up (for CONTINUE)
var done := {}             # memory id -> remembered
var active := ""           # the flashback playing right now
var _set: Node3D
var _steps: Array = []
var _goal := Vector3.INF
var _hint := ""
var _back := Vector3.ZERO
var _back_yaw := 0.0
var _tint: CanvasLayer
var _hidden: Array = []
var _vm: Node


func build() -> void:
	for m in LIST:
		found[m["id"]] = 0
		for i in 3:
			var sp: Vector2 = m["spots"][i]
			var f := Fragment.new()
			f.mem = self; f.mid = m["id"]; f.n = i
			w.add_child(f)
			f.global_position = Vector3(sp.x, w.height_at(sp.x, sp.y) + 0.7, sp.y)


## CONTINUE: fragments you already have are gone from the world.
func restore(f: Dictionary, d: Dictionary, keys: Array) -> void:
	for k in f:
		found[k] = int(f[k])
	done = d.duplicate()
	picked_keys = keys.duplicate()
	for fr in get_tree().get_nodes_in_group("fragments"):
		if picked_keys.has("%s:%d" % [fr.mid, fr.n]):
			fr.queue_free()


func _mem(id: String) -> Dictionary:
	for m in LIST:
		if m["id"] == id:
			return m
	return {}


func picked(f: Node) -> void:
	picked_id(String(f.mid))


func picked_id(id: String) -> void:
	var m := _mem(id)
	if m.is_empty():
		return
	found[id] = int(found.get(id, 0)) + 1
	Game.stat("fragments", 1)
	Sfx.ui("blip", -2.0)
	var n: int = found[id]
	Game.card.emit({"head": "Memory fragment", "title": m["title"], "sub": "%d of 3 found" % n if n < 3 else "Memory complete...",
		"stars": n, "accent": Color("ffd27a")})
	if n >= 3:
		Game.journal_note("Remembered: " + String(m["title"]).capitalize())
		var hud := get_tree().get_first_node_in_group("hud")
		if hud and active == "":
			hud.dialogue(["Elijah: ...Wait. I remember this.", "(Everything goes warm and quiet. " + String(m["age"]) + ")"], func(): start.call_deferred(id))


# ---- flashbacks ------------------------------------------------------------------------------------

func start(id: String) -> void:
	if active != "":
		return
	active = id
	var p: Node3D = w.player
	_back = p.global_position; _back_yaw = p.yaw
	# the crew, Bella and every zombie freeze where they are until we're back
	_hidden.clear()
	for g in ["crew", "enemies"]:
		for n in get_tree().get_nodes_in_group(g):
			_hidden.append([n, n.process_mode])
			n.process_mode = Node.PROCESS_MODE_DISABLED
	if w.bella:
		_hidden.append([w.bella, w.bella.process_mode]); w.bella.process_mode = Node.PROCESS_MODE_DISABLED
	_set = Node3D.new(); w.add_child(_set); _set.global_position = FB
	_box(Vector3(60, 0.4, 60), Vector3(0, -0.2, 0), Color("6a8a4a"), true)       # ground
	var lt := OmniLight3D.new(); lt.position = Vector3(0, 8, 0); lt.omni_range = 30.0; lt.light_energy = 1.6; lt.light_color = Color("ffe0b0")
	_set.add_child(lt)
	_dream_sky()
	call("_set_" + id)
	_dream_extras(id)
	if w.banter and w.banter.get("_queue") != null:
		w.banter._queue.clear()
	for c in w.get_children():   # no gun in a memory: you're a kid
		if c.get_script() and String(c.get_script().resource_path).ends_with("Viewmodel.gd"):
			c.visible = false
			_vm = c
	if w.get("music"):
		w.music.override = "dream"
	p.global_position = FB + Vector3(0, 0.4, 6)
	p.yaw = 0.0
	# warm, hazy tint over everything
	_tint = CanvasLayer.new(); _tint.layer = 4; add_child(_tint)
	var cr := ColorRect.new(); cr.set_anchors_preset(Control.PRESET_FULL_RECT); cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = "shader_type canvas_item; uniform sampler2D s : hint_screen_texture; void fragment(){ vec3 c = texture(s, SCREEN_UV).rgb; float l = dot(c, vec3(0.3,0.59,0.11)); vec3 sep = vec3(l*1.08+0.04, l*0.92+0.02, l*0.72); c = mix(c, sep, 0.55); float v = distance(SCREEN_UV, vec2(0.5)); c *= 1.0 - smoothstep(0.35, 0.8, v) * 0.55; c += vec3(0.05,0.03,0.0); COLOR = vec4(c, 1.0); }"
	if Game.low_spec:
		# phones / tablets: no full-screen copy every frame (heavy on mobile browsers) - a warm haze + vignette instead
		sh.code = "shader_type canvas_item; void fragment(){ float v = distance(UV, vec2(0.5)); float a = 0.16 + smoothstep(0.35, 0.8, v) * 0.45; COLOR = vec4(mix(vec3(0.55,0.38,0.18), vec3(0.08,0.05,0.02), smoothstep(0.35, 0.8, v)), a); }"
	var sm := ShaderMaterial.new(); sm.shader = sh; cr.material = sm
	_tint.add_child(cr)
	var m := _mem(id)
	Game.card.emit({"head": "Memory", "title": m["title"], "sub": m["age"], "stars": -1, "accent": Color("ffd27a")})
	_next()


var _amb_t := 0.0

## Every memory: warm dust floating in the light, and the little background sounds of the place.
func _dream_extras(id: String) -> void:
	_amb_t = 1.5


func _ambience(d: float) -> void:
	_amb_t -= d
	if _amb_t > 0.0 or _set == null:
		return
	_amb_t = randf_range(3.0, 6.5)
	var at: Vector3 = _set.global_position + Vector3(randf_range(-5, 5), 1.0, randf_range(-5, -2))
	match active:
		"bella": Sfx.play(["bark2", "bark3", "bark4", "bark5", "whine"][randi() % 5], at, -16.0)
		"jordan", "knee": Sfx.play("babble%d" % (randi() % 12), at, -20.0)
		"shift": Sfx.play(["fridge", "creak"][randi() % 2], at, -18.0)
		"radio": Sfx.play(["click", "drawer", "radio_static"][randi() % 3], at, -16.0)
		"lake": Sfx.play(["step_wet", "splat"][randi() % 2], at + Vector3(0, -0.8, -6), -20.0)


func _end() -> void:
	var m := _mem(active)
	done[active] = true
	for k in m["give"]:
		Game.inventory[k] = Game.count(k) + int(m["give"][k])
	Game.stat("memories", 1)
	var rows: Array = [["Reward", m["reward"]], ["Memories", "%d / %d" % [done.size(), LIST.size()]]]
	active = ""
	_goal = Vector3.INF
	if w.get("music"):
		w.music.override = ""
	if _vm:
		_vm.visible = true
	_set.queue_free()
	_tint.queue_free()
	for h in _hidden:
		if is_instance_valid(h[0]):
			h[0].process_mode = h[1]
	_hidden.clear()
	w.player.global_position = _back
	w.player.yaw = _back_yaw
	Game.card.emit({"head": "Memory complete", "title": m["title"], "sub": "Elijah opens his eyes.", "stars": -1, "accent": Color("ffd27a"), "rows": rows})


## Steps: ["say", [lines]], ["go", local pos, hint], ["use", local pos, prompt]
func _next() -> void:
	_goal = Vector3.INF
	if _steps.is_empty():
		_end()
		return
	var s: Array = _steps.pop_front()
	match String(s[0]):
		"say":
			var hud := get_tree().get_first_node_in_group("hud")
			if hud:
				hud.dialogue(s[1], _next)
			else:
				_next()
		"go":
			_goal = FB + s[1]; _hint = s[2]
			var mk := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.5; cm.bottom_radius = 0.5; cm.height = 0.04
			mk.mesh = cm; mk.material_override = _glow(Color("ffd27a"), 2.0); mk.position = s[1] + Vector3(0, 0.03, 0)
			mk.name = "goal"; _set.add_child(mk)
		"use":
			var u := Usable.new(); u.text = s[2]; _set.add_child(u); u.position = s[1]
			_hint = s[2].substr(3)
			_goal = FB + s[1]
			u.on_use = func():
				u.enabled = false
				_next()


func _process(_d: float) -> void:
	if active != "":
		_ambience(_d)
	if active == "" or _goal == Vector3.INF:
		return
	var mk := _set.get_node_or_null("goal")
	if mk and w.player.global_position.distance_to(_goal) < 1.6:
		mk.queue_free()
		_next()


func objective() -> String:
	return "MEMORY: " + _hint


# ---- the sets (all local to FB) ------------------------------------------------------------------------

func _box(size: Vector3, pos: Vector3, c: Color, solid := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = Tex.box(size); mi.material_override = Tex.mat(c); mi.position = pos
	_set.add_child(mi)
	if solid:
		var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = size
		cs.shape = sh; sb.add_child(cs); sb.position = pos; _set.add_child(sb)
	return mi


func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = e
	return m


func _who(sprite: String, pos: Vector3, sc := 1.0, face := PI, anim := "idle") -> SpriteRig:
	var r := SpriteRig.new(); _set.add_child(r)
	r.build({"sprite": sprite}); r.position = pos; r.scale = Vector3.ONE * sc; r.rotation.y = face
	r._play(anim)
	return r


func _sign(t: String, pos: Vector3, c := Color("2a2a2a"), px := 0.01) -> Label3D:
	var l := Label3D.new(); l.text = t; l.font_size = 64; l.pixel_size = px; l.modulate = c; l.position = pos
	l.outline_size = 0
	_set.add_child(l)
	return l


## A warm gradient dome around the set (hides the real world and its fog) and golden motes drifting in the air.
func _dream_sky() -> void:
	var dome := MeshInstance3D.new()
	var sp := SphereMesh.new(); sp.radius = 40.0; sp.height = 80.0; sp.radial_segments = 24; sp.rings = 12
	dome.mesh = sp
	var gt := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color("ffd9a8")); gr.set_color(1, Color("f2b8c6"))
	gr.add_point(0.45, Color("ffe8c8"))
	gr.add_point(0.62, Color("bcd4f0"))
	gt.gradient = gr; gt.fill_from = Vector2(0, 1); gt.fill_to = Vector2(0, 0); gt.width = 4; gt.height = 64
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.cull_mode = BaseMaterial3D.CULL_FRONT
	dm.albedo_texture = gt
	dm.set("disable_fog", true)
	dome.material_override = dm
	dome.position = Vector3(0, 0, -2)
	_set.add_child(dome)
	# a few soft cloud puffs on the horizon
	var cm := StandardMaterial3D.new(); cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.albedo_color = Color(1, 0.97, 0.92, 0.7); cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; cm.set("disable_fog", true)
	for i in 9:
		var a := -PI * 0.9 + i * PI * 0.2 + randf_range(-0.1, 0.1)
		var c := MeshInstance3D.new(); var cs := SphereMesh.new(); cs.radius = randf_range(3.0, 5.5); cs.height = cs.radius * 1.1
		c.mesh = cs; c.material_override = cm
		c.position = Vector3(cos(a) * 34.0, randf_range(9, 16), sin(a) * 34.0 - 2.0); c.scale = Vector3(2.2, 0.55, 1.0)
		c.rotation.y = -a
		_set.add_child(c)
	# golden dust motes
	var pt := CPUParticles3D.new()
	pt.amount = 70; pt.lifetime = 7.0; pt.preprocess = 7.0
	pt.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; pt.emission_box_extents = Vector3(10, 2.5, 10)
	pt.direction = Vector3(0, 1, 0); pt.spread = 180.0; pt.initial_velocity_min = 0.05; pt.initial_velocity_max = 0.2
	pt.gravity = Vector3(0, 0.03, 0)
	pt.scale_amount_min = 0.5; pt.scale_amount_max = 1.2
	var pm := SphereMesh.new(); pm.radius = 0.025; pm.height = 0.05; pm.radial_segments = 6; pm.rings = 3
	pt.mesh = pm
	var mm := StandardMaterial3D.new(); mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mm.albedo_color = Color("fff0b8")
	pt.material_override = mm
	pt.position = Vector3(0, 1.8, 0)
	_set.add_child(pt)


func _cyl(r: float, h: float, pos: Vector3, c: Color, top := -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = r if top < 0.0 else top; cm.bottom_radius = r; cm.height = h; cm.radial_segments = 10
	mi.mesh = cm; mi.material_override = Tex.mat(c); mi.position = pos
	_set.add_child(mi)
	return mi


func _tree(pos: Vector3, h := 5.0, leafy := true) -> void:
	_cyl(0.18, h * 0.5, pos + Vector3(0, h * 0.25, 0), Color("5a4030"))
	if leafy:   # round, soft, summery
		for k in 3:
			var b := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = h * (0.32 - k * 0.05); s.height = s.radius * 1.8
			b.mesh = s; b.material_override = Tex.mat([Color("5a9a48"), Color("6aaa50"), Color("7ab858")][k])
			b.position = pos + Vector3(randf_range(-0.3, 0.3), h * (0.55 + k * 0.14), randf_range(-0.3, 0.3))
			_set.add_child(b)
	else:       # pine
		for k in 3:
			_cyl(h * (0.28 - k * 0.07), h * 0.32, pos + Vector3(0, h * (0.42 + k * 0.18), 0), Color("3a6a40").lightened(k * 0.06), 0.0)


func _tufts(n: int, cx: float, cz: float, rx: float, rz: float, c := Color("7aa858")) -> void:
	for i in n:
		var t := _box(Vector3(0.06, randf_range(0.12, 0.3), 0.06), Vector3(cx + randf_range(-rx, rx), 0.08, cz + randf_range(-rz, rz)), c.lightened(randf() * 0.15))
		t.rotation = Vector3(randf_range(-0.3, 0.3), randf() * TAU, randf_range(-0.3, 0.3))
	for i in n / 6:   # little flowers
		var f := _box(Vector3(0.07, 0.07, 0.07), Vector3(cx + randf_range(-rx, rx), 0.16, cz + randf_range(-rz, rz)),
			[Color("f8e070"), Color("f0f0f0"), Color("e88aa8"), Color("a88ae8")][randi() % 4])
		f.material_override = _glow(f.material_override.albedo_color, 0.3)


func _window(pos: Vector3, size: Vector2, sky: Color, rot := 0.0) -> void:
	var fr := _box(Vector3(size.x + 0.12, size.y + 0.12, 0.08), pos, Color("f0ece0")); fr.rotation.y = rot
	var gl := _box(Vector3(size.x, size.y, 0.1), pos, sky); gl.rotation.y = rot
	gl.material_override = _glow(sky, 0.9)
	var bar := _box(Vector3(0.05, size.y, 0.12), pos, Color("f0ece0")); bar.rotation.y = rot
	var bar2 := _box(Vector3(size.x, 0.05, 0.12), pos, Color("f0ece0")); bar2.rotation.y = rot


func _set_bella() -> void:
	# the shelter: tiled floor, warm walls, kennel row on the left, the front desk on the right
	_box(Vector3(14, 0.05, 12), Vector3(0, 0.03, 0), Color("d8ccb4"))
	for i in 14:
		_box(Vector3(0.02, 0.055, 12), Vector3(-7 + i, 0.03, 0), Color("c4b89e"))
	_box(Vector3(14, 3.4, 0.3), Vector3(0, 1.7, -5.6), Color("e8d8b8"), true)
	_box(Vector3(0.3, 3.4, 12), Vector3(-7, 1.7, 0), Color("e8d8b8"), true)
	_box(Vector3(0.3, 3.4, 12), Vector3(7, 1.7, 0), Color("e8d8b8"), true)
	_box(Vector3(14, 0.9, 0.32), Vector3(0, 0.45, -5.58), Color("8ab0c8"))               # painted wainscot
	_box(Vector3(14.6, 0.2, 12.6), Vector3(0, 3.5, 0), Color("f4ece0"))
	for x in [-4.0, 0.0, 4.0]:
		var lamp := _box(Vector3(1.2, 0.08, 0.3), Vector3(x, 3.35, -1.0), Color("fff4d8")); lamp.material_override = _glow(Color("fff4d8"), 1.5)
	_sign("HOLLOWBROOK ANIMAL SHELTER", Vector3(0, 2.9, -5.42), Color("3a6a9a"))
	_sign("ADOPT  ♥  LOVE  ♥  REPEAT", Vector3(0, 2.45, -5.42), Color("c85a5a"), 0.007)
	_window(Vector3(-6.82, 2.0, 1.5), Vector2(1.6, 1.1), Color("fff0c8"), PI * 0.5)
	_window(Vector3(6.82, 2.0, -1.5), Vector2(1.6, 1.1), Color("fff0c8"), PI * 0.5)
	# kennels: bars, a name card, a blanket and bowl each
	var names := ["MAX", "DAISY", "BUSTER", "?", "LUNA"]
	for k in 5:
		var x := -6.0 + k * 3.0
		for side in [-1.45, 1.45]:
			_box(Vector3(0.08, 1.5, 2.4), Vector3(x + side, 0.75, -4.2), Color("a8b0b8"), true)
		for b in 9:
			_box(Vector3(0.03, 1.4, 0.03), Vector3(x - 1.2 + b * 0.3, 0.7, -3.0), Color("8a949e"))
		_box(Vector3(2.9, 0.05, 0.05), Vector3(x, 1.4, -3.0), Color("8a949e"))
		_box(Vector3(2.9, 0.05, 0.05), Vector3(x, 0.05, -3.0), Color("8a949e"))
		_box(Vector3(1.2, 0.08, 0.9), Vector3(x - 0.3, 0.08, -4.6), [Color("c84a3a"), Color("3a7ac8"), Color("e8c040"), Color("8ac8a0"), Color("c88ad8")][k])
		_cyl(0.14, 0.08, Vector3(x + 0.8, 0.06, -3.6), Color("c0c4c8"))
		_sign(names[k], Vector3(x, 1.65, -2.96), Color("2a2a2a"), 0.005)
		_box(Vector3(0.6, 0.3, 0.02), Vector3(x, 1.65, -2.98), Color("f8f4e8"))
		if k != 3 and randf() < 0.8:
			_box(Vector3(0.5, 0.25, 0.25), Vector3(x - 0.3, 0.25, -4.5), [Color("4a3a30"), Color("d8c8a8"), Color("2a2a2a"), Color("a86a3a")][k % 4])   # a sleeping dog
	var pup := _who("bella", Vector3(3.0, 0.05, -3.6), 0.55, 0.0, "idle")
	pup.set_meta("pup", true)
	# front desk, leashes on hooks, a corkboard of adopted dogs, treats jar
	_box(Vector3(2.6, 1.0, 0.8), Vector3(4.6, 0.5, 2.5), Color("8a6a4a"), true)
	_box(Vector3(2.8, 0.06, 1.0), Vector3(4.6, 1.03, 2.5), Color("c8a878"))
	_cyl(0.12, 0.25, Vector3(4.0, 1.18, 2.4), Color("e8f0f0"))
	_box(Vector3(0.3, 0.25, 0.03), Vector3(5.2, 1.18, 2.3), Color("2a2a2a"))
	_box(Vector3(0.04, 1.2, 1.8), Vector3(6.82, 1.6, 2.5), Color("b8945a"))
	for i in 8:
		_box(Vector3(0.05, 0.22, 0.18), Vector3(6.78, 1.3 + (i / 4) * 0.5, 1.85 + (i % 4) * 0.42), [Color("f0e8d8"), Color("e8d0b0"), Color("d8e8f0")][i % 3])
	for i in 4:
		_box(Vector3(0.04, 0.9, 0.04), Vector3(-6.82, 1.4, 2.0 + i * 0.4), [Color("c84a3a"), Color("3a7ac8"), Color("3aa86a"), Color("e8a030")][i])
	_who("mom", Vector3(-1.5, 0.05, 4.0), 0.95, PI * 0.8, "talk")
	_box(Vector3(0.5, 0.02, 0.36), Vector3(4.2, 1.07, 2.6), Color("f8f4e8"))     # adoption form on the desk
	_sign("ADOPTION FORM", Vector3(4.2, 1.09, 2.6), Color("3a6a9a"), 0.003).rotation.x = -PI * 0.5
	for i in 3:   # collars on a hook by the desk
		_box(Vector3(0.22, 0.05, 0.22), Vector3(5.6, 1.5 - i * 0.12, 3.38), [Color("c83a3a"), Color("3a7ac8"), Color("e8c040")][i])
	_steps = [["say", ["Mom: One dog, Elijah. ONE. Pick carefully. This is a forever thing.", "Elijah: Forever forever?", "Mom: Forever forever."]],
		["go", Vector3(0, 0, -1.6), "Walk down the row of kennels"],
		["say", ["(Most of the dogs are asleep. One little brown one with no name card is already at the bars, tail going like crazy.)"]],
		["use", Vector3(3.0, 0.8, -2.6), "E  Kneel down by the little one"],
		["say", ["Bella: *tiny bark* *licks your whole hand*", "Mom: ...Oh, she picked YOU, baby.", "Elijah: Her name's Bella. She looks like a Bella."]],
		["use", Vector3(5.6, 1.4, 3.2), "E  Pick her a collar"],
		["say", ["Elijah: The red one. She's a red collar dog.", "Shelter lady: Good eye. Now somebody's gotta sign for her."]],
		["use", Vector3(4.2, 1.1, 2.6), "E  Sign the adoption form"],
		["say", ["(In the 'NAME' box, in big crooked letters: B E L L A. Mom signs the rest.)", "Mom: Forever forever?", "Elijah: Forever forever."]]]


func _set_jordan() -> void:
	# a summer afternoon at the park: sandbox, swings, a slide, trees, a bench with juice boxes
	_tufts(90, 0, -1, 14, 10)
	_box(Vector3(5, 0.25, 5), Vector3(0, 0.12, -2), Color("ecd8a4"))
	for side in [-2.6, 2.6]:
		_box(Vector3(0.2, 0.4, 5.4), Vector3(side, 0.2, -2), Color("8a6a4a"), true)
		_box(Vector3(5.4, 0.4, 0.2), Vector3(0, 0.2, -2 + side), Color("8a6a4a"), true)
	_box(Vector3(0.5, 0.35, 0.45), Vector3(1.1, 0.4, -2.6), Color("e84a3a"))         # bucket
	_box(Vector3(0.6, 0.1, 0.6), Vector3(-1.2, 0.3, -1.2), Color("e8c040"))          # sand castle mould
	for k in 3:
		_box(Vector3(0.3, 0.25 + k * 0.08, 0.3), Vector3(-0.2 + k * 0.4, 0.38, -3.0), Color("d8c494"))   # a lumpy castle
	_box(Vector3(0.1, 0.06, 0.45), Vector3(0.6, 0.3, -1.0), Color("3a7ac8"))          # the shovel
	# swings
	for x in [-6.5, -3.5]:
		_box(Vector3(0.14, 2.6, 0.14), Vector3(x, 1.3, -6.0), Color("c84a3a"))
	_box(Vector3(3.2, 0.14, 0.14), Vector3(-5.0, 2.6, -6.0), Color("c84a3a"))
	for sx in [-5.6, -4.4]:
		for o in [-0.2, 0.2]:
			_box(Vector3(0.02, 1.9, 0.02), Vector3(sx + o, 1.6, -6.0), Color("8a8a8a"))
		_box(Vector3(0.5, 0.05, 0.25), Vector3(sx, 0.65, -6.0), Color("2a2a2a"))
	# slide
	_box(Vector3(1.2, 0.1, 1.2), Vector3(5.5, 1.6, -6), Color("e8b040"))
	for o in [Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(-0.5, 0, 0.5), Vector3(0.5, 0, 0.5)]:
		_box(Vector3(0.1, 1.6, 0.1), Vector3(5.5, 0.8, -6) + o, Color("3a7ac8"))
	var sl := _box(Vector3(0.8, 0.06, 3.0), Vector3(5.5, 0.85, -3.7), Color("e84a3a")); sl.rotation.x = -0.52
	for k in 5:
		_box(Vector3(0.7, 0.05, 0.06), Vector3(5.5, 0.3 + k * 0.3, -6.75), Color("8a8a8a"))
	# bench + juice boxes + Mom's bag
	_box(Vector3(2.0, 0.08, 0.5), Vector3(3.5, 0.5, 3.2), Color("8a6a4a"), true)
	_box(Vector3(2.0, 0.5, 0.08), Vector3(3.5, 0.85, 3.45), Color("8a6a4a"))
	_box(Vector3(0.1, 0.16, 0.07), Vector3(3.0, 0.62, 3.2), Color("e8a030"))
	_box(Vector3(0.1, 0.16, 0.07), Vector3(3.2, 0.62, 3.15), Color("8ac040"))
	_box(Vector3(0.5, 0.35, 0.2), Vector3(4.1, 0.72, 3.25), Color("c85a8a"))
	for p in [Vector3(-9, 0, -9), Vector3(8, 0, -10), Vector3(11, 0, -2), Vector3(-11, 0, 0), Vector3(-8, 0, 7), Vector3(9, 0, 7)]:
		_tree(p, randf_range(4.5, 6.5))
	_box(Vector3(30, 0.06, 1.6), Vector3(0, 0.03, 6.0), Color("c8bca4"))             # path
	_sign("PINECREST PARK", Vector3(0, 2.6, -9.5), Color("2a5a2a"))
	_box(Vector3(4.0, 0.9, 0.1), Vector3(0, 2.6, -9.55), Color("f0ecd8"))
	_who("jordan", Vector3(-0.6, 0.25, -2.4), 0.48, 0.0, "idle")
	_who("mom", Vector3(3.2, 0.05, 3.9), 0.95, PI * 0.8, "talk")
	_cyl(0.35, 0.3, Vector3(-0.8, 0.25, -1.2), Color("d8c08a"))           # a half-built sand tower
	_cyl(0.22, 0.25, Vector3(-0.8, 0.5, -1.2), Color("d8c08a"))
	_box(Vector3(0.3, 0.18, 0.2), Vector3(-1.4, 0.22, -0.7), Color("e84a3a"))   # a red bucket
	_steps = [["say", ["Mom: See that little boy? He's all by himself. Go say hi.", "Elijah: ...He's got a mad face.", "Mom: Maybe he just needs a friend."]],
		["go", Vector3(0, 0, -0.2), "Go to the sandbox"],
		["say", ["Little Jordan: ...That's MY sandbox.", "Little Jordan: ...You got a shovel?"]],
		["use", Vector3(0.6, 0.6, -1.0), "E  Share your shovel"],
		["say", ["Little Jordan: ...Mine?", "Elijah: Ours.", "Little Jordan: ...OURS. You're my best friend now. Okay?", "Elijah: Okay.", "Little Jordan: ...Help me make the castle. It needs a TOWER."]],
		["use", Vector3(-0.8, 0.6, -1.2), "E  Pat the tower down"],
		["say", ["Little Jordan: It's the best castle in the WHOLE park.", "Little Jordan: When we grow up we're gonna live in a castle. Both of us. And a dog.", "(Fourteen years later, he still says 'best friend' like it's the rules.)"]]]


func _set_shift() -> void:
	# the old apartment at night: kitchen, the phone on the wall, a little bed in the corner, the moon outside
	_box(Vector3(9, 0.05, 8), Vector3(0, 0.03, -0.5), Color("8a6a4a"))
	for i in 18:
		_box(Vector3(0.02, 0.055, 8), Vector3(-4.5 + i * 0.5, 0.03, -0.5), Color("7a5a3e"))
	_box(Vector3(9, 3, 0.2), Vector3(0, 1.5, -4.4), Color("c8b898"), true)
	_box(Vector3(0.2, 3, 8), Vector3(-4.5, 1.5, -0.5), Color("c8b898"), true)
	_box(Vector3(0.2, 3, 8), Vector3(4.5, 1.5, -0.5), Color("b8a888"), true)
	_box(Vector3(9.4, 0.2, 8.4), Vector3(0, 3.1, -0.5), Color("e8e0d0"))
	# kitchen run: counter, sink, cabinets, fridge with drawings
	_box(Vector3(4.0, 0.9, 0.7), Vector3(-2.2, 0.45, -3.9), Color("6a5a48"), true)
	_box(Vector3(4.1, 0.06, 0.75), Vector3(-2.2, 0.93, -3.9), Color("d8d0c0"))
	_box(Vector3(0.6, 0.06, 0.4), Vector3(-3.0, 0.94, -3.9), Color("a8b0b8"))
	_box(Vector3(4.0, 0.8, 0.4), Vector3(-2.2, 2.2, -4.1), Color("7a6a58"))
	_box(Vector3(0.9, 2.0, 0.8), Vector3(-4.0, 1.0, -2.6), Color("e8e8e4"), true)
	for i in 4:
		_box(Vector3(0.02, 0.22, 0.18), Vector3(-3.54, 1.2 + (i % 2) * 0.3, -2.8 + (i / 2) * 0.3), [Color("f0e070"), Color("a0d0f0"), Color("f0a0a0"), Color("b0f0b0")][i])
	var ph := _box(Vector3(0.2, 0.35, 0.1), Vector3(-1.0, 1.5, -4.28), Color("e8e8e0"))
	ph.material_override = _glow(Color("f0f0e8"), 0.4)
	_box(Vector3(0.02, 0.5, 0.02), Vector3(-1.1, 1.15, -4.25), Color("2a2a2a"))        # the cord
	_sign("MOM'S NUMBER\n(for emergencies only!!)", Vector3(-1.0, 1.95, -4.27), Color("c84a3a"), 0.004)
	_box(Vector3(0.6, 0.35, 0.02), Vector3(-1.0, 1.95, -4.29), Color("fff8c0"))
	# table, chairs, a cereal bowl left out
	_box(Vector3(1.2, 0.06, 0.9), Vector3(0.5, 0.75, -1.5), Color("a8845a"), true)
	_box(Vector3(0.08, 0.72, 0.08), Vector3(0.5, 0.36, -1.5), Color("8a6a4a"))
	for o in [-0.8, 0.8]:
		_box(Vector3(0.45, 0.45, 0.45), Vector3(0.5 + o, 0.23, -1.5), Color("8a6a4a"))
	_cyl(0.1, 0.06, Vector3(0.3, 0.81, -1.4), Color("e8e0d0"))
	_box(Vector3(0.2, 0.28, 0.08), Vector3(0.75, 0.92, -1.7), Color("e8b040"))
	# the little bed: dino blanket, a plush, a nightlight
	_box(Vector3(1.4, 0.4, 2.2), Vector3(3.2, 0.2, -2.6), Color("5a4a3a"), true)
	_box(Vector3(1.3, 0.12, 2.0), Vector3(3.2, 0.46, -2.6), Color("4a8a5a"))
	_box(Vector3(0.6, 0.15, 0.4), Vector3(3.2, 0.55, -3.4), Color("f0f0e8"))
	_box(Vector3(0.25, 0.3, 0.2), Vector3(3.5, 0.65, -3.2), Color("a87a5a"))
	var nl := _box(Vector3(0.12, 0.12, 0.05), Vector3(4.38, 0.4, -1.4), Color("90c0ff")); nl.material_override = _glow(Color("90c0ff"), 3.0)
	var nlt := OmniLight3D.new(); nlt.position = Vector3(4.1, 0.5, -1.4); nlt.omni_range = 3.0; nlt.light_color = Color("90b8ff"); nlt.light_energy = 0.8
	_set.add_child(nlt)
	# window: night sky, a big moon
	_window(Vector3(1.8, 1.9, -4.28), Vector2(1.6, 1.2), Color("1a2a5a"))
	var moon := _cyl(0.18, 0.02, Vector3(2.2, 2.15, -4.22), Color("f8f4d8")); moon.rotation.x = PI * 0.5
	moon.material_override = _glow(Color("f8f4d8"), 2.0)
	for i in 6:
		var st := _box(Vector3(0.03, 0.03, 0.02), Vector3(1.2 + randf() * 1.2, 1.5 + randf() * 0.8, -4.22), Color("ffffff"))
		st.material_override = _glow(Color("ffffff"), 2.0)
	_steps = [["say", ["(Age 6. The apartment is dark. The fridge hums. Mom's at her very first night shift at 911.)", "Elijah: ...I can't sleep."]],
		["use", Vector3(1.8, 1.7, -3.9), "E  Look out the window"],
		["say", ["(Red and blue lights slide across the ceiling. An ambulance, way down the street, no siren.)", "Elijah: ...Somebody's having a bad night. Mom's helping them. Right now."]],
		["use", Vector3(-1.0, 1.4, -3.8), "E  Call Mom's number"],
		["say", ["Mom: Hollowbrook 911, what's your emergency?", "Elijah: ...Mom? It's me. It's too quiet.", "Mom: Baby. ...Okay. Okay. You did the right thing calling. You're safe. The door's locked?", "Elijah: Yeah.", "Mom: Then get in bed, and stay on the line with me. I'll talk until you fall asleep. That's what we do here. We don't hang up."]],
		["use", Vector3(3.2, 0.8, -1.8), "E  Get in bed, phone on the pillow"],
		["say", ["Mom: ...and then the dog - no, we don't have a dog yet, baby - and then the dog says...", "(You never heard the end of that story. You were asleep before she finished.)"]]]


func _set_radio() -> void:
	# shop class: workbenches, a pegboard of tools, lockers, junk bins, posters, sawdust
	_box(Vector3(12, 0.05, 9), Vector3(0, 0.03, -1), Color("8e8c84"))
	_box(Vector3(12, 3.4, 0.2), Vector3(0, 1.7, -5.4), Color("c8c0a8"), true)
	_box(Vector3(0.2, 3.4, 9), Vector3(-6, 1.7, -1), Color("b8b098"), true)
	_box(Vector3(0.2, 3.4, 9), Vector3(6, 1.7, -1), Color("b8b098"), true)
	_box(Vector3(12.4, 0.2, 9.4), Vector3(0, 3.5, -1), Color("e8e4d8"))
	for x in [-3.0, 0.0, 3.0]:
		var lamp := _box(Vector3(1.6, 0.08, 0.3), Vector3(x, 3.3, -2.0), Color("f4fff8")); lamp.material_override = _glow(Color("f4fff8"), 1.4)
	_sign("SHOP 104 - SAFETY GLASSES ON!", Vector3(0, 2.9, -5.28), Color("c84a3a"))
	_box(Vector3(5.0, 0.5, 0.02), Vector3(0, 2.9, -5.29), Color("f8e070"))
	# pegboard + tools
	_box(Vector3(3.6, 1.4, 0.05), Vector3(-2.0, 1.9, -5.27), Color("b89868"))
	for i in 10:
		_box(Vector3(0.08, randf_range(0.25, 0.5), 0.04), Vector3(-3.6 + i * 0.36, 1.9 + randf_range(-0.3, 0.3), -5.22), [Color("c84a3a"), Color("8a8e94"), Color("e8a030"), Color("2a2a2e")][i % 4])
	# the main bench, a vise, a soldering iron, a junk drawer spilled out
	_box(Vector3(4.2, 0.9, 1.3), Vector3(0, 0.45, -3.1), Color("6a5038"), true)
	_box(Vector3(4.3, 0.08, 1.4), Vector3(0, 0.94, -3.1), Color("8a6a48"))
	_box(Vector3(0.3, 0.25, 0.3), Vector3(1.8, 1.1, -3.4), Color("3a4a5a"))
	_box(Vector3(0.4, 0.04, 0.04), Vector3(0.8, 1.0, -2.8), Color("c8c8c8"))
	_box(Vector3(0.6, 0.3, 0.4), Vector3(0, 1.13, -3.1), Color("4a4a50"))                # radio case
	var dial := _cyl(0.06, 0.03, Vector3(0.18, 1.18, -2.88), Color("e8e0d0")); dial.rotation.x = PI * 0.5
	for i in 12:
		_box(Vector3(randf_range(0.04, 0.12), 0.03, randf_range(0.04, 0.12)), Vector3(randf_range(-1.8, -0.8), 0.99, randf_range(-3.6, -2.6)),
			[Color("2a8a4a"), Color("c8a040"), Color("8a8e94"), Color("c84a3a"), Color("2a2a2e")][randi() % 5])
	_box(Vector3(0.12, 0.18, 0.08), Vector3(-1.4, 1.06, -2.6), Color("2a2a2e"))          # speaker
	_box(Vector3(0.1, 0.1, 0.1), Vector3(-0.6, 1.03, -2.6), Color("c87a3a"))             # coil
	_box(Vector3(0.02, 0.6, 0.02), Vector3(0.6, 1.28, -2.6), Color("c8c8d0"))            # antenna
	# side benches, stools, lockers, a bin of scrap, sawdust
	for x in [-4.4, 4.4]:
		_box(Vector3(1.4, 0.9, 3.0), Vector3(x, 0.45, 0.5), Color("6a5038"), true)
		for k in 2:
			_cyl(0.2, 0.65, Vector3(x * 0.78, 0.33, -0.2 + k * 1.4), Color("2a2a2e"))
	for i in 5:
		_box(Vector3(0.6, 1.9, 0.5), Vector3(-5.6, 0.95, -4.0 + i * 0.62), Color("4a6a8a"), true)
		_box(Vector3(0.02, 0.15, 0.3), Vector3(-5.28, 1.5, -4.0 + i * 0.62), Color("2a3a4a"))
	_box(Vector3(0.8, 0.7, 0.6), Vector3(5.3, 0.35, -4.4), Color("3a6a3a"), true)
	for i in 14:
		_box(Vector3(0.06, 0.003, 0.06), Vector3(randf_range(-2, 2), 0.06, randf_range(-2.5, -1.5)), Color("d8c090"))
	_window(Vector3(5.88, 2.0, -1.5), Vector2(2.2, 1.2), Color("bcdcf0"), PI * 0.5)
	_who("mina", Vector3(1.6, 0.05, -1.9), 0.85, PI * 0.85, "talk")
	_steps = [["say", ["Mina: Okay, new guy. Mr. Hale says we have to build a radio from a kit. I don't do kits.", "Mina: We're building it from the junk drawer. Hand me stuff when I say."]],
		["use", Vector3(-1.4, 1.1, -2.4), "E  Hand Mina the speaker"],
		["use", Vector3(-0.6, 1.1, -2.4), "E  Hand Mina the coil"],
		["use", Vector3(0.6, 1.2, -2.4), "E  Hold the antenna steady"],
		["say", ["Mina: Solder... THERE. Flip it on.", "RADIO: (static) ...808s... (a beat drops - some kid called Octave, on the college station)", "Mina: Wait - tune it. Slowly."]],
		["use", Vector3(0.0, 1.15, -2.4), "E  Turn the tuning dial"],
		["say", ["RADIO: ...weather for Hollowbrook, sunny, high of seventy... (click) ...a cappella gospel hour... (click) ...the beat again.", "Mina: We built a RADIO. From JUNK. Elijah. We're geniuses.", "Elijah: You built it. I held stuff.", "Mina: Holding stuff is a job. You're hired. Forever."]]]


func _set_knee() -> void:
	# a quiet street at golden hour: a row of houses, lawns, a mailbox, the hill you shouldn't have ridden down
	_tufts(60, -4.5, -2, 2.2, 8)
	_tufts(60, 6.5, -2, 3.0, 8)
	_box(Vector3(3, 0.08, 20), Vector3(0, 0.04, -2), Color("b8b4ac"))                    # sidewalk
	for i in 10:
		_box(Vector3(3.02, 0.085, 0.03), Vector3(0, 0.04, -11 + i * 2.0), Color("9a968e"))
	_box(Vector3(6, 0.04, 20), Vector3(-4.5, 0.02, -2), Color("4a4a4e"))                 # road
	for i in 6:
		_box(Vector3(0.15, 0.045, 1.2), Vector3(-4.5, 0.025, -10 + i * 3.4), Color("e8d870"))
	var bike := _box(Vector3(1.5, 0.5, 0.08), Vector3(-0.6, 0.12, 0.8), Color("3a8ac8"))
	bike.rotation.x = -1.4
	for o in [-0.6, 0.6]:
		var wh := _cyl(0.32, 0.06, Vector3(-0.6 + o, 0.08, 0.8), Color("1a1a1a")); wh.rotation.x = 0.0
	_box(Vector3(0.08, 0.3, 0.5), Vector3(-1.2, 0.12, 0.8), Color("e8e8e8"))              # handlebar streamers
	# Anna's house + porch, and the neighbours
	for hz in [-9.0, -2.0, 5.0]:
		var c: Color = [Color("b8ac90"), Color("a8c0c8"), Color("d8b0a0")][int(hz + 9) / 7 % 3]
		_box(Vector3(5, 3, 5), Vector3(6.5, 1.5, hz - 1), c, true)
		var roof := _box(Vector3(5.6, 0.25, 5.6), Vector3(6.5, 3.1, hz - 1), Color("6a4a3a")); roof.rotation.x = 0.0
		_cyl(3.9, 1.3, Vector3(6.5, 3.85, hz - 1), Color("6a4a3a"), 0.0).scale = Vector3(1, 1, 0.75)
		_window(Vector3(3.98, 1.7, hz - 2.4), Vector2(1.0, 0.8), Color("ffe0a0"), PI * 0.5)
	_box(Vector3(0.1, 2, 1.1), Vector3(3.98, 1.0, -2.2), Color("6a3a2a"))
	_box(Vector3(1.6, 0.3, 2.4), Vector3(3.2, 0.15, -2.2), Color("8a8a84"), true)
	_box(Vector3(0.12, 1.1, 0.12), Vector3(1.8, 0.55, 1.2), Color("5a5a60"))                # mailbox
	_box(Vector3(0.25, 0.25, 0.45), Vector3(1.8, 1.15, 1.2), Color("3a5a8a"))
	for i in 8:
		_box(Vector3(0.06, 0.8, 0.06), Vector3(3.2, 0.4, 2.0 + i * 0.5), Color("f0ece0"))
	_box(Vector3(0.05, 0.08, 4.0), Vector3(3.2, 0.7, 3.75), Color("f0ece0"))
	for p in [Vector3(9.5, 0, -12), Vector3(10, 0, 3), Vector3(-9, 0, -6), Vector3(-9.5, 0, 4)]:
		_tree(p, randf_range(5, 6.5))
	_who("civ", Vector3(3.2, 0.3, -1.8), 0.95, -PI * 0.5, "idle")
	_who("anna", Vector3(3.0, 0.3, -3.0), 0.62, -PI * 0.6, "idle")
	_steps = [["say", ["(Age 9. A new bike. A big hill. No brakes. A VERY bad idea.)", "Elijah: OW. Ow ow ow.", "Little Anna: ...Mom. MOM. That boy's bleeding."]],
		["go", Vector3(2.0, 0.0, -1.8), "Limp over to the porch"],
		["use", Vector3(2.6, 1.0, -1.8), "E  Show her your knee"],
		["say", ["Dana: Okay, tough guy. Plain bandage, or dinosaurs?"]],
		["use", Vector3(3.2, 1.0, -1.6), "E  Pick the dinosaur bandage. Obviously."],
		["say", ["Dana: Ooh. That's a good one. Anna, baby, get my kit.", "Dana: This'll sting for one second. Ready? Look at Anna.", "Little Anna: ...Your bike is really cool.", "Elijah: ...Thanks. OW.", "Dana: Dinosaurs. Good choice. Very brave dinosaurs.", "Dana: All done. You get back on that bike tomorrow, okay? Brakes first.", "(Anna didn't talk again for two years. But she waved every time you rode by.)"]]]


func _set_lake() -> void:
	# Lake Merrin at sunset: the dock, cattails, pines on the far shore, Ray's tackle box and old truck
	_tufts(50, -6, 5, 6, 2.5)
	_tufts(50, 6, 5, 6, 2.5)
	var water := _box(Vector3(60, 0.1, 34), Vector3(0, -0.15, -18), Color("4a7aa8"))
	water.material_override = _glow(Color("6a8ab8"), 0.35)
	for i in 14:   # sun sparkle on the water
		var sp := _box(Vector3(randf_range(0.6, 2.0), 0.02, 0.08), Vector3(randf_range(-4, 4), -0.08, -10 - i * 1.4), Color("fff0c0"))
		sp.material_override = _glow(Color("fff0c0"), 2.0)
	var sun := _cyl(3.0, 0.1, Vector3(0, 6, -36), Color("ffd890")); sun.rotation.x = PI * 0.5
	sun.material_override = _glow(Color("ffd890"), 2.5)
	_box(Vector3(60, 0.3, 4), Vector3(0, 0.05, 1.5), Color("7a9a5a"))                     # near shore
	_box(Vector3(2, 0.2, 11), Vector3(0, 0.1, -4.5), Color("8a6a4a"), true)               # dock
	for i in 22:
		_box(Vector3(2.02, 0.21, 0.03), Vector3(0, 0.1, 0.9 - i * 0.5), Color("6a4a30"))
	for k in 6:
		_box(Vector3(0.2, 1.4, 0.2), Vector3(0.9 * (1 if k % 2 else -1), -0.4, -0.5 - (k / 2) * 4.5), Color("5a4a38"))
	for i in 16:   # cattails
		var x := randf_range(-9, -2) if i % 2 else randf_range(2, 9)
		_box(Vector3(0.03, 1.1, 0.03), Vector3(x, 0.4, randf_range(-1.5, 0.2)), Color("6a8a4a"))
		_box(Vector3(0.07, 0.22, 0.07), Vector3(x, 0.95, randf_range(-1.5, 0.2)), Color("6a4a30"))
	for i in 9:   # the far shore
		_tree(Vector3(-24 + i * 6 + randf_range(-1, 1), 0, -34), randf_range(6, 9), false)
	_box(Vector3(60, 0.6, 3), Vector3(0, 0.0, -34), Color("4a6a3a"))
	# Ray's spot: tackle box, cooler, a folding chair, the old pickup by the trees
	_box(Vector3(0.5, 0.25, 0.3), Vector3(-0.5, 0.32, -7.2), Color("3a6a3a"))
	_box(Vector3(0.6, 0.4, 0.4), Vector3(0.5, 0.4, -6.4), Color("e8e8e8"))
	_box(Vector3(0.5, 0.04, 0.5), Vector3(-0.5, 0.55, -6.0), Color("3a5a8a"))
	_box(Vector3(2.2, 1.0, 4.4), Vector3(-6.5, 0.8, 3.5), Color("8a3a2a"), true)
	_box(Vector3(2.0, 0.8, 1.8), Vector3(-6.5, 1.6, 2.6), Color("8a3a2a"))
	_box(Vector3(1.9, 0.5, 0.04), Vector3(-6.5, 1.7, 1.68), Color("2a3440"))
	for o in [Vector3(-1.1, 0, 1.8), Vector3(1.1, 0, 1.8), Vector3(-1.1, 0, -1.6), Vector3(1.1, 0, -1.6)]:
		var wh := _cyl(0.4, 0.3, Vector3(-6.5, 0.4, 3.5) + o, Color("1a1a1a")); wh.rotation.z = PI * 0.5
	_who("ray", Vector3(-0.5, 0.2, -6.0), 0.95, PI * 0.5, "idle")
	_who("jordan", Vector3(0.6, 0.2, -1.2), 0.75, PI, "idle")
	_sign("LAKE MERRIN - NO SWIMMING", Vector3(-4, 1.5, 2.2), Color("2a4a2a"), 0.007)
	_box(Vector3(2.4, 0.5, 0.06), Vector3(-4, 1.5, 2.17), Color("f0ecd8"))
	_box(Vector3(0.1, 1.5, 0.1), Vector3(-4, 0.75, 2.12), Color("6a4a30"))
	_cyl(0.09, 0.12, Vector3(0.5, 0.26, -8.0), Color("6a8a5a"))       # the bait can
	_sign("WORMS", Vector3(0.5, 0.27, -7.9), Color("f0f0e0"), 0.002)
	_steps = [["say", ["Ray: First time fishing? Both of you? ...Your mothers are gonna owe me.", "Little Jordan: Can we catch a SHARK?", "Ray: It's a lake, son."]],
		["go", Vector3(0, 0.2, -7.5), "Walk to the end of the dock"],
		["use", Vector3(0.5, 0.6, -8.0), "E  Put a worm on the hook"],
		["say", ["Little Jordan: EW. EW. It's MOVING. I'm not touching it. I'm not touching it!", "Ray: The worm don't bite, son.", "Little Jordan: You don't KNOW that."]],
		["use", Vector3(0, 0.9, -8.6), "E  Cast your line"],
		["say", ["Ray: Now you wait. That's the whole trick. The lake gives you what you need, when it's ready.", "Little Jordan: ...I'm bored.", "Ray: That's the other trick."]],
		["use", Vector3(0, 0.9, -8.6), "E  Reel it in! It's pulling!"],
		["say", ["Elijah: I GOT ONE! RAY! I GOT ONE!", "Ray: Look at that. First fish. Hold it up - your mom's gonna want a picture."]],
		["use", Vector3(-0.6, 1.2, -7.2), "E  Smile for Ray's camera"],
		["say", ["(Click. Years later that picture is still on Ray's camp wall: two little boys, one tiny fish, two huge smiles.)", "Ray: You ever need somewhere quiet, kid... you know where my camp is."]]]


## One glowing shard. Joins the "stash" group so Bella's nose finds it.
class Fragment extends Node3D:
	var mem: Node
	var mid := ""
	var n := 0
	var opened := false
	var sniffed := false
	var hidden := true
	var goodies := false
	var enabled := false     # crew 'search' orders skip it: it's yours to pick up
	var _mi: MeshInstance3D
	var _l: OmniLight3D
	var _t := 0.0

	func _ready() -> void:
		add_to_group("stash"); add_to_group("interact"); add_to_group("fragments")
		_mi = MeshInstance3D.new()
		var pm := PrismMesh.new(); pm.size = Vector3(0.18, 0.32, 0.08)
		_mi.mesh = pm
		var m := StandardMaterial3D.new(); m.albedo_color = Color("ffe0a0"); m.emission_enabled = true
		m.emission = Color("ffc860"); m.emission_energy_multiplier = 1.2; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = 0.85
		_mi.material_override = m
		_mi.visibility_range_end = 40.0
		add_child(_mi)
		_l = OmniLight3D.new(); _l.light_color = Color("ffd27a"); _l.omni_range = 2.5; _l.light_energy = 0.5
		_l.distance_fade_enabled = true; _l.distance_fade_begin = 25.0; _l.distance_fade_length = 8.0
		add_child(_l)

	func has_loot() -> bool:
		return not opened

	## Bella found it: it lights right up so you can't miss it.
	func reveal() -> void:
		sniffed = true
		_l.light_energy = 2.2; _l.omni_range = 5.0

	func prompt() -> String:
		return "E  Pick up the memory fragment" if not opened else ""

	func interact(p: Node) -> void:
		if opened:
			return
		opened = true
		remove_from_group("interact"); remove_from_group("stash"); remove_from_group("fragments")
		if p and p.get("focus") == self:
			p.focus = null
		var id: String = mid
		mem.picked_keys.append("%s:%d" % [mid, n])
		hide()
		set_process(false)
		mem.picked_id(id)
		queue_free()

	func _process(d: float) -> void:
		_t += d
		_mi.rotation.y = _t * 1.6
		_mi.position.y = sin(_t * 2.0) * 0.08
