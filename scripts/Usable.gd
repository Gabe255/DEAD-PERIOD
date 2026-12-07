class_name Usable
extends Node3D
## Anything you can walk up to and press E on: a backpack, a dog bowl, a door, a person to talk to.
## Set `text` (the prompt) and `on_use`. `enabled` false hides the prompt.

var text := "E  Use"
var on_use: Callable
var enabled := true


func _ready() -> void:
	add_to_group("interact")


func prompt() -> String:
	return text if enabled else ""


func interact(_p: Node) -> void:
	if enabled and on_use.is_valid():
		on_use.call()
