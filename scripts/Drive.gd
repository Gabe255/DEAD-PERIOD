class_name Drive
extends Node3D
## Makes the parent vehicle drivable: get in, drive with move keys / stick / joystick, brake with jump,
## horn with fire (it pulls every zombie around), get out with interact.
## Fuel runs down as you drive; a gas can from the pumps tops it up. Zombies in the way get run over,
## but every hit dents the car, and a wrecked engine dies on you.

const MAX_FWD := 21.0
const MAX_REV := 6.0
const ACCEL := 8.5
const BRAKE := 26.0
const DRAG := 2.2
const TURN := 1.9
const FUEL_PER_M := 0.0007        # a full tank is about 1.4 km

var vehicle: Node3D
var size := Vector3(1.9, 1.0, 4.2)  # collision box for driving (width, height above 0.6 m, length)
var seat := Vector3(-1.35, 0.9, -0.2)  # where the "get in" prompt sits, local to the vehicle
var fuel := 0.5
var hp := 100.0
var speed := 0.0
var driving := false
var label_name := "car"

var _yaw := 0.0
var _cam: Camera3D
var _hud: CanvasLayer
var _info: Label
var _hint: Label
var _engine: AudioStreamPlayer3D
var _lights: Array = []
var _use_in: Usable
var _use_gas: Usable
var _player: Node3D
var _old_layer := 0
var _old_mask := 0
var _shape := BoxShape3D.new()
var _crash_cd := 0.0
var _horn_cd := 0.0
var _out_msg_t := 0.0
var _smoke_t := 0.0


static func attach(v: Node3D, fuel_amt: float, name_txt := "car", seat_at := Vector3(-1.35, 0.9, -0.2), box := Vector3(1.9, 1.0, 4.2)) -> Drive:
	for c in v.get_children():
		if c is Drive:
			return c
	var d := Drive.new()
	d.vehicle = v
	d.fuel = fuel_amt
	d.label_name = name_txt
	d.seat = seat_at
	d.size = box
	v.add_child(d)
	return d


func _ready() -> void:
	_shape.size = size
	_use_in = Usable.new()
	_use_in.position = seat
	_use_in.on_use = get_in
	add_child(_use_in)
	_use_gas = Usable.new()
	_use_gas.position = Vector3(1.2, 0.9, 1.4)
	_use_gas.on_use = _pour_gas
	add_child(_use_gas)
	_refresh_prompts()


func _refresh_prompts() -> void:
	_use_in.text = "E  Drive the %s  (fuel %d%%)" % [label_name, int(fuel * 100.0)]
	_use_in.enabled = not driving and hp > 0.0
	_use_gas.text = "E  Pour in a gas can"
	_use_gas.enabled = not driving and Game.count("gas") > 0 and fuel < 0.95


func _pour_gas() -> void:
	if Game.count("gas") <= 0:
		return
	Game.add_item("gas", -1)
	fuel = minf(1.0, fuel + 0.45)
	Sfx.play("squelch", global_position, -6.0)
	_say("Glug glug glug. Tank's at %d%%." % int(fuel * 100.0))
	_refresh_prompts()


func _say(t: String) -> void:
	var w := get_tree().current_scene
	var b = w.get("banter") if w else null
	if b:
		b.say("Elijah", t)


# ---------------------------------------------------------------- getting in and out
func get_in() -> void:
	if driving or hp <= 0.0:
		return
	_player = get_tree().get_first_node_in_group("player")
	if _player == null:
		return
	driving = true
	_yaw = vehicle.global_rotation.y
	vehicle.rotation.z = 0.0
	_player.set("in_car", self)
	_old_layer = _player.collision_layer
	_old_mask = _player.collision_mask
	_player.collision_layer = 0
	_player.collision_mask = 0
	_player.visible = false
	for vm in get_tree().get_nodes_in_group("vm"):
		vm.visible = false
	_cam = Camera3D.new()
	_cam.top_level = true
	_cam.fov = 72.0
	_cam.far = 400.0
	add_child(_cam)
	_cam.global_position = vehicle.global_position + _back() * 7.0 + Vector3.UP * 3.0
	_cam.current = true
	_make_hud()
	_make_lights()
	_engine = AudioStreamPlayer3D.new()
	_engine.stream = Sfx.looped("engine_loop")
	_engine.unit_size = 10.0
	add_child(_engine)
	_engine.play()
	Sfx.play("engine_start", global_position, 0.0)
	_refresh_prompts()
	if not Game.settings.get("drove_once", 0.0) > 0.5:
		Game.settings["drove_once"] = 1.0
		_say("Okay okay okay. I got my permit. That counts. That basically counts.")


