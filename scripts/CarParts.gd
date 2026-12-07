class_name CarParts
## Wheels (tire + hubcap) for every car, bus and ambulance. Meshes and materials are shared.

static var _tire: CylinderMesh
static var _hub: CylinderMesh
static var _tire_m: StandardMaterial3D
static var _hub_m: StandardMaterial3D


static func _init_parts() -> void:
	if _tire:
		return
	_tire = CylinderMesh.new(); _tire.top_radius = 1.0; _tire.bottom_radius = 1.0; _tire.height = 1.0; _tire.radial_segments = 14
	_hub = CylinderMesh.new(); _hub.top_radius = 0.55; _hub.bottom_radius = 0.55; _hub.height = 1.0; _hub.radial_segments = 10
	_tire_m = StandardMaterial3D.new(); _tire_m.albedo_color = Color("16161a"); _tire_m.roughness = 0.9
	_hub_m = StandardMaterial3D.new(); _hub_m.albedo_color = Color("9a9ca4"); _hub_m.roughness = 0.4; _hub_m.metallic = 0.6


## Four wheels on `p`. along_z: the car's length runs along local z (else along x).
## half_len: wheel distance from the middle front-to-back; half_w: from the middle side-to-side.
static func wheels(p: Node3D, half_len: float, half_w: float, r := 0.36, y := 999.0, along_z := true, w := 0.26, axles := 2) -> void:
	_init_parts()
	if y > 998.0:
		y = r
	var zs: Array = [-half_len, half_len] if axles == 2 else [-half_len, half_len * 0.35, half_len]
	for a in zs:
		for side in [-1.0, 1.0]:
			var pos := Vector3(side * half_w, y, a) if along_z else Vector3(a, y, side * half_w)
			var t := MeshInstance3D.new()
			t.mesh = _tire; t.material_override = _tire_m
			t.scale = Vector3(r, w, r)
			t.position = pos
			if along_z:
				t.rotation.z = PI * 0.5
			else:
				t.rotation.x = PI * 0.5
			p.add_child(t)
			var h := MeshInstance3D.new()
			h.mesh = _hub; h.material_override = _hub_m
			h.scale = Vector3(r, w + 0.02, r)
			h.position = pos
			h.rotation = t.rotation
			p.add_child(h)
