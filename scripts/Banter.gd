extends Node
## Keeps it from feeling lonely: Elijah, Mina and Bella talk while you play.
## Idle chatter every so often, plus reactions (kills, big zombies, low health, out of ammo).
## Lines show as subtitles on the viewmodel layer.

const IDLE_SOLO := [
	["Elijah", "Stay close, Bella. Good girl."],
	["Elijah", "Ray's camp, Ray's camp... north of Maple Street, into the woods."],
	["Elijah", "Bro, I was literally on episode six. Six!"],
	["Bella", "*sniffs a tree very seriously*"],
	["Elijah", "If I see one more zombie in a bathrobe I'm gonna lose it."],
	["Elijah", "Note to self: zombies do NOT like getting punched."],
]
const IDLE_DUO := [
	["Mina", "So... you come here often? To the apocalypse?"],
	["Elijah", "Ms. Carter is SO gonna mark us all absent."],
	["Mina", "Bella's honestly the best shot out of all three of us."],
	["Mina", "I used to fix cars here. Now I fix... this. Zombies. With bullets."],
	["Elijah", "You think the evac convoy has snacks?"],
	["Mina", "They had to have snacks. Rescue without snacks is just a car ride."],
	["Mina", "Heads up, aim for the head. Saves ammo. Ray's rule."],
	["Elijah", "Ms. Carter would be so proud of my aim right now."],
	["Mina", "When this is over I'm sleeping for a week. Maybe two."],
	["Bella", "*wags at Mina*"],
	["Mina", "...she likes me. I'm keeping her. Joking. Mostly."],
	["Jordan", "Bro, if I die, tell my mom I didn't eat the last Pop-Tart. Lie to her."],
	["Elijah", "You've been doing that same dumb dance since the third grade."],
	["Jordan", "And it's been FIRE since the third grade."],
	["Jordan", "This bat used to be the gym teacher's. Coach Reyes, if you see this, I'm sorry."],
	["Anna", "...It's quiet. I don't like quiet."],
	["Anna", "My mom would know what to do."],
	["Jordan", "Anna said a whole sentence. Somebody write it down."],
	["Anna", "...I talk when there's something to say, Jordan."],
	["Mina", "This nail gun is NOT rated for zombies. Works anyway."],
	["Jordan", "Elijah, remember when you cried at Toy Story 3? ...Just checking we still alive."],
	["Elijah", "You cried harder, bro."],
	["Jordan", "...We don't talk about it."],
]
const REACT := {
	"kill_streak": [["Jordan", "AYO! He's cooking!"], ["Jordan", "Okay Call of Duty, calm down."], ["Mina", "Okay, okay, show-off!"], ["Elijah", "Did you see that?!"], ["Mina", "Nice! Keep 'em coming!"]],
	"tank": [["Mina", "Uh. That one's BIG. Back up and shoot!"], ["Elijah", "Nope. Nope nope nope. Okay - shooting."],
		["Mina", "Big guy! When he winds up red - MOVE!"]],
	"low_hp": [["Mina", "You're hurt! Eat something or bandage up!"], ["Elijah", "I need a minute... (Q eat, F bandage)"]],
	"no_ammo": [["Elijah", "I'm dry! Punch 'em and find ammo!"], ["Mina", "Check the green boxes for ammo!"]],
	"mina_join": [["Mina", "Alright, Elijah. Lead the way. I've got your back."]],
	"gun": [["Elijah", "Ohhh, this changes things."], ["Mina", "Now THAT'S a gun."]],
	"house": [["Elijah", "Sorry, whoever lives here. Emergency."], ["Elijah", "Knock knock. ...Yeah, nobody's home."],
		["Mina", "Check the kitchen. People always hide snacks in the kitchen."], ["Elijah", "Mom would KILL me for kicking a door."]],
}
## Mina's battle callouts: short, quick, their own cooldown so they don't wait behind chatter.
const CALLOUT := {
	"reload": [["Mina", "Reloading? I got you!"], ["Mina", "Covering you - reload!"], ["Mina", "Go, I'm on it!"]],
	"behind": [["Mina", "Behind you!"], ["Mina", "Elijah - six o'clock!"], ["Mina", "Turn around, turn around!"]],
	"runner": [["Mina", "Runner! Fast one!"], ["Mina", "That one's sprinting - head!"], ["Mina", "Runner, left side!"]],
	"many": [["Mina", "There's a bunch of 'em!"], ["Mina", "Group coming - pick your shots!"]],
}
const PITCH := {"Elijah": 1.0, "Jordan": 0.88, "Anna": 1.2, "Mina": 1.35, "Ray": 0.75, "Bella": 1.8, "TV": 0.9}

