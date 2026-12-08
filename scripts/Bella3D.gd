class_name Bella3D
extends CharacterBody3D
## Bella: follows Elijah, barks at threats, goes after small enemies on her own,
## and attacks whatever you point her at ("sic 'em": C / RB).

var player: Node3D
var target: Node3D
var _t := 0.0
var _bite_cd := 0.0
var _sic_t := 0.0
var _bark_cd := 0.0
var _yaw := 0.0
var _vis: Node3D
var _legs: Array[Node3D] = []
var _tail: Node3D
var _head: Node3D
var _spr: SpriteRig
var _bite_t := 0.0
var _still_since := 0.0
var quiet := false        # "stay quiet": hold the Bella button
var _hold := -1.0
var _growl_cd := 0.0


func stealthy() -> bool:
	return quiet or Game.style < -0.35 or Game.guts > 0.0


## Bella barks: loud enough that idle zombies close by turn to look.
var _last_bark := ""
const BARKS := ["bark", "bark1", "bark2", "bark3", "bark4", "bark5"]

## A different bark each time (never the same one twice in a row).
func bark_name() -> String:
	var n: String = BARKS[randi() % BARKS.size()]
	while n == _last_bark:
		n = BARKS[randi() % BARKS.size()]
	_last_bark = n
	return n


func _bark(vol: float) -> void:
	if stealthy():
		return
	Sfx.play(bark_name(), global_position, vol)
	for z in get_tree().get_nodes_in_group("enemies"):
		if z.has_method("hear") and z.get("ai") == "idle" and z.global_position.distance_to(global_position) < 11.0:
			z.hear(global_position, 0.3)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var sh := CapsuleShape3D.new(); sh.radius = 0.25; sh.height = 0.7
	cs.shape = sh; cs.position = Vector3(0, 0.4, 0)
	add_child(cs)
	_vis = Node3D.new()
	add_child(_vis)
	var fur := Color("d29a50")
	var light := Color("f0dcbc")
	var dark := Color("8a5428")
	var body := _caps(_vis, 0.17, 0.78, Vector3(0, 0.5, 0.02), fur, Vector3(PI / 2, 0, 0))
	body.scale = Vector3(1.0, 1.0, 1.05)
	var belly := _caps(_vis, 0.13, 0.5, Vector3(0, 0.42, -0.02), light, Vector3(PI / 2, 0, 0))
	belly.scale = Vector3(0.9, 1, 0.8)
	_sph(_vis, 0.15, Vector3(0, 0.6, -0.27), light).scale = Vector3(0.95, 1.1, 0.8)   # chest ruff
	var neck := _caps(_vis, 0.1, 0.3, Vector3(0, 0.68, -0.33), fur, Vector3(-0.6, 0, 0))
	neck.scale = Vector3(1, 1, 0.9)
	_head = Node3D.new(); _head.position = Vector3(0, 0.8, -0.42); _vis.add_child(_head)
	_sph(_head, 0.13, Vector3(0, 0.02, 0), fur).scale = Vector3(1.0, 0.92, 1.05)
	_caps(_head, 0.07, 0.2, Vector3(0, -0.03, -0.14), Color("2a1c16"), Vector3(PI / 2, 0, 0))   # black muzzle
	_sph(_head, 0.032, Vector3(0, -0.01, -0.245), Color("1a1010"))   # nose
	_sph(_head, 0.05, Vector3(0, -0.08, -0.12), Color("2a1c16"))   # chin
	for s in [-1.0, 1.0]:
		var ear := _caps(_head, 0.045, 0.2, Vector3(0.1 * s, 0.11, 0.02), dark)
		ear.rotation = Vector3(0.1, 0, 0.45 * s)
		ear.scale = Vector3(1, 1, 0.6)
		_sph(_head, 0.022, Vector3(0.055 * s, 0.05, -0.1), Color("1a0e0a"))
		_sph(_head, 0.008, Vector3(0.06 * s, 0.058, -0.118), Color(1, 1, 1))   # eye shine
	var collar := MeshInstance3D.new()
	var t := TorusMesh.new(); t.inner_radius = 0.09; t.outer_radius = 0.12; t.rings = 16; t.ring_segments = 6
	collar.mesh = t
	var cm := StandardMaterial3D.new(); cm.albedo_color = Color("6a3a20")
	collar.material_override = cm
	collar.position = Vector3(0, 0.7, -0.34); collar.rotation.x = 0.9
	_vis.add_child(collar)
	_sph(_vis, 0.03, Vector3(0, 0.62, -0.42), Color("ffd166"))   # tag
	for z in [-0.25, 0.27]:
		for s in [-1.0, 1.0]:
			var leg := Node3D.new(); leg.position = Vector3(0.1 * s, 0.46, z); _vis.add_child(leg)
			_caps(leg, 0.065, 0.42, Vector3(0, -0.2, 0), fur if z > 0 else fur.lightened(0.05))
			_sph(leg, 0.055, Vector3(0, -0.41, -0.02), light).scale = Vector3(1, 0.7, 1.2)
			_legs.append(leg)
	_tail = Node3D.new(); _tail.position = Vector3(0, 0.6, 0.38); _vis.add_child(_tail)
	var tail := _caps(_tail, 0.05, 0.26, Vector3(0, 0.07, 0.09), fur)
	tail.rotation.x = 0.8
	_sph(_tail, 0.055, Vector3(0, 0.15, 0.17), fur)
	_vis.visible = false   # old 3D dog kept only as an invisible skeleton
	_spr = SpriteRig.new()
	add_child(_spr)
	_spr.build({"sprite": "bella"})


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.9; m.rim_enabled = true; m.rim = 0.3
	return m


