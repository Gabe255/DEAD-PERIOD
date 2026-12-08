extends Node
## Day / night clock. A full day is CYCLE seconds; nights are dusky blue, never pitch black.
## Every HORDE_EVERY nights (starting night 2) a horde comes for you: see Horde.gd.

signal dusk(day: int)
signal night(day: int)
signal dawn(day: int)

const CYCLE := 1200.0         # 20 minutes
const DUSK := 0.68
const NIGHT := 0.76
const DAWN := 0.96
var day := 1
var f := 0.08                 # how far through the day (0 = sunrise)
var env: Environment
var sky: ShaderMaterial
var night_k := 0.0           # 0 by day .. 1 at night (neon, stars, street lamps read this)
var dusk_k := 0.0            # sunset / sunrise glow
var sun: DirectionalLight3D
var _phase := "day"

## Each time of day has its own grade: sky colours, light, and a colour grade (saturation / contrast /
## brightness + ambient tint): warm and punchy by day, golden at dusk, cold blue and moody at night.
const LOOK := {
	"day": {"top": Color("3f74b8"), "hor": Color("cfe2ee"), "fog": Color("b8c8d4"), "sun": Color("fff0d8"), "e": 1.55, "amb": 0.62,
		"amb_c": Color("d8d4c8"), "sat": 1.16, "con": 1.1, "bri": 1.0},
	"dusk": {"top": Color("3e3f78"), "hor": Color("f59a62"), "fog": Color("c89a88"), "sun": Color("ffa860"), "e": 1.05, "amb": 0.5,
		"amb_c": Color("d8b8a8"), "sat": 1.25, "con": 1.12, "bri": 1.0},
	"night": {"top": Color("0c1430"), "hor": Color("2c3c62"), "fog": Color("26304a"), "sun": Color("a8b8ff"), "e": 0.45, "amb": 0.55,
		"amb_c": Color("8898c8"), "sat": 0.88, "con": 1.14, "bri": 0.97},
}


func is_night() -> bool:
	return f >= NIGHT and f < DAWN


func label() -> String:
	var hrs := fmod(6.0 + f * 24.0, 24.0)
	var part := "night" if is_night() else ("evening" if f >= DUSK else ("morning" if f < 0.25 else "day"))
	return "Day %d  -  %d:%02d  (%s)" % [day, int(hrs), int(fmod(hrs, 1.0) * 60.0), part]


func _process(delta: float) -> void:
	f += delta / CYCLE
	if f >= 1.0:
		f -= 1.0
	var ph := "night" if is_night() else ("dusk" if f >= DUSK and f < NIGHT else "day")
	if f >= DAWN or f < 0.02:
		ph = "dawn"
	if ph != _phase:
		var was := _phase
		_phase = ph
		match ph:
			"dusk": dusk.emit(day)
			"night": night.emit(day)
			"dawn":
				if was == "night":
					day += 1
					dawn.emit(day)
	# blend the look
	var a: Dictionary
	var b: Dictionary
	var k := 0.0
	if f < DUSK - 0.04:
		a = LOOK["day"]; b = a
	elif f < DUSK + 0.04:
		a = LOOK["day"]; b = LOOK["dusk"]; k = (f - (DUSK - 0.04)) / 0.08
	elif f < NIGHT:
		a = LOOK["dusk"]; b = LOOK["night"]; k = (f - (DUSK + 0.04)) / (NIGHT - DUSK - 0.04)
	elif f < DAWN:
		a = LOOK["night"]; b = a
	else:
		a = LOOK["night"]; b = LOOK["day"]; k = (f - DAWN) / (1.0 - DAWN)
	k = clampf(k, 0.0, 1.0)
	night_k = 1.0 if f >= NIGHT and f < DAWN else (clampf((f - (DUSK + 0.04)) / (NIGHT - DUSK - 0.04), 0.0, 1.0) if f >= DUSK else 0.0)
	if f >= DAWN:
		night_k = 1.0 - (f - DAWN) / (1.0 - DAWN)
	dusk_k = clampf(1.0 - absf(f - (DUSK + 0.03)) / 0.07, 0.0, 1.0) + clampf(1.0 - absf(f - 0.995) / 0.04, 0.0, 1.0) + clampf(1.0 - f / 0.05, 0.0, 1.0) * 0.8
	dusk_k = clampf(dusk_k, 0.0, 1.0)
	if env:
		env.fog_light_color = a["fog"].lerp(b["fog"], k)
		env.ambient_light_energy = lerpf(a["amb"], b["amb"], k)
		env.ambient_light_color = a["amb_c"].lerp(b["amb_c"], k)
		env.adjustment_saturation = lerpf(a["sat"], b["sat"], k)
		env.adjustment_contrast = lerpf(a["con"], b["con"], k)
		env.adjustment_brightness = lerpf(a["bri"], b["bri"], k)
		env.fog_height_density = 0.02 * maxf(night_k, dusk_k * 0.6)    # low mist in the hollows at dusk and night
	if sun:
		sun.light_color = a["sun"].lerp(b["sun"], k)
		sun.light_energy = lerpf(a["e"], b["e"], k)
		# the sun (and at night, the moon) arcs across the sky
		var arc := f / DUSK if f < NIGHT else (f - NIGHT) / (1.0 - NIGHT)
		sun.rotation = Vector3(-lerpf(0.25, 1.2, sin(clampf(arc, 0.0, 1.0) * PI)), 2.4 + arc * 0.8, 0)
	if sky:
		sky.set_shader_parameter("top_col", a["top"].lerp(b["top"], k))
		sky.set_shader_parameter("hor_col", a["hor"].lerp(b["hor"], k))
		sky.set_shader_parameter("sun_col", a["sun"].lerp(b["sun"], k))
		sky.set_shader_parameter("night", night_k)
		sky.set_shader_parameter("dusk", dusk_k)
		if sun:
			sky.set_shader_parameter("sun_dir", sun.global_basis.z)
