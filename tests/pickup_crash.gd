extends SceneTree
var t := 0.0
var step := 0
var w: Node
var targets := []
func _initialize() -> void:
	Engine.set_meta("autoplay", true)
	change_scene_to_file("res://scenes/Main.tscn")
func _process(delta: float) -> bool:
	t += delta
	if w == null:
		w = current_scene
		return false
	var p = w.player
	if step == 0 and t > 1.0:
		for l in get_nodes_in_group("interact"):
			if l.get("kind") in ["part", "gun:shotgun"]:
				targets.append(l)
		step = 1; t = 0
	elif step >= 1 and step % 2 == 1:
		if targets.is_empty():
			print("ALIVE"); quit(); return false
		var l = targets.pop_front()
		print("near ", l.kind)
		p.global_position = l.global_position + Vector3(0, 0.5, 1.2)
		p.yaw = 0.0; p.pitch = -0.3
		step += 1; t = 0
	elif step % 2 == 0 and t > 0.3:
		if t < 0.6:
			print(" focus: ", p.focus)
			Input.action_press("interact")
		elif t > 1.0:
			Input.action_release("interact")
			print(" after: parts ", root.get_node("/root/Game").count("part"), " gun ", p.gun)
			step += 1; t = 0
	return false
