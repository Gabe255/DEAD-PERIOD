class_name Zombie3D
extends Enemy3D
## Movie zombie. walker: slow and tough-ish, runner: fast and fragile, tank: big, slow, hits hard.
## Shuffles toward the nearest living thing, rears back (YELLOW) and swipes. Headshots do 2.5x.

var kind := "walker"
var horde := false
var _head_hit := false    # killed by a headshot: the head pops        # horde-night zombies ignore the camp fence
var _cd := 0.0
var _speed := 1.8
var _dmg := 12.0
var _groan_t := 0.0
var _wander := Vector3.ZERO
var _wander_t := 0.0

## Ray's camp is a safe zone: zombies won't follow you in, and they back off while you're talking.
const CAMP := Vector2(0, 0)
const SAFE_R := 17.0

const STATS := {
	"walker": {"hp": 55.0, "speed": [1.5, 2.2], "dmg": 12.0, "h": 1.85, "r": 0.4, "poise": 0.0, "w": 1.0},
	"runner": {"hp": 38.0, "speed": [3.3, 3.8], "dmg": 9.0, "h": 1.8, "r": 0.38, "poise": 0.0, "w": 0.9},
	"tank": {"hp": 260.0, "speed": [1.4, 1.6], "dmg": 28.0, "h": 2.6, "r": 0.6, "poise": 60.0, "w": 3.0},
	"screamer": {"hp": 40.0, "speed": [1.7, 2.1], "dmg": 8.0, "h": 1.75, "r": 0.36, "poise": 0.0, "w": 0.85},
	"riot": {"hp": 90.0, "speed": [1.4, 1.8], "dmg": 14.0, "h": 1.9, "r": 0.42, "poise": 20.0, "w": 1.3},
	"worker": {"hp": 75.0, "speed": [1.5, 2.0], "dmg": 13.0, "h": 1.88, "r": 0.42, "poise": 0.0, "w": 1.15},
	"crawler": {"hp": 40.0, "speed": [0.8, 1.1], "dmg": 8.0, "h": 0.7, "r": 0.4, "poise": 0.0, "w": 0.9},
	# swollen and slow; pops into a cloud of gas when it dies or reaches you. Shoot it from far away.
	"bloater": {"hp": 40.0, "speed": [1.0, 1.3], "dmg": 10.0, "h": 1.9, "r": 0.55, "poise": 10.0, "w": 2.0},
	# lies in the street like any other body. Walk past and it's up and sprinting.
	"lurker": {"hp": 45.0, "speed": [2.6, 3.0], "dmg": 10.0, "h": 1.8, "r": 0.4, "poise": 0.0, "w": 1.0},
	# hangs back and lobs acid; the puddle burns. Close the gap or find cover.
	"spitter": {"hp": 35.0, "speed": [1.7, 2.1], "dmg": 8.0, "h": 1.8, "r": 0.38, "poise": 0.0, "w": 0.9},
}
const SPRITE := {"crawler": "walker", "bloater": "walker", "lurker": "walker", "spitter": "walker"}
var _spit_cd := 3.0
var _burst := false
var crawling := false
var _leg_dmg := 0.0
var _hat := true          # worker: the hard hat eats the first headshot
var _screamed := false
var variety := true       # plain "walker" spawns sometimes come out as another type


func _init() -> void:
	aggro_range = 22.0
	loot = {"ammo": [0.45, 2, 5], "rifle": [0.12, 4, 8], "scrap": [0.5, 1, 2], "fruit": [0.2, 1, 1], "fiber": [0.25, 1, 2]}


func setup(k: String) -> Zombie3D:
	if k == "walker" and variety:
		var r := randf()
		k = "worker" if r < 0.12 else ("riot" if r < 0.2 else ("screamer" if r < 0.27 else ("crawler" if r < 0.33 else "walker")))
		if k == "walker":
			k = "bloater" if r < 0.37 else ("spitter" if r < 0.41 else ("lurker" if r < 0.46 else "walker"))
	kind = k
	var st: Dictionary = STATS[k]
	max_hp = st["hp"]
	height = st["h"]
	radius = st["r"]
	poise = st["poise"]
	weight = st["w"]
	# Hard is tougher and quicker, Easy a bit softer
	max_hp *= [0.8, 1.0, 1.3][Game.difficulty]
	_speed = randf_range(st["speed"][0], st["speed"][1]) * [0.9, 1.0, 1.15][Game.difficulty]
	_dmg = st["dmg"]
	stagger_time = 0.3 if k != "tank" else 0.5
	if k == "tank":
		loot = {"ammo": [1.0, 6, 10], "shells": [0.6, 2, 4], "rifle": [0.5, 10, 20], "scrap": [1.0, 2, 4], "fruit": [0.6, 1, 2]}
	return self


