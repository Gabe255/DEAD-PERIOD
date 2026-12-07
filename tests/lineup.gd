extends SceneTree
var t := 0.0
var w
var n := 0
var out := "/tmp/claude-0/s/501492526652/scratchpad/shots3d/"
var list := []
func _initialize() -> void:
	Engine.set_meta("autoplay", true)
	change_scene_to_file("res://scenes/Main.tscn")
func put(node, x: float, z: float) -> void:
	node.global_position = Vector3(x, w.height_at(x, z) + 0.05, z)
func _process(d: float) -> bool:
	t += d
	if w == null:
		w = current_scene
		return false
	if n == 0 and t > 0.5:
		for e in get_nodes_in_group("enemies"): e.queue_free()
		w._spawn_t = 99999.0
		var p = w.player
		var cx := 4.0
		var cz := 8.0
		put(p, cx, cz)
		var i := 0
		for c in get_nodes_in_group("crew"):
			c.set_physics_process(false)
			put(c, cx - 3.6 + i * 1.2 + (2.4 if i >= 2 else 0.0), cz)
			c.rig.rotation.y = 0.0
			c._tag.visible = false
			c.rig.pose_locomotion(0, 0, false, false); c.rig.apply(1.0, 50.0)
			i += 1
		var h = Husk3D.new(); w.add_child(h); put(h, cx + 4.2, cz - 1.5); h.set_physics_process(false); h.visual.rotation.y = -0.4
		var m = Mite3D.new(); w.add_child(m); put(m, cx + 2.6, cz + 1.0); m.set_physics_process(false); m.visual.rotation.y = -0.6
		var b = Brute3D.new(); w.add_child(b); put(b, cx - 6.5, cz - 3.5); b.set_physics_process(false); b.visual.rotation.y = 0.7
		for x in get_children_rec(w):
			if x is Bella3D: x.set_physics_process(false); put(x, cx + 1.0, cz + 1.2); x._vis.rotation.y = -0.3
		n = 1
	if n == 1 and t > 1.5:
		var p = w.player
		p.set_physics_process(false)
		p.rig.rotation.y = 0.0
		p.rig.pose_locomotion(0, 0, false, false); p.rig.apply(1.0, 50.0)
		p.cam.yaw = PI; p.cam.pitch = -0.12
		p.cam.get_child(0).spring_length = 6.5
		n = 2
	if n == 2 and t > 3.0:
		root.get_viewport().get_texture().get_image().save_png(out + "lineup.png")
		p_close()
		n = 3
	if n == 3 and t > 4.5:
		root.get_viewport().get_texture().get_image().save_png(out + "lineup_close.png")
		quit()
	return false
func p_close() -> void:
	var p = w.player
	p.cam.get_child(0).spring_length = 3.0
	p.cam.pitch = -0.05
func get_children_rec(n0) -> Array:
	var r := []
	for c in n0.get_children(): r.append(c)
	return r
