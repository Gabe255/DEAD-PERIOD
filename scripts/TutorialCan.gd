extends Node3D
## A tin can on a log at camp for target practice. Shoot (or shove) it and it goes flying.

var dead := false
var height := 0.26
var small := true
var _mesh: MeshInstance3D


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var c := CylinderMesh.new(); c.top_radius = 0.1; c.bottom_radius = 0.1; c.height = 0.26; c.radial_segments = 10
	_mesh.mesh = c
	var m := StandardMaterial3D.new(); m.albedo_color = [Color("c83a2a"), Color("d8b030"), Color("3a8ac8")][randi() % 3]; m.metallic = 0.4; m.roughness = 0.5
	_mesh.material_override = m
	_mesh.position.y = 0.13
	add_child(_mesh)
	var area := Area3D.new()
	area.name = "Hurtbox"
	area.collision_layer = 4
	area.collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new(); b.size = Vector3(0.42, 0.42, 0.42)   # a bit bigger than the can so it's fair
	cs.shape = b; cs.position.y = 0.15
	area.add_child(cs)
	add_child(area)


func take_hit(_dmg: float, knock: Vector3, _from: Node = null) -> void:
	if dead:
		return
	dead = true
	$Hurtbox.collision_layer = 0
	Sfx.play("dryfire", global_position, 4.0)   # metallic tink
	var dir := knock.normalized() if knock.length() > 0.01 else Vector3(randf_range(-1, 1), 0, -1).normalized()
	dir.y = 0
	_vel = dir.normalized() * randf_range(4.0, 6.0) + Vector3(0, randf_range(4.5, 6.0), 0)
	_spin = Vector3(randf_range(-14, 14), randf_range(-8, 8), randf_range(-14, 14))
	_life = 6.0
	set_process(true)


var _vel := Vector3.ZERO
var _spin := Vector3.ZERO
var _life := 0.0


## Flies, tumbles and bounces off the ground a few times, then rolls to a stop.
func _process(delta: float) -> void:
	if not dead:
		return
	_life -= delta
	if _life <= 0.0:
		visible = false
		set_process(false)
		return
	_vel.y -= 16.0 * delta
	position += _vel * delta
	_mesh.rotation += _spin * delta
	var w := get_tree().current_scene
	var ground: float = w.height_at(global_position.x, global_position.z) if w and w.has_method("height_at") else 0.0
	if global_position.y < ground and _vel.y < 0.0:
		global_position.y = ground
		if absf(_vel.y) > 1.2:
			Sfx.play("dryfire", global_position, -6.0)   # tink on the bounce
		_vel.y = -_vel.y * 0.45
		_vel.x *= 0.7; _vel.z *= 0.7
		_spin *= 0.6
		if absf(_vel.y) < 0.6:
			_vel.y = 0.0
