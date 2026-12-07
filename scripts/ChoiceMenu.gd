class_name ChoiceMenu
extends CanvasLayer
## A small pick-one popup (giving the crew jobs, etc.). Pauses the game while it's up.
## ChoiceMenu.ask(tree, "Jordan", ["Come with me", "Guard the camp"], func(i): ...)

var _cb: Callable
var _first: Button


static func ask(tree: SceneTree, title: String, options: Array, cb: Callable) -> void:
	var m := ChoiceMenu.new()
	m._cb = cb
	tree.current_scene.add_child(m)
	m._build(title, options)


func _build(title: String, options: Array) -> void:
	layer = 32
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0, 0.02, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var pc := PanelContainer.new()
	cc.add_child(pc)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 520
	v.add_theme_constant_override("separation", 10)
	pc.add_child(v)
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 30)
	t.add_theme_color_override("font_color", Color("9ee860"))
	v.add_child(t)
	for i in options.size():
		var b := Button.new()
		b.text = options[i]
		b.add_theme_font_size_override("font_size", 22)
		b.custom_minimum_size.y = 54
		b.pressed.connect(_pick.bind(i))
		v.add_child(b)
		if i == 0:
			_first = b
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_first.call_deferred("grab_focus")


func _input(e: InputEvent) -> void:
	if e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel"):
		_pick(-1)
		get_viewport().set_input_as_handled()


func _pick(i: int) -> void:
	get_tree().paused = false
	if Game.input_mode == "kb":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	queue_free()
	if i >= 0 and _cb.is_valid():
		_cb.call(i)
