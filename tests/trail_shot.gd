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
		w.player.global_position = Vector3(2, w.height_at(2, -20) + 1.0, -20)
		w.player.yaw = 0.0
		w.daynight.f = 0.3
		step = 2; t = 0
	elif step == 2 and t > 1.0:
		w.player.process_mode = Node.PROCESS_MODE_DISABLED
		var c: Camera3D = w.player.cam
		c.global_position = Vector3(-6, w.height_at(-6, -30) + 9.0, -24)
		c.look_at(Vector3(0, w.height_at(0, -34), -34))
		for n in root.get_children():
			if n is CanvasLayer: n.visible = false
		for n in w.get_children():
			if n is CanvasLayer: n.visible = false
		step = 3; t = 0
	elif step == 3 and t > 1.0:
		root.get_viewport().get_texture().get_image().save_png(OUT + "trail_0.png")
		var c: Camera3D = w.player.cam
		c.global_position = Vector3(20, w.height_at(20, -30) + 1.6, -30)
		c.look_at(Vector3(30, w.height_at(30, -45) + 0.6, -45))
		step = 4; t = 0
	elif step == 4 and t > 1.5:
		root.get_viewport().get_texture().get_image().save_png(OUT + "trail_1.png")
		print("TRAIL DONE"); quit()
	return false
