extends SceneTree
var t := 0.0
var step := 0
var w
const OUT := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
var stores := []
var i := 0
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
		for z in get_nodes_in_group("zombies"): z.queue_free()
		for x in get_nodes_in_group("houses"):
			if x.store: stores.append(x)
		print("stores ", stores.size())
		step = 2; t = 0
	elif step == 2 and t > 0.5:
		if i >= mini(stores.size(), 3):
			print("STORE DONE"); quit(); return false
		var h = stores[i]
		h.open_door()
		var cam: Camera3D = w.player.cam
		var hz = h.D * 0.5
		cam.global_position = h.to_global(Vector3(h.W * 0.25, 1.6, hz - 0.7))
		cam.look_at(h.to_global(Vector3(-h.W * 0.1, 0.8, -hz * 0.4)))
		var gn := 0
		for g in h.find_children("*", "Grab", true, false): gn += 1
		print("store ", h.store_name, " size ", h.size, " grabs ", gn)
		step = 3; t = 0
	elif step == 3 and t > 0.6:
		root.get_viewport().get_texture().get_image().save_png(OUT + "store_%d.png" % i)
		i += 1; step = 2; t = 0
	return false
