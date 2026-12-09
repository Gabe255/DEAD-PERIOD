extends Node
## Game: player stats, input bindings, hit-stop, toasts. Autoloaded as "Game".

signal toast(text: String)
signal card(data: Dictionary)   # a SideCard: big moments slide in from the right (see SideCard.gd)
signal stats_changed

var hp := 100.0
var max_hp := 100.0
var stamina := 100.0
var max_stamina := 100.0
var inventory := {}
var hunger := 100.0
var thirst := 100.0
var warmth := 100.0       # Hard only: rain and night chill you, fires and houses warm you
var bleeding := 0.0       # HP lost per second until you bandage it
var indoors := false      # set by houses / camp each frame
var near_fire := false
var wet := 0.0            # 0..1, out in the rain
var raining := 0.0        # 0..1, set by the weather
var fog := 0.0            # 0..1, set by the weather
var night := 0.0          # 0..1, set by the day/night cycle
var guts := 0.0           # seconds of zombie-guts disguise left (rain washes it off faster)
var flash_batt := 100.0   # flashlight battery %
var days_best := 0        # most days survived (saved)
var style := 0.0          # how you play: -1 sneaky .. +1 loud. Bella and the crew follow your lead
var tutorial := false     # the tutorial panel is up: keep the world quiet so it's not confusing
var photos := {}          # family photos found on Maple Street (owner -> true)
var photos_seen := {}     # ...and already shown to their owner at camp
var weapon_level := 0
var crew_hold := false
## Skill tree: XP from doing things -> skill points -> perks. Each branch unlocks in order.
const SKILLS := {
	"soft_steps": ["stealth", 0, "Soft Steps", "Your footsteps make 40% less noise"],
	"quick_hands": ["stealth", 1, "Quick Hands", "Silent takedowns are 40% faster"],
	"shadow": ["stealth", 2, "Shadow", "Zombies take longer to spot you"],
	"ghost": ["stealth", 3, "Ghost", "Suppressors last twice as long"],
	"field_medic": ["survival", 0, "Field Medic", "Bandage twice as fast, heals 50"],
	"scavenger": ["survival", 1, "Scavenger", "Grab one extra of everything you pick up"],
	"good_girl": ["survival", 2, "Good Girl", "Bella sniffs out stuff from much farther away"],
	"tough": ["survival", 3, "Tough", "+25 max health"],
	"steady": ["combat", 0, "Steady Aim", "30% less bullet spread"],
	"fast_reload": ["combat", 1, "Fast Hands", "Reload 30% faster"],
	"leader": ["combat", 2, "Leader", "Your crew hits 30% harder"],
	"headhunter": ["combat", 3, "Headhunter", "Headshots do 25% more damage"],
}
const XP_FOR := {"kills": 4, "takedowns": 10, "ghost_houses": 40, "memories": 60, "fragments": 8, "kids_found": 80, "mom_found": 120,
	"mom_note": 40, "sniffed": 4, "built": 2, "hotwired": 15, "photos": 15, "notes": 5, "cars": 3, "opened": 1, "looted": 1, "guts": 10,
	"hid": 3, "breakers": 5, "favors": 50, "alarms": 5, "drivers": 10, "days": 30}
var xp := 0
var lvl := 0
var sp := 0               # skill points to spend
var skills := {}
var supp := {}          # gun -> suppressor shots left
var building := false    # build mode is open: fire/swap/reload drive the builder, not the gun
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
	"sub_size": 1.0, "music": 0.7, "sfx": 1.0, "flash": 1.0, "slowmo": 1.0, "seen_warning": 0.0, "terms_ok": 0.0, "tutorial": 1.0, "fps": 60.0,
	"minimap": 1.0, "shadows": 1.0, "shadows_lo": 0.0, "fps_v3": 1.0, "show_fps": 0.0}
const SETTINGS_PATH := "user://settings.cfg"
signal crafted(id: String)
var _hitstop_until := 0

