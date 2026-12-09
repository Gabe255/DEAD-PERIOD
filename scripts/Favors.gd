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
var _items: Array = []          # fetch: the things still to pick up
var _staged := false            # guards + note placed (when you get close)
var _arrived := false           # the crew said their line on arrival
var _step := ""                 # a favor's twist: "locked", "padlock", "boss"...
var _special: Node3D            # the pharmacist zombie / the gas station brute
var _lock: Usable               # the thing you have to deal with first
var _fw_shown := false
var _cat_spots: Array = []
var _extras: Array = []         # stuff placed for the current favor (cleared when it's done)

## What you find on site: a note that tells you a bit more about the people who lived here.
const NOTES := {
	"flour": "(A list taped by the ovens, in Rosa's handwriting)\nTHURSDAY: 40 conchas. 12 wheat loaves. Birthday cake for the Johnson boy - BLUE frosting, he was very clear!!\nFRIDAY: Closed. Mija's recital. Do NOT let Hector talk you into opening.",
	"insulin": "(A sticky note on the register)\nPATEL, A. - insulin refill READY. In the blue cooler. She comes Fridays - give her the senior discount and DON'T let her pay for the lollipops.",
	"seeds": "(A hand-made sign by the register)\nGROW YOUR OWN! Seed packets 2 for $3. Ask Marcus about the community garden behind the library - Saturdays 9am!",
	"walkie": "(An officer's notebook on the passenger seat)\n0410 - Multiple 'bite' calls on Maple. Dispatch says hold position.\n0432 - Dispatcher 4 says she's staying on the line with every caller. Every single one. That lady's a hero.\n0447 - Nobody's holding anything.",
	"gas": "(A note on the truck's windshield)\nD - Went to find Mom. If I'm not back, the truck's yours. Keys are in the visor. Don't let Dad see what's in the cooler. - your big bro",
	"cat": "(A note on the fridge)\nAva!! Feed Mr. Whiskers TWICE a day - he likes the shrimp one, not the chicken one. He hides under the bed when it thunders. Thank you sweetie!! - Mrs. Henderson",
	"dino": "(A little backpack on the ground. The tag says:)\nBEN - PRE-K - ROOM 4. If found please call his big brother Jordan. Inside: a juice box, three crayons, and a drawing of a dog with wings.",
	"fireworks": "(Scratched into the shed door)\nDO NOT OPEN UNTIL THE FOURTH. I MEAN IT, LOU. - Lou",
}
## Who in the crew talks when you get there.
const ARRIVE := {
	"flour": ["Jordan", "Smells like bread in here still. Bro, I'm finna cry."],
	"insulin": ["Anna", "...The cooler's locked. The pharmacist would have the key. Look for the white coat."],
	"seeds": ["Mina", "Marcus said grab ALL the seeds. Check the racks and the register."],
	"walkie": ["Mina", "Careful with that cruiser. If the battery's still good, the siren might be too."],
	"gas": ["Jordan", "That's a LOT of them. Okay. Okay. We got this."],
	"cat": ["Anna", "Shh. Crouch. Cats spook easy. Let him come to you."],
	"dino": ["Elijah", "Ben's backpack. Rex gotta be close."],
	"fireworks": ["Jordan", "A padlock. Smashing it gon' be LOUD. Be ready."],
}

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
		if st == "done":
			_after(id, false)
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
	if _step == "locked":
		return "The cooler's locked. Find the pharmacist's keys (white coat)."
	if _step == "padlock":
		return "Smash the padlock on Lou's shed behind the arcade."
	if _step == "boss":
		return "Something big is still at the gas station. Take it down."
	if String(LIST[id][2]) == "fetch" and _items.size() > 1:
		return "Find the %s (%d left)." % [String(LIST[id][4]).to_lower(), _items.size()]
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
		for e in _extras:
			if is_instance_valid(e):
				e.queue_free()
		_extras.clear()
		_after(id, true)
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
			var best := _maple_house()
			if best:
				return best.to_global(Vector3(1.0, 0.15, -0.8))
	return Vector3.ZERO


