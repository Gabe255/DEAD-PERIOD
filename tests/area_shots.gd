extends SceneTree
var t := 0.0
var step := 0
var cam: Camera3D
var w
var shots := []
const OUT := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 0.2:
		var g = root.get_node("Game"); g.new_game(); g.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 5.0:
		w = current_scene
		w.player.process_mode = Node.PROCESS_MODE_DISABLED
		w.set_process(false)
		w.daynight.f = 0.3
		for n in w.get_children():
			if n is CanvasLayer: n.visible = false
		cam = Camera3D.new(); w.add_child(cam); cam.current = true; cam.fov = 70
		var O = Outskirts
		shots = [["oak", Vector3(O.OAK.x - 38, 0, O.OAK.y + 6), Vector3(O.OAK.x, 0, O.OAK.y)],
			["foods", Vector3(O.FOODS.x - 6, 0, O.FOODS.y - 34), Vector3(O.FOODS.x, 0, O.FOODS.y)],
			["farm", Vector3(O.FARM.x + 10, 0, O.FARM.y + 30), Vector3(O.FARM.x + 10, 0, O.FARM.y - 4)],
			["barn_in", Vector3(O.FARM.x + 10, 0, O.FARM.y + 6), Vector3(O.FARM.x + 10, 0, O.FARM.y - 10)],
			["lake", Vector3(O.LAKE.x - 6, 0, O.LAKE.y + 34), Vector3(O.LAKE.x, 0, O.LAKE.y)],
			["park", Vector3(O.PARK.x + 30, 0, O.PARK.y + 3), Vector3(O.PARK.x, 0, O.PARK.y)],
			["foods_in", Vector3(O.FOODS.x + 6, 0, O.FOODS.y + 4), Vector3(O.FOODS.x - 6, 0, O.FOODS.y - 2)]]
		step = 2; t = 0
	elif step == 2:
		if shots.is_empty():
			print("AREAS DONE"); quit(); return false
		var s = shots[0]
		var e: Vector3 = s[1]; var a: Vector3 = s[2]
		e.y = w.height_at(e.x, e.z) + (1.7 if s[0].ends_with("_in") else 5.0)
		a.y = w.height_at(a.x, a.z) + 1.5
		cam.global_position = e; cam.look_at(a)
		step = 3; t = 0
	elif step == 3 and t > 1.0:
		var s = shots.pop_front()
		root.get_viewport().get_texture().get_image().save_png(OUT + "area_" + s[0] + ".png")
		step = 2
	return false
