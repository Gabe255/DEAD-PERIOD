extends SceneTree
var t := 0.0
var step := 0
var cam: Camera3D
const Rig = preload("res://scripts/SpriteRig.gd")
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 0.2:
		var g = root.get_node("Game"); g.new_game(); g.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 4.0:
		var w = current_scene
		for e in w.get_tree().get_nodes_in_group("enemies"): e.queue_free()
		w.player.visible = false; w.player.process_mode = Node.PROCESS_MODE_DISABLED
		w.set_process(false)
		w.daynight.f = 0.3
		for n in w.get_children():
			if n is CanvasLayer: n.visible = false
		var base := Vector3(0, 0, 8)
		for i in 10:
			var r = Rig.new(); w.add_child(r)
			r.build({"sprite": "gen", "gen": NPCGen.look(100 + i)})
			var x := -6.0 + i * 1.35
			r.global_position = Vector3(x, w.height_at(x, base.z), base.z)
			r._play(["idle", "walk", "talk", "wave"][i % 4])
		cam = Camera3D.new(); w.add_child(cam); cam.current = true
		cam.global_position = Vector3(0, w.height_at(0, 8) + 1.3, 15.5)
		cam.look_at(Vector3(0, w.height_at(0, 8) + 0.9, 8))
		step = 2; t = 0
	elif step == 2 and t > 1.5:
		root.get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/501492526652/scratchpad/fps/gen_npcs.png")
		print("GEN SHOT")
		quit()
	return false
