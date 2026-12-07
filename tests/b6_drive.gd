extends SceneTree
## Batch 6 check: firecrackers, smoke blocking sight, zombies finding bodies, hiding bodies,
## ghost rating on leaving a house, house breaker, backpack + journal.
var t := 0.0
var step := 0
var shots := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
var house
var z
var z2
var ZOM = load("res://scripts/enemies/Zombie3D.gd")
var started := false
func shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(shots + n + ".png")
	print("shot ", n)
func clear_enemies(p) -> void:
	for e in get_nodes_in_group("enemies"):
		if e.global_position.distance_to(p.global_position) < 80.0: e.queue_free()
func look_at(p, at: Vector3) -> void:
	var d: Vector3 = at - p.global_position
	p.yaw = atan2(-d.x, -d.z)
	p.pitch = atan2(d.y - 1.5, Vector2(d.x, d.z).length())
func spawn_z(cs, at: Vector3):
	var nz = ZOM.new(); nz.variety = false; nz.setup("walker")
	cs.add_child(nz)
	nz.global_position = at
	nz.ai = "idle"
	return nz
func _process(delta: float) -> bool:
	t += delta
	if not started:
		started = true
		var G0 = root.get_node("/root/Game")
		G0.new_game(); G0.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn")
		return false
	var cs = current_scene
	if cs == null or cs.name != "Main": return false
	var G = root.get_node("/root/Game")
	var p = cs.player
	match step:
		0:
			if t > 3.0:
				clear_enemies(p)
				for h in get_nodes_in_group("houses"):
					if not h.home and not h.store: house = h; break
				p.global_position = house.to_global(Vector3(0, 0.5, 10.0))
				z = spawn_z(cs, p.global_position + Vector3(12, 0.3, 0))
				z.set_ai("chase")
				look_at(p, p.global_position + Vector3(-10, 3.5, -10))
				G.inventory["firecracker"] = 2
				G.inventory["smoke"] = 1
				G.throw_pick = "firecracker"
				p.holstered = true
				p.stealth.throw()
				print("firecrackers left: ", G.count("firecracker"))
				step = 1; t = 0
		1:
			if t > 4.0:
				print("firecracker: chasing zombie now ", z.ai, " heading for ", z._heard.round(), "  (lured=", z.ai == "search", ")")
				shot("b6_firecracker")
				G.throw_pick = "smoke"
				look_at(p, p.global_position + Vector3(4, 1.0, 0))
				p.stealth.throw()
				step = 2; t = 0
		2:
			if t > 2.5:
				var clouds = get_nodes_in_group("smoke")
				print("smoke clouds: ", clouds.size())
				if clouds.size() > 0:
					var c: Vector3 = clouds[0].global_position
					var a: Vector3 = c + Vector3(-6, 0.4, 0)
					var b: Vector3 = c + Vector3(6, 0.4, 0)
					print("sight through smoke clear? ", Sight.clear(p, a, b), "   around it clear? ", Sight.clear(p, a + Vector3(0, 0, 9), b + Vector3(0, 0, 9)))
				shot("b6_smoke")
				# a body on the ground, a zombie looking right at it
				clear_enemies(p)
				p.global_position = house.to_global(Vector3(0, 0.5, 30.0))
				var dead_one = spawn_z(cs, p.global_position + Vector3(6, 0.3, 0))
				dead_one.take_hit(999.0, Vector3.ZERO, p)
				z2 = spawn_z(cs, p.global_position + Vector3(14, 0.3, 0))
				z2._yaw = atan2(1.0, 0.0)   # face -x, toward the body
				z2.rotation.y = z2._yaw
				step = 3; t = 0
		3:
			if t > 3.0:
				print("corpses: ", get_nodes_in_group("corpses").size(), "  watcher ai: ", z2.ai, " alert ", snappedf(z2.alert, 0.01))
				# hide a fresh body
				clear_enemies(p)
				var d2 = spawn_z(cs, p.global_position + Vector3(1.2, 0.3, 0))
				d2.take_hit(999.0, Vector3.ZERO, p)
				z = d2
				step = 4; t = 0
		4:
			if t > 0.6:
				p.crouched = true
				print("body prompt (crouched): ", z.prompt())
				z.interact(p)
				step = 5; t = 0
		5:
			if t > 3.0:
				print("hidden stat: ", G.stats.get("hidden", 0), "  body gone: ", not is_instance_valid(z))
				p.crouched = false
				# ghost rating: walk in, loot, walk out
				clear_enemies(p)
				p.global_position = house.to_global(Vector3(0, 0.5, 0.0))
				step = 6; t = 0
		6:
			if t > 7.0:
				print("raid open: ", not G.raid.is_empty())
				G.stat("looted", 1)
				p.global_position = house.to_global(Vector3(0, 0.5, 14.0))
				step = 7; t = 0
		7:
			if t > 1.0:
				print("house grade: ", house.get_meta("grade", "none"), "   ghost houses: ", G.stats.get("ghost_houses", 0))
				# breaker
				var hp = null
				for h in get_nodes_in_group("houses"):
					if h.get("powered"): hp = h; break
				print("powered house found: ", hp != null)
				if hp: hp.cut_power(); print("powered after breaker: ", hp.powered, "  alarm armed: ", hp._alarm_armed)
				cs.daynight.dawn.emit(2)
				var bp = get_first_node_in_group("backpack")
				bp.open()
				step = 8; t = 0
		8:
			if t > 0.8:
				shot("b6_backpack")
				print("journal: ", G.journal)
				get_first_node_in_group("backpack").close()
				print("B6 DONE")
				quit()
	return false
