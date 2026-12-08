extends SceneTree
var t := 0.0
var step := 0
var w
var G
var z
const OUT := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
func shot(n): root.get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 0.2:
		G = root.get_node("Game"); G.new_game(); G.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 6.0:
		w = current_scene
		for e in w.get_tree().get_nodes_in_group("enemies"): e.queue_free()
		G.add_xp(260)
		print("lvl ", G.lvl, " sp ", G.sp)
		G.learn("soft_steps"); G.learn("shadow"); G.learn("field_medic")
		print("skills ", G.skills.keys(), " sp ", G.sp)
		G.inventory["suppressor"] = 1
		var p: Vector3 = w.player.global_position
		z = w._spawn_at("walker", Vector2(p.x - 12, p.z))
		step = 2; t = 0
	elif step == 2 and t > 1.0:
		print("supp ", G.supp)
		var bp = w.get_tree().get_first_node_in_group("backpack")
		bp.open(); bp._show_skills(true)
		step = 3; t = 0
	elif step == 3 and t > 1.0:
		shot("skills_ui")
		var bp = w.get_tree().get_first_node_in_group("backpack"); bp.close()
		w.player._fire()
		step = 4; t = 0
	elif step == 4 and t > 0.3:
		shot("supp_fire")
		step = 5; t = 0
	elif step == 5 and t > 2.0:
		print("zombie 12m away ai after suppressed shot: ", z.ai, "  supp left ", G.supp)
		print("SKILL DONE"); quit()
	return false