func _build() -> void:
	if has_meta("look"):
		use_gen(get_meta("look"))    # a specific person (the driver who was buckled in)
	elif kind in ["walker", "runner", "crawler", "bloater", "lurker", "spitter"] and Game.settings.get("zgen", 1.0) > 0.5:
		use_gen(NPCGen.zombie_look(-1, kind == "runner"))   # a different person from town every time
	else:
		use_sprite("z_" + SPRITE.get(kind, kind))
	if kind == "crawler":
		_start_crawl()
	_special_look()
	add_to_group("interact")
	_groan_t = randf_range(1.0, 6.0)


var _los_t := 0.0
var alert := 0.0            # 0..1: how sure it is something's there. 1 = it's coming for you
var _heard := Vector3.ZERO
var _lost_t := 0.0
# memory: where it last lost you (and the closet, if it has a hunch) - it comes back to check
var _memory := Vector3.INF
var _memory_t := 0.0
var _memory_age := 0.0
var _closet: Node3D = null
var _closet_sure := false
var _distract_t := 0.0   # busy staring at where the bottle smashed
var _corpse_t := 0.0      # > 0 while the body's fresh enough to use as a disguise
var _mark: Label3D
var _mark_t := 0.0


## Sight + hearing. Crouching, the dark and the rain all make you harder to notice.
func _notice(delta: float, dist: float, keen: float) -> void:
	alert = maxf(alert - delta * 0.12, 0.0)
	if not player_alive():
		return
	var p := _me()
	if Game.tutorial:
		alert = 0.0
		return   # learning the buttons: they leave you alone
	if p and p.hidden_in:
		return   # in a closet: nothing to see, nothing to hear
	if p == null:
		return
	dist = p.global_position.distance_to(global_position)   # the real player, not whoever it's chasing
	if _distract_t > 0.0:
		_distract_t -= delta
		keen *= 0.25
	var crouch: bool = p != null and p.crouched
	if Game.has_skill("shadow"):
		keen *= 0.72
	var disguised: bool = Game.guts > 0.0 and p != null and not p.sprinting and p.fired_t > 3.0
	if disguised and dist > 1.0:
		if p.noise > dist:
			alert += delta * 0.02
		return   # you smell like one of them: they shuffle right past
	if p and Game.night > 0.3 and p.stealth.lights_up(global_position):
		alert += delta * 0.5 * Game.night * keen   # your beam is in its face
	if dist < (0.55 if crouch else 1.8):
		_alarmed()   # bumped right into you
		return
	if dist < aggro_range * (1.0 - 0.45 * Game.fog):
		_los_t -= delta
		if _los_t <= 0.0:
			_los_t = 0.3
			# eyes in front (about 70 degrees each side); right behind them only a standing body this close gets felt
			var front := facing_vec().dot((p.global_position - global_position).normalized()) > 0.33
			if Sight.sees(self, p) and (front or (dist < 2.0 and not crouch)):
				var k := (1.25 - dist / aggro_range) * 1.4 * keen
				k *= 0.22 if crouch else 0.7
				k *= 1.0 - 0.45 * Game.night * (0.2 if p and p.stealth.light_on else 1.0)
				k *= 1.0 - 0.3 * Game.raining
				k *= 1.0 - 0.5 * Game.fog
				k *= [0.7, 1.0, 1.3][Game.difficulty]
				alert += k * 0.3
				if _distract_t <= 0.0 or alert > 0.7:
					_heard = p.global_position
	if p.noise > dist:
		alert += delta * (p.noise - dist) * 0.12
		_heard = p.global_position
		if ai == "idle" and alert > 0.25:
			set_ai("search")
	if alert >= 1.0:
		_alarmed()


