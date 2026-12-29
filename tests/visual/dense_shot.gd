extends "res://tests/visual/ways_shot.gd"

# 고층 도시 안에서 확대했을 때 길과 차가 보이는지


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(20):
		await process_frame
	var eng: TycoonEngine = main.engine
	eng.new_game({"seed": 78, "width": 150, "height": 150, "start_era": 5, "ai_count": 0})
	main.hud.visible = false
	eng.get_player()["cash"] = 900000000
	var left: int = 3
	for p: Dictionary in AiSystem.rank_pairs(eng, "player", "road"):
		if left > 0 and eng.dispatch({"type": "BUILD_LINE", "mode": "road", "from": p["a"], "to": p["b"], "count": 4})["ok"]:
			left -= 1
	for _i: int in range(200):
		await process_frame
	var big: Dictionary = (eng.state["towns"] as Array).reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return a if int(a["population"]) > int(b["population"]) else b)
	var at: Vector3 = main.world_builder.grid_to_world(big["x"], big["y"])
	for far: float in [14.0, 22.0, 34.0, 60.0]:
		main.camera_rig.focus_world_pos(at, far)
		for _i: int in range(60):
			await process_frame
		await _shot("d%d" % int(far))
		RenderingServer.render_loop_enabled = false
	quit()
