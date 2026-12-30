extends "res://tests/visual/ui_walk.gd"

# 메뉴의 모든 갈래와, 두 손가락 축소·목록 끌기를 실제 입력으로 확인하며 찍는다


func _finger(i: int, at: Vector2, down: bool) -> void:
	var t := InputEventScreenTouch.new()
	t.index = i
	t.position = root.get_screen_transform() * at
	t.pressed = down
	Input.parse_input_event(t)
	Input.flush_buffered_events()


func _slide(i: int, a: Vector2, b: Vector2) -> void:
	var d := InputEventScreenDrag.new()
	d.index = i
	d.position = root.get_screen_transform() * b
	d.relative = root.get_screen_transform().get_scale() * (b - a)
	Input.parse_input_event(d)
	Input.flush_buffered_events()


func _walk() -> void:
	RenderingServer.render_loop_enabled = false  # --fixed-fps로만 쓴다
	for _i: int in range(60):
		await process_frame
	var hud: HudController = main.hud
	var s: Vector2 = root.get_visible_rect().size
	# 손가락 하나는 위 막대, 하나는 아래 메뉴 위에서 시작해 가운데로 모은다
	var a := Vector2(s.x * 0.3, 24.0)
	var b := Vector2(s.x * 0.6, s.y - 34.0) if s.y > s.x else Vector2(s.x - 34.0, s.y * 0.5)
	var before: float = main.camera_rig._target_dist
	_finger(0, a, true)
	await process_frame
	_finger(1, b, true)
	await process_frame
	for i: int in range(10):
		var na: Vector2 = a.lerp(s * 0.5, 0.08)
		var nb: Vector2 = b.lerp(s * 0.5, 0.08)
		_slide(0, a, na)
		_slide(1, b, nb)
		a = na
		b = nb
		await process_frame
	for _i: int in range(12):
		await process_frame
	await _shot("00_pinching")
	_finger(0, a, false)
	_finger(1, b, false)
	await process_frame
	print("LOG 축소 %.0f → %.0f, 열린 창 '%s'" % [before, main.camera_rig._target_dist, hud.open_tab])
	main.camera_rig._zoom_by(40.0)
	for _i: int in range(110):
		await process_frame
	await _shot("01_far")
	main.camera_rig._target_dist = before
	main.camera_rig._target_pitch = main.camera_rig._lean(before)
	main.engine.get_player()["cash"] = 3000000
	for k: String in ["rail", "road"]:
		for p: Dictionary in AiSystem.rank_pairs(main.engine, "player", k).slice(0, 2):
			main.engine.dispatch({"type": "BUILD_LINE", "mode": k, "from": p["a"], "to": p["b"]})
	for _i: int in range(1500):
		main.engine.step_tick()
	if not (main.engine.state["active_dilemma"] as Dictionary).is_empty():
		main.engine.dispatch({"type": "RESOLVE_DILEMMA", "choice_id": main.engine.state["active_dilemma"]["choices"][0]["id"]})
	hud._modal.visible = false
	for _i: int in range(60):
		await process_frame
		hud.story.visible = false
	await _shot("02_play")
	hud._goal_open = true
	hud.refresh()
	hud.layout()
	for _i: int in range(6):
		await process_frame
	await _shot("03_goal")
	hud._goal_open = false
	hud.refresh()
	hud.layout()
	var pr: Dictionary = AiSystem.rank_pairs(main.engine, "player", "rail")[1]
	main._start_tool("line")
	main._pick_point(pr["a"])
	main._pick_point(pr["b"])
	await _settle("03_plan")
	main._cancel_tool()
	hud.toggle_panel("lines")
	hud.open_line = main.engine.state["routes"][0]["id"]
	hud.refresh_panel()
	await _settle("04_lines")
	for p: String in ["way", "stop", "plant"]:
		hud.build_page = p
		if hud.open_tab != "build":
			hud.toggle_panel("build")
		hud.refresh_panel()
		await _settle("05_build_" + p)
	# 단추 위에서 끌어 목록을 움직인다
	var box: Rect2 = hud._panel_scroll.get_global_rect()
	var at: Vector2 = box.get_center() + Vector2(-60, 60)
	_finger(0, at, true)
	for i: int in range(8):
		_slide(0, at, at - Vector2(0, 14))
		at.y -= 14
		await process_frame
	_finger(0, at, false)
	for _i: int in range(30):
		await process_frame
	print("LOG 목록 끌기: 자리 %d / 끝 %.0f, 도구 '%s'" % [hud._panel_scroll.scroll_vertical, hud._panel_scroll.room(), hud.open_tab])
	await _settle("06_dragged")
	for p: String in ["report", "money", "rivals"]:
		hud.co_page = p
		if hud.open_tab != "company":
			hud.toggle_panel("company")
		hud.refresh_panel()
		await _settle("07_co_" + p)
	hud.toggle_panel("biz")
	await _settle("08_biz")
	hud.open_business("stock")
	await _settle("08_biz_stock")
	hud.toggle_panel("world")
	await _settle("09_world")
	hud.world_page = "info"
	hud.refresh_panel()
	await _settle("09_info")
	hud._sheet = 0.86
	hud.layout()
	for p: String in ["industry", "fare", "firms", "towns", "history", "status", "lore", "music"]:
		hud.info_page = p
		hud.info_firm = ""
		hud.refresh_panel()
		await _settle("11_" + p)
		if hud._panel_scroll.room() > 200.0:
			hud._panel_scroll.scroll_vertical = int(minf(hud._panel_scroll.room(), 560.0))
			await _settle("11_" + p + "_아래")
	hud.close_panel()
	for p: String in ["campaign", "free"]:
		hud.open_title(p)
		await _settle("10_title_" + p)
	quit()


func _settle(id: String) -> void:
	for _i: int in range(8):
		await process_frame
		main.hud.story.visible = false
	await _shot(id)