## Keep the spot it lost you in; it wanders back to check every so often for a few minutes.
func _remember(at: Vector3) -> void:
	_memory = at
	_memory_age = 0.0
	_memory_t = randf_range(20.0, 35.0)


func _recall(delta: float) -> void:
	if _memory == Vector3.INF:
		return
	_memory_age += delta
	_memory_t -= delta
	if _memory_age > 240.0:
		_memory = Vector3.INF   # forgot
		_closet = null
		return
	if _memory_t <= 0.0:
		_memory_t = randf_range(30.0, 50.0)
		if global_position.distance_to(_memory) < 60.0:
			_heard = _memory + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
			alert = maxf(alert, 0.3)
			set_ai("search")


## You hid in a closet while it was after you. Sure = it watched you get in.
func suspect_closet(spot: Node3D, sure: bool) -> void:
	_closet = spot
	_closet_sure = sure
	_remember(spot.global_position)
	if sure:
		_heard = spot.global_position
		alert = 0.9
		set_ai("search")


## Standing at the closet it suspects: maybe it yanks the doors open.
func _check_closet() -> void:
	if _closet == null or not is_instance_valid(_closet) or _state_t < 2.5:
		return
	if global_position.distance_to(_closet.global_position) > 1.8:
		return
	var p := _me()
	var spot := _closet
	_closet = null
	var chance := 0.85 if _closet_sure else 0.3
	if p and p.hidden_in == spot and randf() < chance:
		Sfx.play("creak", global_position, 2.0)
		Game.toast.emit("It tore the closet open!")
		p.leave_hiding()
		_alarmed()
	else:
		Sfx.play("creak", spot.global_position, -4.0)   # rattles the doors, finds nothing


## Bodies left lying around give you away: one that spots a body goes to look, edgy.
var _scan_t := randf()
func _body_scan(delta: float) -> void:
	_scan_t -= delta
	if _scan_t > 0.0:
		return
	_scan_t = 1.0
	var f := facing_vec()
	for c in get_tree().get_nodes_in_group("corpses"):
		if c == self or c.get_meta("found", false):
			continue
		var to: Vector3 = c.global_position - global_position; to.y = 0
		if to.length() > 11.0 or f.dot(to.normalized()) < 0.2:
			continue
		if not Sight.clear(self, global_position + Vector3(0, 1.5, 0), c.global_position + Vector3(0, 0.3, 0)):
			continue
		c.set_meta("found", true)
		distract(c.global_position)
		alert = 0.75
		if not Game.raid.is_empty():
			Game.raid["found"] = int(Game.raid.get("found", 0)) + 1
		var me := _me()
		if me and me.global_position.distance_to(global_position) < 35.0:
			Game.toast.emit("A zombie found a body - it's on edge now. Crouch + E drags bodies out of sight.")
		return


func _alarmed() -> void:
	alert = 1.0
	set_ai("chase")


## A bottle smashed over there: go look (never full alert on its own).
func distract(at: Vector3) -> void:
	if dead or not ai in ["idle", "search"]:
		return
	_heard = at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
	alert = clampf(maxf(alert, 0.45), 0.0, 0.85)
	_mark_t = 1.0
	set_ai("search")
	_state_t = 0.0
	_distract_t = 7.0


## Something it can't ignore (firecrackers): even a zombie after you turns to look.
func lure(at: Vector3) -> void:
	if dead or kind == "tank":
		return
	_heard = at + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
	alert = 0.8
	_lost_t = 0.0
	set_ai("search")
	_state_t = 0.0
	_distract_t = 6.0


## Something loud over there (a gunshot, an alarm).
func hear(at: Vector3, amt: float) -> void:
	if ai == "dormant":
		if at.distance_to(global_position) < 7.0 or amt >= 1.0 and at.distance_to(global_position) < 14.0:
			set_ai("rise")
		return
	if ai in ["idle", "search"]:
		alert += amt
		_heard = at
		if alert >= 1.0:
			_alarmed()
		else:
			set_ai("search")


