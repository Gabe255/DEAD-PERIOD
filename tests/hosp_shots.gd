extends SceneTree
var t := 0.0
var step := 0
var w
const OUT := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
const VIEWS := [[Vector3(-74, 0, -12), Vector3(-90, 3.5, -10)], [Vector3(-107.5, 0, -6), Vector3(-114, 1.0, -6.6)], [Vector3(-107.5, 0, -6), Vector3(-114, 1.0, -6.6)]]
var vi := 0
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 0.2:
		var g = root.get_node("Game"); g.new_game(); g.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 6.0:
		w = current_scene
		for e in w.get_tree().get_nodes_in_group("enemies"): e.queue_free()
		step = 2; t = 0
	elif step == 2:
		if t > 1.6:
			root.get_viewport().get_texture().get_image().save_png(OUT + "h_%d.png" % vi)
			vi += 1; t = 0
			if vi >= VIEWS.size():
				print("HOSP DONE"); quit(); return false
			if vi == 2: w.story._reunion()
		var v = VIEWS[vi]
		var p: Vector3 = v[0]; p.y = w.height_at(p.x, p.z) + 0.3
		w.player.global_position = p
		var dd: Vector3 = v[1] - p
		w.player.yaw = atan2(-dd.x, -dd.z)
		w.player.pitch = 0.0
		if root.get_node("Game").busy:
			var hud = w.get_tree().get_first_node_in_group("hud")
			for i in 20:
				if root.get_node("Game").busy: hud._next_line()
	return false
