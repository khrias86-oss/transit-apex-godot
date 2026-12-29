extends "res://tests/visual/ways_shot.gd"

# 거리 소품과 바다의 배


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(20):
		await process_frame
	for era: int in [1, 3]:
		var eng: TycoonEngine = main.engine
		eng.new_game({"seed": 23, "preset": "archipelago", "width": 150, "height": 150, "start_era": era, "ai_count": 0})
		main.hud.visible = false
		main.camera_rig.lighting_mode = "day"
		var big: Dictionary = (eng.state["towns"] as Array).reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return a if int(a["population"]) > int(b["population"]) else b)
		var spots: Array = [["street", main.world_builder.grid_to_world(big["x"], big["y"]), 9.0], ["block", main.world_builder.grid_to_world(big["x"] + 3, big["y"] + 2), 17.0]]
		for _i: int in range(40):
			await process_frame
		var n: int = 0
		for s: Dictionary in main.world_builder.wildlife._spots:
			if s["kind"] == "boat" and s["big"] and n < 2:
				n += 1
				spots.append(["sea%d" % n, (s["at"] as Vector3) + Vector3(cos(float(s["u"])), 0, sin(float(s["u"]))) * float(s["r"]), 16.0])
		for s: Array in spots:
			main.camera_rig.focus_world_pos(s[1], s[2])
			for _i: int in range(60):
				await process_frame
			await _shot("%d_%s" % [era, s[0]])
			RenderingServer.render_loop_enabled = false
	quit()
