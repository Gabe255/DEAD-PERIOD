class_name Favors
extends Node
## Side quests: the people at Ray's camp ask for favors. A "!" over someone's head means they've got
## one for you; "?" means you've got what they asked for. One favor at a time.
## Kinds: fetch (grab a thing somewhere in town), clear (wipe out a pack), pet (find a cat, it follows you home).

var w: Node
var target := Vector3.INF        # where the current favor points (minimap + HUD line)
var _marks := {}                 # survivor -> Label3D
var _t := 0.0
var _item: Node3D
var _cat: Node3D
var _pack: Array = []
var _cat_t := 0.0

## id: giver, title, kind, where (see _spot), item name, item colour, ask lines, thanks lines, reward
const LIST := {
	"flour": ["rosa", "Rosa's flour", "fetch", "BAKERY", "Flour sacks", Color("f0ece0"),
		["Rosa: Mijo. You know my bakery on Main Street? There's flour in the back. Real flour.",
			"Rosa: Bring it to me and this whole camp eats like it's Sunday."],
		["Rosa: Ay, look at this! You're a good boy. Your mama raised you right.", "Rosa: Come by the fire tonight. First plate is yours."],
		{"cooked": 4, "fruit": 2}],
	"insulin": ["okafor", "Mrs. Patel's insulin", "fetch", "PHARMACY", "Insulin cooler", Color("4a8ac8"),
		["Mr. Okafor: Mrs. Patel is diabetic. She's out of insulin, and without it... she gets very sick.",
			"Mr. Okafor: The pharmacy on Main Street keeps it in a little blue cooler behind the counter. Please hurry."],
		["Mr. Okafor: Thank you, Elijah. You may have just saved her life. That is not a small thing.", "Mr. Okafor: Take these. You'll need them more than I will."],
		{"bandage": 4, "water": 2}],
	"seeds": ["marcus", "Seeds for the garden", "fetch", "MART", "Seed packets", Color("8ac85a"),
		["Marcus: I can grow food out here, but I need seeds. Real ones, not birdseed.",
			"Marcus: The corner mart had a whole rack by the register. Tomatoes, beans, greens. Bring me whatever's there."],
		["Marcus: Collards! Somebody's grandma is gonna be happy. Probably mine, wherever she is.", "Marcus: Here - I saved these for you."],
		{"fruit": 4, "berries": 4, "wood": 4}],
	"walkie": ["keisha", "The police radio", "fetch", "COPCAR", "Police radio", Color("2a2a2a"),
		["Keisha: There's a crashed cop car out east, past the highway. Their radios still pick up the county channel.",
			"Keisha: If we can hear the evac line from camp, we stop guessing. Get me that radio."],
		["Keisha: ...Channel two's live. Okay. OKAY. Now we can actually plan. You're a real one, Elijah.", "Keisha: I packed you some ammo. Don't waste it."],
		{"ammo": 18, "rifle": 15}],
	"gas": ["dev", "Clear the gas station", "clear", "GAS", "", Color.WHITE,
		["Dev: My brother's truck is at the gas station. It's full of stuff from the store. Water, food, everything.",
			"Dev: Problem is, a whole pack of them moved in there last night. Clear 'em out and the truck's ours."],
		["Dev: You did that?! For real? Bro. I'm getting my brother's truck back.", "Dev: Here - first pick of what's in it."],
		{"scrap": 10, "water": 3, "shells": 8}],
	"cat": ["ava", "Find Mr. Whiskers", "pet", "MAPLE", "", Color.WHITE,
		["Ava: Elijah. Mr. Whiskers is still at our neighbor's house. He's orange and he's chubby and he's SCARED.",
			"Ava: Can you go get him? Please? I'll give you my best drawing. It's of Bella."],
		["Ava: MR. WHISKERS! (squeezes him way too hard) You found him! You're the best ever. Even better than Jordan.",
			"Ava: Here. It's Bella. With wings. Because she's an angel."],
		{"firecracker": 2, "fruit": 2}],
	"dino": ["ben", "Ben's dinosaur", "fetch", "SCHOOL", "Rex the dinosaur", Color("4ac85a"),
		["Ben: I dropped Rex. On the bus. When everybody was screaming.",
			"Ben: He's green and he goes RAWR. He's by the school. Can you get him? He's scared without me."],
		["Ben: REX! RAWR! ...He says thank you. He says you're brave.", "Ben: You can have my candy. I was saving it. It's kinda melted."],
		{"fruit": 3, "smoke": 1}],
	"fireworks": ["lou", "Lou's secret stash", "fetch", "ARCADE", "Fireworks crate", Color("c83a2a"),
		["Lou: Psst. I hid a crate of fireworks behind the arcade on Main. For the Fourth. Didn't make it to the Fourth.",
			"Lou: Bring it here and I'll turn it into something that makes a LOT of noise. Zombies love noise."],
		["Lou: Heh heh heh. Oh, this is gonna be fun.", "Lou: Here. Throw these and they'll all go running toward the bang."],
		{"firecracker": 5, "smoke": 2}],
}


