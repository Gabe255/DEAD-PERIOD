class_name Sight
extends RefCounted
## Line of sight: can a character at `from` see `to`? Walls, houses, cars, rocks and
## the ground block it (collision layer 1). Characters and zombies don't block it.


static func clear(from_node: Node3D, from: Vector3, to: Vector3) -> bool:
	if _smoked(from_node, from, to):
		return false
	var space := from_node.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	q.collide_with_areas = false
	var ex: Array[RID] = []
	if from_node is CollisionObject3D:
		ex.append((from_node as CollisionObject3D).get_rid())
	q.exclude = ex
	var h := space.intersect_ray(q)
	if h.is_empty():
		return true
	# hit the thing we're looking at (a character body) counts as seeing it
	return h.position.distance_to(to) < 0.6 or h.collider is CharacterBody3D


## Eye-to-chest check between two characters.
static func sees(a: Node3D, b: Node3D) -> bool:
	return clear(a, a.global_position + Vector3(0, 1.5, 0), b.global_position + Vector3(0, 1.1, 0))


## Does the line pass through a smoke cloud?
static func _smoked(n: Node3D, a: Vector3, b: Vector3) -> bool:
	for c in n.get_tree().get_nodes_in_group("smoke"):
		var r: float = c.get_meta("r", 3.0)
		var p: Vector3 = c.global_position
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		if (a + ab * t).distance_to(p) < r:
			return true
	return false
