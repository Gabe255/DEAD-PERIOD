class_name Rig
extends Node3D
## Greybox humanoid built from simple shapes, animated by posing joints in code.
## Faces -Z. Joint rotations are Euler (x = swing forward, y = twist, z = sideways).
## Used for Elijah, Husks and (later) the crew until real models exist.

var style := {}
var joints := {}          # name -> Node3D pivot
var _target := {}         # name -> Vector3 rotation target
var mats: Array[StandardMaterial3D] = []
var hips: Node3D
var root_offset := Vector3.ZERO   # whole-body bob / crouch

const DEFAULT := {
	"skin": Color("6b4430"), "hair": Color("16101a"), "jacket": Color("1b1a22"),
	"accent": Color("6a3fc4"), "pants": Color("23222a"), "shoes": Color("e8e6f0"),
	"shoe_accent": Color("5a3fb0"), "hair_style": "afro", "hood": true, "hunch": 0.0,
	"club_arm": false, "glow": Color(0, 0, 0), "scale": 1.0, "eye": Color("f4f0ff"),
	"iris": Color("3a2014"), "puffer": true, "build": 1.0, "beanie": Color("c05a2a"),
	"brow": Color("120c10"), "afro": true,
	# outfit extras (all optional)
	"stripe": null, "lining": null, "hood_up": false, "earring": null, "goatee": false,
	"glasses": null, "goggles": null, "scarf": null, "backpack": null, "suspenders": null,
	"belt": null, "top": "jacket", "coat": null, "shorts": null, "hightops": false,
	"baggy": 1.0, "cargo": false, "alien": false, "blades": null,
}
var _baked_mat: StandardMaterial3D


