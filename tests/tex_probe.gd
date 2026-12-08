extends SceneTree
var t := 0.0
var step := 0
var seen := {}
func add(tex) -> void:
	if tex == null: return
	if tex is AtlasTexture: tex = tex.atlas
	if tex == null or seen.has(tex): return
	var img = tex.get_image() if tex.has_method("get_image") else null
	var fmt := ""
	var mb := 0.0
	if img:
		fmt = str(img.get_format())
		mb = img.get_data().size() / 1048576.0
	seen[tex] = [mb, tex.resource_path if tex.resource_path != "" else tex.get_class(), "%dx%d f%s mip%s" % [tex.get_width(), tex.get_height(), fmt, img.has_mipmaps() if img else "?"]]
func walk(n: Node) -> void:
	if n is AnimatedSprite3D and n.sprite_frames:
		for a in n.sprite_frames.get_animation_names():
			for i in n.sprite_frames.get_frame_count(a): add(n.sprite_frames.get_frame_texture(a, i))
	if n is Sprite3D: add(n.texture)
	if n is GeometryInstance3D:
		var m = n.material_override
		if m is StandardMaterial3D: add(m.albedo_texture); add(m.normal_texture)
		if m is ShaderMaterial and m.get_shader_parameter("tex"): add(m.get_shader_parameter("tex"))
	if n is MeshInstance3D and n.mesh:
		for s in n.mesh.get_surface_count():
			var m2 = n.mesh.surface_get_material(s)
			if m2 is StandardMaterial3D: add(m2.albedo_texture)
	if n is TextureRect: add(n.texture)
	for c in n.get_children(): walk(c)
func _process(d: float) -> bool:
	t += d
	if step == 0 and t > 0.2:
		var g = root.get_node("Game"); g.new_game(); g.settings["tutorial"] = 0.0; g.low_spec = true
		change_scene_to_file("res://scenes/Main.tscn"); step = 1; t = 0
	elif step == 1 and t > 5.0:
		walk(root)
		var arr := seen.values()
		arr.sort_custom(func(a, b): return a[0] > b[0])
		var tot := 0.0
		for a in arr: tot += a[0]
		print("TEX count ", arr.size(), " total MB ", tot)
		for a in arr.slice(0, 30): print("TEX %6.2f %s %s" % a)
		var by := {}
		for a in arr:
			var k: String = a[1].get_base_dir()
			by[k] = by.get(k, 0.0) + a[0]
		for k in by: print("DIR %6.1f %s" % [by[k], k])
		quit()
	return false
