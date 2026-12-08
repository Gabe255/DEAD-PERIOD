extends SceneTree
var t := 0.0
var step := 0
var w
var G
var shot := 0
const OUT := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
func _snap(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
func _skip() -> void:
	var hud = w.get_tree().get_first_node_in_group("hud")
	for i in 20:
		if G.busy: hud._next_line()
func _look(p: Vector3, at: Vector3) -> void:
	p.y = w.height_at(p.x, p.z) + 0.3
	w.player.global_position = p
	var dd: Vector3 = at - (p + Vector3(0, 1.6, 0))
	w.player.yaw = atan2(-dd.x, -dd.z)
	w.player.pitch = atan2(dd.y, Vector2(dd.x, dd.z).length())
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 0.2:
		G = root.get_node("Game")
		G.new_game(); G.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 6.0:
		w = current_scene
		for e in w.get_tree().get_nodes_in_group("enemies"): e.queue_free()
		w.quest = 2
		G.saved = ["rosa", "dev", "okafor", "marcus", "keisha", "lou", "tyler"]
		w.spawn_camp_survivors()
		w.story.to_camp("ava"); w.story.to_camp("ben")
		for k in ["scrap", "wood", "stone", "fiber", "bandage", "berries", "bottle", "ammo"]:
			G.inventory[k] = 99
		for id in w.camp.PROJECTS:
			G.camp_built[id] = true
			w.camp._make(id, true)
		for id in w.camp.MODS: G.mods[id] = true
		print("MAGCAP pistol=", w.player.mag_cap("pistol"), " fence_max=", CampLife.fence_max)
		w.daynight.f = 0.3
		step = 2; t = 0
	elif step == 2:
		_skip()
		var views := [[Vector3(3, 0, -1), Vector3(11, 3.0, -9)], [Vector3(-4, 0, -2), Vector3(-10, 0.3, -7)], [Vector3(4, 0, 6), Vector3(8.5, 1.2, 3.5)], [Vector3(2, 0, 4), Vector3(6.5, 1.0, 9.5)]]
		_look(views[shot][0], views[shot][1])
		if t > 1.5:
			_snap("camp_%d" % shot); shot += 1; t = 0
			if shot >= views.size():
				step = 3
	elif step == 3:
		# every favor, start to finish
		var fv = w.favors
		var ok := []
		for id in fv.LIST:
			G.favors[id] = "active"
			fv._start(id)
			var tgt: Vector3 = fv.target
			var kind: String = fv.LIST[id][2]
			fv._staged = true
			fv._stage(id, fv._spot(fv.LIST[id][3]))
			if kind == "fetch":
				if id == "insulin":
					fv._special.take_hit(9999.0, Vector3.ZERO, null)
					fv._site_tick(id)
					var keys = null
					for e in fv._extras:
						if e is Usable and e.text.contains("keys"): keys = e
					keys.on_use.call()
				if id == "fireworks":
					fv._lock.on_use.call()
				var en := true
				for it in fv._items: en = en and it.enabled
				var n_items: int = fv._items.size()
				for it in fv._items.duplicate(): it.on_use.call()
				print("  ", id, " items=", n_items, " enabled_after_twist=", en)
			elif kind == "pet":
				for c in fv._cat.get_children():
					if c is Usable: c.on_use.call()
			elif kind == "clear":
				for e in fv._pack: e.take_hit(9999.0, Vector3.ZERO, null)
				fv._t = 0.0; fv._process(0.016)
				print("  gas step=", fv._step, " boss=", fv._special != null)
				fv._special.take_hit(99999.0, Vector3.ZERO, null)
				fv._t = 0.0; fv._process(0.016)
			var giver = null
			for s in w.get_tree().get_nodes_in_group("survivors"):
				if s.id == fv.LIST[id][0] and s.state == "camp": giver = s
			var st_before = G.favors[id]
			if giver: fv.talk(giver)
			_skip(); _skip()
			ok.append("%s:%s->%s tgt=%s giver=%s" % [id, st_before, G.favors.get(id), tgt != Vector3.ZERO, giver != null])
		for l in ok: print("FAVOR ", l)
		print("FAVORS done=", fv._done_count(), "/", fv.LIST.size(), " cooked=", G.count("cooked"))
		w.daynight.f = 0.8
		_look(Vector3(-3, 0, 4), Vector3(-9, 1.0, 8))
		step = 4; t = 0
	elif step == 4 and t > 0.5:
		# horde night at camp
		_look(Vector3(0, 0, 4), Vector3(0, 1.5, 20))
		w.daynight.f = 0.8
		w.horde.active = true; w.horde.wave = -1; w.horde._wait = 0.0
		step = 5; t = 0
	elif step == 5:
		_look(Vector3(0, 0, 4), Vector3(0, 1.5, 20))
		if int(t * 2) != int((t - d) * 2):
			var rs := []
			for e in w.get_tree().get_nodes_in_group("enemies"):
				if not e.dead: rs.append(snapped(Vector2(e.global_position.x, e.global_position.z).length(), 0.1))
			if int(t) % 4 == 0 and int(t*2) % 2 == 0: print("T", int(t), " alive=", rs.size(), " r=", rs, " fence=", CampLife.fence_hp)
		if t > 25.0:
			var inside := 0; var at_fence := 0
			for e in w.get_tree().get_nodes_in_group("enemies"):
				if e.dead: continue
				var r := Vector2(e.global_position.x, e.global_position.z).length()
				if r < 14.0: inside += 1
				elif r < 22.0: at_fence += 1
			print("RAID fence=", CampLife.fence_hp, "/", CampLife.fence_max, " raid_on=", w.camp.raid_on(), " inside=", inside, " at_fence=", at_fence, " obj=", w.objective())
			_snap("camp_raid")
			print("CAMP DONE"); quit()
	return false
