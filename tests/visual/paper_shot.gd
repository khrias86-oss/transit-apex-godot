extends "res://tests/visual/ways_shot.gd"

# 지역 신문


func _walk() -> void:
	RenderingServer.render_loop_enabled = false # --fixed-fps로만 쓴다
	for _i: int in range(20):
		await process_frame
	var eng: TycoonEngine = main.engine
	eng.new_game({"seed": 77, "width": 150, "height": 150, "start_era": 1, "ai_count": 1})
	eng.get_player()["cash"] = 5000000
	for p: Dictionary in AiSystem.rank_pairs(eng, "player", "rail").slice(0, 2):
		eng.dispatch({"type": "BUILD_LINE", "mode": "rail", "from": p["a"], "to": p["b"]})
	for _i: int in range(2200):
		eng.step_tick()
	if not (eng.state["active_dilemma"] as Dictionary).is_empty():
		eng.dispatch({"type": "RESOLVE_DILEMMA", "choice_id": eng.state["active_dilemma"]["choices"][0]["id"]})
	main.hud._modal.visible = false
	for _i: int in range(20):
		await process_frame
	await _shot("button")
	RenderingServer.render_loop_enabled = false
	for at: int in range(2):
		main.hud.open_paper(at)
		for _i: int in range(10):
			await process_frame
		await _shot("page%d" % at)
		RenderingServer.render_loop_enabled = false
	quit()
