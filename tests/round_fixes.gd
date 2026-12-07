extends SceneTree
## Checks: recorded sounds load, the gas station mart exists and its door shoots open,
## berry bushes can be picked and berries get eaten before canned food, punch view.
var t := 0.0
var step := 0
var w: Node
var mart
var shots := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
func _initialize() -> void:
	change_scene_to_file("res://scenes/Intro.tscn")
func shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(shots + n + ".png")
	print("shot ", n)
func _process(delta: float) -> bool:
	t += delta
	var G = root.get_node("/root/Game")
	var cs = current_scene
	if cs == null:
		return false
	match step:
		0:
			if t > 0.8:
				var Sfx = load("res://scripts/Sfx.gd")
				var bad := []
				for n in Sfx.K:
					for f in Sfx.K[n]:
						if load("res://assets/sfx/k/%s.ogg" % f) == null: bad.append(f)
				for n in ["gunshot", "shotgun", "rifle_shot", "groan0", "snarl"]:
					if Sfx.stream(n) == null: bad.append(n)
				print("SOUNDS ", "OK" if bad.is_empty() else "MISSING %s" % [bad])
				G.settings["tutorial"] = 0.0
				cs._skip_story = true; Engine.set_meta("autoplay", true); cs._start(1); step = 1; t = 0
		1:
			if cs.name == "Main" and t > 1.0:
				w = cs
				for e in get_nodes_in_group("enemies"): e.queue_free()
				for h in w.get_children():
					if h.get("store") == true: mart = h
				print("MART ", mart != null)
				var p = w.player
				var door_pos: Vector3 = mart.door.global_position
				var out: Vector3 = mart.global_basis.z.normalized()
				p.global_position = door_pos + out * 5.0 + Vector3(0, -0.6, 0)
				var tp: Vector3 = door_pos - p.cam.global_position
				p.yaw = atan2(-out.x * -1.0, -out.z * -1.0)
				step = 2; t = 0
		2:
			if t > 0.6:
				var p = w.player
				var tp: Vector3 = mart.door.global_position - p.cam.global_position
				p.yaw = atan2(-tp.x, -tp.z); p.pitch = atan2(tp.y, Vector2(tp.x, tp.z).length())
				shot("r1_mart_door")
				p.gun = "shotgun"; p.owned["shotgun"] = true; p.mag["shotgun"] = 6
				p._fire()
				print("DOOR after 1 shotgun blast: broken=", mart.broken, " hp=", mart.door_hp)
				step = 3; t = 0
		3:
			if t > 0.8:
				shot("r2_mart_open")
				var p = w.player
				p.global_position = mart.to_global(Vector3(0, 0.6, 1.0))
				p.yaw = mart.global_rotation.y; p.pitch = -0.1
				step = 4; t = 0
		4:
			if t > 0.8:
				shot("r3_mart_inside")
				# berries
				var bush = null
				for n in get_nodes_in_group("interact"):
					if n is Harvest: bush = n; break
				print("BERRY BUSH ", bush != null, " prompt=", bush.prompt() if bush else "")
				var p = w.player
				p.global_position = bush.global_position + Vector3(1.5, 0.5, 0)
				var tp: Vector3 = bush.global_position - p.global_position
				p.yaw = atan2(-tp.x, -tp.z); p.pitch = -0.4
				step = 5; t = 0
		5:
			if t > 0.6:
				shot("r4_berry_bush")
				var p = w.player
				print("focus is bush: ", p.focus is Harvest)
				var cans: int = G.count("fruit")
				p.focus.interact(p)
				print("BERRIES ", G.count("berries"), " prompt after=", p.focus.prompt())
				p._eat()
				print("EAT berries->", G.count("berries"), " cans unchanged=", G.count("fruit") == cans)
				p._shove()
				step = 6; t = 0
		6:
			if t > 0.09:
				shot("r5_punch")
				print("ROUND FIXES DONE")
				quit()
	return false
