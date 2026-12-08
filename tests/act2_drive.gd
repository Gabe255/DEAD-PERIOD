extends SceneTree
## Drives Acts 2-5: radio -> dispatch note -> Jordan's house -> roadblock badge -> hospital reunion -> camp -> truck -> bridge -> ending.
var t := 0.0
var step := 0
var w
var hud
const OUT := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
func shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
func skip() -> void:   # run through any open dialogue
	if hud and hud.get("_lines") != null:
		for i in 30:
			if not Game.busy: break
			hud._next_line()
func tp(p: Vector3, look: Vector3) -> void:
	w.player.global_position = p + Vector3(0, 0.3, 0)
	var d := look - p
	w.player.yaw = atan2(-d.x, -d.z)
var Game
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 0.2:
		Game = root.get_node("Game"); Game.new_game(); Game.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 6.0:
		w = current_scene; hud = w.get_tree().get_first_node_in_group("hud")
		w.quest = 3; Game.inventory["part"] = 2
		w._finish(); print("Q after radio ", w.quest, " | ", w.objective())
		step = 2; t = 0
	elif step == 2 and t > 1.0:
		skip()
		var dp: Vector3 = Vector3(Landmarks.DISPATCH.x, 0, Landmarks.DISPATCH.y)
		w.story.mom_note_read(); skip()
		print("Q after note ", w.quest, " | ", w.objective())
		var h = w.story.jordan_house
		tp(h.global_position + Vector3(0, 0.2, 0), h.to_global(Vector3(-h.W * 0.5, 1.0, -h.D * 0.5)))
		step = 3; t = 0
	elif step == 3 and t > 1.5:
		shot("a2_kids"); skip()
		print("Q after kids ", w.quest, " | ", w.objective())
		tp(Vector3(-60, w.height_at(-60, -60), -60), Vector3(-54, 1, -48))
		step = 4; t = 0
	elif step == 4 and t > 2.0:
		shot("a2_block")
		print("badge enabled ", w.story._badge.enabled, " | ", w.objective())
		w.story._badge._take(w.player); skip()
		print("Q after badge ", w.quest, " | ", w.objective())
		for e in w.get_tree().get_nodes_in_group("enemies"):
			if e.global_position.distance_to(Vector3(-105, 0, -10)) < 40: e.queue_free()
		tp(Vector3(-82, w.height_at(-82, -10), -10), Vector3(-105, 2, -10))
		step = 5; t = 0
	elif step == 5 and t > 2.0:
		shot("a2_hosp_out")
		var u = w.story._ward_u
		tp(u.global_position + Vector3(3.5, -1.2, -2.0), u.global_position)
		step = 6; t = 0
	elif step == 6 and t > 1.5:
		shot("a2_ward_door")
		w.story._reunion(); skip()
		print("Q after reunion ", w.quest, " | ", w.objective())
		step = 7; t = 0
	elif step == 7 and t > 2.0:
		shot("a2_ward_open")
		tp(Vector3(3, w.height_at(3, 3), 3), Vector3(0, 1, 0))
		step = 8; t = 0
	elif step == 8 and t > 1.0:
		skip()
		print("Q at camp ", w.quest, " | ", w.objective())
		var tu = w.story._truck_u
		tp(tu.global_position + Vector3(-3, -1, 0), tu.global_position)
		step = 9; t = 0
	elif step == 9 and t > 1.5:
		shot("a2_truck")
		w.story._fix_truck(); print("fix w/o items quest ", w.quest)
		Game.inventory["battery"] = 1; Game.inventory["scrap"] = 6
		w.story._fix_truck(); skip()
		step = 10; t = 0
	elif step == 10 and t > 4.5:
		skip()
		print("Q at bridge ", w.quest, " | ", w.objective())
		shot("a2_bridge")
		w.story._hold_t = 3.0
		step = 11; t = 0
	elif step == 11 and t > 5.0:
		print("Q after hold ", w.quest, " enemies near ", w.get_tree().get_nodes_in_group("enemies").filter(func(e): return e.global_position.x > 70).size())
		shot("a2_gate")
		step = 12; t = 0
	elif step == 12 and t > 15.0:
		shot("a2_end")
		print("ACT2 DONE"); quit()
	return false
