class_name Enemy3D
extends CharacterBody3D
## Base enemy: gravity + movement, a hurtbox the player's hits find (layer 4),
## telegraphs (YELLOW = block/parry it, RED + "!" = unblockable, dodge it),
## poise / stagger, health bar, damage numbers and loot.

signal died(enemy: Enemy3D)

var max_hp := 40.0
var hp := 40.0
var poise := 0.0          # 0 = staggers on every hit
var weight := 1.0
var stagger_time := 0.35
var height := 1.8
var radius := 0.4
var small := false        # Bella goes for small ones on her own
var loot := {}            # id -> [chance, min, max]
var dead := false
var ai := "idle"
var aggro_range := 14.0
var player: Node3D
var rig: Rig              # humanoid enemies
var visual: Node3D        # what turns to face; rig or a custom body
var mats: Array[StandardMaterial3D] = []

var _state_t := 0.0
var _t := 0.0
var _poise_dmg := 0.0
var _struck := false
var _stagger_len := 0.35
var _flash_t := 0.0
var jolts := true          # Mite tilts its own body
var _jolt := 0.0            # hit flinch: leans back and squashes for a moment
var _jolt_side := 0.0
var _tele := 0.0
var _tele_red := false
var _yaw := 0.0
var _bar: Node3D
var _bar_fill: MeshInstance3D
var _bang: Label3D
var _retarget := 0.0

const GRAVITY := 24.0


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 16
	collision_mask = 1 | 16
	hp = max_hp
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new(); cap.radius = radius; cap.height = maxf(height, radius * 2.0)
	cs.shape = cap; cs.position = Vector3(0, height * 0.5, 0)
	add_child(cs)
	var hb := Area3D.new()
	hb.name = "Hurtbox"
	hb.collision_layer = 4; hb.collision_mask = 0; hb.monitoring = false
	var hs := CollisionShape3D.new(); var hc := CapsuleShape3D.new()
	hc.radius = radius + 0.2; hc.height = maxf(height, (radius + 0.2) * 2.0)
	hs.shape = hc; hs.position = Vector3(0, height * 0.5, 0)
	hb.add_child(hs); add_child(hb)
	_build()
	if visual == null:
		visual = rig
	elif rig == null and visual.visible:
		var shared := MeshBake.shared_material()
		MeshBake.bake(visual, shared)
		mats = [shared]
	_make_bar()
	_bang = Label3D.new()
	_bang.text = "!"
	_bang.font_size = 96; _bang.outline_size = 18
	_bang.modulate = Color("ff3b4f"); _bang.outline_modulate = Color("1a0010")
	_bang.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bang.no_depth_test = true
	_bang.pixel_size = 0.008
	_bang.position = Vector3(0, height + 0.75, 0)
	_bang.visible = false
	add_child(_bang)
	_yaw = randf() * TAU


## Swap the 3D look for the hand-drawn sprite (old body stays as an invisible skeleton for AI code).
func use_sprite(sid: String) -> void:
	if visual:
		visual.visible = false
	var r := SpriteRig.new()
	add_child(r)
	r.build({"sprite": sid})
	rig = r
	if visual == null:
		visual = r


## A generated look (NPCGen): same rig, painted by the palette shader.
func use_gen(lk: Dictionary) -> void:
	if visual:
		visual.visible = false
	var r := SpriteRig.new()
	add_child(r)
	r.build({"sprite": "gen", "gen": lk})
	rig = r
	if visual == null:
		visual = r


## Subclasses build their look here (set rig or visual, add mats).
func _build() -> void:
	pass


func _think(_delta: float) -> void:
	pass


var _lod_acc := 0.0
var _lod_i := randi() % 4


