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
		root.get_viewport().get_texture().get_image().save_png(OUT + "map_0.png")
		w.player.global_position = Vector3(-20, w.height_at(-20, 92) + 1.0, 92)
		w.player.yaw = PI * 0.5
		Engine.set_meta("mmdbg", true)
		step = 2; t = 0
	elif step == 2 and t > 1.5:
		root.get_viewport().get_texture().get_image().save_png(OUT + "map_1.png")
		var mm = w.get_node_or_null("HUD")
		for hn in root.find_children("*", "Control", true, false):
			if hn.get_script() and str(hn.get_script().resource_path).ends_with("Minimap.gd"):
				print("BLDS ", hn._blds.size(), " ", hn._blds.slice(0, 4))
				print("ROADS ", hn._roads.size())
		print("MAP DONE"); quit()
	return false
