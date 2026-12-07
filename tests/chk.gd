extends SceneTree
func _init():
	await process_frame
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"):
			var s = load("res://scripts/" + f)
			if s == null or not s.can_instantiate(): print("FAIL ", f)
	for f in DirAccess.get_files_at("res://scripts/enemies"):
		var s = load("res://scripts/enemies/" + f)
		if s == null or not s.can_instantiate(): print("FAIL ", f)
	print("CHECK DONE")
	quit()
