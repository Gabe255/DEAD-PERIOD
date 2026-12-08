extends Node3D
## Opening: a heads-up screen (and difficulty), then home on the couch watching Captain Comet.
## The TV cuts to breaking news that won't turn off, Mom calls from the kitchen, someone bangs on the door,
## Mom sends Elijah and Bella to Ray's camp. Any time: hold Esc / Start / tap-and-hold to skip.

var cam: Camera3D
var _ui: CanvasLayer
var _sub: Label
var _fade: ColorRect
var _warn: Control
var _t := -1.0          # -1 while the heads-up screen is up
var _beat := 0
var _skip_hold := 0.0
var _holding := {}     # what is being held down to skip: touches, mouse, keys, pad buttons
var _skip_bar: ColorRect
var _box_sub: SubtitleBox
var _skip_lbl: Label
var _look := Vector2.ZERO
var _music: AudioStreamPlayer
var _menu: VBoxContainer
var _diffbox: VBoxContainer
var _diff_first: Button
var _settings: Node
var _skip_story := false
var _fade_tw: Tween
var _bars: Array = []
var _bars_k := 0.0

## [time, kind, who, line / value]. "look" turns Elijah's head (yaw in radians, + = left).
const BEATS := [
	[0.3, "look", "", "-0.55"],
	[0.6, "sub", "Jordan", "Yo, Elijah. Get up. This fifth period, not nap period, bruh."],
	[4.2, "sub", "Elijah", "Same thing if you do it right. Let me rest."],
	[6.8, "sub", "Jordan", "He been tired since we was three. I would know. I was there."],
	[10.4, "sub", "Elijah", "And you been annoying since we was three. Big facts."],
	[13.2, "look", "", "0.3"],
	[13.4, "sub", "Mina", "Can you two be quiet? I almost got this thing picking up radio."],
	[16.8, "sub", "Jordan", "Mina, that's a calculator."],
	[18.8, "sub", "Mina", "It WAS a calculator."],
	[21.6, "look", "", "0.95"],
	[22.0, "sub", "Anna", "...Guys. Look outside."],
	[24.6, "outside", "", ""],
	[25.0, "look", "", "1.25"],
	[25.4, "sub", "Jordan", "What, somebody fighting? ...Yo. YO. Why that man BITING him?!"],
	[29.5, "pa", "", ""],
	[30.0, "look", "", "0.0"],
	[30.2, "sub", "PA", "Attention students and staff. This is Principal Hayes. We are going into lockdown. This is not a drill."],
	[36.0, "sub", "PA", "Lock your doors. Stay away from the windows. Do NOT open the door for anyo-"],
	[40.0, "scream", "", ""],
	[40.3, "clear", "", ""],
	[42.0, "look", "", "-0.42"],
	[42.2, "bang", "", ""],
	[42.6, "sub", "Jordan", "Nah. Nah nah nah. We not doing this. We NOT doing this."],
	[44.6, "bang", "", ""],
	[45.6, "crack", "", ""],
	[46.0, "sub", "Mina", "We're on the first floor - the WINDOW! Go!"],
	[49.0, "look", "", "1.0"],
	[49.2, "sub", "Elijah", "Anna, come on! Grab my hand!"],
	[52.0, "sub", "Anna", "...I'm right behind you."],
	[54.2, "bang", "", ""],
	[54.6, "fade", "", ""],
	[56.3, "back", "", ""],
	[56.6, "caption", "", "Behind the school, everybody stopped running at once."],
	[59.4, "look", "", "0.43"],
	[59.6, "sub", "Jordan", "Okay. OKAY. What we doing? Somebody say something smart, I'm tweakin'."],
	[63.4, "look", "", "0.0"],
	[63.6, "sub", "Mina", "Phones are dead. No bars. Everybody in town is calling at once."],
	[67.4, "look", "", "0.25"],
	[67.6, "sub", "Elijah", "Bella home by herself. I'm not leaving my dog. Maple Street on the way out anyway."],
	[72.2, "look", "", "0.43"],
	[72.4, "sub", "Jordan", "Then we ALL go. Nobody splitting up. I seen enough movies to know how that ends."],
	[76.4, "look", "", "-0.43"],
	[76.6, "sub", "Anna", "...Your neighbor. Ray. The camp out in the woods. He has a radio."],
	[80.6, "sub", "Elijah", "Bet. Bella first, then Ray's. Stay on me."],
	[83.4, "look", "", "-0.67"],
	[84.0, "caption", "", "The school cop's car was empty, door wide open.\nHis spare pistol was still on the seat."],
	[88.6, "fade", "", ""],
	[89.4, "title", "", ""],
	[94.4, "end", "", ""],
]