const ITEM_NAMES := {"scrap": "Scrap", "fruit": "Canned food", "berries": "Berries", "wood": "Wood", "fiber": "Cloth",
	"stone": "Stone", "meat": "Raw meat", "cooked": "Cooked meat", "bandage": "Bandage",
	"ammo": "Pistol ammo", "shells": "Shotgun shells", "rifle": "Rifle ammo", "part": "Radio part", "water": "Water bottle", "note": "Note", "battery": "Batteries", "bottle": "Empty bottle", "rock": "Rock", "photo": "Family photo", "badge": "Hospital badge", "suppressor": "Suppressor",
	"firecracker": "Firecrackers", "smoke": "Smoke can", "gas": "Gas can"}
const THROWABLES := ["bottle", "rock", "firecracker", "smoke"]
var npcs := {}   # generated survivors (NPCGen): id -> their info, so camp can rebuild them
var raid := {}   # the house you're in right now: was it clean? (ghost rating)
var throw_pick := ""   # chosen in the backpack; empty = whatever you've got
var mods := {}             # workbench gun mods: mag / grip / loader / hollow
var favors := {}           # side quests: id -> "active" / "done"
var camp_built := {}       # camp projects built
var resume = null         # a ConfigFile while CONTINUE loads (SaveGame.apply clears it)
var journal: Array = []   # Elijah's notebook: "Day 2 - ..." lines, newest last
var _day_mark := {}       # stats at the start of the day, for the journal's end-of-day line


func cur_day() -> int:
	var w := get_tree().current_scene if get_tree() else null
	var dn = w.get("daynight") if w else null
	return int(dn.day) if dn else 1


func journal_note(t: String) -> void:
	var line := "Day %d - %s" % [cur_day(), t]
	if journal.is_empty() or journal[-1] != line:
		journal.append(line)
	if journal.size() > 80:
		journal.pop_front()


## Written at dawn: a quick look back at yesterday, the way Elijah would put it.
func journal_day(d: int) -> void:
	var k := int(stats.get("kills", 0)) - int(_day_mark.get("kills", 0))
	var l := int(stats.get("looted", 0)) - int(_day_mark.get("looted", 0))
	var g := int(stats.get("ghost_houses", 0)) - int(_day_mark.get("ghost_houses", 0))
	var mood: String = ["Still here.", "Made it through another one.", "Bella slept on my feet all night.", "Jordan snored like a chainsaw.", "Didn't sleep much."][randi() % 5]
	var line := "Day %d - %s %d of them down, grabbed %d things" % [d, mood, k, l]
	if g > 0:
		line += ", %d %s nobody even knew I was in" % [g, "house" if g == 1 else "houses"]
	journal.append(line + ".")
	_day_mark = stats.duplicate()
const WEAPONS := ["Pistol"]
## id -> [label, cost {item: n}, what it does]
const RECIPES := {
	"bandage": ["Bandage", {"fiber": 3}, "F: heal 35 HP"],
	"cooked": ["Cook meat", {"meat": 2}, "Q: +60 hunger, +15 HP"],
	"ammo": ["Pistol ammo x12", {"scrap": 3}, "reload with R / square"],
	"shells": ["Shotgun shells x6", {"scrap": 4, "stone": 1}, "for the shotgun"],
	"campfire": ["Campfire", {"wood": 5, "stone": 4}, "respawn point + crafting"],
	"spikes": ["Spike barricade", {"wood": 4, "fiber": 2}, "hurts enemies that touch it"],
	"suppressor": ["Suppressor", {"scrap": 6, "fiber": 2}, "fits the pistol or AR: quiet shots"],
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_progress()
	# the look lives in assets/ui/theme.tres (regenerate it with tests/mk_theme.gd after changing make_theme)
	Input.joy_connection_changed.connect(_on_joy)
	if not Input.get_connected_joypads().is_empty():
		input_mode = "pad"
	low_spec = OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile")
	if OS.has_feature("web") and not low_spec:
		# iPads report themselves as a Mac: a "Mac" with a touchscreen is a tablet
		low_spec = bool(JavaScriptBridge.eval("navigator.maxTouchPoints > 1 && /Mac/.test(navigator.userAgent)", true))
	if OS.has_feature("web"):
		print("device: low_spec=", low_spec)
	if low_spec:
		input_mode = "touch"
	_bind_inputs()
	load_settings()
	_set_quality.call_deferred(0)


## Which controls you're using right now: a controller, keyboard + mouse, or the touch screen.
## Plugging in / unplugging a controller switches on its own; so does pressing a key or touching the screen.
var touch_device := false   # set by TouchControls on phones / tablets


func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4):
		_set_mode("pad")
	elif e is InputEventKey and e.pressed:
		_set_mode("kb")
	elif e is InputEventMouseButton and not touch_device:
		_set_mode("kb")
	elif e is InputEventScreenTouch and touch_device:
		_set_mode("touch")


