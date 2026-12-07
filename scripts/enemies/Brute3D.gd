class_name Brute3D
extends Enemy3D
## Brute: armoured alien charger.
## - Mid range: rears up (RED + "!") and CHARGES. Unblockable: dodge through it.
## - Missing the charge (or hitting a tree) leaves it DAZED: takes +50% damage.
## - Up close: stomp (YELLOW, blockable / parryable), area around it.
## - Heavy poise: staggers only after ~32 damage, a crit or a parry.

var _charge_cd := 1.5
var _legs: Array[Node3D] = []
var _body: Node3D
var _stars: Node3D
var _charge_dir := Vector3.FORWARD


func _init() -> void:
	max_hp = 150.0
	poise = 32.0
	weight = 3.0
	stagger_time = 0.6
	height = 2.0
	radius = 0.85
	aggro_range = 18.0
	loot = {"scrap": [1.0, 2, 4], "xenite": [0.8, 1, 3], "fruit": [0.5, 1, 2], "meat": [1.0, 2, 4]}


func _build() -> void:
	visual = Node3D.new()
	add_child(visual)
	_body = pivot(visual, Vector3(0, 1.1, 0))
	var hide := Color("2e2840")
	var plate := Color("1c1828")
	var torso := ball(_body, 0.85, Vector3(0, 0, 0.15), hide)
	torso.scale = Vector3(1.0, 0.75, 1.3)
	var hump := ball(_body, 0.7, Vector3(0, 0.3, -0.35), hide.lightened(0.04))
	hump.scale = Vector3(1.1, 0.9, 1.0)
	for i in 4:   # overlapping armour plates down the back
		var pl := ball(_body, 0.55, Vector3(0, 0.55 - i * 0.04, -0.5 + i * 0.4), plate.lightened(0.03 * i))
		pl.scale = Vector3(1.25, 0.35, 0.8)
	var head := pivot(_body, Vector3(0, 0.05, -1.1))
	var skull := ball(head, 0.42, Vector3(0, 0, -0.1), hide.darkened(0.15))
	skull.scale = Vector3(1.05, 0.85, 1.1)
	var jaw := ball(head, 0.3, Vector3(0, -0.22, -0.3), hide.darkened(0.3))
	jaw.scale = Vector3(1.1, 0.6, 1.0)
	var brow := ball(head, 0.32, Vector3(0, 0.25, -0.15), plate)
	brow.scale = Vector3(1.6, 0.5, 1.0)
	for s in [-1.0, 1.0]:
		var horn := MeshInstance3D.new()
		var hc := CylinderMesh.new(); hc.top_radius = 0.0; hc.bottom_radius = 0.1; hc.height = 0.75; hc.radial_segments = 8
		horn.mesh = hc
		horn.material_override = mat(Color("e8dccb"))
		horn.position = Vector3(0.38 * s, 0.25, -0.45)
		horn.rotation = Vector3(-1.1, 0, -0.5 * s)
		head.add_child(horn)
		ball(head, 0.065, Vector3(0.2 * s, 0.08, -0.5), Color("5ef2ff"), 5.0)
		var tusk := ball(head, 0.06, Vector3(0.15 * s, -0.3, -0.55), Color("e8dccb"))
		tusk.scale = Vector3(1, 2.0, 1)
	for i in 4:   # glowing spines
		var sp := ball(_body, 0.08, Vector3(0, 0.78, -0.4 + i * 0.32), Color("5ef2ff"), 2.5)
		sp.scale = Vector3(0.8, 2.2, 0.8)
	for z in [-0.65, 0.8]:
		for s in [-1.0, 1.0]:
			var leg := pivot(visual, Vector3(0.62 * s, 1.0, z))
			var th := ball(leg, 0.28, Vector3(0, -0.25, 0), hide.darkened(0.2))
			th.scale = Vector3(1, 1.4, 1)
			var shin := ball(leg, 0.2, Vector3(0, -0.72, 0), hide.darkened(0.3))
			shin.scale = Vector3(1, 1.5, 1)
			var foot := ball(leg, 0.24, Vector3(0, -0.95, -0.06), plate)
			foot.scale = Vector3(1.1, 0.5, 1.3)
			_legs.append(leg)
	_stars = Node3D.new()
	_stars.position = Vector3(0, 2.6, -0.6)
	visual.add_child(_stars)
	for i in 3:
		var s := ball(_stars, 0.09, Vector3(cos(i * TAU / 3.0) * 0.5, 0, sin(i * TAU / 3.0) * 0.5), Color("ffd166"), 4.0)
		s.name = "star%d" % i
	_stars.visible = false
	visual.remove_child(_stars)
	add_child(_stars)
	use_sprite("brute")


