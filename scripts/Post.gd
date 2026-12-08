class_name Post
extends CanvasLayer
## Over-the-screen touches: light shafts from a low sun, a soft vignette that turns red when you're hurt
## or nearly dead and darkens while something hunts you.

var w: Node
var _shafts: ColorRect
var _flare: ColorRect
var _blur: ColorRect
var _exposure := 0.9
var _aimb := 0.0
var _sun_clear := 1.0      # 0 when a wall / roof / tree is between you and the sun
var _ray_t := 0.0
var _sun_clear_want := 1.0
var _vig: ColorRect
var _hurt := 0.0
var _chase := 0.0
var _shaft := 0.0


func _ready() -> void:
	layer = 1    # under the HUD (added before it draws on top)
	add_to_group("post")
	_blur = _rect("res://shaders/aimblur.gdshader")
	_blur.visible = false
	_shafts = _rect("res://shaders/shafts.gdshader")
	_flare = _rect("res://shaders/flare.gdshader")
	_vig = _rect("res://shaders/vignette.gdshader")
	if Game.low_spec:
		(_vig.material as ShaderMaterial).set_shader_parameter("grain", 0.02)


func _rect(sh: String) -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new(); m.shader = load(sh)
	r.material = m
	add_child(r)
	return r


func hurt(amount := 1.0) -> void:
	_hurt = maxf(_hurt, amount * maxf(Game.setting("flash", 1.0), 0.3))


func _process(delta: float) -> void:
	var vs := get_viewport().get_visible_rect().size
	var aspect := vs.x / maxf(vs.y, 1.0)
	_hurt = maxf(_hurt - delta * 1.8, 0.0)
	var hunting: bool = w != null and w.get("music") != null and w.music._cur == "chase"
	_chase = move_toward(_chase, 1.0 if hunting else 0.0, delta * (1.5 if hunting else 0.6))
	var low := clampf(1.0 - Game.hp / maxf(Game.max_hp * 0.35, 1.0), 0.0, 1.0)
	var vm := _vig.material as ShaderMaterial
	vm.set_shader_parameter("aspect", aspect)
	vm.set_shader_parameter("hurt", _hurt)
	vm.set_shader_parameter("low", low * 0.8)
	vm.set_shader_parameter("chase", _chase)
	# light shafts: only when a low sun is in front of you and you're outside
	var want := 0.0
	var cam := get_viewport().get_camera_3d()
	var dn = w.get("daynight") if w else null
	var sm = w.get("sun") if w else null
	if cam and dn and sm and not Game.indoors and not Game.busy:
		var to_sun: Vector3 = (sm as DirectionalLight3D).global_basis.z
		var facing := -cam.global_basis.z.dot(to_sun)
		if to_sun.y > 0.0 and facing > 0.2 and not cam.is_position_behind(cam.global_position + to_sun * 100.0):
			var sp := cam.unproject_position(cam.global_position + to_sun * 100.0)
			var sh := _shafts.material as ShaderMaterial
			sh.set_shader_parameter("sun_uv", sp / vs)
			sh.set_shader_parameter("aspect", aspect)
			sh.set_shader_parameter("col", (sm as DirectionalLight3D).light_color)
			var lowsun := clampf(1.0 - to_sun.y * 1.6, 0.0, 1.0)
			want = clampf((facing - 0.2) * 1.4, 0.0, 1.0) * (0.25 + 0.75 * lowsun) * (1.0 - dn.night_k) * (1.0 - Game.raining) * (1.0 - Game.fog * 0.7) * 0.32
	# is the sun actually visible, or is a building / roof / tree in the way? (checked a few times a second)
	_ray_t -= delta
	if _ray_t <= 0.0 and cam and sm:
		_ray_t = 0.15
		var from := cam.global_position
		var q := PhysicsRayQueryParameters3D.create(from, from + (sm as DirectionalLight3D).global_basis.z * 250.0, 1)
		var hit := cam.get_world_3d().direct_space_state.intersect_ray(q)
		_sun_clear_want = 0.0 if not hit.is_empty() else 1.0
	_sun_clear = move_toward(_sun_clear, _sun_clear_want, delta * 4.0)
	want *= _sun_clear
	_shaft = move_toward(_shaft, want, delta * 0.8)
	var fl := (want / 0.32) * 0.55 if want > 0.0 else 0.0
	var fm := _flare.material as ShaderMaterial
	fm.set_shader_parameter("strength", fl)
	fm.set_shader_parameter("aspect", aspect)
	if want > 0.0:
		fm.set_shader_parameter("sun_uv", (_shafts.material as ShaderMaterial).get_shader_parameter("sun_uv"))
	_flare.visible = fl > 0.01
	# eyes adjusting: step inside and it's dim for a moment, step out and it's bright for a moment
	if w and w.get("env"):
		var target := 1.18 if Game.indoors else 0.9
		_exposure = move_toward(_exposure, target, delta * 0.35)
		w.env.tonemap_exposure = _exposure
	# aim-down-sights blur on the screen edges (computers and when there's headroom)
	var pl = w.get("player") if w else null
	var aiming: bool = pl != null and pl.get("aiming") == true and not Game.busy
	_aimb = move_toward(_aimb, 1.0 if aiming else 0.0, delta * 5.0)
	_blur.visible = _aimb > 0.01 and not Game.low_spec and Game.quality == 0
	if _blur.visible:
		(_blur.material as ShaderMaterial).set_shader_parameter("amount", _aimb)
		(_blur.material as ShaderMaterial).set_shader_parameter("aspect", aspect)
	(_shafts.material as ShaderMaterial).set_shader_parameter("strength", _shaft)
	_shafts.visible = _shaft > 0.002
