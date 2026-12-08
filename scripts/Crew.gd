class_name Crew
extends CharacterBody3D
## A crew member. Waits where you find them; talk to them (E) and they join,
## follow you in formation and fight beside you. G = hold position / follow.
## If they go down, help them up (E) or they get back up on their own.

const PEOPLE := {
	"jordan": {"name": "Jordan", "role": "tank", "dmg": 20.0, "cd": 0.9, "hp": 120.0, "lines": []},
	"anna": {"name": "Anna", "role": "zapper", "dmg": 9.0, "cd": 1.2, "hp": 80.0, "lines": []},
	"ray": {"name": "Ray", "role": "camp", "dmg": 0.0, "cd": 9.0, "hp": 130.0, "lines": []},
	"mina": {"name": "Mina", "role": "zapper", "dmg": 16.0, "cd": 0.8, "hp": 90.0,
		"lines": ["Mina: Whoa whoa - don't shoot! It's me!",
			"Mina: Elijah! You made it out. And you brought Bella!",
			"Mina: Station's picked clean, but I found my uncle's old hunting rifle. No sign of Jordan or Anna yet.",
			"Mina: Ray needs radio parts? I know exactly what to pull. Let's go - I've got your back."]},
}
const SLOTS := [Vector2(-1.7, 2.0), Vector2(1.7, 2.2), Vector2(-2.6, 3.8), Vector2(2.6, 3.9)]

var id := "ray"
var info: Dictionary
var recruited := false
var down := false
var hp := 100.0
var max_hp := 100.0
var rig: SpriteRig
var target: Node3D
var slot := 0
var player: Player
var hold_pos := Vector3.ZERO
var _t := 0.0
var _st := 0.0
var _cd := 0.0
var _swing := -1.0
var _swing_kind := "jab"
var _yaw := 0.0
var _down_t := 0.0
var _hurt := 0.0
var _hurtbox: Area3D
var _tag: Label3D


var _stuck_t := 0.0
var _prog_t := 0.0        # how long we've wanted to move without actually getting anywhere
var _prog_at := Vector3.ZERO
var focus_target: Node3D        # "take that one out" order
var job := "follow"             # follow / guard (a post on the camp fence) / scavenge (out on a supply run)
var _job_t := 0.0
const POSTS := {"jordan": 0.9, "anna": 2.3, "mina": 4.2}   # where on the fence each one stands (angle round camp)
var _task_pos := Vector3.INF
var _task_t := 0.0
var _task_cb: Callable
var _task_go := 0.0


## Walk over to `pos`, crouch and work on it for `secs` (hotwire, cut an alarm, search a car), then run `cb`.
func do_task(pos: Vector3, secs: float, cb: Callable) -> void:
	_task_pos = pos
	_task_t = secs
	_task_cb = cb
	_task_go = 0.0
	target = null
	if global_position.distance_to(pos) > 25.0:   # too far to walk in time: catch up off-screen
		global_position = pos + Vector3(1.2, 0.3, 1.2)


func busy_task() -> bool:
	return _task_pos != Vector3.INF


func _ready() -> void:
	info = PEOPLE[id]
	add_to_group("crew")
	add_to_group("interact")
	collision_layer = 0
	collision_mask = 1
	max_hp = info["hp"]
	hp = max_hp
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new(); cap.radius = 0.3; cap.height = 1.7
	cs.shape = cap; cs.position.y = 0.85
	add_child(cs)
	_hurtbox = Area3D.new()
	_hurtbox.collision_layer = 0; _hurtbox.collision_mask = 0; _hurtbox.monitoring = false
	var hs := CollisionShape3D.new(); var hc := CapsuleShape3D.new(); hc.radius = 0.4; hc.height = 1.7
	hs.shape = hc; hs.position.y = 0.85
	_hurtbox.add_child(hs)
	add_child(_hurtbox)
	rig = SpriteRig.new()
	add_child(rig)
	rig.build({"sprite": id})
	_tag = Label3D.new()
	_tag.text = info["name"]
	_tag.font_size = 40; _tag.outline_size = 10
	_tag.modulate = Color("ffe6a8"); _tag.outline_modulate = Color("201008")
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.no_depth_test = true
	_tag.pixel_size = 0.01
	_tag.position.y = 2.25
	add_child(_tag)
	hold_pos = global_position


