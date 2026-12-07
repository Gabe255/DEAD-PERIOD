extends SceneTree
## Renders the cover and the loading-screen backdrops from the real game world (no UI):
## camp at night (cover), Main Street at dusk, Maple Street at night, and the prologue house.
## Run: xvfb-run ... --resolution 1920x1080 -s tests/place_shots.gd   (OUT dir via env SHOTS_OUT)
var t := 0.0
var step := 0
var w: Node
var cam: Camera3D
var out := OS.get_environment("SHOTS_OUT")
var shots := []
var _set: Node3D
const Rig = preload("res://scripts/SpriteRig.gd")


func _rig(id: String, pos: Vector3, anim := "idle", face := 0.0) -> Node3D:
	var r = Rig.new()
	_set.add_child(r)
	r.build({"sprite": id})
	r.global_position = Vector3(pos.x, w.height_at(pos.x, pos.z), pos.z)
	r.rotation.y = face
	r._play(anim)
	return r


func _hide_ui(n: Node) -> void:
	for c in n.get_children():
		if c is CanvasLayer:
			c.visible = false
		_hide_ui(c)


func _shot(name: String, f: float, eye: Vector3, at: Vector3, people: Callable) -> void:
	shots.append([name, f, eye, at, people])


func _process(delta: float) -> bool:
	t += delta
	match step:
		0:
			if t > 0.2:
				var g = root.get_node("Game")
				g.new_game()
				g.settings["tutorial"] = 0.0
				change_scene_to_file("res://scenes/Main.tscn")
				step = 1; t = 0
		1:
			if t > 4.0:
				w = current_scene
				for e in w.get_tree().get_nodes_in_group("enemies"):
					e.queue_free()
				w.player.process_mode = Node.PROCESS_MODE_DISABLED
				w.set_process(false)   # no spawns while we pose
				cam = Camera3D.new(); cam.fov = 62
				w.add_child(cam); cam.current = true
				_set = Node3D.new(); w.add_child(_set)
				var yc: float = w.height_at(0, 0)
				var ym: float = w.height_at(-30, 92)
				var ys: float = w.height_at(66, 46)
				var crew_fire := func():
					_rig("elijah_p", Vector3(1.2, 0, 2.2), "guard_idle")
					_rig("jordan", Vector3(-2.2, 0, 1.0), "talk")
					_rig("mina", Vector3(2.6, 0, 0.0), "idle")
					_rig("anna", Vector3(-0.8, 0, -1.8), "idle")
					_rig("ray", Vector3(1.4, 0, -2.4), "idle")
					_rig("bella", Vector3(-0.4, 0, 2.0), "lie")
					for zp in [Vector3(-9, 0, -14), Vector3(-4, 0, -16), Vector3(3, 0, -15.5), Vector3(8, 0, -13), Vector3(12, 0, -10), Vector3(-12, 0, -11)]:
						_rig("z_walker", zp, "walk")
				# wide shots
				_shot("camp", 0.86, Vector3(1.5, yc + 1.5, 8.5), Vector3(-0.5, yc + 1.1, -2.0), crew_fire)
				_shot("camp_fence", 0.9, Vector3(-3, yc + 2.4, 6), Vector3(2, yc + 0.8, -14), crew_fire)
				_shot("town", 0.72, Vector3(-46, ym + 2.6, 90.5), Vector3(-14, ym + 1.0, 91), func():
					_rig("elijah_p", Vector3(-41, 0, 91.0), "guard_idle", PI)
					for i in 9:
						_rig("z_walker", Vector3(-24 + i * 3.1, 0, 88.5 + (i % 3) * 2.2), "walk"))
				_shot("town_day", 0.2, Vector3(-46, ym + 1.9, 90.5), Vector3(-14, ym + 1.2, 91), func():
					_rig("elijah_p", Vector3(-41.5, 0, 90.0), "idle")
					_rig("jordan", Vector3(-41.0, 0, 92.0), "talk"))
				_shot("street", 0.88, Vector3(36, ys + 1.7, 47), Vector3(70, ys + 1.6, 40), func():
					for zp in [Vector3(50, 0, 44), Vector3(57, 0, 37), Vector3(64, 0, 47), Vector3(72, 0, 41), Vector3(80, 0, 46)]:
						_rig("z_walker", zp, "walk"))
				_shot("horde", 0.9, Vector3(-36, ym + 1.2, 92), Vector3(-20, ym + 1.6, 91), func():
					for i in 16:
						_rig("z_walker", Vector3(-30 + (i % 4) * 1.6 + (i / 4) * 2.4, 0, 88.5 + (i % 4) * 1.4 + (i % 3) * 0.6), "walk"))
				# close-ups: one person, chest up, the world behind them
				for c in [["elijah_p", 0.25, "wave"], ["elijah_p", 0.9, "guard_idle"], ["jordan", 0.25, "talk"], ["mina", 0.7, "idle"], ["anna", 0.86, "idle"], ["ray", 0.86, "talk"], ["z_walker", 0.74, "walk"]]:
					var who: String = c[0]
					var at := Vector3(-28, 0, 91.5)
					var yy: float = w.height_at(at.x, at.z)
					var hh := 1.35 if who != "mina" else 1.2
					_shot("cu_%s_%s" % [who, c[2]], c[1], Vector3(at.x, yy + hh + 0.05, at.z + 1.7), Vector3(at.x, yy + hh - 0.05, at.z), func():
						_rig(who, at, c[2]))
				var bat := Vector3(-28, 0, 91.5)
				var by: float = w.height_at(bat.x, bat.z)
				_shot("cu_bella", 0.8, Vector3(bat.x, by + 0.55, bat.z + 1.5), Vector3(bat.x, by + 0.4, bat.z), func():
					_rig("bella", bat, "idle"))
				var only := OS.get_environment("SHOTS_ONLY")
				if only != "":
					shots = shots.filter(func(x): return x[0] in only.split(","))
				step = 2; t = 0
		2:
			if shots.is_empty():
				step = 4; t = 0
				return false
			var s = shots[0]
			for c in _set.get_children():
				c.queue_free()
			w.daynight.f = s[1]
			s[4].call()
			cam.global_position = s[2]
			cam.look_at(s[3])
			_hide_ui(root)
			step = 3; t = 0
		3:
			if t > 1.5:
				var s = shots.pop_front()
				root.get_viewport().get_texture().get_image().save_png(out + "/" + s[0] + ".png")
				print("saved ", s[0])
				step = 2
		4:
			quit()
	return false
