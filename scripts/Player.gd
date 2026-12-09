class_name Player
extends CharacterBody3D
## First-person Elijah: walk / sprint / jump, mouse + stick + touch look, guns with real recoil,
## headshots, reloads, and a shove for when they get too close.

enum S { NORMAL, DEAD }

const WALK := 5.0
const SPRINT := 8.0
const JOG := 6.4      # phones: stick all the way forward (no stamina)
const ACCEL := 45.0
const AIR_ACCEL := 10.0
const JUMP_V := 7.2
const GRAVITY := 22.0
const MOUSE_SENS := 0.0024
const PAD_SENS := 3.2
const EYE := 1.62

## dmg per pellet, seconds between shots, mag size, reload time, spread (rad), pellets, view kick
const GUNS := {
	"pistol": {"name": "Pistol", "dmg": 30.0, "head": 2.5, "rate": 0.2, "mag": 12, "reload": 1.1, "spread": 0.01,
		"pellets": 1, "kick": 0.03, "sfx": "gunshot", "ammo": "ammo"},
	"shotgun": {"name": "Shotgun", "dmg": 16.0, "head": 1.6, "falloff": true, "rate": 0.75, "mag": 6, "reload": 2.2, "spread": 0.065,
		"pellets": 8, "kick": 0.085, "sfx": "shotgun", "ammo": "shells"},
	"ar": {"name": "AR", "dmg": 18.0, "head": 2.0, "rate": 0.095, "mag": 30, "reload": 1.8, "spread": 0.018,
		"pellets": 1, "kick": 0.016, "sfx": "rifle_shot", "ammo": "rifle"},
}
const ORDER := ["pistol", "shotgun", "ar"]
## Melee weapons you find in houses. Without one, V is a shove.
const MELEE := {
	"bat": {"name": "Baseball bat", "dmg": 40.0, "knock": 13.0, "cd": 0.6, "reach": 1.35, "uses": 35},
	"crowbar": {"name": "Crowbar", "dmg": 48.0, "knock": 9.0, "cd": 0.55, "reach": 1.25, "uses": 70},
	"machete": {"name": "Machete", "dmg": 60.0, "knock": 5.0, "cd": 0.5, "reach": 1.3, "uses": 45},
	"knife": {"name": "Knife", "dmg": 34.0, "knock": 3.0, "cd": 0.32, "reach": 1.1, "uses": 80},
}

signal fired(gun: String)
signal hit_marker(headshot: bool, kill: bool)

var state := S.NORMAL
var head: Node3D
var cam: Camera3D
var yaw := 0.0
var pitch := 0.0
var spawn_point := Vector3.ZERO
var focus: Node3D = null
var lock_target: Node3D = null      # HUD / Bella compat (unused in first person)
var rally := 0.0
var hit_streak := 0
var crit_hit := false
var gun := "pistol"
var owned := {"pistol": true, "shotgun": false, "ar": false}
var unarmed := false
var melee_id := ""            # "" = bare-handed shove
var mag := {"pistol": 12, "shotgun": 6, "ar": 30}
var reload_t := 0.0
## A hands-busy action shown on the viewmodel: "eat", "bandage", "kick", "vault". act_p goes 0 -> 1.
var act := ""
var act_p := 0.0
var _act_len := 1.0
var _act_done: Callable
var winded := 0.0          # > 0: out of breath after a long sprint (heavier sway, panting)
var _run_time := 0.0
var _breath_cd := 0.0
var reload_kind := ""      # "shell" while the shotgun takes one shell at a time
var aiming := false
var sprinting := false
var crouched := false
var _turn_left := 0.0
var leg_hit := 0.0        # damage the current shot did to the legs (zombies drop and crawl)
var holstered := false    # gun put away: fire swings your melee weapon (or fists), and you move quieter
var noise := 0.0          # how far away a zombie can hear you right now (m)
var _eye_y := EYE
var stealth: Stealth
var hidden_in: Node3D = null   # a closet you're hiding in
var in_car: Node = null        # a Drive while you're behind the wheel
var _spike_hold := -1.0         # controller: tap Create = spikes, hold = campfire
var fired_t := 0.0              # seconds since the last gunshot (the guts disguise doesn't survive that)
var speed01 := 0.0                   # 0..1 how fast we move (viewmodel bob)

var _cd := 0.0
var _invuln := 0.0
var _shake := 0.0
var _recoil := 0.0
var _coyote := 0.0
var _jump_buf := 0.0
var _streak_t := 0.0
var _melee_cd := 0.0
var _step_t := 0.0
var _aim_toggled := false


## Controller / touch aim assist: a gentle sideways nudge toward a zombie near the crosshair.
## It never pulls the aim up or down, so you can go for the head (or the legs) yourself.
func _aim_assist(delta: float) -> void:
	if Game.setting("aim_assist", 1.0) < 0.5 or Game.input_mode == "kb":
		return
	var best: Node3D = null
	var best_a := 0.05      # only enemies right near the crosshair
	var fwd := forward()
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.dead:
			continue
		var d: Vector3 = e.global_position + Vector3(0, e.height * 0.85, 0) - cam.global_position
		if d.length() > 35.0:
			continue
		var a := fwd.angle_to(d.normalized())
		if a < best_a:
			best_a = a
			best = e
	if best == null:
		return
	var tp: Vector3 = best.global_position - cam.global_position
	var want_yaw := atan2(-tp.x, -tp.z)
	var k := (1.2 if aiming else 0.45) * delta * Game.setting("aim_assist", 1.0)   # a gentle nudge, not a lock-on
	yaw = lerp_angle(yaw, want_yaw, k)


## Walk up curbs, porch steps and the van floor without jumping (anything under ~45 cm).
func _step_up(flat_vel: Vector3) -> void:
	if not is_on_floor() or not is_on_wall() or flat_vel.length() < 0.5:
		return
	var dir := flat_vel.normalized()
	if dir.dot(get_wall_normal()) > -0.3:
		return   # not walking into it
	var up := Vector3(0, 0.45, 0)
	if test_move(global_transform, up):
		return   # something above us
	if test_move(global_transform.translated(up), dir * 0.25):
		return   # too tall - it's a wall, not a step
	global_position += up + dir * 0.12
	velocity.y = 0.0


