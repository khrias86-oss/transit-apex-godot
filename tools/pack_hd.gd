extends SceneTree

# 큰 화면 웹판에서만 더 받는 정밀 모형 묶음: godot --headless --path . -s tools/pack_hd.gd -- <결과.pck>

func _initialize() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var p := PCKPacker.new()
	p.pck_start(out)
	var n: int = 0
	for f: String in DirAccess.get_files_at("res://assets/models"):
		if f.ends_with("_lod0.res"):
			p.add_file("res://assets/models/" + f, "res://assets/models/" + f)
			n += 1
	p.flush()
	print("정밀 모형 %d개" % n)
	quit()
