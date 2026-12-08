extends Node
## Keeps it from feeling lonely: Elijah, Mina and Bella talk while you play.
## Idle chatter every so often, plus reactions (kills, big zombies, low health, out of ammo).
## Lines show as subtitles on the viewmodel layer.

const IDLE_SOLO := [
	["Elijah", "Stay close, Bella. Good girl."],
	["Elijah", "Ray's camp, Ray's camp... north of Maple, into the woods. I got it."],
	["Elijah", "Bruh I was on episode six. SIX. Now I'm never finding out who did it."],
	["Bella", "*sniffs a tree very seriously*"],
	["Elijah", "Why every zombie in a bathrobe. Who doing wardrobe out here."],
	["Elijah", "Note to self: punching zombies lowkey a terrible plan. Lesson learned."],
]
const IDLE_DUO := [
	["Mina", "Rate this apocalypse. Out of ten. I'm giving it a three."],
	["Elijah", "Ms. Carter really finna mark us absent. For the apocalypse."],
	["Mina", "Not gonna lie, Bella's carrying this whole team."],
	["Mina", "I fix cars. I did not sign up to fix zombies. With a nail gun. And yet."],
	["Elijah", "You think the evac convoy got snacks? Be honest with me."],
	["Mina", "If there's no snacks it's not a rescue, it's an Uber."],
	["Mina", "Heads up, aim for the head. Saves ammo. Ray's rule."],
	["Elijah", "My aim CRAZY right now. Somebody clip that."],
	["Mina", "When this is over I'm sleeping for a week. Do not text me."],
	["Bella", "*wags at Mina*"],
	["Mina", "...She likes me. She's mine now. Kidding. Mostly. Deadass though."],
	["Jordan", "If I die, tell my mama I ain't eat the last honey bun. Lie to her face."],
	["Elijah", "You been doing that same dance since third grade."],
	["Jordan", "And it been FIRE since third grade. Ask anybody at the family reunion."],
	["Jordan", "This bat was Coach Reyes'. Coach, if you see this, I'm sorry. Kinda."],
	["Anna", "...It's quiet. I don't like quiet."],
	["Anna", "My mom would know what to do."],
	["Jordan", "Anna said a whole sentence. Somebody screenshot that."],
	["Anna", "...I talk when there's something to say, Jordan."],
	["Mina", "This nail gun is NOT rated for zombies. Works anyway."],
	["Jordan", "Remember when you cried at that toy movie? ...Just checking we still got jokes."],
	["Elijah", "You cried harder, bruh. Your granny had to hold you."],
	["Jordan", "...We don't speak on that."],
]
const REACT := {
	"kill_streak": [["Jordan", "AYO HE COOKING!"], ["Jordan", "Main character energy, no cap."], ["Mina", "Okay you ate that. Show-off."], ["Elijah", "Y'all SEE that?!"], ["Mina", "Nice! Keep 'em coming!"]],
	"tank": [["Mina", "Uh. That one's BIG. Back up and shoot!"], ["Elijah", "Nope. Nah. Absolutely not. ...Okay, shooting."],
		["Mina", "Big guy! When he winds up red - MOVE!"]],
	"low_hp": [["Mina", "You're hurt! Eat something or bandage up!"], ["Elijah", "Hold up, I need a minute... (Q eat, F bandage)"]],
	"no_ammo": [["Elijah", "I'm dry! I'm DRY! Gotta find ammo!"], ["Mina", "Check the green boxes for ammo!"]],
	"mina_join": [["Mina", "Alright, Elijah. Lead the way. I've got your back."]],
	"gun": [["Elijah", "Ohhh, it's OVER for them now."], ["Mina", "Now THAT'S a gun."]],
	"rain": [["Jordan", "Wet AND scared. My braids gon' be ruined. This day keep giving."], ["Mina", "Rain's good. Covers our footsteps."], ["Anna", "...I like the rain. It's quieter."]],
	"storm": [["Jordan", "That thunder had me jumping more than the zombies, deadass."], ["Elijah", "You good, Bella. It's just thunder. I got you."]],
	"fog": [["Anna", "I can't see anything. ...Neither can they, I guess."], ["Mina", "Fog. Stay tight, eyes open."]],
	"takedown": [["Jordan", "Yo. YO. That was so clean. Nobody heard NOTHING."], ["Mina", "Clean. Nobody heard a thing."], ["Anna", "...That was quiet. Good."]],
	"throw": [["Jordan", "That bottle went crazy. They all fell for it."], ["Mina", "Nice. Go, while they're looking."]],
	"alarm": [["Jordan", "WHO TOUCHED THE CAR?! Y'all wildin'!"], ["Mina", "Alarm! Get away from it, they're coming!"], ["Anna", "...Too loud. Too loud."]],
	"note": [["Anna", "Keep that. Ray will want it for the wall."], ["Jordan", "Nah that's creepy. Pin it on the wall, bro."]],
	"guts": [["Jordan", "Bro you REEK. I'm walking over here. Six feet. Ten."], ["Mina", "...Genius. Disgusting. But genius."], ["Anna", "Don't touch me. Please."]],
	"hide": [["Jordan", "(whispering) bruh it's no room in here"], ["Anna", "(whispering) ...shh."]],
	"house": [["Elijah", "My bad, whoever stay here. Emergency."], ["Elijah", "Knock knock. ...Yeah, nobody home. Hopefully."],
		["Mina", "Check the kitchen. Everybody has a secret snack drawer."], ["Elijah", "My mama would END me for kicking a door. End me."]],
}
## Mina's battle callouts: short, quick, their own cooldown so they don't wait behind chatter.
const CALLOUT := {
	"reload": [["Mina", "Reloading? I got you!"], ["Mina", "Covering you - reload!"], ["Mina", "Go, I'm on it!"]],
	"behind": [["Mina", "Behind you!"], ["Mina", "Elijah - six o'clock!"], ["Mina", "Turn around, turn around!"]],
	"runner": [["Mina", "Runner! Fast one!"], ["Mina", "That one's sprinting - head!"], ["Mina", "Runner, left side!"]],
	"many": [["Mina", "There's a bunch of 'em!"], ["Mina", "Group coming - pick your shots!"]],
}
## Little back-and-forths between everybody. Only plays when everyone in it is with you.
const CONVOS := [
	[["Jordan", "Anna. Rate my zombie impression. Out of ten. Be honest."], ["Anna", "...Two."], ["Jordan", "TWO?! That's disrespectful."], ["Anna", "The groan was okay."]],
	[["Mina", "When we find a working car, I'm driving."], ["Jordan", "Bet. I got shotgun."], ["Elijah", "Bella gets shotgun."], ["Jordan", "...Yeah, that's fair."]],
	[["Anna", "My mom says you can tell a lot about people by how they act when they're scared."], ["Jordan", "What that say about me?"], ["Anna", "...That you talk a lot."]],
	[["Elijah", "Mina, how you learn all the car stuff?"], ["Mina", "My dad. Every Saturday under the hood. I hated it. ...I miss it."]],
	[["Jordan", "Ava gon' be so mad I took her flashlight."], ["Elijah", "She seven, bro."], ["Jordan", "She seven and TERRIFYING. She got my granny's whole attitude."]],
	[["Anna", "Elijah. Your mom works dispatch, right?"], ["Elijah", "Yeah. She good. She gotta be."], ["Anna", "...Mine's a nurse. They're both the kind that doesn't stop."]],
	[["Mina", "Jordan, if you whistle one more time-"], ["Jordan", "It's a DISTRACTION technique. It's strategy."], ["Mina", "It's a distraction to ME."]],
	[["Jordan", "Real talk. Top three foods you'd fight for right now."], ["Elijah", "Hot chips. My granny's mac and cheese. Hot chips."], ["Anna", "...Grapes."], ["Jordan", "Anna. Grapes?? In the APOCALYPSE??"]],
	[["Elijah", "Bella been sniffing everything."], ["Mina", "Follow her nose. She found more stuff than any of us."], ["Bella", "*proud sneeze*"]],
	[["Anna", "Do you think they remember? Who they were?"], ["Elijah", "...I hope not."], ["Jordan", "Can we talk about something else. Please. I'm begging."]],
]
## At camp: Ray, and Jordan's little brother and sister.
const CAMP_CONVOS := [
	[["Ben", "Elijah! Elijah! Can Bella sleep in our tent?"], ["Elijah", "If Ray say it's cool."], ["Ray", "...Fine. Keep her off my boots."]],
	[["Ava", "Jordan, you took my flashlight."], ["Jordan", "I BORROWED it. For survival purposes."], ["Ava", "I'm telling Mom."]],
	[["Ray", "Fence held last night. Barely. We need more scrap."], ["Mina", "I'll see what I can pull off the cars."]],
	[["Ben", "Are the monsters gonna come in here?"], ["Ray", "Not while I'm around, little man."], ["Ben", "...Okay."]],
	[["Ava", "Anna, can you braid my hair?"], ["Anna", "...Sure. Sit still."], ["Ava", "Jordan does it bad."], ["Jordan", "I'm RIGHT HERE. Wow."]],
	[["Ray", "Your mom radioed me before the lines went down, Elijah. She said you'd make it."], ["Elijah", "...She was right."]],
	[["Ben", "Bella licked my whole face."], ["Ava", "That means she likes you. Or you have food."]],
]
const PITCH := {"Elijah": 1.0, "Jordan": 0.88, "Anna": 1.2, "Mina": 1.35, "Ray": 0.75, "Bella": 1.8, "TV": 0.9, "Ava": 1.5, "Ben": 1.6}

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
var _cur_who := ""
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
	if Game.tutorial:
		return   # the tutorial is talking: nobody interrupts
	var cs := get_tree().current_scene if is_inside_tree() else null
	if cs and cs.get("memories") and cs.memories.active != "":
		return   # inside a flashback: the present stays quiet
	_queue.append([who, text])


