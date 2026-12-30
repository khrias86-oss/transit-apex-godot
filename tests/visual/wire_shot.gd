extends "res://tests/visual/reel.gd"

# 긴 노선의 끝에서도 전차선과 기둥이 보이는지

func _s_open() -> void:
	await _new({"seed": 77, "start_era": 3}, {}, "day", 1)
	var eng: TycoonEngine = main.engine
	eng.get_player()["cash"] = 900000000
	var far: Array = []
	for a: Dictionary in eng.state["towns"]:
		for b: Dictionary in eng.state["towns"]:
			far.append([Vector2(a["x"], a["y"]).distance_to(Vector2(b["x"], b["y"])), a, b])
	far.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	for p: Array in far:
		if eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": Vector2i(p[1]["x"], p[1]["y"]), "to": Vector2i(p[2]["x"], p[2]["y"]), "count": 2})["ok"]:
			break
	var path: Array = eng.state["routes"][-1]["path"]
	print("LOG 노선 길이 ", path.size())
	for _i: int in range(60):
		await process_frame
	var q: Vector2i = Vector2i(path[9])
	_cam(main.world_builder.grid_to_world(q.x, q.y), 0.9, 0.3, 14.0)
	for _i: int in range(60):
		await process_frame
	for m: Node in main.world_builder.tracks.find_children("zz*", "", true, false):
		print("LOG 기둥 ", m.multimesh.instance_count, " ", m.visibility_range_end, " ", m.position)
	print("LOG 시대 ", eng.state["era"], " ", eng.state["routes"][-1]["id"])
	await _open_curtain()
	await _shut()
