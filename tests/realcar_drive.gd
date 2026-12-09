extends SceneTree
## Hotwire real wrecks (no Mina) and drive each one down the road.
var t := 0.0
var step := 0
var w
var cars := []
var ci := 0
var dr
var start := Vector3.ZERO
const OUT := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
func _process(d: float) -> bool:
	t += d
	var G = root.get_node("Game")
	if step == 0 and t > 0.2:
		G.new_game(); G.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 6.0:
		w = current_scene
		for i in 10:
			if G.busy: w.get_tree().get_first_node_in_group("hud")._next_line()
		for e in w.get_tree().get_nodes_in_group("enemies"): e.queue_free()
		for c in w.find_children("*", "Car3D", true, false):
			if c._driver == null: cars.append(c)
		print("cars=", cars.size())
		for c in w.get_tree().get_nodes_in_group("crew"):
			if c.get("id") == "mina": c.recruited = false
		step = 2; t = 0
	elif step == 2:
		if ci >= mini(cars.size(), 5):
			print("REALCAR DONE"); quit(); return false
		var c = cars[ci]
		w.player.global_position = c.to_global(Vector3(-2.2, 0.3, 0))
		c.runs = true
		c._hot_offer()
		print("prompt: ", c._hot_u.text, " enabled=", c._hot_u.enabled)
		c._hotwire()
		step = 3; t = 0
	elif step == 3 and t > 5.5:
		var c = cars[ci]
		dr = null
		for ch in c.get_children():
			if ch is Drive: dr = ch
		if dr == null:
			print("car ", ci, " NO DRIVE (hotwired=", c.hotwired, ")"); ci += 1; step = 2; return false
		for i in 10:
			if G.busy: w.get_tree().get_first_node_in_group("hud")._next_line()
		dr.get_in(); start = c.global_position
		Input.action_press("move_forward")
		step = 4; t = 0
	elif step == 4 and t > 4.0:
		Input.action_release("move_forward")
		var c = cars[ci]
		print("car ", ci, " moved=", snappedf(c.global_position.distance_to(start), 0.1), " top speed now=", snappedf(dr.speed, 0.1), " hp=", snappedf(dr.hp, 0.1))
		if ci == 0: root.get_viewport().get_texture().get_image().save_png(OUT + "realcar.png")
		Input.action_press("move_left"); Input.action_press("move_back")
		step = 5; t = 0
	elif step == 5 and t > 1.5:
		Input.action_release("move_left"); Input.action_release("move_back")
		dr.speed = 0.0
		dr.get_out()
		ci += 1; step = 2; t = 0
	return false
