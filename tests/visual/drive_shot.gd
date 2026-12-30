extends "res://tests/visual/ui_walk.gd"

# 운전석을 달리는 중에 몇 번 찍는다. 화면 비율(세로·가로)마다 앞이 잘 보이는지 본다.
# 실행: godot --path . --fixed-fps 30 -s tests/visual/drive_shot.gd -- --fresh --out=경로


func _walk() -> void:
	RenderingServer.render_loop_enabled = false  # --fixed-fps로만 쓴다
	for _i: int in range(60):
		await process_frame
	var pairs: Array = AiSystem.rank_pairs(main.engine, "player", "rail")
	var hud: HudController = main.hud
	await _press(hud._rail_btns["lines"])
	await _press(hud._panel_body.get_child(0))
	await _tap_tile(pairs[0]["a"])
	await _tap_tile(pairs[0]["b"])
	main._confirm_plan()
	for _i: int in range(60):
		main.engine.step_tick()
	hud.close_panel()
	main._start_driving(main.engine.state["routes"][0]["id"])
	for n: int in range(4):
		for _i: int in range(260):
			hud.drive_control.emit(1.0, 0.0)
			await process_frame
		await _shot("d%d" % n)
	quit()
