extends "res://tests/visual/ways_shot.gd"

# 들판의 시골 풍경


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(10):
		await process_frame
	main.hud.visible = false
	main.hud.labels.visible = false
	main.camera_rig.lighting_mode = "day"
	var eng: TycoonEngine = main.engine
	eng.new_game({"seed": 77, "width": 150, "height": 150, "start_era": 1, "ai_count": 0})
	for _i: int in range(60):
		await process_frame
	var wb: WorldBuilder3D = main.world_builder
	var got: Dictionary = {}
	var n: int = 0
	for y: int in range(5, 145):
		for x: int in range(5, 145):
			var id: String = wb._country_at(x, y, eng.tile_at(Vector2i(x, y)))
			if id != "":
				n += 1
				if not got.has(id):
					got[id] = Vector2i(x, y)
	print("LOG 시골 풍경 %d곳 %s" % [n, got.keys()])
	for id: String in got:
		await _look(wb.grid_to_world(got[id].x, got[id].y), 0.7, 0.5, 14.0)
		await _shot(id)
		RenderingServer.render_loop_enabled = false
	await _look(wb.grid_to_world(75, 75), 0.7, 0.6, 90.0)
	await _shot("zz")
	quit()
