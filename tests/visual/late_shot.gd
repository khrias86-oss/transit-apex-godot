extends "res://tests/visual/ways_shot.gd"

# 후반 대도시: 낮, 해질녘, 밤과 거리 눈높이


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(10):
		await process_frame
	main.hud.visible = false
	main.hud.labels.visible = false
	var eng: TycoonEngine = main.engine
	eng.new_game({"seed": 78, "preset": "balanced", "width": 150, "height": 150, "start_era": 4, "ai_count": 0})
	for _i: int in range(60):
		await process_frame
	var a: Dictionary = eng.state["towns"][0]
	var at: Vector3 = main.world_builder.grid_to_world(a["x"], a["y"])
	for mode: String in ["day", "sunset", "night"]:
		main.camera_rig.lighting_mode = mode
		main.camera_rig._apply_lighting_preset(mode)
		for v: Array in [["far", 70.0, 0.75], ["near", 26.0, 0.5], ["street", 16.0, 0.3]]:
			await _look(at, 2.6, v[2], v[1])
			await _shot("%s_%s" % [mode, v[0]])
			RenderingServer.render_loop_enabled = false
	quit()