func _ready() -> void:
	add_to_group("player")
	add_to_group("camera")           # touch controls send look drags here
	collision_layer = 2
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new(); cap.radius = 0.35; cap.height = 1.75
	cs.shape = cap; cs.position = Vector3(0, 0.875, 0)
	add_child(cs)
	var hurt := Area3D.new()
	hurt.name = "Hurtbox"
	hurt.collision_layer = 8; hurt.collision_mask = 0; hurt.monitoring = false
	var hs := CollisionShape3D.new(); var hc := CapsuleShape3D.new(); hc.radius = 0.45; hc.height = 1.75
	hs.shape = hc; hs.position = Vector3(0, 0.875, 0)
	hurt.add_child(hs); add_child(hurt)
	head = Node3D.new()
	head.position.y = EYE
	add_child(head)
	cam = Camera3D.new()
	cam.fov = 78.0
	cam.near = 0.05
	cam.far = 400.0
	head.add_child(cam)
	cam.current = true
	spawn_point = global_position
	stealth = load("res://scripts/Stealth.gd").new()
	add_child(stealth)


func facing_vec() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func forward() -> Vector3:
	return -cam.global_basis.z


var _mlight: OmniLight3D
var land_dip := 0.0          # 0..1 just after landing (camera and gun dip, then spring back)
var _bob_ph := 0.0
var _lean := 0.0
var _was_floor := true
var _air_vy := 0.0

## Head bob in step with your feet, a dip when you land, a slight lean into strafes.
## Scaled by the Camera shake setting, so turning that down calms all of it.
func _cam_feel(delta: float) -> void:
	var k := Game.setting("shake", 1.0)
	var on := is_on_floor()
	if not on:
		_air_vy = minf(velocity.y, _air_vy) if not _was_floor else velocity.y
	elif not _was_floor and _air_vy < -3.5:
		land_dip = clampf(-_air_vy / 12.0, 0.25, 1.0)
		_air_vy = 0.0
	_was_floor = on
	land_dip = move_toward(land_dip, 0.0, delta * 2.6)
	var hv := Vector2(velocity.x, velocity.z).length()
	if on:
		_bob_ph += delta * hv * 1.85
	var bk := clampf(hv / 6.0, 0.0, 1.0) * k * (0.35 if aiming else 1.0)
	var dip := sin(land_dip * PI) * 0.11 * k
	cam.position = Vector3(cos(_bob_ph) * 0.022 * bk, -absf(sin(_bob_ph)) * 0.032 * bk - dip, 0.0)
	var side := Input.get_axis("move_left", "move_right") if not Game.busy else 0.0
	_lean = lerpf(_lean, -side * (0.03 if sprinting else 0.018) * k, 1.0 - exp(-6.0 * delta))
	cam.rotation.z = _lean + sin(_bob_ph) * 0.004 * bk

var _slow_cd := 0.0

## The muzzle flash lights up the room for a blink.
func _flash_light(e: float) -> void:
	if _mlight == null:
		_mlight = OmniLight3D.new()
		_mlight.light_color = Color("ffc070"); _mlight.omni_range = 9.0; _mlight.light_energy = 0.0
		_mlight.position = Vector3(0.15, -0.1, -0.9)
		cam.add_child(_mlight)
	_mlight.light_energy = e
	_mlight.visible = true
	var tw := _mlight.create_tween()
	tw.tween_property(_mlight, "light_energy", 0.0, 0.07)
	tw.tween_callback(func(): _mlight.visible = false)


## A beat of slow motion on a headshot kill (not too often, and never in menus).
func slowmo(scale := 0.3, secs := 0.22) -> void:
	if _slow_cd > 0.0 or Game.busy or get_tree().paused or Game.setting("slowmo", 1.0) < 0.5:
		return
	_slow_cd = 7.0
	Engine.time_scale = scale
	get_tree().create_timer(secs, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount * Game.setting("shake", 1.0))


# ---- look -----------------------------------------------------------------------------------
func _unhandled_input(e: InputEvent) -> void:
	if state == S.DEAD or Game.busy:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var k := 0.55 if aiming else 1.0
		k *= Game.setting("sens", 1.0)
		yaw -= e.relative.x * MOUSE_SENS * k
		pitch = clampf(pitch - e.relative.y * MOUSE_SENS * k * Game.inv_y(), -1.45, 1.45)


## Called by the touch controls with the finger's movement in pixels.
func touch_look(rel: Vector2) -> void:
	var k := (0.6 if aiming else 1.0) * Game.setting("sens", 1.0)
	yaw -= rel.x * 0.0055 * k
	pitch = clampf(pitch - rel.y * 0.0045 * k * Game.inv_y(), -1.45, 1.45)


