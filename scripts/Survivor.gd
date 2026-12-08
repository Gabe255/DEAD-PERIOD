class_name Survivor
extends Node3D
## Someone stuck downtown on Day 1. While zombies are close they're too scared to move and yell for help.
## Clear the zombies around them and talk to them (E): they give you something and head for Ray's camp.
## Everyone you save shows up at the camp later (state "camp").

const PEOPLE := {
	"rosa": {"name": "Rosa", "sprite": "rosa", "r": 9.0, "give": {"fruit": 3},
		"help": ["Is somebody out there?! I can't get out!", "Please! They won't leave the door!"],
		"lines": ["Rosa: Oh thank God. They were scratching at the glass for an HOUR.",
			"Rosa: I'm Rosa - this is my bakery. Was my bakery.",
			"Elijah: There's a camp in the woods. Ray's camp, north of Maple Street. Go there.",
			"Rosa: Ray? The grumpy ranger who buys a dozen donuts every Sunday? ...Okay. Okay. Take these, you're all skin and bones."],
		"thanks": "Thanks for the canned food", "camp": "Rosa: Ray says if I can find an oven out here, I can make bread again. Bring me flour and I'll feed this whole camp."},
	"dev": {"name": "Dev", "sprite": "dev", "r": 7.0, "give": {"ammo": 12},
		"help": ["Yo! YO! In the mart! Help!", "I'm behind the counter - get it OFF me!"],
		"lines": ["Dev: Bro. BRO. That was my manager.",
			"Dev: I'm Dev. I've worked here three years. They don't pay me enough for this.",
			"Dev: Here - somebody left a box of bullets under the register. Take it.",
			"Elijah: Head north to Ray's camp in the woods. It's safe there."],
		"camp": "Dev: Never thought I'd miss stocking shelves. Need anything carried, I'm your guy."},
	"okafor": {"name": "Mr. Okafor", "sprite": "okafor", "r": 10.0, "give": {"bandage": 3},
		"help": ["Hello? Is anyone there? I'm locked in the pharmacy!", "Please - clear the street and I'll come out!"],
		"lines": ["Mr. Okafor: Young man. You have no idea how glad I am to see a living face.",
			"Mr. Okafor: I'm the pharmacist. Was. Here - bandages. Wrap a wound fast, it heals faster.",
			"Mr. Okafor: People were coming in all morning with bites. They said dogs. ...They weren't dogs.",
			"Elijah: Go north, to Ray's camp in the woods. We'll see you there."],
		"camp": "Mr. Okafor: Bring me medicine you find out there. I'll make sure nobody here gets sick."},
	"tyler": {"name": "Tyler", "sprite": "tyler", "r": 9.0, "give": {"shells": 4},
		"help": ["HEY! UP HERE! On the car!", "They can't climb - I think - HELP!"],
		"lines": ["Tyler: Elijah?! From Ms. Carter's class? Bro, you have a GUN?",
			"Tyler: I've been up on this car since the bell rang. My legs are dead.",
			"Tyler: I grabbed these from my dad's truck. Shotgun shells. I don't even have a shotgun.",
			"Jordan: Tyler, go north. Ray's camp in the woods. Don't stop running."],
		"camp": "Tyler: I'm on lookout. I can see like a mile from the tower. ...Okay, there's no tower. Build one?"},
	"marcus": {"name": "Marcus", "sprite": "marcus", "r": 12.0, "give": {"fruit": 4},
		"help": ["Up in the hayloft! They're in the barn!", "Hey! Down there! I can't get down!"],
		"lines": ["Marcus: Took you long enough. Kidding. Thank you.",
			"Marcus: This is my farm. Was my granddad's. They came through the corn last night.",
			"Marcus: Here - apples from the cellar. Out here we eat what we grow.",
			"Elijah: Ray's camp, in the woods by the middle of town. Come with us."],
		"camp": "Marcus: Give me a patch of dirt and some seeds and nobody here goes hungry. Already started a garden."},
	"keisha": {"name": "Keisha", "sprite": "keisha", "r": 11.0, "give": {"ammo": 10, "water": 2},
		"help": ["I'm locked in the manager's office! HELP!", "They're in the aisles - I can hear them!"],
		"lines": ["Keisha: Oh my God. Okay. Okay. I'm okay.",
			"Keisha: I'm Keisha. I was closing up when everybody started screaming in the parking lot.",
			"Keisha: The security guard left a box of bullets in the office. And water. Take it.",
			"Elijah: There's a camp - Ray's camp, north of Main Street. Go."],
		"camp": "Keisha: I ran a whole grocery store on two hours of sleep. I can run this camp's supplies."},
	"lou": {"name": "Lou", "sprite": "lou", "r": 10.0, "give": {"firecracker": 3},
		"help": ["Help! In the trailer! The blue one!", "They're under my steps! Get 'em away!"],
		"lines": ["Lou: Well I'll be. Kids with guns. What a world.",
			"Lou: Name's Lou. Forty years in this park and I never seen the neighbors this rowdy.",
			"Lou: Take these - firecrackers. Fourth of July leftovers. Those things LOVE the noise.",
			"Jordan: Unc, go to Ray's camp. In the woods. Please don't stop for snacks."],
		"camp": "Lou: I make 'em myself now. Firecrackers. Don't ask what's in 'em. Works, don't it?"},
	# family - they come into the story (Story2), not off the street
	"ava": {"name": "Ava", "sprite": "ava", "r": 6.0, "give": {}, "help": ["..."], "lines": [],
		"camp": "Ava: Bella's my best friend now. Don't tell Jordan. ...Actually you can tell him."},
	"ben": {"name": "Ben", "sprite": "ben", "r": 6.0, "give": {}, "help": ["..."], "lines": [],
		"camp": "Ben: I'm four. And a HALF. Jordan says I'm the bravest one. Are you brave?"},
	"mom": {"name": "Mom", "sprite": "mom", "r": 6.0, "give": {}, "help": ["..."], "lines": [],
		"camp": "Mom: Eat something. Drink some water. ...And come here. One more hug. I'm allowed."},
	"dana": {"name": "Dana", "sprite": "civ", "r": 6.0, "give": {}, "help": ["..."], "lines": [],
		"camp": "Dana: I'm Anna's mom. Twelve years an ER nurse. Anybody hurt - you send them to me first."},
}

