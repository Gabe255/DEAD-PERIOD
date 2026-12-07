class_name Pickup3D
extends Node3D
## Loot that pops out, settles on the ground, and flies to you when you get close.

const COLORS := {"scrap": Color("b8c0cc"), "ammo": Color("e8c060"), "shells": Color("d84a3a"), "rifle": Color("8ad84a"), "part": Color("6ad8ff"), "fruit": Color("d8a050"), "wood": Color("a0703a"), "fiber": Color("9ae36a"), "stone": Color("8a8498"), "meat": Color("d8605a")}
var id := "scrap"
var _vel := Vector3.ZERO
var _ground := 0.0
var _t := 0.0
var _settled := false
var _mesh: MeshInstance3D


static func drop(parent: Node, pos: Vector3, item: String) -> Pickup3D:
	var p := Pickup3D.new()
	p.id = item
	parent.add_child(p)
	p.global_position = pos
	var a := randf() * TAU
	p._vel = Vector3(cos(a) * randf_range(1.0, 3.0), randf_range(4.0, 6.0), sin(a) * randf_range(1.0, 3.0))
	return p


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var c: Color = COLORS.get(id, Color.WHITE)
	if id == "fruit":   # canned food
		var s := CylinderMesh.new(); s.top_radius = 0.1; s.bottom_radius = 0.1; s.height = 0.2; s.radial_segments = 10
		_mesh.mesh = s
	elif id == "xenite":
		var pr := PrismMesh.new(); pr.size = Vector3(0.2, 0.36, 0.2)
		_mesh.mesh = pr
	else:
		var b := BoxMesh.new(); b.size = Vector3(0.22, 0.14, 0.22)
		_mesh.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 1.4
	_mesh.material_override = m
	add_child(_mesh)
	_ground = _find_ground(global_position)


func _find_ground(from: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(from + Vector3(0, 2, 0), from + Vector3(0, -40, 0), 1)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return h.position.y if h else from.y - 1.0


func _physics_process(delta: float) -> void:
	_t += delta
	_mesh.rotation.y += delta * 2.5
	var pl: Node3D = get_tree().get_first_node_in_group("player")
	if pl and _t > 0.5:
		var target := pl.global_position + Vector3(0, 0.9, 0)
		var d := target - global_position
		if d.length() < 0.6:
			Game.add_item(id)
			Sfx.play("pickup", global_position, -8.0)
			queue_free()
			return
		if d.length() < 3.2:
			_settled = false
			global_position += d.normalized() * minf(d.length(), (6.0 + _t * 4.0) * delta)
			return
	if not _settled:
		_vel.y -= 20.0 * delta
		global_position += _vel * delta
		if global_position.y <= _ground + 0.25 and _vel.y < 0:
			_ground = _find_ground(global_position)
			global_position.y = _ground + 0.25
			_vel *= Vector3(0.5, -0.3, 0.5)
			if absf(_vel.y) < 0.8:
				_settled = true
	else:
		global_position.y = _ground + 0.3 + sin(_t * 3.0) * 0.06
	if _t > 90.0:
		queue_free()
