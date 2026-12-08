extends SceneTree
var t := 0.0
var step := 0
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 0.2:
		var g = root.get_node("Game"); g.new_game(); g.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 5.0:
		root.get_node("Game").card.emit({"head": "House cleared - Oak St", "title": "GHOST", "sub": "Nobody saw you.", "stars": 3,
			"accent": Color("8ae8ff"), "rows": [["Time", "1:42"], ["Items taken", "6"], ["Zombies dropped", "0"]]})
		step = 2; t = 0
	elif step == 2 and t > 1.8:
		root.get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/501492526652/scratchpad/fps/card.png")
		print("CARD DONE"); quit()
	return false