## People the generator made up (NPCGen): random look, random name, generic lines. Stored in Game.npcs.
const GEN_GIVE := [{"fruit": 2}, {"bandage": 2}, {"ammo": 8}, {"water": 2}, {"scrap": 6}, {"smoke": 1}, {"firecracker": 2}]


static func make_generic(seed: int) -> String:
	var lk := NPCGen.look(seed)
	var id := "npc%d" % seed
	var nm: String = lk["name"]
	var r := RandomNumberGenerator.new(); r.seed = hash("job%d" % seed)
	var talk := NPCTalk.make(seed, nm)   # personality, old job, who they lost, all their lines
	Game.npcs[id] = {"name": nm, "sprite": "gen", "gen": lk, "r": 9.0, "give": GEN_GIVE[r.randi() % GEN_GIVE.size()]}
	Game.npcs[id].merge(talk)
	return id

var id := "rosa"
var info: Dictionary
var world: Node
var state := "trapped"     # trapped -> leaving -> (gone); or camp
var rig: SpriteRig
var perch := 0.0           # standing on a car roof
var _shout_t := 2.0
var _shout_i := 0
var _leave_t := 0.0
var _clear := false


func _ready() -> void:
	info = PEOPLE[id] if PEOPLE.has(id) else Game.npcs[id]
	add_to_group("interact")
	add_to_group("survivors")
	rig = SpriteRig.new()
	add_child(rig)
	if info.has("gen"):
		rig.build({"sprite": "gen", "gen": info["gen"]})
	else:
		rig.build({"sprite": info["sprite"]})
	rig.position.y = perch
	rig._play("idle")


## Where the player aims to talk to them: their chest, even when they're up on a car roof.
func focus_point() -> Vector3:
	return global_position + Vector3(0, perch + 1.0, 0)


