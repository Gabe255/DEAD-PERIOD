extends Node3D
class_name Stealth
## Sneaky tools that ride along with the player:
## throwables (bottle / rock distractions), the flashlight, hiding in closets,
## the zombie-guts disguise, the blood trail you leave while bleeding,
## wet footprints indoors, breath fog, and the crunch of broken glass underfoot.

var p: Node   # Player
var light: SpotLight3D
var light_on := false
var _drip := Vector3.INF      # where the last blood drop / footprint went
var _print := Vector3.INF
var _left_foot := false
var _fog_t := 2.0
var _glass_t := 0.0
var _batt_warned := false


func _ready() -> void:
	p = get_parent()
	light = SpotLight3D.new()
	light.spot_range = 26.0
	light.spot_angle = 22.0
	light.spot_attenuation = 0.8
	light.light_energy = 2.4
	light.light_color = Color("fff4dc")
	light.shadow_enabled = false
	light.visible = false
	light.position = Vector3(0.25, -0.2, 0)
	p.cam.add_child(light)


func _physics_process(delta: float) -> void:
	if Game.busy or p.state == Player.S.DEAD:
		return
	if Input.is_action_just_pressed("throw"):
		throw()
	if Input.is_action_just_pressed("flashlight"):
		toggle_light()
	_tick_light(delta)
	_tick_trails()
	_tick_fog(delta)
	_glass_t -= delta


# ---- throwables -----------------------------------------------------------------------------
## Toss a bottle or rock. Where it lands, zombies go look - and stop looking at you.
func throw() -> void:
	var k := ""
	if Game.throw_pick != "" and Game.count(Game.throw_pick) > 0:
		k = Game.throw_pick
	else:
		for t in Game.THROWABLES:
			if Game.count(t) > 0:
				k = t
				break
	if k == "":
		Game.toast.emit("Nothing to throw - look for bottles, rocks, firecrackers, smoke cans")
		return
	Game.add_item(k, -1)
	var b := RigidBody3D.new()
	b.collision_layer = 0
	b.collision_mask = 1
	b.mass = 0.4
	b.contact_monitor = true
	b.max_contacts_reported = 1
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new(); sh.radius = 0.08
	cs.shape = sh; b.add_child(cs)
	var mi := MeshInstance3D.new()
	var m := StandardMaterial3D.new()
	if k == "bottle":
		var cy := CylinderMesh.new(); cy.top_radius = 0.025; cy.bottom_radius = 0.05; cy.height = 0.26
		mi.mesh = cy
		m.albedo_color = Color(0.25, 0.55, 0.3)
		m.roughness = 0.2
	elif k == "firecracker" or k == "smoke":
		var cy2 := CylinderMesh.new(); cy2.top_radius = 0.035 if k == "smoke" else 0.02; cy2.bottom_radius = cy2.top_radius
		cy2.height = 0.16 if k == "smoke" else 0.14
		mi.mesh = cy2
		m.albedo_color = Color("d83a2a") if k == "firecracker" else Color("8a8e90")
	else:
		var sp := SphereMesh.new(); sp.radius = 0.07; sp.height = 0.12
		mi.mesh = sp
		m.albedo_color = Color("7a7468")
	mi.material_override = m
	b.add_child(mi)
	get_tree().current_scene.add_child(b)
	var fw: Vector3 = -p.cam.global_basis.z
	b.global_position = p.cam.global_position + fw * 0.5 + Vector3(0, -0.1, 0)
	b.linear_velocity = fw * 15.0 + Vector3(0, 3.0, 0)
	b.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	Sfx.play("throw", p.global_position, -4.0)
	if p.has_method("begin_act"):
		p.begin_act("throw", 0.35)
	var landed := [false]
	var land := func():
		if landed[0] or not is_instance_valid(b):
			return
		landed[0] = true
		var at := b.global_position
		if k == "firecracker":
			_firecracker(b)
			return
		if k == "smoke":
			_smoke(b)
			return
		Sfx.play("bottle_smash" if k == "bottle" else "rock_thud", at, 4.0 if k == "bottle" else 0.0)
		if k == "bottle":
			Fx.burst(b.get_parent(), at, Color(0.4, 0.7, 0.45), 10, 3.0)
			drop_glass(b.get_parent(), at)
		distract(at, 22.0 if k == "bottle" else 14.0)
		Game.stat("thrown", 1)
		var bt = get_tree().current_scene.get("banter")
		if bt and randf() < 0.4:
			bt.react("throw")
		if k == "bottle":
			b.queue_free()
	b.body_entered.connect(func(_n): land.call())
	var tl := Timer.new(); tl.wait_time = 2.5; tl.one_shot = true; tl.autostart = true
	b.add_child(tl)
	tl.timeout.connect(land)   # timers live on the bottle, so they go away with it
	var tg := Timer.new(); tg.wait_time = 30.0; tg.one_shot = true; tg.autostart = true
	b.add_child(tg)
	tg.timeout.connect(b.queue_free)