func _set_mode(m: String) -> void:
	if m == "touch" and not Input.get_connected_joypads().is_empty():
		return   # a controller is plugged in: a stray tap on the screen shouldn't pop the buttons back up
	if input_mode != m:
		input_mode = m
		if m == "kb" and touch_device:
			toast.emit("Keyboard detected - touch buttons hidden (tap the screen to bring them back)")


func _on_joy(device: int, connected: bool) -> void:
	if connected:
		_set_mode("pad")
		var nm := Input.get_joy_name(device)
		toast.emit("Controller connected" + ((": " + nm) if nm != "" else "") + " - touch buttons hidden")
	elif Input.get_connected_joypads().is_empty():
		_set_mode("touch" if touch_device else "kb")
		toast.emit("Controller disconnected" + (" - touch buttons are back" if touch_device else ""))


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
		"reload": [["k", KEY_R], ["j", JOY_BUTTON_RIGHT_SHOULDER]],
		"swap": [["k", KEY_TAB], ["k", KEY_1], ["j", JOY_BUTTON_LEFT_SHOULDER]],
		"melee": [["k", KEY_V], ["j", JOY_BUTTON_X]],
		"quick_turn": [["k", KEY_T], ["j", JOY_BUTTON_RIGHT_STICK]],
		"bella": [["k", KEY_C], ["j", JOY_BUTTON_DPAD_RIGHT]],
		"interact": [["k", KEY_E], ["j", JOY_BUTTON_Y]],
		"heal": [["k", KEY_Q], ["j", JOY_BUTTON_DPAD_UP]],
		"bandage": [["k", KEY_F], ["j", JOY_BUTTON_DPAD_DOWN]],
		"crew": [["k", KEY_G], ["j", JOY_BUTTON_DPAD_LEFT]],
		"crouch": [["k", KEY_X], ["k", KEY_CTRL], ["j", JOY_BUTTON_B]],
		"place_spikes": [["k", KEY_B], ["j", JOY_BUTTON_BACK]],
		"place_fire": [["k", KEY_H]],
		"build": [["k", KEY_N]],
		"throw": [["k", KEY_Z]],
		"bag": [["k", KEY_I], ["k", KEY_J]],
		"flashlight": [["k", KEY_L], ["j", JOY_BUTTON_TOUCHPAD]],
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


const TIPS := [
	"Crouch to move quietly. Zombies hear running from a long way off.",
	"Throw a bottle to send zombies the wrong way.",
	"Get behind a zombie that hasn't seen you for a silent takedown.",
	"Holster your gun: you move quieter with just a knife or a bat.",
	"A bleeding wound leaves a blood trail. Zombies follow it. Hold bandage to stop it.",
	"Hide in a closet. If they didn't see you get in, they walk right past.",
	"Zombie guts on your clothes make you smell like one of them. Rain washes it off.",
	"Kicking a door in is LOUD. Pry it open with a knife or crowbar instead.",
	"Close the door behind you. Barricade it with scrap if they're hunting you.",
	"Hold the Bella button to tell her to stay quiet. Tap it to send her after something.",
	"Bella and your crew copy how you play: sneak and they sneak, go loud and they go loud.",
	"Your flashlight helps you see - and helps them see you.",
	"Car alarms die when the battery runs out. Or let Mina cut them.",
	"Bella can sniff out hidden stashes in houses. Follow her when she starts sniffing.",
	"Leg shots knock zombies down into crawlers.",
	"Rain covers the sound of your footsteps, but it washes the guts off too.",
	"Read notes in houses and cars, then check the theory wall at camp.",
	"Family photos on Maple Street bookshelves mean a lot to people at camp.",
	"Walking on broken glass is loud. Watch your step.",
	"The rain barrel at camp fills up when it rains.",
]
var _load_layer: CanvasLayer


