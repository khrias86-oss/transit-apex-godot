extends SceneTree

# 모든 모형을 거리별로 구워 assets/models에 넣는다: godot --headless --path . -s tools/bake_models.gd

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/models")
	var total: int = 0
	for id: String in ModelLib.names():
		var tris: Array = []
		for lod: int in range(3):
			var k: MeshKit = ModelLib.build(id, lod)
			tris.append(k.triangles())
			ResourceSaver.save(k.commit(), "res://assets/models/%s_lod%d.res" % [id, lod], ResourceSaver.FLAG_COMPRESS)
		total += 1
		print("%s %s" % [id, tris])
	ModelLib.write_index()
	print("모형 %d개" % total)
	quit()
