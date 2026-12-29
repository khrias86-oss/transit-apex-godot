extends "res://tests/visual/ways_shot.gd"

# 밭을 가까이, 중간, 멀리에서


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(20):
		await process_frame
	main.engine.new_game({"seed": 77, "width": 150, "height": 150, "start_era": 1, "ai_count": 0})
	main.hud.visible = false
	main.camera_rig.lighting_mode = "day"
	var eng: TycoonEngine = main.engine
	var best := Vector2i(75, 75)
	var top: int = -1
	for y: int in range(10, 140, 3):
		for x: int in range(10, 140, 3):
			var n: int = 0
			for d: Vector2i in [Vector2i(0, 0), Vector2i(2, 0), Vector2i(0, 2), Vector2i(-2, 0), Vector2i(0, -2)]:
				n += 1 if main.world_builder.terrain.has_method("is_field") and main.world_builder.terrain.is_field(x + d.x, y + d.y) else 0
			if n > top:
				top = n
				best = Vector2i(x, y)
	if only != "":
		best = Vector2i(int(only.get_slice("x", 0)), int(only.get_slice("x", 1)))
	for far: float in [11.0, 22.0, 50.0]:
		main.camera_rig.focus_world_pos(main.world_builder.grid_to_world(best.x, best.y), far)
		for _i: int in range(60):
			await process_frame
		await _shot("f%d" % int(far))
		RenderingServer.render_loop_enabled = false
	quit()
