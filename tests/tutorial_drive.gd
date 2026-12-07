extends SceneTree
var t := 0.0
var w: Node
var tut
var shots := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
var acted := -1
func _initialize() -> void:
	change_scene_to_file("res://scenes/Main.tscn")
func shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(shots + n + ".png")
	print("shot ", n)
func _process(delta: float) -> bool:
	t += delta
	if w == null:
		w = current_scene
		root.get_node("/root/Game").settings["tutorial"] = 1.0
		return false
	var p = w.player
	if tut == null:
		for c in w.get_children():
			if c.get_script() and c.get_script().resource_path.ends_with("Tutorial.gd"): tut = c
		if tut == null: print("no tutorial node"); quit()
		return false
	if not is_instance_valid(tut):
		print("TUTORIAL FINISHED"); quit(); return false
	if t > 40.0:
		print("stuck at step ", tut.step); quit(); return false
	if tut.step != acted and tut._shown == tut.step and tut._t > 0.7 and tut._done_t <= 0.0:
		acted = tut.step
		print("step ", tut.step, ": ", tut._text.text)
		match tut.step:
			0: p.global_position += Vector3(4, 0.3, 0)
			1: p.yaw += 1.6
			2:
				shot("t1_cans")
				for c in tut.cans:
					var d: Vector3 = (c.global_position + Vector3(0, 0.1, 0)) - p.cam.global_position
					p.yaw = atan2(-d.x, -d.z); p.pitch = atan2(d.y, Vector2(d.x, d.z).length())
					p.rotation.y = p.yaw; p.head.rotation.x = p.pitch
					p._fire()
				print("  cans down: ", tut.cans.filter(func(c): return c.dead).size(), " / 3")
			3: p._start_reload()
			4:
				p._shove()
				print("  melee_cd ", p._melee_cd, " done? ", tut._done(4), " _t ", tut._t)
			5:
				Input.action_press("move_forward"); Input.action_press("sprint")
			6:
				Input.action_release("move_forward"); Input.action_release("sprint")
				tut.box.interact(p)
			7: p._eat()
			8: shot("t2_last"); w.quest = 1
	return false