func _ready() -> void:
	_classroom()
	_menu_set()
	_build_ui()
	_music = AudioStreamPlayer.new()
	_music.stream = MusicDirector.stream("res://assets/music/title_theme.wav")   # loops
	_music.bus = "Music"
	add_child(_music)
	_music.play()
	# testing hook for the web build: index.html?dbg=main jumps straight into the open world
	if OS.has_feature("web") and not Engine.has_meta("dbg_seen"):
		Engine.set_meta("dbg_seen", true)
		var q := str(JavaScriptBridge.eval("location.search", true))
		if q.contains("dbg=main"):
			Game.new_game()
			Game.settings["tutorial"] = 0.0
			Engine.set_meta("dbg", q)
			Game.loading(true, "town")
			get_tree().change_scene_to_file.call_deferred("res://scenes/Main.tscn")
			return
		if q.contains("dbg=pro"):
			Game.new_game()
			if q.contains("auto"):
				Engine.set_meta("dbg_auto", true)
			get_tree().change_scene_to_file.call_deferred("res://scenes/Prologue.tscn")
			return
	if Engine.has_meta("to_class"):
		Engine.remove_meta("to_class")
		_begin_class()
		if Engine.has_meta("dbg_auto"):
			await get_tree().create_timer(6.0).timeout
			_t = 56.0
	elif Engine.has_meta("autoplay"):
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


const CLASS_EYE := Vector3(0, 1.15, 1.2)
const MENU_AT := Vector3(200, 0, 0)     # the campfire set for the main menu, away from the classroom
var _door: Node3D
var _door_glass: MeshInstance3D
var _door_z: Node3D
var _outside_z: Array = []
var _yaw_goal := 0.0
var _yaw := 0.0
var _fire_light: OmniLight3D
var _menu_t := 0.0


const BACK := Vector3(-300, 0, 0)    # behind the school, where they land after the window


