extends SceneTree
var t := 0.0
var step := 0
var w: Node
var spots := [Vector3(-42, 0, 92), Vector3(0, 0, 92), Vector3(66, 0, 46), Vector3(148, 0, 105), Vector3(-20, 0, 154), Vector3(-140, 0, -125), Vector3(40, 0, -160), Vector3(0, 0, 8)]
var si := 0
func mem(tag: String) -> void:
	print("MEM %-10s static %6.1f MB  video %6.1f MB  tex %6.1f MB  buf %6.1f MB  nodes %d  objs %d" % [tag,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT)])
func _process(delta: float) -> bool:
	t += delta
	match step:
		0:
			if t > 0.2:
				mem("boot")
				var g = root.get_node("Game"); g.new_game(); g.settings["tutorial"] = 0.0
				if OS.get_environment("LOW") != "": g.low_spec = true
				change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
		1:
			if t > 5.0:
				w = current_scene
				mem("loaded")
				step = 2; t = 0
		2:
			if si >= spots.size():
				mem("end")
				print("MEM DONE"); quit(); return false
			var p: Vector3 = spots[si]
			w.player.global_position = Vector3(p.x, w.height_at(p.x, p.z) + 0.3, p.z)
			step = 3; t = 0
		3:
			if t > 3.0:
				mem("spot%d" % si)
				si += 1; step = 2
	return false
