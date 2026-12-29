extends "res://tests/visual/ways_shot.gd"

# 역 앞 광장과 선로 끝의 소품, 2035년 도시, 사막과 삼각주를 가까이서


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(20):
		await process_frame
	main.hud.visible = false
	main.hud.labels.visible = false
	main.camera_rig.lighting_mode = "day"
	var eng: TycoonEngine = main.engine
	for e: Array in [["st1", "balanced", 1], ["st2", "highland", 3], ["city5", "balanced", 5], ["dry", "desert", 2], ["wet", "delta", 2]]:
		if only != "" and not only.split(",").has(e[0]):
			continue
		eng.new_game({"seed": 77, "preset": e[1], "width": 150, "height": 150, "start_era": e[2], "ai_count": 0})
		eng.get_player()["cash"] = 900000000
		var p: Dictionary = {}
		for q: Dictionary in AiSystem.rank_pairs(eng, "player", "rail"):
			if eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": q["a"], "to": q["b"], "count": 2})["ok"]:
				p = q
				break
		eng.dispatch({"type": "SET_SPEED", "speed": 1})
		for _i: int in range(200):
			eng.step_tick()
		var st: Dictionary = eng.state["stations"][0]
		var c: Vector3 = main.world_builder.tile_center(st["x"], st["y"])
		match String(e[0]):
			"st1", "st2":
				var yaw: float = (0.0 if main.world_builder.stations_view.axis_of(st) == "v" else PI * 0.5) + PI * 0.5
				await _look(c, yaw - 0.35, 0.55, 26.0)
				await _shot(e[0])
				RenderingServer.render_loop_enabled = false
				await _look(c, yaw + PI + 0.3, 0.5, 24.0)
				await _shot(String(e[0]) + "_back")
			"city5":
				var t: Dictionary = eng.state["towns"][0]
				c = main.world_builder.tile_center(t["x"], t["y"])
				await _look(c, 0.7, 0.42, 75.0)
				await _shot("city5")
				RenderingServer.render_loop_enabled = false
				await _look(c + Vector3(8, 0, 8), 0.4, 0.5, 26.0)
				await _shot("city5_near")
			_:
				var n: int = 0
				for y: int in range(20, 130):
					for x: int in range(20, 130):
						var id: String = main.world_builder._country_at(x, y, eng.tile_at(Vector2i(x, y)))
						if n < 2 and id in ["oasis_a", "rice_field_a"]:
							n += 1
							await _look(main.world_builder.tile_center(x, y), 0.6, 0.42, 30.0)
							await _shot("%s%d" % [e[0], n])
							RenderingServer.render_loop_enabled = false
		RenderingServer.render_loop_enabled = false
	quit()
