extends SceneTree
var t := 0.0
var step := 0
var w
var p
var gm
var shots := "/tmp/claude-0/s/501492526652/scratchpad/shots3d/"
var start := Vector3.ZERO
var hp0 := 0.0
var e

func _initialize() -> void:
	Engine.set_meta("autoplay", true)
	change_scene_to_file("res://scenes/Main.tscn")

func touch(idx: int, pos: Vector2, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx; ev.position = pos; ev.pressed = down
	Input.parse_input_event(ev)

func drag(idx: int, pos: Vector2, rel: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = idx; ev.position = pos; ev.relative = rel
	Input.parse_input_event(ev)

func _process(delta: float) -> bool:
	t += delta
	if w == null:
		w = current_scene
		return false
	p = w.player
	gm = root.get_node("Game")
	match step:
		0:
			if t > 1.0:
				for x in get_nodes_in_group("enemies"): x.queue_free()
				w._spawn_t = 99999.0
				start = p.global_position
				touch(0, Vector2(200, 560), true)
				step = 1; t = 0
		1:
			drag(0, Vector2(200, 480), Vector2(0, -80))   # push stick up = forward
			if t > 2.0:
				touch(0, Vector2(200, 480), false)
				print("touch mode ", gm.input_mode, " moved ", snapped(start.distance_to(p.global_position), 0.1), " m")
				var y0: float = p.cam.yaw
				touch(1, Vector2(900, 300), true)
				drag(1, Vector2(800, 300), Vector2(-100, 0))
				touch(1, Vector2(800, 300), false)
				print("camera yaw changed by ", snapped(p.cam.yaw - y0, 0.01))
				e = load("res://scripts/enemies/Husk3D.gd").new(); w.add_child(e)
				e.global_position = p.global_position + p.facing_vec() * 1.6 + Vector3(0, 0.5, 0)
				e.set_ai("recover")
				hp0 = e.hp
				step = 2; t = 0
		2:
			if t > 0.3 and t < 0.4:
				touch(2, Vector2(1280 - 120, 720 - 130), true)   # HIT button
			if t > 0.5 and t < 0.6:
				touch(2, Vector2(1280 - 120, 720 - 130), false)
			if t > 1.2:
				print("HIT button: husk hp ", hp0, " -> ", e.hp)
				shot()
				quit()
	return false

func shot() -> void:
	root.get_viewport().get_texture().get_image().save_png(shots + "16_touch.png")
