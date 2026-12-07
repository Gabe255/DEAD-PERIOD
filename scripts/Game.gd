extends Node
## Game: player stats, input bindings, hit-stop, toasts. Autoloaded as "Game".

signal toast(text: String)
signal stats_changed

var hp := 100.0
var max_hp := 100.0
var stamina := 100.0
var max_stamina := 100.0
var inventory := {}
var hunger := 100.0
var weapon_level := 0
var crew_hold := false
var busy := false        # dialogue / crafting open
var jog := false
var calm := false
var cutscene := false   # true while a cutscene plays: touch buttons hide
var saved: Array = []   # survivors you helped downtown; they live at camp     # the school-day prologue: no bars, no gun buttons         # phones: stick pushed all the way = jog
var input_mode := "kb"    # kb / pad / touch: which hints and prompts to show
var low_spec := false     # phones: lighter graphics
var recruited := {}
var difficulty := 1        # 0 easy, 1 normal, 2 hard
var settings := {"sens": 1.0, "shake": 1.0, "aim_assist": 1.0, "invert_y": 0.0, "toggle_aim": 0.0,
	"sub_size": 1.0, "music": 0.7, "sfx": 1.0, "flash": 1.0, "seen_warning": 0.0, "tutorial": 1.0}
const SETTINGS_PATH := "user://settings.cfg"
signal crafted(id: String)
var _hitstop_until := 0

const ITEM_NAMES := {"scrap": "Scrap", "fruit": "Canned food", "berries": "Berries", "wood": "Wood", "fiber": "Cloth",
	"stone": "Stone", "meat": "Raw meat", "cooked": "Cooked meat", "bandage": "Bandage",
	"ammo": "Pistol ammo", "shells": "Shotgun shells", "rifle": "Rifle ammo", "part": "Radio part"}
const WEAPONS := ["Pistol"]
## id -> [label, cost {item: n}, what it does]
const RECIPES := {
	"bandage": ["Bandage", {"fiber": 3}, "F: heal 35 HP"],
	"cooked": ["Cook meat", {"meat": 2}, "Q: +60 hunger, +15 HP"],
	"ammo": ["Pistol ammo x12", {"scrap": 3}, "reload with R / square"],
	"shells": ["Shotgun shells x6", {"scrap": 4, "stone": 1}, "for the shotgun"],
	"campfire": ["Campfire", {"wood": 5, "stone": 4}, "respawn point + crafting"],
	"spikes": ["Spike barricade", {"wood": 4, "fiber": 2}, "hurts enemies that touch it"],
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	low_spec = OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile")
	if low_spec:
		input_mode = "touch"
	_bind_inputs()
	load_settings()


func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4):
		input_mode = "pad"
	elif (e is InputEventKey or e is InputEventMouseButton) and input_mode != "touch":
		input_mode = "kb"