## A string of firecrackers: a short fuse, then a few seconds of pops. Everything around comes to look,
## and some of the ones already after you break off too.
func _firecracker(b: RigidBody3D) -> void:
	Game.stat("thrown", 1)
	Sfx.play("click", b.global_position, -4.0)
	var pops := [0]
	var t := Timer.new(); t.wait_time = 1.2; t.autostart = true
	b.add_child(t)
	t.timeout.connect(func():
		t.wait_time = randf_range(0.18, 0.45)
		var at := b.global_position
		Sfx.play("pop", at, 6.0)
		Fx.burst(b.get_parent(), at + Vector3(0, 0.1, 0), Color("ffd060"), 6, 4.0)
		for z in get_tree().get_nodes_in_group("enemies"):
			if z.get("dead") or z.global_position.distance_to(at) > 32.0:
				continue
			if z.get("ai") == "chase":
				if pops[0] == 0 and randf() < 0.5 and z.has_method("lure"):
					z.lure(at)
			elif z.has_method("lure"):
				z.lure(at)
		pops[0] += 1
		if pops[0] >= 9:
			t.stop()
			b.queue_free())


## A smoke can: a thick cloud nobody can see through for a while.
func _smoke(b: RigidBody3D) -> void:
	Game.stat("thrown", 1)
	var at := b.global_position
	Sfx.play("hiss", at, -2.0)
	var cloud := Node3D.new()
	cloud.add_to_group("smoke")
	cloud.set_meta("r", 3.6)
	b.get_parent().add_child(cloud)
	cloud.global_position = at + Vector3(0, 0.6, 0)
	var pt := CPUParticles3D.new()
	var qm := QuadMesh.new(); qm.size = Vector2(1.6, 1.6)
	var mm := StandardMaterial3D.new()
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.vertex_color_use_as_albedo = true
	qm.material = mm
	pt.mesh = qm
	pt.amount = 40 if Game.low_spec else 70
	pt.lifetime = 3.5
	pt.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	pt.emission_sphere_radius = 1.6
	pt.direction = Vector3.UP; pt.spread = 80.0
	pt.initial_velocity_min = 0.2; pt.initial_velocity_max = 0.7
	pt.gravity = Vector3(0, 0.12, 0)
	pt.scale_amount_min = 1.2; pt.scale_amount_max = 2.6
	pt.color = Color(0.78, 0.8, 0.82, 0.55)
	cloud.add_child(pt)
	b.queue_free()
	var life := Timer.new(); life.wait_time = 11.0; life.one_shot = true; life.autostart = true
	cloud.add_child(life)
	life.timeout.connect(func():
		cloud.remove_from_group("smoke")
		pt.emitting = false
		var gone := Timer.new(); gone.wait_time = 3.6; gone.one_shot = true; gone.autostart = true
		cloud.add_child(gone)
		gone.timeout.connect(cloud.queue_free))


