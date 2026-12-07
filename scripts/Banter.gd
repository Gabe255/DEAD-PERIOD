extends Node
## Keeps it from feeling lonely: Elijah, Mina and Bella talk while you play.
## Idle chatter every so often, plus reactions (kills, big zombies, low health, out of ammo).
## Lines show as subtitles on the viewmodel layer.

const IDLE_SOLO := [
	["Elijah", "Stay close, Bella. Good girl."],
	["Elijah", "Ray's camp, Ray's camp... Mom said follow the highway."],
	["Elijah", "Bro, I was literally on episode six. Six!"],
	["Bella", "*sniffs a tree very seriously*"],
	["Elijah", "If I see one more zombie in a bathrobe I'm gonna lose it."],
	["Elijah", "Note to self: zombies do NOT like the shove."],
]
const IDLE_DUO := [
	["Mina", "So... you come here often? To the apocalypse?"],
	["Elijah", "My mom's gonna kill me. I left the TV on."],
	["Mina", "Bella's honestly the best shot out of all three of us."],
	["Mina", "I used to fix cars here. Now I fix... this. Zombies. With bullets."],
	["Elijah", "You think the evac convoy has snacks?"],
	["Mina", "They had to have snacks. Rescue without snacks is just a car ride."],
	["Mina", "Heads up, aim for the head. Saves ammo. Ray's rule."],
	["Elijah", "Ms. Carter would be so proud of my aim right now."],
	["Mina", "When this is over I'm sleeping for a week. Maybe two."],
	["Bella", "*wags at Mina*"],
	["Mina", "...she likes me. I'm keeping her. Joking. Mostly."],
]
const REACT := {
	"kill_streak": [["Mina", "Okay, okay, show-off!"], ["Elijah", "Did you see that?!"], ["Mina", "Nice! Keep 'em coming!"]],
	"tank": [["Mina", "Uh. That one's BIG. Back up and shoot!"], ["Elijah", "Nope. Nope nope nope. Okay - shooting."],
		["Mina", "Big guy! When he winds up red - MOVE!"]],
	"low_hp": [["Mina", "You're hurt! Eat something or bandage up!"], ["Elijah", "I need a minute... (Q eat, F bandage)"]],
	"no_ammo": [["Elijah", "I'm dry! Shove 'em and find ammo!"], ["Mina", "Check the green boxes for ammo!"]],
	"mina_join": [["Mina", "Alright, Elijah. Lead the way. I've got your back."]],
	"gun": [["Elijah", "Ohhh, this changes things."], ["Mina", "Now THAT'S a gun."]],
}

var _idle_t := 18.0
var _react_cd := 0.0
var _kills_window := []
var _seen_tanks := {}
var _was_low := false
var _had_mina := false
var _guns := 1
var _sub: Label
var _sub_t := 0.0
var _queue: Array = []


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	_sub = Label.new()
	_sub.anchor_left = 0.0; _sub.anchor_right = 1.0; _sub.anchor_top = 1.0; _sub.anchor_bottom = 1.0
	_sub.offset_top = -170; _sub.offset_bottom = -110
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_sub.add_theme_constant_override("outline_size", 8)
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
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


func on_kill() -> void:
	var now := Time.get_ticks_msec()
	_kills_window.append(now)
	_kills_window = _kills_window.filter(func(t): return now - t < 6000)
	if _kills_window.size() >= 4:
		_kills_window.clear()
		react("kill_streak")


func _process(delta: float) -> void:
	_react_cd -= delta
	_sub_t -= delta
	_sub.add_theme_font_size_override("font_size", int(24 * Game.setting("sub_size", 1.0)))
	if _sub_t <= 0.0:
		if _queue.is_empty():
			_sub.text = ""
		else:
			var l: Array = _queue.pop_front()
			var col: String = {"Elijah": "c8a8ff", "Mina": "8ac8ff", "Bella": "ffd890", "Ray": "ffb070"}.get(l[0], "ffffff")
			_sub.text = "%s: %s" % [l[0], l[1]] if l[0] != "Bella" else "Bella %s" % l[1]
			_sub.add_theme_color_override("font_color", Color(col))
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
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.get("kind") == "tank" and not _seen_tanks.has(e) and e.global_position.distance_to(pl.global_position) < 28.0:
			_seen_tanks[e] = true
			react("tank")
	_idle_t -= delta
	if _idle_t <= 0.0 and _queue.is_empty():
		_idle_t = randf_range(30.0, 55.0)
		var pool := IDLE_DUO if mina else IDLE_SOLO
		var i := randi() % pool.size()
		say(pool[i][0], pool[i][1])
		if mina and pool[i][0] == "Bella":   # Mina answers Bella's wag
			say(IDLE_DUO[i + 1][0], IDLE_DUO[i + 1][1])