func prompt() -> String:
	if info["role"] == "camp":
		return "E  Talk to " + info["name"]
	if not recruited:
		return "E  Talk to " + info["name"]
	if down:
		return "E  Help %s up" % info["name"]
	if _in_camp(player.global_position if player else global_position):
		return "E  Give %s a job  (now: %s)" % [info["name"], {"follow": "with you", "guard": "guarding camp", "scavenge": "out scavenging"}[job]]
	return ""


func _in_camp(p: Vector3) -> bool:
	var w := get_tree().current_scene
	return Vector2(p.x, p.z).length() < 17.5 and w and w.get("quest") != null and int(w.get("quest")) >= 0


func _give_job() -> void:
	ChoiceMenu.ask(get_tree(), info["name"], ["Come with me", "Guard the camp - watch the fence", "Go scavenging - back in about 2 minutes", "Never mind"], _job_picked)


func _job_picked(i: int) -> void:
	if i == 0:
		job = "follow"
		Game.toast.emit("%s: Right behind you." % info["name"])
	elif i == 1:
		job = "guard"
		var a: float = POSTS.get(id, 1.5)
		hold_pos = Vector3(cos(a) * 15.5, global_position.y, sin(a) * 15.5)
		Game.toast.emit("%s: I got the fence. Nothing's getting in." % info["name"])
	elif i == 2:
		_leave_scavenging()


## Out on a supply run: gone for a while, then walks back in through the gate with whatever they found.
func _leave_scavenging() -> void:
	job = "scavenge"
	_job_t = randf_range(100.0, 140.0)
	Game.toast.emit("%s heads out to scavenge. Back in a couple minutes." % info["name"])
	visible = false
	_hurtbox.collision_layer = 0
	remove_from_group("allies")
	target = null
	Game.journal_note("%s went out on a supply run." % info["name"])


func _back_from_scavenging() -> void:
	job = "follow"
	visible = true
	_hurtbox.collision_layer = 8
	add_to_group("allies")
	var gate := Vector3(0, 0, 16.0)
	var w := get_tree().current_scene
	global_position = Vector3(gate.x, (w.height_at(gate.x, gate.z) if w and w.has_method("height_at") else 0.0) + 0.5, gate.z)
	velocity = Vector3.ZERO
	var pool := ["scrap", "scrap", "ammo", "fruit", "water", "bandage", "bottle", "battery", "firecracker", "smoke", "rifle", "shells"]
	var got := {}
	for k in randi_range(3, 6):
		var it: String = pool[randi() % pool.size()]
		var n := randi_range(4, 10) if it in ["ammo", "scrap"] else 1
		got[it] = int(got.get(it, 0)) + n
		Game.inventory[it] = Game.count(it) + n
	var parts: Array = []
	for k in got:
		parts.append("%d %s" % [got[k], Game.ITEM_NAMES.get(k, k)])
	var hurt := randf() < 0.2
	if hurt:
		hp = max_hp * 0.45
	Game.toast.emit("%s is back%s  +%s" % [info["name"], " - limping, but okay" if hurt else "!", ", ".join(parts)])
	Game.journal_note("%s came back from a run with %s%s." % [info["name"], ", ".join(parts), " (got hurt)" if hurt else ""])
	Game.stat("runs", 1)


func interact(_p: Node) -> void:
	if info["role"] == "camp":
		var hud0 := get_tree().get_first_node_in_group("hud")
		var w := get_tree().current_scene
		if hud0 and w and w.has_method("ray_talk"):
			var r: Array = w.ray_talk()
			hud0.dialogue(r[0], r[1])
		return
	if not recruited:
		var hud := get_tree().get_first_node_in_group("hud")
		if hud:
			hud.dialogue(info["lines"], _join)
		else:
			_join()
	elif down:
		_get_up(0.6)
	elif _in_camp(player.global_position if player else global_position):
		_give_job()


## Already with you when the game starts (the escape from school): no toast, no sound.
func start_joined() -> void:
	recruited = true
	Game.recruited[id] = true
	slot = Game.recruited.size() - 1
	add_to_group("allies")
	_hurtbox.collision_layer = 8
	_tag.modulate = Color("a8ffcf")


