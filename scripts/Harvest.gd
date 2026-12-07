class_name Harvest
extends Node3D
## Something you can hit for materials: trees (wood), rocks (stone),
## xenite crystals and bushes (fiber, sometimes glowfruit). Grows back later.

var kind := "tree"
var hits := 3
var max_hits := 3
var item := "wood"
var radius := 0.7
var mm_parts: Array = []          # [MultiMesh, index, Transform3D]
var visuals: Array[Node3D] = []   # standalone meshes
var blocker: CollisionShape3D
var down := false
var _shake := 0.0
var _area: Area3D

const REGROW := 150.0
var berries := 0          # berry bushes: pick them by hand (E) without wrecking the bush
var berry_meshes: Array[Node3D] = []


func _ready() -> void:
	_area = Area3D.new()
	_area.collision_layer = 4
	_area.collision_mask = 0
	_area.monitoring = false
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new(); cyl.radius = radius; cyl.height = 2.4
	cs.shape = cyl; cs.position.y = 1.0
	_area.add_child(cs)
	add_child(_area)
	set_process(false)
	if item == "fruit":
		berries = 3
		add_to_group("interact")


func prompt() -> String:
	return "E  Pick berries" if berries > 0 and not down else ""


func interact(_p: Node) -> void:
	if berries <= 0:
		return
	var n := berries
	berries = 0
	Game.add_item("berries", n)
	Sfx.ui("pickup", -2.0)
	for b in berry_meshes:
		b.visible = false
	get_tree().create_timer(REGROW).timeout.connect(func():
		berries = 3
		if not down:
			for b in berry_meshes:
				b.visible = true)


func take_hit(_damage: float, _knock: Vector3, from: Node = null) -> void:
	if down or not (from is Player):
		return
	hits -= 1
	_shake = 0.3
	set_process(true)
	var top := global_position + Vector3(0, 1.2, 0)
	var chip: Color = {"tree": Color("8a6040"), "rock": Color("8a8498"), "crystal": Color("5ef2ff"), "bush": Color("6ae3a0")}[kind]
	Fx.burst(get_parent(), top, chip, 10, 4.0)
	match kind:
		"tree": Sfx.play("kick", global_position, -4.0)
		"rock": Sfx.play("break_hard", global_position, -8.0)
		"crystal": Sfx.play("break_crystal", global_position, -6.0)
		_: Sfx.play("pickup", global_position, -12.0)
	if kind != "bush":
		Pickup3D.drop(get_parent(), top, item)
	if hits <= 0:
		_break()


func _break() -> void:
	down = true
	_area.collision_layer = 0
	if blocker:
		blocker.disabled = true
	var at := global_position + Vector3(0, 1.0, 0)
	match kind:
		"tree":
			Sfx.play("tree_fall", global_position, -2.0)
			_fall_effect()
			for i in 2:
				Pickup3D.drop(get_parent(), at, "wood")
			if randf() < 0.3:
				Pickup3D.drop(get_parent(), at, "fiber")
		"rock":
			Sfx.play("break_hard", global_position)
			Pickup3D.drop(get_parent(), at, "stone")
			if randf() < 0.35:
				Pickup3D.drop(get_parent(), at, "scrap")
		"crystal":
			Sfx.play("break_crystal", global_position)
			Pickup3D.drop(get_parent(), at, "scrap")
		"bush":
			for i in 2:
				Pickup3D.drop(get_parent(), at, "fiber")
			if berries > 0:
				Game.add_item("berries", berries)
				berries = 0
	Fx.burst(get_parent(), at, Color("c8a8ff"), 14, 4.0)
	_hide(true)
	get_tree().create_timer(REGROW).timeout.connect(_try_regrow)


func _hide(h: bool) -> void:
	for p in mm_parts:
		var mm: MultiMesh = p[0]
		var t: Transform3D = p[2]
		mm.set_instance_transform(p[1], t.scaled_local(Vector3.ONE * 0.001) if h else t)
	for v in visuals:
		v.visible = not h


func _try_regrow() -> void:
	var pl: Node3D = get_tree().get_first_node_in_group("player")
	if pl and pl.global_position.distance_to(global_position) < 22.0:
		get_tree().create_timer(20.0).timeout.connect(_try_regrow)
		return
	down = false
	hits = max_hits
	_area.collision_layer = 4
	if blocker:
		blocker.disabled = false
	_hide(false)
	if item == "fruit":
		berries = 3


func _fall_effect() -> void:
	# a copy of the tree tips over and sinks, while the real one is hidden
	var pivot := Node3D.new()
	get_parent().add_child(pivot)
	pivot.global_position = global_position
	for p in mm_parts:
		var mm: MultiMesh = p[0]
		var mi := MeshInstance3D.new()
		mi.mesh = mm.mesh
		var t: Transform3D = p[2]
		mi.transform = Transform3D(t.basis, t.origin - global_position)
		var m: StandardMaterial3D = StandardMaterial3D.new()
		m.albedo_color = mm.get_instance_color(p[1]) if mm.use_colors else Color("2a2030")
		mi.material_override = m
		pivot.add_child(mi)
	var pl: Node3D = get_tree().get_first_node_in_group("player")
	var away := Vector3.FORWARD
	if pl:
		away = global_position - pl.global_position
		away.y = 0
		away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
	var axis := away.cross(Vector3.UP).normalized() * -1.0
	var tw := pivot.create_tween()
	tw.tween_method(func(a: float): pivot.basis = Basis(axis, a), 0.0, 1.5, 1.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func():
		var cam := get_viewport().get_camera_3d()
		if cam and cam.get_parent() and cam.get_parent().get_parent() is CameraRig:
			(cam.get_parent().get_parent() as CameraRig).shake(0.12))
	tw.tween_interval(1.2)
	tw.tween_property(pivot, "position:y", pivot.position.y - 3.0, 1.5)
	tw.tween_callback(pivot.queue_free)


func _process(delta: float) -> void:
	_shake = maxf(_shake - delta, 0.0)
	var k := _shake / 0.3
	for p in mm_parts:
		var mm: MultiMesh = p[0]
		if down:
			break
		var t: Transform3D = p[2]
		t.origin += Vector3(sin(Time.get_ticks_msec() * 0.06) * 0.12 * k, 0, cos(Time.get_ticks_msec() * 0.05) * 0.08 * k)
		mm.set_instance_transform(p[1], t)
	for v in visuals:
		v.rotation.z = sin(Time.get_ticks_msec() * 0.05) * 0.08 * k
	if _shake <= 0.0:
		set_process(false)