## The lot behind the school: brick wall, dumpster, chain-link fence, the empty cop car, the dead walking out past the fence.
func _outback() -> void:
	var r := Node3D.new(); r.position = BACK; add_child(r)
	_box(r, Vector3(60, 0.2, 60), Vector3(0, -0.1, 0), Color("4a4a4e"))                 # asphalt
	_box(r, Vector3(60, 0.2, 30), Vector3(0, -0.09, -26), Color("5a7a46"))              # field past the fence
	for i in 6:
		_box(r, Vector3(0.15, 0.02, 4.0), Vector3(-6 + i * 2.6, 0.01, -3.5), Color("e0e0d8"))   # parking lines
	_box(r, Vector3(40, 8, 0.5), Vector3(0, 4, 4.0), Color("8a4a3a"))                   # school wall
	for wx in [-8.0, -4.0, 4.0, 8.0]:
		_box(r, Vector3(1.8, 1.4, 0.05), Vector3(wx, 1.8, 3.72), Color("2a3a4a"))
	_box(r, Vector3(1.8, 1.4, 0.05), Vector3(0.0, 1.8, 3.72), Color("1a1a1a"))          # the window they came out of
	_box(r, Vector3(2.4, 1.5, 1.4), Vector3(-4.5, 0.75, -0.5), Color("2a5a3a"))          # dumpster
	_box(r, Vector3(2.5, 0.12, 1.5), Vector3(-4.5, 1.55, -0.5), Color("1a3a2a"))
	for i in 21:
		_box(r, Vector3(0.08, 2.2, 0.08), Vector3(-20 + i * 2.0, 1.1, -10.0), Color("8a8a90"))
	var link := _box(r, Vector3(40, 2.0, 0.03), Vector3(0, 1.1, -10.0), Color(0.6, 0.6, 0.65, 0.28))   # chain link
	(link.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_box(r, Vector3(40, 0.06, 0.06), Vector3(0, 2.2, -10.0), Color("8a8a90"))
	for i in 10:
		var tx := -22.0 + i * 5.0
		_box(r, Vector3(0.4, 3.0, 0.4), Vector3(tx, 1.5, -24.0 - (i % 3) * 3.0), Color("4a3a2a"))
		_box(r, Vector3(3.0, 3.0, 3.0), Vector3(tx, 4.2, -24.0 - (i % 3) * 3.0), Color("3a6a3a"))
	# the school cop's car, door hanging open, lights still going
	var car := Node3D.new(); car.position = Vector3(4.5, 0, -4.5); car.rotation.y = 0.3; r.add_child(car)
	_box(car, Vector3(2.0, 0.9, 4.4), Vector3(0, 0.65, 0), Color("e8e8ec"))
	_box(car, Vector3(1.8, 0.6, 2.2), Vector3(0, 1.4, 0.2), Color("1a1c24"))
	_box(car, Vector3(0.06, 0.8, 1.1), Vector3(-1.4, 0.8, -0.3), Color("e8e8ec")).rotation.y = -0.9
	_box(car, Vector3(0.6, 0.15, 0.3), Vector3(-0.35, 1.78, 0.2), Color("ff2a2a"), 3.0)
	_box(car, Vector3(0.6, 0.15, 0.3), Vector3(0.35, 1.78, 0.2), Color("2a5aff"), 3.0)
	CarParts.wheels(car, 1.4, 0.95)
	# the crew, out of breath
	_rig(r, "jordan", Vector3(-1.2, 0, -2.6), "talk")
	_rig(r, "mina", Vector3(0.0, 0, -3.1), "idle")
	_rig(r, "anna", Vector3(1.2, 0, -2.6), "idle")
	# out past the fence, the dead walk the field
	for zp in [Vector3(-9, 0, -15), Vector3(-3, 0, -19), Vector3(6, 0, -16), Vector3(12, 0, -21), Vector3(-14, 0, -22)]:
		var z := _rig(r, "z_walker", zp, "idle")
		z.rotation.y = randf() * TAU


func _rig(parent: Node3D, sprite: String, pos: Vector3, anim := "idle") -> SpriteRig:
	var r := SpriteRig.new()
	parent.add_child(r)
	r.build({"sprite": sprite})
	r.position = pos
	r._play(anim)
	return r


## Ms. Carter's room, free period. Elijah sits in the middle row; windows on the left, door front-right.
func _classroom() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("9cc4e8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c8c0b0")
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = env
	we.name = "ClassEnv"
	add_child(we)
	var room := Node3D.new()
	add_child(room)
	var wall := Color("d8d0b8")
	_box(room, Vector3(10, 0.1, 9), Vector3(0, -0.05, 0), Color("a89a80"))          # tile floor
	_box(room, Vector3(10, 0.1, 9), Vector3(0, 3.2, 0), Color("ecebe4"))            # ceiling
	_box(room, Vector3(10, 3.2, 0.1), Vector3(0, 1.6, -4.5), wall)                   # front wall
	_box(room, Vector3(10, 3.2, 0.1), Vector3(0, 1.6, 4.5), wall)                    # back wall
	_box(room, Vector3(0.1, 3.2, 9), Vector3(5, 1.6, 0), wall)                       # right wall
	# left wall: windows with the schoolyard outside
	_box(room, Vector3(0.1, 0.9, 9), Vector3(-5, 0.45, 0), wall)
	_box(room, Vector3(0.1, 0.8, 9), Vector3(-5, 2.8, 0), wall)
	for wz in [-3.0, 0.0, 3.0]:
		_box(room, Vector3(0.12, 1.5, 0.25), Vector3(-5, 1.65, wz + 1.5), wall)        # window frames
	_box(room, Vector3(0.14, 0.08, 9), Vector3(-5, 1.65, 0), Color("8a8a8a"))
	# whiteboard + writing
	_box(room, Vector3(4.4, 1.4, 0.06), Vector3(-0.6, 1.7, -4.44), Color("f4f4f0"))
	_box(room, Vector3(4.6, 0.08, 0.14), Vector3(-0.6, 0.98, -4.4), Color("8a8a8a"))
	var wb := Label3D.new()
	wb.text = "Ms. Carter - 5th period\nFREE PERIOD!! read quietly\nback in 20 min"
	wb.font_size = 36; wb.pixel_size = 0.005
	wb.modulate = Color("2a4ab0"); wb.outline_size = 0
	wb.position = Vector3(-0.6, 1.75, -4.4)
	room.add_child(wb)
	# clock + PA speaker
	_box(room, Vector3(0.5, 0.5, 0.05), Vector3(2.6, 2.6, -4.44), Color("f0f0f0"))
	_box(room, Vector3(0.6, 0.35, 0.12), Vector3(1.4, 2.85, -4.4), Color("6a6a6a"))
	# teacher's desk
	_box(room, Vector3(1.8, 0.8, 0.8), Vector3(-2.6, 0.4, -3.4), Color("6a5038"))
	# door (right wall, near the front) with a little window - something's coming
	_door = Node3D.new()
	_door.position = Vector3(4.94, 1.1, -2.4)
	room.add_child(_door)
	_box(_door, Vector3(0.08, 2.2, 1.1), Vector3.ZERO, Color("7a5a3a"))
	_door_glass = _box(_door, Vector3(0.1, 0.5, 0.3), Vector3(0, 0.45, 0.2), Color("a8c0d0"), 0.2)
	_door_z = _rig(room, "z_walker", Vector3(5.7, 0.35, -2.2))
	_door_z.visible = false
	# rows of desks
	for row in 4:
		for col in 4:
			var dx := -3.3 + col * 2.2
			var dz := -2.0 + row * 1.6
			_box(room, Vector3(1.0, 0.08, 0.65), Vector3(dx, 0.75, dz), Color("c8a878"))
			_box(room, Vector3(0.9, 0.7, 0.05), Vector3(dx, 0.37, dz + 0.3), Color("5a5a62"))
			_box(room, Vector3(0.5, 0.45, 0.5), Vector3(dx, 0.22, dz + 0.65), Color("3a4a6a"))
	# the crew
	_rig(room, "jordan", Vector3(1.4, -0.35, -0.4))               # front-right, turned around in his seat
	_rig(room, "mina", Vector3(-1.0, -0.4, -1.0))                  # front-left, taking a calculator apart
	_rig(room, "anna", Vector3(-2.2, -0.4, -0.6))                  # by the window, drawing
	_box(room, Vector3(0.25, 0.04, 0.15), Vector3(-1.0, 0.8, -1.25), Color("2a2a2a"))   # Mina's calculator
	# outside the windows: schoolyard, trees, people running, the first zombies
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, -0.6, 0)
	sun.light_energy = 0.9
	add_child(sun)
	_box(room, Vector3(30, 0.1, 40), Vector3(-20, -0.1, 0), Color("6a9a4a"))
	_box(room, Vector3(0.2, 1.2, 40), Vector3(-14, 0.6, 0), Color("8a8a8a"))            # fence
	for i in 8:
		var tz := -16.0 + i * 4.5
		_box(room, Vector3(0.4, 2.0, 0.4), Vector3(-20.0 - (i % 2) * 3.0, 1.0, tz), Color("6a4a30"))
		var crown := _box(room, Vector3(2.4, 2.4, 2.4), Vector3(-20.0 - (i % 2) * 3.0, 2.8, tz), Color("4a7a3a"))
		crown.rotation.y = i
	var victim := _rig(room, "student", Vector3(-10.5, 0, -5.5), "walk")
	victim.set_meta("runs", true)
	victim.visible = false
	_outside_z.append(victim)
	for zp in [Vector3(-11.0, 0, -4.4), Vector3(-15.5, 0, 2.0), Vector3(-17.0, 0, -6.0)]:
		var z := _rig(room, "z_walker", zp, "walk")
		z.visible = false
		_outside_z.append(z)
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.position = CLASS_EYE
	add_child(cam)
	cam.current = true