func _think(delta: float) -> void:
	var dist := flat_dist()
	_charge_cd -= delta
	var gait := 0.0
	var tilt := 0.0
	match ai:
		"idle":
			move_dir(Vector3.ZERO, 0, 10, delta)
			if dist < aggro_range and player_alive():
				set_ai("chase")
				Sfx.play("roar", global_position, -6.0)
		"chase":
			face_player(delta, 3.0)
			if not player_alive() or dist > aggro_range * 1.8:
				set_ai("idle")
			elif dist < 3.0:
				set_ai("stomp_windup")
			elif dist < 13.0 and _charge_cd <= 0.0:
				set_ai("rear")
			else:
				move_dir(facing_vec(), 2.6, 12.0, delta)
				gait = 1.0
		"rear":
			face_player(delta, 6.0)
			move_dir(-facing_vec(), 0.6, 10.0, delta)
			telegraph(_state_t / 0.85, true)
			tilt = -0.35 * minf(_state_t / 0.85, 1.0)
			if _state_t >= 0.85:
				set_ai("charge")
				_charge_dir = facing_vec()
				Sfx.play("roar", global_position, -2.0)
		"charge":
			telegraph(0.7, true)
			move_dir(_charge_dir, 13.0, 60.0, delta)
			gait = 2.2
			tilt = 0.15
			strike(1.2, 1.3, 24.0, 9.0, true, 1.0)
			var d := to_player(); d.y = 0
			var passed := d.dot(_charge_dir) < -1.0
			var bonk := is_on_wall() and _state_t > 0.15
			if bonk or _state_t > 1.3 or (passed and _state_t > 0.35):
				if bonk:
					Sfx.play("wall", global_position)
					var cam: Node = get_viewport().get_camera_3d()
					if cam and cam.get_parent() and cam.get_parent().get_parent() is CameraRig:
						(cam.get_parent().get_parent() as CameraRig).shake(0.3)
				velocity.x = -_charge_dir.x * 2.0
				velocity.z = -_charge_dir.z * 2.0
				set_ai("dazed")
				_charge_cd = 3.4
		"dazed":   # the big opening
			move_dir(Vector3.ZERO, 0, 8, delta)
			tilt = 0.08 * sin(_t * 9.0)
			if _state_t > 1.6:
				set_ai("chase")
		"stomp_windup":
			face_player(delta, 4.0)
			move_dir(Vector3.ZERO, 0, 20, delta)
			telegraph(_state_t / 0.65)
			tilt = -0.25 * minf(_state_t / 0.65, 1.0)
			if _state_t >= 0.65:
				set_ai("stomp")
				Sfx.play("slam", global_position, -3.0)
				Fx.burst(get_parent(), global_position + Vector3(0, 0.2, 0), Color("8a7a9a"), 20, 5.0)
				var cam: Node = get_viewport().get_camera_3d()
				if cam and cam.get_parent() and cam.get_parent().get_parent() is CameraRig:
					(cam.get_parent().get_parent() as CameraRig).shake(0.22)
		"stomp":
			tilt = 0.12
			if _state_t < 0.12:
				strike(0.4, 2.6, 15.0, 6.0, false, 0.6)
			elif _state_t > 0.6:
				set_ai("chase")
				_charge_cd = maxf(_charge_cd, 0.6)
	for i in _legs.size():
		var ph := 0.0 if i in [0, 3] else PI
		_legs[i].rotation.x = sin(_t * 7.0 * maxf(gait, 0.01) + ph) * 0.45 * minf(gait, 1.0)
	_body.rotation.x = lerpf(_body.rotation.x, -tilt, 1.0 - exp(-10.0 * delta))
	_stars.visible = ai == "dazed"
	_stars.rotation.y += delta * 5.0


func _damage_taken_mult() -> float:
	return 1.5 if ai == "dazed" else 1.0


func _on_staggered() -> void:
	_stars.visible = false
