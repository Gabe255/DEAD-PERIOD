class_name Husk3D
extends Enemy3D
## Husk: sleek blade alien. Stalks in, rears back (YELLOW) and slashes
## with its glowing arm blades. Block it, parry it, or step out of the way.

var _cd := 0.0


func _init() -> void:
	max_hp = 60.0
	poise = 18.0
	weight = 1.4
	stagger_time = 0.45
	aggro_range = 15.0
	loot = {"scrap": [0.8, 1, 2], "fruit": [0.3, 1, 1], "xenite": [0.15, 1, 1]}


func _build() -> void:
	use_sprite("husk")


func _think(delta: float) -> void:
	var dist := flat_dist()
	_cd -= delta
	match ai:
		"idle":
			move_dir(Vector3.ZERO, 0, 10, delta)
			rig.pose_locomotion(_t * 0.4, 0.0, false, false)
			if dist < aggro_range and player_alive():
				set_ai("chase")
				Sfx.play("roar", global_position, -14.0)
		"chase":
			face_player(delta, 5.0)
			if not player_alive() or dist > aggro_range * 1.8:
				set_ai("idle")
			elif dist < 2.0 and _cd <= 0.0:
				set_ai("windup")
			else:
				var d := to_player(); d.y = 0
				move_dir(d.normalized(), 2.8 if dist > 2.0 else 0.0, 20.0, delta)
			rig.pose_locomotion(_t * 0.6, clampf(Vector2(velocity.x, velocity.z).length() / 3.0, 0, 1) * 0.7, false, false)
		"windup":
			face_player(delta, 6.0)
			move_dir(Vector3.ZERO, 0, 20, delta)
			telegraph(_state_t / 0.7)
			rig.pose_attack("club", _state_t / 0.7 * 0.28)
			if _state_t >= 0.7:
				set_ai("swing")
				Sfx.play("whoosh", global_position, -4.0)
		"swing":
			var p := 0.28 + _state_t / 0.45 * 0.72
			rig.pose_attack("club", p)
			if _state_t < 0.08:
				move_dir(facing_vec(), 4.0, 80, delta)
			else:
				move_dir(Vector3.ZERO, 0, 30, delta)
			if _state_t > 0.06 and _state_t < 0.2:
				strike(1.3, 1.0, 16.0, 5.0)
			if _state_t >= 0.45:
				set_ai("recover")
				_cd = randf_range(0.6, 1.4)
		"recover":
			rig.pose_attack("club", 0.85)
			move_dir(Vector3.ZERO, 0, 20, delta)
			if _state_t > 0.55:
				set_ai("chase")
	if ai == "stagger":
		rig.pose_hurt()
	rig.apply(delta, 14.0)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if ai == "stagger" and not dead:
		rig.pose_hurt()
		rig.apply(delta, 14.0)