func set_ai(s: String) -> void:
	if s == "chase" and kind == "screamer" and not _screamed and not dead and ai in ["idle", "search"]:
		_screamed = true
		_mark_t = 1.6
		alert = 1.0
		super.set_ai("scream")
		Sfx.play("scream", global_position, 6.0)
		for e in get_tree().get_nodes_in_group("enemies"):
			if e != self and e.global_position.distance_to(global_position) < 45.0 and e.has_method("hear"):
				e.hear(global_position, 1.0)
		var b = get_tree().current_scene.get("banter")
		if b:
			b.say("Jordan", ["WHAT WAS THAT?!", "Bro she just called the whole town!", "Oh no. Oh no no no."][randi() % 3])
		return
	if s == "chase" and ai in ["idle", "search"] and not dead:
		if not Game.raid.is_empty():
			Game.raid["spotted"] = true
		_mark_t = 1.2
		alert = 1.0
		_lost_t = 0.0
	super.set_ai(s)


# ---- silent takedowns -----------------------------------------------------------------------
func _me() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func prompt() -> String:
	var me := _me()
	if dead and me and me.crouched and is_in_group("corpses"):
		return "E  Drag the body out of sight"
	if dead and _corpse_t > 0.0 and me and Game.guts < 30.0 and kind != "crawler":
		return "E  Smear its guts on you (zombies ignore you)"
	if dead or kind == "tank" or not ai in ["idle", "search"] or me == null:
		return ""
	var to_p := me.global_position - global_position; to_p.y = 0
	var behind := facing_vec().dot(to_p.normalized()) < -0.2
	if to_p.length() < 1.9 and (behind or (me.crouched and alert < 0.5)):
		return "E / PUNCH  Silent takedown"
	return ""


func interact(p: Node) -> void:
	if dead:
		if p.get("crouched") and is_in_group("corpses") and p.has_method("begin_act"):
			p.begin_act("grab", 1.4, func():
				remove_from_group("corpses")
				Sfx.play("drawer", global_position, -8.0)
				Game.stat("hidden", 1)
				var tw := create_tween()
				tw.tween_property(self, "position:y", position.y - 1.0, 0.8)
				tw.tween_callback(queue_free))
			return
		if _corpse_t > 0.0 and p.has_method("begin_act"):
			p.begin_act("grab", 1.1, func():
				Game.guts = 150.0
				Sfx.play("squelch", global_position, 0.0)
				Game.toast.emit("Covered in guts - zombies think you're one of them. Don't run, don't shoot. Rain washes it off.")
				Game.stat("guts", 1)
				var bt = get_tree().current_scene.get("banter")
				if bt: bt.react("guts")
				var b = get_tree().current_scene.get("banter")
				if b:
					b.say("Elijah", ["This is the worst thing I've ever done.", "Oh that SMELLS. Okay. Okay. Don't throw up.", "Smells like the school cafeteria."][randi() % 3])
			)
		return
	if prompt() != "" and p.has_method("takedown"):
		p.takedown(self)


func silent_kill(by: Node) -> void:
	hp = 1.0
	take_hit(5.0, Vector3.ZERO, by)


func _update_mark(delta: float) -> void:
	_mark_t -= delta
	var show := (_mark_t > 0.0) or (alert > 0.15 and ai in ["idle", "search"])
	if not show:
		if _mark:
			_mark.visible = false
		return
	if _mark == null:
		_mark = Label3D.new()
		_mark.font_size = 72; _mark.outline_size = 14; _mark.pixel_size = 0.008
		_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_mark.no_depth_test = true
		_mark.position.y = height + 0.75
		add_child(_mark)
	_mark.visible = true
	if _mark_t > 0.0:
		_mark.text = "!"
		_mark.modulate = Color("ff3a2a")
		_mark.outline_modulate = Color("300000")
	else:
		_mark.text = "?"
		_mark.modulate = Color("ffe040").lerp(Color("ff8020"), alert)
		_mark.outline_modulate = Color("302000")


