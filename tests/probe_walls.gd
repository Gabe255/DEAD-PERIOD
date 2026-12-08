extends SceneTree
var t := 0.0
var step := 0
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 0.2:
		root.get_node("Game").new_game()
		change_scene_to_file("res://scenes/Prologue.tscn"); step = 1; t = 0
	elif step == 1 and t > 3.0:
		var p = current_scene
		p._check("pack", ""); p._check("feed", ""); p._bus_stop(); step = 2; t = 0
	elif step == 2 and t > 3.0:
		root.get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/501492526652/scratchpad/fps/stop_a.png")
		for n in current_scene.find_children("Deco", "Node3D", true, false):
			if n.get_parent().position.x < 50: n.visible = false
		step = 3; t = 0
	elif step == 3 and t > 0.5:
		root.get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/501492526652/scratchpad/fps/stop_b.png")
		print("PROBE DONE"); quit()
	return false