## Zombies close enough to keep them scared. One stuck behind a wall or inside a house doesn't count
## unless it's right next to them (otherwise you could never clear it and they'd never come down).
func _danger() -> int:
	var n := 0
	var me := focus_point()
	var space := get_world_3d().direct_space_state
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.dead:
			continue
		var dist: float = e.global_position.distance_to(global_position)
		if dist >= float(info["r"]):
			continue
		if dist > 4.0:
			var q := PhysicsRayQueryParameters3D.create(e.global_position + Vector3(0, 1.0, 0), me, 1)
			q.exclude = [e.get_rid()] if e is CollisionObject3D else []
			if not space.intersect_ray(q).is_empty():
				continue   # walled off: can't get to them
		n += 1
	return n


func prompt() -> String:
	match state:
		"trapped":
			return ("E  Help " + info["name"]) if _clear else ""
		"camp":
			return "E  Talk to " + info["name"]
	return ""


func interact(_p: Node) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if state == "camp":
		var fv = world.get("favors") if world else null
		if fv and fv.talk(self):
			return
		if hud:
			if info.has("mood"):
				var bl = world.get("bella") if world else null
				var p := get_tree().get_first_node_in_group("player")
				var dn = world.get("daynight") if world else null
				hud.dialogue(NPCTalk.camp(info, bl != null and is_instance_valid(bl) and bl.global_position.distance_to(global_position) < 8.0,
					float(p.get("hp")) if p else 100.0, dn != null and dn.is_night()), func(): pass)
			else:
				hud.dialogue([info["camp"]], func(): pass)
		return
	if state != "trapped" or not _clear:
		return
	state = "thanking"    # no more shouting for help while they thank you
	var bt = world.get("banter") if world else null
	if bt and bt.has_method("drop"):
		bt.drop(info["name"])
	if hud:
		hud.dialogue(info["lines"], _saved)
	else:
		_saved()


func _saved() -> void:
	state = "leaving"
	var bt = world.get("banter") if world else null
	if bt and bt.has_method("drop"):
		bt.drop(info["name"])
	for k in info["give"]:
		Game.inventory[k] = Game.count(k) + int(info["give"][k])
	Game.saved.append(id)
	Game.add_xp(40)
	var gifts: Array = info["give"].keys().map(func(k): return ["Got", "%d %s" % [info["give"][k], Game.ITEM_NAMES.get(k, k)]])
	Game.card.emit({"head": "Survivor saved", "title": String(info["name"]).to_upper(), "sub": "Heading for Ray's camp.",
		"stars": -1, "accent": Color("9ee860"), "rows": gifts + [["Saved so far", str(Game.saved.size())]]})
	Sfx.play("clear", global_position, -6.0)
	_exit_path()
	if perch > 0.0:
		var tw := rig.create_tween()
		tw.tween_property(rig, "position:y", 0.0, 0.35)
		perch = 0.0


func _process(delta: float) -> void:
	var p: Node3D = get_tree().get_first_node_in_group("player")
	match state:
		"trapped":
			_clear = _danger() == 0
			rig._play("wave" if not _clear and p and p.global_position.distance_to(global_position) < 30.0 else "idle")
			_shout_t -= delta
			if not _clear and _shout_t <= 0.0 and p and p.global_position.distance_to(global_position) < 34.0:
				_shout_t = 9.0
				var b = world.get("banter") if world else null
				if b and not b._queue.any(func(l): return l[0] == info["name"]):   # don't stack up shouts
					b.say(info["name"], info["help"][_shout_i % info["help"].size()])
				_shout_i += 1
		"leaving":
			_leave_t += delta
			rig._play("walk")
			if not _path.is_empty():   # out the door first
				var wp: Vector3 = _path[0]
				var tw := Vector3(wp.x - global_position.x, 0, wp.z - global_position.z)
				if tw.length() < 0.35:
					_path.pop_front()
				else:
					global_position += tw.normalized() * minf(2.6 * delta, tw.length())
					look_at(global_position + tw, Vector3.UP)
				return
			var to := Vector3(-global_position.x, 0, -global_position.z)   # camp is at the origin
			if to.length() > 1.0:
				var dl := _steer(to.normalized())
				if dl == Vector3.ZERO:   # boxed in: they slip off out of sight instead of through a wall
					_leave_t = maxf(_leave_t, 21.0)
				global_position += dl * 3.2 * delta
				global_position.y = world.height_at(global_position.x, global_position.z) if world else global_position.y
			if _leave_t > 22.0 or (p and p.global_position.distance_to(global_position) > 60.0):
				queue_free()
		"camp":
			_camp_life(delta, p)


