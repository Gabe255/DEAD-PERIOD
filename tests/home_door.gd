extends SceneTree
var t := 0.0
var step := 0
var p; var h
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 0.2:
		var g = root.get_node("Game"); g.new_game(); g.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 5.0:
		p = current_scene.player
		for x in get_nodes_in_group("houses"):
			if x.home: h = x
		for e in get_nodes_in_group("enemies"): e.queue_free()
		p.global_position = h.to_global(Vector3(h.dx, 0.4, -0.5))
		var dir: Vector3 = (h.to_global(Vector3(h.dx, 1.2, h.D * 0.5)) - p.global_position).normalized()
		p.yaw = atan2(-dir.x, -dir.z); p.set("pitch", 0.0)
		step = 2; t = 0
	elif step == 2 and t > 1.5:
		root.get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/501492526652/scratchpad/fps/home_door.png")
		print("DOOR DONE"); quit()
	return false