## The game's look: Oswald for menus and HUD, dark panels, zombie-green highlights, blood-red when pressed.
static func make_theme() -> Theme:
	var th := Theme.new()
	var f := FontVariation.new()
	f.base_font = load("res://assets/fonts/Oswald.ttf")
	f.fallbacks = [load("res://assets/fonts/Inter-SemiBold.otf")]   # symbols Oswald doesn't have
	f.variation_embolden = 0.15
	th.default_font = f
	th.default_font_size = 20
	var mk := func(bg: Color, border: Color, bw: int) -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		sb.border_color = border
		sb.set_border_width_all(bw)
		sb.set_corner_radius_all(4)
		sb.content_margin_left = 16; sb.content_margin_right = 16
		sb.content_margin_top = 6; sb.content_margin_bottom = 6
		return sb
	th.set_stylebox("normal", "Button", mk.call(Color(0.06, 0.08, 0.06, 0.88), Color(0.3, 0.45, 0.22), 2))
	th.set_stylebox("hover", "Button", mk.call(Color(0.12, 0.2, 0.08, 0.95), Color("7ed640"), 3))
	th.set_stylebox("focus", "Button", mk.call(Color(0.12, 0.2, 0.08, 0.0), Color("7ed640"), 3))
	th.set_stylebox("pressed", "Button", mk.call(Color(0.35, 0.04, 0.04, 0.95), Color("e04030"), 3))
	th.set_stylebox("disabled", "Button", mk.call(Color(0.05, 0.05, 0.05, 0.6), Color(0.2, 0.2, 0.2), 2))
	for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:   # on/off switches stay plain
		th.set_stylebox(st, "CheckButton", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", Color("e8f0d8"))
	th.set_color("font_hover_color", "Button", Color("c8ff90"))
	th.set_color("font_focus_color", "Button", Color("c8ff90"))
	th.set_color("font_pressed_color", "Button", Color("ffd0c8"))
	var panel := mk.call(Color(0.04, 0.05, 0.04, 0.94), Color(0.32, 0.5, 0.2), 2) as StyleBoxFlat
	panel.content_margin_left = 22; panel.content_margin_right = 22; panel.content_margin_top = 16; panel.content_margin_bottom = 16
	panel.shadow_color = Color(0, 0, 0, 0.6); panel.shadow_size = 18
	th.set_stylebox("panel", "PanelContainer", panel)
	th.set_stylebox("panel", "Panel", panel)
	th.set_color("font_color", "Label", Color("eef2e6"))
	return th


func tip() -> String:
	return "TIP: " + TIPS[randi() % TIPS.size()]


## Story chapters: the loading card's art and the big word on it.
const CHAPTERS := {
	"school": ["school", "SCHOOL'S OUT"],
	"town": ["town", "MAIN STREET"],
	"bella": ["bella", "FIND BELLA"],
	"woods": ["bella", "INTO THE WOODS"],
	"camp": ["camp", "RAY'S CAMP"],
	"survive": ["survive", "HOLD THE LINE"],
}


## Where the story is right now, for the loading card.
func chapter_now() -> String:
	var w: Node = get_tree().current_scene
	var q: Variant = w.get("quest") if w else null
	if q == null:
		return "school"
	match int(q):
		-3: return "town"
		-2: return "bella"
		-1: return "woods"
		0, 1, 2, 3: return "camp"
	return "survive"


## A loading card: comic panels of the current chapter, its name big, and a tip.
func loading(on: bool, chapter := "") -> void:
	if on:
		if _load_layer:
			return
		if chapter == "" or not CHAPTERS.has(chapter):
			chapter = chapter_now()
		var ch: Array = CHAPTERS[chapter]
		_load_layer = CanvasLayer.new()
		_load_layer.layer = 50
		add_child(_load_layer)
		var bg := ColorRect.new()
		bg.color = Color(0.05, 0.06, 0.05)
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		_load_layer.add_child(bg)
		var art := TextureRect.new()
		art.texture = load("res://assets/ui/load/load_%s.jpg" % ch[0])
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.add_child(art)
		# a dark band at the bottom so the words read over the art
		var shade := TextureRect.new()
		var gt := GradientTexture2D.new(); var gr := Gradient.new()
		gr.set_color(0, Color(0, 0, 0, 0)); gr.set_color(1, Color(0, 0, 0, 0.88))
		gt.gradient = gr; gt.fill_from = Vector2(0, 0); gt.fill_to = Vector2(0, 1)
		shade.texture = gt
		shade.anchor_left = 0; shade.anchor_right = 1; shade.anchor_top = 0.55; shade.anchor_bottom = 1
		shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.add_child(shade)
		var anton: Font = load("res://assets/fonts/Anton-Regular.ttf")
		var v := VBoxContainer.new()
		v.anchor_left = 0; v.anchor_right = 0.62; v.anchor_top = 1; v.anchor_bottom = 1
		v.offset_left = 48; v.offset_top = -300; v.offset_bottom = -36
		v.alignment = BoxContainer.ALIGNMENT_END
		v.add_theme_constant_override("separation", 2)
		bg.add_child(v)
		var word := Label.new()
		word.text = ch[1]
		word.add_theme_font_override("font", anton)
		word.add_theme_font_size_override("font_size", 104)
		word.add_theme_color_override("font_color", Color("9ee860"))
		word.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.02))
		word.add_theme_constant_override("outline_size", 22)
		word.add_theme_color_override("font_shadow_color", Color(0.55, 0.04, 0.05, 0.9))
		word.add_theme_constant_override("shadow_offset_x", 6); word.add_theme_constant_override("shadow_offset_y", 6)
		v.add_child(word)
		var l := Label.new()
		l.text = tip()
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 22)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		l.add_theme_constant_override("outline_size", 6)
		v.add_child(l)
		var logo := TextureRect.new()
		logo.texture = load("res://assets/ui/logo.png")
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.offset_left = 44; logo.offset_right = 324; logo.offset_top = 38; logo.offset_bottom = 186   # up in the sky of the big panel
		bg.add_child(logo)
		var h := Label.new()
		h.text = "LOADING..."
		h.add_theme_font_override("font", anton)
		h.add_theme_font_size_override("font_size", 26)
		h.add_theme_color_override("font_color", Color("e8e4d0"))
		h.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		h.add_theme_constant_override("outline_size", 8)
		h.anchor_left = 1; h.anchor_right = 1; h.anchor_top = 1; h.anchor_bottom = 1
		h.offset_left = -220; h.offset_right = -44; h.offset_top = -58; h.offset_bottom = -20
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		bg.add_child(h)
		var tw := h.create_tween().set_loops()
		tw.tween_property(h, "modulate:a", 0.35, 0.6)
		tw.tween_property(h, "modulate:a", 1.0, 0.6)
	elif _load_layer:
		var lay := _load_layer
		_load_layer = null
		var bg: ColorRect = lay.get_child(0)
		var tw := create_tween()
		tw.tween_interval(1.2)
		for c in lay.get_children():
			tw.parallel().tween_property(c, "modulate:a", 0.0, 0.6)
		tw.tween_callback(lay.queue_free)


