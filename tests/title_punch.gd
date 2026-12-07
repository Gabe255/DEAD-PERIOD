extends SceneTree
var t := 0.0
var step := 0
var shots := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
func _initialize() -> void:
	change_scene_to_file("res://scenes/Intro.tscn")
func shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(shots + n + ".png")
func _process(delta: float) -> bool:
	t += delta
	var cs = current_scene
	if cs == null: return false
	match step:
		0:
			if t > 1.2:
				shot("t0_title"); root.get_node("/root/Game").settings["tutorial"] = 0.0
				cs._skip_story = true; Engine.set_meta("autoplay", true); cs._start(1); step = 1; t = 0
		1:
			if cs.name == "Main" and t > 1.0:
				for e in get_nodes_in_group("enemies"): e.queue_free()
				cs.player.pitch = 0.3; cs.player._shove(); step = 2; t = 0
		2:
			if t > 0.13: shot("t1_punch"); print("TP DONE"); quit()
	return false
