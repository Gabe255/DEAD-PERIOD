class_name Fx
extends RefCounted
## Little particle bursts and floating damage numbers.

static func burst(parent: Node, pos: Vector3, col: Color, n := 16, speed := 4.0) -> void:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.amount = n
	p.lifetime = 0.7
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -12, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var m := BoxMesh.new(); m.size = Vector3(0.08, 0.08, 0.08)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.5
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	p.mesh = m
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.get_tree().create_timer(1.2).timeout.connect(p.queue_free)


static func number(parent: Node, pos: Vector3, v: float, crit: bool) -> void:
	var l := Label3D.new()
	l.text = str(int(round(v))) + ("!" if crit else "")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.0016 if crit else 0.0012
	l.font_size = 48
	l.outline_size = 14
	l.modulate = Color("FF9F1C") if crit else Color("FFD166")
	l.outline_modulate = Color("10002B")
	parent.add_child(l)
	l.global_position = pos + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
	var tw := l.create_tween()
	tw.tween_property(l, "global_position:y", l.global_position.y + 0.9, 0.6).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.6).set_delay(0.25)
	tw.tween_callback(l.queue_free)


## A bright streak from a gun to whatever it hit (fades in a blink).
static func tracer(parent: Node, from: Vector3, to: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var len := from.distance_to(to)
	if len < 0.1:
		return
	var c := CylinderMesh.new(); c.top_radius = 0.018; c.bottom_radius = 0.018; c.height = len; c.radial_segments = 4; c.rings = 1
	mi.mesh = c
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.9, 0.55, 0.9)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	var mid := (from + to) * 0.5
	var dir := (to - from).normalized()
	mi.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, dir)), mid)
	var tw := mi.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, 0.09)
	tw.tween_callback(mi.queue_free)


static var _holes: Array = []
static var _splats: Array = []

## A bullet hitting something. Flesh: a red mist puff, droplets, and a splat on the ground below.
## Anything else: a dust puff, a couple of sparks, and a bullet hole that stays a while.
static func impact(parent: Node, pos: Vector3, normal: Vector3, flesh: bool) -> void:
	if normal == Vector3.ZERO:
		normal = Vector3.UP
	if flesh:
		_mist(parent, pos, Color(0.45, 0.04, 0.03, 0.55), 6, 0.22, 1.2)
		burst(parent, pos, Color("7a1a14"), 8, 3.0)
		var space := (parent as Node3D).get_world_3d().direct_space_state if parent is Node3D else null
		if space:
			var q := PhysicsRayQueryParameters3D.create(pos, pos + Vector3(0, -3, 0), 1)
			var h := space.intersect_ray(q)
			if not h.is_empty():
				_mark(parent, h.position + h.normal * 0.02, h.normal, randf_range(0.5, 0.9), Color(0.32, 0.03, 0.02, 0.85), _splats, 24, 25.0)
	else:
		_mist(parent, pos + normal * 0.05, Color(0.75, 0.72, 0.65, 0.5), 5, 0.18, 0.9)
		var sp := CPUParticles3D.new()
		sp.one_shot = true; sp.emitting = false; sp.amount = 4; sp.lifetime = 0.25; sp.explosiveness = 1.0
		sp.direction = normal; sp.spread = 40.0; sp.initial_velocity_min = 4.0; sp.initial_velocity_max = 8.0
		sp.gravity = Vector3(0, -14, 0)
		var bm := BoxMesh.new(); bm.size = Vector3(0.02, 0.02, 0.06)
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color("ffd880"); m.emission_enabled = true; m.emission = Color("ffb040"); m.emission_energy_multiplier = 4.0
		bm.material = m; sp.mesh = bm
		sp.particle_flag_align_y = true
		parent.add_child(sp); sp.global_position = pos; sp.emitting = true
		sp.get_tree().create_timer(0.6).timeout.connect(sp.queue_free)
		_mark(parent, pos + normal * 0.015, normal, 0.09, Color(0.05, 0.05, 0.05, 0.9), _holes, 40, 60.0)


static func _mist(parent: Node, pos: Vector3, col: Color, n: int, size: float, life: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true; p.emitting = false; p.amount = n; p.lifetime = life; p.explosiveness = 0.9
	p.direction = Vector3.UP; p.spread = 90.0; p.initial_velocity_min = 0.4; p.initial_velocity_max = 1.2
	p.gravity = Vector3(0, -0.6, 0); p.damping_min = 1.5; p.damping_max = 2.5
	var sc := Curve.new(); sc.add_point(Vector2(0, 0.5)); sc.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = sc
	var g := Gradient.new(); g.set_color(0, col); g.set_color(1, Color(col.r, col.g, col.b, 0.0))
	p.color_ramp = g
	var qm := QuadMesh.new(); qm.size = Vector2(size, size)
	var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.albedo_texture = Stealth.soft_dot()
	qm.material = m; p.mesh = qm
	parent.add_child(p); p.global_position = pos; p.emitting = true
	p.get_tree().create_timer(life + 0.4).timeout.connect(p.queue_free)


## A flat mark on a surface (bullet hole, blood splat). Oldest goes when there are too many.
static func _mark(parent: Node, pos: Vector3, normal: Vector3, size: float, col: Color, pool: Array, cap: int, life: float) -> void:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new(); qm.size = Vector2(size, size)
	q.mesh = qm
	var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col; m.albedo_texture = Stealth.soft_dot(); m.roughness = 0.6
	q.material_override = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(q)
	q.global_position = pos
	var up := Vector3.UP if absf(normal.dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
	q.look_at(pos - normal, up)    # a quad faces +z: point it out of the surface
	q.rotate_object_local(Vector3.FORWARD, randf() * TAU)
	pool.append(q)
	while pool.size() > cap:
		var old = pool.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	var tw := q.create_tween()
	tw.tween_interval(life)
	tw.tween_property(m, "albedo_color:a", 0.0, 3.0)
	tw.tween_callback(q.queue_free)
