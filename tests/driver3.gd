extends SceneTree
var t := 0.0
var step := 0
var w
var p
var gm
var hud
var tree
var e
var hp0 := 0.0
var shots := "/tmp/claude-0/s/501492526652/scratchpad/shots3d/"

func _initialize() -> void:
	Engine.set_meta("autoplay", true)
	change_scene_to_file("res://scenes/Main.tscn")

func shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(shots + n + ".png")
	print("shot ", n)

func put(node, x: float, z: float) -> void:
	node.global_position = Vector3(x, w.height_at(x, z) + 0.3, z)

func crew(id: String):
	for c in get_nodes_in_group("crew"):
		if c.id == id: return c

func _process(delta: float) -> bool:
	t += delta
	if w == null:
		w = current_scene
		return false
	p = w.player
	gm = root.get_node("Game")
	hud = get_first_node_in_group("hud")
	match step:
		0:
			if t > 1.0:
				for x in get_nodes_in_group("enemies"): x.queue_free()
				w._spawn_t = 99999.0
				put(p, -2.0, 2.5)
				step = 1; t = 0
		1:
			if t > 0.5:
				print("focus: ", p.focus.prompt() if p.focus else "none")
				Input.action_press("interact")
				step = 2; t = 0
		2:
			Input.action_release("interact")
			if t > 0.3:
				print("busy ", gm.busy, " dialog visible ", hud._dlg.visible)
				shot("10_dialogue")
				hud._next_line(); hud._next_line(); hud._next_line()
				print("ray recruited ", crew("ray").recruited, " busy ", gm.busy)
				# recruit the others by teleporting next to them and talking
				for id in ["mina", "jordan", "anna"]:
					crew(id).global_position = p.global_position + Vector3(randf_range(-3, 3), 0.5, 3)
					crew(id)._join()
				step = 3; t = 0
		3:
			# walk forward: crew should follow
			p.cam.yaw = 0.0
			Input.action_press("move_forward")
			if t > 4.0:
				Input.action_release("move_forward")
				var ds = []
				for c in get_nodes_in_group("crew"): ds.append(snapped(c.global_position.distance_to(p.global_position), 0.1))
				print("player moved to ", p.global_position, " crew distances ", ds)
				step = 4; t = 0
		4:
			if t > 1.5:
				p.cam.yaw = PI; p.cam.pitch = -0.3
				step = 5; t = 0
		5:
			if t > 1.0:
				shot("11_crew_follow")
				# crew fight a husk + brute
				e = load("res://scripts/enemies/Husk3D.gd").new(); w.add_child(e)
				e.global_position = p.global_position + Vector3(0, 0.5, -6)
				var b = load("res://scripts/enemies/Brute3D.gd").new(); w.add_child(b)
				b.global_position = p.global_position + Vector3(4, 0.5, -9)
				b.max_hp = 400; b.hp = 400
				p.cam.yaw = 0.0
				gm.hp = 100
				step = 6; t = 0
		6:
			if t > 2.5 and t < 2.6:
				shot("12_crew_fight")
				print("fps ", Engine.get_frames_per_second())
				quit()
			if t > 7.0:
				print("husk alive ", is_instance_valid(e) and not e.dead, " | crew hp:")
				for c in get_nodes_in_group("crew"): print("  ", c.id, " ", int(c.hp), " down ", c.down, " target ", c.target)
				for x in get_nodes_in_group("enemies"): print("  enemy ", x.name, " hp ", x.hp, " targeting ", x.player.name if x.player else "-")
				for x in get_nodes_in_group("enemies"): x.queue_free()
				step = 7; t = 0
		7:
			# chop a tree
			var best = null; var bd = 999.0
			for n in w.get_children():
				if n is Harvest and n.kind == "tree":
					var d = n.global_position.distance_to(p.global_position)
					if d < bd: bd = d; best = n
			tree = best
			var dir = (p.global_position - tree.global_position); dir.y = 0; dir = dir.normalized()
			var pos = tree.global_position + dir * 1.4
			put(p, pos.x, pos.z)
			p._face(-dir)
			p.cam.yaw = p._yaw + 0.6
			gm.inventory.clear()
			step = 8; t = 0
		8:
			p._face(tree.global_position - p.global_position)
			if int(t * 6) % 2 == 0: Input.action_press("attack")
			else: Input.action_release("attack")
			if tree.down and not has_meta("shotfall"):
				set_meta("shotfall", 1)
			if t > 1.6 and t < 1.7: shot("13_tree_fall")
			if t > 4.0:
				Input.action_release("attack")
				print("tree down ", tree.down, " inventory ", gm.inventory)
				step = 9; t = 0
		9:
			gm.inventory = {"wood": 20, "scrap": 10, "fiber": 6, "stone": 8, "meat": 2, "xenite": 6}
			print("craft bat ", gm.craft("bat"), " lvl ", gm.weapon_level, " mult ", gm.damage_mult())
			print("craft bandage ", gm.craft("bandage"), " cooked ", gm.craft("cooked"), " spikes ", gm.craft("spikes"), " fire ", gm.craft("campfire"))
			gm.hunger = 20; gm.hp = 50
			p._eat(); p._bandage()
			print("after eat+bandage hp ", gm.hp, " hunger ", gm.hunger)
			put(p, 12, 12); p._yaw = 0.0
			p._place("spikes")
			e = load("res://scripts/enemies/Mite3D.gd").new(); w.add_child(e)
			e.global_position = p.global_position + Vector3(0, 0.5, -7)
			p.cam.yaw = 0.3; p.cam.pitch = -0.35
			step = 10; t = 0
		10:
			if t > 3.0 and t < 3.1:
				shot("14_spikes_bat")
			if t > 5.0:
				print("mite vs spikes: alive ", is_instance_valid(e) and not e.dead, " hp ", (e.hp if is_instance_valid(e) else 0))
				put(p, 1.5, 1.5)
				p.cam.yaw = 2.4; p.cam.pitch = -0.2
				step = 11; t = 0
		11:
			if t > 0.3:
				hud.open_craft()
				step = 12; t = 0
		12:
			if t > 0.5:
				shot("15_craft_menu")
				hud.close_craft()
				print("fps ", Engine.get_frames_per_second())
				quit()
	return false
