extends SceneTree
var t := 0.0
var step := 0
var w: Node
var zs := []
var shots := "/tmp/claude-0/s/501492526652/scratchpad/fps/"

func _initialize() -> void:
	Engine.set_meta("autoplay", true)
	change_scene_to_file("res://scenes/Main.tscn")

func shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(shots + n + ".png")
	print("shot ", n)

func spawn(kind, x, z):
	var e = load("res://scripts/enemies/Zombie3D.gd").new().setup(kind)
	w.add_child(e)
	e.global_position = Vector3(x, w.height_at(x, z) + 0.3, z)
	return e

func _process(delta: float) -> bool:
	t += delta
	if w == null:
		w = current_scene
		return false
	var p = w.player
	var gs = root.get_node("/root/Game")
	match step:
		0:
			if t > 1.0:
				for e in get_nodes_in_group("enemies"): e.queue_free()
				p.global_position = Vector3(60, w.height_at(60, 40) + 0.5, 40)
				p.yaw = 0.0; p.pitch = -0.02
				zs = [spawn("walker", 57.5, 31), spawn("runner", 60, 24), spawn("tank", 63, 30)]
				for e in zs: e.set_ai("chase")
				step = 1; t = 0
		1:
			gs.hp = 100
			if t > 0.9: shot("z1_coming"); step = 2; t = 0
		2:
			gs.hp = 100
			if t > 0.35: shot("z2_coming_b"); step = 3; t = 0
		3:
			gs.hp = 100
			for e in zs:
				if is_instance_valid(e) and not e.dead: e.take_hit(999, Vector3.ZERO, p)
			step = 4; t = 0
		4:
			if t > 0.9: shot("z3_dead"); step = 5; t = 0
		5:
			p.mag["pistol"] = 2
			p._start_reload()
			step = 6; t = 0
		6:
			if t > 0.5: shot("z4_reload"); step = 7; t = 0
		7:
			if t > 1.2:
				p._shove(); step = 8; t = 0
		8:
			if t > 0.12: shot("z5_shove"); step = 9; t = 0
		9:
			# safe zone: stand in camp, zombie outside should not come in
			p.global_position = Vector3(2, w.height_at(2, 4) + 0.5, 4)
			zs = [spawn("runner", 2, 30)]
			zs[0].set_ai("chase")
			step = 10; t = 0
		10:
			if t > 6.0:
				var e = zs[0]
				print("safe zone: zombie distance from camp ", Vector2(e.global_position.x, e.global_position.z).length(), " (fence at 17)")
				# talking: zombie right next to you can't hurt you
				p.global_position = Vector3(60, w.height_at(60, 40) + 0.5, 40)
				zs = [spawn("walker", 60, 38.8)]
				zs[0].set_ai("chase")
				gs.busy = true
				gs.hp = 100
				step = 11; t = 0
		11:
			if t > 3.0:
				print("hp after 3s talking next to a zombie: ", gs.hp)
				gs.busy = false
				step = 12; t = 0
		12:
			if t > 3.0:
				print("hp after 3s not talking: ", gs.hp)
				p.global_position = Vector3(0, w.height_at(0, 4) + 8, 14)
				p.yaw = 0.0; p.pitch = -0.25
				step = 13; t = 0
		13:
			if t > 1.0: shot("z6_camp"); quit()
	return false
