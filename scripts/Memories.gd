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


func build() -> void:
	for m in LIST:
		found[m["id"]] = 0
		for i in 3:
			var sp: Vector2 = m["spots"][i]
			var f := Fragment.new()
			f.mem = self; f.mid = m["id"]; f.n = i
			w.add_child(f)
			f.global_position = Vector3(sp.x, w.height_at(sp.x, sp.y) + 0.7, sp.y)


func _mem(id: String) -> Dictionary:
	for m in LIST:
		if m["id"] == id:
			return m
	return {}


func picked(f: Node) -> void:
	var id: String = f.mid
	var m := _mem(id)
	found[id] = int(found[id]) + 1
	Game.stat("fragments", 1)
	Sfx.ui("blip", -2.0)
	var n: int = found[id]
	Game.card.emit({"head": "Memory fragment", "title": m["title"], "sub": "%d of 3 found" % n if n < 3 else "Memory complete...",
		"stars": n, "accent": Color("ffd27a")})
	if n >= 3:
		Game.journal_note("Remembered: " + String(m["title"]).capitalize())
		var hud := get_tree().get_first_node_in_group("hud")
		if hud and active == "":
			hud.dialogue(["Elijah: ...Wait. I remember this.", "(Everything goes warm and quiet. " + String(m["age"]) + ")"], func(): start(id))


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
	call("_set_" + id)
	p.global_position = FB + Vector3(0, 0.4, 6)
	p.yaw = 0.0
	# warm, hazy tint over everything
	_tint = CanvasLayer.new(); _tint.layer = 4; add_child(_tint)
	var cr := ColorRect.new(); cr.set_anchors_preset(Control.PRESET_FULL_RECT); cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = "shader_type canvas_item; uniform sampler2D s : hint_screen_texture; void fragment(){ vec3 c = texture(s, SCREEN_UV).rgb; float l = dot(c, vec3(0.3,0.59,0.11)); vec3 sep = vec3(l*1.08+0.04, l*0.92+0.02, l*0.72); c = mix(c, sep, 0.55); float v = distance(SCREEN_UV, vec2(0.5)); c *= 1.0 - smoothstep(0.35, 0.8, v) * 0.55; c += vec3(0.05,0.03,0.0); COLOR = vec4(c, 1.0); }"
	var sm := ShaderMaterial.new(); sm.shader = sh; cr.material = sm
	_tint.add_child(cr)
	var m := _mem(id)
	Game.card.emit({"head": "Memory", "title": m["title"], "sub": m["age"], "stars": -1, "accent": Color("ffd27a")})
	_next()


func _end() -> void:
	var m := _mem(active)
	done[active] = true
	for k in m["give"]:
		Game.inventory[k] = Game.count(k) + int(m["give"][k])
	Game.stat("memories", 1)
	var rows: Array = [["Reward", m["reward"]], ["Memories", "%d / %d" % [done.size(), LIST.size()]]]
	active = ""
	_goal = Vector3.INF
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


func _sign(t: String, pos: Vector3, c := Color("2a2a2a"), px := 0.01) -> void:
	var l := Label3D.new(); l.text = t; l.font_size = 64; l.pixel_size = px; l.modulate = c; l.position = pos
	l.outline_size = 0
	_set.add_child(l)


func _set_bella() -> void:
	_box(Vector3(14, 0.05, 6), Vector3(0, 0.03, -2), Color("c8c0b0"))
	_box(Vector3(14, 3.2, 0.3), Vector3(0, 1.6, -5.2), Color("d8d0c0"), true)
	_sign("HOLLOWBROOK ANIMAL SHELTER\nADOPT LOVE", Vector3(0, 2.6, -5.0), Color("3a6a9a"))
	for k in 5:
		var x := -6.0 + k * 3.0
		for side in [-1.4, 1.4]:
			_box(Vector3(0.06, 1.4, 2.4), Vector3(x + side, 0.7, -3.8), Color("a8b0b8"), true)
		_box(Vector3(2.6, 1.3, 0.04), Vector3(x, 0.65, -2.6), Color("9aa4ae"))     # wire front (see-through-ish)
		_box(Vector3(1.0, 0.1, 0.8), Vector3(x, 0.08, -4.2), [Color("c84a3a"), Color("3a7ac8"), Color("e8c040")][k % 3])
	var pup := _who("bella", Vector3(3.0, 0.05, -3.4), 0.55, 0.0, "idle")
	pup.set_meta("pup", true)
	_who("mom", Vector3(-1.5, 0.05, 4.0), 0.95, PI * 0.8, "talk")
	_steps = [["say", ["Mom: One dog, Elijah. ONE. Pick carefully. This is a forever thing.", "Elijah: Forever forever?", "Mom: Forever forever."]],
		["go", Vector3(0, 0, -1.6), "Walk down the row of kennels"],
		["say", ["(Most of the dogs are asleep. One little brown one is already at the wire, tail going like crazy.)"]],
		["use", Vector3(3.0, 0.8, -2.2), "E  Kneel down by the little one"],
		["say", ["Bella: *tiny bark* *licks your whole hand*", "Mom: ...Oh, she picked YOU, baby.", "Elijah: Her name's Bella. She looks like a Bella.", "Mom: Forever forever?", "Elijah: Forever forever."]]]


