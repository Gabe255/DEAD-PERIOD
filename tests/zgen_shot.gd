extends SceneTree
var t := 0.0
var step := 0
var cam: Camera3D
var w
var zs := []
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
		w.daynight.f = 0.32
		for n in w.get_children():
			if n is CanvasLayer: n.visible = false
		for n in root.get_children():
			if n is CanvasLayer: n.visible = false
		var Z = load("res://scripts/enemies/Zombie3D.gd")
		var at := Vector3(60, 0, w._road_z(60))
		for i in 10:
			var z = Z.new(); z.variety = false
			z.setup(["walker", "walker", "runner", "walker", "crawler"][i % 5])
			w.add_child(z)
			var x := at.x - 9 + i * 2.0
			z.global_position = Vector3(x, w.height_at(x, at.z) + 0.1, at.z)
			z.set_physics_process(false)
			zs.append(z)
		cam = Camera3D.new(); w.add_child(cam); cam.current = true; cam.fov = 60
		cam.global_position = Vector3(at.x, w.height_at(at.x, at.z + 9) + 1.6, at.z + 9)
		cam.look_at(Vector3(at.x, w.height_at(at.x, at.z) + 1.0, at.z))
		step = 2; t = 0
	elif step == 2 and t > 0.8:
		for i in zs.size():
			var z = zs[i]
			if z.rig: z.rig._play(["idle", "walk", "run", "attack", "idle"][i % 5])
		step = 3; t = 0
	elif step == 3 and t > 0.6:
		root.get_viewport().get_texture().get_image().save_png(OUT + "zgen_row.png")
		for z in zs:
			if z.rig: z.rig._play("death_hs" if randf() < 0.5 else "death")
		step = 4; t = 0
	elif step == 4 and t > 1.5:
		root.get_viewport().get_texture().get_image().save_png(OUT + "zgen_dead.png")
		print("ZGEN DONE"); quit()
	return false
