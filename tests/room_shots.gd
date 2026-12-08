extends SceneTree
## Elijah's room in the opening: the desk + backpack, the posters, and the bus seats.
var t := 0.0
var step := 0
const OUT := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
func _shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
func _process(d: float) -> bool:
	t += d
	var p = current_scene
	if step == 0 and t > 0.2:
		root.get_node("Game").new_game()
		change_scene_to_file("res://scenes/Prologue.tscn"); step = 1; t = 0
	elif step == 1 and t > 3.0:
		p.player.global_position = Vector3(-2.0, 0.2, -2.9); p.player.yaw = 0.0; p.player.pitch = -0.5; p._sub.visible = false; step = 2; t = 0
	elif step == 2 and t > 1.5:
		_shot("room_a"); p.player.global_position = Vector3(-4.0, 0.2, 0.6); p.player.yaw = -PI * 0.5; step = 3; t = 0
	elif step == 3 and t > 1.5:
		_shot("room_b"); p.player.global_position = Vector3(-3.4, 0.2, 1.0); p.player.yaw = PI * 0.92; step = 4; t = 0
	elif step == 4 and t > 1.5:
		_shot("room_c"); p._check("pack", ""); p._check("feed", ""); p._to_bus(); step = 5; t = 0
	elif step == 5 and t > 3.0:
		p._yaw_goal = 1.2; step = 6; t = 0
	elif step == 6 and t > 2.0:
		_shot("room_d"); print("ROOM DONE"); quit()
	return false
