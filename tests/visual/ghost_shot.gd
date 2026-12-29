extends "res://tests/visual/ways_shot.gd"

# 물러나는 열차가 스르르 사라지는지


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(20):
		await process_frame
	var eng: TycoonEngine = main.engine
	eng.new_game({"seed": 77, "width": 150, "height": 150, "start_era": 1, "ai_count": 0})
	main.hud.visible = false
	eng.get_player()["cash"] = 900000000
	var left: int = 7
	for p: Dictionary in AiSystem.rank_pairs(eng, "player", "rail"):
		if left > 0 and eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": p["a"], "to": p["b"]})["ok"]:
			left -= 1
	var fv: FleetView = main.vehicle_manager
	eng.dispatch({"type": "SET_SPEED", "speed": 1})
	var cam: Camera3D = main.camera_rig.camera
	for f: int in range(6000):
		await process_frame
		for vid: String in fv._seen:
			var rec: Dictionary = fv._seen[vid]
			var show: float = float(rec.get("shown", 1.0))
			if show > 0.3 and show < 0.75 and rec.has("at"):
				eng.dispatch({"type": "SET_SPEED", "speed": 0})
				main.camera_rig.focus_world_pos(rec["at"], 26.0)
				main.camera_rig.set_process(true)
				for _i: int in range(60):
					rec["shown"] = 0.5
					await process_frame
				rec["shown"] = 0.5
				await _shot("ghost")
				quit()
				return
	print("LOG 없음 ", cam.global_position)
	quit()
