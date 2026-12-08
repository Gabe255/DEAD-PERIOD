extends SceneTree
## Which kinds of things make up the draw calls: visible meshes in view, grouped by what owns them.
var t := 0.0
var step := 0
var w
var spots := [Vector3(-42, 0, 92), Vector3(0, 0, 92), Vector3(0, 0, 8)]
var si := 0
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 0.2:
		var g = root.get_node("Game"); g.new_game(); g.settings["tutorial"] = 0.0
		if OS.get_environment("LOW") != "": g.low_spec = true
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 4.0:
		w = current_scene; step = 2; t = 0
	elif step == 2:
		var p: Vector3 = spots[si]
		w.player.global_position = Vector3(p.x, w.height_at(p.x, p.z) + 0.3, p.z)
		step = 3; t = 0
	elif step == 3 and t > 2.0:
		var cam: Camera3D = root.get_viewport().get_camera_3d()
		var counts := {}
		var total := 0
		for n in w.find_children("*", "GeometryInstance3D", true, false):
			var gi := n as GeometryInstance3D
			if not gi.is_visible_in_tree(): continue
			if not (gi is MeshInstance3D or gi is MultiMeshInstance3D or gi is SpriteBase3D or gi is Label3D): continue
			var ab: AABB = gi.global_transform * gi.get_aabb()
			var dist := cam.global_position.distance_to(ab.get_center())
			if gi.visibility_range_end > 0.0 and dist > gi.visibility_range_end + ab.size.length() * 0.5: continue
			var inview := false
			for i in 8:
				if cam.is_position_in_frustum(ab.get_endpoint(i)): inview = true; break
			if not inview and not ab.has_point(cam.global_position): continue
			var owner_k := "?"
			var a: Node = gi
			while a and a != w:
				if a.get_script() and a.get_script().resource_path != "":
					owner_k = a.get_script().resource_path.get_file(); break
				a = a.get_parent()
			if owner_k == "?": owner_k = "world:" + gi.get_parent().name.left(14) if gi.get_parent() != w else "world-direct:" + gi.get_class()
			var key := owner_k + " " + gi.get_class()
			counts[key] = counts.get(key, 0) + 1
			total += 1
		var arr := []
		for k in counts: arr.append([counts[k], k])
		arr.sort(); arr.reverse()
		print("SPOT ", spots[si], " visible ", total)
		for x in arr.slice(0, 18): print("   ", x)
		si += 1
		step = 2 if si < spots.size() else 4
	elif step == 4:
		quit()
	return false