func _ready() -> void:
	_respawn.call_deferred()


## CONTINUE: put back whatever an active favor needs out in the world.
func _respawn() -> void:
	for id in Game.favors:
		var st: String = Game.favors[id]
		if st == "active":
			_start(id)
		elif st == "got" and LIST[id][2] == "pet":
			_spawn_cat(w.player.global_position + Vector3(1.0, 0, 1.0))
			_cat.set_meta("follow", true)


func active() -> String:
	for id in Game.favors:
		if Game.favors[id] in ["active", "got"]:
			return id
	return ""


## Survivor.interact at camp asks us first: true = we handled the talk.
func talk(sv: Node) -> bool:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud == null:
		return false
	var who: String = sv.id
	var cur := active()
	if cur != "" and LIST[cur][0] == who:
		if Game.favors[cur] == "got":
			_finish(cur, hud)
		else:
			hud.dialogue([LIST[cur][6][0].get_slice(":", 0) + ": Any luck? " + _hint(cur)], func(): pass)
		return true
	var offer := _offer_for(who)
	if offer == "":
		return false
	if cur != "":
		hud.dialogue([String(LIST[offer][6][0]).get_slice(":", 0) + ": When you're done helping " + String(LIST[cur][0]).capitalize() + ", come see me. I need a favor."], func(): pass)
		return true
	var f: Array = LIST[offer]
	hud.dialogue(f[6] + ["Elijah: Say less. I got you."], func():
		Game.favors[offer] = "active"
		_start(offer)
		Game.card.emit({"head": "Favor", "title": String(f[1]).to_upper(), "sub": _hint(offer), "stars": -1, "accent": Color("c89aff")}))
	return true


func _offer_for(who: String) -> String:
	for id in LIST:
		if LIST[id][0] == who and not Game.favors.has(id):
			return id
	return ""


func _hint(id: String) -> String:
	match String(LIST[id][2]):
		"fetch": return "Find the %s." % String(LIST[id][4]).to_lower()
		"clear": return "Clear out the gas station."
		"pet": return "Find Mr. Whiskers in a house on Maple Street."
	return ""


func _finish(id: String, hud: Node) -> void:
	var f: Array = LIST[id]
	hud.dialogue(f[7], func():
		Game.favors[id] = "done"
		var parts: Array = []
		for k in f[8]:
			Game.add_item(k, int(f[8][k]))
			parts.append("%d %s" % [f[8][k], String(Game.ITEM_NAMES.get(k, k)).to_lower()])
		Game.stat("favors", 1)
		Sfx.ui("pickup", 0.0)
		Game.card.emit({"head": "Favor done", "title": String(f[1]).to_upper(), "sub": "+50 XP", "stars": -1, "accent": Color("c89aff"),
			"rows": [["Reward", ", ".join(parts)], ["Favors", "%d / %d" % [_done_count(), LIST.size()]]]})
		if id == "cat" and _cat:
			_cat.set_meta("follow", false)
			_cat.set_meta("home", sv_pos("ava")))


