extends SceneTree
## Screenshots of the opening (Prologue) using its own auto tour.
var t := 0.0
var step := 0
var n := 0
const OUT := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 0.2:
		var g = root.get_node("Game"); g.new_game()
		Engine.set_meta("dbg_auto", true)
		change_scene_to_file("res://scenes/Prologue.tscn"); step = 1; t = 0
	elif step == 1 and t > 4.0:
		root.get_viewport().get_texture().get_image().save_png(OUT + "pro_%02d.png" % n)
		n += 1; t = 0
		if n >= 17: print("PRO DONE"); quit()
	return false
