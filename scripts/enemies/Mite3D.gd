class_name Mite3D
extends Enemy3D
## Skitter-mite: small, fast, comes in groups. Short yellow wind-up, then a leap bite.

var _legs: Array[Node3D] = []
var _leap_cd := 0.0


func _init() -> void:
	jolts = false
	max_hp = 16.0
	height = 0.55
	radius = 0.3
	small = true
	stagger_time = 0.4
	aggro_range = 12.0
	loot = {"scrap": [0.3, 1, 1], "fruit": [0.1, 1, 1], "meat": [0.6, 1, 1]}


func _build() -> void:
	visual = Node3D.new()
	add_child(visual)
	var shell := Color("2a2438")
	ball(visual, 0.3, Vector3(0, 0.32, 0.05), shell).scale = Vector3(1.0, 0.65, 1.25)
	ball(visual, 0.16, Vector3(0, 0.3, -0.3), shell.lightened(0.1))
	box(visual, Vector3(0.36, 0.05, 0.4), Vector3(0, 0.5, 0.08), Color("5ef2ff"), 2.0)   # glowing back stripe
	for s in [-1.0, 1.0]:
		ball(visual, 0.04, Vector3(0.07 * s, 0.36, -0.44), Color("5ef2ff"), 4.0)
		for i in 3:
			var p := pivot(visual, Vector3(0.22 * s, 0.32, -0.15 + i * 0.17))
			box(p, Vector3(0.36, 0.05, 0.05), Vector3(0.17 * s, -0.12, 0), shell.darkened(0.3)).rotation.z = -0.7 * s
			_legs.append(p)
	use_sprite("mite")


func _think(delta: float) -> void:
	var dist := flat_dist()
	_leap_cd -= delta
	var walking := false
	match ai:
		"idle":
			velocity.x = move_toward(velocity.x, 0, 10 * delta)
			velocity.z = move_toward(velocity.z, 0, 10 * delta)
			if dist < aggro_range and player_alive():
				set_ai("chase")
				Sfx.play("chitter", global_position, -8.0)
		"chase":
			face_player(delta, 8.0)
			if not player_alive() or dist > aggro_range * 1.8:
				set_ai("idle")
			elif dist < 3.2 and _leap_cd <= 0.0 and is_on_floor():
				set_ai("windup")
			else:
				var d := to_player(); d.y = 0
				# circle a little instead of beelining
				var side := d.normalized().cross(Vector3.UP) * sin(_t * 1.7 + get_instance_id() % 7)
				move_dir((d.normalized() + side * 0.5).normalized(), 4.6, 30.0, delta)
				walking = true
		"windup":
			face_player(delta, 12.0)
			move_dir(-facing_vec(), 0.8, 20.0, delta)
			telegraph(_state_t / 0.45)
			if _state_t >= 0.45:
				set_ai("leap")
				var f := facing_vec()
				velocity = f * 8.5 + Vector3(0, 5.0, 0)
				Sfx.play("spit", global_position, -6.0)
		"leap":
			telegraph(0.7)
			strike(0.35, 0.55, 7.0, 4.0, false, 0.35)
			if (is_on_floor() and _state_t > 0.15) or _state_t > 1.2:
				set_ai("recover")
				_leap_cd = randf_range(1.2, 2.2)
		"recover":
			move_dir(Vector3.ZERO, 0.0, 20.0, delta)
			if _state_t > 0.5:
				set_ai("chase")
	for i in _legs.size():
		_legs[i].rotation.x = sin(_t * 22.0 + i * 1.3) * (0.5 if walking else 0.05)
	if visual:
		visual.rotation.x = -0.35 if ai == "leap" else (0.15 if ai == "windup" else 0.0)
