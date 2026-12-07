class_name House
extends Node3D
## A little suburban house you can break into: kick the front door in (E), loot what's inside.
## Kicking is loud - zombies nearby come to check it out. Sometimes one is already inside.

const SIDING := [Color("8aa0ae"), Color("b8ac90"), Color("8a9a7c"), Color("b4b0a8"), Color("a88a7c")]
const W := 8.0     # width (x)
const D := 7.0     # depth (z), front door faces +z
const WALL_H := 3.0
var world: Node
var door: StaticBody3D
var broken := false
var _wall_mat: StandardMaterial3D


func _ready() -> void:
	_wall_mat = StandardMaterial3D.new()
	_wall_mat.albedo_color = SIDING[randi() % SIDING.size()]
	_wall_mat.roughness = 0.95
	var body := StaticBody3D.new()
	body.collision_layer = 1
	add_child(body)
	var hx := W * 0.5; var hz := D * 0.5; var t := 0.2
	var dw := 1.4   # door gap
	_piece(body, Vector3(W, 0.15, D), Vector3(0, 0.075, 0), Color("8a6a4a"), "planks")             # floor
	_piece(body, Vector3(t, WALL_H, D), Vector3(-hx, WALL_H * 0.5, 0), _wall_mat.albedo_color, "siding")
	_piece(body, Vector3(t, WALL_H, D), Vector3(hx, WALL_H * 0.5, 0), _wall_mat.albedo_color, "siding")
	_piece(body, Vector3(W, WALL_H, t), Vector3(0, WALL_H * 0.5, -hz), _wall_mat.albedo_color, "siding")
	var side := (W - dw) * 0.5
	_piece(body, Vector3(side, WALL_H, t), Vector3(-hx + side * 0.5, WALL_H * 0.5, hz), _wall_mat.albedo_color, "siding")
	_piece(body, Vector3(side, WALL_H, t), Vector3(hx - side * 0.5, WALL_H * 0.5, hz), _wall_mat.albedo_color, "siding")
	_piece(body, Vector3(dw, WALL_H - 2.2, t), Vector3(0, 2.2 + (WALL_H - 2.2) * 0.5, hz), _wall_mat.albedo_color, "siding")
	_piece(body, Vector3(2.4, 0.2, 1.6), Vector3(0, 0.1, hz + 0.9), Color("9a9a96"))               # porch step
	# windows (some boarded up)
	for wx in [-2.6, 2.6]:
		_piece(null, Vector3(1.3, 1.0, 0.06), Vector3(wx, 1.6, hz + 0.11), Color("3a4a62"))
		if randf() < 0.5:
			_piece(null, Vector3(1.5, 0.16, 0.08), Vector3(wx, 1.6, hz + 0.15), Color("7a5a3a"))
	_piece(null, Vector3(0.06, 1.0, 1.3), Vector3(-hx - 0.11, 1.6, 0), Color("3a4a62"))
	_piece(null, Vector3(0.06, 1.0, 1.3), Vector3(hx + 0.11, 1.6, 0), Color("3a4a62"))
	# gable roof
	var roof := MeshInstance3D.new()
	var pr := PrismMesh.new(); pr.size = Vector3(W + 1.0, 2.0, D + 1.0)
	roof.mesh = pr
	var rm := StandardMaterial3D.new(); rm.albedo_color = Color("5a4a44").lerp(Color("4a4a56"), randf())
	Tex.apply(rm, "shingles", 0.9)
	roof.material_override = rm
	roof.position.y = WALL_H + 1.0
	add_child(roof)
	_piece(body, Vector3(W, 0.12, D), Vector3(0, WALL_H, 0), Color("d8d0c0"))    # ceiling
	# the front door: a solid slab until you kick it in
	door = StaticBody3D.new()
	door.collision_layer = 1
	door.position = Vector3(0, 1.1, hz)
	add_child(door)
	_piece(door, Vector3(dw - 0.1, 2.2, 0.12), Vector3.ZERO, Color("6a4428"), "planks")
	var knob := _piece(null, Vector3(0.1, 0.1, 0.1), Vector3(0.45, 0, 0.1), Color("d8b860"))
	knob.reparent(door, false)
	var dn := Node3D.new()
	dn.set_script(load("res://scripts/HouseDoor.gd"))
	dn.set("house", self)
	dn.position = Vector3(0, 0.0, hz + 0.9)
	add_child(dn)
	# inside: furniture and loot
	_piece(body, Vector3(2.2, 0.8, 0.9), Vector3(-2.4, 0.45, -2.6), Color("6a4a6a"))   # couch
	_piece(body, Vector3(1.2, 0.8, 0.7), Vector3(2.6, 0.45, -2.8), Color("7a5a3a"))    # dresser
	_piece(body, Vector3(1.4, 0.75, 0.9), Vector3(1.0, 0.4, 0.2), Color("8a6a46"))     # table


func stock() -> void:
	# called after the house is placed in the world
	var spots := [Vector3(-2.4, 0.2, -1.6), Vector3(2.6, 0.2, -1.8), Vector3(-2.6, 0.2, 1.8), Vector3(1.0, 0.2, 1.4)]
	spots.shuffle()
	var n := 1 + randi() % 2 + (1 if randf() < 0.35 * Game.loot_mult() else 0)
	for i in n:
		Loot.place(get_parent(), to_global(spots[i]), "box")
	if randf() < 0.45:
		var m: String = ["bat", "bat", "crowbar", "machete"][randi() % 4]
		Loot.place(get_parent(), to_global(spots[n % spots.size()]), "melee:" + m)
	if randf() < [0.2, 0.35, 0.55][Game.difficulty]:
		var z = Zombie3D.new().setup("walker")
		get_parent().add_child(z)
		z.global_position = to_global(Vector3(0, 0.5, -1.0))


func kick_in(by: Node) -> void:
	if broken:
		return
	broken = true
	Sfx.play("door_kick", door.global_position, 2.0)
	Fx.burst(get_parent(), door.global_position, Color("7a5a3a"), 16, 4.0)
	door.collision_layer = 0
	var tw := door.create_tween()
	tw.tween_property(door, "position", door.position + Vector3(0, -0.95, -0.9), 0.25)
	tw.parallel().tween_property(door, "rotation:x", -PI * 0.5, 0.25)
	if by and by.has_method("shake"):
		by.shake(0.3)
	# noise: zombies close by come looking
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(global_position) < 26.0 and e.get("ai") == "idle":
			e.set_ai("chase")
	var b = get_tree().current_scene.get("banter")
	if b and randf() < 0.5:
		b.react("house")


func _piece(parent: Node, size: Vector3, pos: Vector3, c: Color, tex := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.95
	if tex != "":
		Tex.apply(m, tex, 1.0)
	mi.material_override = m
	mi.position = pos
	if parent:
		parent.add_child(mi)
		if parent is StaticBody3D:
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new(); sh.size = size
			cs.shape = sh; cs.position = pos
			parent.add_child(cs)
	else:
		add_child(mi)
	return mi