func _set_jordan() -> void:
	_box(Vector3(5, 0.25, 5), Vector3(0, 0.12, -2), Color("e8d4a0"))
	for side in [-2.6, 2.6]:
		_box(Vector3(0.2, 0.4, 5.4), Vector3(side, 0.2, -2), Color("8a6a4a"), true)
	_box(Vector3(0.5, 0.3, 0.4), Vector3(1.0, 0.35, -2.5), Color("e84a3a"))     # bucket
	_box(Vector3(2.2, 2.5, 0.2), Vector3(-6, 1.25, -4), Color("e8b040"), true)   # slide
	_box(Vector3(0.6, 0.1, 3.0), Vector3(-6, 1.0, -2.4), Color("e84a3a"))
	_sign("PINECREST PARK", Vector3(0, 2.6, -6.0), Color("2a5a2a"))
	_who("jordan", Vector3(-0.6, 0.25, -2.4), 0.48, 0.0, "idle")
	_who("mom", Vector3(3.5, 0.05, 4.0), 0.95, PI * 0.8, "talk")
	_steps = [["say", ["Mom: See that little boy? He's all by himself. Go say hi.", "Elijah: ...He's got a mad face.", "Mom: Maybe he just needs a friend."]],
		["go", Vector3(0, 0, -0.2), "Go to the sandbox"],
		["say", ["Little Jordan: ...That's MY sandbox.", "Little Jordan: ...You got a shovel?"]],
		["use", Vector3(-0.3, 0.6, -1.6), "E  Share your shovel"],
		["say", ["Little Jordan: ...Mine?", "Elijah: Ours.", "Little Jordan: ...OURS. You're my best friend now. Okay?", "Elijah: Okay.", "(Fourteen years later, he still says it like it's the rules.)"]]]


func _set_shift() -> void:
	_box(Vector3(8, 0.05, 6), Vector3(0, 0.03, -1), Color("8a6a4a"))
	_box(Vector3(8, 3, 0.2), Vector3(0, 1.5, -4), Color("c8c0a0"), true)
	_box(Vector3(3, 0.9, 0.7), Vector3(-2, 0.45, -3.4), Color("6a5a48"), true)    # counter
	var ph := _box(Vector3(0.2, 0.08, 0.3), Vector3(-1.5, 0.95, -3.4), Color("e8e8e0"))
	ph.material_override = _glow(Color("e8e8e0"), 0.6)
	_box(Vector3(1.6, 0.5, 2.2), Vector3(2.5, 0.25, -2), Color("3a5a8a"), true)    # little bed
	_box(Vector3(0.5, 0.2, 0.7), Vector3(2.5, 0.6, -2.8), Color("f0f0e8"))
	_box(Vector3(1.4, 1.0, 0.06), Vector3(0, 1.8, -3.88), Color("1a2a4a"))       # window, night
	_box(Vector3(0.12, 0.12, 0.02), Vector3(0.3, 2.1, -3.84), Color("f0f0d0"))
	_sign("MOM'S NUMBER\n(for emergencies only!!)", Vector3(-1.5, 1.6, -3.85), Color("c84a3a"), 0.004)
	_steps = [["say", ["(Age 6. The apartment is dark. The fridge hums. Mom's at her first night shift at 911.)", "Elijah: ...I can't sleep."]],
		["use", Vector3(-1.5, 1.0, -3.0), "E  Call Mom's number"],
		["say", ["Mom: Hollowbrook 911, what's your emergency?", "Elijah: ...Mom? It's me. It's too quiet.", "Mom: Baby. ...Okay. Okay. You did the right thing calling. You're safe. The door's locked?", "Elijah: Yeah.", "Mom: Then get in bed, and stay on the line with me. I'll talk until you fall asleep. That's what we do here. We don't hang up."]],
		["use", Vector3(2.5, 0.8, -1.5), "E  Get in bed, phone on the pillow"],
		["say", ["Mom: ...and then Bella - no, we don't have a dog yet - and then the dog says...", "(You never heard the end of that story. You were asleep before she finished.)"]]]


