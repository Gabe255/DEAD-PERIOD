extends CanvasLayer
## Pause + settings (Esc / Options button / II on touch).
## Difficulty, look sensitivity, invert Y, aim assist, hold vs toggle aim,
## camera shake, flash effects, subtitle size, music and sound volume. Saved between sessions.

var _panel: PanelContainer
var _box: VBoxContainer
var _holder: Control
var _first: Control
var _info: Label
var in_game := true      # false on the title screen: just settings, no pausing with Esc


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("pause")
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.03, 0.01, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(560, 0)
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.035, 0.05, 0.04, 0.94)
	ps.border_color = Color(0.62, 0.91, 0.38, 0.35)
	ps.set_border_width_all(2)
	ps.border_width_left = 6
	ps.set_corner_radius_all(14)
	ps.set_content_margin_all(22)
	ps.shadow_color = Color(0, 0, 0, 0.5); ps.shadow_size = 18
	_panel.add_theme_stylebox_override("panel", ps)
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_holder = holder
	holder.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(cc)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 36)
	cc.add_child(row)
	# left: the logo and how your run is going
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 340
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 8)
	row.add_child(side)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/ui/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(340, 264)
	side.add_child(logo)
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", 20)
	_info.add_theme_color_override("font_color", Color("c8d8b8"))
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.custom_minimum_size.x = 340
	side.add_child(_info)
	row.add_child(_panel)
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
	if sz < 30:   # section header: a little gap and a thin rule above it
		var gap := Control.new(); gap.custom_minimum_size.y = 6
		_box.add_child(gap)
		var rule := ColorRect.new(); rule.color = Color(0.62, 0.91, 0.38, 0.22); rule.custom_minimum_size.y = 2
		_box.add_child(rule)
	var l := Label.new()
	l.text = t.to_upper() if sz < 30 else t
	l.add_theme_font_size_override("font_size", sz if sz >= 30 else 18)
	l.add_theme_color_override("font_color", Color("9ee860") if sz >= 30 else Color("8fb87a"))
	if sz >= 30:
		l.add_theme_font_size_override("font_size", 40)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		l.add_theme_constant_override("outline_size", 6)
	_box.add_child(l)


## Big menu choice, same look as the title screen: a green bar and a nudge right when it's picked.
func _big(text: String, cb: Callable, sz := 26) -> Button:
	var bt := Button.new()
	bt.text = text
	bt.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bt.add_theme_font_size_override("font_size", sz)
	bt.custom_minimum_size.y = 48
	bt.add_theme_color_override("font_color", Color("e8e4d0"))
	for k in ["font_focus_color", "font_hover_color"]:
		bt.add_theme_color_override(k, Color("9ee860"))
	var plain := StyleBoxFlat.new(); plain.bg_color = Color(1, 1, 1, 0.04); plain.content_margin_left = 16
	plain.set_corner_radius_all(6)
	var on := StyleBoxFlat.new(); on.bg_color = Color(0.36, 0.62, 0.2, 0.2); on.border_color = Color("9ee860")
	on.border_width_left = 6; on.content_margin_left = 28; on.set_corner_radius_all(6)
	bt.add_theme_stylebox_override("normal", plain)
	for st in ["hover", "focus", "pressed", "hover_pressed"]:
		bt.add_theme_stylebox_override(st, on)
	bt.pressed.connect(func(): Sfx.ui("blip", -8.0); cb.call())
	bt.mouse_entered.connect(func(): bt.grab_focus())
	_box.add_child(bt)
	return bt


var _save_msg: Label

func _save_now() -> bool:
	var w := get_tree().current_scene
	if w == null or w.get("quest") == null:
		return false
	# the tree is paused while this menu is up: SaveGame skips paused, so check it un-paused
	get_tree().paused = false
	var ok := SaveGame.save(w)
	get_tree().paused = true
	return ok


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
	_first = _big("RESUME" if in_game else "BACK", close, 30)
	if in_game:
		_big("BACKPACK + JOURNAL", func():
			close()
			var bp = get_tree().get_first_node_in_group("backpack")
			if bp: bp.open())
		_big("SAVE GAME", func():
			if _save_now():
				_save_msg.text = "Saved.  CONTINUE on the title screen picks up here."
				_save_msg.add_theme_color_override("font_color", Color("9ee860"))
			else:
				_save_msg.text = "Can't save right now - get somewhere quiet first (no zombies close, no cutscene)."
				_save_msg.add_theme_color_override("font_color", Color("ffb070")))
		_big("QUIT TO TITLE", func():
			_save_now()
			get_tree().paused = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_tree().change_scene_to_file("res://scenes/Intro.tscn"))
		_save_msg = Label.new()
		_save_msg.add_theme_font_size_override("font_size", 16)
		_save_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_save_msg.add_theme_color_override("font_color", Color("8fa088"))
		_box.add_child(_save_msg)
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
	_title("Performance", 22)
	var fps := OptionButton.new()
	var caps := [30, 45, 60, 90, 120, 0]
	for c in caps:
		fps.add_item("No limit" if c == 0 else "%d FPS%s" % [c, "  (cooler, battery)" if c == 30 else ""])
	fps.selected = maxi(0, caps.find(int(Game.setting("fps", 60.0))))
	fps.item_selected.connect(func(i): Game.settings["fps"] = float(caps[i]); Game.save_settings())
	_row("FPS limit", fps)
	_row("Show FPS counter", _toggle("show_fps"))
	var gq := OptionButton.new()
	for t in ["Low - smoothest (phones)", "Medium", "High - best looking"]:
		gq.add_item(t)
	gq.selected = Game.gfx()
	gq.item_selected.connect(func(i): Game.set_gfx(i))
	_row("Graphics quality", gq)
	_row("Minimap", _toggle("minimap"))
	_title("Accessibility", 22)
	_row("Camera shake", _slider("shake", 0.0, 1.0))
	_row("Flash effects", _slider("flash", 0.0, 1.0))
	_row("Slow-mo on headshot kills", _toggle("slowmo"))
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
	if _save_msg:
		_save_msg.text = "Checkpoints save on their own at story moments and every minute when it's calm."
		_save_msg.add_theme_color_override("font_color", Color("8fa088"))
	_refresh_progress()
	_refresh_info()
	visible = true
	_holder.modulate.a = 0.0
	_holder.create_tween().tween_property(_holder, "modulate:a", 1.0, 0.18)
	Fade.stagger(_box, 0.03, 0.2)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_first.grab_focus()


func _refresh_info() -> void:
	if _info == null:
		return
	if not in_game:
		_info.text = "Settings are saved automatically."
		return
	var t := ""
	var w := get_tree().current_scene
	var dn = w.get("daynight") if w else null
	if dn:
		t += dn.label() + "\n"
	t += "Best: %d days survived\n" % Game.days_best
	var st := "Sneaky" if Game.style < -0.35 else ("Loud" if Game.style > 0.35 else "Balanced")
	t += "Your style: %s  (Bella and the crew follow it)\n" % st
	t += "Notes found: %d    Photos: %d / 3" % [Game.notes_found.size(), Game.photos.size()]
	_info.text = t


func close() -> void:
	visible = false
	get_tree().paused = false
	if Game.input_mode == "kb" and in_game:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Switching away (typing a message, voice dictation) no longer pauses the game: it keeps running
## so you can test and talk at the same time. Touches that were held are let go by TouchControls.
func _notification(_what: int) -> void:
	pass