## Nudge the play-style meter (gunshots and kicks push it loud, takedowns and sneaking push it quiet).
func push_style(v: float) -> void:
	var was := style
	style = clampf(style + v, -1.0, 1.0)
	if was > -0.35 and style <= -0.35:
		toast.emit("Your crew's following your lead: staying quiet")
	elif was < 0.35 and style >= 0.35:
		toast.emit("Your crew's following your lead: going loud")


## Fresh start (from the title screen).
func new_game() -> void:
	building = false
	supp = {}
	mods = {}; favors = {}; camp_built = {}
	xp = 0; lvl = 0; sp = 0; skills = {}
	max_hp = 100.0
	journal = ["Day 1 - Last day of school. Then everything happened. Writing this down so I remember."]
	_day_mark = {}
	npcs = {}
	throw_pick = ""
	raid = {}
	calm = false
	cutscene = false
	hp = max_hp
	stamina = max_stamina
	hunger = 100.0
	thirst = 100.0
	warmth = 100.0
	bleeding = 0.0
	guts = 0.0
	flash_batt = 100.0
	photos = {}
	photos_seen = {}
	tutorial = false
	style = 0.0
	inventory = {"bottle": 1}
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
	apply_fps()


## FPS limit: a steady 30 or 60 instead of the browser pushing as hard as it can (keeps phones cool,
## stops memory spikes on long sessions). 0 = no limit.
func apply_fps() -> void:
	Engine.max_fps = int(setting("fps", 60.0))


