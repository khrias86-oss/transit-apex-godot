class_name MeshBaker
extends RefCounted

# 움직이지 않는 작은 메시들을 재질과 구역별로 하나로 합친다.
# 건물 한 채가 상자 수십 개라서, 합치지 않으면 상자마다 그리기 명령이 하나씩 나간다.

static func _material_key(m: Material) -> String:
	if m is StandardMaterial3D:
		var s: StandardMaterial3D = m
		return str([s.albedo_color, s.albedo_texture, s.roughness, s.metallic, s.emission_enabled, s.emission, s.uv1_scale, s.transparency, s.cull_mode, s.normal_texture, s.emission_texture])
	return str(m.get_instance_id()) if m != null else ""


static func _collect(node: Node, xf: Transform3D, skip: Array, out: Array) -> void:
	for c: Node in node.get_children():
		if c in skip or not c is Node3D or c.is_queued_for_deletion():
			continue
		var n: Node3D = c
		var here: Transform3D = xf * n.transform
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			out.append([n, here])
		_collect(n, here, skip, out)


# layer 아래의 MeshInstance3D를 합쳐 layer 바로 아래에 새로 붙인다. skip에 든 노드와 그 아래는 그대로 둔다.
static func bake(layer: Node3D, skip: Array = [], chunk: float = 28.0) -> Array[MeshInstance3D]:
	var found: Array = []
	_collect(layer, Transform3D.IDENTITY, skip, found)
	var groups: Dictionary = {}
	for f: Array in found:
		var mi: MeshInstance3D = f[0]
		var xf: Transform3D = f[1]
		var mat: Material = mi.material_override
		var cell: String = "%d,%d" % [floori(xf.origin.x / chunk), floori(xf.origin.z / chunk)] if chunk > 0.0 else ""
		var key: String = "%s|%s|%d" % [_material_key(mat), cell, mi.cast_shadow]
		if not groups.has(key):
			groups[key] = {"mat": mat, "shadow": mi.cast_shadow, "v": PackedVector3Array(), "n": PackedVector3Array(), "u": PackedVector2Array(), "i": PackedInt32Array()}
		var g: Dictionary = groups[key]
		for si: int in range(mi.mesh.get_surface_count()):
			var a: Array = mi.mesh.surface_get_arrays(si) if mi.mesh is ArrayMesh else (mi.mesh as PrimitiveMesh).get_mesh_arrays()
			var base: int = (g["v"] as PackedVector3Array).size()
			var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			g["v"] = (g["v"] as PackedVector3Array) + xf * verts
			g["n"] = (g["n"] as PackedVector3Array) + Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array)
			var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			uv.resize(verts.size())
			g["u"] = (g["u"] as PackedVector2Array) + uv
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(verts.size()))
			for k: int in range(idx.size()):
				idx[k] += base
			g["i"] = (g["i"] as PackedInt32Array) + idx
	for f: Array in found:
		f[0].mesh = null
		if f[0].get_child_count() == 0:
			f[0].queue_free()
	var made: Array[MeshInstance3D] = []
	for key: String in groups:
		var g: Dictionary = groups[key]
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		var normals: PackedVector3Array = g["n"]
		for k: int in range(normals.size()):
			normals[k] = normals[k].normalized()
		arrays[Mesh.ARRAY_VERTEX] = g["v"]
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = g["u"]
		arrays[Mesh.ARRAY_INDEX] = g["i"]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var sm := g["mat"] as StandardMaterial3D
		if sm != null and sm.normal_enabled and not sm.uv1_triplanar:
			var st := SurfaceTool.new()
			st.create_from(mesh, 0)
			st.generate_tangents()
			mesh = st.commit()
		var out := MeshInstance3D.new()
		out.mesh = mesh
		out.material_override = g["mat"]
		out.cast_shadow = g["shadow"]
		layer.add_child(out)
		made.append(out)
	return made