func _done_count() -> int:
	var n := 0
	for id in Game.favors:
		if Game.favors[id] == "done":
			n += 1
	return n


func sv_pos(id: String) -> Vector3:
	for s in get_tree().get_nodes_in_group("survivors"):
		if s.get("id") == id and is_instance_valid(s):
			return s.global_position
	return Vector3(2, 0, 2)


# ---- out in the world ------------------------------------------------------------------------------

func _spot(where: String) -> Vector3:
	match where:
		"BAKERY", "PHARMACY", "MART":
			for h in get_tree().get_nodes_in_group("houses"):
				if h.get("store") and h.get("store_name") == where:
					return h.to_global(Vector3(1.6, 0.95, -1.4))
		"COPCAR":
			return Vector3(93.5, w.height_at(93.5, -31.8) + 0.25, -31.8)
		"SCHOOL":
			var p := Vector2(-48.0, 97.0)   # by the school, where the bus was
			return Vector3(p.x, w.height_at(p.x, p.y) + 0.2, p.y)
		"ARCADE":
			var a: Vector2 = Arcade.AT + Vector2(0, -9.5)
			return Vector3(a.x, w.height_at(a.x, a.y) + 0.25, a.y)
		"GAS":
			return Vector3(-30.0, w.height_at(-30.0, -66.0), -66.0)
		"MAPLE":
			var best: Node3D = null
			for h in get_tree().get_nodes_in_group("houses"):
				if h.get("store") or h == w.home or (w.story and h == w.story.jordan_house):
					continue
				if best == null or h.global_position.x > best.global_position.x:
					best = h
			if best:
				return best.to_global(Vector3(1.0, 0.15, -0.8))
	return Vector3.ZERO


func _start(id: String) -> void:
	var f: Array = LIST[id]
	var at := _spot(f[3])
	target = at
	match String(f[2]):
		"fetch":
			_item = Usable.new()
			_item.text = "E  Take the " + String(f[4]).to_lower()
			_item.position = at
			w.add_child(_item)
			var mi := MeshInstance3D.new(); mi.mesh = Tex.box(Vector3(0.42, 0.3, 0.32))
			var m := StandardMaterial3D.new(); m.albedo_color = f[5]; m.emission_enabled = true; m.emission = f[5]
			m.emission_energy_multiplier = 0.35
			mi.material_override = m
			_item.add_child(mi)
			var tag := Label3D.new(); tag.text = "!"; tag.font_size = 64; tag.outline_size = 10; tag.pixel_size = 0.008
			tag.modulate = Color("c89aff"); tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; tag.position.y = 0.6
			tag.no_depth_test = true; tag.visibility_range_end = 25.0
			_item.add_child(tag)
			_item.on_use = func():
				Game.favors[id] = "got"
				Sfx.ui("pickup", -2.0)
				Game.toast.emit("Got the %s - take it back to %s at camp." % [String(f[4]).to_lower(), String(f[0]).capitalize()])
				_item.queue_free(); _item = null
				target = sv_pos(f[0])
		"clear":
			_pack.clear()
			for k in 7:
				var a := TAU * k / 7.0
				var e = w._spawn_at("runner" if k == 0 else "walker", Vector2(at.x + cos(a) * 6.0, at.z + sin(a) * 6.0))
				if e:
					_pack.append(e)
		"pet":
			_spawn_cat(at)


