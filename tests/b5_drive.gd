extends SceneTree
## Batch 5 check: throwables, flashlight, closets, guts disguise, doors (pry / close / barricade / bash),
## cat in the cabinet, family photo + camp walls, Bella quiet, play-style, blood trail, breath fog, tutorial quiet.
var t := 0.0
var step := 0
var shots := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
var house
var z
var ZOM = load("res://scripts/enemies/Zombie3D.gd")
var STASH = load("res://scripts/Stash.gd")
var HIDE = load("res://scripts/Hideout.gd")
var GRAB = load("res://scripts/Grab.gd")
var started := false
func shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(shots + n + ".png")
	print("shot ", n)
func clear_enemies(p) -> void:
	for e in get_nodes_in_group("enemies"):
		if e.global_position.distance_to(p.global_position) < 80.0: e.queue_free()
func look_at(p, at: Vector3) -> void:
	var d: Vector3 = at - p.global_position
	p.yaw = atan2(-d.x, -d.z)
	p.pitch = atan2(d.y - 1.5, Vector2(d.x, d.z).length())
func spawn_z(cs, at: Vector3):
	var nz = ZOM.new(); nz.variety = false; nz.setup("walker")
	cs.add_child(nz)
	nz.global_position = at
	nz.ai = "idle"
	return nz
