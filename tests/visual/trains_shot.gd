extends "res://tests/visual/ways_shot.gd"

# 여러 기관차가 실제 열차로 달리는 모습. 서로 다른 기관차마다 한 장씩


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(20):
		await process_frame
	for era: int in [1, 3, 4]:
		var eng: TycoonEngine = main.engine
		eng.new_game({"seed": 77, "width": 150, "height": 150, "start_era": era, "ai_count": 0})
		main.hud.visible = false
		eng.get_player()["cash"] = 900000000
		var specs: Array = GameData.get_available_vehicles("rail", era, "earth").filter(func(s: Dictionary) -> bool: return s["look"] in ["steam", "diesel", "electric"])
		var made: int = 0
		for p: Dictionary in AiSystem.rank_pairs(eng, "player", "rail"):
			if made < 8 and eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": p["a"], "to": p["b"], "spec_id": specs[made % specs.size()]["id"], "cars": [2, 5, 6, 3][made % 4], "count": 2})["ok"]:
				made += 1
		eng.dispatch({"type": "SET_SPEED", "speed": 1})
		for _i: int in range(900):
			await process_frame
		var done: Dictionary = {}
		for vid: String in main.vehicle_manager._seen.keys():
			var rec: Dictionary = main.vehicle_manager._seen[vid]
			if (rec["list"] as Array).is_empty() or not String(rec["list"][0][0]).contains("loco") and not String(rec["list"][0][0]).contains("tank"):
				continue
			var id: String = rec["list"][0][0]
			if done.has(id) or float(rec["speed"]) < 1.0:
				continue
			done[id] = true
			var rig: CameraRig3D = main.camera_rig
			for _i: int in range(50):
				rig.focus_world_pos(rec["at"], 13.0)
				await process_frame
			await _shot("%d_%s" % [era, id])
			print("LOG %s" % [rec["list"]])
			RenderingServer.render_loop_enabled = false
	quit()