func _physics_process(delta: float) -> void:
	# far away and not hunting anyone: think 4x less often (phones can't afford 40 full-rate zombies)
	if not dead and ai != "chase" and ai != "stagger":
		var pl: Node3D = get_tree().get_first_node_in_group("player")
		if pl and global_position.distance_squared_to(pl.global_position) > 45.0 * 45.0:
			_lod_acc += delta
			_lod_i += 1
			if _lod_i % 4 != 0:
				return
			delta = _lod_acc
		_lod_acc = 0.0
	_t += delta
	_state_t += delta
	_retarget -= delta
	if _retarget <= 0.0 or player == null or not is_instance_valid(player):
		_retarget = 0.8
		_pick_target()
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	_tele = 0.0
	if not dead:
		if ai == "stagger":
			velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
			if _state_t >= _stagger_len:
				set_ai("chase")
		else:
			_think(delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
	move_and_slide()
	if global_position.y < -40.0:
		queue_free()
	if visual:
		visual.rotation.y = lerp_angle(visual.rotation.y, _yaw, 1.0 - exp(-12.0 * delta))
		if rig and rig != visual:
			rig.rotation.y = visual.rotation.y
	_flash_t = maxf(_flash_t - delta, 0.0)
	if visual and jolts and not dead and (_jolt > 0.0 or visual.rotation.x != 0.0):
		_jolt = maxf(_jolt - delta * 6.0, 0.0)
		var j := _jolt * _jolt
		visual.rotation.x = -0.28 * j
		visual.rotation.z = 0.12 * j * _jolt_side
		visual.scale = Vector3(1.0 + 0.06 * j, 1.0 - 0.05 * j, 1.0 + 0.06 * j)
	var c := Color(1, 1, 1)
	var a := 0.0
	if _flash_t > 0.0:
		a = _flash_t / 0.12
	elif _tele > 0.0:
		c = Color(1, 0.12, 0.18) if _tele_red else Color(1, 0.8, 0.15)
		a = 0.12 + 0.3 * _tele + 0.08 * sin(_t * 30.0)
	_flash(c, a)
	if rig and _tele > 0.0:
		rig.set("_windup", _tele)   # sprite rears up before attacking
	_bang.visible = _tele > 0.0 and _tele_red
	if _bar:
		_bar.visible = hp < max_hp and not dead
		_bar_fill.scale.x = maxf(hp / max_hp, 0.001)


func _flash(c: Color, a: float) -> void:
	if rig:
		rig.flash(c, a)
	for m in mats:
		m.emission = c
		m.emission_energy_multiplier = a * 2.2


# ---- helpers for subclasses -----------------------------------------------------------------
func set_ai(s: String) -> void:
	ai = s
	_state_t = 0.0
	_struck = false


func to_player() -> Vector3:
	if player == null:
		return Vector3(999, 0, 999)
	return player.global_position - global_position


func flat_dist() -> float:
	var d := to_player()
	return Vector2(d.x, d.z).length()


func face_player(delta := 1.0, rate := 10.0) -> void:
	var d := to_player()
	if Vector2(d.x, d.z).length() > 0.01:
		var want := atan2(-d.x, -d.z)
		_yaw = lerp_angle(_yaw, want, minf(1.0, rate * delta))


func facing_vec() -> Vector3:
	return Vector3(-sin(_yaw), 0, -cos(_yaw))


func move_dir(dir: Vector3, speed: float, accel: float, delta: float) -> void:
	velocity.x = move_toward(velocity.x, dir.x * speed, accel * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, accel * delta)


func player_alive() -> bool:
	if player == null or not is_instance_valid(player):
		return false
	if player is Player:
		return player.state != Player.S.DEAD
	return not player.get("down")


## Go for whoever is closest: Elijah, or a crew member who got in the way.
func _pick_target() -> void:
	var best: Node3D = get_tree().get_first_node_in_group("player")
	var bd := INF
	if best:
		bd = best.global_position.distance_to(global_position)
	for c in get_tree().get_nodes_in_group("allies"):
		if c.down:
			continue
		var d: float = c.global_position.distance_to(global_position) * 1.3
		if d < bd:
			bd = d
			best = c
	if best != player and ai in ["windup", "swing", "rear", "charge", "stomp_windup", "stomp", "leap"]:
		return   # don't switch mid-attack
	player = best


## 0..1 build-up glow. red = unblockable.
func telegraph(k: float, red := false) -> void:
	_tele = clampf(k, 0.0, 1.0)
	_tele_red = red


## Hit the player once per attack if they're inside a sphere in front of us.
func strike(reach: float, r: float, damage: float, knock: float, unblockable := false, up := 0.9) -> void:
	if _struck or player == null:
		return
	var center := global_position + facing_vec() * reach + Vector3(0, up, 0)
	var shape := SphereShape3D.new(); shape.radius = r
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis(), center)
	q.collision_mask = 8
	q.collide_with_areas = true
	q.collide_with_bodies = false
	for h in get_world_3d().direct_space_state.intersect_shape(q, 4):
		var p: Node = h.collider.get_parent()
		if p and p.has_method("take_hit"):
			if not reach_clear(p):
				return    # a wall, door or car is between us: the swing hits that instead
			_struck = true
			var d := to_player(); d.y = 0
			d = d.normalized() if d.length() > 0.01 else facing_vec()
			p.take_hit(damage, d * knock + Vector3(0, knock * 0.35, 0), self, unblockable)
			return


## True when nothing solid (walls, doors, cars: layer 1) is between this enemy's chest and `who`'s chest.
func reach_clear(who: Node) -> bool:
	if not (who is Node3D):
		return true
	var a := global_position + Vector3(0, 1.0, 0)
	var b: Vector3 = (who as Node3D).global_position + Vector3(0, 1.0, 0)
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


