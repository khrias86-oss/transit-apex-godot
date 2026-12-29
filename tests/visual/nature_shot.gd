extends "res://tests/visual/ways_shot.gd"

# 역 건물과 나무 가까이


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(10):
		await process_frame
	main.hud.visible = false
	main.hud.labels.visible = false
	main.camera_rig.lighting_mode = "day"
	var eras: Array = [1, 2, 3, 4]
	for era: int in eras:
		var eng: TycoonEngine = main.engine
		eng.new_game({"seed": 77, "preset": "balanced", "width": 150, "height": 150, "start_era": era, "ai_count": 0})
		eng.get_player()["cash"] = 90000000
		var a: Dictionary = eng.state["towns"][0]
		var b: Dictionary = eng.state["towns"][1]
		var ok: Dictionary = eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": Vector2i(a["x"], a["y"]), "to": Vector2i(b["x"], b["y"]), "count": 2})
		print("LOG line ", ok["ok"], ok.get("code", ""))
		eng.dispatch({"type": "SET_SPEED", "speed": 1})
		for _i: int in range(200):
			eng.step_tick()
		var st: Dictionary = {}
		for s: Dictionary in eng.state["stations"]:
			if s["kind"] == "rail":
				st = s
				break
		if not st.is_empty():
			var c: Vector3 = main.world_builder.grid_to_world(st["x"], st["y"])
			await _look(c, 0.8, 0.5, 20.0)
			await _shot("station%d" % era)
			RenderingServer.render_loop_enabled = false
		if era == 1:
			for t: Dictionary in eng.state["tiles"]:
				if t["terrain"] == "forest" and t["x"] > 20 and t["y"] > 20 and eng.tile_at(Vector2i(t["x"] + 1, t["y"] + 1))["terrain"] == "grass":
					var f: Vector3 = main.world_builder.grid_to_world(t["x"], t["y"])
					await _look(f, 0.8, 0.28, 11.0)
					await _shot("forest")
					RenderingServer.render_loop_enabled = false
					break
	quit()
