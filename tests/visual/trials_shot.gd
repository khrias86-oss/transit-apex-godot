extends "res://tests/visual/ways_shot.gd"

# 도전 과제 화면


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(20):
		await process_frame
	main.hud.open_title("trials")
	await _shot("list")
	quit()
