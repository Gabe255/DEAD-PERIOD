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
