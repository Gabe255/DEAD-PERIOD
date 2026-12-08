extends SceneTree
var t := 0.0
var step := 0
var w
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 0.2:
		var g = root.get_node("Game"); g.new_game(); g.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 5.0:
		w = current_scene
		for z in w.get_tree().get_nodes_in_group("enemies"): z.queue_free()
		var p = w.player
		p.global_position = Vector3(-52, w.height_at(-52, 92) + 0.5, 92)
		p.yaw = PI * 0.5   # face -x
		step = 2; t = 0
	elif step == 2:
		Input.action_press("move_forward") if InputMap.has_action("move_forward") else Input.action_press("up")
		if t > 2.5:
			print("closed doors: player x ", w.player.global_position.x)
			for b in w.get_children():
				if b.get_script() and b.get_script().resource_path.ends_with("Bld.gd"):
					for c in b.get_children():
						if c is Usable and c.text.contains("doors"): c.on_use.call()
					break
			step = 3; t = 0
	elif step == 3 and t > 4.0:
		print("open doors: player x ", w.player.global_position.x, " y ", w.player.global_position.y)
		print("WALK DONE"); quit()
	return false
