extends "res://tests/visual/ways_shot.gd"

const FRAMES: int = 3600

# 거리의 자동차, 고속도로와 터널을 지나는 차: 연속 화면과 숫자로 튐, 겹침을 잰다


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(10):
		await process_frame
	main.hud.visible = false
	main.hud.labels.visible = false
	main.camera_rig.lighting_mode = "day"
	var eng: TycoonEngine = main.engine
	eng.new_game({"seed": 47, "preset": "highland", "width": 150, "height": 150, "start_era": 3, "ai_count": 0})
	eng.get_player()["cash"] = 900000000
	var town: Dictionary = eng.state["towns"][0]
	var w: int = eng.state["width"]
	eng.dispatch({"type": "SET_SPEED", "speed": 1})
	await _look(main.world_builder.grid_to_world(town["x"], town["y"]), 0.5, 0.75, 22.0)
	var life: StreetLife = main.world_builder.streets
	var old: Dictionary = {}
	var jump: float = 0.0
	var turn: float = 0.0
	var close: int = 0
	var still: Dictionary = {}
	for f: int in range(FRAMES):
		await process_frame
		for id: String in life._towns:
			var cars: Array = life._towns[id]["cars"]
			for i: int in range(cars.size()):
				var a: Dictionary = cars[i]
				if not a.has("at"):
					continue
				var key: String = id + str(i)
				if old.has(key):
					var step: float = (a["at"] as Vector3).distance_to(old[key][0])
					if step > 0.2:
						print("LOG 튐 ", f, " ", key, " ", snappedf(step, 0.001), " ", a["tile"], a["in"], a["out"], " u=", snappedf(a["u"], 0.001), " 앞 ", old[key][2])
					if step > jump:
						jump = step
					turn = maxf(turn, (a["fwd"] as Vector3).angle_to(old[key][1]))
					still[key] = int(still.get(key, 0)) + 1 if step < 0.0005 else 0
				old[key] = [a["at"], a["fwd"], [a["tile"], a["in"], a["out"], a["u"]]]
				if f % 60 == 0:
					for j: int in range(i):
						if cars[j].has("at") and (cars[j]["at"] as Vector3).distance_to(a["at"]) < 0.55:
							close += 1
							print("LOG 겹침 ", f, " ", [a["tile"], a["in"], a["out"], snappedf(a["u"], 0.01), snappedf(a["v"], 0.1)], [cars[j]["tile"], cars[j]["in"], cars[j]["out"], snappedf(cars[j]["u"], 0.01), snappedf(cars[j]["v"], 0.1)])
		if f % 450 == 449:
			await _shot("street%d" % (f / 450))
			RenderingServer.render_loop_enabled = false
	var stuck: int = 0
	for k: String in still:
		if int(still[k]) > 1500:
			stuck += 1
	print("LOG 거리 차 %d대, 한 화면 최대 이동 %.3f, 최대 꺾임 %.1f도, 겹침 %d회(60번 잼), 오래 멈춘 차 %d" % [old.size(), jump, rad_to_deg(turn), close, stuck])
	if only == "street":
		quit()
		return
	# 굴이 있는 고속도로, 고속선로
	var towns: Array = eng.state["towns"]
	for mode: String in ["road", "rail"]:
		var rid: String = ""
		for i: int in range(towns.size()):
			for j: int in range(i + 1, towns.size()):
				if rid != "":
					break
				var cmd: Dictionary = {"type": "BUILD_LINE", "mode": mode, "fast": true, "way": "direct", "from": Vector2i(towns[i]["x"], towns[i]["y"]), "to": Vector2i(towns[j]["x"], towns[j]["y"]), "count": 1}
				var q: Dictionary = LinePlanner.quote(eng, "player", cmd)
				if q.get("ok", q.get("code", "") == "") and (q["tunnels"] as Array).size() > 2 and (q["tunnels"] as Array).size() < 14:
					var res: Dictionary = eng.dispatch(cmd)
					if res["ok"]:
						rid = res["route_id"]
		if rid == "":
			print("LOG 굴 노선 없음 ", mode)
			continue
		var path: Array = eng._find_route(rid)["path"]
		var mouth: int = -1
		for k: int in range(path.size()):
			var t: Dictionary = eng.tile_at(path[k])
			if t.get("tunnel", false) or t.get("rail_tunnel", false) or t.get("road_tunnel", false):
				mouth = k
				break
		var v: Dictionary = {}
		for x: Dictionary in eng.state["vehicles"]:
			if x["route_id"] == rid:
				v = x
		print("LOG %s 굴 입구 %d / %d %s" % [mode, mouth, path.size(), eng.tile_at(path[maxi(mouth, 0)]).keys()])
		for _t: int in range(60000):
			eng.step_tick()
			if absi(int(v["path_index"]) - mouth) <= 4 and v["state"] != "loading":
				break
		var at: Vector2i = path[maxi(mouth, 0)]
		var before: Vector2i = path[maxi(mouth - 1, 0)]
		var f := Vector2(before - at)
		await _look(main.world_builder.grid_to_world(at.x, at.y), atan2(f.x, f.y) + 0.6, 0.5, 20.0)
		for k: int in range(8):
			for _i: int in range(40):
				await process_frame
			await _shot("%s_%d" % [mode, k])
			RenderingServer.render_loop_enabled = false
	quit()
