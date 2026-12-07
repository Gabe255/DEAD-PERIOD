class_name Arena3D
extends Node3D
## Infested arena: walk in, thorn pillars rise around you, survive the waves,
## walls drop and a loot cache bursts open. Re-infests after a while.
## Dying inside resets it.

var title := "ARENA"
var radius := 13.0
var waves: Array = []          # [["mite", 4], ["husk", 2]] per wave
var world: Node                # World, for height_at()
var state := "armed"           # armed / active / cleared
var wave := -1
var alive: Array = []
var _pillars: Array[Node3D] = []
var _rearm := 0.0
var _marker: MeshInstance3D
var _between := 0.0
const REARM_TIME := 180.0
static func make(kind: String) -> Enemy3D:
	var map := {"mite": "runner", "husk": "walker", "brute": "tank"}
	return Zombie3D.new().setup(map.get(kind, kind))


func _ready() -> void:
	add_to_group("arenas")
	var n := int(radius * TAU / 1.6)
	var thorn := StandardMaterial3D.new()   # plank barricades slam up around you
	thorn.albedo_color = Color("6a4a30")
	thorn.roughness = 1.0
	for i in n:
		var a := TAU * i / n
		var p := Vector3(cos(a) * radius, 0, sin(a) * radius)
		var gy: float = world.height_at(global_position.x + p.x, global_position.z + p.z) - global_position.y
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.position = Vector3(p.x, gy - 4.5, p.z)
		var mi := MeshInstance3D.new()
		var c := BoxMesh.new()
		c.size = Vector3(1.75, 2.6 + randf() * 0.8, 0.25)
		mi.mesh = c
		mi.position.y = c.size.y * 0.5 + 1.6
		mi.rotation = Vector3(randf_range(-0.08, 0.08), -a + PI / 2, randf_range(-0.12, 0.12))
		mi.material_override = thorn
		body.add_child(mi)
		var cs := CollisionShape3D.new()
		var cy := CylinderShape3D.new(); cy.radius = 0.85; cy.height = 4.5
		cs.shape = cy; cs.position.y = 2.25
		body.add_child(cs)
		body.set_meta("down_y", gy - 4.6)
		body.set_meta("up_y", gy - 0.2)
		body.process_mode = Node.PROCESS_MODE_DISABLED
		body.visible = false
		add_child(body)
		_pillars.append(body)
	# glowing ring on the ground so you know it's an arena
	_marker = MeshInstance3D.new()
	var t := TorusMesh.new(); t.inner_radius = radius - 0.25; t.outer_radius = radius + 0.25; t.rings = 48; t.ring_segments = 4
	_marker.mesh = t
	_marker.scale.y = 0.1
	_marker.position.y = 0.15
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(1.0, 0.45, 0.2, 0.35)
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_marker.material_override = mm
	add_child(_marker)
	var sign := Label3D.new()
	sign.text = title
	sign.font_size = 72; sign.outline_size = 16
	sign.modulate = Color("e0b0ff"); sign.outline_modulate = Color("150020")
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.pixel_size = 0.02
	sign.position.y = 5.0
	sign.name = "Sign"
	add_child(sign)


func _process(delta: float) -> void:
	var pl: Node3D = get_tree().get_first_node_in_group("player")
	if pl == null:
		return
	var d := Vector2(pl.global_position.x - global_position.x, pl.global_position.z - global_position.z).length()
	_marker.visible = state == "armed"
	$Sign.visible = state == "armed"
	match state:
		"armed":
			if d < radius - 1.5 and pl.get("state") != Player.S.DEAD:
				_start()
		"active":
			if pl.get("state") == Player.S.DEAD:
				_reset()
				return
			alive = alive.filter(func(e): return is_instance_valid(e) and not e.dead)
			if alive.is_empty():
				_between -= delta
				if _between <= 0.0:
					_next_wave()
			else:
				_between = 1.2
		"cleared":
			_rearm -= delta
			if _rearm <= 0.0 and d > radius + 20.0:
				state = "armed"


func _start() -> void:
	state = "active"
	wave = -1
	Game.toast.emit("%s - the forest closes in!" % title)
	Sfx.play("wall", global_position)
	_walls(true)
	_between = 0.9


func _next_wave() -> void:
	wave += 1
	if wave >= waves.size():
		_clear()
		return
	Game.toast.emit("Wave %d / %d" % [wave + 1, waves.size()])
	var spawns: Array = waves[wave]
	for group in spawns:
		for i in int(group[1]):
			var a := randf() * TAU
			var r := randf_range(radius * 0.45, radius * 0.8)
			var x := global_position.x + cos(a) * r
			var z := global_position.z + sin(a) * r
			var e: Enemy3D = Arena3D.make(group[0])
			e.aggro_range = 40.0
			get_parent().add_child(e)
			e.global_position = Vector3(x, world.height_at(x, z) + 0.3, z)
			e.set_ai("chase")
			Fx.burst(get_parent(), e.global_position + Vector3(0, 0.5, 0), Color("b04aff"), 14, 3.0)
			alive.append(e)


func _clear() -> void:
	state = "cleared"
	_rearm = REARM_TIME
	Game.toast.emit("%s CLEARED" % title)
	Sfx.play("clear", global_position)
	_walls(false)
	var c := global_position + Vector3(0, 1.0, 0)
	Fx.burst(get_parent(), c, Color("ffd166"), 30, 6.0)
	for id in ["ammo", "ammo", "ammo", "shells", "scrap", "scrap", "fruit", "fruit", "part"]:
		Pickup3D.drop(get_parent(), c, id)


func _reset() -> void:
	for e in alive:
		if is_instance_valid(e):
			e.queue_free()
	alive.clear()
	state = "armed"
	_walls(false)


func _walls(up: bool) -> void:
	for p in _pillars:
		if up:
			p.visible = true
			p.process_mode = Node.PROCESS_MODE_INHERIT
		var tw := p.create_tween()
		tw.tween_interval(randf() * 0.25)
		tw.tween_property(p, "position:y", float(p.get_meta("up_y" if up else "down_y")), 0.5 if up else 0.8) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT if up else Tween.EASE_IN)
		if not up:
			tw.tween_callback(func():
				p.visible = false
				p.process_mode = Node.PROCESS_MODE_DISABLED)
