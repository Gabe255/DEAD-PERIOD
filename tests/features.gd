extends SceneTree
var t := 0.0
var step := 0
var w: Node
var house
var shots := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
var G
func _initialize() -> void:
	change_scene_to_file("res://scenes/Intro.tscn")
func shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(shots + n + ".png")
	print("shot ", n)
func _process(delta: float) -> bool:
	t += delta
	G = root.get_node("/root/Game")
	var cs = current_scene
	if cs == null:
		return false
	match step:
		0:
			if t > 1.0: shot("f0_title"); cs._skip_story = true; cs._show_diff(); step = 1; t = 0
		1:
			if t > 0.4: shot("f1_difficulty"); Engine.set_meta("autoplay", true); cs._start(1); step = 2; t = 0
		2:
			if cs.name == "Main" and t > 1.0:
				w = cs
				print("in Main via skip story")
				for e in get_nodes_in_group("enemies"): e.queue_free()
				var p = w.player
				var hx: float = w.HOUSE_X[1]
				p.global_position = Vector3(hx, w.height_at(hx, w.STREET.y) + 0.5, w.STREET.y + 1.0)
				p.yaw = 0.0; p.pitch = -0.05
				step = 3; t = 0
		3:
			if t > 1.0:
				shot("f2_maple_st")
				var p = w.player
				var best = null
				for d in get_nodes_in_group("interact"):
					if d.get("house") != null and (best == null or d.global_position.distance_to(p.global_position) < best.global_position.distance_to(p.global_position)):
						best = d
				house = best.house
				p.global_position = best.global_position + Vector3(0, 0.5, 0) + (best.global_position - house.global_position).normalized() * 0.5
				p.yaw = atan2(-(house.global_position.x - p.global_position.x), -(house.global_position.z - p.global_position.z))
				step = 4; t = 0
		4:
			if t > 0.5:
				shot("f3_door")
				var p = w.player
				p._find_focus()
				print("door prompt: ", p.focus.prompt() if p.focus else "none")
				if p.focus: p.focus.interact(p)
				print("house broken: ", house.broken)
				step = 5; t = 0
		5:
			if t > 0.8:
				var p = w.player
				for e in get_nodes_in_group("enemies"): e.queue_free()
				p.global_position = house.to_global(Vector3(0, 0.4, 2.2))
				p.yaw = house.rotation.y
				p.pitch = -0.15
				step = 6; t = 0
		6:
			if t > 0.8:
				shot("f4_inside")
				var p = w.player
				p.give_melee("bat")
				step = 7; t = 0
		7:
			if t > 0.4: w.player._shove(); step = 8; t = 0
		8:
			if t > 0.1: shot("f5_bat_swing"); step = 9; t = 0
		9:
			if t > 0.6:
				var p = w.player
				p.global_position = Vector3(2, w.height_at(2, 4) + 0.5, 4)
				p.yaw = PI; p.pitch = 0.05
				w.daynight.f = 0.70
				step = 10; t = 0
		10:
			if t > 0.8:
				shot("f6_dusk")
				w.daynight.day = 2
				w.daynight.f = 0.757
				step = 11; t = 0
		11:
			if t > 6.0:
				print("horde active: ", w.horde.active, " wave ", w.horde.wave, " alive ", w.horde.alive.size())
				shot("f7_night_horde")
				G.recruited["mina"] = true
				w.player._start_reload()
				step = 12; t = 0
		12:
			if t > 0.4:
				print("banter line: ", w.banter._sub.text)
				step = 13; t = 0
		13:
			# clear waves until it ends
			G.hp = 100
			for e in w.horde.alive:
				if is_instance_valid(e) and not e.dead: e.take_hit(9999, Vector3.ZERO, w.player)
			if not w.horde.active:
				print("horde over after wave ", w.horde.wave)
				step = 14; t = 0
			elif t > 60.0:
				print("horde still going, wave ", w.horde.wave); quit()
		14:
			if t > 1.0: quit()
	return false
