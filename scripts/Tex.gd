class_name Tex
## Detail textures (near-white, so they're tinted by each material's own colour).
## world = true: mapped by world position (no stretching on scaled props); scale = tiles per metre.

static var _cache := {}


static func get_tex(n: String) -> Texture2D:
	if not _cache.has(n):
		_cache[n] = load("res://assets/textures/%s.png" % n)
	return _cache[n]


static func apply(m: StandardMaterial3D, n: String, scale := 0.5, world := true) -> StandardMaterial3D:
	m.albedo_texture = get_tex(n)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC   # sharp at grazing angles (roads, floors)
	if world:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * scale
	else:
		m.uv1_scale = Vector3(scale, scale, 1.0)
	return m


static var _mats := {}
static var _boxes := {}


## Shared material per (colour, texture, scale): props reuse one material instead of each piece making its own.
## WebGL (phones, browsers) chokes when a scene has thousands of separate materials.
static func mat(c: Color, n := "", scale := 1.0, rough := 0.95) -> StandardMaterial3D:
	var k := "%s|%s|%s|%s" % [c.to_html(), n, scale, rough]
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rough
		if n != "":
			apply(m, n, scale)
		else:
			apply(m, "grain", 1.2)    # plain surfaces still get a little texture
		_mats[k] = m
	return _mats[k]


static func box(size: Vector3) -> BoxMesh:
	var k := "%.3f,%.3f,%.3f" % [size.x, size.y, size.z]
	if not _boxes.has(k):
		var b := BoxMesh.new()
		b.size = size
		_boxes[k] = b
	return _boxes[k]


## The shared look for merged vertex-colour meshes (furniture, trim): colour from the mesh, a fine grain on top.
static func vc_mat(rough := 0.9) -> StandardMaterial3D:
	var k := "vc|%s" % rough
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = rough
		apply(m, "grain", 1.2)
		_mats[k] = m
	return _mats[k]