## Sun shadows (phones get short, cheap ones; they can be switched off in settings if it lags).
func shadows_on() -> bool:
	return bool(gq("shadow"))


## Graphics quality: 0 = Low (smoothest), 1 = Medium, 2 = High (best looking).
## Phones and tablets start on Low, computers on High. Pause menu > Performance changes it.
const GFX := [
	{"name": "Low", "draw": 0.65, "grass_r": 14.0, "grass_n": 110, "shadow": false, "shadow_dist": 0.0, "glow": false,
		"scale_max": 0.8, "trees": 0.6, "lights": 16.0, "msaa": 0, "crowd": 0.7},
	{"name": "Medium", "draw": 0.85, "grass_r": 20.0, "grass_n": 180, "shadow": true, "shadow_dist": 28.0, "glow": false,
		"scale_max": 0.9, "trees": 0.8, "lights": 26.0, "msaa": 2, "crowd": 0.85},
	{"name": "High", "draw": 1.0, "grass_r": 26.0, "grass_n": 280, "shadow": true, "shadow_dist": 60.0, "glow": true,
		"scale_max": 1.0, "trees": 1.0, "lights": 40.0, "msaa": 4, "crowd": 1.0},
]
signal gfx_changed


func gfx() -> int:
	return clampi(int(setting("gfx", 0.0 if low_spec else 2.0)), 0, 2)


func gq(key: String):
	return GFX[gfx()][key]


func set_gfx(level: int) -> void:
	settings["gfx"] = float(clampi(level, 0, 2))
	save_settings()
	_set_quality(quality)
	gfx_changed.emit()


func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		for k in settings:
			settings[k] = cf.get_value("s", k, settings[k])
		difficulty = cf.get_value("s", "difficulty", 1)
	if low_spec and not cf.has_section_key("s", "fps_v3"):   # new players, or settings saved before this update
		settings["fps"] = 60.0          # 45 looked choppy: phones are back to 60...
		settings["shadows_lo"] = 0.0    # ...with shadows off to keep it smooth (switch them on in settings)
	apply_fps()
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
	vp.scaling_3d_scale = minf(QUALITY_SCALES[q], float(gq("scale_max")))
	# smooth edges while there's headroom: 4x on High (2x on phones/tablets), 2x on Medium, off once it has to scale down
	var aa := int(gq("msaa"))
	if low_spec:
		aa = mini(aa, 2)
	if q > 0:
		aa = 0
	vp.msaa_3d = {0: Viewport.MSAA_DISABLED, 2: Viewport.MSAA_2X, 4: Viewport.MSAA_4X}[aa]
	print("auto quality -> ", q, " scale ", vp.scaling_3d_scale)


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
	var w := get_tree().current_scene
	if calm or cutscene or busy or get_tree().paused or w == null or w.get("daynight") == null:
		return
	_survival(delta)
	if _hitstop_until > 0 and Time.get_ticks_msec() >= _hitstop_until:
		_hitstop_until = 0
		Engine.time_scale = 1.0


## Freeze-frame on impact (real-time, so it works while time is slowed).
func hit_stop(seconds := 0.06) -> void:
	Engine.time_scale = 0.05
	_hitstop_until = maxi(_hitstop_until, Time.get_ticks_msec() + int(seconds * 1000.0))


