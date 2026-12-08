class_name CampLife
extends Node
## Camp life: projects you build at Ray's camp with stuff you scavenge, Mina's workbench gun mods,
## a med tent to rest in, and the fence that has to hold on horde nights.
## The people you rescue run the place: Tyler mans the watchtower, Marcus the garden, Rosa the oven,
## Mr. Okafor the med tent.

static var fence_hp := 100.0
static var fence_max := 100.0

var w: Node
var _built := {}                 # id -> Node3D
var _board: Usable
var _guard_t := 0.0
var _thump_t := 0.0
var _rest_cd := 0.0
var _warned := 100
var _raid := false

## id: [name, cost, what it does, where (camp-local x, z), facing]
const PROJECTS := {
	"tower": ["Watchtower", {"scrap": 10, "wood": 6}, "Tyler keeps watch and shoots anything near the fence", Vector2(11.0, -9.0)],
	"walls": ["Steel fence", {"scrap": 12, "wood": 8}, "Sheet-metal on the fence: holds twice as long on horde nights", Vector2.ZERO],
	"bench": ["Mina's workbench", {"scrap": 8, "wood": 4}, "Gun mods: bigger mags, steadier aim, faster reloads", Vector2(8.5, 3.5)],
	"medtent": ["Med tent", {"fiber": 4, "bandage": 2}, "Rest to heal all the way. Mr. Okafor makes extra bandages", Vector2(-11.0, 5.5)],
	"garden": ["Garden", {"wood": 4, "berries": 3}, "Canned food and berries in the crate every day", Vector2(-10.0, -7.0)],
	"oven": ["Rosa's oven", {"scrap": 6, "stone": 4}, "Rosa bakes: hot food in the crate", Vector2(6.5, 9.5)],
	"still": ["Rain catcher", {"scrap": 4, "bottle": 2}, "Clean water in the crate every day", Vector2(7.5, -5.5)],
}
const MODS := {
	"mag": ["Extended mags", {"scrap": 10}, "+50% bullets in every gun"],
	"grip": ["Steady grip", {"scrap": 8, "fiber": 2}, "25% tighter aim"],
	"loader": ["Speed loader", {"scrap": 8}, "Reload 25% faster"],
	"hollow": ["Hollow points", {"scrap": 12, "ammo": 10}, "+15% damage"],
}


func build() -> void:
	_fence_reset()
	var at := _ground(Vector2(-7.6, -3.2))
	var b := Bld.new(); w.add_child(b); b.position = at; b.rotation.y = 0.9
	b.box(Vector3(0.12, 1.6, 0.12), Vector3(-0.8, 0.8, 0), Color("5a4028"))
	b.box(Vector3(0.12, 1.6, 0.12), Vector3(0.8, 0.8, 0), Color("5a4028"))
	b.box(Vector3(1.9, 1.0, 0.08), Vector3(0, 1.35, 0), Color("6a5038"), false, "planks")
	b.box(Vector3(1.6, 0.75, 0.02), Vector3(0, 1.35, 0.05), Color("d8cfb0"))
	b.label("CAMP\nPROJECTS", Vector3(0, 1.45, 0.07), 0.0, 0.0055, Color("2a2a2a"), Color(0, 0, 0, 0), 64)
	b.finish()
	_board = Usable.new(); _board.text = "E  Camp projects"; _board.on_use = _menu
	_board.position = at + Vector3(0, 1.0, 0)
	w.add_child(_board)
	for id in Game.camp_built:
		_make(id)


func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, w.height_at(p.x, p.y), p.y)


func _cost_text(c: Dictionary) -> String:
	var parts: Array = []
	for k in c:
		parts.append("%d %s" % [c[k], String(Game.ITEM_NAMES.get(k, k)).to_lower()])
	return ", ".join(parts)


func _can_pay(c: Dictionary) -> bool:
	for k in c:
		if Game.count(k) < int(c[k]):
			return false
	return true


func _pay(c: Dictionary) -> void:
	for k in c:
		Game.inventory[k] = Game.count(k) - int(c[k])
	Game.stats_changed.emit()


