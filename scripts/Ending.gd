extends Node
## The convoy arrives at dawn: two army trucks roll up to the camp, then the end card.
## You can keep playing afterwards or go back to the title screen.

var world: Node
var at := Vector3.ZERO      # where the convoy meets you (camp, or the Route 9 bridge)
var story := false        # the full story ending: the bridge, the family, the epilogue
var _trucks: Array[Node3D] = []
var _t := 0.0
var _ui: CanvasLayer
var _done := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var camp := at
	var dir := 1.0 if story else -1.0      # the bridge convoy comes from the east
	for i in 2:
		var tr := _truck()
		world.add_child(tr)
		var start := camp + Vector3(dir * (70.0 + i * 9.0), 0, (16.0 if not story else 1.5) + i * (1.5 if not story else -3.0))
		tr.global_position = Vector3(start.x, world.height_at(start.x, start.z) + 0.1, start.z)
		tr.rotation.y = dir * PI / 2
		tr.set_meta("goal", camp + Vector3(dir * (20.0 + i * 9.0), 0, (16.0 if not story else 1.5) + i * (1.5 if not story else -3.0)))
		_trucks.append(tr)
	Game.toast.emit("Engines. Headlights through the trees... THE CONVOY IS HERE!" if not story else "The gate swings up. Engines. Headlights across the bridge... THE CONVOY!")
	# the dead clear out when the soldiers roll in
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(camp) < 45.0 and e.has_method("take_hit"):
			e.take_hit(9999.0, Vector3.ZERO, null)


func _truck() -> Node3D:
	var root := Node3D.new()
	var parts := [
		[Vector3(2.4, 1.6, 2.0), Vector3(0, 1.4, -2.6), Color("4a5236")],   # cab
		[Vector3(2.5, 2.4, 4.6), Vector3(0, 1.8, 1.0), Color("3e4630")],    # covered bed
		[Vector3(2.0, 0.6, 0.06), Vector3(0, 1.7, -3.62), Color("9ab0c0")], # windshield
		[Vector3(2.6, 0.5, 7.6), Vector3(0, 0.55, -0.2), Color("22241c")],  # chassis
	]
	for p in parts:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new(); b.size = p[0]
		mi.mesh = b
		var m := StandardMaterial3D.new(); m.albedo_color = p[2]; m.roughness = 0.9
		mi.material_override = m
		mi.position = p[1]
		root.add_child(mi)
	for z in [-2.6, 0.2, 2.4]:   # wheels
		for x in [-1.25, 1.25]:
			var w := MeshInstance3D.new()
			var c := CylinderMesh.new(); c.top_radius = 0.5; c.bottom_radius = 0.5; c.height = 0.4
			w.mesh = c
			w.rotation.z = PI / 2
			w.position = Vector3(x, 0.5, z)
			var wm := StandardMaterial3D.new(); wm.albedo_color = Color("161616")
			w.material_override = wm
			root.add_child(w)
	for x in [-0.8, 0.8]:   # headlights (unlit glow, no real lights)
		var hl := MeshInstance3D.new()
		var hb := BoxMesh.new(); hb.size = Vector3(0.4, 0.25, 0.05)
		hl.mesh = hb
		var hm := StandardMaterial3D.new()
		hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hm.albedo_color = Color("fff2c0")
		hl.material_override = hm
		hl.position = Vector3(x, 1.0, -3.63)
		root.add_child(hl)
	var lbl := Label3D.new()
	lbl.text = "EVAC"
	lbl.font_size = 64; lbl.pixel_size = 0.01; lbl.outline_size = 8
	lbl.modulate = Color("f0f0e0")
	lbl.position = Vector3(1.27, 2.0, 1.0); lbl.rotation.y = PI / 2
	root.add_child(lbl)
	return root


func _process(delta: float) -> void:
	_t += delta
	for tr in _trucks:
		var g: Vector3 = tr.get_meta("goal")
		var p := tr.global_position
		var to := Vector3(g.x - p.x, 0, g.z - p.z)
		if to.length() > 0.5:
			p += to.normalized() * minf(9.0 * delta, to.length())
			p.y = world.height_at(p.x, p.z) + 0.1
			tr.global_position = p
	if _t > 4.0 and _t - delta <= 4.0:
		var b = world.get("banter")
		if b and story:
			b.say("Mom", "Elijah. Look. They came. They actually came.")
			b.say("Ava", "Is that a TANK?! Ben, it's a tank!")
			b.say("Elijah", "We made it. All of us. Bella, we MADE it!")
		elif b:
			b.say("Ray", "Well I'll be. They actually came.")
			b.say("Elijah", "We made it. Bella, we MADE it!")
			if Game.recruited.has("mina"):
				b.say("Mina", "Jordan and Anna better be on one of those trucks...")
	if _t > 13.0 and not _done:
		_done = true
		_end_card()


func _end_card() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 40
	add_child(_ui)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(bg)
	var tw := bg.create_tween()
	tw.tween_property(bg, "color:a", 0.88, 1.5)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(cc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	cc.add_child(v)
	var day: int = world.daynight.day if world.get("daynight") else 0
	var rows := [["YOU SURVIVED", 64, Color("e84a3a")], ["DEAD PERIOD", 30, Color("f0e0d0")],
			["Days survived: %d" % day, 24, Color("d0d0d0")],
			["The convoy got you out of Hollowbrook.\nBut Jordan, Anna and his little sister never made it to the camp...\n\nTO BE CONTINUED", 22, Color("c8c0b0")]]
	if story:
		rows = [["YOU MADE IT", 64, Color("e84a3a")], ["DEAD PERIOD", 30, Color("f0e0d0")],
			["Days survived: %d   ·   Survivors saved: %d" % [day, Game.saved.size()], 24, Color("d0d0d0")],
			["Mom rode up front with you and Bella the whole way. She never let go of your hand.\nJordan fell asleep with Ava and Ben on his shoulders.\nAnna and her mom didn't stop talking for three hours.\nRay looked back at Hollowbrook once. Then he didn't look back again.\n\nSix weeks later, at the shelter, Octave's new tape came on the radio.\nMina turned it up.\n\nTHE END", 20, Color("c8c0b0")]]
	for row in rows:
		var l := Label.new()
		l.text = row[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", row[1])
		l.add_theme_color_override("font_color", row[2])
		v.add_child(l)
	var keep := Button.new()
	keep.text = "Keep playing"
	keep.add_theme_font_size_override("font_size", 22)
	keep.pressed.connect(func():
		get_tree().paused = false
		_ui.queue_free()
		if Game.input_mode == "kb":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)
	v.add_child(keep)
	var title := Button.new()
	title.text = "Back to the title screen"
	title.add_theme_font_size_override("font_size", 22)
	title.pressed.connect(func():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/Intro.tscn"))
	v.add_child(title)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	keep.grab_focus()
