extends SceneTree
## Title menu screenshot(s). OUT dir via env MENU_OUT.
func _init():
	await process_frame
	var out := OS.get_environment("MENU_OUT")
	change_scene_to_file("res://scenes/Intro.tscn")
	for i in 150: await process_frame
	get_root().get_viewport().get_texture().get_image().save_png(out + "/menu.png")
	var intro = current_scene
	intro._show_diff()
	for i in 20: await process_frame
	get_root().get_viewport().get_texture().get_image().save_png(out + "/menu_diff.png")
	quit()