# ---- survival: thirst, bleeding, warmth (Hard) -----------------------------------------------
var _warn_t := 0.0


func _survival(delta: float) -> void:
	_warn_t -= delta
	thirst = maxf(thirst - delta * 100.0 / 420.0, 0.0)          # empty in ~7 minutes
	if thirst <= 0.0 and hp > 1.0:
		hp = maxf(hp - 1.0 * delta, 1.0)
		stats_changed.emit()
		_warn("You're dehydrated - drink some water (Q)")
	if guts > 0.0:
		guts = maxf(guts - delta * (1.0 + 5.0 * raining), 0.0)   # the rain washes it off fast
		if guts <= 0.0:
			toast.emit("The zombie guts washed off - they can tell you're alive again" if raining > 0.3 else "The guts disguise wore off")
	if bleeding > 0.0:
		hp -= bleeding * delta
		bleeding = maxf(bleeding - delta * 0.05, 0.0)             # slowly clots on its own... very slowly
		stats_changed.emit()
		_warn("You're bleeding - bandage it (F)")
		if hp <= 0.0:
			hp = 0.0
			bleeding = 0.0
			var pl := get_tree().get_first_node_in_group("player") as Player
			if pl and pl.state != Player.S.DEAD:
				pl._die()
	wet = clampf(wet + (raining * 0.08 if not indoors else -0.12) * delta, 0.0, 1.0)
	if difficulty >= 2:
		var cold := 0.35 * night + 1.1 * wet + 0.5 * raining
		if indoors:
			cold *= 0.2
		var heat := 6.0 if near_fire else (1.2 if indoors else 0.0)
		warmth = clampf(warmth - cold * delta * 1.2 + heat * delta, 0.0, 100.0)
		if warmth <= 0.0 and hp > 1.0:
			hp = maxf(hp - 1.2 * delta, 1.0)
			stats_changed.emit()
			_warn("You're freezing - get inside or find a fire")
	else:
		warmth = 100.0


func _warn(t: String) -> void:
	if _warn_t <= 0.0:
		_warn_t = 12.0
		toast.emit(t)


## Big hits can open a wound. Hard makes it worse.
func wound(dmg: float) -> void:
	if dmg >= 9.0 and randf() < [0.25, 0.4, 0.55][difficulty]:
		var was := bleeding
		bleeding = minf(bleeding + dmg * 0.05, 2.2)
		if was <= 0.0:
			toast.emit("You're bleeding! Bandage it (F)")


# ---- lifetime stats + achievements (saved between runs) ------------------------------------
const PROGRESS_PATH := "user://progress.cfg"
## id -> [title, description, stat, needed]
const ACH := {
	"thrown": ["Over There!", "Distract zombies with 10 throws", "thrown", 10],
	"guts": ["One Of Them", "Wear the zombie-guts disguise", "guts", 1],
	"hid": ["Hide And Seek", "Hide in a closet", "hid", 1],
	"cat": ["It Was Just A Cat", "Find the cat in the cabinet", "cat", 1],
	"photos": ["Memories", "Bring back all 3 family photos", "photos", 3],
	"days3": ["Still Here", "Survive 3 days", "days", 3],
	"pried": ["Quiet Entry", "Pry open 5 doors", "pried", 5],
	"barricade": ["Not Tonight", "Barricade a door", "barricades", 1],
	"first_car": ["Window Shopping", "Open your first car", "cars", 1],
	"cars10": ["Car Lot", "Search 10 cars", "cars", 10],
	"alarm": ["Wake The Neighborhood", "Set off a car alarm", "alarms", 1],
	"alarms5": ["Not Again", "Set off 5 car alarms", "alarms", 5],
	"driver": ["Wrong Seat", "Find a zombie still buckled in", "drivers", 1],
	"hotwire": ["Hot Hands", "Hotwire a car with Mina", "hotwired", 1],
	"looted50": ["Pack Rat", "Grab 50 things", "looted", 50],
	"looted250": ["Hoarder", "Grab 250 things", "looted", 250],
	"opened25": ["Nosy", "Open 25 drawers, doors and cabinets", "opened", 25],
	"notes3": ["Reader", "Read 3 notes", "notes", 3],
	"notes_all": ["Every Story", "Find every note in Hollowbrook", "notes", 14],
	"sniff": ["Good Girl", "Bella sniffs out 5 hidden stashes", "sniffed", 5],
	"storm": ["Rain Check", "Live through a thunderstorm", "storms", 1],
	"orders": ["Squad Leader", "Give your crew 15 orders", "orders", 15],
	"bandaged": ["Patched Up", "Stop bleeding 5 times", "bled", 5],
	"kills100": ["Hundred Club", "Take down 100 zombies", "kills", 100],
	"kills1000": ["Thousand Club", "Take down 1000 zombies", "kills", 1000],
	"ghost": ["Ghost", "5 silent takedowns", "takedowns", 5],
	"ghost50": ["Never Saw Me", "50 silent takedowns", "takedowns", 50],
	"water": ["Hydrated", "Drink 20 bottles of water", "drank", 20],
}
var stats := {}
var unlocked := {}
var notes_found := {}
signal achieved(id: String)


