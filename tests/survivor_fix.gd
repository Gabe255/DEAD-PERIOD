extends SceneTree
## Tyler on the car roof can be helped; Rosa and Mr. Okafor aren't boxed in by the store shelves.
var t := 0.0
var step := 0
var w; var p; var ty; var ro; var ok; var r0: Vector3; var o0: Vector3
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 0.2:
		var g = root.get_node("Game"); g.new_game(); g.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 5.0:
		w = current_scene; p = w.player
		for s in get_nodes_in_group("survivors"):
			if s.id == "tyler": ty = s
			if s.id == "rosa": ro = s
			if s.id == "okafor": ok = s
		print("found tyler ", ty != null, " rosa ", ro != null, " okafor ", ok != null)
		for e in get_nodes_in_group("enemies"): e.queue_free()
		var side: Vector3 = ty.global_transform.basis.z.normalized()
		p.global_position = ty.global_position + Vector3(0, 0.3, 0) + Vector3(1.7, 0, 0.6)
		step = 2; t = 0
	elif step == 2 and t > 1.0:
		var aim: Vector3 = ty.focus_point()
		var dir: Vector3 = (aim - p.cam.global_position).normalized()
		p.yaw = atan2(-dir.x, -dir.z); p.set("pitch", asin(dir.y))
		step = 3; t = 0
	elif step == 3 and t > 0.6:
		p._find_focus()
		print("TYLER clear=", ty._clear, " focus=", p.focus.get("id") if p.focus else "-", " prompt='", p.focus.prompt() if p.focus else "", "'")
		p.global_position = (ro.global_position + ok.global_position) * 0.5 + Vector3(0, 0.5, 6.0)
		step = 4; t = 0
	elif step == 4 and t > 1.0:
		r0 = ro.global_position; o0 = ok.global_position
		ro._saved(); ok._saved()
		step = 5; t = 0
	elif step == 5 and t > 3.5:
		print("ROSA moved ", r0.distance_to(ro.global_position) if is_instance_valid(ro) else -1.0, "  OKAFOR moved ", o0.distance_to(ok.global_position) if is_instance_valid(ok) else -1.0)
		print("SURV DONE"); quit()
	return false