func get_out() -> void:
	if not driving:
		return
	driving = false
	speed = 0.0
	var spot := _exit_spot()
	_player.global_position = spot
	_player.set("in_car", null)
	_player.collision_layer = _old_layer
	_player.collision_mask = _old_mask
	_player.visible = true
	for vm in get_tree().get_nodes_in_group("vm"):
		vm.visible = true
	var pcam: Camera3D = _player.get("cam")
	if pcam:
		pcam.current = true
	_player.set("yaw", _yaw)
	if _cam:
		_cam.queue_free()
	if _hud:
		_hud.queue_free()
	if _engine:
		_engine.queue_free()
	for l in _lights:
		l.visible = false
	Sfx.play("creak", global_position, -4.0)
	_refresh_prompts()


func _exit_spot() -> Vector3:
	var w := get_tree().current_scene
	for side in [-1.0, 1.0]:
		var p: Vector3 = vehicle.global_transform * Vector3(1.6 * side, 0, -0.3)
		var h: float = w.height_at(p.x, p.z) if w and w.has_method("height_at") else p.y
		p.y = h + 0.1
		var q := PhysicsShapeQueryParameters3D.new()
		var cap := CapsuleShape3D.new(); cap.radius = 0.35; cap.height = 1.6
		q.shape = cap
		q.transform = Transform3D(Basis(), p + Vector3(0, 1.0, 0))
		q.collision_mask = 1
		q.exclude = _my_rids()
		if get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			return p
	return vehicle.global_position + Vector3(0, 2.2, 0)   # boxed in: climb out on the roof


# ---------------------------------------------------------------- driving
func _back() -> Vector3:
	return Vector3(sin(_yaw), 0, cos(_yaw))


func _fwd() -> Vector3:
	return -_back()


func _my_rids() -> Array[RID]:
	var out: Array[RID] = []
	var stack: Array = [vehicle]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CollisionObject3D:
			out.append((n as CollisionObject3D).get_rid())
		stack.append_array(n.get_children())
	for g in ["player", "crew", "bella", "survivors"]:
		for n in get_tree().get_nodes_in_group(g):
			if n is CollisionObject3D:
				out.append((n as CollisionObject3D).get_rid())
	return out


## The terrain itself is on the world layer too: hills are handled by following height_at, not by crashing into them.
static var _ground: Array[RID] = []
func _ground_rids() -> Array[RID]:
	if _ground.is_empty() or not _ground_ok():
		_ground.clear()
		for n in get_tree().current_scene.find_children("*", "CollisionShape3D", true, false):
			if (n as CollisionShape3D).shape is HeightMapShape3D and n.get_parent() is CollisionObject3D:
				_ground.append((n.get_parent() as CollisionObject3D).get_rid())
		_ground_scene = get_tree().current_scene.get_instance_id()
	return _ground


func _ground_ok() -> bool:
	return get_tree().current_scene != null and _ground_scene == get_tree().current_scene.get_instance_id()


static var _ground_scene := 0


func _blocked(pos: Vector3, yaw: float) -> bool:
	var q := _query(pos, yaw)
	var hits := get_world_3d().direct_space_state.intersect_shape(q, 8)
	return not _keys(hits).is_empty()


func _query(pos: Vector3, yaw: float) -> PhysicsShapeQueryParameters3D:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _shape
	var pitch := 0.0
	var w := get_tree().current_scene
	if w and w.has_method("height_at"):
		var f: Vector3 = pos + _dir(yaw) * 1.8
		var b: Vector3 = pos - _dir(yaw) * 1.8
		pitch = atan2(w.height_at(f.x, f.z) - w.height_at(b.x, b.z), 3.6)
	q.transform = Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0.0)), pos + Vector3(0, 0.6 + size.y * 0.5, 0))
	q.collision_mask = 1
	var ex := _my_rids()
	ex.append_array(_ground_rids())
	q.exclude = ex
	return q


## Shapes the car touches here, minus anything it was already touching where it stands now
## (a wreck parked against a tree can still back out instead of being stuck forever).
var _already: Dictionary = {}
func _keys(hits: Array) -> Array:
	var out := []
	for h in hits:
		var k := "%d:%d" % [h["rid"].get_id(), h["shape"]]
		if not _already.has(k):
			out.append(k)
	return out


