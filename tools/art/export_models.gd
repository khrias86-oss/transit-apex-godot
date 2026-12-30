extends SceneTree

# 게임 모형(가장 촘촘한 단계)을 그림 작업용으로 내보낸다. 자리·법선·색·재질 값을 그대로 적는다. tools/art/studio.py가 읽는다.
# godot --headless --path . -s tools/art/export_models.gd -- --out=폴더 --ids=a,b,c


func _initialize() -> void:
	var out: String = ""
	var ids: PackedStringArray = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--ids="):
			ids = a.trim_prefix("--ids=").split(",")
	if ids.is_empty():
		ids = PackedStringArray(ModelLib.names())
	DirAccess.make_dir_recursive_absolute(out)
	for id: String in ids:
		var arr: Array = ModelLib.build(id, 0).commit().surface_get_arrays(0)
		var f := FileAccess.open("%s/%s.bin" % [out, id], FileAccess.WRITE)
		var n: int = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(n))
		f.store_32(n)
		f.store_32(ix.size())
		f.store_buffer((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).to_byte_array())
		f.store_buffer((arr[Mesh.ARRAY_NORMAL] as PackedVector3Array).to_byte_array())
		var col: PackedFloat32Array = []
		for c: Color in arr[Mesh.ARRAY_COLOR]:
			col.append_array([c.r, c.g, c.b, c.a])
		f.store_buffer(col.to_byte_array())
		f.store_buffer((arr[Mesh.ARRAY_TEX_UV] as PackedVector2Array).to_byte_array())
		f.store_buffer((arr[Mesh.ARRAY_TEX_UV2] as PackedVector2Array).to_byte_array())
		f.store_buffer(ix.to_byte_array())
	print("내보냄 ", ids.size())
	quit()
