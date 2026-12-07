extends SceneTree
var t := 0.0
var step := 0
var w: Node
var z
var shots := "/tmp/claude-0/s/501492526652/scratchpad/fps/"

func _initialize() -> void:
	Engine.set_meta("autoplay", true)
	DirAccess.make_dir_recursive_absolute(shots)
	change_scene_to_file("res://scenes/Main.tscn")

func shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(shots + n + ".png")
	print("shot ", n)

func _process(delta: float) -> bool:
	t += delta
	if w == null:
		w = current_scene
		return false
	var p = w.player
	match step:
		0:
			if t > 2.0:
				shot("01_camp"); step = 1; t = 0
		1:
			for e in get_nodes_in_group("enemies"): e.queue_free()
			p.global_position = Vector3(40, w.height_at(40, 10) + 0.3, 10)   # outside the camp fence
			p.yaw = 0.0; p.pitch = 0.0
			var pos: Vector3 = p.global_position + Vector3(0, 0, -7)
			z = load("res://scripts/enemies/Zombie3D.gd").new().setup("walker")
			w.add_child(z)
			z.global_position = Vector3(pos.x, w.height_at(pos.x, pos.z) + 0.3, pos.z)
			step = 2; t = 0
		2:
			if t > 1.0:
				# aim at the head
				var head: Vector3 = z.global_position + Vector3(0, z.height - 0.2, 0)
				var d: Vector3 = head - p.cam.global_position
				p.yaw = atan2(-d.x, -d.z)
				p.pitch = atan2(d.y, Vector2(d.x, d.z).length())
				p.rotation.y = p.yaw
				p.head.rotation.x = p.pitch
				p._fire()   # aim and shoot in the same frame (the zombie is walking)
				step = 3; t = 0
		3:
			if t > 0.05:
				shot("02_fire")
				Input.action_release("fire")
				print("zombie hp ", z.hp if is_instance_valid(z) else -1, " dead ", (z.dead if is_instance_valid(z) else true), " mag ", p.mag["pistol"])
				step = 4; t = 0
		4:
			if t > 1.2:
				if is_instance_valid(z) and not z.dead:
					Input.action_press("fire")
				step = 5; t = 0
		5:
			Input.action_release("fire")
			if t > 0.6:
				print("after 2nd: dead ", (not is_instance_valid(z)) or z.dead)
				# walk to Mina's station and look at it
				var m: Vector2 = w.CREW_SPOTS["mina"]
				p.global_position = Vector3(m.x - 2, w.height_at(m.x - 2, m.y + 14) + 0.5, m.y + 14)
				p.yaw = 0.0; p.pitch = -0.05
				step = 6; t = 0
		6:
			if t > 1.5:
				shot("03_gas_station"); step = 7; t = 0
		7:
			# tank close up, telegraphing
			var pos: Vector3 = p.global_position + Vector3(0, 0, -4)
			var tk = load("res://scripts/enemies/Zombie3D.gd").new().setup("tank")
			w.add_child(tk)
			tk.global_position = Vector3(pos.x, w.height_at(pos.x, pos.z) + 0.3, pos.z)
			var r = load("res://scripts/enemies/Zombie3D.gd").new().setup("runner")
			w.add_child(r)
			r.global_position = Vector3(pos.x + 2.5, w.height_at(pos.x + 2.5, pos.z - 3) + 0.3, pos.z - 3)
			step = 8; t = 0
		8:
			if t > 1.5:
				Input.action_press("aim")
			if t > 2.0:
				shot("04_tank_aim"); Input.action_release("aim"); quit()
	return false