func _set_radio() -> void:
	_box(Vector3(10, 0.05, 7), Vector3(0, 0.03, -1), Color("9a9a90"))
	_box(Vector3(10, 3, 0.2), Vector3(0, 1.5, -4.4), Color("b8b0a0"), true)
	_box(Vector3(4, 0.9, 1.2), Vector3(0, 0.45, -3), Color("6a5038"), true)
	_sign("SHOP 104 - SAFETY GLASSES ON!", Vector3(0, 2.5, -4.25), Color("c84a3a"))
	_box(Vector3(0.6, 0.3, 0.4), Vector3(0, 1.05, -3), Color("4a4a50"))           # radio case
	_who("mina", Vector3(1.6, 0.05, -1.9), 0.85, PI * 0.85, "talk")
	_steps = [["say", ["Mina: Okay, new guy. Mr. Hale says we have to build a radio from a kit. I don't do kits.", "Mina: We're building it from the junk drawer. Hand me stuff when I say."]],
		["use", Vector3(-1.4, 1.0, -2.6), "E  Hand Mina the speaker"],
		["use", Vector3(-0.6, 1.0, -2.6), "E  Hand Mina the coil"],
		["use", Vector3(0.6, 1.0, -2.6), "E  Hold the antenna steady"],
		["say", ["Mina: Solder... THERE. Flip it on.", "RADIO: (static) ...808s... (a beat drops - this kid called Octave, on the college station)", "Mina: We built a RADIO. From JUNK. Elijah. We're geniuses.", "Elijah: You built it. I held stuff.", "Mina: Holding stuff is a job. You're hired. Forever."]]]


func _set_knee() -> void:
	_box(Vector3(3, 0.08, 14), Vector3(0, 0.04, -2), Color("b0aca4"))           # sidewalk
	var bike := _box(Vector3(1.5, 0.5, 0.1), Vector3(-0.6, 0.25, 0.5), Color("3a8ac8"))
	bike.rotation.z = 1.4
	_box(Vector3(5, 3, 4), Vector3(4.5, 1.5, -5), Color("b8ac90"), true)          # Anna's house
	_box(Vector3(1.2, 2, 0.1), Vector3(3.0, 1.0, -2.95), Color("6a3a2a"))
	_box(Vector3(2.4, 0.3, 1.4), Vector3(3.0, 0.15, -2.2), Color("8a8a84"), true)  # porch step
	_who("civ", Vector3(3.0, 0.3, -2.0), 0.95, PI, "idle")
	_who("anna", Vector3(1.9, 0.3, -2.3), 0.62, PI * 0.9, "idle")
	_steps = [["say", ["(Age 9. A new bike. A big hill. No brakes. A VERY bad idea.)", "Elijah: OW. Ow ow ow.", "Little Anna: ...Mom. MOM. That boy's bleeding."]],
		["go", Vector3(3.0, 0.3, -0.8), "Limp over to the porch"],
		["use", Vector3(3.0, 1.0, -1.4), "E  Show her your knee"],
		["say", ["Dana: Ooh. That's a good one. Anna, baby, get my kit.", "Dana: This'll sting for one second. Ready? Look at Anna.", "Little Anna: ...Your bike is really cool.", "Elijah: ...Thanks. OW.", "Dana: All done. You get back on that bike tomorrow, okay? Brakes first.", "(Anna didn't talk again for two years. But she waved every time you rode by.)"]]]


func _set_lake() -> void:
	var water := _box(Vector3(40, 0.1, 30), Vector3(0, -0.15, -18), Color("3a6a8a"))
	water.material_override = _glow(Color("3a6a9a"), 0.25)
	_box(Vector3(2, 0.2, 10), Vector3(0, 0.1, -4), Color("8a6a4a"), true)           # dock
	for k in 4:
		_box(Vector3(0.2, 1.2, 0.2), Vector3(0.9 * (1 if k % 2 else -1), -0.4, -1 - (k / 2) * 5.0), Color("5a4a38"))
	_who("ray", Vector3(-0.5, 0.2, -6.0), 0.95, PI * 0.5, "idle")
	_who("jordan", Vector3(0.6, 0.2, -1.2), 0.75, PI, "idle")
	_sign("LAKE MERRIN - NO SWIMMING", Vector3(-5, 1.5, 2), Color("2a4a2a"))
	_steps = [["say", ["Ray: First time fishing? Both of you? ...Your mothers are gonna owe me.", "Little Jordan: Can we catch a SHARK?", "Ray: It's a lake, son."]],
		["go", Vector3(0, 0.2, -7.5), "Walk to the end of the dock"],
		["use", Vector3(0, 0.9, -8.6), "E  Cast your line"],
		["say", ["Ray: Now you wait. That's the whole trick. The lake gives you what you need, when it's ready.", "Little Jordan: ...I'm bored.", "Ray: That's the other trick."]],
		["use", Vector3(0, 0.9, -8.6), "E  Reel it in! It's pulling!"],
		["say", ["Elijah: I GOT ONE! RAY! I GOT ONE!", "Ray: Look at that. First fish. Hold it up - your mom's gonna want a picture.", "Ray: You ever need somewhere quiet, kid... you know where my camp is."]]]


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

	func interact(_p: Node) -> void:
		if opened:
			return
		opened = true
		remove_from_group("interact")
		mem.picked(self)
		queue_free()

	func _process(d: float) -> void:
		_t += d
		_mi.rotation.y = _t * 1.6
		_mi.position.y = sin(_t * 2.0) * 0.08