func _process(delta: float) -> bool:
	t += delta
	if not started:
		started = true
		var G0 = root.get_node("/root/Game")
		G0.new_game(); G0.settings["tutorial"] = 1.0
		change_scene_to_file("res://scenes/Main.tscn")
		return false
	var cs = current_scene
	if cs == null or cs.name != "Main": return false
	var G = root.get_node("/root/Game")
	var p = cs.player
	match step:
		0:
			if t > 3.0:
				print("tutorial quiet: ", G.tutorial, "  banter queue: ", cs.banter._queue.size())
				shot("b5_tutorial")
				for n in cs.get_children():
					if n.get_script() == load("res://scripts/Tutorial.gd"): n._finish()
				clear_enemies(p)
				for h in get_nodes_in_group("houses"):
					if not h.home and not h.store: house = h; break
				# throw a bottle near an idle zombie
				p.global_position = house.to_global(Vector3(0, 0.5, 9.0))
				z = spawn_z(cs, p.global_position + Vector3(14, 0.3, 0))
				look_at(p, p.global_position + Vector3(20, 3.5, -14))
				p.crouched = true
				G.inventory["bottle"] = 2
				G.push_style(-1.0)   # sneaky: the crew leaves unaware zombies alone
				step = 1; t = 0
		1:
			if t > 0.8:
				print("tutorial after finish: ", G.tutorial)
				p.stealth.throw(); step = 2; t = 0
		2:
			if t > 0.4: shot("b5_throw"); step = 3; t = 0
		3:
			if t > 2.6:
				for c in get_nodes_in_group("crew"): print("  crew ", c.name, " target=", c.target, " pos=", c.global_position)
				print("  bella target=", cs.bella.target, " zpos=", z.global_position, " ppos=", p.global_position)
				print("zombie after bottle: ai=", z.ai, " alert=", z.alert, " heard=", z._heard, " bottles=", G.count("bottle"), " glass=", get_nodes_in_group("glass").size())
				if OS.has_environment("B5_SHORT"): quit()
				z.queue_free()
				# pry the door with a knife
				p.give_melee("knife")
				var hd = null
				for c in house.get_children():
					if c.get_script() == load("res://scripts/HouseDoor.gd"): hd = c
				house.set_meta("hd", hd)
				p.global_position = hd.global_position + Vector3(0, 0.3, 0)
				print("door prompt: '", hd.prompt(), "'")
				hd.interact(p)
				step = 4; t = 0
		4:
			if t > 2.6:
				print("door open after pry: ", house.broken, " wrecked=", house.wrecked)
				shot("b5_pried")
				p.global_position = house.to_global(Vector3(0, 0.5, 2.0))
				var hd = house.get_meta("hd")
				print("inside, door prompt: '", hd.prompt(), "'")
				hd.interact(p)
				step = 5; t = 0
		5:
			if t > 0.5:
				print("closed: ", not house.broken)
				G.inventory["scrap"] = 4
				z = spawn_z(cs, house.to_global(Vector3(0, 0.4, 6.0)))
				z.set_ai("chase")
				var hd = house.get_meta("hd")
				print("hunted prompt: '", hd.prompt(), "'")
				house.barricade()
				look_at(p, house.to_global(Vector3(0, 1.0, 3.5)))
				step = 6; t = 0
		6:
			if t > 2.0:
				shot("b5_barricade")
				print("barricaded=", house.barricaded, " door_hp=", house.door_hp, " scrap=", G.count("scrap"))
				z.queue_free()
				# closet
				var hdo = null
				for c in house.get_children():
					for cc in c.get_children():
						if cc.get_script() == HIDE: hdo = cc
				print("closet found: ", hdo != null, " prompt: '", hdo.prompt() if hdo else "", "'")
				house.set_meta("closet", hdo)
				hdo.interact(p)
				step = 7; t = 0
		7:
			if t > 0.8:
				shot("b5_closet")
				print("hidden: ", p.hidden_in != null, " noise=", p.noise)
				z = spawn_z(cs, house.to_global(Vector3(0.5, 0.4, 1.5)))
				step = 8; t = 0
		8:
			if t > 2.0:
				print("zombie next to closet: ai=", z.ai, " alert=", z.alert)
				house.get_meta("closet").interact(p)
				step = 9; t = 0
		9:
			if t > 0.5:
				print("left closet: hidden=", p.hidden_in != null, " pos=", p.global_position)
				# cat: open a cabinet with a cat
				var cab = null
				for st in house.get_children():
					if st.get_script() == STASH and st.label == "cabinet": cab = st
				house._cat_in(cab, cab.mover)
				p.global_position = house.to_global(Vector3(1.5, 0.5, -0.8))
				look_at(p, cab.global_position)
				step = 10; t = 0
		10:
			if t > 4.0:
				house.get_meta("closet")   # noop
				var cab = null
				for st in house.get_children():
					if st.get_script() == STASH and st.label == "cabinet": cab = st
				cab.open()
				step = 11; t = 0
		11:
			if t > 0.3: shot("b5_cat"); step = 12; t = 0
		12:
			if t > 1.0:
				print("cat stat: ", G.stats.get("cat", 0))
				# guts disguise: kill a zombie, use its corpse
				z.queue_free()
				p.global_position = house.to_global(Vector3(0, 0.5, 9.0))
				z = spawn_z(cs, p.global_position + Vector3(2, 0.3, 0))
				z.take_hit(500.0, Vector3.ZERO, p)
				step = 13; t = 0
		13:
			if t > 0.8:
				print("corpse prompt: '", z.prompt(), "'")
				z.interact(p)
				step = 14; t = 0
		14:
			if t > 1.6:
				print("guts: ", G.guts)
				var z2 = spawn_z(cs, p.global_position + Vector3(0, 0.3, -6))
				z2._yaw = 0.0
				look_at(p, z2.global_position)
				house.set_meta("z2", z2)
				step = 15; t = 0
		15:
			if t > 3.0:
				var z2 = house.get_meta("z2")
				print("zombie 6m away with guts on: ai=", z2.ai, " alert=", z2.alert)
				G.guts = 0.0
				z2.queue_free()
				# night + flashlight + breath fog
				cs.daynight.f = 0.85
				G.night = 1.0
				p.stealth.toggle_light()
				step = 16; t = 0
		16:
			if t > 4.0:
				shot("b5_flashlight")
				print("light on: ", p.stealth.light_on, " batt=", G.flash_batt)
				# bleeding trail
				G.bleeding = 1.0
				p.velocity = Vector3.ZERO
				step = 17; t = 0
		17:
			p.global_position += Vector3(delta * 3.0, 0, 0)
			if t > 2.0:
				var n := 0
				for c in cs.get_children():
					if c is MeshInstance3D and c.mesh is PlaneMesh: n += 1
				print("blood drops: ", n)
				shot("b5_blood")
				G.bleeding = 0.0
				p.stealth.toggle_light()
				cs.daynight.f = 0.3
				# camp walls with a photo + notes
				G.photos["Jordan"] = true
				G.notes_found = {0: true, 1: true, 2: true, 3: true, 7: true}
				p.global_position = Vector3(0, cs.height_at(0, -3.0) + 0.5, -3.0)
				look_at(p, Vector3(0, cs.height_at(0, -7) + 1.3, -7.0))
				step = 18; t = 0
		18:
			if t > 2.0:
				shot("b5_camp_walls")
				# bella quiet + style
				cs.bella.quiet = true
				print("bella stealthy: ", cs.bella.stealthy())
				G.push_style(-1.0)
				print("style: ", G.style)
				for i in 3: G.stat("thrown", 4)
				root.get_node("/root").get_tree().get_first_node_in_group("pause").open()
				step = 19; t = 0
		19:
			if t > 0.5:
				shot("b5_pause")
				print("unlocked: ", G.unlocked.keys())
				G.loading(true)
				step = 20; t = 0
		20:
			if t > 0.3:
				shot("b5_loading")
				quit()
	return false
