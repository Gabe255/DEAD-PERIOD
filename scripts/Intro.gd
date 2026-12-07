extends Node3D
## Opening: a heads-up screen (and difficulty), then home on the couch watching Captain Comet.
## The TV cuts to breaking news that won't turn off, Mom calls from the kitchen, someone bangs on the door,
## Mom sends Elijah and Bella to Ray's camp. Any time: hold Esc / Start / tap-and-hold to skip.

var cam: Camera3D
var tv: Control
var _ui: CanvasLayer
var _sub: Label
var _fade: ColorRect
var _warn: Control
var _t := -1.0          # -1 while the heads-up screen is up
var _beat := 0
var _skip_hold := 0.0
var _holding := {}     # what is being held down to skip: touches, mouse, keys, pad buttons
var _skip_bar: ColorRect
var _type: TypeText
var _skip_lbl: Label
var _look := Vector2.ZERO
var _music: AudioStreamPlayer
var _show_snd: AudioStreamPlayer
var _bella: Node3D
var _menu: VBoxContainer
var _diffbox: VBoxContainer
var _diff_first: Button
var _settings: Node
var _skip_story := false

const BEATS := [
	[0.5, "sub", "Elijah", "Finally. Episode six. Nobody talk to me."],
	[4.0, "sub", "Mom (kitchen)", "Elijah, you better have done that homework!"],
	[6.8, "sub", "Elijah", "...Define 'done'."],
	[9.5, "alert", "", ""],
	[10.0, "news", "", "VIOLENT ATTACKS REPORTED ACROSS HOLLOWBROOK"],
	[10.5, "sub", "TV", "We interrupt this program for an emergency broadcast."],
	[13.5, "sub", "Elijah", "Nah. NAH. Not during the fight scene."],
	[15.8, "remote", "", ""],
	[16.0, "sub", "Elijah", "*click* ...*click click* It won't change!"],
	[18.6, "sub", "Mom", "Don't touch it. Turn it up. Elijah - turn it UP."],
	[21.5, "sub", "TV", "...the infected are not responding to police... do NOT approach them..."],
	[25.0, "sub", "TV", "...officials urge all residents to stay ind-"],
	[27.0, "static", "", ""],
	[28.2, "nosignal", "", ""],
	[28.6, "sub", "Elijah", "...Mom?"],
	[30.5, "bark", "", ""],
	[30.6, "sub", "Bella", "*growls at the front door*"],
	[32.0, "knock", "", ""],
	[32.2, "sub", "Mom", "Elijah. Listen to me. Your dad's old pistol - closet, top shelf. Get it."],
	[36.0, "sub", "Mom", "Take Bella. Follow the highway to Ray's camp. Ray has a radio."],
	[40.0, "knock", "", ""],
	[40.2, "sub", "Elijah", "What about you?!"],
	[42.4, "sub", "Mom", "I'm going out the back to get Mrs. Davis. I'll meet you there. I love you. GO."],
	[47.0, "fade", "", ""],
	[49.0, "title", "", ""],
	[54.0, "end", "", ""],
]


func _ready() -> void:
	_room()
	_build_ui()
	_music = AudioStreamPlayer.new()
	_music.stream = load("res://assets/music/title_theme.wav")
	_music.bus = "Music"
	add_child(_music)
	_music.play()
	_show_snd = AudioStreamPlayer.new()
	_show_snd.stream = load("res://assets/sfx/tv_show.wav")
	_show_snd.volume_db = -16.0
	add_child(_show_snd)
	if Engine.has_meta("autoplay"):
		_start(1)


