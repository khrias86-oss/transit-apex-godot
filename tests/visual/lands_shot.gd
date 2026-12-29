extends "res://tests/visual/ui_walk.gd"

# 여덟 가지 땅을 한 장씩

func _walk() -> void:
	RenderingServer.render_loop_enabled = false
	for _i: int in range(10):
		await process_frame
	main.hud.visible = false
	main.hud.labels.visible = false
	for land: String in ["balanced", "archipelago", "highland", "desert", "arctic", "delta", "moon", "mars"]:
		var eng: TycoonEngine = main.engine
		eng.new_game({"seed": 77, "preset": land, "width": 150, "height": 150, "start_era": 5 if land in ["moon", "mars"] else 2, "ai_count": 0})
		eng.get_player()["cash"] = 90000000
		var a: Dictionary = eng.state["towns"][0]
		var near: Array = eng.state["towns"].slice(1)
		near.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return Vector2(x["x"], x["y"]).distance_to(Vector2(a["x"], a["y"])) < Vector2(y["x"], y["y"]).distance_to(Vector2(a["x"], a["y"])))
		var res: Dictionary = eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": Vector2i(a["x"], a["y"]), "to": Vector2i(near[0]["x"], near[0]["y"]), "count": 2})
		print("LOG %s %s" % [land, res.get("message", "")])
		eng.dispatch({"type": "SET_SPEED", "speed": 1})
		for _i: int in range(150):
			eng.step_tick()
		var rig: Node = main.camera_rig
		var c: Vector3 = main.world_builder.grid_to_world(a["x"], a["y"])
		rig._target_goal = c; rig.target_pos = c; rig._target_dist = 95.0; rig.distance = 95.0; rig._target_pitch = 0.40; rig.pitch = 0.40; rig._target_yaw = 0.7; rig.yaw = 0.7
		for _i: int in range(90):
			await process_frame
		await _shot(land)
		RenderingServer.render_loop_enabled = false
		if land == "moon":
			rig._target_pitch = 0.14; rig.pitch = 0.14; rig._target_dist = 60.0; rig.distance = 60.0
			for _i: int in range(40):
				await process_frame
			await _shot("earthrise")
			RenderingServer.render_loop_enabled = false
	quit()
