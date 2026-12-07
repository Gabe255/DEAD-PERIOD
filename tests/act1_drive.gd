extends SceneTree
## Act 1 walk-through: prologue (home, bus, hall, lunch) -> classroom hand-off -> Main Street,
## a survivor rescue, Bella at home, arriving at Ray's camp. Screenshots to the scratchpad.
var t := 0.0
var step := 0
var shots := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
func _initialize() -> void:
	change_scene_to_file("res://scenes/Prologue.tscn")
func shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(shots + n + ".png")
	print("shot ", n)
func _process(delta: float) -> bool:
	t += delta
	var cs = current_scene
	if cs == null: return false
	match step:
		0:
			root.get_node("/root/Game").settings["tutorial"] = 0.0
			if t > 2.5:
				shot("a1_home"); cs.player.yaw = 0.3; step = 1; t = 0
		1:
			if t > 1.0:
				shot("a1_home2")
				cs._check("pack", "x"); cs._check("feed", "x")
				cs.player.global_position = cs.HOME + Vector3(1.8, 0.2, -2.0)   # by the TV
				cs.player.yaw = 0.0
				step = 2; t = 0
		2:
			if t > 3.0:
				shot("a1_tv"); cs.player.yaw = -1.2; step = 30; t = 0
		30:
			if t > 1.0:
				shot("a1_kitchen"); cs._to_bus(); step = 3; t = 0
		3:
			if t > 5.0: shot("a1_bus1"); cs._t = 14.5; step = 4; t = 0
		4:
			if t > 3.0: shot("a1_bus2"); cs._end_cut(); step = 5; t = 0
		5:
			if t > 2.5:
				shot("a1_hall"); cs.player.yaw = -PI * 0.5
				cs.player.global_position = cs.HALL + Vector3(4.5, 0.2, -0.2)
				step = 6; t = 0
		6:
			if t > 0.6:
				shot("a1_hall2"); cs.player.yaw = PI * 0.5; step = 31; t = 0
		31:
			if t > 0.6:
					shot("a1_hall3"); cs.player.yaw = -PI * 0.5; cs._talk_mina(); step = 7; t = 0
		7:
			if t > 1.5:
				shot("a1_talk")
				var hud = cs.hud
				for i in 6: hud._next_line(); hud._next_line()
				cs._talk_anna()
				for i in 6: hud._next_line(); hud._next_line()
				cs._to_lunch(); step = 8; t = 0
		8:
			if t > 4.0: shot("a1_lunch1"); cs._t = 18.5; step = 9; t = 0
		9:
			if t > 3.0: shot("a1_lunch2"); cs._end_cut(); step = 10; t = 0
		10:
			if cs.name == "Intro" and t > 1.0:
				shot("a1_class"); cs._t = 56.0; step = 20; t = 0
		20:
			if t > 3.0: shot("a1_back"); cs._t = 83.0; step = 21; t = 0
		21:
			if t > 2.0: shot("a1_back2"); Engine.set_meta("autoplay", true); cs._end(); step = 11; t = 0
		11:
			if cs.name == "Main" and t > 2.0:
				shot("a1_main"); step = 12; t = 0
		12:
			# go save Tyler on the car: clear the zombies near him first
			var w = cs
			var ty = null
			for s in get_nodes_in_group("survivors"):
				if s.id == "tyler": ty = s
			for e in get_nodes_in_group("enemies"):
				if e.global_position.distance_to(ty.global_position) < 12.0: e.take_hit(9999.0, Vector3.ZERO, null)
			w.player.global_position = ty.global_position + Vector3(-4, 0.5, 0)
			w.player.yaw = -PI * 0.5; w.player.pitch = 0.1
			step = 13; t = 0
		13:
			if t > 1.5:
				shot("a1_tyler")
				var w = cs
				for s in get_nodes_in_group("survivors"):
					if s.id == "tyler": print("tyler prompt: ", s.prompt()); s._saved()
				print("saved: ", root.get_node("/root/Game").saved)
				var h = w.home
				w.player.global_position = h.to_global(Vector3(3.0, 0.4, 3.2))
				var d: Vector3 = h.global_position - w.player.global_position
				w.player.yaw = atan2(-d.x, -d.z)
				step = 14; t = 0
		14:
			if t > 1.5:
				shot("a1_home_out"); print("quest ", cs.quest)
				cs.player.global_position = cs.bella.global_position + Vector3(1.5, 0.3, 0)
				step = 15; t = 0
		15:
			if t > 1.5:
				shot("a1_bella"); print("quest ", cs.quest)
				var hud = get_first_node_in_group("hud")
				for i in 10: hud._next_line(); hud._next_line()
				cs.player.global_position = Vector3(10, cs.height_at(10, 10) + 0.5, 10)
				cs.player.yaw = PI * 0.75
				step = 16; t = 0
		16:
			if t > 2.0:
				shot("a1_camp"); print("quest ", cs.quest, "  goal: ", cs.objective())
				quit()
	return false