# ---- main loop ------------------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	_cd = maxf(_cd - delta, 0.0)
	_invuln = maxf(_invuln - delta, 0.0)
	_melee_cd = maxf(_melee_cd - delta, 0.0)
	_jump_buf = maxf(_jump_buf - delta, 0.0)
	_coyote = 0.12 if is_on_floor() else maxf(_coyote - delta, 0.0)
	_streak_t -= delta
	if _streak_t <= 0.0:
		hit_streak = 0
	if in_car:
		velocity = Vector3.ZERO
		return
	if state == S.DEAD:
		velocity.x = move_toward(velocity.x, 0, 20 * delta)
		velocity.z = move_toward(velocity.z, 0, 20 * delta)
		velocity.y -= GRAVITY * delta
		move_and_slide()
		return
	# gamepad look
	var pad := Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	if pad.length() > 0.12:
		var k := (0.5 if aiming else 1.0) * PAD_SENS * delta * Game.setting("sens", 1.0)
		yaw -= pad.x * absf(pad.x) * k * 1.3
		pitch = clampf(pitch - pad.y * absf(pad.y) * k * Game.inv_y(), -1.45, 1.45)
	fired_t += delta
	if hidden_in:
		_hidden_tick(delta)
		return
	_aim_assist(delta)
	_find_focus()
	_tick_orders(delta)
	var free := not Game.busy
	# move
	var v := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if free else Vector2.ZERO
	var dir := Vector3(v.x, 0, v.y).rotated(Vector3.UP, yaw)
	sprinting = free and Input.is_action_pressed("sprint") and v.y < -0.3 and not aiming and reload_t <= 0.0
	if free and Input.is_action_just_pressed("quick_turn") and state == S.NORMAL:
		_turn_left = PI   # spin around to check behind you
	if _turn_left > 0.0:
		var st := minf(_turn_left, delta * 14.0)
		yaw += st
		_turn_left -= st
	if free and Input.is_action_just_pressed("crouch"):
		crouched = not crouched
		Sfx.ui("pickup", -14.0)
	if sprinting or not is_on_floor():
		crouched = false if sprinting else crouched
	var jogging: bool = free and Game.jog and not sprinting and not aiming and v.y < -0.3 and not crouched
	var spd := (SPRINT if sprinting else (JOG if jogging else WALK)) * (0.55 if aiming else 1.0) * (0.5 if crouched else 1.0)
	_eye_y = lerpf(_eye_y, EYE - (0.6 if crouched else 0.0), 1.0 - exp(-10.0 * delta))
	if state == S.NORMAL:
		head.position.y = _eye_y
	# noise: how far a zombie can hear your feet
	var fl := Vector2(velocity.x, velocity.z).length()
	noise = 0.0 if fl < 0.5 else (2.0 if crouched else (16.0 if sprinting else (10.0 if jogging else 6.5)))
	if fl >= 0.5 and crouched:
		Game.push_style(-0.008 * delta * 10.0)
	else:
		Game.style = move_toward(Game.style, 0.0, delta * 0.004)
	if fl >= 0.5 and not holstered and not unarmed:
		noise += 1.0 if crouched else 2.5   # the gun and gear rattle
	if Game.raining > 0.5:
		noise *= 0.6   # the rain covers your footsteps
	if Game.has_skill("soft_steps"):
		noise *= 0.6
	var acc := ACCEL if is_on_floor() else AIR_ACCEL
	velocity.x = move_toward(velocity.x, dir.x * spd, acc * delta)
	velocity.z = move_toward(velocity.z, dir.z * spd, acc * delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	if free and Input.is_action_just_pressed("jump"):
		_jump_buf = 0.12
	if _jump_buf > 0.0 and is_on_floor() and _try_vault():
		_jump_buf = 0.0
	if _jump_buf > 0.0 and _coyote > 0.0:
		velocity.y = JUMP_V
		_jump_buf = 0.0
		_coyote = 0.0
	velocity.y = maxf(velocity.y, -40.0)
	var pre_vel := velocity
	move_and_slide()
	_step_up(Vector3(pre_vel.x, 0, pre_vel.z))
	if global_position.y < -30.0:
		global_position = spawn_point + Vector3(0, 2, 0)
		velocity = Vector3.ZERO
	var flat := Vector2(velocity.x, velocity.z).length()
	speed01 = clampf(flat / SPRINT, 0.0, 1.0) if is_on_floor() else 0.0
	if is_on_floor() and flat > 1.0:
		_step_t += delta * flat
		if _step_t > 2.4:
			_step_t = 0.0
			var fc := get_last_slide_collision()
			var surf := stealth.surface(fc.get_collider() as Node if fc else null)
			Sfx.ui(surf, (-20.0 if crouched else -14.0) if flat < 6.0 else -10.0)
	# guns
	if Game.setting("toggle_aim", 0.0) > 0.5:
		if free and Input.is_action_just_pressed("aim"):
			_aim_toggled = not _aim_toggled
		aiming = free and _aim_toggled and not sprinting and not holstered
	else:
		aiming = free and Input.is_action_pressed("aim") and not sprinting and not holstered
	_tick_act(delta)
	if act == "vault":
		velocity = Vector3.ZERO
	# out of breath after a long sprint: panting, heavier sway for a few seconds
	_run_time = _run_time + delta if sprinting else maxf(_run_time - delta * 0.5, 0.0)
	if _run_time > 7.0 and not sprinting:
		winded = 4.0
		_run_time = 0.0
	winded = maxf(winded - delta, 0.0)
	_breath_cd -= delta
	if winded > 0.0 and _breath_cd <= 0.0:
		_breath_cd = 0.9
		Sfx.ui("breath", -10.0 - (4.0 - winded) * 2.0)
	if gun != "shotgun" and int(Game.supp.get(gun, 0)) <= 0 and Game.count("suppressor") > 0:
		Game.inventory["suppressor"] = Game.count("suppressor") - 1
		Game.supp[gun] = 160 if Game.has_skill("ghost") else 80
		Sfx.play("reload", global_position, -6.0)
		Game.toast.emit("Suppressor screwed onto the %s - quiet shots (80)" % GUNS[gun]["name"].to_lower())
	if reload_t > 0.0:
		reload_t -= delta
		if reload_t <= 0.0:
			_finish_reload()
		elif reload_kind == "shell" and Input.is_action_just_pressed("fire") and mag[gun] > 0:
			reload_t = 0.0      # stop loading shells, shoot now
			reload_kind = ""
	if unarmed:   # the normal school day: no gun, just walking and talking
		aiming = false
		if free and Input.is_action_just_pressed("interact") and focus:
			focus.interact(self)
	elif free and Game.building:
		if Input.is_action_just_pressed("interact") and focus:
			focus.interact(self)
	elif free:
		var g: Dictionary = GUNS[gun]
		if holstered:
			if Input.is_action_pressed("fire") and _melee_cd <= 0.0 and act == "":
				if not _try_takedown():
					_shove()
		elif Input.is_action_pressed("fire") and _cd <= 0.0 and reload_t <= 0.0 and act == "":
			if mag[gun] > 0:
				_fire()
			elif Input.is_action_just_pressed("fire"):
				Sfx.play("dryfire", global_position, -6.0)
				if Game.count(g["ammo"]) > 0:
					_start_reload()
				else:
					Game.toast.emit("Out of ammo - punch (V) or run!")
		if Input.is_action_just_pressed("reload"):
			if holstered:
				stealth.throw()   # gun's away: R1 throws a bottle / rock
			else:
				_start_reload()
		if Input.is_action_just_pressed("swap"):
			swap_next()
		if Input.is_action_just_pressed("melee") and _melee_cd <= 0.0 and act == "" and _try_takedown():
			pass   # sneaked up on one: PUNCH does the silent takedown
		elif Input.is_action_just_pressed("melee") and _melee_cd <= 0.0:
			_shove()
		if Input.is_action_just_pressed("heal"):
			_eat()
		elif Input.is_action_just_pressed("bandage"):
			_bandage()
		elif Input.is_action_just_pressed("interact") and focus:
			focus.interact(self)
		elif Input.is_action_just_pressed("crew") and not Game.recruited.is_empty():
			_order_t = 0.0
		elif Input.is_action_just_pressed("place_spikes"):
			if Game.input_mode == "pad":
				_spike_hold = 0.0
			else:
				_place("spikes")
		elif Input.is_action_just_pressed("place_fire"):
			_place("campfire")
	if _spike_hold >= 0.0:
		_spike_hold += delta
		if _spike_hold > 0.55:
			_spike_hold = -1.0
			var bm = get_tree().current_scene.get("build")
			if bm:
				bm.toggle()     # hold Create: build mode
		elif not Input.is_action_pressed("place_spikes"):
			_spike_hold = -1.0
			_place("spikes")
	# camera: look + recoil + shake + aim zoom
	_recoil = move_toward(_recoil, 0.0, delta * 0.35)
	_shake = maxf(_shake - delta * 1.6, 0.0)
	_slow_cd -= delta
	rotation.y = yaw
	var sh := _shake * _shake
	head.rotation = Vector3(pitch + _recoil + randf_range(-1, 1) * sh * 0.05, randf_range(-1, 1) * sh * 0.05, 0)
	cam.fov = lerpf(cam.fov, 58.0 if aiming else (84.0 if sprinting else 78.0), 1.0 - exp(-12.0 * delta))
	_cam_feel(delta)


# ---- shooting -------------------------------------------------------------------------------
func _fire() -> void:
	var g: Dictionary = GUNS[gun]
	mag[gun] -= 1
	fired_t = 0.0
	Game.push_style(0.06)
	_cd = g["rate"]
	var sup: bool = gun != "shotgun" and int(Game.supp.get(gun, 0)) > 0
	var kills := 0
	var any_head := false
	var any_hit := false
	var hit_targets := {}
	var spread: float = g["spread"] * (0.35 if aiming else 1.0) * (1.6 if speed01 > 0.5 else 1.0) * (0.7 if Game.has_skill("steady") else 1.0) * (0.75 if Game.mods.has("grip") else 1.0)
	for i in int(g["pellets"]):
		var d := forward()
		d = d.rotated(cam.global_basis.x, randf_range(-spread, spread)).rotated(cam.global_basis.y, randf_range(-spread, spread))
		var from := cam.global_position
		var q := PhysicsRayQueryParameters3D.create(from, from + d * 120.0, 1 | 4)
		q.collide_with_areas = true
		q.exclude = [get_rid()]
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		if h.is_empty():
			continue
		var col: Object = h.collider
		if col is StaticBody3D and (col as Node).has_meta("house"):
			(col as Node).get_meta("house").shoot_door(g["dmg"], self)
			continue
		var t: Node = col.get_parent() if col is Area3D else null
		if t is Harvest:
			t = null   # bullets don't chop trees - shove (V) does
		if t and t.has_method("take_hit") and t.get("dead") != true:
			var top: float = (t as Node3D).global_position.y + float(t.get("height") if t.get("height") != null else 1.8)
			var is_head: bool = h.position.y > top - 0.42 and t.get("small") != true
			if t.get("crawling") == true and t.has_method("head_pos"):
				is_head = h.position.distance_to(t.head_pos()) < 0.42
			var is_leg: bool = h.position.y < (t as Node3D).global_position.y + 0.75 and not is_head and t.get("crawling") == false
			var dmg: float = g["dmg"] * (1.15 if Game.mods.has("hollow") else 1.0) * (float(g.get("head", 2.0)) if is_head else 1.0) * (0.85 if sup else 1.0) * (1.25 if is_head and Game.has_skill("headhunter") else 1.0)
			if g.get("falloff", false):   # shotgun: brutal up close, weak far away
				var dist: float = from.distance_to(h.position)
				dmg *= clampf(1.0 - (dist - 5.0) / 13.0 * 0.65, 0.35, 1.0)
			var push := d * (3.0 if gun == "pistol" else 1.6)
			push.y = 0.6
			# add pellets up per zombie, so one blast = one hit with one big number
			if not hit_targets.has(t):
				hit_targets[t] = [0.0, false, Vector3.ZERO, 0.0]
			hit_targets[t][0] += dmg
			hit_targets[t][1] = hit_targets[t][1] or is_head
			hit_targets[t][2] += push
			if is_leg:
				hit_targets[t][3] += dmg
			any_hit = true
			any_head = any_head or is_head
			if i < 3:
				Fx.impact(get_parent(), h.position, h.get("normal", Vector3.UP), true)
			if is_head:
				Fx.burst(get_parent(), h.position, Color("7a1a14"), 12, 3.5)
		elif i < 3:
			Fx.impact(get_parent(), h.position, h.get("normal", Vector3.UP), false)
	for t in hit_targets:
		if is_instance_valid(t) and t.get("dead") != true:
			crit_hit = hit_targets[t][1]
			leg_hit = hit_targets[t][3]
			t.take_hit(hit_targets[t][0], hit_targets[t][2], self)
			crit_hit = false
			leg_hit = 0.0
		if not is_instance_valid(t) or t.get("dead") == true:
			kills += 1
	if any_hit:
		hit_streak += 1
		_streak_t = 2.5
		Sfx.play("splat", global_position + forward() * 3.0, -8.0)
		hit_marker.emit(any_head, kills > 0)
	_flash_light(0.8 if sup else 3.2)
	if kills > 0 and any_head:
		slowmo()
	_recoil += g["kick"] * (0.5 if aiming else 1.0) * (0.8 if sup else 1.0)
	yaw += randf_range(-0.006, 0.006)
	shake((0.18 if gun == "pistol" else 0.38) * (0.5 if sup else 1.0))
	if sup:
		Sfx.ui(["suppressed", "suppressed1"][randi() % 2], -3.0)
		Game.supp[gun] = int(Game.supp[gun]) - 1
		if int(Game.supp[gun]) <= 0:
			Game.toast.emit("Suppressor's worn out" + (" - fitting your spare" if Game.count("suppressor") > 0 else " - craft another (6 scrap, 2 cloth)"))
	else:
		Sfx.ui(g["sfx"], 0.0)
	fired.emit(gun)
	loud(10.0 if sup else (42.0 if gun != "shotgun" else 55.0))
	# gunshots are loud: zombies nearby come looking even if they can't see you (a suppressor keeps it to a few metres)
	var loud: float = 5.0 if sup else (26.0 if gun != "shotgun" else 34.0)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.get("ai") == "idle" and e.global_position.distance_to(global_position) < loud:
			e.set_ai("chase")
	if mag[gun] == 0 and Game.count(g["ammo"]) > 0:
		_start_reload()


const SHELL_TIME := 0.42


## Magazine size, with the workbench's extended mags (+50%).
func mag_cap(id: String) -> int:
	var n := int(GUNS[id]["mag"])
	return int(ceil(n * 1.5)) if Game.mods.has("mag") else n


func _start_reload() -> void:
	var g: Dictionary = GUNS[gun]
	if reload_t > 0.0 or act != "" or mag[gun] >= mag_cap(gun) or Game.count(g["ammo"]) <= 0:
		return
	if gun == "shotgun":
		reload_kind = "shell"     # one shell at a time; pull the trigger to stop early
		reload_t = SHELL_TIME
	else:
		reload_kind = ""
		reload_t = g["reload"] * (0.7 if Game.has_skill("fast_reload") else 1.0) * (0.75 if Game.mods.has("loader") else 1.0)
	Sfx.play("reload", global_position, -4.0)


func _finish_reload() -> void:
	var g: Dictionary = GUNS[gun]
	if reload_kind == "shell":
		if Game.count(g["ammo"]) > 0 and mag[gun] < mag_cap(gun):
			Game.inventory[g["ammo"]] = Game.count(g["ammo"]) - 1
			mag[gun] += 1
			Sfx.play("reload", global_position, -12.0)
		Game.stats_changed.emit()
		if mag[gun] < mag_cap(gun) and Game.count(g["ammo"]) > 0 and not Input.is_action_pressed("fire"):
			reload_t = SHELL_TIME
		else:
			reload_kind = ""
			_cd = 0.25
		return
	var need: int = mag_cap(gun) - mag[gun]
	var got: int = mini(need, Game.count(g["ammo"]))
	Game.inventory[g["ammo"]] = Game.count(g["ammo"]) - got
	mag[gun] += got
	Game.stats_changed.emit()


## Start a hands-busy action; `done` runs when it finishes (food eaten, bandage tied).
func begin_act(id: String, secs: float, done := Callable()) -> bool:
	if act != "":
		return false
	act = id
	act_p = 0.0
	_act_len = secs
	_act_done = done
	reload_t = 0.0
	reload_kind = ""
	return true


func _tick_act(delta: float) -> void:
	if act == "":
		return
	if act == "bandage" and not Input.is_action_pressed("bandage"):   # hold it to keep wrapping
		act = ""
		act_p = 0.0
		Game.toast.emit("Hold to bandage")
		return
	act_p += delta / _act_len
	if act_p >= 1.0:
		var cb := _act_done
		act = ""
		act_p = 0.0
		if cb.is_valid():
			cb.call()


## Over a fence, a car hood, a low wall: something waist-to-chest high right in front of you.
func _try_vault() -> bool:
	if act != "" or not is_on_floor():
		return false
	var f := facing_vec()
	var ss := get_world_3d().direct_space_state
	var from := global_position + Vector3(0, 0.5, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + f * 1.2, 1, [get_rid()])
	var h := ss.intersect_ray(q)
	if not h:
		return false
	# how tall is it? look down onto it from above, just past the face we hit
	var over: Vector3 = h.position + f * 0.3
	var q2 := PhysicsRayQueryParameters3D.create(Vector3(over.x, global_position.y + 2.4, over.z), Vector3(over.x, global_position.y + 0.3, over.z), 1, [get_rid()])
	var top := ss.intersect_ray(q2)
	if not top:
		return false
	var ht: float = top.position.y - global_position.y
	if ht < 0.55 or ht > 1.9:
		return false
	# room for us above it?
	var q3 := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, ht + 1.0, 0), Vector3(over.x, top.position.y + 1.0, over.z) + f * 0.8, 1, [get_rid()])
	if ss.intersect_ray(q3):
		return false
	var start := global_position
	var peak := Vector3(over.x, top.position.y + 0.2, over.z)
	var land := peak + f * 1.1
	begin_act("vault", 0.62)
	velocity = Vector3.ZERO
	var tw := create_tween()
	tw.tween_method(func(k: float):
		global_position = start.lerp(peak, k) + Vector3(0, sin(k * PI) * 0.25, 0), 0.0, 1.0, 0.3 if ht < 1.2 else 0.42)
	tw.tween_method(func(k: float): global_position = peak.lerp(land, k), 0.0, 1.0, 0.18)
	Sfx.ui("land", -10.0)
	return true


