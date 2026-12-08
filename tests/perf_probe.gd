extends SceneTree
## Measures the open world: draw calls, objects, nodes, script and physics time, from a few spots.
var t := 0.0
var step := 0
var w: Node
var spots := [Vector3(-42, 0, 92), Vector3(0, 0, 92), Vector3(66, 0, 46), Vector3(0, 0, 8)]
var si := 0
var acc := {}
var n := 0
func _process(delta: float) -> bool:
	t += delta
	match step:
		0:
			if t > 0.2:
				var g = root.get_node("Game"); g.new_game(); g.settings["tutorial"] = 0.0
				if OS.get_environment("LOW") != "": g.low_spec = true
				if OS.get_environment("GFX") != "": g.settings["gfx"] = float(OS.get_environment("GFX"))
				change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
		1:
			if t > 4.0:
				w = current_scene
				var counts := {}
				for c in _all(w):
					var k: String = c.get_class()
					if c.get_script(): k = c.get_script().resource_path.get_file()
					counts[k] = counts.get(k, 0) + 1
				var arr := []
				for k: String in counts: arr.append([counts[k], k])
				arr.sort(); arr.reverse()
				print("NODES total ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
				print("top: ", arr.slice(0, 25))
				step = 2; t = 0
		2:
			var p: Vector3 = spots[si]
			w.player.global_position = Vector3(p.x, w.height_at(p.x, p.z) + 0.3, p.z)
			var off := OS.get_environment("OFF")
			if off != "":
				for g2 in off.split(","):
					for e in get_nodes_in_group(g2): e.process_mode = Node.PROCESS_MODE_DISABLED
			acc = {"draw": 0.0, "obj": 0.0, "proc": 0.0, "phys": 0.0, "prims": 0.0}; n = 0
			step = 3; t = 0
		3:
			if t > 1.0:
				acc["draw"] += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
				acc["obj"] += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
				acc["prims"] += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
				acc["proc"] += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
				acc["phys"] += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
				n += 1
			if t > 4.0:
				var o := {}
				for k in acc: o[k] = snappedf(acc[k] / max(n, 1), 0.1)
				print("SPOT ", spots[si], " ", o, " enemies ", get_nodes_in_group("enemies").size())
				si += 1
				step = 2 if si < spots.size() else 4
		4:
			quit()
	return false
func _all(n: Node) -> Array:
	var a := [n]
	for c in n.get_children(): a.append_array(_all(c))
	return a
