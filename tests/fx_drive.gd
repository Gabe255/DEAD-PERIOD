extends SceneTree
var t := 0.0
var step := 0
var w
var z
var shots := 0
const OUT := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
func _process(d: float) -> bool:
	t += d
	var G = root.get_node("Game")
	if step == 0 and t > 0.2:
		G.new_game(); G.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 6.0:
		w = current_scene
		for e in w.get_tree().get_nodes_in_group("enemies"): e.queue_free()
		w.daynight.f = 0.3
		var p := Vector3(-20, 0, 90); p.y = w.height_at(p.x, p.z) + 0.3
		w.player.global_position = p; w.player.yaw = PI * 0.5; w.player.pitch = -0.02
		z = w._spawn_at("walker", Vector2(-27, 90))
		z.set_physics_process(false)
		step = 2; t = 0
	elif step == 2 and t > 1.0:
		for i in 10:
			if G.busy: w.get_tree().get_first_node_in_group("hud")._next_line()
		w.player.mag["pistol"] = 12
		# aim at the body, shoot, and grab the frame right after
		var aim: Vector3 = z.global_position + Vector3(0, 1.0, 0) - w.player.cam.global_position
		w.player.pitch = atan2(aim.y, Vector2(aim.x, aim.z).length())
		w.player._fire()
		shots += 1
		step = 3; t = 0
	elif step == 3 and t > 0.05:
		root.get_viewport().get_texture().get_image().save_png(OUT + "fx_0.png")
		print("jolt=", z._jolt, " light=", w.player._mlight.light_energy if w.player._mlight else -1.0)
		# shoot the wall of the bakery
		w.player.yaw = 0.0; w.player.pitch = 0.0
		w.player._fire()
		step = 4; t = 0
	elif step == 4 and t > 0.3:
		root.get_viewport().get_texture().get_image().save_png(OUT + "fx_1.png")
		print("holes=", Fx._holes.size(), " splats=", Fx._splats.size())
		# headshot kill -> slow motion
		w.player.yaw = PI * 0.5
		z.hp = 1.0
		z.set_physics_process(true)
		var aim2: Vector3 = z.global_position + Vector3(0, z.height - 0.15, 0) - w.player.cam.global_position
		w.player.pitch = atan2(aim2.y, Vector2(aim2.x, aim2.z).length())
		w.player._fire()
		print("dead=", z.dead, " time_scale=", Engine.time_scale)
		step = 5; t = 0
	elif step == 5 and t > 0.5:
		print("time_scale after=", Engine.time_scale)
		w.player.take_hit(30.0, Vector3.ZERO)
		step = 6; t = 0
	elif step == 6 and t > 0.15:
		root.get_viewport().get_texture().get_image().save_png(OUT + "fx_2.png")
		G.hp = 15.0
		step = 7; t = 0
	elif step == 7 and t > 1.5:
		root.get_viewport().get_texture().get_image().save_png(OUT + "fx_3.png")
		print("FX DONE"); quit()
	return false
