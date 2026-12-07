extends Node3D
## The spot at a house's front door: kick it in (loud), pry it open quietly with a blade or crowbar,
## close it behind you, and barricade it with scrap when they're hunting you.

var house: Node
var _bash_t := 0.0


func _ready() -> void:
	add_to_group("interact")


func _pry_tool() -> String:
	var p := get_tree().get_first_node_in_group("player")
	if p and p.melee_id in ["crowbar", "knife", "machete"]:
		return p.melee_id
	return ""


func _hunted() -> bool:
	for z in get_tree().get_nodes_in_group("enemies"):
		if z.get("ai") in ["chase", "search"] and z.global_position.distance_to(global_position) < 30.0:
			return true
	return false


func prompt() -> String:
	if house == null:
		return ""
	var p := get_tree().get_first_node_in_group("player")
	var inside: bool = p != null and house.inside(p.global_position)
	if house.broken:
		return "" if house.wrecked else "E  Close the door"
	if inside:
		if house.barricaded:
			return "E  Tear the barricade down"
		if _hunted() and Game.count("scrap") >= 2:
			return "E  Barricade the door (2 scrap)"
		return "E  Open the door"
	if house.home or house.get("_was_opened"):
		return "E  Open the door"
	var t := _pry_tool()
	if t != "":
		return "E  Pry it open quietly (%s)" % t
	return "E  Kick the door in - LOUD (or find a crowbar / knife)"


func interact(p: Node) -> void:
	if house.broken:
		house.close_door()
		return
	var inside: bool = house.inside(p.global_position)
	if inside:
		if not house.barricaded and _hunted() and Game.count("scrap") >= 2:
			p.begin_act("grab", 1.4, house.barricade)
		else:
			house.swing_open()
		return
	if house.home or house.get("_was_opened"):
		house.swing_open()
		return
	if _pry_tool() != "":
		if p.begin_act("grab", 2.2, func():
			house.set("_was_opened", true)
			house.swing_open()
			Game.stat("pried", 1)):
			Sfx.play("creak", global_position, -10.0)
		return
	if p.has_method("begin_act"):
		if p.begin_act("kick", 0.5):
			await get_tree().create_timer(0.22).timeout   # boot connects partway through
			house.kick_in(p)
			Game.push_style(0.2)
	else:
		house.kick_in(p)


func _physics_process(delta: float) -> void:
	if house == null or house.broken:
		return
	_bash_t -= delta
	if _bash_t > 0.0:
		return
	_bash_t = 0.6
	var dp: Vector3 = house.door.global_position
	var n := 0
	for z in get_tree().get_nodes_in_group("enemies"):
		if z.get("ai") in ["chase", "search"] and z.global_position.distance_to(dp) < 2.4:
			n += 1
	if n > 0:
		house.bash(4.0 * n * (2.0 if n > 2 else 1.0))
