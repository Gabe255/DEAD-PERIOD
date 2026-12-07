extends SceneTree
var t := 0.0
var step := 0
func _process(delta: float) -> bool:
	t += delta
	if step == 0 and t > 0.2:
		var g = root.get_node("Game"); g.new_game(); g.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 3.0:
		var by := {}
		var stack: Array = [current_scene]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			stack.append_array(n.get_children())
			var mesh: Mesh = null
			var count := 1
			if n is MeshInstance3D: mesh = n.mesh
			elif n is MultiMeshInstance3D and n.multimesh: mesh = n.multimesh.mesh; count = n.multimesh.instance_count
			if mesh == null: continue
			var tris := 0
			for s in mesh.get_surface_count():
				var a = mesh.surface_get_arrays(s)
				var idx = a[Mesh.ARRAY_INDEX]
				tris += (idx.size() if idx != null else a[Mesh.ARRAY_VERTEX].size()) / 3
			var key: String = mesh.get_class() + " " + (n.get_parent().get_script().resource_path.get_file() if n.get_parent() and n.get_parent().get_script() else n.get_parent().get_class())
			by[key] = by.get(key, 0) + tris * count
		var arr := []
		for k: String in by: arr.append([by[k], k])
		arr.sort(); arr.reverse()
		for a in arr.slice(0, 15): print("TRI ", a)
		quit()
	return false