# ---- camp life: everyone you saved keeps busy around Ray's camp --------------------------------
## Activities: sit by the fire, chop firewood, wander the fence, or chat with someone.
const CAMP_CHAT := {
	"rosa": ["Rosa: You eat anything today? Don't lie to me.", "Rosa: When this is over I'm opening the bakery again. Free bread for a year."],
	"dev": ["Dev: Yo, you think the mart's still got those spicy chips?", "Dev: My manager owes me two weeks pay. ...Guess he's not paying that."],
	"okafor": ["Mr. Okafor: Wash your hands. I don't care if the world ended.", "Mr. Okafor: Twenty-two years at that pharmacy. Never saw anything like it."],
	"tyler": ["Tyler: I could see the whole highway from that car. Nobody was leaving.", "Tyler: Bro, Elijah has a GUN. Since when does Elijah have a gun?"],
}
var _act := ""
var _act_t := 0.0
var _goal := Vector3.INF
var _chop_t := 0.0
var _stump: Node3D
var _buddy: Node3D


func _camp_life(delta: float, p: Node3D) -> void:
	_act_t -= delta
	if _act_t <= 0.0:
		_pick_activity()
	var near_player := p and p.global_position.distance_to(global_position) < 4.0
	if near_player:
		_face_to(p.global_position)
		rig._play("talk")
		return
	if _act == "chat" and is_instance_valid(_buddy):
		_goal = _buddy.global_position + (global_position - _buddy.global_position).normalized() * 1.4
	if _goal != Vector3.INF:
		var to := _goal - global_position
		to.y = 0
		if to.length() > 0.4:
			var dc := _steer(to.normalized())
			if dc == Vector3.ZERO:
				_goal = Vector3.INF   # can't get there without walking through something: pick something else
				_act_t = 0.0
				return
			global_position += dc * 1.6 * delta
			global_position.y = world.height_at(global_position.x, global_position.z) if world else global_position.y
			_face_to(_goal)
			rig._play("walk")
			return
	match _act:
		"fire":
			_face_to(Vector3(0, global_position.y, 0))
			rig._play("idle")
		"chop":
			_chop_t -= delta
			var swing := _chop_t < 0.25
			rig._play("guard_idle" if swing and rig.has_anim("guard_idle") else "idle")
			if _chop_t <= 0.0:
				_chop_t = 1.3
				if p and p.global_position.distance_to(global_position) < 30.0:
					Sfx.play("knock", global_position, -8.0)
		"chat":
			if is_instance_valid(_buddy):
				_face_to(_buddy.global_position)
			rig._play("talk")
		"build":
			if is_instance_valid(_buddy) and _buddy.has_method("work"):
				_face_to(_buddy.global_position)
				rig._play("search")
				_buddy.work(delta * 0.8)
			else:
				_act_t = 0.0
		_:
			rig._play("idle")


