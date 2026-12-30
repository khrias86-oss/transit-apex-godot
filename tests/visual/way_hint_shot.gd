extends "res://tests/visual/ui_walk.gd"

# 목표 줄을 눌렀을 때: 핀 두 개와 안내

func _walk() -> void:
	RenderingServer.render_loop_enabled = false  # --fixed-fps로만 쓴다
	for _i: int in range(10):
		await process_frame
	main._new_game(Campaign.config_of(Campaign.find("m02")))
	while main.hud.story.visible:
		main.hud.story.advance()
		await process_frame
	for _i: int in range(40):
		await process_frame
	print("LOG view ", root.get_visible_rect().size)
	await _shot("goal")
	RenderingServer.render_loop_enabled = false
	main._show_way("cargo", "steel")
	for _i: int in range(80):
		await process_frame
	await _shot("pins")
	RenderingServer.render_loop_enabled = false
	main._show_way("cargo", "coal")
	for _i: int in range(80):
		await process_frame
	print("LOG cam ", main.camera_rig._target_dist, main.camera_rig._target_pos if "_target_pos" in main.camera_rig else "")
	await _shot("coal")
	quit()