func _missing(c: Dictionary) -> String:
	var parts: Array = []
	for k in c:
		var need := int(c[k]) - Game.count(k)
		if need > 0:
			parts.append("%d more %s" % [need, String(Game.ITEM_NAMES.get(k, k)).to_lower()])
	return ", ".join(parts)


# ---- the board -----------------------------------------------------------------------------------

func _menu() -> void:
	var ids: Array = []
	var opts: Array = []
	for id in PROJECTS:
		var p: Array = PROJECTS[id]
		if Game.camp_built.has(id):
			if id == "bench":
				ids.append("bench_mods"); opts.append("Mina's workbench  -  gun mods")
			continue
		ids.append(id)
		opts.append("%s%s  -  %s\n%s" % ["" if _can_pay(p[1]) else "(need more)  ", p[0], _cost_text(p[1]), p[2]])
	if ids.is_empty():
		Game.toast.emit("Every camp project is built. Ray says this is the nicest camp in the county.")
		return
	ids.append(""); opts.append("Close")
	ChoiceMenu.ask(get_tree(), "CAMP PROJECTS   (%d / %d built)" % [Game.camp_built.size(), PROJECTS.size()], opts, func(i):
		if i < 0 or ids[i] == "":
			return
		if ids[i] == "bench_mods":
			mods_menu()
			return
		var id: String = ids[i]
		var p: Array = PROJECTS[id]
		if not _can_pay(p[1]):
			Game.toast.emit("%s needs %s." % [p[0], _missing(p[1])])
			return
		_pay(p[1])
		Game.camp_built[id] = true
		_make(id, true)
		Game.stat("built", 5)
		Game.card.emit({"head": "Camp project", "title": String(p[0]).to_upper(), "sub": p[2], "stars": -1, "accent": Color("ffb060")}))


func mods_menu() -> void:
	var ids: Array = []
	var opts: Array = []
	for id in MODS:
		if Game.mods.has(id):
			continue
		var m: Array = MODS[id]
		ids.append(id)
		opts.append("%s%s  -  %s\n%s" % ["" if _can_pay(m[1]) else "(need more)  ", m[0], _cost_text(m[1]), m[2]])
	if ids.is_empty():
		Game.toast.emit("Mina: Your guns are maxed out. I literally can't do more. ...Okay I could paint flames on them.")
		return
	ids.append(""); opts.append("Close")
	ChoiceMenu.ask(get_tree(), "MINA'S WORKBENCH", opts, func(i):
		if i < 0 or ids[i] == "":
			return
		var m: Array = MODS[ids[i]]
		if not _can_pay(m[1]):
			Game.toast.emit("Mina: I need %s for that." % _missing(m[1]))
			return
		_pay(m[1])
		Game.mods[ids[i]] = true
		Sfx.play("reload", w.player.global_position, 0.0)
		Game.card.emit({"head": "Gun mod", "title": String(m[0]).to_upper(), "sub": m[2], "stars": -1, "accent": Color("9ee860")})
		if w.banter:
			w.banter.say("Mina", ["Done. Don't say I never did nothing for you.", "There. She's beautiful. Don't drop it.", "Tuned up. Go be dangerous."][randi() % 3]))


# ---- what each project looks like ------------------------------------------------------------------