func _start(id: String) -> void:
	var f: Array = LIST[id]
	var at := _spot(f[3])
	target = at
	match String(f[2]):
		"fetch":
			_staged = false; _arrived = false; _step = ""
			_items.clear()
			for sp in _item_spots(id, at):
				_make_item(id, sp)
			if id == "insulin":
				_step = "locked"
				for it in _items:
					it.enabled = false
			elif id == "fireworks":
				_step = "padlock"
				for it in _items:
					it.enabled = false
			target = at
		"fetch_old":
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
			_staged = false; _arrived = false; _step = ""
			_pack.clear()
			for k in 0:
				var a := TAU * k / 7.0
				var e = w._spawn_at("runner" if k == 0 else "walker", Vector2(at.x + cos(a) * 6.0, at.z + sin(a) * 6.0))
				if e:
					_pack.append(e)
		"pet":
			_staged = false; _arrived = false; _step = ""
			_spawn_cat(at)
			var hh = _maple_house()
			_cat_spots = [at]
			if hh:
				_cat_spots.append(hh.to_global(Vector3(-2.2, 0.15, 1.2)))
				_cat_spots.append(hh.to_global(Vector3(2.4, 0.15, 1.4)))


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
			if _pack.is_empty() and _step == "" and _staged:
				_step = "boss"
				var g := _spot("GAS")
				_special = w._spawn_at("tank", Vector2(g.x + 9.0, g.z + 4.0))
				if _special and _special.has_method("lure"):
					_special.lure(w.player.global_position)
				Sfx.play("growl", g, 6.0)
				if w.banter:
					w.banter.say("Jordan", "Nah. NAH. Why is he so BIG?! Back up, back up!")
			elif _step == "boss" and (not is_instance_valid(_special) or _special.dead):
				_step = ""
				Game.favors[cur] = "got"
				Game.toast.emit("Gas station's clear. Go tell Dev.")
				target = sv_pos(LIST[cur][0])
				_dev_truck_note()
		if cur == "":
			target = Vector3.INF
		elif Game.favors[cur] == "active":
			_site_tick(cur)
	if _cat and is_instance_valid(_cat):
		_cat_move(delta)
	if not _fw_shown and Game.favors.get("fireworks") == "done" and w.daynight.is_night() and w.player \
			and Vector2(w.player.global_position.x, w.player.global_position.z).length() < 20.0:
		_fireworks()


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


# ---- on site: guards, notes, twists -----------------------------------------------------------------

func _maple_house() -> Node3D:
	var best: Node3D = null
	for h in get_tree().get_nodes_in_group("houses"):
		if h.get("store") or h == w.home or (w.story and h == w.story.jordan_house):
			continue
		if best == null or h.global_position.x > best.global_position.x:
			best = h
	return best


func _store(name: String) -> Node3D:
	for h in get_tree().get_nodes_in_group("houses"):
		if h.get("store") and h.get("store_name") == name:
			return h
	return null


func _item_spots(id: String, at: Vector3) -> Array:
	match id:
		"flour":
			var h := _store("BAKERY")
			if h:
				return [h.to_global(Vector3(1.4, 0.2, -1.8)), h.to_global(Vector3(2.5, 0.2, -1.7))]
		"seeds":
			var h := _store("MART")
			if h:
				return [h.to_global(Vector3(1.6, 0.95, -1.4)), h.to_global(Vector3(-2.6, 0.95, -1.8)), h.to_global(Vector3(2.8, 0.2, 1.4))]
	return [at]


