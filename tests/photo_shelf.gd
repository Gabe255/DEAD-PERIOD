extends SceneTree
var t := 0.0
var step := 0
var w
const OUT := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 0.2:
		var g = root.get_node("Game"); g.new_game(); g.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 6.0:
		w = current_scene
		for h in w.get_tree().get_nodes_in_group("houses"):
			if h.owner_name != "":
				for e in w.get_tree().get_nodes_in_group("enemies"):
					e.queue_free()
				w.player.global_position = h.to_global(Vector3(h.W * 0.5 - 1.6, 0.4, 0.5))
				var tgt: Vector3 = h.to_global(Vector3(h.W * 0.5, 2.6, 2.6))
				var dd: Vector3 = tgt - w.player.global_position
				w.player.yaw = atan2(-dd.x, -dd.z)
				print("HOUSE ", h.owner_name)
				break
		step = 2; t = 0
	elif step == 2 and t > 2.5:
		root.get_viewport().get_texture().get_image().save_png(OUT + "photo_shelf.png")
		print("SHELF DONE"); quit()
	return false