func _make(id: String, fresh := false) -> void:
	if _built.has(id):
		return
	var p: Array = PROJECTS[id]
	var at := _ground(p[3])
	var b := Bld.new(); w.add_child(b); b.position = at
	b.rotation.y = atan2(-at.x, -at.z) if p[3] != Vector2.ZERO else 0.0    # face the fire
	match id:
		"tower":
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					b.box(Vector3(0.2, 4.2, 0.2), Vector3(sx * 1.1, 2.1, sz * 1.1), Color("5a4028"), true)
			b.box(Vector3(2.8, 0.18, 2.8), Vector3(0, 4.2, 0), Color("6a5038"), false, "planks")
			for k in 4:
				var a := k * PI * 0.5
				b.box(Vector3(2.8, 0.7, 0.08), Vector3(sin(a) * 1.38, 4.65, cos(a) * 1.38), Color("6a5038"), false, "planks", a)
			b.box(Vector3(3.2, 0.12, 3.2), Vector3(0, 6.0, 0), Color("4a5a3a"))
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					b.box(Vector3(0.1, 1.7, 0.1), Vector3(sx * 1.3, 5.1, sz * 1.3), Color("5a4028"))
			for k in 12:   # ladder
				b.box(Vector3(0.7, 0.06, 0.06), Vector3(0, 0.3 + k * 0.33, 1.25), Color("7a5a38"))
			var guard := SpriteRig.new(); b.add_child(guard)
			guard.build({"sprite": String(Survivor.PEOPLE.get("tyler", {}).get("sprite", "tyler"))})
			guard.position = Vector3(0, 4.3, 0); guard._play("idle")
			guard.set_meta("guard", true)
			b.light(Vector3(0, 5.6, 0), 0.6, 9.0, Color("ffd8a0"))
		"walls":
			var r := 17.15
			var n := 34
			for i in n:
				var a := TAU * (i + 0.5) / n
				if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.2:
					continue
				var x := cos(a) * r; var z := sin(a) * r
				var mi := MeshInstance3D.new(); mi.mesh = Tex.box(Vector3(r * TAU / n * 0.96, 1.25, 0.06))
				mi.material_override = Tex.mat(Color("7a7e82") if i % 3 else Color("8a6a4a"))
				mi.position = Vector3(x, w.height_at(x, z) + 0.75, z) - at
				mi.rotation = Vector3(0, -a + PI / 2, randf_range(-0.03, 0.03))
				b.add_child(mi)
		"bench":
			b.box(Vector3(2.4, 0.12, 1.0), Vector3(0, 0.95, 0), Color("7a5a38"), true, "planks")
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					b.box(Vector3(0.1, 0.9, 0.1), Vector3(sx * 1.1, 0.45, sz * 0.4), Color("5a4028"))
			b.box(Vector3(2.4, 1.2, 0.06), Vector3(0, 1.6, -0.5), Color("6a5038"), false, "planks")   # pegboard
			b.box(Vector3(0.5, 0.06, 0.12), Vector3(-0.6, 1.8, -0.45), Color("3a3a3a"))
			b.box(Vector3(0.08, 0.4, 0.08), Vector3(0.4, 1.7, -0.45), Color("c83a2a"))
			b.box(Vector3(0.36, 0.2, 0.26), Vector3(0.6, 1.11, 0.1), Color("c8302a"))                 # toolbox
			b.box(Vector3(0.7, 0.1, 0.18), Vector3(-0.3, 1.06, 0.0), Color("2a2a2c"))                 # a gun on the bench
			b.label("MINA'S", Vector3(0, 2.05, -0.46), 0.0, 0.006, Color("9ee860"), Color(0, 0, 0), 48)
			b.light(Vector3(0, 2.2, 0.3), 0.5, 5.0)
			b.use(Vector3(0, 1.1, 0.5), "E  Mina's workbench (gun mods)", mods_menu)
		"medtent":
			var tent := MeshInstance3D.new(); var pr := PrismMesh.new(); pr.size = Vector3(3.4, 2.2, 3.6)
			tent.mesh = pr; tent.material_override = Tex.mat(Color("e8e4dc")); tent.position = Vector3(0, 1.1, 0)
			b.add_child(tent)
			b.box(Vector3(0.9, 0.9, 0.04), Vector3(0, 1.0, 1.82), Color("f4f0e8"))
			b.box(Vector3(0.6, 0.16, 0.02), Vector3(0, 1.0, 1.85), Color("d02a2a"))
			b.box(Vector3(0.16, 0.6, 0.02), Vector3(0, 1.0, 1.85), Color("d02a2a"))
			b.box(Vector3(0.8, 0.3, 1.9), Vector3(2.3, 0.15, 0), Color("4a6a8a"))                       # cot
			b.use(Vector3(0, 0.9, 2.0), "E  Rest in the med tent", _rest)
		"garden":
			for row in 4:
				b.box(Vector3(4.0, 0.12, 0.6), Vector3(0, 0.06, -1.2 + row * 0.8), Color("4a3424"))
				for k in 7:
					var c := Color("4a8a3a") if (row + k) % 3 else Color("c84a3a")
					b.box(Vector3(0.22, 0.3 + randf() * 0.2, 0.22), Vector3(-1.7 + k * 0.56, 0.25, -1.2 + row * 0.8), c)
			for k in 6:
				b.box(Vector3(0.06, 0.6, 0.06), Vector3(-2.1 + (k % 2) * 4.2, 0.3, -1.6 + (k / 2) * 1.6), Color("7a5a38"))
			b.label("MARCUS'S GARDEN", Vector3(0, 0.9, 1.75), 0.0, 0.006, Color("e8e0c8"), Color(0, 0, 0), 40)
		"oven":
			b.box(Vector3(1.6, 1.1, 1.4), Vector3(0, 0.55, 0), Color("8a6a5a"), true, "brick")
			var dome := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.75; sm.height = 1.0
			dome.mesh = sm; dome.material_override = Tex.mat(Color("8a6a5a"), "brick", 1.0); dome.position = Vector3(0, 1.1, 0)
			b.add_child(dome)
			b.glow(Vector3(0.6, 0.4, 0.05), Vector3(0, 0.95, 0.71), Color("ff8030"), 2.0)
			b.light(Vector3(0, 1.0, 1.0), 0.8, 5.0, Color("ffa050"))
			b.label("ROSA'S", Vector3(0, 1.75, 0.6), 0.0, 0.006, Color("ffd8a0"), Color(0, 0, 0), 40)
		"still":
			b.box(Vector3(1.8, 0.06, 1.8), Vector3(0, 2.0, 0), Color("4a6a8a"), false, "", 0.0)       # tarp
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					b.box(Vector3(0.08, 2.0, 0.08), Vector3(sx * 0.85, 1.0, sz * 0.85), Color("5a4028"))
			var drum := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.35; cm.bottom_radius = 0.35; cm.height = 0.9
			drum.mesh = cm; drum.material_override = Tex.mat(Color("2a5a8a")); drum.position = Vector3(0, 0.45, 0)
			b.add_child(drum)
	b.finish()
	_built[id] = b
	if id == "walls":
		_fence_reset()
	if fresh:
		Sfx.play("build_ok", at, 0.0)
		Fx.burst(w, at + Vector3(0, 0.6, 0), Color("c8b088"), 14, 3.0)
		if w.banter:
			var lines := {"tower": ["Tyler", "I TOLD y'all we needed a tower. I can see everything from up here."],
				"walls": ["Ray", "Steel on the fence. Let 'em come."],
				"bench": ["Mina", "MY bench. Nobody touch my tools. Bring me scrap, I'll make your guns nasty."],
				"medtent": ["Ray", "Okafor's got a real tent now. Rest up in there when you're hurt."],
				"garden": ["Ray", "Marcus is gonna cry. Look at him. He's crying."],
				"oven": ["Rosa", "An oven! Fresh bread tomorrow. Real bread!"],
				"still": ["Ray", "Rain water. Clean enough. Beats the creek."]}
			var l: Array = lines.get(id, ["Ray", "Good work, kid."])
			w.banter.say(l[0], l[1])


