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
}


func _init() -> void:
	aggro_range = 22.0
	loot = {"ammo": [0.45, 2, 5], "rifle": [0.12, 4, 8], "scrap": [0.5, 1, 2], "fruit": [0.2, 1, 1], "fiber": [0.25, 1, 2]}


func setup(k: String) -> Zombie3D:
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
	use_sprite("z_" + kind)
	_groan_t = randf_range(1.0, 6.0)


var _los_t := 0.0


func _think(delta: float) -> void:
	_animate()
	var dist := flat_dist()
	_cd -= delta
	_groan_t -= delta
	if _groan_t <= 0.0 and dist < 30.0:
		_groan_t = randf_range(4.0, 9.0)
		Sfx.play("groan%d" % (randi() % 3), global_position, -10.0 if kind != "tank" else -4.0)
	match ai:
		"idle":
			_wander_t -= delta
			if _wander_t <= 0.0:
				_wander_t = randf_range(2.0, 5.0)
				var a := randf() * TAU
				_wander = Vector3(cos(a), 0, sin(a)) if randf() < 0.6 else Vector3.ZERO
			move_dir(_wander, 0.7, 6.0, delta)
			if _wander != Vector3.ZERO:
				_yaw = lerp_angle(_yaw, atan2(-_wander.x, -_wander.z), delta * 3.0)
			if dist < aggro_range and player_alive():
				_los_t -= delta
				if dist < 2.5:
					set_ai("chase")   # bumped right into you
				elif _los_t <= 0.0:
					_los_t = 0.3
					if Sight.sees(self, player):
						set_ai("chase")
		"chase":
			face_player(delta, 6.0)
			var me := Vector2(global_position.x, global_position.z)
			if not player_alive() or dist > aggro_range * 2.0:
				set_ai("idle")
			elif _player_safe():
				# stop at the fence line; walk back out if already inside
				if me.distance_to(CAMP) < SAFE_R + 3.0:
					var out := (me - CAMP).normalized()
					move_dir(Vector3(out.x, 0, out.y), _speed * 0.8, 10.0, delta)
				else:
					move_dir(Vector3.ZERO, 0, 10.0, delta)
			elif dist < (1.7 if kind != "tank" else 2.3) and _cd <= 0.0 and not Game.busy:
				set_ai("windup")
				if randf() < 0.6:
					Sfx.play("snarl", global_position, -6.0 if kind != "tank" else 0.0)
			else:
				var d := to_player(); d.y = 0
				move_dir(d.normalized(), _speed, 12.0, delta)
				if is_on_wall() and is_on_floor():
					velocity.y = 5.0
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
	match ai:
		"windup":
			rig.pose_attack("attack", 0.15 + 0.35 * _state_t / (0.45 if kind != "tank" else 0.75))
		"swing":
			rig.pose_attack("attack", 0.5 + 0.5 * clampf(_state_t / 0.3, 0.0, 1.0))
		_:
			var spd := Vector2(velocity.x, velocity.z).length()
			rig.pose_locomotion(0.0, clampf(spd / 2.6, 0.0, 1.0) if kind != "runner" else (1.0 if spd > 0.5 else 0.0), false, false)


func _player_safe() -> bool:
	if horde:
		return false
	if Game.busy:
		return true
	if player == null or not is_instance_valid(player):
		return false
	return Vector2(player.global_position.x, player.global_position.z).distance_to(CAMP) < SAFE_R


func take_hit(damage: float, knock: Vector3, from: Node = null) -> void:
	_head_hit = from != null and from.get("crit_hit") == true
	super.take_hit(damage, knock, from)


func _on_staggered() -> void:
	if rig:
		rig.pose_hurt()


## Falls over and lies there a moment instead of squashing flat.
func _die() -> void:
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
		if _head_hit and rig.has_anim("death_hs"):
			rig._play("death_hs")
			Fx.burst(get_parent(), global_position + Vector3(0, height * 0.9, 0), Color("8a1a14"), 22, 4.5)
			Sfx.play("splat", global_position, 0.0)
		else:
			rig.pose_dead()
	if _bar:
		_bar.visible = false
	var tw := create_tween()
	tw.tween_interval(6.0)
	tw.tween_property(self, "position:y", position.y - 0.6, 1.5)
	tw.tween_callback(queue_free)
	var w := get_tree().current_scene
	if w and w.has_method("zombie_killed"):
		w.zombie_killed(self)
