extends "res://tests/visual/reel.gd"

# 건널목이 닫히고 차가 멈춘 모습

func _s_open() -> void:
	await _new({"seed": 31, "preset": "delta", "start_era": 3}, {"rail": 5, "truck": 5, "road": 3}, "day", 260)
	var eng: TycoonEngine = main.engine
	var shots: int = 0
	for _i: int in range(4000):
		await process_frame
		for v: Dictionary in eng.state["vehicles"]:
			if v["mode"] == "road" and int(v.get("gate", 0)) == 14:
				var p := Vector2i(roundi(v["x"]), roundi(v["y"]))
				print("LOG 건널목 ", p, " 닫힘 ", eng.shut)
				_cam(main.world_builder.grid_to_world(p.x, p.y), [0.7, 2.3, 4.0, 5.4][shots], 0.36, 7.5 if shots % 2 == 0 else 11.0)
				await process_frame
				await _open_curtain()
				await _shut()
				shots += 1
				v["gate"] = 15
				break
		if shots >= 4:
			return