func _caps(p: Node3D, r: float, h: float, pos: Vector3, c: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new(); cm.radius = r; cm.height = maxf(h, r * 2.0); cm.radial_segments = 12; cm.rings = 4
	mi.mesh = cm; mi.position = pos; mi.rotation = rot
	mi.material_override = _mat(c)
	p.add_child(mi)
	return mi


func _sph(p: Node3D, r: float, pos: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = r; sm.height = r * 2.0; sm.radial_segments = 12; sm.rings = 6
	mi.mesh = sm; mi.position = pos
	mi.material_override = _mat(c)
	p.add_child(mi)
	return mi


var _stuck_t := 0.0
var waiting := false
var eat_at := Vector3.INF   # walk to this bowl and eat for eat_t seconds
var eat_t := 0.0   # home alone on Maple Street until Elijah gets there
var eat_via := Vector3.INF   # a doorway to walk through first on the way to the bowl
var _crunch_t := 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	_bite_cd -= delta
	_sic_t -= delta
	_bark_cd -= delta
	if player == null:
		player = get_tree().get_first_node_in_group("player")
		return
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	if waiting:
		velocity.x = 0.0; velocity.z = 0.0
		move_and_slide()
		var dp := player.global_position - global_position
		_spr._play("bark" if dp.length() < 14.0 and fmod(_t, 2.0) < 0.4 else "lie")
		if dp.length() < 14.0 and _bark_cd <= 0.0:
			_bark_cd = randf_range(3.0, 5.0)
			Sfx.play(bark_name(), global_position, 0.0)
		return
	if eat_at != Vector3.INF:
		var goal := eat_at if eat_via == Vector3.INF else eat_via
		var to := goal - global_position; to.y = 0
		if eat_via != Vector3.INF and to.length() < 0.5:
			eat_via = Vector3.INF
		if to.length() > 0.45 or eat_via != Vector3.INF:
			var d := to.normalized()
			_yaw = lerp_angle(_yaw, atan2(-d.x, -d.z), 1.0 - exp(-10.0 * delta))
			velocity.x = d.x * 3.5; velocity.z = d.z * 3.5
			_spr._play("walk")
		else:
			velocity.x = 0.0; velocity.z = 0.0
			_spr._play("sniff")   # head down in the bowl, bobbing as she chomps
			_spr.position.y = -absf(sin(_t * 9.0)) * 0.05
			_tail.rotation.y = sin(_t * 20.0) * 0.8
			_crunch_t -= delta
			if _crunch_t <= 0.0:
				_crunch_t = randf_range(0.35, 0.6)
				Sfx.play("eat", global_position, -14.0)
			eat_t -= delta
			if eat_t <= 0.0:
				_spr.position.y = 0.0
			if eat_t <= 0.0:
				eat_at = Vector3.INF
		move_and_slide()
		_spr.rotation.y = _yaw
		return
	if Input.is_action_just_pressed("bella"):
		_hold = 0.0
	if _hold >= 0.0:
		_hold += delta
		if _hold > 0.6:
			_hold = -1.0
			quiet = not quiet
			target = null
			Sfx.play("whine" if quiet else "bark1", global_position, -6.0)
			Game.toast.emit("Bella: stay quiet (she won't bark or chase)" if quiet else "Bella: back to normal")
		elif not Input.is_action_pressed("bella"):
			_hold = -1.0
			_sic()
	_growl_cd -= delta
	_warn_growl()
	if _sniffing(delta):
		return
	if target and (not is_instance_valid(target) or target.dead):
		target = null
	if target == null:
		_pick_target()
	var goal: Vector3
	var speed := 0.0
	if target:
		goal = target.global_position
		var d := goal - global_position; d.y = 0
		if d.length() > 1.0:
			speed = 8.5
		elif _bite_cd <= 0.0:
			_bite_cd = 0.75
			_bite_t = 0.35
			target.take_hit(5.0 if not target.small else 8.0, d.normalized() * 2.5 + Vector3(0, 1, 0), self)
			Sfx.play(bark_name(), global_position, -2.0)
		if player.global_position.distance_to(global_position) > 18.0 and _sic_t <= 0.0:
			target = null
	else:
		var pf: Vector3 = player.facing_vec()
		goal = player.global_position - pf * 1.6 + pf.cross(Vector3.UP) * 1.2
		var dist := Vector2(goal.x - global_position.x, goal.z - global_position.z).length()
		speed = clampf(dist * 2.2, 0.0, 9.5) if dist > 0.6 else 0.0
		if dist > 30.0:
			global_position = Sight.safe_spot(player, player.global_position, player.global_position - player.facing_vec() * 1.5)
			velocity = Vector3.ZERO
	var dir := goal - global_position; dir.y = 0
	if dir.length() > 0.05:
		dir = dir.normalized()
		_yaw = lerp_angle(_yaw, atan2(-dir.x, -dir.z), 1.0 - exp(-10.0 * delta))
	var want := dir * speed if dir.length() > 0.05 else Vector3.ZERO
	velocity.x = move_toward(velocity.x, want.x, 40.0 * delta)
	velocity.z = move_toward(velocity.z, want.z, 40.0 * delta)
	if is_on_wall() and is_on_floor() and speed > 2.0:
		velocity.y = 6.0   # hop over roots and rocks
	var before := global_position
	move_and_slide()
	# stuck on a wall (like inside a house, going straight at a zombie)? give up and come back
	var moved := Vector2(global_position.x - before.x, global_position.z - before.z).length() / maxf(delta, 0.001)
	_stuck_t = _stuck_t + delta if speed > 2.0 and moved < 0.6 else 0.0
	if _stuck_t > 1.5:
		_stuck_t = 0.0
		target = null
		_sic_t = 0.0
		if player.global_position.distance_to(global_position) > 3.0:
			global_position = Sight.safe_spot(player, player.global_position, player.global_position - player.facing_vec() * 1.5)
			velocity = Vector3.ZERO
	if global_position.y < -30.0:
		global_position = Sight.safe_spot(player, player.global_position, player.global_position - player.facing_vec() * 1.5)
	_vis.rotation.y = _yaw
	var run := clampf(Vector2(velocity.x, velocity.z).length() / 8.0, 0.0, 1.0)
	for i in _legs.size():
		var ph := 0.0 if i in [0, 3] else PI
		_legs[i].rotation.x = sin(_t * 16.0 + ph) * 0.7 * run
	_tail.rotation.y = sin(_t * (14.0 if target == null else 22.0)) * 0.6
	_head.rotation.x = -0.25 if target else sin(_t * 1.5) * 0.05
	_bite_t -= delta
	_spr.rotation.y = _yaw
	if _bite_t > 0.0:
		_spr._play("bite")
	elif run > 0.55:
		_spr._play("run")
	elif run > 0.05:
		_spr._play("walk")
	elif _t - _still_since > 6.0:
		_spr._play(_moment())
	else:
		_spr._play("idle")
	if run > 0.05 or target:
		_still_since = _t


## Bella's little moments while you stand around: sits, sniffs the ground, flops down,
## barks at something only she can see, and eventually naps.
var _moment_id := "sit"
var _moment_until := 0.0


func _moment() -> String:
	if _t >= _moment_until:
		var still := _t - _still_since
		var pool := ["sit", "sniff", "lie", "sit", "bark"]
		if still > 30.0:
			pool = ["sleep", "sleep", "lie"]
		_moment_id = pool[randi() % pool.size()]
		_moment_until = _t + (1.2 if _moment_id == "bark" else randf_range(4.0, 8.0))
		if _moment_id == "bark":
			Sfx.play(bark_name(), global_position, -8.0)
	return _moment_id


func _pick_target() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.dead:
			continue
		var d: float = e.global_position.distance_to(player.global_position)
		if d < 10.0 and not Sight.sees(self, e):
			continue   # she only goes after what she can see (or smell, right up close)
		if stealthy():
			continue   # quiet mode: no chasing, no barking
		if d < 7.0 and (e.small or (Game.style > 0.35 and e.get("ai") in ["chase", "windup", "swing"])):
			target = e
			return
		if d < 10.0 and _bark_cd <= 0.0:
			_bark_cd = 4.0
			_bark(2.0)


## Something's close and hasn't seen you yet: a low growl, a heads-up.
func _warn_growl() -> void:
	if _growl_cd > 0.0 or target:
		return
	for z in get_tree().get_nodes_in_group("enemies"):
		if z.dead or not z.get("ai") in ["idle", "search"]:
			continue
		var d: float = z.global_position.distance_to(global_position)
		if d < 16.0 and d > 4.0:
			_growl_cd = 14.0
			Sfx.play("growl", global_position, -4.0 if stealthy() else 0.0)
			_spr._play("sniff")
			Game.toast.emit("Bella's growling - something's close")
			return
	_growl_cd = 1.0


func _sic() -> void:
	if quiet:
		quiet = false
		Game.toast.emit("Bella: back to normal")
	var t: Node3D = player.get("lock_target")
	if t == null:
		var best := 15.0
		for e in get_tree().get_nodes_in_group("enemies"):
			var d: float = e.global_position.distance_to(player.global_position)
			if not e.dead and d < best and Sight.sees(self, e):
				best = d
				t = e
	if t:
		target = t
		_sic_t = 6.0
		Sfx.play(bark_name(), global_position, 4.0)
		Game.toast.emit("Bella - get 'em!")
	else:
		Sfx.play(bark_name(), global_position, 2.0)


# ---- sniffing out loot ----------------------------------------------------------------------
var _sniff_goal: Stash
var _sniff_scan := 3.0
var _sniff_t := 0.0


func _sniffing(delta: float) -> bool:
	if target:
		_sniff_goal = null
		return false
	if _sniff_goal == null:
		_sniff_scan -= delta
		if _sniff_scan > 0.0:
			return false
		_sniff_scan = 4.0
		var best: Stash = null
		var bd := 26.0 if Game.has_skill("good_girl") else 15.0
		for st in get_tree().get_nodes_in_group("stash"):
			if st.opened or st.sniffed or not (st.hidden or st.goodies) or not st.has_loot():
				continue
			var d: float = st.global_position.distance_to(global_position)
			if st.hidden:
				d -= 4.0   # hidden stuff is her specialty
			if d < bd and player.global_position.distance_to(st.global_position) < (27.0 if Game.has_skill("good_girl") else 16.0):
				bd = d; best = st
		if best == null:
			return false
		_sniff_goal = best
		_sniff_t = 0.0
		Sfx.play("sniff", global_position, -4.0)
	if not is_instance_valid(_sniff_goal) or player.global_position.distance_to(global_position) > 20.0:
		if is_instance_valid(_sniff_goal):
			_sniff_goal.sniffed = true   # you walked off: forget it and come along
		_sniff_goal = null
		_stuck_t = 0.0
		return false
	var to := _sniff_goal.global_position - global_position; to.y = 0
	if to.length() > 0.7 and _sniff_t < 0.01:
		var d := to.normalized()
		_yaw = lerp_angle(_yaw, atan2(-d.x, -d.z), 1.0 - exp(-10.0 * delta))
		velocity.x = d.x * 5.0; velocity.z = d.z * 5.0
		if is_on_wall() and is_on_floor():
			velocity.y = 5.0
		_spr._play("run")
		var was := global_position
		move_and_slide()
		var moved := Vector2(global_position.x - was.x, global_position.z - was.z).length() / maxf(delta, 0.001)
		_stuck_t = _stuck_t + delta if moved < 0.6 else 0.0   # pressed against a wall it can't get through
		_spr.rotation.y = _yaw
		if _stuck_t > 2.0:
			_stuck_t = 0.0
			_sniff_goal.sniffed = true
			_sniff_goal = null
		_vis.rotation.y = _yaw
		return true   # already moved this frame
	else:
		velocity.x = 0.0; velocity.z = 0.0
		_sniff_t += delta
		if _sniff_t < 2.4:   # nose down, snuffling
			_spr._play("sniff")
			_spr.position.y = -absf(sin(_t * 7.0)) * 0.04
			_tail.rotation.y = sin(_t * 18.0) * 0.7
			if fmod(_sniff_t, 0.8) < delta:
				Sfx.play("sniff", global_position, -6.0)
		else:
			_spr.position.y = 0.0
			_spr._play("bark")
			Sfx.play(bark_name(), global_position, 0.0)
			_sniff_goal.reveal()
			Game.stat("sniffed", 1)
			Game.toast.emit("Bella found something!")
			var b = get_tree().current_scene.get("banter")
			if b and randf() < 0.6:
				b.say("Elijah", ["Good girl! What you got?", "Bella, you genius.", "That's my girl. Let's see."][randi() % 3])
			_sniff_goal = null
	move_and_slide()
	_vis.rotation.y = _yaw
	_spr.rotation.y = _yaw
	return true
