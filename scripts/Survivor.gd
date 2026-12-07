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
}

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
	info = PEOPLE[id]
	add_to_group("interact")
	add_to_group("survivors")
	rig = SpriteRig.new()
	add_child(rig)
	rig.build({"sprite": info["sprite"]})
	rig.position.y = perch
	rig._play("idle")


func _danger() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.dead and e.global_position.distance_to(global_position) < float(info["r"]):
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
		if hud:
			hud.dialogue([info["camp"]], func(): pass)
		return
	if state != "trapped" or not _clear:
		return
	if hud:
		hud.dialogue(info["lines"], _saved)
	else:
		_saved()


func _saved() -> void:
	state = "leaving"
	for k in info["give"]:
		Game.inventory[k] = Game.count(k) + int(info["give"][k])
	Game.saved.append(id)
	Game.toast.emit("%s is heading for Ray's camp   (+%s)" % [info["name"], ", ".join(info["give"].keys().map(func(k): return "%d %s" % [info["give"][k], Game.ITEM_NAMES.get(k, k)]))])
	Sfx.play("clear", global_position, -6.0)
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
				if b:
					b.say(info["name"], info["help"][_shout_i % info["help"].size()])
				_shout_i += 1
		"leaving":
			_leave_t += delta
			rig._play("walk")
			var to := Vector3(-global_position.x, 0, -global_position.z)   # camp is at the origin
			if to.length() > 1.0:
				global_position += to.normalized() * 3.2 * delta
				global_position.y = world.height_at(global_position.x, global_position.z) if world else global_position.y
			if _leave_t > 22.0 or (p and p.global_position.distance_to(global_position) > 60.0):
				queue_free()
		"camp":
			if p and p.global_position.distance_to(global_position) < 5.0:
				rig._play("talk")
			else:
				rig._play("idle")
