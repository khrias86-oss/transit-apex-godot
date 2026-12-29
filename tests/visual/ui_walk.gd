extends SceneTree

# 손가락 입력을 그대로 흉내 내며 화면을 찍는다.
# 실행: godot --path . -s tests/visual/ui_walk.gd -- --fresh --ui-scale=3 --out=경로

var main: Node
var out: String = "user://walk"
var only: String = ""


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	TranslationServer.set_locale("ko")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_walk()


func _tap(at: Vector2) -> void:
	for down: bool in [true, false]:
		var t := InputEventScreenTouch.new()
		t.index = 0
		t.position = root.get_screen_transform() * at
		t.pressed = down
		Input.parse_input_event(t)
		Input.flush_buffered_events()
		await process_frame


func _tap_tile(p: Vector2i) -> void:
	await _tap(main.camera_rig.camera.unproject_position(main.world_builder.grid_to_world(p.x, p.y)))


func _press(b: Control) -> void:
	await _tap(b.get_global_rect().get_center())


func _shot(id: String) -> void:
	if only != "" and not only.split(",").has(id):
		return
	RenderingServer.render_loop_enabled = true
	for _i: int in range(5):
		await process_frame
	root.get_texture().get_image().save_png("%s_%s.png" % [out, id])
	var rs := RenderingServer
	print("LOG %s draw=%d prims=%d tex=%.0fMB nodes=%d" % [id, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), rs.get_rendering_info(rs.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, get_node_count()])
	RenderingServer.render_loop_enabled = false  # --fixed-fps와 함께 쓴다. 사이 프레임은 그리지 않는다


func _walk() -> void:
	RenderingServer.render_loop_enabled = false  # --fixed-fps로만 쓴다
	for _i: int in range(90):
		await process_frame
	var hud: HudController = main.hud
	await _shot("1_start")
	await _press(hud._rail_btns["lines"])
	await _shot("2_lines")
	await _press(hud._panel_body.get_child(0))
	var pairs: Array = AiSystem.rank_pairs(main.engine, "player", "rail")
	await _tap_tile(pairs[0]["a"])
	await _tap_tile(pairs[0]["b"])
	await _shot("3_plan")
	await _press(hud.find_child("Mode_road", true, false))
	await _shot("3b_plan_road")
	await _press(hud.find_child("Mode_rail", true, false))
	print("LOG quote ", main._quote.get("valid"), " ", main._quote.get("code"), " cost ", main._quote.get("total_cost"), " net ", main._quote.get("net"))
	main._confirm_plan()
	for _i: int in range(900):
		main.engine.step_tick()
	for _i: int in range(60):
		await process_frame
	await _shot("4_running")
	for id: String in ["build", "company", "world", "lines"]:
		await _press(hud._rail_btns[id])
		await _shot("5_" + id)
	hud.close_panel()
	await _tap_tile(pairs[0]["a"])
	await _shot("6_info")
	main._cancel_tool()
	main._start_driving(main.engine.state["routes"][0]["id"])
	hud.drive_control.emit(1.0, 0.0)
	for _i: int in range(40):
		main.engine.step_tick()
		await process_frame
	await _shot("7_drive")
	main._stop_driving()
	quit()
