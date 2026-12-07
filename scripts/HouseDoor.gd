extends Node3D
## The spot outside a house's front door you interact with (E) to kick it in.

var house: Node


func _ready() -> void:
	add_to_group("interact")


func prompt() -> String:
	return "" if house == null or house.broken else "E  Kick the door in (or shoot it)"


func interact(p: Node) -> void:
	if p.has_method("begin_act"):
		if p.begin_act("kick", 0.5):
			await get_tree().create_timer(0.22).timeout   # boot connects partway through
			house.kick_in(p)
	else:
		house.kick_in(p)
