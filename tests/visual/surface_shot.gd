extends "res://tests/visual/ways_shot.gd"

# 표면과 빛: 1950년과 2000년 도시, 달리는 열차를 낮·저녁·밤에 가까이서 본다


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(10):
		await process_frame
	main.hud.visible = false
	main.hud.labels.visible = false
	var eng: TycoonEngine = main.engine
	for era: int in [1, 3]:
		eng.new_game({"seed": 77 + era, "preset": "balanced", "width": 150, "height": 150, "start_era": era, "ai_count": 0})
		eng.get_player()["cash"] = 9000000
		for p: Dictionary in AiSystem.rank_pairs(eng, "player", "rail").slice(0, 2):
			eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": p["a"], "to": p["b"]})
		for _i: int in range(700):
			eng.step_tick()
		main.hud._modal.visible = false
		main.hud.story.visible = false
		for _i: int in range(60):
			await process_frame
		var a: Dictionary = eng.state["towns"][0]
		var at: Vector3 = main.world_builder.grid_to_world(a["x"], a["y"])
		var v: Dictionary = eng.state["vehicles"][0]
		eng.state["speed"] = 0
		for mode: String in ["day", "night"]:
			main.camera_rig.lighting_mode = mode
			main.camera_rig._apply_lighting_preset(mode)
			await _look(at, 2.6, 0.45, 19.0)
			await _shot("%d_%s_town" % [era, mode])
			await _look(at, 2.2, 0.16, 9.0)
			await _shot("%d_%s_street" % [era, mode])
			var t: Vector3 = main.vehicle_manager.position_of(v["id"])
			await _look(t, 0.9, 0.36, 9.0)
			await _shot("%d_%s_train" % [era, mode])
	quit()
