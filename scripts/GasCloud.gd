class_name GasCloud
extends Node3D
## A bloater's cloud: a green haze that stings anyone standing in it (zombies too) until it thins out.

var radius := 4.0
var life := 7.0
var _t := 0.0
var _tick := 0.0
var _mesh: MeshInstance3D
var _mat: StandardMaterial3D


static func spawn(parent: Node, at: Vector3, r: float, secs: float) -> GasCloud:
	var g := GasCloud.new()
	g.radius = r
	g.life = secs
	parent.add_child(g)
	g.global_position = at
	return g


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 1.0; sm.height = 1.2; sm.radial_segments = 16; sm.rings = 8
	_mesh.mesh = sm
	_mat = StandardMaterial3D.new()
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_color = Color(0.45, 0.75, 0.15, 0.0)
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh.material_override = _mat
	_mesh.position.y = 0.6
	add_child(_mesh)
	var p := CPUParticles3D.new()
	p.amount = 24
	p.lifetime = 2.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius * 0.7
	p.gravity = Vector3(0, 0.3, 0)
	p.initial_velocity_max = 0.4
	var q := QuadMesh.new(); q.size = Vector2(1.4, 1.4)
	var qm := StandardMaterial3D.new()
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.albedo_color = Color(0.5, 0.8, 0.2, 0.18)
	q.material = qm
	p.mesh = q
	p.position.y = 0.8
	add_child(p)


func _process(delta: float) -> void:
	_t += delta
	var grow := clampf(_t / 0.6, 0.0, 1.0)
	var fade := clampf((life - _t) / 1.5, 0.0, 1.0)
	_mesh.scale = Vector3.ONE * radius * (0.4 + 0.6 * grow)
	_mat.albedo_color.a = 0.28 * grow * fade
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.5
		var pl: Node3D = get_tree().get_first_node_in_group("player")
		if pl and pl.global_position.distance_to(global_position) < radius and pl.get("in_car") == null:
			Game.damage(2.0 * Game.dmg_taken_mult())
			Sfx.play("cough%d" % (randi() % 4), pl.global_position, -4.0)
			var post := get_tree().get_first_node_in_group("post")
			if post and post.has_method("hurt"):
				post.hurt(0.35)
		for e in get_tree().get_nodes_in_group("enemies"):
			if not e.dead and e.global_position.distance_to(global_position) < radius:
				e.take_hit(6.0, Vector3.ZERO, null)
	if _t >= life:
		queue_free()
