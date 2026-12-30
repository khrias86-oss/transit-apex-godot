extends "res://tests/visual/ui_walk.gd"

# 렌더러마다 밝기와 색을 견주는 장면: 역과 거리, 들판, 눈, 밤

func _walk() -> void:
	RenderingServer.render_loop_enabled = false  # --fixed-fps로만 쓴다
	for _i: int in range(10):
		await process_frame
	main.hud.visible = false
	main.hud.labels.visible = false
	var eng: TycoonEngine = main.engine
	for v: Array in [["town", "balanced", 34.0, 0.45, "day"], ["field", "balanced", 60.0, 0.6, "day"], ["snow", "arctic", 40.0, 0.45, "day"], ["dusk", "balanced", 50.0, 0.4, "sunset"], ["night", "balanced", 50.0, 0.5, "night"]]:
		if only != "" and not only.contains(v[0]):
			continue
		eng.new_game({"seed": 77, "preset": v[1], "width": 150, "height": 150, "start_era": 1, "ai_count": 0})
		for _i: int in range(20):
			eng.step_tick()
		eng.state["weather"] = "clear"
		eng.state["weather_until"] = 99999999
		eng.weather_changed.emit("clear")
		main.camera_rig.lighting_mode = v[4]
		main.camera_rig._apply_lighting_preset(v[4])
		var rig: Node = main.camera_rig
		var a: Dictionary = eng.state["towns"][0]
		var c: Vector3 = main.world_builder.grid_to_world(a["x"], a["y"])
		rig._target_goal = c; rig.target_pos = c; rig._target_dist = v[2]; rig.distance = v[2]; rig._target_pitch = v[3]; rig.pitch = v[3]; rig._target_yaw = 0.7; rig.yaw = 0.7
		for _i: int in range(60):
			await process_frame
		await _shot(v[0])
		RenderingServer.render_loop_enabled = false
	quit()
