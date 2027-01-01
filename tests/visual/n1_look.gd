extends "res://tests/visual/ways_shot.gd"

func _walk() -> void:
	RenderingServer.render_loop_enabled = false
	for _i: int in range(10):
		await process_frame
	main.hud.visible = false
	main.hud.labels.visible = false
	main.camera_rig.lighting_mode = "day"
	var eng: TycoonEngine = main.engine
	eng.new_game({"seed": 47, "preset": "highland", "width": 150, "height": 150, "start_era": 1, "ai_count": 0})
	eng.get_player()["cash"] = 900000000
	var towns: Array = eng.state["towns"]
	var pairs: Array = []
	for i: int in range(towns.size()):
		for j: int in range(i + 1, towns.size()):
			pairs.append([Vector2(towns[i]["x"], towns[i]["y"]).distance_to(Vector2(towns[j]["x"], towns[j]["y"])), i, j])
	pairs.sort()
	var n: int = 0
	for p: Array in pairs:
		var ok: Dictionary = eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "way": "direct", "from": Vector2i(towns[p[1]]["x"], towns[p[1]]["y"]), "to": Vector2i(towns[p[2]]["x"], towns[p[2]]["y"]), "count": 4})
		n += 1 if ok["ok"] else 0
		if n >= 7:
			break
	for _i: int in range(60):
		eng.step_tick()
	for _i: int in range(20):
		await process_frame
	var wv: Node = main.world_builder.way_view
	var ps: Array = wv.get_portals()
	var opens: Dictionary = main.world_builder.terrain._open_saved
	print("LOG 노선 %d 입구 %d 깎은칸 %d" % [n, ps.size(), opens.size()])
	var k: int = 0
	var sorted: Array = ps.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return minf(absf(a["fwd"].x), absf(a["fwd"].z)) > minf(absf(b["fwd"].x), absf(b["fwd"].z)))
	for p: Dictionary in sorted.slice(0, 3):
		var f: Vector3 = p["fwd"]
		var best: Dictionary = {}
		for v: Dictionary in eng.state["vehicles"]:
			var r: Dictionary = eng._find_route(v["route_id"])
			for i: int in range(3, (r["path"] as Array).size() - 3):
				var c: Vector3 = main.world_builder.tile_center(int(r["path"][i].x), int(r["path"][i].y))
				if best.is_empty() and Vector2(c.x - p["at"].x, c.z - p["at"].z).length() < 3.0:
					v["path_index"] = i
					v["next"] = -1
					v["x"] = r["path"][i].x
					v["y"] = r["path"][i].y
					best = v
		print("LOG 각도 %d" % roundi(rad_to_deg(atan2(f.x, f.z))))
		await _look(p["at"], atan2(f.x, f.z) + 0.5, 0.75, 24.0)
		await _shot("diag%d" % k)
		RenderingServer.render_loop_enabled = false
		k += 1
	k = 0
	for idx: int in opens.keys().slice(0, 2):
		await _look(main.world_builder.tile_center(idx % 150, idx / 150) + Vector3(0, main.world_builder.road_y(eng.state["tiles"][idx]), 0), 0.6, 0.75, 26.0)
		await _shot("open%d" % k)
		RenderingServer.render_loop_enabled = false
		k += 1
	quit()