## The thing you came for, looking like what it is.
func _make_item(id: String, at: Vector3) -> void:
	var f: Array = LIST[id]
	var u := Usable.new()
	u.text = "E  Take the " + String(f[4]).to_lower()
	u.position = at
	w.add_child(u)
	var add := func(size: Vector3, pos: Vector3, c: Color, rx := 0.0) -> MeshInstance3D:
		var mi := MeshInstance3D.new(); mi.mesh = Tex.box(size); mi.material_override = Tex.mat(c)
		mi.position = pos; mi.rotation.x = rx
		u.add_child(mi)
		return mi
	match id:
		"flour":
			add.call(Vector3(0.42, 0.55, 0.28), Vector3(0, 0.27, 0), Color("ece6d6"))
			add.call(Vector3(0.3, 0.06, 0.2), Vector3(0, 0.58, 0), Color("d8d0bc"))
			_tag(u, "FLOUR\n25 LB", Vector3(0, 0.3, 0.145), Color("8a4a2a"))
		"insulin":
			add.call(Vector3(0.44, 0.3, 0.3), Vector3(0, 0.15, 0), Color("3a7ac8"))
			add.call(Vector3(0.46, 0.06, 0.32), Vector3(0, 0.33, 0), Color("f0f0f0"))
			add.call(Vector3(0.12, 0.04, 0.02), Vector3(0, 0.18, 0.155), Color("d02a2a"))
			add.call(Vector3(0.04, 0.12, 0.02), Vector3(0, 0.18, 0.155), Color("d02a2a"))
		"seeds":
			for k in 3:
				add.call(Vector3(0.1, 0.15, 0.01), Vector3(-0.12 + k * 0.12, 0.08, 0), [Color("e8a030"), Color("5aa83a"), Color("c83a3a")][k], -0.2)
		"walkie":
			add.call(Vector3(0.12, 0.24, 0.06), Vector3(0, 0.12, 0), Color("1e1e1e"))
			add.call(Vector3(0.02, 0.16, 0.02), Vector3(0.04, 0.32, 0), Color("2a2a2a"))
			add.call(Vector3(0.08, 0.05, 0.005), Vector3(0, 0.17, 0.032), Color("6ae86a"))
		"dino":
			add.call(Vector3(0.14, 0.14, 0.26), Vector3(0, 0.12, 0), Color("4ac85a"))
			add.call(Vector3(0.1, 0.12, 0.14), Vector3(0, 0.24, -0.16), Color("4ac85a"))
			add.call(Vector3(0.05, 0.05, 0.2), Vector3(0, 0.12, 0.2), Color("3aa84a"), 0.4)
			add.call(Vector3(0.03, 0.02, 0.01), Vector3(0, 0.22, -0.235), Color("ffffff"))
		"fireworks":
			add.call(Vector3(0.6, 0.4, 0.4), Vector3(0, 0.2, 0), Color("b83a2a"))
			_tag(u, "FIREWORKS\nDANGER", Vector3(0, 0.22, 0.205), Color("ffe060"))
		_:
			add.call(Vector3(0.42, 0.3, 0.32), Vector3(0, 0.15, 0), f[5])
	var mark := Label3D.new(); mark.text = "!"; mark.font_size = 64; mark.outline_size = 10; mark.pixel_size = 0.008
	mark.modulate = Color("c89aff"); mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED; mark.position.y = 0.85
	mark.no_depth_test = true; mark.visibility_range_end = 22.0
	u.add_child(mark)
	u.on_use = func():
		_items.erase(u)
		Sfx.ui("pickup", -2.0)
		u.queue_free()
		if id == "walkie":
			_siren()
		if _items.is_empty():
			Game.favors[id] = "got"
			Game.toast.emit("Got it - take it back to %s at camp." % String(f[0]).capitalize())
			target = sv_pos(f[0])
		else:
			Game.toast.emit("%d more to find." % _items.size())
			target = _items[0].global_position
	_items.append(u)


func _tag(parent: Node3D, text: String, pos: Vector3, c: Color) -> void:
	var l := Label3D.new(); l.text = text; l.font_size = 28; l.pixel_size = 0.004; l.modulate = c
	l.outline_size = 0; l.position = pos
	parent.add_child(l)


