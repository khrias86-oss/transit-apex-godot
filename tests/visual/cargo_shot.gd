extends "res://tests/visual/ways_shot.gd"

# 화물차와 화물열차가 싣고 내리는 모습: 역에서 빈 차, 달리는 실은 차, 배


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(20):
		await process_frame
	var eng: TycoonEngine = main.engine
	eng.new_game({"seed": 77, "width": 150, "height": 150, "start_era": 2, "ai_count": 0})
	main.hud.visible = false
	eng.get_player()["cash"] = 900000000
	for mode: String in ["rail", "road", "sea"]:
		var specs: Array = GameData.get_available_vehicles(mode, 2, "earth").filter(func(s: Dictionary) -> bool: return s.get("carries", "") != "pax" and not String(s["id"]).begins_with("bus"))
		var made: int = 0
		for p: Dictionary in AiSystem.rank_pairs(eng, "player", mode):
			if p.get("cargo", "") == "passengers" and mode != "sea":
				continue
			if made < 6 and eng.dispatch({"type": "BUILD_LINE", "mode": mode, "from": p["a"], "to": p["b"], "spec_id": specs[made % specs.size()]["id"], "cars": 5, "count": 2})["ok"]:
				made += 1
		print("LOG %s %d" % [mode, made])
	eng.dispatch({"type": "SET_SPEED", "speed": 1})
	for _i: int in range(1500):
		await process_frame
	var fleet: FleetView = main.vehicle_manager
	var done: Dictionary = {}
	for _round: int in range(24):
		for vid: String in fleet._seen.keys():
			var rec: Dictionary = fleet._seen[vid]
			var v: Dictionary = eng.state["vehicles"].filter(func(x: Dictionary) -> bool: return x["id"] == vid)[0]
			if (rec.get("piles", []) as Array).is_empty():
				continue
			var what: Array = (rec["piles"] as Array).filter(func(p: Array) -> bool: return p[0] != "").map(func(p: Array) -> String: return p[0])
			var tag: String = "%s_%s_%s" % [v["mode"], "빈차" if what.is_empty() else what[0], v["state"]]
			if done.has(tag) or done.size() >= 14 or (v["loads"] as Array).any(func(b: Dictionary) -> bool: return b["cargo"] == "passengers"):
				continue
			done[tag] = true
			var rig: CameraRig3D = main.camera_rig
			eng.state["speed"] = 0
			for _i: int in range(40):
				rig.focus_world_pos(rec["at"], 15.0 if v["mode"] != "sea" else 30.0)
				await process_frame
			await _shot("%02d_%s" % [done.size(), v["mode"]])
			print("LOG %02d %s %s" % [done.size(), tag, rec["piles"]])
			RenderingServer.render_loop_enabled = false
			eng.state["speed"] = 1
		for _i: int in range(60):
			await process_frame
	quit()
