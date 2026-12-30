extends "res://tests/visual/reel.gd"

# 순찰: 노선 위 여러 곳을 사람이 보는 거리에서 찍어 어색한 곳을 찾는다. SEED, ERA, PRESET 환경 변수

func _s_open() -> void:
	var cfg: Dictionary = {"seed": int(OS.get_environment("SEED")), "start_era": int(OS.get_environment("ERA"))}
	if OS.get_environment("PRESET") != "":
		cfg["preset"] = OS.get_environment("PRESET")
	await _new(cfg, {"rail": 5, "road": 3, "truck": 2}, "day", 260)
	var rng := RandomNumberGenerator.new()
	rng.seed = cfg["seed"]
	for i: int in range(8):
		var routes: Array = main.engine.state["routes"].filter(func(r: Dictionary) -> bool: return r["mode"] != "air")
		var r: Dictionary = routes[i % routes.size()]
		var path: Array = r["path"]
		var q: Vector2i = Vector2i(path[rng.randi_range(0, path.size() - 1)])
		_cam(main.world_builder.grid_to_world(q.x, q.y), rng.randf() * TAU, 0.5, rng.randf_range(12.0, 20.0))
		for _i: int in range(30):
			await process_frame
		print("LOG %d %s %s" % [i + 1, r["mode"], q])
		await _open_curtain()
		await _shut()