## First time you get near the place: the guards shuffle in, the note goes down, and the crew says something.
func _site_tick(id: String) -> void:
	var p: Vector3 = w.player.global_position
	var at: Vector3 = _spot(LIST[id][3])
	if at == Vector3.ZERO:
		return
	var d := Vector2(p.x - at.x, p.z - at.z).length()
	if not _staged and d < 50.0:
		_staged = true
		_stage(id, at)
	if not _arrived and d < 12.0:
		_arrived = true
		if w.banter and ARRIVE.has(id):
			w.banter.say(ARRIVE[id][0], ARRIVE[id][1])
	if id == "insulin" and _step == "locked" and is_instance_valid(_special) and _special.dead:
		_drop_keys(_special.global_position)
		_special = null
	if id == "cat" and _cat and not _cat.get_meta("follow", false) and _cat_spots.size() > 1:
		var cd: float = p.distance_to(_cat.global_position)
		if cd < 3.2 and not w.player.crouched and _cat_t <= 0.0:
			_cat_t = 2.5
			_cat_spots.push_back(_cat_spots.pop_front())
			var to: Vector3 = _cat_spots[0]
			Sfx.play("hiss", _cat.global_position, 2.0)
			var tw := _cat.create_tween()
			tw.tween_property(_cat, "global_position", to, 0.7)
			Game.toast.emit("Mr. Whiskers bolted! Crouch (C / L3) and sneak up on him.")


func _stage(id: String, at: Vector3) -> void:
	# a note with the story of the place
	if NOTES.has(id):
		var off := Vector3(0.7, 0.0, 0.5) if id != "gas" else Vector3(12.0, 0.9, 0.0)
		if id == "gas":
			off = Vector3(Story2.TRUCK.x, 0, Story2.TRUCK.y) - at + Vector3(-1.6, 1.2, -1.0)
		var n := Usable.new(); n.text = "E  Read the note"; n.position = at + off
		if id in ["flour", "insulin", "seeds", "cat"]:
			n.position = at + Vector3(0.0, 0.0, 0.7)
		w.add_child(n)
		var paper := MeshInstance3D.new(); paper.mesh = Tex.box(Vector3(0.2, 0.01, 0.26)); paper.material_override = Tex.mat(Color("f4f0e0"))
		n.add_child(paper)
		var txt: String = NOTES[id]
		n.on_use = func():
			var hud := get_tree().get_first_node_in_group("hud")
			if hud:
				hud.dialogue(txt.split("\n"), func(): pass)
		_extras.append(n)
	# who's guarding it
	var guards := {"flour": 2, "insulin": 2, "seeds": 3, "walkie": 2, "dino": 2, "fireworks": 2, "cat": 1}
	for k in int(guards.get(id, 0)):
		var a := randf() * TAU
		var r := randf_range(6.0, 10.0)
		w._spawn_at("walker", Vector2(at.x + cos(a) * r, at.z + sin(a) * r))
	match id:
		"insulin":   # the pharmacist, still in the white coat, with the keys on his belt
			var a := randf() * TAU
			_special = w._spawn_at("walker", Vector2(at.x + cos(a) * 7.0, at.z + sin(a) * 7.0))
			if _special:
				var coat := MeshInstance3D.new(); coat.mesh = Tex.box(Vector3(0.62, 0.8, 0.4)); coat.material_override = Tex.mat(Color("f2f2ee"))
				coat.position = Vector3(0, 1.05, 0); _special.add_child(coat)
				var tag := Label3D.new(); tag.text = "PHARMACIST"; tag.font_size = 28; tag.pixel_size = 0.006
				tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; tag.position.y = 2.2; tag.modulate = Color("e8f0ff")
				tag.visibility_range_end = 18.0
				_special.add_child(tag)
		"gas":
			var g := at
			for k in 7:
				var a := TAU * k / 7.0
				var e = w._spawn_at("runner" if k == 0 else "walker", Vector2(g.x + cos(a) * 6.0, g.z + sin(a) * 6.0))
				if e:
					_pack.append(e)
		"fireworks":   # Lou's shed, padlocked
			var b := Bld.new(); w.add_child(b); b.position = at + Vector3(0, -0.25, -1.2)
			b.box(Vector3(2.2, 2.0, 1.6), Vector3(0, 1.0, -0.4), Color("6a5a48"), true, "planks")
			b.box(Vector3(2.4, 0.1, 1.9), Vector3(0, 2.05, -0.4), Color("4a4038"))
			b.box(Vector3(0.9, 1.7, 0.05), Vector3(0, 0.85, 0.42), Color("5a4a38"))
			b.box(Vector3(0.1, 0.12, 0.06), Vector3(0.35, 0.95, 0.46), Color("c8a030"))
			b.finish()
			_extras.append(b)
			_lock = Usable.new(); _lock.text = "E  Smash the padlock (loud!)"; _lock.position = at + Vector3(0.35, 0.7, -0.75)
			w.add_child(_lock); _extras.append(_lock)
			_lock.on_use = func():
				_lock.enabled = false
				Sfx.play("door_kick", _lock.global_position, 6.0)
				Sfx.play("break_hard", _lock.global_position, 2.0)
				_step = ""
				for it in _items:
					it.enabled = true
				w.player.shake(0.4)
				Game.toast.emit("Padlock's off - grab the crate. They heard that...")
				for k in 3:
					var a := randf() * TAU
					var e = w._spawn_at("walker" if k else "runner", Vector2(at.x + cos(a) * 16.0, at.z + sin(a) * 16.0))
					if e and e.has_method("lure"):
						e.lure(w.player.global_position)
		"dino":   # Ben's backpack, dropped when everybody ran
			var bp := MeshInstance3D.new(); bp.mesh = Tex.box(Vector3(0.3, 0.34, 0.16)); bp.material_override = Tex.mat(Color("3a6ac8"))
			bp.position = at + Vector3(0.0, 0.0, 0.7); bp.rotation = Vector3(-1.2, 0.6, 0)
			w.add_child(bp); _extras.append(bp)


