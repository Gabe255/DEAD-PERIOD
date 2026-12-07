extends SceneTree
func _process(_d):
	var G = root.get_node("/root/Game")
	print("save: ", ResourceSaver.save(G.make_theme(), "res://assets/ui/theme.tres"))
	quit()
	return false