func _bind_inputs() -> void:
	# k = keyboard key, m = mouse button, j = gamepad button, a = gamepad axis
	var map := {
		"move_left": [["k", KEY_A], ["k", KEY_LEFT], ["a", JOY_AXIS_LEFT_X, -1.0]],
		"move_right": [["k", KEY_D], ["k", KEY_RIGHT], ["a", JOY_AXIS_LEFT_X, 1.0]],
		"move_forward": [["k", KEY_W], ["k", KEY_UP], ["a", JOY_AXIS_LEFT_Y, -1.0]],
		"move_back": [["k", KEY_S], ["k", KEY_DOWN], ["a", JOY_AXIS_LEFT_Y, 1.0]],
		"cam_left": [["a", JOY_AXIS_RIGHT_X, -1.0]],
		"cam_right": [["a", JOY_AXIS_RIGHT_X, 1.0]],
		"cam_up": [["a", JOY_AXIS_RIGHT_Y, -1.0]],
		"cam_down": [["a", JOY_AXIS_RIGHT_Y, 1.0]],
		# PlayStation: cross = A, circle = B, square = X, triangle = Y, R2/L2 = triggers
		"jump": [["k", KEY_SPACE], ["j", JOY_BUTTON_A]],
		"sprint": [["k", KEY_SHIFT], ["j", JOY_BUTTON_LEFT_STICK]],
		"fire": [["m", MOUSE_BUTTON_LEFT], ["a", JOY_AXIS_TRIGGER_RIGHT, 1.0]],
		"aim": [["m", MOUSE_BUTTON_RIGHT], ["a", JOY_AXIS_TRIGGER_LEFT, 1.0]],
		"reload": [["k", KEY_R], ["j", JOY_BUTTON_X]],
		"swap": [["k", KEY_TAB], ["k", KEY_1], ["j", JOY_BUTTON_Y]],
		"melee": [["k", KEY_V], ["j", JOY_BUTTON_RIGHT_STICK]],
		"bella": [["k", KEY_C], ["j", JOY_BUTTON_RIGHT_SHOULDER]],
		"interact": [["k", KEY_E], ["j", JOY_BUTTON_B]],
		"heal": [["k", KEY_Q], ["j", JOY_BUTTON_DPAD_UP]],
		"bandage": [["k", KEY_F], ["j", JOY_BUTTON_DPAD_DOWN]],
		"crew": [["k", KEY_G], ["j", JOY_BUTTON_DPAD_LEFT]],
		"place_spikes": [["k", KEY_B], ["j", JOY_BUTTON_DPAD_RIGHT]],
		"place_fire": [["k", KEY_H], ["j", JOY_BUTTON_BACK]],
		"pause": [["k", KEY_ESCAPE], ["k", KEY_P], ["j", JOY_BUTTON_START]],
		# kept so menus / dialogue that listen for them still work
		"attack": [["m", MOUSE_BUTTON_LEFT], ["a", JOY_AXIS_TRIGGER_RIGHT, 1.0]],
		"block": [["m", MOUSE_BUTTON_RIGHT]],
		"dodge": [["k", KEY_SHIFT]],
		"lock_on": [["k", KEY_MINUS]],
	}
	for action in map:
		if InputMap.has_action(action):
			InputMap.erase_action(action)
		InputMap.add_action(action, 0.25)
		for b in map[action]:
			var ev: InputEvent
			match b[0]:
				"k":
					ev = InputEventKey.new(); ev.physical_keycode = b[1]
				"m":
					ev = InputEventMouseButton.new(); ev.button_index = b[1]
				"j":
					ev = InputEventJoypadButton.new(); ev.button_index = b[1]
				"a":
					ev = InputEventJoypadMotion.new(); ev.axis = b[1]; ev.axis_value = b[2]
			InputMap.action_add_event(action, ev)


## Fresh start (from the title screen).
func new_game() -> void:
	calm = false
	cutscene = false
	hp = max_hp
	stamina = max_stamina
	hunger = 100.0
	inventory = {}
	weapon_level = 0
	recruited = {}
	saved = []
	crew_hold = false
	busy = false
	Engine.time_scale = 1.0


# ---- settings ---------------------------------------------------------------------------------
func setting(k: String, def := 0.0) -> float:
	return float(settings.get(k, def))


func inv_y() -> float:
	return -1.0 if setting("invert_y") > 0.5 else 1.0


func dmg_taken_mult() -> float:
	return [0.5, 1.0, 1.6][difficulty]


func loot_mult() -> float:
	return [1.6, 1.0, 0.7][difficulty]


func save_settings() -> void:
	var cf := ConfigFile.new()
	for k in settings:
		cf.set_value("s", k, settings[k])
	cf.set_value("s", "difficulty", difficulty)
	cf.save(SETTINGS_PATH)
	apply_audio()


func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		for k in settings:
			settings[k] = cf.get_value("s", k, settings[k])
		difficulty = cf.get_value("s", "difficulty", 1)
	apply_audio()


func apply_audio() -> void:
	var m := AudioServer.get_bus_index("Music")
	if m < 0:
		AudioServer.add_bus()
		m = AudioServer.bus_count - 1
		AudioServer.set_bus_name(m, "Music")
		AudioServer.set_bus_send(m, "Master")
	AudioServer.set_bus_volume_db(m, linear_to_db(maxf(setting("music"), 0.001)))
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(setting("sfx", 1.0), 0.001)))


