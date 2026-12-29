extends "res://tests/visual/ui_walk.gd"

# 땅마다 다른 동네를 가까이서 한 장씩

func _walk() -> void:
	RenderingServer.render_loop_enabled = false  # --fixed-fps로만 쓴다
	for _i: int in range(10):
		await process_frame
	main.hud.visible = false
	main.hud.labels.visible = false
	for land: String in ["desert", "arctic", "delta", "moon", "mars"]:
		var eng: TycoonEngine = main.engine
		eng.new_game({"seed": 77, "preset": land, "width": 150, "height": 150, "start_era": 5 if land in ["moon", "mars"] else 1, "ai_count": 0})
		for _i: int in range(20):
			eng.step_tick()
		var rig: Node = main.camera_rig
		var a: Dictionary = eng.state["towns"][0]
		var c: Vector3 = main.world_builder.grid_to_world(a["x"], a["y"])
		rig._target_goal = c; rig.target_pos = c; rig._target_dist = 38.0; rig.distance = 38.0; rig._target_pitch = 0.42; rig.pitch = 0.42; rig._target_yaw = 0.7; rig.yaw = 0.7
		for _i: int in range(90):
			await process_frame
		await _shot(land)
		RenderingServer.render_loop_enabled = false
	quit()
