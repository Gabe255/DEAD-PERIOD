class_name AcidGlob
extends Node3D
## A spitter's glob: flies on an arc, splashes into a burning puddle. You can see it coming. Move.

var from := Vector3.ZERO
var to := Vector3.ZERO
var flight := 0.9
var _t := 0.0
var _landed := false
var _puddle_t := 0.0
var _tick := 0.0
var _ball: MeshInstance3D
var _pool: MeshInstance3D
const R := 1.4
const PUDDLE := 4.0


static func lob(parent: Node, a: Vector3, b: Vector3) -> AcidGlob:
	var g := AcidGlob.new()
	g.from = a
	g.to = b
	g.flight = clampf(a.distance_to(b) / 11.0, 0.5, 1.1)
	parent.add_child(g)
	g.global_position = a
	return g


func _glow(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = Color(c.r, c.g, c.b)
	m.emission_energy_multiplier = 1.5
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _ready() -> void:
	_ball = MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.16; sm.height = 0.32
	_ball.mesh = sm
	_ball.material_override = _glow(Color(0.75, 1.0, 0.2, 1.0))
	add_child(_ball)


func _process(delta: float) -> void:
	if not _landed:
		_t += delta
		var k := clampf(_t / flight, 0.0, 1.0)
		var p := from.lerp(to, k)
		p.y += sin(k * PI) * (2.0 + from.distance_to(to) * 0.15)
		global_position = p
		if k >= 1.0:
			_land()
		return
	_puddle_t += delta
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.4
		var pl: Node3D = get_tree().get_first_node_in_group("player")
		if pl and pl.get("in_car") == null:
			var d := Vector2(pl.global_position.x - global_position.x, pl.global_position.z - global_position.z).length()
			if d < R and absf(pl.global_position.y - global_position.y) < 1.5:
				Game.damage(2.5 * Game.dmg_taken_mult())
				Sfx.play("hiss", pl.global_position, -6.0)
				var post := get_tree().get_first_node_in_group("post")
				if post and post.has_method("hurt"):
					post.hurt(0.4)
	if _pool:
		(_pool.material_override as StandardMaterial3D).albedo_color.a = 0.75 * clampf((PUDDLE - _puddle_t) / 1.0, 0.0, 1.0)
	if _puddle_t >= PUDDLE:
		queue_free()


func _land() -> void:
	_landed = true
	_ball.visible = false
	var w := get_tree().current_scene
	var y: float = w.height_at(global_position.x, global_position.z) if w and w.has_method("height_at") else to.y
	global_position = Vector3(global_position.x, y + 0.04, global_position.z)
	Sfx.play("squelch", global_position, 0.0)
	Fx.burst(get_parent(), global_position + Vector3(0, 0.3, 0), Color(0.7, 1.0, 0.2), 14, 3.0)
	_pool = MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = R; cm.bottom_radius = R; cm.height = 0.03; cm.radial_segments = 20
	_pool.mesh = cm
	_pool.material_override = _glow(Color(0.6, 0.95, 0.15, 0.75))
	add_child(_pool)