func _drop_keys(at: Vector3) -> void:
	var k := Usable.new(); k.text = "E  Take the pharmacist's keys"; k.position = Vector3(at.x, w.height_at(at.x, at.z) + 0.15, at.z)
	w.add_child(k); _extras.append(k)
	var mi := MeshInstance3D.new(); mi.mesh = Tex.box(Vector3(0.12, 0.03, 0.08)); mi.material_override = Tex.mat(Color("d8b840"))
	k.add_child(mi)
	Game.toast.emit("The pharmacist dropped something shiny.")
	target = k.global_position
	k.on_use = func():
		k.queue_free()
		_step = ""
		Sfx.ui("pickup", -2.0)
		for it in _items:
			it.enabled = true
		Game.toast.emit("Keys! Now open the blue cooler.")
		if not _items.is_empty():
			target = _items[0].global_position


## Grab the police radio and the cruiser's siren goes off. Run.
func _siren() -> void:
	var at := _spot("COPCAR")
	Sfx.play("car_alarm", at, 6.0)
	if w.banter:
		w.banter.say("Jordan", "WHY IS IT WAILING?! Who touched- okay that was us. RUN!")
	for k in 4:
		var a := randf() * TAU
		var e = w._spawn_at("runner" if k < 2 else "walker", Vector2(at.x + cos(a) * 22.0, at.z + sin(a) * 22.0))
		if e and e.has_method("lure"):
			e.lure(at)


func _dev_truck_note() -> void:
	if w.banter:
		w.banter.say("Mina", "That's Dev's brother's truck. Keys in the visor. ...Dev's gonna lose it.")


# ---- back at camp: the favor leaves a mark -----------------------------------------------------------

