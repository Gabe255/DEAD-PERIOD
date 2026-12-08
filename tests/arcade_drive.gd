extends SceneTree
var t := 0.0
var step := 0
var w
var mg
const OUT := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
func _process(d: float) -> bool:
	t += d
	var G = root.get_node("Game")
	if step == 0 and t > 0.2:
		G.new_game(); G.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 6.0:
		w = current_scene
		for e in w.get_tree().get_nodes_in_group("enemies"): e.queue_free()
		w.daynight.f = 0.85
		_put(Vector3(54, 0, 96), Vector3(54, 4, 78)); step = 2; t = 0
	elif step == 2 and t > 2.0:
		root.get_viewport().get_texture().get_image().save_png(OUT + "arc_0.png")
		_put(Vector3(54, 0, 82.5), Vector3(54, 1.4, 74)); step = 3; t = 0
	elif step == 3 and t > 2.0:
		root.get_viewport().get_texture().get_image().save_png(OUT + "arc_1.png")
		print("inside=", w.arcade.inside, " music=", w.music.override)
		var us = w.get_tree().get_nodes_in_group("interact").filter(func(u): return u is Usable and "Play" in u.text)
		print("cabinets playable: ", us.size())
		us[0].on_use.call()
		step = 4; t = 0
	elif step == 4 and t > 1.5:
		mg = w.get_children().filter(func(c): return c is Arcade.ArcadeGame)[0]
		Input.action_press("fire")
		step = 5; t = 0
	elif step == 5 and t > 3.0:
		root.get_viewport().get_texture().get_image().save_png(OUT + "arc_2.png")
		print("paused=", paused, " score=", mg._score)
		Input.action_release("fire")
		mg._lives = 0; mg._over = 0.0
		step = 6; t = 0
	elif step == 6 and t > 3.0:
		print("paused after=", paused, " busy=", G.busy, " hi=", G.settings.get("hi_SPACE RAIDERS"))
		var us = w.get_tree().get_nodes_in_group("interact").filter(func(u): return u is Usable and "NEON" in u.text)
		us[0].on_use.call(); step = 7; t = 0
	elif step == 7 and t > 2.0:
		mg = w.get_children().filter(func(c): return c is Arcade.ArcadeGame)[0]
		Input.action_press("move_right"); step = 8; t = 0
	elif step == 8 and t > 0.3:
		Input.action_release("move_right"); step = 9; t = 0
	elif step == 9 and t > 3.0:
		root.get_viewport().get_texture().get_image().save_png(OUT + "arc_3.png")
		print("lane=", mg._lane, " score=", mg._score, " lives=", mg._lives)
		mg._lives = 0; mg._over = 0.0; step = 10; t = 0
	elif step == 10 and t > 3.0:
		_put(Vector3(54, 0, 96), Vector3(54, 2, 80)); step = 11; t = 0
	elif step == 11 and t > 1.5:
		print("left: inside=", w.arcade.inside, " override='", w.music.override, "' busy=", G.busy)
		print("ARCADE DONE"); quit()
	return false

func _put(p: Vector3, look: Vector3) -> void:
	p.y = w.height_at(p.x, p.z) + 0.3
	w.player.global_position = p
	var dd := look - (p + Vector3(0, 1.6, 0))
	w.player.yaw = atan2(-dd.x, -dd.z)
	w.player.pitch = atan2(dd.y, Vector2(dd.x, dd.z).length())
