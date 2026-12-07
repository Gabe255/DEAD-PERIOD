class_name Loot
extends Node3D
## Things to find lying around: a gun ("gun:shotgun") or a supply box ("box") you crack open with E.

var kind := "box"
var _used := false
var _mesh: Node3D
var _t := 0.0

const BOX_TABLE := [["ammo", 6, 12], ["ammo", 6, 12], ["shells", 3, 6], ["rifle", 10, 20], ["fruit", 1, 2],
	["fruit", 1, 2], ["bandage", 1, 1], ["scrap", 2, 4], ["fiber", 2, 3]]


static func place(parent: Node, pos: Vector3, k: String) -> Loot:
	var l := Loot.new()
	l.kind = k
	parent.add_child(l)
	l.global_position = pos
	return l


func _ready() -> void:
	add_to_group("interact")
	_mesh = Node3D.new()
	add_child(_mesh)
	if kind == "car":
		pass   # the car itself is the thing you search
	elif kind == "box":
		_box(Vector3(0.9, 0.55, 0.6), Vector3(0, 0.28, 0), Color("6a7a4a"))       # army-green crate
		_box(Vector3(0.94, 0.08, 0.64), Vector3(0, 0.5, 0), Color("4a5a34"))
		_box(Vector3(0.2, 0.2, 0.02), Vector3(0, 0.3, -0.31), Color("e8e0c8"))    # label
		rotation.y = randf() * TAU
	elif kind.begins_with("melee:"):
		var mid := kind.substr(6)
		var c: Color = {"bat": Color("b88a50"), "machete": Color("8a8e96"), "crowbar": Color("8a1e1a"), "knife": Color("c0c4cc")}.get(mid, Color.GRAY)
		_box(Vector3(0.08, 0.08, 0.95), Vector3(0, 0.55, 0), c)
		_box(Vector3(0.1, 0.1, 0.25), Vector3(0, 0.55, 0.45), Color("2a2420"))
		_label(Player.MELEE[mid]["name"].to_upper())
	elif kind == "part":
		_box(Vector3(0.4, 0.26, 0.3), Vector3(0, 0.5, 0), Color("3a3a40"))       # radio part: a little box
		_box(Vector3(0.3, 0.04, 0.2), Vector3(0, 0.64, 0), Color("2a8a4a"))      # circuit board
		_box(Vector3(0.03, 0.36, 0.03), Vector3(0.12, 0.8, 0), Color("c0c0c8"))  # antenna
		_label("RADIO PART")
	else:
		var g := kind.substr(4)
		var c: Color = {"shotgun": Color("5a3a22"), "ar": Color("2a2c30")}.get(g, Color("333333"))
		var len := 1.0 if g == "shotgun" else 0.9
		_box(Vector3(0.12, 0.14, len), Vector3(0, 0.6, 0), c)
		_box(Vector3(0.1, 0.22, 0.12), Vector3(0, 0.48, 0.12), Color("222226"))
		if g == "ar":
			_box(Vector3(0.08, 0.26, 0.1), Vector3(0, 0.45, -0.1), Color("1a1a1e"))   # magazine
		_label(Player.GUNS[g]["name"].to_upper())


func _label(text: String) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = 40; lbl.outline_size = 10
	lbl.modulate = Color("ffe6a0"); lbl.outline_modulate = Color("201008")
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.pixel_size = 0.01
	lbl.position.y = 1.15
	add_child(lbl)
	# glowing ring on the ground (no real light: adding / removing lights stalls phones)
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new(); t.inner_radius = 0.45; t.outer_radius = 0.6; t.rings = 24; t.ring_segments = 4
	ring.mesh = t
	ring.scale.y = 0.15
	ring.position.y = 0.06
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.85, 0.5, 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = m
	add_child(ring)


func _box(size: Vector3, pos: Vector3, c: Color) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new(); b.size = size
	mi.mesh = b
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.9
	if kind == "box" and size.y > 0.3:
		Tex.apply(m, "crate", 1.0, false)
		m.uv1_scale = Vector3(3, 2, 1)   # one crate face per box side
	mi.material_override = m
	mi.position = pos
	_mesh.add_child(mi)


func _process(delta: float) -> void:
	_t += delta
	if kind != "box" and not _used:
		_mesh.rotation.y += delta * 1.5
		_mesh.position.y = sin(_t * 2.0) * 0.06


func prompt() -> String:
	if _used:
		return ""
	if kind == "box":
		return "E  Open supply box"
	if kind == "car":
		return "E  Search the car"
	if kind == "part":
		return "E  Take the radio part"
	if kind.begins_with("melee:"):
		return "E  Pick up " + Player.MELEE[kind.substr(6)]["name"].to_lower()
	return "E  Pick up " + Player.GUNS[kind.substr(4)]["name"]


func interact(p: Node) -> void:
	if _used:
		return
	_used = true
	if kind == "car":
		Sfx.play("door_kick", global_position, -8.0)
		var got := false
		for i in 1 + (1 if randf() < 0.5 * Game.loot_mult() else 0):
			if randf() < 0.25:
				continue
			got = true
			var r: Array = BOX_TABLE[randi() % BOX_TABLE.size()]
			var amt := randi_range(int(r[1]), int(r[2]))
			if r[0] in ["ammo", "shells", "rifle"]:
				Game.add_item(r[0], amt)
			else:
				for k in amt:
					Pickup3D.drop(get_parent(), global_position + Vector3(0, 0.8, 0), r[0])
		if not got:
			Game.toast.emit("Nothing useful in this one.")
		remove_from_group("interact")
		return
	if kind == "box":
		Sfx.play("break_hard", global_position, -6.0)
		var n := 2 + (1 if randf() < 0.5 * Game.loot_mult() else 0)
		for i in n:
			var r: Array = BOX_TABLE[randi() % BOX_TABLE.size()]
			var amt := randi_range(int(r[1]), int(r[2]))
			if r[0] in ["ammo", "shells", "rifle"]:
				Game.add_item(r[0], amt)
			else:
				for k in amt:
					Pickup3D.drop(get_parent(), global_position + Vector3(0, 0.8, 0), r[0])
		var tw := create_tween()
		tw.tween_property(_mesh, "scale", Vector3(1.1, 0.2, 1.1), 0.25)
		tw.tween_interval(20.0)
		tw.tween_callback(queue_free)
	elif kind.begins_with("melee:"):
		p.give_melee(kind.substr(6))
		_vanish(p)
	elif kind == "part":
		Game.add_item("part", 1)
		Sfx.play("pickup", global_position)
		_vanish(p)
	else:
		p.give_gun(kind.substr(4))
		_vanish(p)


## Picked up: hide instead of deleting. Deleting a node with a 3D label right as it's used
## is the most likely cause of the phone-browser crash on picking up guns and radio parts.
func _vanish(p: Node) -> void:
	remove_from_group("interact")
	if p and p.get("focus") == self:
		p.focus = null
	visible = false
	set_process(false)
	position.y -= 200.0