var _idle_t := 18.0
var _react_cd := 0.0
var _kills_window := []
var _seen_tanks := {}
var _was_low := false
var _had_mina := false
var _guns := 1
var _sub: SubtitleBox
var _sub_t := 0.0
var _queue: Array = []
var _call_cd := 0.0
var _seen_runners := {}
var _was_reloading := false


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	_sub = SubtitleBox.new(760.0, 21)
	_sub.offset_top = -250; _sub.offset_bottom = -150
	layer.add_child(_sub)


func say(who: String, text: String) -> void:
	_queue.append([who, text])


func react(kind: String) -> void:
	if _react_cd > 0.0 or not REACT.has(kind):
		return
	var pool: Array = REACT[kind]
	var mina := Game.recruited.has("mina")
	var ok := pool.filter(func(l): return l[0] != "Mina" or mina)
	if ok.is_empty():
		return
	var l: Array = ok[randi() % ok.size()]
	say(l[0], l[1])
	_react_cd = 9.0
	_idle_t = maxf(_idle_t, 14.0)


func callout(kind: String) -> void:
	if _call_cd > 0.0 or not Game.recruited.has("mina"):
		return
	var pool: Array = CALLOUT[kind]
	var l: Array = pool[randi() % pool.size()]
	_queue.push_front(l)
	_sub_t = minf(_sub_t, 0.0)
	_call_cd = 6.0


func on_kill() -> void:
	var now := Time.get_ticks_msec()
	_kills_window.append(now)
	_kills_window = _kills_window.filter(func(t): return now - t < 6000)
	if _kills_window.size() >= 4:
		_kills_window.clear()
		react("kill_streak")


func _process(delta: float) -> void:
	_react_cd -= delta
	_call_cd -= delta
	_sub_t -= delta
	_sub.modulate.a = 0.0 if Game.busy else 1.0   # a conversation is on screen: keep out of its way

	if _sub_t <= 0.0:
		if _queue.is_empty():
			_sub.say("", "")
		else:
			var l: Array = _queue.pop_front()
			_sub.say(l[0], l[1])
			_sub_t = 2.2 + l[1].length() * 0.045

	if Game.busy:
		return
	var pl: Node = get_tree().get_first_node_in_group("player")
	if pl == null:
		return
	var mina := Game.recruited.has("mina")
	if mina and not _had_mina:
		_had_mina = true
		react("mina_join")
	var guns := 0
	for g in pl.owned:
		if pl.owned[g]:
			guns += 1
	if guns > _guns:
		_guns = guns
		_react_cd = 0.0
		react("gun")
	var low: bool = Game.hp < 30.0
	if low and not _was_low:
		_react_cd = 0.0
		react("low_hp")
	_was_low = low
	var g: Dictionary = pl.GUNS[pl.gun]
	if pl.mag[pl.gun] == 0 and Game.count(g["ammo"]) == 0 and Input.is_action_just_pressed("fire"):
		react("no_ammo")
	var near := 0
	var fwd: Vector3 = pl.facing_vec()
	var reloading: bool = pl.reload_t > 0.0
	for e in get_tree().get_nodes_in_group("enemies"):
		var to: Vector3 = e.global_position - pl.global_position
		var dist := to.length()
		if e.get("kind") == "tank" and not _seen_tanks.has(e) and dist < 28.0:
			_seen_tanks[e] = true
			react("tank")
		if e.get("ai") in ["chase", "windup", "swing"]:
			if dist < 14.0:
				near += 1
			to.y = 0
			if dist < 5.0 and to.normalized().dot(fwd) < -0.3:
				callout("behind")
			if e.get("kind") == "runner" and dist < 22.0 and not _seen_runners.has(e):
				_seen_runners[e] = true
				callout("runner")
	if reloading and not _was_reloading and near > 0:
		callout("reload")
	_was_reloading = reloading
	if near >= 5:
		callout("many")
	_idle_t -= delta
	if _idle_t <= 0.0 and _queue.is_empty():
		_idle_t = randf_range(30.0, 55.0)
		var pool := IDLE_DUO if mina else IDLE_SOLO
		var i := randi() % pool.size()
		say(pool[i][0], pool[i][1])
		if mina and pool[i][0] == "Bella":   # Mina answers Bella's wag
			say(IDLE_DUO[i + 1][0], IDLE_DUO[i + 1][1])
