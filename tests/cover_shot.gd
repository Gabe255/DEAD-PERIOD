extends SceneTree
## Renders the title campfire scene with no UI: used for the cover art (in-engine, real game assets).
var t := 0.0
var step := 0
func _process(delta: float) -> bool:
	t += delta
	match step:
		0:
			if t > 0.2:
				change_scene_to_file("res://scenes/Intro.tscn"); step = 1; t = 0
		1:
			if t > 0.5:
				current_scene._ui.visible = false
				for c in current_scene._ui.get_children():
					if c is CanvasItem: c.visible = false
				current_scene._menu_t = 0.0
				step = 2; t = 0
		2:
			current_scene._menu_t = 13.0   # camera at its centered spot
			if t > 2.5:
				root.get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/501492526652/scratchpad/cover/ingame.png")
				print("saved")
				quit()
	return false