## Main menu backdrop: night in the woods, the crew around a campfire, zombies at the tree line.
func _menu_set() -> void:
	var set := Node3D.new()
	set.position = MENU_AT
	add_child(set)
	_box(set, Vector3(60, 0.1, 60), Vector3(0, -0.05, 0), Color("1e2a1c"))
	# moon
	var moon := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 2.4; sm.height = 4.8; sm.radial_segments = 16; sm.rings = 8
	moon.mesh = sm
	var mm := StandardMaterial3D.new(); mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.albedo_color = Color("f0ead0"); mm.disable_fog = true
	moon.material_override = mm
	moon.position = Vector3(-10, 15, -40)
	set.add_child(moon)
	# night sky and ground fog for the menu camera only (the classroom keeps its daylight)
	_menu_env = Environment.new()
	# a real night sky: deep blue to black, stars, a soft glow around the moon
	var sky := Sky.new()
	var ssm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """shader_type sky;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void sky() {
	vec3 d = EYEDIR;
	float up = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(vec3(0.07, 0.09, 0.16), vec3(0.008, 0.012, 0.03), pow(up, 0.55));
	vec2 g = vec2(atan(d.x, d.z) * 180.0, d.y * 220.0);
	vec2 c = floor(g);
	float s = h(c);
	float star = step(0.985, s) * smoothstep(0.5, 0.0, length(fract(g) - 0.5)) * smoothstep(0.02, 0.25, d.y);
	col += vec3(0.85, 0.9, 1.0) * star * (0.5 + 0.5 * sin(TIME * (1.0 + s * 3.0) + s * 40.0));
	vec3 md = normalize(vec3(-0.24, 0.35, -0.9));
	col += vec3(0.5, 0.55, 0.7) * pow(max(dot(d, md), 0.0), 60.0) * 0.6;
	COLOR = col;
}"""
	ssm.shader = sh
	sky.sky_material = ssm
	_menu_env.background_mode = Environment.BG_SKY
	_menu_env.sky = sky
	_menu_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_menu_env.ambient_light_color = Color("3a4c78")
	_menu_env.ambient_light_energy = 0.45
	_menu_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_menu_env.fog_enabled = true
	_menu_env.fog_light_color = Color("1c2638")
	_menu_env.fog_density = 0.035
	_menu_env.fog_sky_affect = 0.0
	_menu_env.glow_enabled = true
	_menu_env.glow_intensity = 0.9
	_menu_env.glow_bloom = 0.15
	var moonlight := DirectionalLight3D.new()
	moonlight.light_color = Color("8ea4d8"); moonlight.light_energy = 0.35
	moonlight.rotation = Vector3(-0.7, -0.5, 0)
	moonlight.name = "MenuMoon"
	set.add_child(moonlight)
	_moonlight = moonlight
	# pines in a ring, darker further out
	for i in 34:
		var a := i * 0.53 + (i % 3) * 0.2
		var r := 9.0 + (i % 4) * 3.5
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if p.z > 3.0 and absf(p.x) < 6.0:
			continue   # keep the view open toward the camera
		var h := 3.5 + (i % 5) * 0.7
		_box(set, Vector3(0.35, h * 0.4, 0.35), p + Vector3(0, h * 0.2, 0), Color("2a1e16"))
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.0; cm.bottom_radius = 1.3 + (i % 3) * 0.3; cm.height = h; cm.radial_segments = 7
		cone.mesh = cm
		var mat := StandardMaterial3D.new(); mat.albedo_color = Color("16281a").lerp(Color("0c160e"), (r - 9.0) / 11.0)
		cone.material_override = mat
		cone.position = p + Vector3(0, h * 0.4 + h * 0.5, 0)
		set.add_child(cone)
	# campfire: logs, flames, embers, warm light
	for k in 3:
		var lg := _box(set, Vector3(1.1, 0.18, 0.18), Vector3(0, 0.12, 0), Color("4a3020"))
		lg.rotation.y = k * 1.05
	for k in 4:
		var fl := _box(set, Vector3(0.28, 0.5 + k * 0.12, 0.28), Vector3(cos(k * 1.6) * 0.12, 0.35 + k * 0.05, sin(k * 1.6) * 0.12), [Color("ff8a2a"), Color("ffc04a"), Color("ff5a1a"), Color("ffe08a")][k], 3.0)
		fl.rotation.y = k * 0.7
		fl.name = "Flame%d" % k
	_fire_light = OmniLight3D.new()
	_fire_light.light_color = Color("ff9a4a"); _fire_light.light_energy = 2.6; _fire_light.omni_range = 9.0
	_fire_light.shadow_enabled = true
	_fire_light.position = Vector3(0, 0.9, 0)
	set.add_child(_fire_light)
	# log benches + the crew
	_box(set, Vector3(1.8, 0.35, 0.4), Vector3(-1.9, 0.18, 0.4), Color("3a2818")).rotation.y = 1.2
	_box(set, Vector3(1.8, 0.35, 0.4), Vector3(1.9, 0.18, 0.2), Color("3a2818")).rotation.y = -1.2
	_rig(set, "jordan", Vector3(-1.9, 0, 0.6))
	_rig(set, "mina", Vector3(1.8, 0, 0.5))
	_rig(set, "anna", Vector3(1.1, 0, -1.6))
	var bella := _rig(set, "bella", Vector3(-0.6, 0, 1.4), "lie")
	bella.rotation.y = -PI / 2
	# zombies shuffling at the edge of the light
	for zp in [Vector3(-7.5, 0, -6.5), Vector3(6.5, 0, -8.0), Vector3(-1.5, 0, -11.0), Vector3(-4.0, 0, -9.0), Vector3(3.5, 0, -12.5), Vector3(9.0, 0, -5.0)]:
		var z := _rig(set, "z_walker", zp, "walk")
		z.spr.modulate = Color(0.55, 0.55, 0.6)
	# Elijah on watch, back to the fire, facing the tree line
	_rig(set, "elijah_p", Vector3(0.6, 0, -2.4), "idle")
	cam_menu_pos = MENU_AT + Vector3(0, 1.6, 6.2)


