extends "res://tests/visual/ui_walk.gd"

# 함께 타기(모든 탈것), 역과 공장 카드, 경쟁사 자세한 정보, 붐비는 공항과 항구

var eng: TycoonEngine


func _run(n: int) -> void:
	for _i: int in range(n):
		if main.hud != null and main.hud.story != null:
			main.hud.story.visible = false
		await process_frame


func _look(p: Vector3, yaw: float, pitch: float, dist: float) -> void:
	var rig: Node = main.camera_rig
	rig._target_goal = p; rig.target_pos = p; rig._target_dist = dist; rig.distance = dist; rig._target_pitch = pitch; rig.pitch = pitch; rig._target_yaw = yaw; rig.yaw = yaw
	await _run(30)


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	await _run(10)
	eng = main.engine
	eng.new_game({"seed": 31, "preset": "archipelago", "width": 150, "height": 150, "start_era": 3, "ai_count": 2})
	eng.get_player()["cash"] = 900000000
	var hud: HudController = main.hud
	hud.title.visible = false
	for mode: String in ["sea", "air", "rail", "truck", "road"]:
		var made: int = 0
		for p: Dictionary in AiSystem.rank_pairs(eng, "player", mode):
			if made < 3 and eng.dispatch({"type": "BUILD_LINE", "mode": "road" if mode == "truck" else mode, "from": p["a"], "to": p["b"], "count": 4, "only": {"truck": "freight", "road": "pax"}.get(mode, "")})["ok"]:
				made += 1
		print("LOG ", mode, " ", made)
	eng.dispatch({"type": "SET_SPEED", "speed": 1})
	for _i: int in range(900):
		eng.step_tick()
	await _run(30)
	main.camera_rig.lighting_mode = "day"
	main.camera_rig._apply_lighting_preset("day")
	hud.visible = false
	for kind: String in ["air", "sea"]:
		var busy: Dictionary = {}
		for v: Dictionary in eng.state["vehicles"]:
			if v["mode"] == kind and v["owner_id"] == "player":
				for sid: String in eng._find_route(v["route_id"])["station_ids"]:
					busy[sid] = int(busy.get(sid, 0)) + 1
		var ids: Array = busy.keys()
		ids.sort_custom(func(a: String, b: String) -> bool: return busy[a] > busy[b])
		var st: Dictionary = eng._find_station(ids[0])
		await _look(main.world_builder.grid_to_world(st["x"], st["y"]), 0.6, 0.62, 48.0)
		for k: int in range(3):
			await _run(150)
			await _shot("a_%s%d" % [kind, k])
	hud.visible = true
	for kind: String in ["rail", "road", "truck", "sea", "air"]:
		for v: Dictionary in eng.state["vehicles"]:
			var is_truck: bool = FleetView.TRUCKS.has(v["spec_id"])
			if v["state"] == "moving" and v["owner_id"] == "player" and float(v["v"]) > 0.02 and ((kind == "truck") == is_truck) and v["mode"] == ("road" if kind == "truck" else kind):
				main._start_ride(v["id"])
				for k: int in range(4):
					await _run(25)
					await _shot("b_%s%d" % [kind, k])
					main.ride.next_view()
					hud.set_ride_view(RideAlong.VIEWS[main.ride.view])
				break
	main._next_ride()
	await _run(5)
	main._stop_ride()
	await _run(10)
	var own: Array = (eng.state["stations"] as Array).filter(func(s: Dictionary) -> bool: return s["owner_id"] == "player" and int(s["rating"]) > 20)
	main._show_station(own[0]["id"])
	await _run(6)
	await _shot("c_station")
	for i: Dictionary in eng.state["industries"]:
		if not (i["accepts"] as Array).is_empty():
			eng.dispatch({"type": "INVEST_INDUSTRY", "industry_id": i["id"], "step": 25})
			main._show_plant(i["id"])
			await _run(6)
			await _shot("c_plant")
			break
	for i: Dictionary in eng.state["industries"]:
		if PlantTech.MINED.has(i["kind"]):
			main._show_plant(i["id"])
			await _run(6)
			await _shot("c_mine")
			break
	main._cancel_tool()
	hud.toggle_panel("world")
	hud.pick_page("world_page", "info")
	hud.info_firm = "ai_1"
	hud.pick_page("info_page", "firms")
	await _run(6)
	await _shot("d_firm0")
	for k: int in range(3):
		hud._panel_scroll.scroll_vertical += 360
		await _run(4)
		await _shot("d_firm%d" % (k + 1))
	quit()