func build(s: Dictionary) -> void:
	style = DEFAULT.duplicate()
	style.merge(s, true)
	if s.has("afro") and not s["afro"] and not s.has("hair_style"):
		style["hair_style"] = "short"
	var k: float = style["scale"]
	var b: float = style["build"]          # shoulder / limb thickness
	var bag: float = style["baggy"]        # trouser width
	scale = Vector3.ONE * k
	hips = _pivot(self, "hips", Vector3(0, 0.95, 0))
	var pants: Color = style["pants"]
	var skin: Color = style["skin"]
	var top: String = style["top"]         # jacket / tank
	var jk: Color = style["jacket"]
	_caps(hips, 0.15 * b, 0.36 * b, Vector3(0, -0.02, 0), pants, Vector3(0, 0, PI / 2))
	if style["belt"] != null:
		var belt := _cyl(hips, 0.165 * b, 0.165 * b, 0.05, Vector3(0, 0.06, 0), style["belt"])
		belt.scale = Vector3(1.05, 1, 0.8)
		_box(hips, Vector3(0.07, 0.06, 0.03), Vector3(0, 0.06, -0.14), Color("c8c8d0"))
		_box(hips, Vector3(0.08, 0.1, 0.06), Vector3(0.15, -0.02, -0.06), Color("4a4a52"))   # tool pouch
	# legs
	for side in [-1.0, 1.0]:
		var n := "l" if side < 0 else "r"
		var thigh := _pivot(hips, "leg_" + n, Vector3(0.1 * side, -0.04, 0))
		_caps(thigh, 0.088 * b * bag, 0.5, Vector3(0, -0.22, 0), pants)
		if style["cargo"]:
			_box(thigh, Vector3(0.05, 0.12, 0.1), Vector3(0.09 * side * bag, -0.27, 0), pants.darkened(0.15))
		if style["shorts"] != null:
			var sh := _caps(thigh, 0.11 * b, 0.4, Vector3(0, -0.2, 0), style["shorts"])
			sh.scale = Vector3(1, 1, 1)
		var shin := _pivot(thigh, "shin_" + n, Vector3(0, -0.45, 0))
		_caps(shin, 0.078 * b * bag, 0.46, Vector3(0, -0.2, 0), pants)
		if bag > 1.15:   # rolled cuff on baggy work pants
			_cyl(shin, 0.09 * bag, 0.095 * bag, 0.07, Vector3(0, -0.36, 0), pants.lightened(0.08))
		# sneakers: rounded upper, thick sole, accent; high-tops get a tall collar
		_caps(shin, 0.085, 0.3, Vector3(0, -0.43, -0.06), style["shoes"], Vector3(PI / 2, 0, 0))
		_box(shin, Vector3(0.17, 0.05, 0.31), Vector3(0, -0.495, -0.06), Color("e8e6ec") if style["hightops"] else style["shoes"].darkened(0.15))
		_box(shin, Vector3(0.175, 0.03, 0.16), Vector3(0, -0.43, -0.02), style["shoe_accent"])
		if style["hightops"]:
			_cyl(shin, 0.09, 0.095, 0.16, Vector3(0, -0.33, 0.0), style["shoes"])
			_box(shin, Vector3(0.18, 0.035, 0.05), Vector3(0, -0.3, -0.07), style["shoe_accent"])
	# torso
	var chest := _pivot(hips, "chest", Vector3(0, 0.02, 0))
	var torso_c: Color = jk
	if top == "tank":
		_cyl(chest, 0.17 * b, 0.19 * b, 0.56, Vector3(0, 0.3, 0), skin).scale = Vector3(1, 1, 0.72)   # shoulders / arms skin
		var tank := _cyl(chest, 0.185 * b, 0.2 * b, 0.4, Vector3(0, 0.22, 0), jk)
		tank.scale = Vector3(1, 1, 0.74)
		torso_c = skin
	else:
		var torso := _cyl(chest, 0.2 * b, 0.235 * b, 0.56, Vector3(0, 0.3, 0), jk)
		torso.scale = Vector3(1, 1, 0.72)
		if style["puffer"]:
			for i in 3:   # quilted puffer seams: soft, close to the body
				var band := _sphere(chest, 0.225 * b, Vector3(0, 0.14 + i * 0.15, 0), jk.lightened(0.05))
				band.scale = Vector3(1.0 + i * 0.03, 0.2, 0.75)
			var collar := _sphere(chest, 0.17, Vector3(0, 0.56, -0.01), jk.lightened(0.03))
			collar.scale = Vector3(1.15, 0.38, 0.95)
		_box(chest, Vector3(0.025, 0.5, 0.02), Vector3(0, 0.31, -0.175 * b), style["accent"])   # zip
		if style["coat"] != null:   # long coat flaring past the hips
			var skirt := _cyl(hips, 0.2 * b, 0.27 * b, 0.42, Vector3(0, -0.12, 0), style["coat"])
			skirt.scale = Vector3(1, 1, 0.8)
			for i in 3:   # patches
				_box(chest, Vector3(0.06, 0.06, 0.01), Vector3(-0.12 + i * 0.12, 0.12 + (i % 2) * 0.2, -0.17), Color("e8d8b0"))
	if style["suspenders"] != null:
		for side in [-1.0, 1.0]:
			var st := _box(chest, Vector3(0.035, 0.55, 0.02), Vector3(0.09 * side, 0.3, -0.15), style["suspenders"])
			st.rotation.z = 0.08 * side
			var st2 := _box(chest, Vector3(0.035, 0.5, 0.02), Vector3(0.09 * side, 0.3, 0.14), style["suspenders"])
			st2.rotation.z = -0.08 * side
	if style["hood"]:
		var hood_c: Color = jk.darkened(0.15)
		var hood := _sphere(chest, 0.16, Vector3(0, 0.6, 0.1), hood_c)
		hood.scale = Vector3(1.3, 0.55, 0.9)
		if style["lining"] != null:
			var lin := _sphere(chest, 0.14, Vector3(0, 0.62, 0.05), style["lining"])
			lin.scale = Vector3(1.35, 0.45, 0.8)
	if style["scarf"] != null:
		var sc := _sphere(chest, 0.14, Vector3(0, 0.6, -0.01), style["scarf"])
		sc.scale = Vector3(1.25, 0.6, 1.1)
		_box(chest, Vector3(0.08, 0.22, 0.04), Vector3(0.06, 0.45, -0.16), style["scarf"])
	if style["backpack"] != null:
		var bp: Color = style["backpack"]
		var pack := _sphere(chest, 0.17, Vector3(0, 0.3, 0.25), bp)
		pack.scale = Vector3(1.05, 1.3, 0.7)
		_box(chest, Vector3(0.3, 0.12, 0.12), Vector3(0, 0.12, 0.35), bp.darkened(0.2))
		_caps(chest, 0.06, 0.34, Vector3(0, 0.56, 0.3), Color("b88a4a"), Vector3(0, 0, PI / 2))   # bedroll
		for side in [-1.0, 1.0]:
			_box(chest, Vector3(0.04, 0.45, 0.03), Vector3(0.11 * side, 0.32, -0.16), bp.darkened(0.3))
	_cyl(chest, 0.055, 0.06, 0.12, Vector3(0, 0.62, 0), skin)   # neck
	if style["goggles"] != null and top == "tank":
		_cyl(chest, 0.065, 0.065, 0.03, Vector3(0, 0.6, 0), Color("1a1a20"))   # choker
	var head := _pivot(chest, "head", Vector3(0, 0.64, 0))
	if style["alien"]:
		_alien_head(head)
	else:
		_head(head)
	# arms
	for side in [-1.0, 1.0]:
		var n := "l" if side < 0 else "r"
		var club: bool = style["club_arm"] and side > 0
		var sleeve: Color = skin if top == "tank" else jk
		var sh := _pivot(chest, "arm_" + n, Vector3(0.27 * side * b, 0.5, 0))
		_sphere(sh, 0.095 * b, Vector3(0, -0.01, 0), sleeve.lightened(0.03) if top != "tank" else skin)
		_caps(sh, 0.075 * b * (0.85 if top == "tank" else 1.0), 0.34, Vector3(0, -0.15, 0), sleeve)
		if top != "tank":
			var stripe_c: Color = style["stripe"] if style["stripe"] != null else style["accent"]
			_box(sh, Vector3(0.02, 0.32, 0.03), Vector3(0.078 * side * b, -0.15, 0), stripe_c)
		var el := _pivot(sh, "fore_" + n, Vector3(0, -0.31, 0))
		if club:
			_caps(el, 0.13, 0.6, Vector3(0, -0.27, 0), jk.darkened(0.3).lerp(Color("2a4a20"), 0.5))
			for i in 5:
				var bud := _sphere(el, 0.045 + randf() * 0.02, Vector3(randf_range(-0.09, 0.09), -0.08 - i * 0.1, -0.11), style["glow"])
				_emissive(bud, style["glow"], 2.0)
		else:
			_caps(el, 0.065 * b * (0.85 if top == "tank" else 1.0), 0.3, Vector3(0, -0.13, 0), sleeve)
			if top != "tank":
				var stripe_c2: Color = style["stripe"] if style["stripe"] != null else style["accent"]
				_box(el, Vector3(0.02, 0.26, 0.03), Vector3(0.068 * side * b, -0.13, 0), stripe_c2)
				_cyl(el, 0.07 * b, 0.07 * b, 0.05, Vector3(0, -0.27, 0), jk.darkened(0.3))   # cuff
			if top == "tank":
				_box(el, Vector3(0.1, 0.08, 0.1), Vector3(0, -0.29, 0), Color("1a1a1e"))   # fingerless gloves
			var hand := _sphere(el, 0.058, Vector3(0, -0.33, -0.01), skin)
			hand.scale = Vector3(0.9, 1.05, 1.0)
			if style["blades"] != null:   # alien arm blade
				var blade := MeshInstance3D.new()
				var pm := PrismMesh.new(); pm.size = Vector3(0.05, 0.75, 0.14)
				blade.mesh = pm
				blade.material_override = _mat(style["blades"])
				blade.position = Vector3(0.07 * side, -0.25, 0.06)
				blade.rotation = Vector3(0.35, 0, PI + 0.1 * side)
				el.add_child(blade)
				_emissive(blade, style["blades"], 2.2)
	rotation.x = 0.0
	_target.clear()
	for j in joints:
		_target[j] = Vector3.ZERO
	# merge into a few meshes (performance) - flashes then use one material
	_baked_mat = MeshBake.shared_material()
	MeshBake.bake(self, _baked_mat)
	mats = [_baked_mat]