func _think(delta: float) -> void:
	_animate()
	_update_mark(delta)
	var dist := flat_dist()
	_cd -= delta
	_groan_t -= delta
	if _groan_t <= 0.0 and dist < 30.0:
		_groan_t = randf_range(4.0, 9.0)
		Sfx.play("groan%d" % (randi() % 3), global_position, -10.0 if kind != "tank" else -4.0)
	match ai:
		"dormant":   # lurker playing dead
			move_dir(Vector3.ZERO, 0, 30.0, delta)
			_groan_t = 5.0
			if player_alive() and dist < 4.5 and not Game.busy:
				set_ai("rise")
				Sfx.play("groan0", global_position, 0.0)
		"swell":
			move_dir(Vector3.ZERO, 0, 30.0, delta)
			if rig:
				var k := 1.35 + 0.25 * _state_t + 0.06 * sin(_state_t * 30.0)
				rig.scale = Vector3(k, 1.0 + 0.1 * _state_t, k)
			if _state_t >= 1.0:
				take_hit(9999.0, Vector3.ZERO, null)
		"rise":
			move_dir(Vector3.ZERO, 0, 30.0, delta)
			face_player(delta, 6.0)
			if _state_t >= 0.9:
				Sfx.play("snarl", global_position, 2.0)
				set_ai("chase")
		"idle":
			_recall(delta)
			_body_scan(delta)
			_wander_t -= delta
			if _wander_t <= 0.0:
				_wander_t = randf_range(2.0, 5.0)
				var a := randf() * TAU
				_wander = Vector3(cos(a), 0, sin(a)) if randf() < 0.6 else Vector3.ZERO
			move_dir(_wander, 0.7, 6.0, delta)
			if _wander != Vector3.ZERO:
				_yaw = lerp_angle(_yaw, atan2(-_wander.x, -_wander.z), delta * 3.0)
			_notice(delta, dist, 1.0)
		"search":   # heard something: shuffle over to it and look around
			var d2 := _heard - global_position; d2.y = 0
			if d2.length() > 1.2 and _state_t < 9.0:
				move_dir(d2.normalized(), _speed * 0.65, 8.0, delta)
				_yaw = lerp_angle(_yaw, atan2(-d2.x, -d2.z), delta * 4.0)
			else:
				move_dir(Vector3.ZERO, 0, 8.0, delta)
				_yaw += sin(_state_t * 1.3) * delta * 1.5
				_check_closet()
				if _state_t > 12.0:
					set_ai("idle")
			_notice(delta, dist, 1.6)
		"grabbed":
			move_dir(Vector3.ZERO, 0, 30.0, delta)
		"scream":   # stops, throws its head back and calls every zombie around
			move_dir(Vector3.ZERO, 0, 20.0, delta)
			face_player(delta, 4.0)
			if _state_t >= 1.5:
				set_ai("chase")
		"chase":
			face_player(delta, 6.0)
			var me := Vector2(global_position.x, global_position.z)
			_lost_t += delta
			_los_t -= delta
			if _los_t <= 0.0:
				_los_t = 0.5
				var me_p := _me()
				if Sight.sees(self, player) and not (player == me_p and me_p.hidden_in):
					_lost_t = 0.0
					_heard = player.global_position
			if not player_alive() or dist > aggro_range * 2.0:
				set_ai("idle")
			elif _lost_t > 5.0 and not horde:   # lost you: go look where it saw you last
				alert = 0.6
				_remember(_heard)
				set_ai("search")
			elif _player_safe() and horde:
				# raid: walk up to the fence and pound on it till it breaks (CampLife counts the damage)
				var rim: Vector2 = CAMP + (me - CAMP).normalized() * (SAFE_R + 1.6)
				var to_rim := rim - me
				if to_rim.length() > 0.5:
					move_dir(Vector3(to_rim.x, 0, to_rim.y).normalized(), _speed, 12.0, delta)
				else:
					move_dir(Vector3.ZERO, 0, 10.0, delta)
					face_player(delta, 6.0)
			elif _player_safe():
				# stop at the fence line; walk back out if already inside
				if me.distance_to(CAMP) < SAFE_R + 3.0:
					var out := (me - CAMP).normalized()
					move_dir(Vector3(out.x, 0, out.y), _speed * 0.8, 10.0, delta)
				else:
					move_dir(Vector3.ZERO, 0, 10.0, delta)
			elif kind == "bloater" and dist < 2.2 and not Game.busy:
				set_ai("swell")    # swells up for a second first: time to back off
				Sfx.play("squelch", global_position, 2.0)
			elif kind == "spitter" and dist > 2.5 and dist < 16.0 and Sight.sees(self, player):
				_spit_cd -= delta
				var d3 := to_player(); d3.y = 0
				if dist < 6.0:
					move_dir(-d3.normalized(), _speed * 0.8, 10.0, delta)   # back off
				elif dist > 11.0:
					move_dir(d3.normalized(), _speed, 10.0, delta)
				else:
					move_dir(Vector3.ZERO, 0, 10.0, delta)
				if _spit_cd <= 0.0 and not Game.busy:
					_spit_cd = randf_range(4.0, 5.5)
					set_ai("spitwind")
			elif dist < (1.7 if kind != "tank" else 2.3) * (0.8 if crawling else 1.0) and _cd <= 0.0 and not Game.busy and reach_clear(player):
				set_ai("windup")
				if randf() < 0.6:
					Sfx.play("snarl", global_position, -6.0 if kind != "tank" else 0.0)
			else:
				var d := to_player(); d.y = 0
				move_dir(d.normalized(), _speed, 12.0, delta)
				if is_on_wall() and is_on_floor():
					velocity.y = 5.0
		"spitwind":
			face_player(delta, 8.0)
			move_dir(Vector3.ZERO, 0, 14, delta)
			telegraph(_state_t / 0.6, false)
			if _state_t >= 0.6:
				if player_alive():
					_spit()
				set_ai("chase")
		"windup":
			face_player(delta, 8.0)
			move_dir(Vector3.ZERO, 0, 14, delta)
			var wt := 0.45 if kind != "tank" else 0.75
			telegraph(_state_t / wt, kind == "tank")
			if _state_t >= wt:
				set_ai("swing")
		"swing":
			if _state_t < 0.1:
				move_dir(facing_vec(), 3.5, 60, delta)
			else:
				move_dir(Vector3.ZERO, 0, 20, delta)
			if _state_t > 0.05 and _state_t < 0.22:
				strike(1.2 if kind != "tank" else 1.7, 1.0 if kind != "tank" else 1.4, _dmg, 4.0 if kind != "tank" else 9.0, kind == "tank")
			if _state_t >= 0.4:
				set_ai("chase")
				_cd = randf_range(0.7, 1.3)


