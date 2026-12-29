extends "res://tests/visual/ui_walk.gd"

# 땅만 본다: 높은 곳, 중간, 가까이


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(40):
		await process_frame
	main.hud._modal.visible = false
	main.hud.visible = false
	var town: Dictionary = main.engine.state["towns"][0]
	for z: Array in [["far", 150.0], ["mid", 70.0], ["near", 26.0]]:
		main.camera_rig.focus_world_pos(main.world_builder.grid_to_world(int(town["x"]) + 7, int(town["y"]) + 6), z[1])
		for _i: int in range(60):
			await process_frame
		await _shot(z[0])
	quit()