## Every zombie in range that isn't already chasing goes to check out `at`.
static func distract(at: Vector3, r: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	for z in tree.get_nodes_in_group("enemies"):
		if z.has_method("distract") and z.global_position.distance_to(at) < r:
			z.distract(at)


## Shards of glass: crunch loudly when you walk on them.
static func drop_glass(parent: Node, at: Vector3) -> void:
	var g := Node3D.new()
	g.add_to_group("glass")
	parent.add_child(g)
	g.global_position = at
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.7, 0.85, 0.8, 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic = 0.4
	m.roughness = 0.1
	for i in 7:
		var s := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(randf_range(0.03, 0.09), 0.006, randf_range(0.03, 0.08))
		s.mesh = bm
		s.material_override = m
		s.position = Vector3(randf_range(-0.45, 0.45), 0.02, randf_range(-0.45, 0.45))
		s.rotation.y = randf() * TAU
		g.add_child(s)


# ---- flashlight -----------------------------------------------------------------------------
func toggle_light() -> void:
	if not light_on and Game.flash_batt <= 0.5:
		if Game.count("battery") > 0:
			Game.add_item("battery", -1)
			Game.flash_batt = 100.0
			Game.toast.emit("Fresh batteries in the flashlight")
		else:
			Sfx.ui("click", -6.0)
			Game.toast.emit("Flashlight's dead - find batteries")
			return
	light_on = not light_on
	light.visible = light_on
	Sfx.ui("click", -4.0)


func _tick_light(delta: float) -> void:
	if not light_on:
		return
	Game.flash_batt = maxf(Game.flash_batt - delta * 0.55, 0.0)   # about 3 minutes a set
	light.light_energy = 2.4 * clampf(Game.flash_batt / 15.0, 0.25, 1.0) * (0.6 if randf() < 0.03 and Game.flash_batt < 15.0 else 1.0)
	if Game.flash_batt < 15.0 and not _batt_warned:
		_batt_warned = true
		Game.toast.emit("Flashlight's getting dim")
	if Game.flash_batt <= 0.0:
		light_on = false
		light.visible = false
		_batt_warned = false
		Game.toast.emit("Flashlight died" + (" - press it again to swap batteries" if Game.count("battery") > 0 else ""))


## True if `pos` is lit by the beam (zombies notice that).
func lights_up(pos: Vector3) -> bool:
	if not light_on:
		return false
	var to: Vector3 = pos + Vector3(0, 1.2, 0) - p.cam.global_position
	return to.length() < 24.0 and (-p.cam.global_basis.z).dot(to.normalized()) > 0.93


# ---- trails: blood while bleeding, wet prints indoors ----------------------------------------
func _tick_trails() -> void:
	var at: Vector3 = p.global_position
	if not p.is_on_floor():
		return
	if Game.bleeding > 0.25 and (_drip == Vector3.INF or at.distance_to(_drip) > 1.4):
		_drip = at
		_decal(at + Vector3(randf_range(-0.2, 0.2), 0.03, randf_range(-0.2, 0.2)), Vector2(0.22, 0.18), Color(0.45, 0.03, 0.03, 0.85), 90.0)
		for z in get_tree().get_nodes_in_group("enemies"):   # they can smell it
			if z.has_method("hear") and z.global_position.distance_to(at) < 14.0 and z.get("ai") == "idle":
				z.hear(at, 0.12)
	if Game.wet > 0.25 and Game.indoors and (_print == Vector3.INF or at.distance_to(_print) > 0.7):
		_print = at
		_left_foot = not _left_foot
		var side: Vector3 = p.facing_vec().cross(Vector3.UP) * (0.12 if _left_foot else -0.12)
		var d := _decal(at + side + Vector3(0, 0.02, 0), Vector2(0.11, 0.26), Color(0.1, 0.1, 0.12, 0.35 * Game.wet), 45.0)
		d.rotation.y = p.yaw


func _decal(at: Vector3, size: Vector2, c: Color, life: float) -> MeshInstance3D:
	var d := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = size
	d.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if c.r < 0.2 else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.roughness = 0.3
	d.material_override = m
	get_tree().current_scene.add_child(d)
	d.global_position = at
	d.rotation.y = randf() * TAU
	var tw := d.create_tween()
	tw.tween_interval(life)
	tw.tween_property(m, "albedo_color:a", 0.0, 6.0)
	tw.tween_callback(d.queue_free)
	return d


static var _dot: Texture2D
## A soft round blob (white, alpha fades to the edge) for mist and smoke.
static func soft_dot() -> Texture2D:
	if _dot == null:
		var im := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				var r := Vector2(x - 15.5, y - 15.5).length() / 15.5
				im.set_pixel(x, y, Color(1, 1, 1, pow(clampf(1.0 - r, 0.0, 1.0), 1.8)))
		_dot = ImageTexture.create_from_image(im)
	return _dot


# ---- breath fog: cold nights, rain, fog (every difficulty) ---------------------------------
func _tick_fog(delta: float) -> void:
	_fog_t -= delta * (1.6 if p.sprinting or p.winded > 0.0 else 1.0)
	if _fog_t > 0.0:
		return
	_fog_t = randf_range(3.0, 4.2)
	if Game.night < 0.5 and Game.raining < 0.4 and Game.fog < 0.4 and not (Game.difficulty == 2 and Game.warmth < 60.0):
		return
	if Game.indoors or Game.near_fire:
		return
	var puff := CPUParticles3D.new()
	puff.one_shot = true
	puff.amount = 10
	puff.lifetime = 1.4
	puff.explosiveness = 0.6
	puff.direction = Vector3(0, 0.15, -1)
	puff.spread = 18.0
	puff.initial_velocity_min = 0.35
	puff.initial_velocity_max = 0.7
	puff.gravity = Vector3(0, 0.12, 0)
	puff.damping_min = 0.4
	puff.damping_max = 0.8
	puff.scale_amount_min = 0.5
	puff.scale_amount_max = 1.0
	var sc := Curve.new(); sc.add_point(Vector2(0, 0.3)); sc.add_point(Vector2(1, 1.4))
	puff.scale_amount_curve = sc
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.22)); g.set_color(1, Color(1, 1, 1, 0.0))
	puff.color_ramp = g
	var qm := QuadMesh.new(); qm.size = Vector2(0.16, 0.16)
	var mm := StandardMaterial3D.new()
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.vertex_color_use_as_albedo = true
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mm.albedo_texture = soft_dot()
	qm.material = mm
	puff.mesh = qm
	p.cam.add_child(puff)
	puff.position = Vector3(0, -0.16, -0.32)
	puff.emitting = true
	get_tree().create_timer(2.0).timeout.connect(puff.queue_free)


## Footstep surface under the player: glass > wood (houses) > road > grass.
func surface(collider: Node) -> String:
	for g in get_tree().get_nodes_in_group("glass"):
		if g.global_position.distance_to(p.global_position) < 0.9:
			if _glass_t <= 0.0:
				_glass_t = 0.6
				p.loud(9.0)   # crunch!
			return "step_glass"
	if collider and collider.get_parent() is House:
		return "step_wet" if Game.wet > 0.4 else "step_wood"
	if Game.wet > 0.6 and Game.raining > 0.3:
		return "step_wet"
	var w := get_tree().current_scene
	if w and w.has_method("_road_z") and absf(p.global_position.z - w._road_z(p.global_position.x)) < 4.5:
		return "step_road"
	return "step_grass"
