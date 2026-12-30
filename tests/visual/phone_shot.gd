extends "res://tests/visual/ui_walk.gd"

# 실제 아이폰 사진(2026-12-30)과 견주는 장면: 둘째 임무, 세로 화면, 위에서 내려다보기

func _walk() -> void:
	RenderingServer.render_loop_enabled = false  # --fixed-fps로만 쓴다
	for _i: int in range(10):
		await process_frame
	var eng: TycoonEngine = main.engine
	eng.new_game({"seed": 1951, "preset": "balanced", "width": 150, "height": 150, "start_era": 1, "ai_count": 0})
	main.hud.visible = false
	main.hud.labels.visible = false
	for _i: int in range(20):
		eng.step_tick()
	var rig: Node = main.camera_rig
	var a: Dictionary = eng.state["industries"].filter(func(i: Dictionary) -> bool: return i["kind"] in ["quarry", "cement_plant"])[0]
	var c: Vector3 = main.world_builder.grid_to_world(a["x"], a["y"])
	for d: float in [88.0, 60.0]:
		rig._target_goal = c; rig.target_pos = c; rig._target_dist = d; rig.distance = d; rig._target_pitch = 0.95; rig.pitch = 0.95
		for _i: int in range(60):
			await process_frame
		await _shot("p%d" % int(d))
		RenderingServer.render_loop_enabled = false
	quit()
