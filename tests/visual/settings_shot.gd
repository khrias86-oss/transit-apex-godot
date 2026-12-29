extends "res://tests/visual/ways_shot.gd"

# 설정 화면: 보통, 큰 글자, 색 구분, 영어


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(20):
		await process_frame
	var hud: HudController = main.hud
	hud.open_title("settings")
	for step: Array in [["plain", "", 0], ["big", "size", 2], ["safe", "safe", true], ["english", "lang", "en"]]:
		if step[1] != "":
			hud.set_option(step[1], step[2])
		for _i: int in range(12):
			await process_frame
		await _shot(step[0])
		RenderingServer.render_loop_enabled = false
	hud.title.close()
	hud.toggle_panel("company")
	for _i: int in range(12):
		await process_frame
	await _shot("panel_big")
	quit()
