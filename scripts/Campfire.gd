class_name Campfire
extends Node3D
## Campfire: respawn point, crafting and cooking. Ray's camp has one; you can build more.

var _light: OmniLight3D
var _flame: MeshInstance3D


func _ready() -> void:
	add_to_group("interact")
	add_to_group("campfires")
	_flame = MeshInstance3D.new()
	var c := CylinderMesh.new(); c.top_radius = 0.0; c.bottom_radius = 0.42; c.height = 0.9; c.radial_segments = 6
	_flame.mesh = c
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color("ffb347"); fm.emission_enabled = true
	fm.emission = Color("ff7a1c"); fm.emission_energy_multiplier = 4.0
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flame.material_override = fm
	_flame.position.y = 0.45
	add_child(_flame)
	var sm := StandardMaterial3D.new(); sm.albedo_color = Color("4a4458")
	for i in 7:
		var a := TAU * i / 7.0
		var st := MeshInstance3D.new()
		var s := SphereMesh.new(); s.radius = 0.22; s.height = 0.3; s.radial_segments = 6; s.rings = 3
		st.mesh = s
		st.material_override = sm
		st.position = Vector3(cos(a) * 0.75, 0.1, sin(a) * 0.75)
		add_child(st)
	var lm := StandardMaterial3D.new(); lm.albedo_color = Color("3a2418")
	for i in 2:
		var lg := MeshInstance3D.new()
		var lc := CylinderMesh.new(); lc.top_radius = 0.08; lc.bottom_radius = 0.08; lc.height = 0.9; lc.radial_segments = 5
		lg.mesh = lc; lg.material_override = lm
		lg.position.y = 0.12
		lg.rotation = Vector3(0, i * 1.6, PI / 2)
		add_child(lg)
	_light = OmniLight3D.new()
	_light.light_color = Color("ff9a4a"); _light.omni_range = 14.0; _light.light_energy = 2.0
	_light.position.y = 1.4
	add_child(_light)


func prompt() -> String:
	return "E  Craft & cook at the fire"


func interact(player: Node) -> void:
	player.spawn_point = global_position + Vector3(1.6, 0.3, 0)
	var hud := get_tree().get_first_node_in_group("hud")
	if hud:
		hud.open_craft()


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	_light.light_energy = 1.9 + sin(t * 13.0) * 0.2 + sin(t * 31.0) * 0.1
	_flame.scale = Vector3(1, 1.0 + sin(t * 17.0) * 0.08, 1)
