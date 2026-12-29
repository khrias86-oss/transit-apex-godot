extends "res://tests/visual/ways_shot.gd"

# 갈매기, 배, 가축, 열기구, 도는 풍차


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(10):
		await process_frame
	main.hud.visible = false
	main.hud.labels.visible = false
	main.camera_rig.lighting_mode = "day"
	main.engine.new_game({"seed": 77, "width": 150, "height": 150, "start_era": 1, "ai_count": 0})
	for _i: int in range(60):
		await process_frame
	var count: Dictionary = {}
	for s: Dictionary in main.world_builder.wildlife._spots:
		count[s["kind"]] = int(count.get(s["kind"], 0)) + 1
	print("LOG 생물 ", count)
	var done: Dictionary = {}
	for s: Dictionary in main.world_builder.wildlife._spots:
		if not done.has(s["kind"]):
			done[s["kind"]] = true
			await _look(s["at"] + Vector3(0, 1.5 if s["kind"] == "gulls" else 0.3, 0), 0.8, 0.35, {"gulls": 14.0, "boat": 11.0, "graze": 7.0, "balloon": 16.0}[s["kind"]])
			await _shot(s["kind"])
			RenderingServer.render_loop_enabled = false
	for y: int in range(150):
		for x: int in range(150):
			if not done.has("windmill") and main.world_builder._country_at(x, y, main.engine.tile_at(Vector2i(x, y))) == "windmill_a":
				done["windmill"] = true
				await _look(main.world_builder.grid_to_world(x, y) + Vector3(0, 1.5, 0), 2.6, 0.25, 11.0)
				await _shot("mill")
				RenderingServer.render_loop_enabled = false
	quit()