## Picks the sprite animation from what the zombie is doing.
func _animate() -> void:
	if rig == null:
		return
	if crawling:
		var spd0 := Vector2(velocity.x, velocity.z).length()
		rig._play("crawl", 0.4 + spd0 * 0.8 if ai != "windup" else 2.0)
		return
	if ai == "scream":
		rig._play("scream")
		return
	if ai == "dormant":
		rig.pose_dead()
		return
	if ai == "rise" or ai == "swell":
		rig.pose_hurt()
		return
	if ai == "spitwind":
		rig.pose_attack("attack", 0.1 + 0.4 * clampf(_state_t / 0.6, 0.0, 1.0))
		return
	match ai:
		"windup":
			rig.pose_attack("attack", 0.15 + 0.35 * _state_t / (0.45 if kind != "tank" else 0.75))
		"swing":
			rig.pose_attack("attack", 0.5 + 0.5 * clampf(_state_t / 0.3, 0.0, 1.0))
		_:
			var spd := Vector2(velocity.x, velocity.z).length()
			rig.pose_locomotion(0.0, clampf(spd / 2.6, 0.0, 1.0) if kind != "runner" else (1.0 if spd > 0.5 else 0.0), false, false)


func _player_safe() -> bool:
	if horde:   # a raid: the fence holds them back until it's smashed (CampLife counts them battering it)
		return CampLife.fence_hp > 0.0 and player != null and is_instance_valid(player) \
			and Vector2(player.global_position.x, player.global_position.z).distance_to(CAMP) < SAFE_R
	if Game.busy:
		return true
	if player == null or not is_instance_valid(player):
		return false
	return Vector2(player.global_position.x, player.global_position.z).distance_to(CAMP) < SAFE_R


func take_hit(damage: float, knock: Vector3, from: Node = null) -> void:
	_head_hit = from != null and from.get("crit_hit") == true
	if from and not dead:
		var to_from: Vector3 = (from as Node3D).global_position - global_position
		var behind := facing_vec().dot(to_from.normalized()) < -0.3
		if kind == "riot" and not _head_hit and not behind and not crawling and ai != "grabbed":
			damage *= 0.3   # body armor
			Fx.burst(get_parent(), global_position + Vector3(0, 1.2, 0), Color("c8c8c8"), 5, 2.5)
			Sfx.play("dryfire", global_position, -4.0)
		if kind == "worker" and _head_hit and _hat:
			_hat = false
			damage *= 0.3   # the hard hat takes it and goes flying
			_head_hit = false
			Fx.burst(get_parent(), global_position + Vector3(0, height, 0), Color("f0c818"), 10, 4.0)
			Sfx.play("dryfire", global_position, 0.0)
		var lh: float = float(from.get("leg_hit")) if from.get("leg_hit") != null else 0.0
		if lh > 0.0 and kind != "tank" and not crawling:
			_leg_dmg += lh
			if _leg_dmg >= max_hp * 0.4 and hp - damage > 0.0:
				_start_crawl()
	super.take_hit(damage, knock, from)