## Forget anything this person was still going to say (they got rescued: no more yelling for help).
func drop(who: String) -> void:
	_queue = _queue.filter(func(l): return l[0] != who)
	if _sub_t > 0.0 and _cur_who == who:
		_sub.say("", "")
		_sub_t = 0.0


func react(kind: String) -> void:
	if Game.tutorial or _react_cd > 0.0 or not REACT.has(kind):
		return
	var pool: Array = REACT[kind]
	var ok := pool.filter(func(l): return _here(l[0]))
	if ok.is_empty():
		return
	var l: Array = ok[randi() % ok.size()]
	say(l[0], l[1])
	_react_cd = 9.0
	_idle_t = maxf(_idle_t, 14.0)


## Is this person with you right now?
func _here(who: String) -> bool:
	match who:
		"Elijah", "Bella", "TV":
			return true
		"Ray":
			return _at_camp()
		"Ava", "Ben":
			return _at_camp() and get_tree().get_first_node_in_group("kids") != null   # they move into camp later
	return Game.recruited.has(who.to_lower())


func _at_camp() -> bool:
	var pl := get_tree().get_first_node_in_group("player")
	return pl != null and Vector2(pl.global_position.x, pl.global_position.z).length() < 18.0 \
		and get_tree().current_scene.get("quest") != null and int(get_tree().current_scene.get("quest")) >= 0


func callout(kind: String) -> void:
	if Game.tutorial or _call_cd > 0.0 or not Game.recruited.has("mina"):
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
			_cur_who = l[0]
			_sub.say(l[0], l[1])
			_sub_t = 2.2 + l[1].length() * 0.045

	if Game.busy or Game.tutorial:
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
		# a little conversation half the time, if everybody in it is here
		var convos: Array = (CAMP_CONVOS if _at_camp() else CONVOS).filter(func(c): return c.all(func(l): return _here(l[0])))
		if not convos.is_empty() and randf() < 0.55:
			for l in convos[randi() % convos.size()]:
				say(l[0], l[1])
			return
		var pool: Array = (IDLE_DUO if mina else IDLE_SOLO).filter(func(l): return _here(l[0]))
		if pool.is_empty():
			return
		var i := randi() % pool.size()
		say(pool[i][0], pool[i][1])
