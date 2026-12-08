extends SceneTree
var t := 0.0
var step := 0
var w
var vi := 0
const OUT := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
# [pos, look-at, time of day f, weather]
const VIEWS := [
	[Vector3(-12, 0, 86), Vector3(-12, 1.4, 79), 0.3, "clear"],
	[Vector3(4, 0, 86), Vector3(4, 1.6, 79), 0.3, "clear"],
	[Vector3(-28, 0, 86), Vector3(-28, 1.4, 79), 0.3, "clear"],
	[Vector3(-20, 0, 98), Vector3(-20, 1.4, 105), 0.3, "clear"],
	[Vector3(-3, 0, 97.5), Vector3(-3, 2.5, 105), 0.85, "clear"],
	[Vector3(-12, 0, 80.8), Vector3(-12, 1.0, 76), 0.3, "clear"],
	[Vector3(-3, 0, 103.6), Vector3(-1, 0.8, 106.5), 0.3, "clear"],
]
func _process(d: float) -> bool:
	t += d
	var G = root.get_node("Game")
	if step == 0 and t > 0.2:
		G.new_game(); G.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 6.0:
		w = current_scene
		for e in w.get_tree().get_nodes_in_group("enemies"): e.queue_free()
		step = 2; t = 0
		_setv()
	elif step == 2:
		for i in 10:
			if G.busy: w.get_tree().get_first_node_in_group("hud")._next_line()
		_place()
		if t > 2.5:
			root.get_viewport().get_texture().get_image().save_png(OUT + "store_%d.png" % vi)
			vi += 1; t = 0
			if vi >= VIEWS.size():
				print("STORES DONE"); quit(); return false
			_setv()
	return false

func _setv() -> void:
	var v = VIEWS[vi]
	w.daynight.f = v[2]
	w.weather.set_weather(v[3], false)
	w.weather.rain = w.weather._want_rain; w.weather.fog = w.weather._want_fog
	w.look.wet = 1.0 if v[3] == "storm" else 0.35

func _place() -> void:
	var v = VIEWS[vi]
	var p: Vector3 = v[0]; p.y = w.height_at(p.x, p.z) + 0.3
	w.player.global_position = p
	var dd: Vector3 = v[1] - (p + Vector3(0, 1.6, 0))
	w.player.yaw = atan2(-dd.x, -dd.z)
	w.player.pitch = atan2(dd.y, Vector2(dd.x, dd.z).length())