func give_gun(id: String) -> void:
	var first: bool = not owned[id]
	owned[id] = true
	gun = id
	reload_t = 0.0
	if first:
		mag[id] = mag_cap(id)
		Game.toast.emit("Picked up the %s! (Tab / triangle swaps guns)" % GUNS[id]["name"])
	Game.add_item(GUNS[id]["ammo"], int(GUNS[id]["mag"]))
	Sfx.play("reload", global_position, -4.0)


func swap_next() -> void:
	# guns in order, then holstered, then back to the first gun
	if holstered:
		holstered = false
		_cd = 0.35
		Sfx.play("reload", global_position, -14.0)
		for g in ORDER:
			if owned[g]:
				gun = g
				return
		return
	var last := true
	for k in range(ORDER.find(gun) + 1, ORDER.size()):
		if owned[ORDER[k]]:
			last = false
	if last:
		holstered = true
		reload_t = 0.0
		reload_kind = ""
		Sfx.ui("pickup", -10.0)
		Game.toast.emit("Gun holstered - %s" % ("swing with FIRE" if melee_id != "" else "fists up"))
		return
	var i := ORDER.find(gun)
	for k in range(1, ORDER.size() + 1):
		var g: String = ORDER[(i + k) % ORDER.size()]
		if owned[g]:
			if g != gun:
				gun = g
				reload_t = 0.0
				_cd = 0.3
				Sfx.play("reload", global_position, -14.0)
			return


