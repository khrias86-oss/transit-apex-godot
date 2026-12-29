extends "res://tests/visual/ui_walk.gd"

# 움직임 점검: 한 대를 따라가며 짧은 간격으로 연속 화면을 찍는다. --only=truck,train,plane,ship


func _walk() -> void:
	RenderingServer.render_loop_enabled = false
	for _i: int in range(10):
		await process_frame
	var eng: TycoonEngine = main.engine
	eng.get_player()["cash"] = 90000000
	var rig: Node = main.camera_rig
	for kind: String in only.split(","):
		var mode: String = {"truck": "road", "train": "rail", "plane": "air", "ship": "sea"}[kind]
		var rid: String = ""
		for p: Dictionary in AiSystem.rank_pairs(eng, "player", mode):
			var o: Dictionary = {"type": "BUILD_LINE", "mode": mode, "from": p["a"], "to": p["b"], "count": 1}
			if kind == "train":
				o["spec_id"] = "rail_steam_1"
			var res: Dictionary = eng.dispatch(o)
			if res["ok"]:
				rid = res["route_id"]
				break
		if rid == "":
			print("LOG 노선 없음 ", kind)
			continue
		var v: Dictionary = {}
		for x: Dictionary in eng.state["vehicles"]:
			if x["route_id"] == rid:
				v = x
		var route: Dictionary = eng._find_route(rid)
		var last: int = (route["path"] as Array).size() - 1
		# 반대편 끝에 거의 다다를 때까지 보낸다
		for _t: int in range(60000):
			eng.step_tick()
			if int(v["path_index"]) >= last - (4 if mode != "air" else 9):
				break
		eng.dispatch({"type": "SET_SPEED", "speed": 1})
		main.hud.visible = false
		rig.lighting_mode = "day"
		rig._apply_lighting_preset("day")
		for k: int in range(16):
			for _i: int in range(27):
				await process_frame
				var at: Vector3 = main.vehicle_manager.position_of(v["id"])
				if at != Vector3.INF:
					var d: float = {"road": 9.0, "rail": 24.0, "air": 26.0, "sea": 26.0}[mode]
					rig._target_goal = at; rig.target_pos = at; rig._target_dist = d; rig.distance = d
					rig._target_pitch = 0.75; rig.pitch = 0.75; rig._target_yaw = 0.6; rig.yaw = 0.6
			RenderingServer.render_loop_enabled = true
			for _i: int in range(3):
				await process_frame
			root.get_texture().get_image().save_png("%s_%s_%02d.png" % [out, kind, k])
			RenderingServer.render_loop_enabled = false
			print("LOG %s %02d %s i=%d dir=%d" % [kind, k, v["state"], int(v["path_index"]), int(v["direction"])])
	quit()
