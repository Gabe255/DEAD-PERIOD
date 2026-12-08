class_name MeshBake
extends RefCounted
## Speed-up for the code-built characters: each body part (pivot) is made of many
## small meshes, which costs a draw call each. This merges every pivot's meshes into
## ONE mesh with vertex colours and one shared material, so a whole character is
## ~12 draw calls instead of ~70. Parts tagged with meta "glow" stay separate.

static func bake(node: Node3D, mat: Material) -> void:
	var parts: Array[MeshInstance3D] = []
	for c in node.get_children():
		if c is MeshInstance3D:
			if not c.has_meta("glow") and c.mesh != null and c.get_child_count() == 0:
				parts.append(c)
		elif c is Node3D and not (c is Label3D) and not (c is CollisionObject3D):
			bake(c, mat)
	if parts.is_empty():
		return
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for mi in parts:
		var arr := mi.mesh.surface_get_arrays(0)
		var xf: Transform3D = mi.transform
		var nb: Basis = xf.basis.inverse().transposed()
		var col := Color.WHITE
		if mi.material_override is StandardMaterial3D:
			col = (mi.material_override as StandardMaterial3D).albedo_color
		var base := verts.size()
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for i in vs.size():
			verts.append(xf * vs[i])
			normals.append((nb * ns[i]).normalized())
			colors.append(col)
		var idx = arr[Mesh.ARRAY_INDEX]
		if idx == null or (idx as PackedInt32Array).is_empty():
			for i in vs.size():
				indices.append(base + i)
		else:
			for i in idx:
				indices.append(base + i)
		node.remove_child(mi)
		mi.free()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = verts
	a[Mesh.ARRAY_NORMAL] = normals
	a[Mesh.ARRAY_COLOR] = colors
	a[Mesh.ARRAY_INDEX] = indices
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var out := MeshInstance3D.new()
	out.mesh = am
	out.material_override = mat
	node.add_child(out)


static func shared_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.75
	m.rim_enabled = true
	m.rim = 0.25
	m.rim_tint = 0.7
	m.emission_enabled = true
	m.emission = Color(0, 0, 0)
	m.emission_energy_multiplier = 0.0
	return m


## Draw-call diet that keeps textures: the plain leaf meshes directly under `parent` that share a material
## (and draw distance and shadow setting) become ONE mesh with that material. World-space (triplanar)
## textures still line up, since the mesh keeps the parent's transform. Meshes in `skip`, ones tagged
## "glow" or "keep", hidden ones and ones with children stay as they are. Returns how many were merged.
static func merge_same(parent: Node3D, skip: Array = []) -> int:
	var groups := {}
	for c in parent.get_children():
		if not (c is MeshInstance3D) or c in skip or c.get_child_count() > 0 or not c.visible:
			continue
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.mesh.get_surface_count() != 1 or mi.has_meta("glow") or mi.has_meta("keep") or mi.get_script() != null:
			continue
		var mat: Material = mi.material_override if mi.material_override else mi.mesh.surface_get_material(0)
		if mat == null:
			continue
		var k := "%d|%s|%d|%d" % [mat.get_instance_id(), mi.visibility_range_end, mi.cast_shadow, mi.layers]
		if not groups.has(k):
			groups[k] = []
		groups[k].append(mi)
	var merged := 0
	for k in groups:
		var parts: Array = groups[k]
		if parts.size() < 2:
			continue
		var verts := PackedVector3Array(); var normals := PackedVector3Array()
		var uvs := PackedVector2Array(); var indices := PackedInt32Array()
		for mi in parts:
			var arr: Array = mi.mesh.surface_get_arrays(0)
			var xf: Transform3D = mi.transform
			var nb: Basis = xf.basis.inverse().transposed()
			var base := verts.size()
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ns = arr[Mesh.ARRAY_NORMAL]
			var us = arr[Mesh.ARRAY_TEX_UV]
			for i in vs.size():
				verts.append(xf * vs[i])
				normals.append((nb * ns[i]).normalized() if ns != null and i < ns.size() else Vector3.UP)
				uvs.append(us[i] if us != null and i < us.size() else Vector2.ZERO)
			var idx = arr[Mesh.ARRAY_INDEX]
			if idx == null or (idx as PackedInt32Array).is_empty():
				for i in vs.size():
					indices.append(base + i)
			else:
				for i in idx:
					indices.append(base + i)
		var first: MeshInstance3D = parts[0]
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = verts; a[Mesh.ARRAY_NORMAL] = normals
		a[Mesh.ARRAY_TEX_UV] = uvs; a[Mesh.ARRAY_INDEX] = indices
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var out := MeshInstance3D.new()
		out.mesh = am
		out.material_override = first.material_override if first.material_override else first.mesh.surface_get_material(0)
		out.visibility_range_end = first.visibility_range_end
		out.visibility_range_end_margin = first.visibility_range_end_margin
		out.cast_shadow = first.cast_shadow
		out.layers = first.layers
		for mi in parts:
			parent.remove_child(mi)
			mi.free()
		parent.add_child(out)
		merged += parts.size()
	return merged