func _hemi(parent: Node3D, r: float, pos: Vector3, c: Color, tilt := 0.3) -> MeshInstance3D:
	var s := SphereMesh.new(); s.radius = r; s.height = r; s.is_hemisphere = true
	s.radial_segments = 14; s.rings = 5
	return _add(parent, s, pos, c, Vector3(tilt, 0, 0))


func _head(h: Node3D) -> void:
	var skin: Color = style["skin"]
	var skull := _sphere(h, 0.12, Vector3(0, 0.12, 0), skin)
	skull.scale = Vector3(0.93, 1.1, 1.0)
	var jaw := _sphere(h, 0.095, Vector3(0, 0.05, -0.025), skin)
	jaw.scale = Vector3(0.9, 0.78, 0.95)
	var nose := _sphere(h, 0.024, Vector3(0, 0.095, -0.122), skin.darkened(0.1))
	nose.scale = Vector3(1.1, 1.2, 0.9)
	for s in [-1.0, 1.0]:
		_sphere(h, 0.03, Vector3(0.115 * s, 0.11, 0.0), skin.darkened(0.05)) # ears
		var eye := _sphere(h, 0.022, Vector3(0.044 * s, 0.135, -0.104), style["eye"])
		eye.scale = Vector3(1.2, 0.8, 0.5)
		var iris := _sphere(h, 0.014, Vector3(0.044 * s, 0.135, -0.114), style["iris"])
		iris.scale = Vector3(1, 1, 0.5)
		var pupil := _sphere(h, 0.007, Vector3(0.044 * s, 0.135, -0.121), Color("0a0606"))
		pupil.scale = Vector3(1, 1, 0.5)
		var brow := _box(h, Vector3(0.048, 0.012, 0.015), Vector3(0.046 * s, 0.168, -0.11), style["brow"])
		brow.rotation.z = -0.15 * s
	_box(h, Vector3(0.042, 0.009, 0.01), Vector3(0, 0.048, -0.112), skin.darkened(0.35))   # mouth
	if style["goatee"]:
		_box(h, Vector3(0.04, 0.035, 0.02), Vector3(0, 0.015, -0.1), style["hair"])
		_box(h, Vector3(0.06, 0.008, 0.01), Vector3(0, 0.062, -0.115), style["hair"])
	if style["earring"] != null:
		var er: Color = style["earring"]
		_sphere(h, 0.008, Vector3(-0.12, 0.075, -0.005), er)
		_box(h, Vector3(0.006, 0.04, 0.006), Vector3(-0.12, 0.05, -0.005), er)
		_box(h, Vector3(0.022, 0.006, 0.006), Vector3(-0.12, 0.055, -0.005), er)
	if style["glasses"] != null:
		var gc: Color = style["glasses"]
		for s in [-1.0, 1.0]:
			var ring := MeshInstance3D.new()
			var t := TorusMesh.new(); t.inner_radius = 0.026; t.outer_radius = 0.032; t.rings = 12; t.ring_segments = 4
			ring.mesh = t
			ring.material_override = _mat(gc)
			ring.position = Vector3(0.045 * s, 0.135, -0.125)
			ring.rotation.x = PI / 2
			h.add_child(ring)
		_box(h, Vector3(0.03, 0.006, 0.006), Vector3(0, 0.14, -0.127), gc)
	if style["glow"] != Color(0, 0, 0):
		var g := _sphere(h, 0.018, Vector3(0.048, 0.14, -0.122), style["glow"])
		_emissive(g, style["glow"], 3.0)
	var hair: Color = style["hair"]
	match style["hair_style"]:
		"afro":
			var core := _sphere(h, 0.17, Vector3(0, 0.22, 0.03), hair)
			core.scale = Vector3(1.05, 0.88, 1.0)
			for i in 14:   # curls around the crown
				var a := TAU * i / 14.0
				_sphere(h, 0.058 + 0.012 * (i % 3), Vector3(cos(a) * 0.155, 0.25 + sin(i * 1.7) * 0.04, sin(a) * 0.14 + 0.03), hair.lightened(0.03 * (i % 2)))
			for i in 5:
				_sphere(h, 0.062, Vector3(-0.08 + i * 0.04, 0.35, 0.02 + (i % 2) * 0.05), hair)
		"short":
			_hemi(h, 0.128, Vector3(0, 0.15, 0.01), hair, 0.32)
		"twists":   # short faded sides, twists on top, shaved line
			_hemi(h, 0.123, Vector3(0, 0.13, 0.01), hair.lerp(skin, 0.25), 0.25)   # fade
			for i in 30:
				var a := randf() * TAU
				var r := sqrt(randf()) * 0.09
				var tw := _caps(h, 0.024, 0.13, Vector3(cos(a) * r, 0.25 + (0.09 - r) * 0.5, sin(a) * r), hair.lightened(randf() * 0.08))
				tw.rotation = Vector3(-sin(a) * r * 10.0 - 0.3, 0, cos(a) * r * 10.0)
			_box(h, Vector3(0.006, 0.04, 0.03), Vector3(0.123, 0.16, 0.0), skin)   # shaved line
		"locs":   # locs drape over the skull, then hang to the shoulders
			_hemi(h, 0.13, Vector3(0, 0.15, 0.01), hair, 0.35)
			for i in 26:
				var a := lerpf(-2.7, 2.7, i / 25.0) + PI / 2.0   # sides and back, face stays clear
				var dir := Vector3(cos(a), 0, sin(a))
				var p0 := dir * 0.03 + Vector3(0, 0.26, 0.0)
				var p1 := dir * 0.135 + Vector3(0, 0.17, 0.0)
				var ln := randf_range(0.2, 0.34)
				var p2 := p1 + dir * 0.05 + Vector3(0, -ln, 0)
				var col := hair.lightened(randf() * 0.06)
				_seg(h, 0.021, p0, p1, col)
				_seg(h, 0.021, p1, p2, col)
		"bob":   # chin-length bob with a fringe
			_hemi(h, 0.135, Vector3(0, 0.15, 0.01), hair, 0.15)
			for s in [-1.0, 1.0]:
				var side := _sphere(h, 0.07, Vector3(0.105 * s, 0.09, 0.02), hair)
				side.scale = Vector3(0.6, 1.45, 1.35)
			var back := _sphere(h, 0.12, Vector3(0, 0.1, 0.06), hair)
			back.scale = Vector3(1.1, 0.95, 0.75)
			var fringe := _sphere(h, 0.1, Vector3(0, 0.19, -0.075), hair)
			fringe.scale = Vector3(1.15, 0.35, 0.55)
			_caps(h, 0.03, 0.12, Vector3(0.09, 0.27, 0.08), hair).rotation.z = -0.9   # little side tail
		"tied":   # messy hair tied back in two low tails, loose strands
			_hemi(h, 0.132, Vector3(0, 0.15, 0.01), hair, 0.3)
			for s in [-1.0, 1.0]:
				_caps(h, 0.022, 0.16, Vector3(0.1 * s, 0.09, -0.06), hair).rotation.z = 0.15 * s
				var tail := _caps(h, 0.035, 0.22, Vector3(0.09 * s, 0.07, 0.15), hair)
				tail.rotation = Vector3(-0.9, 0, 0.5 * s)
			var bangs := _sphere(h, 0.09, Vector3(0.02, 0.19, -0.08), hair)
			bangs.scale = Vector3(1.2, 0.35, 0.5)
		"beanie":
			var bn := _sphere(h, 0.14, Vector3(0, 0.17, 0.01), style["beanie"])
			bn.scale = Vector3(1.0, 0.95, 1.02)
			_cyl(h, 0.14, 0.14, 0.05, Vector3(0, 0.15, 0.0), style["beanie"].darkened(0.2))
			_sphere(h, 0.045, Vector3(0, 0.31, 0.02), style["beanie"].lightened(0.2))
	if style["goggles"] != null:
		var gg: Color = style["goggles"]
		_box(h, Vector3(0.26, 0.025, 0.2), Vector3(0, 0.235, 0.0), Color("1a1a20")).rotation.x = 0.35
		for s in [-1.0, 1.0]:
			var lens := _cyl(h, 0.042, 0.045, 0.04, Vector3(0.05 * s, 0.27, -0.06), Color("2a2a30"))
			lens.rotation.x = 0.9
			var gl := _sphere(h, 0.035, Vector3(0.05 * s, 0.285, -0.075), gg)
			gl.scale = Vector3(1, 1, 0.5)
			gl.rotation.x = 0.9
	if style["hood_up"]:
		var hd := _sphere(h, 0.17, Vector3(0, 0.15, 0.03), style["jacket"].darkened(0.1))
		hd.scale = Vector3(1.0, 1.1, 1.05)


