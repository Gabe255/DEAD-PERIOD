extends SceneTree
var t := 0.0
var step := 0
var w; var p; var ph
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 0.2:
		var g = root.get_node("Game"); g.new_game(); g.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 5.0:
		w = current_scene; p = w.player
		for e in get_nodes_in_group("enemies"): e.queue_free()
		for g in get_nodes_in_group("interact"):
			if g.get("kind") == "photo": ph = g; break
		if ph == null: print("no photo"); print("PHOTO DONE"); quit(); return false
		var h = ph.get_parent()
		h.open_door()
		p.global_position = h.to_global(Vector3(h.W * 0.5 - 1.6, 0.4, 1.6))
		step = 2; t = 0
	elif step == 2 and t > 1.0:
		var aim: Vector3 = ph.global_position + Vector3(0, 0.12, 0)
		var dir: Vector3 = (aim - p.cam.global_position).normalized()
		p.yaw = atan2(-dir.x, -dir.z)
		p.set("pitch", asin(dir.y))
		step = 3; t = 0
	elif step == 3 and t > 0.5:
		p._find_focus()
		print("focus: ", p.focus, " kind ", p.focus.get("kind") if p.focus else "-", "  dist ", p.global_position.distance_to(ph.global_position))
		ph.get_parent().get_parent().get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/501492526652/scratchpad/fps/photo_focus.png")
		print("PHOTO DONE"); quit()
	return false