func _after(id: String, fresh: bool) -> void:
	match id:
		"flour":   # a bread table by Rosa
			var at := sv_pos("rosa") + Vector3(1.4, 0, 0.6)
			var b := Bld.new(); w.add_child(b); b.position = Vector3(at.x, w.height_at(at.x, at.z), at.z)
			b.box(Vector3(1.4, 0.08, 0.7), Vector3(0, 0.8, 0), Color("7a5a38"), true, "planks")
			for sx in [-0.6, 0.6]:
				for sz in [-0.28, 0.28]:
					b.box(Vector3(0.06, 0.8, 0.06), Vector3(sx, 0.4, sz), Color("5a4028"))
			for k in 5:
				b.box(Vector3(0.24, 0.12, 0.14), Vector3(-0.48 + k * 0.24, 0.9, randf_range(-0.15, 0.15)), Color("c8883a"))
			b.label("FRESH BREAD", Vector3(0, 1.05, 0.36), 0.0, 0.005, Color("ffe0b0"), Color(0, 0, 0), 32)
			b.finish()
		"insulin":   # Mrs. Patel, doing better, by the med tent
			var at := Vector3(-9.0, 0, 8.0); at.y = w.height_at(at.x, at.z)
			var r := SpriteRig.new(); w.add_child(r); r.build({"sprite": "civ"}); r.global_position = at; r._play("idle")
			r.rotation.y = atan2(at.x, at.z)
			var u := Usable.new(); u.text = "E  Talk to Mrs. Patel"; u.position = at + Vector3(0, 1.0, 0); w.add_child(u)
			u.on_use = func():
				var hud := get_tree().get_first_node_in_group("hud")
				if hud:
					hud.dialogue([["Mrs. Patel: You're the boy who brought my medicine. Come here, beta. Let me look at you. Too skinny.",
						"Mrs. Patel: Thirty-one years I worked at the post office. Never missed a day. A little apocalypse won't stop me.",
						"Mrs. Patel: Your mother raised a good one. I can tell. Don't argue with me."][randi() % 3]], func(): pass)
		"seeds":   # seedling trays next to Marcus
			var at := sv_pos("marcus") + Vector3(-1.2, 0, 0.8)
			var b := Bld.new(); w.add_child(b); b.position = Vector3(at.x, w.height_at(at.x, at.z), at.z)
			for k in 3:
				b.box(Vector3(0.6, 0.08, 0.4), Vector3(k * 0.65, 0.04, 0), Color("4a3424"))
				for j in 6:
					b.box(Vector3(0.05, 0.12, 0.05), Vector3(k * 0.65 - 0.22 + (j % 3) * 0.22, 0.14, -0.1 + (j / 3) * 0.2), Color("6ac84a"))
			b.finish()
		"walkie":   # Keisha's radio table: listen in
			var at := Vector3(4.6, 0, -1.4); at.y = w.height_at(at.x, at.z)
			var b := Bld.new(); w.add_child(b); b.position = at
			b.box(Vector3(1.0, 0.06, 0.6), Vector3(0, 0.75, 0), Color("6a5038"), true, "planks")
			for sx in [-0.42, 0.42]:
				b.box(Vector3(0.05, 0.75, 0.5), Vector3(sx, 0.37, 0), Color("4a3828"))
			b.box(Vector3(0.12, 0.24, 0.06), Vector3(0, 0.9, 0), Color("1e1e1e"))
			b.glow(Vector3(0.08, 0.05, 0.01), Vector3(0, 0.95, 0.035), Color("6ae86a"), 2.0)
			b.finish()
			var u := Usable.new(); u.text = "E  Listen to the police radio"; u.position = at + Vector3(0, 1.0, 0); w.add_child(u)
			u.on_use = func():
				Sfx.play("radio_static", at, -2.0)
				var hud := get_tree().get_first_node_in_group("hud")
				if hud:
					hud.dialogue([["RADIO: ...county channel two... evac convoy holding at Route 9... all units...",
						"RADIO: ...anybody on this channel, the high school gym is NOT safe, repeat, NOT safe...",
						"RADIO: ...this is Unit 12, I got a family of four with me, heading for the bridge...",
						"RADIO: (static) ...Dispatcher 4, you still with us? ...Copy. God bless you, ma'am."][randi() % 4]], func(): pass)
		"gas":   # Dev's brother's truck, parked outside the gate
			var at := Vector3(-5.5, 0, 21.5); at.y = w.height_at(at.x, at.z)
			var b := Bld.new(); w.add_child(b); b.position = at; b.rotation.y = 0.3
			b.box(Vector3(2.0, 0.9, 4.6), Vector3(0, 0.85, 0), Color("8a2a2a"), true)
			b.box(Vector3(1.9, 0.8, 1.6), Vector3(0, 1.6, -0.9), Color("8a2a2a"))
			b.box(Vector3(1.7, 0.5, 0.05), Vector3(0, 1.7, -1.72), Color("2a3440"))
			b.box(Vector3(1.8, 0.3, 2.0), Vector3(0, 1.45, 1.2), Color("3a3a3a"))
			b.finish()
			CarParts.wheels(b, 1.5, 0.95)
			Drive.attach(b, 1.0, "truck", Vector3(-1.4, 0.9, -0.5), Vector3(2.0, 1.0, 4.6))
		"dino":   # Ben carries Rex everywhere now
			for sv in get_tree().get_nodes_in_group("survivors"):
				if sv.get("id") == "ben":
					var rex := MeshInstance3D.new(); rex.mesh = Tex.box(Vector3(0.12, 0.14, 0.22)); rex.material_override = Tex.mat(Color("4ac85a"))
					rex.position = Vector3(0.22, 0.55, -0.1); sv.add_child(rex)
		"fireworks":
			_fw_shown = not fresh   # the show happens the first night after you bring it
	if fresh and id in ["flour", "seeds", "gas"] and w.banter:
		var l := {"flour": ["Rosa", "Bread's on the table! Take some, take some."], "seeds": ["Marcus", "Tomatoes in a week. Greens in two. Watch."],
			"gas": ["Dev", "My brother's truck. Right there. ...He'd want us to have it."]}
		w.banter.say(l[id][0], l[id][1])