func _alien_head(h: Node3D) -> void:
	# long smooth dome swept back, cyan eye slits, ridged jaw
	var c: Color = style["skin"]
	var dome := _sphere(h, 0.13, Vector3(0, 0.15, 0.08), c)
	dome.scale = Vector3(0.85, 0.95, 2.0)
	dome.rotation.x = -0.35
	var face := _sphere(h, 0.1, Vector3(0, 0.07, -0.06), c.darkened(0.15))
	face.scale = Vector3(0.85, 1.0, 1.0)
	for s in [-1.0, 1.0]:
		var eye := _sphere(h, 0.03, Vector3(0.05 * s, 0.12, -0.12), style["glow"])
		eye.scale = Vector3(1.4, 0.55, 0.6)
		eye.rotation.z = 0.35 * s
		_emissive(eye, style["glow"], 4.0)
	for i in 3:
		_box(h, Vector3(0.11 - i * 0.02, 0.012, 0.03), Vector3(0, 0.01 - i * 0.025, -0.1 + i * 0.01), c.darkened(0.35))


func _pivot(parent: Node3D, n: String, pos: Vector3) -> Node3D:
	var p := Node3D.new()
	p.name = n
	p.position = pos
	parent.add_child(p)
	joints[n] = p
	return p


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.75
	m.emission_enabled = true
	m.emission = Color(0, 0, 0)
	m.emission_energy_multiplier = 0.0
	m.rim_enabled = true
	m.rim = 0.25
	m.rim_tint = 0.7
	mats.append(m)
	return m


