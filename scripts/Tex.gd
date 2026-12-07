class_name Tex
## Retro pixel detail textures (near-white, so they're tinted by each material's own colour).
## world = true: mapped by world position (no stretching on scaled props); scale = tiles per metre.

static var _cache := {}


static func get_tex(n: String) -> Texture2D:
	if not _cache.has(n):
		_cache[n] = load("res://assets/textures/%s.png" % n)
	return _cache[n]


static func apply(m: StandardMaterial3D, n: String, scale := 0.5, world := true) -> StandardMaterial3D:
	m.albedo_texture = get_tex(n)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	if world:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * scale
	else:
		m.uv1_scale = Vector3(scale, scale, 1.0)
	return m