# ---- stats --------------------------------------------------------------------------------
func damage(amount: float) -> float:
	var before := hp
	hp = clampf(hp - amount, 0.0, max_hp)
	stats_changed.emit()
	return before - hp


func heal(amount: float) -> void:
	hp = clampf(hp + amount, 0.0, max_hp)
	stats_changed.emit()


func use_stamina(amount: float) -> bool:
	if stamina < amount:
		return false
	stamina -= amount
	return true


func add_item(id: String, n := 1) -> void:
	inventory[id] = int(inventory.get(id, 0)) + n
	toast.emit("+%d %s" % [n, ITEM_NAMES.get(id, id)])


func count(id: String) -> int:
	return int(inventory.get(id, 0))


func damage_mult() -> float:
	return [1.0, 1.4, 1.8][weapon_level]


func can_craft(id: String) -> bool:
	var cost: Dictionary = RECIPES[id][1]
	for k in cost:
		if count(k) < int(cost[k]):
			return false
	return true


func craft(id: String) -> bool:
	if not can_craft(id):
		return false
	var cost: Dictionary = RECIPES[id][1]
	for k in cost:
		inventory[k] = count(k) - int(cost[k])
	match id:
		"ammo": inventory["ammo"] = count("ammo") + 12
		"shells": inventory["shells"] = count("shells") + 6
		"bandage", "cooked": inventory[id] = count(id) + 1
		"campfire", "spikes": inventory[id] = count(id) + 1
	crafted.emit(id)
	toast.emit("Crafted: " + RECIPES[id][0])
	return true


## Auto graphics: on a phone that can't keep up, render the 3D at a lower resolution (the HUD stays sharp)
## and drop anti-aliasing; on one that has room to spare, step back up. Checked every couple of seconds.
const QUALITY_SCALES := [1.0, 0.85, 0.72, 0.6, 0.5]
var quality := 0
var _q_frames := 0
var _q_time := 0.0
var _q_slow := 0
var _q_fast := 0


func _auto_quality(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.01)
	if real > 0.25:
		return     # a loading hitch, not a slow phone
	_q_frames += 1
	_q_time += real
	if _q_time < 2.0:
		return
	var fps := _q_frames / _q_time
	_q_frames = 0; _q_time = 0.0
	if get_tree().paused:
		return
	_q_slow = _q_slow + 1 if fps < 27.0 else 0
	_q_fast = _q_fast + 1 if fps > 56.0 else 0
	if _q_slow >= 2 and quality < QUALITY_SCALES.size() - 1:
		_set_quality(quality + 1)
	elif _q_fast >= 6 and quality > 0:
		_set_quality(quality - 1)


func _set_quality(q: int) -> void:
	quality = q
	_q_slow = 0; _q_fast = 0
	var vp := get_viewport()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = QUALITY_SCALES[q]
	vp.msaa_3d = Viewport.MSAA_DISABLED if q >= 1 else Viewport.MSAA_2X
	print("auto quality -> ", q, " scale ", QUALITY_SCALES[q])


## Calm enough for the crew to goof around? (no busy dialogue, not paused)
func horde_idle_ok() -> bool:
	return not busy and not get_tree().paused


func _process(delta: float) -> void:
	_auto_quality(delta)
	stamina = minf(stamina + 26.0 * delta, max_stamina)
	hunger = maxf(hunger - delta * 100.0 / 540.0, 0.0)   # empty in ~9 minutes
	if hunger <= 0.0 and hp > 1.0:
		hp = maxf(hp - 0.8 * delta, 1.0)   # starving wears you down, never kills
		stats_changed.emit()
	if _hitstop_until > 0 and Time.get_ticks_msec() >= _hitstop_until:
		_hitstop_until = 0
		Engine.time_scale = 1.0


## Freeze-frame on impact (real-time, so it works while time is slowed).
func hit_stop(seconds := 0.06) -> void:
	Engine.time_scale = 0.05
	_hitstop_until = maxi(_hitstop_until, Time.get_ticks_msec() + int(seconds * 1000.0))