func _box(parent: Node3D, size: Vector3, pos: Vector3, c: Color, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new(); b.size = size
	mi.mesh = b
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.85
	if glow > 0.0:
		m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = glow
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


func _room() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("101014")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8a7a6a")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = env
	add_child(we)
	var room := Node3D.new()
	add_child(room)
	_box(room, Vector3(8, 0.1, 7), Vector3(0, -0.05, 0), Color("6a4a32"))            # wood floor
	_box(room, Vector3(3.6, 0.02, 2.4), Vector3(0, 0.01, -1.2), Color("8a3a32"))      # rug
	_box(room, Vector3(8, 3, 0.1), Vector3(0, 1.5, -3.5), Color("c8b898"))           # walls
	_box(room, Vector3(0.1, 3, 7), Vector3(-4, 1.5, 0), Color("bfae90"))
	_box(room, Vector3(0.1, 3, 7), Vector3(4, 1.5, 0), Color("bfae90"))
	_box(room, Vector3(8, 3, 0.1), Vector3(0, 1.5, 3.5), Color("c8b898"))
	_box(room, Vector3(8, 0.1, 7), Vector3(0, 3.0, 0), Color("e8e0d0"))              # ceiling
	_box(room, Vector3(1.6, 1.2, 0.05), Vector3(-2.4, 1.6, -3.44), Color("a8d0f0"), 0.8)   # window
	_box(room, Vector3(1.1, 2.2, 0.06), Vector3(3.95, 1.1, -1.5), Color("5a3a22")).rotation.y = PI / 2   # front door
	# TV on a stand
	_box(room, Vector3(2.0, 0.5, 0.5), Vector3(0, 0.25, -3.1), Color("2a2420"))
	_box(room, Vector3(1.9, 1.1, 0.08), Vector3(0, 1.1, -3.15), Color("0a0a0c"))
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 180)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	tv = load("res://scripts/TVScreen.gd").new()
	tv.size = Vector2(320, 180)
	vp.add_child(tv)
	var screen := MeshInstance3D.new()
	var q := QuadMesh.new(); q.size = Vector2(1.76, 0.99)
	screen.mesh = q
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_texture = vp.get_texture()
	screen.material_override = sm
	screen.position = Vector3(0, 1.1, -3.1)
	room.add_child(screen)
	var tvlight := OmniLight3D.new()
	tvlight.light_color = Color("a8c8ff"); tvlight.light_energy = 1.4; tvlight.omni_range = 5.0
	tvlight.position = Vector3(0, 1.1, -2.4)
	tvlight.name = "TVLight"
	room.add_child(tvlight)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffc88a"); lamp.light_energy = 1.2; lamp.omni_range = 6.0
	lamp.position = Vector3(2.8, 1.6, 1.5)
	room.add_child(lamp)
	_box(room, Vector3(0.3, 1.4, 0.3), Vector3(2.8, 0.7, 1.5), Color("3a3028"))
	_box(room, Vector3(0.5, 0.35, 0.5), Vector3(2.8, 1.55, 1.5), Color("ffe0b0"), 1.0)
	# couch we're sitting on, coffee table, a cereal bowl
	_box(room, Vector3(2.8, 0.45, 1.0), Vector3(0, 0.25, 1.6), Color("4a5a7a"))
	_box(room, Vector3(2.8, 0.8, 0.25), Vector3(0, 0.75, 2.1), Color("44526e"))
	_box(room, Vector3(1.4, 0.4, 0.7), Vector3(0, 0.2, 0.2), Color("5a3a26"))
	_box(room, Vector3(0.22, 0.08, 0.22), Vector3(0.3, 0.45, 0.2), Color("e8e8f0"))
	_box(room, Vector3(0.18, 0.05, 0.08), Vector3(-0.3, 0.43, 0.25), Color("1a1a1e"))      # remote
	# Bella on the rug
	_bella = Node3D.new()
	room.add_child(_bella)
	_bella.position = Vector3(-1.2, 0.0, -0.6)
	var b := SpriteRig.new()
	_bella.add_child(b)
	b.build({"sprite": "bella"})
	b.rotation.y = -PI / 2
	b._play("lie")
	_bella.set_meta("rig", b)
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.position = Vector3(0, 1.15, 1.75)
	add_child(cam)
	cam.current = true


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	add_child(_ui)
	_sub = Label.new()
	_sub.anchor_left = 0.0; _sub.anchor_right = 1.0; _sub.anchor_top = 1.0; _sub.anchor_bottom = 1.0
	_sub.offset_top = -150; _sub.offset_bottom = -80
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub.add_theme_font_size_override("font_size", int(26 * Game.setting("sub_size", 1.0)))
	_sub.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_sub.add_theme_constant_override("outline_size", 8)
	_ui.add_child(_sub)
	_type = TypeText.new(_sub)
	add_child(_type)
	_skip_lbl = Label.new()
	_skip_lbl.text = "HOLD ANYWHERE (or any button) TO SKIP"
	_skip_lbl.add_theme_font_size_override("font_size", 18)
	_skip_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_skip_lbl.add_theme_constant_override("outline_size", 6)
	_skip_lbl.modulate = Color(1, 1, 1, 0.75)
	_skip_lbl.position = Vector2(20, 14)
	_ui.add_child(_skip_lbl)
	_skip_bar = ColorRect.new()
	_skip_bar.color = Color("ffb860")
	_skip_bar.position = Vector2(20, 42)
	_skip_bar.size = Vector2(0, 6)
	_ui.add_child(_skip_bar)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_fade)
	# title screen over the living room, then heads-up + difficulty
	_warn = ColorRect.new()
	(_warn as ColorRect).color = Color(0.03, 0.03, 0.05, 0.72)
	_warn.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_warn)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_warn.add_child(cc)
	_menu = _vbox(cc)
	var title := Label.new()
	title.text = "LOST SIGNAL"
	title.add_theme_font_size_override("font_size", 84)
	title.add_theme_color_override("font_color", Color("ffb860"))
	title.add_theme_color_override("font_outline_color", Color("1a0e04"))
	title.add_theme_constant_override("outline_size", 14)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu.add_child(title)
	var tag := Label.new()
	tag.text = "a zombie survival story"
	tag.add_theme_font_size_override("font_size", 20)
	tag.modulate = Color(1, 1, 1, 0.7)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu.add_child(tag)
	var b_new := _button(_menu, "NEW GAME", func(): _skip_story = false; _show_diff())
	_button(_menu, "NEW GAME - skip the story", func(): _skip_story = true; _show_diff())
	_button(_menu, "SETTINGS", func(): _settings.open())
	_settings = load("res://scripts/PauseMenu.gd").new()
	_settings.in_game = false
	_settings.visibility_changed.connect(func(): if not _settings.visible and _menu.visible: b_new.grab_focus())
	add_child(_settings)
	b_new.call_deferred("grab_focus")
	_diffbox = _vbox(cc)
	_diffbox.visible = false
	var note := Label.new()
	note.text = "Heads up: this game has zombies and gun violence. It's an action survival game - not horror, nothing jumps out at you.\n\nIt has bright muzzle flashes and screen shake. You can turn both down, plus subtitles, aim assist and more, any time in Settings (Esc / Options / II)."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 19)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_diffbox.add_child(note)
	var pick := Label.new()
	pick.text = "Pick a difficulty:"
	pick.add_theme_font_size_override("font_size", 20)
	pick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_diffbox.add_child(pick)
	for i in 3:
		var bt := _button(_diffbox, ["EASY - chill, more loot, small hordes", "NORMAL - a fair fight",
			"HARD - zombies are tougher and faster, hordes are brutal"][i], _start.bind(i))
		if i == Game.difficulty:
			_diff_first = bt
	_button(_diffbox, "Back", func(): _diffbox.visible = false; _menu.visible = true; b_new.grab_focus())


