extends "res://tests/visual/ways_shot.gd"

# 운전석: 그대로, 그리고 --light-cab(웹용 가벼운 재질)


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(10):
		await process_frame
	var eng: TycoonEngine = main.engine
	eng.new_game({"seed": 77, "preset": "balanced", "width": 150, "height": 150, "start_era": 1 if only.contains("old") else 3, "ai_count": 0})
	eng.get_player()["cash"] = 90000000
	var a: Dictionary = eng.state["towns"][0]
	var b: Dictionary = eng.state["towns"][1]
	var res: Dictionary = eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": Vector2i(a["x"], a["y"]), "to": Vector2i(b["x"], b["y"]), "count": 1})
	for _i: int in range(60):
		await process_frame
	main.camera_rig.lighting_mode = "day"
	main._start_driving(res["route_id"])
	for _i: int in range(240):
		await process_frame
	await _shot("cab")
	quit()
