extends CanvasLayer
## Backpack (I / J, BAG on touch, or from the pause menu): everything you're carrying,
## which throwable the THROW button uses, and Elijah's journal. Pauses the game while open.

var _panel: PanelContainer
var _items: GridContainer
var _throws: HBoxContainer
var _journal: Label
var _close: Button
var _skills: VBoxContainer
var _tab_skills: Button
var _jscroll: ScrollContainer
var _on_skills := false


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
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	right.add_child(tabs)
	var tj := Button.new(); tj.text = "JOURNAL"; tj.add_theme_font_size_override("font_size", 22)
	_tab_skills = Button.new(); _tab_skills.add_theme_font_size_override("font_size", 22)
	tabs.add_child(tj); tabs.add_child(_tab_skills)
	_skills = VBoxContainer.new()
	_skills.add_theme_constant_override("separation", 8)
	right.add_child(_skills)
	tj.pressed.connect(func(): _show_skills(false))
	_tab_skills.pressed.connect(func(): _show_skills(true))
	var sc := ScrollContainer.new()
	_jscroll = sc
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
	_show_skills(false)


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
	if _tab_skills:
		_tab_skills.text = "SKILLS" + (" (%d)" % Game.sp if Game.sp > 0 else "")
		if _on_skills:
			_fill_skills()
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


func _show_skills(on: bool) -> void:
	_on_skills = on
	_skills.visible = on
	_jscroll.visible = not on
	if on:
		_fill_skills()


## Three branches side by side; each perk is a button. Learned = green, can learn = gold, locked = grey.
func _fill_skills() -> void:
	for c in _skills.get_children():
		c.queue_free()
	var top := Label.new()
	top.text = "Level %d   ·   XP %d / %d   ·   Skill points: %d" % [Game.lvl, Game.xp, Game.xp_next(), Game.sp]
	top.add_theme_font_size_override("font_size", 18)
	top.add_theme_color_override("font_color", Color("7ad0ff"))
	_skills.add_child(top)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 10)
	_skills.add_child(cols)
	for br in [["stealth", "STEALTH", Color("9ee860")], ["survival", "SURVIVAL", Color("ffc860")], ["combat", "COMBAT", Color("ff7a5a")]]:
		var col := VBoxContainer.new()
		col.custom_minimum_size.x = 160
		col.add_theme_constant_override("separation", 6)
		cols.add_child(col)
		var h := Label.new(); h.text = br[1]; h.add_theme_font_size_override("font_size", 20); h.add_theme_color_override("font_color", br[2])
		col.add_child(h)
		var ids: Array = Game.SKILLS.keys().filter(func(k): return Game.SKILLS[k][0] == br[0])
		ids.sort_custom(func(a, b): return int(Game.SKILLS[a][1]) < int(Game.SKILLS[b][1]))
		for id in ids:
			var s: Array = Game.SKILLS[id]
			var b := Button.new()
			b.text = ("✓ " if Game.has_skill(id) else "") + String(s[2]) + "\n" + String(s[3])
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.custom_minimum_size = Vector2(160, 86)
			b.add_theme_font_size_override("font_size", 14)
			if Game.has_skill(id):
				b.add_theme_color_override("font_color", Color("9ee860"))
			elif Game.can_learn(id):
				b.add_theme_color_override("font_color", Color("ffd27a"))
			else:
				b.add_theme_color_override("font_color", Color(1, 1, 1, 0.4))
			b.disabled = not Game.can_learn(id)
			b.pressed.connect(func():
				Game.learn(id)
				_fill_skills())
			col.add_child(b)