func _vbox(parent: Control) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.custom_minimum_size.x = 640
	parent.add_child(v)
	return v


func _button(parent: Control, text: String, cb: Callable) -> Button:
	var bt := Button.new()
	bt.text = text
	bt.add_theme_font_size_override("font_size", 24)
	bt.custom_minimum_size.y = 52
	bt.pressed.connect(cb)
	parent.add_child(bt)
	return bt


func _show_diff() -> void:
	_menu.visible = false
	_diffbox.visible = true
	_diff_first.grab_focus()


func _start(diff: int) -> void:
	Game.new_game()
	Game.difficulty = diff
	if _skip_story:
		Game.settings["seen_warning"] = 1.0
		Game.save_settings()
		_end()
		return
	Game.settings["seen_warning"] = 1.0
	Game.save_settings()
	_warn.visible = false
	_t = 0.0
	_music.stop()
	_show_snd.play()
	_show_snd.finished.connect(func(): if tv.mode == "show": _show_snd.play())


func _say(who: String, text: String) -> void:
	_type.show("%s: %s" % [who, text] if who != "Bella" else "Bella %s" % text, who.get_slice(" ", 0))
	var c: Color = {"Elijah": Color("c8a8ff"), "Bella": Color("ffd890"), "TV": Color("e8e8e8")}.get(who, Color("ffb8a0"))
	_sub.add_theme_color_override("font_color", c)


