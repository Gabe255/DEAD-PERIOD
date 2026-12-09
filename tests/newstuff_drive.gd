extends SceneTree
## Driving + the three new zombie types.
var t := 0.0
var step := 0
var w
var car: Node3D
var dr
var zs := {}
var start := Vector3.ZERO
const OUT := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
func _shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
func _process(d: float) -> bool:
	t += d
	var G = root.get_node("Game")
	if step == 0 and t > 0.2:
		G.new_game(); G.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 6.0:
		w = current_scene
		for e in w.get_tree().get_nodes_in_group("enemies"): e.queue_free()
		for i in 10:
			if G.busy: w.get_tree().get_first_node_in_group("hud")._next_line()
		w.daynight.f = 0.3
		var p := Vector3(-20, 0, 90); p.y = w.height_at(p.x, p.z) + 0.3
		w.player.global_position = p
		car = Node3D.new(); w.add_child(car)
		car.global_position = Vector3(-14, w.height_at(-14, 90), 90)
		var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(1.9, 1.3, 4.2); b.mesh = bm; b.position.y = 0.8; car.add_child(b)
		dr = Drive.attach(car, 0.8)
		step = 2; t = 0
	elif step == 2 and t > 0.5:
		dr.get_in()
		start = car.global_position
		print("in_car=", w.player.in_car != null, " cam=", dr._cam.current)
		Input.action_press("move_forward")
		step = 3; t = 0
	elif step == 3 and t > 3.0:
		_shot("drive_0")
		print("speed=", snappedf(dr.speed, 0.1), " moved=", snappedf(car.global_position.distance_to(start), 0.1), " fuel=", snappedf(dr.fuel, 0.001), " hp=", dr.hp)
		Input.action_release("move_forward")
		Input.action_press("jump")
		step = 4; t = 0
	elif step == 4 and t > 2.0:
		Input.action_release("jump")
		print("braked speed=", snappedf(dr.speed, 0.1))
		dr.get_out()
		print("out: in_car=", w.player.in_car, " visible=", w.player.visible, " layer=", w.player.collision_layer)
		for c in w.get_tree().get_nodes_in_group("crew"): c.process_mode = Node.PROCESS_MODE_DISABLED; c.visible = false
		var bl = w.get_node_or_null("Bella")
		if bl: bl.process_mode = Node.PROCESS_MODE_DISABLED
		var pp: Vector3 = w.player.global_position
		var k := 0
		for kind in ["bloater", "spitter", "lurker"]:
			var z = w._spawn_at(kind, Vector2(pp.x + 9 + k * 2, pp.z + 3 - k * 3))
			zs[kind] = z; k += 1
		step = 5; t = 0
	elif step == 5 and t > 0.3:
		for kk in zs: print(kk, " kind=", zs[kk].kind, " ai=", zs[kk].ai, " hp=", zs[kk].hp)
		G.hp = 100.0
		zs["bloater"].set_ai("chase"); zs["spitter"].set_ai("chase")
		step = 6; t = 0
	elif step == 6 and int(t * 2) != int((t - d) * 2):
		var line := ""
		for kk in zs:
			var z = zs[kk]
			line += "%s:%s(%.1fm) " % [kk, z.ai if is_instance_valid(z) else "gone", z.global_position.distance_to(w.player.global_position) if is_instance_valid(z) else -1.0]
		print(snappedf(t, 0.5), " ", line, " hp=", snappedf(G.hp, 0.1), " globs=", w.get_tree().root.find_children("*", "AcidGlob", true, false).size())
		if t > 10.0: step = 66
	elif step == 66:
		t = 6.1; step = 67
	elif step == 67 and t > 6.0:
		_shot("newz_0")
		for kk in zs:
			var z = zs[kk]
			print(kk, " ai=", z.ai if is_instance_valid(z) else "gone", " dead=", z.dead if is_instance_valid(z) else true)
		print("player hp=", snappedf(G.hp, 0.1), " clouds=", w.get_tree().root.find_children("*", "GasCloud", true, false).size())
		# lurker wakes when you get close
		var lz = zs["lurker"]
		if is_instance_valid(lz) and not lz.dead:
			w.player.global_position = lz.global_position + Vector3(2.5, 0.3, 0)
		step = 7; t = 0
	elif step == 7 and t > 2.0:
		var lz = zs["lurker"]
		print("lurker ai after approach=", lz.ai if is_instance_valid(lz) else "gone")
		_shot("newz_1")
		print("player hp=", snappedf(G.hp, 0.1), " dead=", G.hp <= 0)
		print("NEW DONE"); quit()
	return false
