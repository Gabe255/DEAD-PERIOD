class_name Car3D
extends StaticBody3D
## An abandoned car you can actually get into: open the doors and trunk, look inside, grab what's on the seats.
## Some have an alarm that screams until the battery dies (or Mina cuts it). Some still have a driver.
## With Mina along you can hotwire one: the engine turns over and the radio comes alive.

const GLASS := Color(0.12, 0.16, 0.22, 0.45)
const RADIO := [
	["RADIO", "...shelter in place. Repeat: residents of Hollowbrook are advised to shelter in place..."],
	["RADIO", "...the bridge on Route 9 is closed. Do not attempt to cross. Military checkpoint ahead..."],
	["RADIO", "...ninety on the dial, it's OCTAVE, 'Late Night Signals'... (static) ...stay safe out there..."],
	["RADIO", "...if you are bitten, do NOT go to the hospital. Repeat, the hospital is not... (static)"],
	["RADIO", "...weather service: storms rolling in tonight. Stay indoors. Stay quiet..."],
	["RADIO", "...anyone on this channel, we're at the water tower. We have food. Please... (static)"],
]
const MOM_LINE := ["RADIO", "...this is Hollowbrook dispatch, all units, all units... if anyone can hear this, stay off Main. Stay off M- (static)"]

var col := Color("2a4a6a")
var alarm_chance := 0.25
var zombie_chance := 0.16
var battery := 0.0          # seconds of alarm left; 0 = dead battery
var hotwired := false
var runs := true            # false: the engine is dead no matter what you do
var _alarm := false
var _alarm_p: AudioStreamPlayer3D
var _lights: Array = []     # headlight + taillight materials
var _cabin: Array = []      # Grabs on the seats
var _driver: SpriteRig      # the one still buckled in
var _driver_look := {}      # the same person climbs out when the door opens
var _bang_t := 0.0
var _call_t := 0.0
var _t := 0.0
var _hot_u: Usable
var _cut_u: Usable
var _first_open := true
var doors: Array = []
static var _mom_heard := false


func _ready() -> void:
	collision_layer = 1
	battery = 0.0 if randf() < 0.3 else randf_range(8.0, 26.0)
	runs = randf() > 0.2
	_build()
	_stock()
	# the body, cabin and glass that never move: a handful of meshes instead of ~40 (doors and lid merge
	# inside their own hinges, so they still swing)
	MeshBake.merge_same(self)
	for c in get_children():
		if c is Node3D and not (c is CollisionObject3D) and c.get_script() == null:
			MeshBake.merge_same(c)


## Car paint, trim, glass: one shared material per colour, so the pieces can be merged into a few meshes.
static var _mats := {}
static func _mat(c: Color, metal: bool) -> StandardMaterial3D:
	var k := "%s|%s" % [c.to_html(), metal]
	if not _mats.has(k):
		var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.55 if metal else 0.95
		if metal:
			m.metallic = 0.3
		if c.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.metallic = 0.6; m.roughness = 0.1
		_mats[k] = m
	return _mats[k]


