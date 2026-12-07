extends CanvasLayer
## First-time tutorial downtown, right after the school. The crew walks you through the basics one step at a time;
## each step ticks off when you actually do it. Button names follow keyboard / controller / touch.
## Skippable from the pause menu; only runs once (turn it back on in Settings).

var world: Node
var player: Node
var step := 0
var cans: Array = []
var box: Node
var _panel: PanelContainer
var _title: Label
var _text: Label
var _type: TypeText
var _t := 0.0
var _done_t := 0.0
var _shown := -1
var _mode := ""
var _start_pos := Vector3.ZERO
var _start_yaw := 0.0
var _fired := 0
var _food := 0
var _did := {}     # actions seen since this step started (so quick taps aren't missed)

## [what Ray says, {kb, pad, touch} controls]
const STEPS := [
	["Jordan: Elijah. ELIJAH. Breathe, bro. We gotta move - walk with me.",
		{"kb": "W A S D to move", "pad": "Left stick to move", "touch": "Drag on the LEFT side of the screen to move"}],
	["Mina: Look around. Always know what's behind you.",
		{"kb": "Move the MOUSE to look", "pad": "Right stick to look", "touch": "Drag on the RIGHT side of the screen to look"}],
	["Jordan: You even know how to use that thing? Hit those cans on the car. Practice.",
		{"kb": "LEFT CLICK to shoot  -  hold RIGHT CLICK to aim down sights", "pad": "R2 to shoot  -  hold L2 to aim",
			"touch": "Tap FIRE to shoot  -  hold AIM for a steadier shot"}],
	["Mina: Okay, not bad. Reload BEFORE you need to, not after.",
		{"kb": "Press R to reload", "pad": "Press R1 to reload", "touch": "Tap RELOAD"}],
	["Jordan: If one gets close, punch it. Trust me, they're weak. Bats and machetes work too if you find one.",
		{"kb": "Press V to punch / swing", "pad": "Press SQUARE to punch", "touch": "Tap PUNCH"}],
	["Anna: ...And when there's too many, we run. Running uses the blue bar.",
		{"kb": "Hold SHIFT while moving forward to sprint", "pad": "Hold L3 (left stick) while moving to sprint",
			"touch": "Push the stick ALL the way forward to jog - tap RUN to sprint"}],
	["Mina: Green crates have supplies. There's one right there by the car - open it.",
		{"kb": "Walk up to it and press E", "pad": "Walk up to it and press TRIANGLE", "touch": "Walk up to it and tap USE"}],
	["Jordan: Orange bar is hunger. Eat something - canned food heals you too.",
		{"kb": "Press Q to eat", "pad": "Press D-pad UP to eat", "touch": "Tap EAT"}],
	["Elijah: Okay. Bella first. Maple Street. Let's go.",
		{"kb": "Head for Maple Street (follow the GOAL line)", "pad": "Head for Maple Street (follow the GOAL line)", "touch": "Head for Maple Street (follow the GOAL line)"}],
]


func _ready() -> void:
	layer = 7
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.08, 0.86)
	sb.border_color = Color("e8a050"); sb.set_border_width_all(2); sb.set_corner_radius_all(8)
	sb.content_margin_left = 18; sb.content_margin_right = 18; sb.content_margin_top = 10; sb.content_margin_bottom = 12
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.anchor_left = 0.5; _panel.anchor_right = 0.5
	_panel.offset_left = -330; _panel.offset_right = 330; _panel.offset_top = 150
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_panel.add_child(v)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 16)
	_title.add_theme_color_override("font_color", Color("e8a050"))
	v.add_child(_title)
	var say := Label.new()
	say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	say.custom_minimum_size.x = 620
	say.add_theme_font_size_override("font_size", 20)
	say.add_theme_color_override("font_color", Color("ffb070"))
	v.add_child(say)
	_type = TypeText.new(say)
	add_child(_type)
	_text = Label.new()
	_text.add_theme_font_size_override("font_size", 22)
	_text.add_theme_color_override("font_color", Color("ffffff"))
	v.add_child(_text)
	# target practice: three cans on the log by the fire
	var cp: Vector3 = world.can_spot
	for i in 3:
		var c: Node3D = load("res://scripts/TutorialCan.gd").new()
		world.add_child(c)
		c.global_position = cp + world.can_side * (-0.6 + i * 0.6)
		cans.append(c)
	player.fired.connect(func(_g): _fired += 1)
	_start_pos = player.global_position
	_start_yaw = player.yaw
	_food = Game.count("fruit")
	Game.tutorial = true


func _done(i: int) -> bool:
	match i:
		0: return player.global_position.distance_to(_start_pos) > 3.0
		1: return absf(angle_difference(player.yaw, _start_yaw)) > 1.2
		2: return cans.all(func(c): return c.dead) or _fired >= 14
		3: return _did.has("reload") or (player.mag[player.gun] >= int(player.GUNS[player.gun]["mag"]) and _fired == 0)
		4: return _did.has("shove")
		5: return _did.has("sprint")
		6: return box == null or not is_instance_valid(box) or box.get("_used") == true
		7: return Game.count("fruit") < _food or Game.count("fruit") == 0
		8: return world.quest > -3 or player.global_position.distance_to(_start_pos) > 25.0
	return true


func _process(delta: float) -> void:
	if Game.setting("tutorial", 1.0) < 0.5 or step >= STEPS.size():
		_finish()
		return
	_panel.visible = not Game.busy
	_t += delta
	if player.reload_t > 0.0: _did["reload"] = true
	if player._melee_cd > 0.0: _did["shove"] = true
	if player.sprinting: _did["sprint"] = true
	if step != _shown:
		_shown = step
		_t = 0.0
		_type.show(STEPS[step][0], STEPS[step][0].get_slice(":", 0))
		_did.clear()
		if step == 7:
			_food = Game.count("fruit")
		if step == 3:
			_fired = 0
	if _mode != Game.input_mode or _t < 0.05:
		_mode = Game.input_mode
	var ctl: Dictionary = STEPS[step][1]
	_title.text = "TUTORIAL  %d / %d        (skip it in the pause menu)" % [step + 1, STEPS.size()]
	if _done_t > 0.0:
		_done_t -= delta
		_text.text = "DONE!"
		_text.add_theme_color_override("font_color", Color("8aff8a"))
		if _done_t <= 0.0:
			step += 1
		return
	_text.text = "> " + String(ctl.get(Game.input_mode, ctl["kb"]))
	_text.add_theme_color_override("font_color", Color("ffffff"))
	if _t > 0.6 and _done(step):
		_done_t = 0.9
		Sfx.play("pickup", player.global_position, -6.0)


func _finish() -> void:
	if Game.tutorial:
		Game.tutorial = false
		Game.toast.emit("Tutorial done. Get home to Bella on Maple Street - help who you can on the way.")
	if Game.setting("tutorial", 1.0) > 0.5:
		Game.settings["tutorial"] = 0.0
		Game.save_settings()
	queue_free()
