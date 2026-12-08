extends SceneTree
func _init():
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color8(32, 128, 0, 255))   # slot 2, mid brightness
	var tex := ImageTexture.create_from_image(img)
	var s := AnimatedSprite3D.new()
	var sf := SpriteFrames.new()
	sf.add_frame("default", tex)
	s.sprite_frames = sf
	s.pixel_size = 0.1
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled;\nuniform sampler2D texture_albedo : filter_nearest;\nuniform vec3 pal[16];\nvoid fragment(){ vec4 t = texture(texture_albedo, UV); int slot = int(round(t.r * 255.0 / 16.0)); ALBEDO = pal[slot] * t.g * 2.0; ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.5; }"
	var m := ShaderMaterial.new(); m.shader = sh
	var pal := PackedVector3Array(); pal.resize(16)
	pal[2] = Vector3(0.0, 0.0, 1.0)
	m.set_shader_parameter("pal", pal)
	s.material_override = m
	var big := Image.create(32, 16, false, Image.FORMAT_RGBA8)
	big.fill(Color8(32, 128, 0, 255))
	var at := AtlasTexture.new(); at.atlas = ImageTexture.create_from_image(big); at.region = Rect2(16, 0, 16, 16)
	sf.set_frame("default", 0, at)
	m.set_shader_parameter("texture_albedo", at.atlas)
	root.add_child(s)
	var cam := Camera3D.new(); cam.position = Vector3(0, 0, 3); root.add_child(cam); cam.current = true
	for i in 10: await process_frame
	var c := root.get_viewport().get_texture().get_image().get_pixel(root.get_viewport().size.x / 2, root.get_viewport().size.y / 2)
	print("CENTER PIXEL ", c)
	quit()
