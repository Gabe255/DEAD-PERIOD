extends SceneTree
const OUT := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
func shot(n):
	await process_frame
	get_root().get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
func _init():
	await process_frame
	change_scene_to_file("res://scenes/Intro.tscn")
	for i in 20: await process_frame
	await shot("i0_warning")
	var intro = current_scene
	intro._start(1)
	Engine.time_scale = 4.0
	var marks = [[3.0, "i1_show"], [12.0, "i2_news"], [17.0, "i3_remote"], [29.0, "i4_nosignal"], [34.0, "i5_mom"], [50.5, "i6_title"]]
	for m in marks:
		while is_instance_valid(intro) and intro._t < m[0]:
			await process_frame
		Engine.time_scale = 1.0
		await shot(m[1])
		Engine.time_scale = 4.0
	for i in 600:
		await process_frame
		if current_scene and current_scene.name != "Intro": break
	Engine.time_scale = 1.0
	print("SCENE NOW: ", current_scene.name if current_scene else "none")
	for i in 60: await process_frame
	await shot("i7_main")
	quit()