# ---- every day: extra stuff in the supply crate --------------------------------------------------

func produce(supply: Dictionary) -> void:
	var add := func(k: String, n: int, cap: int):
		supply[k] = mini(int(supply.get(k, 0)) + n, cap)
	if Game.camp_built.has("garden"):
		add.call("fruit", 2 if not Game.saved.has("marcus") else 3, 10)
		add.call("berries", 2, 10)
	if Game.camp_built.has("still"):
		add.call("water", 2, 8)
	if Game.camp_built.has("oven"):
		add.call("cooked", 2 if not Game.saved.has("rosa") else 3, 8)
	if Game.camp_built.has("medtent"):
		add.call("bandage", 1 if not Game.saved.has("okafor") else 2, 6)


func _rest() -> void:
	if _rest_cd > 0.0:
		Game.toast.emit("Mr. Okafor: You just rested. Give it a minute, young man.")
		return
	var hud := get_tree().get_first_node_in_group("hud")
	Game.hp = Game.max_hp
	Game.bleeding = 0.0
	Game.stamina = Game.max_stamina
	Game.warmth = 100.0
	_rest_cd = 90.0
	Game.stats_changed.emit()
	Sfx.ui("pickup", -4.0)
	if hud:
		hud.dialogue(["(You lie down on the cot. For a minute nothing hurts.)",
			["Mr. Okafor: Patched up. Try not to come back here with new holes.", "Mr. Okafor: Drink some water. You look like a raisin.",
				"Mr. Okafor: My grandmother would say you need soup. We don't have soup. Have a bandage."][randi() % 3]], func(): pass)


