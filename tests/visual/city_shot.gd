extends "res://tests/visual/ways_shot.gd"

# 도시 가까이: 1950년대와 2000년대 거리


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(10):
		await process_frame
	main.hud.visible = false
	main.hud.labels.visible = false
	main.camera_rig.lighting_mode = "day"
	for era: int in [1, 3]:
		var eng: TycoonEngine = main.engine
		eng.new_game({"seed": 77, "preset": "balanced", "width": 150, "height": 150, "start_era": era, "ai_count": 0})
		eng.get_player()["cash"] = 90000000
		var a: Dictionary = eng.state["towns"][0]
		var w: int = eng.state["width"]
		eng.dispatch({"type": "BUILD_LINE", "mode": "road", "from": Vector2i(int(a["roads"][0]) % w, int(a["roads"][0]) / w), "to": Vector2i(int(a["roads"][-1]) % w, int(a["roads"][-1]) / w), "count": 6})
		eng.dispatch({"type": "SET_SPEED", "speed": 1})
		for _i: int in range(120):
			eng.step_tick()
		var c: Vector3 = main.world_builder.grid_to_world(a["x"], a["y"])
		await _look(c, 0.7, 0.62, 34.0)
		await _shot("mid%d" % era)
		RenderingServer.render_loop_enabled = false
		await _look(c + Vector3(6, 0, 6), 0.3, 0.30, 14.0)
		await _shot("street%d" % era)
		RenderingServer.render_loop_enabled = false
	quit()
