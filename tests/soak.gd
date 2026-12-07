extends SceneTree
## Long fight: shoot the nearest zombie over and over, print object count and memory every few seconds.
var t := 0.0
var total := 0.0
var w: Node
var next := 0.0
func _initialize() -> void:
	Engine.set_meta("autoplay", true)
	change_scene_to_file("res://scenes/Main.tscn")
func _process(delta: float) -> bool:
	t += delta
	if w == null:
		w = current_scene
		Engine.time_scale = 3.0
		return false
	var p = w.player
	var G = root.get_node("/root/Game")
	G.hp = 100; G.inventory["ammo"] = 99
	p.global_position = Vector3(40, w.height_at(40, 10) + 0.5, 10)
	var best = null
	for e in get_nodes_in_group("enemies"):
		if not e.dead and (best == null or e.global_position.distance_to(p.global_position) < best.global_position.distance_to(p.global_position)):
			best = e
	if best:
		var head: Vector3 = best.global_position + Vector3(0, best.height * 0.5, 0)
		var d: Vector3 = head - p.cam.global_position
		p.yaw = atan2(-d.x, -d.z); p.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		if int(t * 10) % 3 == 0: Input.action_press("fire")
		else: Input.action_release("fire")
	if t >= next:
		next = t + 10.0
		print("t=%d objs=%d nodes=%d static_mb=%.1f enemies=%d" % [int(t * 3), Performance.get_monitor(Performance.OBJECT_COUNT),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			get_nodes_in_group("enemies").size()])
	if t > 100.0: quit()
	return false