var melee_uses := 0


func give_melee(id: String) -> void:
	melee_id = id
	melee_uses = int(MELEE[id]["uses"]) * ([1.3, 1.0, 0.75][Game.difficulty])
	Game.toast.emit("Picked up a %s! (V / R3 / PUNCH button to swing)" % MELEE[id]["name"].to_lower())
	Sfx.play("pickup", global_position)


func _shove() -> void:
	var m: Dictionary = MELEE.get(melee_id, {})
	var snd_id := melee_id
	_melee_cd = float(m.get("cd", 0.6))
	get_tree().call_group("vm", "on_shove", melee_id)
	Sfx.ui("whoosh", -8.0)
	var center := global_position + facing_vec() * 1.2 + Vector3(0, 1.1, 0)
	var shape := SphereShape3D.new(); shape.radius = float(m.get("reach", 1.0))
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis(), center)
	q.collision_mask = 4
	q.collide_with_areas = true
	q.collide_with_bodies = false
	var n := 0
	for h in get_world_3d().direct_space_state.intersect_shape(q, 8):
		var t: Node = h.collider.get_parent()
		if t and t.has_method("take_hit"):
			var d: Vector3 = (t as Node3D).global_position - global_position
			d.y = 0
			t.take_hit(float(m.get("dmg", 12.0)), d.normalized() * float(m.get("knock", 9.0)) + Vector3(0, 2.0, 0), self)
			n += 1
			if not m.is_empty():
				Fx.burst(get_parent(), (t as Node3D).global_position + Vector3(0, 1.4, 0), Color("7a1a14"), 8, 3.0)
	if n > 0 and not m.is_empty():
		melee_uses -= 1
		if melee_uses == 8:
			Game.toast.emit("Your %s is about to break" % m["name"].to_lower())
		elif melee_uses <= 0:
			Game.toast.emit("Your %s broke!" % m["name"].to_lower())
			Sfx.ui("wall", -2.0)
			melee_id = ""
	if n > 0:
		Sfx.ui("punch" if m.is_empty() else snd_id, 0.0)
		shake(0.25)
		Game.hit_stop(0.05)


