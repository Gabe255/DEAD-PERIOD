extends SceneTree
var t := 0.0
var step := 0
var cam: Camera3D
var w
var h
var shots := []
const OUT := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 0.2:
		var g = root.get_node("Game"); g.new_game(); g.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 5.0:
		w = current_scene
		w.player.process_mode = Node.PROCESS_MODE_DISABLED
		w.set_process(false)
		w.daynight.f = 0.3
		for n in w.get_children():
			if n is CanvasLayer: n.visible = false
		for n in root.get_children():
			if n is CanvasLayer: n.visible = false
		# a normal house on the steepest ground
		var best := -1.0
		for x in get_nodes_in_group("houses"):
			if x.store or x.home: continue
			var hx = x.W * 0.5; var hz = x.D * 0.5
			var ys := []
			for c in [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(-hx, 0, hz), Vector3(hx, 0, hz)]:
				var p = x.to_global(c); ys.append(w.height_at(p.x, p.z))
			var sl = ys.max() - ys.min()
			if sl > best: best = sl; h = x
		print("slope ", best, " at ", h.global_position)
		for z in get_nodes_in_group("zombies"): z.queue_free()
		h.open_door()
		for s in h.get_children():
			if s is Stash:
				s.hidden = false; s.open()
		var n := 0
		for g in h.find_children("*", "Grab", true, false): n += 1
		print("grabs ", n)
		cam = Camera3D.new(); w.add_child(cam); cam.current = true; cam.fov = 70
		var hx = h.W * 0.5; var hz = h.D * 0.5
		shots = [["out", Vector3(hx + 4, 2.2, hz + 9), Vector3(0, 1.2, 0)], ["living", Vector3(2.0, 1.6, 2.6), Vector3(-2.5, 1.0, 0.5)],
			["kitchen", Vector3(1.9, 1.5, -hz + 2.4), Vector3(1.9, 0.4, -hz + 0.4)],
			["fridge", Vector3(hx - 2.4, 1.4, -1.1), Vector3(hx - 0.6, 0.8, -1.4)],
			["bed", Vector3(-1.6, 1.3, -1.3), Vector3(-1.6, 0.6, -2.6)],
			["dresser", Vector3(-1.6, 1.5, 0.3), Vector3(-3.0, 0.6, 0.0)],
			["side", Vector3(-hx - 5, 1.0, 2), Vector3(0, 0.2, 0)]]
		step = 2; t = 0
	elif step == 2:
		if shots.is_empty():
			print("HOUSES DONE"); quit(); return false
		var s = shots[0]
		cam.global_position = h.to_global(s[1]); cam.look_at(h.to_global(s[2]))
		step = 3; t = 0
	elif step == 3 and t > 1.0:
		var s = shots.pop_front()
		root.get_viewport().get_texture().get_image().save_png(OUT + "house_" + s[0] + ".png")
		step = 2
	return false
