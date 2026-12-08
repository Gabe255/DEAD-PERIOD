extends SceneTree
var t := 0.0
var step := 0
var w; var z; var h; var p
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 0.2:
		var g = root.get_node("Game"); g.new_game(); g.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 5.0:
		w = current_scene; p = w.player
		for e in get_nodes_in_group("enemies"): e.queue_free()
		for x in get_nodes_in_group("houses"):
			if not x.store and not x.home: h = x; break
		# player just inside the back wall, zombie just outside it
		p.global_position = h.to_global(Vector3(0, 0.4, -h.D * 0.5 + 0.55))
		root.get_node("Game").hp = 100.0
		z = load("res://scripts/enemies/Zombie3D.gd").new().setup("walker")
		w.add_child(z)
		z.global_position = h.to_global(Vector3(0, 0.3, -h.D * 0.5 - 0.6))
		z.set_ai("chase")
		step = 2; t = 0
	elif step == 2 and t > 8.0:
		print("WALL hp after 8s behind wall: ", root.get_node("Game").hp, "  zombie dist ", z.global_position.distance_to(p.global_position))
		# now the open: put the zombie next to the player outside
		p.global_position = h.to_global(Vector3(0, 0.5, h.D * 0.5 + 4.0))
		z.global_position = p.global_position + Vector3(1.2, 0, 0)
		root.get_node("Game").hp = 100.0
		step = 3; t = 0
	elif step == 3 and t > 6.0:
		print("OPEN hp after 6s in the open: ", root.get_node("Game").hp)
		print("WALLHIT DONE"); quit()
	return false