## Lou's fireworks: the first night after you bring them, a little show over the camp.
func _fireworks() -> void:
	_fw_shown = true
	if w.banter:
		w.banter.say("Lou", "HAPPY FOURTH OF... whatever day it is! Heh heh!")
	for k in 8:
		get_tree().create_timer(0.8 + k * 0.9).timeout.connect(func():
			var at := Vector3(randf_range(-10, 10), 22.0 + randf() * 8.0, randf_range(-10, 10))
			var c: Color = [Color("ff4a4a"), Color("4aa8ff"), Color("ffe04a"), Color("6aff8a"), Color("ff7af0")][randi() % 5]
			Sfx.play("pop", at, 6.0)
			var l := OmniLight3D.new(); l.light_color = c; l.omni_range = 40.0; l.light_energy = 3.0; l.position = at
			w.add_child(l)
			for j in 16:
				var spark := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.25; sm.height = 0.5; spark.mesh = sm
				var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = c
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				spark.material_override = m; spark.position = at; w.add_child(spark)
				var dir := Vector3(randf_range(-1, 1), randf_range(-0.6, 1), randf_range(-1, 1)).normalized()
				var tw := spark.create_tween().set_parallel()
				tw.tween_property(spark, "position", at + dir * 7.0 + Vector3(0, -2.0, 0), 1.4).set_ease(Tween.EASE_OUT)
				tw.tween_property(m, "albedo_color:a", 0.0, 1.4)
				tw.chain().tween_callback(spark.queue_free)
			var lt := l.create_tween(); lt.tween_property(l, "light_energy", 0.0, 1.2); lt.tween_callback(l.queue_free))
