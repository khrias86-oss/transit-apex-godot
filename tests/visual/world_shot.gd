extends "res://tests/visual/ui_walk.gd"

# 새 화면 계층 점검: 전체, 도시, 거리, 역, 산업, 노을, 밤

func _walk() -> void:
	RenderingServer.render_loop_enabled = false
	for _i: int in range(30):
		await process_frame
	var eng: TycoonEngine = main.engine
	eng.get_player()["cash"] = 90000000
	var a: Dictionary = eng.state["towns"][0]
	# 가장 가까운 도시까지 복선 철도, 시내버스, 산업까지 화물열차
	var near: Array = eng.state["towns"].slice(1)
	near.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return Vector2(x["x"], x["y"]).distance_to(Vector2(a["x"], a["y"])) < Vector2(y["x"], y["y"]).distance_to(Vector2(a["x"], a["y"])))
	var here := Vector2i(a["x"], a["y"])
	for k: int in range(2):
		print("LOG rail ", eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": here, "to": Vector2i(near[k]["x"], near[k]["y"]), "double": k == 0, "spec_id": ["rail_steam_1", "rail_diesel_1"][k], "count": 3}).get("message", ""))
	var w: int = eng.state["width"]
	var r0: int = a["roads"][0]
	var r1: int = a["roads"][-1]
	print("LOG bus ", eng.dispatch({"type": "BUILD_LINE", "mode": "road", "from": Vector2i(r0 % w, r0 / w), "to": Vector2i(r1 % w, r1 / w), "count": 4}).get("message", ""))
	for ind: Dictionary in eng.state["industries"]:
		if ind["kind"] == "coal_mine":
			var mill: Array = eng.state["industries"].filter(func(x: Dictionary) -> bool: return x["kind"] == "steel_mill")
			mill.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return Vector2(x["x"], x["y"]).distance_to(Vector2(ind["x"], ind["y"])) < Vector2(y["x"], y["y"]).distance_to(Vector2(ind["x"], ind["y"])))
			print("LOG coal ", eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": Vector2i(ind["x"], ind["y"]), "to": Vector2i(mill[0]["x"], mill[0]["y"]), "count": 2}).get("message", ""))
			break
	eng.dispatch({"type": "SET_SPEED", "speed": 1})
	for _i: int in range(500):
		eng.step_tick()
	for _i: int in range(120):
		await process_frame
	main.hud.visible = false
	main.hud.labels.visible = false
	var rig: Node = main.camera_rig
	var c: Vector3 = main.world_builder.grid_to_world(a["x"], a["y"])
	var train: Vector3 = c
	for v: Dictionary in eng.state["vehicles"]:
		if v["mode"] == "rail" and v["state"] == "moving":
			train = main.vehicle_manager.position_of(v["id"])
			break
	var st: Vector3 = c
	for s: Dictionary in eng.state["stations"]:
		if s["kind"] == "rail":
			st = main.world_builder.tile_center(s["x"], s["y"])
			break
	var shots: Array = [["wide", c, 260.0, 0.7, 0.5], ["city", c, 75.0, 0.55, 0.7], ["street", c, 16.0, 0.30, 0.9], ["station", st, 30.0, 0.42, 0.8], ["train", train, 15.0, 0.30, 0.6]]
	for light: String in ["day", "sunset", "night"]:
		rig._apply_lighting_preset(light)
		for s: Array in shots:
			if light != "day" and s[0] in ["wide", "train"]:
				continue
			rig._target_goal = s[1] + Vector3(0, 0.8, 0); rig.target_pos = rig._target_goal
			rig._target_dist = s[2]; rig.distance = s[2]; rig._target_pitch = s[3]; rig.pitch = s[3]; rig._target_yaw = s[4]; rig.yaw = s[4]
			for _i: int in range(60):
				await process_frame
			await _shot("%s_%s" % [light, s[0]])
			RenderingServer.render_loop_enabled = false
	quit()
