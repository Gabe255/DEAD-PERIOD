extends CanvasLayer
## Pause + settings (Esc / Options button / II on touch).
## Difficulty, look sensitivity, invert Y, aim assist, hold vs toggle aim,
## camera shake, flash effects, subtitle size, music and sound volume. Saved between sessions.

var _panel: PanelContainer
var _box: VBoxContainer
var _first: Control
var in_game := true      # false on the title screen: just settings, no pausing with Esc


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("pause")
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.1, 0.95)
	sb.border_color = Color("e8a050"); sb.set_border_width_all(3); sb.set_corner_radius_all(10)
	sb.content_margin_left = 28; sb.content_margin_right = 28; sb.content_margin_top = 20; sb.content_margin_bottom = 20
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(560, 0)
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.add_child(_panel)
	holder.add_child(cc)
	add_child(holder)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(540, 520)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_box)
	_build()
	visible = false


func _title(t: String, sz := 30) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", Color("ffd8a0"))
	_box.add_child(l)


func _row(label: String, ctrl: Control) -> void:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = label
	l.custom_minimum_size.x = 240
	l.add_theme_font_size_override("font_size", 20)
	h.add_child(l)
	ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(ctrl)
	_box.add_child(h)


func _slider(key: String, lo: float, hi: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = lo; s.max_value = hi; s.step = 0.05
	s.value = Game.setting(key, 1.0)
	s.custom_minimum_size.y = 32
	s.value_changed.connect(func(v): Game.settings[key] = v; Game.save_settings())
	return s


func _toggle(key: String) -> CheckButton:
	var c := CheckButton.new()
	c.button_pressed = Game.setting(key) > 0.5
	c.toggled.connect(func(on): Game.settings[key] = 1.0 if on else 0.0; Game.save_settings())
	return c


func _build() -> void:
	_title("PAUSED" if in_game else "SETTINGS")
	var resume := Button.new()
	resume.text = "Resume" if in_game else "Back"
	resume.add_theme_font_size_override("font_size", 24)
	resume.pressed.connect(close)
	_box.add_child(resume)
	_first = resume
	if in_game:
		var quit := Button.new()
		quit.text = "Quit to title screen"
		quit.add_theme_font_size_override("font_size", 20)
		quit.pressed.connect(func():
			get_tree().paused = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_tree().change_scene_to_file("res://scenes/Intro.tscn"))
		_box.add_child(quit)
	_title("Difficulty", 22)
	var diff := OptionButton.new()
	for d in ["Easy - zombies hit softer, more loot", "Normal", "Hard - harder hits, less loot, body warmth matters"]:
		diff.add_item(d)
	diff.selected = Game.difficulty
	diff.item_selected.connect(func(i): Game.difficulty = i; Game.save_settings())
	_box.add_child(diff)
	_row("Tutorial (Ray's lesson at camp)", _toggle("tutorial"))
	_title("Controls", 22)
	_row("Look sensitivity", _slider("sens", 0.3, 2.5))
	_row("Invert look up/down", _toggle("invert_y"))
	_row("Aim assist (pad / touch)", _toggle("aim_assist"))
	_row("Toggle aim (tap, not hold)", _toggle("toggle_aim"))
	_title("Accessibility", 22)
	_row("Camera shake", _slider("shake", 0.0, 1.0))
	_row("Flash effects", _slider("flash", 0.0, 1.0))
	_row("Subtitle size", _slider("sub_size", 0.8, 2.0))
	_title("Sound", 22)
	_row("Music", _slider("music", 0.0, 1.0))
	_row("Effects", _slider("sfx", 0.0, 1.0))
	_prog = VBoxContainer.new()
	_prog.add_theme_constant_override("separation", 4)
	_box.add_child(_prog)


var _prog: VBoxContainer


## Achievements + found notes, rebuilt each time the menu opens (they're saved between runs).
func _refresh_progress() -> void:
	for c in _prog.get_children():
		c.queue_free()
	var t := Label.new()
	t.text = "Achievements  %d / %d        Best: %d days survived" % [Game.unlocked.size(), Game.ACH.size(), Game.days_best]
	t.add_theme_font_size_override("font_size", 22)
	t.add_theme_color_override("font_color", Color("ffd8a0"))
	_prog.add_child(t)
	for id in Game.ACH:
		var a: Array = Game.ACH[id]
		var got := Game.unlocked.has(id)
		var l := Label.new()
		var have := int(Game.stats.get(a[2], 0))
		l.text = ("[x] " if got else "[  ] ") + a[0] + "  -  " + a[1] + ("" if got else "  (%d / %d)" % [mini(have, int(a[3])), int(a[3])])
		l.add_theme_font_size_override("font_size", 17)
		l.add_theme_color_override("font_color", Color("a8f0b0") if got else Color("b0b0b0"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_prog.add_child(l)
	var n := Label.new()
	n.text = "Notes found  %d / %d" % [Game.notes_found.size(), Notes.ALL.size()]
	n.add_theme_font_size_override("font_size", 22)
	n.add_theme_color_override("font_color", Color("ffd8a0"))
	_prog.add_child(n)
	for i in Notes.ALL.size():
		var l2 := Label.new()
		if Game.notes_found.has(i):
			l2.text = Notes.ALL[i][0] + ":  \"" + Notes.ALL[i][1] + "\""
			l2.add_theme_color_override("font_color", Color("e8e0c8"))
		else:
			l2.text = "???  (keep searching cars and houses)"
			l2.add_theme_color_override("font_color", Color("707070"))
		l2.add_theme_font_size_override("font_size", 16)
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_prog.add_child(l2)


func _input(e: InputEvent) -> void:
	if not in_game and not visible:
		return
	if e.is_action_pressed("pause"):
		if visible:
			close()
		elif not Game.busy:
			open()
		get_viewport().set_input_as_handled()


func open() -> void:
	_refresh_progress()
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_first.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	if Game.input_mode == "kb" and in_game:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Switching away (typing a message, voice dictation) no longer pauses the game: it keeps running
## so you can test and talk at the same time. Touches that were held are let go by TouchControls.
func _notification(_what: int) -> void:
	pass
