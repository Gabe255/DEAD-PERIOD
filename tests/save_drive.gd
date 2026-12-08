extends SceneTree
## Save at quest 8 with stuff in the bag, quit, CONTINUE, check it all came back. Also picks a memory fragment.
var t := 0.0
var step := 0
var w
var SG
const OUT := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
func _process(d: float) -> bool:
	t += d
	var G = root.get_node("Game")
	if step == 0 and t > 0.2:
		SG = load("res://scripts/SaveGame.gd")
		SG.wipe()
		G.new_game(); G.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 6.0:
		w = current_scene
		for e in w.get_tree().get_nodes_in_group("enemies"): e.queue_free()
		# pick up a memory fragment the normal way (crash report)
		var fr = w.get_tree().get_nodes_in_group("fragments")[0]
		w.player.global_position = fr.global_position - Vector3(0, 0.7, 1.2)
		fr.interact(w.player)
		step = 2; t = 0
	elif step == 2 and t > 1.0:
		for e in w.get_tree().get_nodes_in_group("enemies"): e.queue_free()
		w.quest = 8
		w.story._beat["block"] = true
		G.inventory["scrap"] = 7; G.inventory["battery"] = 1
		G.xp = 123; G.saved = ["rosa"]
		w.player.owned["shotgun"] = true
		w.daynight.day = 3
		w.player.global_position = Vector3(2, w.height_at(2, 2) + 0.3, 2)
		var ok = SG.save(w)
		print("SAVE ok=", ok, " exists=", SG.exists(), " summary=", SG.summary())
		step = 3; t = 0
	elif step == 3 and t > 0.5:
		G.new_game()
		print("LOAD ok=", SG.load_into_game())
		change_scene_to_file("res://scenes/Main.tscn"); step = 4; t = 0
	elif step == 4 and t > 6.0:
		w = current_scene
		var kids := 0
		for s in w.get_tree().get_nodes_in_group("survivors") if w.get_tree().has_group("survivors") else []:
			pass
		for c in w.get_children():
			if c.get("id") != null and c.get_script() and String(c.get_script().resource_path).ends_with("Survivor.gd") and c.id in ["ava", "ben"] and c.visible:
				kids += 1
		var crew := 0
		for c in w.get_tree().get_nodes_in_group("crew"):
			if c.recruited: crew += 1
		print("RESTORED quest=", w.quest, " day=", w.daynight.day, " scrap=", G.count("scrap"), " xp=", G.xp,
			" shotgun=", w.player.owned["shotgun"], " kids_visible=", kids, " crew=", crew, " bella_waiting=", w.bella.waiting,
			" frag_found=", w.memories.found, " picked=", w.memories.picked_keys, " pos=", w.player.global_position)
		root.get_viewport().get_texture().get_image().save_png(OUT + "save_0.png")
		# pause menu look
		var pm = w.get_tree().get_first_node_in_group("pause")
		pm.open()
		step = 5; t = 0
	elif step == 5 and t > 0.8:
		root.get_viewport().get_texture().get_image().save_png(OUT + "save_1.png")
		print("SAVE DONE"); quit()
	return false
