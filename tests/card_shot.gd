extends SceneTree
## The raid pop-up icons: GHOST, QUIET, SEEN, LOUD (one screenshot each, mid-pop).
var t := 0.0
var step := 0
var n := 0
const ICONS := [["ghost", "GHOST", "e8f4ff"], ["eye_closed", "QUIET", "9ee860"], ["eye", "SEEN", "ffc83a"], ["burst", "LOUD", "ff5a4a"]]
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 0.2:
		var g = root.get_node("Game"); g.new_game(); g.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 5.0:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		var ic: Array = ICONS[n]
		root.get_node("Game").card.emit({"icon": ic[0], "title": ic[1], "accent": Color(ic[2])})
		step = 2; t = 0
	elif step == 2 and t > 0.7:
		root.get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/501492526652/scratchpad/fps/card_%d.png" % n)
		n += 1
		step = 3; t = 0
	elif step == 3 and t > 2.0:
		if n >= ICONS.size(): print("CARD DONE"); quit()
		else: step = 1; t = 10.0
	return false
