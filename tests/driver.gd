extends SceneTree

var t := 0.0
var step := 0
var w: Node
var p
var e
var hp0 := 0.0
var shots := "/tmp/claude-0/s/501492526652/scratchpad/shots3d/"
var arena
var gm: Node


func _initialize() -> void:
	Engine.set_meta("autoplay", true)
	change_scene_to_file("res://scenes/Main.tscn")


func shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(shots + n + ".png")
	print("shot ", n)


func clear_enemies() -> void:
	for x in get_nodes_in_group("enemies"):
		x.queue_free()


func put(node: Node3D, x: float, z: float) -> void:
	node.global_position = Vector3(x, w.height_at(x, z) + 0.3, z)


func _process(delta: float) -> bool:
	t += delta
	if w == null:
		w = current_scene
		return false
	p = w.player
	gm = root.get_node("Game")
	match step:
		0:
			if t > 2.0:
				shot("01_camp"); step = 1; t = 0
		1:
			# husk swing vs no block
			clear_enemies()
			w._spawn_t = 9999.0
			put(p, 10, 10); p.velocity = Vector3.ZERO
			e = load("res://scripts/enemies/Husk3D.gd").new(); w.add_child(e); put(e, 10, 8.4)
			p.cam.yaw = 0.0
			gm.hp = 100; hp0 = 100
			step = 2; t = 0
		2:
			if t > 2.5:
				print("husk hit, unblocked: hp ", gm.hp, " ai ", e.ai)
				step = 3; t = 0
		3:
			p._face(e.global_position - p.global_position)
			gm.hp = 100
			Input.action_press("block")
			if t > 0.3:
				step = 4; t = 0
		4:
			if t > 2.6:
				print("husk vs held block: hp ", gm.hp)
				Input.action_release("block")
				step = 5; t = 0
		5:
			# parry: press block just as the swing lands
			gm.hp = 100
			if e.ai == "windup" and e._state_t > 0.6:
				Input.action_press("block")
				step = 6; t = 0
		6:
			if t > 0.5:
				print("parry: hp ", gm.hp, " husk ai ", e.ai, " husk hp ", e.hp)
				Input.action_release("block")
				step = 7; t = 0
		7:
			# attack the husk with the full combo
			var h0: float = e.hp
			p.lock_target = e
			Input.action_press("attack")
			if t > 0.05:
				Input.action_release("attack")
				hp0 = h0
				step = 8; t = 0
		8:
			if int(t * 10) % 3 == 0:
				Input.action_press("attack")
			else:
				Input.action_release("attack")
			if t > 0.6 and t < 0.7:
				shot("02_combo")
			if t > 1.4:
				Input.action_release("attack")
				print("combo: husk hp ", hp0, " -> ", (e.hp if is_instance_valid(e) else -1.0), " streak ", p.hit_streak, " rally ", p.rally)
				step = 9; t = 0
		9:
			clear_enemies()
			put(p, -20, 20); p.velocity = Vector3.ZERO
			e = load("res://scripts/enemies/Brute3D.gd").new(); w.add_child(e); put(e, -20, 12)
			p.cam.yaw = 0.0
			p.lock_target = null
			gm.hp = 100
			Input.action_press("block")
			step = 10; t = 0
		10:
			p._face(e.global_position - p.global_position)
			if e.ai == "charge" and e._state_t > 0.1 and e._state_t < 0.2:
				shot("03_brute_charge")
			if t > 4.0:
				print("brute charge vs block: hp ", gm.hp, " brute ai ", e.ai)
				Input.action_release("block")
				step = 11; t = 0
		11:
			# dodge through the next charge
			gm.hp = 100
			if e.ai == "charge":
				Input.action_press("dodge")
				step = 12; t = 0
			elif t > 6.0:
				print("no second charge, ai ", e.ai); step = 13; t = 0
		12:
			Input.action_release("dodge")
			if t > 1.5:
				print("dodge vs charge: hp ", gm.hp, " brute ai ", e.ai)
				step = 13; t = 0
		13:
			if e.ai == "dazed":
				var h: float = e.hp
				e.take_hit(10.0, Vector3.ZERO, null)
				print("dazed brute took ", h - e.hp, " from 10")
				step = 14; t = 0
			elif t > 6.0:
				print("never dazed"); step = 14; t = 0
		14:
			# plunge onto a mite
			clear_enemies()
			put(p, 30, 30)
			e = load("res://scripts/enemies/Mite3D.gd").new(); w.add_child(e); put(e, 30, 30.8)
			e.set_ai("recover")
			p.velocity = Vector3(0, 9, 0)
			step = 15; t = 0
		15:
			if t > 0.35 and p.state == 0:
				p._start_plunge()
			if t > 1.5:
				print("plunge: mite dead ", (not is_instance_valid(e)) or e.dead)
				step = 16; t = 0
		16:
			# arena
			clear_enemies()
			arena = get_nodes_in_group("arenas")[0]
			put(p, arena.global_position.x, arena.global_position.z + 4)
			p.cam.yaw = 0.0
			step = 17; t = 0
		17:
			if t > 2.0:
				print("arena state ", arena.state, " wave ", arena.wave, " alive ", arena.alive.size())
				p.cam.pitch = -0.45
				shot("04_arena")
				step = 18; t = 0
		18:
			for x in arena.alive:
				if is_instance_valid(x) and not x.dead:
					x.take_hit(999.0, Vector3.ZERO, null)
			if arena.state == "cleared":
				print("arena cleared after ", t)
				step = 19; t = 0
			elif t > 20:
				print("arena stuck ", arena.state, arena.wave); step = 19; t = 0
		19:
			if t > 2.5:
				print("items ", gm.inventory)
				shot("05_cleared")
				# scenic shots
				put(p, 40, -70); p.cam.yaw = 2.6; p.cam.pitch = -0.2
				step = 20; t = 0
		20:
			if t > 1.5:
				shot("06_highway")
				put(p, -3, 3); p.cam.yaw = 0.9; p.cam.pitch = -0.15
				var m = load("res://scripts/enemies/Husk3D.gd").new(); w.add_child(m); put(m, -8, -6)
				var b = load("res://scripts/enemies/Brute3D.gd").new(); w.add_child(b); put(b, 2, -12)
				step = 21; t = 0
		21:
			if t > 1.2:
				shot("07_camp_fight")
				print("fps ", Engine.get_frames_per_second(), " nodes ", root.get_child_count())
				quit()
	return false
