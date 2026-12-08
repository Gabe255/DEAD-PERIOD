extends SceneTree
var t := 0.0
var step := 0
var cam: Camera3D
var w
var shots := []
var blds := []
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
			if n.get_script() and n.get_script().resource_path.ends_with("Bld.gd"): blds.append(n)
		for n in root.get_children():
			if n is CanvasLayer: n.visible = false
		print("buildings ", blds.size())
		for b in blds:
			for c in b.get_children():
				if c is Stash: c.open()
				if c is Usable and c.text.contains("generator"): c.on_use.call()
				if c is Usable and c.text.contains("doors"): c.on_use.call()
		cam = Camera3D.new(); w.add_child(cam); cam.current = true; cam.fov = 70
		var s = blds[0]; var d9 = blds[1]
		shots = [[s, "school_out", Vector3(36, 6, 14), Vector3(10, 2, 0)],
			[s, "school_hall", Vector3(18, 1.7, 0), Vector3(-10, 1.4, 0)],
			[s, "school_classA", Vector3(19, 2.2, -4), Vector3(9, 0.8, -14)],
			[s, "school_classB", Vector3(-5, 2.2, -4), Vector3(7, 0.8, -14)],
			[s, "school_cafe", Vector3(-7, 2.2, -3), Vector3(-15, 0.6, -18)],
			[s, "school_gym", Vector3(8, 3.0, 4), Vector3(-12, 1.0, 16)],
			[s, "school_office", Vector3(15, 1.8, 3), Vector3(17, 1.0, 10)],
			[s, "school_locker", Vector3(-17, 1.5, 0.6), Vector3(-16.85, 1.0, -1.7)],
			[d9, "d911_out", Vector3(30, 8, -14), Vector3(0, 2, 0)],
			[d9, "d911_floor", Vector3(6, 2.2, -7), Vector3(-5, 1.0, 3)],
			[d9, "d911_break", Vector3(8, 1.7, 7), Vector3(11.5, 1.0, 2.2)],
			[d9, "d911_gun", Vector3(-8.5, 1.6, -2), Vector3(-11.6, 0.8, -2.0)],
			[d9, "police_cells", Vector3(7.5, 1.7, 11.0), Vector3(1.5, 1.2, 16.0)],
			[d9, "police_out", Vector3(24, 4, 20), Vector3(10, 1.5, 12)]]
		step = 2; t = 0
	elif step == 2:
		if shots.is_empty():
			print("LANDMARKS DONE"); quit(); return false
		var s = shots[0]
		cam.global_position = s[0].to_global(s[2]); cam.look_at(s[0].to_global(s[3]))
		step = 3; t = 0
	elif step == 3 and t > 0.8:
		var s = shots.pop_front()
		root.get_viewport().get_texture().get_image().save_png(OUT + "lm_" + s[1] + ".png")
		step = 2
	return false
