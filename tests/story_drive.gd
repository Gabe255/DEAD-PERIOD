extends SceneTree
var t := 0.0
var step := 0
var w
var shots := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
const JUMPS := [1.5, 8.0, 15.0, 23.0, 27.5, 33.0, 46.5, 58.5, 61.0, 82.0, 88.0]
var ji := 0
var jumped := false
var van_start := Vector3.ZERO
func _initialize() -> void:
	change_scene_to_file("res://scenes/Intro.tscn")
func shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(shots + n + ".png")
func _process(delta: float) -> bool:
	t += delta
	var cs = current_scene
	if cs == null: return false
	match step:
		0:
			if t > 2.0:
				shot("s_menu"); root.get_node("/root/Game").settings["tutorial"] = 0.0
				cs._start(1); step = 1; t = 0
		1:
			if ji < JUMPS.size():
				if not jumped and cs._t < JUMPS[ji] - 1.6:
					cs._t = JUMPS[ji] - 1.6   # skip ahead, then let the camera / typing settle
				jumped = true
				if cs._t >= JUMPS[ji]:
					shot("s_beat%02d" % ji); ji += 1; jumped = false
			else:
				Engine.set_meta("autoplay", true); cs._end(); step = 2; t = 0
		2:
			if cs.name == "Main" and t > 1.0:
				w = cs
				for e in get_nodes_in_group("enemies"): e.queue_free()
				var p = w.player
				var mart = null
				for h in w.get_children():
					if h.get("store") == true: mart = h
				var out: Vector3 = mart.global_basis.z.normalized()
				p.global_position = mart.door.global_position + out * 3.0 + Vector3(0, -0.4, 0)
				var d: Vector3 = -out
				p.yaw = atan2(-d.x, -d.z); p.pitch = 0.0
				mart.kick_in(p)
				van_start = p.global_position
				step = 3; t = 0
		3:
			Input.action_press("move_forward")
			if t > 2.5:
				Input.action_release("move_forward")
				var p = w.player
				print("MART walk-in moved ", snapped(p.global_position.distance_to(van_start), 0.1), " m, y rose ", snapped(p.global_position.y - van_start.y, 0.01))
				shot("s_mart_walked")
				# news van
				var vp: Vector2 = w.PART_SPOTS[0]["pos"]
				p.global_position = Vector3(vp.x + 2.0, w.height_at(vp.x, vp.y) + 0.6, vp.y + 1.5)
				p.yaw = 1.9; p.pitch = -0.1
				step = 4; t = 0
		4:
			if t > 0.8:
				shot("s_van")
				var p = w.player
				p.global_position = Vector3(p.global_position.x + 20, p.global_position.y + 1, p.global_position.z)
				Input.action_press("move_forward"); Input.action_press("sprint")
				step = 5; t = 0
		5:
			if t > 0.12 and t < 0.15: shot("s_run_start")
			if t > 1.2:
				Input.action_release("sprint")
				step = 6; t = 0
		6:
			if t > 0.1:
				shot("s_run_end"); Input.action_release("move_forward")
				var p = w.player
				p.global_position = Vector3(0, w.height_at(0, 6) + 0.6, 6)
				p.yaw = 0.0; p.pitch = -0.12
				var tc = get_first_node_in_group("touch")
				if tc: tc._activate()
				for c in get_nodes_in_group("crew"):
					c.global_position = Vector3(-1.2, w.height_at(-1.2, 2) + 0.2, 2.0)
				var b = w.get("bella")
				if b: b.global_position = Vector3(1.0, w.height_at(1, 3) + 0.2, 3.0)
				step = 7; t = 0
		7:
			if t > 1.0:
				shot("s_crew_touch")
				print("STORY DONE"); quit()
	return false
