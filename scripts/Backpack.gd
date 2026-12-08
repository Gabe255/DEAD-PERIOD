extends CanvasLayer
## Backpack (I / J, BAG on touch, or from the pause menu): everything you're carrying,
## which throwable the THROW button uses, and Elijah's journal. Pauses the game while open.

var _panel: PanelContainer
var _items: GridContainer
var _throws: HBoxContainer
var _journal: Label
var _close: Button


func _ready() -> void:
	layer = 31
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("backpack")
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(holder)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.03, 0.01, 0.8)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(cc)
	_panel = PanelContainer.new()
	cc.add_child(_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	_panel.add_child(row)
	# left: the bag
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(460, 0)
	left.add_theme_constant_override("separation", 10)
	row.add_child(left)
	left.add_child(_head("BACKPACK"))
	_items = GridContainer.new()
	_items.columns = 2
	_items.add_theme_constant_override("h_separation", 24)
	left.add_child(_items)
	left.add_child(_head("THROW BUTTON USES", 20))
	_throws = HBoxContainer.new()
	_throws.add_theme_constant_override("separation", 8)
	left.add_child(_throws)
	var tip := Label.new()
	tip.text = "Bottles + rocks: a noise to lure them.  Firecrackers: pull even the ones chasing you.  Smoke: they can't see through it."
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size.x = 440
	tip.add_theme_font_size_override("font_size", 16)
	tip.add_theme_color_override("font_color", Color("a8b898"))
	left.add_child(tip)
	_close = Button.new()
	_close.text = "Close"
	_close.add_theme_font_size_override("font_size", 24)
	_close.pressed.connect(close)
	left.add_child(_close)
	# right: the journal
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	row.add_child(right)
	right.add_child(_head("JOURNAL"))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(500, 470)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(sc)
	_journal = Label.new()
	_journal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_journal.custom_minimum_size.x = 480
	_journal.add_theme_font_size_override("font_size", 18)
	_journal.add_theme_color_override("font_color", Color("e8e2c8"))
	sc.add_child(_journal)
	visible = false


func _head(t: String, sz := 30) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", Color("9ee860"))
	return l


func _input(e: InputEvent) -> void:
	if e.is_action_pressed("bag"):
		if visible:
			close()
		elif not Game.busy and not get_tree().paused:
			open()
		get_viewport().set_input_as_handled()
	elif visible and (e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel")):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	_fill()
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_close.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	if Game.input_mode == "kb":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _fill() -> void:
	for c in _items.get_children():
		c.queue_free()
	var any := false
	for id in Game.ITEM_NAMES:
		var n := Game.count(id)
		if n <= 0:
			continue
		any = true
		var l := Label.new()
		l.text = "%s  x%d" % [Game.ITEM_NAMES[id], n]
		l.add_theme_font_size_override("font_size", 20)
		_items.add_child(l)
	if not any:
		var l := Label.new()
		l.text = "Empty. Go loot something."
		_items.add_child(l)
	for c in _throws.get_children():
		c.queue_free()
	for id in [""] + Game.THROWABLES:
		var b := Button.new()
		b.toggle_mode = true
		b.text = "AUTO" if id == "" else "%s %d" % [{"bottle": "BOTTLE", "rock": "ROCK", "firecracker": "FIRECRACKER", "smoke": "SMOKE"}[id], Game.count(id)]
		b.add_theme_font_size_override("font_size", 18)
		b.button_pressed = Game.throw_pick == id
		b.disabled = id != "" and Game.count(id) <= 0
		b.pressed.connect(func():
			Game.throw_pick = id
			_fill())
		_throws.add_child(b)
	var lines: Array = Game.journal.duplicate()
	lines.reverse()
	_journal.text = "\n\n".join(lines) if not lines.is_empty() else "Nothing written yet."
	var mem = get_tree().current_scene.get("memories") if get_tree().current_scene else null
	if mem:
		var ml := []
		for m in Memories.LIST:
			var n: int = mem.found.get(m["id"], 0)
			ml.append(("%s  -  remembered" % m["title"]) if mem.done.has(m["id"]) else ("%s  -  %d / 3 fragments" % [m["title"] if n > 0 else "???", n]))
		_journal.text = "MEMORIES\n" + "\n".join(ml) + "\n\n" + _journal.text
