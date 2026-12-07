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


## Where can something be dropped near `origin` heading for `want` without ending up inside a wall?
## Walks the line at knee height and stops short of the first solid thing.
static func safe_spot(n: Node3D, origin: Vector3, want: Vector3) -> Vector3:
	var space := n.get_world_3d().direct_space_state
	var a := origin + Vector3(0, 0.6, 0)
	var b := Vector3(want.x, origin.y + 0.6, want.z)
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	q.collide_with_areas = false
	var h := space.intersect_ray(q)
	if h.is_empty():
		return Vector3(want.x, origin.y + 0.3, want.z)
	var back: Vector3 = h.position - (b - a).normalized() * 0.55
	if back.distance_to(a) < 0.5:
		back = a
	return Vector3(back.x, origin.y + 0.3, back.z)


## Is there a wall right in front of `at` going in `dir`? (for things that walk without physics)
static func blocked(n: Node3D, at: Vector3, dir: Vector3, reach := 0.6) -> bool:
	var space := n.get_world_3d().direct_space_state
	var a := at + Vector3(0, 0.7, 0)
	var q := PhysicsRayQueryParameters3D.create(a, a + dir.normalized() * reach, 1)
	q.collide_with_areas = false
	return not space.intersect_ray(q).is_empty()
