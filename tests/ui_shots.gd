extends SceneTree
## Screenshots of the title screen, loading card and pause screen.
var t := 0.0
var step := 0
var shots := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
func shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(shots + n + ".png")
	print("shot ", n)
func _process(delta: float) -> bool:
	t += delta
	var G = root.get_node_or_null("/root/Game")
	match step:
		0:
			if t > 0.2:
				change_scene_to_file("res://scenes/Intro.tscn"); step = 1; t = 0
		1:
			if t > 2.5: shot("ui_title"); step = 2; t = 0
		2:
			G.new_game(); G.settings["tutorial"] = 0.0
			G.loading(true)
			step = 3; t = 0
		3:
			if t > 0.3:
				shot("ui_loading")
				change_scene_to_file("res://scenes/Main.tscn"); step = 4; t = 0
		4:
			if t > 4.0 and current_scene and current_scene.name == "Main":
				get_first_node_in_group("pause").open(); step = 5; t = 0
		5:
			if t > 0.5: shot("ui_pause"); quit()
	return false
