extends Node3D
## A tin can on a log at camp for target practice. Shoot (or shove) it and it goes flying.

var dead := false
var height := 0.16
var small := true
var _mesh: MeshInstance3D


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var c := CylinderMesh.new(); c.top_radius = 0.06; c.bottom_radius = 0.06; c.height = 0.16; c.radial_segments = 8
	_mesh.mesh = c
	var m := StandardMaterial3D.new(); m.albedo_color = [Color("c83a2a"), Color("d8b030"), Color("3a8ac8")][randi() % 3]; m.metallic = 0.4; m.roughness = 0.5
	_mesh.material_override = m
	_mesh.position.y = 0.08
	add_child(_mesh)
	var area := Area3D.new()
	area.name = "Hurtbox"
	area.collision_layer = 4
	area.collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new(); b.size = Vector3(0.3, 0.3, 0.3)   # a bit bigger than the can so it's fair
	cs.shape = b; cs.position.y = 0.1
	area.add_child(cs)
	add_child(area)


func take_hit(_dmg: float, knock: Vector3, _from: Node = null) -> void:
	if dead:
		return
	dead = true
	$Hurtbox.collision_layer = 0
	Sfx.play("dryfire", global_position, 4.0)   # metallic tink
	var dir := knock.normalized() if knock.length() > 0.01 else Vector3(randf_range(-1, 1), 0, -1).normalized()
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "position", position + dir * 2.5 + Vector3(0, 1.2, 0), 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_property(_mesh, "rotation", Vector3(randf() * 8, randf() * 8, randf() * 8), 0.6)
	tw.chain().tween_property(self, "position:y", position.y - 0.6, 0.3).set_ease(Tween.EASE_IN)
	tw.chain().tween_interval(4.0)
	tw.chain().tween_callback(func(): visible = false)
