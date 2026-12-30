extends "res://tests/visual/ride_shot.gd"

# 첫 화면 그림 넷째: 꾸미지 않은 실제 게임 화면. 가장 큰 도시의 항구를 높은 곳에서 본다


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	await _run(10)
	eng = main.engine
	eng.new_game({"seed": 31, "preset": "archipelago", "width": 150, "height": 150, "start_era": 4, "ai_count": 2})
	eng.get_player()["cash"] = 900000000
	main.hud.title.visible = false
	for mode: String in ["sea", "air", "rail", "road", "truck"]:
		var made: int = 0
		for p: Dictionary in AiSystem.rank_pairs(eng, "player", mode):
			if made < 5 and eng.dispatch({"type": "BUILD_LINE", "mode": "road" if mode == "truck" else mode, "from": p["a"], "to": p["b"], "count": 5, "double": mode == "rail"})["ok"]:
				made += 1
	eng.dispatch({"type": "SET_SPEED", "speed": 1})
	for _i: int in range(1500):
		eng.step_tick()
	eng.state["weather"] = "clear"
	main.world_builder.set_weather("clear") if main.world_builder.has_method("set_weather") else null
	main.camera_rig.sky.set_weather("clear")
	await _run(30)
	main.camera_rig.lighting_mode = "day"
	main.camera_rig._apply_lighting_preset("day")
	main.camera_rig.sky.set_time(9.2)
	main.hud.visible = false
	var best: Array = eng.state["towns"].duplicate()
	best.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["population"]) > int(b["population"]))
	var at: Vector3 = main.world_builder.grid_to_world(best[2]["x"], best[2]["y"])
	var tall: bool = root.get_visible_rect().size.y > root.get_visible_rect().size.x
	await _look(at + (Vector3(-6, 0, 6) if not tall else Vector3(6, 6, 4)), 0.5 + 1.57 * 2.0, 0.34, 84.0 if not tall else 96.0)
	await _run(200)
	await _shot("game")
	quit()