# ---- getting hurt ---------------------------------------------------------------------------
func take_hit(damage: float, knock: Vector3, _from: Node = null, _unblockable := false) -> void:
	if state == S.DEAD or _invuln > 0.0 or Game.busy:
		return   # nobody gets hit mid-conversation
	if in_car and is_instance_valid(in_car):
		in_car.hurt(damage * 0.8)            # they claw at the car...
		Game.damage(damage * 0.15 * Game.dmg_taken_mult())   # ...and get a hand through the window
		_invuln = 0.45
		if Game.hp <= 0.0:
			_die()
		return
	if hidden_in:
		leave_hiding()   # it found you and dragged you out
	Game.damage(damage * Game.dmg_taken_mult())
	Game.wound(damage * Game.dmg_taken_mult())
	_invuln = 0.45
	velocity += knock * 0.5
	shake(0.45)
	Sfx.play("hurt", global_position)
	var hud := get_tree().get_first_node_in_group("vm")
	if hud and hud.has_method("hurt_flash"):
		hud.hurt_flash()
	var post := get_tree().get_first_node_in_group("post")
	if post:
		post.hurt(clampf(damage / 25.0, 0.5, 1.0))
	if Game.hp <= 0.0:
		_die()


func _die() -> void:
	state = S.DEAD
	Game.toast.emit("You got bit... back to the last campfire")
	Game.push_style(-0.3)
	var tw := create_tween()
	tw.tween_property(head, "position:y", 0.3, 0.6)
	await get_tree().create_timer(1.0).timeout
	Game.loading(true)   # the chapter card while you're carried back
	await get_tree().create_timer(1.4).timeout
	global_position = spawn_point + Vector3(0, 1, 0)
	velocity = Vector3.ZERO
	head.position.y = EYE
	Game.heal(Game.max_hp)
	Game.bleeding = 0.0
	Game.thirst = maxf(Game.thirst, 50.0)
	Game.warmth = maxf(Game.warmth, 60.0)
	_invuln = 2.0
	state = S.NORMAL
	Game.loading(false)


func _eat() -> void:
	if act != "":
		return
	var what := ""
	if Game.count("water") > 0 and (Game.thirst <= Game.hunger or Game.count("berries") + Game.count("cooked") + Game.count("fruit") == 0):
		eat_item = "water"
		Sfx.ui("pickup", -8.0)
		begin_act("eat", 1.2, _drink_now)
		return
	for k in ["berries", "cooked", "fruit"]:
		if Game.count(k) > 0:
			what = k
			break
	if what == "":
		Game.toast.emit("Nothing to eat - cook meat at a fire, or scavenge canned food")
		return
	eat_item = what
	Sfx.ui("eat", -6.0)
	begin_act("eat", 1.35, _eat_now)


var eat_item := ""
var grab_item := ""


func _drink_now() -> void:
	if Game.count("water") <= 0:
		return
	Game.inventory["water"] = Game.count("water") - 1
	Game.thirst = minf(Game.thirst + 55.0, 100.0)
	Game.stat("drank", 1)
	Game.toast.emit("Drank some water (+55 thirst)  -  %d left" % Game.count("water"))


func _eat_now() -> void:
	if Game.count("berries") > 0:   # berries first, so you don't burn through canned food
		Game.inventory["berries"] = Game.count("berries") - 1
		Game.hunger = minf(Game.hunger + 12.0, 100.0)
		Game.heal(8.0)
		Game.toast.emit("Ate some berries (+12 hunger, +8 HP)  -  %d left" % Game.count("berries"))
	elif Game.count("cooked") > 0:
		Game.inventory["cooked"] = Game.count("cooked") - 1
		Game.hunger = minf(Game.hunger + 60.0, 100.0)
		Game.heal(15.0)
		Game.toast.emit("Ate cooked meat (+60 hunger)")
	elif Game.count("fruit") > 0:
		Game.inventory["fruit"] = Game.count("fruit") - 1
		Game.hunger = minf(Game.hunger + 25.0, 100.0)
		Game.heal(30.0)
		Game.toast.emit("Ate some canned food (+30 HP)")
	else:
		Game.toast.emit("Nothing to eat - cook meat at a fire, or scavenge canned food")
		return
	Sfx.ui("eat", -4.0)


func _bandage() -> void:
	if Game.count("bandage") <= 0:
		Game.toast.emit("No bandages - craft them from fiber at a fire")
		return
	if act != "":
		return
	Sfx.ui("pickup", -10.0)
	begin_act("bandage", (2.6 if Game.bleeding > 0.0 else 2.0) * (0.5 if Game.has_skill("field_medic") else 1.0), _bandage_now)


func _bandage_now() -> void:
	if Game.count("bandage") <= 0:
		return
	Game.inventory["bandage"] = Game.count("bandage") - 1
	Game.heal(50.0 if Game.has_skill("field_medic") else 35.0)
	if Game.bleeding > 0.0:
		Game.bleeding = 0.0
		Game.stat("bled", 1)
		Game.toast.emit("Bleeding stopped (+35 HP)")
	else:
		Game.toast.emit("Bandaged up (+35 HP)")
	Sfx.play("pickup", global_position)