func _touching_now(pos: Vector3, yaw: float) -> void:
	_already.clear()
	var hits := _raw_hits(pos, yaw)
	for h in hits:
		_already["%d:%d" % [h["rid"].get_id(), h["shape"]]] = true


func _raw_hits(pos: Vector3, yaw: float) -> Array:
	var saved := _already
	_already = {}
	var q := _query(pos, yaw)
	_already = saved
	return get_world_3d().direct_space_state.intersect_shape(q, 8)


func _physics_process(delta: float) -> void:
	if not driving:
		if _player == null or not is_instance_valid(_player):
			_refresh_prompts()
		return
	if Game.hp <= 0.0:
		get_out()
		return
	_crash_cd -= delta
	_horn_cd -= delta
	_out_msg_t -= delta
	var w := get_tree().current_scene
	var free := not Game.busy and not get_tree().paused
	var v := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if free else Vector2.ZERO
	var throttle := -v.y
	var steer := -v.x
	if free and Input.is_action_just_pressed("interact") and absf(speed) < 4.0:
		get_out()
		return
	if fuel <= 0.0 or hp <= 0.0:
		throttle = 0.0
		if _out_msg_t <= 0.0 and absf(speed) < 0.5:
			_out_msg_t = 8.0
			_say("Out of gas. Gotta find a gas can." if fuel <= 0.0 else "Engine's done. She's not going anywhere.")
	var braking := free and Input.is_action_pressed("jump")
	if braking:
		speed = move_toward(speed, 0.0, BRAKE * delta)
	elif throttle > 0.05:
		speed += (ACCEL if speed >= 0.0 else BRAKE) * throttle * delta
	elif throttle < -0.05:
		speed += (-BRAKE if speed > 0.5 else -ACCEL * 0.6) * -throttle * delta
	else:
		speed = move_toward(speed, 0.0, DRAG * delta)
	speed = clampf(speed, -MAX_REV, MAX_FWD * (0.6 if hp < 30.0 else 1.0))
	# steering gets sharper with speed up to a point, and reverses when backing up
	var grip := clampf(absf(speed) / 6.0, 0.0, 1.0) * (1.0 - clampf((absf(speed) - 14.0) / 20.0, 0.0, 0.35))
	var new_yaw := _yaw + steer * TURN * grip * signf(speed) * delta
	var move := _dir(new_yaw) * speed * delta
	_touching_now(vehicle.global_position, _yaw)
	var pos := vehicle.global_position + move
	if w and w.has_method("height_at"):
		pos.y = w.height_at(pos.x, pos.z)
	if _blocked(pos, new_yaw):
		if _blocked(vehicle.global_position, new_yaw):
			new_yaw = _yaw        # can't even turn here
		pos = vehicle.global_position
		_crash()
	else:
		fuel = maxf(0.0, fuel - move.length() * FUEL_PER_M)
	_yaw = new_yaw
	vehicle.global_position = pos
	# tilt with the ground
	var pitch := 0.0
	if w and w.has_method("height_at"):
		var f: Vector3 = pos + _dir(_yaw) * 1.8
		var b: Vector3 = pos - _dir(_yaw) * 1.8
		pitch = atan2(w.height_at(f.x, f.z) - w.height_at(b.x, b.z), 3.6)
	vehicle.global_rotation = Vector3(pitch, _yaw, 0.0)
	_player.global_position = pos + Vector3(0, 0.5, 0)
	_run_over(delta)
	if free and Input.is_action_just_pressed("fire") and _horn_cd <= 0.0:
		_horn_cd = 1.0
		Sfx.play("horn", vehicle.global_position, 2.0)
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.global_position.distance_to(pos) < 60.0 and e.has_method("hear"):
				e.hear(pos, 1.0)
	_camera(delta)
	if _engine:
		_engine.pitch_scale = 0.7 + absf(speed) / MAX_FWD * 1.1
		_engine.volume_db = -8.0 if fuel > 0.0 and hp > 0.0 else -80.0
	if hp < 35.0:
		_smoke_t -= delta
		if _smoke_t <= 0.0:
			_smoke_t = 0.25
			Fx.burst(w, vehicle.global_transform * Vector3(0, 1.0, -1.7), Color(0.25, 0.25, 0.25), 2, 1.2)
	_update_hud()


func _dir(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))


