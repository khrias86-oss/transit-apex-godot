extends "res://tests/visual/ui_walk.gd"

# 1975년 항구와 공항, 도시 정류장을 가까이서 본다


func _walk() -> void:
	RenderingServer.render_loop_enabled = false
	for _i: int in range(10):
		await process_frame
	main._new_game({"seed": 808, "preset": "archipelago", "start_era": 3 if only.contains("e3") else 1, "ai_count": 0, "mission": ""})
	main.hud.story.visible = false
	var eng: TycoonEngine = main.engine
	eng.get_player()["cash"] = 90000000
	var spots: Dictionary = {}
	for mode: String in ["sea", "air", "road"]:
		var list: Array = AiSystem.rank_pairs(eng, "player", mode)
		if mode == "road":
			var t: Dictionary = eng.state["towns"][0]
			list = [{"a": Vector2i(t["x"] - 2, t["y"]), "b": Vector2i(t["x"] + 2, t["y"])}]
		for p: Dictionary in list:
			var res: Dictionary = eng.dispatch({"type": "BUILD_LINE", "mode": mode, "from": p["a"], "to": p["b"], "count": 3})
			if res["ok"]:
				spots[mode] = eng._find_station(res["station_ids"][0])
				break
	for _t: int in range(260):
		eng.step_tick()
	main.hud.visible = false
	var rig: Node = main.camera_rig
	rig.lighting_mode = "day"
	rig._apply_lighting_preset("day")
	for mode: String in spots:
		var c: Vector3 = main.world_builder.tile_center(spots[mode]["x"], spots[mode]["y"])
		var d: float = {"sea": 24.0, "air": 34.0, "road": 8.0}[mode]
		rig._target_goal = c; rig.target_pos = c; rig._target_dist = d; rig.distance = d; rig._target_pitch = 0.5; rig.pitch = 0.5; rig._target_yaw = 0.7; rig.yaw = 0.7
		for _i: int in range(50):
			await process_frame
		RenderingServer.render_loop_enabled = true
		for _i: int in range(4):
			await process_frame
		root.get_texture().get_image().save_png("%s_%s.png" % [out, mode])
		RenderingServer.render_loop_enabled = false
	quit()
