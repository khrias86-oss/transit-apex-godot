extends "res://tests/visual/ways_shot.gd"

# 연구소와 임원 화면


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(10):
		await process_frame
	var eng: TycoonEngine = main.engine
	eng.new_game({"seed": 77, "preset": "balanced", "width": 150, "height": 150, "start_era": 2, "ai_count": 1})
	eng.get_player()["cash"] = 9000000
	for p: Dictionary in (Ext.data(eng, "staff")["pool"] as Array).slice(0, 2):
		eng.dispatch({"type": "STAFF_HIRE", "person": int(p["id"])})
	eng.dispatch({"type": "LAB_START", "tech": Ext.MODULES["lab"].next_of(Ext.data(eng, "lab"), "service")})
	for _i: int in range(30):
		await process_frame
	main.hud.toggle_panel("biz")
	await _shot("front")
	RenderingServer.render_loop_enabled = false
	for page: String in ["lab", "staff"]:
		main.hud.open_business(page)
		await _shot(page)
		RenderingServer.render_loop_enabled = false
		var sc: ScrollContainer = main.hud._panel_body.get_parent()
		sc.scroll_vertical = 520
		await _shot(page + "2")
		RenderingServer.render_loop_enabled = false
	quit()