func _join() -> void:
	recruited = true
	Game.recruited[id] = true
	slot = Game.recruited.size() - 1
	add_to_group("allies")
	_hurtbox.collision_layer = 8
	_tag.modulate = Color("a8ffcf")
	Game.toast.emit("%s joined the crew" % info["name"])
	Sfx.play("clear", global_position, -6.0)


func take_hit(damage: float, knock: Vector3, _from: Node = null, _unblockable := false) -> void:
	if down or not recruited:
		return
	hp -= damage * 0.75
	_hurt = 0.25
	velocity += knock * 0.6
	Sfx.play("hurt", global_position, -8.0)
	if hp <= 0.0:
		hp = 0.0
		down = true
		_down_t = 0.0
		target = null
		Game.toast.emit("%s is down! (E to help them up)" % info["name"])
		var tw := create_tween()
		tw.tween_property(rig, "rotation:x", 1.35, 0.4)


func _get_up(frac: float) -> void:
	down = false
	hp = max_hp * frac
	var tw := create_tween()
	tw.tween_property(rig, "rotation:x", 0.0, 0.4)
	Game.toast.emit("%s is back up" % info["name"])


func _physics_process(delta: float) -> void:
	_t += delta
	_st += delta
	_cd -= delta
	_hurt = maxf(_hurt - delta, 0.0)
	if player == null:
		player = get_tree().get_first_node_in_group("player") as Player
		return
	if job == "scavenge":
		_job_t -= delta
		if _job_t <= 0.0:
			_back_from_scavenging()
		return
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	var want := Vector3.ZERO
	var speed := 0.0
	var dp := player.global_position - global_position
	if not recruited:
		if Vector2(dp.x, dp.z).length() < 8.0:
			_face(dp, delta)
			rig.pose_locomotion(_t, 0.0, false, false)
			if rig.has_anim("wave"):
				rig._play("wave")   # waving you over
			elif rig.has_anim("talk"):
				rig._play("talk")
		else:
			rig.pose_locomotion(_t, 0.0, false, true)
	elif down:
		_down_t += delta
		if _down_t > 15.0:
			_get_up(0.4)
	else:
		hp = minf(hp + (6.0 if target == null else 0.0) * delta, max_hp)
		_choose_target()
		if target:
			var dt := target.global_position - global_position
			dt.y = 0
			var reach := 14.0 if info["role"] == "zapper" else 1.5
			_face(dt, delta)
			if dt.length() > reach:
				want = dt.normalized()
				speed = 6.5
			elif _cd <= 0.0 and _swing < 0.0:
				_swing = 0.0
				_swing_kind = "cross" if _swing_kind == "jab" else "jab"
				if info["role"] == "tank":
					_swing_kind = "hook"
		elif busy_task():
			var dt2 := _task_pos - global_position
			dt2.y = 0
			_task_go += delta
			if dt2.length() > 0.8 and _task_go < 12.0:
				want = dt2.normalized()
				speed = clampf(dt2.length() * 2.0, 2.5, 7.0)
				_face(dt2, delta)
			else:
				_task_t -= delta
				if _task_t <= 0.0:
					var cb := _task_cb
					_task_pos = Vector3.INF
					_task_cb = Callable()
					if cb.is_valid():
						cb.call()
		else:
			var goal: Vector3 = hold_pos
			if not Game.crew_hold and job != "guard":
				var f := player.facing_vec()
				var r := f.cross(Vector3.UP)
				var s: Vector2 = SLOTS[slot % SLOTS.size()]
				goal = player.global_position - f * s.y + r * s.x
			var dg := goal - global_position
			dg.y = 0
			if dg.length() > 0.7:
				want = dg.normalized()
				speed = clampf(dg.length() * 2.0, 2.0, 8.0)
				_face(dg, delta)
			elif job == "guard":
				_face(Vector3(hold_pos.x, 0, hold_pos.z), delta)   # facing out over the fence
			elif Vector2(dp.x, dp.z).length() > 0.1 and not Game.crew_hold and not (id == "anna" and _idle_t > 9.0):
				_face(player.facing_vec(), delta)
			if dp.length() > 40.0 and not Game.crew_hold and job != "guard":
				global_position = Sight.safe_spot(player, player.global_position, player.global_position - player.facing_vec() * 2.0)
				velocity = Vector3.ZERO
	# you crouch, they crouch: everyone sneaks together (unless they're already fighting)
	var sneak: bool = recruited and not down and player.get("crouched") and target == null
	if sneak:
		speed = minf(speed, 2.8)
	velocity.x = move_toward(velocity.x, want.x * speed, 30.0 * delta)
	velocity.z = move_toward(velocity.z, want.z * speed, 30.0 * delta)
	rig.scale.y = move_toward(rig.scale.y, 0.74 if sneak else 1.0, delta * 3.0)
	# only hop when actually stuck on something for a moment (slopes and bumping into you don't count)
	var moving := Vector2(velocity.x, velocity.z).length()
	if is_on_wall() and is_on_floor() and speed > 2.0 and moving < 0.8:
		_stuck_t += delta
	else:
		_stuck_t = 0.0
	if _stuck_t > 0.4:
		_stuck_t = 0.0
		velocity.y = 6.5
	move_and_slide()
	# really stuck (wedged behind a fence, a car, a house corner): after a few seconds of trying and
	# not getting anywhere, catch up to a clear spot near Elijah instead of running into the wall forever
	if recruited and not down and speed > 1.5 and target == null and not busy_task() and not Game.crew_hold and job != "guard":
		_prog_t += delta
		if _prog_t > 3.5:
			var moved := Vector2(global_position.x - _prog_at.x, global_position.z - _prog_at.z).length()
			if moved < 1.5 and Vector2(dp.x, dp.z).length() > 4.0:
				global_position = Sight.safe_spot(player, player.global_position, player.global_position - player.facing_vec() * 2.0)
				velocity = Vector3.ZERO
			_prog_t = 0.0
			_prog_at = global_position
	else:
		_prog_t = 0.0
		_prog_at = global_position
	if global_position.y < -30.0:
		global_position = Sight.safe_spot(player, player.global_position, player.global_position - player.facing_vec() * 1.5)
	# animation
	if recruited and not down:
		if _swing >= 0.0:
			var dur: float = 0.55 if info["role"] != "tank" else 0.75
			_swing += delta / dur
			if info["role"] == "zapper":
				if not rig._drive("shoot", _swing):          # rifle up, flash and kick on the shot
					rig.pose_locomotion(_t, 0.0, true, false)
			else:
				rig.pose_attack(_swing_kind, _swing)
			if _swing >= 0.45 and _swing - delta / dur < 0.45:
				_strike()
			if _swing >= 1.0:
				_swing = -1.0
				_cd = float(info["cd"]) * randf_range(0.85, 1.2)
		else:
			var flat := Vector2(velocity.x, velocity.z).length()
			if busy_task() and flat < 0.5 and rig.has_anim("search"):
				rig._play("search")                           # crouched, working on it
			elif target and info["role"] == "zapper" and flat < 0.5 and rig.has_anim("aim"):
				rig._play("aim")                              # in range: rifle up, waiting for the next shot
			else:
				rig.pose_locomotion(_t, clampf(flat / 6.5, 0.0, 1.0), target != null, false)
			if not sneak:
				_idle_bits(delta, flat)
	rig.rotation.y = _yaw
	rig.apply(delta, 18.0)
	rig.flash(Color(1, 0.3, 0.3), _hurt * 2.0)
	_tag.visible = not recruited or down or Vector2(dp.x, dp.z).length() > 14.0


