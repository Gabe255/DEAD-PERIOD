class_name Perf
## Draw-call diet for phones: small things stop being drawn once they're far away.
## A cup on a kitchen counter can't be seen from 40 m anyway, but it still costs a draw call.

## Sets a draw distance on every mesh under `root` by its size. Ground, trees (multimesh) and
## big buildings keep drawing all the way out. Small objects also stop casting shadows.
static func cull(root: Node) -> int:
	var n := 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for c in node.get_children():
			stack.append(c)
		if node is OmniLight3D or node is SpotLight3D:
			# the phone renderer draws a lit object once more per light: far lights switch off
			var lt := node as Light3D
			if not lt.distance_fade_enabled:
				lt.distance_fade_enabled = true
				lt.distance_fade_begin = float(Game.gq("lights"))
				lt.distance_fade_length = 6.0
			if Game.low_spec:
				lt.shadow_enabled = false
		if node is Area3D and node.monitoring and not _watches(node):
			node.monitoring = false   # found by aiming at it, not by overlap: no per-tick pair checks
		if node is MultiMeshInstance3D and node.multimesh:
			_lowpoly(node.multimesh.mesh)
		if not (node is MeshInstance3D) or node.visibility_range_end > 0.0:
			continue
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		_lowpoly(mi.mesh)
		var aabb := mi.get_aabb()
		var s := mi.global_transform.basis.get_scale()
		var size := maxf(aabb.size.x * s.x, maxf(aabb.size.y * s.y, aabb.size.z * s.z))
		var far := 0.0
		if size < 0.6:
			far = 18.0
		elif size < 1.5:
			far = 30.0
		elif size < 4.0:
			far = 55.0
		elif size < 10.0:
			far = 110.0
		if far > 0.0:
			mi.set_meta("vr0", far)
			far *= float(Game.gq("draw"))
			mi.visibility_range_end = far
			mi.visibility_range_end_margin = 2.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			n += 1
		if size < 1.5:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## The quality setting changed: stretch or shrink every draw distance cull() set (and the light fades).
static func rescale(root: Node) -> void:
	var k := float(Game.gq("draw"))
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for c in node.get_children():
			stack.append(c)
		if node is GeometryInstance3D and node.has_meta("vr0") and node.visibility_range_end != 0.01:   # 0.01 = a house interior that's hidden right now
			node.visibility_range_end = float(node.get_meta("vr0")) * k
		elif node is Light3D and node.distance_fade_enabled and not (node is DirectionalLight3D):
			node.distance_fade_begin = float(Game.gq("lights"))


## Round shapes default to 64 sides; this game is chunky pixel-art 3D, so 6-10 sides looks the same and
## costs a fraction. Shared meshes are only touched once.
static func _lowpoly(m: Mesh) -> void:
	if m == null or m.has_meta("lp"):
		return
	m.set_meta("lp", true)
	if m is CylinderMesh:
		m.radial_segments = mini(m.radial_segments, 10)
		m.rings = mini(m.rings, 1)
	elif m is SphereMesh:
		m.radial_segments = mini(m.radial_segments, 10)
		m.rings = mini(m.rings, 6)
	elif m is TorusMesh:
		m.rings = mini(m.rings, 12)
		m.ring_segments = mini(m.ring_segments, 6)
	elif m is CapsuleMesh:
		m.radial_segments = mini(m.radial_segments, 8)
		m.rings = mini(m.rings, 2)


## Areas that really do need to know what's touching them (spike traps).
static func _watches(a: Area3D) -> bool:
	for n in [a, a.get_parent()]:
		if n and n.get_script() and n.get_script().resource_path.ends_with("Spikes.gd"):
			return true
	return false
