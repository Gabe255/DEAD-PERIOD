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
var sky: ProceduralSkyMaterial
var sun: DirectionalLight3D
var _phase := "day"

const LOOK := {
	"day": {"top": Color("4a78b0"), "hor": Color("cfe0ea"), "fog": Color("b8c8d4"), "sun": Color("fff0d8"), "e": 1.55, "amb": 0.62},
	"dusk": {"top": Color("4a4a7a"), "hor": Color("f0a070"), "fog": Color("c89a88"), "sun": Color("ffb070"), "e": 1.0, "amb": 0.5},
	"night": {"top": Color("16203a"), "hor": Color("3a4a6e"), "fog": Color("2c3650"), "sun": Color("a8b8ff"), "e": 0.45, "amb": 0.55},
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
	if sky:
		sky.sky_top_color = a["top"].lerp(b["top"], k)
		sky.sky_horizon_color = a["hor"].lerp(b["hor"], k)
	if env:
		env.fog_light_color = a["fog"].lerp(b["fog"], k)
		env.ambient_light_energy = lerpf(a["amb"], b["amb"], k)
	if sun:
		sun.light_color = a["sun"].lerp(b["sun"], k)
		sun.light_energy = lerpf(a["e"], b["e"], k)
		# the sun (and at night, the moon) arcs across the sky
		var arc := f / DUSK if f < NIGHT else (f - NIGHT) / (1.0 - NIGHT)
		sun.rotation = Vector3(-lerpf(0.25, 1.2, sin(clampf(arc, 0.0, 1.0) * PI)), 2.4 + arc * 0.8, 0)