# ---- getting hit ----------------------------------------------------------------------------
func _damage_taken_mult() -> float:
	return 1.0


func _on_staggered() -> void:
	pass


func take_hit(damage: float, knock: Vector3, from: Node = null) -> void:
	if dead:
		return
	var crit: bool = from != null and from.get("crit_hit") == true
	damage *= _damage_taken_mult()
	hp -= damage
	_flash_t = 0.12
	_jolt = 1.0 if not crit else 1.6
	_jolt_side = randf_range(-1.0, 1.0)
	Fx.number(get_parent(), global_position + Vector3(0, height + 0.3, 0), damage, crit)
	Fx.burst(get_parent(), global_position + Vector3(0, height * 0.6, 0), Color("b4ff6a") if not crit else Color("ffb347"), 8 if not crit else 16, 4.0)
	if ai == "idle":
		set_ai("chase")
	_poise_dmg += damage
	if poise <= 0.0 or crit or _poise_dmg >= poise:
		_poise_dmg = 0.0
		velocity = knock / weight
		_stagger_len = stagger_time
		_on_staggered()
		set_ai("stagger")
	else:
		velocity += knock / (weight * 4.0)
	if hp <= 0.0:
		_die()


## Player parried us: long stagger, big opening.
func parried() -> void:
	if dead:
		return
	_poise_dmg = 0.0
	_stagger_len = 0.9
	_on_staggered()
	set_ai("stagger")


func _die() -> void:
	dead = true
	remove_from_group("enemies")
	collision_layer = 0
	$Hurtbox.collision_layer = 0
	Sfx.play("die", global_position)
	Fx.burst(get_parent(), global_position + Vector3(0, height * 0.5, 0), Color("7cffb0"), 24, 5.0)
	_drop_loot()
	died.emit(self)
	_flash(Color(0.5, 1, 0.7), 1.0)
	var tw := create_tween()
	tw.tween_interval(0.25)
	tw.tween_property(self, "scale", Vector3(1.2, 0.05, 1.2), 0.3)
	tw.tween_callback(queue_free)


func _drop_loot() -> void:
	for id in loot:
		var l: Array = loot[id]
		if randf() > float(l[0]) * Game.loot_mult():
			continue
		var n := randi_range(int(l[1]), int(l[2]))
		for i in n:
			Pickup3D.drop(get_parent(), global_position + Vector3(0, 0.8, 0), id)


func _make_bar() -> void:
	_bar = Node3D.new()
	_bar.position = Vector3(0, height + 0.35, 0)
	add_child(_bar)
	var w := clampf(max_hp / 60.0, 0.6, 1.6)
	var bg := MeshInstance3D.new()
	var q := QuadMesh.new(); q.size = Vector2(w + 0.06, 0.13)
	bg.mesh = q
	bg.material_override = _bar_mat(Color(0.05, 0.02, 0.08, 0.85))
	_bar.add_child(bg)
	_bar_fill = MeshInstance3D.new()
	var q2 := QuadMesh.new(); q2.size = Vector2(w, 0.08)
	q2.center_offset = Vector3(w * 0.5, 0, 0)
	_bar_fill.mesh = q2
	_bar_fill.position = Vector3(-w * 0.5, 0, 0.001)
	_bar_fill.material_override = _bar_mat(Color("ff4d6d"))
	_bar_fill.sorting_offset = 1.0
	_bar.add_child(_bar_fill)
	_bar.visible = false


func _bar_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.no_depth_test = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.render_priority = 1
	return m


## Box / sphere helpers for non-humanoid enemies (registered for flashes).
func mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	m.rim_enabled = true; m.rim = 0.4; m.rim_tint = 0.5
	m.emission_enabled = true
	if glow > 0.0:
		m.emission = c
		m.emission_energy_multiplier = glow
		m.set_meta("glow", true)
	else:
		mats.append(m)
	return m


func box(parent: Node3D, size: Vector3, pos: Vector3, c: Color, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new(); b.size = size
	mi.mesh = b; mi.position = pos
	mi.material_override = mat(c, glow)
	if glow > 0.0:
		mi.set_meta("glow", true)
	parent.add_child(mi)
	return mi


func ball(parent: Node3D, r: float, pos: Vector3, c: Color, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new(); s.radius = r; s.height = r * 2.0; s.radial_segments = 12; s.rings = 6
	mi.mesh = s; mi.position = pos
	mi.material_override = mat(c, glow)
	if glow > 0.0:
		mi.set_meta("glow", true)
	parent.add_child(mi)
	return mi


func pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var p := Node3D.new(); p.position = pos
	parent.add_child(p)
	return p