func _find_focus() -> void:
	focus = null
	# what you're looking at wins: distance from your eyes plus a penalty for being off to the side,
	# so a small thing on a high shelf can be picked out from the stuff around your feet
	var eye := cam.global_position if cam else global_position + Vector3(0, 1.6, 0)
	var look := -cam.global_basis.z if cam else facing_vec()
	var best := INF
	for n in get_tree().get_nodes_in_group("interact"):
		if n.is_queued_for_deletion() or not n.is_inside_tree():
			continue
		var at: Vector3 = n.focus_point() if n.has_method("focus_point") else n.global_position
		var to: Vector3 = at - eye
		var d := to.length()
		if d > 3.0 or (at.distance_to(global_position) > 2.8 and d > 2.4):
			continue
		var dot := look.dot(to / maxf(d, 0.01))
		var score := d + (1.0 - dot) * 2.2
		if score < best and n.prompt() != "":
			best = score
			focus = n


# ---- squad orders: tap CREW = follow / hold here; hold CREW + point = go there, take that one out, search that
var _order_t := -1.0
var _order_mark: Node3D
var _order_lbl: Label3D
var _order_hit := {}


func _tick_orders(delta: float) -> void:
	if _order_t < 0.0:
		return
	if Input.is_action_pressed("crew") and not Game.busy:
		_order_t += delta
		if _order_t > 0.3:
			_order_hit = _order_ray()
			_show_order_mark()
		return
	# released
	var held := _order_t > 0.3
	_order_t = -1.0
	if _order_mark:
		_order_mark.visible = false
	if not held:
		_crew_order()
	elif not _order_hit.is_empty():
		_give_order(_order_hit)


func _order_ray() -> Dictionary:
	var from := cam.global_position
	var to := from - cam.global_basis.z * 70.0
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 4, [get_rid()])
	q.collide_with_areas = true
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h.is_empty():
		return {}
	var c: Node = h.collider
	var e: Node = c.get_parent() if c is Area3D else null
	if e and e.is_in_group("enemies") and not e.dead:
		return {"kind": "attack", "node": e, "pos": (e as Node3D).global_position}
	var n: Node = c
	while n and not (n is Car3D):
		n = n.get_parent()
	if n is Car3D:
		var best: Stash = null
		var bd := INF
		for st in n.doors:
			if is_instance_valid(st) and not st.opened and st.enabled:
				var d: float = st.global_position.distance_to(h.position)
				if d < bd:
					bd = d; best = st
		if best:
			return {"kind": "search", "node": best, "pos": best.global_position}
	for st in get_tree().get_nodes_in_group("stash"):
		if not st.opened and st.enabled and st.global_position.distance_to(h.position) < 1.2:
			return {"kind": "search", "node": st, "pos": st.global_position}
	return {"kind": "move", "pos": h.position}


