extends SceneTree
var t := 0.0
var step := 0
var w
const OUT := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
var views := []
func _process(d: float) -> bool:
	t += d
	var G = root.get_node("Game")
	if step == 0 and t > 0.2:
		G.new_game(); G.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 6.0:
		w = current_scene
		for i in 10:
			if G.busy: w.get_tree().get_first_node_in_group("hud")._next_line()
		for e in w.get_tree().get_nodes_in_group("enemies"): e.queue_free()
		w.daynight.f = 0.32
		views = [[Vector3(10, 0, 92), -PI * 0.5, -0.12], [Vector3(-40, 0, w._road_z(-40)), -PI * 0.5, -0.1], [Vector3(60, 0, w._road_z(60) + 3), PI * 0.5 + 0.5, -0.05], [Vector3(66, 0, 46), -PI * 0.5, -0.15]]
		step = 2; t = 0
	elif step >= 2 and step < 2 + views.size() * 2:
		var i := (step - 2) / 2
		if (step - 2) % 2 == 0:
			var v = views[i]
			var p: Vector3 = v[0]; p.y = w.height_at(p.x, p.z) + 0.3
			w.player.global_position = p; w.player.yaw = v[1]; w.player.pitch = v[2]
			step += 1; t = 0
		elif t > 1.2:
			root.get_viewport().get_texture().get_image().save_png(OUT + "clutter_%d.png" % i)
			step += 1; t = 0
	elif step == 2 + views.size() * 2:
		print("FPS=", Engine.get_frames_per_second(), " CLUTTER DONE"); quit()
	return false
