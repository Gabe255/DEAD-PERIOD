extends Node3D
class_name Hideout
## A closet you can climb into. Zombies that didn't watch you get in walk right past.

var _doors: Array = []


func _ready() -> void:
	add_to_group("interact")


func prompt() -> String:
	var p := get_tree().get_first_node_in_group("player")
	if p and p.hidden_in == self:
		return "E  Step out"
	return "E  Hide in the closet"


func interact(p: Node) -> void:
	if p.hidden_in == self:
		p.leave_hiding()
		_swing(0.0)
	else:
		p.hide_in(self)
		_swing(0.0)


func _swing(_a: float) -> void:
	for d in _doors:   # a little rattle as the doors open and shut
		var tw: Tween = d.create_tween()
		tw.tween_property(d, "rotation:y", d.rotation.y + d.get_meta("dir") * 0.9, 0.15)
		tw.tween_property(d, "rotation:y", d.rotation.y, 0.25)


## A tall slatted closet facing -z (local). `host` builds the boxes.
static func build(host: Node3D, at: Vector3, wood: Color, piece: Callable) -> Hideout:
	var root := Node3D.new()
	root.position = at
	host.add_child(root)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	root.add_child(body)
	for b in [[Vector3(1.1, 2.1, 0.05), Vector3(0, 1.05, 0.33)], [Vector3(0.05, 2.1, 0.7), Vector3(-0.53, 1.05, 0)],
			[Vector3(0.05, 2.1, 0.7), Vector3(0.53, 1.05, 0)], [Vector3(1.1, 0.06, 0.7), Vector3(0, 2.1, 0)],
			[Vector3(1.1, 2.1, 0.05), Vector3(0, 1.05, -0.34)]]:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new(); sh.size = b[0]
		cs.shape = sh; cs.position = b[1]
		body.add_child(cs)
		if b[1].z > -0.3:
			piece.call(root, b[0], b[1], wood)
	var h := Hideout.new()
	h.position = Vector3(0, 0.05, 0.02)
	root.add_child(h)
	for side in [-1.0, 1.0]:   # two slatted doors on hinges at the outer edges
		var hinge := Node3D.new()
		hinge.position = Vector3(0.53 * side, 0, -0.35)
		hinge.set_meta("dir", -side)
		root.add_child(hinge)
		for i in 9:
			piece.call(hinge, Vector3(0.52, 0.12, 0.03), Vector3(-0.26 * side, 0.2 + i * 0.21, 0), wood.lightened(0.06))
		piece.call(hinge, Vector3(0.04, 0.12, 0.06), Vector3(-0.47 * side, 1.05, -0.03), Color("c8a860"))
		h._doors.append(hinge)
	return h