## Standing around with nothing to fight: after a while everyone does their own thing.
## Jordan dances (badly), Mina fiddles with something, Anna keeps watch, looking around.
var _idle_t := 0.0
const IDLE_SAY := {
	"jordan": ["Jordan: Don't look at me. This my thinking dance. It's a whole process.", "Jordan: You see these moves? Ava taught me this one at the cookout.", "Jordan: If I'm finna die, I'm dying FRESH. Edges laid and everything."],
	"mina": ["Mina: If I had a soldering iron I could fix like half this town.", "Mina: ...This radio's almost working. Almost."],
	"anna": ["Anna: ...It's quiet. I don't like it when it's quiet.", "Anna: There's tracks in the mud over there. Lots of them."],
}


func _idle_bits(delta: float, flat: float) -> void:
	if busy_task():
		_idle_t = 0.0
		return
	if target == null and flat < 0.3 and Game.horde_idle_ok():
		_idle_t += delta
	else:
		_idle_t = 0.0
	var on := _idle_t > 9.0
	rig.dance = move_toward(rig.dance, 1.0 if on and id == "jordan" else 0.0, delta * 3.0)
	if on and id == "anna":
		_yaw += sin(_t * 0.6) * delta * 0.8        # scanning the treeline
	if on and id == "mina" and rig.has_anim("talk"):
		rig._play("talk")
	if _idle_t > 9.0 and _idle_t - delta <= 9.0 and randf() < 0.6:
		var b = get_tree().current_scene.get("banter")
		var lines: Array = IDLE_SAY.get(id, [])
		if b and not lines.is_empty():
			var ln: String = lines[randi() % lines.size()]
			b.say(ln.get_slice(":", 0), ln.get_slice(": ", 1))