func _process(delta: float) -> void:
	_skip_lbl.visible = _t >= 0.0
	if _t < 0.0:
		return
	_t += delta
	# a little look-around while sitting
	var m := Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	_look = _look.lerp(m * Vector2(0.5, 0.25), 1.0 - exp(-4.0 * delta))
	cam.rotation = Vector3(-_look.y - 0.06, -_look.x, 0)
	if not _holding.is_empty():
		_skip_hold += delta
		if _skip_hold > 0.9:
			_end()
			return
	else:
		_skip_hold = maxf(_skip_hold - delta * 2.0, 0.0)
	_skip_bar.size.x = 300.0 * _skip_hold / 0.9
	while _beat < BEATS.size() and _t >= BEATS[_beat][0]:
		var b: Array = BEATS[_beat]
		_beat += 1
		match b[1]:
			"sub": _say(b[2], b[3])
			"alert":
				_show_snd.stop()
				tv.mode = "static"
				Sfx.play("alert", cam.global_position, -6.0)
			"news":
				tv.mode = "news"; tv.headline = b[3]
			"remote": Sfx.play("remote", cam.global_position, 0.0)
			"static": tv.mode = "static"; _say("", ""); _sub.text = ""
			"nosignal": tv.mode = "nosignal"
			"bark":
				Sfx.play("bark", cam.global_position, -2.0)
				_bella.get_meta("rig")._play("bark")
			"knock":
				Sfx.play("knock", cam.global_position + Vector3(3, 0, -1), 2.0)
				cam.rotation.y -= 0.2
			"fade":
				var tw := create_tween()
				tw.tween_property(_fade, "color:a", 1.0, 1.5)
			"title":
				_sub.text = "LOST SIGNAL\n\nHollowbrook  -  Day 1"
				_sub.visible_characters = -1
				_sub.add_theme_color_override("font_color", Color("ffb860"))
				_sub.offset_top = -420
			"end": _end()


func _input(e: InputEvent) -> void:
	if _t < 0.0:
		return   # the heads-up screen uses taps and buttons normally
	var key := ""
	var down := false
	if e is InputEventScreenTouch:
		key = "t%d" % e.index; down = e.pressed
	elif e is InputEventMouseButton:
		key = "m%d" % e.button_index; down = e.pressed
	elif e is InputEventKey and not e.echo:
		key = "k%d" % e.physical_keycode; down = e.pressed
	elif e is InputEventJoypadButton:
		key = "j%d" % e.button_index; down = e.pressed
	if key == "":
		return
	if down:
		_holding[key] = true
	else:
		_holding.erase(key)


func _end() -> void:
	set_process(false)
	get_tree().change_scene_to_file("res://scenes/Main.tscn")
