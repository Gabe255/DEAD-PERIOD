extends Node3D
## The spot outside a house's front door you interact with (E) to kick it in.

var house: Node


func _ready() -> void:
	add_to_group("interact")


func prompt() -> String:
	return "" if house == null or house.broken else "E  Kick the door in (or shoot it)"


func interact(p: Node) -> void:
	house.kick_in(p)
