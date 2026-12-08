extends Node
## Weather on top of the day/night look: clear, cloudy, rain, thunderstorm, fog.
## Rain covers your footsteps and blurs what zombies see; fog does that even more.
## Storms flash lightning and roll thunder. On Hard, rain soaks you and chills you.

var env: Environment
var sun: DirectionalLight3D
var sky: ShaderMaterial
var state := "clear"
var rain := 0.0          # current rain amount 0..1 (eases toward the target)
var fog := 0.0
var _want_rain := 0.0
var _want_fog := 0.0
var _left := 170.0       # first change after a few minutes of clear weather
var _bolt_t := 12.0
var _flash := 0.0
var _drops: CPUParticles3D
var _snd: AudioStreamPlayer
var _was_storm := false

const STATES := {"clear": [0.0, 0.0], "cloudy": [0.0, 0.1], "rain": [0.7, 0.15], "storm": [1.0, 0.25], "fog": [0.0, 1.0]}
const WEIGHTS := [["clear", 3], ["cloudy", 2], ["rain", 2], ["storm", 1], ["fog", 1]]
const SAY := {"rain": "It's starting to rain.", "storm": "Thunderstorm rolling in. Find cover.", "fog": "Fog's coming in. Can't see a thing.", "clear": "The weather's clearing up."}


func _ready() -> void:
	_drops = CPUParticles3D.new()
	_drops.amount = 1400
	_drops.lifetime = 0.9
	_drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_drops.emission_box_extents = Vector3(16, 0.5, 16)
	_drops.direction = Vector3(0.08, -1, 0)
	_drops.spread = 3.0
	_drops.initial_velocity_min = 22.0
	_drops.initial_velocity_max = 26.0
	_drops.gravity = Vector3(0, -10, 0)
	_drops.local_coords = false
	var bm := BoxMesh.new(); bm.size = Vector3(0.012, 0.5, 0.012)
	_drops.mesh = bm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.75, 0.82, 0.9, 0.45)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.material = m
	_drops.emitting = false
	add_child(_drops)
	_snd = AudioStreamPlayer.new()
	_snd.stream = Sfx.looped("rain")
	_snd.volume_db = -60.0
	# its own bus with a low-pass filter: indoors it's muffled, like it's drumming on the roof
	if AudioServer.get_bus_index("Rain") < 0:
		AudioServer.add_bus()
		var bi := AudioServer.bus_count - 1
		AudioServer.set_bus_name(bi, "Rain")
		AudioServer.set_bus_send(bi, "Master")
		var lpf := AudioEffectLowPassFilter.new(); lpf.cutoff_hz = 900.0
		AudioServer.add_bus_effect(bi, lpf)
		AudioServer.set_bus_effect_enabled(bi, 0, false)
	_snd.bus = "Rain"
	add_child(_snd)


func set_weather(s: String, announce := true) -> void:
	state = s
	_want_rain = STATES[s][0]
	_want_fog = STATES[s][1]
	if announce and SAY.has(s):
		Game.toast.emit(SAY[s])
		var b = get_tree().current_scene.get("banter")
		if b and s in ["rain", "storm", "fog"]:
			b.react(s)
	if s == "storm":
		_was_storm = true
		_bolt_t = randf_range(3.0, 8.0)


func _process(delta: float) -> void:
	if Game.calm:
		return
	_left -= delta
	if _left <= 0.0:
		_left = randf_range(110.0, 220.0)
		var total := 0
		for w in WEIGHTS:
			total += w[1]
		var r := randi() % total
		for w in WEIGHTS:
			r -= w[1]
			if r < 0:
				if w[0] != state:
					if _was_storm and state == "storm":
						Game.stat("storms", 1)
						_was_storm = false
					set_weather(w[0])
				break
	rain = move_toward(rain, _want_rain, delta * 0.08)
	fog = move_toward(fog, _want_fog, delta * 0.06)
	Game.raining = rain
	Game.fog = fog
	# rain follows the camera
	var cam := get_viewport().get_camera_3d()
	if cam:
		_drops.global_position = cam.global_position + Vector3(0, 9, 0) - cam.global_basis.z * 4.0
	_drops.emitting = rain > 0.05
	_drops.speed_scale = 1.0
	var vol := -60.0 if rain < 0.02 else linear_to_db(rain) - (10.0 if Game.indoors else 7.0)
	_snd.volume_db = vol
	var rb := AudioServer.get_bus_index("Rain")
	if rb >= 0 and AudioServer.is_bus_effect_enabled(rb, 0) != Game.indoors:
		AudioServer.set_bus_effect_enabled(rb, 0, Game.indoors)
	if rain > 0.02 and not _snd.playing:
		_snd.play()
	elif rain <= 0.02 and _snd.playing:
		_snd.stop()
	# darker sky + thicker fog (applied on top of the day/night blend, which runs first)
	if env:
		env.fog_density = 0.0035 + 0.012 * rain + 0.035 * fog
		env.ambient_light_energy *= 1.0 - 0.3 * rain
		env.fog_light_color = env.fog_light_color.lerp(Color("8a929a"), maxf(rain * 0.5, fog * 0.7))
	if sun:
		sun.light_energy *= 1.0 - 0.55 * rain - 0.35 * fog
	if env:
		env.adjustment_saturation *= 1.0 - 0.22 * rain - 0.2 * fog    # rain washes the colour out
	if sky:
		sky.set_shader_parameter("cover", clampf(0.28 + 0.15 * float(state == "cloudy") + rain * 0.7 + fog * 0.5, 0.0, 1.0))
		sky.set_shader_parameter("flash", _flash if (_flash > 0.6 or (_flash > 0.25 and _flash < 0.4)) else 0.0)
	# lightning
	if state == "storm" and rain > 0.6:
		_bolt_t -= delta
		if _bolt_t <= 0.0:
			_bolt_t = randf_range(7.0, 18.0)
			_flash = 1.0
			var delay := randf_range(0.4, 2.2)
			get_tree().create_timer(delay).timeout.connect(func(): Sfx.ui("thunder", -2.0 - delay * 3.0))
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 4.0, 0.0)
		var on := _flash > 0.6 or (_flash > 0.25 and _flash < 0.4)
		if env and on:
			env.ambient_light_energy += 2.5
		if sun and on:
			sun.light_energy += 2.0
