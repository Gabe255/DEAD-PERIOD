extends SceneTree
var t := 0.0
var step := 0
var w: Node
var shots := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
func _initialize() -> void:
	Engine.set_meta("autoplay", true)
	change_scene_to_file("res://scenes/Main.tscn")
func shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(shots + n + ".png")
	print("shot ", n)
func _process(delta: float) -> bool:
	t += delta
	if w == null:
		w = current_scene
		return false
	var p = w.player
	var plan := [
		[1.0, func(): shot("v1_pistol"); p.mag["pistol"] = 3; p._start_reload()],
		[0.2, func(): shot("v2_reload_drop")],
		[0.3, func(): shot("v3_reload_mag")],
		[0.8, func(): p._shove()],
		[0.05, func(): shot("v4_shove")],
		[0.8, func(): p.give_gun("shotgun")],
		[0.6, func(): shot("v5_shotgun"); p._cd = 0; Input.action_press("fire")],
		[0.05, func(): Input.action_release("fire")],
		[0.25, func(): shot("v6_pump")],
		[0.8, func(): p.give_gun("ar")],
		[0.6, func(): shot("v7_ar"); quit()],
	]
	if step < plan.size() and t > plan[step][0]:
		plan[step][1].call()
		step += 1; t = 0
	return false