func _p(parent: Node3D, s: Vector3, pos: Vector3, c: Color, metal := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Tex.box(s); mi.position = pos
	mi.material_override = _mat(c, metal)
	parent.add_child(mi)
	return mi


func _light(pos: Vector3, c: Color) -> void:
	var mi := _p(self, Vector3(0.32, 0.12, 0.05), pos, c, false)
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.95   # its own: it lights up
	m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = 0.0
	mi.material_override = m
	mi.set_meta("keep", true)
	_lights.append(m)


func _build() -> void:
	var dark := col.darkened(0.25)
	var seat := Color("3a3a40") if randf() < 0.6 else Color("6a5040")
	_p(self, Vector3(1.9, 0.16, 4.2), Vector3(0, 0.36, 0), Color("1e1e22"))                 # floor pan
	_p(self, Vector3(1.9, 0.52, 1.25), Vector3(0, 0.66, -1.47), col)                        # hood
	_p(self, Vector3(1.86, 0.03, 1.2), Vector3(0, 0.93, -1.47), dark)                       # hood seam
	_p(self, Vector3(2.0, 0.18, 0.15), Vector3(0, 0.45, -2.14), Color("2a2a2e"))            # bumpers
	_p(self, Vector3(2.0, 0.18, 0.15), Vector3(0, 0.45, 2.14), Color("2a2a2e"))
	_p(self, Vector3(0.6, 0.2, 0.04), Vector3(0, 0.66, -2.11), Color("18181c"))             # grille
	for s in [-1.0, 1.0]:
		_light(Vector3(0.6 * s, 0.75, -2.11), Color("fff0c0"))
		_light(Vector3(0.65 * s, 0.75, 2.11), Color("ff3020"))
	# trunk well + lid
	_p(self, Vector3(1.9, 0.06, 0.85), Vector3(0, 0.47, 1.68), Color("2a2a2e"))
	_p(self, Vector3(1.9, 0.5, 0.08), Vector3(0, 0.67, 2.06), col)
	for s in [-1.0, 1.0]:
		_p(self, Vector3(0.08, 0.5, 0.85), Vector3(0.91 * s, 0.67, 1.68), col)
	var lid := Node3D.new(); lid.position = Vector3(0, 0.93, 1.25); add_child(lid)
	_p(lid, Vector3(1.9, 0.06, 0.85), Vector3(0, 0, 0.42), col)
	# cabin
	_p(self, Vector3(1.8, 0.3, 0.4), Vector3(0, 0.95, -0.68), Color("26262a"))             # dashboard
	_p(self, Vector3(0.5, 0.06, 0.02), Vector3(-0.45, 1.06, -0.47), Color("80c0ff"), false) # gauges
	var wheel := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.14; tm.outer_radius = 0.18
	wheel.mesh = tm; wheel.position = Vector3(-0.45, 1.02, -0.42); wheel.rotation.x = PI * 0.5 - 0.35
	var wm := StandardMaterial3D.new(); wm.albedo_color = Color("18181a"); wheel.material_override = wm
	add_child(wheel)
	_p(self, Vector3(0.06, 0.06, 0.25), Vector3(-0.45, 0.98, -0.52), Color("18181a"))       # column
	_p(self, Vector3(0.22, 0.25, 0.7), Vector3(0, 0.55, -0.15), Color("222226"))            # console
	_p(self, Vector3(0.05, 0.14, 0.05), Vector3(0, 0.75, -0.25), Color("3a3a3e"))           # shifter
	for s in [-1.0, 1.0]:
		_p(self, Vector3(0.6, 0.18, 0.55), Vector3(0.45 * s, 0.53, -0.08), seat, false)     # front seats
		var back := _p(self, Vector3(0.6, 0.65, 0.14), Vector3(0.45 * s, 0.92, 0.24), seat, false)
		back.rotation.x = 0.15
		_p(self, Vector3(0.3, 0.16, 0.1), Vector3(0.45 * s, 1.33, 0.3), seat.darkened(0.1), false)   # headrest
	_p(self, Vector3(1.7, 0.18, 0.55), Vector3(0, 0.53, 0.82), seat, false)                 # rear bench
	var rb := _p(self, Vector3(1.7, 0.6, 0.14), Vector3(0, 0.9, 1.15), seat, false); rb.rotation.x = 0.15
	# roof, pillars, glass
	_p(self, Vector3(1.8, 0.08, 1.95), Vector3(0, 1.58, 0.22), dark)
	for s in [-1.0, 1.0]:
		var a := _p(self, Vector3(0.07, 0.75, 0.07), Vector3(0.87 * s, 1.22, -0.66), dark); a.rotation.x = -0.45
		_p(self, Vector3(0.07, 0.7, 0.07), Vector3(0.9 * s, 1.22, 0.2), dark)
		var c := _p(self, Vector3(0.07, 0.7, 0.07), Vector3(0.88 * s, 1.22, 1.12), dark); c.rotation.x = 0.45
		_p(self, Vector3(0.08, 0.55, 1.05), Vector3(0.95 * s, 0.66, 0.72), col)            # rear door (stays shut)
		_p(self, Vector3(0.02, 0.48, 0.85), Vector3(0.92 * s, 1.2, 0.68), GLASS)
	var ws := _p(self, Vector3(1.72, 0.72, 0.02), Vector3(0, 1.24, -0.68), GLASS); ws.rotation.x = -0.5
	var rw := _p(self, Vector3(1.72, 0.66, 0.02), Vector3(0, 1.24, 1.13), GLASS); rw.rotation.x = 0.5
	CarParts.wheels(self, 1.35, 0.95)
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(1.9, 1.6, 4.2)
	cs.shape = bs; cs.position.y = 0.8
	add_child(cs)
	# front doors: hinge at the front edge, swing out
	for s in [-1.0, 1.0]:
		var hinge := Node3D.new(); hinge.position = Vector3(0.95 * s, 0.38, -0.86); add_child(hinge)
		_p(hinge, Vector3(0.08, 0.56, 1.06), Vector3(0, 0.28, 0.53), col)
		_p(hinge, Vector3(0.1, 0.04, 0.16), Vector3(0.03 * s, 0.45, 0.85), Color("c0c0c8"))   # handle
		_p(hinge, Vector3(0.02, 0.48, 0.92), Vector3(0, 0.82, 0.52), GLASS)
		_p(hinge, Vector3(0.06, 0.04, 1.0), Vector3(0, 1.07, 0.52), dark)
		var st := Stash.new()
		st.label = "driver's door" if s < 0 else "passenger door"
		st.mover = hinge; st.mode = "swing"; st.amount = -1.25 * s; st.sound = "door_open"
		st.position = Vector3(1.25 * s, 0.9, -0.2)
		add_child(st)
		st.on_open = _door_opened.bind(s < 0)
		doors.append(st)
	var tr := Stash.new()
	tr.label = "trunk"; tr.mover = lid; tr.mode = "lift"; tr.amount = 1.25; tr.sound = "creak"
	tr.position = Vector3(0, 0.9, 2.5)
	add_child(tr)
	tr.on_open = func(): _first_touch()
	tr.fill(self, [Vector3(-0.5, 0.5, 1.6), Vector3(0.4, 0.5, 1.55), Vector3(0, 0.5, 1.85), Vector3(0.55, 0.5, 1.85)],
		randi() % 3 + (1 if randf() < 0.3 * Game.loot_mult() else 0))
	doors.append(tr)
	# glovebox: a little lid that drops down; you reach it through the passenger door
	var gl := Node3D.new(); gl.position = Vector3(0.45, 0.82, -0.47); add_child(gl)
	_p(gl, Vector3(0.45, 0.2, 0.03), Vector3(0, 0.1, 0), Color("2e2e32"))
	var gb := Stash.new()
	gb.label = "glovebox"; gb.mover = gl; gb.mode = "lift"; gb.amount = -1.1; gb.sound = "drawer"
	gb.enabled = false
	gb.position = Vector3(0.6, 0.9, -0.5)
	add_child(gb)
	var gk: Array = [["ammo", randi_range(6, 12)]] if randf() < 0.5 else [["bandage", 1]]
	if randf() < 0.25:
		gk = [["note", 1]]
	gb.fill(self, [Vector3(0.45, 0.86, -0.62)], 1, gk)
	for g in gb.grabs:
		if g.kind == "note":
			g.note_id = Notes.next_car_note()
	doors.append(gb)


func _stock() -> void:
	var spots := [Vector3(-0.45, 0.63, -0.1), Vector3(0.45, 0.63, -0.1), Vector3(-0.5, 0.63, 0.8),
		Vector3(0.1, 0.63, 0.85), Vector3(0.55, 0.63, 0.8), Vector3(0.45, 0.45, -0.5), Vector3(-0.2, 0.45, 0.45)]
	spots.shuffle()
	for i in randi() % 3 + (1 if randf() < 0.4 * Game.loot_mult() else 0):
		var g := Grab.make(self, spots[i])
		_cabin.append(g)
	if randf() < zombie_chance:
		_driver = SpriteRig.new()
		add_child(_driver)
		_driver_look = NPCGen.zombie_look(-1, false) if Game.settings.get("zgen", 1.0) > 0.5 else {}
		_driver.build({"sprite": "gen", "gen": _driver_look} if not _driver_look.is_empty() else {"sprite": "z_walker"})
		_driver.position = Vector3(-0.45, 0.25, 0.0)
		_driver.rotation.y = PI      # facing forward, like he's still driving
		_driver._play("idle")
	_hot_u = Usable.new(); _hot_u.text = "E  Mina, hotwire it"; _hot_u.enabled = false
	_hot_u.position = Vector3(-1.4, 0.9, -0.6); _hot_u.on_use = _hotwire
	add_child(_hot_u)
	_cut_u = Usable.new(); _cut_u.text = "E  Mina, kill the alarm"; _cut_u.enabled = false
	_cut_u.position = Vector3(0, 0.9, -2.6); _cut_u.on_use = _cut_alarm
	add_child(_cut_u)


func _door_opened(driver: bool) -> void:
	if driver and _first_open and runs and randf() < 0.14 and not hotwired:
		hotwired = true
		Drive.attach(self, randf_range(0.1, 0.45))
		var b = get_tree().current_scene.get("banter")
		if b:
			b.say("Elijah", "Yo. The keys are still in it. We got a ride!")
	for g in _cabin:
		if is_instance_valid(g):
			g.enabled = true
	if not driver:
		doors[3].enabled = true          # the glovebox is in reach now
	if driver and _driver == null:
		_hot_offer()
	if _driver:
		_lunge(driver)
	_first_touch()


func _first_touch() -> void:
	if not _first_open:
		return
	_first_open = false
	Game.stat("cars", 1)
	if battery > 0.0 and randf() < alarm_chance:
		_start_alarm()


# ---- the alarm ------------------------------------------------------------------------------
func _start_alarm() -> void:
	_alarm = true
	var bt = get_tree().current_scene.get("banter")
	if bt: bt.react("alarm")
	Game.push_style(0.15)
	_alarm_p = AudioStreamPlayer3D.new()
	_alarm_p.stream = Sfx.looped("car_alarm")
	_alarm_p.volume_db = 2.0
	_alarm_p.unit_size = 22.0
	_alarm_p.max_distance = 120.0
	add_child(_alarm_p)
	_alarm_p.position.y = 1.0
	_alarm_p.play()
	_cut_u.enabled = Game.recruited.has("mina")
	var b = get_tree().current_scene.get("banter")
	if b:
		b.say("Jordan", ["BRO. BRO. TURN IT OFF!", "Oh that's LOUD. That's so loud.", "Every zombie in town just heard that."][randi() % 3])
	Game.stat("alarms", 1)


func _stop_alarm(died: bool) -> void:
	_alarm = false
	_cut_u.enabled = false
	if _alarm_p:
		_alarm_p.stop()
		_alarm_p.queue_free()
		_alarm_p = null
	for m in _lights:
		m.emission_energy_multiplier = 0.0
	if died:
		Sfx.play("alarm_die", global_position + Vector3(0, 1, 0), 0.0)
		var b = get_tree().current_scene.get("banter")
		if b:
			b.say("Elijah", "...Battery dead. Finally. Thank God.")


func _cut_alarm() -> void:
	var mina := _crew("mina")
	if mina == null:
		return
	_cut_u.enabled = false
	mina.do_task(to_global(Vector3(0, 0, -2.7)), 2.5, func():
		Sfx.play("dryfire", global_position, 0.0)
		_stop_alarm(false)
		var b = get_tree().current_scene.get("banter")
		if b:
			b.say("Mina", "Snipped. You're welcome."))


# ---- the driver -----------------------------------------------------------------------------
func _lunge(driver_side: bool) -> void:
	var at := to_global(Vector3(-1.4 if driver_side else 1.4, 0.1, -0.2))
	_driver.queue_free()
	_driver = null
	var w := get_tree().current_scene
	if w and w.has_method("_spawn_at"):
		var z := Zombie3D.new()
		z.variety = false      # the driver stays the plain walker you saw buckled in
		z.setup("walker")
		if not _driver_look.is_empty():
			z.set_meta("look", _driver_look)
		w.add_child(z)
		z.global_position = at
		z.set_ai("chase")
		Sfx.play("groan%d" % (randi() % 3), at, 2.0)
	_hot_offer()
	Game.stat("drivers", 1)


# ---- hotwiring ------------------------------------------------------------------------------
func _crew(id: String) -> Node:
	for c in get_tree().get_nodes_in_group("crew"):
		if c.get("id") == id and c.get("recruited") and not c.get("down"):
			return c
	return null


func _hot_offer() -> void:
	_hot_u.text = "E  Mina, hotwire it" if _crew("mina") else "E  Hotwire it (takes a few seconds, it's loud)"
	_hot_u.enabled = not hotwired


func _hotwire() -> void:
	if hotwired:
		return
	var mina := _crew("mina")
	_hot_u.enabled = false
	var b = get_tree().current_scene.get("banter")
	if mina:
		mina.do_task(to_global(Vector3(-1.3, 0, -0.3)), 4.0, func(): _engine_on(b, "Mina"))
		return
	# no Mina: Elijah does it himself, slower, sparks and swearing, and zombies hear it
	Game.toast.emit("Hotwiring... stay by the door")
	Sfx.play("dryfire", global_position, 0.0)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(global_position) < 22.0 and e.has_method("hear"):
			e.hear(global_position, 0.6)
	var tw := create_tween()
	for i in 3:
		tw.tween_interval(1.2)
		tw.tween_callback(func(): Sfx.play("dryfire", global_position, -2.0))
	tw.tween_callback(func():
		var pl: Node3D = get_tree().get_first_node_in_group("player")
		if pl == null or pl.global_position.distance_to(global_position) > 5.0:
			Game.toast.emit("You walked off. Hotwire it again.")
			_hot_u.enabled = true
			return
		_engine_on(b, "Elijah"))


func _engine_on(b, who: String) -> void:
		if not runs:
			Sfx.play("dryfire", global_position, 0.0)
			if b:
				if who == "Mina":
					b.say("Mina", ["Engine's dead. Nothing to hotwire.", "...Nope. Dead. Try another one."][randi() % 2])
				else:
					b.say("Elijah", ["Nothing. This one's dead. Next car.", "Bro it won't even click. Dead."][randi() % 2])
			return
		hotwired = true
		Sfx.play("engine_start", global_position, 2.0)
		for m in _lights:
			m.emission_energy_multiplier = 2.2
		var rp := AudioStreamPlayer3D.new(); rp.stream = Sfx.looped("radio_static"); rp.volume_db = -20.0
		add_child(rp); rp.position = Vector3(0, 1, -0.6); rp.play()
		MusicDirector.octave_speaker(self, Vector3(0, 1, -0.6), -8.0)     # the station still plays Octave on loop
		Game.stat("hotwired", 1)
		if b:
			b.say(who, "And... she LIVES. Don't ask where I learned that." if who == "Mina" else "Come on come on come on... YES!")
			if not _mom_heard:
				_mom_heard = true
				b.say(MOM_LINE[0], MOM_LINE[1])
				b.say("Elijah", "...Wait. WAIT. That's my mama voice. That's my MOM!")
				b.say("Jordan", "She alive, bro. You hear that? She out there. I told you.")
			else:
				var l: Array = RADIO[randi() % RADIO.size()]
				b.say(l[0], l[1])
			if who == "Mina":
				b.say("Mina", "Roads are a mess, but you can squeeze through. Hop in. Don't scratch it.")
			else:
				b.say("Elijah", "YO. It started! Okay okay okay. Get in!")
		Drive.attach(self, randf_range(0.25, 0.6))


func _process(delta: float) -> void:
	_t += delta
	if _alarm:
		battery -= delta
		var on := fmod(_t, 0.5) < 0.25
		for m in _lights:
			m.emission_energy_multiplier = 3.0 if on else 0.0
		_call_t -= delta
		if _call_t <= 0.0:
			_call_t = 1.5
			for e in get_tree().get_nodes_in_group("enemies"):
				if e.global_position.distance_to(global_position) < 50.0 and e.has_method("hear"):
					e.hear(global_position, 1.0)   # they come to the car, and whoever's standing next to it
		if battery <= 0.0:
			_stop_alarm(true)
	if _driver:
		var pl: Node3D = get_tree().get_first_node_in_group("player")
		if pl and pl.global_position.distance_to(global_position) < 6.0:
			_bang_t -= delta
			_driver.position.x = -0.45 - maxf(0.0, sin(_t * 9.0)) * 0.08
			if _bang_t <= 0.0:
				_bang_t = randf_range(0.9, 1.6)
				Sfx.play("glass_bang", to_global(Vector3(-0.9, 1.1, 0)), -2.0)
				if randf() < 0.4:
					Sfx.play("groan%d" % (randi() % 3), global_position, -6.0)