var cam_menu_pos := Vector3.ZERO
var _menu_env: Environment
var _class_env: Environment
var _moonlight: DirectionalLight3D
var _logo: Control
var _logo_t := 0.0


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	add_child(_ui)
	_box_sub = SubtitleBox.new(900.0, int(24 * Game.setting("sub_size", 1.0)))
	_bars = Cine.bars(_ui)
	_ui.add_child(_box_sub)
	# big centered text for captions and the title card
	_sub = Label.new()
	_sub.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub.add_theme_font_size_override("font_size", 30)
	_sub.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_sub.add_theme_constant_override("outline_size", 8)
	Cine.style_caption(_sub, 32)
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	_ui.add_child(_sub)   # captions sit on top of the black
	# title screen over the living room, then heads-up + difficulty
	_warn = ColorRect.new()
	(_warn as ColorRect).color = Color(0, 0, 0, 0)   # the live campfire scene shows through
	_warn.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_warn)
	# the cover art fills the screen, darkened toward the bottom where the buttons are
	var shade := TextureRect.new()
	var gt := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.42, 0.75])
	gr.colors = PackedColorArray([Color(0, 0.01, 0, 0.86), Color(0, 0.01, 0, 0.55), Color(0, 0, 0, 0.0)])
	gt.gradient = gr; gt.fill_from = Vector2(0, 0); gt.fill_to = Vector2(1, 0)
	shade.texture = gt
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_warn.add_child(shade)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_warn.add_child(cc)
	# the menu lives down the left side, the crew at the fire fills the right
	var left := MarginContainer.new()
	left.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	left.offset_right = 620
	for side in ["left", "top", "bottom"]:
		left.add_theme_constant_override("margin_" + side, 70 if side == "left" else 40)
	_warn.add_child(left)
	_menu = VBoxContainer.new()
	_menu.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu.add_theme_constant_override("separation", 6)
	left.add_child(_menu)
	var title := TextureRect.new()
	title.texture = load("res://assets/ui/logo.png")
	title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	title.custom_minimum_size = Vector2(470, 240)
	_menu.add_child(title)
	_logo_t = 0.0
	_logo = title
	var tag := Label.new()
	tag.text = "HOLLOWBROOK HIGH LETS OUT EARLY."
	tag.add_theme_font_size_override("font_size", 20)
	tag.add_theme_color_override("font_color", Color("c84a3a"))
	tag.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	tag.add_theme_constant_override("outline_size", 6)
	_menu.add_child(tag)
	var gap := Control.new(); gap.custom_minimum_size.y = 30
	_menu.add_child(gap)
	var b_cont: Button = null
	if SaveGame.exists():
		b_cont = _menu_button("CONTINUE", SaveGame.summary(), _continue)
	var b_new := _menu_button("NEW GAME", "The whole story, from the last day of school", func(): _skip_story = false; _show_diff())
	_menu_button("SKIP TO TOWN", "Straight to Main Street - no intro", func(): _skip_story = true; _show_diff())
	_menu_button("SETTINGS", "Controls, sound, FPS limit, accessibility", func(): _settings.open())
	_menu_button("TERMS & PRIVACY", "The rules, what's saved on your device, content warnings", func(): _show_terms(false))
	var gap2 := Control.new(); gap2.custom_minimum_size.y = 26
	_menu.add_child(gap2)
	_menu_hint = Label.new()
	_menu_hint.add_theme_font_size_override("font_size", 18)
	_menu_hint.add_theme_color_override("font_color", Color("a8b898"))
	_menu.add_child(_menu_hint)
	_settings = load("res://scripts/PauseMenu.gd").new()
	_settings.in_game = false
	_settings.visibility_changed.connect(func(): if not _settings.visible and _menu.visible: b_new.grab_focus())
	add_child(_settings)
	(b_cont if b_cont else b_new).call_deferred("grab_focus")
	(func(): if _menu.visible: Fade.stagger(_menu, 0.07, 0.35)).call_deferred()
	_diffbox = _vbox(cc)
	_diffbox.visible = false
	var note := Label.new()
	note.text = "Heads up: this game has zombies and gun violence. It's an action survival game - mostly not horror, but a couple of things might make you jump.\n\nIt has bright muzzle flashes and screen shake. You can turn both down, plus subtitles, aim assist and more, any time in Settings (Esc / Options / II)."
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
	_button(_diffbox, "Back", func(): Fade.swap(_diffbox, _menu); Fade.stagger(_menu); (_warn as ColorRect).color = Color(0, 0, 0, 0); b_new.grab_focus())
	_terms_box = _vbox(cc)
	_terms_box.visible = false
	_terms_box.custom_minimum_size.x = 760
	var th := Label.new(); th.text = "TERMS & PRIVACY"
	th.add_theme_font_size_override("font_size", 34); th.add_theme_color_override("font_color", Color("9ee860"))
	_terms_box.add_child(th)
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(760, 380)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_terms_box.add_child(sc)
	var tl := Label.new(); tl.text = TERMS
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; tl.custom_minimum_size.x = 730
	tl.add_theme_font_size_override("font_size", 17); tl.add_theme_color_override("font_color", Color("d8dcc8"))
	sc.add_child(tl)
	_terms_ok = _button(_terms_box, "I AGREE", func():
		Game.settings["terms_ok"] = 1.0
		Game.save_settings()
		Fade.swap(_terms_box, _menu); Fade.stagger(_menu)
		(_warn as ColorRect).color = Color(0, 0, 0, 0)
		b_new.grab_focus())
	if Game.setting("terms_ok", 0.0) < 0.5 and not Engine.has_meta("autoplay"):
		_show_terms.call_deferred(true)