func stat(k: String, n := 1) -> void:
	stats[k] = int(stats.get(k, 0)) + n
	if XP_FOR.has(k) and n > 0:
		add_xp(int(XP_FOR[k]) * n)
	for id in ACH:
		var a: Array = ACH[id]
		if a[2] == k and not unlocked.has(id) and int(stats[k]) >= int(a[3]):
			unlocked[id] = Time.get_unix_time_from_system()
			card.emit({"head": "Achievement unlocked", "title": a[0], "sub": a[1], "stars": -1, "accent": Color("ffc83a"), "small": true})
			achieved.emit(id)
			Sfx.ui("ui_ok", -2.0)
	_save_progress_soon()


var _save_t := -1.0


func xp_next() -> int:
	return 100 + lvl * 40


func add_xp(n: int) -> void:
	xp += n
	while xp >= xp_next():
		xp -= xp_next()
		lvl += 1
		sp += 1
		card.emit({"head": "Level %d" % lvl, "title": "SKILL POINT", "sub": "Open the backpack (I / BAG) to pick a perk", "stars": -1, "accent": Color("7ad0ff")})
		Sfx.ui("ui_ok", -2.0)


func has_skill(id: String) -> bool:
	return skills.has(id)


## Can this one be learned right now? (a point to spend, and the one before it in the branch)
func can_learn(id: String) -> bool:
	if skills.has(id) or sp <= 0:
		return false
	var s: Array = SKILLS[id]
	for o in SKILLS:
		if SKILLS[o][0] == s[0] and int(SKILLS[o][1]) == int(s[1]) - 1 and not skills.has(o):
			return false
	return true


func learn(id: String) -> void:
	if not can_learn(id):
		return
	sp -= 1
	skills[id] = true
	if id == "tough":
		max_hp += 25.0
		heal(25.0)
	card.emit({"head": "Perk learned", "title": String(SKILLS[id][2]).to_upper(), "sub": SKILLS[id][3], "stars": -1, "accent": Color("7ad0ff")})


func _save_progress_soon() -> void:
	if _save_t < 0.0:
		_save_t = 3.0
		get_tree().create_timer(3.0, true).timeout.connect(func():
			_save_t = -1.0
			save_progress())


func save_progress() -> void:
	var cf := ConfigFile.new()
	cf.set_value("p", "stats", stats)
	cf.set_value("p", "unlocked", unlocked)
	cf.set_value("p", "notes", notes_found)
	cf.set_value("p", "days_best", days_best)
	cf.save(PROGRESS_PATH)


func load_progress() -> void:
	var cf := ConfigFile.new()
	if cf.load(PROGRESS_PATH) == OK:
		stats = cf.get_value("p", "stats", {})
		unlocked = cf.get_value("p", "unlocked", {})
		notes_found = cf.get_value("p", "notes", {})
		days_best = cf.get_value("p", "days_best", 0)
