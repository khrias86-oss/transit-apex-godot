extends "res://tests/visual/ui_walk.gd"

# 트럭이 짐에 맞는 적재함을 달고 다니는지, 화물 터미널이 어떤지 본다

func _walk() -> void:
	RenderingServer.render_loop_enabled = false
	for _i: int in range(10):
		await process_frame
	var eng: TycoonEngine = main.engine
	eng.get_player()["cash"] = 90000000
	var towns: Array = eng.state["towns"]
	var w: int = eng.state["width"]
	var a: Dictionary = towns[0]
	eng.dispatch({"type": "SET_SPEED", "speed": 0})
	var pairs: Array = AiSystem.rank_pairs(eng, "player", "road").filter(func(p: Dictionary) -> bool: return eng.tile_at(p["a"])["town_id"] == "" or eng.tile_at(p["b"])["town_id"] == "")
	var seen: Dictionary = {}
	for p: Dictionary in pairs:
		var q: Dictionary = LinePlanner.quote(eng, "player", {"mode": "road", "from": p["a"], "to": p["b"], "only": "freight"})
		if not q["valid"] or seen.size() >= 4:
			continue
		var key: String = str((q["cargo"] as Dictionary).keys())
		if seen.has(key):
			continue
		seen[key] = true
		print("LOG truck %s %s 월 %d " % [q["spec_id"], key, int(q["net"])], eng.dispatch({"type": "BUILD_LINE", "mode": "road", "from": p["a"], "to": p["b"], "spec_id": q["spec_id"], "count": 4})["message"])
	for _i: int in range(420):
		eng.step_tick()
	for _i: int in range(40):
		await process_frame
	main.hud.visible = false
	var rig: Node = main.camera_rig
	var n: int = 0
	for r: Dictionary in eng.state["routes"]:
		if r["owner_id"] != "player":
			continue
		n += 1
		var v: Dictionary = {}
		for x: Dictionary in eng.state["vehicles"]:
			if x["route_id"] == r["id"] and (v.is_empty() or (not (x["loads"] as Array).is_empty() and x["state"] != "loading")):
				v = x
		var st: Dictionary = eng._find_station(r["station_ids"][0])
		for pair: Array in [["move", main.vehicle_manager.position_of(v["id"]), 7.0], ["dock", main.world_builder.tile_center(st["x"], st["y"]), 13.0]]:
			rig._target_goal = pair[1]; rig.target_pos = pair[1]
			rig._target_dist = pair[2]; rig.distance = pair[2]; rig._target_pitch = 0.5; rig.pitch = 0.5; rig._target_yaw = 0.8; rig.yaw = 0.8
			for _i: int in range(30):
				await process_frame
			await _shot("%d_%s" % [n, pair[0]])
		var line: Array = []
		for dy: int in range(-6, 7):
			var row: String = ""
			for dx: int in range(-9, 10):
				var q := Vector2i(int(st["x"]) + dx, int(st["y"]) + dy)
				var tt: Dictionary = eng.tile_at(q) if main.world_builder.on_map(Vector2(q)) else {}
				row += "?" if tt.is_empty() else ("S" if tt["station_id"] != "" else ("#" if tt["road_owner"] != "" else ("i" if tt["industry_id"] != "" else ("~" if tt["terrain"] == "water" else "."))))
			line.append(row)
		if only.contains("map"):
			print("LOGMAP %d\n%s" % [n, "\n".join(line)])
			rig._target_pitch = 1.45; rig.pitch = 1.45; rig._target_dist = 40.0; rig.distance = 40.0; rig._target_yaw = 0.0; rig.yaw = 0.0
			for _i: int in range(30):
				await process_frame
			await _shot("map%d" % n)
			RenderingServer.render_loop_enabled = false
	quit()
