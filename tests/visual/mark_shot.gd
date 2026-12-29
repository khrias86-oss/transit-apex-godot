extends "res://tests/visual/ways_shot.gd"

# 도시마다 다른 명물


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
		for _i: int in range(40):
			await process_frame
		for i: int in range(4):
			var a: Dictionary = eng.state["towns"][i]
			await _look(main.world_builder.grid_to_world(a["x"], a["y"]), 0.7 + i * 0.5, 0.6, 38.0)
			await _shot("e%d_%d" % [era, i])
			RenderingServer.render_loop_enabled = false
	quit()
