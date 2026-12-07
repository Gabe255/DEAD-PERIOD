extends SceneTree
## Batch 4 check: lootable cars (doors, grab, glovebox, trunk, alarm, hotwire), house interiors + drawers,
## Bella sniffing, new zombie types + crawling, takedowns, holster, squad orders, weather, survival HUD, pause page.
var t := 0.0
var step := 0
var shots := "/tmp/claude-0/s/501492526652/scratchpad/fps/"
var car
var house
var zs := []
var CAR = load("res://scripts/Car3D.gd")
var ZOM = load("res://scripts/enemies/Zombie3D.gd")
var GRAB = load("res://scripts/Grab.gd")
var STASH = load("res://scripts/Stash.gd")
var started := false
func _initialize() -> void:
	pass
func shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(shots + n + ".png")
	print("shot ", n)
func clear_enemies(p) -> void:
	for e in get_nodes_in_group("enemies"):
		if e.global_position.distance_to(p.global_position) < 60.0: e.queue_free()
func look_at(p, at: Vector3) -> void:
	var d: Vector3 = at - p.global_position
	p.yaw = atan2(-d.x, -d.z)
	p.pitch = atan2(d.y - 1.5, Vector2(d.x, d.z).length())
func _process(delta: float) -> bool:
	t += delta
	if not started:
		started = true
		var G0 = root.get_node("/root/Game")
		G0.new_game(); G0.settings["tutorial"] = 0.0
		change_scene_to_file("res://scenes/Main.tscn")
		return false
	var cs = current_scene
	if cs == null or cs.name != "Main": return false
	var G = root.get_node("/root/Game")
	var p = cs.player
	match step:
		0:
			if t > 3.0:
				clear_enemies(p)
				var best = null; var bd := INF
				for n in cs.get_children():
					if n.get_script() == CAR and n.alarm_chance > 0.0:
						var d: float = n.global_position.distance_to(p.global_position)
						if d < bd: bd = d; best = n
				car = best
				car.alarm_chance = 0.0
				if car._driver: car._driver.queue_free(); car._driver = null
				p.global_position = car.to_global(Vector3(-2.2, 0.4, 0.3))
				look_at(p, car.to_global(Vector3(0, 0.6, 0)))
				car.doors[0].open()
				step = 1; t = 0
		1:
			if t > 1.0:
				shot("b4_car_open")
				var g = null
				for c in car._cabin: if is_instance_valid(c) and c.enabled: g = c
				if g == null: g = GRAB.make(car, Vector3(-0.45, 0.63, -0.1), "water", 1); g.enabled = true
				print("grab kind: ", g.kind, " n=", g.amt)
				g.interact(p); step = 2; t = 0
		2:
			if t > 0.35:
				shot("b4_grab"); step = 3; t = 0
		3:
			if t > 0.6:
				print("water: ", G.count("water"), "  inv: ", G.inventory)
				car.doors[1].open(); car.doors[3].open(); car.doors[2].open()
				p.global_position = car.to_global(Vector3(0.6, 0.4, 4.4))
				look_at(p, car.to_global(Vector3(0, 0.3, 1.6)))
				step = 4; t = 0
		4:
			if t > 1.0:
				shot("b4_trunk")
				car.battery = 10.0
				p.global_position = car.to_global(Vector3(-3.5, 0.4, -1.0))
				look_at(p, car.to_global(Vector3(-1.2, 0.5, -0.3)))
				car._hotwire(); step = 5; t = 0
		5:
			if t > 5.0: shot("b4_hotwire"); step = 6; t = 0
		6:
			if t > 2.5:
				print("hotwired: ", car.hotwired)
				car.battery = 1.2; car._start_alarm(); step = 7; t = 0
		7:
			if t > 0.3: shot("b4_alarm"); step = 8; t = 0
		8:
			if t > 1.5:
				print("alarm still on after battery died: ", car._alarm)
				for h in get_nodes_in_group("houses"):
					if not h.home and not h.store: house = h; break
				p.global_position = house.to_global(Vector3(2.4, 0.5, 2.6))
				look_at(p, house.to_global(Vector3(-2.0, 0.8, -2.0)))
				step = 9; t = 0
		9:
			if t > 1.5:
				clear_enemies(p)
				shot("b4_house")
				p.global_position = house.to_global(Vector3(-0.2, 0.5, -0.6))
				look_at(p, house.to_global(Vector3(3.0, 0.7, -1.4)))
				for st in house.get_children():
					if st.get_script() == STASH and st.label in ["fridge", "cabinet"]: st.open()
				step = 10; t = 0
		10:
			if t > 1.0:
				shot("b4_kitchen")
				p.global_position = house.to_global(Vector3(-1.2, 0.5, 0.6))
				look_at(p, house.to_global(Vector3(-3.2, 0.5, -0.5)))
				for st in house.get_children():
					if st.get_script() == STASH and st.label in ["dresser drawer", "nightstand"]: st.open()
				step = 11; t = 0
		11:
			if t > 1.0:
				shot("b4_bedroom")
				# Bella sniff: make sure there's a hidden stash
				var hs = null
				for st in house.get_children():
					if st.get_script() == STASH and st.hidden: hs = st
				if hs == null:
					hs = house._stash("loose floorboard", null, "lift", -1.2, Vector3(0.6, 0.1, -0.4), [Vector3(0.6, 0.02, -0.4)], 1, "creak", [["rifle", 12]])
					hs.hidden = true
				print("hidden stash prompt before: '", hs.prompt(), "'")
				cs.bella.global_position = house.to_global(Vector3(0.5, 0.5, 2.0))
				cs.bella.waiting = false
				p.global_position = house.to_global(Vector3(1.5, 0.5, 2.4))
				look_at(p, hs.global_position)
				house.set_meta("hs", hs)
				step = 12; t = 0
		12:
			if t > 2.0: shot("b4_sniff"); step = 13; t = 0
		13:
			if t > 7.0:
				var hs = house.get_meta("hs")
				print("hidden stash prompt after: '", hs.prompt(), "'  sniffed=", hs.sniffed)
				shot("b4_sniff_found")
				# zombie lineup out on the street
				p.global_position = Vector3(-10, cs.height_at(-10, 80) + 0.5, 80)
				clear_enemies(p)
				p.yaw = PI; p.pitch = -0.05
				var i := 0
				for k in ["screamer", "riot", "worker", "crawler", "walker"]:
					var z = ZOM.new(); z.variety = false; z.setup(k)
					cs.add_child(z)
					z.global_position = Vector3(-14 + i * 2.0, cs.height_at(-14 + i * 2.0, 87), 87)
					z.set_ai("grabbed")
					zs.append(z); i += 1
				step = 14; t = 0
		14:
			if t > 1.2:
				shot("b4_zombies")
				p.leg_hit = 30.0
				zs[4].take_hit(30.0, Vector3.ZERO, p)
				p.leg_hit = 0.0
				print("walker crawling after leg shot: ", zs[4].crawling)
				step = 15; t = 0
		15:
			if t > 1.0:
				shot("b4_crawl")
				for z in zs: if is_instance_valid(z): z.queue_free()
				zs.clear()
				var z = ZOM.new(); z.variety = false; z.setup("walker")
				cs.add_child(z)
				z.global_position = p.global_position + Vector3(0, 0, -1.4)
				z._yaw = 0.0
				z.ai = "idle"
				zs.append(z)
				p.give_melee("knife"); p.holstered = true; p.crouched = true
				step = 16; t = 0
		16:
			if t > 0.4:
				var z = zs[0]
				z._yaw = 0.0; z._wander = Vector3.ZERO
				print("takedown prompt: '", z.prompt(), "' ai=", z.ai, " d=", z.global_position.distance_to(p.global_position), " dead=", z.dead, " kind=", z.kind, " inG=", z.get_tree().get_first_node_in_group("player"))
				p.takedown(z); step = 17; t = 0
		17:
			if t > 0.3: shot("b4_takedown_knife"); step = 18; t = 0
		18:
			if t > 1.2:
				print("knife takedown killed: ", not is_instance_valid(zs[0]) or zs[0].dead)
				p.crouched = false
				p.give_melee("bat")
				step = 19; t = 0
		19:
			if t > 0.8:
				shot("b4_holster_bat")
				p.melee_id = ""
				step = 20; t = 0
		20:
			if t > 0.5:
				shot("b4_holster_fists")
				p.holstered = false
				p._order_hit = {"kind": "move", "pos": p.global_position + Vector3(0, -0.4, -7)}
				p._show_order_mark()
				p._give_order(p._order_hit)
				step = 21; t = 0
		21:
			if t > 2.0:
				shot("b4_order")
				p._order_mark.visible = false
				G.crew_hold = false
				cs.weather.set_weather("storm")
				cs.weather.rain = 1.0
				cs.weather._bolt_t = 0.5
				step = 22; t = 0
		22:
			if t > 0.6: shot("b4_storm"); step = 23; t = 0
		23:
			if t > 1.0:
				cs.weather.set_weather("fog"); cs.weather.rain = 0.0; cs.weather.fog = 1.0
				step = 24; t = 0
		24:
			if t > 0.8:
				shot("b4_fog")
				cs.weather.set_weather("clear", false); cs.weather.fog = 0.0
				G.difficulty = 2; G.bleeding = 1.0; G.thirst = 18.0; G.warmth = 40.0
				step = 25; t = 0
		25:
			if t > 0.8:
				shot("b4_hud")
				print("hp while bleeding: ", G.hp)
				root.get_node("/root").get_tree().get_first_node_in_group("pause").open()
				step = 26; t = 0
		26:
			if t > 0.5:
				shot("b4_pause")
				print("stats: ", G.stats)
				print("unlocked: ", G.unlocked.keys())
				quit()
	return false
