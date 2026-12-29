extends "res://tests/visual/ui_walk.gd"

# 버스·배·비행기가 실제로 다니는지 본다

func _walk() -> void:
	RenderingServer.render_loop_enabled = false
	for _i: int in range(10):
		await process_frame
	var eng: TycoonEngine = main.engine
	eng.get_player()["cash"] = 90000000
	var towns: Array = eng.state["towns"]
	var w: int = eng.state["width"]
	var a: Dictionary = towns[0]
	print("LOG bus ", eng.dispatch({"type": "BUILD_LINE", "mode": "road", "from": Vector2i(int(a["roads"][3]) % w, int(a["roads"][3]) / w), "to": Vector2i(int(a["roads"][-1]) % w, int(a["roads"][-1]) / w), "count": 4}).get("message", ""))
	for mode: String in ["air", "sea"]:
		var done: bool = false
		for i: int in range(towns.size()):
			for j: int in range(i + 1, towns.size()):
				if done:
					continue
				var res: Dictionary = eng.dispatch({"type": "BUILD_LINE", "mode": mode, "from": Vector2i(towns[i]["x"], towns[i]["y"]), "to": Vector2i(towns[j]["x"], towns[j]["y"]), "count": 2})
				if res["ok"]:
					done = true
					print("LOG %s %s-%s %s" % [mode, towns[i]["name"], towns[j]["name"], res["message"]])
				elif i == 0 and j == 1:
					print("LOG %s 실패 %s" % [mode, res["message"]])
	eng.dispatch({"type": "SET_SPEED", "speed": 1})
	for _i: int in range(170):
		eng.step_tick()
	for _i: int in range(60):
		await process_frame
	main.hud.visible = false
	main.hud.labels.visible = false
	var rig: Node = main.camera_rig
	for mode: String in ["road", "air", "sea"]:
		for v: Dictionary in eng.state["vehicles"]:
			if v["mode"] != mode or v["owner_id"] != "player":
				continue
			var p: Vector3 = main.vehicle_manager.position_of(v["id"])
			var st: Dictionary = eng._find_station(eng._find_route(v["route_id"])["station_ids"][0])
			for pair: Array in [["move", p, {"road": 9.0, "air": 26.0, "sea": 34.0}[mode]], ["base", main.world_builder.tile_center(st["x"], st["y"]), 34.0 if mode != "road" else 14.0]]:
				rig._target_goal = pair[1]; rig.target_pos = pair[1]
				rig._target_dist = pair[2]; rig.distance = pair[2]; rig._target_pitch = 0.42; rig.pitch = 0.42; rig._target_yaw = 0.8; rig.yaw = 0.8
				for _i: int in range(40):
					await process_frame
				await _shot("%s_%s" % [mode, pair[0]])
				RenderingServer.render_loop_enabled = false
			break
	rig._apply_lighting_preset("night")
	var c: Vector3 = main.world_builder.grid_to_world(a["x"], a["y"])
	for s: Array in [["n1", 60.0, 0.5], ["n2", 20.0, 0.35]]:
		rig._target_goal = c; rig.target_pos = c; rig._target_dist = s[1]; rig.distance = s[1]; rig._target_pitch = s[2]; rig.pitch = s[2]
		for _i: int in range(20):
			await process_frame
		await _shot(s[0])
		RenderingServer.render_loop_enabled = false
	quit()
