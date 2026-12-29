extends "res://tests/visual/ways_shot.gd"

# 승강장에서 기다리는 사람들


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(10):
		await process_frame
	main.hud.visible = false
	main.hud.labels.visible = false
	main.camera_rig.lighting_mode = "day"
	var eng: TycoonEngine = main.engine
	eng.new_game({"seed": 77, "width": 150, "height": 150, "start_era": 1, "ai_count": 0})
	eng.get_player()["cash"] = 90000000
	for mode: String in ["rail", "road"]:
		for p: Dictionary in AiSystem.rank_pairs(eng, "player", mode):
			if eng.dispatch({"type": "BUILD_LINE", "mode": mode, "from": p["a"], "to": p["b"]})["ok"]:
				break
	for _i: int in range(700):
		eng.step_tick()
	for _i: int in range(420):
		await process_frame
	for st: Dictionary in eng.state["stations"].slice(0, 4):
		var c: Dictionary = main.world_builder.stations_view._crowd.get(st["id"], {})
		print("LOG %s 기다림 %.0f 보임 %.1f" % [st["kind"], float(st["waiting"].get("passengers", 0.0)), float(c.get("shown", -1.0))])
		await _look(main.world_builder.grid_to_world(st["x"], st["y"]) + Vector3(0, 0.5, 0), 4.2, 0.3, 9.0 if st["kind"] == "rail" else 5.0)
		await _shot(st["id"])
		RenderingServer.render_loop_enabled = false
	quit()