func _show_order_mark() -> void:
	if _order_mark == null:
		_order_mark = MeshInstance3D.new()
		var t := TorusMesh.new(); t.inner_radius = 0.45; t.outer_radius = 0.6; t.rings = 24; t.ring_segments = 4
		(_order_mark as MeshInstance3D).mesh = t
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.4, 1.0, 0.6)
		m.no_depth_test = true
		(_order_mark as MeshInstance3D).material_override = m
		_order_lbl = Label3D.new()
		_order_lbl.font_size = 48; _order_lbl.outline_size = 10; _order_lbl.pixel_size = 0.01
		_order_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_order_lbl.no_depth_test = true
		_order_lbl.position.y = 1.2
		_order_mark.add_child(_order_lbl)
		get_parent().add_child(_order_mark)
	if _order_hit.is_empty():
		_order_mark.visible = false
		return
	_order_mark.visible = true
	_order_mark.global_position = _order_hit["pos"] + Vector3(0, 0.08, 0)
	_order_mark.scale = Vector3(1, 0.15, 1)
	var k: String = _order_hit["kind"]
	_order_lbl.text = {"move": "GO HERE", "attack": "TAKE IT OUT", "search": "SEARCH IT"}[k]
	var c: Color = {"move": Color("60ff90"), "attack": Color("ff5040"), "search": Color("ffd040")}[k]
	_order_lbl.modulate = c
	((_order_mark as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = c


func _give_order(o: Dictionary) -> void:
	var crew := get_tree().get_nodes_in_group("crew").filter(func(c): return c.recruited and not c.down)
	if crew.is_empty():
		return
	Game.stat("orders", 1)
	var b = get_tree().current_scene.get("banter")
	match o["kind"]:
		"move":
			Game.crew_hold = true
			var i := 0
			for c in crew:
				var a := TAU * i / crew.size()
				c.hold_pos = o["pos"] + Vector3(cos(a), 0, sin(a)) * (1.3 if crew.size() > 1 else 0.0)
				c.focus_target = null
				i += 1
			Game.toast.emit("Crew: moving there (tap CREW to call them back)")
			if b:
				b.say(crew[randi() % crew.size()].info["name"], ["On it.", "Moving.", "Got it, going.", "Okay okay, going!"][randi() % 4])
		"attack":
			for c in crew:
				c.focus_target = o["node"]
			if b:
				b.say(crew[randi() % crew.size()].info["name"], ["Got eyes on it.", "That one? Say less.", "Taking it down!"][randi() % 3])
		"search":
			var st: Stash = o["node"]
			var best: Node = null
			var bd := INF
			for c in crew:
				if c.busy_task():
					continue
				var d: float = c.global_position.distance_to(st.global_position)
				if d < bd:
					bd = d; best = c
			if best == null:
				return
			var who: String = best.info["name"]
			best.do_task(st.global_position, 2.0, func():
				if st.opened and not st.has_loot():
					return
				if not st.opened:
					st.open()
				var got := []
				for g in st.grabs:
					if is_instance_valid(g) and g.visible and g.kind != "note":
						g.visible = false
						g.remove_from_group("interact")
						Game.add_item(g.kind, g.amt)
						Game.stat("looted", 1)
						got.append(Game.ITEM_NAMES.get(g.kind, g.kind))
				var bb = get_tree().current_scene.get("banter")
				if bb:
					bb.say(who, ("Found " + ", ".join(got) + ".") if not got.is_empty() else "Nothing in here."))
			if b:
				b.say(who, ["I'll check it.", "Lemme look.", "On it."][randi() % 3])


func _crew_order() -> void:
	if Game.recruited.is_empty():
		return
	Game.crew_hold = not Game.crew_hold
	for c in get_tree().get_nodes_in_group("crew"):
		c.hold_pos = c.global_position
	Game.toast.emit("Crew: hold this spot" if Game.crew_hold else "Crew: on me!")


func _place(kind: String) -> void:
	if Game.count(kind) <= 0:
		Game.toast.emit("No %s - craft one at a fire" % ("spike barricade" if kind == "spikes" else "campfire"))
		return
	var pos := global_position + facing_vec() * 2.4
	var q := PhysicsRayQueryParameters3D.create(pos + Vector3(0, 3, 0), pos + Vector3(0, -6, 0), 1)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h:
		pos = h.position
	Game.inventory[kind] = Game.count(kind) - 1
	var n: Node3D = Spikes.new() if kind == "spikes" else Campfire.new()
	get_parent().add_child(n)
	n.global_position = pos
	n.rotation.y = yaw
	Sfx.play("build_ok", pos)
	Fx.burst(get_parent(), pos + Vector3(0, 0.4, 0), Color("ffd166"), 14, 3.0)
	if kind == "campfire":
		spawn_point = pos + Vector3(1.6, 0.3, 0)
		Game.toast.emit("Campfire built - new respawn point")




## A loud noise right here: every idle zombie in range comes running.
func loud(r: float, at := Vector3.INF) -> void:
	if at == Vector3.INF:
		at = global_position
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.get("ai") in ["idle", "search"] and e.global_position.distance_to(at) < r:
			if e.has_method("hear"):
				e.hear(at, 1.0)
			else:
				e.set_ai("chase")


# ---- stealth takedown -----------------------------------------------------------------------
## An unaware zombie right in front of you that you could take down (the same rule as its prompt).
func _try_takedown() -> bool:
	var fw := facing_vec()
	for z in get_tree().get_nodes_in_group("enemies"):
		if not z.has_method("prompt") or z.get("dead"):
			continue
		var to: Vector3 = z.global_position - global_position; to.y = 0
		if to.length() > 2.0 or fw.dot(to.normalized()) < 0.4:
			continue
		if str(z.prompt()).contains("takedown"):
			takedown(z)
			return true
	return false


var takedown_style := ""   # knife / heavy / hands: picks the viewmodel animation


## Grab it from behind and finish it. Knife: hand on the head, blade in - fast and dead silent.
## Bat / crowbar / machete: one hard hit to the back of the skull. Bare hands: shove it down and stomp (a bit loud).
func takedown(z: Node3D) -> void:
	var weapon := melee_id if holstered or melee_id == "knife" else ""
	takedown_style = "knife" if weapon == "knife" else ("heavy" if weapon != "" else "hands")
	Game.push_style(-0.15)
	var bt = get_tree().current_scene.get("banter")
	if bt and randf() < 0.35:
		bt.react("takedown")
	var t: float = {"knife": 0.55, "heavy": 0.8, "hands": 1.2}[takedown_style] * (0.6 if Game.has_skill("quick_hands") else 1.0)
	if not begin_act("takedown", t, func():
		if is_instance_valid(z) and not z.dead:
			Sfx.play("splat", z.global_position, -6.0)
			if takedown_style == "heavy":
				Sfx.play(weapon, z.global_position, -8.0)
			elif takedown_style == "hands":
				Sfx.play("punch_heavy", z.global_position, -2.0)
				loud(7.0, z.global_position)   # the stomp carries a bit
			z.silent_kill(self)
			Game.stat("takedowns", 1)):
		return
	z.set_ai("grabbed")
	velocity = Vector3.ZERO
	shake(0.15)


# ---- hiding in closets -----------------------------------------------------------------------
func hide_in(spot: Node3D) -> void:
	hidden_in = spot
	collision_layer = 0
	$Hurtbox.collision_layer = 0
	velocity = Vector3.ZERO
	global_position = spot.global_position - Vector3(0, 0.0, 0)
	yaw = spot.global_rotation.y
	pitch = -0.05
	crouched = false
	head.position.y = EYE - 0.1
	Sfx.play("creak", global_position, -6.0)
	noise = 0.0
	if stealth.light_on:
		stealth.toggle_light()
	var watched := false
	for z in get_tree().get_nodes_in_group("enemies"):
		if z.get("ai") == "chase" and z.global_position.distance_to(global_position) < 9.0 and Sight.sees(z, self) and z.has_method("suspect_closet"):
			z.suspect_closet(spot, true)   # it watched you climb in: it's coming to pull the doors open
			watched = true
	if watched:
		return
	for z in get_tree().get_nodes_in_group("enemies"):
		if z.get("ai") == "chase":
			z.set("_lost_t", 3.5)   # out of sight: it gives up soon...
			if z.has_method("suspect_closet") and z.global_position.distance_to(global_position) < 15.0:
				z.suspect_closet(spot, false)   # ...but it remembers this room
	Game.stat("hid", 1)
	var bt = get_tree().current_scene.get("banter")
	if bt and randf() < 0.3:
		bt.react("hide")


func leave_hiding() -> void:
	if hidden_in == null:
		return
	var spot := hidden_in
	hidden_in = null
	collision_layer = 2
	$Hurtbox.collision_layer = 8
	global_position = spot.global_position + spot.global_basis.z * -0.9 + Vector3(0, 0.1, 0)
	Sfx.play("creak", global_position, -6.0)


func _hidden_tick(delta: float) -> void:
	noise = 0.0
	sprinting = false
	aiming = false
	speed01 = 0.0
	var pad := Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	if pad.length() > 0.12:
		var k := PAD_SENS * delta * Game.setting("sens", 1.0)
		yaw -= pad.x * absf(pad.x) * k
		pitch = clampf(pitch - pad.y * absf(pad.y) * k * Game.inv_y(), -0.5, 0.4)
	var base: float = hidden_in.global_rotation.y
	yaw = base + clampf(wrapf(yaw - base, -PI, PI), -0.6, 0.6)   # peek through the slats
	pitch = clampf(pitch, -0.5, 0.4)
	focus = hidden_in
	if not Game.busy and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump")):
		leave_hiding()
	rotation.y = yaw
	head.rotation = Vector3(pitch, 0, 0)
