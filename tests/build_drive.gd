extends SceneTree
var t := 0.0
var step := 0
var w
var G
const OUT := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
func shot(n): root.get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
func press(a):
	Input.action_press(a); await process_frame; await process_frame; Input.action_release(a)
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 0.2:
		G = root.get_node("Game"); G.new_game(); G.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 6.0:
		w = current_scene
		for e in w.get_tree().get_nodes_in_group("enemies"): e.queue_free()
		for k in ["wood", "stone", "fiber", "scrap", "battery"]: G.inventory[k] = 80
		w.player.global_position = Vector3(6, w.height_at(6, 8) + 0.4, 8)
		w.player.yaw = 0.0
		for c in w.get_tree().get_nodes_in_group("crew"):
			c.global_position = Vector3(4, w.height_at(4, 10), 10)
		for id in ["rosa", "dev"]:
			w.story.to_camp(id)
		w.build.toggle()
		step = 2; t = 0
	elif step == 2 and t > 1.0:
		shot("b_ghost_wall")
		press("fire")
		step = 3; t = 0
	elif step == 3 and t > 1.0:
		press("melee")    # presets
		step = 4; t = 0
	elif step == 4 and t > 1.0:
		w.player.yaw = PI * 0.5
		step = 5; t = 0
	elif step == 5 and t > 1.0:
		shot("b_ghost_shelter")
		print("label: ", w.build._label.text.replace("\n", " | "))
		press("fire")
		step = 6; t = 0
	elif step == 6 and t > 1.0:
		print("blueprints ", w.get_tree().get_nodes_in_group("blueprints").size(), " wood left ", G.count("wood"))
		w.build.toggle()
		shot("b_blueprints")
		step = 7; t = 0
	elif step == 7 and t > 45.0:
		print("after 45s: built ", w.get_tree().get_nodes_in_group("built").size(), " blueprints left ", w.get_tree().get_nodes_in_group("blueprints").size())
		w.player.global_position = Vector3(2, w.height_at(2, 14) + 0.4, 14)
		w.player.yaw = PI * 0.35
		step = 8; t = 0
	elif step == 8 and t > 1.5:
		shot("b_built")
		print("BUILD DONE"); quit()
	return false