func _face(d: Vector3, delta: float) -> void:
	if Vector2(d.x, d.z).length() > 0.05:
		_yaw = lerp_angle(_yaw, atan2(-d.x, -d.z), 1.0 - exp(-8.0 * delta))


func _choose_target() -> void:
	if busy_task():
		target = null
		return
	if focus_target and is_instance_valid(focus_target) and not focus_target.dead:
		target = focus_target
		return
	focus_target = null
	# sneaking: you're crouched, or you've been playing quiet. Nobody opens fire on the ones that haven't noticed us.
	var sneaky: bool = Game.style < -0.35 or Game.guts > 0.0 or bool(player.get("crouched"))
	if target and is_instance_valid(target) and not target.dead \
			and target.global_position.distance_to(hold_pos if job == "guard" else player.global_position) < (24.0 if job == "guard" else 16.0) and Sight.sees(self, target) \
			and not (sneaky and not target.get("ai") in ["chase", "windup", "swing", "scream"]):
		return
	target = null
	var range_from := hold_pos if (Game.crew_hold or job == "guard") else player.global_position
	var reach := (16.0 if job == "guard" else (9.0 if Game.crew_hold else 12.0)) * (1.6 if info["role"] == "zapper" else 1.0)
	var best := INF
	var taken := {}
	for c in get_tree().get_nodes_in_group("crew"):
		if c != self and c.target:
			taken[c.target] = true
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.dead:
			continue
		var d: float = e.global_position.distance_to(range_from)
		if d > reach * (1.35 if Game.style > 0.35 else 1.0) or not Sight.sees(self, e):
			continue   # can't shoot what she can't see
		if sneaky and not e.get("ai") in ["chase", "windup", "swing", "scream"]:
			continue   # you're sneaking: leave the ones that haven't noticed us, even close up
		var score := d + (5.0 if taken.has(e) else 0.0)
		if score < best:
			best = score
			target = e


func _strike() -> void:
	if target == null or not is_instance_valid(target) or target.dead:
		return
	var dmg: float = info["dmg"] * (1.3 if Game.has_skill("leader") else 1.0)
	var d := target.global_position - global_position
	d.y = 0
	if info["role"] == "zapper":
		_bolt(target, dmg)
		return
	if d.length() > 2.3:
		return
	target.take_hit(dmg, d.normalized() * (5.0 if info["role"] == "tank" else 2.5) + Vector3(0, 1, 0), self)
	Sfx.play("hit", global_position, -8.0)


func _bolt(t: Node3D, dmg: float) -> void:
	# rifle shot: instant hit, with a quick tracer so you can see her helping
	var from := global_position + Vector3(0, 1.35, 0)
	var end := t.global_position + Vector3(0, float(t.get("height") if t.get("height") != null else 1.6) * 0.75, 0)
	Fx.tracer(get_parent(), from, end)
	Fx.burst(get_parent(), from + (end - from).normalized() * 0.5, Color("ffe08a"), 7, 2.5)   # muzzle flash
	if rig.has_method("recoil"):
		rig.recoil()
	Sfx.play("gunshot", global_position, -9.0)
	var d := t.global_position - global_position
	d.y = 0
	t.take_hit(dmg, d.normalized() * 2.5, self)