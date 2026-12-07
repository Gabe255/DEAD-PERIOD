extends SceneTree
var t := 0.0
var w
var n := 0
var out := "/tmp/claude-0/s/501492526652/scratchpad/shots3d/"
func _initialize() -> void:
	Engine.set_meta("autoplay", true)
	change_scene_to_file("res://scenes/Main.tscn")
func _process(d: float) -> bool:
	t += d
	if w == null:
		w = current_scene
		return false
	if n == 0 and t > 0.5:
		for e in get_nodes_in_group("enemies"): e.queue_free()
		w._spawn_t = 99999.0
		var p = w.player
		p.global_position = Vector3(0, w.height_at(0, 10) + 0.05, 10)
		p.set_physics_process(false)
		var i := 0
		for c in get_nodes_in_group("crew"):
			c.set_physics_process(false)
			c.global_position = Vector3(-1.5 + i * 1.0, w.height_at(0, 7) + 0.05, 7)
			c.rig.rotation.y = PI
			c._tag.visible = false
			c.rig.pose_locomotion(0, 0, false, false); c.rig.apply(1.0, 50.0)
			i += 1
		var cam = p.cam
		cam.set_process(false)
		cam.global_position = Vector3(0, w.height_at(0, 7) + 1.6, 7.0)
		cam.rotation = Vector3(-0.05, PI, 0)
		cam.get_child(0).spring_length = 2.3
		cam.cam.h_offset = 0
		n = 1
	if n == 1 and t > 2.0:
		root.get_viewport().get_texture().get_image().save_png(out + "faces.png")
		quit()
	return false