var _menu_hint: Label


## Big left-aligned title-screen choice: a green bar and a nudge right when it's picked.
func _menu_button(text: String, hint: String, cb: Callable) -> Button:
	var bt := Button.new()
	bt.text = text
	bt.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bt.add_theme_font_size_override("font_size", 46)
	bt.custom_minimum_size = Vector2(440, 66)
	bt.add_theme_color_override("font_color", Color("e8e4d0"))
	bt.add_theme_color_override("font_focus_color", Color("9ee860"))
	bt.add_theme_color_override("font_hover_color", Color("9ee860"))
	bt.add_theme_color_override("font_pressed_color", Color("ffffff"))
	bt.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	bt.add_theme_constant_override("outline_size", 8)
	var plain := StyleBoxFlat.new()
	plain.bg_color = Color(0, 0, 0, 0)
	plain.content_margin_left = 18
	var on := StyleBoxFlat.new()
	on.bg_color = Color(0.36, 0.62, 0.2, 0.16)
	on.border_color = Color("9ee860")
	on.border_width_left = 8
	on.content_margin_left = 34
	for st in ["normal", "disabled"]:
		bt.add_theme_stylebox_override(st, plain)
	for st in ["hover", "focus", "pressed", "hover_pressed"]:
		bt.add_theme_stylebox_override(st, on)
	bt.pressed.connect(func():
		Sfx.ui("blip", -6.0)
		cb.call())
	bt.focus_entered.connect(func(): if _menu_hint: _menu_hint.text = hint)
	bt.mouse_entered.connect(func(): bt.grab_focus())
	_menu.add_child(bt)
	return bt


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