func _crash() -> void:
	var hit := absf(speed)
	if hit > 3.0 and _crash_cd <= 0.0:
		_crash_cd = 0.4
		hurt(hit * 1.2)
		Sfx.play("break_hard" if hit > 10.0 else "punch_heavy", vehicle.global_position, 0.0)
		if _player and _player.has_method("shake"):
			_player.shake(clampf(hit / 15.0, 0.2, 1.0))
		if hit > 16.0:
			Game.damage(hit * 0.4)    # seatbelt? what seatbelt
	speed = -speed * 0.25


func _run_over(_delta: float) -> void:
	var inv := vehicle.global_transform.affine_inverse()
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.dead:
			continue
		var lp: Vector3 = inv * (e as Node3D).global_position
		if absf(lp.x) > size.x * 0.5 + 0.45 or absf(lp.z) > size.z * 0.5 + 0.45 or lp.y > 2.5:
			continue
		if absf(speed) > 3.5:
			var dmg := absf(speed) * 7.0
			var knock: Vector3 = _dir(_yaw) * signf(speed) * absf(speed) * 0.7 + Vector3.UP * 3.0
			e.take_hit(dmg, knock, _player)
			Sfx.play("splat", e.global_position, 0.0)
			Fx.burst(get_tree().current_scene, e.global_position + Vector3(0, 1.0, 0), Color("5a1a14"), 14, 4.0)
			speed *= 0.86
			hurt(e.get("weight") * 3.0 if e.get("weight") else 3.0)
			if e.dead:
				Game.stat("roadkill", 1)
			if _player.has_method("shake"):
				_player.shake(0.35)
		else:
			# barely moving: shove them aside instead of driving through them
			var side := Vector3(signf(lp.x) if lp.x != 0.0 else 1.0, 0, 0)
			(e as Node3D).global_position = vehicle.global_transform * (Vector3(side.x * (size.x * 0.5 + 0.6), lp.y, lp.z))


## Zombies clawing at the car hit the car (and you a little, through the window).
func hurt(dmg: float) -> void:
	hp = maxf(0.0, hp - dmg)
	if hp <= 0.0 and _engine:
		Sfx.play("explosion", vehicle.global_position, -10.0)


func _camera(delta: float) -> void:
	var look := vehicle.global_position + Vector3(0, 1.2, 0) + _dir(_yaw) * clampf(speed, 0.0, 20.0) * 0.15
	var want := vehicle.global_position + _back() * (7.0 + absf(speed) * 0.08) + Vector3.UP * 3.0
	_cam.global_position = _cam.global_position.lerp(want, clampf(delta * 5.0, 0.0, 1.0))
	if _cam.global_position.distance_to(look) > 0.5:
		_cam.look_at(look, Vector3.UP)
	_cam.fov = lerpf(_cam.fov, 72.0 + absf(speed) * 0.6, delta * 2.0)


func _make_lights() -> void:
	if _lights.is_empty():
		var sl := SpotLight3D.new()
		sl.position = Vector3(0, 0.9, -2.2)
		sl.spot_range = 28.0
		sl.spot_angle = 32.0
		sl.light_energy = 2.2
		sl.light_color = Color(1.0, 0.95, 0.8)
		sl.shadow_enabled = false
		vehicle.add_child(sl)
		_lights.append(sl)
	for l in _lights:
		l.visible = true


func _make_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 9
	add_child(_hud)
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", 26)
	_info.add_theme_color_override("font_outline_color", Color.BLACK)
	_info.add_theme_constant_override("outline_size", 6)
	_info.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_info.position = Vector2(-260, -110)
	_info.size = Vector2(520, 40)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud.add_child(_info)
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 16)
	_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.75))
	_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	_hint.add_theme_constant_override("outline_size", 4)
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.position = Vector2(-300, -70)
	_hint.size = Vector2(600, 30)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.text = "Drive: move  ·  Brake: jump  ·  Horn: fire  ·  Get out: interact (slow down first)"
	_hud.add_child(_hint)


func _update_hud() -> void:
	if not _info:
		return
	var mph := int(absf(speed) * 2.237)
	_info.text = "%d MPH     FUEL %d%%     CAR %d%%" % [mph, int(ceil(fuel * 100.0)), int(ceil(hp))]
	var low := fuel < 0.15 or hp < 30.0
	_info.add_theme_color_override("font_color", Color(1, 0.45, 0.35) if low else Color(1, 1, 1))