func _pick_activity() -> void:
	var roll := randf()
	match info.get("mood", ""):   # the nervous stay by the fire, the tough chop wood, the chatty go find someone
		"nervous", "sweet": roll *= 0.6
		"tough", "grumpy": roll = 0.35 + roll * 0.3 if roll < 0.5 else roll
		"chatty", "funny": roll = 0.55 + roll * 0.25 if roll < 0.6 else roll
	_buddy = null
	# a blueprint nearby? grab a hammer
	var bp: Node3D = null
	for b in get_tree().get_nodes_in_group("blueprints"):
		if b.global_position.distance_to(global_position) < 45.0 and (bp == null or b.global_position.distance_to(global_position) < bp.global_position.distance_to(global_position)):
			bp = b
	if bp:
		_act = "build"
		_buddy = bp
		_goal = bp.global_position + (global_position - bp.global_position).normalized() * 1.3
		_act_t = 25.0
		return
	var mates: Array = get_tree().get_nodes_in_group("survivors").filter(func(o): return o != self and o.state == "camp")
	if roll < 0.35:
		_act = "fire"
		var a := randf() * TAU
		_goal = Vector3(cos(a) * 2.4, 0, sin(a) * 2.4)
	elif roll < 0.55:
		_act = "chop"
		_goal = Vector3(-6.5, 0, -3.5)
		if _stump == null:   # a chopping block with a little pile of split wood
			_stump = Node3D.new()
			get_parent().add_child(_stump)
			_stump.global_position = Vector3(-6.5, (world.height_at(-6.5, -4.6) if world else 0.0), -4.6)
			for i in 4:
				var lg := MeshInstance3D.new()
				var cy := CylinderMesh.new(); cy.top_radius = 0.16; cy.bottom_radius = 0.16; cy.height = 0.5 if i == 0 else 0.9
				lg.mesh = cy
				var m := StandardMaterial3D.new(); m.albedo_color = Color("7a5a3a")
				lg.material_override = m
				lg.position = Vector3(0, 0.25, 0) if i == 0 else Vector3(0.7, 0.16 + (i - 1) * 0.3, 0.3)
				if i > 0:
					lg.rotation.z = PI * 0.5
				_stump.add_child(lg)
	elif roll < 0.8 and not mates.is_empty():
		_act = "chat"
		_buddy = mates[randi() % mates.size()]
		var b = world.get("banter") if world else null
		var pl := get_tree().get_first_node_in_group("player") as Node3D
		if b and pl and pl.global_position.distance_to(global_position) < 14.0 and CAMP_CHAT.has(id):
			var lines: Array = CAMP_CHAT[id]
			var ln: String = lines[randi() % lines.size()]
			b.say(ln.get_slice(":", 0), ln.get_slice(": ", 1))
		elif b and pl and pl.global_position.distance_to(global_position) < 14.0 and info.has("mood") and randf() < 0.6:
			b.say(info["name"], NPCTalk.chat(info))
	else:
		_act = "wander"
		var a2 := randf() * TAU
		_goal = Vector3(cos(a2), 0, sin(a2)) * randf_range(4.0, 9.0)
	_act_t = randf_range(10.0, 20.0)


func _face_to(at: Vector3) -> void:
	var d := at - global_position
	if Vector2(d.x, d.z).length() > 0.05:
		rig.rotation.y = lerp_angle(rig.rotation.y, atan2(-d.x, -d.z), 0.18)


## Walk around walls, tents and fences instead of through them: try straight, then angled off to each side.
## Inside a shop or house: walk to the front door and out onto the street before heading for camp.
var _path: Array = []
func _exit_path() -> void:
	var best: Node3D = null
	var bd := 8.0
	for h in get_tree().get_nodes_in_group("houses"):
		var dd: float = h.global_position.distance_to(global_position)
		if dd < bd:
			var lp: Vector3 = h.to_local(global_position)
			if absf(lp.x) < h.W * 0.5 and absf(lp.z) < h.D * 0.5:   # actually inside it
				best = h; bd = dd
	if best == null:
		return
	if not best.broken and best.has_method("open_door"):
		best.open_door()
	var hz: float = best.D * 0.5
	var lp0: Vector3 = best.to_local(global_position)
	_path = [best.to_global(Vector3(lp0.x, 0, hz - 0.9)),      # straight up their aisle
		best.to_global(Vector3(best.dx, 0, hz - 0.9)), best.to_global(Vector3(best.dx, 0, hz + 2.4))]


func _steer(d: Vector3) -> Vector3:
	for ang in [0.0, 0.6, -0.6, 1.2, -1.2]:
		var t := d.rotated(Vector3.UP, ang)
		if not Sight.blocked(self, global_position, t, 0.7):
			return t
	return Vector3.ZERO
