extends SceneTree
## Batch 7 check: crew jobs (guard / scavenge), camp supply crate, crew crouch, compass.
var t := 0.0
var step := 0
var shots := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
var ZOM = load("res://scripts/enemies/Zombie3D.gd")
var started := false
var jordan
var anna
var z
func shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(shots + n + ".png")
	print("shot ", n)
func _process(delta: float) -> bool:
	t += delta
	if not started:
		started = true
		var G0 = root.get_node("/root/Game")
		G0.new_game(); G0.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn")
		return false
	var cs = current_scene
	if cs == null or cs.name != "Main": return false
	var G = root.get_node("/root/Game")
	var p = cs.player
	match step:
		0:
			if t > 3.0:
				for e in get_nodes_in_group("enemies"): e.queue_free()
				cs.quest = 1
				for c in get_nodes_in_group("crew"):
					if c.id == "jordan": jordan = c
					if c.id == "anna": anna = c
					if c.id != "ray" and not c.recruited: c._join()
				p.global_position = Vector3(0, cs.height_at(0, 6) + 0.5, 6)
				for c in get_nodes_in_group("crew"):
					if c.id != "ray": c.global_position = p.global_position + Vector3(randf_range(-2, 2), 0.3, 2)
				step = 1; t = 0
		1:
			if t > 1.5:
				print("jordan prompt at camp: ", jordan.prompt())
				jordan._job_picked(1)
				anna._job_picked(2)
				print("anna visible while scavenging: ", anna.visible, "  job ", anna.job)
				step = 2; t = 0
		2:
			if t > 5.0:
				print("jordan at post? dist ", snappedf(Vector2(jordan.global_position.x - jordan.hold_pos.x, jordan.global_position.z - jordan.hold_pos.z).length(), 0.1))
				var a: float = jordan.POSTS["jordan"]
				var zp := Vector3(cos(a) * 21.0, 0, sin(a) * 21.0)
				z = ZOM.new(); z.variety = false; z.setup("walker"); cs.add_child(z)
				z.global_position = Vector3(zp.x, cs.height_at(zp.x, zp.z) + 0.3, zp.z)
				z.ai = "idle"
				step = 3; t = 0
		3:
			if t > 8.0:
				print("guard jordan target: ", jordan.target != null, "   zombie dead/freed: ", (not is_instance_valid(z)) or z.dead)
				anna._job_t = 0.5
				G.saved = ["rosa", "okafor", "dev"]
				cs._supply_t = 80.0
				step = 4; t = 0
		4:
			if t > 2.0:
				print("anna back: ", anna.visible, " job ", anna.job)
				print("crate prompt: ", cs._crate_use.text)
				var before: int = G.count("bandage")
				cs._crate_use.on_use.call()
				print("bandages before/after crate: ", before, " -> ", G.count("bandage"), "   crate now: ", cs._crate_use.text)
				jordan._job_picked(0)
				p.crouched = true
				step = 5; t = 0
		5:
			if t > 3.0:
				print("anna crouch scale: ", snappedf(anna.rig.scale.y, 0.01))
				p.crouched = false
				p.global_position = Vector3(30, cs.height_at(30, 40) + 0.5, 40)
				step = 6; t = 0
		6:
			if t > 2.0:
				shot("b7_compass")
				print("B7 DONE")
				quit()
	return false
