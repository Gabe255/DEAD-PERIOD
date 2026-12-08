extends SceneTree
var t := 0.0
var step := 0
var w
var hud
var G
var mi := 0
var shot_done := false
const OUT := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 0.2:
		G = root.get_node("Game"); G.new_game(); G.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 6.0:
		w = current_scene; hud = w.get_tree().get_first_node_in_group("hud")
		print("fragments ", w.get_tree().get_nodes_in_group("fragments").size())
		step = 2; t = 0
	elif step == 2:
		if mi >= Memories.LIST.size():
			print("done ", w.memories.done.size(), " fruit ", G.count("fruit"))
			print("MEM DONE"); quit(); return false
		var id: String = Memories.LIST[mi]["id"]
		for f in w.get_tree().get_nodes_in_group("fragments"):
			if f.mid == id: f.interact(w.player)
		step = 3; t = 0; shot_done = false
	elif step == 3:
		# advance dialogue; walk goals; press usables
		if G.busy and t > 0.3:
			hud._next_line(); t = 0.0
		var mem = w.memories
		if mem.active != "" and not G.busy and t > 0.8:
			if not shot_done:
				root.get_viewport().get_texture().get_image().save_png(OUT + "mem_%d.png" % mi); shot_done = true
			if mem._goal != Vector3.INF:
				var u = null
				for c in mem._set.get_children():
					if c is Usable and c.enabled: u = c
				if u: u.interact(w.player)
				else: w.player.global_position = mem._goal + Vector3(0, 0.3, 0)
			t = 0.0
		if mem.active == "" and mem.done.has(Memories.LIST[mi]["id"]) and not G.busy:
			print("remembered ", Memories.LIST[mi]["id"], " objective after: ", w.objective().left(30))
			mi += 1; step = 2; t = 0
		if t > 30: print("STUCK ", mi); quit()
	return false