## Where the head is right now (crawlers drag it along the ground in front of them).
func head_pos() -> Vector3:
	if crawling:
		return global_position + facing_vec() * 0.6 + Vector3(0, 0.25, 0)
	return global_position + Vector3(0, height - 0.2, 0)


## Legs shot out (or a crawler from the start): down on the ground, dragging itself at you. Slow, but low and easy to miss.
func _start_crawl() -> void:
	crawling = true
	height = 0.7
	_speed = minf(_speed, randf_range(0.8, 1.1))
	if has_node("Hurtbox"):
		# lying down: a long low box instead of a standing capsule, so shots at the head and back land
		var hs: CollisionShape3D = $Hurtbox.get_child(0)
		var bx := BoxShape3D.new(); bx.size = Vector3(1.5, 0.6, 1.5)
		hs.shape = bx; hs.position = Vector3(0, 0.3, 0)
	if _mark:
		_mark.position.y = height + 0.75
	stagger_time = 0.15


func _on_staggered() -> void:
	if rig and not crawling:
		rig.pose_hurt()


## Falls over and lies there a moment instead of squashing flat.
func _die() -> void:
	if kind == "bloater":
		_pop()
	dead = true
	remove_from_group("enemies")
	collision_layer = 0
	$Hurtbox.collision_layer = 0
	Sfx.play("splat", global_position, -4.0)
	Fx.burst(get_parent(), global_position + Vector3(0, height * 0.6, 0), Color("5a1a14"), 10, 2.5)
	_drop_loot()
	died.emit(self)
	if rig:
		rig.flash(Color(1, 1, 1), 0.0)
		if crawling and rig.has_anim("crawl_death"):
			rig._play("crawl_death")
		elif _head_hit and rig.has_anim("death_hs"):
			rig._play("death_hs")
			Fx.burst(get_parent(), global_position + Vector3(0, height * 0.9, 0), Color("8a1a14"), 22, 4.5)
			Sfx.play("splat", global_position, 0.0)
		else:
			rig.pose_dead()
	if _bar:
		_bar.visible = false
	_corpse_t = 1.0
	add_to_group("corpses")
	var tw := create_tween()
	tw.tween_interval(24.0)
	tw.tween_property(self, "position:y", position.y - 0.6, 1.5)
	tw.tween_callback(queue_free)
	var w := get_tree().current_scene
	if w and w.has_method("zombie_killed"):
		w.zombie_killed(self)


# ---------------------------------------------------------------- special types
func _special_look() -> void:
	var sr := rig as SpriteRig
	match kind:
		"bloater":
			if sr:
				sr.base_tint = Color(0.75, 1.0, 0.6)
				sr.flash(Color.WHITE, 0.0)
			if rig:
				rig.scale = Vector3(1.35, 1.0, 1.35)    # swollen
		"spitter":
			if sr:
				sr.base_tint = Color(1.0, 1.0, 0.7)
				sr.flash(Color.WHITE, 0.0)
		"lurker":
			ai = "dormant"
			if rig:
				rig.pose_dead()


## Bloater: a cloud of gas that hurts everything in it, zombies included.
func _pop() -> void:
	if _burst:
		return
	_burst = true
	Sfx.play("squelch", global_position, 4.0)
	Fx.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Color(0.5, 0.8, 0.2), 30, 5.0)
	GasCloud.spawn(get_parent(), global_position, 3.2, 5.0)


## Spitter: a glob of acid on an arc to where you're standing; the puddle burns for a few seconds.
func _spit() -> void:
	var from := global_position + Vector3(0, 1.6, 0)
	var to: Vector3 = player.global_position
	Sfx.play("hiss", global_position, 0.0)
	AcidGlob.lob(get_parent(), from, to)
