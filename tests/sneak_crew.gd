extends SceneTree
var t := 0.0
var step := 0
var w
var z
var hp0 := 0.0
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 0.2:
		var g = root.get_node("Game"); g.new_game(); g.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 6.0:
		w = current_scene
		for e in w.get_tree().get_nodes_in_group("enemies"): e.queue_free()
		var p: Vector3 = w.player.global_position
		z = w._spawn_at("walker", Vector2(p.x + 7, p.z))
		w.player.crouched = true
		step = 2; t = 0
	elif step == 2:
		w.player.crouched = true
		if t > 0.5 and hp0 == 0.0: hp0 = z.hp
		if t > 8.0:
			print("CROUCHED zombie hp ", hp0, " -> ", z.hp, " ai ", z.ai, " dead ", z.dead)
			w.player.crouched = false
			step = 3; t = 0
	elif step == 3 and t > 8.0:
		print("STANDING zombie hp -> ", z.hp if is_instance_valid(z) else -1, " dead ", z.dead if is_instance_valid(z) else true)
		print("SNEAK DONE"); quit()
	return false