func _emissive(mi: MeshInstance3D, c: Color, e: float) -> void:
	mi.set_meta("glow", true)
	var m: StandardMaterial3D = mi.material_override
	m.emission = c
	m.emission_energy_multiplier = e
	mats.erase(m)     # keep its own glow during telegraph flashes


func _add(parent: Node3D, mesh: Mesh, pos: Vector3, c: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.material_override = _mat(c)
	parent.add_child(mi)
	return mi


func _box(parent: Node3D, size: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	var b := BoxMesh.new(); b.size = size
	return _add(parent, b, pos, c)


func _sphere(parent: Node3D, r: float, pos: Vector3, c: Color) -> MeshInstance3D:
	var s := SphereMesh.new(); s.radius = r; s.height = r * 2.0
	s.radial_segments = 14; s.rings = 7
	return _add(parent, s, pos, c)


func _caps(parent: Node3D, r: float, h: float, pos: Vector3, c: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var cm := CapsuleMesh.new(); cm.radius = r; cm.height = maxf(h, r * 2.0)
	cm.radial_segments = 12; cm.rings = 4
	return _add(parent, cm, pos, c, rot)


## Capsule running from p0 to p1.
func _seg(parent: Node3D, r: float, p0: Vector3, p1: Vector3, c: Color) -> MeshInstance3D:
	var d := p1 - p0
	var mi := _caps(parent, r, d.length() + r * 2.0, (p0 + p1) * 0.5, c)
	mi.quaternion = Quaternion(Vector3.UP, d.normalized())
	return mi


func _cyl(parent: Node3D, top: float, bottom: float, h: float, pos: Vector3, c: Color) -> MeshInstance3D:
	var cm := CylinderMesh.new(); cm.top_radius = top; cm.bottom_radius = bottom; cm.height = h
	cm.radial_segments = 14; cm.rings = 1
	return _add(parent, cm, pos, c)


## Whole-body glow for telegraphs and hit flashes.
func flash(c: Color, amount: float) -> void:
	for m in mats:
		m.emission = c
		m.emission_energy_multiplier = amount * 2.2


# ---- posing -------------------------------------------------------------------------------
func set_j(n: String, r: Vector3) -> void:
	_target[n] = r


## Smoothly move every joint toward its target.
func apply(delta: float, speed := 18.0) -> void:
	var k := 1.0 - exp(-speed * delta)
	for n in joints:
		var p: Node3D = joints[n]
		p.rotation = p.rotation.lerp(_target.get(n, Vector3.ZERO), k)
	hips.position = hips.position.lerp(Vector3(0, 0.95, 0) + root_offset, k)


## Base stances. t = time, s = 0..1 run blend, guard = hands up.
func pose_locomotion(t: float, s: float, guard: bool, pockets: bool) -> void:
	var hunch: float = style["hunch"]
	var sw := sin(t * 11.0) * s
	set_j("leg_l", Vector3(sw * 0.9, 0, 0))
	set_j("leg_r", Vector3(-sw * 0.9, 0, 0))
	set_j("shin_l", Vector3(-maxf(0.0, -cos(t * 11.0)) * 1.1 * s - 0.05, 0, 0))
	set_j("shin_r", Vector3(-maxf(0.0, cos(t * 11.0)) * 1.1 * s - 0.05, 0, 0))
	set_j("chest", Vector3(0.12 * s + hunch, 0, 0))
	set_j("head", Vector3(-0.05 * s - hunch * 0.6, 0, 0))
	root_offset = Vector3(0, -absf(sin(t * 11.0)) * 0.05 * s + sin(t * 2.0) * 0.008 * (1.0 - s), 0)
	if guard:
		set_j("arm_l", Vector3(1.0 + sw * 0.15, 0, -0.15))
		set_j("arm_r", Vector3(0.8 - sw * 0.15, 0, 0.15))
		set_j("fore_l", Vector3(1.9, 0, 0))
		set_j("fore_r", Vector3(2.0, 0, 0))
	elif pockets:
		set_j("arm_l", Vector3(-0.15, 0, -0.18))
		set_j("arm_r", Vector3(-0.15, 0, 0.18))
		set_j("fore_l", Vector3(0.7, 0, 0.3))
		set_j("fore_r", Vector3(0.7, 0, -0.3))
	else:
		set_j("arm_l", Vector3(-sw * 0.8, 0, -0.1))
		set_j("arm_r", Vector3(sw * 0.8, 0, 0.1))
		set_j("fore_l", Vector3(0.4 + 0.3 * s, 0, 0))
		set_j("fore_r", Vector3(0.4 + 0.3 * s, 0, 0))


## Punches. p = 0..1 through the move.
func pose_attack(kind: String, p: float) -> void:
	var wind := clampf(p / 0.3, 0.0, 1.0)
	var ext := clampf((p - 0.25) / 0.2, 0.0, 1.0) * (1.0 - clampf((p - 0.7) / 0.3, 0.0, 1.0))
	set_j("leg_l", Vector3(0.5, 0, 0))
	set_j("leg_r", Vector3(-0.35, 0, 0))
	set_j("shin_l", Vector3(-0.3, 0, 0))
	set_j("shin_r", Vector3(-0.2, 0, 0))
	root_offset = Vector3(0, -0.08, 0)
	match kind:
		"jab":
			set_j("chest", Vector3(0.15, 0.35 * ext - 0.1 * wind, 0))
			set_j("arm_l", Vector3(1.0 + 0.55 * ext, 0, -0.1))
			set_j("fore_l", Vector3(1.9 * (1.0 - ext) + 0.05, 0, 0))
			set_j("arm_r", Vector3(0.9, 0, 0.15)); set_j("fore_r", Vector3(2.0, 0, 0))
		"cross":
			set_j("chest", Vector3(0.2, -0.55 * ext + 0.25 * wind, 0))
			set_j("arm_r", Vector3(1.0 + 0.55 * ext, 0, 0.1))
			set_j("fore_r", Vector3(1.9 * (1.0 - ext) + 0.05, 0, 0))
			set_j("arm_l", Vector3(0.9, 0, -0.15)); set_j("fore_l", Vector3(2.0, 0, 0))
		"hook":
			set_j("chest", Vector3(0.25, 0.6 * wind - 1.3 * ext, 0))
			set_j("arm_r", Vector3(1.3, 0, 0.2 + 1.1 * ext))
			set_j("fore_r", Vector3(1.4 - 0.4 * ext, 0, 0))
			set_j("arm_l", Vector3(0.9, 0, -0.15)); set_j("fore_l", Vector3(2.0, 0, 0))
			root_offset = Vector3(0, -0.14 * ext, 0)
		"club":   # Husk: rear back, then slam down
			set_j("chest", Vector3(0.35 - 0.7 * wind + 1.1 * ext, 0, 0))
			set_j("arm_r", Vector3(-2.4 * wind * (1.0 - ext) + 1.3 * ext, 0, 0.2))
			set_j("fore_r", Vector3(0.3, 0, 0))
			set_j("arm_l", Vector3(0.2, 0, -0.3)); set_j("fore_l", Vector3(0.5, 0, 0))


func pose_block() -> void:
	set_j("arm_l", Vector3(1.35, 0, -0.25)); set_j("fore_l", Vector3(2.3, 0, 0.5))
	set_j("arm_r", Vector3(1.35, 0, 0.25)); set_j("fore_r", Vector3(2.3, 0, -0.5))
	set_j("chest", Vector3(0.25, 0, 0)); set_j("head", Vector3(0.2, 0, 0))
	set_j("leg_l", Vector3(0.35, 0, 0)); set_j("leg_r", Vector3(-0.3, 0, 0))
	set_j("shin_l", Vector3(-0.4, 0, 0)); set_j("shin_r", Vector3(-0.3, 0, 0))
	root_offset = Vector3(0, -0.12, 0)


func pose_dodge() -> void:
	set_j("chest", Vector3(0.7, 0, 0)); set_j("head", Vector3(-0.3, 0, 0))
	set_j("arm_l", Vector3(-0.8, 0, -0.3)); set_j("arm_r", Vector3(-0.8, 0, 0.3))
	set_j("fore_l", Vector3(0.6, 0, 0)); set_j("fore_r", Vector3(0.6, 0, 0))
	set_j("leg_l", Vector3(1.1, 0, 0)); set_j("leg_r", Vector3(-0.6, 0, 0))
	set_j("shin_l", Vector3(-1.2, 0, 0)); set_j("shin_r", Vector3(-0.4, 0, 0))
	root_offset = Vector3(0, -0.3, 0)


func pose_air(rising: bool) -> void:
	set_j("leg_l", Vector3(0.9 if rising else 0.4, 0, 0)); set_j("shin_l", Vector3(-1.4 if rising else -0.6, 0, 0))
	set_j("leg_r", Vector3(0.2, 0, 0)); set_j("shin_r", Vector3(-0.5, 0, 0))
	set_j("arm_l", Vector3(0.6, 0, -0.6)); set_j("arm_r", Vector3(0.6, 0, 0.6))
	set_j("fore_l", Vector3(1.2, 0, 0)); set_j("fore_r", Vector3(1.2, 0, 0))
	set_j("chest", Vector3(0.1, 0, 0))
	root_offset = Vector3.ZERO


func pose_plunge() -> void:
	set_j("leg_l", Vector3(1.4, 0, 0)); set_j("shin_l", Vector3(-2.0, 0, 0))
	set_j("leg_r", Vector3(1.2, 0, 0)); set_j("shin_r", Vector3(-1.9, 0, 0))
	set_j("arm_l", Vector3(-0.3, 0, -0.4)); set_j("arm_r", Vector3(-0.3, 0, 0.4))
	set_j("fore_l", Vector3(0.2, 0, 0)); set_j("fore_r", Vector3(0.2, 0, 0))
	set_j("chest", Vector3(0.6, 0, 0))


func pose_hurt() -> void:
	set_j("chest", Vector3(-0.45, 0, 0)); set_j("head", Vector3(-0.4, 0, 0))
	set_j("arm_l", Vector3(0.4, 0, -0.7)); set_j("arm_r", Vector3(0.4, 0, 0.7))
	set_j("fore_l", Vector3(0.8, 0, 0)); set_j("fore_r", Vector3(0.8, 0, 0))
	root_offset = Vector3(0, -0.05, 0)