var _terms_box: VBoxContainer
var _terms_ok: Button
const TERMS := """By playing DEAD PERIOD you agree to these terms. They're short, promise.

THE GAME IS FICTION
Hollowbrook, its people, its shops and its brands are all made up. Any resemblance to real people, places or companies is a coincidence.

CONTENT WARNING
Zombies, guns, blood, scary moments and some mild language. Recommended for ages 13 and up. Parents: the full story is about a kid getting his dog and finding his mom.

FLASHING LIGHTS
Muzzle flashes, lightning and screen shake can bother people with photosensitive epilepsy. You can turn flashes and shake down in Settings. If you feel dizzy or unwell, stop playing and take a break.

YOUR PRIVACY
No account. No ads. No tracking. No purchases. Your settings, achievements and saved game are stored only on this device, in your browser. Nothing is sent to us. Clearing your browser data deletes your save.

FAIR USE
Play it, stream it, make videos about it - go for it. Don't re-upload, sell or claim the game or its art, music or story as your own.

NO WARRANTY
The game is provided as-is. We work hard to squash bugs, but we can't promise it will run perfectly on every device. We're not responsible for lost saves or anything that happens because of a crash.

CHANGES
These terms can change when the game updates. If they change in a big way, you'll be asked to agree again.

Thanks for playing. Go get Bella."""


func _show_terms(first: bool) -> void:
	_terms_ok.text = "I AGREE" if first or Game.setting("terms_ok", 0.0) < 0.5 else "BACK"
	Fade.swap(_menu, _terms_box)
	Fade.stagger(_terms_box)
	(_warn as ColorRect).color = Color(0.01, 0.01, 0.02, 0.8)
	_terms_ok.grab_focus.call_deferred()


func _show_diff() -> void:
	Fade.swap(_menu, _diffbox)
	Fade.stagger(_diffbox)
	(_warn as ColorRect).color = Color(0.01, 0.01, 0.02, 0.72)   # dim the scene so the heads-up reads
	_diff_first.grab_focus()


## CONTINUE: straight back into town where the last checkpoint left off.
func _continue() -> void:
	if not SaveGame.load_into_game():
		return
	set_process(false)
	Game.cutscene = false
	Game.loading(true, "town")
	get_tree().change_scene_to_file.call_deferred("res://scenes/Main.tscn")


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
	if not Engine.has_meta("autoplay"):
		Game.loading(true, "school")
		get_tree().change_scene_to_file("res://scenes/Prologue.tscn")   # the school day starts at home
		return
	_begin_class()


## The classroom scene: straight after the prologue (or right away in tests).
func _begin_class() -> void:
	_warn.visible = false
	_t = 0.0
	var st: AudioStreamOggVorbis = load("res://assets/music/prologue_uneasy.ogg")
	st.loop = true
	_music.stream = st
	_music.volume_db = -12.0
	_music.play()
	cam.position = CLASS_EYE
	cam.rotation = Vector3.ZERO


