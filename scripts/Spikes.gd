class_name Spikes
extends Node3D
## Spike barricade: wood stakes that hurt enemies touching them. Wears out.

var durability := 30
var _area: Area3D
var _cd := {}


func _ready() -> void:
	var m := StandardMaterial3D.new(); m.albedo_color = Color("6a4a30")
	var tip := StandardMaterial3D.new(); tip.albedo_color = Color("d8c8a8")
	for i in 7:
		var x := -1.5 + i * 0.5
		var s := MeshInstance3D.new()
		var c := CylinderMesh.new(); c.top_radius = 0.0; c.bottom_radius = 0.12; c.height = 1.4; c.radial_segments = 5
		s.mesh = c
		s.material_override = tip if i % 2 == 0 else m
		s.position = Vector3(x, 0.55, 0)
		s.rotation.x = -0.5 + randf_range(-0.1, 0.1)
		add_child(s)
	var bar := MeshInstance3D.new()
	var b := BoxMesh.new(); b.size = Vector3(3.4, 0.14, 0.14)
	bar.mesh = b; bar.material_override = m
	bar.position = Vector3(0, 0.35, 0.2)
	add_child(bar)
	_area = Area3D.new()
	_area.collision_layer = 0
	_area.collision_mask = 16
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = Vector3(3.6, 1.6, 1.4)
	cs.shape = bs; cs.position.y = 0.8
	_area.add_child(cs)
	add_child(_area)


func _physics_process(delta: float) -> void:
	for k in _cd.keys():
		_cd[k] -= delta
	for b in _area.get_overlapping_bodies():
		if b is Enemy3D and not b.dead and _cd.get(b, 0.0) <= 0.0:
			_cd[b] = 0.7
			var d: Vector3 = b.global_position - global_position
			d.y = 0
			b.take_hit(7.0, d.normalized() * 6.0 + Vector3(0, 2, 0), self)
			durability -= 1
			if durability <= 0:
				Fx.burst(get_parent(), global_position + Vector3(0, 0.6, 0), Color("8a6040"), 20, 4.0)
				Sfx.play("break_hard", global_position)
				queue_free()
				return