# ---- the fence on horde nights ---------------------------------------------------------------------

func _fence_reset() -> void:
	fence_max = 200.0 if Game.camp_built.has("walls") else 100.0
	fence_hp = fence_max
	_warned = 100


func raid_on() -> bool:
	return _raid


func raid_text() -> String:
	return "DEFEND THE CAMP  -  fence %d%%" % int(round(100.0 * fence_hp / fence_max)) if fence_hp > 0.0 else "THE FENCE IS DOWN - FIGHT!"


func _process(delta: float) -> void:
	_rest_cd = maxf(_rest_cd - delta, 0.0)
	var horde = w.get("horde")
	var p: Vector3 = w.player.global_position if w.player else Vector3.INF
	var at_camp := Vector2(p.x, p.z).length() < 17.0
	var was := _raid
	_raid = horde != null and horde.active and at_camp
	if was and not horde.active:
		_raid_over()
	if not _raid:
		_guard(delta)
		return
	# zombies at the fence line bash it down
	var bashing := 0
	var near: Node3D = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.get("horde") and not e.get("dead") and e is Node3D:
			var d := Vector2(e.global_position.x, e.global_position.z).length()
			if d < 21.5 and d > 15.0:
				bashing += 1
				near = e
	if fence_hp > 0.0 and bashing > 0:
		fence_hp = maxf(fence_hp - bashing * delta * [0.6, 0.9, 1.4][Game.difficulty], 0.0)
		_thump_t -= delta
		if _thump_t <= 0.0 and near:
			_thump_t = randf_range(0.5, 1.1)
			Sfx.play(["door_kick", "punch_heavy", "rock_thud"][randi() % 3], near.global_position, -3.0)
		var pct := int(100.0 * fence_hp / fence_max)
		for mark in [75, 50, 25]:
			if pct <= mark and _warned > mark:
				_warned = mark
				Game.toast.emit("The fence is at %d%%!" % mark)
				if w.banter:
					w.banter.say("Ray", ["They're on the fence! Shoot 'em off it!", "Fence won't hold forever! Thin 'em out!", "It's gonna break! Get ready!"][[75, 50, 25].find(mark)])
		if fence_hp <= 0.0:
			Game.toast.emit("THE FENCE IS DOWN - they're coming in!")
			Sfx.play("break_hard", near.global_position, 4.0)
			if w.banter:
				w.banter.say("Jordan", "THEY THROUGH THE FENCE! Back to back, back to back!")
	_guard(delta)


## Tyler on the watchtower: one shot every second or so at anything chasing near the camp.
func _guard(delta: float) -> void:
	if not _built.has("tower"):
		return
	_guard_t -= delta
	if _guard_t > 0.0:
		return
	_guard_t = 1.1 if _raid else 1.6
	var tw: Node3D = _built["tower"]
	var from := tw.global_position + Vector3(0, 4.9, 0)
	var best: Node3D = null
	var bd := 34.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.get("dead") or not (e is Node3D):
			continue
		if Vector2(e.global_position.x, e.global_position.z).length() > 32.0:
			continue
		if e.get("ai") not in ["chase", "windup", "swing", "search"] and not e.get("horde"):
			continue
		var d := from.distance_to(e.global_position)
		if d < bd:
			bd = d; best = e
	if best == null:
		return
	Sfx.play("rifle_shot", from, -6.0)
	var dir: Vector3 = (best.global_position - from).normalized()
	best.take_hit(22.0 if not _raid else 30.0, dir * 2.0, null)
	Fx.burst(w, best.global_position + Vector3(0, 1.4, 0), Color("8a1a1a"), 5, 2.0)


func _raid_over() -> void:
	var held := fence_hp > 0.0
	_fence_reset()
	if held:
		Game.toast.emit("The fence held! Ray patches up the dents.")
	else:
		Game.toast.emit("Ray and the crew rebuild the fence. Build the steel fence so it holds next time.")