func _say(who: String, text: String) -> void:
	_box_sub.say(who, text)


func _process(delta: float) -> void:
	_skip_lbl.visible = _t >= 0.0
	Game.cutscene = _t >= 0.0
	_bars_k = move_toward(_bars_k, 1.0 if _t >= 0.0 else 0.0, delta * 2.0)
	Cine.set_bars(_bars, _bars_k)
	if _t < 0.0:
		if _logo:   # the logo breathes a little
			_logo_t += delta
			_logo.pivot_offset = _logo.size * 0.5
			_logo.scale = Vector2.ONE * (1.0 + 0.018 * sin(_logo_t * 1.7))
		# main menu: slow drift around the campfire, flickering firelight
		_menu_t += delta
		var we: WorldEnvironment = get_node_or_null("ClassEnv")
		if we and we.environment != _menu_env:
			if _class_env == null:
				_class_env = we.environment
			we.environment = _menu_env
			_moonlight.visible = true
		cam.position = cam_menu_pos + Vector3(sin(_menu_t * 0.12) * 1.2, sin(_menu_t * 0.3) * 0.08, 0)
		cam.look_at(MENU_AT + Vector3(-2.3, 1.0, -1.0))   # the fire sits right of centre; the menu has the left
		_fire_light.light_energy = 2.4 + sin(_menu_t * 11.0) * 0.25 + sin(_menu_t * 23.0) * 0.15
		return
	_t += delta
	if _class_env:
		(get_node("ClassEnv") as WorldEnvironment).environment = _class_env
		_class_env = null
		_moonlight.visible = false
	# Elijah turns to whoever's talking; you can look around a little too
	var m := Input.get_vector("cam_left", "cam_right", "cam_up", "cam_down")
	_look = _look.lerp(m * Vector2(0.5, 0.25), 1.0 - exp(-4.0 * delta))
	_yaw = lerp_angle(_yaw, _yaw_goal, 1.0 - exp(-3.0 * delta))
	cam.rotation = Vector3(-_look.y - 0.06, _yaw - _look.x, 0)
	for z in _outside_z:
		if z.visible:
			var dir := Vector3(0, 0, 1) if z.has_meta("runs") else Vector3(0.05, 0, 0.6)   # along the fence, not at the building
			z.position += dir * delta * (2.6 if z.has_meta("runs") else 0.7)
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
			"sub":
				_sub.text = ""
				_say(b[2], b[3])
			"look": _yaw_goal = float(b[3])
			"outside":
				for z in _outside_z:
					z.visible = true
			"pa": Sfx.ui("alert", -6.0)
			"scream":
				Sfx.ui("snarl", 0.0)
				Sfx.ui("hurt", -4.0)
			"clear": _say("", "")
			"bang":
				Sfx.play("door_kick", _door.global_position, 4.0)
				_door_z.visible = true
				var tw := _door.create_tween()
				tw.tween_property(_door, "rotation:y", 0.06, 0.05)
				tw.tween_property(_door, "rotation:y", 0.0, 0.15)
			"crack":
				Sfx.ui("break_crystal", -2.0)
				(_door_glass.material_override as StandardMaterial3D).albedo_color = Color("5a3a3a")
			"fade":
				_say("", "")
				if _fade_tw: _fade_tw.kill()
				_fade_tw = create_tween()
				_fade_tw.tween_property(_fade, "color:a", 1.0, 1.5)
			"back":
				_outback()
				cam.position = BACK + Vector3(0, 1.6, 0)
				_yaw = 0.0; _yaw_goal = 0.0
				if _fade_tw: _fade_tw.kill()
				_fade_tw = create_tween()
				_fade_tw.tween_property(_fade, "color:a", 0.0, 1.2)
			"caption":
				_say("", "")
				_sub.text = b[3]
				_sub.add_theme_color_override("font_color", Color("e8e0d0"))
				var tw := _sub.create_tween()
				_sub.modulate.a = 0.0
				tw.tween_property(_sub, "modulate:a", 1.0, 0.8)
			"title":
				_say("", "")
				_sub.text = "DEAD PERIOD\n\nHollowbrook  -  Day 1"
				_sub.add_theme_font_size_override("font_size", 56)
				_sub.add_theme_color_override("font_color", Color("e84a3a"))
			"end": _end()


var _woke := false

func _input(e: InputEvent) -> void:
	# browsers keep sound muted until the first tap / click / key: start the title music over right then
	if not _woke and (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey or e is InputEventJoypadButton) and e.is_pressed():
		_woke = true
		if _music and _t < 0.0:     # still on the title menu
			_music.play()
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
	Game.cutscene = false
	Game.loading(true, "town")
	get_tree().change_scene_to_file("res://scenes/Main.tscn")
