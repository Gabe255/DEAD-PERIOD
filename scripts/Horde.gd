extends Node
## Horde nights: every second night (starting night 2) waves of zombies come for you.
## Easy and Normal are a fun fight; Hard is meant to be brutal.

var world: Node
var dn: Node
var active := false
var wave := -1
var alive: Array = []
var _wait := 0.0
var _center := Vector3.ZERO

## per difficulty: list of waves, each wave a list of [kind, count]
const WAVES := [
	[[["walker", 5]], [["walker", 6], ["runner", 1]]],
	[[["walker", 6], ["runner", 1]], [["walker", 7], ["runner", 2]], [["walker", 8], ["runner", 2], ["tank", 1]]],
	[[["walker", 10], ["runner", 4]], [["walker", 12], ["runner", 5]], [["walker", 12], ["runner", 6], ["tank", 1]],
		[["walker", 14], ["runner", 6], ["tank", 2]], [["walker", 16], ["runner", 8], ["tank", 3]]],
]


func _ready() -> void:
	dn.dusk.connect(_on_dusk)
	dn.night.connect(_on_night)
	dn.dawn.connect(_on_dawn)


func horde_tonight(day: int) -> bool:
	return day >= 2 and day % 2 == 0


func _say(who: String, line: String) -> void:
	if world.banter:
		world.banter.say(who, line)


func _on_dusk(day: int) -> void:
	if horde_tonight(day):
		Game.toast.emit("HORDE TONIGHT - get back to Ray's camp and get ready!")
		_say("Ray", "(over the radio) Elijah, they're moving in a big group. Get back to camp - tonight's gonna be loud.")
	else:
		_say("Elijah", "Sun's going down. Bella, stay close.")


func _on_night(day: int) -> void:
	if not horde_tonight(day):
		return
	active = true
	wave = -1
	_wait = 4.0
	Game.toast.emit("HERE THEY COME")
	if Game.recruited.has("mina"):
		_say("Mina", "Here they come! Back to back, Elijah!")


func _on_dawn(_day: int) -> void:
	if active:
		_end(false)


func _process(delta: float) -> void:
	if not active:
		return
	alive = alive.filter(func(e): return is_instance_valid(e) and not e.dead)
	var waves: Array = WAVES[Game.difficulty]
	_wait -= delta
	if (alive.size() <= 2 and _wait <= 0.0) or (_wait <= -45.0):
		if wave + 1 >= waves.size():
			if alive.is_empty():
				_end(true)
			return
		wave += 1
		_wait = 3.0
		_spawn(waves[wave])
		Game.toast.emit("Horde wave %d / %d" % [wave + 1, waves.size()])


func _spawn(list: Array) -> void:
	var p: Vector3 = world.player.global_position
	_center = Vector3.ZERO if Vector2(p.x, p.z).length() < 30.0 else p
	for grp in list:
		for i in int(grp[1]):
			var a := randf() * TAU
			var r := randf_range(34.0, 46.0)
			var pos := Vector2(_center.x + cos(a) * r, _center.z + sin(a) * r)
			var e = world._spawn_at(grp[0], pos)
			e.horde = true
			e.aggro_range = 400.0
			e.set_ai("chase")
			alive.append(e)


func _end(won: bool) -> void:
	active = false
	if won:
		Game.toast.emit("HORDE BEATEN! Supplies dropped at camp.")
		var n: int = [3, 3, 5][Game.difficulty]
		for i in n:
			Loot.place(world, Vector3(randf_range(-5, 5), world.height_at(0, 0) + 0.05, randf_range(-5, 5)), "box")
		_say("Elijah", "We... we really did that. Bella, you good? That's my girl.")
		if Game.recruited.has("mina"):
			_say("Mina", "Remind me never to complain about a slow night again.")
	else:
		Game.toast.emit("The sun's up - the horde scatters.")