func _spawn_cat(at: Vector3) -> void:
	_cat = Node3D.new()
	w.add_child(_cat)
	_cat.global_position = at
	var fur := Color("d08a3a")
	var bits := [[Vector3(0.2, 0.18, 0.46), Vector3(0, 0.14, 0)], [Vector3(0.18, 0.17, 0.16), Vector3(0, 0.26, -0.28)],
		[Vector3(0.05, 0.07, 0.03), Vector3(-0.055, 0.37, -0.28)], [Vector3(0.05, 0.07, 0.03), Vector3(0.055, 0.37, -0.28)],
		[Vector3(0.045, 0.045, 0.32), Vector3(0, 0.27, 0.32)]]
	for b in bits:
		var mi := MeshInstance3D.new(); mi.mesh = Tex.box(b[0]); mi.material_override = Tex.mat(fur); mi.position = b[1]
		_cat.add_child(mi)
	(_cat.get_child(4) as Node3D).rotation.x = -0.7
	var u := Usable.new(); u.text = "E  Pick up Mr. Whiskers"; u.position = Vector3(0, 0.3, 0); _cat.add_child(u)
	u.on_use = func():
		u.enabled = false
		_cat.set_meta("follow", true)
		Game.favors["cat"] = "got"
		Sfx.play("meow", _cat.global_position, 0.0)
		Game.toast.emit("Mr. Whiskers is following you. Take him back to Ava at camp.")
		target = sv_pos("ava")


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 1.0
		_update_marks()
		var cur := active()
		if cur != "" and Game.favors[cur] == "active" and LIST[cur][2] == "clear":
			_pack = _pack.filter(func(e): return is_instance_valid(e) and not e.dead)
			if _pack.is_empty():
				Game.favors[cur] = "got"
				Game.toast.emit("Gas station's clear. Go tell Dev.")
				target = sv_pos(LIST[cur][0])
		if cur == "":
			target = Vector3.INF
	if _cat and is_instance_valid(_cat):
		_cat_move(delta)


func _cat_move(delta: float) -> void:
	var goal := Vector3.INF
	if _cat.get_meta("follow", false) and w.player:
		goal = w.player.global_position - w.player.global_basis.z * -1.6
	elif _cat.has_meta("home"):
		goal = (_cat.get_meta("home") as Vector3) + Vector3(0.8, 0, 0.6)
	if goal == Vector3.INF:
		return
	var p := _cat.global_position
	var d := Vector3(goal.x - p.x, 0, goal.z - p.z)
	if d.length() > 1.2:
		var step := d.normalized() * minf(d.length(), 4.5 * delta * (2.0 if d.length() > 8.0 else 1.0))
		p += step
		_cat.rotation.y = lerp_angle(_cat.rotation.y, atan2(-d.x, -d.z) + PI, 0.2)
	if d.length() > 30.0:   # lost behind: catch up
		p = goal
	p.y = w.height_at(p.x, p.z)
	_cat.global_position = p
	_cat_t -= delta
	if _cat_t <= 0.0 and _cat.get_meta("follow", false):
		_cat_t = randf_range(6.0, 12.0)
		Sfx.play("meow", _cat.global_position, -8.0)


## "!" over people who have a favor for you, "?" when you're bringing what they asked for.
func _update_marks() -> void:
	var cur := active()
	for s in get_tree().get_nodes_in_group("survivors"):
		if s.get("state") != "camp":
			continue
		var who: String = s.id
		var txt := ""
		if cur != "" and LIST[cur][0] == who:
			txt = "?" if Game.favors[cur] == "got" else "..."
		elif cur == "" and _offer_for(who) != "":
			txt = "!"
		var m: Label3D = _marks.get(s)
		if m == null or not is_instance_valid(m):
			m = Label3D.new(); m.font_size = 72; m.outline_size = 12; m.pixel_size = 0.008
			m.billboard = BaseMaterial3D.BILLBOARD_ENABLED; m.position.y = 2.35; m.visibility_range_end = 30.0
			m.modulate = Color("ffd84a"); s.add_child(m); _marks[s] = m
		m.text = txt
		m.modulate = Color("9ee860") if txt == "?" else Color("ffd84a")


func objective() -> String:
	var cur := active()
	if cur == "" or target == Vector3.INF:
		return ""
	var f: Array = LIST[cur]
	var gp = w.goal_pos
	var dir: String = w._point_to(target)
	w.goal_pos = gp   # the main goal keeps the compass
	if Game.favors[cur] == "got":
		return "FAVOR: Bring it back to %s  -  %s" % [String(f[0]).capitalize(), dir]
	return "FAVOR: %s  -  %s" % [_hint(cur), dir]
